#!/usr/bin/env bash
# start-run.sh <run-dir> <driver-script> [interval-s] - driver + heartbeat,
# with pidfiles and argv proof, so no pattern-kill and no silent wrong argv
# is ever needed again. Refuses while a driver for this script runs.
# The heartbeat revives the driver after a sandbox suspend; stop both with
# stop-run.sh. Env: HB_INTERVAL (default 600), HB_STALE (default 20 min).
set -u
run=$(cd "${1:?usage: start-run.sh <run-dir> <driver>}" && pwd)
driver=${2:?usage: start-run.sh <run-dir> <driver>}
here=$(cd "$(dirname "$0")" && pwd)
[ -f "$driver" ] || { echo "not a file: $driver" >&2; exit 1; }
driver=$(realpath "$driver")
interval=${3:-${HB_INTERVAL:-600}}
stale=${HB_STALE:-20}

# a live driver is one whose argv is exactly `bash <driver>` (argv match,
# not -f substring: the substring would also match this very command line)
live_pid() { # <argv2-exact> <argv3-exact> [argv4-exact]
  ps -eo pid=,args= | awk -v a="$1" -v b="$2" -v c="${3:-}" \
    '$2==a && $3==b && (c=="" || $4==c) {print $1; exit}'
}
if [ -n "$(live_pid bash "$driver")" ]; then
  echo "driver already runs for $driver; use stop-run.sh first" >&2
  exit 1
fi

echo "$driver" >"$run/driver.cmd"
setsid nohup bash "$driver" >>"$run/driver.out" 2>&1 &
setsid nohup sh "$here/heartbeat.sh" "$run" "$driver" "$interval" "$stale" \
  >>"$run/heartbeat.out" 2>&1 &
sleep 2

dp=$(live_pid bash "$driver")
hp=$(live_pid sh "$here/heartbeat.sh" "$run")
[ -n "$dp" ] && echo "$dp" >"$run/driver.pid" || echo none >"$run/driver.pid"
[ -n "$hp" ] && echo "$hp" >"$run/heartbeat.pid" || echo none >"$run/heartbeat.pid"
echo "driver    pid=${dp:-DEAD} $driver"
echo "heartbeat pid=${hp:-DEAD} $run $driver $interval $stale"
[ -z "$dp" ] || [ -z "$hp" ] && exit 1
exit 0
