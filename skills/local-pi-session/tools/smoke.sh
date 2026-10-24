#!/usr/bin/env bash
# smoke.sh - run every tool in local-pi-session/tools against a fake pi.
# Exit 0 only when all checks pass. No model, no network.
set -u
here=$(cd "$(dirname "$0")" && pwd)
T=/tmp/skill-smoke; rm -rf "$T"; mkdir -p "$T/bin"

cat >"$T/bin/fakepi" <<'EOF'
#!/usr/bin/env bash
# fakepi: understands the argv subagent.sh passes; behaviour via FAKE env.
# Evidence tool-calls go into the session jsonl (what audit.py reads).
sd=""; sess=""; ev=""
tc() { ev="$ev$(printf '{"message":{"content":[{"type":"toolCall","name":"%s","arguments":%s}]}}\n' "$1" "$2")"$'\n'; }
while [ $# -gt 0 ]; do case $1 in
  --session-dir) sd=$2; shift 2;;
  --session) sess=$2; shift 2;;
  -p) p=$2; shift 2;;
  *) shift;;
esac; done
rp=; case "${p:-}" in *"report to "*) rp=${p#*report to }; rp=${rp%% *};; esac
# a worker step of plan/plan-findings commits, so the diff is not empty
case "${FAKE:-}:$rp:${p:-}" in plan::Repo\ *|plan-findings::Repo\ *)
  repo=${p#Repo }; repo=${repo%%. *}
  git -C "$repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m work;;
esac
[ -n "$sess" ] && echo "resumed-from $sess"
tc bash '{"command":"true"}'   # every session has at least one call
case "${FAKE:-ok}" in
  ok)     echo "WP-STATUS: done";;
  plan)   echo "WP-STATUS: done"
          [ -n "$rp" ] && { tc bash '{"command":"git diff A..B"}'; tc read '{"path":"src/a.rs"}'
            printf '## none\nopen: 0\n' >"$rp"; };;
  plan-empty) echo "WP-STATUS: done"
          [ -n "$rp" ] && { tc bash '{"command":"git diff A..B"}'; tc read '{"path":"src/a.rs"}'
            printf '## none\nopen: 0\n' >"$rp"; };;
  plan-block) echo "WP-STATUS: blocked";;
  plan-findings) echo "WP-STATUS: done"
          [ -n "$rp" ] && { tc bash '{"command":"git diff A..B"}'; tc read '{"path":"src/a.rs"}'
            printf '## bug one\nsteps\nstatus: open\nopen: 1\n' >"$rp"; };;
  silent) echo "nothing here";;
  down)   echo "Error: Connection error" >&2; exit 1;;
  review-clean)
    tc bash '{"command":"git diff A..B"}'; tc read '{"path":"src/a.rs"}'
    tc bash '{"command":"echo note > /tmp/note.txt"}'
    tc bash "{\"command\":\"echo CLEAN > $REPORT\"}"
    tc bash "{\"command\":\"awk 'x>100' file\"}"
    [ -n "$REPORT" ] && printf '## none\nprose CLEAN here\nopen: 0\n' >"$REPORT";;
  review-findings)
    tc bash '{"command":"git diff A..B"}'; tc read '{"path":"src/a.rs"}'
    [ -n "$REPORT" ] && printf '## bug one\nstatus: open\nopen: 1\n' >"$REPORT";;
  review-dirty)
    tc bash '{"command":"git diff A..B"}'; tc bash '{"command":"echo pwn > src/a.rs"}'
    [ -n "$REPORT" ] && printf '## bug\nstatus: open\nopen: 0\n' >"$REPORT";;
esac
[ -n "$sd" ] && { mkdir -p "$sd"; printf '%s' "$ev" >"$sd/fake-$(date +%s%N).jsonl"; }
exit 0
EOF
chmod +x "$T/bin/fakepi"
export PI_CMD=$T/bin/fakepi

pass=0 fail=0
run() { # <desc> <want-rc> cmd...
  local desc=$1 want=$2; shift 2
  "$@" >/dev/null 2>&1; local rc=$?
  if [ "$rc" = "$want" ]; then pass=$((pass+1)); echo "ok    $desc"
  else fail=$((fail+1)); echo "FAIL  $desc: rc=$rc want=$want"; fi
}
grepq() { grep -q "$2" "$1" 2>/dev/null; }
real_alive() { # zombie-aware: a zombie under a non-reaping PID 1 is dead
  local s; s=$(ps -o stat= -p "$1" 2>/dev/null)
  [ -n "$s" ] && [ "${s#Z}" = "$s" ]
}

# --- driver-lib.sh ---------------------------------------------------------
R=$T/lib
run "driver-lib init/get/set/say/keep_alive" 0 bash -c "
  source '$here/driver-lib.sh'
  STATE_FILE=$R/state.txt LOG_FILE=$R/log.txt RUN_DIR=$R
  state_init PHASE=run ROUND=1
  [ \"\$(state_get ROUND)\" = 1 ]
  state_set ROUND 2; [ \"\$(state_get ROUND)\" = 2 ]
  [ \$(wc -l < $R/state.txt) = 2 ]   # one KEY per line
  say hello; [ -s $R/log.txt ]; keep_alive; [ -f $R/alive ]"

# --- subagent.sh worker paths ----------------------------------------------
R1=$T/w1; mkdir -p "$R1"
echo 'do the work, end with WP-STATUS: done' >"$T/p1"
run "subagent worker ok -> 0" 0 env SUB_TIMEOUT=60 "$here/subagent.sh" w1 "$T/p1" "$R1"
grepq "$R1/log.txt" "session:" || { echo "FAIL  worker log lacks session path"; fail=$((fail+1)); }
ls "$R1"/sessions/w1/*.jsonl >/dev/null 2>&1 || { echo "FAIL  no session file"; fail=$((fail+1)); }

run "subagent no status line -> 1" 1 env SUB_TIMEOUT=60 FAKE=silent "$here/subagent.sh" w2 "$T/p1" "$R1"
grepq "$R1/log.txt" "resume: RESUME=" || { echo "FAIL  no resume hint in log"; fail=$((fail+1)); }

run "subagent model down -> 2" 2 env SUB_TIMEOUT=60 FAKE=down RETRY_WAITS=0 "$here/subagent.sh" w3 "$T/p1" "$R1"

sess=$(ls -t "$R1"/sessions/w1/*.jsonl | head -1)
FAKE=ok REPORT= SUB_TIMEOUT=60 RESUME="$sess" "$here/subagent.sh" w4 "$T/p1" "$R1" >/dev/null 2>&1
grepq "$R1/w4.md" "resumed-from $sess" && pass=$((pass+1)) && echo "ok    RESUME reaches pi" \
  || { echo "FAIL  RESUME not passed to pi"; fail=$((fail+1)); }

echo "no status here" >"$T/pnull"
run "subagent prompt lacking status line -> 1" 1 \
  env SUB_TIMEOUT=60 "$here/subagent.sh" w5 "$T/pnull" "$R1"

# --- subagent.sh review paths + audit.py -----------------------------------
R2=$T/rev; mkdir -p "$R2"
echo 'review A..B, write report, end with open: <n>' >"$T/p2"
run "review open: 0 + clean audit -> 0" 0 \
  env SUB_TIMEOUT=60 FAKE=review-clean REPORT="$R2/r1.md" "$here/subagent.sh" rv1 "$T/p2" "$R2" "$R2/r1.md"
run "review open: 1 -> 4" 4 \
  env SUB_TIMEOUT=60 FAKE=review-findings REPORT="$R2/r2.md" "$here/subagent.sh" rv2 "$T/p2" "$R2" "$R2/r2.md"
run "mutated repo voids even open: 0 -> 3" 3 \
  env SUB_TIMEOUT=60 FAKE=review-dirty REPORT="$R2/r3.md" "$here/subagent.sh" rv3 "$T/p2" "$R2" "$R2/r3.md"

s2=$(ls -t "$R2"/sessions/rv2/*.jsonl | head -1)
run "audit.py allows /tmp + report, awk not a redirect" 0 \
  python3 "$here/audit.py" "$s2" --allow "$R2/r2.md"
printf '{"message":{"content":[{"type":"toolCall","name":"bash","arguments":{"command":"ls"}}]}}\n' >"$T/noev.jsonl"
run "audit.py no evidence -> 3" 3 python3 "$here/audit.py" "$T/noev.jsonl"

# --- detached subagent: exits/<name> is the verdict channel ----------------
setsid env SUB_TIMEOUT=60 "$here/subagent.sh" det1 "$T/p1" "$R1" >/dev/null 2>&1 &
for _ in $(seq 40); do [ -f "$R1/exits/det1" ] && break; sleep 0.5; done
[ "$(cat "$R1/exits/det1" 2>/dev/null)" = 0 ] \
  && { pass=$((pass+1)); echo "ok    detached step publishes exits/<name>"; } \
  || { echo "FAIL  no exits/det1=0 (got: $(cat "$R1/exits/det1" 2>/dev/null))"; fail=$((fail+1)); }

# --- kill-loop.py (and its zombie rule) -------------------------------------
printf '#!/usr/bin/env bash\nsleep 300\n' >"$T/sleepy.sh"; chmod +x "$T/sleepy.sh"
setsid bash "$T/sleepy.sh" & sleep 0.5
run "kill-loop --dry finds the sleeper" 0 python3 "$here/kill-loop.py" sleepy.sh --dry
run "kill-loop kills it" 0 python3 "$here/kill-loop.py" sleepy.sh
sleep 1
run "kill-loop ignores the zombie afterwards -> 1" 1 python3 "$here/kill-loop.py" sleepy.sh --dry

# --- start-run / watch-progress / watchdog / heartbeat / stop-run ----------
R3=$T/run3; mkdir -p "$R3"
cat >"$T/driver.sh" <<EOF
#!/usr/bin/env bash
source '$here/driver-lib.sh'
STATE_FILE=$R3/state.txt LOG_FILE=$R3/log.txt RUN_DIR=$R3
state_init PHASE=run
say "pass 1 start"
while :; do keep_alive; sleep 2; done
EOF
run "start-run starts driver+heartbeat" 0 env HB_STALE=0 "$here/start-run.sh" "$R3" "$T/driver.sh" 5
grepq "$R3/driver.pid" . || { echo "FAIL  no driver.pid"; fail=$((fail+1)); }
run "start-run refuses a second driver" 1 env HB_STALE=0 "$here/start-run.sh" "$R3" "$T/driver.sh" 5
run "watch-progress: progressing -> 0" 0 "$here/watch-progress.sh" "$R3"
sleep 3
run "watchdog: alive -> 0" 0 "$here/watchdog.sh" "$R3" 15
dp=$(python3 "$here/kill-loop.py" driver.sh --dry 2>/dev/null | awk '{print $2; exit}')
real_alive "$dp" && { pass=$((pass+1)); echo "ok    driver runs"; } \
  || { echo "FAIL  driver not running"; fail=$((fail+1)); }
kill -9 "$dp"   # simulate a crash; heartbeat (stale 0, interval 5) must revive
newdp=""
for _ in $(seq 20); do
  newdp=$(python3 "$here/kill-loop.py" driver.sh --dry 2>/dev/null | awk '{print $2; exit}')
  [ -n "$newdp" ] && [ "$newdp" != "$dp" ] && break
  sleep 1
done
real_alive "$newdp" && { pass=$((pass+1)); echo "ok    heartbeat revived the driver ($dp -> $newdp)"; } \
  || { echo "FAIL  no revival after kill"; fail=$((fail+1)); }

# --- wait-done.sh (chaining) -----------------------------------------------
source "$here/driver-lib.sh"; STATE_FILE=$R3/state.txt LOG_FILE=$R3/log.txt
state_set PHASE done
setsid "$here/wait-done.sh" "$R3/state.txt" --every 1 -- touch "$T/fired" &
for _ in $(seq 20); do [ -f "$T/fired" ] && break; sleep 1; done
[ -f "$T/fired" ] && { pass=$((pass+1)); echo "ok    wait-done fired the chain"; } \
  || { echo "FAIL  chain never fired"; fail=$((fail+1)); }
run "wait-done missing state file -> 3" 3 "$here/wait-done.sh" "$T/nope.txt" --every 1 -- true

run "stop-run kills driver+heartbeat" 0 "$here/stop-run.sh" "$R3"
sleep 1
for p in "$R3/driver.pid" "$R3/heartbeat.pid"; do
  pid=$(cat "$p" 2>/dev/null)
  real_alive "$pid" && { echo "FAIL  still alive: $p ($pid)"; fail=$((fail+1)); }
done
pid=$(ps -eo pid=,args= | awk '$2=="sh" && $3=="'"$here"'/heartbeat.sh"' | awk '{print $1; exit}')
real_alive "$pid" && { echo "FAIL  heartbeat survives stop-run ($pid)"; fail=$((fail+1)); } \
  || { pass=$((pass+1)); echo "ok    nothing left behind"; }

# --- plan-driver.sh (the universal work-plan loop) --------------------------
R4=$T/plan; mkdir -p "$R4/repo"
git -C "$R4/repo" init -q 2>/dev/null
git -C "$R4/repo" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base
echo "T: do things" >"$R4/plan.md"
run "plan-driver: clean rounds finish all tasks" 0 \
  env FAKE=plan SUB_TIMEOUT=60 "$here/plan-driver.sh" "$R4/repo" "$R4/plan.md" "$R4" 1-2
grepq "$R4/state.txt" "T2=done" || { echo "FAIL  T2 not done"; fail=$((fail+1)); }
grepq "$R4/state.txt" "PHASE=done" || { echo "FAIL  PHASE not done"; fail=$((fail+1)); }
grepq "$R4/done.md" "open tasks: 0" || { echo "FAIL  done.md wrong"; fail=$((fail+1)); }

R5=$T/plan5; mkdir -p "$R5"
run "plan-driver: blocked task goes open, run finishes" 0 \
  env FAKE=plan-block SUB_TIMEOUT=60 "$here/plan-driver.sh" "$R4/repo" "$R4/plan.md" "$R5" 1-1
grepq "$R5/state.txt" "T1=open" || { echo "FAIL  blocked T1 not open"; fail=$((fail+1)); }
grepq "$R5/log.txt" "plan-driver done" || { echo "FAIL  no end log"; fail=$((fail+1)); }

R6=$T/plan6; mkdir -p "$R6"
run "plan-driver: endless findings stop at 3 rounds" 0 \
  env FAKE=plan-findings SUB_TIMEOUT=60 "$here/plan-driver.sh" "$R4/repo" "$R4/plan.md" "$R6" 1-1
grepq "$R6/state.txt" "T1=open (3 rounds" || { echo "FAIL  T1 not open after 3 rounds"; fail=$((fail+1)); }

R7=$T/plan7; mkdir -p "$R7"
run "plan-driver: a worker without a commit leaves the task open" 0 \
  env FAKE=plan-empty SUB_TIMEOUT=60 "$here/plan-driver.sh" "$R4/repo" "$R4/plan.md" "$R7" 1-1
grepq "$R7/state.txt" "T1=open (nothing committed)" || { echo "FAIL  empty T1 not open"; fail=$((fail+1)); }

echo "---- pass=$pass fail=$fail"
[ "$fail" = 0 ]
