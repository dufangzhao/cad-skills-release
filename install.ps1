# CAD Skill CLI Windows x64 Installer
# Usage:
#   irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
#
# Optional environment variables:
#   CAD_SKILL_CLI_VERSION      Pin a release tag or version (e.g. 1.1.0 or cli-v1.1.0)
#   CAD_SKILL_CLI_LOCAL_EXE    Install from an already-downloaded local EXE path
#   CAD_SKILL_CLI_INSTALL_DIR  Override install directory (default: %LOCALAPPDATA%\CadSkillCli\bin)
#   CAD_SKILL_CLI_NO_PATH      Set to 1 to skip updating User PATH
#   CAD_SKILL_CLI_SKIP_SKILLS  Set to 1 to skip auto-installing built-in AI skills

function Install-CadSkillCli {
    Set-StrictMode -Version Latest
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'

    $repo = 'dufangzhao/cad-skills-release'
    $apiBase = "https://api.github.com/repos/$repo"
    $headers = @{
        'User-Agent' = 'cad-skill-cli-installer'
        'Accept'     = 'application/vnd.github+json'
    }

    function Invoke-DownloadFile {
        param(
            [Parameter(Mandatory = $true)][string]$Url,
            [Parameter(Mandatory = $true)][string]$OutFile,
            [switch]$ShowProgress
        )
        $curlCmd = Get-Command curl.exe -ErrorAction SilentlyContinue
        if ($null -ne $curlCmd) {
            $curlArgs = @('-fL', '--retry', '3', '--connect-timeout', '20', '-o', $OutFile)
            if ($ShowProgress) {
                $curlArgs += '--progress-bar'
            } else {
                $curlArgs += '-sS'
            }
            $curlArgs += $Url
            & $curlCmd.Source @curlArgs
            if ($LASTEXITCODE -ne 0) {
                throw "Download failed (curl exit $LASTEXITCODE): $Url"
            }
        } else {
            Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing -TimeoutSec 300
        }
    }

    function Assert-Sha256Match {
        param(
            [Parameter(Mandatory = $true)][string]$FilePath,
            [Parameter(Mandatory = $true)][string]$ShaFilePath,
            [Parameter(Mandatory = $true)][string]$AssetName
        )
        $expectedHash = $null
        foreach ($line in (Get-Content -LiteralPath $ShaFilePath -Encoding UTF8)) {
            if ($line -match '^\s*([0-9a-fA-F]{64})\s+\*?(.+?)\s*$') {
                if ($Matches[2].Trim() -eq $AssetName) {
                    $expectedHash = $Matches[1].ToLowerInvariant()
                    break
                }
            }
        }
        if ([string]::IsNullOrWhiteSpace($expectedHash)) {
            throw "SHA256SUMS.txt does not list $AssetName."
        }
        $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $FilePath).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 mismatch for $AssetName. Expected $expectedHash, got $actualHash."
        }
    }

    if ($env:OS -ne 'Windows_NT') {
        throw 'This installer only supports Windows x64.'
    }
    if (-not [Environment]::Is64BitOperatingSystem) {
        throw 'CAD Skill CLI standalone EXE requires 64-bit Windows (x64).'
    }

    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch { }

    $requestedVersion = $env:CAD_SKILL_CLI_VERSION
    $localExe = $env:CAD_SKILL_CLI_LOCAL_EXE
    $installDir = if ([string]::IsNullOrWhiteSpace($env:CAD_SKILL_CLI_INSTALL_DIR)) {
        Join-Path $env:LOCALAPPDATA 'CadSkillCli\bin'
    } else {
        $env:CAD_SKILL_CLI_INSTALL_DIR.Trim()
    }
    $skipPath = ($env:CAD_SKILL_CLI_NO_PATH -eq '1')
    $skipSkills = ($env:CAD_SKILL_CLI_SKIP_SKILLS -eq '1')

    $tmpDir = Join-Path ([IO.Path]::GetTempPath()) ('cad-skill-cli-install-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

    try {
        $sourceExe = $null

        if (-not [string]::IsNullOrWhiteSpace($localExe)) {
            $resolvedLocal = (Resolve-Path -LiteralPath $localExe.Trim()).Path
            if (-not (Test-Path -LiteralPath $resolvedLocal -PathType Leaf)) {
                throw "Local EXE not found: $resolvedLocal"
            }
            Write-Host ("[1/5] Using local EXE: {0}" -f $resolvedLocal) -ForegroundColor Cyan
            $tmpExe = Join-Path $tmpDir ([IO.Path]::GetFileName($resolvedLocal))
            Copy-Item -LiteralPath $resolvedLocal -Destination $tmpExe -Force
            $siblingSha = Join-Path (Split-Path -Parent $resolvedLocal) 'SHA256SUMS.txt'
            if (Test-Path -LiteralPath $siblingSha -PathType Leaf) {
                Write-Host '[2/5] Verifying local SHA256SUMS.txt...' -ForegroundColor Cyan
                Assert-Sha256Match -FilePath $tmpExe -ShaFilePath $siblingSha -AssetName ([IO.Path]::GetFileName($resolvedLocal))
            } else {
                Write-Host '[2/5] Skipped remote download (local EXE mode).' -ForegroundColor Cyan
            }
            Write-Host '[3/5] Local binary ready.' -ForegroundColor Cyan
            $sourceExe = $tmpExe
        } else {
            Write-Host '[1/5] Resolving CAD Skill CLI release...' -ForegroundColor Cyan
            $release = $null
            if (-not [string]::IsNullOrWhiteSpace($requestedVersion)) {
                $tag = $requestedVersion.Trim()
                if ($tag -notlike 'cli-v*') {
                    $tag = 'cli-v' + ($tag -replace '^v', '')
                }
                $release = Invoke-RestMethod -Uri "$apiBase/releases/tags/$tag" -Headers $headers -TimeoutSec 30
            } else {
                $releasesRaw = Invoke-RestMethod -Uri "$apiBase/releases?per_page=20" -Headers $headers -TimeoutSec 30
                $releases = @($releasesRaw | ForEach-Object { $_ })
                $candidates = @($releases | Where-Object {
                    $_.tag_name -like 'cli-v*' -and -not $_.draft -and -not $_.prerelease
                })
                if ($candidates.Count -eq 0) {
                    throw "No published cli-v* release found in $repo."
                }
                $release = $candidates | Sort-Object -Descending -Property @{
                    Expression = {
                        $verText = ($_.tag_name -replace '^cli-v', '')
                        try { [version]$verText } catch { [version]'0.0.0' }
                    }
                } | Select-Object -First 1
            }

            $tagName = [string]$release.tag_name
            $assets = @($release.assets | ForEach-Object { $_ })
            $exeAsset = $assets | Where-Object { $_.name -match '^cad-skill-cli-.+-win-x64\.exe$' } | Select-Object -First 1
            $shaAsset = $assets | Where-Object { $_.name -eq 'SHA256SUMS.txt' } | Select-Object -First 1
            if ($null -eq $exeAsset) {
                throw "Release $tagName does not contain a Windows x64 EXE asset."
            }
            if ($null -eq $shaAsset) {
                throw "Release $tagName does not contain SHA256SUMS.txt."
            }

            $tmpExe = Join-Path $tmpDir $exeAsset.name
            $tmpSha = Join-Path $tmpDir 'SHA256SUMS.txt'

            Write-Host ("[2/5] Downloading {0} ({1})..." -f $exeAsset.name, $tagName) -ForegroundColor Cyan
            Invoke-DownloadFile -Url $exeAsset.browser_download_url -OutFile $tmpExe -ShowProgress
            Invoke-DownloadFile -Url $shaAsset.browser_download_url -OutFile $tmpSha

            Write-Host '[3/5] Verifying SHA-256 checksum...' -ForegroundColor Cyan
            Assert-Sha256Match -FilePath $tmpExe -ShaFilePath $tmpSha -AssetName $exeAsset.name
            $sourceExe = $tmpExe
        }

        Unblock-File -LiteralPath $sourceExe -ErrorAction SilentlyContinue

        Write-Host ("[4/5] Installing to {0}..." -f $installDir) -ForegroundColor Cyan
        New-Item -ItemType Directory -Force -Path $installDir | Out-Null
        $targetExe = Join-Path $installDir 'cad-skill-cli.exe'
        $stagedExe = Join-Path $installDir ('cad-skill-cli.exe.new.' + [Guid]::NewGuid().ToString('N').Substring(0, 6))
        Copy-Item -LiteralPath $sourceExe -Destination $stagedExe -Force

        try {
            if (Test-Path -LiteralPath $targetExe) {
                Move-Item -LiteralPath $stagedExe -Destination $targetExe -Force
            } else {
                Move-Item -LiteralPath $stagedExe -Destination $targetExe
            }
        } catch {
            Remove-Item -LiteralPath $stagedExe -Force -ErrorAction SilentlyContinue
            throw "Failed to replace $targetExe (close any running cad-skill-cli process and retry): $($_.Exception.Message)"
        }

        if (-not $skipPath) {
            $normTarget = $installDir.TrimEnd('\').ToLowerInvariant()
            $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
            $userEntries = @()
            if (-not [string]::IsNullOrWhiteSpace($userPath)) {
                $userEntries = @($userPath -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            }
            $alreadyInUserPath = $false
            foreach ($entry in $userEntries) {
                if ($entry.Trim().TrimEnd('\').ToLowerInvariant() -eq $normTarget) {
                    $alreadyInUserPath = $true
                    break
                }
            }
            if (-not $alreadyInUserPath) {
                $newUserPath = if ($userEntries.Count -gt 0) {
                    ($userEntries -join ';') + ';' + $installDir
                } else {
                    $installDir
                }
                [Environment]::SetEnvironmentVariable('Path', $newUserPath, 'User')
                Write-Host "  Added to User PATH: $installDir" -ForegroundColor Green
            }

            $procEntries = @($env:PATH -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            $alreadyInProcPath = $false
            foreach ($entry in $procEntries) {
                if ($entry.Trim().TrimEnd('\').ToLowerInvariant() -eq $normTarget) {
                    $alreadyInProcPath = $true
                    break
                }
            }
            if (-not $alreadyInProcPath) {
                $env:PATH = $installDir + ';' + $env:PATH
            }
        }

        Write-Host '[5/5] Verifying installation & AI skills...' -ForegroundColor Cyan
        $verOutput = (& $targetExe --version 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw "Verification failed ($targetExe --version): $verOutput"
        }

        $statusRaw = (& $targetExe status --json 2>&1 | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw "Verification failed ($targetExe status --json): $statusRaw"
        }
        $statusObj = $statusRaw | ConvertFrom-Json

        $installedClients = @()
        if (-not $skipSkills) {
            $clientSpecs = @(
                @{ Name = 'codex';  Root = (Join-Path $HOME '.codex');  SkillsDir = (Join-Path $HOME '.codex\skills') },
                @{ Name = 'claude'; Root = (Join-Path $HOME '.claude'); SkillsDir = (Join-Path $HOME '.claude\skills') }
            )
            foreach ($spec in $clientSpecs) {
                if (-not (Test-Path -LiteralPath $spec.Root)) {
                    continue
                }
                $hasSymlink = $false
                foreach ($checkPath in @(
                    $spec.SkillsDir,
                    (Join-Path $spec.SkillsDir 'cad-assistant'),
                    (Join-Path $spec.SkillsDir 'cad-rule-maintainer')
                )) {
                    if (Test-Path -LiteralPath $checkPath) {
                        $attrs = (Get-Item -LiteralPath $checkPath -Force).Attributes
                        if (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                            $hasSymlink = $true
                            break
                        }
                    }
                }
                if ($hasSymlink) {
                    Write-Host ("  [SKIP] {0} skills directory uses symlinks/junctions; skipped overwrite." -f $spec.Name) -ForegroundColor Yellow
                    continue
                }
                $skillOut = (& $targetExe skill install --client $spec.Name --overwrite 2>&1 | Out-String).Trim()
                if ($LASTEXITCODE -eq 0) {
                    $installedClients += $spec.Name
                    Write-Host ("  [OK] Installed skills for {0} ({1})" -f $spec.Name, $spec.SkillsDir) -ForegroundColor Green
                } else {
                    Write-Host ("  [WARN] Could not install skills for {0}: {1}" -f $spec.Name, $skillOut) -ForegroundColor Yellow
                }
            }
        }

        $consolePath = if ($null -ne $statusObj.backends.autocad_console) { [string]$statusObj.backends.autocad_console } else { 'none' }
        Write-Host ''
        Write-Host ("Installed: {0}" -f $verOutput) -ForegroundColor Green
        Write-Host ("Binary:    {0}" -f $targetExe)
        Write-Host ("AutoCAD:   active_com={0}, console={1}" -f $statusObj.backends.active_autocad_com, $consolePath)

        $resolvedCmd = Get-Command cad-skill-cli -ErrorAction SilentlyContinue
        if ($null -ne $resolvedCmd -and $resolvedCmd.Source -and ($resolvedCmd.Source.ToLowerInvariant() -ne $targetExe.ToLowerInvariant())) {
            Write-Host ("Note:      Another cad-skill-cli currently takes precedence on PATH: {0}" -f $resolvedCmd.Source) -ForegroundColor Yellow
        }

        if ($installedClients.Count -eq 0 -and -not $skipSkills) {
            Write-Host 'Skills:    Run one of the following to install built-in AI skills:'
            Write-Host '             cad-skill-cli skill install --client codex'
            Write-Host '             cad-skill-cli skill install --client claude'
            Write-Host '             cad-skill-cli skill install --target <your-skills-dir>'
        } else {
            Write-Host 'Note:      Restart your terminal / AI client if newly added PATH or skills do not appear immediately.'
        }
        Write-Host 'Quick check: cad-skill-cli --help'
    }
    finally {
        if (Test-Path -LiteralPath $tmpDir) {
            Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Install-CadSkillCli
