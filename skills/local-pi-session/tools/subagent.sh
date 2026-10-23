#!/usr/bin/env bash
# subagent.sh <name> <prompt-file> <run-dir> [report-file]: one pi sub-agent step.
#
# Runs `pi -p` with its own session directory (<run-dir>/sessions/<name>) and
# its output in <run-dir>/<name>.md, touches <run-dir>/alive every minute while
# it runs, and retries with back-off while the model is unreachable.
# Without a report file it is a worker step; with one it is a review step,
# and the session is audited (audit.py, the report itself is allowed).
#
# The transcript is the audit trail and the resume point: every run logs
# its session path; RESUME=<session.jsonl> continues a dead or truncated
# step with its context intact (see also: pi --session <path> to inspect).
#
# Env: MODEL (pi --model, default: pi's default), SUB_TIMEOUT (s, 3600),
#      RETRY_WAITS ("60 120 300 600 900"), STATUS_LINE (regex, "WP-STATUS: done"),
#      RESUME (session path to continue instead of starting fresh).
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
mkdir -p "$sessions" "$run/exits"; rm -f "$run/exits/$name"
# a detached caller (setsid nohup subagent.sh ...) cannot read the exit
# status: publish it, atomically; poll exits/<name> plus alive age
trap 'rc=$?; echo "$rc" > "$run/exits/$name.tmp" && mv "$run/exits/$name.tmp" "$run/exits/$name"' EXIT
say() { echo "$(date -Is) | $name: $*" >> "$log"; }
model=(); [ -n "${MODEL:-}" ] && model=(--model "$MODEL")
resume=(); [ -n "${RESUME:-}" ] && resume=(--session "$RESUME")
[ -n "$report" ] && rm -f "$report"
for wait in ${RETRY_WAITS:-60 120 300 600 900} give-up; do
  timeout "${SUB_TIMEOUT:-3600}" ${PI_CMD:-pi} "${model[@]}" "${resume[@]}" --session-dir "$sessions" -p "$(cat "$prompt")" > "$out" 2>&1 &
  pid=$!
  touch "$run/alive"
  # poll in short chunks: `sleep 60 & wait $!` blocks the full minute even
  # after the agent is done, which wastes a minute per step
  while kill -0 "$pid" 2>/dev/null; do sleep 5; touch "$run/alive"; done
  wait "$pid"; rc=$?; touch "$run/alive"
  say "pi exit $rc"
  if [ $rc -ne 0 ] && grep -q -i -e "connection error" -e "econnrefused" -e "fetch failed" -e " 50[234]" "$out"; then
    [ "$wait" = give-up ] && { say "model unreachable, giving up"; exit 2; }
    say "model unreachable, retry in $wait s"; sleep "$wait"; continue
  fi
  break
done
session=$(ls -t "$sessions"/*.jsonl 2>/dev/null | head -1)
say "session: ${session:-none}"
if [ -z "$report" ]; then
  grep -q -E "$st" "$out" && exit 0
  say "no done status line; resume: RESUME=$session $0 $name $prompt $run"
  exit 1
fi
[ -f "$report" ] || { say "review void: no report"; exit 3; }
python3 "$here/audit.py" "$session" --allow "$report" > "$run/$name.audit" 2>&1 \
  || { say "review void: audit exit $?"; exit 3; }
# one machine verdict line, not the word CLEAN (which appears in prose):
# the report ends with `open: <n>`, written by the reviewer per template
n=$(sed -n 's/^open:[[:space:]]*\([0-9][0-9]*\).*/\1/p' "$report" | tail -1)
[ -n "$n" ] || { say "review void: report lacks the 'open: <n>' line"; exit 3; }
say "review: $n open"
[ "$n" = 0 ] && exit 0
exit 4
