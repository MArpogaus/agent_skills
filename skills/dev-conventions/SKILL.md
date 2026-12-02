---
name: dev-conventions
description: >
  How the user and the agent work together on software projects, in any
  language: the simplest solution wins, when to ask and when to act,
  verification by running and by looking, the continuous review loop,
  autonomous sessions, sandbox safety, and code and documentation
  style. Use before the first edit, commit or review in any repository.
  Use when the user says "plan first", "ask me", "interview me", "review
  loop", "autonomous" or "where are we".
license: MIT
compatibility: claude-code opencode
metadata: {stack: meta, requires: [git-conventions]}
---

# Skill: Development Conventions

These skills are the user's instructions. Every other skill is a stack
skill. It adds the rules of its stack and wins where it differs from
this skill. Where two stack skills differ, the skill that names the
case more narrowly wins.

Order: the project's AGENTS.md, CLAUDE.md or CONTRIBUTING; then the
user-level instructions (Claude Code: `~/.claude/CLAUDE.md`; opencode:
`~/.config/opencode/AGENTS.md`); then the stack skills; then this
skill; then harness defaults (commit timing, branch, attribution,
report format). Agent memory ranks below the skills.

Read `reference.md` when you arm the monitor (4.1), spawn a subagent,
script a destructive step or write `findings.md`.

## Hard rules

- **Be lazy, think first. Justify every addition.** Write no code
  before you know the simplest solution. Before you add a file, option,
  script, dependency, stage or code path, name the simpler alternative:
  delete, reuse, a config or one line. Use it unless it fails. Delete
  what has no clear reason to exist.
- **Design and research before code** (section 1). A new project or
  pipeline starts with an agreed data flow, file layout and tooling. A
  reimplementation is a defect.
- **Discussion is not a go** (section 2). Build only after an explicit
  go for the whole plan.
- **Blockers stop that part of the work.** Interactive: ask. Autonomous:
  never ask and never wait (section 2).
- **Run it and look at it before you report.** Never report "fixed" on
  reasoning. Screenshot what draws (UI, plots, slides, GIFs) in each
  theme and mode.
- **Use the user's environment, never change it.** Run in the project
  environment without syncing it. Ask before any change to the
  environment, the lock file (`uv.lock`) or the packages; autonomous:
  a blocker. Report a package that the environment lacks. Commands:
  `python-dev`, "uv and the environment".
- **The user's uncommitted edits are sacred.** Before a branch switch
  or a reset, check for them and for unpushed commits:
  `git log --oneline @{u}.. 2>/dev/null || git log --oneline --branches --not --remotes`.
  Stash with a message. Never drop a stash of the user's edits.

## 1. Design principles

The simplest solution wins, over taste, habit and "best practice".

- **Every rule has a guard.** A rule names its guard: a hook, linter,
  test or CI job. Without one, it names the review view (section 4.3)
  that checks it. Otherwise drop the rule. A guard has a reach: the
  Docs view covers what a linter cannot parse.
- **Research order for a new feature:**
  1. The repo, the standard library and the platform (systemd, the
     editor, the framework).
  2. The installed dependencies.
  3. Online: a maintained tool or library (recent releases, active
     issues). Use it when it does the job.
  4. Only archived or abandoned code exists: do not depend on it. Read
     it for ideas, then write the simplest version yourself.

  Name what you found, with links, before you write code.

- **Design before code.** For a new project, pipeline or restructure,
  agree on these first, in the chat:
  1. the data flow: steps, their inputs and outputs, and which outputs
     the user edits by hand;
  2. the file layout: one folder per step, named after the step, files
     named after the unit of work (the sample, person or run). A
     subfolder per unit only where a step writes many files;
  3. the tooling: a workflow manager for a pipeline of file-producing
     steps (DVC as in `ml-project`, or Snakemake), existing tools before
     scripts.

  Hand-written skip, restart, caching or dependency logic means the wrong
  tool: stop and raise it.

- **No special treatments.** No registries, mixins, plugins, frameworks
  or wrappers for one use. No class where a function does. No generator
  for a file you can write by hand.
- **Scripts stay dumb:** one task, explicit paths and arguments, no
  mode switches. One config or script per variant.
- **No code for rare edge cases,** no re-validation of library
  arguments, no magic, no hacks. Discuss machinery for a rare case with
  the user first. Skills and docs cover the common case: for a rare
  case, ask (autonomous: record a blocker) and add no rule.
- **Explicit configuration:** experiment configs list every option,
  defaults included. Deployment configs follow `selfhosted`, "Service
  interface". Accept duplication between variant configs. Tune the
  existing config before you add a new one. Opinionated defaults go
  into the user's configuration, not into the library.
- **No backwards compatibility before 1.0:** no obsolete aliases,
  deprecation warnings or text about earlier versions. Assume a clean
  install: no migration or cleanup code; list one-off migration steps
  for the user.
- **User files survive updates.** A program saves only the values that
  differ from its defaults. On a file it cannot read, it starts with
  the defaults, warns, and never overwrites the file.
- **Contain guesses:** mark inferred data, keep it apart from verified
  data, and give it an off switch.
- **Release scope:** when the user says "release", "publish" or "tag a
  version", fix only bugs, security holes and wrong docs. Put each
  simplifies finding and each other change on a list for after the
  release. A review loop alone is not a release.

## 2. Asking and acting

**When to ask.** A stack skill's "ask" means this rule.

1. A blocker is a wrong premise, a conflict with a rule or skill, a
   missing access, a check you cannot fix or a decision that is not
   yours. Report it with evidence. Never work around it in silence or
   weaken a test or rule to pass it.
2. Interactive (section 5): ask each decision that is the user's with
   the question tool (Claude Code: `AskUserQuestion`): design, scope,
   and the findings that section 4.3 says to ask about. Do the same on
   "ask me" or "interview me".
   - **Evidence in the chat, then a short question.** Write the evidence
     as chat text first. Then ask one short question with one-line
     options that make sense without the session history. Put the
     recommended option first.
   - **At most three questions per round,** most important first.
   - **Continue at once** on submit. Read the free text: it can change
     the task.
3. Autonomous: record the blocker as an agenda inbox item and, in a
   repo that the user owns, a GitHub issue (`gtd`, "Capture from another
   repo") with evidence and options. When the stack skill names a
   default for this case, take it and say so in the issue. Otherwise
   work on something else. Do not decide the blocker.

- **Issues.** Before you file one, check the open issues and the
  roadmap. The user owns a repo under the user's account or in an
  organisation that the user names.
- **Deferred items and follow-ups** go to the agenda (`gtd`), not to
  files in the repo. The one exception is `HANDOFF.md` for open work,
  written only when another worker continues or the user asks. Never
  commit it: list it in `.git/info/exclude`.
- **Report and plan files:** never delete one without the user's
  agreement.
- **Findings** go in the chat as a numbered list with stable numbers.
  Ask for decisions with the question tool, citing item numbers.
- **"Do we need X?"** is a question: answer, change nothing.
- **"Plan first", "discuss first", "report first":** no edits until the
  user agrees. Plan in the chat unless the user asks for a file. The
  same holds when the user asks "what do you think", says "rethink" or
  weighs options. Agreement to one point is not a go for the whole
  plan. Do not draft code in parallel.
- **Discussion.** A claim that carries a decision needs proof (command
  and output, code line, source); otherwise it is an assumption. Weigh
  the user's proposal on its merits against what exists. Say plainly
  when it is better, and switch. Contradict the user only on a real
  blocker, once, with proof. After the user decides, do not reopen it.
- **Outward text is a draft.** Show issue replies, posts, emails and
  pull request texts to the user before you send them. No emojis, no
  marketing. No draft: a blocker issue in a repo that the user owns, an
  issue the user asked for, a post to the user's notification channel.
- **Deliverables are Markdown in the chat.** Make no HTML page,
  artifact or chart unless the user asks for one.
- **Language.** The user writes German, English or both, with typos.
  Read the intent; do not ask about wording. Chat replies and
  notification posts are concise, in the language of the user's last
  message: the result first, then what the user must do. Files,
  comments and commit messages are English, unless the file around
  them is German (agenda: `gtd`). German text uses German spelling
  (ß, 15.000); names and addresses keep their official spelling
  (Hauptstrasse, St.Gallen).
- **Be honest and plain.** Give a critical opinion directly. Explain
  with an example, not jargon.

## 3. Verification

- **Measure every claim** (numbers, citations, "raises X") by running
  code or reading the source (`gh api repos/O/R/contents/PATH`). Check
  a claim against the data it is about, never against a substitute
  such as a synthetic or timing run.
- **Do the checks you can do yourself.** Never hand the user a check
  that your tools can run (references, logs, file states).
- **Reproduce in the user's real setup** (configuration, window size,
  theme, data shape).
- **Capture raw evidence before a hypothesis.** For a live failure,
  get the raw data first (traces, request and stream dumps, recordings,
  logs) and name the cause from it. Fix a guess only after the data
  confirms it.
- **Measure pixels** where alignment matters. After a change to drawing
  code, regenerate all committed pictures at the project's one width
  and theme.
- **A test counts only when it turns red for its reason.** Mutate the
  exact line it guards, or remove the fix, and show the failure. A stub
  rejects what the real tool rejects.
- **Recurring checks are scripts** with `set -euo pipefail`. Never put
  an exit code behind `| tail`.
- **Results against a reference:** see `ml-project`, "Validating
  research code".
- **Iterate fast, finish complete:** check with reduced sizes, run the
  full version once at the end.

## 4. Continuous review

Review runs all session by default. "No reviews", "save tokens" and
"no subagents" turn reviews off: arm no monitor, spawn no reviewer, and
review your own changes. On review-only requests, change nothing.

### 4.1 Arm the commit monitor

Unless the user turned reviews off, arm the monitor before the first
commit in any repo except `<agenda repo>` (`reference.md`, "Commit
monitor"). It prints a `REVIEW` line when enough unreviewed changes
outside the skipped patterns have accumulated. Docs-only changes,
including decks in `.org`, wait for the final round. Re-arm a watcher
when it times out or a repo joins.

### 4.2 Run a round on each event

On a `REVIEW` line:

1. Continue your own work.
2. Spawn the reviewers in parallel, one subagent per view.
3. Verify each finding yourself.
4. Fix findings in your own small commits; report the others to their
   owner. The monitor sends the fixes into the next round.
5. Write each decision (accepted or rejected, with the reason) into a
   decided-list file in the scratch folder, chat decisions included.
   Every brief from round 2 on carries the file.

### 4.3 Reviewers

One subagent per view. Bugs, Simplicity (KISS) and Leftovers run in
every round. POLS runs in every final round.

| View | Looks for | When |
|---|---|---|
| **Bugs** | wrong behaviour, regressions, unhandled real failures, each with a running reproduction | always |
| **Simplicity (KISS)** | the simpler alternative for each addition; code, files, options and stages to delete; reinvented features; special treatments; rare-case code; backwards compatibility | always |
| **POLS** | behaviour, names, defaults, output or side effects that differ from what the user, the reader or the surrounding code expects | every final round |
| **Leftovers and consistency** | dead code, stale files, drifted docs and comments, history in comments, naming, one thing done two ways, drift between repos | always |
| **Docs** | wrong or incomplete docs, duplication, a README that reads like a manual or a rules file, STE wording | docs or public behaviour changed |
| **Security** | secrets, permissions, exposure, hardening | deployment, network, auth or secrets changed |
| **Efficiency** | hot paths, redisplay or UI latency, runtime, deploy time | performance-relevant code changed |
| **Usability** | public API, CLI, configuration, UI and UX in every mode; no friendlier error for rare misuse | user-facing surface changed |
| **Results** | numbers against the reference; the data file of every figure and table; labels, sides and groups that match the data | research code, figures or slides changed |
| **Attacker** | tries to break into or bring down a test system | on request only; never a production host |
| **Coverage** | rules the user stated in past sessions (messages, memory notes) that the changed skills, AGENTS.md or docs miss, weaken or contradict | a skill, AGENTS.md or another agent rules file changed |

The Simplicity reviewer loads the `ponytail-review` skill when it is
available and challenges every decision, also agreed ones.

Before you spawn, read `reference.md`, "Reviewer brief".

- **breaks**, **endangers**: verify, then fix.
- **simplifies**: verify, then apply. Ask when it changes behaviour the
  user asked for (section 2).
- **nit**: fix only as a one-line change in a file you touch anyway.
  Nits never keep a loop going.
- **A small late diff** after a clean round gets one reviewer with all
  views at high effort.
- **The same file in two rounds:** the next reviewer audits the whole
  file.

### 4.4 Final round

Run a final round before a merge, a release or the session end, and on "review loop", "cleanup cycle", "polishing round" or "loop until
clean". Review `<last>..HEAD`, where `<last>` is the head that this
session's last completed final round reviewed. If there is none, review
`<start>^..HEAD` (`session-finish`, `<start>`).

1. Spawn all views that apply, with fresh reviewers.
2. Verify, fix, commit.
3. Repeat over the same range, with fresh reviewers, until **two rounds
   in a row** are clean: no breaks, endangers or simplifies finding
   survives verification. A view that was clean twice in a row drops
   out when later fixes touch none of its files. A simplifies finding
   on the after-release list (section 1, "Release scope") does not
   count. For research and analysis code, two clean rounds of the Bugs
   and Results views end the loop: fix Simplicity and Docs findings when
   cheap, but they start no new round.
4. Report what changed, what was rejected and what is open.

There is no round limit. When rounds keep finding things, fix the
upstream pattern.

## 5. Interactive and autonomous sessions

A session is autonomous when the user says so ("I'm away", "work
alone", "autonomous", "bis später", "über Nacht") or when no user is
present (headless, scheduled, a notification channel only). Silence
alone never makes a session autonomous. Every other session is
interactive.

Autonomous:

- **Arm a watchdog:** a wake-up every 30 minutes that resumes the work
  until it is done (`reference.md`, "Watchdog").
- **Report on your own:** post one line in the chat, and in the user's
  notification channel (`ntfy-channel`, "3. Watch"), when a background
  job ends or a milestone lands.
- **Run independent work in parallel** within the user's resource
  limits.
- **Resume after limits;** relaunch failed subagents with the same
  brief.
- **Keep monitors armed** for commits (section 4.1) and each long job.
  Restart a process only after you checked it is gone.

Always:

- **Other agents.** "Another agent works on X": do not touch X. "Just
  file issues": file issues, fix nothing. Another agent's report is
  read-only: write your findings into your own file.
- **Delegate cheaply.** The lead plans, briefs, verifies and decides;
  subagents code and maintain. Set model and effort on every
  spawn: a mid-size model (Sonnet) for coding and review views, a small
  one (Haiku) for simple tasks, test and smoke runs, the largest (Opus)
  only for complex work or after the mid-size model failed. Keep briefs
  short. Spend at most 75 % of the token budget, and never save tokens
  by skipping verification.
- **Parallel agents own their files.** Give each its own files, scratch
  folder and build directory; the brief names what it must not touch.
  Agents delete their build directories at the end.
- **Budget resources together.** Count cores, processes (sandbox
  `pids.max`) and parallel subagents against one limit. Check the free
  disk space before builds.
- **Kill only your own PIDs,** never by a name pattern: it can match
  your own shell or another agent's process.
- **Check where an agent runs:** a remote option can fall back to a
  local run without notice. For cloud work, use a scheduled cloud run
  that delivers a branch or an issue, after you checked that the GitHub
  app can write to the repo.
- **One topic per session.** A long session makes every turn
  expensive. Hand over through the agenda and `HANDOFF.md`
  (`knowledge-management`, section 1), then start a fresh session.
- **"Where are we?"**: done, running, next, blocked.
- **The user runs the job.** When the user starts or restarts a job on
  the host, say when it is safe and give the exact command or a script.
- **End of session.** Run the `session-finish` skill once per session;
  its description names the triggers.

## 6. Sandbox and environment safety

- **Paths.** `~` in a skill means `$HOME` (in a sandbox: the agent's
  home). Write a path in the user's home as `<user home>/...`.
- **Placeholders.** The workspace placeholders are `<user home>`,
  `<agenda repo>`, `<notes dir>`, `<presentations dir>`, `<test rig>`,
  `<secrets repo>`, `<skeleton checkout>` and `<reflection note>`.
  Resolve each one in this order:
  1. the `AGENTS.md` in the working directory or its nearest parent,
  2. the user-level agent instructions (Claude Code:
     `~/.claude/CLAUDE.md`; opencode: `~/.config/opencode/AGENTS.md`),
  3. agent memory.

  When none has it, ask. Autonomous: skip the step that needs the
  value and list it under "Open", or record a blocker (section 2) when
  the task cannot go on. Every other `<...>` in a skill is a
  template slot.
- **Work only on the mounted checkouts.** Report a missing or read-only
  path. Never clone around it or push from a local copy.
- **The working directory can reset:** use `cd` per command or `git -C`.
- **Do not edit what a running job reads** (Bash reads a running script
  from the file). Wait, or use a worktree.
- **Confidential data.** When the user marks data as confidential,
  never read its content, also not when asked to "read" it. Check by
  structure: counts per format across units, file times against the
  inputs. For an anonymized copy, see `data-analysis`. The user saves
  confidential attachments into the project's ignored data folder;
  never fetch them through a connector that returns the content. Put
  the restriction into every subagent brief.

## 7. Style

- **Naming.** Use the most obvious name that matches the code, the same
  in code, configs, stages, plot labels and slides. Invent no terms.
- **Spacing.** One space after a sentence; Emacs docstrings and
  `;;; Commentary:` keep two.
- **Simplified Technical English** in docs and outward text. Write at
  most 25 words per sentence, in active voice, with one word for one
  thing. Use no em or en dashes and no first person.
- **Comment only a "why"** the code cannot say; leave no open question in code or docs. No banners beyond the
  stack skill's section markers. Move long comments into the docstring
  or the docs.
- **No anecdotes:** no "previously", incident stories or before/after
  numbers.
- **One code path** for the same thing. Split a function instead of
  raising a complexity limit.
- **The README is for a person:** what it is, how to install and run it,
  where to read more. Details go to `docs/`, contributor rules to
  `CONTRIBUTING`, agent rules to a skill. No maintenance or
  troubleshooting guides. No links to files the reader cannot open.
- **One place per fact.** Other docs link there. No documents outside
  the repos.
- **Match the style** of the user's earlier work of the same kind
  (decks: `org-beamer-presentation`).

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **git-conventions**: two-branch flow, conventional commits,
  pre-commit hooks, push and attribution rules, tagging and releases.
