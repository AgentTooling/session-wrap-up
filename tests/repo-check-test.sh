#!/usr/bin/env bash
# Runs repo-check.sh on made-up repositories in a scratch folder, one for each
# thing a session can leave behind, and compares what it says.
# shellcheck disable=SC2015  # "test && ok || bad" is safe: ok always succeeds.
set -uo pipefail
CHECK=$(cd "$(dirname "$0")/.." && pwd)/.agents/skills/session-wrap-up/scripts/repo-check.sh
ROOT=$(mktemp -d "${TMPDIR:-/tmp}/repo-check-test.XXXX") || exit 1
trap 'rm -rf "$ROOT"' EXIT
export HOME="$ROOT/home" GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME" "$ROOT/remotes" "$ROOT/work"
git config --global user.name test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main
git config --global advice.detachedHead false
pass=0; fail=0
ok()  { echo "  PASS $*"; pass=$((pass+1)); }
bad() { echo "  FAIL $*"; fail=$((fail+1)); }

new() { # new <name>: a clone of its own remote with one pushed commit; cd into it
  git init -q --bare "$ROOT/remotes/$1.git"
  git clone -q "$ROOT/remotes/$1.git" "$ROOT/work/$1" 2>/dev/null
  cd "$ROOT/work/$1" || exit 1
  echo one > file; git add file; git commit -qm one; git push -q origin HEAD:main 2>/dev/null
  git branch -q --set-upstream-to=origin/main 2>/dev/null || { git fetch -q; git branch -q --set-upstream-to=origin/main; }
}
commit() { echo "$1" >> "${2:-file}"; git add -A; git commit -qm "$1"; }
ledger() { # ledger <status>
  mkdir -p .goal-ledger
  printf '# Goal\n\n- Goal ID: goal-test\n- Goal status: %s\n' "$1" > .goal-ledger/GOAL.md
}
says() { # says <name> <text>: the check of that repository contains the text
  local out; out=$(bash "$CHECK" "$ROOT/work/$1" 2>&1)
  case "$out" in *"$2"*) ok "$1: $2" ;; *) bad "$1: expected '$2', got: $out" ;; esac
}

echo "== one repository per finding"
new clean;       says clean "1 repositories checked, 0 need a look"
new dirty;       echo x > new-file; says dirty "uncommitted: 1 files"
new ahead;       commit two; says ahead "main: ahead 1 of origin/main"
new stash;       echo x >> file; git stash -q; says stash "stashes: 1"
new worktree;    git worktree add -q "$ROOT/extra" -b side; says worktree "worktrees: 2"
new detached;    git checkout -q --detach; commit lost; says detached "commits on no branch: 1"
new unmerged;    git checkout -q -b topic; commit two other; git checkout -q main
                 says unmerged "other branch topic: 1 commits not in"
new merged;      git branch topic; says merged "other branch topic: everything is in"
new unpushed;    git checkout -q -b topic; says unpushed "topic: current branch, never pushed"
new conflict;    git checkout -q -b topic; commit a; git checkout -q main; commit b; git merge -q topic >/dev/null 2>&1
                 says conflict "unfinished operation: MERGE_HEAD"
git init -q "$ROOT/work/local"; cd "$ROOT/work/local" || exit 1; commit one
                 says local "no remote: this repository exists only here"

echo "== goal ledgers"
new l-open;      ledger active; commit ledger; git push -q; says l-open "goal ledger goal-test: OPEN (active)"
new l-done;      ledger completed; commit ledger; git push -q; says l-done "has the same record: finished"
new l-local;     ledger completed; commit ledger; says l-local "completed, but not merged and pushed"
new l-edited;    ledger completed; commit ledger; git push -q; echo x >> .goal-ledger/GOAL.md
                 says l-edited "completed, but not merged and pushed"
new l-stale;     ledger completed; commit ledger; git push -q
                 git symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/gone
                 says l-stale "has the same record: finished"
new l-dropped;   ledger abandoned; commit ledger; git push -q; says l-dropped "goal ledger goal-test: abandoned"

echo "== nested repositories, fetching and mistakes"
new outer;       echo inner/ > .gitignore; git add -A; git commit -qm ignore; git push -q
                 git init -q inner; echo x > inner/file
                 says outer "outer/inner"
new behind;      git clone -q "$ROOT/remotes/behind.git" "$ROOT/other" -b main; (cd "$ROOT/other" && commit two && git push -q)
                 says behind "0 need a look"
                 bash "$CHECK" --fetch "$ROOT/work/behind" >/dev/null; says behind "main: behind 1 of origin/main"
new noremote;    rm -rf "$ROOT/remotes/noremote.git"
                 case "$(bash "$CHECK" --fetch "$ROOT/work/noremote")" in *"FETCH FAILED"*) ok "failed fetch is reported" ;; *) bad "failed fetch is silent" ;; esac
bash "$CHECK" "$ROOT/no-such-folder" >/dev/null 2>&1; code=$?
[ "$code" = 2 ] && ok "a mistyped folder is an error" || bad "a mistyped folder gives exit code $code"

echo "== read-only"
state() { (cd "$ROOT/work" && find . -type f -exec cksum {} + | LC_ALL=C sort | cksum); }
before=$(state); bash "$CHECK" "$ROOT/work" >/dev/null; [ "$before" = "$(state)" ] && ok "nothing changed" || bad "the check changed files"

echo "== result: $pass passed, $fail failed"
[ "$fail" = 0 ]
