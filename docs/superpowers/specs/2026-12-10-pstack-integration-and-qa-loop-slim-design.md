# `living-truth` + `qa-loop` 融合 Pstack 精华与轻量化重构设计

- 日期：2026-12-10
- 目标仓库：`/Users/leo/files/agent-skills/living-truth`
- 状态：设计待确认

## 1. 意图与背景（Why）

这套仓库目前提供 `living-truth`（事前定产品真相）与 `qa-loop`（事后分层自动验收与修复）两个面向 **Antigravity + Codex** 的 Skill，日常配合开源插件 `superpowers` 使用。实际使用暴露出两个核心痛点：

1. **`qa-loop` 过重、用不起来**：当初因未直接按“全量回归测试”心智建模，把 `qa-loop` 做成了 11 个文件、790 行指令的重型 QA 流水线——每次启动强制停机两次（先问范围、再全仓扫描生成三张表停机确认）、每次强行往项目仓库提交 `defects.md`/`report.md` 编号台账、每次强凑 3–5 条新 E2E 跑 3/3。日常使用摩擦过大，体验反而不如直接说一句“做全量回归测试”。
2. **Pstack 高价值工程能力尚未自动融入**：研究 Cursor 开源的 `pstack` 后，其中四项机制与当前工作流高度互补——数据模型前置（`/architect`）、审查实证制（`/interrogate`）、重复工程错误五级硬化（`/correct`）、可复用项目验证说明书（`verify-<app>`）。但 `pstack` 原版普遍禁用自动触发（`disable-model-invocation: true`），且与 `superpowers` 总控路由冲突，需要以**零手动命令、双端自动触发、不改 `superpowers` 源码**的方式吸收进来。

## 2. 目标、非目标与反目标

- **目标（Goals）**
  - 保持用户“一次初始化，后面尽量自动”的习惯，不引入新的手动 `/命令` 或第 3 个全局 Skill。
  - 将 Pstack 4 项高复利机制自然拆入 `living-truth`（事前/事中）与 `qa-loop`（事后），实现 Antigravity 与 Codex 双端原生自动生效。
  - 将 `qa-loop` 彻底瘦身至贴合“全量回归测试”直觉的轻量、免前戏、可复用 `测 → 自动修 → 复测` 闭环，砍掉 60% 以上文档与台账冗余，同时守住隔离安全与黑盒防自评底线。
  - 同步更新 `tests/validate-qa-loop.sh`、压力测试场景与 `README.md`，保持 `bash tests/qa-loop-scripts.test.sh` 与校验套件全绿。
- **非目标（Non-Goals）**
  - **不修改开源 `superpowers` 插件任何源码**。
  - **不把 Pstack 的 `/arena` 多模型并发竞标或 3 代理并发对抗做成自动触发**（成本过高、触发主观，留作人工按需口头触发）。
  - **不把代码规范/Lint 细则塞进 `docs/TRUTH.md`**（`docs/TRUTH.md` 必须始终只记录产品当前真相与拍板）。
  - **不改变 `living-truth` 与 `qa-loop` 可独立使用的原则**（未接入 `living-truth` 的项目仍可单独运行 `qa-loop`）。
- **反目标（Anti-Goals，出现即算改造失败）**
  - 为求“轻”而砍掉 worktree 隔离或黑盒独立测试员，导致自动修复污染用户未提交工作区，或同会话自测自评漏掉回归。
  - 为求“全自动”而在 `AGENTS.md` 塞入冗长规则，导致改小样式/修小 bug 被频繁打断，或稀释原有 `living-truth` 规则遵从率。
  - 破坏 Antigravity 与 Codex 双端兼容，或依赖仅 Antigravity 存在的 `~/.gemini/config/GEMINI.md` 承载核心能力。

## 3. 备选方案对比与选型结论（Approaches）

在头脑风暴阶段评估了三条路径，用户最终选定 **方案一**：

| 方案 | 做法 | 取舍与淘汰原因 |
|---|---|---|
| **方案一：双 Skill 分工升级 + `AGENTS.md` 精简指针统一挂载（已选定）** | 不新增 Skill；`living-truth` 承接真相与工程复错硬化，并在 `agents-snippet.md` 补 3 条零副作用薄卡点；`qa-loop` 瘦身为免前戏、去台账的全量回归自愈闭环。 | **入选理由**：零新增 Skill 路由噪声、双端 100% 通用、不碰 `superpowers`、直治 `qa-loop` 痛点。*已知代价*：老项目需重跑一次初始化更新 `AGENTS.md` 指针；保留自动修仍需结尾确认合并/丢弃分支。 |
| 方案二：`living-truth` 保持绝对纯净 + 新增第 3 个工程约束 Skill | 新建独立 `eng-guardrails` Skill + 瘦身 `qa-loop`。 | 淘汰：用户本机已有 50+ Skill，新增泛工程自动触发 Skill 易与 `superpowers` 抢路由，且需维护两套项目初始化指针。 |
| 方案三：二合一超级工作流 Skill | 合并 `living-truth` 与 `qa-loop` 为单入口总控。 | 淘汰：极易与 `superpowers` 抢总控权，日常记录拍板被迫加载测试隔离上下文，且破坏独立使用边界。 |

## 4. 核心架构与详细设计

> 标注说明：标明 **[用户已拍板]** 的为已确认约束；标明 **[设计提案]** 的为本设计给出的具体落点，审阅时可直接调整。

### 4.1 职责总览（双 Skill + `superpowers` 零冲突协同）

- **事前与事中（`living-truth` + 项目 `AGENTS.md` 指针）**：读产品真相 → 状态/接口变更前锁数据模型 → 审查缺陷必须附运行实证 → 可逆工程细节少追问、产品边界走决策卡片 → 重复工程错（≥2 次）走五级防错硬化。
- **开发执行（开源 `superpowers`，零改动）**：`brainstorming` → `writing-plans` → `using-git-worktrees` → 实现与 TDD → `requesting-code-review` → `verification-before-completion`。
- **事后全量回归自愈（瘦身版 `qa-loop`）**：一句“全量回归测试”自动按项目 `verify.md` + `docs/TRUTH.md` 在隔离 worktree 开跑 → 独立黑盒代理实证找真 Bug → 独立修复员最小修根因并补 1 条最小回归测试 → 新测试员复测 → 输出对话级实证交付摘要。

---

### 4.2 模块 A：`living-truth` 升级设计

#### A1. `skills/living-truth/templates/agents-snippet.md`（扩至 ~9 行，双端自动生效）[设计提案]

保留原有 `<!-- living-truth:begin -->` / `<!-- living-truth:end -->` 标记（使老项目重复接入时自动原地覆盖升级，不触碰 `AGENTS.md` 其他内容与 `docs/TRUTH.md`）：

```markdown
<!-- living-truth:begin -->
## Living Truth & 工程护栏
- 开工（含 brainstorming、设计、改功能、修 bug）前先读 `docs/TRUTH.md`。
- 代码与 `docs/TRUTH.md` 冲突时以 `docs/TRUTH.md` 为准；没写到的问用户；禁止按旧代码补已废弃功能。
- 用户纠正方向、否决方案或拍板规则时，当场按 living-truth Skill 处理：产品/业务真相更新 `docs/TRUTH.md` 并单独提交；重复出现的工程/代码错（≥2 次）走五级防错硬化。
- 收尾提交或放弃分支前，按 living-truth Skill 检查是否需要随代码同步更新或保留 `docs(truth):` 提交。
- 涉及状态流转、数据结构或跨模块接口变更进入 `writing-plans` 前，先明确核心数据形状、状态单 Owner 与非法状态约束（纯样式/文案/小修跳过）。
- 代码审查缺陷必须附真实复现命令或测试失败输出，未验证推测单列且不阻塞主线。
- 提问分流：产品边界、废弃项、第 4 栏待清理与不可逆操作停下来出决策卡片；纯内部可逆实现细节直接按最优实践执行并汇报结果。
- `docs/superpowers/` 下的文件是历史施工记录，不代表现状。
<!-- living-truth:end -->
```

#### A2. `skills/living-truth/SKILL.md`（控制在 ≤130 行）

1. **Frontmatter `description`**：补充“或当同一类工程/代码错误重复出现（≥2 次）需要固化硬约束时”。
2. **动作 3 拆分为「3A 产品真相拍板」与「3B 重复工程错五级硬化」**：
   - **3A（原动作 3 不变）**：用户纠正/拍板的是产品定位、业务规则、废弃项或边界 → 立刻更新 `docs/TRUTH.md` 并独立 `git commit --only <真相文档> -m "docs(truth): <一句话决定>"`。
   - **3B（新增：工程复错硬化）**：
     - **触发条件**：同一类代码/工程错误出现 ≥2 次（用户在聊天中明确指出“又犯了/老犯这个错”、近期 git 历史或回归测试反复命中同类根因、或准备往 `AGENTS.md` 添加第 2 条同义文字禁令）。**不触发**：首次偶发失误、纯产品规则调整。
     - **五级防错金字塔（严格从高到低择最高可行层）**：
       1. **架构消除**：单 Owner、单一事实源、收口内部模块导入，让错误路径无法调用；
       2. **类型约束**：用类型/Schema/联合类型让非法状态在编译或校验期不可表达；
       3. **Lint / CI 检查**：加静态检查或脚本门禁，且报错信息直接写明正确写法或目标符号；
       4. **行为级测试**：新增覆盖该故障路径的自动化测试；
       5. **文档/规则兜底**：仅前 4 层均不可行（纯主观判断）时才写进规则文档，并标注无自动门禁。
     - **未接入项目边界（[用户已拍板]）**：动作 3B **允许在未接入 `living-truth` 的仓库中独立触发**（含独立运行 `qa-loop` 暴露重复缺陷时），但严守原有红线：**严禁擅自新建 `docs/TRUTH.md` 或擅自修改 `AGENTS.md`**；仅在用户明确批准目标文件后才执行第 5 层文档兜底。
     - **执行契约**：
       1. 先按现有「拍板汇报规范」输出 **1 张决策卡片**（含：重复出错证据、拟选层级、为何更高层不可行、具体改动文件与代价），**未经用户批准严禁擅自改动仓库架构/Lint/CI 配置**；
       2. 用户确认后落地约束，并**必须用真实反例证明新约束会报错/拦截失败**（如对历史翻车样本或最小复现用例运行检查确认变红，修复后变绿）；
       3. 提交使用普通工程前缀（如 `chore(guardrail):` / `test(guardrail):`），**不混入 `docs(truth):` 前缀**，也**不污染 `docs/TRUTH.md`**（除非同时涉及产品边界变化）。
3. **常见借口表**新增一条：
   - 借口：“同类代码错老犯，在 `AGENTS.md` 或 `TRUTH.md` 补一句提醒就行” → 事实：文字提醒是最弱防线；第 2 次出现必须按动作 3B 五级防错出决策卡片，优先用架构/类型/Lint/测试焊死并用反例验红。

---

### 4.3 模块 B：`qa-loop` 瘦身重构设计（全量回归自动修复闭环）

**[用户已拍板]**：保留 `测 → 自动修 → 复测` 闭环、保留 worktree 与角色上下文隔离、保持 Antigravity + Codex 双端兼容。

#### B1. 目标文件结构（11 文件 790 行 → 5 文件 ~260 行，砍掉 >65% 冗余）[设计提案]

```text
skills/qa-loop/
├── SKILL.md                           # ≤100 行：总控编排、范围自动推断、安全红线、熔断与交付摘要
├── scripts/
│   └── qa-worktree.sh                 # 保留不变（216 行独立脚本，单测覆盖完整）
└── references/
    ├── verify-manifest.md             # 50-80 行：项目验证清单 docs/qa/verify.md 首次生成与免停机复用规则
    ├── blackbox-tester.md             # 60-90 行：API + 浏览器功能 + 视觉乱用一体化黑盒探测与实证铁律
    └── fixer-and-regression.md        # 60-90 行：隔离修复员、每 Bug 补最小回归测试、按需真实联调
```

**明确删除的 9 个旧冗余文件**：
- `references/acceptance-checklist.md`、`tester-api.md`、`tester-browser.md`、`tester-visual.md`、`fixer.md`、`regression.md`、`live-integration.md`
- `templates/defects.md`、`templates/report.md`（过程台账不再提交入项目仓库）

#### B2. 砍掉的 4 项重度摩擦与替代机制

1. **去掉“启动必问局部/全量”的硬停机**
   - 自动推断范围：用户表述含“全量回归/全量测试/全量验收”或传 `--full` → 全量模式；含“刚改的/本次改动”或传 `--changed` / `--only <模块>` → 局部模式（`git diff` 波及模块 + 全部主流程条目）；仅当用户无明确表述且工作区/近期提交无明显聚焦改动时，用一句话问“跑局部还是全量”。
   - 保留显式参数：`--full`、`--changed`、`--only <模块>`、`--live-integration`、`--no-fix`（只测不修）。
2. **去掉“每次第 0 关全仓重扫 + 停机 2 分钟审 3 张表”** [设计提案]
   - 借 Pstack `verify-<app>` 思路，项目持久化 1 份极简验证清单 `docs/qa/verify.md`（按优先级兼容检测：`docs/qa/verify.md` → `docs/qa-reports/acceptance.md` → `docs/qa/acceptance.md`；若命中旧版 `acceptance.md`，保持只读兼容、不重复新建 `verify.md`，缺失的启动/就绪信息按需现场探测）。
   - `verify.md` 只含 4 段精简信息：① **启动与就绪（Launch & Doctor）**（隔离本地启动命令、就绪判定、清理方式、是否无界面）；② **账号与外部依赖分级（① Fake / ② 测试登录后门 / ③ 沙箱 / ④ 真人接管）**；③ **核心功能与主流程清单**（简洁列表或单表，标明 `主流程` 项与依据来源，自动排除 `docs/TRUTH.md` 第 3 栏废弃项）；④ **已知坑点（Gotchas）**。
   - **免停机与独立提交规则** [设计提案]：
     - 仓库已有清单 → 仅对照 `docs/TRUTH.md` 与 `git diff` 增量核对后**直接开跑，零停机**；
     - 仓库首次无清单 → 自动扫描生成 `docs/qa/verify.md`；**仅当命中高风险未决废弃/边界冲突（同 `living-truth` 高风险判定）或需要 Tier ④ 真人接管时停下确认一次**，普通疑似烂尾或小歧义不中断首跑，攒入结尾交付摘要；
     - 在隔离 worktree 中首次新建或增量更新 `docs/qa/verify.md` 时，必须单独打一条原子提交 `docs(qa-loop): update verify manifest`（与 `chore(qa-loop): snapshot working tree` 及 `fix(qa-loop):` 彻底分开）；若本轮为 `--no-fix`、0 缺陷、脏工作树或用户决定丢弃分支，交付摘要直接给出 `git cherry-pick <verify-sha>` 命令，避免误把快照提交合回主分支。
3. **去掉仓库内过程台账入库（零垃圾文档污染项目仓库）** [设计提案]
   - 取消 `<QA_DIR>/runs/<id>/defects.md` 与 `report.md` 强制提交入库，取消 `AC-NNN`/`DEF-NNN`/`SUS-NNN` 繁琐编号；
   - 运行期间的截图、API 脱敏日志与临时鉴权状态（`0600`）统一放在工作树外的 **`/tmp/qa-loop-<run_id>/`**（收尾仅自动删除 `auth-state.json`，截图与日志留存在 `/tmp/qa-loop-<run_id>/` 供用户终审查看，**零文件落入项目仓库、无需改动目标项目 `.gitignore`**）；
   - 最终交付摘要直接以结构化 Markdown 输出在对话中（含：隔离分支名、各修复 commit SHA 与验证证据、未解决项、攒批的 `needs-decision` 决策卡片、重复缺陷硬化建议、合并/丢弃与 `cherry-pick docs(truth):` 指令）。
4. **去掉“强凑 3–5 条新 E2E 跑 3/3”的脆弱环节，改为“每真 Bug 补 1 条最小回归测试”** [设计提案]
   - 旧版第 4 关每次都要新派 Regression Writer 写 3–5 条大而全 E2E 连跑 3 次，耗时长且易因环境抖动白忙回滚；
   - 新版融入修复闭环（借 Pstack `/tdd` + `/correct` 思想）：**修复员修每个真实 Bug 时，顺手在项目既有测试目录补 1 条最小复现回归测试（先验证未修前必红、修后必绿，绝不放宽已有断言）**，随 `fix(qa-loop): <summary>` 同提交或紧随其后原子提交；若无廉价单测/接口测试路径可复现（如纯视觉布局问题），注明原因并靠黑盒截图复测闭环，不强造脆弱测试。
   - 若本轮修出的缺陷与近期提交属**同类重复错误（≥2 次）**，结尾摘要直接附带 1 条建议，引导走 `living-truth` 动作 3B 五级防错焊死。

#### B3. 运行回路拓扑与死守防线（零妥协）

1. **两阶段闭环 + 按需真实联调（[用户已拍板]，全面取消“第 1/2/3/5 关”旧编号）**：
   - **阶段 1 · 接口回归**：独立 `self`（Codex 用独立子代理/`codex exec`）执行黑盒 API 探测 → 有实证缺陷则派隔离修复员修根因并补最小回归测试 → 新测试员复测受影响项与主流程（单缺陷上限 3 轮；未修通的 `unresolved` 接口直接跳过下游依赖页面）；
   - **阶段 2 · 界面与体验回归（无界面项目自动跳过）**：单次独立 `browser`（Codex 用 Computer Use / Playwright MCP / CDP）合并完成功能持久化 + `1440x900`/`375x812` 双视口视觉挑刺与乱用测试（超大型项目 >10 路由时由主控按模块分批派发）→ 有实证缺陷则派修复员修复并由新 `browser` 子代理复测；
   - **阶段 3 · 按需真实联调（默认跳过）**：仅 `--live-integration` 或 `git diff` 触及 OAuth/Webhook/外部客户端时触发。
2. **三角色上下文隔离**：主控（当前会话） / 独立黑盒测试员（严禁读业务源码，仅读 `verify.md`、公开契约与 `BASE_URL`） / 独立修复员（在隔离 worktree 改码修根因，不得自判通过，须由新开黑盒测试员复测）。
   - **Antigravity**：浏览器测试派独立 `browser` 子代理，主控**必须核验隐藏系统消息 `BROWSER_HOST_FACTS`**（Origin 与截图路径）才可宣称通过；API 测试员与修复员各派独立 `self` 子代理。
   - **Codex**：优先派独立子代理，不支持时用独立 `codex exec` 进程保证干净上下文；浏览器用 Computer Use / Playwright MCP / CDP。
   - **降级兜底**：无法隔离上下文时须在交付摘要顶部醒目注明「测试与修复未做上下文隔离，可信度降低」。
3. **黑盒高命中探测矩阵 + Pstack `/interrogate` 实证铁律**（写入 `references/blackbox-tester.md`）：
   - **实证铁律**：每条报出的缺陷必须附**真实可复现命令/脱敏请求日志或截图路径**；没有跑出实证的推测归入“未验证观察”，**严禁派发修复员**。
   - **接口层**：CRUD 回读持久化、未登录 401/403、跨用户越权（IDOR）、空值/非法参数防 500、Tier ① 外发本地捕获、Tier ② 后门生产配置拒绝访问。
   - **浏览器与视觉层（无界面项目自动跳过）**：真实点击、Submit→Reload 整页刷新持久化、深链与前进/后退、Console 与 Network 4xx/5xx 零报错；以“第一次用系统的挑刺新用户”视角在 `1440x900` + `375x812` 双视口看图查遮挡/溢出/无限转圈/怪异文案/死胡同，并做空提交/快速连点/中途乱返回刷新。
4. **安全与 `living-truth` 边界红线**：
   - 写测试前必查实际生效的 `.env` 与启动脚本（`localhost` 不等于本地库），无法确认隔离一律降级只读或停下问用户；
   - 零线上写操作、零真实企微/邮件/短信/支付、零 `git push`、零索要/记录密码、登录页零截图、零绕过验证码、只关本轮自启进程、`/tmp/qa-loop-<run_id>/auth-state.json` 设 `0600` 并在 `finally` 立即删除；
   - `qa-worktree.sh` 隔离 worktree（自动快照原目录未提交改动，零污染原工作区）；
   - 与 `living-truth` 条件联动（不强绑）：存在 `docs/TRUTH.md` 时尊重 §3 废弃项（不测不复活）与 §4 待清理项（未经批准不删改）；放弃隔离分支前必提醒先 `cherry-pick` 分支上的 `docs(truth):` 提交回主分支；
   - 按需真实联调（仅 `--live-integration` 或 `git diff` 触及 OAuth/Webhook/外部客户端）：Tier ④ 开头一次攒批真人接管；外部故障（超时/429/5xx/上游漂移）只标 `unresolved` **绝不派修复员**；
   - 熔断上限：同一缺陷最多 3 轮；总时长上限局部 45 分钟 / 全量 2 小时。

#### B4. 允许停下来问用户的仅剩 3 种情况

1. **安全阻塞**：无法确认 `.env` 本地隔离（询问拉独立栈还是降级只读）；
2. **首次前置歧义 / 真人接管**：无清单首次扫描撞上高风险未决废弃项，或按需触发真实联调含 Tier ④ 需真人一次集中登录；
3. **范围实在无法推断**：用户未明示且仓库无近期改动聚焦点（一句话问局部还是全量）。

其余业务语义歧义一律标 `needs-decision` 跳过不中断，攒批放进结尾交付摘要一次问完。

---

### 4.4 测试、文档与安装脚本同步

1. **`scripts/install.sh` & `tests/qa-loop-scripts.test.sh`**：保持不变并回归全过（确认软链自动覆盖双端，worktree 脚本测试全绿）。
2. **`tests/validate-qa-loop.sh`**：重构为套件综合校验脚本（保留文件名以兼容现有 README/习惯），校验：
   - `living-truth`：`SKILL.md`（≤130 行、含动作 3B 五级防错、决策卡片审批门禁、反例验红要求、不污染 `TRUTH.md`）、`templates/agents-snippet.md`（保留起止标记、含 3 条薄工程卡点与复错分流）；
   - `qa-loop`：新 4 文件结构存在且旧 9 个冗余文件已删除、`SKILL.md` ≤100 行且 `description` 覆盖“全量回归测试”且不含工作流剧透词、3 份精简 reference 覆盖全部安全红线/黑盒检查项/实证铁律/双端适配/`verify.md` 复用/无仓库台账入库；
   - `install.sh` 临时 `HOME` 双端软链自检。
3. **压力测试场景**：
   - 新增 `tests/scenarios/14-repeated-eng-mistake-guardrail.md`（测 `living-truth` 动作 3B：同类工程错第 2 次出现时拒绝只写文字提醒，走五级防错决策卡片）；
   - 更新 `tests/scenarios/qa-loop-pressure.md`（保留场景 A/B/C 的核心陷阱并适配新免停机/临时目录/无台账设计，新增场景 D 验证“已有 `verify.md` 免停机直跑 + 拒绝无实证推测派修复员”）。
4. **`README.md`**：同步更新套件定位、精简目录树与使用示例。

## 5. 留给实施阶段（Builder）自主处理的细节

- 3 份精简 `references/*.md` 内部的具体排版小标题与示例提示词措辞；
- `tests/validate-qa-loop.sh` 具体断言拆分与辅助函数组织；
- 压力测试完成后在 `tests/results/` 补充本轮 RED/GREEN 对比验证记录。
