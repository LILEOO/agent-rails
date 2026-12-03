#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  qa-worktree.sh create <repo_dir> [run_id]
  qa-worktree.sh cleanup <repo_dir> <worktree_path> [--delete-branch]
EOF
}

if [ $# -lt 1 ]; then
  usage >&2
  exit 1
fi

SUBCMD="$1"
shift

resolve_repo_root() {
  local dir="$1"
  if [ ! -d "$dir" ]; then
    echo "Error: repository directory does not exist: $dir" >&2
    exit 1
  fi
  if ! git --no-optional-locks -C "$dir" rev-parse --verify HEAD >/dev/null 2>&1; then
    echo "Error: not a git repository with a valid HEAD commit: $dir" >&2
    exit 1
  fi
  local top
  top="$(git --no-optional-locks -C "$dir" rev-parse --show-toplevel)"
  (cd "$top" && pwd -P)
}

cmd_create() {
  if [ $# -lt 1 ] || [ $# -gt 2 ]; then
    usage >&2
    exit 1
  fi

  local repo_abs run_id
  repo_abs="$(resolve_repo_root "$1")"
  run_id="${2:-$(date +%Y%m%d-%H%M)}"

  case "$run_id" in
    ""|*[/[:space:]]*)
      echo "Error: invalid run_id '$run_id'" >&2
      exit 1
      ;;
  esac

  local repo_parent repo_name wt_root wt_path branch_name
  repo_parent="$(dirname "$repo_abs")"
  repo_name="$(basename "$repo_abs")"
  wt_root="${repo_parent}/.qa-worktrees"
  wt_path="${wt_root}/${repo_name}-${run_id}"
  branch_name="qa-loop/${run_id}"

  if [ -e "$wt_path" ] || [ -L "$wt_path" ]; then
    echo "Error: worktree path already exists: $wt_path" >&2
    exit 1
  fi
  if git --no-optional-locks -C "$repo_abs" show-ref --verify --quiet "refs/heads/${branch_name}"; then
    echo "Error: branch already exists: $branch_name" >&2
    exit 1
  fi

  mkdir -p "$wt_root"
  git -C "$repo_abs" worktree add -q -b "$branch_name" "$wt_path" HEAD

  # Install worktree-local pre-push hook without affecting non-qa-loop branches in source repo
  local wt_gitdir hooks_dir
  wt_gitdir="$(git -C "$wt_path" rev-parse --git-dir)"
  wt_gitdir="$(cd "$wt_path" && cd "$wt_gitdir" && pwd -P)"
  hooks_dir="${wt_gitdir}/qa-hooks"
  mkdir -p "$hooks_dir"
  cat <<'EOF' > "${hooks_dir}/pre-push"
#!/usr/bin/env bash
echo "ERROR: qa-loop forbids git push from isolated QA worktrees." >&2
exit 1
EOF
  chmod +x "${hooks_dir}/pre-push"
  git -C "$wt_path" config extensions.worktreeConfig true
  git -C "$wt_path" config --worktree core.hooksPath "$hooks_dir"

  # Mirror dirty working tree state from source repo without mutating source repo status
  local src_status
  src_status="$(git --no-optional-locks -C "$repo_abs" status --porcelain --untracked-files=all)"
  if [ -n "$src_status" ]; then
    local rel_path
    # Pass 1: apply deletions and file-to-directory typechanges before copying new files
    while IFS= read -r -d '' rel_path; do
      case "$rel_path" in
        .git|.git/*|*/.git/*|node_modules|node_modules/*|*/node_modules/*|.qa-worktrees|.qa-worktrees/*|*/.qa-worktrees/*)
          continue
          ;;
      esac
      if [ ! -L "$repo_abs/$rel_path" ] && [ ! -f "$repo_abs/$rel_path" ]; then
        rm -rf "$wt_path/$rel_path"
      fi
    done < <(git --no-optional-locks -C "$repo_abs" diff --no-renames --name-only -z HEAD)

    # Pass 2: mirror only modified/added tracked paths and non-ignored untracked files
    while IFS= read -r -d '' rel_path; do
      case "$rel_path" in
        .git|.git/*|*/.git/*|node_modules|node_modules/*|*/node_modules/*|.qa-worktrees|.qa-worktrees/*|*/.qa-worktrees/*)
          continue
          ;;
      esac
      if [ -L "$repo_abs/$rel_path" ] || [ -f "$repo_abs/$rel_path" ]; then
        local parent_dir
        parent_dir="$(dirname "$wt_path/$rel_path")"
        if { [ -e "$parent_dir" ] || [ -L "$parent_dir" ]; } && [ ! -d "$parent_dir" ]; then
          rm -rf "$parent_dir"
        fi
        mkdir -p "$parent_dir"
        rm -rf "$wt_path/$rel_path"
        cp -Pp "$repo_abs/$rel_path" "$wt_path/$rel_path"
      fi
    done < <(
      git --no-optional-locks -C "$repo_abs" diff --no-renames --name-only -z HEAD
      git --no-optional-locks -C "$repo_abs" ls-files --others --exclude-standard -z
    )

    if [ -n "$(git -C "$wt_path" status --porcelain --untracked-files=all)" ]; then
      git -C "$wt_path" add -A
      local git_name git_email
      git_name="$(git -C "$wt_path" config user.name || true)"
      git_email="$(git -C "$wt_path" config user.email || true)"
      git -C "$wt_path" \
        -c user.name="${git_name:-qa-loop}" \
        -c user.email="${git_email:-qa-loop@localhost}" \
        -c commit.gpgsign=false \
        commit -q --no-verify -m "chore(qa-loop): snapshot working tree"
    fi
  fi

  printf 'WORKTREE_PATH=%s\n' "$wt_path"
  printf 'BRANCH_NAME=%s\n' "$branch_name"
}

cmd_cleanup() {
  if [ $# -lt 2 ] || [ $# -gt 3 ]; then
    usage >&2
    exit 1
  fi

  local repo_abs wt_arg delete_branch=0
  repo_abs="$(resolve_repo_root "$1")"
  wt_arg="$2"
  if [ $# -eq 3 ]; then
    if [ "$3" = "--delete-branch" ]; then
      delete_branch=1
    else
      echo "Error: unknown option '$3' (expected --delete-branch)" >&2
      exit 1
    fi
  fi

  local wt_abs branch_name=""
  if [ -d "$wt_arg" ]; then
    wt_abs="$(cd "$wt_arg" && pwd -P)"
    branch_name="$(git -C "$wt_abs" symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
  else
    wt_abs="$wt_arg"
  fi

  if [ -z "$branch_name" ]; then
    local repo_name base_name
    repo_name="$(basename "$repo_abs")"
    base_name="$(basename "$wt_abs")"
    case "$base_name" in
      "${repo_name}-"*)
        branch_name="qa-loop/${base_name#${repo_name}-}"
        ;;
    esac
  fi

  if [ -d "$wt_abs" ]; then
    git -C "$repo_abs" worktree remove --force "$wt_abs"
  else
    git -C "$repo_abs" worktree prune
  fi
  rmdir "$(dirname "$wt_abs")" 2>/dev/null || true

  if [ "$delete_branch" -eq 1 ] && [ -n "$branch_name" ]; then
    case "$branch_name" in
      qa-loop/*)
        if git --no-optional-locks -C "$repo_abs" show-ref --verify --quiet "refs/heads/${branch_name}"; then
          git -C "$repo_abs" branch -D "$branch_name" >/dev/null
        fi
        ;;
      *)
        echo "Error: refusing to delete non-qa-loop branch: $branch_name" >&2
        exit 1
        ;;
    esac
  fi
}

case "$SUBCMD" in
  create)
    cmd_create "$@"
    ;;
  cleanup)
    cmd_cleanup "$@"
    ;;
  -h|--help)
    usage
    ;;
  *)
    echo "Error: unknown subcommand '$SUBCMD'" >&2
    usage >&2
    exit 1
    ;;
esac
