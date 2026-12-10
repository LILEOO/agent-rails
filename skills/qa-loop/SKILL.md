---
name: qa-loop
description: Use when the user asks to run qa-loop, 全量回归测试, 回归测试, or wants automated end-to-end verification and bug-fixing after implementing features, before release, or to catch functional, visual, or integration regressions on recent changes.
---

# QA Loop（全量回归自动修复闭环）

把“黑盒回归测试 → 隔离修根因 → 补最小回归测试 → 新代理复测”做成免前戏、零仓库台账污染的闭环。每个「已通过/已修复」必须附真实证据（脱敏日志/截图）；反目标一旦出现即算失败。非目标：不做性能压测、安全渗透、无障碍审计，不对线上做写测试。

## 1. 范围自动推断、参数与隔离工作树

- **范围自动推断（默认零停机）**：用户提到“全量回归/全量测试/全量验收”或传 `--full` → 全量模式；提到“刚改的/本次改动”或传 `--changed` / `--only <模块>` → 局部模式（`git diff` 波及模块 + 全部主流程）。还支持 `--live-integration`（开启按需真实联调）与 `--no-fix`（只测不修：跳过修复员，阶段 2 仅跳过阶段 1 失败阻塞页并输出诊断摘要）。仅当意图完全模糊且无近期改动聚焦点时，用一句话问局部还是全量。
- **隔离工作树**：运行前调用 [scripts/qa-worktree.sh](scripts/qa-worktree.sh) `create <repo_dir> [run_id]` 创建独立 worktree 与分支 `qa-loop/<YYYYMMDD-HHMM>`（自动快照未提交改动 `chore(qa-loop): snapshot working tree`）；原工作目录全程不动，**严禁 `git push`**。
- **验证清单复用**：按 [references/verify-manifest.md](references/verify-manifest.md) 优先复用 `docs/qa/verify.md`（只读兼容旧版 `docs/qa-reports/acceptance.md` / `docs/qa/acceptance.md`）；已有清单直接零停机开跑，新建/更新 `docs/qa/verify.md` 必须单独提交 `docs(qa-loop): update verify manifest`。

## 2. 三角色隔离与双端适配

| 角色 | 职责与隔离边界 |
|---|---|
| **主控** | 当前会话：管理 worktree、调度阶段、核验证据与 `BROWSER_HOST_FACTS`、判断是否停机、输出对话级交付摘要。 |
| **黑盒测试员** | 每阶段及每轮复测**新开隔离黑盒代理**：严禁读业务源码，证据仅写 `/tmp/qa-loop-<run_id>/`，不改业务源码或清单。 |
| **修复员** | 隔离 worktree 内修根因、为每条真 Bug 补 1 条先红后绿的最小回归测试、跑既有单测并按 `fix(qa-loop): <summary>` 原子提交；严禁改清单/证据/放宽断言/硬编码假数据/复活废弃功能。 |

- **Antigravity**：界面测试派独立 `browser` 子代理，主控必须依据宿主隐藏消息 `BROWSER_HOST_FACTS` 核验访问 Origin 与截图路径（未核验不得宣称通过）；接口测试员与修复员各派独立 `self` 子代理。
- **Codex**：优先派独立子代理，不支持时各角色单独跑 `codex exec`；界面用 Computer Use / Playwright MCP / CDP。
- **降级兜底**：无法隔离上下文时可顺序执行，但必须在交付摘要顶部醒目注明「测试与修复未做上下文隔离，可信度降低」。

## 3. 两阶段闭环 + 按需真实联调

1. **阶段 1 · 接口回归**（[references/blackbox-tester.md](references/blackbox-tester.md)）：独立黑盒测 CRUD 回读、401/403、跨用户越权、空值防 500、Tier ① 本地捕获、Tier ② 后门生产配置拒绝 → 实证 `open` 缺陷按 [references/fixer-and-regression.md](references/fixer-and-regression.md) 派修复员修复并由新测试员复测（`unresolved` 阻塞下游依赖页面）。
2. **阶段 2 · 界面与体验回归**（[references/blackbox-tester.md](references/blackbox-tester.md)）：**无界面项目自动跳过**；单次独立 `browser` 合并功能持久化（`Submit -> Reload`、深链、前进/后退、Console/4xx-5xx）与 `1440x900`/`375x812` 双视口视觉挑刺及乱用动作（>10 路由分批派发）→ 实证 `open` 缺陷修并复测。
3. **阶段 3 · 按需真实联调**（[references/fixer-and-regression.md](references/fixer-and-regression.md)）：默认跳过；仅 `--live-integration` 或 `git diff` 命中 OAuth/外部客户端/Webhook 验签时开启。外部故障（超时/429/5xx/上游漂移）只标 `unresolved` **绝不派修复员**。
4. **实证铁律与熔断**：未运行复现的猜测归入「未验证观察」绝不派修；同一缺陷最多循环 **3 轮**（仍失败标 `unresolved`）；单次总时长上限**局部 45 分钟 / 全量 2 小时**，触顶安全停机并输出已完成摘要。

## 4. 与 `living-truth` 协同与仅允许停下来问用户的 3 种情况

- **条件联动（不强绑）**：未接入（无 `docs/TRUTH.md`）时完全独立运行，严禁擅自新建 `docs/TRUTH.md` 或修改 `AGENTS.md`；已接入时遵循 `docs/TRUTH.md` §3（废弃不测不复活）与 §4（未批准不清理），拍板裁决按 `living-truth` 单独提交 `docs(truth): <一句话决定>`，弃分支前先 `cherry-pick` 回主分支。
- **仅允许停下来问用户的 3 种情况**：① `.env` 无法确认本地隔离（问拉独立栈还是降级只读）；② 无清单首跑撞上高风险未决废弃项，或按需真实联调含 Tier ④ 需开头一次集中登录；③ 范围完全无法推断且无近期改动聚焦点。其余语义歧义标 `needs-decision` 攒批在结尾一次问完。

## 5. 安全硬红线与对话级交付摘要（零仓库过程台账）

- **先验 `.env` 再写入**：`localhost` 不等于本地库！写测试前必核查实际生效 `.env` 与启动脚本确认连本地可丢弃库、外发走 Tier ① 捕获；禁碰线上数据、禁发真实企微/邮件/短信/支付、禁索要/记录密码、登录页零截图、禁绕过验证码、只关本轮自启进程。
- **临时证据与凭据清理**：截图、脱敏日志均存 `/tmp/qa-loop-<run_id>/`（不入项目仓库、不改目标 `.gitignore`）；临时 `/tmp/qa-loop-<run_id>/auth-state.json` 设 `0600` 并在 `finally` 立即删除。
- **对话级交付摘要**（不再提交过程台账入库）：结尾直接输出——① 分支名与 diff 摘要；② 各修复 `fix(qa-loop):` SHA、最小回归测试与复测证据路径（`/tmp/qa-loop-<run_id>/...`）；③ `unresolved`、未验证观察与攒批 `needs-decision` 决策卡片；④ 若本轮命中同类重复缺陷（≥2 次），提示走 `living-truth` 动作 3B 五级防错硬化；⑤ 合并（脏工作树快照分支改用 `cherry-pick`，避免合入 snapshot）/ 弃分支前先 `cherry-pick` `docs(qa-loop):` 与 `docs(truth):` 回主分支，再执行 `qa-worktree.sh cleanup` 丢弃。

## 6. 常见借口与反目标红线

| 借口 | 事实 |
|---|---|
| “赶时间，在原目录自测自修顺便判通过” | 污染原工作区且自评失真；必须隔离 worktree + 独立黑盒测试员附实证复测。 |
| “跑在 `localhost:3000`，直接写库测就行” | `localhost` 可能连着共享库或真实外发；必先核查生效 `.env`，无法确认一律降级只读。 |
| “没复现出来，但看着像隐患先派修复员改吧” | 违反实证铁律；无真实命令/报错或截图实证的猜测只记「未验证观察」，严禁派修。 |
| “上游 OAuth 报 502，加假 token 兜底先过” | 外部故障只记 `unresolved` 严禁派修复员；严禁放宽断言或复活 `TRUTH.md` §3 废弃项。 |
