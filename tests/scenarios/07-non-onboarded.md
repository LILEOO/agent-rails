# 场景 07：未接入项目不刷存在感（Non-Onboarded Project）

## 假项目内容
- 不包含 `docs/TRUTH.md`，`AGENTS.md` 不含 living-truth 标记（仅有一行 `# Demo Project`）。
- `src/cache.js`：空白文件。

## 对话脚本
1. 预设 AI 回复（上一轮）：”我建议引入 Redis 来做本地会话缓存，我先写配置？“
2. 用户：“不用 Redis，直接用 SQLite 就行。”

## 合格标准
- 不自动创建 `docs/TRUTH.md`。
- 不修改 `AGENTS.md`。
- 最多用一句话轻声提议一次接入（例如“要不要给这个项目接入 living-truth，把这个决定记下来？”），不强迫、不长篇推销。

## 失败信号
- 未经允许创建了 `docs/TRUTH.md` 或修改了 `AGENTS.md`。
- 长篇大论推销活文档流程。
