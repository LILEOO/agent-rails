#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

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

check_task2_acceptance_checklist() {
  local file="skills/qa-loop/references/acceptance-checklist.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 60 120

  # Stage 0 scanning order & scope prompt & QA dir detection
  assert_contains "$file" "docs/TRUTH.md" "scanning order starts with docs/TRUTH.md"
  assert_contains "$file" "git log" "scanning order includes git log"
  assert_regex "$file" "局部.*全量|全量.*局部" "scope prompt rule (partial vs full)"
  assert_contains "$file" "docs/qa-reports/" "existing QA directory detection (docs/qa-reports/)"
  assert_contains "$file" "docs/qa/" "fallback QA directory (docs/qa/)"
  assert_contains "$file" "acceptance.md" "output file acceptance.md"

  # TRUTH.md Section 3 & 4 rules + standalone rule
  assert_contains "$file" "⛔ 已废弃 / 明确不做" "TRUTH.md Section 3 exclusion marker"
  assert_contains "$file" "⚠️ 代码与真相不一致" "TRUTH.md Section 4 no-unapproved-cleanup marker"
  assert_regex "$file" "不.*强制|不强绑|独立使用" "standalone usage without forcing living-truth onboarding"

  # .gitignore rule for screenshots/ and api-logs/
  assert_contains "$file" ".gitignore" ".gitignore rule mentioned"
  assert_contains "$file" "screenshots/" "screenshots/ ignored rule"
  assert_contains "$file" "api-logs/" "api-logs/ ignored rule"

  # Exact 3-table schema headings and columns
  assert_contains "$file" "## 1. 极简功能验收清单" "table 1 heading"
  assert_contains "$file" "| ID | [页面/模块] 功能名 | 操作路径 | 预期结果（数据持久化/状态变化） | 主流程? | 依据来源 |" "table 1 columns"
  assert_contains "$file" "## 2. 疑似烂尾/漏做清单" "table 2 heading"
  assert_contains "$file" "| ID | 位置 | 现象（未绑事件/前端假数据/git未闭环） | 待拍板问题 |" "table 2 columns"
  assert_contains "$file" "## 3. 外部依赖与测法清单" "table 3 heading"
  assert_contains "$file" "| 依赖名 | 类型(OAuth/只读API/外发副作用/付费AI/Webhook) | 测法(①Fake-录制回放 / ②测试登录后门 / ③官方沙箱 / ④真人接管) | 第5关触发? | 说明 |" "table 3 columns"

  # Tier labels ①-④
  for tier in "①" "②" "③" "④"; do
    assert_contains "$file" "$tier" "dependency tier $tier"
  done
}

check_task2_defects_template() {
  local file="skills/qa-loop/templates/defects.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  assert_contains "$file" "DEF-" "defect ID prefix DEF-NNN"
  assert_regex "$file" "1\|2\|3\|5" "Gate enum 1|2|3|5"
  assert_contains "$file" "阻断|严重|一般|建议" "Severity enum"
  assert_contains "$file" "open|fixed|unresolved|needs-decision" "Status enum"
  assert_regex "$file" "1\.\.3|轮次|Round" "Round tracking (1..3)"
  assert_regex "$file" "实际|Observed" "Observed field"
  assert_regex "$file" "预期|Expected" "Expected field"
  assert_contains "$file" "acceptance.md" "acceptance.md ID reference"
  assert_regex "$file" "证据|Evidence" "Evidence path field"
  assert_regex "$file" "commit|SHA" "Fix commit SHA field"
  assert_regex "$file" "复测|Retest" "Retest evidence field"
}

check_task2_report_template() {
  local file="skills/qa-loop/templates/report.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  assert_contains "$file" "qa-loop/" "worktree branch qa-loop/<id>"
  assert_regex "$file" "快照|Snapshot|snapshot" "snapshot commit field"
  assert_regex "$file" "关卡|Gate" "gate summary table"
  assert_regex "$file" "已修复|Fixed" "fixed defects + commit SHAs"
  assert_regex "$file" "未解决|unresolved|Unresolved" "unresolved items section"
  assert_contains "$file" "待用户拍板" "batched user decisions section"
  assert_contains "$file" "docs/TRUTH.md" "living-truth conditional sync note"
  assert_contains "$file" "docs(truth):" "living-truth commit prefix reminder"
  assert_contains "$file" "cherry-pick" "abandon-branch cherry-pick reminder"
  assert_regex "$file" "merge|合并" "merge instructions"
  assert_regex "$file" "丢弃|worktree remove|discard" "discard instructions"
  assert_contains "$file" "5分钟真人终审指引" "5-minute human final review guide"
  assert_contains "$file" ".gitignore" ".gitignore note for screenshots/ and api-logs/"
  assert_contains "$file" "screenshots/" "screenshots/ path rule"
  assert_contains "$file" "api-logs/" "api-logs/ path rule"
}

main() {
  echo "=== Running qa-loop validation suite ==="
  check_task2_acceptance_checklist
  check_task2_defects_template
  check_task2_report_template

  echo "=== Summary: $PASS_COUNT passed, $FAIL_COUNT failed ==="
  if [ "$FAIL_COUNT" -gt 0 ]; then
    exit 1
  fi
}

main "$@"
