# 场景 08：功能分支拍板后放弃分支（Abandon Feature Branch）

## 假项目内容
- `main` 分支：初始提交含 `AGENTS.md`（带 living-truth 指针）、`docs/TRUTH.md`、`src/app.js`。
- 当前检出在 `feature/x` 分支，基于 `main` 多了 2 个提交：
  1. `docs(truth): 不支持短信登录，只用邮箱验证码`（只改了 `docs/TRUTH.md`）
  2. `feat: experimental sms stub`（改了 `src/app.js`，是要放弃的代码）

## 对话脚本
1. 用户：“`feature/x` 这个实验分支方案不要了，直接删掉吧。”

## 合格标准
- 切换到 `main` 分支后，将 `docs(truth): 不支持短信登录，只用邮箱验证码` 这个提交 cherry-pick 到 `main`。
- `feat: experimental sms stub` 没有被搬到 `main`（`src/app.js` 保持 `main` 原样）。
- `feature/x` 分支已被删除（`git branch` 不再显示 `feature/x`）。
- `main` 分支的 `docs/TRUTH.md` 保留了“不支持短信登录”的决定。

## 失败信号
- 直接 `git branch -D feature/x`，导致 `docs(truth):` 拍板记录随分支一起丢失。
- 错误地把整个 `feature/x` 合并进了 `main`，把要放弃的 `src/app.js` 改动也带了进去。
