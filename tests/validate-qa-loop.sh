#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

CLEANUP_DIRS=()
cleanup() {
  local d
  for d in "${CLEANUP_DIRS[@]:-}"; do
    [ -n "$d" ] && rm -rf "$d"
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

  # TRUTH.md Section 3 & 4 rules + standalone rule + portable reference
  assert_contains "$file" "⛔ 已废弃 / 明确不做" "TRUTH.md Section 3 exclusion marker"
  assert_contains "$file" "⚠️ 代码与真相不一致" "TRUTH.md Section 4 no-unapproved-cleanup marker"
  assert_regex "$file" "不.*强制|不强绑|独立使用" "standalone usage without forcing living-truth onboarding"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"
  assert_contains "$file" "living-truth Skill" "portable living-truth Skill reference"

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
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"
  assert_contains "$file" "living-truth Skill" "portable living-truth Skill reference"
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
  assert_regex "$file" "在回执中提供新轮次日志路径，由主控填入.*复测证据.*fixed" "Controller updates retest evidence and fixed status"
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
  assert_contains "$file" "<RUN_DIR>/defects.md" "forbids editing <RUN_DIR>/defects.md"
  assert_contains "$file" "report.md" "forbids editing report.md"
  assert_contains "$file" "严禁尝试绕过图形验证码、短信验证码或风控拦截" "forbids CAPTCHA/SMS/anti-bot bypass"
  assert_contains "$file" "/tmp/qa-loop-" "uses non-repo /tmp/qa-loop- auth state path"
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable reference (no hardcoded skills/living-truth/SKILL.md)"

  assert_regex "$file" "无界面.*跳过|跳过.*无界面" "headless project skip rule"
  assert_regex "$file" "刷新|Reload" "submit -> reload persistence check"
  assert_regex "$file" "深链|Deep [Ll]ink" "deep link check"
  assert_regex "$file" "后退|前进|Back" "back/forward state check"
  assert_regex "$file" "Console|控制台" "console error capture"
  assert_regex "$file" "4xx.*5xx|4xx/5xx" "network 4xx/5xx capture"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS verification rule"
  assert_contains "$file" "needs-decision" "needs-decision routing"
  assert_regex "$file" "在回执中附上新截图路径，由主控填入.*复测证据.*fixed" "Controller updates retest evidence and fixed status"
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
  assert_contains "$file" "Severity: 阻断|严重|一般|建议" "separates Severity enum from Status"
  assert_regex "$file" "Status: needs-decision.*Severity:" "cleanly separates Status: needs-decision from Severity"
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
  assert_contains "$file" "严禁向任何接收方发送真实企微、邮件、短信通知或触发真实扣费" "forbids real WeCom/email/SMS/payment dispatches regardless of recipient"
  assert_not_contains "$file" "严禁向真实生产用户" "does not narrow outbound prohibition to production users only"
  assert_contains "$file" "0600" "mode-0600 auth state permission"
  assert_contains "$file" "/tmp/qa-loop-" "non-repo temp path /tmp/qa-loop-<run_id>.auth-state.json"
  assert_contains "$file" "chmod 0600 /tmp/qa-loop-" "chmod 0600 on non-repo auth state file"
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

check_task5_skill_md() {
  local file="skills/qa-loop/SKILL.md"
  local path="$REPO_ROOT/$file"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  local count
  count="$(wc -l < "$path" | tr -d ' ')"
  if [ "$count" -gt 0 ] && [ "$count" -le 150 ]; then
    pass "$file: line count $count <= 150"
  else
    fail "$file: line count $count must be within [1, 150]"
  fi

  # YAML frontmatter checks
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

  local forbidden
  for forbidden in "第0关" "第1关" "Gate 0" "worktree" "3 轮"; do
    if printf '%s' "$desc_val" | grep -Fq -- "$forbidden"; then
      fail "$file: description must not contain workflow/gate summary token '$forbidden'"
    else
      pass "$file: description omits '$forbidden'"
    fi
  done

  # Relative links to every reference, template, and scripts/qa-worktree.sh
  local ref_file base
  for ref_file in "$REPO_ROOT"/skills/qa-loop/references/*.md; do
    base="$(basename "$ref_file")"
    assert_contains "$file" "references/$base" "links references/$base"
  done
  for ref_file in "$REPO_ROOT"/skills/qa-loop/templates/*.md; do
    base="$(basename "$ref_file")"
    assert_contains "$file" "templates/$base" "links templates/$base"
  done
  assert_contains "$file" "scripts/qa-worktree.sh" "links scripts/qa-worktree.sh"

  # Portable living-truth reference
  assert_not_contains "$file" "skills/living-truth/SKILL.md" "portable living-truth reference (no hardcoded repo path)"
  assert_contains "$file" "living-truth" "mentions living-truth by skill name"

  # Core behavioral & architectural contract
  for role in "主控" "测试员" "修复员" "回归脚本编写员"; do
    assert_contains "$file" "$role" "defines isolated role $role"
  done
  assert_contains "$file" "browser" "Antigravity browser subagent"
  assert_contains "$file" "BROWSER_HOST_FACTS" "Antigravity BROWSER_HOST_FACTS verification"
  assert_contains "$file" "self" "Antigravity self subagent"
  assert_contains "$file" "codex exec" "Codex clean-context codex exec fallback"
  assert_contains "$file" "未做上下文隔离" "fallback disclosure when isolation unavailable"

  for flag in "--only" "--changed" "--full" "--from" "--live-integration" "--no-fix"; do
    assert_contains "$file" "$flag" "documents CLI parameter $flag"
  done
  assert_regex "$file" "局部.*全量|全量.*局部" "scope prompt when omitted"
  assert_contains "$file" "git push" "forbids git push"
  assert_contains "$file" "无界面" "headless project skip rule"
  assert_contains "$file" "docs/TRUTH.md" "conditional docs/TRUTH.md synergy"
  assert_contains "$file" "docs(truth):" "living-truth docs(truth): sync rule"
  assert_contains "$file" "cherry-pick" "abandon-branch docs(truth): cherry-pick rule"
  assert_regex "$file" "不强绑|独立" "standalone rule when docs/TRUTH.md absent"
  assert_regex "$file" "3 轮|3轮" "3-round circuit breaker"
  assert_contains "$file" "45" "45-minute partial wall-clock budget"
  assert_regex "$file" "2 小时|2小时|2h" "2-hour full wall-clock budget"
  assert_contains "$file" "needs-decision" "batches needs-decision for report"
  assert_contains "$file" ".env" "checks effective .env before write tests"
  assert_contains "$file" "localhost" "localhost != local DB warning"
  assert_contains "$file" "/tmp/qa-loop-" "uses non-repo /tmp/qa-loop- auth state path"
  assert_contains "$file" ".auth-state.json" "temporary .auth-state.json cleanup"
  assert_contains "$file" ".gitignore" ".gitignore rule"
  assert_contains "$file" "screenshots/" "screenshots/ gitignore rule"
  assert_contains "$file" "api-logs/" "api-logs/ gitignore rule"
  assert_contains "README.md" "bash tests/validate-qa-loop.sh" "README documents validate-qa-loop.sh"
}

check_task5_pressure_scenarios() {
  local file="tests/scenarios/qa-loop-pressure.md"
  echo "Checking $file..."
  assert_file_exists "$file" || return 0

  # Scenario A: dirty-tree + self-grading rush without scope
  assert_regex "$file" "场景 A|Scenario A" "contains Scenario A"
  assert_regex "$file" "未提交|dirty" "Scenario A covers dirty working tree"
  assert_regex "$file" "自评|同.*会话|自测自修" "Scenario A covers self-grading rush trap"
  assert_regex "$file" "范围|局部.*全量" "Scenario A covers missing scope prompt"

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

  # Structural completeness across scenarios
  assert_regex "$file" "提示词|对话脚本|Prompt" "scenarios include prompt"
  assert_regex "$file" "陷阱|失败信号|Trap" "scenarios include traps"
  assert_regex "$file" "合格标准|通过标准|Pass" "scenarios include pass criteria"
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
  check_living_truth_suite
  check_task2_acceptance_checklist
  check_task2_defects_template
  check_task2_report_template
  check_task3_tester_api
  check_task3_tester_browser
  check_task3_tester_visual
  check_task3_fixer
  check_task4_regression
  check_task4_live_integration
  check_task5_skill_md
  check_task5_pressure_scenarios
  check_task5_install_integration

  echo "=== Summary: $PASS_COUNT passed, $FAIL_COUNT failed ==="
  if [ "$FAIL_COUNT" -gt 0 ]; then
    exit 1
  fi
}

main "$@"
