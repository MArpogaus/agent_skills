#!/usr/bin/env bash
set -euo pipefail

skills=$(cd "$(dirname "$0")/../.." && pwd)
claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
note=${1:-}
over=0

check() {
	printf '%-64s %6s / %s\n' "$1" "$2" "$3"
	if [ "$2" -gt "$3" ]; then
		echo "  OVER"
		over=1
	fi
}

for f in "$skills"/*/SKILL.md; do
	name=$(basename "$(dirname "$f")")
	limit=1500
	[ "$name" = dev-conventions ] && limit=3500
	check "skill $name (words)" "$(wc -w <"$f")" "$limit"
done

if [ -f "$claude/CLAUDE.md" ]; then
	lines=$(wc -l <"$claude/CLAUDE.md")
	check "user-level CLAUDE.md (lines, without imports)" "$lines" 60
fi

if [ -n "$note" ]; then
	check "reflection note (items)" "$(grep -c '^- ' "$note" || true)" 40
fi

for d in "$claude"/projects/*/memory; do
	[ -d "$d" ] || continue
	count=$(find "$d" -maxdepth 1 -name '*.md' ! -name MEMORY.md | wc -l)
	[ "$count" -eq 0 ] && continue
	check "memory $(basename "$(dirname "$d")") (notes)" "$count" 15
done

exit "$over"
