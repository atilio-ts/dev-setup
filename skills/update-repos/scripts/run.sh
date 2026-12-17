#!/bin/bash
# Runs the whole check in one call: pull every repo, check what is installed from them,
# and list what is left to commit or push in the repos used lately.
# Usage: run.sh [-d DAYS] <root>...   (DAYS defaults to 30, only affects the pending list)
set -u
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
days=30; [ "${1:-}" = "-d" ] && { days=$2; shift 2; }
[ $# -eq 0 ] && { echo "usage: $0 [-d DAYS] <root>..." >&2; exit 2; }
check_roots "$@"
echo "## PULL"; "$here/pull-all.sh" "$@"
echo "## INSTALLED"; python3 "$here/installed.py" "$@"
echo "## PENDING"; "$here/pending.sh" -d "$days" "$@"
