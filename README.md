<div align="center">

# jod

### जोड — put the parts together so they hold

An engineering workflow plugin for [Claude Code](https://claude.com/claude-code). **It plans, builds, tests, reviews, verifies and ships the way a small team of senior engineers would: in scope, in your codebase's own style, with evidence that it works. It adapts to new, growing or established projects.**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
![Claude Code plugin](https://img.shields.io/badge/Claude%20Code-plugin-d97757)
![Agent Skills](https://img.shields.io/badge/Agent%20Skills-9-success)
![Version](https://img.shields.io/badge/version-2.2.0-orange)

</div>

---

## Install

### Claude Code

Run inside Claude Code:

```
/plugin marketplace add l3lackcurtains/jod
/plugin install jod@jod
```

### Codex, Cursor, OpenCode, GitHub Copilot, Gemini CLI, ZCode

These tools get jod as portable [Agent Skills](https://agentskills.io).

**macOS / Linux / Git Bash:**

```bash
curl -fsSL https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.sh | bash -s -- all
```

**Windows PowerShell:**

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.ps1))) -Targets all
```

To install for a single tool or into one project only, see [Other AI tools](#other-ai-tools).

> **OpenCode and Orca's `opencode2` agent:** OpenCode does not register a skill as a `/` command — install with `--project opencode` so the repo also gets real `/jod-*` command files, then pick the command from the slash-command menu. Typing `jod cleanup` or `/jod-cleanup` as a chat message sends plain text, and the model may answer without running the workflow. See [OpenCode](#opencode-including-orcas-opencode2-agent).

## Commands at a glance

```
/jod:init         → scan the stack + patterns, ask how you work, write the profile
/jod:task <task>  → plan → build in place (a batch gets one lane each), test-first, with a drift alarm → done
/jod:hotfix <bug> → from main: fix test-first → review → gate + production check → yes → main → merge back into development
/jod:fix <bug>    → reproduce → root cause → hunt the same bug → build in place (a batch gets a lane each) → done
/jod:status       → every lane: status, steps, builder, overlaps, leftovers · drop a lane
/jod:cleanup      → scan → ask what to remove → remove in behaviour-neutral groups → record → land
/jod:land         → wait for the batch → review everything uncommitted and every branch → commit → each lane: test → live check → merge · full suites once → push · only development + main left
/jod:ship         → land what's pending → review by risk → build + start in a separate folder, reusing land's tests → fix findings on the spot → development into main → check live
```

---

## Why

AI coding agents are fast, but in a real codebase they drift:
- they add things nobody asked for;
- they invent a second way of doing something the repo already does;
- they pull in dependencies;
- they "tidy" code mid-feature;
- they weaken tests until they pass;
- they say "done" without proof.

Big-team process (sign-offs, templates, design docs) is too slow to fix that for a team of one to three people.

jod puts the habits of small, high-output teams into the agent instead:

- **Stay on the road.**
  - Each plan has a *scope fence*.
  - A drift alarm checks after every build step.
  - At any surprise, Claude stops and asks with two options and a recommendation instead of improvising.
- **Change it everywhere.** Each plan maps the change's impact across every app, package, SDK, CLI, doc, test and piece of stored data. Before "done", the searches run again, and any place the change missed fails the check.
- **Look like the codebase.** Before writing a file, study its 2–3 closest siblings, reuse before you create, and extract only when something would be duplicated.
- **Build it right, in proportion.** Simplicity first, then boundaries, scalability, reliability and security, each applied where it matters. A payment flow gets idempotency; an admin toggle doesn't.
- **Evidence, not vibes.** "Done" means a command run this session on the code as it is now, with its exit code and counts. Review is calibrated: risk triage, findings it would bet on, and checks for silent failures and gamed tests.
- **Comments that age well.** Comments explain the *why*, never a ticket id, a plan step or the change history; review checks every added line.
- **Clean up on a rhythm.** `/jod:cleanup` removes dead code, stale comments and orphaned files in its own commits, with proof nothing changed, and runs when you ask.
- **Minimal by design.** The project profile is written once by `/jod:init`, stays under 100 lines and never grows. A rule broken twice becomes a hook.
- **Basic git only.** `status`, `add`, `commit`, `log`, `diff`, `branch`, `checkout`, `merge`, `pull`, `push`; a short named list of others only when nothing basic works. No PRs, no force-push, branches deleted once merged.

## How it works

```mermaid
flowchart LR
    S["⚙️ init"] --> P["📝 plan"]
    subgraph lane ["🛤️ one lane per task (several at once)"]
        direction LR
        B["🔨 build step<br/>focused test red → green"] --> C{"🚧 in the<br/>fence?"}
        C -- yes --> CO["💾 commit on<br/>the lane branch"] --> B
        C -. drift .-> Q["✋ ask"] -.-> B
    end
    P --> B
    CO --> D["✅ done"] --> L["📦 land"] --> SH["🚀 ship"]
    CL["🧹 cleanup"] -. lands itself .-> L
    HF["🔥 hotfix"] -. live bug: main, then back into development .-> SH
```

| Stage | What happens |
|---|---|
| ⚙️ **init** | Scan the repo, ask how you work, write `.claude/jod.md`. |
| 📝 **plan** | Appetite, scope fence, patterns to copy, impact map, overlap check against other lanes. Then all steps run, without a run-mode question. |
| 🛤️ **lane** | Only when several tasks or fixes arrive together: one `jod/<type>/<slug>` branch and worktree per task, each with its own builder. A single task works in place on `development`, with no lane branch. |
| 🔨 **build** → 🚧 | Tests first, copying the closest siblings; only the test being written runs. The checkpoint stops on drift (files outside the fence, a new dependency, 2× the size) and asks with two options and a recommendation. In a lane, each step is committed on the lane branch; in-place work stays uncommitted. |
| ✅ **done** | Coverage re-checked, lane marked ready to land. |
| 📦 **land** | Waits for the whole batch, reviews ready lanes in parallel (a doubt pass for risky steps; findings fixed on the lane), commits all uncommitted work, hand-made edits included. Then each lane one at a time: related tests and typecheck, the live check, merge into `development` — all pending lanes and other branches land in one run. Then the full suites once, push, and delete merged branches, leaving `development` and `main`. `/jod:status` shows where every lane stands. |
| 🚀 **ship** | One run to production. A deploy audit, plus a cross-change review when the release has several changes or a risky one. Tests land already passed are reused; the production build and a smoke test run in a separate folder, without Docker and without touching your running dev app. Findings are fixed and re-checked in the same run. Then `development` into `main`, and a read-only look at the live site when the push deploys. |
| 🔥 **hotfix** | A bug already live in production: branch from `main`, test-first fix, review, gate and production check, merge into `main` after your yes, then `main` back into `development`. Never a PR. |
| 🧹 **cleanup** | When you ask: dead code, stale comments, orphaned files, asking before anything goes. |

- **One profile per repo.** `/jod:init` scans your stack, conventions, CI, branches, environment and existing patterns, shows you what it found, and asks how you want to work. It then writes `.claude/jod.md`. Everything project-specific lives there; the plugin itself stays generic.
- **Three modes**, chosen during `/jod:init`:

| Mode | For | Existing patterns | New pattern or dependency |
|---|---|---|---|
| `established` | settled codebases | followed strictly | your decision: Claude stops and asks |
| `growing` | active products | followed; improvements as their own planned step | allowed when the plan justifies it |
| `new` | early projects | few exist yet | the stack's standard, boring choice |

## Commands

Renamed in 1.14: `/jod:setup` is now `/jod:init`, and `/jod:commit` is now `/jod:land`. The old names still work until 2.1.

| Command | What it does |
|---|---|
| `/jod:init [refresh]` | Scan the repo, ask how you work, write or update the minimal profile (runner, `Parallel tasks`; under 100 lines), offer hard guards (deny rules and hooks) and, with Orca, an `orca.yaml` (setup and archive scripts, `node_modules` shared into lanes). `refresh` upgrades a 1.x profile and its plans |
| `/jod:task <task>` | Work mode is decided from the request: **one task builds in place on `development`** (no lane branch, no builder, no commits); **several tasks given together get a lane each** (`jod/feat/<slug>` branch + worktree + builder), up to `Parallel tasks`. A quick task (≈3 files, one layer, no risk surface) gets a 3-line plan; a bigger one gets a plan with steps and an impact map. All steps run without asking. Testing, review, commits and merging happen in `/jod:land` |
| `/jod:task plan\|build\|done …` | Run one phase on its own; `build <slug>` resumes a plan (a lane or in-place work) with a fresh builder |
| `/jod:fix <symptom>` | Reproduce, trace the root cause backward, hunt the same bug across the repo, then build the fix like a task: **one fix in place on `development`; a batch gets a lane each** (`jod/fix/<slug>`). A regression test fails first, then the fix, then a revert check. Testing and merging happen in `/jod:land` |
| `/jod:status [drop <slug>\|stop]` | Every lane at a glance: status, steps done, commits ahead, whether its builder is still running, blocked questions, overlapping lanes, orphan branches or worktrees, processes jod left running and the heavy-run lock. Read-only; `drop` removes a lane and `stop` stops leftover processes, each after a yes |
| `/jod:cleanup [area] [kind]` | Find bad comments, unused code, unused files, dependencies and config; ask what to remove; remove it in behaviour-neutral groups with before/after test counts; then land it, so no separate `/jod:land` is needed |
| `/jod:land [<slug>…]` | Step 1, and where work gets tested. Waits for the batch's builders, opens lanes that waited for a slot, then starts a reviewer for every ready lane in parallel (a fresh session on the run's agent); fixes go back to the lane. Reviews and commits everything uncommitted (jod's or hand-made), and lands every ready lane and other branch one at a time: catch up, related tests and typecheck, the live check, merge into `development`. Then the full suites once (red: nothing that broke it lands), push, and delete every merged branch so only `development` and `main` remain. Never commits to `main` |
| `/jod:hotfix <symptom>` | For something already broken in production: branch from `main`, smallest fix with a failing test first, fresh review, deploy audit, full gate and production check on exactly what ships, then (after your yes) merge into `main`, merge `main` back into `development` and delete the branch. Also offered when `/jod:ship` blocks on a small issue already live. No PR |
| `/jod:ship` | Step 2, and the way `development` gets into `main` (a hotfix is the only other). Pending work is landed first, so no separate `/jod:land`. A deploy audit, and a review across changes when there are several or a risky one. In a separate folder: the production build, then the built app started directly (no Docker) and smoke-tested; suites and typechecks that passed in `/jod:land` are reused unless their files changed. Findings are fixed on `development` in the same run and only the affected checks run again; it stops only for product decisions, one-way changes, or something still red after two rounds. Then merge `development` into `main`, and, if that deploys, check the live URL read-only and offer a rollback if it's broken |

The **`engineering`** skill is conventions, not a command: there is no `/jod:engineering`. It loads automatically whenever Claude builds or reviews code, and every jod command reads it. It holds the standards:

| Guide | Covers |
|---|---|
| [principles.md](skills/engineering/references/principles.md) | simplicity, boundaries, scalability, reliability, security, operability; each section ends with the questions review asks |
| [patterns.md](skills/engineering/references/patterns.md) | finding the closest examples, reusing before creating, when to extract, legacy patterns |
| [review.md](skills/engineering/references/review.md) | risk triage, calibrated findings, drift, silent failures, gamed tests, plan gaps |
| [verify.md](skills/engineering/references/verify.md) | the checks per change, the full gate, what counts as proof |
| [impact.md](skills/engineering/references/impact.md) | find everything a change touches (every app, client, doc, test, stored data, clients in the wild), then prove each place was covered |
| [lanes.md](skills/engineering/references/lanes.md) | one task or fix per branch and worktree: names, the plan header, overlap check, builder rules, hand-over to land; with the Orca and local runner guides |
| [processes.md](skills/engineering/references/processes.md) | keeping the machine usable: no watchers, stop everything jod starts, one heavy run per repo at a time, half the cores |
| [report.md](skills/engineering/references/report.md) | how each command reports, in the shape that fits its job: an incident note for a fix, release notes and a runbook for a ship, a commit log for a land |

## A task, end to end

```
> /jod:task add CSV export to the invoices list

plan    Standard (permissions). Appetite: half a day. Scope fence: invoices.controller,
        invoices.service, invoices-table.tsx, use-invoices.ts. Not doing: PDF export.
        Patterns: modelled on the orders export (orders.service.ts#exportCsv).
        Engineering: stream rows, cap at 50k, tenant-scoped query, permission invoices.export.
        No overlap with open lanes. Build it?
> yes
lane    jod/feat/invoice-csv-export · worktree ready · builder started
1/2     api · 4 focused tests red → green · inside the fence · a1b2c3d
2/2     web · 2 focused tests red → green · inside the fence · d4e5f6a
done    Coverage: API, web, docs ✅.
        Ready to land.

> /jod:fix a 10% coupon makes the checkout total negative
fix     Cause: percent used as a fraction (cart.js:41). Quick: fixed in place,
        regression test red → green, red again on revert.

> /jod:land
in place  fix(cart): divide coupon percent by 100 · cart 41 passed
lane      invoice-csv-export · review: permission doubt, fixed archived-invoice tenant filter
          (+ test) · api tsc ok, 312 passed · web 88 passed · admin ✅ viewer 403 ✅ · merged
gate      api 313 passed · web 88 passed · builds ok · pushed to development
```

## The profile

`.claude/jod.md` is short (under 100 lines, only what's necessary), and only `/jod:init` writes it (`/jod:ship` may extend one line, "Not checked locally", after your yes): it never grows as you work. Every line is something Claude couldn't have guessed:

- **How we work:** the mode, when plans need your approval, and when tests get written
- **Stack, and the layers or surfaces** to change, in build order
- **Verify commands,** and the full gate
- **Branches and release:** the branch names, whether pushing `main` deploys, what never gets staged
- **Production:** the runtime (direct, Compose, Kubernetes, serverless), how to start the built app, the health check, smoke requests, migrations, the live URL, and what can't be checked locally
- **Local environment:** dev servers, a shared or production database, how the agent can check its own work
- **Rules:** high-risk areas reviewed line by line, hands-off code, commit style

See the examples: [an established monorepo](examples/established-monorepo.md) and [a new API](examples/new-api.md). Commit your profile; it's documentation your teammates' agents can use too.

## Upgrading from 1.x

2.0 changes how work flows; your profile and plans carry over with one command.
- **Renamed:** `/jod:setup` is now `/jod:init`, `/jod:commit` is now `/jod:land` (the old names still run the new ones until 2.1). `/jod:task test` and `/jod:task check` are gone: testing and live checks happen in `/jod:land`.
- **Lanes are for batches:** one task or fix works in place on `development`; several given together get a `jod/<type>/<slug>` branch and worktree each. `/jod:land` waits for the batch and lands all of it. Nothing reaches `development` except through `/jod:land`.
- **Run `/jod:init refresh`** in each repo. It adds the runner and `Parallel tasks` to the profile, drops the sections 2.1 no longer writes, replaces watch-mode commands, caps test workers, turns old plans into lanes (or offers to land them in place), and, with Orca, offers an `orca.yaml`.
- **Add `.claude/worktrees/`** to `.gitignore` (next to `.claude/plans/`).

## Other AI tools

jod is written in the open [Agent Skills](https://agentskills.io) format. `portable/` holds the same skills for tools other than Claude Code:
- skills are named `jod-task`, `jod-fix`, `jod-hotfix`, `jod-cleanup`, `jod-land`, `jod-ship` and `jod-init` (the commands), plus `jod-engineering` (conventions the commands read, not a command to run);
- Claude-only syntax is rewritten.

It's generated from `skills/` by `scripts/build-portable.mjs`.

| Target | Installs to | Read by |
|---|---|---|
| `agents` (default) | `~/.agents/skills` | Codex, Cursor, OpenCode, GitHub Copilot, Gemini CLI |
| `zcode` | `~/.zcode/skills` | ZCode |
| `claude` | `~/.claude/skills` | Claude Code without the plugin; also OpenCode and Cursor |
| `cursor` · `copilot` · `gemini` | each tool's own folder | that tool only |
| `opencode` | `.opencode/skills` + `.opencode/commands` with `--project` (otherwise `~/.config/opencode/…`) | OpenCode; also installs real `/jod-*` commands |
| `all` | `agents` + `zcode` | |

```bash
bash install.sh agents zcode        # from a clone; or pipe it from curl as above
bash install.sh agents --project    # into the current repo (.agents/skills) instead of your home folder
```

Then invoke the skills the way your tool does: `/jod-init` or `/jod-task …`, or ask "use the jod-task skill to …". The project profile stays at `.claude/jod.md` in every tool.

### OpenCode (including Orca's `opencode2` agent)

OpenCode does **not** turn a `SKILL.md` into a slash command: skills are loaded by the model on demand, so `/jod-land` typed as a message (or `jod land`) is just plain text. The model may then improvise a short version of the workflow — or answer without running it at all. Only files in `commands/` are real `/` commands.

The `opencode` target installs both the skills and, from `portable/commands/`, command files whose body *is* the skill, so the whole workflow arrives with the command. **Prefer a project install:** jod follows one profile per repo, and project commands travel with the repo (and its worktrees) instead of living in your home config folder.

```bash
bash install.sh --project opencode              # .opencode/skills + .opencode/commands in this repo (recommended)
bash install.sh --project opencode --commands-only  # commands only, when the repo already has the skills
bash install.sh opencode                       # global: ~/.config/opencode/skills + ~/.config/opencode/commands
```

Windows PowerShell: `-Targets opencode -Project` (add `-CommandsOnly` for commands only).

Pick the command from OpenCode's `/` menu (or Orca's command chip) so its template is expanded; typing the name as text bypasses it. Project commands take precedence over global ones, and the installer removes old jod stubs from the project's legacy singular `command/` folder so they cannot shadow the new ones.

Install for one family of tools only, because tools that read several folders would see jod twice. Claude Code users should stick to the plugin.

## Branches

One flow, on purpose:

```
jod/feat/x ─┐
jod/fix/y  ─┼─/jod:land─▶ development ──/jod:ship──▶ main ──▶ production
in place   ─┘                          (the only way in)
```

| Branch / checkout | Created by | Used for | Ends at |
|---|---|---|---|
| `development` | `/jod:init` if it is missing | integration: in-place edits, land's commits, lane merges | long-lived |
| no branch (in place) | — | a single task/fix, editing on `development` uncommitted | `/jod:land` commits the files |
| `jod/<type>/<slug>` | `/jod:task` / `/jod:fix` for a batch | one task per branch and worktree; its builder commits each step | `/jod:land` merges into `development`, then deletes it |
| `<tmp>/jod-gate-<repo>` (a folder, no branch) | `/jod:land`, `/jod:ship`, `/jod:hotfix` | full suites, production builds and the smoke test, away from your dev app | kept, so the next run skips the install |
| `main` | already in the repo | release only: `development` merged by `/jod:ship` | long-lived; pushed by ship |

The full map — who commits where, per command and per step, plus the hard rules — is in [branches.md](skills/engineering/references/branches.md).

- All work lands on `development`, through `/jod:land`. A single task or fix works in place on `development`, uncommitted; a batch gets one `jod/<type>/<slug>` branch and worktree per task, where builders commit only on their own lane branch, never push or merge it.
- `/jod:land` waits for the whole batch, tests each lane on its own before merging it, then runs the full suites and builds once on the result, in a separate folder so a running dev app isn't disturbed. If they go red, the merges are undone (the lanes keep their commits) and the lane that broke them stays out.
- Nothing is ever committed directly to `main`, and there are no PRs. `/jod:ship` is the only thing that merges `development` into `main`.
- Before merging, `/jod:ship` proves the release **builds, starts and answers**: in the separate folder, with production-like config, it starts the built app directly, smoke-tests it and shuts it down. It never uses Docker; if production does, the image is reported as not built here. Anything else it can't check, it asks about once and remembers.

## Runners

**Orca is optional — jod works without it.** How lanes are built depends on what your tool can do; `/jod:init` picks the `Runner` and records it in the profile. Without Orca it picks `subagents` (a tool that can start subagents) or `inline` (the session itself), both on plain git worktrees. Even a profile that says `Runner: orca` falls back to the local runner when Orca isn't available ([runner-local.md](skills/engineering/references/runner-local.md)).

| Runner | When | Lanes | Builders and reviewers |
|---|---|---|---|
| `orca` | inside [Orca](https://github.com/stablyai/orca) | Orca worktrees (setup script runs once) | Orca workers: each a full agent session (Claude, Codex, …); Orca wakes jod when one finishes, no polling. Reviewers are fresh sessions on the run's agent; the profile's `Reviewer agent` overrides ([definition](skills/engineering/references/runner-orca.md#agents-in-a-run)) |
| `subagents` | Claude Code, or any tool with subagents | `.claude/worktrees/<slug>` | one background subagent per lane; a fresh one reviews |
| `inline` | tools without subagents | `.claude/worktrees/<slug>` | the session itself, one lane at a time |

At most `Parallel tasks` lanes build at once (default 2), and test runs in `/jod:land` go one lane at a time, so parallel work doesn't turn into parallel load.

## Design choices

- **For one to three engineers.** Sign-offs, reviewer assignment, PR templates, RFCs for small changes and coverage targets are left out on purpose.
- **Cheap by default.** A single task works in place on `development`, with no lane; lanes open only for a batch. Edits go through the edit tool, not shell scripts. Builders run only the test they're writing; related tests and one incremental typecheck (never a background watcher) run once per lane in `/jod:land`, and the full suites once per land. Live checks use a request or script before a browser. The review runs once per lane, in `/jod:land`, with a doubt pass only for risky steps. Guides load only when a phase needs them.
- **Light on your machine.** No watchers. Every dev server or container jod starts is registered in `~/.jod/processes.json` and stopped before the report (`Processes: 0 left running`); the next jod command sweeps anything left. Full suites and builds take a per-repo lock, so only one runs at a time in each project — other projects can run alongside — with test workers capped at half the cores.
- **Restart instead of grinding.** After two failed rounds, the builder writes a handoff into the plan file and stops; a fresh builder resumes from it.
- **Profile beats plugin.** When they disagree, your profile wins.

## Contributing

Issues and PRs are welcome, especially:
- profiles for other stacks;
- places where a guide was confusing or let Claude drift;
- trimming text that doesn't earn its place.

See [CONTRIBUTING.md](CONTRIBUTING.md).

## Sources

jod stands on:
- Anthropic's [skill authoring](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices) and [Claude Code](https://code.claude.com/docs/en/best-practices) best practices
- [obra/superpowers](https://github.com/obra/superpowers): verification before completion, root-cause tracing, test-driven development, plans without placeholders
- [Trail of Bits skills](https://github.com/trailofbits/skills): differential review, variant analysis, insecure defaults
- Google's [engineering practices](https://google.github.io/eng-practices/)
- Michael Feathers, *Working Effectively with Legacy Code*; Kent Beck, [*Tidy First?*](https://tidyfirst.substack.com/) and [augmented coding](https://newsletter.kentbeck.com/p/augmented-coding-beyond-the-vibes)
- 37signals [Shape Up](https://basecamp.com/shapeup); Dan McKinley, [Choose Boring Technology](https://mcfunley.com/choose-boring-technology)
- Mitchell Hashimoto, Armin Ronacher, Harper Reed and Geoffrey Huntley on agentic coding

## License

[MIT](LICENSE)
