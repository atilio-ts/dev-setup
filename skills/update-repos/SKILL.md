---
name: update-repos
version: 1.0.0
description: |
  Pulls every git repo under the given folders, checks that what is installed from them is the latest
  version, and handles what is left to commit or push. Use when asked to pull, update or sync the repos of a folder.
allowed-tools:
  - Bash
  - Read
  - Edit
  - Agent
  - Skill
---

# update-repos

The work is done by the scripts in `scripts/`. They print only what needs attention, one line per repo, plus a `TOTAL` line. Never repeat by hand what a script already covers, and never read a repo that the scripts report as fine.

| Script | What it does |
|---|---|
| `run.sh [-d DAYS] <root>...` | Runs the three below in one call. Use this one by default. |
| `pull-all.sh [-a] <root>...` | `git pull --ff-only --autostash` on every repo, 8 in parallel. Probes each git server once first: repos on an unreachable one come out as `FAIL ... unreachable (VPN?)` in seconds. Skips repos with a merge, rebase or unresolved conflict in progress (`FAIL ... skipped`). If local changes clash with upstream (`STASH`), the clashing files go back to upstream, every local change stays in the stash commit named in the line, and the changes that did not clash are also left applied. `-a` also prints the `SAME` repos. |
| `installed.py [-a] <root>...` | Read-only. Finds installs that come from those repos and prints `STALE` lines with the fix command, `UNKNOWN` when the repo version can't be read, `ERROR` when a check crashed, and `SKIP` (with `-a`) when the repo declares no version. `-a` also prints `OK` and `LINK`. npm, pip, maven and plugins compare version numbers only. |
| `pending.sh [-d DAYS] <root>...` | Read-only. Repos with `dirty`, `ahead`, `no-upstream`, `ahead-other`, `local-only`, `no-remote`, `empty`, `stash` or `in-progress`, used by hand (checkout, commit, merge; pulls don't count) in the last DAYS days. |

`lib.sh` holds what the bash scripts share. Roots are folders such as `~/Projects/Github`. If the user names none or asks for all repos, pass `~/Projects/*/`. Repos are found up to 4 levels deep, nested ones included. Repo names come out as `<root folder>/<path>`.

## Steps

1. **Run** `skills/update-repos/scripts/run.sh <roots>` once from the root of this repo, with Bash. Its output is short: show it to the user as it comes. Do not run `git status` or `git log` per repo.
2. **Pull results.**
   - `UPD` and `SAME`: nothing to do.
   - `NOUP`: the branch has no upstream or the repo has no remote. Report it; never add a remote or push without being asked.
   - `FAIL`: report the error line. Look into it only if the user asks. For `unreachable (VPN?)`, give one line per server and ask the user to connect, then rerun only those roots. For `diverged`, check that the remote URL in the line belongs to that repo before proposing a rebase: a project started from a template may still point at the template.
   - `STASH`: tell the user which files clash and the stash commit. Offer to bring the clashing files back from it by hand (`git checkout <stash> -- <file>`, then merge with upstream); a full `stash pop` would clash with the changes already applied. Never drop the stash.
3. **Installed.** For each `STALE` line, run its fix command, joining them with `;` in one Bash call, then rerun `installed.py <roots>` to confirm. A `link` that is `STALE` only needs its repo pulled; if the repo is on a feature branch, say so instead of switching branches. Report `UNKNOWN` and `ERROR` lines as they are.
4. **Pending** (only repos used in the last `DAYS` days, 30 by default; the user can name others):
   - Untracked files that belong to tools (`.code-review-graphignore`, `*-progress.md`, `.cachebro/`, `graphify-out/`, editor or agent folders): add them to `.git/info/exclude`, never to `.gitignore`.
   - `dirty` with real changes: run `git diff --stat` first, and read the full diff only for repos the user wants committed. Follow the user's commit workflow: the `commit-message` skill, the `reviewer` agent on the diff, then the user's explicit OK for each commit and for each push.
   - `ahead`, `ahead-other`: ask before pushing.
   - `no-upstream`, `no-remote`, `local-only`, `empty`, `stash`, `in-progress`: report them, and change nothing unless asked.
5. **Report** once at the end. Give one line per repo that changed or needs a decision, and one line with the totals. Give the user's decisions as numbered questions in full sentences.

## Rules

- Never `reset --hard`, `clean`, force-push, delete branches or drop stashes. The scripts never do either.
- A repo on a feature branch is pulled on that branch only. Its default branch stays as it is.
- Installs from a folder that no script covers (a TV app over adb, a Firefox `user.js`, Docker images) are checked only if the user asks. Name them in the report as not checked.
- To add a new kind of install, add one `check_*` function to `installed.py` that emits `STALE`/`OK` lines with a fix command, and add it to the `checks` list in `main`. Do not add manual steps here.
- Never edit a script while `run.sh` is running: bash reads scripts as it runs them.
