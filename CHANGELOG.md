# Changelog

## 2.4.1
- **Releases no longer build Docker images, whatever an old profile says.** jod stopped using Docker for releases in 2.2, but profiles written before that could still tell it to (`docker compose -p jod-ship-check up --build`), and every release left its images behind. Ship and hotfix now ignore those lines and start the built app directly. Databases you already run in Docker are still used.
- **`/jod:init refresh` removes those lines** from the profile and lists each one.
- **Installers:** the old `/jod-status` command file is removed too, and the OpenCode plugin file no longer trips a project's own formatter or linter.
- **After updating:** nothing to do. To clear images left by older releases: `docker images "jod-*"`, then `docker rmi` the ones listed.

## 2.4.0
- **Forgot to type `/jod:task`? It starts anyway.** In a repo with a jod profile, a plain request for a code change ("add a logout button") starts the task workflow and says so in one line. A clear bug report follows the `/jod:fix` steps. Questions, reviews and follow-ups are answered as usual.
  - **It asks before landing.** You typed a request, not a command, so nothing is committed or pushed without your yes. A typed `/jod:task` still lands small and normal work by itself.
  - **How:** Claude may now start `task` itself, and a small hook (Claude Code only) reminds it on each message. Claude still decides, so it can miss one; type the command when it matters. Land, ship, hotfix and cleanup still start only when you type them.
  - **Turn it off** with `Auto task: off` in `.claude/jod.md`, or say "no jod" for one request.
- **Fixed: landing could stop after your "yes".** Claude sometimes tried to start `/jod:land` as a command, which only you can do, and gave up. Task, fix, ship, hotfix and cleanup now open land's steps and follow them.
- **The same command names in OpenCode and Gemini CLI:** `/jod:task` instead of `/jod-task`. OpenCode gets them from one small plugin file, Gemini CLI from its own command files. Codex, Cursor and other tools still list the skills as `jod-task`, because the skill format doesn't allow a colon.
- **After updating:** in Claude Code, nothing to do; it is on by default, and `/jod:init refresh` adds the `Auto task` line. For OpenCode and Gemini CLI, rerun the installer; it removes the old `/jod-task` command files from that location.

## 2.3.0
Small work now takes one command, and the guides are shorter.
- **Tasks and fixes land themselves, by risk.** `/jod:task` and `/jod:fix` pick one of three paths:
  - **quick** (about 3 files, one layer): built, checked, tested and pushed to `development` without a question;
  - **standard:** a plan, a fresh reviewer, then the same;
  - **risky** (money, login, permissions, data, migrations, public API): always waits for your OK on the plan and again before landing.

  A task that grows moves up a path. Only that task's files land; your other edits and branches stay as they are.
  **To keep the old behaviour,** set `Landing: always ask` in the profile, or add `no-land` to a command. Do this if pushing `development` deploys somewhere.
- **One script for the fixed steps.** `jod.sh` (plain `sh`, no dependencies) handles the separate build folder, reusing passed checks, the lock, and stopping processes. Those were long written instructions before. It has its own tests, run in CI.
- **The build folder moved** to `~/.jod/gate/<repo>`, where the system doesn't clean it up. Building the same commit twice is skipped too, so a ship right after a land starts sooner. A `jod-gate-<repo>` folder left in your temp folder by 2.2 can go: `git worktree remove --force <path>`.
- **Shorter guides.** Each report example is its own small file, and each command reads only what its step needs.
- **A nudge to release.** When 3 changes or a day's work are waiting, the land report ends with one line suggesting `/jod:ship`. It never starts one.
- **After updating:** run `/jod:init refresh` in each repo to add the `Landing` line.

## 2.2.0
Shipping took too long and sent people round the fix → land → ship loop. Now it is one run.
- **Findings are fixed inside `/jod:ship`.** Each fix gets a test and a review of its own diff, and only the checks it affects run again, for up to two rounds. Ship stops only for a product decision, a new dependency, a one-way data change, unfinished feature work, or something still red. Before, anything over 20 lines or near auth, money or data blocked the release.
- **Tests run once.** `/jod:land` records what passed and on which commit (`gate.json` in the shared git dir); ship reuses it and re-runs only packages that changed since.
- **Builds no longer disturb a running dev app.** Full suites and production builds, in land as well as ship and hotfix, run in a separate gate folder (`<temp>/jod-gate-<repo>`) with its own dependencies, ports and databases. It is kept between runs, so the install is skipped unless the lockfile changed.
- **No Docker.** The production check starts the built app directly. Dockerfiles, compose files and manifests are read, not run, and the image is reported as "not built here".
- **Review in proportion.** A single, low-risk, already reviewed change gets only the deploy audit. Several changes, or any high-risk file, still get a fresh cross-change review. The throwaway `jod/ship-read/*` branch is gone.
- **No cleanup in the middle of a release.** The `release` scope of `/jod:cleanup` is removed; leftovers found by the review are still fixed.
- **A check this machine can't run is asked about once,** then remembered in the profile's `Not checked locally` line and listed in every report.
- **A look at the live site.** When pushing `main` deploys and the profile has a live URL, ship waits for the deploy, requests the health URL and the changed areas read-only, and offers a rollback if they're broken.
- **After updating:** run `/jod:init refresh` in each repo to add the `Live` and `Not checked locally` lines and a start command without Docker.

## 2.1.1
- **No more dead ends.** `/jod:ship` pushes `development` itself when it is only ahead instead of stopping, and `/jod:hotfix` and `/jod:cleanup` run the land workflow on uncommitted changes instead of asking you to. A failed push is retried once, then reported with the one command to rerun.

## 2.1.0
- **`/jod:hotfix`.** Fixes something already broken in production without shipping what waits on `development`: branch `jod/hotfix/<slug>` from `main`, hotfix-sized only (small, no dependency, migration, schema, env or infra change, reproduces on `main`), failing test first, fresh review, deploy audit, full gate and production check on the exact result; merge into `main` only after a yes; then `main` is merged back into `development` in the same run, tested and pushed, and the branch is deleted. Rollback is `git revert -m 1`, never a reset or force-push. `/jod:ship` offers it when it blocks on a small issue that is already live; `/jod:land` leaves an unfinished `jod/hotfix/*` branch alone.
- **`/jod:ship` lands pending work first.** Uncommitted changes, other branches or unlanded lanes no longer stop it: it runs the land workflow to the end, then ships. Blocked work or a red gate stops the release.
- **A minimal profile that never grows.** The `.claude/jod.md` template is about 30 lines (was 115), capped at 100 for any repo: how we work, stack, surfaces, verify commands, branches, production, local environment, rules. Only `/jod:init` writes it. Gone: the Agents, Architecture, Conventions, Reference implementations, Cleanup and Gotchas sections, and every place `/jod:task`, `/jod:fix`, `/jod:cleanup` proposed adding to it. Cleanup no longer records a date or Keep list, so its reminders are removed too; init asks one round of questions instead of two, with no pattern or cleanup-cadence questions. `/jod:init refresh` drops the retired sections.
- **No PRs, branches deleted once merged** are now written into the branch rules.

## 2.0.6
- **Basic git commands only.** The instructions use the commands from the [git guide](https://rogerdudler.github.io/git-guide/) (`status`, `add`, `commit`, `log`, `diff`, `branch`, `checkout`, `merge`, `pull`, `push`). `stash`, `switch`, `fetch`, `show` and `rev-list`/`rev-parse` counting are gone (`checkout` carries edits across; `log` counts and reads shas). Other commands are a short, named list, used only when no basic one works: `worktree` (batch lanes, ship checkout), `reset --keep`, `bisect`, `branch -D` (throwaway or dropped branches), `rev-parse --git-common-dir`, `blame`. Listed in `branches.md` §5; anything else asks first.

## 2.0.5
- **`/jod:cleanup` lands its own work.** After removing, it runs the land workflow to the end (review, tests, one commit per kind, merge, push, branch cleanup), so no second command. It skips this when nothing changed, and in the `release` scope that `/jod:ship` runs.

## 2.0.4
- **`/jod:land` leaves only `development` and `main`.** Everything done gets reviewed and merged into `development`, however it was made: uncommitted edits in any worktree (no more 'include these paths?' question), unpushed direct commits, direct commits on `main`, and every other branch, `jod/*` or not, planned or not. Merged branches are deleted locally and on origin. The only exceptions: files that must never be committed (secrets, env, scratch, build output), blocked work you choose to keep, and branches with unrelated history or kept by the profile. Blocked work and dropping anything still ask first.

## 2.0.3
- **Real `/jod-*` commands for OpenCode (and Orca's `opencode2` agent).** OpenCode registers `commands/*.md` as slash commands, not `SKILL.md` files, so a command typed into a chat was plain text and the model often improvised a short version of the workflow instead of running it. `scripts/build-portable.mjs` now generates `portable/commands/jod-*.md` whose body is the full skill (plus a note for its linked files), and `install.sh` / `install.ps1` install them for the `opencode` target, with `--commands-only` / `-CommandsOnly` for repos that already have project-local skills. **Prefer `--project opencode`:** the commands travel with the repo and its worktrees instead of the home config folder; project commands take precedence over global ones. Old jod stubs in the project's legacy singular `command/` folder are removed so they cannot shadow the new commands. Pick the command from the `/` menu rather than typing the name as text.

## 2.0.2
- **One explicit branch map.** `engineering/references/branches.md` lists every branch (`development`, `main`, `jod/<type>/<slug>` lanes, the throwaway `jod/ship-read/*`, detached release checkouts), which command creates and deletes each one, who commits where per step, the hard rules, and how to read the state. Linked from task, fix, land, ship, status, the engineering guide and the README.
- **Branches are for batches only.** A single `/jod:task` or `/jod:fix` now works in place on `development` (never `main`) — no lane branch, worktree or builder — and leaves the change uncommitted for `/jod:land`. A lane (`jod/<type>/<slug>`) opens per task only when several tasks arrive together. Size decides plan depth, not branching.
- **`/jod:land` lands the whole batch.** It waits for the batch's builders, opens lanes that waited for a slot, and lands all pending lanes plus in-place work into `development` in one run, with one full gate before the push.
- **`/jod:task` no longer asks how to run a plan.** After plan approval, every step runs back to back; the "run all steps or step by step" question and step-by-step mode are gone. Plan approval still follows the profile.
- **Land and ship decisions are now explicit.** Every ask has a verbatim prompt and stops for the answer (silence is not a yes); 'trivial conflict', 'real finding', the overwrite-check trigger, ship's 'small fix vs BLOCK' rule and the docs-only skip of the release review have concrete definitions instead of judgment calls.
- **Weakened tests now fire the drift alarm during the build.** After each step the builder reads the diff of touched test files, not just `git diff --stat`: a deleted case, loosened assertion, `.skip`/`.only`, or a mock of the code under test stops the step for a decision. Previously these were only caught by review and `/jod:land`'s overwrite check.
- **The heavy-run lock is per repo, not per machine.** It lives in the repo's shared git dir, so every worktree of that project serializes its full suites and gate, while other projects on the same machine can run theirs at the same time under the half-core cap. `/jod:status` reports this repo's owner.
- **Land cleans up branches.** After landing, it sweeps fully merged `jod/*` branches and stale `jod/ship-read/*` branches with their worktrees, and deletes an unplanned branch only on an explicit 'drop'. The branch map and `/jod-land` document the same sweep.
- **Work first; land and ship only when due.** A task report offers another task and calls `/jod:land` only once its work is built and nothing else is building or planned. `/jod:land` hunts down uncommitted work on `development` and any `jod/*` branch with commits (asking before touching an unplanned branch, with land recommended), then ends by asking what to work on next. `/jod:ship` counts the commits ahead of `main`, stops at zero before any check or merge, and is never offered unprompted. The portable `/jod-task`, `/jod-land` and `/jod-ship` follow the same rules.

## 2.0.1
Fixes from running `/jod:ship` end to end under Orca, on a throwaway API with a production start, a local remote and three seeded release problems.

**What happened:**
- **First run:** both read-only checks, as Orca workers, found the unvalidated money input, the silent env fallback and the debug log; the release cleanup removed the log. The input validation is a risk-surface fix, so ship blocked.
- **The fix:** went through `/jod:fix` in a lane built by an Orca builder. `/jod:land` reviewed it (the reviewer caught that the profile's start commands lacked the newly required env var), live-checked it from the lane and merged it.
- **Second run:** clean checks, then the gate and production check in one clean checkout with one install, then the release merge into `main`.

**Fixes:**
- **Ship's read-only checkout under Orca:** create it with `orca worktree create --base-branch <pinned sha> --branch jod/ship-read/<sha>`. Orca only starts workers in workspaces it knows, and a plain `git worktree add` checkout may not be one yet (`selector_not_found`). Remove it with `--force` and delete the throwaway branch.
- **Release workers before removing their checkout** (`orca orchestration worker-release`): a finished worker's terminal stays open, and on Windows it keeps the folder locked ("Permission denied"). Applies to ship's checks and to lanes (builder and reviewer).
- **The jod profile is a surface** in the impact map: a change that alters how the app starts or is checked (a newly required env var) must update the profile's commands. A lane reports it; the main session edits the profile.
- **Production check on Windows:** there is no SIGTERM, so a clean shutdown is reported as not verified (or checked in WSL, a container or CI).

## 2.0.0
The 2.0 workflow is complete: tasks and fixes build in parallel lanes, `/jod:land` reviews, tests and merges them, `/jod:ship` releases. See "Upgrading from 1.x" in the README; `/jod:init refresh` upgrades a profile.
- **`/jod:ship`:**
  - **In parallel:** the release review and the deploy audit only read, so they run side by side (Orca workers or subagents, preferably a different agent from the builder) while you do the release cleanup.
  - **Findings:** a small real fix goes on `development` with a regression test; anything bigger is a BLOCK that goes through `/jod:fix` and `/jod:land`.
  - **One clean checkout:** the gate runs once, there, with one frozen install: typecheck, every suite (workers capped), production builds, lint, then the production check from the same build. 1.x installed twice, once for the gate and once for the production check.
  - **Afterwards:** the gate holds the heavy-run lock, and the checkout and everything it started are removed.
- **`orca.yaml`** (`runner-orca.md`): `/jod:init` offers to write one, on a yes:
  - `scripts.setup` copies the env files from `$ORCA_ROOT_PATH` and installs;
  - `scripts.archive` stops what a worktree started (e.g. `docker compose -p "$ORCA_WORKSPACE_NAME" down`);
  - `worktree.sharedDirectories` shares `node_modules` into lanes instead of installing in each. A lane that changes dependencies replaces the shared link with its own install first.
- **Models per role:** the profile's `Builder agent` and `Reviewer agent` may name a model and effort. Orca workers get `--model`/`--effort`, subagents the tool's model option; otherwise each agent's default.
- **`/jod:init refresh` upgrades 1.x profiles:**
  - adds runner, agents, `Parallel tasks` and the worktree setup;
  - replaces watch-mode commands and caps test workers;
  - updates old command names;
  - turns old plans into lanes (`fix-<slug>.md` becomes `<slug>.md` with `kind: fix`) or offers to land them in place;
  - suggests `.claude/worktrees/` for `.gitignore`.
- **No Orca task graph for ship:** parallel workers that wake the main session cover it, as in land.
- **Eval:** `init-refresh-upgrades-1x-profile`.
- The aliases `/jod:setup` and `/jod:commit` stay until 2.1.

## 1.16.0
Parallel reviews in `/jod:land`, and `/jod:status`. Tested live under Orca: two lanes, two reviewers started together; the reviewer caught a planted money bug (fractional cents), the fix landed on its lane with a failing-first test, a README conflict between the lanes was resolved at catch-up, and the full suite ran once after both merges.
- **Reviews first, in parallel** (`land/phases/review.md`): `/jod:land` starts a reviewer for every ready lane at once (up to `Parallel tasks`) before testing any. With Orca they're workers, preferably a different agent from the builder (the profile's `Reviewer agent`); with subagents, fresh read-only subagents; inline, the session itself. Each gets the same read-only brief (the lane diff against its plan, the doubt pass for risky steps) and returns findings with `path:line` and confidence. Real findings (≥80, confirmed in the code) go back to the lane with a regression test; two rounds of them block the lane. The tests and merges still go one lane at a time.
- **`/jod:status`** (new): every lane at a glance (status, steps, commits ahead, whether its builder is live, its status comment), what needs the user (blocked questions, stalled builders, overlapping fences, orphan branches, worktrees and plans), and the machine (processes jod left running, the heavy-run lock). Read-only; `drop <slug>` removes a lane and `stop` stops leftover processes, each after a yes.
- **The plan header records `builder:`** (the Orca dispatch id, a subagent, or inline), so land can send review fixes to the lane's builder and status can tell whether it's still running.
- **No separate integration branch:** land already merges into the local `development`, pushes only after a green full gate, and on red resets to the landing point. That's the same guarantee without a second worktree and install.
- **Evals:** `land-two-lanes-review-catches-bug` (two built lanes, one returning fractional cents: reviewed before testing, fixed on the lane, tested one at a time, merged `--no-ff`, full suite once, lanes removed) and `status-shows-lanes-and-orphans` (a built lane, a blocked lane with its question, an orphan branch; nothing changed).

## 1.15.1
Fixes from running a real lane under Orca (an Orca builder built and committed it, `/jod:land` reviewed, tested, merged and removed it) and from an independent review of 1.14–1.15.
- **Removing an Orca lane:** `orca worktree rm` needs `--run-hooks` to run the archive script and `--delete-branch` to delete the merged branch. A worktree other tools changed (a code indexer editing `.gitignore`) is refused: list those changes and force only on the user's yes. Builders stage only their step's files and never commit such changes.
- **A red full gate keeps the guilty lane out:** `/jod:land` records each lane's `tip` before catching it up with `development`. On red it resets the later lanes to their tips and lands them again without the culprit. Before, they still carried its commits.
- **Land tests what the lanes changed:** touched packages come from `git diff development...<branch>` (and `<landing point>..HEAD` for the full gate), not `git status`, which is empty for committed lane work.
- **The live check runs the lane's code:** from the lane's worktree when jod may start dev servers; otherwise right after the merge, against the user's server, and a failure undoes that one merge.
- **Builders** may edit their own plan file in the main checkout, read the profile from there (it may not be committed yet), and propose profile changes instead of making them.
- **Fix lanes resume:** fix plans use `<slug>.md` with `kind: fix`, and resuming builds them by `/jod:fix` §5. A quick fix that fails twice saves its diff in a plan and restores its files, so `/jod:land` doesn't commit the broken attempt.
- **Waiting lanes start:** when a lane is built or landed, the oldest `planned` lane opens; resuming a `planned` lane opens it first.
- **Smaller fixes:** only `/jod:task` and `/jod:fix` are barred from switching the main checkout's branch (land and ship do it with a clean tree); a lane's processes stop before its worktree is removed.

## 1.15.0
Tasks and fixes run in **lanes**: one branch and worktree each, several at once. Testing moves to `/jod:land`.
- **Lanes** (`engineering/references/lanes.md`): a standard task or fix gets its own branch, `jod/<type>/<slug>` (`feat`, `fix`, …), from `development`, in its own worktree, built by its own builder, which commits each plan step there and never pushes or merges. Quick tasks and fixes still work in place. The plan lives in the main checkout's `.claude/plans/<slug>.md` with a header (`kind`, `branch`, `status: planned → building → built → landed`, `fence`); opening a lane checks the fence against every other open lane and asks on overlap; at most `Parallel tasks` lanes build at once.
- **Runners:** `orca` (`runner-orca.md`: Orca worktrees and workers; each builder is a full agent session, Orca wakes jod when it finishes, a reviewer can be a different agent from the builder), `subagents` and `inline` (`runner-local.md`: git worktrees in `.claude/worktrees/`, a background subagent per lane, or the session itself). `/jod:init` detects it and records `Runner`, the builder and reviewer agents, and the worktree setup (env files, an offline install).
- **Only `/jod:land` tests:** builders run only the test they're writing (red, then green). `/jod:land` takes the in-place work and every ready lane, one at a time: catch up with `development`, review against the plan (a doubt pass for risky steps), related tests and typecheck, the live check, merge. Then the full suites once; if red, the lane merges are undone (`git reset --keep`, the lanes keep their commits) and the lane that broke them stays out. `test`, `check` and `doubt` moved from `task/phases/` to `land/phases/`; `/jod:task test` and `/jod:task check` are gone.
- **`/jod:fix` works like a task:** reproduce, root cause, then hunt the same bug *before* planning, so the occurrences shape the fence; then the same sizing, in place or a `jod/fix/<slug>` lane, with the regression test failing first and the revert check. Its incident note appears in the land report.
- **`/jod:init`** no longer offers a Stop hook that typechecks on every turn.
- **Evals:** the quick task and the quick fix work in place and run only focused tests; a new case, `task-standard-opens-lane`, checks the plan header, the lane branch and worktree, commits on the lane only, and the hand-over to `/jod:land`.

## 1.14.0
- **Renamed commands:** `/jod:setup` is now `/jod:init` (the word `git init` and Claude Code's `/init` use), and `/jod:commit` is now `/jod:land` (it reviews, verifies and lands work on `development`; in 2.0 it lands task branches). The old names stay as aliases that say so and run the new command, until 2.1. Portable skills follow: `jod-init`, `jod-land`.
- **Process budget** (`engineering/references/processes.md`), so jod doesn't slow the machine it runs on:
  - no watchers, and no background command without an end;
  - every dev server, container or production-like run jod starts is registered in `~/.jod/processes.json` with how to check and stop it, stopped before the report, and every report says `Processes: 0 left running` or names what's left;
  - every command sweeps the registry first and offers to stop leftovers from earlier sessions;
  - full suites, the full gate, production and image builds and e2e take a machine-wide lock (`~/.jod/heavy.lock`), so only one heavy run happens at a time across sessions, worktrees and repos;
  - test workers are capped at about half the cores; `/jod:init` records the capped commands and a `Parallel tasks` limit (default 2), and `refresh` adds the cap to existing profiles.
- **Release lint** in `scripts/build-portable.mjs` (and CI): `plugin.json`, the README version badge and the newest CHANGELOG entry must agree (the badge had drifted to 1.11.2), and renamed commands may appear only in the CHANGELOG and their alias skills.
- **Evals:** task, fix and engineering cases check that no watcher was started and nothing was left running; the init case checks the capped test command and the `Parallel tasks` line.

## 1.13.1
- **No background watchers:** 1.13 started a watch-mode typecheck (`tsc --watch`, `cargo watch`) in the background per package. Nothing reliably stopped it, so watchers piled up across tasks, packages and fresh sessions and recompiled on every save, checkout and install, pegging developers' CPUs. `verify.md` now runs the incremental typecheck once per step and forbids watch-mode processes; setup records only incremental commands, and `/jod:setup refresh` replaces watch commands in existing profiles. To clean up a machine now: `pkill -f "tsc.*--watch"` (Windows: `Get-CimInstance Win32_Process | ? CommandLine -match 'tsc.*--watch' | % { Stop-Process -Id $_.ProcessId }`).

## 1.13.0
Faster `/jod:task`, from measuring three real sessions (where the time went: test runs, scripted edits, full typechecks, browser clicking, rebuilds) and from how superpowers, compound-engineering, BMAD and gstack keep their loops fast.
- **Quick lane:** `/jod:task` sizes the task once, up front. About 3 files, one code layer and no risk surface (schema, contract, permissions, money, auth, deleting data) gets a 3-line plan, no question, no plan file, no impact table, one related-tests run and a short done report. It escalates to the full loop the moment it grows. Proof stays: a test that failed first, and a run you saw pass.
- **Edits through the edit tool:** "keep the file's line endings" had Claude writing python/sed edit scripts in the shell (~18 s and often a permission prompt each, against ~3 s). Edit keeps line endings, so the rule now says to use it.
- **Related tests, not folders:** a step runs the runner's related mode (`jest --findRelatedTests`, `vitest related`, …) instead of whole module folders.
- **Typecheck fast** (`verify.md`): once per step, not per edit; watch mode in the background when the tool allows it, otherwise incremental. Builds and codegen re-run only when their sources changed.
- **Cheapest live check:** a request or script for API, CLI and data changes; for UI, a scripted browser run of the flow rather than exploratory clicking.
- **Fewer questions:** a plan question must change what gets built; reversible details are decided and listed under "Decided" for the user to overrule.
- **Setup** records each package's related-tests command and its watch or incremental typecheck in the profile.

## 1.12.0
- **Standard skill layout:** `engineering`'s guides move to `skills/engineering/references/`, and setup's profile template to `skills/setup/assets/template.md`. Links in every skill, the README and `portable/` follow.
- **`engineering` description:** it now opens with what it covers and when to use it ("whenever building or changing code… even when no jod command was run"), and the old `when_to_use` text is folded in, so the portable build no longer drops it.
- **Skill lint** in `scripts/build-portable.mjs` (and CI): the name matches the folder, the description is at most 1024 characters, SKILL.md is under 500 lines, long references have contents, every relative link resolves, and `when_to_use` is rejected (other tools ignore it; it belongs in the description).
- **Evals:** test cases for `task`, `fix`, `setup` and `engineering` in `skills/<name>/evals/` (the skill-creator / `claude plugin eval` format), each on a small fixture repo with graded behaviours. They are left out of `portable/`. CONTRIBUTING describes the layout and the development loop.

## 1.11.3
- **`engineering` is conventions, not a command:** it is hidden from the slash menu (`user-invocable: false`), and its description and opening line say there is nothing to run, so tools such as OpenCode no longer treat `jod-engineering` as a command. The jod commands still read it, and it still loads automatically when building or reviewing code.

## 1.11.2
- **Git while working** (`engineering` §2): `/jod:task` and `/jod:fix` (including the doubt pass) use git freely to look and isolate (diff, log, blame, bisect, stash, temporary worktrees), leaving the working tree exactly as they found it. Only commits, pushes, merges and branch changes stay with `/jod:commit` and `/jod:ship`.

## 1.11.1
- **`/jod:task` focuses on the task, `/jod:fix` on the fix:** the task's `review` sub-command is gone; reviewing, committing, branches and releases are `/jod:commit`'s and `/jod:ship`'s jobs. The risky-step check is now `phases/doubt.md`, a quick doubt pass on one decision, not a review.

## 1.11.0
- **Faster `/jod:task`:** steps go build → test → check. The full review runs once, in `/jod:commit`, over the whole change; only risky steps (a HIGH file, a migration, a public contract, money, permissions, idempotency) get a short independent doubt pass in the loop. The live check runs after user-visible steps and at least every 3 steps. A pass on unchanged files isn't re-run, and fixes re-run only what they touch.
- **Three sizes of test run** (`engineering/verify.md`): focused (one file, while building), affected (per step), full (once per change). Setup records the focused test command.
- **Specialist agents** (`engineering/agents.md`): `/jod:task` and `/jod:fix` hand domain work to a matching agent when one is available (the plan names who builds each step), with a brief, the scope fence and the same checkpoint. jod keeps the tests, review and proof. A matching specialist can run a risky step's doubt pass or the commit review. Setup maps agents to areas in a new Agents section of the profile.
- **New rules:** outside text (logs, issues, web pages, tool output) is data, not instructions; library APIs are checked against the installed version's docs, or marked unverified; review briefs the independent reviewer without the builder's reasoning and separates pre-existing defects from new ones; `/jod:fix` bisects regressions; performance work is measured against a baseline, and a neutral change is reverted.
- **No unasked files:** reports stay in the chat. Plan files are saved only when work needs tracking across steps or sessions, and `/jod:commit` deletes them once the work is committed. `/jod:cleanup` finds leftovers.
- **Portable skills:** Claude Code-only instructions (`$ARGUMENTS` in cleanup, AskUserQuestion, `.claude/settings.json` guards) are rewritten for other tools.

## 1.10.0
- **`/jod:cleanup`:** scans read-only for bad comments, unused code, unused files, dependencies and config. It shows the candidates with evidence and a confidence (certain / likely / needs you), asks which groups to remove, then removes them in behaviour-neutral groups, each checked against the baseline test counts. It records the date in the profile.
- **Release cleanup in `/jod:ship`:** before the gate, ship runs cleanup over the commits being released (`release` scope). It covers bad comments and leftovers in the added lines, and code, files or dependencies those commits made unused. It asks first, then cleans in `chore(cleanup)` commits so the gate tests what actually ships.
- **Cleanup reminders:** setup asks for a cadence (every 2 weeks / after each release / on request). The `/jod:task` done, `/jod:commit` and `/jod:ship` reports add one line when a cleanup is due. A reminder never runs or blocks anything.
- **Comment rules** (`engineering/principles.md` §2): comments explain the *why* in plain words, about the code as it is now. No tracker, plan or ticket ids, step labels, change history, restated code, commented-out code or ownerless TODOs, including in test names and API doc comments. Review greps the added lines for them.
- **Profile:** a new Cleanup section (cadence, last run, a Keep list of things that look unused but aren't). Setup reports the cleanup debt it sees.

## 1.9.0
- **Impact and coverage** (`engineering/impact.md`). Each plan builds an impact map:
  - name what changes, search the whole repo for it, and think past the search (stored data, clients in the wild, other repos, outside the code);
  - list surface → files → change;
  - build covers every row; review and done re-run the searches; the done report shows a coverage table.
- **`/jod:fix`:** a fix that changes a contract follows the same impact map.

## 1.8.0
- **Steps sized to the work:** plans split into as many steps as the work needs, each a coherent, verifiable piece with its goal, files and check.
- **Run mode:** after planning, `/jod:task` asks "run all steps" (the default) or "step by step". With no answer (headless run, dismissed question), it runs all steps. Each step goes build → test → review → check, with a numbered status line.

## 1.7.0
- **Clear, purpose-fit reports** (`engineering/report.md`). Each command reports in the shape that fits its job:
  - `/jod:fix`: an incident note;
  - `/jod:ship`: a release verdict and runbook;
  - `/jod:commit`: a commit log;
  - `/jod:setup`: a profile summary;
  - `/jod:task` done: a feature summary;
  - each `/jod:task` phase: one status line.
- **Shared basics:** outcome first, exact numbers, one `Next:` line.

## 1.6.0
- **One branch flow.** Work lands on `development`, and side branches merge into it via `/jod:commit`. Only `/jod:ship` touches `main`. No PRs: the `pr` release mode is gone.
- **Production check in `/jod:ship`.** It builds from a clean checkout and runs the release the way production does (direct process, Docker Compose, Kubernetes, serverless) with production-like config. It smoke-tests, checks the shutdown, then tears down. Anything it can't verify blocks the release.
- **Profile gains a "Production" section:** runtime, start command, health check, smoke requests, migrations. Setup detects these.

## 1.5.0
- **Works with other AI tools.** `portable/` holds the same skills in plain Agent Skills format (`jod-task`, `jod-fix`, …). Installers (`install.sh`, `install.ps1`) cover Codex, Cursor, OpenCode, GitHub Copilot, Gemini CLI and ZCode, globally or per project.
- **Easier to read.** The "How it works" diagram now runs top to bottom, with a line per step.
- **CI** checks that `portable/` is in sync with `skills/`.

## 1.4.0
- **Open-source release:** a new README (why, how it works, an end-to-end example), example profiles, CONTRIBUTING, issue templates.

## 1.3.1
- **Renamed** `/jod:fix-bug` to `/jod:fix`.

## 1.3.0
- **Three modes.** jod adapts to `new`, `growing` or `established` projects. The profile gains "How we work" (mode, plan approval, test timing) and "Conventions", with legacy patterns marked "don't copy".
- **Interactive setup.** `/jod:setup` scans the stack and patterns, shows what it found, then asks about mode, workflow, safety, rigor, and which pattern is current where the repo does one thing two ways.
- **Patterns.** `patterns.md` covers "no sibling yet" (new projects) and legacy patterns.

## 1.2.0
- **Clearer guides.** Each rule is defined in one place (fast path, drift alarm, "Noticed, not done"), and the stale scratchpad reference is fixed.
- **Cheaper.**
  - Guides load per phase.
  - One review agent instead of two, run only for risky or large diffs.
  - Full test suites run once.

## 1.1.0
- **Staying on track.**
  - A scope fence in each plan, a drift checkpoint after every build step, and stop-and-ask with options.
  - No rewrites; characterization tests before changing untested code; tidy-first as its own step.
- **Simplicity first.**
- **Plans survive sessions.**
  - Plans are saved in `.claude/plans/` with an appetite and a cut line.
  - A stuck session hands off and restarts instead of grinding.
- **Review** checks for drift and gamed tests.
- **Learning loop** back into the profile.
- **Releases** come with a rollback plan and a post-deploy check.

## 1.0.0
- First release:
  - `/jod:task`, `/jod:fix-bug`, `/jod:commit`, `/jod:ship`, `/jod:setup`;
  - the `engineering` skill (principles, patterns, review, verify);
  - per-repo profiles.
