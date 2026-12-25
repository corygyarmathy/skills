#!/usr/bin/env bash
set -euo pipefail

# Links the skills listed in LINKED into ~/.claude/skills, so an edit here is
# live in the next Claude Code session with no copy step. OpenCode reads the same
# directory. Re-run it after changing the list: links into this repo that are not
# on it are removed.
#
# This is for iterating on the skills. A consumer that must work without this
# checkout (afk-agent) vendors a pinned copy instead; see the README.

# Kept short on purpose: every linked skill pulls the agent towards its own
# workflow. Add one back when its absence is felt.
LINKED=(
    diagnosing-bugs
    handoff
    mentoring
    reviewing-changes
    teach
    wait-what
    writing-for-agents
)

REPO="$(cd "$(dirname "$0")/.." && pwd)"
DEST="${CLAUDE_SKILLS_DIR:-$HOME/.claude/skills}"

# A $DEST that resolves into this repo would put the links inside skills/.
case "$(readlink -f "$DEST" 2>/dev/null || true)" in
"$REPO" | "$REPO"/*)
    echo "error: $DEST resolves into this repo; remove it and re-run." >&2
    exit 1
    ;;
esac

mkdir -p "$DEST"

is_linked() {
    local name
    for name in "${LINKED[@]}"; do
        [ "$name" = "$1" ] && return 0
    done
    return 1
}

# A typo in the list should stop the run before it changes anything.
for name in "${LINKED[@]}"; do
    if [ ! -f "$REPO/skills/$name/SKILL.md" ]; then
        echo "error: LINKED names $name, which is not a skill in this repo." >&2
        exit 1
    fi
done

# Drop links into this repo that are not on the list.
for link in "$DEST"/*; do
    [ -L "$link" ] || continue
    target="$(readlink "$link")"
    case "$target" in
    "$REPO"/skills/*)
        if ! is_linked "$(basename "$link")"; then
            rm "$link"
            echo "removed $(basename "$link") (not in LINKED)"
        fi
        ;;
    esac
done

for name in "${LINKED[@]}"; do
    src="$REPO/skills/$name"
    target="$DEST/$name"

    # Never delete a real directory: it may be a skill installed some other way.
    if [ -e "$target" ] && [ ! -L "$target" ]; then
        echo "skipped $name: $target exists and is not a symlink" >&2
        continue
    fi

    ln -sfn "$src" "$target"
    echo "linked $name"
done
