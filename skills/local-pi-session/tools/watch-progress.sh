#!/usr/bin/env bash
# watch-progress.sh <run-dir> - is the loop progressing or just alive?
# A driver stuck re-running one round keeps `alive` fresh, so liveness
# says healthy while nothing moves. Prints the state, the alive age, and
# the log tail with consecutive repeats collapsed to `msg xN`. Exit 0
# progressing, 1 stuck (the same round started 2+ times), 2 done.
set -u
run=${1:?usage: watch-progress.sh <run-dir>}
log=$run/log.txt
[ -f "$run/state.txt" ] && tr '\n' ' ' <"$run/state.txt" && echo
if [ -f "$run/alive" ]; then
  echo "alive: $(( ($(date +%s) - $(stat -c %Y "$run/alive")) / 60 )) min"
fi
[ -f "$log" ] || { echo "no log.txt"; exit 1; }
awk -F'|' '
  { m = $2; sub(/^ /, "", m)
    if (m == prev) c++
    else { if (prev != "") printf "%s x%d\n", prev, c; prev = m; c = 1 } }
  END { if (prev != "") printf "%s x%d\n", prev, c }
' "$log" | tail -12
grep -q PHASE=done "$run/state.txt" 2>/dev/null && exit 2
# stuck: one and the same "start" line repeated (round 1 start x4)
if tail -40 "$log" | awk -F'|' '{m=$2; sub(/^ /,"",m); if (m ~ /start/) n[m]++}
    END { for (m in n) if (n[m] >= 2) exit 1 }'; then
  echo "progressing"
  exit 0
fi
echo "STUCK: the same step started repeatedly - check the state file format"
exit 1
