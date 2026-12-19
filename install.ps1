# CAD Skills Windows x64 Installer (CLI + AI Skills + optional AutoCAD Plugin)
#
# Quick install (CLI + auto-detected AI Skills):
#   irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
#
# Install CLI + AI Skills + AutoCAD 2020/2026 offline plugin:
#   $env:CAD_SKILL_CLI_WITH_PLUGIN='1'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
#
# Optional environment variables:
#   CAD_SKILL_CLI_VERSION               Pin CLI release (e.g. 1.1.10 or cli-v1.1.10)
#   CAD_SKILL_CLI_LOCAL_EXE             Install CLI from an already-downloaded local EXE
#   CAD_SKILL_CLI_INSTALL_DIR           Override CLI bin directory (default: %LOCALAPPDATA%\CadSkillCli\bin)
#   CAD_SKILL_CLI_NO_PATH               Set to 1 to skip updating User PATH
#   CAD_SKILL_CLI_SKIP_SKILLS           Set to 1 to skip installing built-in AI skills
#   CAD_SKILL_CLI_SKILL_CLIENT          Comma-separated client names: codex,claude,agents
#   CAD_SKILL_CLI_SKILL_TARGET          Semicolon-separated custom skills directories
#   CAD_SKILL_CLI_WITH_PLUGIN           Set to 1 to also download and install the AutoCAD plugin EXE
#   CAD_SKILL_CLI_PLUGIN_VERSION        Pin plugin release (e.g. 1.13.25 or v1.13.25)
#   CAD_SKILL_CLI_PLUGIN_DOWNLOAD_ONLY  Set to 1 to download & verify plugin EXE without launching it
#   CAD_SKILL_CLI_PLUGIN_DIR            Directory to save downloaded plugin EXE (default: %USERPROFILE%\Downloads)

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
            throw "Checksum file does not list $AssetName."
        }
        $actualHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $FilePath).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 mismatch for $AssetName. Expected $expectedHash, got $actualHash."
        }
    }

    function Test-HasReparsePoint {
        param([Parameter(Mandatory = $true)][string]$SkillsDir)
        foreach ($checkPath in @(
            $SkillsDir,
            (Join-Path $SkillsDir 'cad-assistant'),
            (Join-Path $SkillsDir 'cad-rule-maintainer')
        )) {
            if (Test-Path -LiteralPath $checkPath) {
                $attrs = (Get-Item -LiteralPath $checkPath -Force).Attributes
                if (($attrs -band [IO.FileAttributes]::ReparsePoint) -ne 0) {
                    return $true
                }
            }
        }
        return $false
    }

    function Get-ReleaseList {
        $releasesRaw = Invoke-RestMethod -Uri "$apiBase/releases?per_page=100" -Headers $headers -TimeoutSec 30
        return @($releasesRaw | ForEach-Object { $_ })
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
    $explicitClients = $env:CAD_SKILL_CLI_SKILL_CLIENT
    $explicitTargets = $env:CAD_SKILL_CLI_SKILL_TARGET
    $withPlugin = ($env:CAD_SKILL_CLI_WITH_PLUGIN -eq '1')
    $pluginVersion = $env:CAD_SKILL_CLI_PLUGIN_VERSION
    $pluginDownloadOnly = ($env:CAD_SKILL_CLI_PLUGIN_DOWNLOAD_ONLY -eq '1')
    $pluginDir = if ([string]::IsNullOrWhiteSpace($env:CAD_SKILL_CLI_PLUGIN_DIR)) {
        Join-Path $env:USERPROFILE 'Downloads'
    } else {
        $env:CAD_SKILL_CLI_PLUGIN_DIR.Trim()
    }

    $totalSteps = if ($withPlugin) { 6 } else { 5 }
    $cachedReleases = $null
    $tmpDir = Join-Path ([IO.Path]::GetTempPath()) ('cad-skill-cli-install-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Force -Path $tmpDir | Out-Null

    try {
        $sourceExe = $null

        if (-not [string]::IsNullOrWhiteSpace($localExe)) {
            $resolvedLocal = (Resolve-Path -LiteralPath $localExe.Trim()).Path
            if (-not (Test-Path -LiteralPath $resolvedLocal -PathType Leaf)) {
                throw "Local EXE not found: $resolvedLocal"
            }
            Write-Host ("[1/{0}] Using local EXE: {1}" -f $totalSteps, $resolvedLocal) -ForegroundColor Cyan
            $tmpExe = Join-Path $tmpDir ([IO.Path]::GetFileName($resolvedLocal))
            Copy-Item -LiteralPath $resolvedLocal -Destination $tmpExe -Force
            $siblingSha = Join-Path (Split-Path -Parent $resolvedLocal) 'SHA256SUMS.txt'
            if (Test-Path -LiteralPath $siblingSha -PathType Leaf) {
                Write-Host ("[2/{0}] Verifying local SHA256SUMS.txt..." -f $totalSteps) -ForegroundColor Cyan
                Assert-Sha256Match -FilePath $tmpExe -ShaFilePath $siblingSha -AssetName ([IO.Path]::GetFileName($resolvedLocal))
            } else {
                Write-Host ("[2/{0}] Skipped remote download (local EXE mode)." -f $totalSteps) -ForegroundColor Cyan
            }
            Write-Host ("[3/{0}] Local binary ready." -f $totalSteps) -ForegroundColor Cyan
            $sourceExe = $tmpExe
        } else {
            Write-Host ("[1/{0}] Resolving CAD Skill CLI release..." -f $totalSteps) -ForegroundColor Cyan
            $release = $null
            if (-not [string]::IsNullOrWhiteSpace($requestedVersion)) {
                $tag = $requestedVersion.Trim()
                if ($tag -notlike 'cli-v*') {
                    $tag = 'cli-v' + ($tag -replace '^v', '')
                }
                $release = Invoke-RestMethod -Uri "$apiBase/releases/tags/$tag" -Headers $headers -TimeoutSec 30
            } else {
                $cachedReleases = Get-ReleaseList
                $candidates = @($cachedReleases | Where-Object {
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

            Write-Host ("[2/{0}] Downloading {1} ({2})..." -f $totalSteps, $exeAsset.name, $tagName) -ForegroundColor Cyan
            Invoke-DownloadFile -Url $exeAsset.browser_download_url -OutFile $tmpExe -ShowProgress
            Invoke-DownloadFile -Url $shaAsset.browser_download_url -OutFile $tmpSha

            Write-Host ("[3/{0}] Verifying SHA-256 checksum..." -f $totalSteps) -ForegroundColor Cyan
            Assert-Sha256Match -FilePath $tmpExe -ShaFilePath $tmpSha -AssetName $exeAsset.name
            $sourceExe = $tmpExe
        }

        Unblock-File -LiteralPath $sourceExe -ErrorAction SilentlyContinue

        Write-Host ("[4/{0}] Installing CLI to {1}..." -f $totalSteps, $installDir) -ForegroundColor Cyan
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

        Write-Host ("[5/{0}] Verifying CLI & configuring AI skills..." -f $totalSteps) -ForegroundColor Cyan
        # In Windows PowerShell 5.1, merging stderr can turn font warnings into terminating errors.
        $verOutput = (& $targetExe --version | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw "Verification failed ($targetExe --version): $verOutput"
        }

        $statusRaw = (& $targetExe status --json | Out-String).Trim()
        if ($LASTEXITCODE -ne 0) {
            throw "Verification failed ($targetExe status --json): $statusRaw"
        }
        $statusObj = $statusRaw | ConvertFrom-Json

        $installedSkills = @()
        $skippedSymlink = $false
        if (-not $skipSkills) {
            $hasExplicit = (-not [string]::IsNullOrWhiteSpace($explicitClients)) -or (-not [string]::IsNullOrWhiteSpace($explicitTargets))
            if ($hasExplicit) {
                if (-not [string]::IsNullOrWhiteSpace($explicitClients)) {
                    foreach ($c in ($explicitClients -split ',' | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ -ne '' })) {
                        $clientDirMap = @{
                            'codex'  = (Join-Path $HOME '.codex\skills')
                            'claude' = (Join-Path $HOME '.claude\skills')
                            'agents' = (Join-Path $HOME '.agents\skills')
                        }
                        if ($clientDirMap.ContainsKey($c) -and (Test-HasReparsePoint -SkillsDir $clientDirMap[$c])) {
                            $skippedSymlink = $true
                            Write-Host ("  [SKIP] {0} skills directory uses symlinks/junctions; skipped overwrite." -f $c) -ForegroundColor Yellow
                            continue
                        }
                        $skillOut = (& $targetExe skill install --client $c --overwrite | Out-String).Trim()
                        if ($LASTEXITCODE -eq 0) {
                            $installedSkills += $c
                            Write-Host ("  [OK] Installed skills for client '{0}'" -f $c) -ForegroundColor Green
                        } else {
                            Write-Host ("  [WARN] Could not install skills for client '{0}': {1}" -f $c, $skillOut) -ForegroundColor Yellow
                        }
                    }
                }
                if (-not [string]::IsNullOrWhiteSpace($explicitTargets)) {
                    foreach ($t in ($explicitTargets -split ';' | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })) {
                        if (Test-HasReparsePoint -SkillsDir $t) {
                            $skippedSymlink = $true
                            Write-Host ("  [SKIP] Target uses symlinks/junctions: {0}" -f $t) -ForegroundColor Yellow
                            continue
                        }
                        $skillOut = (& $targetExe skill install --target $t --overwrite | Out-String).Trim()
                        if ($LASTEXITCODE -eq 0) {
                            $installedSkills += $t
                            Write-Host ("  [OK] Installed skills to {0}" -f $t) -ForegroundColor Green
                        } else {
                            Write-Host ("  [WARN] Could not install skills to {0}: {1}" -f $t, $skillOut) -ForegroundColor Yellow
                        }
                    }
                }
            } else {
                $autoSpecs = @(
                    @{ Name = 'codex';  Mode = 'client'; Root = (Join-Path $HOME '.codex');  SkillsDir = (Join-Path $HOME '.codex\skills') },
                    @{ Name = 'claude'; Mode = 'client'; Root = (Join-Path $HOME '.claude'); SkillsDir = (Join-Path $HOME '.claude\skills') },
                    @{ Name = 'cursor'; Mode = 'target'; Root = (Join-Path $HOME '.cursor'); SkillsDir = (Join-Path $HOME '.cursor\skills') },
                    @{ Name = 'dsh';    Mode = 'target'; Root = (Join-Path $HOME '.dsh');    SkillsDir = (Join-Path $HOME '.dsh\skills') }
                )
                foreach ($spec in $autoSpecs) {
                    if (-not (Test-Path -LiteralPath $spec.Root)) {
                        continue
                    }
                    if (Test-HasReparsePoint -SkillsDir $spec.SkillsDir) {
                        $skippedSymlink = $true
                        Write-Host ("  [SKIP] {0} skills directory uses symlinks/junctions; skipped overwrite." -f $spec.Name) -ForegroundColor Yellow
                        continue
                    }
                    if ($spec.Mode -eq 'client') {
                        $skillOut = (& $targetExe skill install --client $spec.Name --overwrite | Out-String).Trim()
                    } else {
                        $skillOut = (& $targetExe skill install --target $spec.SkillsDir --overwrite | Out-String).Trim()
                    }
                    if ($LASTEXITCODE -eq 0) {
                        $installedSkills += $spec.Name
                        Write-Host ("  [OK] Installed skills for {0} ({1})" -f $spec.Name, $spec.SkillsDir) -ForegroundColor Green
                    } else {
                        Write-Host ("  [WARN] Could not install skills for {0}: {1}" -f $spec.Name, $skillOut) -ForegroundColor Yellow
                    }
                }
            }
        }

        $pluginSummary = $null
        if ($withPlugin) {
            Write-Host ("[6/{0}] Resolving & downloading AutoCAD offline plugin..." -f $totalSteps) -ForegroundColor Cyan
            $pluginRel = $null
            if (-not [string]::IsNullOrWhiteSpace($pluginVersion)) {
                $pTag = $pluginVersion.Trim()
                if ($pTag -notlike 'v*') {
                    $pTag = 'v' + $pTag
                }
                $pluginRel = Invoke-RestMethod -Uri "$apiBase/releases/tags/$pTag" -Headers $headers -TimeoutSec 30
            } else {
                if ($null -eq $cachedReleases) {
                    $cachedReleases = Get-ReleaseList
                }
                $pCandidates = @($cachedReleases | Where-Object {
                    $_.tag_name -match '^v\d+\.\d+\.\d+$' -and -not $_.draft -and -not $_.prerelease -and
                    (@($_.assets | Where-Object { $_.name -match '^CadSkills-.+-x64\.exe$' }).Count -gt 0)
                })
                if ($pCandidates.Count -eq 0) {
                    throw "No published AutoCAD plugin release (vX.Y.Z) found in $repo."
                }
                $pluginRel = $pCandidates | Sort-Object -Descending -Property @{
                    Expression = {
                        $verText = ($_.tag_name -replace '^v', '')
                        try { [version]$verText } catch { [version]'0.0.0' }
                    }
                } | Select-Object -First 1
            }

            $pTagName = [string]$pluginRel.tag_name
            $pAssets = @($pluginRel.assets | ForEach-Object { $_ })
            $pExeAsset = $pAssets | Where-Object { $_.name -match '^CadSkills-.+-x64\.exe$' } | Select-Object -First 1
            $pShaAsset = $pAssets | Where-Object { $_.name -in @('SHA256.txt', 'SHA256SUMS.txt') } | Select-Object -First 1
            if ($null -eq $pExeAsset) {
                throw "Plugin release $pTagName does not contain a CadSkills-*-x64.exe asset."
            }
            if ($null -eq $pShaAsset) {
                throw "Plugin release $pTagName does not contain SHA256.txt."
            }

            $tmpPluginExe = Join-Path $tmpDir $pExeAsset.name
            $tmpPluginSha = Join-Path $tmpDir $pShaAsset.name
            Write-Host ("  Downloading {0} ({1})..." -f $pExeAsset.name, $pTagName) -ForegroundColor Cyan
            Invoke-DownloadFile -Url $pExeAsset.browser_download_url -OutFile $tmpPluginExe -ShowProgress
            Invoke-DownloadFile -Url $pShaAsset.browser_download_url -OutFile $tmpPluginSha
            Assert-Sha256Match -FilePath $tmpPluginExe -ShaFilePath $tmpPluginSha -AssetName $pExeAsset.name
            Unblock-File -LiteralPath $tmpPluginExe -ErrorAction SilentlyContinue

            New-Item -ItemType Directory -Force -Path $pluginDir | Out-Null
            $savedPluginExe = Join-Path $pluginDir $pExeAsset.name
            Copy-Item -LiteralPath $tmpPluginExe -Destination $savedPluginExe -Force
            Write-Host ("  Verified plugin installer saved to: {0}" -f $savedPluginExe) -ForegroundColor Green

            $runningCad = @(Get-Process -Name 'acad', 'accoreconsole' -ErrorAction SilentlyContinue)
            if ($pluginDownloadOnly) {
                $pluginSummary = "downloaded_only ($savedPluginExe)"
            } elseif ($runningCad.Count -gt 0) {
                $pluginSummary = "pending_autocad_exit ($savedPluginExe)"
                Write-Host '  [HOLD] AutoCAD is currently running (not killed). Save drawings, exit AutoCAD, then double-click the installer above.' -ForegroundColor Yellow
            } else {
                Write-Host '  Launching AutoCAD plugin installer (approve UAC prompt to continue)...' -ForegroundColor Cyan
                $proc = Start-Process -FilePath $savedPluginExe -Wait -PassThru
                if ($proc.ExitCode -eq 0) {
                    $bundleXml = 'C:\Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle\PackageContents.xml'
                    $installedVer = if (Test-Path -LiteralPath $bundleXml) { 'installed' } else { 'exit_0_check_bundle' }
                    $pluginSummary = "$installedVer ($pTagName)"
                } else {
                    $pluginSummary = "installer_exit_$($proc.ExitCode) ($savedPluginExe)"
                    Write-Host ("  [WARN] Plugin installer exited with code {0}. Run manually if UAC was cancelled." -f $proc.ExitCode) -ForegroundColor Yellow
                }
            }
        }

        $consolePath = if ($null -ne $statusObj.backends.autocad_console) { [string]$statusObj.backends.autocad_console } else { 'none' }
        Write-Host ''
        Write-Host ("Installed: {0}" -f $verOutput) -ForegroundColor Green
        Write-Host ("Binary:    {0}" -f $targetExe)
        Write-Host ("AutoCAD:   active_com={0}, console={1}" -f $statusObj.backends.active_autocad_com, $consolePath)
        if ($null -ne $pluginSummary) {
            Write-Host ("Plugin:    {0}" -f $pluginSummary)
        }

        $resolvedCmd = Get-Command cad-skill-cli -ErrorAction SilentlyContinue
        if ($null -ne $resolvedCmd -and $resolvedCmd.Source -and ($resolvedCmd.Source.ToLowerInvariant() -ne $targetExe.ToLowerInvariant())) {
            Write-Host ("Note:      Another cad-skill-cli currently takes precedence on PATH: {0}" -f $resolvedCmd.Source) -ForegroundColor Yellow
        }

        if ($skippedSymlink) {
            Write-Host 'Note:      Symlink-managed skills were skipped. To update the underlying library directly, pass:'
            Write-Host '             $env:CAD_SKILL_CLI_SKILL_TARGET="<real-skills-dir>"'
        }
        if ($installedSkills.Count -eq 0 -and -not $skipSkills) {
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
