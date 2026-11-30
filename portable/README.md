# Portable jod skills

Generated from `skills/` by `node scripts/build-portable.mjs`. Do not edit these files by hand: change the source skill and rebuild.

- Install into a project (recommended): `bash install.sh --project opencode` (or `install.ps1 -Targets opencode -Project`) from a jod checkout; other targets are listed in `install.sh`.
- Install globally: `bash install.sh all`.
- Update installed copies: rerun the installer. It replaces each `jod-*` skill folder.
- `commands/` holds OpenCode slash commands: the `opencode` target also installs these into `.opencode/commands/` for a project install (or `~/.config/opencode/commands/` globally). Use `--commands-only` when the skills are already installed elsewhere.

See `jod-engineering/references/branches.md` for the branch map and which command uses each branch.
