#!/usr/bin/env bash
# Install jod's portable skills for AI coding tools other than Claude Code.
# (Claude Code: use the plugin instead: /plugin marketplace add l3lackcurtains/jod)
#
#   curl -fsSL https://raw.githubusercontent.com/l3lackcurtains/jod/main/install.sh | bash -s -- [targets] [--project] [--commands-only]
#
# Targets (default: agents):
#   agents   ~/.agents/skills         read by Codex, Cursor, OpenCode, GitHub Copilot, Gemini CLI
#   zcode    ~/.zcode/skills          ZCode
#   claude   ~/.claude/skills         Claude Code without the plugin (also read by OpenCode, Cursor)
#   cursor   ~/.cursor/skills
#   opencode ~/.config/opencode/skills + /jod:* commands (prefer --project)
#   copilot  ~/.copilot/skills
#   gemini   ~/.gemini/skills + /jod:* commands
#   all      agents + zcode
# --project       install into the current repo instead of your home folder (recommended for opencode)
# --commands-only install only the /jod:* commands (opencode, gemini; skills already installed elsewhere)
set -euo pipefail

REPO="l3lackcurtains/jod"
targets=()
scope="global"
commands_only=0
for arg in "$@"; do
  case "$arg" in
    --project) scope="project" ;;
    --commands-only) commands_only=1 ;;
    -h|--help) sed -n '2,19p' "$0" 2>/dev/null || true; exit 0 ;;
    *) targets+=("$arg") ;;
  esac
done
[ ${#targets[@]} -eq 0 ] && targets=(agents)

dir_for() {
  local base
  if [ "$scope" = "project" ]; then base="$PWD"; else base="$HOME"; fi
  case "$1" in
    agents) echo "$base/.agents/skills" ;;
    zcode) echo "$base/.zcode/skills" ;;
    claude) echo "$base/.claude/skills" ;;
    cursor) echo "$base/.cursor/skills" ;;
    opencode) if [ "$scope" = "project" ]; then echo "$base/.opencode/skills"; else echo "$HOME/.config/opencode/skills"; fi ;;
    copilot) if [ "$scope" = "project" ]; then echo "$base/.github/skills"; else echo "$HOME/.copilot/skills"; fi ;;
    gemini) echo "$base/.gemini/skills" ;;
    *) echo "unknown target: $1" >&2; exit 1 ;;
  esac
}

# Where a tool keeps its own config. Only these two can register /jod:* commands; elsewhere
# the skill is loaded by name or by its description.
config_dir_for() {
  local base
  if [ "$scope" = "project" ]; then base="$PWD"; else base="$HOME"; fi
  case "$1" in
    opencode) if [ "$scope" = "project" ]; then echo "$base/.opencode"; else echo "$HOME/.config/opencode"; fi ;;
    gemini) echo "$base/.gemini" ;;
    *) echo "" ;;
  esac
}

expanded=()
for t in "${targets[@]}"; do
  if [ "$t" = "all" ]; then expanded+=(agents zcode); else expanded+=("$t"); fi
done

# Source: this checkout if run from it, otherwise a fresh download of main.
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || echo "")"
if [ -n "$script_dir" ] && [ -d "$script_dir/portable" ]; then
  src="$script_dir/portable"
else
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$tmp"
  src="$tmp/jod-main/portable"
fi

for t in "${expanded[@]}"; do
  if [ "$commands_only" -eq 1 ] && [ -z "$(config_dir_for "$t")" ]; then
    echo "jod: $t has no /jod:* commands; use the opencode or gemini target (or omit --commands-only)" >&2
    continue
  fi
  if [ "$commands_only" -eq 0 ]; then
    dest="$(dir_for "$t")"
    mkdir -p "$dest"
    for skill in "$src"/jod-*; do
      name="$(basename "$skill")"
      rm -rf "${dest:?}/$name"
      cp -R "$skill" "$dest/$name"
    done
    echo "jod: installed $(ls -d "$src"/jod-* | wc -l | tr -d ' ') skills → $dest"
  fi

  cfg="$(config_dir_for "$t")"
  case "$t" in
    opencode)
      mkdir -p "$cfg/plugins"
      cp "$src/opencode/jod.js" "$cfg/plugins/jod.js"
      # jod before 2.4 installed /jod-task style command files; they would show up twice.
      for name in cleanup commit engineering fix hotfix init land setup ship status task; do
        rm -f "$cfg/commands/jod-$name.md" "$cfg/command/jod-$name.md"
      done
      rmdir "$cfg/commands" "$cfg/command" 2>/dev/null || true
      echo "jod: installed the /jod:* commands → $cfg/plugins/jod.js (restart OpenCode)" ;;
    gemini)
      rm -rf "${cfg:?}/commands/jod"
      mkdir -p "$cfg/commands"
      cp -R "$src/gemini/jod" "$cfg/commands/jod"
      echo "jod: installed the /jod:* commands → $cfg/commands/jod" ;;
  esac
done
echo "jod: next, run /jod:init (or ask your agent to use the jod-init skill) in your repo."
