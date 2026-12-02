#!/usr/bin/env bash
set -euo pipefail

warn=0
if [ "${1:-}" = --warn ]; then
	warn=1
	shift
fi
overrides=${1:?usage: context-budget.sh [--warn] OVERRIDES FRICTIONS}
frictions=${2:?usage: context-budget.sh [--warn] OVERRIDES FRICTIONS}

skills=$(cd "$(dirname "$0")/../.." && pwd)
claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
today=$(date +%s)
status=0

report() {
	if [ "$2" -gt "$3" ]; then
		echo "OVER: $1: $2 > $3"
		status=1
	elif [ "$warn" -eq 0 ]; then
		printf '%-64s %6s / %s\n' "$1" "$2" "$3"
	fi
}

report "PRINCIPLES.md (words)" "$(wc -w <"$skills/../PRINCIPLES.md")" 600

for f in "$skills"/*/SKILL.md; do
	name=$(basename "$(dirname "$f")")
	limit=1500
	[ "$name" = dev-conventions ] && limit=3500
	report "skill $name (words)" "$(wc -w <"$f")" "$limit"
done

if [ -f "$claude/CLAUDE.md" ]; then
	report "user-level CLAUDE.md (lines, imports not counted)" "$(grep -vc '^@' "$claude/CLAUDE.md")" 60
fi

items=$(grep -c '^- \[' "$overrides" || true)
report "overrides (items)" "$items" 10
grep -o '^- \[[^]]*, [0-9-]*\]' "$overrides" | grep -o '[0-9]\{4\}-[0-9-]*' | while read -r day; do
	age=$(((today - $(date -d "$day" +%s)) / 86400))
	if [ "$age" -gt 21 ]; then
		echo "OVER: override from $day is $age days old > 21"
	fi
done | grep . && status=1
sed -n 's/^- \[[^]]*\] *\([^:]*\):.*/\1/p' "$overrides" | sort | uniq -d | while read -r key; do
	echo "CONFLICT: two overrides patch $key"
done | grep . && status=1

report "friction log (entries)" "$(grep -c '^- \[' "$frictions" || true)" 30

for d in "$claude"/projects/*/memory; do
	[ -d "$d" ] || continue
	count=$(find "$d" -maxdepth 1 -name '*.md' ! -name MEMORY.md | wc -l)
	[ "$count" -eq 0 ] && continue
	report "memory $(basename "$(dirname "$d")") (notes)" "$count" 15
done

exit "$status"
