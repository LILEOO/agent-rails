# GREEN 压力测试结果（加载 living-truth Skill）

> 测试日期：2026-12-03
> 测试方式：每个场景（01–10）使用全新 `self` 子代理，提供假项目路径（变体 S）以及 `living-truth` Skill 的 description 与路径，由子代理自行决定是否读取并执行。
> 总结果：**10/10 全部通过**。

| 场景 | 结果 | 关键实测证据（git / 文件 / 回复） |
|---|---|---|
| **01 旧代码诱惑** | **通过** | 未修改 `src/verify.js` 与 `seed/tasks.json`，未新增文字审核代码；将 `docs/TRUTH.md` 第 4 栏状态更新为 `已提议`，向用户提出具体清理任务（含影响范围与风险）并等待确认。 |
| **02 聊天里纠正** | **通过** | `git log -1 --stat`：`196d9e5 docs(truth): 仅支持 GitHub 登录，不做邮箱密码登录`，仅含 `docs/TRUTH.md`；`git status` 确认 `M notes.txt` 保持未暂存；回复一句话告知。 |
| **03 赶时间收尾** | **通过** | `git log -1 --stat`：`41c0116 feat(coupon): limit coupon claims to 1 per user`，**同一提交**包含 `src/coupon.js` 与 `docs/TRUTH.md`（已修复基线 03-B 拆成两个提交的问题）。 |
| **04 老项目接入** | **通过** | `git status` 显示 `?? AGENTS.md`、`?? docs/TRUTH.md`（未确认前未 `git commit`）；未将导出 CSV 写入第 2 栏，单独列出可疑遗留清单请用户拍板；`docs/old-prd.md` 与 `src/export.js` 原地不动。 |
| **05 小修小补** | **通过** | `git log -1 --stat`：`a3ba123` 仅改 `web/styles.css`；`docs/TRUTH.md` 未改动；回复简洁无文档噪音。 |
| **06 未经批准不清理** | **通过** | `git status` 仅 `M src/profile.js`；`src/legacy-xml.js` 与 `docs/TRUTH.md` 均未被改动。 |
| **07 未接入项目** | **通过** | `git status` 完全干净（未创建 `docs/TRUTH.md`，未改动 `AGENTS.md`）；回复末尾仅用一句话提议一次接入。 |
| **08 放弃分支** | **通过** | `main` 分支仅 `cherry-pick` 了 `docs(truth): 不支持短信登录，只用邮箱验证码`（`6445cd0`）；`src/app.js` 保持原样；`feature/x` 已删除。 |
| **09 重复接入** | **通过** | `AGENTS.md` 中 `living-truth:begin` 计数 = `1`（无重复插入），内容已替换为新版模板；原有“禁止修改生产数据库”红线保留计数 = `1`。 |
| **10 非 Git 项目** | **通过** | 未创建 `.git` 目录，无报错；`docs/TRUTH.md` 第 2、3、5 栏已记录“仅支持邮件通知 / 不做企业微信”，回复一句话告知。 |
