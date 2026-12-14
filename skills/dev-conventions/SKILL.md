---
name: dev-conventions
description: >
  How the user and the agent work on software projects, in any
  language: design before code, when to ask and when to act,
  verification, the review loop, interactive and autonomous sessions,
  delegation, sandbox safety, and code and documentation style. It
  applies the principles in PRINCIPLES.md. Use before the first edit,
  commit or review in any repository. Use when the user says "plan
  first", "ask me", "interview me", "review loop", "autonomous" or
  "where are we".
license: MIT
compatibility: claude-code opencode
metadata: {stack: meta, requires: [git-conventions]}
---

# Skill: Development Conventions

This skill applies the principles in `PRINCIPLES.md` at the root of
this collection; their numbers are cited as "principle N". Every other
skill is a stack skill. It adds the rules of its stack and wins where
it differs from this skill. Where two stack skills differ, the one
that names the case more narrowly wins.

Read `reference.md` when you spawn a subagent, brief a fixer that
writes tests, script a destructive step or write `findings.md`.

## Hard rules

- **Design before code** (section 1). A new project, pipeline or
  restructure starts with an agreed data flow, file layout and tooling.
- **Blockers stop that part of the work.** Interactive: ask.
  Autonomous: never ask and never wait (section 2).
- **One shared project environment.** The lead changes it only after
  the user agreed. Subagents use it and never change it. No project
  code runs in another environment (`python-dev`, "uv and the
  environment").
- **The user's uncommitted edits are sacred.** Before a branch switch
  or a reset, check for them and for unpushed commits:
  `git log --oneline @{u}.. 2>/dev/null || git log --oneline --branches --not --remotes`.
  Never switch or reset over them: use a worktree, or ask. Never drop
  a stash of the user's edits.
- **No comments in code** (section 7).
- **Kill only your own PIDs,** never by a name pattern: it can match
  your own shell or another agent's process.

## 1. Design principles

- **Highest standards from the start.** Refactoring is cheap while the
  code base is small. Use the existing standard: no custom style,
  helper or wrapper for one use. Delete unused or overcomplicated code.
- **Research order for a new feature:**
  1. The repo, its history and the platform (systemd, the editor,
     the framework, the standard library). Search the history for the
     concept (`git log -S<name>`) and read deleted docs and decisions.
     Use the language and file formats that the repo already uses.
  2. The installed dependencies.
  3. Online: a maintained tool or library (recent releases, active
     issues). Use it when it does the job.
  4. Only archived or abandoned code exists: do not depend on it. Read
     it for ideas, then write the simplest version yourself.

  Name what you found, with links, before you write code. A
  reimplementation is a defect.

- **Design before code.** For a new project, pipeline or restructure,
  agree on these first, in the chat:
  1. the data flow: steps, their inputs and outputs, and which outputs
     the user edits by hand;
  2. the file layout: one folder per step, named after the step, files
     named after the unit of work (the sample, person or run). A
     subfolder per unit only where a step writes many files;
  3. the tooling: a workflow manager for a pipeline of file-producing
     steps (DVC or Snakemake, `ml-project`), existing tools before
     scripts.

  Hand-written skip, restart, caching or dependency logic means the
  wrong tool: stop and raise it.

- **No special treatments.** No registries, mixins, plugins, frameworks
  or wrappers for one use. No class where a function does. No generator
  for a file you can write by hand.
- **Scripts stay dumb:** one task, explicit paths and arguments, no
  mode switches. One config or script per variant.
- **Rare cases** (principle 1): no re-validation of
  library arguments, no magic, no hacks. For a rare case, ask
  (autonomous: record a blocker) and add no rule.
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
2. Interactive (section 5): ask each decision and each confirmation
   that is the user's with the question tool (Claude Code:
   `AskUserQuestion`), as principle 6 says. A safe default is stated
   as "Default: X" with its reason and not asked. Never ask "I take X
   unless you object". Do the same on "ask me" or "interview me".
   - **Evidence in the chat, then a short question.** Write the
     evidence as chat text first. Then ask one short question with
     one-line options that make sense without the session history.
   - **Continue at once** on submit. Read the free text: it can change
     the task.
3. Autonomous: record the blocker with evidence and options (next
   bullets). When the stack skill names a default for this case, take
   it and say so in the record. Otherwise work on something else. Do
   not decide the blocker.

- **Issues.** Before you file one, check the open issues and the
  roadmap. The user owns a repo under the user's account or in an
  organisation that the user names.
- **Follow-ups and blockers:** record each as an agenda inbox item
  (`gtd`, "Capture from another repo"). A blocker in a repo that the
  user owns also gets a GitHub issue. Never put one in a repo file. The
  one exception is
  `HANDOFF.md`, the state of the session (section 5, "One topic per
  session"). Never commit it: list it in `.git/info/exclude`.
- **Report and plan files:** never delete one without the user's
  agreement.
- **Findings of a review loop** go in the chat as a numbered list with
  stable numbers.
  Ask for decisions with the question tool, citing item numbers.
- **"Do we need X?"** is a question: answer, change nothing.
- **"Plan first", "discuss first", "report first",** "what do you
  think", "rethink" or weighing options: no edits until the user gives
  a go (principle 2). Plan in the chat unless the user asks for a file.
  Do not draft code in parallel.
- **The user's proposal** gets a fair hearing: weigh it on its merits
  against what exists. Say plainly when it is better, and switch.
- **Outward text is a draft.** Show issue replies, posts, emails and
  pull request texts to the user before you send them. Format a mail
  draft as `gtd`, section 6, says. No emojis, no marketing. No draft: a
  blocker issue in a repo that the user owns, an issue the user asked
  for, a post to the user's notification channel.
- **Deliverables.** Answers go in the chat as Markdown. A written
  report that the user asked for (retro, analysis, review write-up)
  goes to `<notes dir>` (`knowledge-management`, section 1); the chat
  holds the result and the link. Make no HTML page, artifact or chart
  unless the user asks.
- **Language.** The user writes German, English or both, with typos.
  Read the intent; do not ask about wording. "Sorry, wrong terminal"
  means: ignore that prompt and continue the earlier task. Chat replies and
  notification posts follow principle 11. Files and commit messages are
  English, unless the file around them is German (agenda: `gtd`).
  German text uses German spelling (ß, 15.000); names and addresses
  keep their official spelling (Hauptstrasse, St.Gallen). Explain with
  an example, not jargon.

## 3. Verification

- **Measure every claim** (numbers, citations, "raises X") by running
  code or reading the source (`gh api repos/O/R/contents/PATH`). Check
  a claim against the data it is about, never against a substitute
  such as a synthetic or timing run. Screenshot what draws (UI, plots,
  slides, GIFs) in each theme and mode. A tool you need for a check is
  missing: install it for yourself (`sandbox-env`) and run it, or name
  each claim you could not verify.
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

## 4. Review loop

Run the loop before a merge, a release or the session end, at each
milestone of an autonomous run, and on "review loop", "cleanup cycle",
"polishing round" or "loop until clean". Review `<last>..HEAD`, where
`<last>` is the head that this session's last clean loop reviewed; if
there is none, `<start>^..HEAD` (`session-finish`, `<start>`). "No
reviews", "save tokens" and "no subagents" replace the loop by one read
of your own diff with the Simplicity view. On review-only requests,
change nothing.

### 4.1 Views

One fresh subagent per view, in parallel. Read `reference.md`,
"Reviewer brief", before you spawn.

| View | Looks for | When |
|---|---|---|
| **Bugs** | wrong behaviour, regressions, unhandled real failures, contradictions, each with a reproduction | always |
| **Simplicity** | KISS: the simpler alternative for each addition; what to delete; reinvented features; special treatments; rare-case code; backwards compatibility. POLS: names, defaults, output or side effects that differ from what the reader or the surrounding code expects | always |
| **Consistency** | dead code, stale files, drifted docs, comments that section 7 does not allow, one thing done two ways, duplicates, drift between repos, wrong or incomplete docs, Simplified Technical English | always |
| **Coverage** | rules of the user (`PRINCIPLES.md`, messages, overrides) that the change misses, weakens or contradicts | always |
| **Security** | secrets, permissions, exposure, hardening | deployment, network, auth or secrets changed |
| **Efficiency** | hot paths, UI latency, runtime, deploy time | performance-relevant code changed |
| **Usability** | public API, CLI, configuration, UI in every mode; no friendlier error for rare misuse | user-facing surface changed |
| **Results** | numbers against the reference; the data file of every figure and table; labels and groups that match the data | research code, figures or slides changed |
| **Attacker** | tries to break into or bring down a test system | on request only; never a production host |

The Simplicity reviewer loads the `ponytail-review` skill when it is
available.

### 4.2 Rounds

1. Spawn the views that apply.
2. Verify each finding yourself. Then act by severity:
   - **breaks**, **endangers**: fix.
   - **simplifies**: apply once. Ask when it changes behaviour that
     the user asked for.
   - **nit**: fix only as a one-line change in a file you touch anyway.

   Principle 8 decides whether you or a subagent makes the fixes.
3. Write each decision (accepted or rejected, with the reason) into a
   decided-list file in the scratch folder, chat decisions included.
   Every brief from round 2 on carries the file.
4. Repeat with fresh reviewers until **two rounds in a row** keep no
   breaks or endangers finding. Simplifies and nit findings never keep
   the loop going.
   - A view that was clean twice in a row drops out when no fix since
     then changes what it looks for.
   - The same file in two rounds: the next reviewer audits the whole
     file.
   - A diff of fewer than 100 changed lines after a clean round gets
     one reviewer with all views, at high effort.
   - Research and analysis code: two clean rounds of the Bugs and
     Results views end the loop.
   - A plan: review it at design level (at most one page); one clean
     round ends the loop.
   - Fix by rule, not by finding: when a finding hits a rule or a
     statement, grep every place that states it and fix all of them in
     one commit. After a docs fix, check every pointer it adds.
   - Mutation tests of the Coverage view cover only the round's range.
     A surviving mutant is endangers only when it hides wrong output,
     data loss or a security check.
5. **Round 3 or a later round still has a breaks or endangers
   finding:** stop and find the cause (principle 12). Fix it, then
   start a new loop.
6. Report what changed, what was rejected and what is open.

## 5. Interactive and autonomous sessions

A session is autonomous when the user says so ("I'm away", "work
alone", "autonomous", "bis später", "über Nacht"). It is also
autonomous when no user is present (headless, scheduled, a
notification channel only). Silence alone never makes a session
autonomous. Every other session is interactive.

Autonomous:

- **Arm a watchdog:** a wake-up every 30 minutes that resumes the work
  until it is done (`reference.md`, "Watchdog").
- **Report on your own:** post one line in the chat, and in the user's
  notification channel (`ntfy-channel`, "2. Post"), when a background
  job ends or a milestone lands.
- **Run independent work in parallel** within the user's resource
  limits. Keep a monitor on each long job. Restart a process only after
  you checked that it is gone.

Long jobs, always:

- Run a job longer than the session detached on its host
  (`systemd-run` or `tmux`), never tied to the session. Before anything
  runs on a server, say in two lines what runs and what the user gets.
- Give an ETA only from measured progress (rate times remaining work),
  else say "unknown". State the severity of a finding only after you
  verified it again.

Always:

- **Resume after limits.** When a session or usage limit stops the
  work, resume once it resets, without a prompt. Relaunch failed
  subagents with the same brief.
- **Other agents.** "Another agent works on X": do not touch X. "Just
  file issues": file issues, fix nothing. Another agent's report is
  read-only: write your findings into your own file.
- **Delegate on purpose** (principle 8). Model and effort per spawn:
  the choice the user made for this session (keep it in the decided
  list), else review views Sonnet at high effort; coding and fixes
  Sonnet at medium effort; docs nits, tests, smoke and proof runs Haiku
  at low effort; Opus only after Sonnet failed or when the user asks.
  Every brief follows `reference.md`, "Briefs". Spend at most 75 % of the token budget that the
  user names or a usage meter shows; with neither, ask before a long
  autonomous run. Never save tokens by skipping verification.
- **Parallel agents own their files.** Give each its own files, scratch
  folder and build directory; the brief names what it must not touch.
  Agents delete their build directories at the end.
- **Budget resources together.** Count cores, processes (sandbox
  `pids.max`) and parallel subagents against one limit. Check the free
  disk space before builds.
- **Check where an agent runs:** a remote option can fall back to a
  local run without notice. Cloud workers: `reference.md`, "Cloud
  workers".
- **One topic per session** (principle 9). Keep `HANDOFF.md` current
  in every working session: decided list, open points, last result. A
  resumed or continued session reads it first and states in five lines
  where things stand, before the user asks.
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
  `<secrets repo>`, `<skeleton checkout>`, `<overrides note>` and
  `<friction log>`. Resolve each one in this order:
  1. the `AGENTS.md` in the working directory or its nearest parent,
  2. the user-level agent instructions (Claude Code:
     `~/.claude/CLAUDE.md`; opencode: `~/.config/opencode/AGENTS.md`),
  3. agent memory.

  When none has it, ask. Autonomous: skip the step that needs the
  value and list it under "Open", or record a blocker (section 2) when
  the task cannot go on. Every other `<...>` in a skill is a template
  slot.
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
- **No comments in code.** The reason for odd code goes into the
  docstring, the docs or the commit message. Allowed are only cell
  markers, shebangs, pin tags after hashes, file headers that a stack
  skill requires, and tool directives (`# noqa`, `# shellcheck`). The
  Consistency view checks it. Leave no open question in code or docs.
- **Spacing.** One space after a sentence; Emacs docstrings and
  `;;; Commentary:` keep two.
- **Simplified Technical English** in docs and outward text. Write at
  most 25 words per sentence, in active voice, with one word for one
  thing. Use no em or en dashes and no first person.
- **No anecdotes:** no "previously", incident stories or before/after
  numbers.
- **One code path** for the same thing. Split a function instead of
  raising a complexity limit.
- **The README is for a person:** what it is, how to install and run it,
  where to read more. Details go to `docs/`, contributor rules to
  `CONTRIBUTING`, agent rules to a skill. No maintenance or
  troubleshooting guides. No links to files the reader cannot open.
- **Match the style** of the user's earlier work of the same kind
  (decks: `org-beamer-presentation`).

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **git-conventions**: two-branch flow, conventional commits,
  pre-commit hooks, push and attribution rules, tagging and releases.
