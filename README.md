# living-truth

一个面向 **Antigravity** 和 **Codex** 的极简全局 Skill：为每个项目维护一份短小、持续更新的“当前真相”活文档，防止 AI 顺着历史遗留代码把已废弃功能重新做回来。

## 接入后，每个项目只多两样东西

1. **`AGENTS.md` 中的一小段指针**（`<!-- living-truth:begin -->` … `<!-- living-truth:end -->`）：让 AI 每次开工自动先读 `docs/TRUTH.md`，不靠人记。
2. **`docs/TRUTH.md`**（目标 150–300 行，固定 5 栏）：
   - 定位与主流程
   - 当前生效规则（只写代码看不出来或会误导的规则）
   - ⛔ 已废弃 / 明确不做
   - ⚠️ 代码与真相不一致（待清理，未经批准不删代码）
   - 拍板记录（一行一条：日期 / 决定 / 否决了什么 / 原因）

## 怎么在项目里使用

在任意新项目或已有项目中，只需要**手动触发一次**，对 AI 说：

> 给这个项目接入 living-truth

- **新项目**：生成空白 5 栏 `docs/TRUTH.md` 并写入 `AGENTS.md` 指针。
- **已有项目**：起草核心主干，把“前端无入口但后端仍在 / 旧文档与代码冲突”的可疑项列成清单交给你拍板，确认后再提交；旧文档原地不动。
- **之后**：无需再记命令。对话中你纠正方向或拍板时，AI 当场更新 `docs/TRUTH.md` 并在当前分支单独提交（`docs(truth): ...`）；收尾随代码同步；放弃分支前自动保留 `docs(truth):` 提交；涉及清理代码时只提议、经你批准后再动。

## 安装（软链接，改一处两边生效）

```bash
mkdir -p ~/.gemini/config/skills ~/.agents/skills
ln -sfn /Users/leo/files/agent-skills/living-truth ~/.gemini/config/skills/living-truth
ln -sfn /Users/leo/files/agent-skills/living-truth ~/.agents/skills/living-truth
```

若某个工具无法识别软链接，改为复制目录：

```bash
rm -rf ~/.gemini/config/skills/living-truth ~/.agents/skills/living-truth
cp -R /Users/leo/files/agent-skills/living-truth ~/.gemini/config/skills/living-truth
cp -R /Users/leo/files/agent-skills/living-truth ~/.agents/skills/living-truth
```

## 修改 Skill 后如何重跑压力测试

仓库内置了 10 个压力测试场景（[tests/scenarios/](tests/scenarios/)）和假项目生成脚本（[tests/make-fixture.sh](tests/make-fixture.sh)）：

```bash
# 生成任意场景的假项目（位于 /tmp/living-truth-fixtures/，不碰真实项目）
bash tests/make-fixture.sh 01 S

# 测完清理临时目录
rm -rf /tmp/living-truth-fixtures
```

用全新的 AI 会话在对应临时目录按场景脚本执行，并对照场景里的“合格标准”核对 `git log`、`git status` 与回复。
