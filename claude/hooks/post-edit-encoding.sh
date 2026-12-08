#!/usr/bin/env bash
# Warns if a just-edited file is not UTF-8 encoded.
# Triggered as a PostToolUse hook on Edit and Write.

command -v jq >/dev/null || exit 0
FILE=$(jq -r '.tool_input.file_path // empty')

[[ -z "$FILE" ]] && exit 0
[[ ! -f "$FILE" ]] && exit 0

ENCODING=$(file -b --mime-encoding "$FILE" 2>/dev/null)

case "$ENCODING" in
  utf-8|us-ascii|binary|"") exit 0 ;;
esac

jq -n --arg f "$FILE" --arg e "$ENCODING" '{hookSpecificOutput:{hookEventName:"PostToolUse",additionalContext:("WARNING: \($f) encoding may not be UTF-8 (detected: \($e)). Re-read the file and verify accent characters (á é í ó ú ñ) are intact.")}}'
