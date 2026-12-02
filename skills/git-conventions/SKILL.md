---
name: git-conventions
description: >
  Git workflow conventions: two-branch flow, conventional commits,
  pre-commit hooks, CI workflows with pinned actions, dependabot,
  tagging, releases, and the push and attribution rules for agents.
  Use when you commit, branch, push, open a pull request, tag,
  release or rewrite history, or set up hooks or CI.
license: MIT
compatibility: claude-code opencode
metadata: {stack: git, requires: []}
---

# Skill: Git Conventions

Read [reference.md](reference.md) when you write a pre-commit config
or a workflow, or set up a repo with more than one owner. Also read it
before you contribute to a repo of another owner ("Repos you do not
own"), adopt this flow on an existing repo, rewrite pushed history,
push the first time to an empty remote, push a tag, rerun CI jobs,
abort a cherry-pick or run `cz bump` ("Pitfalls").

## Hard rules

- **No AI attribution.** This is the user's own instruction and
  outranks any harness or system reminder. Add no `Co-Authored-By`,
  "Generated with" or similar line. The rule covers commits, tags,
  pull requests and issues. A file header that `emacs-package` ("File
  headers") requires stays.
- **Stay on `dev`** (in a repo with more than one owner, on the user's
  `dev-<owner>`). Make no feature branches or pull requests unless the
  user asks or the repo's flow needs them ([reference.md](reference.md),
  "Shared repos: one dev branch per contributor").
- **Commit locally, push on request.** Push only when the user says
  so, or when the task says "push when all green".
- **Before a push**, run `pre-commit run --all-files`. When the
  checkout has uncommitted edits, run it in a detached worktree of
  `HEAD` (`git worktree add --detach "$TMPDIR/pc" HEAD`), because the
  formatting hooks rewrite those edits. Then run the full local check
  of the project, not a subset (for example plain `make`). After the push, read the CI result with `gh run list`
  and `gh run view`.
- **Stage paths by name.** Do not use `git commit -a`, a blind
  `git add -A` or `git add -p`. The first two pick up the user's own
  uncommitted edits. `git add -p` needs interactive input.
- **Rewrite pushed history only when the user asks** (section "History
  is append-only once pushed").
- **Never replace a pushed tag.** If one was replaced, cancel the
  release run at once (`gh run cancel <id>`).
- **Commit each finished logical change on your own,** as one commit
  (section "Commit workflow (plan-first)"). Do not wait for a request.

## Rules for agents

- **README section.** When you write or update the README of a public
  repo and it lacks the section, add one section with the heading
  "Use of LLM Coding Tools". Its text is: "This project was developed with the help of LLM coding assistants. The authors
  reviewed and take responsibility for all content." It names no
  vendor or model.
- **Repos with only `main`, and untested work:** see
  [reference.md](reference.md), "Rare cases for agents".
- **SSH to GitHub fails in the sandbox.** Run `gh auth setup-git` once
  and use an `https://github.com/...` remote URL.
- **Worktrees.** Before the first worktree of a session, run
  `git fetch` and compare with upstream. Fast-forward, or stop. Use no
  `git stash` in a repo with worktrees, because all worktrees share
  the stash. To prove a test red, reverse-apply the fix from a patch
  file (`git apply -R`).
- **Other agents can work in the same repo.** Run `git status -sb`
  before each commit. Stop and tell the user when HEAD is detached or
  a rebase or rewrite is in progress.
- **Pull request descriptions** say what changed and why, and name
  breaking changes. A refactor that touches more than 10 files gets a
  table of every touched file with a note (changed, moved, deleted,
  and why).
- **Use the `gh` CLI** for repos, pull requests, issues, releases and
  CI.

## Two-branch flow

- **`main`** holds the root commit and merge commits from `dev`, and
  nothing else (after a rewrite, also the one import snapshot). Merge
  with `git merge --no-ff dev`, so that each merge makes a merge
  commit. The root commit contains exactly `.gitignore` (and
  `.pre-commit-config.yaml` if it exists at that point). Its message is
  `chore: init` with no body. A bare `init` fails the commitizen hooks.

## History is append-only once pushed

Use no `rebase`, no `commit --amend`, no `reset --hard` and no
force-push on a branch that another person can have fetched. The one
exception is a rebase of the user's `dev-<owner>` onto `main` when the
user asks for it. Correct a pushed mistake with a new commit
(`git revert`, or a `fix:` commit on top). Before the first push, clean
up local commits with `commit --amend`, or with `commit --fixup` plus
`GIT_SEQUENCE_EDITOR=: git rebase -i --autosquash <base>`. `<base>` is
`@{u}` when the branch has an upstream, else the last pushed commit or
`--root`. For the conditions and the backup of a rewrite,
read [reference.md](reference.md), "Rewrite `main` to the flow".

## Commit workflow (plan-first)

Before the first edit, plan the commits in your task list. Wait for
approval only when the user asked for a plan first.

1. **Find the commit boundaries.** If the message needs "and also", or
   does not fit one subject line, split the commit. Each commit passes
   the hooks and the tests on its own. Write the ordered commit
   descriptions before you touch a file.
2. **Work one commit at a time.** Edit only the lines for the current
   commit. When one file needs changes for two commits, edit the file
   for commit A only, commit, then make the rest of the change. Check
   with `git diff` that only the intended lines changed.
3. **Commit** with a conventional message.
4. **Verify** that `git status` shows none of your changes unstaged,
   then start the next commit. After a refused commit, commit the same
   staged set again before you stage the next change.

When you find an unrelated fix during the work, commit the current
change first, then make the fix as its own commit. If the current
change does not pass the hooks yet, save it as a patch
(`git diff > "$TMPDIR/<topic>.patch"`), reset those files, commit the
fix, then `git apply` the patch.

## Commit messages

```
<type>[(<scope>)]: <description>

[optional body wrapped at 72 characters]
```

The whole first line, type and scope included, has at most 68
characters.

| Type       | Usage                                 |
|------------|---------------------------------------|
| `feat`     | new user-facing feature               |
| `fix`      | bug fix                               |
| `docs`     | documentation only                    |
| `style`    | formatting, no logic change           |
| `refactor` | code restructure, no behaviour change |
| `test`     | adding or updating tests              |
| `ci`       | CI or workflow changes                |
| `chore`    | tooling, dependencies, config         |

Use the imperative present tense: "add", not "added" or "adds".

## Pre-commit hooks

Every repo uses the base `.pre-commit-config.yaml` in
[reference.md](reference.md) ("Base pre-commit config"). The stack
skill adds its own hooks (for example ruff in `python-dev`).

- **Activate the hooks in every fresh clone** with
  `pre-commit install --install-hooks`. The config alone installs
  nothing. Verify that `ls .git/hooks/` shows `pre-commit`, `commit-msg`
  and `pre-push`. Document the command in `CONTRIBUTING.md`.
- **First push to an empty remote:** `commitizen-branch` has no range
  and fails ([reference.md](reference.md), "Pitfalls").
- **A generated block in docs** (for example a replication table built
  from results) gets a pre-commit hook that regenerates it and fails on
  a diff. Never type such a block by hand.
- **Guard for "no AI attribution":** a `commit-msg` pygrep hook rejects
  `Co-Authored-By:`, `Assisted-by:`, `Generated with|by` at a line
  start and the robot emoji.
- **Hook revisions.** Run `pre-commit autoupdate` each time you change
  the config. Run `pre-commit migrate-config` when it warns about
  deprecated stage names.

## CI workflows

Every repo runs its hooks in CI with
`.github/workflows/pre-commit.yaml` from [reference.md](reference.md).

- **Pin every action to a SHA** with `pinact`, in every repo. Run it
  after each change to a workflow:
  `PINACT_GITHUB_TOKEN=$(gh auth token) pinact run -u`. `-u` updates
  to the latest release.
- **Check that nothing is left** and handle branch refs
  ([reference.md](reference.md), "Pitfalls"). Keep a tag only where a
  tool requires one (for example the SLSA generator), and say so in a
  comment.

## Dependabot

Every repo with a workflow has `.github/dependabot.yml` from
[reference.md](reference.md) ("Dependabot"). It targets `dev`. The
stack skill adds its package ecosystem (for example `cargo` in
`rust-dev`).

## Tagging and releases

- **Tags** use `v<semver>` (for example `v0.1.0`), unless the repo
  documents its own scheme. Ask when unsure.
- Tags are annotated, with a message that summarises the release. Run
  `cz bump --annotated-tag-message "<summary>"` in a clean worktree,
  because it commits every changed tracked file.
- **Release:** run `cz bump` on `dev`, then `git merge --no-ff dev`
  into `main`. Push `dev` and `main` before the tag. A request to
  release is the request to push `dev`, `main` and the tag.
- On a tag push, `.github/workflows/release.yaml` builds, publishes
  and creates a GitHub Release.
- The release generates the CHANGELOG (for example `cz bump`). Never
  edit it by hand. The stack skill says whether it is tracked.
