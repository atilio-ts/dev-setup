#!/usr/bin/env bash
# Nudges Read toward mcp__filestash__read_file for exploration, without breaking
# the Edit tool (which requires a prior native Read on the same file).
# The first Read of a path this session goes through with a reminder; it is never denied.

[ -d "$HOME/.file-stash" ] || exit 0

input=$(cat)
# Subagents get no nudges: they can't afford the extra round-trip and may lack the MCP tools
[ -n "$(echo "$input" | jq -r '.agent_id // empty')" ] && exit 0
tool=$(echo "$input" | jq -r '.tool_name // empty')
file_path=$(echo "$input" | jq -r '.tool_input.file_path // empty')
session_id=$(echo "$input" | jq -r '.session_id // "default"')
[ -z "$file_path" ] && exit 0
# filestash only serves paths under $HOME, so scratchpad and /tmp reads go straight through
case "$file_path" in "$HOME"/*) ;; *) exit 0 ;; esac
# Partial reads are already cheap
[ -n "$(echo "$input" | jq -r '.tool_input.offset // .tool_input.limit // empty')" ] && exit 0

state_file="/tmp/claude-filestash-guard-${session_id}.txt"
touch "$state_file"

if grep -Fxq "$file_path" "$state_file" 2>/dev/null; then
  exit 0
fi

echo "$file_path" >> "$state_file"
jq -n --arg p "$file_path" '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:("Si solo exploras \($p), usa mcp__filestash__read_file la proxima vez; Read nativo es solo para archivos que vas a editar.")}}'
exit 0
