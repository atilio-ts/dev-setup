#!/bin/bash
# Fast-forwards every git repo under the given roots, in parallel.
# Local changes are kept with --autostash; nothing is ever reset or overwritten.
# Repos with a merge, rebase or unresolved conflict in progress are skipped.
# Usage: pull-all.sh [-a] <root>...   (-a also prints repos that were already up to date)
# Output, one line per repo: STATUS<TAB>repo<TAB>branch<TAB>last-use<TAB>detail
#   UPD updated · SAME up to date · FAIL pull failed or skipped · NOUP no upstream
#   STASH local changes clashed with upstream: those files now match upstream, every
#         local change is in the named stash commit, the non-clashing ones are also still applied
set -u
. "$(dirname "$0")/lib.sh"
all=0; [ "${1:-}" = "-a" ] && { all=1; shift; }
[ $# -eq 0 ] && { echo "usage: $0 [-a] <root>..." >&2; exit 2; }
check_roots "$@"
jobs_max=${PULL_JOBS:-8}
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=15" \
  GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=30

# put clashing files back to HEAD; a file deleted upstream is left untracked with the local content
restore_clashes() {
  local d=$1 f failed=""
  while IFS= read -r -d '' f; do
    if git -C "$d" cat-file -e "HEAD:$f" 2>/dev/null; then
      git -C "$d" restore --source=HEAD --staged --worktree -- "$f" 2>/dev/null || failed="$failed $f"
    else
      git -C "$d" rm -q --cached -- "$f" 2>/dev/null || failed="$failed $f"
    fi
  done < <(git -C "$d" diff -z --name-only --diff-filter=U)
  echo "${failed# }"
}

pull_one() {
  local d=$1 name=$2 branch used old new out rc remote op ep stash_before stash_after clashes failed ahead behind url
  branch=$(git -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null)
  used=$(day "$(last_use "$d")")
  if ! git -C "$d" rev-parse --abbrev-ref '@{u}' >/dev/null 2>&1; then
    remote=$(git -C "$d" remote | head -1)
    printf 'NOUP\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "${remote:-no remote}"
    return
  fi
  ep=$(remote_endpoint "$d")
  if [ -n "$ep" ] && grep -qxF "$ep" "$tmp/down"; then
    printf 'FAIL\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "skipped: ${ep% *} unreachable (VPN?)"
    return
  fi
  op=$(in_progress "$d")
  if [ -n "$op" ]; then
    printf 'FAIL\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "skipped: $op in progress"
    return
  fi
  old=$(git -C "$d" rev-parse --short HEAD)
  stash_before=$(git -C "$d" rev-parse -q --verify refs/stash)
  out=$(timeout 180 git -C "$d" pull --ff-only --autostash -q 2>&1); rc=$?
  new=$(git -C "$d" rev-parse --short HEAD)
  stash_after=$(git -C "$d" rev-parse -q --verify refs/stash)
  if [ "$stash_after" != "$stash_before" ] && [ -n "$(git -C "$d" ls-files -u | head -1)" ]; then
    clashes=$(git -C "$d" diff --name-only --diff-filter=U | tr '\n' ' ')
    failed=$(restore_clashes "$d")
    printf 'STASH\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" \
      "$old->$new, clash in ${clashes}- local changes in stash ${stash_after:0:10}${failed:+, NOT restored: $failed}"
  elif echo "$out" | grep -q "no such ref was fetched"; then
    printf 'FAIL\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "upstream branch deleted (merged?)"
  elif [ $rc -ne 0 ] && echo "$out" | grep -qiE 'diverg|not possible to fast-forward'; then
    read -r ahead behind < <(git -C "$d" rev-list --left-right --count 'HEAD...@{u}')
    remote=$(git -C "$d" config "branch.$branch.remote")
    url=$(git -C "$d" remote get-url "$remote" 2>/dev/null | sed -E 's#^([a-z]+://)[^/@]*@#\1#')
    printf 'FAIL\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "diverged: ahead $ahead, behind $behind of ${url:-$remote}"
  elif [ $rc -ne 0 ]; then
    printf 'FAIL\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" \
      "$(echo "$out" | grep -iE 'error|fatal|diverg|not possible|timed out|conflict' | head -1 | cut -c1-120)"
  elif [ "$old" != "$new" ]; then
    printf 'UPD\t%s\t%s\t%s\t%s\n' "$name" "$branch" "$used" "$old->$new $(git -C "$d" describe --tags --abbrev=0 2>/dev/null)"
  else
    printf 'SAME\t%s\t%s\t%s\t\n' "$name" "$branch" "$used"
  fi
}

for root in "$@"; do list_repos "$(cd "$root" && pwd)"; done > "$tmp/list"

# one reachability probe per git server, so an unreachable one (no VPN) costs 5s instead of a timeout per repo
: > "$tmp/down"
if command -v nc >/dev/null && ! nc -z -G 1 127.0.0.1 1 2>&1 | grep -qiE 'illegal|invalid|usage|unrecognized'; then
  while IFS='	' read -r root d; do remote_endpoint "$d"; done < "$tmp/list" | sort -u |
  while read -r host port; do
    nc -z -G 5 "$host" "$port" >/dev/null 2>&1 || echo "$host $port" >> "$tmp/down"
  done
fi

i=0
while IFS='	' read -r root d; do
  i=$((i + 1))
  pull_one "$d" "$(repo_name "$root" "$d")" > "$tmp/$i" &
  while [ "$(jobs -r | wc -l)" -ge "$jobs_max" ]; do sleep 0.2; done
done < "$tmp/list"
wait

cat "$tmp"/[0-9]* 2>/dev/null | sort > "$tmp/all"
if [ $all -eq 1 ]; then cat "$tmp/all"; else grep -v '^SAME' "$tmp/all"; fi
printf 'TOTAL\t%s repos\t%s\n' "$(wc -l < "$tmp/all" | tr -d ' ')" \
  "$(cut -f1 "$tmp/all" | sort | uniq -c | awk '{printf "%s=%s ", $2, $1}')"
