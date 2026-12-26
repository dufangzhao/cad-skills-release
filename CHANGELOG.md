# 更新记录与历史版本归档（CHANGELOG）

本文件汇总 **CAD Skill CLI（含内置 AI Skill）** 与 **AutoCAD 离线插件** 的完整版本演进与历史归档校验清单。所有已归档安装包均托管于本仓库 [GitHub Releases](https://github.com/dufangzhao/cad-skills-release/releases)。

- **当前最新 CLI + Skill**：[`cli-v1.1.11`](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.11)
- **当前最新 AutoCAD 离线插件**：[`v1.13.26`](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.26)

---

## 一、CAD Skill CLI + 内置 AI Skill

| 版本 | 形态 | 核心变更 | Release |
|---|---|---|---|
| **`cli-v1.1.11`** | Windows x64 EXE / Wheel / Scoop / Skill | 端子图左侧出头公共母线兼容、MCP `measured_fields` / 关联 DXF 校验强化、四通道一致 | [cli-v1.1.11](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.11) |
| **`cli-v1.1.10`** | Windows x64 EXE / Wheel / Scoop / Skill | 多柜端子浮点 Z 漂移共面精度（DXF/MCP 统一）、西门子 32DO 连续母线 | [cli-v1.1.10](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.10) |
| **`cli-v1.1.9`** | Windows x64 EXE / Wheel / Scoop / Skill | 接点矩形格阵列绘制与识别、纯 DO 起始模块号、点表预览与核对 | [cli-v1.1.9](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.9) |
| **`cli-v1.1.2`** | Windows x64 EXE / Wheel / Scoop / Skill | 全链路关系化识别对齐（端子 / 电缆 / 接点 / PLC / 跨表审图） | [cli-v1.1.2](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.2) |
| **`cli-v1.1.1`** | Windows x64 EXE / Wheel / Scoop / Skill | 交互落图（cad place / place-check）、原生渲染、端子反绘与独立 PLC 域 | [cli-v1.1.1](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.1) |
| **`cli-v1.1.0`** | Windows x64 EXE / Wheel / Scoop / Skill | 原生 AutoCAD COM 活动选区 + Core Console 离线 DWG 双后端 | [cli-v1.1.0](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.1.0) |
| **`cli-v1.0.0`** | Windows x64 EXE / Wheel / Scoop / Skill | 首个独立白盒 CLI + 内置 AI Skill 分发版 | [cli-v1.0.0](https://github.com/dufangzhao/cad-skills-release/releases/tag/cli-v1.0.0) |

### `cli-v1.1.11` — 端子图左侧出头公共母线兼容与 MCP 校验强化（2026-12-26）

- **端子图左侧出头公共母线兼容（如 `17D.1PZ` / `17D.2PZ`）**：支持端子排左侧竖向公共母线向上、向下或双向伸出并指向排外共面可见标识的通用拓扑识别与短接分组（支持单/多线共用标识、`TEXT`/`MTEXT` 换行旋转、缩放、镜像、英制单位及浮点 Z 微漂移，不硬编码特定柜号或后缀）。残缺接线与异常排处理遵循既定契约：单独读取断臂 DXF 时退出 `3`、移除受影响短接组并将对应端子标为待确认；关联 DXF 与 MCP 快照不一致时退出 `2` 并停止写出 Excel；缺柜号异常排被跳过后其连线和标识不误归给相邻排。
- **MCP 通道与选区哈希强化**：精简 MCP 快照自动补读关联 DXF 的实心圆点与文字排版几何，四通道业务工作表逐格一致；严格校验 `measured_fields` 占位坐标（覆盖 `TEXT`/`ATTRIB`/`ATTDEF`/`MTEXT`）；关联 DXF 多段线闭合态、圆、圆弧或图纸单位变化时自动使旧 `--override` 失效；统一 `probe inspect`/`nearby` 与端子/电缆/接点/PLC 全命令的 `source_sha256` 口径。

| 文件 | SHA-256 |
|---|---|
| `cad_skill_cli-1.1.11-py3-none-any.whl` | `87903ef39024435648240de1dcadc349e3c32f91a09062175da591ce6551858c` |
| `cad_skill_cli-1.1.11.tar.gz` | `bfb461a2468a3eae845157f61e47d731e73f70dc108c44b9ce9de654428fa6a6` |
| `cad-skill-cli-1.1.11-win-x64.exe` | `856b50381877c10683a3b6957581ca0240249864757029ae95d414e572fec2a9` |
| `cad-skill-cli.json` | `f26c362f2667e59e98076cf8378a0bbf19e7be06bd171cba5dd15a70f881f9f5` |
| `CadSkillCLI-1.1.11-Magpie-Skills-win-x64.zip` | `422a671fc0f713dddd0f287522eda352acda523768d48167db776b525f1ee78a` |

### `cli-v1.1.10` — 多柜端子共面精度与西门子 32DO 连续母线（2026-12-19）

- **多柜端子图浮点 Z 漂移共面判定（DXF 与 MCP 双通道一致）**：统一以 `1e-8 mm` 物理高度容差按图纸单位（含精确英制 `25.4 mm/in`）和块实际 Z 缩放倍率换算，彻底解耦平面 XY 精度与高度 Z 精度；修复大坐标多柜选区因个别端子排块带约 `1e-11 mm` 浮点 Z 尾数引起的漏识别与相邻柜引出线跨框冲突；对真实跨平面高差（`>= 1e-5 mm`）、跨平面引出线竖线/阶梯线及极大 Z 精度不足继续严格拦截，不误拦无关高 Z 分格框，也不放宽 XY 断口。
- **MCP 几何保真**：MCP 入口无损保留多段线各顶点原始 Z 坐标，消除顶点顺序差异；完整重建实心 `HATCH` 圆点并校验边界闭合性，残缺或未闭合边界按证据不足显式拒绝。
- **西门子 32DO 连续供电母线**：更新内置 `32DO-西门子.dwg`、`.dxf` 与 `module-assets.json`，补齐第 1 组到第 2 组供电母线连线，四组供电母线全长贯通。

| 文件 | SHA-256 |
|---|---|
| `cad_skill_cli-1.1.10-py3-none-any.whl` | `1c4bf7596213667b123325829479db8c36804a05a7da84b1b614f6975197ef5c` |
| `cad_skill_cli-1.1.10.tar.gz` | `f5a0f34b3e0c71dcf5f220e91a2dca2caf47e74ca443997e69ed432e23eceeb7` |
| `cad-skill-cli-1.1.10-win-x64.exe` | `fadea0a78fa4e29e173a3d025ab8cad8fda54d1641d56ffde58abada507a6382` |
| `cad-skill-cli.json` | `8c29ebc4c679550505b1649a21a33bbe0a0dc66c34527562d967f77f431f01ea` |
| `CadSkillCLI-1.1.10-Magpie-Skills-win-x64.zip` | `d296da72c913565b0cc03033ee0a945f4d159112fcaa79d07fb855efaa2f97ef` |

### `cli-v1.1.9` — 引出接点识别、纯 DO 点表与预览放置

**同版本修订**　绘制引入、引出接点图时，每个状态格都是一个闭合矩形。同一列里连续且大小相同的格子组成阵列。合并格保留原来的跨度，已有图纸保持原样。手动增减阵列行数只会改变格子数量。请同步核对文字、线号和接线。独立 CLI 离线生成 DXF 时使用矩形块行阵列。需要在 AutoCAD 里编辑关联阵列时，请生成 DWG。

**同版本修订**　现在可以读取用矩形阵列绘制的引出接点表。状态格和目标柜框分别绘制、沿边拼接时，程序按实际接线和格线归属提取接点。公共端保留在接点表中，不占用输出地址。

如果一个柜只有数字输出（DO），西门子和倍福都会把第一块 DO 模块画在左上角。图中省去 CPU，倍福的电源模块也一并省去。默认从 1P 开始编号。改成 10P 后，后面的模块依次为 11P、12P。模块号的变化不影响 Y 地址。

在 `plc generate` 命令后加 `--do-start-module 10` 即可从 10P 开始。起始号可以填 1 到 999 之间的整数。所有柜都含 DI 时，请省略这个参数。

一次选中多个柜时，起始号只对纯 DO 柜生效。含数字输入（DI）的柜保留原来的控制器和编号。

端子图按实际格线、端口、引出线和短接关系读表。核对接点与端子时，会保留原柜号、设备号和线号，区分不同图面上的同号端子排。

从分柜原理图生成引出接点时，程序沿实际接线查找开关和线号，并按格线确定状态文字。分支线号互相冲突时，先核对原图再出表。

程序根据控制柜的接收线圈或接点开关及其实际接线识别点位。设备号以数字加 K 和英文句点开头，例如 2K. 对应 2KB，10K. 对应 10KB。一次选中多个控制柜时，程序按柜分别生成点表。每柜独立编排模块号和 X／Y 地址。

读取接点时，程序会核对线圈、引线、连接点、母线和状态格之间的关系。仅给 I/O 模块供电的开关电源不计入 DI 或 DO，也不会占用地址。

遇到接线不完整或归属不明确的情况，提示会列出能从图中确认的列、设备号和检查位置。单选独立供电回路时，程序会提示没有可绘制的接点。

西门子和倍福点表都保留所有 X/Y 地址。未接入信号的通道不填写设备号和状态，不自动编写 BS 或 B 系列继电器号。原图明确标出的设备号和“备用”状态照原文保留。

西门子 32DI 的正极母线标为 D101，第 20、40 针标为 D100。32DO 第 19、39 针标为 D101，第 20、40 针标为 D100。其他针位保持原样。新增线号在块外，可单独编辑。请按项目实际供电图核对线号。

引入接点图支持多列重复标注“控制电源”。程序按每一列顶部的实际接线识别首列。续列可以带一行“控制电源”，也可以直接从接点开始。电源行不会占用 PLC 地址，电源行下方的第一条接点会保留。

含 DI 的西门子点表从 1P 控制器主框的底边开始排列所有 DI、DO 模块。后续各列与第一列的 DI 顶边对齐。模块编号、地址、设备号和状态文字随模块一起移动。原有图纸不自动改动。

西门子型号与 32 Digital 说明的中心距由 2 mm 增加到 2.5 mm。字高保持 2 mm。2 倍图纸的中心距为 5 mm。下载时请核对本页所列的新校验值。

#### 西门子点表和接点绘图

- 含 DI 的西门子 S7-1500 点表只画一个 1P，默认显示 `CPU 1515-2 PN`，无需填写电源型号。第一个输入模块从 2P 开始。
- 每只 32 路模块的短线、符号、母线、红点和四组状态框都在同一个块中。型号、位号、地址、设备号和状态文字可单独修改。
- 按接线和实际状态格识别引入接点。支持“微型断路器”表头。接点 Excel 可通过 `contact plan` 和 `contact draw` 生成图纸。
- 清理了内置 DWG 模板的保存者信息和旧打印设备配置。插入模板时保留目标图纸的页面设置。

#### 在 AutoCAD 里放置

单写 `--place` 会启动粘贴预览。用户左键放置，按 Esc 取消。允许重叠。请保留返回的 `placement_id`，点放后按编号核对本次新增对象。旧版 PLC 核对须显式选择 `--from-active selected`，只能确认选中图形的几何匹配。

| 文件 | SHA-256 |
|---|---|
| `cad_skill_cli-1.1.9-py3-none-any.whl` | `c3f15c890d7d4df6465f4bfae2a28136a27d94fd1d1f8fded5d8015c0d632820` |
| `cad_skill_cli-1.1.9.tar.gz` | `6f8c5cf094cf886902322269b5f69a4e8b0f00647f59fddcb2e02d36f4e44ada` |
| `cad-skill-cli-1.1.9-win-x64.exe` | `001659b670e229fc99df9e24f4a6d9e9740c69774c4410abf9adac7c9fadc142` |
| `cad-skill-cli.json` | `23f684aa8e5f6d33cab7d8c252f41cc80f8fe2fa401a2b0fc45888096e9d5d38` |
| `CadSkillCLI-1.1.9-Magpie-Skills-win-x64.zip` | `6f2ea51fa13c25a903421f8a4d70771aa255ffa1a5450110b50275f8a752a074` |

### `cli-v1.1.2` — 全链路关系化识别对齐（端子 / 电缆 / 接点 / PLC / 跨表审图）

- 同步端子、电缆、接点、PLC 点表与跨表审图的关系化几何与拓扑识别，隔离跨平面误投、阻断双编号/歧义认领。
- 补齐端子/电缆表头与合并格解析、原生行 ID 串联校验及审图自动发现三态（not_detected / incomplete / detected）。
- 提供 Windows x64 单文件 EXE、Python Wheel、源码包与指向公开分发仓库的 Scoop 清单。

SHA-256：
- `cad-skill-cli-1.1.2-win-x64.exe`: `e01a5a3f5f6acb26a21125c3c4e286dadb8cab06f7ee27c9cc36ebcb41c95d33`
- `cad_skill_cli-1.1.2-py3-none-any.whl`: `00e03bee1a7eb14ba2d0c81c491f2cabb7c1b5464d3a110551ba4057f39209cd`
- `cad_skill_cli-1.1.2.tar.gz`: `39503e9d60e0c5502543e4f9292e54afc34ee006cf1e0cb7702d70bc2030ce20`
- `cad-skill-cli.json`: `d0532802fc87a7306250555f2f787af870ed6f4bff3fc7013e57ba3979178451`

### `cli-v1.1.1` — 交互落图（cad place / place-check）、原生渲染、端子反绘与独立 PLC 域

- 新增 cad place / place-check 交互落图与核验、原生图形渲染器、端子图反绘（terminal summary --draw）及独立 plc 点表域。
- 强化活动 AutoCAD COM 诊断、ACL 安全临时目录与 Wblock 导出隔离，更新 cad-assistant / cad-rule-maintainer 硬停点与命令手册。

SHA-256：
- `cad-skill-cli-1.1.1-win-x64.exe`: `a6664daa99c2fd0f66f6523ff0a932cdae853195bbd12ecc87fbb9f254462540`
- `cad_skill_cli-1.1.1-py3-none-any.whl`: `27eee5b7d9c79a6e4ec6b7b93d3e625f6fb7ca34d79f2837ab1a4ac65fd6a367`
- `cad-skill-cli.json`: `e25f74d4244f7d98bbeb38bae4f072c838e7a4c320e52c5ab52ff877f7e4c32`

### `cli-v1.1.0` — 原生 AutoCAD COM 活动选区 + Core Console 离线 DWG 双后端

- 新增 Windows 活动 AutoCAD COM 原生读取与 AutoCAD Core Console 无头 DWG 读写后端，支持免 MCP 直接读图与回读。

### `cli-v1.0.0` — 首个独立白盒 CLI + 内置 AI Skill 分发版

- 独立分发 Python Wheel、源码包、Windows x64 单文件 EXE、Scoop 清单及内置 cad-assistant / cad-rule-maintainer Skill。
- 支持外部 Markdown 规则包、状态探测（status）、dry-run 预演、端子/电缆/接点/跨表审图与联动变更命令。

SHA-256：
- `cad-skill-cli-1.0.0-win-x64.exe`: `1fc543d4412103a4fc2f045f431058c0baff517baca098f4fa0701fc13c22667`
- `cad_skill_cli-1.0.0-py3-none-any.whl`: `680747a94529a3bdc356d2569337806fb2ebd47cb36aaa12d0e77f8717fbcf9f`
- `cad_skill_cli-1.0.0.tar.gz`: `f6b88680c62b90522095a2bdbf3bb7295cf1c68fdb028fff9b51bdb2ecf4e664`
- `cad-skill-cli.json`: `9c44cd71d052eedfb2b50e881a18395d960a3e9fad92d1ba097dd3bd2f84d268`

---

## 二、AutoCAD 离线插件（历史安装包总表）

| 版本 | 适用版本 | 交付形态 | 主产物文件 | 大小（MB） | SHA-256（前 16 位） | Release |
|---|---|---|---|---:|---|---|
| **`v1.13.26`** | AutoCAD 2020 / 2026 | Windows x64 双版本离线 EXE | `CadSkills-1.13.26-AutoCAD2020-2026-x64.exe` | 47.70 | `7b50c642a2c655be…` | [v1.13.26](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.26) |
| **`v1.13.25`** | AutoCAD 2020 / 2026 | Windows x64 双版本离线 EXE | `CadSkills-1.13.25-AutoCAD2020-2026-x64.exe` | 47.70 | `9aa4bcffbb405a74…` | [v1.13.25](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.25) |
| **`v1.13.24`** | AutoCAD 2020 / 2026 | Windows x64 离线 EXE | `CadSkills-1.13.24-AutoCAD2020-2026-x64.exe` | 47.69 | `ec35ecde8b15600d…` | [v1.13.24](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.24) |
| **`v1.13.17`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.17-AutoCAD2020-2026-x64.exe` | 47.42 | `f2185b70cb51850f…` | [v1.13.17](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.17) |
| **`v1.13.16`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.16-AutoCAD2020-2026-x64.exe` | 47.33 | `967b4b8b032cd830…` | [v1.13.16](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.16) |
| **`v1.13.15`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.15-AutoCAD2020-2026-x64.exe` | 47.32 | `7084a7190c4332f5…` | [v1.13.15](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.15) |
| **`v1.13.14`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.14-AutoCAD2020-2026-x64.exe` | 47.26 | `f661fd8eb6de13a6…` | [v1.13.14](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.14) |
| **`v1.13.13`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.13-AutoCAD2020-2026-x64.exe` | 47.27 | `7a009e1f7faa95e3…` | [v1.13.13](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.13) |
| **`v1.13.12`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.12-AutoCAD2020-2026-x64.exe` | 47.25 | `d5ce60381cd8f764…` | [v1.13.12](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.12) |
| **`v1.13.11`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.11-AutoCAD2020-2026-x64.exe` | 47.25 | `1cc4b881c2b88e01…` | [v1.13.11](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.11) |
| **`v1.13.10`** | AutoCAD 2020 / 2026 | 双版本离线 EXE（AutoCAD 2020 + 2026） | `CadSkills-1.13.10-AutoCAD2020-2026-x64.exe` | 47.25 | `817e22a5046d5eb0…` | [v1.13.10](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.10) |
| **`v1.13.9`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.9-autocad2020-distribution.zip` | 46.16 | `a0bfafa2fd68ea51…` | [v1.13.9](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.9) |
| **`v1.13.7`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.7-autocad2020-distribution.zip` | 30.23 | `e4ee8b788444a435…` | [v1.13.7](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.7) |
| **`v1.13.6`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.6-autocad2020-distribution.zip` | 30.21 | `893db7d2d13bf997…` | [v1.13.6](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.6) |
| **`v1.13.5`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.5-autocad2020-distribution.zip` | 30.21 | `3a63401077efa59a…` | [v1.13.5](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.5) |
| **`v1.13.4`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.4-autocad2020-distribution.zip` | 30.21 | `55b8340700072340…` | [v1.13.4](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.4) |
| **`v1.13.3`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.3-autocad2020-distribution.zip` | 30.21 | `ed3850583291f9d9…` | [v1.13.3](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.3) |
| **`v1.13.2`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.2-autocad2020-distribution.zip` | 30.21 | `77b86ae9d5b8661b…` | [v1.13.2](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.2) |
| **`v1.13.1`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.1-autocad2020-distribution.zip` | 30.21 | `53b317f0ae2a8502…` | [v1.13.1](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.1) |
| **`v1.13.0`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.13.0-autocad2020-distribution.zip` | 30.03 | `9b503abf9613e3a6…` | [v1.13.0](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.0) |
| **`v1.12.2`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.12.2-autocad2020-distribution.zip` | 30.01 | `d42de42d22ce06f6…` | [v1.12.2](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.2) |
| **`v1.12.1`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.12.1-autocad2020-distribution.zip` | 30.00 | `d5e367687ab40939…` | [v1.12.1](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.1) |
| **`v1.12.0`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.12.0-autocad2020-distribution.zip` | 29.98 | `baeadb9fac5f0f1f…` | [v1.12.0](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.0) |
| **`v1.11.5`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.11.5-autocad2020-distribution.zip` | 29.94 | `3c58e7c1501d8f78…` | [v1.11.5](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.5) |
| **`v1.11.4`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.11.4-autocad2020-distribution.zip` | 29.94 | `75c971dc57305744…` | [v1.11.4](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.4) |
| **`v1.11.3`** | AutoCAD 2020 | AutoCAD 2020 MSI 分发 ZIP | `cad-skills-1.11.3-autocad2020-distribution.zip` | 29.93 | `4d34c9ac5a6b48ee…` | [v1.11.3](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.3) |
| **`v1.11.2`** | AutoCAD 2020 | AutoCAD 2020 离线 Bundle ZIP | `cad-skills-1.11.2-autocad2020-complete.zip` | 39.59 | `9b849edc3a67dd5a…` | [v1.11.2](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.2) |
| **`v1.10.2`** | AutoCAD 2020 | AutoCAD 2020 离线 Bundle ZIP | `cad-skills-1.10.2-autocad2020.zip` | 39.55 | `0bb6e42c172fa955…` | [v1.10.2](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.10.2) |

### 各版本变更说明与完整 SHA-256

#### `v1.13.26` — 端子图左侧出头公共母线兼容（2026-12-26）

- 兼容端子排左侧竖向公共母线向上、向下或双向伸出并指向排外共面可见标识的通用拓扑识别与短接分组（如 `17D.1PZ` / `17D.2PZ` 多线共用标识，支持 `TEXT`/`MTEXT` 换行与旋转、缩放/镜像/英制与浮点 Z 微漂移，不硬编码特定柜号或后缀）。
- 严格保留残缺断臂、孤立红点、裸出头、跨面/隔断线与跨排共享报错拦截，以及缺柜号异常排跳过防误归属；无桥接与传统闭合桥接不触发文字包围盒计算，性能无回退。
- 两套宿主组件（AutoCAD 2020 R23.1 / AutoCAD 2026 R25.1）版本升级至 `1.13.26.0`，支持从 `1.13.25` 及更早版本自动升级。
- [下载 CadSkills-1.13.26-AutoCAD2020-2026-x64.exe](https://github.com/dufangzhao/cad-skills-release/releases/download/v1.13.26/CadSkills-1.13.26-AutoCAD2020-2026-x64.exe)（50,020,367 字节）。安装程序未签名。SHA-256 为 `7b50c642a2c655bea1f9b39c1fbed588d974d30ba08dd585404f5f374ae91649`。

#### `v1.13.25` — 多柜端子共面精度与西门子 32DO 连续母线（2026-12-19）

- 修复大坐标多柜端子图因个别端子排块插入点带极微小浮点 Z 漂移（约 `1e-11 mm`）导致的端子漏识别与相邻柜引出线穿框冲突；统一 `1e-8 mm` 物理共面容差并按图纸单位和块实际 Z 缩放换算，彻底解耦 XY 与 Z 精度，对真实跨平面高差与极大 Z 精度不足保持严格拦截。
- 更新内置 `32DO-西门子` 模块图块，补齐第 1 组到第 2 组供电母线连线，四组供电母线全长贯通。
- 两套宿主组件（AutoCAD 2020 R23.1 / AutoCAD 2026 R25.1）版本升级至 `1.13.25.0`，支持从 `1.13.24` 及更早版本自动升级。
- [下载 CadSkills-1.13.25-AutoCAD2020-2026-x64.exe](https://github.com/dufangzhao/cad-skills-release/releases/download/v1.13.25/CadSkills-1.13.25-AutoCAD2020-2026-x64.exe)（50,017,005 字节）。安装程序未签名。SHA-256 为 `9aa4bcffbb405a7489a95483186a717c1177b9c045c8b7d53f89c62230de2a42`。

#### `v1.13.24` — 引出接点识别、纯 DO 点表与鼠标预览

**同版本修订**　绘制引入、引出接点图时，每个状态格都是一个闭合矩形。同一列里连续且大小相同的格子组成阵列。合并格保留原来的跨度，已有图纸保持原样。手动增减阵列行数只会改变格子数量。请同步核对文字、线号和接线。在 AutoCAD 中选中连续的状态格，可以编辑关联矩形阵列。

使用插件将分柜引出接点转为控制柜引入接点时，程序先根据目标柜栏确定转换范围。明确去往非控制柜的回路不参与本次转换。目标不清或控制柜回路接线不完整时，请按提示核对原图。普通引出接点导表仍检查所选的接点。

**同版本修订**　现在可以读取用矩形阵列绘制的引出接点表。状态格和目标柜框分别绘制、沿边拼接时，程序按实际接线和格线归属提取接点。公共端保留在接点表中，不占用输出地址。

如果一个柜只有数字输出（DO），西门子和倍福都会把第一块 DO 模块画在左上角。图中省去 CPU，倍福的电源模块也一并省去。默认从 1P 开始编号。改成 10P 后，后面的模块依次为 11P、12P。模块号的变化不影响 Y 地址。

在绘图选项里将「DO 起始模块号」填为 10 即可从 10P 开始。可填 1 到 999 之间的整数。每次新建点表时默认填 1。

一次选中多个柜时，起始号只对纯 DO 柜生效。含数字输入（DI）的柜保留原来的控制器和编号。

端子图按实际格线、端口、引出线和短接关系读表。核对接点与端子时，会保留原柜号、设备号和线号，区分不同图面上的同号端子排。

从分柜原理图生成引出接点时，程序沿实际接线查找开关和线号，并按格线确定状态文字。分支线号互相冲突时，先核对原图再出表。

程序根据控制柜的接收线圈或接点开关及其实际接线识别点位。设备号以数字加 K 和英文句点开头，例如 2K. 对应 2KB，10K. 对应 10KB。一次选中多个控制柜时，程序按柜分别生成点表。每柜独立编排模块号和 X／Y 地址。

读取接点时，程序会核对线圈、引线、连接点、母线和状态格之间的关系。仅给 I/O 模块供电的开关电源不计入 DI 或 DO，也不会占用地址。

遇到接线不完整或归属不明确的情况，提示会列出能从图中确认的列、设备号和检查位置。单选独立供电回路时，程序会提示没有可绘制的接点。

西门子和倍福点表都保留所有 X/Y 地址。未接入信号的通道不填写设备号和状态，不自动编写 BS 或 B 系列继电器号。原图明确标出的设备号和“备用”状态照原文保留。

西门子 32DI 的正极母线标为 D101，第 20、40 针标为 D100。32DO 第 19、39 针标为 D101，第 20、40 针标为 D100。其他针位保持原样。新增线号在块外，可单独编辑。请按项目实际供电图核对线号。

引入接点图支持多列重复标注“控制电源”。程序按每一列顶部的实际接线识别首列。续列可以带一行“控制电源”，也可以直接从接点开始。电源行不会占用 PLC 地址，电源行下方的第一条接点会保留。

含 DI 的西门子点表从 1P 控制器主框的底边开始排列所有 DI、DO 模块。后续各列与第一列的 DI 顶边对齐。模块编号、地址、设备号和状态文字随模块一起移动。原有图纸不自动改动。

西门子型号与 32 Digital 说明的中心距由 2 mm 增加到 2.5 mm。字高保持 2 mm。2 倍图纸的中心距为 5 mm。下载时请核对本页所列的新校验值。

- 含 DI 的西门子 S7-1500 点表使用单独的 1P，默认显示 `CPU 1515-2 PN`。无需填写电源型号。第一只 I/O 模块从 2P 开始。
- 32 路模块将端点、信号符号、母线、红点和四组八格状态框放在一个块内。每一路的地址、设备号和状态文字可独立修改。
- 引入接点按实际接线和状态格识别。表头支持“微型断路器”。当同一格出现多个候选时，问题清单会提供定位信息。
- 在当前图中放置时显示跟随鼠标的预览。左键确认，Esc 取消。允许重叠。放置不再逐个读取已有图元。
- 控制电缆表按“钢管”合并表头区分电缆长度和钢管长度，导回 Excel 时分别写入对应列。
- 接点绘制脚本和知识文档不再依赖构建机器的用户目录。显式配置的工具路径仍然优先。
- 清理了内置 DWG 模板的保存者信息和旧打印设备配置。插入模板时保留目标图纸的页面设置。
- [下载 CadSkills-1.13.24-AutoCAD2020-2026-x64.exe](https://github.com/dufangzhao/cad-skills-release/releases/download/v1.13.24/CadSkills-1.13.24-AutoCAD2020-2026-x64.exe)（50,008,239 字节）。安装程序未签名。SHA-256 为 `ec35ecde8b15600d0d3fb2ec4b32dbd02baa33467150989ce45f3a6110a49ccc`。

#### `v1.13.17` — 全插件关系化识别升级与按物理端子排分组图面标注

- 原理图转引出接点按引线托线与柜号文字承载关系识别目标柜，优先报告归属冲突，支持拆段拼接图框。
- 端子与电缆按端口和导线几何挂接，合并同位叠字，识别拆段/旋转/多行表头电缆网格并核验连通性。
- 接点与 PLC 校验引入状态串格、引出 QC 等距候选、反查表头歧义，统一反向 OCS→WCS 对齐并隔离跨平面证据。
- 跨图审图区分无候选/残缺/已读三态并逐排隔离故障；图面标注按物理端子排合并同类问题、重名双排独立标注。
- 归档产物：`CadSkills-1.13.17-AutoCAD2020-2026-x64.exe`（49,724,389 字节，SHA-256：`f2185b70cb51850f1aa2ac4b22c45575dd3226604c41a10c1090d868cae14f83`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.17)

#### `v1.13.16` — 插入拖动实时预览（DrawJig）、碰撞原地重选、左上角基点与 I/O 点表菜单

- I/O 点表各列末模块竖向母线缩短至与外框底边齐平（1× 为 108.8 mm），插入基点统一为内容左上角 (0, 0)。
- 新增 DrawJig 拖动实时虚拟预览（含外围参考框与各图层原色），落点碰撞仅命令行提示、无需退出即可重选空白点。
- 子菜单「点表」更名为「I/O点表」，升级时自动迁移清理旧子菜单。
- 归档产物：`CadSkills-1.13.16-AutoCAD2020-2026-x64.exe`（49,631,855 字节，SHA-256：`967b4b8b032cd83053caed4d694ceb125e90efd18a0be9c04cfd110b0846fc8d`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.16)

#### `v1.13.15` — 倍福 16DI/16DO PLC 点表图、控制柜引出重名审图与 0–100% 单调进度

- 新增倍福 16DI/16DO PLC 点表图生成命令 CPS_PLC_POINT_TABLE（支持 1×/2× 倍率、备用续编与跨行重名标色）。
- 新增控制柜引出接点图跨行继电器重名审图规则 CONTACT_RELAY_DUPLICATE 及单侧品红下划线图面标注。
- 全插件进度窗口升级为 0–100% 单调确定式进度条与简明中文步骤提示。
- 归档产物：`CadSkills-1.13.15-AutoCAD2020-2026-x64.exe`（49,615,735 字节，SHA-256：`7084a7190c4332f501d4e3b6c483a8891519d170c061f1f66a9ecd4e31434bc1`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.15)

#### `v1.13.14` — 审图标注对端未对应按端子排合并与开发基线

- 对端端子未对应时只列出受影响端子，同一端子排的同类问题合并显示（如 4DB/1X端子37 38 39 40）。
- 沿用 1.13.13 图面审图标注按列排版、框外续排及实际处理阶段/数量进度提示。
- 归档产物：`CadSkills-1.13.14-AutoCAD2020-2026-x64.exe`（49,560,813 字节，SHA-256：`f661fd8eb6de13a6029bfff2fa769ac8163a7918d2ad74308966271d356536b3`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.14)

#### `v1.13.13` — 图面审图标注按列排版、框外续排与实际处理数量进度

- 图面审图标注改为分图留白按列排布，框内排满后自动续排至框外附近留白，重复审图完整替换旧标注块。
- 进度窗口实时显示端子排/电缆表等实际已处理数量与总量。
- 归档产物：`CadSkills-1.13.13-AutoCAD2020-2026-x64.exe`（49,562,105 字节，SHA-256：`7a009e1f7faa95e3f484b360fc080ba9f75d584271e0403f5c14e97d7398957c`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.13)

#### `v1.13.12` — 端子图转 Excel 与审图端子表导出性能优化

- 显著提升端子图转 Excel 与跨图审图中的端子表导出速度（185 行实样冻结引擎耗时由 37.4s 降至 13.5s）。
- 归档产物：`CadSkills-1.13.12-AutoCAD2020-2026-x64.exe`（49,550,135 字节，SHA-256：`d5ce60381cd8f76453d5debb0fd5a0604e6e8ab6eadd9eb15ac9c105b1720be1`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.12)

#### `v1.13.11` — 图内审图标注精简单行排版与每分图单一大标题

- 图内审图标注省略圆括号及括号内说明，每条问题正文单行显示，每张分图只显示一次大标题并保留差异字符高亮。
- 归档产物：`CadSkills-1.13.11-AutoCAD2020-2026-x64.exe`（49,544,913 字节，SHA-256：`1cc4b881c2b88e01fdda266c897010f0cb942e57726c562f2e5b5e20e2b2dfaa`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.11)

#### `v1.13.10` — 首个 AutoCAD 2020 + 2026 双宿主离线 EXE 安装包

- 统一为单个 Windows x64 离线 EXE（内嵌 MSI），同时包含 AutoCAD 2020（R23.1）与 AutoCAD 2026（R25.1）宿主与共享离线引擎。
- AutoCAD 2026 宿主改用 System.Text.Json 读写图纸快照。
- 归档产物：`CadSkills-1.13.10-AutoCAD2020-2026-x64.exe`（49,545,667 字节，SHA-256：`817e22a5046d5eb07e0181b087af24dc57a141eac2c4ce613257b77f4632bc3f`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.10)

#### `v1.13.9` — 审图问题写入图纸分级分组与差异字符高亮

- 审图问题写入 CADSKILLS-审图问题 图层，分为对照问题和本身问题两级并按类型分组。
- 对照问题两侧位置与原值用 ↔ 并列，仅高亮差异字符；本身问题按端子排合并列出端子号。
- 归档产物：`cad-skills-1.13.9-autocad2020-distribution.zip`（48,405,094 字节，SHA-256：`a0bfafa2fd68ea51cd0108c48a2b15c6101bf6cd85ab03855906b56a3bbc6930`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.9)

#### `v1.13.7` — 端子错误按柜号/排/行定位与辅助基线块混选修复

- 端子编号与网格异常改为按柜号、端子排、总行数和物理行定位，并保存端子图问题清单与结构化诊断 JSON。
- 修复辅助基线块误判为端子排的问题；混选按实际状态框限定纵向文字范围，排除远处无关同 X 线段。
- 归档产物：`cad-skills-1.13.7-autocad2020-distribution.zip`（31,698,924 字节，SHA-256：`e4ee8b788444a435c7bc64c6308139179a076b62135fec529db4e87dfe57770a`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.7)

#### `v1.13.6` — 近等倍率归并修复与五柜整图多区域完整读取

- 同方向、相同归属与结构证据的近等倍率按残差归并并保留见证；修正孤立文字横向距离计算并保留全部已确认多柜区域。
- 归档产物：`cad-skills-1.13.6-autocad2020-distribution.zip`（31,682,085 字节，SHA-256：`893db7d2d13bf997c425e20e89bcefeaee8275d578fd72e877217957319b81e0`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.6)

#### `v1.13.5` — 精简界面弹窗文案与隐藏空核对提示

- 删除空识别提示与重复流程说明，正常完成仅呈现核心计数，有具体核对项或错误时才展开详情。
- 归档产物：`cad-skills-1.13.5-autocad2020-distribution.zip`（31,677,612 字节，SHA-256：`3a63401077efa59a85a53d672f803a7c4e64c228ef296c428b457498c2c284ed`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.5)

#### `v1.13.4` — 原理图混选默认跳过无可识别控制接点的边界框

- 原理图混选以实际识别到的控制接点为入口，不含控制接点的测量引出边界默认跳过，不再仅因外柜标注阻断转换。
- 归档产物：`cad-skills-1.13.4-autocad2020-distribution.zip`（31,676,678 字节，SHA-256：`55b834070007234063c89a240ce4b1014b38a2e1cb284e9dfd6c6e99baf82fde`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.4)

#### `v1.13.3` — 紧凑进度条与进度窗口收口优化

- 进度条改为 12px 固定高度细条，进度窗口按内容紧凑收口，通过 100%/150%/200% 缩放检查。
- 归档产物：`cad-skills-1.13.3-autocad2020-distribution.zip`（31,678,774 字节，SHA-256：`ed3850583291f9d9f223fefd5ec7cc8e2de44156b088f331b401458ea032c974`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.3)

#### `v1.13.2` — 修正末尾中点引出行的公共端母线多余尾段

- 引出图电路末尾为纯中点抽头行时，公共端竖母线停在最后实际接入行，不再向下多画多余尾段。
- 归档产物：`cad-skills-1.13.2-autocad2020-distribution.zip`（31,676,640 字节，SHA-256：`77b86ae9d5b8661be732813d4057956006a959176bb8dc858e7a79d8d2f7aad0`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.2)

#### `v1.13.1` — 安装前检测运行中 AutoCAD 并给出明确退出提示

- 接入 WiX 原生进程状态检测（只读不杀进程），AutoCAD 运行时在修改文件前明确提示保存并退出，避免通用 1722 报错。
- 归档产物：`cad-skills-1.13.1-autocad2020-distribution.zip`（31,673,869 字节，SHA-256：`53b317f0ae2a850290a7717ea6ce703a3f2f64d292e37640cf4f91c064fa2514`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.1)

#### `v1.13.0` — 交错接点槽位、整柜分列排版与统一精简弹窗体系

- 原理图反向导出按引入规范排序合柜、单接点槽位交错；引出绘图按整柜分列默认靠近 57 行，不拆分同柜。
- 统一插件全部自有 WinForms 弹窗字体、间距、按钮与折叠详情层级。
- 归档产物：`cad-skills-1.13.0-autocad2020-distribution.zip`（31,492,427 字节，SHA-256：`9b503abf9613e3a637d14bd358f0c52e405b7110c24c33efa865807a38cf922b`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.13.0)

#### `v1.12.2` — 生产混杂选区目标筛选（允许连同图框说明框选）

- 选区支持包含图框、标题栏、说明与参考图；结合设备号、柜号引线与上下文筛选目标框并留存排除证据。
- 归档产物：`cad-skills-1.12.2-autocad2020-distribution.zip`（31,468,209 字节，SHA-256：`d42de42d22ce06f6d87e8b1b1d75d9d7604f069d90141acd5cf4bc3d93db68d3`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.2)

#### `v1.12.1` — 多分柜实测与接点端口沿真实导线首遇取号

- 所有原理图线号改为从实际接点端口沿真实导线 Dijkstra 路径首遇取号，支持双接点支路与中点抽头。
- 归档产物：`cad-skills-1.12.1-autocad2020-distribution.zip`（31,455,720 字节，SHA-256：`d5e367687ab40939962aa9ee5b07fc1f709ea3f00682a4a2b795235ede552474`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.1)

#### `v1.12.0` — 新增分柜引入接点原理图反向生成控制柜引出接点

- 新增命令 CPS_CONTACT_SCHEMATIC_REVERSE，从外部接点框与导线拓扑生成控制柜引出 Excel 与图纸，保留状态原文。
- 归档产物：`cad-skills-1.12.0-autocad2020-distribution.zip`（31,433,804 字节，SHA-256：`baeadb9fac5f0f1f03d417edbeba4bafc4845b4f9ce02641f6cc969f58b9520a`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.12.0)

#### `v1.11.5` — 自定义容量连续分列与来源柜跨列图面取证

- 自定义每列行数时支持跨旧工作表连续重排；来源柜优先取同组相邻列图面标注，黄框开口与推断备注解耦。
- 归档产物：`cad-skills-1.11.5-autocad2020-distribution.zip`（31,390,558 字节，SHA-256：`3c58e7c1501d8f78c486272b25e44220295a4786b4fde3414d13ce98e24ff8ac`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.5)

#### `v1.11.4` — 接点绘图每列最大行数可配（3–200）与短列按内容收口

- 接点绘图选项新增每列最大行数（3–200，默认 37 并按技能记忆），短尾列按实际内容绘制收口。
- 归档产物：`cad-skills-1.11.4-autocad2020-distribution.zip`（31,391,245 字节，SHA-256：`75c971dc573057444f50a36d204a75befb3511c62f021f0de3fe38208665ae6c`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.4)

#### `v1.11.3` — 首个 Windows Installer MSI 标准安装与菜单加载自动恢复

- 提供标准 MSI 安装至 Program Files\Autodesk\ApplicationPlugins\CadSkills.bundle，支持全量 SHA-256 校验、旧版备份回滚及菜单启动重试恢复。
- 归档产物：`cad-skills-1.11.3-autocad2020-distribution.zip`（31,384,199 字节，SHA-256：`4d34c9ac5a6b48ee7a89266bebfea175d457eec613e5e2bc7984309579cd9103`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.3)

#### `v1.11.2` — 常闭按钮镜像画法识别与不限接点类型的显式跨行串联

- 修复分柜引出图镜像常闭按钮漏识别，解耦显式跨行串联与接点类型（支持常开/常闭/常闭按钮），并新增串联拓扑回读验收。
- 归档产物：`cad-skills-1.11.2-autocad2020-complete.zip`（41,510,616 字节，SHA-256：`9b849edc3a67dd5a2b8fb32c70ace2f23441483060d662ca8d4831a2cb1a554c`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.11.2)

#### `v1.10.2` — 同控制柜引出↔引入控制反馈审查路径

- 新增同控制柜引出接点图↔引入接点图 control_feedback 功能对应审查路径，并修正原生组合文字对齐锚点读取。
- 归档产物：`cad-skills-1.10.2-autocad2020.zip`（41,472,381 字节，SHA-256：`0bb6e42c172fa9552256b3349ecab8581b8def1b7be62897fcef882bda6cdbf1`）· [下载页](https://github.com/dufangzhao/cad-skills-release/releases/tag/v1.10.2)

### 更早版本演进摘要（无独立归档包）

- **`v1.13.8`**：审图问题首次支持写回分图留白至 `CADSKILLS-审图问题` 图层（该能力在 `v1.13.9` 完成分级分组与差异高亮并打包分发）。
- **`v1.11.1`**：修复「分柜引出接点 → 控制柜引入接点」微断行共用负母线回读校验，统一分柜表工作表与所属柜命名规则。
- **`v1.11.0`**：新增「选中分柜引出接点 -> 控制柜引入接点」（`CPS_CONTACT_REVERSE`）完整反向生成链路。
- **`v1.10.4` / `v1.10.3`**：精简报告中文行列定位；修复仅选控制柜引入/引出图时 `1K→1KB` 归属门槛。
- **`v1.9.5`–`v1.9.12`**：完成跨资料审图核心规则（分柜引出与 KB 引入兼容、多倍率独立读取、控制柜聚合工作簿、范围外缺失默认隐藏开关及精简差异呈现）。
