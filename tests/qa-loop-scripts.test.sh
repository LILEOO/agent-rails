#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TMP_BASE="$(mktemp -d)"

cleanup_all() {
  rm -rf "$TMP_BASE" /tmp/living-truth-fixtures/01-S
  rmdir /tmp/living-truth-fixtures 2>/dev/null || true
}
trap cleanup_all EXIT

fail() {
  echo "  ASSERT FAILED: $*" >&2
  exit 1
}

init_test_repo() {
  local dir="$1"
  mkdir -p "$dir"
  git -C "$dir" init -q -b main
  git -C "$dir" config user.name "Test Bot"
  git -C "$dir" config user.email "test@example.com"
}

test_living_truth_relocated_and_fixture_works() {
  [ -f "$REPO_ROOT/skills/living-truth/SKILL.md" ] || fail "skills/living-truth/SKILL.md missing"
  [ -f "$REPO_ROOT/skills/living-truth/templates/TRUTH.md" ] || fail "skills/living-truth/templates/TRUTH.md missing"
  [ -f "$REPO_ROOT/skills/living-truth/templates/agents-snippet.md" ] || fail "skills/living-truth/templates/agents-snippet.md missing"
  [ ! -e "$REPO_ROOT/SKILL.md" ] || fail "root SKILL.md should have been moved"
  [ ! -e "$REPO_ROOT/templates" ] || fail "root templates/ should have been moved"

  local out
  out="$(bash "$REPO_ROOT/tests/make-fixture.sh" 01 S)"
  [ "$out" = "/tmp/living-truth-fixtures/01-S" ] || fail "unexpected fixture path: $out"
  [ -f "/tmp/living-truth-fixtures/01-S/AGENTS.md" ] || fail "fixture AGENTS.md missing"
  grep -q "living-truth:begin" "/tmp/living-truth-fixtures/01-S/AGENTS.md" || fail "AGENTS.md missing living-truth marker"
  rm -rf /tmp/living-truth-fixtures/01-S
  rmdir /tmp/living-truth-fixtures 2>/dev/null || true
}

test_dirty_worktree_snapshot_preserves_source_status() {
  [ -x "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" ] || fail "qa-worktree.sh missing or not executable"

  local box="$TMP_BASE/dirty-case"
  local remote="$box/remote.git"
  local src="$box/sample-app"
  mkdir -p "$box"
  git init -q --bare "$remote"
  init_test_repo "$src"
  git -C "$src" remote add origin "$remote"

  printf "node_modules/\n" > "$src/.gitignore"
  printf "a-v1\n" > "$src/a.txt"
  printf "b-v1\n" > "$src/b.txt"
  printf "delete-me\n" > "$src/del.txt"
  git -C "$src" add -A
  git -C "$src" commit -q -m "chore: initial commit"

  # Dirty working tree: staged edit, unstaged edit, untracked file, tracked deletion, ignored file
  printf "a-staged-v2\n" > "$src/a.txt"
  git -C "$src" add a.txt
  printf "b-unstaged-v2\n" > "$src/b.txt"
  mkdir -p "$src/sub"
  printf "new-untracked\n" > "$src/sub/new.txt"
  rm -f "$src/del.txt"
  mkdir -p "$src/node_modules"
  printf "module.exports = 1;\n" > "$src/node_modules/x.js"

  local before_status
  before_status="$(git -C "$src" status --porcelain)"

  local out wt branch
  out="$(bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" create "$src" 20261203-1700)"
  wt="$(printf '%s\n' "$out" | sed -n 's/^WORKTREE_PATH=//p')"
  branch="$(printf '%s\n' "$out" | sed -n 's/^BRANCH_NAME=//p')"

  [ -n "$wt" ] || fail "WORKTREE_PATH not printed"
  [ "$branch" = "qa-loop/20261203-1700" ] || fail "expected BRANCH_NAME=qa-loop/20261203-1700, got: $branch"

  local expected_wt_phys actual_wt_phys
  expected_wt_phys="$(cd "$box/.qa-worktrees" && pwd -P)/sample-app-20261203-1700"
  actual_wt_phys="$(cd "$wt" && pwd -P)"
  [ "$actual_wt_phys" = "$expected_wt_phys" ] || fail "unexpected worktree location: $actual_wt_phys vs $expected_wt_phys"

  local after_status
  after_status="$(git -C "$src" status --porcelain)"
  [ "$after_status" = "$before_status" ] || fail "source status --porcelain mutated"

  [ "$(git -C "$wt" rev-parse --abbrev-ref HEAD)" = "qa-loop/20261203-1700" ] || fail "wrong worktree branch"
  [ "$(git -C "$wt" log -1 --pretty=%s)" = "chore(qa-loop): snapshot working tree" ] || fail "missing snapshot commit"
  [ -z "$(git -C "$wt" status --porcelain)" ] || fail "worktree should be clean after snapshot"

  [ "$(cat "$wt/a.txt")" = "a-staged-v2" ] || fail "a.txt content mismatch"
  [ "$(cat "$wt/b.txt")" = "b-unstaged-v2" ] || fail "b.txt content mismatch"
  [ "$(cat "$wt/sub/new.txt")" = "new-untracked" ] || fail "sub/new.txt content mismatch"
  [ ! -e "$wt/del.txt" ] || fail "del.txt should be absent in snapshot"
  [ ! -e "$wt/node_modules/x.js" ] || fail "ignored node_modules/x.js should be absent in snapshot"

  local push_out push_rc=0
  push_out="$(git -C "$wt" push origin HEAD 2>&1)" || push_rc=$?
  [ "$push_rc" -ne 0 ] || fail "git push inside qa-loop worktree must fail"
  printf '%s\n' "$push_out" | grep -q "qa-loop forbids git push" || fail "expected pre-push block message, got: $push_out"

  # Source repo push on main must remain unaffected by worktree pre-push hook
  git -C "$src" push -q origin HEAD >/dev/null 2>&1 || fail "source repo push on main should still succeed"

  bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" cleanup "$src" "$wt" --delete-branch >/dev/null
}

test_dirty_worktree_file_to_dir_and_gpgsign_disabled() {
  [ -x "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" ] || fail "qa-worktree.sh missing or not executable"

  local box="$TMP_BASE/edge-case"
  local src="$box/edge-app"
  init_test_repo "$src"
  # Force GPG signing in source repo with a nonexistent binary so snapshot commit fails unless gpgsign is disabled
  git -C "$src" config commit.gpgsign true
  git -C "$src" config gpg.program /nonexistent/gpg-must-not-run

  printf "file-v1\n" > "$src/foo"
  printf "staged-file-v1\n" > "$src/foo-staged"
  mkdir -p "$src/dir-to-file"
  printf "inside-v1\n" > "$src/dir-to-file/old.txt"
  printf "rename-v1\n" > "$src/rename-old.txt"
  git -C "$src" add -A
  git -C "$src" -c commit.gpgsign=false commit -q -m "chore: initial edge-case commit"

  # 1. Unstaged file -> directory replacement (foo -> foo/sub/bar.txt)
  rm -f "$src/foo"
  mkdir -p "$src/foo/sub"
  printf "nested-bar\n" > "$src/foo/sub/bar.txt"

  # 2. Staged file -> directory replacement (foo-staged -> foo-staged/baz.txt)
  rm -f "$src/foo-staged"
  mkdir -p "$src/foo-staged"
  printf "staged-baz\n" > "$src/foo-staged/baz.txt"
  git -C "$src" add -A foo-staged

  # 3. Unstaged directory -> file replacement (dir-to-file/old.txt -> dir-to-file)
  rm -rf "$src/dir-to-file"
  printf "now-a-file\n" > "$src/dir-to-file"

  # 4. Staged rename (rename-old.txt -> rename-new.txt)
  git -C "$src" mv rename-old.txt rename-new.txt

  local before_status
  before_status="$(git -C "$src" status --porcelain)"

  local out wt branch
  out="$(bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" create "$src" edge-case)"
  wt="$(printf '%s\n' "$out" | sed -n 's/^WORKTREE_PATH=//p')"
  branch="$(printf '%s\n' "$out" | sed -n 's/^BRANCH_NAME=//p')"

  [ -n "$wt" ] || fail "WORKTREE_PATH not printed"
  [ "$branch" = "qa-loop/edge-case" ] || fail "expected BRANCH_NAME=qa-loop/edge-case, got: $branch"

  local after_status
  after_status="$(git -C "$src" status --porcelain)"
  [ "$after_status" = "$before_status" ] || fail "source status --porcelain mutated on edge-case"

  [ "$(git -C "$wt" log -1 --pretty=%s)" = "chore(qa-loop): snapshot working tree" ] || fail "missing snapshot commit on edge-case"
  [ -z "$(git -C "$wt" status --porcelain)" ] || fail "worktree should be clean after edge-case snapshot"

  [ -d "$wt/foo/sub" ] || fail "foo/sub should be a directory in snapshot"
  [ "$(cat "$wt/foo/sub/bar.txt")" = "nested-bar" ] || fail "foo/sub/bar.txt content mismatch"
  [ -d "$wt/foo-staged" ] || fail "foo-staged should be a directory in snapshot"
  [ "$(cat "$wt/foo-staged/baz.txt")" = "staged-baz" ] || fail "foo-staged/baz.txt content mismatch"
  [ -f "$wt/dir-to-file" ] && [ ! -d "$wt/dir-to-file" ] || fail "dir-to-file should be a regular file in snapshot"
  [ "$(cat "$wt/dir-to-file")" = "now-a-file" ] || fail "dir-to-file content mismatch"
  [ ! -e "$wt/rename-old.txt" ] || fail "rename-old.txt should be absent in snapshot"
  [ "$(cat "$wt/rename-new.txt")" = "rename-v1" ] || fail "rename-new.txt content mismatch"

  bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" cleanup "$src" "$wt" --delete-branch >/dev/null
}

test_clean_worktree_no_extra_commit_and_cleanup() {
  [ -x "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" ] || fail "qa-worktree.sh missing or not executable"

  local box="$TMP_BASE/clean-case"
  local src="$box/clean-repo"
  init_test_repo "$src"
  printf "hello\n" > "$src/index.txt"
  git -C "$src" add -A
  git -C "$src" commit -q -m "chore: initial clean commit"
  local head_sha
  head_sha="$(git -C "$src" rev-parse HEAD)"

  local out1 wt1
  out1="$(bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" create "$src" clean1)"
  wt1="$(printf '%s\n' "$out1" | sed -n 's/^WORKTREE_PATH=//p')"
  [ "$(git -C "$wt1" rev-parse HEAD)" = "$head_sha" ] || fail "clean repo must not create extra snapshot commit"

  bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" cleanup "$src" "$wt1" >/dev/null
  [ ! -e "$wt1" ] || fail "worktree directory $wt1 was not removed"
  git -C "$src" show-ref --verify --quiet "refs/heads/qa-loop/clean1" || fail "qa-loop/clean1 branch should be preserved without --delete-branch"

  local out2 wt2
  out2="$(bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" create "$src" clean2)"
  wt2="$(printf '%s\n' "$out2" | sed -n 's/^WORKTREE_PATH=//p')"
  bash "$REPO_ROOT/skills/qa-loop/scripts/qa-worktree.sh" cleanup "$src" "$wt2" --delete-branch >/dev/null
  [ ! -e "$wt2" ] || fail "worktree directory $wt2 was not removed"
  if git -C "$src" show-ref --verify --quiet "refs/heads/qa-loop/clean2"; then
    fail "qa-loop/clean2 branch should be deleted with --delete-branch"
  fi
}

test_install_updates_symlinks_and_refuses_real_dir() {
  [ -x "$REPO_ROOT/scripts/install.sh" ] || fail "scripts/install.sh missing or not executable"

  local tmp_home="$TMP_BASE/home"
  mkdir -p "$tmp_home/.agents/skills" "$tmp_home/.gemini/config/skills/qa-only"
  ln -s "/old/nonexistent/path" "$tmp_home/.agents/skills/living-truth"
  printf "untouched\n" > "$tmp_home/.gemini/config/skills/qa-only/SKILL.md"

  HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" >/dev/null
  HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" --check >/dev/null

  local found_any=0
  for skill_dir in "$REPO_ROOT"/skills/*; do
    [ -d "$skill_dir" ] || continue
    [ -f "$skill_dir/SKILL.md" ] || continue
    found_any=1
    local name
    name="$(basename "$skill_dir")"
    for target in "$tmp_home/.agents/skills/$name" "$tmp_home/.gemini/config/skills/$name"; do
      [ -L "$target" ] || fail "expected symlink at $target"
      [ "$(readlink "$target")" = "$skill_dir" ] || fail "wrong symlink target at $target: $(readlink "$target")"
    done
  done
  [ "$found_any" -eq 1 ] || fail "no skills with SKILL.md found under skills/"
  [ -f "$tmp_home/.gemini/config/skills/qa-only/SKILL.md" ] || fail "unrelated qa-only dir should remain untouched"

  # Replace one target with a real directory containing keep.txt -> must refuse without deleting
  rm -f "$tmp_home/.gemini/config/skills/living-truth"
  mkdir -p "$tmp_home/.gemini/config/skills/living-truth"
  printf "precious\n" > "$tmp_home/.gemini/config/skills/living-truth/keep.txt"

  local rc=0
  HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" >/dev/null 2>&1 || rc=$?
  [ "$rc" -eq 1 ] || fail "expected install.sh to exit 1 on real directory conflict, got $rc"
  [ -f "$tmp_home/.gemini/config/skills/living-truth/keep.txt" ] || fail "keep.txt was deleted!"
  [ "$(cat "$tmp_home/.gemini/config/skills/living-truth/keep.txt")" = "precious" ] || fail "keep.txt content altered!"

  local check_rc=0
  HOME="$tmp_home" bash "$REPO_ROOT/scripts/install.sh" --check >/dev/null 2>&1 || check_rc=$?
  [ "$check_rc" -ne 0 ] || fail "expected install.sh --check to exit non-zero on real directory conflict"
}

TESTS=(
  test_living_truth_relocated_and_fixture_works
  test_dirty_worktree_snapshot_preserves_source_status
  test_dirty_worktree_file_to_dir_and_gpgsign_disabled
  test_clean_worktree_no_extra_commit_and_cleanup
  test_install_updates_symlinks_and_refuses_real_dir
)

passed=0
failed=0
for fn in "${TESTS[@]}"; do
  if ( "$fn" ); then
    echo "PASS: $fn"
    passed=$((passed + 1))
  else
    echo "FAIL: $fn"
    failed=$((failed + 1))
  fi
done

echo "${passed} passed, ${failed} failed"
[ "$failed" -eq 0 ]
