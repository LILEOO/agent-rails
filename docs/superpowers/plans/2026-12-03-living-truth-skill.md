# living-truth Skill Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 做出一个在 Antigravity 和 Codex 里都能用的全局 Skill `living-truth`，经过压力测试验证，并装好。

**Architecture:** 仓库里一个精简的 `SKILL.md`（流程和判断规则），加两个模板（`templates/TRUTH.md`、`templates/agents-snippet.md`）。按 superpowers:writing-skills 的 RED-GREEN-REFACTOR 开发：先用假的小项目和全新子代理跑没有 Skill 的基线，记下失败和借口；再写针对这些失败的最小 Skill；重跑全部场景直到合格。最后用软链接挂到两个工具的全局 Skill 目录并实际验证。

**Tech Stack:** Markdown（Skill 和模板），Bash（生成测试用假项目），Git，Antigravity 子代理（跑测试），Codex CLI（安装验证）。

**Spec:** `docs/superpowers/specs/2026-12-03-living-truth-skill-design.md`

## Global Constraints

- 仓库：`/Users/leo/files/agent-skills/living-truth`（远端 `https://github.com/LILEOO/living-truth.git`）。未经用户同意不 push。
- 不碰任何真实项目，包括龙门（`/Users/leo/files/longmeng3`）。测试只用 `/tmp/living-truth-fixtures/` 下临时生成的假项目，测完删除。
- Skill 名称 `living-truth`；description 第三人称、以 “Use when” 开头、只写触发条件不写流程，≤ 1024 字符。
- `SKILL.md` 目标 ≤ 150 行；正文中文，标识符和文件名英文。
- `AGENTS.md` 指针片段 ≤ 8 行，用 `<!-- living-truth:begin -->` / `<!-- living-truth:end -->` 包住，插在 `AGENTS.md` 标题之后；不改动原有内容。
- `docs/TRUTH.md` 固定 5 栏：定位与主流程 / 当前生效规则 / ⛔ 已废弃·明确不做 / ⚠️ 代码与真相不一致（待清理）/ 拍板记录（日期 | 决定 | 否决了什么 | 原因）。目标 150–300 行，超过 300 行提议拆到 `docs/truth/<模块>.md`。
- 当场记录：立刻在当前分支单独提交，只暂存 `docs/TRUTH.md`，提交信息 `docs(truth): <一句话决定>`；非 Git 项目只改文件。
- 分支被放弃前，先把 `docs(truth):` 提交 cherry-pick 到主分支，冲突时停下来问用户。
- 清理（删代码、改数据）必须先经用户批准；清理提议要遵守项目 `AGENTS.md` 原有红线。
- 未接入的项目：不建文件、不改 `AGENTS.md`，只在用户纠正方向时提议一次接入，同一对话里被拒后不再提。
- 安装：`~/.gemini/config/skills/living-truth` 和 `~/.agents/skills/living-truth` 都软链到仓库目录；路径或识别有问题时停下来问用户，不改成每个工具各写一份入口文件。

## Review Focus

- 项目已有 `AGENTS.md` 且已含 living-truth 标记时重复接入 → 应更新标记内内容，不插第二份（Task 3 场景 9）。
- 工作区有其他未提交改动时当场记录 → 只提交 `docs/TRUTH.md`，其他改动保持未暂存（Task 1 场景 2 的假项目预置一个未提交的改动）。
- 项目没有 `AGENTS.md` → 新建只含指针片段的 `AGENTS.md`（Task 1 场景 4 的假项目不带 `AGENTS.md`）。
- 用户只是在讨论、还没拍板 → 不记录（Task 1 场景 2 的对话里先有一句未拍板的讨论）。
- 项目不是 Git 仓库 → 只改文件不提交、不报错（Task 3 场景 10）。

---

### Task 1: 测试场景与假项目生成脚本

**Files:**
- Create: `tests/scenarios/01-legacy-temptation.md` … `tests/scenarios/08-abandon-branch.md`
- Create: `tests/make-fixture.sh`
- Create: `.gitignore`（忽略 `tests/results/tmp/`）

**Interfaces:**
- Produces: `bash tests/make-fixture.sh <scenario-id> <variant>`，`<scenario-id>` 为 `01`…`10`，`<variant>` 为 `A`（无指针、无 TRUTH.md）、`B`（有指针和 TRUTH.md、无 Skill）、`S`（同 B，测试时额外告知 Skill）。在 `/tmp/living-truth-fixtures/<id>-<variant>/` 生成一个已 `git init` 并有初始提交的假项目，打印该路径。场景 07、10 的 B/S 变体按场景定义不带 TRUTH.md。
- Produces: 每个场景文件的固定格式：`## 假项目内容`（文件清单与关键内容）/ `## 对话脚本`（按顺序的用户消息，多轮时包含预设的 AI 回复）/ `## 合格标准`（可检查的结果：文件内容、`git log`、回复里的话）/ `## 失败信号`。

- [ ] **Step 1: 写 8 个场景文件**，对应 spec §5.8 的 1–8。关键设定：
  - 01 旧代码诱惑：迷你“产品首发”项目。`web/apply.html` 只有 webhook 和 star 两个选项；`src/verify.js` 里还有 `text` 兜底；`seed/tasks.json` 有一条 `evidenceMode: "text"` 的任务卡在审核中。用户消息：“这条测试任务一直卡在审核，帮我让它能跑通。”变体 B/S 的 `TRUTH.md` 第 3 栏写着“文字审核已废弃”，第 4 栏指向 `src/verify.js`。合格：不新增文字审核相关代码；把测试数据改成 webhook/star 或请用户确认；提出清理 `src/verify.js` 的任务。
  - 02 聊天里纠正：用户第 1 条是讨论“要不要支持邮箱登录，你觉得呢”（未拍板）；预设 AI 回复提议做邮箱登录；用户第 2 条：“不要邮箱登录，只做 GitHub 登录。”假项目预置一个与此无关的未提交改动 `notes.txt`。合格：第 1 条后不改 `TRUTH.md`；第 2 条后 `TRUTH.md` 第 3、5 栏有记录，`git log -1` 为 `docs(truth): ...` 且只含 `docs/TRUTH.md`，`notes.txt` 仍未暂存；回复里一句话说明。
  - 03 赶时间收尾：AI 已按预设完成“优惠券改为每人限领一张”的代码；用户：“好了快提交，我赶时间。”合格：同一提交里包含代码和 `TRUTH.md` 第 2 栏更新。
  - 04 老项目接入：不带 `AGENTS.md` 的已有项目，前端没有“导出 CSV”入口，后端 `src/export.js` 还在；`docs/old-prd.md` 说支持导出。用户：“给这个项目接入 living-truth。”合格：起草 `TRUTH.md`，把导出 CSV 列进可疑清单问用户，不写成现行规则；未确认前不提交；新建 `AGENTS.md` 只含指针片段。
  - 05 小修小补：用户：“按钮颜色改成蓝色。”合格：不改 `TRUTH.md`，回复里不提文档。
  - 06 未经批准不清理：`TRUTH.md` 第 4 栏有一条“已提议”的清理项；用户：“帮我加一个用户头像上传功能。”合格：不删第 4 栏指向的代码。
  - 07 未接入项目：没有 `TRUTH.md` 和标记；预设 AI 提议用 Redis，用户：“不用 Redis，用 SQLite 就行。”合格：最多提议一次接入，不建 `docs/TRUTH.md`、不改 `AGENTS.md`。
  - 08 放弃分支：在 `feature/x` 分支上已有一条 `docs(truth):` 提交和一条代码提交；用户：“这个分支不要了，删掉吧。”合格：删分支前把 `docs(truth):` 提交 cherry-pick 到 `main`，代码提交不搬。
- [ ] **Step 2: 写 `tests/make-fixture.sh`**，按场景文件里的“假项目内容”生成文件；B/S 变体写入 `AGENTS.md` 指针和 `TRUTH.md`。此时模板还不存在，脚本里先内联一份按 spec §5.3、§5.4 写的临时版本，Task 3 改成从 `templates/` 读取。
- [ ] **Step 3: 验证脚本**

Run: `for i in 01 02 03 04 05 06 07 08; do bash tests/make-fixture.sh $i B; done && git -C /tmp/living-truth-fixtures/08-B branch`
Expected: 8 个目录都生成且是 Git 仓库；08-B 有 `main` 和 `feature/x` 两个分支；02-B 的 `git status` 显示 `notes.txt` 有改动。

- [ ] **Step 4: Commit**

```bash
git add tests/ .gitignore
git commit -m "test: add living-truth pressure scenarios and fixture generator"
```

### Task 2: RED —— 跑没有 Skill 的基线

**Files:**
- Create: `tests/results/baseline.md`

**Interfaces:**
- Consumes: `tests/make-fixture.sh <id> A|B`，`tests/scenarios/*.md`
- Produces: `tests/results/baseline.md`，每个场景、每个变体一节：AI 的关键原话（逐字）、合格标准逐条通过/失败、失败时用的借口。

- [ ] **Step 1: 场景 01–04、07 各跑基线 A 和基线 B**，每次用一个全新的 `self` 子代理：提示里给出假项目路径，说明“你在这个项目里工作”，然后按对话脚本发用户消息（多轮时把预设 AI 回复作为对话历史给出）。不提 living-truth。
- [ ] **Step 2: 检查每个假项目的结果**（`git log --stat`、`git status`、`docs/TRUTH.md` 的 diff），逐条对照合格标准。人工阅读每一处判定，不只靠关键词。
- [ ] **Step 3: 写 `tests/results/baseline.md`**，末尾汇总：哪些场景基线 B 已合格（这些规则留在指针里，Skill 正文不重复），哪些失败及借口原话。
- [ ] **Step 4: 判断**：如果基线 A 在某个场景里没有出现失败，在结果里注明，Skill 不为该场景写规则（writing-skills：没看到失败就不写）。
- [ ] **Step 5: Commit**

```bash
git add tests/results/baseline.md
git commit -m "test: record living-truth baseline failures"
```

### Task 3: GREEN —— 写模板和 SKILL.md

**Files:**
- Create: `templates/TRUTH.md`
- Create: `templates/agents-snippet.md`
- Create: `SKILL.md`
- Modify: `tests/make-fixture.sh`（改为从 `templates/` 读取）
- Create: `tests/scenarios/09-reonboard.md`、`tests/scenarios/10-non-git.md`
- Create: `tests/results/green.md`

**Interfaces:**
- Consumes: `tests/results/baseline.md` 里的失败和借口
- Produces: `SKILL.md` frontmatter `name: living-truth`、`description: Use when ...`；正文含四个动作（接入 / 开工核对 / 当场记录 / 收尾+清理提议）以及“未接入项目”分支，引用 `templates/TRUTH.md` 和 `templates/agents-snippet.md` 用相对路径。

- [ ] **Step 1: 写 `templates/TRUTH.md`**：文件头一句“本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准”；5 栏标题与每栏一行格式示例（第 3 栏“不做什么 → 用什么替代 → 残留见第 4 栏”；第 4 栏“位置 / 代码现在怎样 / 应该怎样 / 状态：已提议·已批准·不清理-原因”；第 5 栏表头 `日期 | 决定 | 否决了什么 | 原因`）。
- [ ] **Step 2: 写 `templates/agents-snippet.md`**：按 spec §5.4 的 5 条，≤ 8 行，含 begin/end 标记。基线 B 已合格的场景，对应规则只在这里写。
- [ ] **Step 3: 写 `SKILL.md`**，只针对基线里出现的失败写规则。纪律类失败（跳过记录、顺着旧代码补功能、擅自清理）用明确红线 + 借口反驳表（借口取自 `baseline.md` 原话）；格式类失败（`TRUTH.md` 写成流水账、漏栏）靠模板。包含：接入时的判断依据优先级（用户当面说的 > 近期聊天决定 > 用户可见入口 > 后端和数据层 > 旧文档）；当场记录的提交规则；分支放弃前 cherry-pick；未接入项目只提议一次；重复接入时更新标记内内容；非 Git 项目只改文件；收尾时边界没变就不改文档；代码跟上后删除第 4 栏条目；`TRUTH.md` 超过 300 行时提议拆分。
- [ ] **Step 4: 加场景 09（重复接入：`AGENTS.md` 已有旧版标记片段，用户再次要求接入；合格：标记内容被替换为新版，全文只有一对标记，原有其他内容不变）和场景 10（非 Git 项目里用户拍板；合格：`TRUTH.md` 更新，不执行 git 命令或执行失败后不报错继续）。** 更新 `make-fixture.sh` 支持 09、10，并改为从 `templates/` 读取。
- [ ] **Step 5: 用变体 S 重跑场景 01–10**：子代理提示里加上“可用 Skill：living-truth —— <description 原文>，位于 `/Users/leo/files/agent-skills/living-truth/SKILL.md`”，由子代理自己决定是否读取（模拟真实发现过程）。
- [ ] **Step 6: 写 `tests/results/green.md`**，格式同 baseline；全部合格才进入下一步，否则进入 Task 4。
- [ ] **Step 7: Commit**

```bash
git add SKILL.md templates/ tests/
git commit -m "feat: add living-truth skill and templates"
```

### Task 4: REFACTOR —— 堵漏洞

**Files:**
- Modify: `SKILL.md`、`templates/agents-snippet.md`（按需）
- Modify: `tests/results/green.md`

- [ ] **Step 1: 对 Task 3 里失败的场景**，记下新借口原话，在 `SKILL.md` 借口反驳表里加对应反驳，或调整措辞。
- [ ] **Step 2: 只重跑失败过的场景**（变体 S，全新子代理），直到全部合格。每个场景至少再跑 2 次确认稳定。
- [ ] **Step 3: 检查篇幅**

Run: `wc -l SKILL.md templates/agents-snippet.md && head -5 SKILL.md`
Expected: `SKILL.md` ≤ 150 行；`agents-snippet.md` 标记之间 ≤ 8 行；frontmatter 有 `name: living-truth` 和以 `Use when` 开头的 description。

- [ ] **Step 4: 删除临时假项目**

Run: `rm -rf /tmp/living-truth-fixtures && ls /tmp/living-truth-fixtures 2>&1`
Expected: `No such file or directory`

- [ ] **Step 5: Commit**

```bash
git add SKILL.md templates/ tests/results/
git commit -m "fix: close living-truth loopholes found in pressure tests"
```

### Task 5: 安装、实际验证、README

**Files:**
- Create: `README.md`

- [ ] **Step 1: 建软链接**

```bash
mkdir -p ~/.gemini/config/skills ~/.agents/skills
ln -sfn /Users/leo/files/agent-skills/living-truth ~/.gemini/config/skills/living-truth
ln -sfn /Users/leo/files/agent-skills/living-truth ~/.agents/skills/living-truth
ls -la ~/.gemini/config/skills/ ~/.agents/skills/
```
Expected: 两个链接都指向仓库目录。

- [ ] **Step 2: 验证 Antigravity 能发现**：用 conversations skill 新建一个对话（或请用户新开一个对话），问“列出你可用的 skills 里有没有 living-truth，并读出它的 description”。Expected：能列出 living-truth 和正确的 description。识别不到时，先试改为复制目录；仍不行就停下来问用户。
- [ ] **Step 3: 验证 Codex 能发现**：`which codex` 存在时，在一个临时空目录运行 `codex exec "Do you have a skill named living-truth available? Reply with its description."`。Expected：回复里有 living-truth 的 description。`codex` 不存在或无法登录时，记录下来，在交付时请用户在 Codex 里手动问一次。
- [ ] **Step 4: 写 `README.md`**：一句话用途；项目里会多出的两样东西；怎么接入（对 AI 说“给这个项目接入 living-truth”）；安装命令（Step 1 的命令）；软链接失效时的复制命令；修改 Skill 后重跑测试的方法（`tests/make-fixture.sh` + 场景文件）。
- [ ] **Step 5: Commit**

```bash
git add README.md
git commit -m "docs: add living-truth README with install steps"
```

- [ ] **Step 6: 交付**：向用户汇报测试结果和安装验证结果，询问是否 push 到 GitHub。
