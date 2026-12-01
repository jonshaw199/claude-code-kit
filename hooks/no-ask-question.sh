#!/usr/bin/env bash
# NO-RADIO-BUTTONS (opt-in): hard-block the AskUserQuestion radio-button prompt.
# Wire it only if you prefer real questions asked as plain text in chat (or the agent just
# deciding and stating what it chose) over a multiple-choice picker. Remove it if you like
# the picker. Matcher: "AskUserQuestion".
cat >/dev/null
reason="NO-RADIO-BUTTONS RULE: the AskUserQuestion radio-button prompt is disabled here. Do NOT use it. Ask any genuine question as plain text in chat, or make the call yourself and state what you chose."
printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":%s}}\n' "$(printf '%s' "$reason" | jq -Rs .)"
exit 0
