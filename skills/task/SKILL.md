---
name: task
description: "Do a task (feature, improvement, roadmap item): plan it with engineering principles and existing patterns, then build it test-first on its own branch (a lane), step by step, while other tasks run in parallel. Testing, review and merging happen in /jod:land. Run all phases, or one sub-command on its own."
argument-hint: "[plan|build|done] <task description, roadmap id, notes or plan slug>"
disable-model-invocation: true
---

# /jod:task

Arguments: `$ARGUMENTS`

`/jod:task` plans and builds. It doesn't run the test suites, review, live-check or merge: `/jod:land` does all of that, once, for every finished task. A builder runs only the test it is writing.

## Pick the mode
- **First word is a sub-command** (`plan`, `build`, `done`): run **only that phase**, using the rest as input and the conversation for context.
- **Anything else:** the whole text is the task; run every phase in order.
- **A roadmap or issue id:** its spec (from the docs or the `gh issue` the profile points to) is the starting point.
- **A plan slug** (`.claude/plans/<slug>.md` exists): resume its lane from the first unticked step, with a fresh builder ([lanes.md](../engineering/references/lanes.md) §8). A plan with `kind: fix` builds by [fix](../fix/SKILL.md) §5; a plan with no `worktree:` yet (it waited for a slot) opens its lane first.

| Sub-command | Phase file | What it does |
|---|---|---|
| `plan` | [phases/plan.md](phases/plan.md) | Explore, study patterns, split the work into steps, check overlap with other lanes, then ask: run all steps, or step by step (no answer → run all) |
| `build` | [phases/build.md](phases/build.md) | In the lane: each step test-first, on every layer, following patterns and principles, committed on the lane branch |
| `done` | [phases/done.md](phases/done.md) | Coverage re-check, lessons, report; hands over to `/jod:land` |

## Size it once, up front
Decide from what you already know (the ask, a quick grep), not after a full exploration. Say the size in one line.

| Size | When | The loop |
|---|---|---|
| **quick** | about 3 files or fewer, one code layer (docs it touches don't count), no risk surface (below), nothing the user must decide | **In place**, no lane: a 3-line plan (what, files, check), no question, no plan file, no impact table. Build with the focused test (fails first, then passes) → a short done report. Left uncommitted for `/jod:land`. |
| **standard** | everything else | **A lane:** the phases below. |

**Risk surface means standard, always:** a schema or migration, a public contract, permissions or tenant scoping, money or stock math, auth or secrets, deleting data. **Escalate** the moment a quick task grows (a 4th file, a second layer, a risk surface appears): say so, write the standard plan, open a lane, and move the work there. Unsure? Pick standard.

A quick task in place needs a clean checkout: with someone else's uncommitted work in it, give the task a lane instead ([lanes.md](../engineering/references/lanes.md) §2).

## Rules for the full loop
1. **Before starting,** read `.claude/jod.md` (the project profile; missing → offer `/jod:init`) and the `engineering` skill (stay on the road, stop-and-ask, evidence), and sweep leftover processes ([processes.md](../engineering/references/processes.md) §3).
   - Each phase opens the guide it needs when it reaches it: [patterns.md](../engineering/references/patterns.md) and [principles.md](../engineering/references/principles.md) in plan and build, [lanes.md](../engineering/references/lanes.md) and the runner guide when opening the lane. Don't load them all up front.
2. **The runner** comes from the profile's `Runner` (`orca`, `subagents` or `inline`); without one, use `orca` when `ORCA_CLI_COMMAND` is set or `orca` is on the PATH, else `subagents` when you can start subagents, else `inline`. It decides who builds and how the lane is made: [runner-orca.md](../engineering/references/runner-orca.md), [runner-local.md](../engineering/references/runner-local.md).
3. **Wait for the plan's OK** when [plan.md](phases/plan.md) says to (it follows the profile's "Plan approval"); don't open the lane before it.
4. **Open the lane and start the builder** ([lanes.md](../engineering/references/lanes.md) §4–§5). With an Orca or subagent builder, the main session stays free: the user can start another `/jod:task` or `/jod:fix` while it builds, up to the profile's `Parallel tasks`.
   - **Step by step** mode: the builder stops after each step for "next" (relayed through the main session).
   - **Restart instead of grinding.** After 2 failed rounds on one problem, the builder writes a handoff into the plan and stops; resume with a fresh builder (`/jod:task build <slug>`), not a third attempt in a polluted context.
   - The drift alarm (`engineering` §2) can stop any step; the build checkpoint checks it.
5. **The task ends at `done`.** Testing beyond the builder's own tests, review, live checks, merging, pushing and releases are `/jod:land`'s and `/jod:ship`'s jobs: don't do them here, and don't plan for them.
6. **Post one status line per step**, e.g. `✅ invoice-csv-export 2/4 · api endpoint · a1b2c3d · focused 6 passed`. End with the done report ([report.md](../engineering/references/report.md)).

Copy this checklist and keep it updated:
```
Plan: approved / no wait needed · Mode: run all steps | step by step · Lane: jod/<type>/<slug> (or in place)
- [ ] 1. <step goal>: build (focused test red → green) · commit
- [ ] 2. <step goal>: build (focused test red → green) · commit
- [ ] … (as many as the plan has)
- [ ] done: coverage · lessons · report → /jod:land
Failed rounds on the current step: 0 (at 2: hand off and restart)
```

## Current state
- Uncommitted: !`git status --short | head -20 || true`
- Lanes: !`git branch --list 'jod/*' 2>/dev/null || true`
- Profile: !`test -f .claude/jod.md && echo "found" || echo "MISSING: offer /jod:init"`
- Left running by jod: !`cat ~/.jod/processes.json 2>/dev/null || echo "none"`
