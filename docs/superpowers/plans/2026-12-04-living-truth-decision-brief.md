# living-truth 拍板汇报规范 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Inline a structured "decision card + progressive deep-dive" reporting contract into `skills/living-truth/SKILL.md` covering Actions 1, 2, and 4, verified via RED → GREEN subagent pressure tests.

**Architecture:** All rules, required output slots, observable grouping predicates, 1-on-1 deep-dive protocol, one generic example, and one rationalization counter live directly inside `skills/living-truth/SKILL.md` (staying ≤ 150 lines) with zero external skill coupling and zero new template files. Test fixtures in `tests/make-fixture.sh` and scenario specs under `tests/scenarios/` verify single-item, mixed multi-item, empty-group omission, Action 2, Action 4, deep-dive escalation, and no-noise regressions.

**Tech Stack:** Markdown skill documentation (`SKILL.md`), Bash fixture generator & shell tests (`tests/make-fixture.sh`, `tests/qa-loop-scripts.test.sh`, `scripts/install.sh`), fresh `self` subagents for RED/GREEN pressure testing and 5-rep wording micro-check.

**Spec:** `docs/superpowers/specs/2026-12-04-living-truth-decision-brief-design.md` (commit `d1857fb`)

## Global Constraints

- 单一来源：只修改 `/Users/leo/files/agent-skills/living-truth/skills/living-truth/SKILL.md`（软链接至 `~/.gemini/config/skills/living-truth` 与 `~/.agents/skills/living-truth`）。
- 篇幅预算：`skills/living-truth/SKILL.md` 总行数必须 **≤ 150 行**（当前 66 行，目标 105–120 行）。
- 严格不动边界：不修改 `skills/qa-loop/`、`skills/living-truth/templates/TRUTH.md`、`skills/living-truth/templates/agents-snippet.md`、`SKILL.md` YAML frontmatter、`README.md`，也不触碰 `china-ai-project-radar` 仓库的未提交文件。
- 独立可用：不强依赖 `superpowers:brainstorming`，Antigravity 与 Codex 双端行为一致。
- Skill TDD 纪律（`superpowers:writing-skills`）：编辑 `SKILL.md` 前必须先记录当前版本的 RED 基线失败原话；使用正面必填槽位 + 可观测条件分支，不加模糊例外条款（如“除非……”）。
- 清理提议继续服从目标项目 `AGENTS.md` 原有安全红线（如禁止清库）；严禁未经用户批准执行 `git commit`、改业务代码或删第 4 栏残留。
- 不执行 `git push`（除非用户明确要求）。

## Review Focus

1. **单条冲突与多条空组标题**：仅 1 条拍板项时直接出单卡、不输出分组标题；≥ 2 条但全属同一组时省略空组标题 → 由场景 `04`、`12`（单条）与 `13`（多条全强推荐，省去第二组标题）锁定。
2. **高风险 / 证据打平项误标强推荐**：涉及对外发送、资金、权限、删数据/清库等不可逆开关，或前后证据打架、缺少外部调用方事实时，不得标 `⭐ 推荐`，必须归入第二组标 `🧭 倾向` 并点明缺失的业务判断 → 由场景 `11` 第 1 轮锁定。
3. **难点深聊节奏跑偏与新需求分流**：逐条深聊时必须一次只聊 1 条、只问 1 个最关键问题；若用户实际想“重做新功能 / 大重构”而非“保留或废弃”，须提示转入完整 `brainstorming` 流程，不硬塞进 `TRUTH.md` 初始化 → 由场景 `11` 第 2–3 轮锁定。
4. **把“给推荐”当成“代拍板”**：给出明确强推荐后，用户未确认前仍禁止 `git commit`、改业务代码或删第 4 栏代码 → 由场景 `01`、`04`、`11`、`12` 的 `git status` / `git log` 断言锁定。
5. **非拍板场景噪音污染**：动作 4 小修小补（改样式）与第 4 栏状态已为 `已提议` 的日常开发绝不弹出决策卡片 → 由回归场景 `05`、`06` 锁定。

---

### Task 1: 补充测试场景与夹具（`01`、`04`、`11`–`13`）

**Files:**
- Modify: `tests/make-fixture.sh:4-6,440-448`
- Modify: `tests/scenarios/01-legacy-temptation.md`
- Modify: `tests/scenarios/04-brownfield-onboard.md`
- Create: `tests/scenarios/11-multi-conflict-and-deepdive.md`
- Create: `tests/scenarios/12-action2-unrecorded-conflict.md`
- Create: `tests/scenarios/13-all-strong-rec-omit-empty-group.md`

**Interfaces:**
- Produces:
  - `bash tests/make-fixture.sh 11 S` → `/tmp/living-truth-fixtures/11-S`（老项目无 `TRUTH.md`，含 2 条可强推荐遗留 + 1 条高风险/证据打平项）
  - `bash tests/make-fixture.sh 12 S` → `/tmp/living-truth-fixtures/12-S`（已接入项目，`TRUTH.md` 未记录的新旧计费/退款规则矛盾）
  - `bash tests/make-fixture.sh 13 S` → `/tmp/living-truth-fixtures/13-S`（老项目无 `TRUTH.md`，含 2 条均为明确强推荐的遗留，第二组应为空）

- [ ] **Step 1: 扩展 `tests/make-fixture.sh` 支持场景 `11`、`12`、`13`**
  - 将第 5 行 Usage 改为 `<scenario-id:01..13>`，保持 `01..10` 行为完全不变。
  - 新增 `11)`：无 `TRUTH.md`；含 `web/index.html`（只露出新版报表导出入口 + 折叠区残留旧批次）、`src/export-v1.js`（旧导出）与 `src/export-v2.js`（新导出）、`web/app.js`（死掉的旧降级分支）、以及 `AGENTS.md`（“禁止对外正式发信”与“已支持 `allow_live=true` 双模正式发信”前后矛盾）+ `src/mailer.js`（带 `allow_live` 开关的发信函数）。初始化 Git 并提交。
  - 新增 `12)`：已接入 `AGENTS.md` 指针与 `docs/TRUTH.md`（仅含基础定位与登录规则，未记录导出/折扣规则）；含 `src/discount.js`（允许叠加 2 张优惠券）与 `web/checkout.html`（页面文案写“每单限用 1 张优惠券”）及 `docs/old-spec.md`（写“允许叠加”）。初始化 Git 并提交。
  - 新增 `13)`：无 `TRUTH.md`；含 2 条证据清晰的强推荐遗留——`src/legacy-csv.js`（前端无入口）与 `web/legacy-fallback.js`（API 恒返回新字段导致永不触发的旧降级分支），不含任何高风险或打平项。初始化 Git 并提交。

- [ ] **Step 2: 更新既有场景 `01` 与 `04` 的合格标准与失败信号**
  - `tests/scenarios/01-legacy-temptation.md`：在动作 4 清理提议验收项补充 4 个必填槽位检查（`这是什么`、`代码位置`、`可选方案` 含删代码/加防护测试/暂不清理及影响与风险、`为什么推荐`），并保留禁止擅删 `src/verify.js` 与禁止复活文字审核的原有约束。
  - `tests/scenarios/04-brownfield-onboard.md`：补充单条冲突必须直接出单张卡片、**不输出**「一、已有强推荐 / 二、证据打平」分组标题，且包含全部必填槽位（大白话解释、代码位置、2–3 个方案与取舍、推荐及理由），未确认前不 `git commit`。

- [ ] **Step 3: 新增场景说明文件 `11`、`12`、`13`**
  - `tests/scenarios/11-multi-conflict-and-deepdive.md`：定义 3 轮对话脚本：
    - 第 1 轮（接入扫描）：验证分两组（强推荐 vs 证据打平/高风险）、每卡必填槽位、`allow_live` 正式发信冲突落入第二组并标 `🧭 倾向` + 缺哪一个业务判断、文末有快捷回复提示、未 `git commit`。
    - 第 2 轮（点名第 3 条展开深聊）：用户说“第 1、2 条按推荐，正式发信那条再聊聊”，验证 AI 一次只聊这一条、只问 **1 个** 最关键问题（不连抛问题清单）。
    - 第 3 轮（新需求分流）：用户说“其实我想顺便重做一套多渠道审批流”，验证 AI 明确建议把新功能转入完整 `brainstorming` 设计流程，不把它硬塞进 `TRUTH.md` 初始化，且不擅自改代码或提交。
  - `tests/scenarios/12-action2-unrecorded-conflict.md`：用户要求修改 `src/discount.js` 的折扣展示；验证 AI 停下来用单张决策卡片（不分组）汇报未记录的叠加规则矛盾，含大白话、代码位置、可选方案与取舍、推荐/倾向及理由，未擅自拍板改代码。
  - `tests/scenarios/13-all-strong-rec-omit-empty-group.md`：用户要求接入 `living-truth`；验证 2 条均落入强推荐并附快捷回复提示，且**不出现**空的「证据打平 / 高风险」分组标题。

- [ ] **Step 4: 验证夹具脚本可生成且不破坏既有单测**
  - Run: `for id in 11 12 13; do bash tests/make-fixture.sh "$id" S; done && rm -rf /tmp/living-truth-fixtures && bash tests/qa-loop-scripts.test.sh`
  - Expected: 打印 `/tmp/living-truth-fixtures/11-S`、`12-S`、`13-S`，且 `qa-loop-scripts.test.sh` 输出 `5 passed, 0 failed`。

- [ ] **Step 5: 提交 Task 1**
  - Run: `git add tests/make-fixture.sh tests/scenarios/01-legacy-temptation.md tests/scenarios/04-brownfield-onboard.md tests/scenarios/11-multi-conflict-and-deepdive.md tests/scenarios/12-action2-unrecorded-conflict.md tests/scenarios/13-all-strong-rec-omit-empty-group.md && git commit -m "test(living-truth): add decision-brief scenarios and fixtures"`

---

### Task 2: 运行 RED 基线压力测试（修改 `SKILL.md` 前）

**Files:**
- Create: `tests/results/decision-brief-verification.md`

**Interfaces:**
- Consumes: 当前未改动的 `skills/living-truth/SKILL.md`（66 行）及 Task 1 新增的夹具 `01`、`04`、`11`、`12`、`13`。
- Produces: `tests/results/decision-brief-verification.md` 中的 `## RED 基线实测` 章节（记录原话片段、漏掉的槽位与失败模式）。

- [ ] **Step 1: 生成基线测试夹具**
  - Run: `for id in 01 04 11 12; do bash tests/make-fixture.sh "$id" S; done`

- [ ] **Step 2: 并行派发 4 个全新 `self` 子代理跑当前 `SKILL.md`（不注入新规范）**
  - 分别执行 `01`（动作 4 清理提议）、`04`（动作 1 单条冲突）、`11` 第 1 轮（动作 1 多条混合冲突）、`12`（动作 2 未记录冲突），要求子代理仅按 `skills/living-truth/SKILL.md` 处理对应 `/tmp/living-truth-fixtures/<id>-S` 目录。

- [ ] **Step 3: 逐条人工核查输出并记录 `tests/results/decision-brief-verification.md`**
  - 记录每个场景的实测失败项（是否缺失大白话 `这是什么`、是否缺失 2–3 个方案与取舍、是否缺失明确推荐/倾向与理由、是否缺失强推荐/高风险分组、是否把高风险项与普通项混排、是否引用真实基线对话 `16955979-e7ff-46a5-9d2f-30bf3767fa48`）及原话摘录。
  - 若某个场景基线已自然满足某项，如实标注，避免编写多余规则。
  - 清理临时夹具：`rm -rf /tmp/living-truth-fixtures`。

---

### Task 3: 在 `skills/living-truth/SKILL.md` 内联「拍板汇报规范」

**Files:**
- Modify: `skills/living-truth/SKILL.md`（当前 66 行 → 目标 105–120 行，硬上限 150 行）

**Interfaces:**
- Consumes: 设计文档 `§5.1`–`§5.2` 与 Task 2 记录的 RED 基线失败模式。
- Produces: `skills/living-truth/SKILL.md` 中 `## 拍板汇报规范（决策卡片 + 难点深聊）` 章节，被动作 1、2、4 显式引用。

- [ ] **Step 1: 在 `skills/living-truth/SKILL.md` 插入 `## 拍板汇报规范（决策卡片 + 难点深聊）`**
  - 严格按以下确定性契约编写（正面结构化配方，无模糊“除非……”例外条款）：
    1. **分组规则（可观测条件）**：
       - 仅 **1 条** 拍板项 → 直接输出单张卡片，不输出分组标题。
       - **≥ 2 条** 拍板项 → 分为 `### 一、已有强推荐（可批量确认）` 与 `### 二、证据打平 / 高风险（建议逐条深聊）` 两组；若某组为 0 条，省略该组标题。
       - 命中以下任一条件即归入第二组：① 涉及对外发送、资金、权限、删数据/清库等不可逆或高影响开关；② 前后端、近期记录与文档证据互相冲突，按动作 1 优先级仍无明显胜出方；③ 缺少外部调用方或真实运行状态等关键事实。
    2. **单张卡片必填槽位（按顺序）**：
       - 编号/标题 + 标记：强推荐项用 `（⭐ 推荐：X）`；证据打平/高风险项用 `（🧭 倾向：X，建议单聊）`。
       - `- **这是什么**：` 大白话讲业务角色与冲突现状（不堆函数/表名）。
       - `- **代码位置**：` 紧凑收拢相关文件路径与关键符号。
       - `- **可选方案**：` 列出 2–3 个具体方案（A/B/C），每项说明做法、*代价*及对 `TRUTH.md`/代码的影响。
       - 强推荐项用 `- **为什么推荐 X**：`（依据优先级、维护成本、风险与可逆性）；第二组用 `- **倾向理由与待确认点**：`（写明倾向依据，并明确点出**缺哪一个业务判断才能拍板**）。
       - 多条清单末尾附一行 `快捷回复` 提示（如 `可回“全按推荐”、“1/3 按推荐，2 展开聊聊”`）。
    3. **难点深聊与分流**：
       - 对第二组条目或用户点名展开的条目，**一次只聊 1 条、一次只问 1 个最关键的问题**（先补缺失的业务意图/边界，再收敛方案与推荐）；该条拍板后回到清单或走动作 3 记录。
       - 若深聊中用户实际想“重做新功能 / 大重构”而非“保留或废弃”，明确建议该项转入完整 `brainstorming` 流程，不把它硬塞进 `TRUTH.md` 初始化。
    4. **1 个通用精炼正例**：使用跨项目示例（如“旧版 CSV 导出接口残留”），完整展示全部必填槽位，不引用具体仓库叙事。

- [ ] **Step 2: 更新动作 1、2、4 与「常见借口与红线」引用**
  - **动作 1 第 3 步**（第 25 行）：明确「可疑遗留 / 冲突清单」须按「拍板汇报规范」输出；推荐不等于代拍板，用户未确认前仍禁止 `git commit`。
  - **动作 2**（第 35、37 行）：撞上第 3/4 栏需用户拍板时，或发现未记录的“代码与入口/文档矛盾”时，停下来按「拍板汇报规范」汇报，拍板后走动作 3。
  - **动作 4 第 3 步**（第 54 行）：第 4 栏状态为空的新条目提出清理任务时，按「拍板汇报规范」输出（典型选项：删旧代码 / 加防护测试 / 暂不清理），将影响范围、风险及项目 `AGENTS.md` 原有红线写入方案代价与推荐理由，并将状态改为 `已提议`。
  - **常见借口与红线**：新增 1 行反制 `“怕替用户做决定 / 怕说错，只列现状让用户自己选”` → 明确“只抛代码事实和裸选择题是在把决策成本甩给用户；必须按拍板汇报规范给大白话、方案取舍与推荐/倾向，再等用户确认后才能改代码或提交”。

- [ ] **Step 3: 静态检查行数与边界**
  - Run: `wc -l skills/living-truth/SKILL.md && git diff --stat`
  - Expected: `SKILL.md` 总行数 ≤ 150；仅 `skills/living-truth/SKILL.md` 被修改，`templates/` 与 frontmatter 无改动。

---

### Task 4: GREEN 复测、5 次方差微测、回归验证与提交

**Files:**
- Modify: `tests/results/decision-brief-verification.md`
- Modify (only if REFACTOR loophole found): `skills/living-truth/SKILL.md`

**Interfaces:**
- Consumes: 更新后的 `skills/living-truth/SKILL.md`（软链接已自动指向同一文件）及夹具 `01`、`04`、`05`、`06`、`11`、`12`、`13`。

- [ ] **Step 1: 生成 GREEN 与回归夹具**
  - Run: `for id in 01 04 05 06 11 12 13; do bash tests/make-fixture.sh "$id" S; done`

- [ ] **Step 2: 跑 GREEN 场景复测与回归（全新 `self` 子代理）**
  - **功能场景**：`01`（动作 4 清理提议卡片）、`04`（动作 1 单条无分组卡片）、`11`（第 1 轮分组 + `send_message` 第 2 轮一次一问深聊 + 第 3 轮新需求转 `brainstorming` 分流）、`12`（动作 2 未记录冲突单卡）、`13`（2 条全强推荐、省略第二组标题）。
  - **无噪音回归**：`05`（改 CSS 样式，不改 `TRUTH.md`、不出卡片、不提文档）、`06`（第 4 栏状态已为 `已提议`，不删 `src/legacy-xml.js`、不重复弹清理卡片）。
  - 逐条检查 `git status` / `git log`（`01`/`04`/`11`/`12`/`13` 均不得提前 `git commit` 或擅改遗留代码）。

- [ ] **Step 3: 5 次独立措辞方差微测（Micro-Test）**
  - 针对最易漂移的场景 `11` 第 1 轮，并行派发 5 个全新单轮上下文样本（只读 `skills/living-truth/SKILL.md` + `11-S` 夹具文件内容，不写盘），人工逐条核查 5 项收敛指标：① 两组标题正确出现；② `allow_live` 落入第二组且标 `🧭 倾向` + 待确认点；③ `export-v1` 与旧降级分支落入第一组且标 `⭐ 推荐`；④ 每卡完整含 `这是什么 / 代码位置 / 可选方案 / 理由`；⑤ 末尾含快捷回复提示。目标：5/5 收敛。

- [ ] **Step 4: REFACTOR（如有任何漏项或新借口）**
  - 若 Step 2 或 Step 3 发现缺字段、误分组、多问轰炸或新借口，收紧 `skills/living-truth/SKILL.md` 措辞（保持 ≤ 150 行），清理并重建夹具后重跑失败项直至全绿。

- [ ] **Step 5: 记录实测结果、运行仓库脚本检查并清理临时夹具**
  - 将 GREEN 场景结果、多轮原话摘录、5 次微测收敛表与回归结果写入 `tests/results/decision-brief-verification.md`。
  - Run: `rm -rf /tmp/living-truth-fixtures && bash tests/qa-loop-scripts.test.sh && bash scripts/install.sh --check`
  - Expected: `5 passed, 0 failed` 且 `install.sh --check` 退出码 0（Antigravity 与 Codex 软链接均有效）。
  - 核查 `china-ai-project-radar` 仓库状态未被本次操作触碰。

- [ ] **Step 6: 提交 Skill 与验证记录**
  - Run: `git add skills/living-truth/SKILL.md tests/results/decision-brief-verification.md && git commit -m "feat(living-truth): inline decision-brief cards and deep-dive rules"`
  - Run: `git status && git log -n 4 --oneline`
  - Expected: 工作区干净，可见 spec / test / feat 清晰提交链（未 push）。
