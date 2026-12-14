---
name: knowledge-management
description: >
  Where the user's knowledge lives, so that each fact has one place:
  the principles, the user-level instructions, the overrides, the
  friction log, skills, a repo's AGENTS.md, agent memory, HANDOFF.md,
  the notes silos, the agenda and repo docs. The weekly reflection
  round and the context budget with its warnings. Use before you write
  to memory, a note, a skill, AGENTS.md or a report file. Use in the
  reflection round and when the user says "memory pruning", "where
  does this go" or "context budget".
license: MIT
compatibility: claude-code opencode
metadata: {stack: meta, requires: [dev-conventions]}
---

# Skill: Knowledge Management

This skill applies principles 5 and 10 of `PRINCIPLES.md`.

## Hard rules

- Before you write a fact, answer: who reads it, how long it stays
  true, may it be public. Section 1 gives the one place.
- When the budget check at session start prints a warning, tell the
  user before the first task.

## 1. Places

| Place | Holds | Never |
|---|---|---|
| `PRINCIPLES.md` (imported by the user-level instructions) | the principles of working together | procedures |
| User-level instructions (Claude Code: `~/.claude/CLAUDE.md`) | private values, focus rules, the session start | procedures, project facts |
| `<overrides note>` (loaded in every session) | rule changes that the user confirmed, until the reflection round merges them | observations |
| `<friction log>` (read in the reflection round only) | friction and its suspected cause | rules |
| Skills | procedures for a kind of work; rare pitfalls in `reference.md` | facts of one project, private data |
| `AGENTS.md` of a repo | the repo's data model, values and hard rules | procedures that a skill holds |
| Agent memory of a repo | traps and facts of the repo that its code and docs do not show | rules about the user, work state, copies of skill text |
| `HANDOFF.md` (never committed) or an agenda task | the state of unfinished work | finished work |
| `<notes dir>` | what people read: meeting notes, project dev notes, decisions with others, reports and retros for the user | tasks |
| `<agenda repo>` | tasks with links, and the journal | the content of a note |
| Repo `docs/` | decisions that the code needs; the README for a person | session retros |

A fact of one project (a name, path, version or decision) goes to that
repo's `AGENTS.md` or memory. Write a note in
`<notes dir>` as the `AGENTS.md` of its silo says, and link it from
the agenda task.

## 2. Reflection round

It has its own weekly agenda slot (Thursday 15:00). When the
session-start check prints a warning, the day review offers to hold it
that day (`gtd`, "2. Day review"). Ask at most 20 decisions per round;
the rest waits for the next round.

1. Run the budget check (section 3) and start with its warnings.
2. Each override: merge it into the place it patches (a skill section
   per `create-skill`, "Grow by replacing", `PRINCIPLES.md` or the
   user-level instructions) or delete it.
3. The friction log: group the entries by cause. A cause seen twice
   or more becomes a proposed override or skill change. Delete the
   entries you processed.
4. Memory of each repo: delete what a skill now covers, all work
   state, and duplicates. Merge notes on one point. Move a misplaced
   note to its place.

Ask the user as a numbered list with a recommendation per item. The
user answers with the exceptions only. Wait for the reply; act on no
item before it. Commit each skill change on its own.

## 3. Budget and warnings

Every session pays for the principles, the user-level instructions,
the overrides, the loaded skills and the memory index before its first
step. The limits:

- `PRINCIPLES.md`: at most 600 words;
- user-level instructions: at most 60 lines, imported files not
  counted;
- overrides: at most 10, none older than 21 days, at most one per
  skill section;
- friction log: at most 30 entries;
- `SKILL.md`: as `create-skill` says;
- agent memory: at most 15 notes per repo.

`tools/context-budget.sh [--warn] <overrides note> <friction log>`
(relative to this skill's directory) prints each size against its
limit and exits non-zero when one is over. With `--warn` it prints
only the problems; the session start of the user-level instructions
runs it that way (a session-start hook may replace that step).

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: placeholders and `HANDOFF.md`.
