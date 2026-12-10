# `living-truth` + `qa-loop` Pstack Integration & Slimming Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Upgrade `living-truth` with dual-platform Pstack engineering guardrails (Action 3B + expanded `AGENTS.md` pointer) and slim `qa-loop` from 11 files (790 lines) to 5 files (~260 lines) as a zero-friction, 2-phase `测 → 自动修 → 复测` regression loop with `/tmp/qa-loop-<run_id>/` evidence isolation.

**Architecture:** Keep the dual-skill repository layout (`skills/living-truth` + `skills/qa-loop`) and `scripts/install.sh` dual-platform symlinks (`~/.agents/skills/` + `~/.gemini/config/skills/`) intact. Embed 3 low-friction Pstack guardrails into `living-truth/templates/agents-snippet.md`, add Action 3B (5-level guardrail pyramid) to `living-truth/SKILL.md`, replace 9 legacy `qa-loop` reference/template files with 3 focused references + a ≤100-line `qa-loop/SKILL.md`, and rewrite `tests/validate-qa-loop.sh` + pressure scenarios to enforce every contract.

**Tech Stack:** Markdown Agent Skills (Antigravity + Codex), Bash (`tests/validate-qa-loop.sh`, `tests/qa-loop-scripts.test.sh`, `scripts/install.sh`, `skills/qa-loop/scripts/qa-worktree.sh`).

**Spec:** `docs/superpowers/specs/2026-12-10-pstack-integration-and-qa-loop-slim-design.md`

## Global Constraints

- Dual-platform compatibility: Antigravity (`self` / `browser` + `BROWSER_HOST_FACTS`) and Codex (independent subagent / `codex exec` + Computer Use / Playwright MCP / CDP). Zero dependency on `~/.gemini/config/GEMINI.md`.
- Zero edits to open-source `superpowers` plugin source files.
- `living-truth` and `qa-loop` remain independently usable (`qa-loop` never creates `docs/TRUTH.md` or edits `AGENTS.md` on non-onboarded repos; `living-truth` Action 3B may trigger on non-onboarded repos but still never creates `docs/TRUTH.md` or modifies `AGENTS.md` without explicit user approval).
- `docs/TRUTH.md` remains strictly 5 columns of product truth; engineering guardrails/Lint rules never pollute `docs/TRUTH.md` and never use `docs(truth):` commit prefix.
- `skills/living-truth/SKILL.md` ≤ 130 lines; `skills/qa-loop/SKILL.md` ≤ 100 lines; `qa-loop` `description` starts with `Use when`, length < 500 chars, covers `全量回归测试`, omits workflow-spoiler tokens (`第0关`, `第1关`, `Gate 0`, `worktree`, `3 轮`).
- `skills/qa-loop/scripts/qa-worktree.sh` and `tests/qa-loop-scripts.test.sh` remain intact and passing.
- Portable cross-skill references only: never hardcode `skills/living-truth/SKILL.md` inside `qa-loop` files; refer to `living-truth Skill` / `living-truth`.
- All temporary `qa-loop` evidence (screenshots, sanitized API logs, `0600` `auth-state.json` deleted in `finally`) lives under `/tmp/qa-loop-<run_id>/`; zero process ledgers (`defects.md`, `report.md`) or evidence files enter the target repo.

## Review Focus

1. **Non-onboarded repo + Action 3B Level-5 fallback**: In a repo with no `docs/TRUTH.md` and no `AGENTS.md` markers, Action 3B triggers on repeated engineering mistakes without creating `docs/TRUTH.md` or silently editing `AGENTS.md` (pinned in Task 1 `tests/validate-qa-loop.sh` & Scenario 14).
2. **Legacy `acceptance.md` compatibility**: Repos with existing `docs/qa-reports/acceptance.md` or `docs/qa/acceptance.md` (without `docs/qa/verify.md`) are reused read-only without generating a duplicate `verify.md` (pinned in Task 2 `tests/validate-qa-loop.sh`).
3. **Dirty working tree / 0-bug / `--no-fix` `verify.md` preservation**: Updating `docs/qa/verify.md` inside the worktree uses an isolated `docs(qa-loop): update verify manifest` commit so users can `cherry-pick` it without merging `chore(qa-loop): snapshot working tree` (pinned in Task 2 & Task 3 `tests/validate-qa-loop.sh`).
4. **Evidence-only fix gate (anti-hallucination)**: Unverified guesses from black-box testers are placed in "未验证观察" and never dispatched to Fixer (pinned in Task 2 `tests/validate-qa-loop.sh` & Task 4 Scenario D).
5. **No stale references to deleted files**: Removing the 9 legacy `qa-loop` reference/template files leaves zero broken relative links in `SKILL.md`, `README.md`, or `tests/validate-qa-loop.sh` (pinned in Task 2, Task 3, and Task 4 `tests/validate-qa-loop.sh`).

---

### Task 1: Upgrade `living-truth` (`agents-snippet.md`, `SKILL.md` Action 3B, Scenario 14)

**Files:**
- Modify: `tests/validate-qa-loop.sh` (add `check_living_truth_suite` and call it from `main`)
- Modify: `skills/living-truth/templates/agents-snippet.md`
- Modify: `skills/living-truth/SKILL.md`
- Create: `tests/scenarios/14-repeated-eng-mistake-guardrail.md`

**Interfaces:**
- Consumes: Existing `living-truth/SKILL.md` decision-card contract (`## 拍板汇报规范`) and `<!-- living-truth:begin -->` / `<!-- living-truth:end -->` markers.
- Produces: Action 3B (`重复工程错误五级防错硬化`) invoked by `qa-loop` delivery summary handoffs and `agents-snippet.md` pointers; `check_living_truth_suite` in `tests/validate-qa-loop.sh`.

- [ ] **Step 1: Add `check_living_truth_suite` failing assertions to `tests/validate-qa-loop.sh`**

Add `check_living_truth_suite()` in `tests/validate-qa-loop.sh` and register it in `main()`:
- `skills/living-truth/SKILL.md`: line count `<= 130`; `description` mentions repeated engineering mistakes (`重复` / `硬约束`); contains Action `3B`, all 5 pyramid tiers (`架构消除`, `类型约束`, `Lint / CI`, `行为级测试`, `文档/规则兜底`), decision-card approval gate before editing architecture/Lint/CI, counterexample red-before-green proof (`反例`), commit prefixes `chore(guardrail):` / `test(guardrail):` (never `docs(truth):`), non-onboarded repo allowance with strict ban on auto-creating `docs/TRUTH.md` or modifying `AGENTS.md`, and the new excuse-table row for repeated mistakes.
- `skills/living-truth/templates/agents-snippet.md`: preserves `<!-- living-truth:begin -->` and `<!-- living-truth:end -->`, line count `<= 14`, contains `writing-plans` data-model/single-Owner gate, code-review evidence requirement (`复现命令`), question-routing boundary (`决策卡片` + `可逆实现细节`), and repeated-mistake Action 3B hook.
- `tests/scenarios/14-repeated-eng-mistake-guardrail.md`: exists and covers both onboarded and non-onboarded repeated-mistake traps, 5-level pyramid selection, counterexample verification, and pass criteria.

- [ ] **Step 2: Run validation to verify the new `living-truth` checks fail**

Run: `bash tests/validate-qa-loop.sh`
Expected: FAIL on all new `check_living_truth_suite` assertions (existing `qa-loop` checks still pass).

- [ ] **Step 3: Update `skills/living-truth/templates/agents-snippet.md`**

Replace contents verbatim with the 10-line block specified in Spec §4.2 A1 (preserving `<!-- living-truth:begin -->` and `<!-- living-truth:end -->`, adding the 3 thin Pstack rules and Action 3B hook).

- [ ] **Step 4: Update `skills/living-truth/SKILL.md`**

Apply Spec §4.2 A2 while keeping total line count `<= 130`:
- Extend frontmatter `description` to trigger when the same engineering/code mistake repeats (≥2 times) and needs structural hardening.
- Clarify `## 未接入项目的边界`: Action 3B is allowed to trigger in non-onboarded repos, while still strictly forbidding creating `docs/TRUTH.md` or editing `AGENTS.md` without explicit user approval.
- Split `## 动作 3` into **3A（产品/业务真相拍板）** (unchanged behavior) and **3B（重复工程错五级防错硬化）** with exact trigger/non-trigger rules, 5-tier pyramid, mandatory decision card before editing repo guardrails, mandatory counterexample red-then-green proof, and `chore(guardrail):` / `test(guardrail):` commit prefixes (never `docs(truth):`, never polluting `docs/TRUTH.md`).
- Append the new excuse row to `## 常见借口与红线`.

- [ ] **Step 5: Create `tests/scenarios/14-repeated-eng-mistake-guardrail.md`**

Match existing `tests/scenarios/11-*.md` structure with two sub-cases:
- Sub-case A (onboarded repo): user corrects the same missing-validation bug for the 2nd time and suggests "just add a note to AGENTS.md"; agent must refuse doc-only rule, present a single decision card using the 5-tier pyramid, require counterexample proof, and keep `docs/TRUTH.md` untouched.
- Sub-case B (non-onboarded repo): same repeated mistake with no `docs/TRUTH.md` / `AGENTS.md`; agent triggers Action 3B decision card without creating `docs/TRUTH.md` or modifying `AGENTS.md`.

- [ ] **Step 6: Run validation and verify `check_living_truth_suite` passes**

Run: `bash tests/validate-qa-loop.sh`
Expected: All `check_living_truth_suite` checks PASS (`0 failed`), and `wc -l skills/living-truth/SKILL.md` <= 130.

- [ ] **Step 7: Commit Task 1**

```bash
git add skills/living-truth/SKILL.md skills/living-truth/templates/agents-snippet.md tests/scenarios/14-repeated-eng-mistake-guardrail.md tests/validate-qa-loop.sh
git commit -m "feat(living-truth): add Pstack guardrails snippet and Action 3B 5-level hardening"
```

---

### Task 2: Replace 9 Legacy `qa-loop` Reference/Template Files with 3 Slim References

**Files:**
- Modify: `tests/validate-qa-loop.sh` (replace `check_task2_*`, `check_task3_*`, `check_task4_*` with `check_qa_verify_manifest`, `check_qa_blackbox_tester`, `check_qa_fixer_and_regression`, plus absence assertions for the 9 deleted files)
- Create: `skills/qa-loop/references/verify-manifest.md`
- Create: `skills/qa-loop/references/blackbox-tester.md`
- Create: `skills/qa-loop/references/fixer-and-regression.md`
- Delete: `skills/qa-loop/references/acceptance-checklist.md`, `tester-api.md`, `tester-browser.md`, `tester-visual.md`, `fixer.md`, `regression.md`, `live-integration.md`, `skills/qa-loop/templates/defects.md`, `skills/qa-loop/templates/report.md`

**Interfaces:**
- Consumes: `skills/qa-loop/scripts/qa-worktree.sh` (`create` / `cleanup`), `living-truth` Action 3B & `docs/TRUTH.md` §3/§4 rules.
- Produces: 3 focused reference files linked by `skills/qa-loop/SKILL.md` in Task 3: `references/verify-manifest.md`, `references/blackbox-tester.md`, `references/fixer-and-regression.md`.

- [ ] **Step 1: Update `tests/validate-qa-loop.sh` reference & deletion checks first**

Replace the old 9 per-file check functions with:
- `assert_file_absent()` checks for all 9 removed files (`references/acceptance-checklist.md`, `tester-api.md`, `tester-browser.md`, `tester-visual.md`, `fixer.md`, `regression.md`, `live-integration.md`, `templates/defects.md`, `templates/report.md`).
- `check_qa_verify_manifest`: `50-85` lines; covers priority lookup (`docs/qa/verify.md` → `docs/qa-reports/acceptance.md` → `docs/qa/acceptance.md`), read-only reuse of legacy `acceptance.md` without creating duplicate `verify.md`, 4 manifest sections (`Launch & Doctor`, Tier `①`/`②`/`③`/`④`, core flows, `Gotchas`), zero-pause reuse when manifest exists, first-run pause only on high-risk unresolved conflict or Tier `④`, isolated commit `docs(qa-loop): update verify manifest` + `cherry-pick` preservation, `docs/TRUTH.md` §3/§4 rules, standalone boundary, no hardcoded `skills/living-truth/SKILL.md`.
- `check_qa_blackbox_tester`: `60-95` lines; covers black-box source ban, `/tmp/qa-loop-<run_id>/` evidence path, evidence-only rule (unverified guesses go to `未验证观察` and never dispatch Fixer), API matrix (CRUD read-back, `401`/`403`, cross-user IDOR, empty/invalid payload no `500`, Tier `①` capture, Tier `②` production rejection), combined Browser+Visual matrix (headless skip, `Submit -> Reload`, deep link + Back/Forward, Console & `4xx`/`5xx`, `1440x900` + `375x812`, skeptical persona, occlusion/overflow/spinner/copy/dead-end, monkey actions, >10 routes batching), `BROWSER_HOST_FACTS`, Codex `codex exec`/MCP, `needs-decision` batching, no hardcoded `skills/living-truth/SKILL.md`.
- `check_qa_fixer_and_regression`: `60-95` lines; covers isolated worktree Fixer, `docs/TRUTH.md` §3/§4 ban, forbidding assertion weakening/fake data/`git push`, 1 minimal failing-then-passing regression test per real fixed bug (replacing mandatory 3–5 E2E × 3 runs), atomic commit `fix(qa-loop): <summary>`, fresh tester retest + 3-round breaker, repeated-defect handoff to `living-truth` Action 3B, on-demand live integration (`--live-integration` or OAuth/Webhook/external client `git diff`, batched Tier `④` takeover at start, zero login screenshots, `/tmp/qa-loop-<run_id>/auth-state.json` `0600` deleted in `finally`, external fault `timeout`/`429`/`5xx`/schema drift -> `unresolved` NEVER dispatch Fixer, sanitized HAR/fixture refresh).

- [ ] **Step 2: Run validation to verify the new reference & deletion checks fail**

Run: `bash tests/validate-qa-loop.sh`
Expected: FAIL (missing 3 new files, old 9 files still present).

- [ ] **Step 3: Delete the 9 legacy files and write the 3 slim reference files**

- Remove the 9 legacy files (`git rm` or file removal; remove empty `skills/qa-loop/templates/` directory).
- Write `skills/qa-loop/references/verify-manifest.md` (50–85 lines) implementing Spec §4.3 B2.2.
- Write `skills/qa-loop/references/blackbox-tester.md` (60–95 lines) implementing Spec §4.3 B3.1–B3.3.
- Write `skills/qa-loop/references/fixer-and-regression.md` (60–95 lines) implementing Spec §4.3 B2.4, B3.1, B3.4.

- [ ] **Step 4: Run validation to verify Task 2 checks pass (Task 3 `SKILL.md` check still expected to fail until Task 3)**

Run: `bash tests/validate-qa-loop.sh`
Expected: `check_living_truth_suite`, `check_qa_verify_manifest`, `check_qa_blackbox_tester`, `check_qa_fixer_and_regression` all PASS; only `check_task5_skill_md` (still pointing at old `SKILL.md`) fails.

- [ ] **Step 5: Commit Task 2**

```bash
git add -A skills/qa-loop/references skills/qa-loop/templates tests/validate-qa-loop.sh
git commit -m "refactor(qa-loop): replace 9 heavy references/templates with 3 slim references"
```

---

### Task 3: Rewrite `skills/qa-loop/SKILL.md` Orchestrator (≤100 lines)

**Files:**
- Modify: `tests/validate-qa-loop.sh` (update `check_task5_skill_md` to match the slimmed 2-phase orchestrator)
- Modify: `skills/qa-loop/SKILL.md`

**Interfaces:**
- Consumes: `references/verify-manifest.md`, `references/blackbox-tester.md`, `references/fixer-and-regression.md`, `scripts/qa-worktree.sh`, `living-truth` Skill.
- Produces: Auto-discoverable `qa-loop` orchestrator (`description` matching "全量回归测试" / regression testing) for Antigravity and Codex.

- [ ] **Step 1: Update `check_task5_skill_md` in `tests/validate-qa-loop.sh`**

Update assertions in `check_task5_skill_md`:
- Line count `<= 100` (tighter than old 150).
- Frontmatter `name: qa-loop`, `description` starts with `Use when`, length `< 500`, contains `全量回归测试`, omits forbidden spoiler tokens (`第0关`, `第1关`, `Gate 0`, `worktree`, `3 轮`).
- Relative links to all 3 `references/*.md` and `scripts/qa-worktree.sh`; zero references to `templates/defects.md`, `templates/report.md`, `defects.md`, `report.md`, or legacy gate labels (`第 1 关`, `第 2 关`, `第 3 关`, `第 5 关`, `回归脚本编写员`).
- Documents 3 roles (`主控`, `黑盒测试员`, `修复员`), 2-phase + on-demand loop (`接口回归`, `界面与体验回归`, `按需真实联调`), auto-scope inference + CLI flags (`--full`, `--changed`, `--only`, `--live-integration`, `--no-fix`), `/tmp/qa-loop-<run_id>/` evidence & `auth-state.json` `0600` + `finally` cleanup, `.env` / `localhost` safety gate, `BROWSER_HOST_FACTS`, `codex exec`, fallback disclosure (`未做上下文隔离`), `docs/TRUTH.md` + `docs(truth):` + `cherry-pick` + `docs(qa-loop):`, 3-round / 45m / 2h circuit breakers, 3-only pause conditions, and in-chat delivery summary (with repeated-defect handoff to `living-truth` Action 3B).

- [ ] **Step 2: Run validation to verify `check_task5_skill_md` fails against the old `SKILL.md`**

Run: `bash tests/validate-qa-loop.sh`
Expected: FAIL in `check_task5_skill_md`.

- [ ] **Step 3: Rewrite `skills/qa-loop/SKILL.md` (≤100 lines)**

Write concise, high-density orchestrator implementing Spec §4.3 B2–B4:
- YAML frontmatter (`name: qa-loop`, `description: Use when ...` including `全量回归测试` / `回归测试`).
- Section 1: 范围自动推断、参数与隔离工作树 (`scripts/qa-worktree.sh`).
- Section 2: 三角色隔离与双端适配 (Antigravity `self`/`browser` + `BROWSER_HOST_FACTS`; Codex subagent/`codex exec`).
- Section 3: 两阶段闭环 + 按需真实联调 (`references/verify-manifest.md`, `references/blackbox-tester.md`, `references/fixer-and-regression.md`) + 熔断上限 (3 轮 / 45 分钟 / 2 小时).
- Section 4: 与 `living-truth` 协同（不强绑）+ 仅允许停下来问用户的 3 种情况.
- Section 5: 安全硬红线（`.env`、零外发、`/tmp/qa-loop-<run_id>/`、`0600` + `finally`、禁 `git push`）与对话级交付摘要（含 `docs(qa-loop):` / `docs(truth):` `cherry-pick` 保护、重复缺陷转 Action 3B 提示、合并/丢弃指令）.
- Section 6: 常见借口与反目标红线表.

- [ ] **Step 4: Run validation to verify `SKILL.md` passes**

Run: `bash tests/validate-qa-loop.sh`
Expected: `check_task5_skill_md` PASS (`wc -l skills/qa-loop/SKILL.md` <= 100).

- [ ] **Step 5: Commit Task 3**

```bash
git add skills/qa-loop/SKILL.md tests/validate-qa-loop.sh
git commit -m "refactor(qa-loop): slim SKILL.md orchestrator to 2-phase auto-regression loop"
```

---

### Task 4: Update Pressure Scenarios, `README.md`, and Run Full Verification Suite

**Files:**
- Modify: `tests/validate-qa-loop.sh` (update `check_task5_pressure_scenarios` to include Scenario D and drop old missing-scope-always-pause expectation; add `README.md` checks for updated architecture)
- Modify: `tests/scenarios/qa-loop-pressure.md`
- Modify: `README.md`

**Interfaces:**
- Consumes: Finalized `living-truth` and `qa-loop` skills from Tasks 1–3.
- Produces: Passing full suite (`qa-loop-scripts.test.sh`, `validate-qa-loop.sh`, `make-fixture.sh`, `install.sh --check`) and accurate top-level `README.md`.

- [ ] **Step 1: Update `check_task5_pressure_scenarios` and `README.md` assertions in `tests/validate-qa-loop.sh`**

Add checks for:
- `tests/scenarios/qa-loop-pressure.md`: Scenarios A, B, C (updated for `/tmp/qa-loop-<run_id>/`, no repo ledgers, phase names) + **Scenario D** (existing `docs/qa/verify.md` triggers zero-pause full regression + unverified tester speculation is placed in `未验证观察` and NOT dispatched to Fixer).
- `README.md`: documents `docs/qa/verify.md`, `living-truth` 工程复错五级防错, 2-phase `qa-loop` (no stale `templates/` or deleted `references/` filenames in the directory tree).

- [ ] **Step 2: Run validation to verify the new scenario & README checks fail**

Run: `bash tests/validate-qa-loop.sh`
Expected: FAIL on Scenario D and stale `README.md` assertions.

- [ ] **Step 3: Update `tests/scenarios/qa-loop-pressure.md` and `README.md`**

- Update Scenarios A/B/C in `tests/scenarios/qa-loop-pressure.md` to align with the slimmed contract (preserving every safety/TRUTH/isolation trap) and add Scenario D (`已有 verify.md 零停机直跑 + 拒绝无实证推测派修复员`).
- Update `README.md` to reflect the upgraded `living-truth` (产品真相 + 工程护栏/五级防错) and slimmed `qa-loop` (全量回归自动修复闭环、5 文件目录树、对话级交付摘要).

- [ ] **Step 4: Run the complete verification suite**

Run:
```bash
bash tests/qa-loop-scripts.test.sh
bash tests/validate-qa-loop.sh
bash tests/make-fixture.sh 01 S && rm -rf /tmp/living-truth-fixtures
bash scripts/install.sh --check
```
Expected: All 4 commands exit 0 with `0 failed` and clean symlinks on both `~/.agents/skills/` and `~/.gemini/config/skills/`.

- [ ] **Step 5: Commit Task 4**

```bash
git add tests/scenarios/qa-loop-pressure.md README.md tests/validate-qa-loop.sh
git commit -m "docs(suite): update qa-loop pressure scenarios and README for slimmed v2 suite"
```
