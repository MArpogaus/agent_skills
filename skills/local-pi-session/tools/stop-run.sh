#!/usr/bin/env bash
# stop-run.sh <run-dir> - kill the driver, its whole process tree (the
# subagent.sh -> timeout -> pi chain), and the heartbeat. PID-based only:
# pidfiles plus `pgrep -P`, never a pattern kill, which also matches the
# calling command line and kills the agent doing the cleanup.
set -u
run=$(cd "${1:?usage: stop-run.sh <run-dir>}" && pwd)
here=$(cd "$(dirname "$0")" && pwd)

kill_one() {
  pid=$1
  kill "$pid" 2>/dev/null || return 0
  for _ in 1 2 3 4 5; do
    st=$(ps -o stat= -p "$pid" 2>/dev/null)
    # gone, or a zombie under a non-reaping PID 1: dead either way
    { [ -z "$st" ] || [ "${st#Z}" != "$st" ]; } && return 0
    sleep 1
  done
  kill -9 "$pid" 2>/dev/null && echo "SIGKILL $pid"
}

killtree() { # children first, then the pid itself
  for k in $(pgrep -P "$1" 2>/dev/null); do killtree "$k"; done
  kill_one "$1"
}

# roots: the pidfiles, else the exact argv that start-run.sh started
# root_of <file> <argv2> <argv3> [argv4]: pidfile first; the extra argv
# slots keep a lookup for one run from matching another run's process
root_of() {
  pid=$(cat "$run/$1" 2>/dev/null)
  [ -n "$pid" ] && [ -d "/proc/$pid" ] && { echo "$pid"; return; }
  ps -eo pid=,args= | awk -v a="$2" -v b="$3" -v c="${4:-}" \
    '$2==a && $3==b && (c=="" || $4==c) {print $1; exit}'
}
driver=""
[ -f "$run/driver.cmd" ] && driver=$(cat "$run/driver.cmd")
roots=$(root_of heartbeat.pid sh "$here/heartbeat.sh" "$run")
[ -n "$driver" ] && roots="$roots $(root_of driver.pid bash "$driver")"
[ -z "${roots// /}" ] && { echo "no driver or heartbeat found for $run"; exit 0; }
for pid in $roots; do killtree "$pid"; done
# the heartbeat may have respawned the driver a moment before it died
if [ -n "$driver" ]; then
  for try in 1 2 3; do
    p=$(ps -eo pid=,args= | awk -v a="bash" -v b="$driver" \
      '$2==a && $3==b {print $1; exit}')
    [ -z "$p" ] && break
    echo "respawn (try $try): $p"; killtree "$p"
  done
fi
echo "stopped: $roots"
