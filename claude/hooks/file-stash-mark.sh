#!/usr/bin/env bash
# Records files read through filestash so file-stash-guard.sh lets the native Read that
# Edit requires go through on the first try.

input=$(cat)
session_id=$(echo "$input" | jq -r '.session_id // "default"')
cwd=$(echo "$input" | jq -r '.cwd // empty')
state_file="/tmp/claude-filestash-guard-${session_id}.txt"

echo "$input" | jq -r '.tool_input.path // empty, (.tool_input.paths // [])[]' | while IFS= read -r p; do
  [ -z "$p" ] && continue
  case "$p" in /*) ;; *) p="${cwd:-$PWD}/$p" ;; esac
  echo "$p" >> "$state_file"
done
exit 0
