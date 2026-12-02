---
name: local-llm-handoff
description: >
  Hand a planned batch of work from a Claude session to a local LLM
  (pi) that runs it unattended, usually overnight: choose the simplest
  structure, build and dry-run the hand-off kit, define the launcher,
  driver and monitor roles, size it for a shared machine, and harvest
  the result. Use when the user asks to hand work to pi, a local model
  or "the local LLM", to prepare a night run or a work plan for pi, or
  when a pi night run got confused and needs a post-mortem.
license: MIT
compatibility: claude-code
metadata: {stack: meta, requires: [local-pi-session, dev-conventions]}
---

# Skill: Local LLM Hand-off

The Claude session plans; the local model executes while nobody
watches. Every gap in the plan becomes a guess at 3 a.m., and every
untested script becomes a false "blocked". The hand-off is done when
the user can start it with one command and the kit has already run
end to end without the model. The mechanics of drivers, heartbeats
and audits are in `local-pi-session`. Read [reference.md](reference.md)
for the incident list behind each rule and the stub-model and retry
snippets.

## Hard rules

- Pick the simplest structure that fits (section 1). A single brief
  that the model carries out itself breaks less than a driver with
  sub-agents. Add a driver only for independent review or gates.
- Dry-run the whole kit with a stub `pi` before the hand-off: every
  branch of the driver (done, gate fail, review findings, missing
  report, model error, restart in the middle of a unit) once. Scripts
  that talk to each other (driver and audit) never met before the night
  otherwise.
- Write a `READY` file as the last step of the preparation. The
  launcher refuses to start without it. Tell the user to wait for it,
  and do not touch the kit after it exists.
- Give every run its own scratch paths (`mktemp -d` under the kit).
  A fixed scratch directory shared by your test run and the model's run
  corrupts both.
- Treat an unreachable model as "retry later", never as a failed unit:
  back off and repeat the same step. Reset the work tree to the unit's
  start commit before each attempt and each new unit.
- Gate against the last accepted state, not only the first baseline.
  An output that a unit was allowed to rename or change becomes the new
  reference; a missing output outside the allowed set fails the gate.
- Ask before the hand-off: does the model share this machine (then cap
  every parallel job), and is the network reachable from the model's
  sandbox (ntfy, GitHub)? Keep a local status file as the primary
  channel either way.
- Call pi with stdin closed or carrying the prompt, a `maxTokens` that
  fits the answer, and a check of the stop reason (reference.md,
  "Calling pi from scripts"). Otherwise a run hangs before its first
  request, or a cut-off answer passes as done.
- A headless Claude session that steers pi never runs pi itself. The
  outer worker runs pi and resumes the Claude session when pi ends
  (reference.md, "Headless Claude and pi").
- Check liveness by file times, never by process tables. The Claude
  session and the model run in different sandboxes and see different
  PIDs.

## 1. Choose the structure

| Structure | When | Cost |
|---|---|---|
| Brief: "Read `BRIEF.md` and carry it out" | one coherent task, findings into one file, no rollback needed | lowest; the model checks itself |
| Brief + resume loop | the same, but the run must survive a crash or suspend | a 5-line wrapper that resumes the session until a done file exists |
| Driver + sub-agents | many units that need independent review, numeric gates or rollback | a driver, gates, audit, stub test; most failure modes |

Start from the top row. Move down only for a concrete need.

## 2. Build the kit

One directory outside every repo, for example `~/.cache/<project>-night/`:

- `PLAN.md`: goal, rules, units in dependency order, gates, done
  criteria, morning hand-off. Each unit names its files, the expected
  result change (`ALLOW`) and its dependencies.
- `WORKPLAN.md` (or `BRIEF.md`): the one prompt the user starts. It
  says which role the model has (section 4) and what it must not do.
- One prompt file per unit, plus the shared rules prepended by the
  driver. Write the rules once.
- Gate scripts, the driver, heartbeat, `start.sh`, `env.sh` with every
  path and variable.
- A work tree on its own branch from a named commit. The user's
  checkout and private files stay untouched.

For one prompt over many records of a document (paragraphs, rows),
use the batch pattern in reference.md, "Batches over a document".

Rules for the unit prompts: one task each, named exclusions, the exact
verification command, the commit conventions, the resource limits
(no full pipeline, at most `-n 4` test workers), and an exact final
status line the driver greps.

## 3. Test the kit

1. Run each gate once on the start commit and time it. Gate time ×
   units × attempts must fit the night with the model's own time.
   Shrink the gate (a subset of models, fewer seeds, fewer epochs)
   until it does.
2. Build the baseline the gates compare against, then check the diff
   tool on baseline against itself (it must report a match) and on a
   deliberately changed copy (it must fail).
3. Run the driver with a stub `pi` on `PATH` (reference.md), or a fake
   script for each model it calls, through every branch listed in the
   hard rules and every fault scenario. Read the log and state files
   after each.
4. Start the real model once with a trivial prompt from the user's
   side: the model name, the provider and the sandbox's view of the
   kit directory must all work. Smoke runs use the cheapest model; the
   user picks the production model.
5. Write `READY` with the start commit and the tested gate time.

## 4. Roles

Name every role in the hand-off; the user will ask the launcher to
stay and watch, so plan for it.

- **Launcher**: checks `READY`, the work tree and the model, starts the
  driver detached, confirms the first unit started, ends.
- **Driver**: the only writer of the state file. Runs from a copy of
  `driver.sh` in the run directory, so edits to the kit never hit a
  running bash script.
- **Monitor** (optional, the launcher session kept alive): polls the
  log, appends to `observations.md`, and may only do the actions on a
  whitelist in `PLAN.md`: restart a dead driver, fix a gate or audit
  tool between units with a recorded replay test, reset a unit that an
  outage or suspend broke. Every intervention is one dated line in the
  log.

## 5. Hand over

Give the user exactly one start command, the files to watch (state,
log, status, observations, the final report) and the stop command.
Say what happens on a crash and how to resume. Post nothing outside
the user's channel.

## 6. Harvest

In the morning, before reading the commits:

1. Read the driver log and `observations.md` end to end. Sort every
   blocked or skipped unit into real failure, tool defect or transient
   outage.
2. Recover the units that a tool defect or an outage blocked (their
   work is on the failed tags), then review the whole range yourself
   once; the model's reviews are a first filter, not the last word.
3. Turn each kit defect into a fix in the kit template or a rule here.

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **local-pi-session**: the driver loop, heartbeat, sub-agent calls,
  transcript audit and shell traps.
- **dev-conventions**: asking and acting, autonomous sessions, the
  review loop and the sandbox rules.
