#!/usr/bin/env bash

input=$(cat)
# Background subagents cannot answer a prompt, so "ask" there becomes a denial
[ -n "$(echo "$input" | jq -r '.agent_id // empty')" ] && exit 0
query=$(echo "$input" | jq -r '.tool_input.query // empty')

jq -n --arg q "$query" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "ask",
    permissionDecisionReason: "🌐 Web Search\n\n  🔍 \($q)\n\n  ⚡ Tokens will be consumed — approve to continue."
  }
}'

exit 0