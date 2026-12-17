# CAD 命令配方

以下命令以已安装的 `cad-skill-cli` 为例。从源码运行时，在 `cad-skill-cli/` 目录把前缀换成 `python -B -m cli.main`。

## 端子反绘与交互落图

```powershell
cad-skill-cli terminal draw --input ".\端子表.xlsx" --output ".\端子图.dwg" --dry-run
cad-skill-cli terminal draw --input ".\端子表.xlsx" --output ".\端子图.dwg"
cad-skill-cli terminal summary --input ".\分柜.dwg" --output ".\KB 汇总.xlsx" --draw ".\KB 端子图.dwg"
cad-skill-cli cad place --input ".\端子图.dwg" --dry-run
cad-skill-cli cad place --input ".\端子图.dwg"
```

- 正式出图依赖 AutoCAD Core Console。检查回执的 `terminal_readback`、`warnings` 和 `missing_fonts`。输出 DXF 时保留同目录的 `.dxf.native.json`。
- 每排须有 5 至 70 行且为 5 的倍数。候选行允许出图并记录警告。只接受已确认行时加 `--strict-confirmed`，冲突或未配对的行会阻断。屏蔽状态缺失时绘制中性引出线。
- `--origin X,Y` 和 `--strip-step X,Y` 控制排布。默认原点为 `0,0`，排间步进为 `100,0`。用正数 `--scale` 整体缩放。
- 活动文档须处于空闲模型空间。默认 `pasteclip` 从源副本模型空间复制图元并提交粘贴命令。请同事在 AutoCAD 查看跟随鼠标的预览。即使目标位置已有图形，同事也可左键点放。`insert` 与 `insert --explode` 均只需左键点一次，也都支持非零 `--base-point`。DXF 及需要重设插入基点的 DWG 会由 Core Console 生成暂存 DWG。
- `terminal draw` 和 `terminal summary --draw` 单写 `--place` 时使用粘贴预览。省略 `--place` 时只生成文件。确认同事允许交互操作后再执行。分别从 `placement` 和 `drawing.placement` 取得 `placement_id`。同事左键点放后，用 `cad place-check --placement-id $placementId --require-placed` 核对。提交失败时从回执顶层读取 `placement_id` 和 `dispatch_state`，按下方恢复步骤处理。

## 接点计划出图和点放

接点工作簿可以是引入或引出。已有计划时从第二条开始。

```powershell
cad-skill-cli contact plan --input '.\接点表.xlsx' --output '.\输出\接点计划.json'
cad-skill-cli contact draw --plan '.\输出\接点计划.json' --output '.\输出\接点图.dwg' --place
```

收到 `awaiting_placement` 后，请同事在 AutoCAD 查看跟随鼠标的预览。左键点放，允许重叠。Esc 取消。用回执中的 `placement_id` 运行 `cad place-check --placement-id ID --require-placed` 核对本次放置。提交失败时保留回执中的状态与编号，先核对图面。

省略 `--place` 时只生成文件。选用 DXF 文件输出时可离线完成。已有经核对的图纸时，可用 `cad place --input '.\输出\接点图.dwg'` 点放。只有同事明确授权 MCP 直接写入时，才执行 MCP 分发清单。

## 分柜引入原理图反推控制柜引出

```powershell
$diag = Join-Path $env:TEMP ('cad-schematic-' + [guid]::NewGuid().ToString('N'))

# 读取 AutoCAD 当前选区前先核对 ready，保留原始快照
cad-skill-cli cad active --json
cad-skill-cli contact schematic-reverse --from-active selected --snapshot-out "$diag\原理图选区.dxf" `
  --output '.\输出\选区引出接点.xlsx' --evidence-out "$diag\选区取证.json"

# 预演离线 DXF。用布局规则计算默认每列行数，只返回 JSON
cad-skill-cli contact schematic-reverse --input '.\分柜原理图.dxf' --controller 1KB `
  --plan-out '.\输出\1KB引出计划.json' --dry-run

# 从 DXF 出表并保存计划与 MCP 分发清单。示例输入支持每列 14 行
cad-skill-cli contact schematic-reverse --input '.\分柜原理图.dxf' --controller 1KB `
  --output '.\输出\1KB引出接点.xlsx' --plan-out '.\输出\1KB引出计划.json' `
  --dispatch-out '.\输出\1KB分发清单.json' --rows-per-column 14 --evidence-out "$diag\DXF取证.json"

# 从磁盘 DWG 的只读副本出表、出图，经同事确认后启动交互落图
cad-skill-cli contact schematic-reverse --input '.\分柜原理图.dwg' --controller 1KB `
  --output '.\输出\DWG引出接点.xlsx' --draw '.\输出\1KB引出图.dwg' --place `
  --evidence-out "$diag\DWG取证.json"
```

- `--input` 接受明文 DXF、DWG，与 `--from-active` 互斥。活动读取默认当前选区，显式 `--from-active modelspace` 读取模型空间。原理图反推使用 DXF 或 DWG 几何，MCP 选区应先导成明文 DXF。DWG 读取、DWG 输出和活动图纸快照使用 AutoCAD Core Console。离线 DXF 输入并输出 DXF 可用独立 CLI 完成。
- `--output` 须为 `.xlsx`，正式执行必填。单柜自动选中，多柜须用 `--controller` 指定回执列出的柜号。`--plan-out` 与 `--dispatch-out` 均为 JSON 路径，分发清单须配合计划输出并会生成侧车。`--rows-per-column` 取当前布局支持的正整数，省略时使用默认容量。不支持的行数会阻断并列出可用值。用 `--overwrite` 显式覆盖符合路径保护的输出。
- `--draw` 支持 `.dxf` 或 `.dwg`，发布前逐行回读。每个状态格使用闭合矩形。连续同尺寸的格子在离线 DXF 中组成块行阵列，在 DWG 中组成可编辑的关联矩形阵列。合并格保留原跨度。状态文字仍可逐条编辑。DXF 与原生旁证一同交付。
- `--place` 必须配合 `--draw`。单写 `--place` 使用粘贴预览。选择交付 DXF 时也用原生 DWG 暂存。`--base-point` 可设置两种模式的基点，`--explode` 用于 `insert`。收到 `awaiting_placement` 后等待同事点放，再把回执的 `placement_id` 传给 `cad place-check --placement-id $placementId --require-placed`。
- `--dry-run` 只读离线 DXF，执行识别、控制柜选择及输出路径校验，按指定参数计算布局，结果写标准输出。正式执行的识别或业务回读阻断可用 `--evidence-out` 保存取证 JSON，回执给出 `failure_code` 和 `diagnostic_evidence`。
- 已确认分栏时按左栏逐行照录原文，忽略同一纵向区段右栏各角度的 TEXT 和 MTEXT。`200/5A`、`DC24V` 等左栏原文应保留，右栏的大类标题禁止拼接。缺行时用设备号和图面位置引导补选。[诊断示范](诊断汇报模板.md#原理图状态缺行示范)

## 活动 AutoCAD 诊断（cad active）

### 查询与状态枚举

```powershell
# 只读查询：进程、COM 挂接、活动文档、模型空间、命令状态与选区
cad-skill-cli cad active --json

# 要求 AutoCAD 正在运行；不满足时退出 2，errors[0] 同时带 state、hresult、com_error、process_running
cad-skill-cli cad active --json --require-running
```

`state` 覆盖以下八种取值。除下表标注的落图例外，`ready` 之外的任何一种都不得继续读活动选区或落图：

| `state` | 含义 | 现场处理 |
|---|---|---|
| `ready` | 进程、COM、活动文档、模型空间与选区都可用 | 可以继续 |
| `not_running` | 没有检测到 AutoCAD 进程，或 COM 里没有可挂接实例 | 请同事先打开 AutoCAD 和目标图纸 |
| `process_running_com_unavailable` | 进程在运行，但当前环境挂不上 COM | 看 `hresult` 与 `com_error`；用同一权限级别重开 AutoCAD、关闭模态弹窗，或换有权限的桌面会话 |
| `busy` | AutoCAD 正在执行命令或有弹窗 | 退出命令、关闭弹窗后重试 |
| `no_document` | 运行中的 AutoCAD 没有活动图纸 | 打开目标图纸 |
| `paperspace` | 活动图纸停在图纸空间 | 切换到模型空间 |
| `empty_selection` | 模型空间空闲，但当前未框选图元 | 读选区场景请同事框选后重试，不要改成整图；落图与显式 `--from-active modelspace`（要求模型空间非空）可直接继续 |
| `unsupported_platform` | 当前平台不是 Windows | 活动 AutoCAD 通道不可用，改用离线明文 DXF/DWG 输入 |

已有文件、计划或准备数据时，在空闲模型空间放置无需预先框选。`cad place`、`plc generate --place`、`terminal draw --place`、`terminal summary --draw … --place`、`contact draw --place` 和 `contact schematic-reverse --draw … --place` 均适用。此时 `empty_selection` 可以继续。输入来自当前选区时仍须先选中图元。明确指定 `--from-active modelspace` 的读图命令要求模型空间非空。`paperspace`、`busy`、`no_document` 或 COM 断联时必须停止读图和放置。

回执同时保留 `running`、`version`、`path`、`accoreconsole`、`document`、`busy`、`hresult`、`message`，并补充 `com_attached`、`process_running`、`process_count`、`process_ids`、`com_error`。`process_running_com_unavailable` 的典型形态：

```text
state=process_running_com_unavailable
process_running=true  process_count=1  com_attached=false
hresult=0x800401E3
com_error=…（原始 COM 异常文本，不折叠、不改写）
```

`process_running_com_unavailable` 常见于管理员与普通权限隔离、沙箱限制，或模态弹窗挡住运行对象表（ROT）。此时**严禁**去工作目录翻找现成的 `.dxf`/`.dwg`（例如之前生成的 `*_PLC点表_*.dxf`）顶替用户输入。

### HRESULT 排查口径

`hresult` 与 `com_error` 一律原样保留并转述，不再折叠成无上下文的 `running=false`。

| `hresult` | 常见含义 | 排查方向 |
|---|---|---|
| `0x800401E3` | `MK_E_UNAVAILABLE`：运行对象表里没有可用的 AutoCAD 实例 | 确认 AutoCAD 已完全启动、没停在启动画面或模态对话框；管理员/普通权限混用时用同一级别重开 |
| `0x800401F3` | `CO_E_CLASSSTRING`：ProgID 或类字符串无效 | 安装不完整或位数不匹配；修复安装，或改走离线 `--input` |
| `0x80040154` | `REGDB_E_CLASSNOTREG`：类未注册 | 同上；32/64 位注册不一致也会出现 |
| `0x80010001` | `RPC_E_CALL_REJECTED`：AutoCAD 拒绝调用（忙） | 退出正在执行的命令、关闭弹窗后重试 |
| `0x8001010A` | `RPC_E_SERVERCALL_RETRYLATER`：服务器忙 | 同上，等 AutoCAD 空闲后重试 |

前三种按“未挂接”处理（`running=false`、`com_attached=false`），后两种按忙处理（`busy=true`）。无论哪种，都先汇报 `state`、`hresult`、`com_error`，等同事处理。

## 通用交互落图与未决请求恢复

```powershell
# 1. 先确认活动图纸处于空闲模型空间
cad-skill-cli cad active --json

# 2. 预检：只校验输入和活动图纸就绪，不改剪贴板、不开图、不发命令
cad-skill-cli cad place --input ".\输出\已核对图纸.dxf" --dry-run

# 3. 按默认方式提交粘贴预览。其余两条仅用于指定块插入时
cad-skill-cli cad place --input ".\输出\已核对图纸.dxf"
cad-skill-cli cad place --input ".\输出\已核对图纸.dwg" --mode insert --base-point 120,45
cad-skill-cli cad place --input ".\输出\已核对图纸.dwg" --mode insert --explode

# 4. 把本次回执的 placement_id 存入 $placementId，在同事左键点放后核对
cad-skill-cli cad place-check --placement-id $placementId --require-placed
```

- `dry_run` 只做预检。`awaiting_placement` 表示尚未确认完成。提交成功时 `dispatch_state=submitted`。左键点放后，`placed` 与 `evidence_scope=placement` 表示本次新增对象仍然在图中，`new_entity_count` 是这些对象的数量。按 Esc 后返回 `cancelled`。
- 回执标识绑定原来打开的图纸。请在关闭图纸前核对。图纸切换、新增对象被撤销或记录缺失时，核对会报错。遇到等待或报错时，保留同一个标识并确认 AutoCAD 里的状态，再决定是否重新点放。
- `--require-placed` 让未确认落图的结果返回退出码 `2`。旧回执只有计数或编号基线时，`cad place-check` 最多返回 `unverified`。
- 提交被拒绝、超时或完成回执缺失时保存回执中的 `placement_id`。若 AutoCAD 仍在等待点选，请先完成点放或按 Esc。若同一张图已回到空闲模型空间，并且同事看过图面后明确确认可以结束该请求，再运行 `cad place-abandon --placement-id $placementId --confirm`。`recovery_state=abandoned` 表示已作废这个请求。`already_finished` 表示已有正式完成记录，或已依据原图补回正式记录。请用原编号再次核对。恢复不会删除图元或重新插入。

| `dispatch_state` | 此时的情况 |
|---|---|
| `not_submitted` | 请求在提交前结束。 |
| `rejected` | AutoCAD 拒绝了提交调用。 |
| `start_timeout` 或 `submission_unknown` | 等待超时或回执丢失，无法确认 AutoCAD 是否接受了请求。 |
| `started_unconfirmed` | AutoCAD 已启动本次点放，当前是否仍在等待点选尚未核实。 |
| `busy` | AutoCAD 当前正忙。 |
| `waiting_for_point` | 已有启动记录，AutoCAD 仍忙。请看 AutoCAD 命令行是否需要点选。 |
| `completion_missing` | 已有启动记录，AutoCAD 已空闲，缺少完成回执。 |
| `recovery_failed` | 无法核实原点放结果。若回执说明未决请求已结束，可查看图面再决定是否另行点放。 |

## PLC 点表流水线

先用 `plc prepare` 核对图上的接点和各柜点数。引入按本柜接收线圈归属，引出按本柜接点开关归属。设备号开头须有数字、`K.` 和设备名。例如 `02K.R1` 属于 02KB。只给模块供电的独立电源不占地址。真实接点即使标为“开关电源”或“备用”，也要保留设备号和状态原文。

多柜一起选就能分别出图。请去掉 `--module-prefix` 及其值，程序会自动按每柜设备号编号。每柜从首个地址开始，未用通道的设备号和状态留空。多柜只提交一次并排预览。只生成文件时，省略 `--place`。

### plc prepare：接点图转 PLC 点表

```powershell
# 预演：只校验输入、倍率与目标路径
cad-skill-cli plc prepare --from-active selected --output ".\输出\plc-prepared.json" --dry-run

# 从同事当前选区准备，同时留一份可复核快照
cad-skill-cli plc prepare --from-active selected --snapshot-out ".\诊断\选区快照.dxf" `
  --output ".\输出\plc-prepared.json" --response ".\诊断\plc-prepare.json"
if ($LASTEXITCODE -ne 0) { throw "请先检查本次点位诊断" }

# 从磁盘 DXF、DWG 或选区 JSON 准备，并显式指定倍率
cad-skill-cli plc prepare --input ".\图纸\接点图.dxf" --output ".\输出\plc-prepared.json" `
  --scale 100
```

| 参数 | 说明 |
|---|---|
| `--input <dxf\|dwg\|json>` | 离线输入，与 `--from-active` 二选一 |
| `--from-active [selected\|modelspace]` | 活动 AutoCAD 选区或模型空间；省略范围时按 `selected`。同事说“我选中的”时只能显式写 `selected` |
| `--snapshot-out <快照.dxf>` | 与 `--from-active` 配合，保留本次输入的 DXF 快照和旁证 |
| `--acad-console <path>` | 需要离线读取 DWG 或转换 DXF 时指定 Core Console |
| `--output <plc-prepared.json>` | 产物，`schema` 为 `cad-skills-plc-prepared-v1` |
| `--scale <float>` | 图纸倍率，`0.001..1000`；不传则按图面推断 |
| `--overwrite` | 允许覆盖既有 prepared JSON |
| `--dry-run` | 只预检，不写文件 |

成功时检查 `cabinets` 中各柜的 `cabinet`、`device_prefix`、`di_count` 和 `do_count`。`di_points`、`do_points` 与 `point_evidence` 保留逐点来源。多柜时 `suggested_prefix` 为空。`drawing_scale` 是点表的绘图倍率。

| 诊断字段 | 含义 | 是否阻断 |
|---|---|---|
| `ignored_non_plc_fields` | 非 PLC 必填字段（如 `wire_no`、`wire_no1`、`wire_no2`） | 否，只记录 |
| `occupied_slot_nearby_notices` | 本行已有确定的文字，其他候选与邻行冲突 | 否，只提醒 |
| `blocking_plc_findings` | 回路、设备号、状态或双触点的任一开关无法确认，或没有可绘制的接点 | 是，退出 `2` |

失败时先读 `errors[].message`。若 `blocking_plc_findings[].details` 有 `column` 和 `affected_rows`，逐行转述实际设备号、状态、接线方向和建议。设备号有歧义时列出候选。顶部说明有问题时查看 `observed_rows` 和 `unrecognized_semantics`。只有证据指出选区不完整时才建议补选。不要猜柜号或手改点位文件。

### plc generate：生成 PLC 点表图纸

按需要选择下面一种命令。每次使用新的回执文件名，避免读到之前的结果。

```powershell
# 从点位文件生成倍福点表
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --template becker_el `
  --output ".\输出\PLC点表.dxf" --response ".\诊断\plc-generate.json"

# 西门子 1P 和 32 路模块，可按需自定义 CPU 型号
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --template siemens_s7_1500_32di_32do `
  --cpu-model "1515-2 PN" --output ".\输出\西门子点表.dwg" --response ".\诊断\plc-generate.json"

# 混选时每个纯 DO 柜从 10P 开始。含 DI 的柜仍按原规则编号
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --template becker_el `
  --do-start-module 10 --output ".\输出\分柜点表.dxf" --response ".\诊断\分柜出图.json"

# 一键从选区准备并出图，同时保留 prepared JSON 和快照
cad-skill-cli plc generate --from-active selected --prepared-out ".\输出\plc-prepared.json" `
  --snapshot-out ".\诊断\选区快照.dxf" --scale 100 `
  --output ".\输出\PLC点表.dwg" --response ".\诊断\plc-generate.json"

# 出图并启动粘贴预览。同事左键放置或按 Esc 取消
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" `
  --output ".\输出\PLC点表.dxf" --place --base-point 0,0 --response ".\诊断\plc-generate.json"

# 预演：只校验模板、通道数与目标路径
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" `
  --output ".\输出\PLC点表.dxf" --dry-run
```

| 参数 | 说明 |
|---|---|
| `--prepared <plc-prepared.json>` | 复用 `plc prepare` 的结果，与 `--input` / `--from-active` 互斥 |
| `--input <dxf\|dwg\|json>` / `--from-active [selected\|modelspace]` | 一键模式，与 `--prepared` 二选一；`--from-active` 省略范围时按 `selected` |
| `--prepared-out <plc-prepared.json>` | 一键模式下另存 prepared JSON，不能与 `--prepared` 同用 |
| `--snapshot-out <快照.dxf>` | 只与 `--from-active` 配合保留输入快照 |
| `--template <name>` | `becker_el` 为默认倍福 16DI／16DO。西门子 S7-1500 32DI／32DO（40 针）使用 `siemens_s7_1500_32di_32do` |
| `--module-prefix <text>` | 仅限单柜自定义模块编号。多柜传入此参数会停止生成 |
| `--cpu-model` | CPU 型号。西门子默认 `1515-2 PN`，图面显示 `CPU 1515-2 PN`，输入型号即可 |
| `--power-model` | 倍福电源模块型号。西门子省略此参数 |
| `--do-start-module <1..999>` | 各纯 DO 柜的起始模块号，默认 `1`。混选时只对纯 DO 柜生效。所有柜均含 DI 时禁止指定 |
| `--di-module-name` / `--do-module-name` | DI 与 DO 模块型号，默认取模板 |
| `--di-channels` / `--do-channels` | 每个模块的通道数 |
| `--scale <float>` | 图纸倍率，`0.001..1000`，含 `100x` |
| `--output <out.dxf\|out.dwg>` | 产物；`.dxf` 输出同时发布同目录 `.dxf.native.json` |
| `--place [pasteclip\|insert]` | 单写 `--place` 使用粘贴预览，省略时只生成文件 |
| `--base-point X,Y[,Z]` | 落图基点，默认 `0,0,0` |
| `--explode` | 炸开插入，仅 `--place insert` 可用 |
| `--acad-console <path>` | 输出 DWG 或需要暂存时指定 Core Console |
| `--overwrite` / `--dry-run` | 覆盖既有产物 / 只预检 |

单柜的 `output` 指向图纸。多柜的 `output` 指向 `.cabinets.json` 清单，`cabinets[].output` 分别指向每张图纸。请将清单、全部图纸和每份 DXF 的 `.native.json` 旁证放在同一目录。请为 `--response`、`--snapshot-out` 和 `--prepared-out` 各选独立路径。指定 `--place` 并提交命令后，回执带 `placement_id` 和 `placement_state="awaiting_placement"`。

纯 DO 柜不画 CPU 或电源模块。首块 DO 从第一列顶端开始。西门子每列一块，倍福每列最多三块。请逐柜检查回执里的 `has_controller` 和 `do_start_module`。含 DI 柜的起始号字段为 `null`。

西门子含 DI 的柜只画一个 1P。第一个 DI 紧贴 1P 主框底边，并从 2P 开始编号。DO 接续编号。每只西门子 I/O 是一个块，内含针脚短线、接点或线圈符号、母线、连接点和状态框。DWG 的状态框在模块块内保留关联阵列。DXF 的状态框在模块块内保留四行块阵列。型号、模块号、地址、设备号和状态文字仍可单独编辑。

### plc verify：落图回读核验

```powershell
# 在本次实际生成命令后立刻检查结果。预演不写文件
if ($LASTEXITCODE -ne 0) { throw "请核对本次生成错误，保留错误中的点放编号" }
$draw = Get-Content -LiteralPath ".\诊断\plc-generate.json" -Raw -Encoding UTF8 | ConvertFrom-Json
if (-not $draw.success -or -not $draw.output) { throw "本次没有生成可核对的文件" }

# 只检查本次生成的文件，单柜和多柜用法相同
cad-skill-cli plc verify --generated $draw.output --input $draw.output

# 仅在使用 --place 且同事左键放置后，按本次编号核对新增对象
cad-skill-cli plc verify --generated $draw.output --placement-id $draw.placement_id

# 有独立的已落图副本时，也可以离线核对该副本
cad-skill-cli plc verify --generated $draw.output --input ".\输出\已落图.dxf"
```

| 参数 | 说明 |
|---|---|
| `--generated <plc.dxf\|plc.dwg\|*.cabinets.json>` | 必填，照用生成回执的 `output` |
| `--placement-id <ID>` | 本次点放回执的标识。AutoCAD 只导出本次新增对象及其依赖块。 |
| `--snapshot-out <快照.dxf>` | 仅活动核对可用，保留本次回读快照 |
| `--input <placed.dxf\|placed.dwg\|*.cabinets.json>` | 离线核对图纸或整组分柜文件。 |

整组核对会按生成时的原始点位重算柜数、次序和各柜点数。程序逐柜核对模块号、地址、设备、状态、绘图倍率及 DXF 旁证。清单或成员缺失时先找回完整文件。旧清单缺少原始点位时，用原点位文件重新生成整组。只核对其中一张图不能证明其他柜齐全。

单柜离线核对会检查已有的 DXF 旁证。若旁证与 DXF 不匹配，请找回原配文件。回执中 `reference_evidence=dxf_pair` 表示已核对参考图的配套旁证。`reference_evidence=drawing` 表示从图面读取参考值。同一份无旁证图纸自检时，整套连续改号仍可能符合模板。要核对出图时的起始号，请将原生成文件作为 `--generated`，将待查副本作为 `--input`。也可核对生成回执与核验回执中的 `do_start_module`。

一张图可以包含多张独立点表。请用完整的历史点表核对旧图。含 CPU 点表里的 DO 部分不能单独充当纯 DO 点表。无 CPU 的西门子图必须保留 D100 和 D101 线号，模块内对应的电源端子文字区应留空。

`--generated` 必须是本次点放的原生成文件。核对会检查对应模板、图层、字体、模块布局和逐项几何。旧版西门子原生成图会按旧图的模块和阵列结构核对。旧编号只接受 `--from-active selected --before-handseed HEX`，核对明确选中的内容。使用 `--from-active modelspace --before-handseed HEX` 会在读图前被拒绝。旧回执只能证明几何匹配，`evidence_scope` 为 `legacy`。

本次点放记录缺失时，请同事只选中要复核的点表。先用 `cad snapshot --scope selected --output FILE.dxf` 保存选区，再用 `plc verify --generated ORIGINAL --input FILE.dxf` 核对几何。此时请将结果记为离线几何核对。

点放状态与退出码

| `placement_state` | `verified` | 退出码 | 含义与处理 |
|---|---|---|---|
| `awaiting_placement` | `False` | `2` | 还没点放或命令未结束；等同事左键点放后重跑 |
| `cancelled` | `False` | `2` | 本次点放已取消，确认图纸现状后可重新发起。 |
| `abandoned` | `False` | `2` | 本次未决请求已结束。 |
| `readback_mismatch` | `False` | `2` | 清单、文件或新增对象核对失败，按本次回执检查 |
| `readback_verified` | `True` | `0` | 当前范围内的核对通过，还需查看 `evidence_scope` |

只有同时出现 `readback_verified` 和 `evidence_scope=placement` 才能说“本次已落图”。`evidence_scope=legacy` 只证明选区匹配。`evidence_scope=files` 只证明离线文件通过核对。核验支持 `pasteclip` 与 `insert --explode` 的顶层实体，以及 `insert` 保留的外层块引用。
