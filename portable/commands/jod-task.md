---
description: "Do a task (feature, improvement, roadmap item) from request to development: plan as much as its risk needs, build it test-first on existing patterns, then land it. Small and normal tasks land by themselves; risky ones (money, login, permissions, data, public API) wait for your yes. Several tasks together are built in parallel, one branch each."
---

Run the /jod-task workflow now. The complete skill instructions are included below — follow them exactly, in order. Do not improvise a shorter version, skip a phase, or reply without doing the work.

Arguments: $ARGUMENTS

**Linked files.** The instructions below link to reference and phase files relative to the folder holding `jod-task/SKILL.md` (for example `../jod-engineering/references/principles.md` or `phases/check.md`). When a step says to read one, find the installed jod skills in one of these places and resolve the link from there:

- `.opencode/skills/`, `.agents/skills/` or `.claude/skills/` in this project
- `~/.config/opencode/skills/`, `~/.claude/skills/` or `~/.agents/skills/` globally

If your tools include a `skill` tool, calling `skill({ name: "jod-task" })` loads the same instructions and resolves those links for you — prefer it. Read `.claude/jod.md` (the project profile) whenever the workflow says to.

---

# /jod-task

Arguments: the user's request

`no-land` = stop once it's built. First word `plan`, `build` or `done`: run only that phase, and don't land. A plan slug (`.claude/plans/<slug>.md`): resume at its first unticked step ([lanes.md](../jod-engineering/references/lanes.md) §6; `kind: fix` builds by [fix](../jod-fix/SKILL.md) §5). A roadmap or issue id: start from its spec. Anything else: the whole text is the task.

## 1. Pick the path
Decide before any edits, and say it in one line: `quick · in place · lands by itself`.

| Path | When | Plan | Review | Landing |
|---|---|---|---|---|
| **quick** | about 3 files, one layer (docs don't count), nothing the user must decide | 3 lines: what, files, check | own checks | by itself |
| **standard** | everything else | full plan, saved; waits for OK when the profile says so | fresh reviewer | by itself |
| **risky** | touches a **risk surface**: schema or migration, public contract, permissions or tenant scoping, money or stock math, auth or secrets, deleting data, or the profile's High-risk list | full plan, always waits for OK | fresh reviewer, and each risky decision questioned | waits for your yes |

- **Move up** the moment it grows: a 4th file, a second layer, a risk surface. Say so, and write the plan that path needs. Never move down. Unsure: take the higher one.
- The profile's `Landing: always ask` makes every path wait before landing.

**Where:**
- **One task:** in place on `development`, in the main checkout (the user's working folder), however large. No branch, no commits until it lands.
- **Several tasks in one request:** one lane each (branch `jod/<type>/<slug>`, own worktree, own builder), up to `Parallel tasks` ([lanes.md](../jod-engineering/references/lanes.md)).
- **Someone else's uncommitted edits in the files you need:** ask before adding to them, or use a lane. Note which files were already changed before you start.

## 2. Start
- Read `.claude/jod.md` (missing: offer `/jod-init`) and the `jod-engineering` skill. Check for leftovers: `sh "<folder of the jod-engineering skill>/scripts/jod.sh" proc list`.
- Be on `development`. From `main`, `git checkout development` carries edits along; if git refuses, ask. It doesn't exist: ask to create it from `main`. Never edit on `main`.

## 3. Plan, build, done
1. [phases/plan.md](phases/plan.md): explore, copy existing patterns, split into steps, get the OK when the path needs it.
2. [phases/build.md](phases/build.md): every step back to back, test first, running only the test being written. Stop only for the drift alarm (`jod-engineering` §2), a real decision, or two failed rounds on one problem; then write a handoff into the plan and resume with a fresh builder, not a third try.
3. [phases/done.md](phases/done.md): coverage, and the plan marked built.

One status line per step: `✅ invoice-csv-export 2/4 · api endpoint · focused 6 passed`. Open each guide when its phase needs it, not up front.

## 4. Land
Skip with `no-land`, or when only one phase was asked for: report, and end with `Next: /jod-land <slug>`.
- **quick and standard:** go straight on with [land](../jod-land/SKILL.md), scope "one change", for what this task built. Don't ask.
- **risky, or `Landing: always ask`:** show the done report, then ask **'`<title>` is built and touches <risk surface>. Land it on `development` now? yes/no'** and wait. On yes, land it. On no, leave it as built.
- **Several tasks:** wait for all builders, land the quick and standard lanes, then ask once about the risky ones, by name.

Finish with one report: what the user now has ([reports/task.md](../jod-engineering/references/reports/task.md)), then the land result in a line or two with its counts, then land's closing line. Releasing is the user's call: never run `/jod-ship` from here.

## Current state
- Branch: run `git branch --show-current`
- Uncommitted: run `git status --short | head -20 || true`
- Lanes: run `git branch --list 'jod/*' 2>/dev/null || true`
- Profile: run `test -f .claude/jod.md && echo "found" || echo "MISSING: offer /jod-init"`
