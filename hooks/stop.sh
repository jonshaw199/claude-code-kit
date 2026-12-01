#!/usr/bin/env bash
# Stop — fires when Claude finishes a turn. Owns PERSISTENCE (keep-working deadline).
# Brevity is NOT enforced here: a Stop hook runs AFTER the reply is already streamed to
# the screen, so blocking can't shorten it — it only forces a SECOND reply underneath,
# producing a long+short double-post. Brevity lives in the prompt stamp
# (user-prompt-submit.sh RESPONSE RULE), the only place it can shape output before it's written.
# stdin JSON: { transcript_path, stop_hook_active, ... }
input=$(cat)

# PERSISTENCE teeth: an active "keep working until X" directive. While the deadline
# file exists and hasn't passed, BLOCK the stop so Claude can't yield early — this
# deliberately runs BEFORE the stop_hook_active guard so it overrides the single-bounce.
deadline_file="${CLAUDE_PROJECT_DIR:-.}/.claude/state/keep-working-until"
if [ -f "$deadline_file" ]; then
  deadline=$(tr -dc '0-9' < "$deadline_file")
  now=$(date +%s)
  if [ -n "$deadline" ] && [ "$now" -lt "$deadline" ]; then
    remain=$(( (deadline - now) / 60 ))
    reason="PERSISTENCE RULE: active keep-working directive — ~${remain} min left. Do NOT yield; keep working (real tool calls / tests), do not emit an interim status or hand back control. This overrides stop_hook_active. The deadline auto-clears when it passes."
    printf '{"decision":"block","reason":%s}\n' "$(printf '%s' "$reason" | jq -Rs .)"
    exit 0
  fi
  rm -f "$deadline_file"
fi

# No further enforcement: brevity is shaped by the prompt stamp, not here. Blocking a
# Stop to "shorten" a reply only appends a second reply (the first is already on screen),
# so there is nothing useful a Stop hook can do about length. Clean up any stale counter.
rm -f "${CLAUDE_PROJECT_DIR:-.}/.claude/state/stop-brevity-attempts"
exit 0
