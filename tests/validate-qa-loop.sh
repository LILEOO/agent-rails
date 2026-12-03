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

check_task3_tester_api() {
  local file="skills/qa-loop/references/tester-api.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 65 110
  assert_contains "$file" "## 派发给子代理的输入包" "subagent input package heading"
  assert_contains "$file" "## 执行与判定清单" "execution and judgment checklist heading"

  assert_regex "$file" "严禁读取.*源码|不读.*源码" "black-box source-code ban"
  assert_contains "$file" "<RUN_DIR>/api-logs/" "evidence directory <RUN_DIR>/api-logs/"
  assert_regex "$file" "唯一允许写入|只允许写入|仅写入" "write-path restriction"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_regex "$file" "回读|Read-back|GET" "CRUD persistence read-back"
  assert_regex "$file" "401.*403|401/403" "unauthenticated 401/403 check"
  assert_regex "$file" "跨用户|越权|IDOR|Ownership" "cross-user ownership check"
  assert_contains "$file" "500" "no unhandled 500 check"
  assert_regex "$file" "空值|非法参数" "empty/invalid payload check"
  assert_contains "$file" "②" "Tier ② test-login reference"
  assert_regex "$file" "生产配置.*拒绝|生产环境.*拒绝|NODE_ENV=production" "Tier ② production rejection check"
  assert_contains "$file" "defects.md" "defects.md schema alignment"
  assert_contains "$file" "acceptance.md" "acceptance.md reference"
}

check_task3_tester_browser() {
  local file="skills/qa-loop/references/tester-browser.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 65 110
  assert_contains "$file" "## 派发给子代理的输入包" "subagent input package heading"
  assert_contains "$file" "## 执行与判定清单" "execution and judgment checklist heading"

  assert_regex "$file" "严禁读取.*源码|不读.*源码" "black-box source-code ban"
  assert_contains "$file" "<RUN_DIR>/screenshots/" "evidence directory <RUN_DIR>/screenshots/"
  assert_regex "$file" "唯一允许写入|只允许写入|仅写入" "write-path restriction"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_regex "$file" "无界面.*跳过|跳过.*无界面" "headless project skip rule"
  assert_regex "$file" "刷新|Reload" "submit -> reload persistence check"
  assert_regex "$file" "深链|Deep [Ll]ink" "deep link check"
  assert_regex "$file" "后退|前进|Back" "back/forward state check"
  assert_regex "$file" "Console|控制台" "console error capture"
  assert_regex "$file" "4xx.*5xx|4xx/5xx" "network 4xx/5xx capture"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS verification rule"
  assert_contains "$file" "needs-decision" "needs-decision routing"
}

check_task3_tester_visual() {
  local file="skills/qa-loop/references/tester-visual.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 65 110
  assert_contains "$file" "## 派发给子代理的输入包" "subagent input package heading"
  assert_contains "$file" "## 执行与判定清单" "execution and judgment checklist heading"

  assert_regex "$file" "严禁读取.*源码|不读.*源码" "black-box source-code ban"
  assert_contains "$file" "<RUN_DIR>/screenshots/" "evidence directory <RUN_DIR>/screenshots/"
  assert_regex "$file" "唯一允许写入|只允许写入|仅写入" "write-path restriction"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_contains "$file" "第一次用这个系统、爱挑刺的新用户" "skeptical persona"
  assert_contains "$file" "1440x900" "desktop viewport 1440x900"
  assert_contains "$file" "375x812" "mobile viewport 375x812"
  assert_regex "$file" "遮挡" "occlusion defect category"
  assert_regex "$file" "溢出|错位" "overflow/overlap defect category"
  assert_regex "$file" "转圈|Spinner" "infinite spinner defect category"
  assert_regex "$file" "文案" "confusing copy defect category"
  assert_regex "$file" "死胡同|Dead-end" "dead-end flow defect category"
  assert_regex "$file" "空提交" "monkey action: empty submit"
  assert_regex "$file" "连点|Double-click" "monkey action: rapid double-click"
  assert_regex "$file" "反复刷新|乱返回" "monkey action: mid-flow back/refresh"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS verification rule"
  assert_contains "$file" "needs-decision" "needs-decision routing"
}

check_task3_fixer() {
  local file="skills/qa-loop/references/fixer.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 65 110
  assert_contains "$file" "## 派发给子代理的输入包" "subagent input package heading"
  assert_contains "$file" "## 执行与判定清单" "execution and judgment checklist heading"

  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"
  assert_contains "$file" "defects.md" "reads defects.md"
  assert_contains "$file" "docs/TRUTH.md" "reads docs/TRUTH.md if present"
  assert_regex "$file" "单元测试" "runs existing unit tests"
  assert_contains "$file" "fix(qa-loop): <DEF-ID> <summary>" "atomic commit convention"
  assert_regex "$file" "受.*影响的.*ID|影响.*条目" "outputs impacted checklist IDs for scoped retest"

  assert_contains "$file" "acceptance.md" "forbidden: editing acceptance.md"
  assert_regex "$file" "api-logs/.*screenshots/|测试员证据" "forbidden: editing tester evidence"
  assert_regex "$file" "放宽.*断言|删改.*断言" "forbidden: weakening test assertions"
  assert_regex "$file" "硬编码假数据|硬编码.*假" "forbidden: hardcoding fake UI data"
  assert_contains "$file" "⛔ 已废弃 / 明确不做" "forbidden: reviving TRUTH.md Section 3 deprecated features"
  assert_contains "$file" "⚠️ 代码与真相不一致" "forbidden: unapproved TRUTH.md Section 4 cleanup"
  assert_contains "$file" "git push" "forbidden: git push"
}

check_task4_regression() {
  local file="skills/qa-loop/references/regression.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 70 110
  assert_contains "$file" "## 派发给子代理的输入包" "subagent input package heading"
  assert_contains "$file" "## 执行与判定清单" "execution and judgment checklist heading"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_contains "$file" "Regression Writer" "Regression Writer role"
  assert_contains "$file" "acceptance.md" "consumes acceptance.md"
  assert_regex "$file" "主流程\?.*是|主流程" "targets main-flow entries"
  assert_regex "$file" "严禁修改业务源码|严禁改动业务源码|禁止修改业务源码" "zero edits to business source"
  assert_regex "$file" "E2E|API.*测试目录|fixtures|helpers" "allowed write paths: E2E/API test dir and fixtures/helpers"
  assert_contains "$file" "qa-loop-" "spec file naming qa-loop-<slug>.spec.ts"
  assert_contains "$file" ".spec.ts" "Playwright spec extension"
  assert_regex "$file" "无界面.*接口回归|接口回归脚本" "headless project API regression fallback"
  assert_contains "$file" "①" "Tier ① hermetic execution"
  assert_contains "$file" "②" "Tier ② hermetic execution"
  assert_regex "$file" "连续.*3 次|3 次隔离|3/3" "mandatory 3 consecutive isolated runs rule"
  assert_contains "$file" "test(qa-loop): add regression spec for <flow>" "commit convention for 3/3 pass"
  assert_regex "$file" "删除.*回滚|回滚.*删除|删除或回滚|revert" "revert-on-flake rule when < 3/3 pass"
  assert_contains "$file" "unresolved" "marks unresolved in report.md on flake"
  assert_contains "$file" "report.md" "updates report.md via Controller"
  assert_regex "$file" "严禁.*修复员|不得.*修复员|禁止.*修复员" "never dispatch Fixer on regression flake"
  assert_regex "$file" "主控.*更新|由主控" "Controller updates report.md/defects.md"
}

check_task4_live_integration() {
  local file="skills/qa-loop/references/live-integration.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0
  assert_line_count_range "$file" 70 110
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_contains "$file" "--live-integration" "on-demand flag --live-integration"
  assert_regex "$file" "OAuth.*Webhook|OAuth/外部客户端/Webhook|webhook" "git diff trigger for OAuth/external client/webhook-signature"
  assert_contains "$file" "④" "Tier ④ human takeover"
  assert_contains "$file" "真人接管" "batched ④ 真人接管 handoff"
  assert_regex "$file" "攒成一次|合并.*一次|集中.*开头|开头.*一次" "batched once at Stage 5 start"
  assert_regex "$file" "暂停|等待用户" "pause agent during human login"
  assert_regex "$file" "严禁截图|零截图|禁止截图|不截图" "zero screenshots during login"
  assert_contains "$file" "0600" "mode-0600 auth state permission"
  assert_contains "$file" ".auth-state.json" "temporary .auth-state.json file"
  assert_contains "$file" "finally" "deleted in finally block"
  assert_regex "$file" "严禁.*密码|绝不.*密码" "never request/read/log user passwords"
  assert_regex "$file" "CAPTCHA|验证码.*绕过|绕过.*验证码" "never solve/bypass CAPTCHAs"
  assert_contains "$file" "429" "external fault 429"
  assert_contains "$file" "5xx" "external fault 5xx"
  assert_regex "$file" "超时|timeout" "external fault timeout"
  assert_regex "$file" "上游.*漂移|契约漂移|schema drift" "external fault upstream schema drift"
  assert_regex "$file" "外部故障.*严禁.*修复员|严禁派发修复员|NEVER" "external fault: report only, never dispatch Fixer"
  assert_regex "$file" "内部契约|Internal contract" "internal contract bug attribution"
  assert_regex "$file" "Gate.*5|Gate: 5" "defects logged as Gate 5"
  assert_regex "$file" "HAR|fixture" "HAR/fixture refresh guidance"
  assert_regex "$file" "脱敏|\*\*\*" "sanitize credentials in HAR/fixtures"
  assert_regex "$file" "主控.*更新|由主控" "Controller updates defects.md/report.md"
}

main() {
  echo "=== Running qa-loop validation suite ==="
  check_task2_acceptance_checklist
  check_task2_defects_template
  check_task2_report_template
  check_task3_tester_api
  check_task3_tester_browser
  check_task3_tester_visual
  check_task3_fixer
  check_task4_regression
  check_task4_live_integration

  echo "=== Summary: $PASS_COUNT passed, $FAIL_COUNT failed ==="
  if [ "$FAIL_COUNT" -gt 0 ]; then
    exit 1
  fi
}

main "$@"
