# CAD 电气设计助手（安装与分发）

面向电气制图与审图的双形态工具分发仓库，覆盖端子图、电缆表、接点图、I/O 点表、跨图联动变更与跨资料审图。两套形态完全独立，可按需单装，也可同时安装：

| 形态 | 适用人群 | 当前已发布版本 | 下载入口 |
|---|---|---|---|
| **CAD Skill CLI（CLI + AI Skill 套件）** | 搭配 AI 客户端（Codex / Claude Code / Cursor 等）或命令行使用，支持自定义规则包与联动变更 | **`cli-v1.1.0`** | [cli-v1.1.0 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.0) |
| **AutoCAD 离线插件** | 直接在 AutoCAD 顶部「CAD技能」菜单内点选使用，纯离线（Windows x64，AutoCAD 2020 / 2026） | **`v1.13.16`** | [v1.13.16 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.16) |

---

## 一、CAD Skill CLI（CLI + AI Skill 套件）

无需安装 AutoCAD 插件即可独立使用，支持原生读取 Windows 活动 AutoCAD 选区与磁盘明文 DWG，也支持 AutoCAD MCP 选区 JSON、DXF 和标准 Excel。

### 1. 一行命令安装（推荐）

**方式 A：Windows 一键安装脚本（免 Python / 免 uv / 免 Git）**

打开 PowerShell 执行下方一行命令，自动下载最新 `cli-v*` 单文件 EXE、校验 SHA-256、安装至 `%LOCALAPPDATA%\CadSkillCli\bin\cad-skill-cli.exe` 并加入用户 `PATH`，同时自动为已检测到的 Codex / Claude 客户端部署内置 Skill（不会修改 AutoCAD 插件）：

```powershell
irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
```

> 常用可选环境变量：
> - 指定版本：`$env:CAD_SKILL_CLI_VERSION='1.1.0'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex`
> - 复用已下载的本地 EXE：`$env:CAD_SKILL_CLI_LOCAL_EXE='.\cad-skill-cli-1.1.0-win-x64.exe'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex`

**方式 B：已装 `uv` 或 `Scoop` 时直接一行安装**

```powershell
# uv（推荐，包体仅 ~650 KB，下载更快；升级加 --force）：
uv tool install --python 3.12 https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.0/cad_skill_cli-1.1.0-py3-none-any.whl

# Scoop（免 Python）：
scoop install https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.0/cad-skill-cli.json
```

### 2. 让 AI Agent 自动帮你安装（可选）

如果你正在使用支持终端与 Skill 的 AI 客户端（如 Codex、Claude Code、Cursor 等），直接复制下方提示词发给它，即可自动完成 CLI 安装、Skill 部署与环境自检：

```text
请帮我在当前电脑上安装并验证 CAD Skill CLI（cli-v1.1.0）以及它内置的两套 Skill（cad-assistant、cad-rule-maintainer）。

请按以下顺序操作：
1. 检查本机环境：是否已安装 cad-skill-cli、uv、pipx、scoop，以及当前目录/下载目录是否已有离线安装包（.whl / .exe）。
2. 选择最合适的方式安装 cad-skill-cli（仓库 https://github.com/dufangzhao/cad-skills-release，Release cli-v1.1.0）：
   - 若本机已安装 uv（或已有本地 .whl）：优先执行 uv tool install --python 3.12 https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.0/cad_skill_cli-1.1.0-py3-none-any.whl（升级加 --force；包体仅 ~650 KB）。
   - 若本机无 uv / Python 3.12+：直接执行 irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex（若本地已有 cad-skill-cli-1.1.0-win-x64.exe，可先设置 $env:CAD_SKILL_CLI_LOCAL_EXE 后再运行）。
   - 如遇网络受限无法下载，请停下来告诉我，由我提供本地离线安装包路径。
3. 安装内置 Skill 到当前 AI 客户端的技能目录：
   - 优先执行 cad-skill-cli skill install --client <codex|claude|agents>（其他客户端改用 --target <技能目录>）；若目标已存在旧版 Skill，先 --dry-run 核对后再用 --overwrite 更新（遇软链接托管请先询问我）。
4. 运行自检并汇报：
   - 执行 cad-skill-cli --version、cad-skill-cli status --json、cad-skill-cli skill list；如果 AutoCAD 正在运行，顺便检查 cad-skill-cli cad active --json。
   - 用简洁中文汇报：安装方式与版本、命令路径、已安装的 Skill 目录、AutoCAD / Core Console 后端探测结果，以及是否需要重启 AI 客户端使 Skill 生效。
5. 注意：不要改动我现有的 AutoCAD 图纸、已安装的 AutoCAD 插件（CadSkills.bundle）或系统安全设置。
```

### 3. 手动下载说明

从 [cli-v1.1.0 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.0) 下载：

- **单文件 EXE**（`cad-skill-cli-1.1.0-win-x64.exe`）：
  > **注意**：该 EXE 是**命令行可执行程序，不是双击安装向导**。请勿直接双击（不带参数运行会输出 `the following arguments are required: domain`）。请在 PowerShell 中带参数运行，或通过上方 `install.ps1` 自动配置全局命令。
  ```powershell
  .\cad-skill-cli-1.1.0-win-x64.exe --help
  .\cad-skill-cli-1.1.0-win-x64.exe status --json
  ```
- **Wheel 安装**（`cad_skill_cli-1.1.0-py3-none-any.whl`，需 Python 3.12+）：
  ```powershell
  uv tool install .\cad_skill_cli-1.1.0-py3-none-any.whl
  # 或 pipx install .\cad_skill_cli-1.1.0-py3-none-any.whl
  ```

### 4. 安装内置 AI Skill

使用 `uv` / `Scoop` / 手动方式安装 CLI 后（或使用自定义技能目录时），执行下方命令部署 `cad-assistant` 与 `cad-rule-maintainer`：

```powershell
cad-skill-cli skill list
cad-skill-cli skill install --client codex     # 支持 codex / claude / agents
# 或指定自定义技能目录：
cad-skill-cli skill install --target .\my-skills
```

### 5. 快速开始示例

```powershell
# 1. 检查运行环境、内置规则与 AutoCAD 后端探测状态
cad-skill-cli status --json

# 2. 检查当前 Windows 活动 AutoCAD 文档与选区状态
cad-skill-cli cad active --json

# 3. 从活动 AutoCAD 当前选区导出端子表（也可改用 --input .\图纸.dwg / .dxf）
cad-skill-cli terminal export --from-active --output .\输出\端子表.xlsx

# 4. 汇总 KB 端子表 / 推导电缆表
cad-skill-cli terminal summary --input .\输出\端子表.xlsx --output .\输出\KB端子表.xlsx
cad-skill-cli cable derive --input .\输出\端子表.xlsx --output .\输出\电缆表.xlsx

# 5. 跨资料审图（输出 review-result.json 与离线 review-report.html）
cad-skill-cli review run --dxf .\图纸.dwg --excel .\输出\端子表.xlsx --output .\输出\审图报告

# 6. 初始化项目级自定义规则包（Markdown 格式，按 Builtin < Project < User 叠加）
cad-skill-cli rule init --target .\项目\.cadskills-rules --scope project
```

---

## 二、AutoCAD 离线插件（Windows x64，AutoCAD 2020 / 2026）

同一离线 EXE 内含 **AutoCAD 2020（R23.1）** 与 **AutoCAD 2026（R25.1）** 两套宿主组件与共享离线引擎，无需额外配置 Python。

> 说明：`v1.13.16` 为双版本测试包（未签名 `NotSigned`），已完成冻结引擎、双宿主编译与 AutoCAD 2020 隔离 Core Console 验收；AutoCAD 2020 与 2026 桌面端实机安装及界面交互操作待验收。

### 安装与升级

1. 保存当前图纸并**完全退出 AutoCAD**。
2. 从 [v1.13.16 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.16) 下载并**双击**离线安装包 `CadSkills-1.13.16-AutoCAD2020-2026-x64.exe`，按 Windows 提示授予管理员权限（安装至 `C:\Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle`）。
3. 重新启动 AutoCAD 并打开图纸，顶部菜单栏会自动加载 **CAD技能** 菜单。

> 如需排查加载问题，日志位于 `%LOCALAPPDATA%\CadSkills\startup.log`。

### 常用菜单入口

- **端子 / 电缆 / 接点转换与反绘**：在图纸中框选目标内容后，从 **CAD技能** 对应子菜单执行导出、汇总或反绘插入当前图纸（拖动放置带实时预览与碰撞重选）。
- **I/O 点表图**：**CAD技能 → I/O点表 → 选中接点图 -> 生成PLC点表图…**（命令 `CPS_PLC_POINT_TABLE`）。
- **跨资料审图与图面标注**：**CAD技能 → 校验…**（命令 `CPS_VALIDATE`），支持选中内容或当前图纸全部内容审图，输出离线 HTML 报告并可选将问题直接标注到 `CADSKILLS-审图问题` 图层。
