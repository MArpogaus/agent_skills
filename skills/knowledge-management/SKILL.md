---
name: knowledge-management
description: >
  Where the user's knowledge lives, so that each fact has one place:
  user-level instructions, skills, the reflection note, a repo's
  AGENTS.md, agent memory, HANDOFF.md, the notes silos, the agenda and
  repo docs. How a lesson travels from a session into a skill, the
  skill review, memory pruning and the context budget. Use before you
  write to memory, a note, a skill, AGENTS.md or a report file. Use in
  the skill review ("Skill-Review") and when the user says "memory
  pruning", "where does this go" or "context budget".
license: MIT
compatibility: claude-code opencode
metadata: {stack: meta, requires: [dev-conventions, gtd]}
---

# Skill: Knowledge Management

## Hard rules

- One fact, one place. Every other place links to it.
- Before you write, answer three questions: who reads it, how long it
  stays true, and may it be public. The table in section 1 gives the
  place.
- Agent memory holds no rule about the user and no state of work.
- The skills repo is public: no private paths, hosts, names or
  diagnoses (`dev-conventions`, section 6, "Placeholders").
- A rule names its guard: a hook, linter, test or CI job, or else the
  review view that checks it. Drop a rule that has neither.

## 1. Places

| Place | Holds | Never |
|---|---|---|
| User-level instructions (Claude Code: `~/.claude/CLAUDE.md`) | how the user wants to work, in every repo; the workspace placeholder values; the session start | procedures, project facts |
| Skills | procedures and conventions, generic. Rare pitfalls go to the skill's `reference.md` | private data |
| `<reflection note>` | lessons from sessions until the skill review decides them | decided items |
| `AGENTS.md` of a repo | its data model, values and hard rules | procedures that a skill holds |
| Agent memory of a repo | traps and facts of that repo that its code and docs do not show | rules about the user, work state, copies of skill text |
| `HANDOFF.md` (never committed) or an agenda task | the state of unfinished work | finished work |
| `<notes dir>` | what people read: meeting notes, the dev notes of a project, decisions with others, reports and retros for the user | tasks |
| `<agenda repo>` | tasks with links, and the journal | the content of a note |
| Repo `docs/` | decisions that the code needs; the README for a person | session retros |

Write a note in `<notes dir>` as the `AGENTS.md` of its silo says, and
link it from the agenda task.

## 2. The way of a lesson

1. In the session: `session-finish`, step 6, routes each lesson.
2. In the skill review (an agenda task): each item of
   `<reflection note>` becomes one of these, then leaves the note:
   - a rule in a skill (`create-skill`, "Grow by replacing"),
   - a pitfall in the skill's `reference.md`,
   - a line in the user-level instructions,
   - nothing: delete it.

   Ask the user as a numbered list with a recommendation per item.
   The user answers with the exceptions only.
3. In the same pass, prune each repo's memory: delete what a skill now
   covers, work state older than two weeks, and duplicates. Merge
   notes on the same point. Move a misplaced note to its place.
4. Run the budget check (section 3).

## 3. Context budget

Every session pays for the user-level instructions, their imports,
the loaded skills and the memory index before its first step. Keep
them small:

- user-level instructions: at most 60 lines, imports included;
- `<reflection note>`: at most 40 items;
- `SKILL.md`: as `create-skill` says;
- agent memory: at most 15 notes per repo.

`tools/context-budget.sh [<reflection note>]` (relative to this skill's
directory) prints each size against its limit and exits non-zero when
one is over.

---

## Required skills

This skill assumes the following prerequisite skills are loaded.
Use the `Skill` tool (opencode: `skill`) to load them before using this one:

- **dev-conventions**: placeholders, report files and `HANDOFF.md`.
- **gtd**: agenda tasks and notes.
