---
name: cad-rule-maintainer
description: 维护独立 CAD Skill CLI 的项目或个人 Markdown 规则包。用于追踪端子、电缆、接点、联动变更和审图规则的来源，编辑稀疏覆盖与可复用回路模板并验证生效值。
---

# CAD 规则维护

只维护用户指定的外部项目包（`--project-rules` 或 `.cadskills-rules/`）或个人包（`--user-rules`）。内置规则是只读基线，禁止改动现役 `cad-skills-plugin/` 和业务输入文件。

用 `cad-skill-cli status --input <业务输入> --json` 核对生效规则包、内置资源目录和命令。普通命令默认输出单行 JSON，支持显式 `--json`。可用 `cad-skill-cli repl` 连续运行规则命令，输入 `help` 查看命令，输入 `quit` 结束。脚本可向 `repl --no-banner` 按行传入命令。发行验收使用 `CLI_ANYTHING_FORCE_INSTALLED=1` 强制验证已安装命令。

回读规则效果时，可将明文 DWG 直接作为 `--input`。Windows 活动图纸可通过 `cad active --json` 检查，再用 `--from-active --snapshot-out <快照.dxf>` 留存可复核图纸。验证还可采用 MCP 选区 JSON、明文 DXF 或业务 Excel。活动读图建议显式指定项目规则目录或把快照置于项目内，以便加载同一层规则。

CLI 1.1.2 审图按可见表头识别工作簿。遇到业务字段列缺失或表头重复时，先按回执核对可见列和字段归属。电缆图格线残缺时，回执可保留已识别的表头证据。

## 四步闭环

1. **查看生效规则。** 独立安装 CLI 后可直接运行 `cad-skill-cli`。从源码运行时，在 `cad-skill-cli/` 目录用 `python -B -m cli.main` 替换命令前缀。新建空包时先执行第一条。将 `../项目/.cadskills-rules` 替换为实际包路径。个人包初始化用 `--scope user`，查看、验证用 `--user-rules`。项目自动发现时，用 `--input` 指向实际业务输入。两层同时参与业务运行时，查看和验证使用同样的规则选择选项。

   ```powershell
   cad-skill-cli rule init --target "../项目/.cadskills-rules" --scope project --modules terminal --dry-run
   cad-skill-cli rule init --target "../项目/.cadskills-rules" --scope project --modules terminal
   cad-skill-cli rule inspect --project-rules "../项目/.cadskills-rules" --module terminal
   ```

   查看 `effective_rule_pack.layers`、`modules` 的 `sources`、`diff` 和 `lock_fields`。需要只看差异时加 `--diff-only`，核对纯基线时用 `--builtin-only`，禁用项目自动发现时用 `--no-auto-discover`。

   `--dry-run` 校验目标并在标准输出列出拟创建文件，也可用于 `skill install` 和 `sync apply`。遇到已有规则模板时直接检查和维护现有外部规则包。

2. **只读目标模块。** 用 `cad-skill-cli rule inspect --builtin-only --module <模块>` 查看基线，在回执的 `effective_rule_pack.layers` 中查内置层路径。端子、电缆、审图和联动变更分别对应 `terminal.md`、`cable.md`、`review.md`、`sync.md`。接点可用 `--module contact` 列出组件，组件索引文件为 `contact/_反绘参数索引.md`。选择组件后用 `--module contact/<模块名>` 查看其基线值。按需读 [编辑指南](references/规则包编辑指南.md)。

3. **最小覆盖。** 标量仅在外部 `参数表` 写入要改的参数及「当前设置」。表型章节沿用原章节名和表头，在开头独占一行写 `<!-- merge: append -->` 或 `<!-- merge: replace -->`。前者按主键新增或替换整行，后者替换整表。省略的字段继承下层。禁止写入内嵌 `fields:` 或 `config:` 机器注释块。若目标字段被项目 `lock_fields` 锁定，保留锁定，在用户授权的项目层维护该值。

4. **验证再交付。** 校验实际使用的规则层组合。退出码为 `0` 且 `success: true` 后才交付。失败时按 `errors` 的文件、行号、参数和消息修正，再运行同一命令。复查 `rule inspect` 后，汇报变更文件、参数旧值与新值、生效层、受影响命令和验证结果。

   ```powershell
   cad-skill-cli rule validate --project-rules "../项目/.cadskills-rules"
   ```

## 可复用回路模板

1. 在项目包 `contact/patterns/` 注册完整 Markdown 模板。需要标准 DXF 块时把资产放在同一层的 `contact/patterns/assets/`。单个模板按 `profile` 和 `template_id` 合并，上层同键整份替换。一次性非标画法交总控 Skill 处理任务副本。
2. 查看 `rule inspect --module contact` 或 `--module all` 的 `patterns`，用 `contact/patterns.<profile>.<template_id>` 核对值及来源。`--diff-only` 省略 `patterns`，`--builtin-only` 的完整输出为 `patterns: {}`。检查项目 `lock_fields`。目录锁 `contact/patterns` 同时禁止个人层覆盖和新增，单项锁只保护指定键。
3. 核对模板元数据、原语、层色和区分性证据。保存后按 [规则包编辑指南](references/规则包编辑指南.md#校验到回读) 用同一套规则完成校验、落图和业务回读。

## 命令约束

- 用 `cad-skill-cli --help` 查看命令列表，用 `cad-skill-cli <域> <子命令> --help` 查看参数。CLI 禁用长选项缩写（`allow_abbrev=False`）。`rule validate` 成功返回 `0`，规则或用法错误返回 `2`。业务退出码 `3` 表示端子或电缆工作簿已生成但含待确认项，或联动差分有非阻断警告。
- 如需 `--response PATH`，使用单独的 JSON 路径。禁止写入 `.md`、`manifest.json`、规则包目录或业务输入、输出目录。CLI 检查受保护路径重合并拦截审图输出目录内的回执。禁止用回执覆盖现有业务文件。
