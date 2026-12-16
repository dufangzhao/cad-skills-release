---
name: cad-assistant
description: 用独立 CAD Skill CLI 原生读取活动 AutoCAD 或磁盘 DWG，处理端子、电缆、接点图提取、分柜原理图反推引出、PLC 点表、交互落图、联动变更和跨表审图。也支持 MCP 选区 JSON、DXF 和 Excel。COM 断联或校验阻断时用电气人话汇报并等待同事确认。
---

# CAD 总控助手

识别、校验、出表都由确定性 CLI 完成，你负责选通道、选命令、转述阻断原因、按确认结果闭环。不要自行重算几何或替代 CLI 判定。

先运行 `cad-skill-cli status --json`，必要时加 `--input <业务输入>` 核对生效规则包，读取 `commands`、`assets.skills_dir` 和 `backends`。业务命令默认返回单行 JSON。用 `cad-skill-cli cad active --json` 查询真实活动文档、命令状态与选区。

发布前可用 `sync apply --dry-run` 核对变更单、源表哈希和拟覆盖目标。`skill install --dry-run` 和 `rule init --dry-run` 分别列出拟安装的 Skill 和规则模板文件。预演回执只出现在标准输出。重复操作时可运行 `cad-skill-cli repl`，输入 `help` 查看命令，输入 `quit` 结束。脚本可向 `repl --no-banner` 按行传命令。

发行验收设置 `CLI_ANYTHING_FORCE_INSTALLED=1`，通过已安装命令执行子进程测试。

CLI 按实际端口、格线、导线和文字的归属读取端子、电缆、接点及 PLC 输入。同一端子引出组的同值叠字按一项处理。电缆表单格识别到双编号时，按回执定位该格，采购汇总排除该歧义项。

## 硬停点（必读，先于任何命令）

三条都满足才动手。缺一条就停住问人，不要“先跑跑看”，更不要拿手边旧图顶替。

1. **选区溯源硬停点**：同事说“我选中的接点图”“当前选区”“我框好的这部分”时，输入只能是活动 AutoCAD 的真实选区（`--from-active selected`），或本次会话由该选区显式导出并核验过的快照（`--snapshot-out` 的 DXF，或同一次读取的选区 JSON）。工作目录里同名、同柜号、上一轮生成的图都不算本次输入。选区为空先请同事补选，不得改成整图。
2. **COM 断联硬停点**：动手前先运行 `cad-skill-cli cad active --json`。读选区场景（`--from-active selected` 或默认读选区的 `terminal export`/`summary`、`cable derive`/`survey`、`contact extract`、`plc prepare`、`cad snapshot --scope selected` 等）下，`state` 不是 `ready` 一律停工：`unsupported_platform`、`process_running_com_unavailable`、`not_running`、`busy`、`no_document`、`paperspace`、`empty_selection` 都立即停住，把回执里的 `state`、`hresult`、`com_error` 和建议操作原样转告同事，等对方处理完再继续。`process_running_com_unavailable` 表示 AutoCAD 进程在跑，但当前环境挂不上 COM，常见于管理员与普通权限隔离、沙箱限制，或模态弹窗挡住运行对象表（ROT）。**严禁**去工作目录翻找现成的 `.dxf`/`.dwg`（例如之前生成的 `*_PLC点表_*.dxf`）冒充用户输入。已有文件、计划或准备数据时，在空闲模型空间放置无需预先框选。`cad place`、`plc generate --place`、`terminal draw --place`、`terminal summary --draw … --place`、`contact draw --place` 和 `contact schematic-reverse --draw … --place` 均适用。此时 `empty_selection` 可以继续。输入来自当前选区时仍须先选中图元。明确指定 `--from-active modelspace` 的读图命令要求模型空间非空。`paperspace`、`busy`、`no_document` 或 COM 断联时必须停止读图和放置。
3. **专用入口与点放。** 从已绘接点图提表用 `contact extract`，从分柜引入原理图生成控制柜引出表用 `contact schematic-reverse`，PLC 点表走 `plc prepare → plc generate --place → plc verify`。用户要求交互点放时，默认用 `cad place` 或单写 `--place` 提交粘贴预览。只要求生成文件时省略 `--place`。用户指定其他方式时才使用对应参数。保存这次回执的 `placement_id`。收到 `awaiting_placement` 后，请同事在 AutoCAD 查看跟随鼠标的预览。提交回执只证明命令已提交。即使新旧图形重叠，同事也可以左键点放或按 Esc 取消。点放后用同一个 `--placement-id` 核对。只有 `evidence_scope=placement` 才能证明本次落图。PLC 还须返回 `readback_verified`，其余点放还须返回 `placed`。

## 红线

1. **读选区遇到空选区、选区截断或块几何不全一律停工**，说明缺什么、请同事补选或换通道；绝不回退整图，绝不用估算 bbox 凑数据。
2. **校验阻断后先汇报、等确认**。严禁自行生成 `override.json`、自行改规则或换宽松参数后重跑。
3. **定向覆盖只作用于本次图纸的指定句柄**。严禁放宽任何全局容差，尤其是 4.5 毫米行距与 1.2 / 1.5 毫米容差上限。
4. **只读命令不改图**。`probe` 只用于取证；落图只写新副本，原始样本不动。
5. **没有回读验收，不得声称“已落图”**。
6. **先过硬停点再动手**。读选区时 `cad active --json` 的 `state` 不是 `ready`，或输入来源说不清，就先汇报、等人处理；不得搜索工作目录旧图顶替，也不得把 `awaiting_placement`、`cancelled` 报成成功。已有文件或计划时按上方第 2 条判断能否在空闲模型空间放置。

## 第 0 步：选通道

| 条件 | 通道 | 做法 |
|---|---|---|
| 同事已在本机 AutoCAD 框选目标 | 活动图纸 | 通过 `cad active` 核对活动状态，使用 `--from-active` |
| 同事要 PLC 点表 | 活动图纸 + PLC 专用入口 | 先核对 `cad active --json`，再走 `plc prepare --from-active selected` → `plc generate` → `plc verify` |
| 同事直接给了明文 DWG | 原生离线 | 通过 `--input <file.dwg>` 读取，或用 `cad snapshot --dwg` 保留快照 |
| 会话已取得 AutoCAD MCP 完整选区 | MCP | 将完整 artifact JSON 交给 CLI |
| 跨表审图 `review run` | 文件 | `--dxf` 传 DXF/DWG，`--excel` 传工作簿 |
| 工程联动 `sync diff` / `sync apply` | 文件 | 比较改前、改后的 DWG、DXF 或 Excel，按确认过的变更单发布两份新版 Excel |
| 同事直接给了 DXF 或 XLSX | 文件 | 路径直接传给相应命令 |
| 只读排障补查 | 跟随读图来源 | `probe` 可用活动选区、DWG、DXF 或 MCP 选区 JSON |

### 原生读图

- `terminal export/summary`、`cable derive/survey`、`contact extract/schematic-reverse/verify`、`probe inspect/nearby` 可用 `--from-active`。选区为空时请同事补选。只有明确需要完整模型空间时才使用 `--from-active modelspace`。
- 需要保留可复核输入时加 `--snapshot-out <快照.dxf>`。后续覆盖重试使用 `--input <同一快照.dxf>`，并保留配对旁证。

### MCP 选区

1. 调用 `read_drawing_structure(scope="selected", detail_level="full", scan_scope="modelspace")` 读取当前选区。
2. 响应截断时，读取响应里的 `artifacts.json_path` 指向的完整 JSON。
3. 选区为空时**停止**，提示同事在 AutoCAD 中框选目标图元后重读；不得改用整图或估算范围。
4. 支持选区 JSON 的 `--input` 命令为 `terminal export` / `summary`、`cable derive` / `survey`、`contact extract` / `verify`、`probe inspect` / `nearby`。
5. 本机 MultiCAD 选区产物默认省略 `block_definitions`。需要块内几何时，CLI 通过 `artifacts.dxf_path` 按选中 INSERT 的句柄与块名只读补齐。关联 DXF 不可读或块几何仍不完整时，重读同一选区或请同事导出目标选区的明文 DXF。

### 离线文件

- 明文 DXF；动态块另带同目录 `.dxf.native.json` 旁证。
- 现役插件导出的标准 Excel。
- 详细边界、字段校验与降级条件见 [MCP 与离线双通道指南](references/MCP与离线双通道指南.md)。

## 快路径：规范图纸一步出结果

独立安装 CLI 后可直接运行 `cad-skill-cli`，参考指南中的 `python -B -m cli.main` 前缀也可换为 `cad-skill-cli`。从源码运行时，在 `cad-skill-cli/` 目录使用 `python -B -m cli.main`。

| 任务 | 命令 | 必填 |
|---|---|---|
| 图纸提端子表 | `terminal export` | `--input` `--output` |
| 目标柜端子表 | `terminal summary` | `--input` `--output` |
| 端子表反绘 | `terminal draw` | `--input` `--output` |
| DWG 或 DXF 交互落图 | `cad place` | `--input`。默认使用粘贴预览，可用非零 `--base-point`。指定 `--mode insert` 时可以加 `--explode`。实际提交后回执带 `placement_state` 和 `placement_id`。 |
| 落图状态核对 | `cad place-check` | `--placement-id` 取本次回执中的 `placement_id`。加 `--require-placed` 时仅 `placed` 退出 `0`。 |
| 结束未决点放 | `cad place-abandon` | 同事查看原图并明确确认后，使用 `--placement-id ID --confirm`。若仍在等待点选，先完成或按 Esc。 |
| PLC 点表准备 | `plc prepare` | `--from-active selected` 或 `--input`；`--output` |
| PLC 点表出图 | `plc generate` | `--prepared`（或 `--from-active` / `--input`）`--output` |
| PLC 点表核对 | `plc verify` | `--generated` 用本次生成回执的 `output`。点放后配同一回执的 `placement_id`。离线核对用 `--input`。 |
| 推导电缆表 | `cable derive` | `--input` `--output` |
| 电缆采购汇总 | `cable survey` | `--input` `--output` |
| 接点提取 | `contact extract` | `--input` `--profile` `--output` |
| 分柜引入原理图反推控制柜引出 | `contact schematic-reverse` | `--from-active selected` 或 `--input <dxf\|dwg>`，正式执行须给 `--output <xlsx>` |
| 引出转引入 | `contact reverse` | `--input`（可多份）`--output` |
| 接点绘图计划 | `contact plan` | `--input` `--output` |
| 接点计划出图与点放 | `contact draw` | `--plan` `--output <dxf\|dwg>`，交互放置加 `--place` |
| 接点落图校验 | `contact verify` | `--plan` `--input` |
| 跨表审图 | `review run` | `--excel` / `--dxf` 至少一种 `--output`（目录） |

端子、电缆、接点这类会做严格校验的提取与汇总命令，都带 `--evidence-out` 指向**独立临时目录**（不要放进业务输出目录、规则目录或输入旁边），需要回执时另加 `--response`。

```powershell
$diag = Join-Path $env:TEMP ("cad-diag-" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
cad-skill-cli terminal export --input ".\图纸\1AA.dxf" --output ".\输出\端子表.xlsx" `
  --evidence-out "$diag\terminal-evidence.json" --response "$diag\terminal-receipt.json"
```

- 退出码 `0`：直接汇报产物路径、行数与 `source_sha256` 前 12 位即可。
- 退出码 `3`：工作簿已生成但 `issues` 非空。汇报待确认条数与逐条原因，**不要**自行改写数据。
- 退出码 `2`：进入慢路径。

端子反绘、汇总出图和活动图纸预览见 [端子反绘与交互落图](references/command-recipes.md#端子反绘与交互落图)。活动 AutoCAD 诊断、通用落图三态与 PLC 点表完整配方见 [PLC 点表流水线](references/command-recipes.md#plc-点表流水线)。同事确认落点后，再读取新图元进行桌面验收。

### 原理图反推引出

- 先确认原理图选区含完整外部接点框、控制柜标注、导线和状态栏。活动选区通过 `cad active --json` 检查后用 `--from-active selected`，磁盘使用 `--input` 指向明文 DXF 或 DWG。MCP 选区请导成明文 DXF 再提交。
- 单一控制柜自动选中。多柜时核对回执列出的柜号并传 `--controller`。用 `--output` 保存引出 Excel，用 `--plan-out` 保存绘图计划，可联用 `--dispatch-out` 输出 MCP 清单及侧车。`--rows-per-column` 取当前引出布局支持的正整数行容量。用 `--draw` 输出回读校验通过的 DXF 或 DWG，经同事确认后可以加 `--place` 启动粘贴预览。预演用离线 DXF 加 `--dry-run`，只看标准输出。识别阻断可用 `--evidence-out` 保存结构化证据。[命令配方](references/command-recipes.md#分柜引入原理图反推控制柜引出)
- 状态栏分栏由连接有效横线或框边的竖线确认。左侧按行读取完整原文，包括 `200/5A`、`DC24V` 等参数。已确认分栏的右侧整区忽略各角度 TEXT 和 MTEXT，包括水平字、逐字纵排和旋转 90°/270° 的大标题，禁止拼接进状态。缺失或歧义时按设备号与状态栏位置汇报，DXF 句柄仅留在结构化证据中。[诊断示范](references/诊断汇报模板.md#原理图状态缺行示范)

**接点放置**。同事说“写回 AutoCAD”时，默认用 `cad place` 放置已生成的 DXF 或 DWG。可直接出图的入口也可以单写 `--place`。请同事查看随鼠标移动的粘贴预览，左键放置或按 Esc 取消。只有接点计划时，先取得经核对的 DXF 或 DWG。

**接点计划出图与点放**。同事已确认引入或引出 Excel 时，先运行 `contact plan --input <接点表.xlsx> --output <计划.json>`。已有计划时直接运行 `contact draw --plan <计划.json> --output <接点图.dwg> --place`。只需文件时省略 `--place`。保留 `placement_id`，待同事左键确认后用 `cad place-check --placement-id ID --require-placed` 核对。示例见[接点计划出图配方](references/command-recipes.md#接点计划出图和点放)。

**接点 MCP 直接写图**。只有同事明确授权 MCP 直接写入时，才执行下面的步骤。

1. `contact plan --input <接点表.xlsx> --output <计划.json> --dispatch-out <清单文件路径>`（如 `输出/cad_dispatch.json`）生成计划、分发清单与同目录 UTF-8 侧车。
2. 按清单 `index` 升序调用对应 MCP 工具，`@file:` 参数原样交给 MCP 主机，不读侧车正文、不重打 payload。
3. 有 `binding_required` 时先绑定真实句柄，绑定前不得调用写图工具。
4. 执行完核对本次新增的句柄。读取仅含这些图元的完整选区 JSON，或导出这些图元的明文 DXF。运行 `contact verify --plan <计划.json> --input <回读.dxf 或选区.json>`，期望与实测全部一对一匹配后才汇报完成。

## PLC 点表

程序按接线确定接点归属。引入看本柜的接收线圈，引出看本柜的接点开关。设备号开头的数字加 `K.` 表示所属控制柜，点后须有设备名。例如 `10K.R1` 属于 10KB。独立供电的开关电源不占地址。实际接点的状态即使叫“开关电源”或“备用”，也保留原文。未用通道保留地址，设备号和状态留空。

先检查 `plc prepare` 回执里的 `cabinets` 和每柜点数。多柜请去掉 `--module-prefix` 及其值。程序会自动按柜分别编号和出图，并把各柜点表并排预览一次。单柜只有在同事明确要求自定义模块号时才传这个参数。

| 同事要的 | 走哪条 | 不要用 |
|---|---|---|
| 导出接点表 Excel | `contact extract --profile incoming\|outgoing` | `plc` 命令 |
| 从选中的接点图生成 PLC 点表 | `plc prepare` → `plc generate` → `plc verify` | `contact extract` 顶替 |
| 复核已生成的 PLC 点表 | `plc verify --generated …` | `contact verify` |
| 端子表或端子图 | `terminal export` / `terminal summary` / `terminal draw` | — |
| 任意 DWG 或 DXF 交互落图 | `cad place` → `cad place-check` | — |

```powershell
cad-skill-cli cad active --json
# 确认活动图与所选对象正确后再继续
cad-skill-cli plc prepare --from-active selected --snapshot-out ".\诊断\选区快照.dxf" --response ".\诊断\plc-prepare-receipt.json" --output ".\输出\plc-prepared.json"
if ($LASTEXITCODE -ne 0) { throw "请先查看本次点位诊断" }
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --output ".\输出\PLC点表.dxf" --place --response ".\诊断\plc-generate.json"
if ($LASTEXITCODE -ne 0) { throw "请检查本次生成结果，保留错误中的点放编号" }
$draw = Get-Content -LiteralPath ".\诊断\plc-generate.json" -Raw -Encoding UTF8 | ConvertFrom-Json
# 等同事在 AutoCAD 左键放置后，再执行下一行
cad-skill-cli plc verify --generated $draw.output --placement-id $draw.placement_id
```

- 如果只要文件，省略 `--place`。用同一份回执的 `output` 执行 `plc verify --generated $draw.output --input $draw.output`。单柜的 `output` 指向图纸。多柜的 `output` 指向 `.cabinets.json` 分柜清单，每张图的路径在 `cabinets[].output`。请保留清单、全部图纸和每份 DXF 的 `.native.json` 旁证。给回执、点位数据和快照各选一个独立文件名。
- 读图失败时先看 `errors[].message` 和 `blocking_plc_findings[].details`。按 `column` 和 `affected_rows` 报告受影响的回路、设备或状态原文、接线方向及核对建议。设备号有歧义时列出候选。缺少位置时说明尚未确认。必填设备、状态或双触点任一开关无法确认时，停止生成。`ignored_non_plc_fields` 记录点表不用的字段。`occupied_slot_nearby_notices` 提醒检查相邻行。
- 引入顶部语义阻断时，先看回执的 `errors[].message` 与 `blocking_plc_findings[]`。若 `details.stage` 为 `incoming_header`，读取 `observed_rows` 中实际候选的文字、语义和 `unrecognized_semantics`。接点提取经 `--evidence-out` 写出的 `findings[]` 也有这些字段。候选的 `from_left`、`below_top` 是读取视图中距状态框左缘、上缘的距离，乘以 `read_scale` 可换回源图单位。向同事说明选区内认出了哪一项、另一项未识别，或候选的顺序与歧义。句柄仅供核对同一来源的快照。旧回执只有通用结构码时，说明具体原因尚未确认。依据选区观察请同事核对顶部文字及位置，只有证据指出选区范围问题时才建议补选。
- `plc generate` 发布前自检 DXF。`.dxf` 输出同时保留 `.dxf.native.json`。倍率支持 `0.001..1000`，含 `100x`。实际提交 `--place` 后回执带 `placement_state` 和 `placement_id`。
- 程序按柜决定是否画 CPU。含 DI 的柜按原规则编号。西门子模板 `siemens_s7_1500_32di_32do` 的 1P 默认为 `CPU 1515-2 PN`，首只 DI 从 2P 开始。其他型号用 `--cpu-model` 指定，无需填写电源型号。西门子每只 I/O 的短线、符号、母线、连接点和状态框同属一个块。型号、编号、地址、设备号和状态文字可单独编辑。
- 西门子和倍福的纯 DO 柜都省去 CPU 和电源模块。每柜默认从 1P 起排。`--do-start-module 10` 让每个纯 DO 柜从 10P 开始。起始号限 1 到 999 的整数。混选时该参数只对纯 DO 柜生效。所有柜均含 DI 时不能指定它。
- `plc verify` 检查原生成文件与本次新增对象。同时看到 `readback_verified` 和 `evidence_scope=placement` 才报告本次落图。旧编号只用 `--from-active selected --before-handseed HEX` 核对明确选中的图元。`evidence_scope=legacy` 只证明选区匹配。`evidence_scope=files` 只证明文件核对通过。
- 请保留原生成文件和配套的 `.dxf.native.json`。离线核对时，若旁证与图纸不符，请找回生成时的文件。只有一份不带旁证的图纸时，同文件自检只能检查图内是否一致。要确认起始号与出图时一致，请对照原回执的 `do_start_module` 或用原图核对改动后的副本。
- 提交被拒绝、超时或核对回执缺失时，保留这次的 `placement_id`。请同事回原图检查图面和命令提示。只有同事明确确认可以结束未决请求时，才运行 `cad place-abandon --placement-id ID --confirm`。看到 `already_finished` 后用原编号核对正式完成记录。看到 `abandoned` 表示请求已关闭，可以根据图面决定是否另行发起点放。恢复失败时请报告实际错误。禁止自动重新插入、改用其他放置模式或自动改读整图。

## 新增电气回路画法

- **可复用画法**交 `cad-rule-maintainer`，按其《规则包编辑指南》的「声明式回路模板」在项目规则包的 `contact/patterns/` 注册模板。用业务实际采用的规则层依次运行 `rule validate`、`contact plan`、`contact draw`、`contact verify` 和 `contact extract`。复核回读工作簿的设备号、线号、接点槽位与备注。
- **一次性非标特例**在任务副本中直接生成或局部修补标准接点 Excel 或 `plan.json`。Excel 仍走 `contact plan`。如修补计划，同步更新绘图操作和对应的 `business_validation.expected_entities`。用 `contact draw` 从最终计划出图，再用 `contact verify` 复核。只将这次画法留在交付产物中。

样例、回读字段与操作步骤见 [模板与联动变更指南](references/模板与联动变更指南.md)。

## 跨图增量联动变更

1. **先差分。** 用 `sync diff --before … --after … --output … --summary-out …` 只读推导。准备发布时同时提供 `--kb-terminal` 和 `--cable`。用清单逐条讲清 KB 端子的增删改、旧位到新位的顺延、容量溢出或拆组预警，以及电缆线号、需用和选用芯数的变化、跳档及超档。接点资料未提供时说明无法核查，单方向未覆盖时指明缺分柜引出还是 KB 引入，已覆盖方向的缺口按柜、线号和设备说明。
2. **确认后发布。** 停在差分结果，等同事明确确认这份变更单。差分有阻断或缺原 KB 端子表、电缆清册时，核实输入并重跑差分。确认后对同一份无阻断计划运行 `sync apply --plan … --kb-out … --cable-out …`，两个目标均用新版文件名。源文件、配对旁证或生效规则包变化时重新差分并确认。交付带高亮及 `变更说明` 的双表，可接 `review run --excel` 复核。

完整命令与路径要求见 [模板与联动变更指南](references/模板与联动变更指南.md#跨图增量联动变更)。

## 慢路径：阻断 → 汇报 → 确认 → 三选一

### 1. 读取证包

退出码 `2` 且回执含 `diagnostic_evidence`（或已写出取证文件）时，只读这三处：

- `readable_report.headline`：一句话结论。
- `readable_report.items[]`：`where`、`what_happened`、`candidates`、`conflict_check`、`options`。
- `findings[]`：仅在需要句柄、`source_sha256`、`location`、`expected_bounds` 时查，**不要**转述给同事。

### 2. 按需补查（最多 1–2 次）

优先用候选自带的句柄，别重复全流程：

```powershell
cad-skill-cli probe inspect --input ".\图纸\1AA.dxf" --handle "2A1F:3B4C"
cad-skill-cli probe nearby --input ".\图纸\1AA.dxf" --x 18.5 --y -30.25 --radius 5 --types TEXT MTEXT
```

- 块内坐标加 `--block-handle 2A1F`，此时 `--x` / `--y` 是块局部坐标。
- 半径上限 `50.0` 毫米，常用 3–10；超出直接报错。
- 需要看块内图元时句柄写 `块句柄:图元句柄`。

### 3. 汇报并等待明确确认

严格按 [诊断汇报模板](references/诊断汇报模板.md)：位置、偏差方向与毫米数、候选文字、上下邻行冲突结论、A/B/C 选项。**问完停下**，不要在同一轮里继续生成覆盖或改规则。

### 4. 确认后闭环

**A · 仅本次定向放行**：按确认内容生成 `override.json`，绑定取证包里的 `source_sha256`、候选 `handle`、原文 `text`，带 `--override` 重跑。

```json
{
  "schema": "cad-override-v1",
  "source_sha256": "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
  "overrides": [
    {
      "domain": "terminal",
      "target": { "block_handle": "2A1F", "physical_row": 5, "slot": "terminal_no" },
      "entity_handle": "2A1F:3B4C",
      "expected_text": "5",
      "reason": "同事确认：第 5 行端子编号手绘右偏 1.6 毫米，仅本次放行"
    }
  ]
}
```

```powershell
cad-skill-cli terminal export --input ".\图纸\1AA.dxf" --output ".\输出\端子表.xlsx" `
  --override "$diag\override.json" --evidence-out "$diag\override-evidence.json" --overwrite
```

- `--override` 使用原 DWG、已保留的 DXF 快照或原选区 JSON。覆盖必须匹配对应输入的 `source_sha256`。
- `target` 字段随域固定：端子 `block_handle` + `physical_row` + `slot`（`terminal_no` / `local_device` / `wire_no` / `target_device`）；电缆 `table_index` + `row` + `col`；接点 `group_id` + `row_key`。多一个或少一个字段都会被拒绝。
- 上面的哈希是占位值，实际必须原样复制取证包的 `source_sha256`；照抄占位值会报「定向覆盖已失效：源图内容已变更」。
- 顶层只允许 `schema`、`source_sha256`、`overrides`；每条只允许 `domain`、`target`、`entity_handle`、`expected_text`、`reason`。出现通配符 `*`、`skip_checks`、全局容差即报错。
- 源图改一个字节，哈希不符即拒绝消费；句柄原文与 `expected_text` 不一致也会拒绝。
- 成功后在回执 `applied_overrides` 与 Excel `metadata` 页确认留痕，汇报时明说“本次结果含 1 处定向覆盖”。

**B · 回 CAD 修图**：给出精确方向、毫米数与句柄，等同事改完重选/重导后再跑。

| 取证字段 | 含义 | 让同事怎么改 |
|---|---|---|
| `dx_mm > 0` | 候选偏右 | 向左移 `dx_mm` 毫米 |
| `dx_mm < 0` | 候选偏左 | 向右移同样毫米数 |
| `dy_mm > 0` | 候选偏上 | 向下移 `dy_mm` 毫米 |
| `dy_mm < 0` | 候选偏下 | 向上移同样毫米数 |
| `measured_height_mm` 超出上限 | 字高偏大 | 调到本图同列常用字高 |

**C · 沉淀为项目规则**：交 `cad-rule-maintainer` 按其《规则包编辑指南》走 `rule inspect` → 最小覆盖 → `rule validate`。只调整业务差异参数，安全类容差上限不动。

## 退出码与回执

| 退出码 | 含义 | 你该做什么 |
|---|---|---|
| `0` | 命令完成预检、产出、提交或核对 | 按回执汇报实际完成的步骤。交互命令返回 `awaiting_placement` 时继续等待同事点放。 |
| `3` | 端子/电缆工作簿已生成且 `issues` 非空，或联动差分有非阻断警告 | 汇报待确认项，联动发布仍须明确确认 |
| `2` | 参数、规则、输入或写入失败，或回读差异、联动阻断 | 优先查看随命令返回的取证包、回读差异、联动清单或 `errors[].message` |

- 回执是一行 UTF-8 JSON。用 `--response` 落盘时放在独立路径，不要与取证包同名。
- `--response` 与 `--evidence-out` 拒绝 `.md`。连参数解析失败的路径也会从变更单的 `source_hashes` 展开源文件与配对 `.dxf.native.json`，保护原始资料和业务输出。`--summary-out` 使用独立的 `.md`，同样避开原表、旁证、规则目录、分发清单与侧车。
- 取证包只在**带结构化发现的阻断**时产生；普通参数错误没有取证包，不要假装有。
- 取证文件已存在时默认拒绝覆盖，确需重写加 `--overwrite`。

## 禁止事项

- 禁止把原始 JSON、`finding_id`、`rule_source`、`source_sha256`、`handle` 直接倒给同事当汇报（同事要方向、毫米数和选项）。
- 禁止在同事回复前生成 `override.json`、改规则或换参数重跑。
- 禁止把 `--override` 当成“跳过校验”开关；它只对指定句柄、指定槽位生效一次。
- 禁止用 `probe` 或任何只读命令改图、补图、移动图元。
- 禁止修改原始 CAD 样本、`cad-skills-plugin/` 或 `rules_builtin/`。
- 禁止在回读验收前汇报“已绘制 / 已完成”。

## 参考

- [诊断汇报模板](references/诊断汇报模板.md)：面向电气设计同事的汇报结构与三类完整示例。
- [模板与联动变更指南](references/模板与联动变更指南.md)：可复用模板、一次性特例和双表发布闭环。
- [MCP 与离线双通道指南](references/MCP与离线双通道指南.md)：选区读图、截断处理、落图与离线降级。
- [命令配方](references/command-recipes.md)：活动 AutoCAD 诊断、通用落图三态、端子反绘和 PLC 点表流水线。
- 用 `cad-skill-cli --help` 查看命令列表，用 `cad-skill-cli <域> <子命令> --help` 查看参数。
- 需要沉淀项目差异时，使用 `cad-rule-maintainer` 及其《规则包编辑指南》。

本 Skill 的链接全部指向自身目录内的 `references/`，不含仓库外部路径或绝对路径。`skill install --skills cad-assistant` 单装即可使用，命令示例统一写 `cad-skill-cli`；从源码运行时，在 `cad-skill-cli/` 目录把前缀换成 `python -B -m cli.main`。
