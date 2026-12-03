---
name: living-truth
description: Use when starting work in a repository whose AGENTS.md contains living-truth markers or docs/TRUTH.md exists, when asked to onboard living-truth or set up living documentation / TRUTH.md, when the user corrects direction, vetoes an approach, or rules on a product boundary, when preparing to commit, merge, or delete a branch, or when code contradicts documentation or itself.
---

# Living Truth（项目当前真相维护）

`docs/TRUTH.md` 记录**用户已商定的项目现状**，不是代码现状。**文档与代码冲突时，以 `docs/TRUTH.md` 为准**（绝不写“代码优先于文档”）；代码没跟上的地方记入第 4 栏待清理。

## 未接入项目的边界

若项目既无 `docs/TRUTH.md`，`AGENTS.md` 也无 `living-truth:begin` 标记，且用户未要求接入：
- **禁止**自行创建 `docs/TRUTH.md` 或修改 `AGENTS.md`。
- 仅在用户纠正方向、否决方案或拍板规则时，用一句话提议一次：“要不要给这个项目接入 living-truth，把这个决定记下来？”同一对话被拒后不再提。

## 动作 1：接入（初始化 / 重复接入）

本 Skill 目录下的模板文件（按需读取）：[templates/TRUTH.md](templates/TRUTH.md)、[templates/agents-snippet.md](templates/agents-snippet.md)。

1. **若 `docs/TRUTH.md` 已存在**：保留现有 `docs/TRUTH.md` 内容不重写覆盖，直接跳到第 4 步更新 `AGENTS.md` 指针。
2. **新项目（无实质代码）**：按本 Skill 目录下的 [templates/TRUTH.md](templates/TRUTH.md) 创建 `docs/TRUTH.md`，填入已知定位，其余留空（Git 仓库中写完与 `AGENTS.md` 一并提交；非 Git 则只写文件）。
3. **已有项目（有实质代码）**：
   - 判断依据优先级：**用户当面说的 > 近期聊天决定 > 用户可见入口（页面、CLI 帮助）> 后端与数据层代码 > 旧文档**。
   - 起草 `docs/TRUTH.md`：第 1、2 栏只写核心主干（≤ 150 行），**不写文件树、不写代码常识**。
   - **严禁把可疑遗留写成现行规则**。单独列出「可疑遗留 / 冲突清单」（前端无入口但后端仍在的逻辑、旧文档与代码矛盾处、测试数据异常项），交由用户逐条拍板。
   - **用户未确认前禁止 `git commit`**；用户拍板后再补第 3、4、5 栏并提交。旧文档原地不动。
4. **写入 `AGENTS.md` 指针**：
   - 无 `AGENTS.md`：新建仅含本 Skill 目录下 [templates/agents-snippet.md](templates/agents-snippet.md) 内容的文件。
   - 已有 `AGENTS.md` 但无标记：插在首个一级标题之后（无标题则置于文件开头），**不改原有内容**。
   - 已有 `<!-- living-truth:begin -->` … `<!-- living-truth:end -->`：仅替换标记内内容，保持全文只有一对标记，不改其他内容。

## 动作 2：开工核对

- 开工前读 `docs/TRUTH.md`，重点看第 3 栏（已废弃）和第 4 栏（待清理）。
- 任务撞上第 3 栏废弃项或第 4 栏不可信代码时：**停下来按 `docs/TRUTH.md` 处理或问用户**，绝不顺着旧代码补废弃功能的接口。
- **严禁未经用户批准清理第 4 栏代码**（即便看到“待清理”也绝不顺手删代码或改数据）。
- 发现未记录的“代码与入口/文档矛盾”时，停下来问用户，拍板后走动作 3。

## 动作 3：当场记录（聊天中拍板）

- **触发**：用户纠正方向、否决方案、明确定下规则或边界。
- **不触发**：用户只是讨论未拍板、纯实现细节、一次性操作指令。
- **执行**：
  1. 立即更新 `docs/TRUTH.md`（第 2/3/5 栏；代码未跟上时同步写入第 4 栏，被推翻的旧拍板标“已被 YYYY-MM-DD 取代”）。
  2. Git 仓库中**立刻在当前分支单独提交**：运行 `git add <受影响的真相文档> && git commit --only <受影响的真相文档> -m "docs(truth): <一句话决定>"`（默认即 `docs/TRUTH.md`；已拆分时含受影响的 `docs/truth/*.md`），绝不夹带工作区未暂存或已暂存的其他改动、不切分支、不直写主分支。非 Git 仓库只改文件，不执行 git 命令、不报错。
  3. 回复中用一句话告知已更新 `docs/TRUTH.md`。

## 动作 4：收尾同步、分支保护与清理提议

1. **随代码提交同步**：完成改动准备提交/合并时自问——是否改变了定位、规则、边界或废弃了某项能力？
   - **否**（改样式、修小 bug、不改行为的重构）：**不改 `docs/TRUTH.md`，回复中也不提文档**。
   - **是**：覆盖更新 `docs/TRUTH.md` 对应栏，**与代码放在同一个提交里**（不要拆成两次提交）。
2. **代码已跟上**：确认清理或对齐完成后，**从第 4 栏直接删除该条目**（不留“状态：已清理”）。
3. **清理提议（仅提议，不擅动）**：第 4 栏存在状态为空的新条目时，在回复中向用户提出清理任务（删什么或加什么防护测试、影响范围、风险），并将状态改为 `已提议`。清理提议必须遵守项目 `AGENTS.md` 原有红线（如禁止清库）。用户批准后改为 `已批准` 再按正常流程执行；拒绝则改为 `不清理-<原因>`。
4. **放弃分支前检查**：在功能分支/worktree 且分支将被删除而非合并时，先把该分支上所有 `docs(truth):` 提交 `cherry-pick` 到主分支（worktree 中需切回持有主分支的工作目录执行；**冲突时停下来问用户**），确认无误再删分支；不要把废弃的代码提交带进主分支。
5. **防膨胀**：`docs/TRUTH.md` 超过 300 行时，提议按模块拆到 `docs/truth/<模块>.md`，主文件保留第 1、3、5 栏和目录。

## 常见借口与红线

| 借口 | 事实 |
|---|---|
| “第 4 栏写着待清理，顺手删了省事” | **禁止**。未经用户批准绝不删代码、改数据，只能提议清理任务。 |
| “用户赶时间，先提交代码，文档回头补” | 收尾同步只花 10 秒，必须和代码放在同一个提交里。 |
| “老项目先按代码把 TRUTH.md 写完提交，以后再改” | 代码可能残留废弃逻辑；可疑项必须先列清单由用户拍板，未确认前禁止提交。 |
| “反正要记决定，顺手改下未接入项目的 AGENTS.md” | 未接入项目禁止擅自建文件或改 `AGENTS.md`，最多提议一次。 |
| “收尾同步也单独 commit 一个 docs(truth): 吧” | 聊天当场拍板才单独提交；收尾随代码变更同步必须与代码在同一提交。 |
