---
description: "Renamed to /jod-init. Kept until 2.1 so existing habits and docs keep working: it runs /jod-init with the same arguments."
---

Run the /jod-setup workflow now. The complete skill instructions are included below — follow them exactly, in order. Do not improvise a shorter version, skip a phase, or reply without doing the work.

Arguments: $ARGUMENTS

**Linked files.** The instructions below link to reference and phase files relative to the folder holding `jod-setup/SKILL.md` (for example `../jod-engineering/references/principles.md` or `phases/check.md`). When a step says to read one, find the installed jod skills in one of these places and resolve the link from there:

- `.opencode/skills/`, `.agents/skills/` or `.claude/skills/` in this project
- `~/.config/opencode/skills/`, `~/.claude/skills/` or `~/.agents/skills/` globally

If your tools include a `skill` tool, calling `skill({ name: "jod-setup" })` loads the same instructions and resolves those links for you — prefer it. Read `.claude/jod.md` (the project profile) whenever the workflow says to.

---

# /jod-setup (renamed)

Arguments: the user's request

`/jod-setup` is now **`/jod-init`**. Say so in one line ("`/jod-setup` is now `/jod-init`; running it"), then follow [init](../jod-init/SKILL.md) with the same arguments. This alias goes away in 2.1.
