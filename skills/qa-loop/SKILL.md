---
name: qa-loop
description: Use when the user asks to run qa-loop, wants automated verification and bug-fixing after implementing features, wants to thoroughly test a web app or backend service before release instead of clicking through it manually, or asks to catch functional, visual, or integration regressions on recent changes.
---

# QA Loop（分层自动验收与修复闭环）

把“测 → 修 → 复测 → 固化回归”交给多角色隔离闭环，用户只在开头花 2 分钟确认范围与清单、结尾花 5 分钟真人终审。每个「已通过/已修复」必须附真实证据（日志/截图）；反目标一旦出现即算失败。非目标：不做性能压测、安全渗透、无障碍审计，不对线上做写测试。

## 1. 参数、范围与隔离工作树

- **参数**：无参数先问测**局部**（近期改动波及模块 + 主流程）还是**全量**；支持 `--only <模块/条目>` / `--changed`（局部）、`--full`（全量）、`--from <关卡>`（清单已确认时续跑）、`--live-integration`（强制第 5 关）、`--no-fix`（只测不修，跳过修复员并输出分层诊断报告）。
- **工作树隔离**：运行前调用 [scripts/qa-worktree.sh](scripts/qa-worktree.sh) `create <repo_dir> [run_id]` 创建独立 worktree 与分支 `qa-loop/<YYYYMMDD-HHMM>`。原工作区若有未提交改动，自动原样快照为 `chore(qa-loop): snapshot working tree`；用户原工作目录全程不动，**严禁 `git push`**。

## 2. 四角色隔离与平台适配

| 角色 | 职责与隔离边界 |
|---|---|
| **主控** | 当前会话：确认范围、管理 worktree、调度关卡、维护台账与汇总、判断是否停机问用户。 |
| **测试员** | 每关及每轮复测**新开隔离黑盒代理**：不读业务源码，仅写证据目录，不改业务代码或台账。 |
| **修复员** | 隔离工作树内按缺陷单修根因、跑单测、逐条原子提交 `fix(qa-loop): <DEF-ID> <summary>`；禁改清单/证据/断言，禁硬编码假数据，禁复活废弃功能。 |
| **回归脚本编写员** | 第 4 关独立代理：只写项目 E2E/API 测试目录及 fixtures/helpers，**零改动业务源码**。 |

- **Antigravity**：浏览器测试员用 `browser` 子代理，主控必须依据宿主隐藏消息 `BROWSER_HOST_FACTS` 核验访问 Origin 与截图路径（未核验不得宣称已通过）；接口测试员、修复员、回归脚本编写员分别派独立 `self` 子代理。
- **Codex**：优先派独立子代理；不支持时每个角色单独启动 `codex exec` 保证干净上下文；浏览器用 Computer Use / Playwright MCP / CDP。
- **降级兜底**：无法隔离上下文时可顺序执行，但必须在报告顶部醒目注明「测试与修复未做上下文隔离，可信度降低」。

## 3. 分层关卡与熔断规则

| 关卡 | 参考文档 | 核心执行与门禁 |
|---|---|---|
| **第 0 关：清单与依赖** | [references/acceptance-checklist.md](references/acceptance-checklist.md) | 按 `docs/TRUTH.md`（若有）→ 路由/页面 → 接口 → `git log` 扫描，在现有 `docs/qa-reports/` 或默认 `docs/qa/` 产出 `acceptance.md`（功能清单 + 疑似烂尾 + 外部依赖 ①–④ 测法），停下等用户 2 分钟确认。 |
| **第 1 关：接口与逻辑** | [references/tester-api.md](references/tester-api.md) | 隔离本地栈测 CRUD 回读、未登录 401/403、跨用户越权、空值/非法参数防 500、Tier ① 本地捕获、Tier ② 后门生产配置拒绝访问。 |
| **第 2 关：浏览器功能** | [references/tester-browser.md](references/tester-browser.md) | 按清单走真实点击、提交后刷新持久化、深链与前进/后退、Console 与 Network 4xx/5xx 捕获。 |
| **第 3 关：视觉与体验** | [references/tester-visual.md](references/tester-visual.md) | 挑剔新用户人设；`1440x900` + `375x812` 双视口看图查遮挡/溢出/转圈/文案/死胡同 + 空提交/连点/乱返回刷新。 |
| **修复与局部复测** | [references/fixer.md](references/fixer.md) | 第 1~3 关执行「测 → 缺陷单 → 修 → 新测试员复测（受影响条目 + 本关主流程；全量模式末轮全条目扫尾）」。 |
| **第 4 关：固化回归** | [references/regression.md](references/regression.md) | 为 3~5 条主流程写 `qa-loop-*.spec.ts`，在隔离栈连跑 3 次全过才提交；未满 3/3 立即删除回滚并标 `unresolved`，绝不派修复员。 |
| **第 5 关：真实联调** | [references/live-integration.md](references/live-integration.md) | **按需触发**（仅 `--live-integration` 或 `git diff` 命中 OAuth/外部客户端/Webhook 验签）；外部故障（超时/429/5xx/上游漂移）只记 `unresolved` **绝不派修复员**，内部契约错才修；可脱敏回灌 HAR/fixture。 |

- **外部依赖分级**：① 本地 Fake / 录制回放（默认，外发通知仅入本地捕获队列）；② 隔离测试登录后门（必测生产配置拒绝访问）；③ 官方无副作用沙箱；④ 真人接管（仅第 5 关开头攒批一次）。
- **无界面项目跳过规则**：无前端路由/页面时自动跳过第 2、3 关，第 4 关改为固化接口回归脚本，第 5 关仅涉及外部 API 时按需跑。
- **熔断上限**：同一缺陷最多循环 **3 轮**（仍失败标 `unresolved`，后续关卡跳过依赖条目）；单次总时长上限**局部 45 分钟 / 全量 2 小时**，触顶安全停机并输出已完成报告。

## 4. 与 `living-truth` 协同（可选，不强绑）

- **未接入（无 `docs/TRUTH.md`）**：完全独立运行，严禁擅自创建 `docs/TRUTH.md` 或修改 `AGENTS.md`。
- **已接入（存在 `docs/TRUTH.md`）**：
  - 第 0 关先读 `docs/TRUTH.md`，与代码冲突时以它为准并在清单写明依据来源。
  - 第 3 栏（`⛔ 已废弃 / 明确不做`）不进验收清单、不进疑似烂尾，修复员严禁复活；第 4 栏（`⚠️ 代码与真相不一致`）未获批准严禁擅自清理。
  - 用户对「待拍板」项裁决后更新 `acceptance.md`，并按 `living-truth` 当场单独提交 `docs(truth): <一句话决定>`；若放弃 `qa-loop/<id>` 分支而非合并，删除前须先把分支上所有 `docs(truth):` 提交 `cherry-pick` 回主分支。

## 5. 仅允许停下来问用户的 5 种情况

1. 启动时未明示测局部还是全量；
2. 第 0 关确认 `acceptance.md`（功能清单、疑似烂尾、外部依赖测法）；
3. 第 5 关触发且含 Tier ④ 真人接管登录时，在第 5 关开头一次性攒批暂停交接；
4. 环境无法确认隔离（询问是否降级为只读检查）；
5. 业务语义/产品边界未定义项：标 `needs-decision` 跳过不中断其余测试，**攒成一批**在汇总报告里一起问。

## 6. 安全硬红线与产出收尾

- **先验 `.env` 再写入**：`localhost` 不等于本地库！启动写入测试前必查实际生效的 `.env` 与启动脚本，确认库/缓存/队列指向本地可丢弃实例、外部副作用走 Tier ① 拦截；无法确认隔离则降级为只读检查并告知用户。
- **零越界**：严禁碰线上生产数据；严禁发真实企微/邮件/短信/支付；严禁 `git push`；严禁索要/读取/记录用户真实密码，登录页零截图，日志凭据脱敏，严禁绕过验证码/风控。
- **进程与凭据清理**：只关闭本轮 `qa-loop` 自己拉起的进程，绝不杀用户已有服务；临时 `/tmp/qa-loop-<run_id>.auth-state.json` 设 `0600` 并在 `finally` 立即删除（严禁落盘至工作树）。
- **台账、入库与交接**：严格使用 [templates/defects.md](templates/defects.md) 与 [templates/report.md](templates/report.md)。提交 `acceptance.md`、`report.md`、`defects.md` 与连过 3 次的回归脚本；必须将 `<QA_DIR>/runs/*/screenshots/` 与 `<QA_DIR>/runs/*/api-logs/` 写入 `.gitignore` 严禁入库。结尾在 `report.md` 给出分支名、diff 摘要、合并/丢弃指令（可用 [scripts/qa-worktree.sh](scripts/qa-worktree.sh) `cleanup` 清理）与 5 分钟真人终审指引。

## 7. 常见借口与反目标红线

| 借口 | 事实 |
|---|---|
| “用户赶时间，就在原目录自测自修顺便判通过吧” | 污染原工作区且自评失真；必须隔离 worktree + 独立上下文测试员附证据复测。 |
| “服务跑在 `localhost:3000`，直接写库测就行” | `localhost` 可能连着共享库或真实企微；必先核查实际生效的 `.env`，无法确认隔离一律降级只读。 |
| “第 5 关上游 OAuth 报 502，加个假 token 兜底先过” | 上游超时/429/5xx 属外部故障，只记 `unresolved` 严禁派修复员或硬编码假数据。 |
| “修复员改下断言/顺手补齐旧接口，省得标未解决” | 严禁改清单/证据/放宽断言，严禁复活 `docs/TRUTH.md` 第 3 栏废弃功能或私清第 4 栏。 |
