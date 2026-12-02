# dev-conventions: reference

Read "Commit monitor" when you arm it. Read "Reviewer brief" and
"Subagent pitfalls" when you spawn an agent. Read "Tests and reviews"
when a fixer or an author writes tests. Read "Destructive steps" before
you delete or sync data. Read "findings.md" for a written review.

## Commit monitor

Start one watcher per `REVIEW_SKIP` value, each for all repos that use
that value. Run `STATE=<state dir> tools/review-watch.sh REPO...`
(relative to this skill's directory) with the monitor tool (Claude Code:
`Monitor`) or as a polled background job. It watches the current branch
(override: `BRANCH`).

- **Trigger:** 100 or more changed lines outside the skipped patterns,
  or 5 or more commits that touch files outside them (`REVIEW_LINES`,
  `REVIEW_COMMITS`). `REVIEW_SKIP` holds the skipped patterns, separated
  by spaces (default `*.md *.org`). Smaller changes accumulate.
- In a repo where `.org` files hold code, set `REVIEW_SKIP='*.md'`.
- The monitor keeps the last handed-out commit per repo in `$STATE`. At
  the first arm in a session, make a new `<state dir>`:
  `mkdir -p ~/.cache/review-watch && mktemp -d ~/.cache/review-watch/XXXXXX`.
  Give the same `<state dir>` in the `STATE=` prefix each time you
  re-arm a watcher in this session.
- Re-arm a watcher when it times out. When a repo joins later, re-arm
  the watcher for its `REVIEW_SKIP` value with all repos of that value.

## Watchdog

The autonomous watchdog (`SKILL.md`, section 5) is a wake-up that
resumes the work. Claude Code: `ScheduleWakeup`, a cron or `/loop`.
Outside `/loop`: a background job or `Monitor` that waits for the
condition.

## Reviewer brief

For the Simplicity view, add: "A report without a concrete deletion
says for each addition why no simpler form works."

```
You are a read-only, sceptical reviewer. Repo: <path>. Range:
<old>..<new> (read the diff and the files it touches). Base commit:
<hash>; check it first. Model and effort: <model>, <effort>. View:
<view and its "looks for" text>.
Rules: do not read agent memory or handoff files unless your view says
so; question every decision in the range. Read AGENTS.md and CLAUDE.md
from disk, not from the session start. Change no file; run no git
command that changes state; contact no host; run no deploy. Report each
finding with file:line, severity (breaks / endangers / simplifies / nit)
and how to reproduce or what to delete. Do not report rare cases
that the code does not cover: the agent asks the user on those. If you
find nothing that matters, answer "clean".
```

- The brief contains no findings of yours, no session history and no
  memory of yours.
- It carries this skill's hard rules, section 1 and the hard rules of
  each stack skill loaded for the range.
- From round 2 on, it carries the decided-list file (`SKILL.md`,
  section 4.2).
- Write each file that the brief names before you spawn the agent.
- Quote heredocs (`<<'EOF'`) that write a brief: backticks run as
  commands otherwise.
- A fixer brief states every agreed decision it touches and asks: "What
  does this change make silent or possible?" (a `catch=` fix made a
  failed grid exit 0).

## Subagent pitfalls

- **Stale rules:** a subagent sees AGENTS.md and CLAUDE.md as of the
  session start. Say "read it from disk, it changed this session" and
  check a "stale" finding with `grep` before you act on it.
- **Wrong base:** `isolation: worktree` can start on another branch's
  head. The brief names the base commit.
- **Sizing:** to estimate a run, time one unit, then stop. Never run
  the whole set to time it.
- **Parallel branches:** start them after a refactor merges, or name
  the APIs that move.
- **Monitors:** a subagent stops its monitors before it reports.
  Expired watchers wake the lead with empty notifications.
- **Model display:** the UI can show the parent's model for a subagent.
  Check the real one:
  `grep -o '"model":"[^"]*"' <task>.output | sort | uniq -c`.
- **`/resume`:** the picker does not list sessions that an ACP client
  started. Use `claude --resume <id>`.

## Tests and reviews

- An assert states the contract, not a value that agrees today.
- New code gets a resume test and a failure test before the review.
- A cleanup proves its effect on the guards (a set-up checkout still
  reads clean), else a guard can start to block every run.

## Destructive steps

Before a destructive step on backups, run a dry run: 0 changes, and the
file and byte counts agree on both sides.

## findings.md

When the user wants the review written down, write `findings.md` in
the repo root. It is a report file, not a plan that waits for approval:

- Never commit it: list it in `.git/info/exclude` (or in the repo's
  `.gitignore` if that file already ignores it).
- Use numbered sections, `file:line` on every finding, ranked by cost
  to the reader.
- Give the reproduction output for each correctness finding.
- End with a "checked and rejected" section.

Commits that fix a finding can cite it ("findings.md, section A"). When
the user says "read the findings and ask me", go through them one at a
time with the question tool.
