# Agent Skills Suite：`living-truth` + `qa-loop`

面向 **Antigravity** 和 **Codex** 的轻量工程方法论 Skill 套件：用 **`living-truth` 事前定真相**，用 **`qa-loop` 事后分层验真与自动修复闭环**。两个 Skill 既可协同联动，也可各自独立使用。

## 套件总览

| Skill | 目录 | 核心职责 | 是否可独立使用 |
|---|---|---|---|
| **living-truth** | `skills/living-truth/` | 为项目维护精简的 `docs/TRUTH.md`（当前生效规则、已废弃项、代码与真相不一致项、拍板记录），防止 AI 顺着遗留代码复活废弃功能。 | 是 |
| **qa-loop** | `skills/qa-loop/` | 在隔离 worktree 上按“清单确认 → 接口 → 浏览器 → 视觉体验 → 固化回归 →（按需）真实联调”分层测试、独立子代理修复与复测闭环。 | 是 |

### 两者如何互补（同时支持单独使用）

- **协同使用**：当项目已有 `docs/TRUTH.md` 时，`qa-loop` 在第 0 关优先读取它——第 3 栏 `⛔ 已废弃 / 明确不做` 的功能不进验收清单、修复员绝不复活；第 4 栏 `⚠️ 代码与真相不一致` 未经批准不擅动；跑测过程中用户对“待拍板”项的裁决会按 `living-truth` 规范同步记录 `docs(truth): ...`，丢弃实验分支前先 `cherry-pick` 回主分支。
- **独立使用**：未接入 `living-truth` 的项目可直接运行 `qa-loop`（不会强行创建 `docs/TRUTH.md`）；只接入 `living-truth` 的项目也无需运行 `qa-loop`。

## 一键安装（软链接，改一处双端生效）

在克隆后的仓库根目录执行：

```bash
bash scripts/install.sh
```

`scripts/install.sh` 会自动扫描 `skills/*` 下包含 `SKILL.md` 的所有技能，软链接到 `~/.agents/skills/<name>`（Codex）和 `~/.gemini/config/skills/<name>`（Antigravity）：
- 自动更新已有软链接（`ln -sfn`），不触碰其他无关技能（如 `qa-only`）；
- 若目标路径已存在真实非软链接目录/文件，会报错退出且绝不删除任何内容；
- 可随时运行自检：

```bash
bash scripts/install.sh --check
```

## 怎么在项目里使用

### 1. `living-truth`（维护项目当前真相）

在任意新项目或已有项目中，只需触发一次：

> 给这个项目接入 living-truth

- **接入后只多两样东西**：`AGENTS.md` 中的指针片段（`<!-- living-truth:begin -->` … `<!-- living-truth:end -->`）与固定 5 栏的 `docs/TRUTH.md`（目标 150–300 行）。
- **日常自动同步**：聊天中纠正方向或拍板时当场更新并单独提交 `docs(truth): ...`；代码收尾变更规则时同提交更新；放弃分支前自动保护 `docs(truth):` 记录。

### 2. `qa-loop`（分层自动验收与修复闭环）

开发完功能后直接触发（如“用 qa-loop 验收一下刚改的模块”）：

- **原工作目录零污染**：通过 `skills/qa-loop/scripts/qa-worktree.sh` 创建 `qa-loop/<run_id>` 隔离工作树（自动快照未提交改动，并挂载本地 `pre-push` 钩子禁止误推远端）。
- **用户只做头尾两件事**：开头 2 分钟核对范围与《验收清单 + 外部依赖测法清单》，结尾 5 分钟按汇总报告做真人终审并决定合并或丢弃隔离分支。

## 仓库目录结构

```text
.
├── README.md
├── scripts/
│   └── install.sh                      # 统一安装与校验软链接脚本
├── skills/
│   ├── living-truth/                   # 项目当前真相维护 skill
│   │   ├── SKILL.md
│   │   └── templates/
│   └── qa-loop/                        # 分层自动验收闭环 skill
│       ├── SKILL.md
│       ├── scripts/qa-worktree.sh      # 隔离 worktree 快照与清理脚本
│       ├── references/                 # 各关卡与角色细则
│       └── templates/                  # 报告与缺陷单模板
├── docs/superpowers/                   # 套件设计与实施计划归档
└── tests/                              # 脚本单测、结构校验与压力测试场景
```

## 运行测试

```bash
# 运行套件安装脚本、worktree 快照脚本与 living-truth 夹具单测
bash tests/qa-loop-scripts.test.sh

# 运行 qa-loop 文档、模板与角色边界结构校验
bash tests/validate-qa-loop.sh

# 单独生成 living-truth 压力测试假项目（测完清理 /tmp/living-truth-fixtures）
bash tests/make-fixture.sh 01 S
rm -rf /tmp/living-truth-fixtures
```
