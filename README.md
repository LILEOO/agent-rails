# Agent Skills Suite: `living-truth` + `qa-loop`

**English** | [简体中文](README.zh-CN.md)

A lightweight engineering-methodology skill suite for **Antigravity** and **Codex**: **`living-truth`** establishes product truth upfront and enforces in-flight engineering guardrails with 5-level hardening, while **`qa-loop`** closes the loop with post-implementation full regression testing and self-healing fixes. The two skills work seamlessly together or independently, with zero conflicts with the open-source `superpowers` plugin.

## Suite Overview

| Skill | Directory | Core Responsibility | Standalone |
|---|---|---|---|
| **living-truth** | `skills/living-truth/` | Maintains a concise 5-section `docs/TRUTH.md` (product truth, deprecated items, pending cleanup, decision log); injects data-model-first gating, evidence-based review, and question routing into both harnesses via a thin pointer in `AGENTS.md`; and enforces 5-level hardening (Action 3B) against repeated engineering mistakes. | Yes |
| **qa-loop** | `skills/qa-loop/` | A zero-ceremony, zero-repo-ledger-pollution full regression self-healing loop: reuses the project's `docs/qa/verify.md` in an isolated worktree to run independent black-box verification (`API Regression → UI & UX Regression → On-Demand Live Integration`), fix root causes, add minimal regression tests, and re-verify. | Yes |

### How They Complement Each Other (While Working Standalone)

- **Used together**: In repos onboarded to `living-truth`, agents automatically read `docs/TRUTH.md` before starting work and apply the thin engineering guardrails in `AGENTS.md`. During a `qa-loop` full regression run, it automatically excludes Section 3 (`⛔ 已废弃 / 明确不做` — Deprecated / Out of Scope) of `docs/TRUTH.md` and respects Section 4 pending-cleanup boundaries. User rulings on business ambiguity are committed separately as `docs(truth): ...` (and `cherry-pick`ed back to the main branch before discarding the worktree). When the same class of defect recurs (≥2 times), wrap-up automatically guides you into `living-truth` Action 3B for 5-level hardening.
- **Used independently**: Repos not onboarded to `living-truth` can run `qa-loop` directly (it will never silently create `docs/TRUTH.md` or edit `AGENTS.md`), and can also trigger `living-truth` Action 3B standalone to generate a 5-level hardening decision card for repeated engineering mistakes. Repos using `living-truth` have no requirement to run `qa-loop`.

## One-Command Install (Symlinked Across Both Harnesses)

From the root of the cloned repository, run:

```bash
bash scripts/install.sh
```

`scripts/install.sh` scans all skills under `skills/*` containing a `SKILL.md` and symlinks them to `~/.agents/skills/<name>` (Codex) and `~/.gemini/config/skills/<name>` (Antigravity):
- Updates existing symlinks automatically (`ln -sfn`) without touching unrelated skills;
- Exits with an error—without deleting anything—if a real non-symlink file or directory already exists at the target path;
- Run a self-check at any time:

```bash
bash scripts/install.sh --check
```

## Usage in Your Projects

### 1. `living-truth` (Product Truth + Engineering Guardrails & 5-Level Hardening)

In any new or existing repository, trigger onboarding once:

> Onboard this project to living-truth (or: 给这个项目接入 living-truth)

- **Only two additions to your repo**: a thin pointer block in `AGENTS.md` (`<!-- living-truth:begin -->` … `<!-- living-truth:end -->`, covering data-model-first gating, evidence-based review, question routing, and the repeat-mistake hook) and a fixed 5-section `docs/TRUTH.md`. Re-running onboarding on an existing repo upgrades the pointer in place.
- **Continuous sync**: Product boundary rulings update `docs/TRUTH.md` immediately in a dedicated `docs(truth): ...` commit. When the same class of code/engineering mistake occurs a second time, Action 3B triggers and presents a decision card following the 5-level pyramid (`Architectural Elimination → Type Constraints → Lint/CI → Behavioral Tests → Docs/Rules Fallback`), landing the approved guardrail with a failing-then-passing counterexample proof.

### 2. `qa-loop` (Full Regression & Auto-Fix Loop)

After implementing features, trigger it in natural language (e.g., *"Run a full regression test"* or *"Verify and fix the module I just changed"*):

- **Zero-pause reuse & zero workspace pollution**: Reuses `docs/qa/verify.md` first (with read-only fallback for legacy `acceptance.md`), runs in an isolated `qa-loop/<run_id>` worktree via `skills/qa-loop/scripts/qa-worktree.sh`, and strictly forbids `git push`.
- **Zero process-ledger pollution**: Screenshots and sanitized logs stay in `/tmp/qa-loop-<run_id>/` instead of committing `defects.md` or `report.md` into your repo. Every real bug fix adds one minimal failing-then-passing regression test, and the run finishes with a concise delivery summary plus merge/discard commands right in chat.

## Repository Structure

```text
.
├── README.md
├── README.zh-CN.md
├── scripts/
│   └── install.sh                         # Unified symlink installer and verifier
├── skills/
│   ├── living-truth/                      # Product truth + guardrails & 5-level hardening skill
│   │   ├── SKILL.md
│   │   └── templates/
│   └── qa-loop/                           # Full regression & auto-fix loop skill
│       ├── SKILL.md                       # Slim orchestrator (≤100 lines)
│       ├── scripts/qa-worktree.sh         # Isolated worktree snapshot & cleanup script
│       └── references/
│           ├── verify-manifest.md         # docs/qa/verify.md reuse & isolated commit rules
│           ├── blackbox-tester.md         # API + UI/visual black-box probing & evidence rules
│           └── fixer-and-regression.md    # Isolated fixes, minimal regression tests & live integration
├── docs/superpowers/                      # Suite design & implementation plan archive
└── tests/                                 # Script unit tests, structural validation & pressure scenarios
```

## Running Tests

```bash
# Run unit tests for install script, worktree snapshot script, and living-truth fixtures
bash tests/qa-loop-scripts.test.sh

# Run structural, safety-rule, and dual-harness symlink validation for living-truth and qa-loop
bash tests/validate-qa-loop.sh

# Generate a standalone living-truth pressure-test fixture (clean up /tmp/living-truth-fixtures afterward)
bash tests/make-fixture.sh 01 S
rm -rf /tmp/living-truth-fixtures
```
