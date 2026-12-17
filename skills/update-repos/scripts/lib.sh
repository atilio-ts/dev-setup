# Shared helpers for pull-all.sh and pending.sh. installed.py mirrors list_repos.
MAX_DEPTH=4  # deepest repo folder below a root; nested repos are included

# check_roots <root>...: fails on a root that is not a folder, so a typo never reads as "all up to date"
check_roots() {
  local r; for r in "$@"; do [ -d "$r" ] || { echo "not a folder: $r" >&2; exit 2; }; done
}

# list_repos <root>: prints "<root><TAB><repo path>" for every repo under root
list_repos() {
  find "$1" -maxdepth $((MAX_DEPTH + 1)) -name .git -type d -prune 2>/dev/null |
    sed 's#/\.git$##' | sort | while read -r d; do printf '%s\t%s\n' "$1" "$d"; done
}

# repo_name <root> <repo>: "<root folder>/<path>", or just the root folder when the root is the repo
repo_name() {
  if [ "$2" = "$1" ]; then echo "${1##*/}"; else echo "${1##*/}/${2#"$1"/}"; fi
}

# remote_endpoint <repo>: "host port" of the upstream remote, ssh aliases resolved. Prints nothing (no probe)
# for local remotes, IPv6 hosts and servers reached through a proxy or jump host, which nc can't test directly.
remote_endpoint() {
  local remote url host port
  remote=$(git -C "$1" config "branch.$(git -C "$1" rev-parse --abbrev-ref HEAD 2>/dev/null).remote" 2>/dev/null)
  url=$(git -C "$1" remote get-url "${remote:-origin}" 2>/dev/null) || return
  case "$url" in
    http://*|https://*)
      [ -n "${https_proxy:-}${HTTPS_PROXY:-}${http_proxy:-}${HTTP_PROXY:-}$(git -C "$1" config http.proxy)" ] && return
      host=$(echo "$url" | sed -E 's#^https?://([^@/]*@)?([^/:]+).*#\2#')
      port=$(echo "$url" | sed -nE 's#^https?://([^@/]*@)?[^/:]+:([0-9]+)($|/).*#\2#p')
      case "$url" in https://*) port=${port:-443};; *) port=${port:-80};; esac ;;
    ssh://*|*@*:*)
      host=$(echo "$url" | sed -E 's#^(ssh://)?([^@]*@)?([^/:]+).*#\3#')
      port=$(echo "$url" | sed -nE 's#^ssh://([^@]*@)?[^/:]+:([0-9]+)($|/).*#\2#p')
      if command -v ssh >/dev/null; then
        set -- $(ssh -G ${port:+-p "$port"} "$host" 2>/dev/null |
          awk '$1=="hostname"{h=$2} $1=="port"{p=$2} ($1=="proxyjump"||$1=="proxycommand")&&$2!="none"{x=1}
               END{print (x ? "-" : h), p}')
        [ "${1:-}" = "-" ] && return
        host=${1:-$host}; port=${2:-$port}
      fi
      port=${port:-22} ;;
    *) return ;;
  esac
  case "$host" in ""|\[*) return ;; esac
  echo "$host ${port:-443}"
}

# last_use <repo>: epoch of the last checkout, commit or merge made by hand (pulls don't count), 0 if none
last_use() {
  git -C "$1" reflog --format='%ct %gs' -n 200 2>/dev/null | grep -v '^[0-9]* pull' | head -1 | cut -d' ' -f1 |
    grep . || echo 0
}

day() { [ "$1" -gt 0 ] && date -r "$1" +%F || echo -; }

# in_progress <repo>: prints the operation left half done (merge, rebase...), nothing if none
in_progress() {
  local g; g=$(git -C "$1" rev-parse --absolute-git-dir 2>/dev/null) || return
  [ -e "$g/MERGE_HEAD" ] && { echo merge; return; }
  [ -d "$g/rebase-merge" ] || [ -d "$g/rebase-apply" ] && { echo rebase; return; }
  [ -e "$g/CHERRY_PICK_HEAD" ] && { echo cherry-pick; return; }
  [ -e "$g/REVERT_HEAD" ] && { echo revert; return; }
  [ -n "$(git -C "$1" ls-files -u 2>/dev/null | head -1)" ] && echo "unresolved conflicts"
}
