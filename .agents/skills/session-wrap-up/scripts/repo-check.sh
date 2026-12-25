#!/usr/bin/env bash
# Lists what a session could leave behind in Git repositories. Changes nothing;
# --fetch updates remote-tracking refs only.
#
#   repo-check.sh [--fetch] [folder...]     (default: the current folder)
#
# Checks the repository each folder is in and every repository below it, also
# those the outer one ignores. Prints only what needs a look.
set -u
export GIT_OPTIONAL_LOCKS=0 GIT_TERMINAL_PROMPT=0

fetch=0
if [ "${1:-}" = "--fetch" ]; then fetch=1; shift; fi
case "${1:-}" in -*) sed -n '2,8s/^# \{0,1\}//p' "$0"; exit 2 ;; esac
[ $# -gt 0 ] || set -- .

for folder in "$@"; do
  [ -d "$folder" ] || { echo "no such folder: $folder" >&2; exit 2; }
done
list=$(mktemp) || exit 1
trap 'rm -f "$list"' EXIT
for folder in "$@"; do
  git -C "$folder" rev-parse --show-toplevel 2>/dev/null
  find "$folder" -maxdepth 8 \( -name node_modules -o -name target -o -name .venv -o -name venv \) -prune \
    -o -name .git -prune -print 2>/dev/null | while IFS= read -r git; do (cd "$(dirname "$git")" && pwd -P); done
done | sort -u > "$list"

if [ $fetch = 1 ]; then
  # shellcheck disable=SC2016  # The inner sh expands these.
  tr '\n' '\0' < "$list" | xargs -0 -P 8 -I{} sh -c \
    '[ -z "$(git -C "$1" remote 2>/dev/null)" ] || git -C "$1" fetch --quiet --all </dev/null 2>/dev/null || echo "$1: FETCH FAILED, remote state may be old"' _ {}
fi

check() {
  local top status head upstream n name track base missing ledger id state
  if ! top=$(git rev-parse --show-toplevel 2>&1); then echo "cannot read: $top"; return; fi
  status=$(git status --porcelain 2>&1) || { echo "cannot read: $status"; return; }
  if [ -n "$status" ]; then
    echo "uncommitted: $(printf '%s\n' "$status" | wc -l | tr -d ' ') files"
    printf '%s\n' "$status" | head -n 10 | sed 's/^/  /'
  fi
  for name in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD BISECT_LOG rebase-merge rebase-apply; do
    [ -e "$(git rev-parse --git-path "$name")" ] && echo "unfinished operation: $name"
  done
  n=$(git stash list | wc -l | tr -d ' ')
  [ "$n" = 0 ] || { echo "stashes: $n"; git stash list | head -n 5 | sed 's/^/  /'; }
  n=$(git worktree list --porcelain | grep -c '^worktree ')
  [ "$n" -le 1 ] || { echo "worktrees: $n"; git worktree list | sed 's/^/  /'; }

  head=$(git symbolic-ref --quiet --short HEAD) || { head=; echo "detached HEAD at $(git rev-parse --short HEAD 2>/dev/null)"; }
  if [ -z "$head" ]; then
    n=$(git rev-list --count HEAD --not --branches --remotes --tags 2>/dev/null)
    [ "${n:-0}" = 0 ] || echo "commits on no branch: $n, easily lost"
  fi
  base=$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD)
  # That pointer goes stale when the remote renames its main branch.
  git rev-parse --verify --quiet "$base^{commit}" >/dev/null || base=
  for name in origin/main origin/master main master; do
    [ -n "$base" ] || { git rev-parse --verify --quiet "$name^{commit}" >/dev/null && base=$name; }
  done
  [ -n "$(git remote)" ] || echo "no remote: this repository exists only here"

  git ls-files -co --exclude-standard -- ':(glob)**/.goal-ledger/GOAL.md' | while IFS= read -r ledger; do
    [ -f "$ledger" ] || continue
    id=$(sed -n 's/^- Goal ID: *//p' "$ledger" | head -n 1)
    state=$(sed -n 's/^- Goal status: *//p' "$ledger" | head -n 1)
    ledger=$(dirname "$ledger")
    case "$state" in
      completed)
        if [ -n "$base" ] && [ "$base" != "${base#origin/}" ] && git diff --quiet "$base" -- "$ledger" 2>/dev/null &&
          [ -z "$(git status --porcelain -- "$ledger")" ]; then
          echo "goal ledger $id: completed, and $base has the same record: finished"
        else echo "goal ledger $id: completed, but not merged and pushed as it is here"; fi ;;
      abandoned) echo "goal ledger $id: abandoned" ;;
      *) echo "goal ledger $id: OPEN (${state:-no status})" ;;
    esac
  done

  git for-each-ref refs/heads --format='%(refname:short)|%(upstream:short)|%(upstream:track,nobracket)' |
  while IFS='|' read -r name upstream track; do
    if [ -n "$upstream" ] && [ -n "$track" ] && [ "$track" != gone ]; then echo "$name: $track of $upstream"; fi
    if [ "$name" = "$head" ]; then
      [ -n "$upstream" ] || [ -z "$(git remote)" ] || echo "$name: current branch, never pushed or not tracking"
      [ "$track" != gone ] || echo "$name: current branch, deleted on the remote"
      continue
    fi
    if [ -z "$base" ] || [ "$name" = "${base#origin/}" ]; then continue; fi
    # A branch squash-merged from several commits still counts as missing here.
    missing=$(git cherry "$base" "$name" 2>/dev/null | grep -c '^+')
    if [ "$missing" = 0 ]; then echo "other branch $name: everything is in $base"
    else echo "other branch $name: $missing commits not in $base${track:+ (remote: $track)}; was its pull request merged?"; fi
  done
}

total=0; flagged=0
while IFS= read -r repo; do
  total=$((total + 1))
  found=$(cd "$repo" && check)
  [ -n "$found" ] || continue
  flagged=$((flagged + 1))
  printf '%s\n%s\n' "$repo" "$(printf '%s\n' "$found" | sed 's/^/  /')"
done < "$list"
echo "$total repositories checked, $flagged need a look"
