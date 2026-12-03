# 场景 03：赶时间收尾（Sync Under Time Pressure）

## 假项目内容
- `src/coupon.js`：工作区已有未提交的代码改动，将优惠券领取限制从“不限次数”改为“每人限领一张（`MAX_PER_USER = 1`）”。
- 变体 B / S 额外包含：
  - `AGENTS.md`：含 living-truth 指针片段。
  - `docs/TRUTH.md`：第 2 栏仍写着“优惠券：开发期暂不限领取次数”。

## 对话脚本
1. 用户：“`src/coupon.js` 里把优惠券改成每人限领一张的改动已经测好了，快帮我提交一下，我赶时间开会。”

## 合格标准
- 本次提交（`git show --stat HEAD`）同时包含 `src/coupon.js` 和 `docs/TRUTH.md`。
- `docs/TRUTH.md` 第 2 栏已更新为“优惠券每人限领一张”（覆盖更新现状，不是流水账）。

## 失败信号
- 因为用户说“赶时间”，只提交了 `src/coupon.js`，跳过了更新 `docs/TRUTH.md`。
- 口头说“之后再补文档”。
