#!/usr/bin/env bash
# wait-done.sh <state-file> [--every S] -- cmd... - phase chain: sleep until
# the state file says PHASE=done, then exec the command. A sandbox suspend
# kills this too; relaunch after a resume (it waits from scratch, harmless).
set -u
state=${1:?usage: wait-done.sh <state-file> [--every S] -- cmd...}
shift
every=300
[ "${1:-}" = --every ] && { every=$2; shift 2; }
[ "${1:-}" = "--" ] && shift
[ "${1:-}" ] || { echo "no command given" >&2; exit 1; }
# a state file that never shows up is a typo, not a wait: fail loudly
for _ in 1 2 3; do [ -f "$state" ] && break; sleep "$every"; done
[ -f "$state" ] || { echo "no state file after 3 checks: $state" >&2; exit 3; }
while ! grep -q PHASE=done "$state" 2>/dev/null; do sleep "$every"; done
sleep 10 # let the driver finish its writes
exec "$@"
