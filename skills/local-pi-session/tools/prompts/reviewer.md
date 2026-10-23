# Reviewer prompt template

Copy, fill the `<...>`, save as the prompt file for `tools/subagent.sh`.
The diff range must be FIXED: "since the last round" lets an empty diff
buy a free CLEAN.

```
In <repo>: review the diff <A>..<B>. One task: find defects.
Ignore the build directory and the prototype directories: <dirs>.
Previous round's report: <prev-report-file or "round 1">. Items already
marked "status: fixed in <sha>" there stay fixed: verify at most, never
re-report them as new.
Write the FULL report to <report-file> — the only file you may write.
Do not edit sources, do not commit, run nothing destructive.
For each defect one block:
  ## <title>
  steps/evidence, then the line "status: open".
End the report with exactly one machine line, the last line:
open: <n>
```

Judge with `tools/subagent.sh` (exit 0 only when the audited session
says `open: 0`) — never by grepping the word CLEAN.
