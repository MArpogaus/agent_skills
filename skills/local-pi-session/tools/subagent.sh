#!/usr/bin/env bash
# subagent.sh <name> <prompt-file> <run-dir> [report-file]: one pi sub-agent step.
#
# Runs `pi -p` with its own session directory (<run-dir>/sessions/<name>) and
# its output in <run-dir>/<name>.md, touches <run-dir>/alive every minute while
# it runs, and retries with back-off while the model is unreachable.
# Without a report file it is a worker step; with one it is a review step,
# and the session is audited (audit.py, the report itself is allowed).
#
# Env: MODEL (pi --model, default: pi's default), SUB_TIMEOUT (s, 3600),
#      RETRY_WAITS ("60 120 300 600 900"), STATUS_LINE (regex, "WP-STATUS: done").
# Exit: 0 worker done (status line found) / review CLEAN and audited
#       1 worker finished without the done status line
#       2 model unreachable after every retry: stop the run, do not block the unit
#       3 review void: no report, or the audit found mutations or no evidence
#       4 review has findings (`status: open` lines in the report)
name=${1:?usage}; prompt=${2:?usage}; run=${3:?usage}; report=${4:-}
st=${STATUS_LINE:-WP-STATUS: done}
# fail fast: a prompt without the line the exit path greps for means every
# worker step ends 1 and each unit is falsely logged as failed
[ -f "$prompt" ] || { echo "no prompt file: $prompt" >&2; exit 1; }
[ -z "$report" ] && ! grep -qE "$st" "$prompt" && \
  { echo "prompt $prompt lacks the status line: $st" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
out="$run/$name.md"; sessions="$run/sessions/$name"; log="$run/log.txt"
mkdir -p "$sessions"
say() { echo "$(date -Is) | $name: $*" >> "$log"; }
model=(); [ -n "${MODEL:-}" ] && model=(--model "$MODEL")
[ -n "$report" ] && rm -f "$report"
for wait in ${RETRY_WAITS:-60 120 300 600 900} give-up; do
  timeout "${SUB_TIMEOUT:-3600}" ${PI_CMD:-pi} "${model[@]}" --session-dir "$sessions" -p "$(cat "$prompt")" > "$out" 2>&1 &
  pid=$!
  while kill -0 "$pid" 2>/dev/null; do touch "$run/alive"; sleep 60 & wait $!; done
  wait "$pid"; rc=$?; touch "$run/alive"
  say "pi exit $rc"
  if [ $rc -ne 0 ] && grep -q -i -e "connection error" -e "econnrefused" -e "fetch failed" -e " 50[234]" "$out"; then
    [ "$wait" = give-up ] && { say "model unreachable, giving up"; exit 2; }
    say "model unreachable, retry in $wait s"; sleep "$wait"; continue
  fi
  break
done
if [ -z "$report" ]; then
  grep -q -E "$st" "$out" && exit 0
  say "no done status line"; exit 1
fi
session=$(ls -t "$sessions"/*.jsonl 2>/dev/null | head -1)
[ -f "$report" ] || { say "review void: no report"; exit 3; }
python3 "$here/audit.py" "$session" --allow "$report" > "$run/$name.audit" 2>&1 \
  || { say "review void: audit exit $?"; exit 3; }
grep -qx CLEAN "$report" && exit 0
n=$(grep -c '^status: open' "$report"; true)
say "review: $n open"; exit 4
