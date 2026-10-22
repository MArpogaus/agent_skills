#!/bin/sh
# heartbeat.sh <run-dir> <driver-script> [interval-s] [stale-min]: revive a dead driver.
# Every interval: exit when state.txt says PHASE=done; else, when the alive
# file is stale AND no process runs <driver-script>, start it again detached.
# It never edits state: a restarted driver resumes from its own status file.
# Start it detached:  setsid nohup sh heartbeat.sh <run-dir> <driver> >/dev/null 2>&1 &
# A sandbox suspend kills this loop too; relaunch it after a resume.
run=${1:?usage}; driver=${2:?usage}; every=${3:-600}; stale=${4:-20}
here=$(cd "$(dirname "$0")" && pwd)
while true; do
  grep -q PHASE=done "$run/state.txt" 2>/dev/null && exit 0
  age=999
  [ -f "$run/alive" ] && age=$(( ($(date +%s) - $(stat -c %Y "$run/alive")) / 60 ))
  if [ "$age" -ge "$stale" ] && ! python3 "$here/kill-loop.py" "$(basename "$driver")" --dry >/dev/null; then
    echo "$(date -Is) | heartbeat: driver dead (alive ${age} min), restarting" >> "$run/log.txt"
    setsid nohup bash "$driver" >> "$run/driver.out" 2>&1 &
  fi
  sleep "$every"
done
