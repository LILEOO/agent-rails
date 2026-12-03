# 第 4 关参考：主流程固化回归脚本（Regression Writer）

## 派发给子代理的输入包

主控在第 4 关开始时，启动**全新隔离上下文**的 `Regression Writer` 子代理（Antigravity 使用 `self` 子代理；Codex 使用独立子代理或独立 `codex exec` 进程），在隔离 worktree（分支 `qa-loop/<id>`）中将核心主流程固化为可长期运行的回归脚本。

### 角色约束与写路径边界

- **唯一允许写入路径**：
  - 项目既有的 E2E 测试目录（如 `e2e/`、`tests/e2e/`、`playwright/`）；或
  - 无界面项目的既有 API / 集成测试目录（如 `tests/api/`、`tests/integration/`）；以及
  - 测试配套的 `fixtures/`、`helpers/`、`support/` 目录。
- **严禁修改业务源码**：
  - 对任何业务源码、路由、组件、数据库迁移、环境变量模板或核心依赖配置保持**零改动**。
  - 若编写测试时发现疑似业务缺陷，不得顺手改源码，应终止固化并回报主控。
- **严禁修改台账与证据**：
  - 禁止改动 `<QA_DIR>/acceptance.md`、`<RUN_DIR>/defects.md`、`<RUN_DIR>/report.md` 或第 1~3 关生成的 `api-logs/`、`screenshots/`。
  - 所有 `report.md` 与 `defects.md` 的状态更新统一**由主控完成**，子代理严禁直接改写台账。
- **严禁执行 `git push`**：所有操作与提交均限制在本地隔离 worktree。

### 主控注入的输入清单

1. `<QA_DIR>/acceptance.md`：第 1 表中标记为 `主流程? = 是` 的条目（通常 `3~5` 条，自动跳过被第 1~3 关 `unresolved` 阻塞的流程），以及第 3 表《外部依赖与测法清单》。
2. 项目既有的测试框架配置与目录约定（Playwright / Vitest / Jest / Pytest 等）及可复用 `fixtures`、`helpers`。
3. **已确认隔离的本地栈信息**：
   - `BASE_URL` 与独立测试库状态重置入口；
   - Tier `①` 本地 Fake / 录制回放 / 外发捕获队列；
   - Tier `②` 本地隔离测试登录后门路由（禁止使用真实账号或 Tier `④`）。

### 派发提示词骨架（主控可直接复用）

```text
你是工作在隔离 worktree（<WORKTREE_PATH>，分支 qa-loop/<id>）中的 Regression Writer。
唯一允许写入路径为项目既有 E2E/API 测试目录及配套 fixtures/helpers，严禁修改任何业务源码或 acceptance.md/defects.md/report.md。
请依据 <QA_DIR>/acceptance.md 中 `主流程? = 是` 的非阻塞条目（<FLOW_IDS>），编写 qa-loop-<slug>.spec.ts（无界面项目写接口回归脚本）。
全程仅连接 Tier ①/② 本地隔离栈，并在同一隔离栈连续执行 3 次：
- 若 3/3 全通过：提交 `test(qa-loop): add regression spec for <flow>` 并回报 commit SHA；
- 若不足 3/3：立即删除或回滚全部新建测试文件并如实回报，严禁修改业务代码或要求派发修复员。
```

## 执行与判定清单

1. **命名规范与无界面项目降级**
   - **有界面项目**：在项目既有 E2E 目录创建 `qa-loop-<slug>.spec.ts`（如 `qa-loop-checkout.spec.ts`）。优先使用语义定位器（`getByRole`、`getByLabel`、`data-testid`），配合显式等待与状态断言，禁止使用脆弱的固定睡眠 `waitForTimeout`。
   - **无界面项目**：若第 0 关已判定项目无任何前端界面，自动改为在项目既有 API / 集成测试目录编写固化接口回归脚本（如 `qa-loop-<slug>.test.ts` 或 `test_qa_loop_<slug>.py`），完整覆盖主流程多步请求串联与数据库落库回读断言。

2. **全程 Tier `①`/`②` 隔离执行（Hermetic Only）**
   - 回归脚本只能使用 Tier `①`（本地 Fake / 录制回放 / 本地外发捕获队列）与 Tier `②`（本地隔离测试登录后门），**严禁连入开发/测试共享库、生产环境或触发 Tier `③`/`④` 真实外部服务**。
   - 每条脚本必须在 `beforeEach` / `afterEach` 中自行构造并清理测试数据，确保重复运行互不污染、不依赖人工预置数据。

3. **强制连续 3 次隔离连跑（3/3 稳定性门禁）**
   - 回归脚本编写完成后，必须在同一干净启动的本地隔离栈中**连续执行 3 次**完整测试命令，如实记录 3 次运行命令与退出状态。
   - 禁止只跑 1 次就宣称稳定，禁止在连跑期间手动修改断言或跳过失败步骤。
   - **仅当 3/3 全部通过时**，在隔离 worktree 中提交该回归脚本，提交信息严格遵循：
     `test(qa-loop): add regression spec for <flow>`
     （示例：`test(qa-loop): add regression spec for order-checkout`）

4. **未满 3/3 必须删除或回滚（Revert-on-Flake，严禁派发修复员）**
   - 只要连续 3 次中出现任何 1 次失败（`< 3/3` 通过），即判定本次回归固化失败：
     - **立即删除或回滚**新建的 `qa-loop-<slug>.spec.ts`（或无界面接口回归脚本）以及本次新增的 `fixtures`/`helpers`，保持分支工作区干净，不残留偶发失败（flaky）脚本。
     - **严禁派发修复员（NEVER dispatch Fixer）**：第 4 关失败绝不触发修复循环，也禁止通过放宽断言、删减校验或加 `.skip` 伪装通过。
     - 由**主控**在 `<RUN_DIR>/report.md` 的第 4 关汇总表与「未解决项（`unresolved`）」中登记为 `unresolved`（注明失败主流程、连跑结果如 `2/3` 及失败摘要），随后进入收口或第 5 关判断。

### Regression Writer 回执格式

```markdown
- 结论: PASS (3/3) | 脚本: `e2e/qa-loop-checkout.spec.ts` | 提交: `<short SHA>` (`test(qa-loop): add regression spec for checkout`)
- 连跑记录: Run1 PASS -> Run2 PASS -> Run3 PASS（隔离环境 Tier ①/②，无业务源码改动）
```

若连跑未满 3 次通过，回执格式如下（供主控在 `report.md` 登记 `unresolved`）：

```markdown
- 结论: REVERTED (2/3) | 已删除回滚: `e2e/qa-loop-checkout.spec.ts`（含新增 fixture）
- 失败摘要: Run1 PASS -> Run2 FAIL（订单详情回读超时） -> Run3 PASS | 建议主控在 report.md 记为 unresolved，未触发修复员
```
