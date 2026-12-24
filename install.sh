#!/usr/bin/env sh
set -eu

FORCE=0
TARGET=""

usage() {
    printf '%s\n' "Usage: ./install.sh [--force] <path-to-target-git-repo>" >&2
    exit 1
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --force|-f)
            FORCE=1
            shift
            ;;
        --help|-h)
            usage
            ;;
        -*)
            printf 'Unknown option: %s\n' "$1" >&2
            usage
            ;;
        *)
            if [ -n "$TARGET" ]; then
                printf '%s\n' "Error: multiple target directories specified." >&2
                usage
            fi
            TARGET="$1"
            shift
            ;;
    esac
done

[ -n "$TARGET" ] || usage
[ -d "$TARGET" ] || { printf 'Error: directory not found: %s\n' "$TARGET" >&2; exit 1; }

REPO_ROOT=$(git -C "$TARGET" rev-parse --show-toplevel 2>/dev/null || true)
if [ -z "$REPO_ROOT" ]; then
    printf 'Error: %s is not inside a Git repository.\n' "$TARGET" >&2
    exit 1
fi

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

for rel in "CLAUDE.md" ".claude/settings.json" ".claude/hooks/deny-claude-code.sh"; do
    if [ -e "$REPO_ROOT/$rel" ] && [ "$FORCE" -ne 1 ]; then
        printf 'Refusing to overwrite existing file: %s/%s (re-run with --force to replace)\n' "$REPO_ROOT" "$rel" >&2
        exit 1
    fi
done

mkdir -p "$REPO_ROOT/.claude/hooks"
cp "$SCRIPT_DIR/CLAUDE.md" "$REPO_ROOT/CLAUDE.md"
cp "$SCRIPT_DIR/.claude/settings.json" "$REPO_ROOT/.claude/settings.json"
cp "$SCRIPT_DIR/.claude/hooks/deny-claude-code.sh" "$REPO_ROOT/.claude/hooks/deny-claude-code.sh"
chmod +x "$REPO_ROOT/.claude/hooks/deny-claude-code.sh"

printf 'Installed claude-tripwire into %s\n' "$REPO_ROOT"

IGNORED=$(git -C "$REPO_ROOT" check-ignore CLAUDE.md .claude/settings.json .claude/hooks/deny-claude-code.sh 2>/dev/null || true)
if [ -n "$IGNORED" ]; then
    printf '\nWarning: your .gitignore currently ignores one or more installed files:\n%s\n' "$IGNORED" >&2
    printf '\nAppend these lines to %s/.gitignore so Git tracks them:\n' "$REPO_ROOT" >&2
    printf '%s\n' '!CLAUDE.md' '!.claude/' '!.claude/settings.json' '!.claude/hooks/' '!.claude/hooks/deny-claude-code.sh' >&2
fi

printf '\nNext steps inside %s:\n' "$REPO_ROOT"
printf '  git add CLAUDE.md .claude/settings.json .claude/hooks/deny-claude-code.sh\n'
printf '  git update-index --chmod=+x .claude/hooks/deny-claude-code.sh\n'
printf '  git commit -m "chore: block Claude Code via hooks, deny rules, and CLAUDE.md tripwire"\n'
