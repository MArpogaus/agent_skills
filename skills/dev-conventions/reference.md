# dev-conventions: reference

## Watchdog

The autonomous watchdog (`SKILL.md`, section 5) is a wake-up that
resumes the work. Claude Code: `ScheduleWakeup`, a cron or `/loop`.
Outside `/loop`: a background job or `Monitor` that waits for the
condition.

## Briefs

Every brief, also a coder's or a fixer's, carries:

- `PRINCIPLES.md` and the hard rules of this skill and of each stack
  skill in play. Among them: the shared environment, kill only your
  own PIDs, no stash, no AI attribution.
- Every scope item by its ID from the decided list, never "see the
  list".
- The model and effort the user chose for the session.
- "Write no content without a source: no invented template, value or
  name."

## Cloud workers

A cloud worker takes only a self-contained task that needs no local
data, secrets, host access, local environment, agenda or notes.

- Before the start, confirm model and environment with the user, and
  check that the GitHub app can write to the repo.
- The setup clones `MArpogaus/agent_skills` to `~/.agents` (branch
  `dev` until the skills are on `main`). It sets the user's git
  identity and installs the repo's pre-commit hooks.
- The brief follows "Briefs" and adds the goal, base commit, done
  criterion and the overrides that apply. It tells the worker to read
  `PRINCIPLES.md` and the skills the task needs.
- The brief also says: "Smoke run only, unless the user asked for a
  full repro. At most three review rounds, then hand back."
- Brief text and commit bodies pass Vale (`git-conventions`,
  `reference.md`, "Pitfalls").
- The worker pushes `cloud/<topic>` and opens a draft PR against `dev`
  with the sections "Friction" and "Blocker". It never writes to `dev`,
  `main`, the agenda or memory.
- At the start the agenda inbox gets `* TODO <project>: Cloud-PR prüfen
  :followup:`. The local session checks the PR body for AI attribution,
  moves friction and blockers to `<friction log>` and the inbox, and
  runs the review loop before the merge.

## Reviewer brief

For the Simplicity view, add: "A report without a concrete deletion
says for each addition why no simpler form works."

```
You are a read-only, sceptical reviewer. Repo: <path>. Range:
<old>..<new> (read the diff and the files it touches). Base commit:
<hash>; check it first. Model and effort: <model>, <effort>. View:
<view and its "looks for" text>.
Rules: do not read agent memory or handoff files unless your view says
so; question every decision in the range that the decided list does
not hold. Read AGENTS.md and CLAUDE.md
from disk, not from the session start. Change no file; run no git
command that changes state; contact no host; run no deploy. Report each
finding with file:line, severity (breaks / endangers / simplifies / nit)
and how to reproduce or what to delete. Do not report rare cases
that the code does not cover: the lead asks the user on those. If you
find nothing that matters, answer "clean".
```

- The brief contains no findings of yours, no session history and no
  memory of yours.
- It follows "Briefs". For the Coverage view it also carries `<overrides note>` and, quoted, the user's
  messages that the range implements.
- From round 2 on, it carries the decided-list file (`SKILL.md`,
  section 4.2, step 3).
- Write each file that the brief names before you spawn the agent.
- Quote heredocs (`<<'EOF'`) that write a brief: backticks run as
  commands otherwise.
- A fixer brief states every agreed decision it touches and asks: "What
  does this change make silent or possible?" (a `catch=` fix made a
  failed grid exit 0).

## Subagent pitfalls

- **Stale rules:** check a "stale" finding with `grep` before you act
  on it; a subagent may have read an older AGENTS.md.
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
- Run test and mutation scripts with `python3 -B`: a stale `.pyc` with
  the same size and second as the mutated source hides the mutation.
- New code gets a resume test and a failure test before the review.
- A cleanup proves its effect on the guards (a set-up checkout still
  reads clean), else a guard can start to block every run.

## Destructive steps

Before a destructive step on backups, run a dry run: 0 changes, and the
file and byte counts agree on both sides.

## findings.md

When the user asks for a written review inside the repo, write
`findings.md` in the repo root. It is the working file of the review,
not the report for the user, and not a plan that waits for approval:

- Never commit it: list it in `.git/info/exclude` (or in the repo's
  `.gitignore` if that file already ignores it).
- Use numbered sections, `file:line` on every finding, ranked by cost
  to the reader.
- Give the reproduction output for each correctness finding.
- End with a "checked and rejected" section.

Commits that fix a finding can cite it ("findings.md, section A"). When
the user says "read the findings and ask me", go through them one at a
time with the question tool.
