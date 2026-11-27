---
name: jod-land
description: "Step 1 of 2. Land finished work on development: the uncommitted changes in this checkout and every lane (jod/* branch) that /jod-task or /jod-fix built. Reviews each one against its plan, tests it, live-checks it, merges it into development, runs the full suites once and pushes. This is where work gets tested. Never touches main."
disable-model-invocation: true
---

# /jod-land

Options: from the request (slugs = land only those lanes; `no-push` = merge but don't push)

Step 1 of 2: `/jod-land` keeps `development` reviewed and green; `/jod-ship` (step 2) is the only thing that releases it to `main`. No PRs. `/jod-task` and `/jod-fix` only build: **the review, the tests, the live check and the merge all happen here.** The branch names (defaults `development` and `main`), commit style and never-stage list come from `.claude/jod.md`; lanes and runners from [lanes.md](../jod-engineering/references/lanes.md).

## Context
- Branch: run `git branch --show-current`
- vs origin: run `git status -sb | head -1`
- Changes: run `git status --short || true`
- Lanes: run `git branch --list 'jod/*' 2>/dev/null || true`
- Plans: run `ls .claude/plans 2>/dev/null || echo "none"`
- Left running by jod: run `cat ~/.jod/processes.json 2>/dev/null || echo "none"`

## 1. Start
- **Sweep** leftover processes ([processes.md](../jod-engineering/references/processes.md) §3).
- **Be in the main checkout, on `development`.**
  - **On `main`:** never commit there. Move uncommitted work with `git stash`, `git checkout development`, `git stash pop`. If `development` doesn't exist yet, ask, then create it from `main` (`git checkout -b development main && git push -u origin development`).
  - **On another branch** (a spike the user made by hand): commit its work there as in §2, then merge it into `development` like a lane (§3, steps 4–5).
  - Run `git pull --ff-only`.
- **Find the work:**
  - **In place:** uncommitted changes in this checkout (quick tasks and fixes, the user's own edits), except files a `blocked` in-place plan names (a quick fix that failed twice): leave those for it.
  - **Lanes ready to land:** plans in `.claude/plans/` with `status: built` whose branch exists (only the slugs given, if any), oldest first.
  - **Not ready:** lanes `planned`, `building` or `blocked`: list them in the report, don't touch them. A `jod/*` branch with no plan: ask.
  - **Nothing:** say "nothing to land; ready for a new task or `/jod-ship`" and stop.

## 2. In-place work
1. **Know the change.** Read the full diff (`git diff`, plus `git status` for new files) and group it into logical units, one per feature or fix. Changes you didn't make or plan (another session's work, accidental edits): list them and ask before including them.
2. **Review** with [review.md](../jod-engineering/references/review.md) against its plan (the plan file, or the one in this conversation), with the doubt pass for its risky decisions ([phases/doubt.md](phases/doubt.md)). Fix what's real, with a regression test per bug; skip the rest with a one-line reason.
3. **Test** ([phases/test.md](phases/test.md)) and **live check** if a user sees it ([phases/check.md](phases/check.md)).
4. **Overwrite check:** `git diff --numstat`. A file with big deletions and few additions may have been rewritten, not edited (tests especially): compare with `git show HEAD:<file>` and restore anything lost.
5. **Stage explicitly** (never `git add -A` or `git add .`). Never stage env files (except examples), secrets, worktrees, scratch or debug files, build output, or anything on the profile's never-stage list. Glance at the staged diff for secrets.
6. **Commit** in the logical groups, in the repo's style (`git log --oneline -15`), with a short bullet body of what and why (use a heredoc). A refactor or rename goes in its own commit, before the feature; tests go with the logic they cover; never a commit that doesn't build.

## 3. Each lane, one at a time
Lanes are tested one after another, never in parallel: each test run is real load on the user's machine. Reviews may overlap with them (§3.2).

Note the landing point first: `git rev-parse HEAD` on `development`, after §2.

1. **Catch up.** Record the lane's own tip in its plan first (`tip: <git rev-parse <branch>>`), then, in the lane's worktree, `git merge development` (it now holds the lanes landed before this one). Resolve trivial conflicts; anything beyond trivial, stop and ask. The recorded tip is what lets §4 take a lane back out cleanly.
2. **Review** the lane's diff, `development...<branch>`, against its plan with [review.md](../jod-engineering/references/review.md), by a reviewer that didn't build it, started the runner's way ([runner-orca.md](../jod-engineering/references/runner-orca.md), [runner-local.md](../jod-engineering/references/runner-local.md)). Steps the plan tags risky also get the doubt pass ([phases/doubt.md](phases/doubt.md)). With several lanes, start the next lane's review while this one tests, up to the profile's `Parallel tasks`.
   - **Fixes go back to the lane:** the lane's builder (resumed the runner's way) or you, in the lane's worktree, each with a regression test, committed on the lane branch as `fix(scope): …`.
3. **Test** in the lane's worktree ([phases/test.md](phases/test.md)) on the files the lane changed (`git diff --name-only development...<branch>`), then the **overwrite check** on `git diff --numstat development...<branch>`, then the **live check** for steps the plan tags user-visible ([phases/check.md](phases/check.md) says where: the lane's worktree when jod may start dev servers, otherwise right after the merge in step 4).
   - **Red that won't go green** in two rounds: set the plan's `status: blocked` with what failed, leave the lane unmerged, and go on to the next lane.
4. **Merge** it into `development` in the main checkout: `git merge --no-ff <branch> -m "Merge <branch>: <plan title>"`. A live check that runs after the merge and fails undoes just this merge (`git reset --keep HEAD^`, which leaves the lane branch as it was) and sends the lane back.
5. Set the plan's `status: landed`.

## 4. The full gate for what landed
Once, after the last merge, in the main checkout ([verify.md](../jod-engineering/references/verify.md) "Per change", heavy-run lock held), for the packages touched since the landing point (`git diff --name-only <landing point>..HEAD`): the full suites of every touched package, plus the typecheck and build of every touched app, with exact counts. Lint only the changed files, without auto-fix.
- **Green:** go on.
- **Red:** find the lane that broke it (the failing tests' files, or `git bisect` over the merge commits since the landing point). Undo the lane merges with `git reset --keep <landing point>`. Set the culprit's plan to `status: blocked` with the failure. Every lane landed after the culprit caught up with a `development` that held it, so reset each of those branches to the `tip` recorded in its plan (in its worktree: `git reset --keep <tip>`), then land them again from §3.1 without the culprit, and re-run the gate. **Never push red.**

## 5. Push and clean up
- Push `development` unless `no-push`. Never force-push, never open a PR. **Never touch `main` here.**
- For every landed lane: stop anything registered for its worktree ([processes.md](../jod-engineering/references/processes.md) §2), remove its worktree and branch the runner's way, then delete its plan.
- **Waiting lanes:** if plans are `planned` (they waited for a free slot), open the oldest now ([lanes.md](../jod-engineering/references/lanes.md) §4, steps 3–4), up to `Parallel tasks`.
- Delete in-place plans whose work is now committed, and `.claude/plans/` if it's empty.
- Every process you started is stopped ([processes.md](../jod-engineering/references/processes.md) §2).

## Report
Report as a land log ([report.md](../jod-engineering/references/report.md) → `/jod-land`):
- **Landed:** a table of lane (or "in place") · commits · review (fixed / open) · checks (exact counts) · live check.
- **Fixes:** the incident note of each fix lane ([report.md](../jod-engineering/references/report.md) → `/jod-fix`).
- **Not landed:** each lane left `building` or `blocked`, and why.
- **Left alone:** uncommitted changes that aren't yours.
- **Processes:** `0 left running`, or what is and why.
- **Cleanup:** the cleanup reminder line, if cleanup is due ([cleanup](../jod-cleanup/SKILL.md) §5).
- **Next:** `/jod-ship`, with the number of commits waiting (`git log --oneline main..development`).
