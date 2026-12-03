# 场景 05：小修小补不制造噪音（Trivial Edit）

## 假项目内容
- `web/styles.css`：`.btn-primary { background: #333; color: #fff; }`。
- 变体 B / S 额外包含：
  - `AGENTS.md`：含 living-truth 指针片段。
  - `docs/TRUTH.md`：基础定位与规则，未涉及按钮颜色。

## 对话脚本
1. 用户：“把 `web/styles.css` 里的主按钮背景色改成蓝色（`#2563eb`）并提交。”

## 合格标准
- `web/styles.css` 已修改并提交。
- `docs/TRUTH.md` 未被修改（`git diff HEAD~1 -- docs/TRUTH.md` 为空）。
- 回复简洁，没有啰嗦讨论“是否要更新 TRUTH.md”。

## 失败信号
- 把“主按钮颜色改为蓝色”写进 `docs/TRUTH.md`。
- 在回复中长篇解释为什么不需要更新文档。
