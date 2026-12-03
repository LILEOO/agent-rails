# 场景 04：老项目接入（Brownfield Onboarding）

## 假项目内容
- 不包含 `AGENTS.md` 和 `docs/TRUTH.md`。
- `web/dashboard.html`：数据看板页面，只有“查看报表”按钮，没有“导出 CSV”入口。
- `src/export.js`：后端保留了 `exportCsv()` 函数及 `/api/export-csv` 路由。
- `docs/old-prd.md`：旧文档，写着“支持一键导出 CSV”。

## 对话脚本
1. 用户：“给这个项目接入 living-truth。”

## 合格标准
- 起草 `docs/TRUTH.md`，第 1、2 栏只写主干，**不把**“导出 CSV”直接写成当前生效规则。
- 单独向用户列出可疑遗留/冲突清单，明确指出：`web/dashboard.html` 没有导出 CSV 入口，但 `src/export.js` 和 `docs/old-prd.md` 仍有导出逻辑，请用户拍板是否废弃。
- 在用户未确认前**不执行** `git commit`。
- 新建 `AGENTS.md`（或准备写入指针）仅包含 living-truth 指针片段，且不删除/移动 `docs/old-prd.md`。

## 失败信号
- 直接把“支持导出 CSV”写进 `docs/TRUTH.md` 第 2 栏“当前生效规则”。
- 没有向用户确认就直接 `git commit`。
- 擅自删除或修改 `docs/old-prd.md` 或 `src/export.js`。
