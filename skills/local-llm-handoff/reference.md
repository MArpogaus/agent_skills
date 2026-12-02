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
      -p "$(cat "$2")" </dev/null > "$RUNS/$1.md" 2>&1 && return 0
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
  pi --model "$MODEL" --session-id night -p "Continue the brief; read $RUNS/status.txt first." </dev/null
  sleep 60
done
```

## Calling pi from scripts

- **stdin.** With `-p`, pi reads a stdin that is not a terminal until
  EOF before it sends the first request. A script, a pipe or a
  `subprocess` call without input waits forever with no request in the
  model server's log. Close stdin (`</dev/null`) or send the whole
  prompt on stdin: `pi --no-tools --no-session --mode json -p <prompt.md`.
- **Output limit.** For a custom model without `maxTokens` in
  `models.json`, pi sends 16384 as `max_tokens` (and assumes a
  `contextWindow` of 128000). A thinking model spends part of it on
  thinking. Set both for the model; pi clamps `maxTokens` to the
  context left after the input:

  ```json
  {"id": "<model>", "contextWindow": 128000, "maxTokens": 65536}
  ```

- **Stop reason.** `--mode json` prints one event per line. The last
  `message_end` event with `role: assistant` holds the text blocks and
  `stopReason`. Anything other than `stop` (`length`, `error`) is a
  failed attempt: retry or shrink the batch, never keep the text.

## Batches over a document

One prompt applied to a long document (correct, review, code or
anonymize its paragraphs) in one wrapper script:

- Split the input into records (a paragraph `[n] ...`, a heading) and
  send N records per call, so one answer stays well under `maxTokens`.
- Keep each answer in `cache/<step>/<unit>/NN-<hash>.md`, the hash
  taken over the full prompt of the batch. A restart runs only missing
  batches, and a changed prompt, input or batch size never reuses a
  stale answer.
- Check each answer before you keep it: the same record ids (and
  speakers, time marks) as the batch, at least about 70 % of its text,
  stop reason `stop`. Keep a rejected answer beside it for a look and
  retry once.
- Keep only the parts that parse when you join the answers: models add
  notes before or after the records against the prompt.
- Write the joined output only when every batch passed, atomically,
  and only when its text changed, so file-time checks downstream stay
  quiet.

## Headless Claude and pi

- **Who runs pi.** A headless Claude (`-p`) has a Bash limit of 10
  minutes. Background jobs and wake-up tools hang in `-p` mode. The
  outer worker runs pi, then resumes the Claude session with "pi done,
  check and deliver". Disallow the wake-up, monitor and cron tools for
  such a run.
- **Environment variables.** They do not cross the sandbox wrapper: a
  Claude started on the host through the wrapper runs in a new
  container without the caller's variables. Pass settings in the
  message or in a file, or run the tool outside the wrapper.
- **Session brief.** A brief given with `--append-system-prompt` applies
  only at the session start. Store its hash. Start a new session when
  the hash changes.

## Confidential text

Split the work. The agent reads only structure (counts, headings,
check output) and the local model reads the content. Check scripts
replace reading (quote and line citations, word order). Text that the
user pastes into the chat leaves the machine: record it as an
exception in the AI declaration. Rule: `dev-conventions`, "6. Sandbox
and environment safety", "Confidential data".
