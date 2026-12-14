# GTD reference

Read a section when `SKILL.md` points here. Paths are relative to the
agenda repo unless marked otherwise.

## Triage answers

The user answers each proposal with one of these words:

- `ok`: apply the proposal as it stands.
- `ok, Fr`: apply it with the date changed to that weekday.
- A correction in plain words: apply the corrected proposal.
- `kill`: set the item `KILL`.
- `wait <who>`: set the item `WAIT` for that person. Its check date
  (`SCHEDULED`) is the day the user adds (`wait <who>, Fr`), else the
  date of the proposal. With neither, ask for it before you apply.
- `weiter`: skip the item. It stays in the inbox.
- `rest ok`: take all remaining proposals as they stand.

A proposal names target, keyword, date and effort. Examples:
`emacs, TODO, 30 min` and `Misc Work, TODO, Fr 4.12., 5 min`.

## Effort

Values of the `:Effort:` property:

| Effort | `:Effort:` |
|--------|------------|
| 5 min  | `0:05`     |
| 30 min | `0:30`     |
| 2 h    | `2:00`     |
| 1 day  | `8:00`     |

## gtd-check

Command, run in the day review:

`python3 -B -I <agenda repo>/tools/gtd-check.py <agenda repo> <today in Europe/Berlin, YYYY-MM-DD>`

The script warns about: overdue tasks, old undated `TODO` items, `WAIT`
without a check date, projects without `NEXT`, deadlines in the next 14
days, and full days.

## Working time

The agenda `AGENTS.md` names the properties and their values. They sit
on the journal heading of the day: `ZEIT`, `QUELLE`, and the sums that
the weekly review reads (`ARBEIT`, `SALDO`).

1. Take the first and the last work activity of the day from the
   transcripts and the calendar. Leave out side projects and night runs.
2. Transcript times are UTC. Convert them to Europe/Berlin before you
   name a time.
3. Subtract the legal break: 30 min when the span is over 6 h, 45 min
   when it is over 9 h.
4. Propose `ZEIT` and ask once to confirm or correct it.
5. Set `QUELLE` to `bestätigt`.

## Update the journal tables

The two tables at the top of `journal.org` update in batch mode. Run
in `<agenda repo>`:

```sh
<test rig>/env/bin/emacs --batch journal.org --eval '(progn (require (quote org)) (org-mode) (org-update-all-dblocks) (org-babel-goto-named-src-block "arbeitskalender") (let ((org-confirm-babel-evaluate nil)) (org-babel-execute-src-block)) (save-buffer))'
```
