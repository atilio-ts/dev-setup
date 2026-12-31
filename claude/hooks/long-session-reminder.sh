#!/usr/bin/env bash
# Suggests /handoff once every 200k tokens of context, only if the new request changes topic.

STEP=200000

input=$(cat)
IFS=$'\t' read -r session transcript < <(jq -r '[.session_id // "", .transcript_path // ""] | @tsv' <<< "$input")
[ -n "$session" ] && [ -f "$transcript" ] || exit 0

used=$(tail -n 200 "$transcript" | jq -R -r 'fromjson? | select(.type == "assistant" and (.isSidechain | not)) | .message.usage // empty
  | (.input_tokens // 0) + (.cache_read_input_tokens // 0) + (.cache_creation_input_tokens // 0)' | tail -1)
[[ "$used" =~ ^[0-9]+$ ]] || exit 0

level=$((used / STEP))
state="${TMPDIR:-/tmp}/claude-long-session-$session"
last=$(cat "$state" 2>/dev/null || echo 0)
[[ "$last" =~ ^[0-9]+$ ]] || last=0
[ "$level" -eq "$last" ] || echo "$level" > "$state"
[ "$level" -gt "$last" ] || exit 0

jq -n --arg k "$((used / 1000))" '{hookSpecificOutput: {hookEventName: "UserPromptSubmit", additionalContext:
  ("This session holds about \($k)k tokens and every turn pays for them again. If this request starts an unrelated task, say so in one line and offer /handoff before starting. If it continues the current work, ignore this note.")}}'
