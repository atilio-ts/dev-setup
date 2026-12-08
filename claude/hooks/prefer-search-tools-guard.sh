#!/usr/bin/env bash
# Blocks an unbounded `find /` in Bash. grep is not blocked: rtk rewrites it to `rtk grep`,
# whose output is as compact as `rtk rg`. Text inside quotes or heredocs is ignored.

input=$(cat)
cmd=$(echo "$input" | jq -r '.tool_input.command // empty')
[ -z "$cmd" ] && exit 0

source "$(dirname "$0")/strip-quoted.sh"
check=$(strip_quoted "$cmd")

COMMAND_POSITION='(^|[|;&(`]|\$\()[[:space:]]*(sudo[[:space:]]+|xargs[[:space:]]+)?'

if echo "$check" | grep -qE "${COMMAND_POSITION}find[[:space:]]+/([[:space:]]|$)" && ! echo "$check" | grep -qE '\-maxdepth\b'; then
  echo "Bloqueado: find / sin acotar puede generar output enorme. Usa rg --files (respeta .gitignore) o agrega -maxdepth. Comando: $cmd" >&2
  exit 2
fi

exit 0
