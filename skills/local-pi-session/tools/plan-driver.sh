#!/usr/bin/env bash
# plan-driver.sh <repo> <plan-file> <run-dir> <tasks like 1-12>
# The universal work-plan loop: one implement step plus one audited review
# step per round, at most 3 rounds per task, questions.md as the escape.
# Composes driver-lib.sh and subagent.sh; state, logs and reports live in
# the run-dir; start it with start-run.sh so a heartbeat keeps it alive.
#
# Env: MODEL (passed to every step), RULES_FILE (text added to every
#      prompt: the repo's hard rules), IGNORE (dirs reviewers ignore).
# State keys: T<n> = todo | doing | done <sha> | open (<reason>)
#             PHASE = run | done
set -u
repo=$(cd "${1:?usage: plan-driver.sh <repo> <plan> <run-dir> <tasks>}" && pwd)
plan=${2:?plan file}; run=$(cd "${3:?run dir}" && pwd)
tasks=${4:?tasks like 1-12}
here=$(cd "$(dirname "$0")" && pwd)
source "$here/driver-lib.sh"
STATE_FILE=$run/state.txt LOG_FILE=$run/log.txt RUN_DIR=$run
export MODEL IGNORE
export STATUS_LINE='WP-STATUS: (done|blocked)'
lo=${tasks%-*}; hi=${tasks#*-}

impl_prompt() { # $1=n -> prompt file path
  local f=$run/prompt-T$1-impl.txt
  {
    echo "Repo $repo. Read $plan fully and follow its Rules section always."
    [ -n "${RULES_FILE:-}" ] && cat "$RULES_FILE"
    echo "Do task T$1 of $plan completely: code, a test that fails without"
    echo "the change, the docs the task asks for, then one conventional commit."
    echo "If the task needs more than about 300 changed lines, or the right"
    echo "behaviour is unclear: write your question into $run/questions.md"
    echo "under a line 'T$1:', change nothing, commit nothing, and end with"
    echo "WP-STATUS: blocked instead."
    echo "End your final message with exactly the line: WP-STATUS: done"
  } >"$f"
  echo "$f"
}
fix_prompt() { # $1=n $2=prev report -> prompt file path
  local f=$run/prompt-T$1-fix.txt
  {
    echo "Repo $repo. Read $plan fully and follow its Rules section always."
    [ -n "${RULES_FILE:-}" ] && cat "$RULES_FILE"
    echo "A read-only review of your work on task T$1 reported the open"
    echo "blocks in $2. Fix every open block with new commit(s) and keep"
    echo "the test and docs rules of the task, or argue in your final"
    echo "message why a block is wrong."
    echo "End your final message with exactly the line: WP-STATUS: done"
  } >"$f"
  echo "$f"
}
review_prompt() { # $1=n $2=base $3=round $4=report -> prompt file path
  local f=$run/prompt-T$1-rev$3.txt
  {
    echo "In $repo: review the diff $2..HEAD. One task: find defects against"
    echo "task T$1 in $plan and the Rules section there: correctness, missing"
    echo "test, missing docs, style."
    echo "Ignore these directories: ${IGNORE:-target/}. They are not product code."
    echo "Previous round's report: ${5:-round 1}. Items already marked"
    echo "\"status: fixed in <sha>\" there stay fixed: verify at most, never"
    echo "re-report them as new."
    echo "Write the FULL report to $4 - the only file you may write."
    echo "Do not edit sources, do not commit, run nothing destructive."
    echo "For each defect one block: '## <title>', steps or evidence with"
    echo "file:line, then the line 'status: open'."
    echo "End the report with exactly one machine line, the last line: open: <n>"
  } >"$f"
  echo "$f"
}

state_init PHASE=run
for i in $(seq "$lo" "$hi"); do state_get "T$i" | grep -q . || state_set "T$i" todo; done
say "plan-driver started (pid $$, tasks $lo-$hi)"

for n in $(seq "$lo" "$hi"); do
  st=$(state_get "T$n")
  case "$st" in done*|open*) continue;; esac
  state_set "T$n" doing
  base=$(git -C "$repo" rev-parse HEAD)
  round=1; voids=0; empty=0
  while [ "$round" -le 3 ]; do
    voids=$((voids+1)); [ "$voids" -gt 8 ] && { state_set "T$n" "open (8 void rounds)"; break; }
    [ "$round" = 1 ] && pf=$(impl_prompt "$n") || pf=$(fix_prompt "$n" "$run/review-T$n-r$((round-1)).md")
    say "T$n round $round: implement starting at ${base:0:7}"
    "$here/subagent.sh" "T${n}i$round" "$pf" "$run"
    rc=$?
    [ "$rc" = 2 ] && { say "model unreachable, driver exits for the heartbeat"; exit 0; }
    if grep -q "^T$n:" "$run/questions.md" 2>/dev/null || grep -q "WP-STATUS: blocked" "$run/T${n}i$round.md"; then
      state_set "T$n" "open (ask the user, see questions.md)"; break
    fi
    if [ "$rc" = 1 ]; then say "T$n round $round: worker ended without the status line"; round=$((round+1)); continue; fi
    # an implement step without a commit leaves an empty diff, which a
    # review would pass as CLEAN: retry once, then the task goes open
    if [ "$round" = 1 ] && [ "$(git -C "$repo" rev-parse HEAD)" = "$base" ]; then
      [ "$empty" = 1 ] && { state_set "T$n" "open (nothing committed)"; say "T$n: nothing committed twice"; break; }
      empty=1; say "T$n round 1: worker committed nothing, one retry"; continue
    fi
    rep=$run/review-T$n-r$round.md
    say "T$n round $round: review of ${base:0:7}..HEAD"
    prev=round\ 1; [ "$round" -gt 1 ] && prev=$run/review-T$n-r$((round-1)).md
    "$here/subagent.sh" "T${n}r$round" "$(review_prompt "$n" "$base" "$round" "$rep" "$prev")" "$run" "$rep"
    rc=$?
    case "$rc" in
      0) state_set "T$n" "done $(git -C "$repo" rev-parse --short HEAD)"
         say "T$n -> done at round $round"; break;;
      4) say "T$n round $round: findings, fixing"; round=$((round+1));;
      3) say "T$n round $round: review void (audit), retry costs a void";;
      2) say "model unreachable, driver exits for the heartbeat"; exit 0;;
      *) say "T$n round $round: unexpected review rc=$rc"; round=$((round+1));;
    esac
  done
  [ "${round:--1}" -gt 3 ] && state_set "T$n" "open (3 rounds, findings open)"
done

open_left=0
for i in $(seq "$lo" "$hi"); do
  s=$(state_get "T$i"); case "$s" in done*) ;; *) open_left=$((open_left+1));; esac
done
{ echo "# $plan - result"; echo; echo "open tasks: $open_left"; echo
  for i in $(seq "$lo" "$hi"); do echo "T$i: $(state_get "T$i")"; done
} >"$run/done.md"
state_set PHASE done
say "plan-driver done ($open_left tasks not done, done.md written)"
