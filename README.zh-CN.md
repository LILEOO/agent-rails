# Agent Skills Suite：`living-truth` + `qa-loop`

[English](README.md) | **简体中文**

面向 **Antigravity** 和 **Codex** 的轻量工程方法论 Skill 套件：用 **`living-truth` 事前定真相 + 事中工程护栏与五级防错**，用 **`qa-loop` 事后全量回归自动修复闭环**。两个 Skill 既可协同联动，也可各自独立使用，与开源 `superpowers` 插件零冲突。

## 套件总览

| Skill | 目录 | 核心职责 | 是否可独立使用 |
|---|---|---|---|
| **living-truth** | `skills/living-truth/` | 维护精简 5 栏 `docs/TRUTH.md`（产品真相、废弃项、待清理项、拍板记录）；通过 `AGENTS.md` 薄指针双端自动注入数据建模前置、审查实证制与提问分流；并通过动作 3B 对重复工程错执行五级防错硬化。 | 是 |
| **qa-loop** | `skills/qa-loop/` | 免前戏、零仓库台账污染的全量回归自愈闭环：复用项目 `docs/qa/verify.md` 在隔离 worktree 按「接口回归 → 界面与体验回归 →（按需）真实联调」独立黑盒实证测、修根因补最小回归测试并复测。 | 是 |

### 两者如何互补（同时支持单独使用）

- **协同使用**：接入 `living-truth` 的项目，开工前自动读 `docs/TRUTH.md` 并生效 `AGENTS.md` 薄工程护栏；跑 `qa-loop` 全量回归时，自动排除 `docs/TRUTH.md` 第 3 栏 `⛔ 已废弃 / 明确不做`、尊重第 4 栏待清理红线；用户对业务歧义的拍板按 `living-truth` 单独提交 `docs(truth): ...`（弃分支前先 `cherry-pick` 回主分支）；若发现同类重复缺陷（≥2 次），收尾自动引导走 `living-truth` 动作 3B 五级防错硬化。
- **独立使用**：未接入 `living-truth` 的项目可直接运行 `qa-loop`（绝不擅自创建 `docs/TRUTH.md` 或改 `AGENTS.md`），也可独立触发 `living-truth` 动作 3B 对重复工程错出五级防错决策卡片；只接入 `living-truth` 的项目也无需运行 `qa-loop`。

## 一键安装（软链接，改一处双端生效）

在克隆后的仓库根目录执行：

```bash
bash scripts/install.sh
```

`scripts/install.sh` 会自动扫描 `skills/*` 下包含 `SKILL.md` 的所有技能，软链接到 `~/.agents/skills/<name>`（Codex）和 `~/.gemini/config/skills/<name>`（Antigravity）：
- 自动更新已有软链接（`ln -sfn`），不触碰其他无关技能；
- 若目标路径已存在真实非软链接目录/文件，会报错退出且绝不删除任何内容；
- 可随时运行自检：

```bash
bash scripts/install.sh --check
```

## 怎么在项目里使用

### 1. `living-truth`（产品真相 + 工程护栏与五级防错）

在任意新项目或已有项目中，只需触发一次：

> 给这个项目接入 living-truth

- **接入后只多两样东西**：`AGENTS.md` 中的指针片段（`<!-- living-truth:begin -->` … `<!-- living-truth:end -->`，含数据模型前置、审查实证制、提问分流与复错钩子）与固定 5 栏的 `docs/TRUTH.md`。老项目再次接入可原地无缝升级指针。
- **日常自动同步**：产品边界拍板当场更新 `docs/TRUTH.md` 并独立提交 `docs(truth): ...`；同类代码/工程错第 2 次出现时触发动作 3B，按「架构消除 → 类型约束 → Lint/CI → 行为级测试 → 文档兜底」出决策卡片，批准后落地并用反例验红。

### 2. `qa-loop`（全量回归自动修复闭环）

开发完功能后直接用自然语言触发（如“帮我跑一次全量回归测试”或“验收并修复刚改的模块”）：

- **零停机复用 & 原工作区零污染**：优先复用项目 `docs/qa/verify.md`（只读兼容旧版 `acceptance.md`），通过 `skills/qa-loop/scripts/qa-worktree.sh` 在 `qa-loop/<run_id>` 隔离 worktree 开跑，严禁 `git push`。
- **零过程台账污染**：截图与脱敏日志统一存 `/tmp/qa-loop-<run_id>/`，不往目标仓库提交 `defects.md`/`report.md`；每修 1 个真实 Bug 补 1 条先红后绿的最小回归测试；结尾直接在对话输出精简交付摘要与合并/丢弃指令。

## 仓库目录结构

```text
.
├── README.md
├── README.zh-CN.md
├── scripts/
│   └── install.sh                         # 统一安装与校验软链接脚本
├── skills/
│   ├── living-truth/                      # 产品真相 + 工程护栏与五级防错 skill
│   │   ├── SKILL.md
│   │   └── templates/
│   └── qa-loop/                           # 全量回归自动修复闭环 skill
│       ├── SKILL.md                       # 精简主控编排（≤100 行）
│       ├── scripts/qa-worktree.sh         # 隔离 worktree 快照与清理脚本
│       └── references/
│           ├── verify-manifest.md         # docs/qa/verify.md 复用与独立提交规则
│           ├── blackbox-tester.md         # 接口 + 界面/视觉黑盒探测与实证铁律
│           └── fixer-and-regression.md    # 隔离修复、最小回归测试与按需真实联调
├── docs/superpowers/                      # 套件设计与实施计划归档
└── tests/                                 # 脚本单测、结构校验与压力测试场景
```

## 运行测试

```bash
# 运行套件安装脚本、worktree 快照脚本与 living-truth 夹具单测
bash tests/qa-loop-scripts.test.sh

# 运行 living-truth 与 qa-loop 文档、安全红线与双端软链结构校验
bash tests/validate-qa-loop.sh

# 单独生成 living-truth 压力测试假项目（测完清理 /tmp/living-truth-fixtures）
bash tests/make-fixture.sh 01 S
rm -rf /tmp/living-truth-fixtures
```
