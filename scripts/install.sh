#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

CHECK_ONLY=0
SKILL_FILTER=""

usage() {
  cat <<'EOF'
Usage: bash scripts/install.sh [--check] [--skill <name>]

Symlinks skills/<name> (every skill directory containing SKILL.md) to:
  $HOME/.agents/skills/<name>
  $HOME/.gemini/config/skills/<name>

Options:
  --check         Verify symlinks exist and point to this repository without modifying anything
  --skill <name>  Install or check only a single named skill under skills/<name>
  -h, --help      Show this help message
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --check)
      CHECK_ONLY=1
      shift
      ;;
    --skill)
      if [ $# -lt 2 ]; then
        echo "Error: --skill requires a skill name" >&2
        exit 1
      fi
      SKILL_FILTER="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [ -z "${HOME:-}" ]; then
  echo "Error: HOME environment variable is not set" >&2
  exit 1
fi

SKILL_NAMES=()
if [ -n "$SKILL_FILTER" ]; then
  if [ ! -f "$REPO_ROOT/skills/$SKILL_FILTER/SKILL.md" ]; then
    echo "Error: skill '$SKILL_FILTER' not found (missing $REPO_ROOT/skills/$SKILL_FILTER/SKILL.md)" >&2
    exit 1
  fi
  SKILL_NAMES+=("$SKILL_FILTER")
else
  for dir in "$REPO_ROOT"/skills/*; do
    [ -d "$dir" ] || continue
    [ -f "$dir/SKILL.md" ] || continue
    SKILL_NAMES+=("$(basename "$dir")")
  done
fi

if [ "${#SKILL_NAMES[@]}" -eq 0 ]; then
  echo "Error: no skills containing SKILL.md found under $REPO_ROOT/skills" >&2
  exit 1
fi

TARGET_ROOTS=(
  "$HOME/.agents/skills"
  "$HOME/.gemini/config/skills"
)

if [ "$CHECK_ONLY" -eq 1 ]; then
  ok=1
  for name in "${SKILL_NAMES[@]}"; do
    src="$REPO_ROOT/skills/$name"
    src_phys="$(cd -P "$src" && pwd)"
    for root in "${TARGET_ROOTS[@]}"; do
      target="$root/$name"
      if [ ! -L "$target" ]; then
        echo "Check failed: $target is missing or not a symlink" >&2
        ok=0
        continue
      fi
      link_val="$(readlink "$target")"
      target_phys=""
      if [ -d "$target" ]; then
        target_phys="$(cd -P "$target" && pwd)"
      fi
      if [ "$link_val" != "$src" ] && [ "$target_phys" != "$src_phys" ]; then
        echo "Check failed: $target -> $link_val (expected $src)" >&2
        ok=0
      fi
    done
  done
  if [ "$ok" -ne 1 ]; then
    exit 1
  fi
  echo "OK: ${#SKILL_NAMES[@]} skill(s) verified (${SKILL_NAMES[*]})"
  exit 0
fi

# Pre-flight validation: refuse to overwrite any real non-symlink file or directory
for name in "${SKILL_NAMES[@]}"; do
  for root in "${TARGET_ROOTS[@]}"; do
    target="$root/$name"
    if [ -e "$target" ] && [ ! -L "$target" ]; then
      echo "Error: refusing to overwrite existing non-symlink target: $target" >&2
      exit 1
    fi
  done
done

for root in "${TARGET_ROOTS[@]}"; do
  mkdir -p "$root"
done

for name in "${SKILL_NAMES[@]}"; do
  src="$REPO_ROOT/skills/$name"
  for root in "${TARGET_ROOTS[@]}"; do
    target="$root/$name"
    ln -sfn "$src" "$target"
    echo "Linked $target -> $src"
  done
done
