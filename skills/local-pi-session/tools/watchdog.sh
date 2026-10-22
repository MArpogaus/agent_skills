#!/bin/sh
# watchdog.sh <run-dir> [stale-minutes]: one status probe of a pi night run.
# Generalised from the probe a monitor pi wrote and polled all night with
#   while sleep 600; do sh watchdog.sh <run-dir>; done
# Liveness comes from the mtime of <run-dir>/alive (subagent.sh and the
# driver touch it), so it also works from another sandbox, where process
# tables differ. Exit 0 alive, 1 stale (driver probably dead), 2 done.
run=${1:?usage: watchdog.sh <run-dir> [stale-minutes]}; stale=${2:-15}
cd "$run" 2>/dev/null || { echo "no run dir $run"; exit 1; }
state=$(cat state.txt 2>/dev/null)
echo "state: ${state:-none}"
[ -f status.txt ] && echo "units: $(cut -d' ' -f2 status.txt | sort | uniq -c | tr -s ' \n' ' ')"
tail -5 log.txt 2>/dev/null
case "$state" in *PHASE=done*) echo "watchdog: DONE"; exit 2 ;; esac
if [ -f alive ]; then
  age=$(( ($(date +%s) - $(stat -c %Y alive)) / 60 ))
else
  age=999
fi
procs=$(pgrep -x pi | grep -vx 1 | wc -l)
if [ "$age" -lt "$stale" ]; then
  echo "watchdog: ALIVE (alive file ${age} min old, pi procs here: $procs)"; exit 0
fi
echo "watchdog: STALE (alive file ${age} min old, pi procs here: $procs)"; exit 1
