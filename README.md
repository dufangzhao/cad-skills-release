# CAD 电气设计助手（安装与分发）

面向电气制图与审图的双形态工具分发仓库，覆盖端子图、电缆表、接点图、I/O 点表、跨图联动变更与跨资料审图。**插件、CLI 与 Skill 可按需单装，也可全部共存。**

| 组件 | 适用场景 | 当前版本 | 下载 / 位置 |
|---|---|---|---|
| **CAD Skill CLI** | 命令行与 AI Agent 调用（支持活动 AutoCAD、磁盘 DWG、MCP JSON、DXF、Excel；含关系化识别、通用落图、端子反绘与 PLC 点表） | **`cli-v1.1.11`** | [cli-v1.1.11 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.11) |
| **内置 AI Skill** | `cad-assistant`（总控排障与硬停点）+ `cad-rule-maintainer`（规则维护） | **`cli-v1.1.11`** | 随 CLI 内置 · [`skills/`](skills/) |
| **AutoCAD 离线插件** | AutoCAD 2020 / 2026 顶部「CAD技能」纯离线菜单（Windows x64） | **`v1.13.26`** | [v1.13.26 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.26) |

---

## 本次更新（插件 `v1.13.26` / CLI `cli-v1.1.11`，2026-12-26）

- **端子图左侧出头公共母线兼容（如 `17D.1PZ` / `17D.2PZ`）**：插件与 CLI 双端同步支持端子排左侧竖向公共母线向上、向下或双向伸出排体，并指向排外可见共面标识的通用拓扑识别与短接分组（支持多线共用标识、`TEXT` / `MTEXT` 换行与旋转、图块缩放/镜像、英制单位及 `~1e-11 mm` 浮点 Z 微漂移，不硬编码特定柜号或后缀）。残缺接线与异常排隔离保持严格边界：插件端对断臂/孤立红点/裸出头/跨面/隔断线/跨排共享直接报错阻断导出；CLI 端在单独读取断臂 DXF 时退出 `3`、移除异常短接组并将受影响端子标为待确认，而在关联 DXF 与 MCP 快照不一致时退出 `2` 并停止写出 Excel；缺柜号异常排被跳过后其连线和标识不误归给相邻排；无桥接及传统闭合桥接零性能回退。
- **CLI MCP 证据校验与四通道一致性强化**：精简 MCP 快照自动补读关联 DXF 实心圆点与文字排版几何，插件与 CLI 离线 DXF / 完整 MCP / 精简 MCP + 关联 DXF 四通道结果逐格一致；按 `measured_fields` 严格校验 `TEXT` / `ATTRIB` / `ATTDEF` / `MTEXT` 占位坐标；关联 DXF 多段线闭合态、圆、圆弧或图纸单位变化时自动使旧 `--override` 失效；统一 `probe inspect` / `nearby` 与全业务命令的 `source_sha256` 计算口径。

## 上版更新（插件 `v1.13.25` / CLI `cli-v1.1.10`，2026-12-19）

- **多柜端子图浮点 Z 漂移共面识别修复**：修复同时框选多个大坐标柜体时，因个别端子排块插入点带有 AutoCAD 极微小浮点 Z 尾数（约 `1e-11 mm`）导致该柜端子漏识别或相邻柜引出线跨框冲突的问题。插件与 CLI 双端统一采用 `1e-8 mm` 物理共面容差，并按图纸单位（含精确英制 `25.4 mm/in`）和块实际 Z 缩放换算，彻底解耦平面 XY 精度与高度 Z 精度；真实跨平面高差（如 `>= 1e-5 mm`）、跨面引出线竖线/阶梯线以及极大 Z 精度不足继续严格拦截，不放宽 XY 断口。CLI MCP 通道同步无损保留多段线各顶点原始 Z 坐标，并重建与校验实心 `HATCH` 闭合边界。
- **西门子 32DO 模块连续供电母线**：更新双端内置 `32DO-西门子` 图块，补齐第 1 组到第 2 组供电母线之间的连续连线，四组供电母线全长贯通，原有针脚与文字位置不变。

## 接点图矩形格阵列

绘制引入、引出接点图时，每个状态格都是一个闭合矩形。同一列里连续且大小相同的格子组成阵列。合并格保留原来的跨度，已有图纸保持原样。手动增减阵列行数只会改变格子数量。请同步核对文字、线号和接线。在 AutoCAD 中选中连续的状态格，可以编辑关联矩形阵列。独立 CLI 离线生成 DXF 时使用矩形块行阵列。需要在 AutoCAD 里编辑关联阵列时，请生成 DWG。

使用插件将分柜引出接点转为控制柜引入接点时，程序先根据目标柜栏确定转换范围。明确去往非控制柜的回路不参与本次转换。目标不清或控制柜回路接线不完整时，请按提示核对原图。普通引出接点导表仍检查所选的接点。

用 CLI 的 `contact reverse` 命令转换已有 Excel 表前，请核对每条信号的“目标柜”。内置规则只转换明确标为 KB 控制柜的信号。目标柜留空的行会被跳过。

PLC 点表继续使用原来的模块图块和状态栏。

## 引出接点识别与纯 DO 点表

现在可以读取用矩形阵列绘制的引出接点表。状态格和目标柜框分别绘制、沿边拼接时，程序按实际接线和格线归属提取接点。公共端保留在接点表中，不占用输出地址。如果程序提示某列接线不完整，请核对提示中的设备，并将开关两侧的导线和对应状态格一起框选。

如果一个柜只有数字输出（DO），西门子和倍福都会把第一块 DO 模块画在左上角。图中省去 CPU，倍福的电源模块也一并省去。默认从 1P 开始编号。改成 10P 后，后面的模块依次为 11P、12P。模块号的变化不影响 Y 地址。

在插件的「DO 起始模块号」里填写数字，或在 CLI 的 `plc generate` 命令后加 `--do-start-module 10`。起始号可以填 1 到 999 之间的整数。所有柜都含 DI 时，请省略这个参数。

一次选中多个柜时，起始号只对纯 DO 柜生效。含数字输入（DI）的柜保留原来的控制器和编号。

核对模块编号时，请保留出图时生成的点表和配套文件。离线核对时，`--generated` 使用生成回执中 `output` 指向的点表图纸或分柜清单。`--input` 使用待核对的图纸或清单。单独一份没有配套记录的图纸可以检查编号是否连续，无法证明出图时填写的起始号。

## 接点、端子与点表的读取规则

端子图按实际格线、端口、引出线和短接关系读表。核对接点与端子时，会保留原柜号、设备号和线号，区分不同图面上的同号端子排。

从分柜原理图生成引出接点时，程序沿实际接线查找开关和线号，并按格线确定状态文字。分支线号互相冲突时，先核对原图再出表。

程序根据控制柜的接收线圈或接点开关及其实际接线识别点位。设备号以数字加 K 和英文句点开头，例如 2K. 对应 2KB，10K. 对应 10KB。一次选中多个控制柜时，程序按柜分别生成点表。每柜独立编排模块号和 X／Y 地址。

读取接点时，程序会核对线圈、引线、连接点、母线和状态格之间的关系。仅给 I/O 模块供电的开关电源不计入 DI 或 DO，也不会占用地址。

遇到接线不完整或归属不明确的情况，提示会列出能从图中确认的列、设备号和检查位置。单选独立供电回路时，程序会提示没有可绘制的接点。

西门子和倍福点表都保留所有 X/Y 地址。未接入信号的通道不填写设备号和状态，不自动编写 BS 或 B 系列继电器号。原图明确标出的设备号和“备用”状态照原文保留。

西门子 32DI 的正极母线标为 D101，第 20、40 针标为 D100。32DO 第 19、39 针标为 D101，第 20、40 针标为 D100。其他针位保持原样。新增线号在块外，可单独编辑。请按项目实际供电图核对线号。

引入接点图支持多列重复标注“控制电源”。程序按每一列顶部的实际接线识别首列。续列可以带一行“控制电源”，也可以直接从接点开始。电源行不会占用 PLC 地址，电源行下方的第一条接点会保留。

含 DI 的西门子点表从 1P 控制器主框的底边开始排列所有 DI、DO 模块。后续各列与第一列的 DI 顶边对齐。模块编号、地址、设备号和状态文字随模块一起移动。原有图纸不自动改动。

标准倍率下，型号和 32 Digital 说明的中心距为 2.5 mm。字体和字高保持原样。核对本次更新时，请检查下载页的 SHA-256 和新生成的点表。

## 升级方法（`v1.13.26` / `cli-v1.1.11`）

- **插件**　保存图纸并完全退出 AutoCAD，直接运行 [v1.13.26 离线安装包](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.26) 即可从 `1.13.25` 及更早版本自动升级。
- **单文件 CLI**　重新运行下方的一键脚本，或下载新的 `cad-skill-cli-1.1.11-win-x64.exe` 覆盖旧 EXE。
- **uv 安装的 CLI**　下载最新 wheel 并核对文件散列，在该文件夹内运行：

~~~powershell
uv tool install --python 3.12 --force --reinstall-package cad-skill-cli .\cad_skill_cli-1.1.11-py3-none-any.whl
~~~

## 让 AI 客户端协助安装

本仓库根目录已内置面向 AI Agent 的标准安装手册 [**AGENTS.md**](AGENTS.md) 与标准 [**skills/**](skills/) 目录。使用任何带终端的 AI 客户端（Codex、Claude Code、Cursor、Windsurf、OpenCode、Antigravity、DSH 等），直接复制下面一句话发给它即可：

**全套配置（AutoCAD 插件 + CLI + Skill）：**
```text
请阅读 https://github.com/dufangzhao/cad-skills-release 的 README.md 和 AGENTS.md，按里面的步骤帮我安装并验证 CAD Skill CLI、内置 Skill 和 AutoCAD 离线插件，完成后用中文汇报结果。
```

**只装 CLI + Skill（不装 AutoCAD 插件）：**
```text
请阅读 https://github.com/dufangzhao/cad-skills-release 的 README.md 和 AGENTS.md，帮我安装并验证 CAD Skill CLI 和内置 Skill（暂不安装 AutoCAD 插件），完成后用中文汇报结果。
```

> **仅导入 Skill（支持标准 GitHub Skill 导入的客户端）**：本仓库 `skills/` 下同步提供 `cad-assistant` 与 `cad-rule-maintainer`，支持 `npx skills add dufangzhao/cad-skills-release` 或直接在客户端填写本仓库链接导入。（注意：导入 Skill 后仍需安装 `cad-skill-cli` 才能执行读图/审图命令。）

---

## 一、CAD Skill CLI 与 Skill（手动一行安装）

升级前请先备份自行修改过的技能。旧版 CLI 1.1.8 已暂停下载。请使用最新 1.1.11（自 1.1.9 起已清理内置图纸的保存者信息和旧打印设备配置，并修复了 Windows PowerShell 5.1 首次安装时因字体警告中断的问题）。

### 方式 A：Windows 一键脚本（免 Python / 免 `uv` / 免 Git）

打开 **PowerShell** 粘贴以下任意一行：

```powershell
# 只装 CLI + 自动配置 AI Skill（无需管理员权限，不改 AutoCAD 插件）：
irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex

# 同时下载并拉起 AutoCAD 2020/2026 离线插件安装向导（请先保存并退出 AutoCAD）：
$env:CAD_SKILL_CLI_WITH_PLUGIN='1'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
```

**Skill 自动配置说明**：
- 默认会自动检测并写入本机**已存在**的 **`~/.codex`**、**`~/.claude`**、**`~/.cursor`**、**`~/.dsh`** 目录。
- 如果检测到 `skills` 目录为**软链接 / 目录联接**（如 Magpie 统一托管），脚本会自动 **`[SKIP]`** 跳过，不破坏现有软链接。
- 如需显式指定客户端或自定义目录（含尚未初始化的目录），可配合环境变量：
  ```powershell
  # 指定内置客户端（支持 codex / claude / agents，逗号分隔）：
  $env:CAD_SKILL_CLI_SKILL_CLIENT='codex'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex

  # 指定自定义技能目录（如 Magpie 真实库目录，多目录用 ; 分隔）：
  $env:CAD_SKILL_CLI_SKILL_TARGET="$env:USERPROFILE\.config\magpie\library\skills"; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex

  # 复用本地已下载的单文件 EXE（免重复下载）：
  $env:CAD_SKILL_CLI_LOCAL_EXE='.\cad-skill-cli-1.1.11-win-x64.exe'; irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex
  ```

### 方式 B：已装 `uv` 或 `Scoop`（下载更快）

> 注意：`uv` / `Scoop` 只安装 CLI，需**紧接着执行第二行** `cad-skill-cli skill install` 配置 Skill。

```powershell
# uv（推荐，包体约 1 MB；升级加 --force）：
uv tool install --python 3.12 https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.11/cad_skill_cli-1.1.11-py3-none-any.whl
cad-skill-cli skill install --client codex --overwrite    # 或 claude / agents / --target <你的skills目录>

# Scoop（免 Python）：
scoop install https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.11/cad-skill-cli.json
cad-skill-cli skill install --client codex --overwrite
```

### 方式 C：离线手动下载

从 [cli-v1.1.11 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.11) 下载：

- [Windows 便携包，含 CLI 和两项 Magpie 技能](https://github.com/dufangzhao/cad-skills-release/releases/download/cli-v1.1.11/CadSkillCLI-1.1.11-Magpie-Skills-win-x64.zip)。完整解压后打开 `CLI-1.1.11/使用说明.txt`。命令行程序未签名，请先核对 `SHA256SUMS.txt`。
- **单文件 EXE**（`cad-skill-cli-1.1.11-win-x64.exe`）：
  > **注意**：这是**命令行可执行程序，不是双击安装向导**。请勿直接双击（不带参数运行会输出 `the following arguments are required: domain`）。请在 PowerShell 中带参数运行，或通过上方 `install.ps1` 自动配置全局命令。
  ```powershell
  .\cad-skill-cli-1.1.11-win-x64.exe --help
  .\cad-skill-cli-1.1.11-win-x64.exe status --json
  ```
- **Wheel**（`cad_skill_cli-1.1.11-py3-none-any.whl`，需 Python 3.12+）：
  ```powershell
  uv tool install .\cad_skill_cli-1.1.11-py3-none-any.whl
  cad-skill-cli skill install --client codex --overwrite
  ```

---

## 二、AutoCAD 离线插件（Windows x64，AutoCAD 2020 / 2026）

同一离线 EXE 内含 **AutoCAD 2020（R23.1）** 与 **AutoCAD 2026（R25.1）** 两套宿主组件与共享离线引擎，无需额外配置 Python。

> [下载 1.13.26 离线安装包](https://github.com/dufangzhao/cad-skills-release/releases/download/v1.13.26/CadSkills-1.13.26-AutoCAD2020-2026-x64.exe) · [SHA256.txt](https://github.com/dufangzhao/cad-skills-release/releases/download/v1.13.26/SHA256.txt)
>
> 安装程序未签名。两版组件均已编译并通过冻结引擎重放与包内校验。AutoCAD 2026 原生运行与两版桌面交互待现场验证。

### 安装与升级

1. 保存当前图纸并**完全退出 AutoCAD**。
2. 从 [v1.13.26 Release](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.26) 下载并**双击** `CadSkills-1.13.26-AutoCAD2020-2026-x64.exe`，按 Windows 提示授予管理员权限（安装或自动升级至 `C:\Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle`）。
3. 重新启动 AutoCAD 并打开图纸，顶部菜单栏自动显示 **CAD技能** 菜单（排障日志：`%LOCALAPPDATA%\CadSkills\startup.log`）。

### 常用菜单入口

- **端子 / 电缆 / 接点转换与反绘**：框选目标内容后，从 **CAD技能** 对应子菜单导出、汇总或反绘插入当前图纸。预览随鼠标移动，左键确认，Esc 取消。允许重叠，请自行判断放置位置。
- **I/O 点表图**：**CAD技能 → I/O点表 → 选中接点图 -> 生成PLC点表图…**（命令 `CPS_PLC_POINT_TABLE`）。含 DI 的西门子点表从 2P 开始画输入模块。纯 DO 点表默认从 1P 开始。每只模块的固定图形可整体选中，地址和状态文字可以单独编辑。
- **跨资料审图与图面标注**：**CAD技能 → 校验…**（命令 `CPS_VALIDATE`），输出离线 HTML 报告并可选将问题标注到 `CADSKILLS-审图问题` 图层。

---

## 三、装完怎么用、升级与卸载

### 常用中文提问示例（搭配 AI 客户端）
- “帮我检查当前打开的 AutoCAD 选区，把框选的端子图导出成 Excel。”
- “根据这份分柜端子表汇总 KB 端子表、反绘动态块端子图并准备落图预览。”
- “根据我当前框选的接点图生成 PLC 点表图，落图后做一次回读核验。”
- “把这几张 DWG 图纸和端子/电缆 Excel 做一次跨表审图，生成离线 HTML 报告。”

### 常用命令行示例

以下示例按任务分别执行。含 DI 的西门子点表默认显示 `CPU 1515-2 PN`，无需填写电源型号。每只模块的母线和状态框都在块内。省略生成命令的 `--place` 时只写文件。点放允许重叠。核对点表时请确认结果同时包含 `readback_verified` 与 `evidence_scope=placement`。

```powershell
cad-skill-cli status --json
cad-skill-cli cad active --json
cad-skill-cli terminal export --from-active --output .\输出\端子表.xlsx
cad-skill-cli terminal summary --input .\输出\端子表.xlsx --output .\输出\KB端子表.xlsx --draw .\输出\KB端子图.dwg
# 在 AutoCAD 选中接点图后，执行下面三行。
cad-skill-cli plc prepare --from-active selected --output .\输出\plc-prepared.json
$placement = cad-skill-cli plc generate --prepared .\输出\plc-prepared.json --template siemens_s7_1500_32di_32do --output .\输出\PLC点表.dxf --place | ConvertFrom-Json
$placement

# 收到 awaiting_placement 后切回 AutoCAD。看预览，左键放置或按 Esc 取消。
# 点放完成后单独运行下一行。仅核对本次新增的对象。
cad-skill-cli plc verify --generated $placement.output --placement-id $placement.placement_id

# 已有图纸也可以直接预览。请在上一次点放结束后再执行。
$placed = cad-skill-cli cad place --input .\输出\KB端子图.dwg | ConvertFrom-Json
# 等待左键放置后再核对。
cad-skill-cli cad place-check --placement-id $placed.placement_id --require-placed

cad-skill-cli cable derive --input .\输出\端子表.xlsx --output .\输出\电缆表.xlsx
cad-skill-cli review run --dxf .\图纸.dwg --excel .\输出\端子表.xlsx --output .\输出\审图报告
cad-skill-cli rule init --target .\项目\.cadskills-rules --scope project
```

### 升级与卸载
- **升级 CLI + Skill**：重新执行同一行 `irm https://raw.githubusercontent.com/dufangzhao/cad-skills-release/main/install.ps1 | iex`（若用 `uv`，追加 `--force` 并重跑 `skill install --overwrite`）。
- **卸载 CLI**：先保留自己的资料和备份。删除 `%LOCALAPPDATA%\CadSkillCli\bin\cad-skill-cli.exe` 后，从用户 `PATH` 移除该 bin 目录（若用 `uv`：`uv tool uninstall cad-skill-cli`）；Skill 直接删对应客户端 `skills` 目录下的 `cad-assistant` 和 `cad-rule-maintainer`。
- **卸载 AutoCAD 插件**：在 Windows「设置 → 应用 → 已安装的应用」中卸载 **CAD Skills**（卸载前先退出 AutoCAD）。

---

## 四、历史版本归档与更新记录

- **完整更新记录与 SHA-256 校验总表**：见 [**CHANGELOG.md**](CHANGELOG.md)，包含 AutoCAD 离线插件（`v1.13.26` 回溯至 `v1.10.2` 及早期 `1.9.x` 演进）与 CAD Skill CLI（`cli-v1.1.11` 至 `cli-v1.0.0`）的完整变更说明。
- **所有历史安装包下载**：见 [GitHub Releases](https://github.com/dufangzhao/cad-skills-release/releases)：
  - `v1.13.26`、`v1.13.25`、`v1.13.24` 和 `v1.13.10`–`v1.13.17`：Windows x64 双版本离线 EXE（AutoCAD 2020 + 2026）与 `SHA256.txt`。
  - `v1.11.3`–`v1.13.9`：AutoCAD 2020 历史 MSI 分发 ZIP（含 `CadSkills-*-x64.msi`、`SHA256.txt`、安装与本版说明）。
  - `v1.10.2`、`v1.11.2`：早期 AutoCAD 2020 离线 Bundle ZIP。
  - `cli-v1.0.0`–`cli-v1.1.11`：独立 CLI 单文件 EXE、Wheel、Scoop 清单与 `SHA256SUMS.txt`。
