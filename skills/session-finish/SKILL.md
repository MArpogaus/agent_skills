---
name: session-finish
description: >
  The cleanup at the end of a working session: stop or report background
  jobs, scan each touched repo for leftovers, finish the review loop,
  settle git state, update the user's GTD agenda,
  record friction, confirmed overrides and repo facts, and give a
  short final report. Run it once per session, not after each task. Use when the
  user ends the session ("finish", "wrap up", "Feierabend", "session
  beenden", "done for today"). Use before the last message of an
  autonomous session.
license: MIT
compatibility: claude-code opencode
metadata: {stack: meta, requires: [dev-conventions, git-conventions, gtd]}
---

# Skill: Finish a Session

`<start>` is the oldest commit that this session made in a repo: the
first commit hash in this session's commit output for that repo.

## Hard rules

- Run the steps in order. Skip a step only when it has nothing to do.
- If a step finds a blocker, report it as `dev-conventions`, "2. Asking
  and acting", says. Do not work around it.
- Never delete the user's files. Stashes, pushes and agenda states
  follow the "Hard rules" of `dev-conventions`, `git-conventions` and
  `gtd`.
- Step 6 edits no skill. It writes `<friction log>` and
  `<overrides note>`; the weekly reflection round changes the skills
  (`knowledge-management`, section 2).

## 1. Background work

- List the jobs, monitors and subagents you started. Wait at most 10
  minutes in total for the jobs to end. List the jobs still running under
  "Running". Stop watchers that have no further use.
- A job can have to keep running (a training run, a deploy). Then write
  in the report what it is, how to check it, and where its output goes.

## 2. Leftovers

For each repo the session touched:

1. `git status --short`: untracked files, scratch scripts, debug
   output, temporary configs. Delete what the session made and no
   longer needs.
2. Read the session's diff: use `git diff <start>^..HEAD`, or
   `git diff $(git hash-object -t tree /dev/null)..HEAD` when `<start>`
   is the root commit. Look for dead code, debug prints, commented-out
   code, unused options and arguments, history in comments, and docs
   that still describe the old state.
3. Run `git worktree list`, `git stash list` and `git branch`. Remove
   the worktrees and branches that you made and that are merged. List
   your stashes and unmerged branches under "Open".
4. Scratch files outside the repos: leave them where they are.

## 3. Review

If anything was committed since the last clean review loop, run the
loop of `dev-conventions`, "4. Review loop". It also says what to do
when reviews are off.

## 4. Git state

- Commit everything that belongs in history, as `git-conventions`
  requires. Report unpushed commits with the command in
  `dev-conventions`, "Hard rules".
- Bring `HANDOFF.md` up to date: decided list, open points, last
  result (`dev-conventions`, section 5). Delete it when nothing is open.

## 5. Agenda

Follow the `gtd` skill, "Hard rules".

- Find the agenda project of each repo: its name, or the repo link
  under `Information`.
- List each agenda task that this session finished under "to close"
  in the report. The agenda session closes it.
- Add open blockers and follow-ups that are not in the agenda yet as
  inbox items (`gtd`, "Capture from another repo").

## 6. Lessons

Read back the user's messages of this session and look for
corrections, repeated instructions, frustration and lost time. Each
lesson goes to one place:

- Friction (what went wrong or cost time, and its suspected cause):
  one line in `<friction log>`, in its format. A rule that a skill has
  but you broke is friction too.
- A rule change that the user confirmed in this session: one line in
  `<overrides note>`, in its format, naming the skill section it
  patches. When another override patches the same section, merge both
  rules into that line, or ask which holds when they contradict.
- A repo trap or fact, and unfinished work: the place that
  `knowledge-management`, section 1, names.

## 7. Report

Use these four headings and omit the empty ones. Give one line per
item:

- **Done**: what changed, with commits or files.
- **Running**: jobs from step 1.
- **Open**: blockers, issues, unpushed work, stashes, unmerged
  branches, "to close" tasks.
- **Lessons**: what step 6 wrote, one line each.

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: the review loop and the blocker rule.
- **git-conventions**: commits and pushes.
- **gtd**: safe agenda edits and capture.
