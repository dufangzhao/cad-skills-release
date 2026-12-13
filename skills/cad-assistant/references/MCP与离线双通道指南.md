# AutoCAD 原生、MCP 与离线文件指南

1.1.0 支持 Windows 活动 AutoCAD、磁盘明文 DWG、AutoCAD MCP 选区 JSON，以及可离线处理的 DXF 或 Excel。各入口共用业务识别、校验、诊断与出表逻辑。

## 1. 通道选择

| 场景 | 走哪条 | 输入 |
|---|---|---|
| 活动 AutoCAD 中已有模型空间框选 | 原生直连 | `--from-active`，可追加 `--snapshot-out FILE.dxf` |
| 同事直接给明文 DWG | Core Console | `--input FILE.dwg` 或 `cad snapshot --dwg FILE.dwg --output FILE.dxf` |
| 已获取 AutoCAD MCP 完整选区 | MCP | `read_drawing_structure` 产出的 JSON |
| 跨表审图 `review run` | 文件 | `--dxf` 传 DXF/DWG，`--excel` 传工作簿 |
| 同事直接给 `.dxf` | 离线 | DXF 路径 |
| 同事直接给 `.xlsx` | 离线 | 工作簿路径 |
| 暂时无法获得活动选区 | 文件 | 使用同事提供的明文 DWG、DXF 或工作簿 |
| 只读排障 | 跟随原读图入口 | `probe` 接受活动 AutoCAD、DWG、DXF 与选区 JSON |

不同入口的 `source_sha256` 绑定各自的输入。确认为同一图纸后的覆盖复核仍须使用原取证输入。

### 原生读取与回执

```powershell
cad-skill-cli cad active --json
cad-skill-cli cad snapshot --scope selected --output snapshot.dxf
cad-skill-cli cad snapshot --dwg source.dwg --output snapshot.dxf --dry-run
cad-skill-cli terminal export --from-active --snapshot-out selected.dxf --output terminal.xlsx
```

活动读图要求文档位于模型空间、命令空闲。默认读取非空框选，整图范围使用显式 `modelspace`。原生导出使用 Core Console。若自动探测失败，可用 `--acad-console` 或环境变量 `CAD_SKILL_AUTOCAD_CONSOLE` 指定路径。

提供明文 DWG 可在桌面 AutoCAD 关闭时转换。DWG 的 `source_sha256` 是源文件字节哈希，快照旁证的 `dxf_sha256` 绑定生成的 DXF。活动图纸若要继续应用定向覆盖，保留快照对后用 `--input` 重放。

## 2. MCP 选区通道

### 2.1 读取选区

```text
read_drawing_structure(scope="selected", detail_level="full", scan_scope="modelspace")
```

| 参数 | 取值 | 为什么 |
|---|---|---|
| `scope` | `"selected"` | 只读同事当前 PickFirst 选择集，工具强制按句柄过滤 |
| `detail_level` | `"full"` | CLI 需要文字位置、字高、原文和 INSERT 的完整块内几何；精简结构会被拒绝 |
| `scan_scope` | `"modelspace"` | 只读模型空间；纸空间图元会被判为不合格 |

工具返回字段以会话实时 schema 为准。CLI 会读取并校验这些位置：

- 顶层：`success`、`read_scope`、`selection`、`scan`、可选 `block_definitions`、`artifacts.json_path`、`artifacts.dxf_path`、`dxf.units` 或 `document.units`。
- `selection`：`handles`（非空句柄数组）、`count`。
- `scan`：`items`、`total`、`returned`、`truncated`。
- 每个图元：`handle`、`type`、`space`、`coordinate_space`、`layer`、`owner_insert_handle`；INSERT 另有 `block_name`、`block_entities` 或 `block_truncated`。

### 2.2 响应截断

响应截断时**读取 `artifacts.json_path` 指向的完整 JSON**，把该文件路径交给 `--input`。

不要把握手用的截断响应另存成 JSON 再传：CLI 会直接报“MCP 选区已截断，请读取 artifacts.json_path 指向的完整文件”。也不要手工拼接两段响应。

### 2.3 空选区

`selection.handles` 为空或与 `scan.items` 不一致时，CLI 拒绝继续（“MCP 选区缺少明确的非空句柄列表”或“MCP 选区为空”）。

处理：请同事在 AutoCAD 中框选目标端子排/电缆表/接点图后重读。**禁止**改成整图读取，**禁止**用估算 bbox 冒充选择集。宁可停工说明，也不给一份来源不明的数据。

### 2.4 块几何缺失

本机 MultiCAD 的 `selected/full/modelspace` 产物默认省略 `block_definitions`。CLI 从 `artifacts.dxf_path` 指向的关联 DXF 只读补齐块定义，逐个核对选中 INSERT 的句柄、块名和模型空间归属。模型空间业务图元仍以 `scan.items` 和 `selection.handles` 为准。

出现 `block_truncated: true`、`definition_complete: false`，或块定义实体被截断时，CLI 报：

```text
缺少完整块内几何，请使用 detail_level=full 重新读取选区或改用离线 DXF
```

关联 DXF 不可读、块参照不匹配或块几何仍缺失时，先用 `detail_level="full"` 重读同一选区。仍不完整就请同事单独导出目标选区的明文 DXF，走离线通道。

### 2.5 交给 CLI

把选区 JSON 的路径直接作为 `--input`：

```powershell
python -B -m cli.main terminal export --input ".\mcp\selection.json" --output ".\输出\端子表.xlsx" `
  --evidence-out "$env:TEMP\cad-diag\terminal-evidence.json"
```

支持选区 `.json` 的命令：`terminal export`、`terminal summary`、`cable derive`、`cable survey`、`contact extract`、`contact verify`、`probe inspect`、`probe nearby`。`cable derive` 也可以直接吃 `terminal export` 产出的端子工作簿，通常更快。

`review run` 使用 `--dxf` 和/或 `--excel` 传入完整待审资料。

CLI 侧的 Fail-Closed 校验（任一不满足即退出码 `2`）：

1. `success` 不为 `false`，`read_scope == "selected"`。
2. `scan` 为对象，`truncated` 不为 `true`，`items` 非空。
3. `total` / `returned` 与实体数一致。
4. 图元 `space` 为 `model` / `modelspace`。
5. `selection.handles` 非空、无重复、`count` 与之一致，且全部出现在 `scan.items` 中。
6. 选区之外的图元只能是选中 INSERT 的 `ATTRIB`（`owner_insert_handle` 指向该 INSERT）。
7. 文字图元必须有 `text`、位置和 `height`；LINE 必须有端点；否则提示用 `detail_level="full"` 重读。
8. 图元 `coordinate_space` 与读取范围一致（模型空间为 `model_wcs`，块内为 `block_local`）。

接点提取可使用 MultiCAD 的二维多段线顶点和文字插入点，也可重放关联 DXF 已不可用的选区 JSON。绘图回读验收仍要求原生对齐、字宽、线宽和弧度等精确字段。

### 2.6 源哈希语义

MCP 输入的 `source_sha256` 是**规范化结构哈希**，不是 JSON 文件字节哈希：计算时排除 `artifacts`、`summary`、`selection`、`scan`、`success` 与 `dxf.path`，再把实体按句柄排序后序列化。

补读块定义时，哈希同时绑定实际使用的块定义几何。

因此：

- 同一选区重复读取，哈希应稳定；工具升级或字段漂移会改变哈希。
- `override.json` 绑定的是“这份结构 JSON”。拿 DXF 的哈希去配 MCP 输入，或反过来，都会被判“定向覆盖已失效”。
- 回执里 `source_kind` 为 `mcp_structure`，离线 DXF 为 `dxf`，可据此核对。

### 2.7 落图与回读验收

同事说“写回 AutoCAD”时，默认用 `cad place` 放置已生成的 DXF 或 DWG。可直接出图的入口也可以单写 `--place`。请同事查看随鼠标移动的粘贴预览，左键放置或按 Esc 取消。

接点表先用 `contact plan --input '.\接点表.xlsx' --output '.\输出\接点计划.json'` 生成计划。已有计划时直接运行 `contact draw --plan '.\输出\接点计划.json' --output '.\输出\接点图.dwg' --place`。只要文件时省略 `--place`。用户左键点放或按 Esc 取消。只有同事明确授权 MCP 直接写入时，才使用下面的分发步骤。

```powershell
python -B -m cli.main contact plan --input ".\接点表.xlsx" --output ".\输出\接点计划.json" --dispatch-out ".\输出\cad_dispatch.json"
```

产出计划 JSON、`cad_dispatch.json` 与 UTF-8 侧车。清单遵循 `cad-dispatch` 契约：

| 字段 | 用途 |
|---|---|
| `schema_version` | 固定 `cad-dispatch` |
| `plan` / `plan_sha256` | 绑定计划文件，防止执行途中换计划 |
| `operations[]` | `index`、`operation_id`、`phase`、`action`、`params`、`expected` |
| `payload_root` / `handoff` | 侧车目录与交接规则（`@file:` 由 MCP 主机读取） |
| `binding_required` / `execution_blockers` | 含未替换占位符的操作，绑定前禁止执行 |
| `postflight` | 回读范围与验收计划路径 |

执行规则：

1. **按 `index` 升序**，`action` 即 MCP 工具名，`params` 原样传入。
2. `@file:<绝对路径>` 参数交给 MCP 主机自己读；不要读侧车正文，不要重打 payload，不要手改路径。
3. `execute_command` 的原生命令串永远内联（MCP 不解析该参数的 `@file:`）。
4. 有 `binding_required` 时先把 `{{handle}}` 之类占位符绑定成真实句柄，绑定前不得调用写图工具。
5. 阶段顺序：图层 → 块 → 动态参数/属性 → 文字/几何 → 定向回读。
6. 多文档先 `manage_files list` 核对活动文档，必要时 `switch`；落图写新副本，不覆盖源图。

执行后只按本次新增句柄定向读取。也可以让同事只选本次新增图元，再读取完整选区。核对句柄、数量、坐标、图层与属性。无法确定新增范围时，先报告证据缺失。

失败、活动文档漂移、保存路径不符或回读证据缺失时返回 `blocked`，**不要自动重试**，把卡点报给同事。

## 3. 离线备用通道

### 3.1 明文 DXF

- DXF 读入使用明文 ASCII DXF。原生 DWG 通道由 Core Console 转换并自动生成配对旁证。
- 单位由 `INSUNITS` 决定；未声明时按毫米处理，不要静默缩放。
- 源文件在读取期间被改动，CLI 会报“源图在处理期间发生变化”。

### 3.2 `.dxf.native.json`

动态块旁证，放在 DXF 同目录，文件名为 `<图名>.dxf.native.json`：

- `schema` 必须是 `cad-skills-native-snapshot-v1`。
- `dxf_sha256` 必须与当前 DXF 字节哈希一致，否则报“CAD 动态参数快照与 DXF 不匹配”。
- 缺失时仍可运行，只是拿不到动态参数（如端子排数量校验）。

### 3.3 标准 Excel

`terminal summary`、`cable derive`、`contact reverse`、`contact plan` 直接吃现役插件导出的标准工作簿。

定向覆盖输入可用原 DWG、原 DXF（含持久化活动快照）或原 MCP 选区 JSON。覆盖文档的 `source_sha256` 与取证回执一致。

### 3.4 透明加密环境

图纸目录被透明加密软件接管时：

1. 由有权限的同事通过受控导出/解密流程，把**副本**导出到独立临时目录，再对该副本跑 CLI。
2. 不改原始样本、不绕过加密、不把解密产物放回业务目录。
3. 无法导出明文时，停在通道选择这一步并说明原因，不要用截断或乱码文件硬跑。

### 3.5 必须降级的情形

- 没有 MCP 工具，或 `read_drawing_structure` 不可用。
- 选区为空且同事无法补选。
- 块几何缺失，`detail_level="full"` 重读后仍不完整。
- 图纸主体在纸空间，或需要跨多张图核对。

## 4. 双通道一致性

两条通道的差异只应来自输入本身，不应来自规则。排查顺序：

1. 单位：`INSUNITS` 与 `dxf.units` / `document.units` 是否一致。
2. 块定义：MCP 是否带完整 `block_definitions` 或可读的关联 DXF。离线动态块另核对 `.dxf.native.json`。
3. 空间：选区是否只含模型空间图元。
4. 坐标域：模型空间 `model_wcs`，块内 `block_local`，不要混算。
5. 哈希：`source_kind` 与 `source_sha256` 是否配错通道。

同一份图纸两条通道应给出相同的行数、单元格与阻断结论；不一致时先查上面五项，再决定是否报缺陷。

## 5. 故障对照表

| 现象 | CLI 报错 | 处理 |
|---|---|---|
| 选区没框到东西 | MCP 选区为空 / 缺少非空句柄列表 | 请同事重新框选，禁止整图 |
| 响应太大被截断 | MCP 选区已截断 | 改读 `artifacts.json_path` |
| 块里没有文字 | 缺少完整块内几何 | `detail_level="full"` 重读，或换 DXF |
| 文字缺字高 | 文字图元缺少有效位置或字高 | `detail_level="full"` 重读 |
| 读到了纸空间 | 选区含非模型空间图元 | 指定 `scan_scope="modelspace"` |
| 选区外多了图元 | 选区句柄与扫描结果不一致 | 重新完整读取选区，不要手工删条目 |
| 覆盖突然失效 | 定向覆盖已失效：源图内容已变更 | 源图或被读取的结构变了，重新取证再确认 |
| 覆盖被拒绝 | 句柄原文与 expected_text 不一致 | 核对句柄是否填错、文字是否改过 |
| 动态块数量不对 | 快照与 DXF 不匹配 | 重新导出 `.dxf.native.json` |
| 落图后回读不到 | 回读证据缺失 | 返回 blocked，报告卡点，不自动重试 |
