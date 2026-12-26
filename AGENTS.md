# AI Agent 安装与配置指引（`dufangzhao/cad-skills-release`）

当用户把本仓库地址交给你并要求“帮我安装 / 配置 CAD 工具”时，按本手册完成 **CLI**、**内置 AI Skill** 和（按需）**AutoCAD 离线插件** 的安装与验证。

## 仓库产物与 Release 标签约定

| 组件 | 作用 | GitHub Release 标签规则 | 当前版本 | 是否需要管理员权限 |
|---|---|---|---|---|
| **CAD Skill CLI**（`cad-skill-cli`） | 独立命令行工具（支持活动 AutoCAD COM、磁盘 DWG、MCP JSON、DXF、Excel；含关系化识别、通用落图、端子反绘与 PLC 点表） | 最新非草稿 `cli-v*` | `cli-v1.1.11` | 否 |
| **内置 AI Skill**（`cad-assistant`、`cad-rule-maintainer`） | 指导 AI 客户端调用 CLI、执行硬停点/阻断诊断与维护 Markdown 规则包 | 随 CLI 内置；本仓库 `skills/` 目录同步镜像 | `cli-v1.1.11` | 否 |
| **AutoCAD 离线插件**（`CadSkills-*-AutoCAD2020-2026-x64.exe`） | AutoCAD 2020（R23.1）/ 2026（R25.1）顶部「CAD技能」离线菜单（WiX 安装包） | 最新非草稿 `vX.Y.Z`（不含 `cli-` 前缀） | `v1.13.26` | **是（UAC）** |

- 仓库 API：`https://api.github.com/repos/dufangzhao/cad-skills-release/releases?per_page=100`
- CLI 与插件**相互独立**，可单装也可共存。不要把 `cad-skill-cli-*-win-x64.exe`（命令行程序，禁止无参数双击）与 `CadSkills-*-x64.exe`（WiX 图形安装器）混淆。

---

## 版本核对（`v1.13.26` / `cli-v1.1.11`）

插件 `1.13.26` 与 CLI `1.1.11` 新增端子图左侧出头公共母线兼容（如 `17D.1PZ`/`17D.2PZ` 等上/下/双向伸出并指向排外可见共面标识的通用识别与短接分组），严格保留残缺断臂、孤立红点、跨平面/隔断线与跨排共享保护及异常排跳过隔离；CLI 同步强化 MCP `measured_fields`（覆盖 `TEXT`/`ATTRIB`/`ATTDEF`/`MTEXT`）与关联 DXF 多段线闭合态、圆/圆弧及图纸单位校验并统一全命令 `source_sha256` 口径。安装完成后请核对 `cad-skill-cli --version` 为 `1.1.11` 及插件 `PackageContents.xml` 的 `AppVersion` 为 `1.13.26`。

（上版 `1.13.25` / `1.1.10` 修复了多柜大坐标端子图浮点 Z 漂移共面判定并补齐西门子 `32DO-西门子` 连续供电母线。）

请用同一份接点表分别生成 DWG 和离线 DXF。核对连续状态格的阵列源是否为一个完整闭合矩形。检查单独格子和合并格子的边界。核对接点图转换时，确认已排除目标明确的非控制柜回路。PLC 点表沿用原有模板。

用闭合矩形阵列组成的接点图副本核对各列的状态、设备号和公共端。纯 DO 点表从第一列左上角开始绘制，西门子与倍福均省去 CPU，倍福同时省去电源模块。可用默认 1P 和 `--do-start-module 10` 试画。起始编号只作用于纯 DO 柜。含 DI 的柜应保留控制器。多柜点放后，向 `plc verify --generated` 传入生成结果中 `output` 指向的清单。

历史批次（插件 1.13.24 / CLI 1.1.9）已更新接点识别和报错提示。可用带独立开关电源的接点图副本检查点数。独立供电回路不占 PLC 地址。若框选了多柜接点，逐柜核实点表路径、柜号、点数和首地址。安装前核对新文件的 SHA-256。可用不足一个模块的信号表试画。确认空通道保留地址，设备号和状态留空。西门子模块的新增 D101 和 D100 线号应能单独编辑。

## 执行步骤（Windows x64）

### Step 0 · 环境盘点（只读）

1. 检查系统是否为 Windows x64（`$env:OS -eq 'Windows_NT'` 且 `[Environment]::Is64BitOperatingSystem`）。
2. 检查已安装工具：`cad-skill-cli`、`uv`、`pipx`、`scoop`、`curl.exe`。
3. 检查本地目录（当前目录与 `%USERPROFILE%\Downloads`）是否已有离线 `.whl` / `.exe`。
4. 检查本机 AutoCAD 与插件状态：
   - 是否存在 `C:\Program Files\Autodesk\AutoCAD 2020` / `AutoCAD 2026`；
   - 是否正在运行 `acad` 或 `accoreconsole` 进程；
   - 是否已安装 `C:\Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle\PackageContents.xml` 及其中 `AppVersion`。
5. 识别**当前正在运行本任务的 AI 客户端**所使用的 skills 目录，并检查该目录及 `cad-assistant`、`cad-rule-maintainer` 是否为软链接 / 目录联接（`ReparsePoint`）。

### Step 1 · 确定安装范围

- 若用户要求“全部装好 / 配齐插件、CLI 和 Skill”：依次执行 Step 2 → Step 3 → Step 4。
- 若本机未检测到 AutoCAD 2020 或 2026：先如实告知，再确认是否跳过 Step 4（插件），CLI 与 Skill 仍可离线处理 DXF / Excel。
- 若用户仅需 CLI + Skill 或仅需 AutoCAD 插件：只执行对应步骤。

### Step 2 · 安装 CLI（`cad-skill-cli`）

按速度与环境二选一：

1. **优先（本机有 `uv` 时，Wheel 约 1 MB，最快）**：
   - 从最新 `cli-v*` Release 下载 `cad_skill_cli-<ver>-py3-none-any.whl` 与 `SHA256SUMS.txt`，校验 SHA-256 后执行：
     ```powershell
     uv tool install --python 3.12 --force .\cad_skill_cli-<ver>-py3-none-any.whl
     ```
   - 若无 `uv` 但有 `pipx` + Python 3.12+：改用 `pipx install --force .\cad_skill_cli-<ver>-py3-none-any.whl`。
2. **免 Python / 免 `uv`（单文件 EXE，约 43 MB）**：
   - 执行本仓库一键脚本（自动拉取最新 `cli-v*`、校验 SHA-256、安装到 `%LOCALAPPDATA%\CadSkillCli\bin\cad-skill-cli.exe` 并写入用户 `PATH`）：
     ```powershell
     irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
     ```
   - 如本地已有下载好的 EXE，先设 `$env:CAD_SKILL_CLI_LOCAL_EXE='<路径>'` 再执行。
   - **提示**：若已有其他 `cad-skill-cli` 位于 `PATH` 更前面（如 `~/.local/bin/cad-skill-cli.exe`），在最终汇报中明确指出实际生效路径。

### Step 3 · 安装内置 Skill（`cad-assistant`、`cad-rule-maintainer`）

- **首选方式**：使用刚装好的 `cad-skill-cli skill install` 导出内置 Skill，确保与 CLI 版本严格一致：
  - Codex：`cad-skill-cli skill install --client codex`
  - Claude Code：`cad-skill-cli skill install --client claude`
  - Agents 通用目录：`cad-skill-cli skill install --client agents`
  - Cursor：`cad-skill-cli skill install --target "$env:USERPROFILE\.cursor\skills"`
  - DSH：`cad-skill-cli skill install --target "$env:USERPROFILE\.dsh\skills"`
  - 首次安装到 Magpie 默认目录时，先预演 `cad-skill-cli skill install --target "$env:USERPROFILE\.config\magpie\library\skills" --dry-run`，按实际配置核对后再安装。
  - 其他客户端 / 自定义目录：`cad-skill-cli skill install --target "<当前客户端skills目录>"`
- **软链接 / 统一技能库保护（如 Magpie）**：
  - `cad-skill-cli skill install --overwrite` 会拒绝覆盖符号链接/目录联接。
  - 若发现客户端 `skills` 目录是软链接指向统一库（例如 `~/.config/magpie/library/skills`），先核实真实目标路径，再对该真实目录执行 `--target "<真实目录>" --overwrite`，**不要**破坏软链接本身。
- **更新已有技能时**，先备份自行修改的文件。预演时同时加上 `--dry-run --overwrite`。确认目标目录无误后，去掉 `--dry-run`，保留 `--overwrite` 再执行安装。
- **备选（仅导入 Skill、暂未装 CLI 时）**：本仓库 `skills/` 目录包含与当前 `cli-v*` Release 同步的 `cad-assistant` 和 `cad-rule-maintainer`，支持 `npx skills add dufangzhao/cad-skills-release` 或直接复制。

### Step 4 · 安装 AutoCAD 离线插件（按需）

1. **硬停点 · 禁止强杀 AutoCAD**：
   - 运行 `Get-Process -Name acad, accoreconsole -ErrorAction SilentlyContinue`。
   - 若正在运行：**立即停下**，请用户保存图纸并手动完全退出 AutoCAD 后再继续。**严禁 `Stop-Process` / `taskkill`。**
2. **旧版升级与同版本重装核对**：
   - 从 `1.13.25` 或更早版本升级到 `1.13.26` 时，Windows Installer 会自动完成大升级（先保存图纸并完全退出 AutoCAD）；若本机已安装同版本号的旧包且 SHA-256 不同，先备份 `%LOCALAPPDATA%\CadSkills` 下的个人设置，通过 Windows「设置 → 应用 → 已安装的应用」卸载旧包再重装。
3. **下载与 SHA-256 校验**：
   - 从最新 `vX.Y.Z` Release 下载 `CadSkills-<ver>-AutoCAD2020-2026-x64.exe` 与 `SHA256.txt` 到 `%USERPROFILE%\Downloads`（或使用 `$env:CAD_SKILL_CLI_WITH_PLUGIN='1'; $env:CAD_SKILL_CLI_PLUGIN_DOWNLOAD_ONLY='1'` 配合 `install.ps1`）。
   - 严格校验 `Get-FileHash -Algorithm SHA256` 与 `SHA256.txt` 一致后，执行 `Unblock-File`。
4. **启动安装器（UAC 管理员授权）**：
   - 交互方式（推荐）：`Start-Process -FilePath "<exe完整路径>" -Wait -PassThru`，请用户在 Windows UAC 弹窗点击「是」并按向导完成安装。
   - 若当前终端已具备管理员权限且用户明确要求静默：可传 `-install -passive -norestart -log "<日志路径>"`。
   - 若当前 Agent 运行在无法弹出 UAC 的沙箱环境：给出已校验好的 EXE 完整路径，请用户手动双击安装，完成后再由你执行核验。
5. **安全红线**：
   - 安装包目前未签名（`NotSigned`，`Medium` 完整性），**严禁**修改 AutoCAD `SECURELOAD`、Windows SmartScreen / Defender 或全局执行策略。
   - 不要修改用户现有图纸文件。

### Step 5 · 验收与中文汇报

依次检查并向用户汇报简洁中文结果：

1. **CLI**：运行 `cad-skill-cli --version` 与 `cad-skill-cli status --json`，汇报版本号、命令实际路径、`active_autocad_com`、`autocad_console` 与 `native_dwg_renderer` 探测结果（若 AutoCAD 正在运行可顺便运行 `cad-skill-cli cad active --json`，核对结构化 `state` 与 `hresult`）。
2. **Skill**：运行 `cad-skill-cli skill list`，确认目标目录下存在 `cad-assistant\SKILL.md`（含 `references\command-recipes.md`，共 5 个文件）与 `cad-rule-maintainer\SKILL.md`（共 2 个文件）；提醒用户如有需要重启 AI 客户端使新 Skill 生效。
3. **插件**（如本次安装了插件）：确认 `C:\Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle\PackageContents.xml` 中的 `AppVersion`、`Contents\CadSkills.dll`（2020）和 `Contents\CadSkills.2026.dll`（2026）已就位；提醒用户重启 AutoCAD 打开图纸确认顶部「CAD技能」菜单（排障日志：`%LOCALAPPDATA%\CadSkills\startup.log`）。
   - 如实说明：`v1.13.26` 的 AutoCAD 2020 / 2026 桌面端实机安装与界面交互请以本机实际打开验证为准。
