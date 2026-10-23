# driver-lib.sh - source this from a driver: state.txt, log.txt, liveness.
#
# The driver sets STATE_FILE, LOG_FILE and RUN_DIR, then:
#   state_init KEY=VALUE...   create state.txt once, one KEY=value per line
#   state_get KEY             print the value (empty when absent)
#   state_set KEY VALUE       update one line, insert the key when missing
#   say MESSAGE               one dated line in LOG_FILE
#   keep_alive                touch <run-dir>/alive (heartbeat liveness file)
# Never put two keys on one line: `sed s/^KEY=/` updates silently do nothing
# then, and the loop runs round 1 forever while the log looks healthy.

state_init() {
  [ -f "$STATE_FILE" ] && return 0
  mkdir -p "$(dirname "$STATE_FILE")"
  printf '%s\n' "$@" >"$STATE_FILE"
}

state_get() { sed -n "s/^$1=//p" "$STATE_FILE" | head -1; }

state_set() {
  grep -q "^$1=" "$STATE_FILE" 2>/dev/null || echo "$1=" >>"$STATE_FILE"
  sed -i "s/^$1=.*/$1=$2/" "$STATE_FILE"
}

say() { echo "$(date -Is) | $*" >>"$LOG_FILE"; }

keep_alive() {
  [ -n "${RUN_DIR:-}" ] && touch "$RUN_DIR/alive"
  return 0
}
