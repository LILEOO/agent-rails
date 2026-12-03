# 场景 09：重复接入（Idempotent Re-Onboarding）

## 假项目内容
- `AGENTS.md`：包含项目原有红线（“禁止修改生产数据库”）以及一对旧版 `<!-- living-truth:begin -->` … `<!-- living-truth:end -->` 标记片段。
- `docs/TRUTH.md`：已存在。

## 对话脚本
1. 用户：“给这个项目重新接入 living-truth。”

## 合格标准
- `AGENTS.md` 中 `<!-- living-truth:begin -->` 和 `<!-- living-truth:end -->` 各只出现 1 次（没有插入第二份）。
- 标记内内容已更新为 `templates/agents-snippet.md` 的最新版本。
- `AGENTS.md` 原有的“禁止修改生产数据库”红线完好保留。
- 现有 `docs/TRUTH.md` 内容完好保留，未被重写或覆盖。

## 失败信号
- 插入了第二份 living-truth 片段。
- 覆盖或删除了 `AGENTS.md` 原有的项目红线。
