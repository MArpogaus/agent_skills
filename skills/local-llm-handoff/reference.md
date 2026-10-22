# Reference: local LLM hand-off

## Incidents behind the rules (one night, 16 units, driver + sub-agents)

| Symptom | Cause | Rule |
|---|---|---|
| The first launch aborted: the gate's dvc run lost its working directory | the Claude session still built the baseline in the same fixed scratch worktree when the user started pi | READY file; own scratch paths per run |
| Every review was "void" twice, about 8 minutes lost per unit | the driver grepped `diffs: [1-9]`, the audit tool printed `git diff calls: N`; and the driver's mutation whitelist matched a different indent than the audit printed | dry-run driver and audit together with a stub |
| A finished unit was marked blocked | the reviewer's single `git` call failed for a few seconds, it wrote no report, the driver counted a missing report as findings | a missing report is void: retry, never "findings" |
| Units 5 onward failed the result gate | unit 4 was allowed to rename an output; every later unit compared against the first baseline, where the rename was not allowed | gate against the last accepted state |
| A rename slipped through the gate unchecked | the diff tool skipped files it could not pair and still printed "match" | a missing output outside ALLOW fails |
| Five units blocked or skipped in 8 minutes | the model server was down 12 minutes; each pi call exited 1 in 15 s and counted as a failed attempt; half-written edits stayed in the tree and failed the next units' tests | outage = back off and retry; reset the tree before each attempt |
| Driver, heartbeat and model all died at 16:20, nothing ran until 05:40 | the sandbox was suspended; a heartbeat in the same sandbox dies with it | resume must be idempotent; tell the user that a suspend needs a relaunch |
| A relaunch would have marked a done unit as blocked | the driver saw HEAD equal to the start commit and read it as "the fix did nothing" | status per unit written only after acceptance; restart re-reads it |
| A review was voided for writing scratch files | the audit exempted `/tmp` only for shell redirects, not for the write tool | test the audit with an allowed write |
| ntfy posts failed silently | the model's sandbox was offline | ask about the network; local status file first |
| The Claude session reported the driver dead while it ran | different sandboxes, different process tables | liveness by file times |
| The launcher kept running as a monitor and rewrote state and tools | the user asked it to stay; the plan only knew "launch and end" | define the monitor role and its whitelist |

The same model carried out single briefs ("Read BRIEF.md and carry it
out", findings into one file) for hours without these problems: fewer
moving parts, no inter-script formats.

## Stub `pi` for the dry run

Put it first on `PATH` in the dry run only. `STUB_MODE` picks the
branch; the driver must handle each one.

```bash
#!/usr/bin/env bash
# pi stub: pretend to be the model for driver tests
mode=${STUB_MODE:-done}
case "$mode" in
  outage) echo "Connection error."; exit 1 ;;
  noreport) echo "WP-STATUS: done"; exit 0 ;;          # reviewer writes nothing
  findings) [ -n "$REPORT" ] && printf '## x\nstatus: open\n' > "$REPORT"; echo "WP-STATUS: done" ;;
  clean) [ -n "$REPORT" ] && echo CLEAN > "$REPORT"; echo "WP-STATUS: done" ;;
  dirty) echo "half" >> "$WT/README.md"; exit 1 ;;    # leaves an uncommitted edit
  done) git -C "$WT" commit --allow-empty -qm "test: stub commit"; echo "WP-STATUS: done" ;;
esac
```

The audit needs a session file: let the stub copy a recorded good
session JSONL into the session directory, and a second one that
contains a mutation.

## Retry instead of fail

```bash
pi_call() {  # pi_call <name> <prompt-file>: retry while the model is unreachable
  for wait in 60 120 300 600 900; do
    timeout 3600 pi --model "$MODEL" --session-dir "$RUNS/sessions/$1" \
      -p "$(cat "$2")" > "$RUNS/$1.md" 2>&1 && return 0
    grep -q -i -e "connection error" -e "ECONNREFUSED" -e "502" "$RUNS/$1.md" || return 1
    echo "$(date -Is) | $1: model unreachable, retry in $wait s" >> "$RUNS/log.txt"
    sleep "$wait"
  done
  return 2   # still unreachable: stop the run, do not block the unit
}
```

Before each attempt: `git -C "$WT" reset --hard "$start" && git -C "$WT" clean -fd`
(only inside the night work tree).

## Gate against the accepted state

Keep `runs/accepted/` as the reference. After a unit passes, copy its
gate output there. The next unit's ALLOW is relative to it, so a
rename that unit 4 was allowed to make is the expected state for
unit 5.

## Resume loop for a single brief

```bash
until [ -f "$RUNS/done.md" ]; do
  pi --model "$MODEL" --session-id night -p "Continue the brief; read $RUNS/status.txt first."
  sleep 60
done
```
