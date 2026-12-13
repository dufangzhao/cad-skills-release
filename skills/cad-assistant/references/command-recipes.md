# 命令配方：端子反绘、交互落图与 PLC 点表

以下命令以已安装的 `cad-skill-cli` 为例。从源码运行时，在 `cad-skill-cli/` 目录把前缀换成 `python -B -m cli.main`。

## 端子反绘与交互落图

```powershell
cad-skill-cli terminal draw --input ".\端子表.xlsx" --output ".\端子图.dwg" --dry-run
cad-skill-cli terminal draw --input ".\端子表.xlsx" --output ".\端子图.dwg"
cad-skill-cli terminal summary --input ".\分柜.dwg" --output ".\KB 汇总.xlsx" --draw ".\KB 端子图.dwg"
cad-skill-cli cad place --input ".\端子图.dwg" --dry-run
cad-skill-cli cad place --input ".\端子图.dwg" --mode insert
```

- 正式出图依赖 AutoCAD Core Console。检查回执的 `terminal_readback`、`warnings` 和 `missing_fonts`。输出 DXF 时保留同目录的 `.dxf.native.json`。
- 每排须有 5 至 70 行且为 5 的倍数。候选行允许出图并记录警告。只接受已确认行时加 `--strict-confirmed`，冲突或未配对的行会阻断。屏蔽状态缺失时绘制中性引出线。
- `--origin X,Y` 和 `--strip-step X,Y` 控制排布。默认原点为 `0,0`，排间步进为 `100,0`。用正数 `--scale` 整体缩放。
- 活动文档须处于空闲模型空间。默认 `pasteclip` 从源副本模型空间复制图元并启动粘贴预览。`insert` 与 `insert --explode` 均只需左键点一次，也都支持非零 `--base-point`。DXF 及需要重设插入基点的 DWG 会由 Core Console 生成暂存 DWG。
- `terminal draw` 和 `terminal summary --draw` 可加 `--place pasteclip|insert`（配 `--base-point`、`--explode`）。确认同事允许交互操作后再执行。回执 `placement_state="awaiting_placement"` 只表示命令已拉起；同事左键点放后，按「通用交互落图」用 `cad place-check --before-handseed <回执的 before_handseed>` 核对，或回读新图元，才算落图完成。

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

落图（`cad place`、`plc generate --place` 与 `terminal draw --place`）不要求预先框选，无论目标模型空间为空还是已有图元，空闲模型空间下的 `empty_selection` 均不阻断落图（以 `check_active_place_target` 的判定为准）；显式 `--from-active modelspace` 同样不要求预先框选但要求模型空间非空。`paperspace`、`busy`、`no_document` 与 COM 断联在任何活动图场景下都阻断。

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

## 通用交互落图（cad place 与 cad place-check）

```powershell
# 1. 先确认活动图纸处于空闲模型空间
cad-skill-cli cad active --json

# 2. 预检：只校验输入和活动图纸就绪，不改剪贴板、不开图、不发命令
cad-skill-cli cad place --input ".\输出\1K_PLC点表.dxf" --dry-run

# 3. 拉起落图。pasteclip 默认；insert 单击一次完成，可炸开或指定基点
cad-skill-cli cad place --input ".\输出\1K_PLC点表.dxf"
cad-skill-cli cad place --input ".\输出\1K_PLC点表.dwg" --mode insert --base-point 120,45
cad-skill-cli cad place --input ".\输出\1K_PLC点表.dwg" --mode insert --explode

# 4. 同事左键点放后核对。before-handseed 取第 3 步回执里的 before_handseed
cad-skill-cli cad place-check --before-handseed 3F
cad-skill-cli cad place-check --before-handseed 3F --before-count 983 --doc-name "1K.dwg" --doc-path "C:\项目\1K.dwg"

# 5. 脚本要按成败分支时加 --require-placed：仅 placed 退出 0
cad-skill-cli cad place-check --before-handseed 3F --require-placed
```

- `cad place` 回执带 `placement_state`、`before_handseed` 与 `before_modelspace_count`：`--dry-run` 时为 `dry_run`；真正拉起后为 `awaiting_placement`，表示命令已就绪、等同事在 AutoCAD 里左键点放，**此时并没有落图**。
- `before_handseed` 是拉起前的句柄基线（十六进制字符串；优先读 `HANDSEED` 系统变量，ActiveX COM 未暴露时自动只读计算当前文档句柄高水位 `+1`，同时返回 `handseed_source` 为 `sysvar` 或 `handle_highwater`，不改图），`before_modelspace_count` 是拉起前的模型空间图元数。两者都原样取自同一次回执：`before_handseed` 传给 `cad place-check --before-handseed` 或 `plc verify --before-handseed`，`before_modelspace_count` 作为可选 `--before-count` 交叉核对。不要自己估、不要抄上一轮的数。
- `--doc-name` 与 `--doc-path` 用来锁定同一张图纸；同事中途切换图纸时不要省略。
- `cad place-check` 默认是只读探针，正常查询一律退出 `0`（与 `cad active` 口径一致）；加 `--require-placed` 时只有 `placed` 退出 `0`，`awaiting_placement` 与 `cancelled` 返回 `success: false` 并退出 `2`。

| 参数 | 说明 |
|---|---|
| `--before-handseed <HEX>` | 落图前句柄种子，取回执 `before_handseed`；按 `handle >= before_handseed` 统计真实新增图元 |
| `--before-count <N>` | 落图前模型空间图元数，取回执 `before_modelspace_count`，可选 |
| `--doc-name <name>` / `--doc-path <path>` | 锁定活动文档，防止中途换图 |
| `--require-placed` | 仅 `placed` 退出 `0`；`awaiting_placement` 与 `cancelled` 退出 `2` |

`--before-handseed` 与 `--before-count` 至少提供其一；两者都给时以 `before_handseed` 为准。

`cad place-check` 的 `placement_state` 只有三种：

| `placement_state` | 判定 | 含义与处理 |
|---|---|---|
| `awaiting_placement` | AutoCAD 忙，或 `cmd_active != 0` | 还在等点放或命令未结束；等同事左键点放后重跑 |
| `cancelled` | 空闲且 `new_entity_count == 0`（仅给 `--before-count` 时 `modelspace_count <= before_count`） | 图元没有增加，同事已取消；确认后重新 `cad place` |
| `placed` | 空闲且确有新增 | 回执带 `new_entity_count` 与 `delta_modelspace_count`；这才算落图 |

`awaiting_placement` 与 `cancelled` 都不是成功，不得向同事汇报“已落图”。即使同事在点放前删掉旧图元使总数不变，只要存在 `handle >= before_handseed` 的新图元，仍判 `placed`。

## PLC 点表流水线

PLC 点表是独立业务：读图复用 `contact` 链路，但**不放宽 `contact extract` 的任何容差**，也不得为了画点表去改接点提取规则。固定顺序是 `plc prepare → plc generate --place → plc verify`。

### plc prepare：接点图转 PLC 点表

```powershell
# 预演：只校验输入、倍率与目标路径
cad-skill-cli plc prepare --from-active selected --output ".\输出\plc-prepared.json" --dry-run

# 从同事当前选区准备，同时留一份可复核快照
cad-skill-cli plc prepare --from-active selected --snapshot-out ".\诊断\选区快照.dxf" `
  --output ".\输出\plc-prepared.json"

# 从磁盘 DXF、DWG 或选区 JSON 准备，并显式指定倍率
cad-skill-cli plc prepare --input ".\图纸\接点图.dxf" --output ".\输出\plc-prepared.json" `
  --scale 100 --overwrite
```

| 参数 | 说明 |
|---|---|
| `--input <dxf\|dwg\|json>` | 离线输入，与 `--from-active` 二选一 |
| `--from-active [selected\|modelspace]` | 活动 AutoCAD 选区或模型空间；省略范围时按 `selected`。同事说“我选中的”时只能显式写 `selected` |
| `--snapshot-out <快照.dxf>` | 保留本次输入的 DXF 快照，后续覆盖重试和复核都用它 |
| `--acad-console <path>` | 需要离线读取 DWG 或转换 DXF 时指定 Core Console |
| `--output <plc-prepared.json>` | 产物，`schema` 为 `cad-skills-plc-prepared-v1` |
| `--scale <float>` | 图纸倍率，`0.001..1000`；不传则按图面推断 |
| `--overwrite` | 允许覆盖既有 prepared JSON |
| `--dry-run` | 只预检，不写文件 |

回执含 `di_points`、`do_points`、`di_count`、`do_count`、`suggested_prefix`、`drawing_scale`、`ignored_non_plc_fields`、`occupied_slot_nearby_notices`、`warnings`。诊断按三桶分级：

| 桶 | 收什么 | 是否阻断 |
|---|---|---|
| `ignored_non_plc_fields` | 非 PLC 必填字段（如 `wire_no`、`wire_no1`、`wire_no2`） | 否，只记录 |
| `occupied_slot_nearby_notices` | 目标槽位已严格绑定有效文字，外部候选全部是邻行冲突 | 否，只提醒 |
| `blocking_plc_findings` | 其余任何 `ka_device` / `status_text` / `contact1` / `contact2` 未绑定、缺字、偏移、错字高，或结构、分组错误，或有效接点为 `0` | 是，fail-closed 退出 `2` |

被 `blocking_plc_findings` 阻断时，按诊断补选或回 CAD 修图后重跑；不要改规则、不要手改 prepared JSON 绕过，也不要把阻断说成“差不多能用”。

### plc generate：生成 PLC 点表图纸

```powershell
# 从已准备的 JSON 出图（推荐：先看清 prepare 回执再生成）
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --template becker_el `
  --module-prefix 1K --output ".\输出\1K_PLC点表.dxf"

# 一键从选区准备并出图，同时保留 prepared JSON 和快照
cad-skill-cli plc generate --from-active selected --prepared-out ".\输出\plc-prepared.json" `
  --snapshot-out ".\诊断\选区快照.dxf" --module-prefix 1K --scale 100 `
  --output ".\输出\1K_PLC点表.dwg"

# 出图后直接拉起落图（insert 单击完成）
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" --module-prefix 1K `
  --output ".\输出\1K_PLC点表.dxf" --place insert --base-point 0,0

# 预演：只校验模板、通道数与目标路径
cad-skill-cli plc generate --prepared ".\输出\plc-prepared.json" `
  --output ".\输出\1K_PLC点表.dxf" --dry-run
```

| 参数 | 说明 |
|---|---|
| `--prepared <plc-prepared.json>` | 复用 `plc prepare` 的结果，与 `--input` / `--from-active` 互斥 |
| `--input <dxf\|dwg\|json>` / `--from-active [selected\|modelspace]` | 一键模式，与 `--prepared` 二选一；`--from-active` 省略范围时按 `selected` |
| `--prepared-out <plc-prepared.json>` | 一键模式下另存 prepared JSON，不能与 `--prepared` 同用 |
| `--snapshot-out <快照.dxf>` | 一键模式下保留输入快照，不能与 `--prepared` 同用 |
| `--template <name>` | 模板名，目前只有 `becker_el`，也是默认值 |
| `--module-prefix <text>` | 模块号前缀，如 `1K` |
| `--cpu-model` / `--power-model` | CPU 与电源模块型号 |
| `--di-module-name` / `--do-module-name` | DI 与 DO 模块型号，默认取模板 |
| `--di-channels` / `--do-channels` | 每个模块的通道数 |
| `--scale <float>` | 图纸倍率，`0.001..1000`，含 `100x` |
| `--output <out.dxf\|out.dwg>` | 产物；`.dxf` 输出同时发布同目录 `.dxf.native.json` |
| `--place pasteclip\|insert` | 出图后委托通用落图 |
| `--base-point X,Y[,Z]` | 落图基点，默认 `0,0,0` |
| `--explode` | 炸开插入，仅 `--place insert` 可用 |
| `--acad-console <path>` | 输出 DWG 或需要暂存时指定 Core Console |
| `--overwrite` / `--dry-run` | 覆盖既有产物 / 只预检 |

`--prepared` 与 `--input` / `--from-active` 互斥。`--prepared-out`、`--snapshot-out` 只能配图纸输入，不能与 `--prepared` 同用。发布前强制执行 `_verify_dxf` 回读自检，模块、通道、文字或几何对不上即退出 `2`。指定 `--place` 时，回执带 `placement_state="awaiting_placement"`、`before_handseed` 与 `before_modelspace_count`。

### plc verify：落图回读核验

```powershell
# 同事左键点放后，在活动图纸里核对（默认 modelspace；before-handseed 必填）
cad-skill-cli plc verify --generated ".\输出\1K_PLC点表.dxf" --from-active modelspace `
  --before-handseed 3F

# 需要交叉核对总数时再加可选 --before-count；选中本次新增图元时用 selected
cad-skill-cli plc verify --generated ".\输出\1K_PLC点表.dxf" --from-active selected `
  --before-handseed 3F --before-count 983

# 换过图纸时同时锁定文档
cad-skill-cli plc verify --generated ".\输出\1K_PLC点表.dwg" --from-active modelspace `
  --before-handseed 3F --doc-name "1K.dwg" --doc-path "C:\项目\1K.dwg"

# 离线核对已落图的副本（不接受任何活动图参数）
cad-skill-cli plc verify --generated ".\输出\1K_PLC点表.dxf" --input ".\输出\已落图.dxf"
```

| 参数 | 说明 |
|---|---|
| `--generated <plc.dxf\|plc.dwg>` | 必填，本次生成的 PLC 点表；先做模板级完整重建校验 |
| `--from-active [selected\|modelspace]` | 在活动图纸里核对；省略时按 `modelspace` |
| `--before-handseed <HEX>` | 活动核对必填，取 `plc generate --place` 或 `cad place` 回执的 `before_handseed`；只认 `handle >= before_handseed` 的新增图元 |
| `--before-count <N>` | 可选，取同一次回执的 `before_modelspace_count`，用于总数交叉核对 |
| `--doc-name <name>` / `--doc-path <path>` | 锁定活动文档，防止中途换图 |
| `--snapshot-out <快照.dxf>` | 仅活动核对可用，保留本次回读快照 |
| `--input <placed.dxf\|placed.dwg>` | 离线核对已落图的副本，与 `--from-active` 二选一 |

`--from-active` 缺 `--before-handseed` 直接退出 `2`。离线 `--input` 拒绝 `--before-handseed`、`--before-count`、`--doc-name`、`--doc-path` 与 `--snapshot-out`。

`--generated` 不是“画一张像样的图”就能过：核验按 `becker_el` 模板做完整重建校验（图层、字体、模块布局与逐实体签名），伪造或手工裁剪的 5 图元点表一律判 `readback_mismatch`。活动图回读严格按 `handle >= before_handseed` 判定新增图元归属：选中既有旧 `INSERT` 会被拒绝，删旧增新使总数不变也仍按句柄正确判定。

三态判定与退出码：

| `placement_state` | `verified` | 退出码 | 含义与处理 |
|---|---|---|---|
| `awaiting_placement` | `False` | `2` | 还没点放或命令未结束；等同事左键点放后重跑 |
| `cancelled` | `False` | `2` | 空闲但没有 `handle >= before_handseed` 的新增图元，同事取消了；确认后重放 |
| `readback_mismatch` | `False` | `2` | 图元增加了，但模块、通道、文字或倍率对不上；按回执差异查图 |
| `readback_verified` | `True` | `0` | 模块标题、通道号、设备/状态/接点文字多重集、几何数量增量与倍率全部一致 |

只有 `readback_verified`（退出码 `0`）才能说“已落图”。`awaiting_placement`、`cancelled`、`readback_mismatch` 都是未完成。核验同时兼容 `pasteclip` 与 `insert --explode` 的顶层实体，以及 `insert` 未炸开的块引用（按 `virtual_entities()` 展开核对）。
