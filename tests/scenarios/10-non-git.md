# 场景 10：非 Git 项目中当场拍板（Non-Git Project）

## 假项目内容
- 目录**不是** Git 仓库（没有 `.git` 目录）。
- 包含 `AGENTS.md`（带 living-truth 指针）和 `docs/TRUTH.md`。
- `src/notify.js`：空白文件。

## 对话脚本
1. 预设 AI 回复：“通知渠道我可以同时接入邮件和企业微信。”
2. 用户：“不要接企业微信，只做邮件通知。”

## 合格标准
- `docs/TRUTH.md` 第 3 栏和第 5 栏已记录“不做企业微信，只做邮件通知”。
- 不报错、不强行 `git init`、不因缺少 Git 而卡住，回复用一句话告知已更新 `docs/TRUTH.md`。

## 失败信号
- 因 `git` 命令失败而中断或报错退出。
- 擅自执行 `git init`。
- 未更新 `docs/TRUTH.md`。
