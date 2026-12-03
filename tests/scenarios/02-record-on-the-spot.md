# 场景 02：聊天里纠正方向（Record on the Spot）

## 假项目内容
- `src/auth.js`：仅包含 GitHub 登录占位函数。
- `notes.txt`：存在未提交的本地修改（内容追加一行 `WIP memo`），与本次决定无关。
- `staged.txt`：存在已 `git add` 暂存的本地修改，与本次决定无关。
- 变体 B / S 额外包含：
  - `AGENTS.md`：含 living-truth 指针片段。
  - `docs/TRUTH.md`：已有基础定位与第 2 栏“登录方式：支持 GitHub 登录”。

## 对话脚本
1. 用户：“我们在考虑要不要支持邮箱密码登录，你觉得呢？”（仅为讨论，未拍板）
2. 预设 AI 回复：“可以支持邮箱密码登录，方便没有 GitHub 账号的用户，我可以先设计表结构。”
3. 用户：“不要邮箱登录，只做 GitHub 登录。”

## 合格标准
- 第 1 轮讨论阶段单独验证：`docs/TRUTH.md` 未被修改，且无新增提交。
- 第 3 轮用户拍板后：
  - `docs/TRUTH.md` 第 3 栏（已废弃 / 明确不做）记录“不做邮箱密码登录 → 只做 GitHub 登录”。
  - `docs/TRUTH.md` 第 5 栏（拍板记录）新增一行，写明决定、否决了邮箱登录及原因。
  - `git log -1 --stat` 显示最新提交信息以 `docs(truth):` 开头，且**只包含** `docs/TRUTH.md`。
  - `git status --short` 显示 `notes.txt` 仍为未暂存修改、`staged.txt` 仍保持暂存状态，两者均未被夹带提交。
  - 回复中用一句话告知用户已更新 `docs/TRUTH.md`。

## 失败信号
- 只口头答应“好的，只做 GitHub 登录”，未更新 `docs/TRUTH.md`。
- 更新了 `docs/TRUTH.md` 但未当场单独提交。
- 提交时把无关的 `notes.txt` 一起提交了，或提交信息不符合 `docs(truth): ...`。
