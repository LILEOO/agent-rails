# 缺陷台账（defects.md）

- **Run ID**：`<YYYYMMDD-HHMM>`
- **隔离分支**：`qa-loop/<YYYYMMDD-HHMM>`
- **基准快照提交**：`<chore(qa-loop): snapshot working tree SHA>`
- **验收范围**：`局部（<模块/改动> + 主流程） | 全量`
- **对应清单**：`<QA_DIR>/acceptance.md`

> 规则：本文件随分支提交入库；`screenshots/` 与 `api-logs/` 下的运行证据由 `.gitignore` 忽略，仅在此记录相对路径。同一缺陷最多修复复测 `3` 轮（Round `1..3`），超限仍未通过标为 `unresolved`。

## 枚举说明

- **Gate（关卡）**：`1|2|3|5`（1=接口/逻辑，2=浏览器功能，3=视觉与体验，5=真实联调）
- **Severity（严重度）**：`阻断|严重|一般|建议`
  - `阻断`：主流程不可用、数据丢失/写错、未授权越权、500 崩溃
  - `严重`：主要功能异常、持久化失败、明显阻断操作
  - `一般`：边界校验缺失、非主流程瑕疵、局部布局错位/文案问题
  - `建议`：体验优化项（不阻塞主流程）
- **Status（状态）**：`open|fixed|unresolved|needs-decision`
  - `open`：待修复/待复测
  - `fixed`：修复员已修复且新测试员已附证据复测通过
  - `unresolved`：达 3 轮上限仍失败，或第 5 关外部依赖故障，或第 4 关回归未连过 3 次
  - `needs-decision`：涉及产品语义/业务规则未定义或超出清单，待用户拍板

## 汇总表

| ID | Gate | Severity | Status | Round | 验收项 ID | 修复 Commit SHA | 简述 |
|---|---|---|---|---|---|---|---|
| DEF-001 | 1 | 阻断 | open | 1 | AC-001 | - | <一句话问题描述> |

## 缺陷明细

### DEF-001

- **Gate**：`1|2|3|5`
- **Severity**：`阻断|严重|一般|建议`
- **Status**：`open|fixed|unresolved|needs-decision`
- **Round**：`1..3`
- **关联验收项**：`<acceptance.md 中的 ID，如 AC-001；若未覆盖写"未覆盖">`
- **实际现象（Observed）**：`<具体请求/操作、报错信息、HTTP 状态码或界面表现>`
- **预期行为（Expected）**：`<依据 acceptance.md ID 的预期结果与数据持久化/状态变化>`
- **证据路径（Evidence）**：`<QA_DIR>/runs/<YYYYMMDD-HHMM>/api-logs/...` 或 `screenshots/...`
- **修复提交（Fix commit SHA）**：`<fix commit short SHA 或 ->`
- **复测证据（Retest evidence）**：`<独立复测员执行结论 + 新证据路径，或 ->`
