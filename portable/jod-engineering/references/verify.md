# Verify

The commands come from the profile (`.claude/jod.md` → "Verify commands"). Without a profile, read the package scripts (`package.json`, `pyproject.toml`, `Makefile`, `go.mod`, `Cargo.toml`, CI workflow files) and use what CI runs.

## Run the least that proves it
- **Three sizes of test run:** use the smallest one that proves the claim you're making.
  - *focused*: one test file or test name, while writing code (the profile's focused command).
  - *related*: the tests that import the changed files, once per lane in `/jod-land`. Use the test runner's own mode, not a whole folder: `jest --findRelatedTests <files>`, `vitest related <files> --run`, `pytest <the test files for the changed modules>`, `go test` on the touched packages only, `cargo test -p <crate>`. The profile's "Related tests" command, when it has one.
  - *full*: every suite of the touched packages, once per `/jod-land` run, after the last merge, in the gate folder (below). `/jod-ship` reuses those results.

  A profile without a focused or related command (made before it had one): work it out from the test runner, and propose adding it to the profile.
- **Don't re-run a pass.** A command that passed in this session counts as evidence until a file it covers changes (check with `git status`/`git diff`). After a change, re-run only the commands that cover the changed files. The same goes for builds and codegen: rebuild only when their sources changed since the last run. Passes in the gate folder carry over between commands and sessions through the gate record (below).

## Typecheck fast
A full typecheck of a big project takes about a minute, and re-running it after every edit was the second-largest cost in real sessions. So:
- **Once per lane,** in `/jod-land`, not after each edit or step. While writing, the focused test is the feedback loop.
- **Incremental, run once and exit:** `tsc --noEmit --incremental` (or `tsc -b` for project references), `mypy` with its cache, `go vet` on the touched packages. Only the touched package, unless the change crosses packages.
- **Never a watcher** ([processes.md](processes.md) §1): no `tsc --watch`, `cargo watch`, `nodemon` or test watch mode. If the profile lists a watch command, run its one-shot form and propose fixing the profile.

Full suites, production builds and e2e are heavy runs: take this repo's lock first and cap the test workers ([processes.md](processes.md) §4–§5).

## Per change (`/jod-land`)
1. **Work out what you touched.** List the touched packages or apps from what changed: for a lane, `git diff --name-only development...<branch>`; after landing merges, `git diff --name-only <landing point>..HEAD`; for in-place work, `git status --short` and `git diff --stat`. Lane work is committed, so `git status` alone shows nothing there.
2. **Build what depends on it.** Rebuild shared or generated code first (shared packages, OpenAPI/GraphQL codegen, ORM clients) when its source changed. Never a production build of an app here: that happens in the gate folder.
3. **Check each touched package.** For each:
   - typecheck or compile (the fast way, above);
   - run the related tests.

   Run the full suite of each touched package **once**, in `/jod-land` after the last merge ([land](../../jod-land/SKILL.md) §5). Not per lane, not per step. The builders in `/jod-task` and `/jod-fix` run only the focused test.
4. **Lint only the files you changed**, without auto-fix. Fix only the errors on lines you changed; errors on other lines were already there. **Baseline lint noise:** if the same rule also fires on unchanged sibling files, skip it with a one-line reason (`baseline lint noise: <rule>`) instead of fixing it — matching the surrounding style on new lines is not drift.
5. **On failure, fix the cause, not the test.** Change a test only when it encodes behaviour the change intentionally replaces, and say so.

## The gate folder
Production builds and full suites never run in the main checkout: a build there overwrites the output (`.next`, `dist`, generated clients) a running dev app is serving. They run in one separate folder per repo, used by `/jod-land`, `/jod-ship` and `/jod-hotfix`.
- **Where:** a detached worktree at `<system temp>/jod-gate-<repo name>`. Its path is the `folder` in the gate record (below). If that name is taken by another repo, add a short suffix.
- **First use:** `git worktree prune`, then `git worktree add --detach <folder> <commit>`, then the frozen install.
- **Every later use:** confirm in `git worktree list` that the folder is this repo's gate folder and not the main checkout, then run these in it. `git clean` is allowed here and nowhere else:
  ```
  git -C <folder> checkout --detach --force <commit>
  git -C <folder> clean -fdx -e node_modules -e .venv
  ```
  That leaves the exact commit plus the installed dependencies, so files missing from git still fail the build. Run the frozen install again only if a lockfile, manifest or the toolchain version changed since the last install (`installed` in the record), or the last one failed.
- **Its own everything:** its own dependencies (never `node_modules` shared or linked from the main checkout), free ports (never the dev app's), and throwaway databases (never the dev one). Copy in only the env files the tests need (the profile's worktree setup line).
- **Hold the heavy-run lock** ([processes.md](processes.md) §4) from the checkout until the last check ends.
- **It stays** between runs, clean and with no branch, so the next gate skips the install. It is not a lane, an orphan or leftover work. To free the space: `git worktree remove --force <folder>`.

## The gate record
What has passed, so the next command doesn't run it again. It lives in the shared git dir, `$(git rev-parse --git-common-dir)/jod/gate.json`, and is never committed:
```json
{ "folder": "<gate folder>", "installed": "<sha of the last good install>",
  "checks": [ { "check": "tests", "package": "api", "command": "<exact command>", "sha": "<commit it ran on>", "result": "312 passed", "at": "<ISO time>" } ] }
```
- **Write** an entry only for a check you saw pass in the gate folder, on a commit. A failure removes that check's entry.
- **Reuse** an entry when its command is still the profile's, its `sha` is an ancestor of the commit being gated, and nothing it covers changed: `git diff --name-only <sha> <commit>` shows no file in that package, in a package it depends on, or in the shared root files (lockfile, root manifest, toolchain version, shared config, CI). Not sure what a file affects: run the check.
- **Report it as reused:** `312 passed (reused, a1b2c3d)`. No record, or an unreadable one: run everything.

## Full gate (`/jod-land`, `/jod-ship`, `/jod-hotfix`)
In the gate folder. Run every check that has no reusable entry and collect the results; don't stop at the first failure:
- **Frozen install,** when the gate folder needs one.
- **Typecheck,** then **all test suites,** with exact counts.
- **Production builds.** They catch errors the typecheck and dev server miss: server/client boundaries, prerender, bundling. The folder is cleaned on each use, so a reused pass leaves no output: `/jod-ship` always builds the apps it is about to start.
- **e2e** for the areas changed since the release branch, if the project has it.
- **Lint** of the changed files.

**Scope:** `/jod-land` covers the packages it touched and the ones that depend on them; `/jod-ship` covers every package, mostly from the record; `/jod-hotfix` runs everything and reuses nothing.

Run long commands in the background with generous timeouts, one at a time.

## Production check (`/jod-ship`, `/jod-hotfix`)
**Goal:** prove the built release starts and serves, not just that it compiles. Run it locally from the gate folder, next to the user's dev app without touching it, and never against production systems.

**No Docker.** jod doesn't build images or start containers here, whatever production uses: it starts the built output directly.

1. **Production-like config.** Start from the production env example. Use safe dummy secrets and local services, set `NODE_ENV=production` (or the stack's equivalent), and leave out dev-only overrides.
   - Every env var the code reads must exist in the example.
   - A missing required variable must stop startup with a clear error.
2. **Migrations** (only when the release has some): run them on a fresh, throwaway database on a local server that is already running, and check they're safe to re-run. If the deploy order matters (expand → deploy → contract), say so in the report.
3. **Start, smoke, stop.** Register what you start before starting it, on a free port, and stop it before the report ([processes.md](processes.md) §2). Use the profile's production start command; when that is a container, use the command its image or manifest runs (`CMD`/`ENTRYPOINT`, `command`/`args`) on the built output. Then:
   - wait for the health or readiness check;
   - hit the health endpoint, plus one real request per area changed in this release;
   - read the logs for errors or warnings in the first ~30 seconds;
   - send SIGTERM and confirm a clean shutdown. On Windows there is no SIGTERM: list it as not checked.
   - **Serverless or static:** serve the build with the framework's or host's own local preview, if it has one.
4. **Read the deploy files** this release changed (Dockerfile, compose file, manifests, service unit), without running them: the entry file and port match the build, files copied in exist in git, every env reference is in the example, images are pinned, health checks hit real endpoints. Kubernetes: render the manifests with the project's tool and a client-side dry run, when the tool is installed.

**What couldn't be checked:** the container image itself is always listed as "not built here", and never blocks. For anything else (no local database, a service the app can't start without), see [ship](../../jod-ship/SKILL.md) §5 "Not checked".

## Reporting
- **Report exact counts**, e.g. `api: tsc ok, 1078 passed · web: 272 passed`.
- **Never claim a pass you didn't see.** It must be from this session or a reusable gate record entry, on the files as they are now; if it was reused rather than re-run, say from which commit. If a check wasn't run, say so.
- **Flaky tests:**
  - a one-off failure gets re-run in isolation;
  - a test that's flaky gets fixed, not ignored.
- **Failures from local leftovers:** if a failure comes only from local artifacts (a running dev server's generated files, stale caches), say so and confirm with a clean build (the gate folder, or CI) before calling it green.
