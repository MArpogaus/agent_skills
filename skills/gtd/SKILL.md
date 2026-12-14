---
name: gtd
description: >
  The user's GTD routine in the Org agenda at `<agenda repo>`: capture,
  the day review ("Tagesreview"), inbox triage one item at a time, the
  retro with journal and working time, the weekly review, mail drafts,
  meeting notes, and how an agent in another repo records a blocker or
  follow-up. Use when the session runs in the agenda workspace or must
  leave a task for the user, or when the user says "gtd",
  "Tagesreview", "Retro", "Wochenreview" or "inbox".
license: MIT
compatibility: claude-code opencode
metadata: {stack: org, requires: [dev-conventions, git-conventions, knowledge-management]}
---

# Skill: GTD Agenda

The agenda is a git repository of Org files at `<agenda repo>`. Its
`AGENTS.md` holds the data model: the files, the heading template, the
keywords, the sort order, the day frame and the Org bookkeeping. This
skill holds the procedures.

Notes live in the Denote silos under `<notes dir>` (the silos its
`AGENTS.md` names). This skill gives permission to commit on the agenda
repo's `main`.

## Hard rules

- Read `AGENTS.md` before the first edit in a session.
- Run `git -C <agenda repo> status --short` before each edit. A sync
  client and open Emacs buffers also write these files. Never revert
  or overwrite changes that you did not make. When they only add
  lines, commit them first in a commit of their own, then make your
  edit. When they delete or change existing entries, stop and ask.
- Ask before you set `DONE` or `KILL` and before you delete text. "X is
  done" from the user is the consent. Do not ask again. Autonomous:
  skip the edit and list the item under "Open" in the final report.
- Read `reference.md` (beside this file) for answer words, effort
  values, the gtd-check output and the working-time steps.
- Archiving (section 5) is a move and needs no question.
- The agenda session plans, records and does small admin. It starts
  no other session (user-level instructions, "Focus").
- Never send mail. Mail drafts follow section 6.
- The agenda links to a note. It never copies the content of the note.
- Write entries in the language of the entries around them.

## 1. Capture

- **`gtd: <text>`** adds an inbox item to `inbox.org`.
- In the agenda workspace, **`<project>: <text>`** adds a task or a
  check box to that project in `gtd.org`. Match the name against the
  existing projects first, including short and old names. Make a new
  project only when the user says so and no existing project fits.
- A task that spans projects goes to the inbox or to
  `Miscellaneous`, never under one of the projects.
- A small step inside a task is a check box, not a task.

### Capture from another repo

An agent in another workspace writes only to `inbox.org`, and only
by appending. It never edits `gtd.org`.

1. Check the agenda state as the hard rules say.
2. Append one item for each blocker or follow-up:

   ```org
   * TODO <project>: <one-line summary>   :blocker:
   /Entered on/ [YYYY-MM-DD Day HH:MM]
   What and why in one or two lines. Link to the issue or commit.
   ```

   `<project>` is the name of the project's `PROJ` heading in
   `gtd.org`. The tag is `:blocker:` or `:followup:`.
3. Commit in the agenda repo with `git -C <agenda repo>`.

Autonomous: when `<agenda repo>` is missing or read-only, or
`inbox.org` has changes you did not make that delete or change lines,
do not edit it. List the item under "Open" in the final report, and
in the GitHub issue when `dev-conventions` section 2 allows one.

## 2. Day review ("Tagesreview")

The agent shell sends "Tagesreview nach AGENTS.md." as its first message
when the agenda session starts.

1. Check that the mail and calendar connector answers. When it does
   not, say so in one line and go on without mail and calendar.
2. Read the last journal entry, especially its field for tomorrow.
3. Run `python3 -B -I <agenda repo>/tools/gtd-check.py <agenda repo>
   <German date of today>` (details: `reference.md`, "gtd-check").
   Report its warnings first.
4. Read the calendar for today and the next 14 days. Read the mail
   since the date of the last journal entry. Use the connector, read
   only. Read `gtd.org`: what is scheduled or due today and in the next
   14 days, and the `NEXT` and `WAIT` items. Compare the calendar with
   the tasks that have a time. When a `WAIT` reaches its check date,
   offer the follow-up draft.
5. Report short: the inbox first (count and the items that need a
   decision today), then one bullet per project or topic with what is
   due, scheduled or asked for by mail. No detail the user did not ask
   for. When the session-start budget check printed OVER, offer to hold
   the reflection round today.
6. Work the inbox first, unless something more urgent is due. Then go
   through the review one project at a time, each with a first action.
7. Propose the main thing, the small things and the admin block
   (user-level instructions, "Focus"). When the user agrees, the main
   thing goes first in every later "what's next".

## 3. Inbox triage

1. Start with a one-line overview of the groups, by the `<project>:`
   prefix in the title. Items without one come last.
2. Go through the items one at a time. Show the title, the core of its
   note and any existing task on the same point. Check `gtd.org`
   first. On a duplicate, append to the existing task.
3. Make exactly one proposal with target, keyword and date. Name the
   effort and write it as `:Effort:`.
4. The agent does a task of at most 5 minutes itself, at once. The
   user's own small tasks form the admin block list after the day
   review.
5. Only ask. Apply nothing until every item has an answer. Then sort
   all items in one go and commit.

## 4. Retro ("Retro")

1. Ask what is done and set it `DONE`, with `CLOSED` and the project
   cookie.
2. Carry meeting notes into their Denote notes and new tasks into the
   projects. Triage what is left in the inbox (section 3).
3. Read today's agent sessions. All of the user's sessions share one
   agent home. Read the transcripts that changed today in
   `~/.claude/projects/` of that home, and the agent shell transcripts
   in `<agenda repo>/.agent-shell/transcripts/` (opencode: the sessions
   in `~/.local/share/opencode/opencode.db`). Extract the user's
   messages and look for what went well, what went badly, and
   decisions. Count the interactive sessions that ran in parallel, and
   check whether the main thing got done.
4. Write the journal entry in the date tree of `journal.org` with the
   fields `AGENTS.md` names, one line each. They cover what is done,
   what went well, what went badly, decisions and tomorrow. The field
   for tomorrow starts with the main thing of the next day.
5. Write the working time of the day as properties of the same heading.
   Propose `ZEIT` from the first to the last work activity, minus the
   legal break. Ask once to confirm or correct it, then set `QUELLE` to
   `bestätigt`. Convert transcript times from UTC to Europe/Berlin
   before you name a time. Then update the two tables at the top of
   `journal.org`. Steps and batch command: `reference.md`, "Working
   time" and "Update the journal tables".
6. Commit.

## 5. Weekly review ("Wochenreview")

1. List projects without a `NEXT` task. A project with "Das Projekt
   ruht seit DATUM." under `Notes` is resting, not stuck.
2. List the tasks whose `WAIT` entry names a date more than 14 days
   ago.
3. Run the check of section 2 step 3. Decide each finding with the
   user: schedule, kill or rest. It also lists the deadlines in the
   next 14 days.
4. Report the sums of `ARBEIT` and `SALDO` of the week and the running
   `SALDO` of the year, from the journal properties.
5. Move `DONE` and `KILL` entries to the archive file beside their
   file, whole subtrees only.
6. Pick with the user at most one side project for the week, with a
   fixed time window. The others rest. Commit.
7. Check that the reflection round took place this week. It has its
   own slot, Thursday 15:00 (`knowledge-management`, section 2). Do
   not run it here.

## 6. Mail, meetings and dates

- Mail drafts go into a code block: one sentence per line, no hard
  wraps, the form of address (du or Sie) that the user uses with the
  recipient. Say when no connector can place a draft in the drafts
  folder.
- Meeting notes go into the project's Denote note: questions,
  decisions and dates. Their tasks go to the project's tasks.
- Resolve "tomorrow", "next week" and weekdays to absolute dates in
  every entry and note.

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: asking and acting, blockers, autonomous
  sessions.
- **knowledge-management**: the slot of the reflection round.
- **git-conventions**: commit messages and the attribution rule.
