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

1. One round = one blocking call:
   `timeout 3600 tools/subagent.sh <name> <prompt-file> <run-dir> <run-dir>/rounds/rN.md`
2. Judge only by counting findings: `grep -c '^status: open' rN.md`.
   Never grep for the word CLEAN (it appears inside reports).
   A round counts only with its transcript audit (subagent.sh does it).
3. Open > 0 → run the fixer the same way, verify with `git log`,
   next round. Two consecutive zero-open rounds → done.
4. Keep `state.md` current (goal, round, clean count, next step,
   resume hint). It is the only state; a fresh session continues from
   it. A sandbox suspend kills the agent and everything it detached.
5. Chain follow-up work with `wait-done.sh`, do not stay alive to poll.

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
  step, own session, `alive` file, model back-off, audit for reviews.
  Exit: 0 done/CLEAN, 1 no status line, 2 model down, 3 review void,
  4 findings. Refuses a prompt lacking `STATUS_LINE`.
- `start-run.sh` / `stop-run.sh <run-dir>` — detached driver +
  heartbeat with pidfiles and argv proof; stop kills the PID tree and
  hunts respawns.
- `watch-progress.sh <run-dir>` — state, alive age, log tail with
  repeats collapsed; exit 1 on STUCK.
- `wait-done.sh <state-file> [--every S] -- cmd...` — fire a follow-up
  on `PHASE=done`; missing state file exits 3.
- `driver-lib.sh` — `state_init/get/set` (one `KEY=value` per line),
  `say`, `keep_alive`.
- `heartbeat.sh`, `watchdog.sh`, `audit.py <session.jsonl> [--allow
  <report>]`, `kill-loop.py` — internals; audit allows writes under
  `/tmp` and to the report only.

## Sandbox

Toolchain and caches: `sandbox-env`. Binaries often need the env's bin
dir on PATH; nothing installs mid-run when offline. Zombies are
cosmetic (PID 1 may not reap). Gate heavy phases on `MemAvailable`;
watch disk.

## Required skills

- **dev-conventions**: asking and acting, commit rules, review loop.
- **sandbox-env**: where tools live and how to install them.
