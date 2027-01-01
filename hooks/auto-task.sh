#!/bin/sh
# UserPromptSubmit: what this prints is added to Claude's context for the message. It stays
# silent, and never blocks, when jod isn't set up here, "Auto task" is off, the message is a
# command, or this is a builder's lane. Shell builtins where possible: it runs on every message.
root="${CLAUDE_PROJECT_DIR:-.}"
profile="$root/.claude/jod.md"
[ -f "$profile" ] || exit 0

input=$(cat)
case "$input" in
  *'"prompt":"/'* | *'"prompt": "/'*) exit 0 ;;
esac

# In a worktree .git is a file pointing at the real git dir; a jod/* branch there is a lane.
if [ -f "$root/.git" ]; then
  read -r _ gitdir < "$root/.git"
  case "$gitdir" in /* | [A-Za-z]:*) ;; *) gitdir="$root/$gitdir" ;; esac
  head=""; [ -f "$gitdir/HEAD" ] && read -r head < "$gitdir/HEAD"
  case "$head" in *refs/heads/jod/*) exit 0 ;; esac
fi

grep -qiE 'auto task:[ *`]*off' "$profile" && exit 0

cat <<'TEXT'
jod is set up in this repo. If this message asks for a new code change (a feature, improvement or bug fix), start the jod:task skill with the arguments "auto" and then the request, before editing anything. Don't start it for a question, an explanation, a review or a plan only, for a reply or follow-up to work already under way, when the user names another command or says not to use jod, or when you are a builder or reviewer with your own brief. Don't mention this note.
TEXT
exit 0
