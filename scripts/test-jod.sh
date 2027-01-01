#!/usr/bin/env bash
# Tests skills/engineering/scripts/jod.sh in throwaway repos and home folders. The groups share
# nothing, so they run at the same time; "test-jod.sh <group>" runs one (reuse, folder, procs).
set -u
if [ $# -eq 0 ]; then
  ids=""; for group in reuse folder procs hook; do bash "$0" "$group" & ids="$ids $!"; done
  bad=0; for i in $ids; do wait "$i" || bad=1; done
  [ $bad = 0 ] && echo "all passed"; exit $bad
fi
J="$(cd "$(dirname "$0")/.." && pwd)/skills/engineering/scripts/jod.sh"
T=$(mktemp -d); export HOME="$T/home"; mkdir -p "$HOME"
trap 'rm -rf "$T"' EXIT
bad=0
ok() { if [[ "$2" == *"$3"* ]]; then echo "ok   $1"; else echo "FAIL $1: wanted '$3', got: $2"; bad=1; fi; }
g() { git -c user.name=t -c user.email=t@example.com -c core.autocrlf=false "$@"; }
j() { sh "$J" "$@" 2>&1; }

mkdir "$T/my app"; cd "$T/my app"; git init -q -b development
mkdir -p api web .claude; echo 1 > api/a; echo 1 > web/w; echo '{}' > package.json; echo hi > README.md; echo p > .claude/jod.md
printf 'node_modules\ndist\n' > .gitignore
git config core.autocrlf false
g add -A; g commit -qm one; git branch main
mkdir dist; echo live > dist/app

case "$1" in
reuse)
ok "run needs open"       "$(j run tests:api api -- true)" "run open first"
o=$(j open development test)
ok "open asks to install" "$o" "install: needed"
G=$(echo "$o" | sed -n 's/^folder: //p')
ok "second open is busy"  "$(j open development other)" "busy: test"
j open development other >/dev/null; ok "busy exits 3" "$?" 3
ok "install runs"         "$(j install -- 'mkdir -p node_modules && echo d > node_modules/d')" "PASS install"
ok "install reused"       "$(j install -- false)" "REUSED install"
ok "run passes"           "$(j run tests:api api -- 'echo "12 passed"')" "12 passed"
ok "run reused"           "$(j run tests:api api -- 'echo "12 passed"')" "REUSED tests:api"
ok "other command reruns" "$(j run tests:api api -- 'echo "13 passed"')" "PASS tests:api"
ok "fresh reruns"         "$(j run --fresh tests:api api -- 'echo "13 passed"')" "PASS tests:api"
j run tests:web web -- 'echo "5 passed"' >/dev/null
j run tests:all . -- 'echo "9 passed"' >/dev/null
j run build:web web -- 'mkdir -p dist && echo built > dist/app' >/dev/null
ok "build is in the gate" "$(cat "$G/dist/app")" built
ok "main output is safe"  "$(cat dist/app)" live
j close >/dev/null
ok "same commit keeps it" "$(j open development test)" "kept:"
ok "build reused"         "$(j run build:web web -- 'mkdir -p dist && echo built > dist/app')" "REUSED build:web"
j close >/dev/null

echo 2 > api/a; g commit -qam two
ok "deps survive"         "$(j open development test)" "install: up to date"
ok "old build is gone"    "$([ -e "$G/dist" ] && echo there || echo gone)" gone
ok "deps are there"       "$(cat "$G/node_modules/d")" d
ok "changed reruns"       "$(j run tests:api api -- 'echo "13 passed"')" "PASS tests:api"
ok "unchanged reused"     "$(j run tests:web web -- 'echo "5 passed"')" "REUSED tests:web"
ok "dependency reruns"    "$(j run tests:web web,api -- 'echo "5 passed"')" "PASS tests:web"
ok "cleaned build reruns" "$(j run build:web web -- 'mkdir -p dist && echo built > dist/app')" "PASS build:web"
ok "failure shows output" "$(j run tests:api api -- 'echo boom; exit 4')" "boom"
j run tests:api api -- 'exit 4' >/dev/null; ok "failure exits 1" "$?" 1
ok "failure not reused"   "$(j run tests:api api -- 'echo "13 passed"')" "PASS tests:api"
j run tests:all . -- 'echo "9 passed"' >/dev/null
j close >/dev/null

echo x > .claude/jod.md; echo y > README.md; g commit -qam docs
j open development test >/dev/null
ok "root docs reuse"      "$(j run tests:web web,api -- 'echo "5 passed"')" "REUSED"
j close >/dev/null
echo '{"a":1}' > package.json; g commit -qam deps
ok "manifest: install"    "$(j open development test)" "install: needed"
ok "root file reruns"     "$(j run tests:web web,api -- 'echo "5 passed"')" "PASS tests:web"

;;
folder)
G=$(j open development test | sed -n 's/^folder: //p')
sed -i.bak 's/^at=.*/at=1/' .git/jod/heavy.lock/owner
ok "stale lock cleared"   "$(j lock later)" "cleared a stale lock"
j unlock >/dev/null
for n in 1 2 3; do echo $n > api/a$n; g add -A; g commit -qm "change $n"; done
ok "status"               "$(j status)" "lock: free"
ok "suggests a release"   "$(j waiting)" "3 change(s), the oldest 0 h · suggest a release"
g checkout -q main; g merge -q --no-ff development -m Release; g checkout -q development
ok "nothing waiting"      "$(j waiting)" "waiting: 0 changes"

git worktree add -q -b lane "$T/lane" development
ok "works from a lane"    "$(cd "$T/lane" && j open lane test)" "folder: $G"
mkdir -p dist; echo live > dist/app
j close >/dev/null
ok "remove"               "$(j remove)" "removed"
ok "gate is gone"         "$([ -e "$G" ] && echo there || echo gone)" gone
ok "main untouched"       "$(git status --short | wc -l | tr -d ' ')$(cat dist/app)" "0live"
mkdir -p "$G"; echo mine > "$G/f"
ok "foreign folder safe"  "$(j open development test)" "is not this repo's gate folder"
ok "and lock released"    "$(j status)" "lock: free"
;;
procs)
touch "$T/up"
P=$(j proc add server "test -f '$T/up'" "rm '$T/up'")
ok "proc listed"          "$(j proc list)" "running: $P · server"
ok "proc stopped"         "$(j proc stop "$P")" "stopped: server"
ok "none left"            "$(j proc list)" "0 left running"
P=$(j proc add stuck true true)
ok "stuck is reported"    "$(j proc stop "$P")" "STILL RUNNING"
rm -f "$HOME/.jod/proc/$P"
P=$(j proc add later false true)
ok "starting is kept"     "$(j proc list)" "starting: $P"

;;
hook)
H="$(dirname "$J")/../../../hooks/auto-task.sh"
h() { printf '%s' "{\"hook_event_name\":\"UserPromptSubmit\",\"prompt\":\"$2\"}" | CLAUDE_PROJECT_DIR="$1" sh "$H"; echo "exit $?"; }
ok "reminds on a request"  "$(h "$PWD" 'add a logout button')" "start the jod:task skill"
ok "a path isn't a command" "$(h "$PWD" 'fix src/a.js')" "start the jod:task skill"
ok "silent on a command"   "$(h "$PWD" '/jod:fix it')" "exit 0"
[[ "$(h "$PWD" '/jod:fix it')" == "exit 0" ]]; ok "and says nothing" "$?" 0
mkdir "$T/plain"; [[ "$(h "$T/plain" 'add x')" == "exit 0" ]]; ok "silent without a profile" "$?" 0
git worktree add -q -b jod/feat/x "$T/lane" development
[[ "$(h "$T/lane" 'add x')" == "exit 0" ]]; ok "silent in a lane" "$?" 0
git worktree add -q -b other "$T/other" development
ok "on in another worktree" "$(h "$T/other" 'add x')" "start the jod:task skill"
echo '- Auto task: `off`.' >> .claude/jod.md
[[ "$(h "$PWD" 'add x')" == "exit 0" ]]; ok "silent when off" "$?" 0
echo '- Auto task: `<on | off>`.' > .claude/jod.md
ok "template text isn't off" "$(h "$PWD" 'add x')" "start the jod:task skill"
;;
esac
exit $bad
