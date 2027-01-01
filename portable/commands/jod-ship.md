---
description: "Step 2 of 2, and the way development gets into main. One run from start to release: lands pending work, reviews the release in proportion to its risk, fixes what it finds and carries on, reuses the checks land already passed, builds and starts the release in a separate folder (no Docker, never disturbing a running dev app), merges development into main, and checks the live site after an automatic deploy."
---

Run the /jod-ship workflow now. The complete skill instructions are included below — follow them exactly, in order. Do not improvise a shorter version, skip a phase, or reply without doing the work.

Arguments: $ARGUMENTS

**Linked files.** The instructions below link to reference and phase files relative to the folder holding `jod-ship/SKILL.md` (for example `../jod-engineering/references/principles.md` or `phases/check.md`). When a step says to read one, find the installed jod skills in one of these places and resolve the link from there:

- `.opencode/skills/`, `.agents/skills/` or `.claude/skills/` in this project
- `~/.config/opencode/skills/`, `~/.claude/skills/` or `~/.agents/skills/` globally

If your tools include a `skill` tool, calling `skill({ name: "jod-ship" })` loads the same instructions and resolves those links for you — prefer it. Read `.claude/jod.md` (the project profile) whenever the workflow says to.

---

# /jod-ship

Options: from the request (`verdict-only` = run the review and the checks, report, don't fix or merge)

**Asks:** one short question that names the decision, the options and your recommendation, then stop and wait. Silence is not a yes. Use the prompts below verbatim where given.

Step 2 of 2. `/jod-land` (step 1) reviews work and commits it to `development`; `/jod-ship` releases `development` to `main`. **This is the only place `development` goes into `main`.** The one other way in is `/jod-hotfix`, for a fix to something already broken in production. No PRs, no other branches into `main`. The branch names, how production runs, and whether pushing `main` deploys all come from `.claude/jod.md` (defaults: `development` → `main`). The full branch map is in [branches.md](../jod-engineering/references/branches.md).

**One run, no loops.** Don't send the user away to run another command and come back. Land pending work, fix findings and re-run what a fix affects, all here. Stop only for the reasons in §4 and for the release question in §6.

## Context
- Branch: run `git branch --show-current`
- Status: run `git status --short || true`
- Commits ahead of main: run `git log --oneline main..development 2>/dev/null | wc -l`
- Waiting for main: run `git log --oneline main..development 2>/dev/null | head -40 || true`
- Already passed (gate record): run `cat "$(git rev-parse --git-common-dir)/jod/gate.json" 2>/dev/null || echo "none"`
- Left running by jod: run `cat ~/.jod/processes.json 2>/dev/null || echo "none"`

## 1. Preconditions
- **Pending work lands first.** If there are uncommitted changes, another branch or worktree with commits, an unreviewed commit, or a lane that isn't landed, run [land](../jod-land/SKILL.md) yourself before anything else: read it and follow it to the end, then continue here (skip its final 'what next?' question; ship goes on). Don't ask first: running ship is the go-ahead for both. If land ends with blocked work or a red gate, stop and report: nothing ships. Land only reads `main`; it never touches it.
  - **Profile-only fast path:** if `.claude/jod.md` is the only uncommitted path (a profile edit, no code), ask **'Commit only `.claude/jod.md` as `chore(profile): <what changed>` and continue?'** and wait; on yes, commit just that file on `development`, then continue. On no, run land. Never widen this to code, plans or other files.
- **Branch:** after land you are on `development`; ship runs only there.
- **In sync:** run `git pull`, then `git status`. If `development` is only ahead of `origin/development`, push it yourself (`git push origin development`) and go on; never stop for that or tell the user to run another command. If the pull or push fails (network, SSH), retry once, then stop, quote the error and say to run `/jod-ship` again. `main` must not have commits that `development` lacks, apart from earlier release merges (`git log --no-merges development..origin/main` must be empty). If it has any, stop and report them: someone touched `main` directly (`/jod-land` reviews them into `development`).
- **Commits ahead:** count what's waiting with `git log --oneline main..development`. If it is 0, say "nothing to ship: `development` has no commits ahead of `main`" and stop before any review, gate or merge. Otherwise report the count: it is the whole release scope. A ship is due only when the user asks for it; never start one from a report's `Next:`.

## 2. Review the release
Pin what is being released: `S=$(git log -1 --format=%H development)`. Start the gate (§3) at the same time; it runs in its own folder.

**Deploy audit, always.** Do it yourself on `git diff main...$S`; skip the lines the diff doesn't touch:
- **Env vars:** are new ones in the production env example? Are they set on the server? Does each fail at startup when missing, rather than falling back? (Grep for `env.X || '…'` / `?? '…'` on secrets, auth, CORS and URLs.)
- **Dependencies:** changes, and anything imported at runtime but installed only for development.
- **Data:** migrations and backfills, their order relative to the deploy (expand → deploy → contract), and schema or index changes to existing data.
- **Users and clients:** permission or plan-limit changes for existing users; removed or renamed API fields.
- **Infrastructure:** changes to Dockerfiles, compose files, manifests or charts, ports, health checks and resources.
- **Outside code:** vendor dashboards, prices, app settings, DNS, compliance items.
- **Rollback:** how to undo this release (redeploy the previous image or commit; revert the merge). Flag anything one-way: migrations that can't be reversed, data backfills, external side effects.

Steps, not bugs (set an env var, run a migration), go into the runbook, marked **before** or **after** the deploy.

**Release review, when the release needs one.** Every change was already reviewed in `/jod-land`; this looks only for what those reviews couldn't see.
- **Skip it** when the release is one landed change (one lane merge, or one in-place feature or fix) with no HIGH file ([review.md](../jod-engineering/references/review.md) §1), or when it changes only docs, comments or config that no runtime, build or deploy step reads. Say which, in one line.
- **Run it** for everything else, and whenever you're not sure: several changes, or any HIGH file (auth, money, permissions, migrations, personal data…).
- **Who:** one fresh reviewer that didn't build the release, started the runner's way ([runner-orca.md](../jod-engineering/references/runner-orca.md), [runner-local.md](../jod-engineering/references/runner-local.md)): an Orca worker, a background subagent, or, inline, yourself. It reads the main checkout, where nothing is edited until it reports.
- **Its brief:** the range `main...$S` (the pinned sha), the profile's absolute path, "change nothing, run no builds or tests", land's list of findings already fixed or skipped with their reasons (so they don't come back), and "return findings as `path:line` · what's wrong · the failure scenario · confidence".
- **What it looks for:** cross-commit issues ([review.md](../jod-engineering/references/review.md) §4: changes that interact, leftovers, half-finished work, backfills, breaking API fields, permission changes) and [principles](../jod-engineering/references/principles.md) gaps that only show across the release (missing indexes, unscoped queries, non-idempotent writes, schema changes that break existing data).

## 3. Gate, in the gate folder
Follow [verify.md](../jod-engineering/references/verify.md): "The gate folder", "The gate record", "Full gate" and "Production check". Everything heavy runs there, one check after another, holding the heavy-run lock; the main checkout and any dev app running from it are not touched.
1. **Put `$S` in the gate folder.**
2. **Reuse what passed.** Skip each typecheck and suite with a reusable entry in the gate record; run the rest, plus e2e for changed areas and lint of the changed files. Right after a land, usually nothing is left to run here.
3. **Build** the production output of every app.
4. **Production check:** start the built release directly (no Docker), smoke-test it, stop it.

Collect every result; don't stop at the first failure. Record each pass.

## 4. Fix here, then carry on
Take the review, the audit and the gate results together.
- **Keep findings with confidence ≥ 80**; confirm each in the code yourself by opening the cited lines and tracing the failure scenario. Skip the rest with a one-line reason. Pre-existing defects are 'Noticed, not done'.
- **`verdict-only`:** list the findings and the fixes they'd need; change nothing.
- **Fix each real one on `development`,** whatever file it is in: a regression test that fails first, the smallest change, the focused test, commit `fix(scope): …`. A leftover (debug log, dead code the release orphaned) is just removed. No cleanup beyond that: it's `/jod-cleanup`'s job.
- **Review the fixes** once, on `git diff $S..development` only, with the deploy audit list. When a fix touches a HIGH file, a fresh reviewer does it, never the session that wrote it.
- **Re-run only what the fixes affect:** push `development`, set `S` to its new tip, and repeat §3. The gate record skips every check the fixes didn't touch.
- **At most two rounds** of fixing.

**Stop and ask only when:**
- the fix is a product decision: behaviour users rely on, a public contract, prices, who may do what;
- it needs a new dependency, or a migration or data change that can't be undone;
- it is really unfinished feature work, not a fix;
- a check is still red, or a real finding still open, after two rounds.

Ask **'`<finding>` needs your decision: <option a>, or <option b>? I recommend `<x>`.'** and wait, then carry on from here with the answer. If it can't be settled in this run, the verdict is BLOCK.

## 5. Verdict
A table of each check → pass, reused or fail (with counts, or the first error), then **RELEASE** or **BLOCK**.
- **Not checked:** the production check covers what this machine can run.
  - The container image ("not built here") and anything the profile lists under "Not checked locally": name them in the report and go on.
  - Anything else that couldn't run: ask **'`<what>` can't be checked on this machine: <why>. Release without it, and remember that for next time? yes / just this once / no'** and wait. On 'yes', add it to the profile's "Not checked locally" line (the one profile edit ship makes) and commit it as `chore(profile): …`. On 'no', BLOCK.
  - A check that ran and **failed** is never "not checked".
- **BLOCK:** say what's left and the decision it needs, and stop. If the problem is already live (it also reproduces on `main`), offer `/jod-hotfix`, which doesn't ship the rest of the release.

## 6. Release (on RELEASE, unless `verdict-only`)
**Release exactly what was checked:** `development` must be at the gated commit and pushed, apart from a profile-only commit from §5. If other commits arrived, take them through §2–§4 first.

If pushing `main` deploys (per the profile), show the commits, the deploy audit and the steps to do before and after the deploy, and ask **'Release to production now? yes/no'**; stop and wait — proceed only on a yes. Otherwise, running `/jod-ship` is the go-ahead.

```
git checkout main && git pull --ff-only origin main
git merge --no-ff development -m "Release: <one-line summary of what ships>"
git push origin main
git checkout development
```
- **Conflict:** abort the merge (`git merge --abort`), switch back to `development`, and report.
- **Never** force-push, open a PR, commit on `main` directly (a rollback revert in §7 is the one exception), or merge any branch other than `development` into it (`/jod-hotfix` merges its own branch).

## 7. Check it live
Only when pushing `main` deploys and the profile has a live URL. Otherwise skip it, and put the checks in the report for the user.
1. **Wait for the deploy** of the release commit with the profile's deploy status command (or the CI/host CLI the repo already uses), with a limit of about 15 minutes. Nothing to ask: check the health URL until it answers, and say "new version not confirmed".
2. **Look, don't touch:** `GET` the health URL and one page or endpoint per area changed in this release. Read-only: no sign-ins, no writes, no forms, no load.
3. **Good:** report what answered. **Deploy not finished in time:** say so; that is not a failure.
4. **Failed deploy or a broken response** (try once more first): ask **'Production looks broken after the release: <what you saw>. Roll back now (recommended), or leave it and investigate?'** and wait. If the deploy audit flagged something one-way, say so and recommend what is safe instead.
   - **Roll back**, only on that answer:
     ```
     git checkout main && git pull --ff-only origin main
     git revert -m 1 <release merge>
     git push origin main
     git checkout development && git merge main
     git revert <the revert commit>
     git push origin development
     ```
     The last revert puts the release's work back on `development`; without it, the next release would leave that work out. Then check live once more.

## Report
Report as a release verdict and runbook ([report.md](../jod-engineering/references/report.md) → `/jod-ship`):
- **Heading:** released, with the merge `hash`, rolled back, or blocked.
- **Gate:** a table of check → result with counts, which were reused and from which commit, and the production check (what was started, the smoke results).
- **Review:** who reviewed the release, or why it was skipped; findings fixed or skipped, one line each.
- **Not checked:** what this machine couldn't verify, the container image included.
- **Live:** what answered in production, or that it wasn't checked.
- **Before / after deploy:** numbered steps in order (migrations, env vars, settings).
- **Rollback:** how to undo the release, and anything one-way.
- **Verify in production:** per change, how to see it works and what a failure looks like.
- **Processes:** `0 left running`.
- **Next:** deploy (if it isn't automatic), and confirm you're back on `development`.
