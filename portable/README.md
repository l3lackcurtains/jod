# Portable jod skills

Generated from `skills/` by `node scripts/build-portable.mjs`. Do not edit these files by hand: change the source skill and rebuild.

- Install into a project (recommended): `bash install.sh --project opencode` (or `install.ps1 -Targets opencode -Project`) from a jod checkout; other targets are listed in `install.sh`.
- Install globally: `bash install.sh all`.
- Update installed copies: rerun the installer. It replaces each `jod-*` skill folder.
- `opencode/jod.js` is a small OpenCode plugin that adds the `/jod:task`-style commands. The `opencode` target installs it into `.opencode/plugins/` (or `~/.config/opencode/plugins/` globally).
- `gemini/jod/` holds the same commands for Gemini CLI; the `gemini` target installs them into `.gemini/commands/jod/`.
- Use `--commands-only` when the skills are already installed elsewhere.

See `jod-engineering/references/branches.md` for the branch map and which command uses each branch.
