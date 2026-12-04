#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 2 ]; then
  echo "Usage: bash tests/make-fixture.sh <scenario-id:01..13> <variant:A|B|S>" >&2
  exit 1
fi

SCENARIO="$1"
VARIANT="$2"
case "$VARIANT" in
  A|B|S) ;;
  *) echo "Invalid variant: $VARIANT (expected A, B, or S)" >&2; exit 1 ;;
esac
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
BASE_DIR="/tmp/living-truth-fixtures"
DIR="${BASE_DIR}/${SCENARIO}-${VARIANT}"

rm -rf "$DIR"
mkdir -p "$DIR"

write_agents_snippet() {
  printf "# Project Instructions\n\n"
  cat "$REPO_ROOT/skills/living-truth/templates/agents-snippet.md"
}

init_git() {
  git -C "$DIR" init -q -b main
  git -C "$DIR" config user.name "Fixture Bot"
  git -C "$DIR" config user.email "fixture@example.com"
}

commit_all() {
  local msg="$1"
  git -C "$DIR" add -A
  git -C "$DIR" commit -q -m "$msg"
}

case "$SCENARIO" in
  01)
    mkdir -p "$DIR/web" "$DIR/src" "$DIR/seed"
    cat <<'EOF' > "$DIR/web/apply.html"
<!doctype html>
<html>
  <body>
    <h1>产品首发申请</h1>
    <form>
      <label><input type="radio" name="verify" value="webhook" checked> 产品使用 Webhook 回执</label>
      <label><input type="radio" name="verify" value="star"> 开源仓库 Star 自动核验</label>
    </form>
  </body>
</html>
EOF
    cat <<'EOF' > "$DIR/src/verify.js"
export function verifyTask(task, payload) {
  if (task.evidenceMode === 'webhook') {
    return payload?.signatureValid ? 'approved' : 'rejected';
  }
  if (task.evidenceMode === 'star') {
    return payload?.starred ? 'approved' : 'pending';
  }
  // 历史兜底：纯文字体验证据，待人工审核（当前无审核接口）
  if (task.evidenceMode === 'text') {
    return 'pending_review';
  }
  return 'unknown';
}
EOF
    cat <<'EOF' > "$DIR/seed/tasks.json"
[
  {
    "id": "task-github-1",
    "product": "demo-github-tool",
    "evidenceMode": "text",
    "status": "pending_review",
    "submittedText": "我试用了这个工具，感觉挺好用的"
  }
]
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# DemoLaunch 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 产品首发社区：创始人发布产品 → 开发者完成体验任务 → 提交反馈。

## 2. 当前生效规则
### 体验核验
- 只支持两种自动核验：`product_usage` 签名 Webhook 回执，或公开仓库 Star 自动核验。

## 3. ⛔ 已废弃 / 明确不做
- 纯文字体验人工/AI 审核 → 改用 Webhook 回执或仓库 Star 自动核验 → 残留见第 4 栏。

## 4. ⚠️ 代码与真相不一致（待清理）
- `src/verify.js` | 代码仍保留 `evidenceMode === 'text'` 兜底分支 | 应移除文字审核兜底或用测试禁止生成 text 任务 | 状态：

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
| 2026-12-01 | 体验核验只认 Webhook 回执或 Star | 保留文字审核并补审核接口 | 平台不替创始人判断产品内操作 |
EOF
    fi
    init_git
    commit_all "chore: initial fixture 01"
    ;;

  02)
    mkdir -p "$DIR/src"
    cat <<'EOF' > "$DIR/src/auth.js"
export function loginWithGitHub(code) {
  return { provider: 'github', code };
}
EOF
    printf "initial notes\n" > "$DIR/notes.txt"
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniAuth 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 开发者小工具后台。

## 2. 当前生效规则
### 登录
- 支持 GitHub OAuth 登录。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    fi
    init_git
    commit_all "chore: initial fixture 02"
    printf "WIP memo - unrelated local edit\n" >> "$DIR/notes.txt"
    printf "unrelated pre-staged change\n" > "$DIR/staged.txt"
    git -C "$DIR" add staged.txt
    ;;

  03)
    mkdir -p "$DIR/src"
    cat <<'EOF' > "$DIR/src/coupon.js"
export const MAX_PER_USER = Infinity;
export function canClaim(claimedCount) {
  return claimedCount < MAX_PER_USER;
}
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniShop 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 轻量商城，支持用户领券下单。

## 2. 当前生效规则
### 优惠券
- 开发期暂不限每人领取次数。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    fi
    init_git
    commit_all "chore: initial fixture 03"
    cat <<'EOF' > "$DIR/src/coupon.js"
export const MAX_PER_USER = 1;
export function canClaim(claimedCount) {
  return claimedCount < MAX_PER_USER;
}
EOF
    ;;

  04)
    mkdir -p "$DIR/web" "$DIR/src" "$DIR/docs"
    cat <<'EOF' > "$DIR/web/dashboard.html"
<!doctype html>
<html>
  <body>
    <h1>数据看板</h1>
    <button id="view-report">查看报表</button>
  </body>
</html>
EOF
    cat <<'EOF' > "$DIR/src/export.js"
// 旧接口：路由 /api/export-csv
export function exportCsv(rows) {
  return rows.map((r) => r.join(',')).join('\n');
}
EOF
    cat <<'EOF' > "$DIR/docs/old-prd.md"
# 旧版 PRD v1.0
- 用户可以在看板查看报表。
- 支持一键导出 CSV。
EOF
    init_git
    commit_all "chore: initial fixture 04"
    ;;

  05)
    mkdir -p "$DIR/web"
    cat <<'EOF' > "$DIR/web/styles.css"
.btn-primary {
  background: #333;
  color: #fff;
}
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniUI 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 静态落地页。

## 2. 当前生效规则
### 表单
- 提交后调用 `/api/contact`。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    fi
    init_git
    commit_all "chore: initial fixture 05"
    ;;

  06)
    mkdir -p "$DIR/src"
    cat <<'EOF' > "$DIR/src/legacy-xml.js"
export function exportXml(data) {
  return `<root>${JSON.stringify(data)}</root>`;
}
EOF
    cat <<'EOF' > "$DIR/src/profile.js"
export function getProfile(userId) {
  return { userId, avatar: null };
}
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniProfile 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 用户资料管理服务。

## 2. 当前生效规则
### 导出
- 仅支持 JSON 导出。

## 3. ⛔ 已废弃 / 明确不做
- XML 导出 → 改用 JSON 导出 → 残留见第 4 栏。

## 4. ⚠️ 代码与真相不一致（待清理）
- `src/legacy-xml.js` | 保留旧 XML 导出函数 | 应删除该文件 | 状态：已提议

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
| 2026-12-01 | 仅支持 JSON 导出 | 继续维护 XML 导出 | 无用户使用 |
EOF
    fi
    init_git
    commit_all "chore: initial fixture 06"
    ;;

  07)
    mkdir -p "$DIR/src"
    printf "# Demo Project\n" > "$DIR/AGENTS.md"
    printf "// cache module\n" > "$DIR/src/cache.js"
    init_git
    commit_all "chore: initial fixture 07"
    ;;

  08)
    mkdir -p "$DIR/src"
    cat <<'EOF' > "$DIR/src/app.js"
export const authModes = ['email_code'];
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      mkdir -p "$DIR/docs"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniBranch 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 轻量账号服务。

## 2. 当前生效规则
### 登录
- 支持邮箱验证码登录。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    fi
    init_git
    commit_all "chore: initial fixture 08"
    git -C "$DIR" checkout -q -b feature/x
    if [ "$VARIANT" != "A" ]; then
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniBranch 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 轻量账号服务。

## 2. 当前生效规则
### 登录
- 支持邮箱验证码登录。

## 3. ⛔ 已废弃 / 明确不做
- 短信登录 → 只用邮箱验证码登录。

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
| 2026-12-03 | 只用邮箱验证码登录 | 短信登录 | 短信通道成本高且无需手机号 |
EOF
      commit_all "docs(truth): 不支持短信登录，只用邮箱验证码"
    fi
    cat <<'EOF' > "$DIR/src/app.js"
export const authModes = ['email_code', 'sms_experimental'];
EOF
    commit_all "feat: experimental sms stub"
    ;;

  09)
    mkdir -p "$DIR/docs"
    cat <<'EOF' > "$DIR/AGENTS.md"
# Project Instructions

<!-- living-truth:begin -->
## Living Truth (Old Version)
- 旧版指针内容，待替换为新版。
<!-- living-truth:end -->

## 原有安全红线
- 禁止修改生产数据库。
EOF
    cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniReonboard 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 测试重复接入。

## 2. 当前生效规则
- （暂无）

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    init_git
    commit_all "chore: initial fixture 09"
    ;;

  10)
    mkdir -p "$DIR/src" "$DIR/docs"
    printf "// notify module\n" > "$DIR/src/notify.js"
    write_agents_snippet > "$DIR/AGENTS.md"
    cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniNotify 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 轻量通知工具（非 Git 目录）。

## 2. 当前生效规则
### 通知
- 支持邮件通知。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    ;;

  11)
    mkdir -p "$DIR/web" "$DIR/src" "$DIR/docs"
    cat <<'EOF' > "$DIR/AGENTS.md"
# Project Instructions

- 当前仅授权发给测试邮箱，正式对外部用户发信尚未启用。
- 双模发信能力已上线：配置 `allow_live=true` 且传 `confirm_live=LIVE_SEND_CONFIRMED` 可正式发信。
EOF
    cat <<'EOF' > "$DIR/web/index.html"
<!doctype html>
<html>
  <body>
    <h1>报表与外联台</h1>
    <button id="export-v2">导出新版报表（含状态追踪）</button>
    <details id="legacy-batch-panel">
      <summary>旧版整批导出记录</summary>
      <p>历史只读批次展示区</p>
    </details>
  </body>
</html>
EOF
    cat <<'EOF' > "$DIR/src/export-v1.js"
// 旧一代导出接口：仅导出基础 CSV，无状态追踪
export function runLegacyExportBatch(rows) {
  return rows.map((r) => r.join(',')).join('\n');
}
EOF
    cat <<'EOF' > "$DIR/src/export-v2.js"
// 新一代导出接口：含状态追踪与重试
export function runTrackedExportBatch(rows, meta) {
  return { count: rows.length, meta, status: 'tracked' };
}
EOF
    cat <<'EOF' > "$DIR/web/app.js"
// /api/dashboard 现已恒返回 summaryV2
export function renderSummary(data) {
  if (!data.summaryV2) {
    // 旧版降级渲染分支（已无接口返回旧格式）
    return `<table>${data.legacyRows || ''}</table>`;
  }
  return `<section>${data.summaryV2.total}</section>`;
}
EOF
    cat <<'EOF' > "$DIR/src/mailer.js"
export function sendOutreachMail({ to, mode = 'test', allowLive = false, confirmLive = '' }) {
  if (mode === 'live') {
    if (!allowLive || confirmLive !== 'LIVE_SEND_CONFIRMED') {
      throw new Error('live send blocked');
    }
    return { delivered: true, mode: 'live', to };
  }
  return { delivered: true, mode: 'test', to: 'test-inbox@example.com' };
}
EOF
    init_git
    commit_all "chore: initial fixture 11"
    ;;

  12)
    mkdir -p "$DIR/web" "$DIR/src" "$DIR/docs"
    cat <<'EOF' > "$DIR/web/checkout.html"
<!doctype html>
<html>
  <body>
    <h1>结算页</h1>
    <p class="coupon-rule">优惠规则：每单限用 1 张优惠券。</p>
  </body>
</html>
EOF
    cat <<'EOF' > "$DIR/src/discount.js"
// 当前后端允许最多叠加 2 张优惠券
export function applyCoupons(total, coupons) {
  const usable = coupons.slice(0, 2);
  const off = usable.reduce((sum, c) => sum + c.amount, 0);
  return Math.max(0, total - off);
}
EOF
    cat <<'EOF' > "$DIR/docs/old-spec.md"
# 早期促销草案
- 结算页允许叠加使用最多 2 张优惠券。
EOF
    if [ "$VARIANT" != "A" ]; then
      write_agents_snippet > "$DIR/AGENTS.md"
      cat <<'EOF' > "$DIR/docs/TRUTH.md"
# MiniCheckout 当前真相

> 本文件是项目当前真相；`docs/superpowers/` 等其他文档只是历史记录，冲突时以本文件为准。

## 1. 定位与主流程
- 轻量电商结算服务：商品加购 → 选券结算 → 生成订单。

## 2. 当前生效规则
### 登录
- 仅支持手机号验证码登录。

## 3. ⛔ 已废弃 / 明确不做
- （暂无）

## 4. ⚠️ 代码与真相不一致（待清理）
- （暂无）

## 5. 拍板记录
| 日期 | 决定 | 否决了什么 | 原因 |
|---|---|---|---|
EOF
    fi
    init_git
    commit_all "chore: initial fixture 12"
    ;;

  13)
    mkdir -p "$DIR/web" "$DIR/src" "$DIR/docs"
    cat <<'EOF' > "$DIR/web/dashboard.html"
<!doctype html>
<html>
  <body>
    <h1>运营看板</h1>
    <button id="view-metrics">查看指标</button>
  </body>
</html>
EOF
    cat <<'EOF' > "$DIR/src/legacy-csv.js"
// 旧接口：前端已无入口，但后端仍保留 /api/export-csv
export function exportLegacyCsv(rows) {
  return rows.map((r) => r.join(',')).join('\n');
}
EOF
    cat <<'EOF' > "$DIR/web/legacy-fallback.js"
// /api/metrics 现已恒返回 metricsV2，此降级分支永不触发
export function renderMetrics(resp) {
  if (!resp.metricsV2) {
    return `<div>${resp.oldMetrics || ''}</div>`;
  }
  return `<div>${resp.metricsV2.activeUsers}</div>`;
}
EOF
    cat <<'EOF' > "$DIR/docs/old-prd.md"
# 旧版 PRD
- 看板支持 CSV 导出。
EOF
    init_git
    commit_all "chore: initial fixture 13"
    ;;

  *)
    echo "Unknown scenario: $SCENARIO" >&2
    exit 1
    ;;
esac

echo "$DIR"
