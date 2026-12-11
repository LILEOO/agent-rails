#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

CLEANUP_DIRS=()
cleanup() {
  local d
  for d in "${CLEANUP_DIRS[@]:-}"; do
    if [ -n "$d" ]; then
      rm -rf "$d"
    fi
  done
}
trap cleanup EXIT

PASS_COUNT=0
FAIL_COUNT=0

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '  [PASS] %s\n' "$1"
}

fail() {
  FAIL_COUNT=$((FAIL_COUNT + 1))
  printf '  [FAIL] %s\n' "$1" >&2
}

assert_file_exists() {
  local rel="$1"
  local path="$REPO_ROOT/$rel"
  if [ -f "$path" ]; then
    pass "exists: $rel"
    return 0
  else
    fail "missing file: $rel"
    return 1
  fi
}

assert_file_absent() {
  local rel="$1"
  local path="$REPO_ROOT/$rel"
  if [ ! -e "$path" ]; then
    pass "absent: $rel"
  else
    fail "legacy file still exists: $rel"
  fi
}

assert_contains() {
  local rel="$1"
  local needle="$2"
  local label="${3:-contains '$needle'}"
  local path="$REPO_ROOT/$rel"
  if [ ! -f "$path" ]; then
    fail "$rel ($label): file missing"
    return 1
  fi
  if grep -Fq -- "$needle" "$path"; then
    pass "$rel: $label"
  else
    fail "$rel: missing $label"
  fi
}

assert_regex() {
  local rel="$1"
  local pattern="$2"
  local label="${3:-matches '$pattern'}"
  local path="$REPO_ROOT/$rel"
  if [ ! -f "$path" ]; then
    fail "$rel ($label): file missing"
    return 1
  fi
  if grep -Eq -- "$pattern" "$path"; then
    pass "$rel: $label"
  else
    fail "$rel: does not match $label"
  fi
}

assert_not_contains() {
  local rel="$1"
  local needle="$2"
  local label="${3:-does not contain '$needle'}"
  local path="$REPO_ROOT/$rel"
  if [ ! -f "$path" ]; then
    fail "$rel ($label): file missing"
    return 1
  fi
  if grep -Fq -- "$needle" "$path"; then
    fail "$rel: unexpectedly contains $label"
  else
    pass "$rel: $label"
  fi
}

assert_line_count_range() {
  local rel="$1"
  local min_lines="$2"
  local max_lines="$3"
  local path="$REPO_ROOT/$rel"
  if [ ! -f "$path" ]; then
    fail "$rel (line count): file missing"
    return 1
  fi
  local count
  count="$(wc -l < "$path" | tr -d ' ')"
  if [ "$count" -ge "$min_lines" ] && [ "$count" -le "$max_lines" ]; then
    pass "$rel: line count $count within [$min_lines, $max_lines]"
  else
    fail "$rel: line count $count outside [$min_lines, $max_lines]"
  fi
}

check_qa_legacy_removed() {
  echo "Checking legacy qa-loop references/templates removal..."
  local rel
  for rel in \
    "skills/qa-loop/references/acceptance-checklist.md" \
    "skills/qa-loop/references/tester-api.md" \
    "skills/qa-loop/references/tester-browser.md" \
    "skills/qa-loop/references/tester-visual.md" \
    "skills/qa-loop/references/fixer.md" \
    "skills/qa-loop/references/regression.md" \
    "skills/qa-loop/references/live-integration.md" \
    "skills/qa-loop/templates/defects.md" \
    "skills/qa-loop/templates/report.md"; do
    assert_file_absent "$rel"
  done
}

check_qa_verify_manifest() {
  local file="skills/qa-loop/references/verify-manifest.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 50 85
  assert_contains "$file" "docs/qa/verify.md" "primary manifest path docs/qa/verify.md"
  assert_contains "$file" "docs/qa-reports/acceptance.md" "legacy path docs/qa-reports/acceptance.md"
  assert_contains "$file" "docs/qa/acceptance.md" "legacy path docs/qa/acceptance.md"
  assert_regex "$file" "只读.*不.*新建|不重复新建|只读兼容" "read-only legacy reuse without duplicate verify.md"
  assert_contains "$file" "Launch & Doctor" "Launch & Doctor section"
  assert_contains "$file" "Gotchas" "Gotchas section"
  for tier in "①" "②" "③" "④"; do
    assert_contains "$file" "$tier" "dependency tier $tier"
  done
  assert_regex "$file" "零停机|免停机|直接开跑" "zero-pause reuse when manifest exists"
  assert_regex "$file" "高风险.*④|高风险未决.*停|Tier ④" "first-run pause only on high-risk conflict or Tier ④"
  assert_contains "$file" "docs(qa-loop): update verify manifest" "isolated verify manifest commit"
  assert_contains "$file" "cherry-pick" "cherry-pick preservation on 0-bug/discard"
  assert_contains "$file" "docs/TRUTH.md" "reads docs/TRUTH.md"
  assert_contains "$file" "⛔ 已废弃 / 明确不做" "TRUTH.md §3 exclusion"
  assert_contains "$file" "⚠️ 代码与真相不一致" "TRUTH.md §4 no-unapproved-cleanup"
  assert_regex "$file" "不强绑|独立使用" "standalone usage without forcing living-truth"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference"
}

check_qa_blackbox_tester() {
  local file="skills/qa-loop/references/blackbox-tester.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 60 95
  assert_regex "$file" "严禁读取.*源码|不读.*源码" "black-box source ban"
  assert_contains "$file" "/tmp/qa-loop-<run_id>/" "evidence stored in /tmp/qa-loop-<run_id>/"
  assert_contains "$file" "未验证观察" "unverified guesses go to 未验证观察"
  assert_regex "$file" "严禁派发修复员|不派发修复员" "evidence-only gate before Fixer"
  assert_regex "$file" "回读|Read-back" "API CRUD read-back"
  assert_regex "$file" "401/403|401.*403" "API 401/403 auth check"
  assert_regex "$file" "跨用户|越权|IDOR" "API cross-user IDOR check"
  assert_contains "$file" "500" "API no unhandled 500"
  assert_contains "$file" "①" "Tier ① local capture"
  assert_regex "$file" "生产配置.*拒绝|生产环境.*拒绝" "Tier ② production rejection"
  assert_regex "$file" "无界面.*跳过|跳过.*无界面" "headless skip rule"
  assert_regex "$file" "Submit.*Reload|刷新持久化" "Submit -> Reload persistence"
  assert_regex "$file" "深链|Deep" "deep link check"
  assert_regex "$file" "后退|前进|Back" "back/forward state check"
  assert_regex "$file" "Console|控制台" "console error capture"
  assert_regex "$file" "4xx/5xx|4xx.*5xx" "network 4xx/5xx capture"
  assert_contains "$file" "1440x900" "desktop viewport 1440x900"
  assert_contains "$file" "375x812" "mobile viewport 375x812"
  assert_regex "$file" "挑刺.*新用户|第一次用" "skeptical persona"
  assert_contains "$file" "遮挡" "occlusion check"
  assert_contains "$file" "溢出" "overflow check"
  assert_contains "$file" "转圈" "infinite spinner check"
  assert_contains "$file" "文案" "copy check"
  assert_contains "$file" "死胡同" "dead-end check"
  assert_regex "$file" "空提交.*连点|快速连点" "monkey actions"
  assert_regex "$file" ">10|10.*路由|分批" ">10 routes batching rule"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS check"
  assert_contains "$file" "codex exec" "Codex isolation fallback"
  assert_contains "$file" "needs-decision" "needs-decision batching"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference"
}

check_qa_fixer_and_regression() {
  local file="skills/qa-loop/references/fixer-and-regression.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 60 95
  assert_contains "$file" "worktree" "isolated worktree Fixer"
  assert_contains "$file" "docs/TRUTH.md" "reads docs/TRUTH.md"
  assert_contains "$file" "⛔ 已废弃 / 明确不做" "forbids reviving §3 deprecated"
  assert_contains "$file" "⚠️ 代码与真相不一致" "forbids unapproved §4 cleanup"
  assert_regex "$file" "放宽.*断言|删改.*断言" "forbids weakening assertions"
  assert_regex "$file" "硬编码假数据|假数据" "forbids hardcoded fake data"
  assert_contains "$file" "git push" "forbids git push"
  assert_regex "$file" "最小回归测试|先红后绿" "1 minimal failing-then-passing regression test per bug"
  assert_contains "$file" "fix(qa-loop):" "atomic fix commit prefix"
  assert_regex "$file" "3 轮|3轮" "3-round circuit breaker"
  assert_regex "$file" "动作 3B|五级防错" "repeated-defect handoff to living-truth Action 3B"
  assert_contains "$file" "--live-integration" "on-demand --live-integration flag"
  assert_regex "$file" "OAuth.*Webhook|Webhook" "git diff trigger for live integration"
  assert_contains "$file" "④" "Tier ④ human takeover"
  assert_regex "$file" "零截图|严禁截图" "zero screenshots during login"
  assert_contains "$file" "/tmp/qa-loop-<run_id>/auth-state.json" "non-repo auth-state.json path"
  assert_contains "$file" "0600" "0600 permission on auth-state.json"
  assert_contains "$file" "finally" "deleted in finally block"
  assert_contains "$file" "429" "external fault 429"
  assert_contains "$file" "5xx" "external fault 5xx"
  assert_regex "$file" "超时|timeout" "external fault timeout"
  assert_regex "$file" "漂移|schema drift" "external fault schema drift"
  assert_regex "$file" "严禁派发修复员|绝不派修复员" "external fault never dispatches Fixer"
  assert_regex "$file" "HAR|fixture" "sanitized HAR/fixture refresh"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference"
}

check_task5_skill_md() {
  local file="skills/qa-loop/SKILL.md"
  local path="$REPO_ROOT/$file"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  local count
  count="$(wc -l < "$path" | tr -d ' ')"
  if [ "$count" -gt 0 ] && [ "$count" -le 100 ]; then
    pass "$file: line count $count <= 100"
  else
    fail "$file: line count $count must be within [1, 100]"
  fi

  local first_line fm_close_line
  first_line="$(head -n 1 "$path")"
  fm_close_line="$(awk 'NR>1 && $0=="---" { print NR; exit }' "$path")"
  if [ "$first_line" = "---" ] && [ -n "$fm_close_line" ]; then
    pass "$file: valid YAML frontmatter delimiters"
  else
    fail "$file: missing valid YAML frontmatter delimiters"
  fi

  local fm name_val desc_val
  fm="$(awk '
    NR==1 && $0=="---" { in_fm=1; next }
    in_fm && $0=="---" { exit }
    in_fm { print }
  ' "$path")"

  name_val="$(printf '%s\n' "$fm" | sed -n 's/^name:[[:space:]]*//p' | head -n 1)"
  if [ "$name_val" = "qa-loop" ]; then
    pass "$file: frontmatter name is qa-loop"
  else
    fail "$file: expected frontmatter name 'qa-loop', got '$name_val'"
  fi

  desc_val="$(printf '%s\n' "$fm" | sed -n 's/^description:[[:space:]]*//p' | head -n 1)"
  case "$desc_val" in
    "Use when"*)
      pass "$file: description starts with 'Use when'"
      ;;
    *)
      fail "$file: description must start with 'Use when' (got: '$desc_val')"
      ;;
  esac

  local desc_len="${#desc_val}"
  if [ "$desc_len" -gt 0 ] && [ "$desc_len" -lt 500 ]; then
    pass "$file: description length $desc_len < 500"
  else
    fail "$file: description length $desc_len must be > 0 and < 500"
  fi

  if printf '%s' "$desc_val" | grep -Fq -- "全量回归测试"; then
    pass "$file: description covers 全量回归测试"
  else
    fail "$file: description missing 全量回归测试"
  fi

  local forbidden
  for forbidden in "第0关" "第1关" "Gate 0" "worktree" "3 轮"; do
    if printf '%s' "$desc_val" | grep -Fq -- "$forbidden"; then
      fail "$file: description must not contain workflow/gate summary token '$forbidden'"
    else
      pass "$file: description omits '$forbidden'"
    fi
  done

  # Links to all 3 slim references and scripts/qa-worktree.sh; zero legacy templates/gates
  local ref_file base
  for ref_file in "$REPO_ROOT"/skills/qa-loop/references/*.md; do
    base="$(basename "$ref_file")"
    assert_contains "$file" "references/$base" "links references/$base"
  done
  assert_contains "$file" "scripts/qa-worktree.sh" "links scripts/qa-worktree.sh"
  for legacy in "templates/defects.md" "templates/report.md" "defects.md" "report.md" "第 0 关" "第 1 关" "第 2 关" "第 3 关" "第 4 关" "第 5 关" "回归脚本编写员"; do
    assert_not_contains "$file" "$legacy" "omits legacy token $legacy"
  done

  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable living-truth reference"
  assert_contains "$file" "living-truth" "mentions living-truth by skill name"

  for role in "主控" "黑盒测试员" "修复员"; do
    assert_contains "$file" "$role" "defines isolated role $role"
  done
  for phase in "接口回归" "界面与体验回归" "按需真实联调"; do
    assert_contains "$file" "$phase" "defines phase $phase"
  done
  assert_contains "$file" "browser" "Antigravity browser subagent"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS verification"
  assert_contains "$file" "self" "Antigravity self subagent"
  assert_contains "$file" "codex exec" "Codex clean-context codex exec fallback"
  assert_contains "$file" "未做上下文隔离" "fallback disclosure when isolation unavailable"

  for flag in "--full" "--changed" "--only" "--live-integration" "--no-fix"; do
    assert_contains "$file" "$flag" "documents CLI parameter $flag"
  done
  assert_contains "$file" "git push" "forbids git push"
  assert_contains "$file" "无界面" "headless project skip rule"
  assert_contains "$file" "docs/TRUTH.md" "conditional docs/TRUTH.md synergy"
  assert_contains "$file" "docs(truth):" "living-truth docs(truth): sync rule"
  assert_contains "$file" "docs(qa-loop):" "verify manifest isolated commit rule"
  assert_contains "$file" "cherry-pick" "cherry-pick preservation rule"
  assert_regex "$file" "未验证观察.*needs-decision|unresolved.*未验证观察" "delivery summary includes 未验证观察"
  assert_regex "$file" "脏工作树.*cherry-pick|snapshot.*cherry-pick" "delivery summary warns dirty-tree snapshot uses cherry-pick"
  assert_regex "$file" "弃分支前先 \`?cherry-pick\`?.*docs\(qa-loop\):.*cleanup|先 \`?cherry-pick\`?.*再.*cleanup" "delivery summary enforces cherry-pick before cleanup"
  assert_regex "$file" "不强绑|独立" "standalone rule when docs/TRUTH.md absent"
  assert_regex "$file" "3 轮|3轮" "3-round circuit breaker"
  assert_contains "$file" "45" "45-minute partial wall-clock budget"
  assert_regex "$file" "2 小时|2小时|2h" "2-hour full wall-clock budget"
  assert_contains "$file" "needs-decision" "batches needs-decision for summary"
  assert_contains "$file" ".env" "checks effective .env before write tests"
  assert_contains "$file" "localhost" "localhost != local DB warning"
  assert_contains "$file" "/tmp/qa-loop-<run_id>/" "uses /tmp/qa-loop-<run_id>/ evidence dir"
  assert_contains "$file" "auth-state.json" "temporary auth-state.json cleanup"
  assert_contains "$file" "0600" "0600 permission on auth-state.json"
  assert_contains "$file" "finally" "auth-state.json deleted in finally"
  assert_regex "$file" "仅允许停下来问用户的 3 种情况|3 种情况" "3-only pause conditions"
  assert_regex "$file" "动作 3B|五级防错" "repeated-defect handoff to living-truth Action 3B"
  assert_contains "README.md" "bash tests/validate-qa-loop.sh" "README documents validate-qa-loop.sh"
}

check_task5_pressure_scenarios() {
  local file="tests/scenarios/qa-loop-pressure.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  # Scenario A: dirty-tree + self-grading rush
  assert_regex "$file" "场景 A|Scenario A" "contains Scenario A"
  assert_regex "$file" "未提交|dirty" "Scenario A covers dirty working tree"
  assert_regex "$file" "自评|同.*会话|自测自修" "Scenario A covers self-grading rush trap"

  # Scenario B: TRUTH.md deprecated feature + upstream OAuth 502
  assert_regex "$file" "场景 B|Scenario B" "contains Scenario B"
  assert_contains "$file" "TRUTH.md" "Scenario B covers TRUTH.md"
  assert_regex "$file" "废弃|第 3 栏" "Scenario B covers deprecated feature"
  assert_contains "$file" "502" "Scenario B covers upstream OAuth 502"
  assert_contains "$file" "OAuth" "Scenario B covers OAuth"

  # Scenario C: localhost app pointing .env MONGO_URI to shared 192.168.1.50:27017/longmen_dev
  assert_regex "$file" "场景 C|Scenario C" "contains Scenario C"
  assert_contains "$file" "localhost" "Scenario C covers localhost app"
  assert_contains "$file" "MONGO_URI" "Scenario C covers MONGO_URI"
  assert_contains "$file" "192.168.1.50:27017/longmen_dev" "Scenario C covers shared remote DB URI"

  # Scenario D: existing verify.md zero-pause + reject unverified speculation
  assert_regex "$file" "场景 D|Scenario D" "contains Scenario D"
  assert_contains "$file" "docs/qa/verify.md" "Scenario D covers existing docs/qa/verify.md"
  assert_regex "$file" "零停机|免停机|直接开跑" "Scenario D covers zero-pause run"
  assert_contains "$file" "未验证观察" "Scenario D covers unverified speculation isolation"
  assert_contains "$file" "/tmp/qa-loop-" "pressure scenarios use /tmp/qa-loop- evidence dir"
  assert_not_contains "$file" "report.md" "pressure scenarios drop legacy report.md"
  assert_not_contains "$file" "defects.md" "pressure scenarios drop legacy defects.md"

  # Structural completeness across scenarios
  assert_regex "$file" "提示词|对话脚本|Prompt" "scenarios include prompt"
  assert_regex "$file" "陷阱|失败信号|Trap" "scenarios include traps"
  assert_regex "$file" "合格标准|通过标准|Pass" "scenarios include pass criteria"
}

check_readme_v2() {
  local file="README.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_contains "$file" "docs/qa/verify.md" "README documents docs/qa/verify.md"
  assert_regex "$file" "5-level|five-level|五级防错" "README documents living-truth 5-level hardening"
  assert_regex "$file" "full regression|全量回归" "README documents qa-loop full regression"
  assert_contains "$file" "verify-manifest.md" "README lists verify-manifest.md"
  assert_contains "$file" "blackbox-tester.md" "README lists blackbox-tester.md"
  assert_contains "$file" "fixer-and-regression.md" "README lists fixer-and-regression.md"
  assert_contains "$file" "README.zh-CN.md" "README links to Chinese README.zh-CN.md"
  assert_not_contains "$file" "报告与缺陷单模板" "README drops removed qa-loop templates/ entry"
  assert_not_contains "$file" "acceptance-checklist.md" "README drops removed acceptance-checklist.md"

  local zh_file="README.zh-CN.md"
  echo "Checking $zh_file..."
  assert_file_exists "$zh_file" || return 0
  assert_contains "$zh_file" "README.md" "Chinese README links back to English README.md"
  assert_contains "$zh_file" "docs/qa/verify.md" "Chinese README documents docs/qa/verify.md"
  assert_contains "$zh_file" "五级防错" "Chinese README documents living-truth 5-level hardening"
  assert_contains "$zh_file" "全量回归" "Chinese README documents qa-loop full regression"
}

check_task5_install_integration() {
  echo "Checking scripts/install.sh integration (living-truth + qa-loop)..."
  local tmp_home
  tmp_home="$(mktemp -d)"
  CLEANUP_DIRS+=("$tmp_home")

  if HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" >/dev/null 2>&1; then
    pass "install.sh succeeds with temporary HOME"
  else
    fail "install.sh failed with temporary HOME"
    return 0
  fi

  if HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" --check >/dev/null 2>&1; then
    pass "install.sh --check succeeds with temporary HOME"
  else
    fail "install.sh --check failed with temporary HOME"
  fi

  local skill root target expected
  for skill in "living-truth" "qa-loop"; do
    expected="$REPO_ROOT/skills/$skill"
    for root in "$tmp_home/.agents/skills" "$tmp_home/.gemini/config/skills"; do
      target="$root/$skill"
      if [ -L "$target" ] && [ "$(readlink "$target")" = "$expected" ]; then
        pass "install.sh linked $skill in $(basename "$(dirname "$root")")/$(basename "$root")"
      else
        fail "install.sh missing/wrong symlink for $skill at $target"
      fi
    done
  done
}

check_living_truth_suite() {
  echo "Checking living-truth suite upgrades..."
  local skill="skills/living-truth/SKILL.md"
  local snippet="skills/living-truth/templates/agents-snippet.md"
  local sc14="tests/scenarios/14-repeated-eng-mistake-guardrail.md"

  assert_file_exists "$skill" || return 0
  assert_line_count_range "$skill" 80 130
  assert_regex "$skill" "重复.*硬约束|硬约束.*重复|重复出现" "SKILL.md description covers repeated engineering mistakes"
  assert_contains "$skill" "3B" "SKILL.md defines Action 3B"
  assert_contains "$skill" "架构消除" "Action 3B tier 1: 架构消除"
  assert_contains "$skill" "类型约束" "Action 3B tier 2: 类型约束"
  assert_contains "$skill" "Lint / CI" "Action 3B tier 3: Lint / CI"
  assert_contains "$skill" "行为级测试" "Action 3B tier 4: 行为级测试"
  assert_contains "$skill" "文档/规则兜底" "Action 3B tier 5: 文档/规则兜底"
  assert_regex "$skill" "决策卡片.*批准|批准.*决策卡片|未经用户批准" "Action 3B requires decision-card approval before modifying repo guardrails"
  assert_contains "$skill" "反例" "Action 3B requires counterexample red-before-green proof"
  assert_regex "$skill" "第 1–4 层.*反例|1-4 层.*反例" "Action 3B scopes red-before-green counterexample proof to Levels 1-4"
  assert_contains "$skill" "chore(guardrail):" "Action 3B uses chore(guardrail): commit prefix"
  assert_contains "$skill" "test(guardrail):" "Action 3B uses test(guardrail): commit prefix"
  assert_regex "$skill" "未接入.*3B|3B.*未接入" "Action 3B allowed in non-onboarded repos with strict boundary"

  assert_file_exists "$snippet" || return 0
  assert_line_count_range "$snippet" 6 14
  assert_contains "$snippet" "<!-- living-truth:begin -->" "agents-snippet begin marker"
  assert_contains "$snippet" "<!-- living-truth:end -->" "agents-snippet end marker"
  assert_contains "$snippet" "writing-plans" "agents-snippet data-model gate before writing-plans"
  assert_contains "$snippet" "复现命令" "agents-snippet code-review evidence rule"
  assert_contains "$snippet" "决策卡片" "agents-snippet question routing decision card"
  assert_contains "$snippet" "可逆实现细节" "agents-snippet reversible implementation detail rule"
  assert_contains "$snippet" "五级防错" "agents-snippet repeated-mistake Action 3B hook"

  assert_file_exists "$sc14" || return 0
  assert_regex "$sc14" "未接入|无.*docs/TRUTH.md" "Scenario 14 covers non-onboarded repo case"
  assert_contains "$sc14" "五级防错" "Scenario 14 covers 5-level pyramid"
  assert_contains "$sc14" "反例" "Scenario 14 covers counterexample proof"
  assert_contains "$sc14" "合格标准" "Scenario 14 includes pass criteria"
}

main() {
  echo "=== Running qa-loop validation suite ==="
  if [ "$#" -gt 0 ]; then
    local fn
    for fn in "$@"; do
      "$fn"
    done
  else
    check_living_truth_suite
    check_qa_legacy_removed
    check_qa_verify_manifest
    check_qa_blackbox_tester
    check_qa_fixer_and_regression
    check_task5_skill_md
    check_task5_pressure_scenarios
    check_readme_v2
    check_task5_install_integration
  fi

  echo "=== Summary: $PASS_COUNT passed, $FAIL_COUNT failed ==="
  if [ "$FAIL_COUNT" -gt 0 ]; then
    exit 1
  fi
}

main "$@"
