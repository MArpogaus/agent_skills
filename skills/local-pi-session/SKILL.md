---
name: local-pi-session
description: >
   Autonomous agent rounds in the sandbox: the running agent
   orchestrates review/fix sub-agents with blocking calls and judges
   reports by counting open findings; a detached driver + heartbeat
   exists only for overnight runs that must outlive the agent session.
   Use before any autonomous loop of agent work, and when a loop
   misbehaves.
license: MIT
compatibility: pi
metadata: {stack: meta, requires: [dev-conventions, sandbox-env]}
---

# Skill: Local Agent Rounds

The loop is the agent, not a script. Scripts only when rounds must
continue after this session dies.

## The loop

Run dir outside the repo: `rounds/`, `sessions/`, `log.txt`
(one `date -Is | what happened` per step), `state.md`.

1. One round = one `tools/subagent.sh <name> <prompt-file> <run-dir>
   <run-dir>/rounds/rN.md` step. Short units (< ~10 min): call it
   blocking with a `timeout`. Long units: launch detached
   (`setsid nohup tools/subagent.sh ... &`) and poll `exits/<name>`
   (the exit code file) plus the `alive` age — a blocking call cannot
   be steered and an abort orphans the pi. Before relaunching an
   aborted round, kill the old wrapper's children (`pgrep -P`), and
   write any kill pattern bracketed (`sessions/review[8]`) or it
   matches your own command line.
   When the sandbox ends detached runs early, see reference.md, "Trap
   list".
2. Judge by one machine line: the review report's LAST line is
   `open: <n>` (template `tools/prompts/reviewer.md`); `subagent.sh`
   reads it and exits 0 only for `open: 0` on an audited transcript.
   Never grep for the word CLEAN, it appears in prose. Pass the
   previous round's report into the prompt so `fixed in <sha>` items
   do not resurface as new findings. Finding statuses are exactly:
   `status: open`, `fixed in <sha>`, `harness: <file>`,
   `deferred: <plan>` — count with `grep -c '^status: open$'`, so a
   judged finding never re-enters the loop.
3. Open > 0 → run the fixer (template `tools/prompts/fixer.md`) the
   same way, verify with `git log`, next round. Two consecutive
   zero-open rounds → done.
   Exit 2 (model down) or 3 (void review) is a VOID round: not a
   failure toward the three-strike stop, does not touch the clean
   streak, must never settle work. The log carries the session path:
   `RESUME=<jsonl> tools/subagent.sh ...` continues a dead step with
   its context; `pi --session <jsonl>` inspects it.
4. Two state files, two roles: `state.txt` is the machine gate
   (`PHASE=done`, one `KEY=value` per line, what `wait-done.sh` and
   the heartbeat read); `state.md` is the handoff to the next human
   or session (goal, round, clean count, next step, resume hint).
   A sandbox suspend kills the agent and everything it detached; a
   fresh session continues from `state.md`.
5. Chain follow-up work with `wait-done.sh`, do not stay alive to
   poll. Poll in chunks of at most ~15 minutes: the supervising
   agent's own shell tool kills longer calls (SIGTERM ~30 min).

`subagent.sh` calls `$PI_CMD` (default `pi`) with `-p`; any agent CLI
with print mode fits. No session transcript → no audit: keep such
rounds small.

## Detached rounds

Driver + heartbeat skeleton and glue rules:
[reference.md](reference.md). Start with `start-run.sh`, check with
`watch-progress.sh`, stop with `stop-run.sh`.

## Hard rules

- One loop instance: pidfile checked with `kill -0`. Never `pkill -f`
  (it matches the calling command line). Kill by pid and PID tree
  (`pgrep -P`).
- No verdict without transcript evidence; no `--no-session` runs.
  Review target is a fixed diff range, never "since the last round".
- Every unit gets a `timeout`; stop after the same failure three
  times and report instead of grinding.
- Export every variable a subprocess needs; an unset one in a redirect
  means `>> ""` and every step fails.
- `grep -c pat file || echo 0` prints `0\n0` on no match; use
  `grep -c pat file; true`.
- Reports live outside anything a build or cleanup may wipe.
- Never edit code a running job imports; code edits stop before the
  long run starts.

## Tools (`tools/`)

Env: `PI_CMD`, `MODEL`, `SUB_TIMEOUT`, `STATUS_LINE`, `HB_INTERVAL`.

- `subagent.sh <name> <prompt-file> <run-dir> [report]` — one agent
  step, own session (path logged every run), `alive` file, model
  back-off, audit for reviews, exit code published to
  `exits/<name>` for detached callers. Env `RESUME=<jsonl>` continues
  a dead step. Exit: 0 done / `open: 0`, 1 no status line (resume
  hint in the log), 2 model down, 3 review void, 4 findings. Refuses
  a prompt lacking `STATUS_LINE`.
- `prompts/fixer.md`, `prompts/reviewer.md` — the prompt templates;
  every clause is a guard rail, keep them.
- `smoke.sh` — runs all tools against a fake pi, no model needed.
  Run it after any change here.
- `start-run.sh` / `stop-run.sh <run-dir>` — detached driver +
  heartbeat with pidfiles and argv proof; stop kills the PID tree and
  hunts respawns.
- `watch-progress.sh <run-dir>` — state, alive age, log tail with
  repeats collapsed; exit 1 on STUCK.
- `wait-done.sh <state-file> [--every S] -- cmd...` — fire a follow-up
  on `PHASE=done`; missing state file exits 3.
- `driver-lib.sh` — `state_init/get/set` (one `KEY=value` per line),
  `say`, `keep_alive`.
- `plan-driver.sh <repo> <plan.md> <run-dir> <tasks 1-N>` — the whole
  work-plan loop for overnight runs: implement, audited review, fix,
  three rounds per task, `questions.md` as the escape hatch, an
  implement step without a commit retried once, then open, `done.md`
  plus `PHASE=done` at the end. Env: `MODEL`, `RULES_FILE` (the repo's
  hard rules, added to every prompt), `IGNORE` (dirs reviewers skip).
  Start it with `start-run.sh`. Never clone it into a repo again: a
  copy drifts, and its audit check goes vacuous unnoticed.
- `heartbeat.sh`, `watchdog.sh`, `audit.py <session.jsonl> [--allow
  <report>]`, `kill-loop.py` — internals; audit allows writes under
  `/tmp` and to the report only; kill-loop ignores zombies (a
  non-reaping PID 1 keeps their argv alive and would fake liveness).

## Sandbox

Toolchain and caches: `sandbox-env`. Binaries often need the env's bin
dir on PATH; nothing installs mid-run when offline. Zombies are
cosmetic (PID 1 may not reap). Gate heavy phases on `MemAvailable`;
watch disk.

## Required skills

- **dev-conventions**: asking and acting, commit rules, review loop.
- **sandbox-env**: where tools live and how to install them.
