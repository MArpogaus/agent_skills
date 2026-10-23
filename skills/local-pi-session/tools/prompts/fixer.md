# Fixer prompt template

Copy, fill the `<...>`, save as the prompt file for `tools/subagent.sh`.
Keep every clause: they are the guard rails, not boilerplate.

```
In <repo>: fix the finding "<title>" in <run-dir>/findings.md.
Fix ONLY if small: at most 1 file, 20 lines, and you can write a test
that fails without the fix. Run <check pipeline> before committing.
Conventional commit message, never push, never rewrite history.
Ignore the build directory and the prototype directories: <dirs>.

Then set the finding's status line (exactly one of):
- "status: fixed in <sha>" — fixed and the checks pass.
- "status: harness: <file>" — the defect is in the test harness, not
  the product: change nothing, write your analysis as extra lines in
  the finding block.
- "status: deferred: <plan or milestone>" — real but not small: write
  your analysis into the finding block.
Never leave the line "status: open".
```
