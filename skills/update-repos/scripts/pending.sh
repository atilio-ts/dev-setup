#!/bin/bash
# Lists what is left to commit or push in every git repo under the given roots.
# Read-only. Prints only repos with something pending.
# Usage: pending.sh [-d DAYS] <root>...   (-d: only repos used by hand in the last DAYS days)
# Output: repo<TAB>branch<TAB>last-use<TAB>findings, where findings can be
#   dirty=N (uncommitted files) · ahead=N (current branch, not pushed)
#   no-upstream=N (current branch has no upstream; N commits on no remote) · ahead-other=b:N,...
#   local-only=b1,b2 (branches not merged and not on the remote) · no-remote=N (repo without remote)
#   empty (no commits) · stash=N · in-progress=<op>
# A last line SKIPPED<TAB>N counts the repos left out by -d.
set -u
. "$(dirname "$0")/lib.sh"
days=""; [ "${1:-}" = "-d" ] && { days=$2; shift 2; }
[ $# -eq 0 ] && { echo "usage: $0 [-d DAYS] <root>..." >&2; exit 2; }
check_roots "$@"
since=0; [ -n "$days" ] && since=$(( $(date +%s) - days * 86400 ))
skipped=0

check_repo() {
  local d=$1 f="" n branch def lo="" other="" b track op
  branch=$(git -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null)
  n=$(git -C "$d" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] && f="$f dirty=$n"
  op=$(in_progress "$d"); [ -n "$op" ] && f="$f in-progress=$op"
  if ! git -C "$d" rev-parse -q --verify HEAD >/dev/null; then
    f="$f empty"
  elif [ -z "$(git -C "$d" remote)" ]; then
    f="$f no-remote=$(git -C "$d" rev-list --count HEAD)"
  else
    if git -C "$d" rev-parse -q --verify '@{u}' >/dev/null 2>&1; then
      n=$(git -C "$d" rev-list --count '@{u}..HEAD')
      [ "$n" -gt 0 ] && f="$f ahead=$n"
    else
      f="$f no-upstream=$(git -C "$d" rev-list --count HEAD --not --remotes)"
    fi
    def=$(git -C "$d" symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null)
    while IFS='	' read -r b track; do
      [ "$b" = "$branch" ] && continue
      case "$track" in *ahead*) other="$other,$b:$(echo "$track" | sed -E 's/.*ahead ([0-9]+).*/\1/')";; esac
      [ -n "$(git -C "$d" for-each-ref --format='%(upstream)' "refs/heads/$b")" ] && continue
      [ -n "$(git -C "$d" rev-list -1 "$b" --not ${def:+"$def"} --remotes 2>/dev/null)" ] && lo="$lo,$b"
    done < <(git -C "$d" for-each-ref --format='%(refname:short)	%(upstream:track)' refs/heads)
    [ -n "$other" ] && f="$f ahead-other=${other#,}"
    [ -n "$lo" ] && f="$f local-only=${lo#,}"
  fi
  n=$(git -C "$d" stash list 2>/dev/null | wc -l | tr -d ' ')
  [ "$n" -gt 0 ] && f="$f stash=$n"
  echo "${f# }"
}

while IFS='	' read -r root d; do
  used=$(last_use "$d")
  if [ "$used" -lt "$since" ]; then skipped=$((skipped + 1)); continue; fi
  f=$(check_repo "$d")
  [ -n "$f" ] && printf '%s\t%s\t%s\t%s\n' "$(repo_name "$root" "$d")" \
    "$(git -C "$d" rev-parse --abbrev-ref HEAD 2>/dev/null)" "$(day "$used")" "$f"
done < <(for root in "$@"; do list_repos "$(cd "$root" && pwd)"; done)
[ -n "$days" ] && printf 'SKIPPED\t%s repos not used in %s days\n' "$skipped" "$days"
exit 0
