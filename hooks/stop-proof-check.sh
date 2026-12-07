#!/usr/bin/env bash
# Stop — PROOF-RULE enforcer. Blocks, on the final turn text:
#   - a correctness/completeness/consistency CLAIM made with no investigation tool call that turn;
#   - a definitive claim about MUTABLE CURRENT STATE (a flag on/off, a service up/down, a branch, a
#     count, data present/gone) made with no tool call that turn — state verified in an EARLIER turn
#     is stale, since the user or environment can change it between turns;
#   - telling the user they're right (NO-AFFIRMATION) — a user assertion is an unverified hypothesis;
#   - ending the turn by PROMISING future action instead of doing it (NO-YIELD-ON-PROMISE).
# Separate from stop.sh (which owns brevity + persistence) so neither touches the other's logic.
input=$(cat)

# Bounce up to MAX_BOUNCE times (counter in state), then relent — stop_hook_active would only
# bounce ONCE, letting a still-bad rewrite through. A clean turn clears the counter.
MAX_BOUNCE=3
attempts_file="${CLAUDE_PROJECT_DIR:-.}/.claude/state/stop-proof-attempts"
block() {
  cur=0; [ -f "$attempts_file" ] && cur=$(tr -dc '0-9' < "$attempts_file")
  n=$(( ${cur:-0} + 1 ))
  printf '%s | proof-check\n' "$(date '+%Y-%m-%d %H:%M:%S')" \
    >> "${CLAUDE_PROJECT_DIR:-.}/.claude/state/violations.log"
  if [ "$n" -ge "$MAX_BOUNCE" ]; then
    rm -f "$attempts_file"
    exit 0
  fi
  printf '%s' "$n" > "$attempts_file"
  printf '{"decision":"block","reason":%s}\n' "$(printf '%s' "$1" | jq -Rs .)"
  exit 0
}

transcript=$(printf '%s' "$input" | jq -r '.transcript_path // empty')
[ -z "$transcript" ] && exit 0
[ ! -f "$transcript" ] && exit 0

last_text=$(jq -rs '
  [ .[] | select(.type == "assistant")
    | (.message.content // []) | map(select(.type == "text") | .text) | join("\n")
    | select(length > 0) ] | last // ""
' "$transcript" 2>/dev/null)
[ -z "$last_text" ] && exit 0

# NO-AFFIRMATION: never tell the user they're right / validate their claim as correct. A user
# assertion is an UNVERIFIED hypothesis, not a fact — verify it, then report what the check showed.
if printf '%s' "$last_text" | grep -qiE "\b(you'?re|you are) (absolutely |totally |completely |so |quite |100% )?(right|correct)\b|\bgood (catch|point|call)\b|(^|[[:space:]])exactly([.!,]|[[:space:]]+(right|correct|so|yes|this|that))|\bthat'?s (right|correct|true)\b|\byou'?re not wrong\b|\bfair (point|enough)\b|\b(nice|great|good) catch\b|\bvalid point\b"; then
  block "NO-AFFIRMATION RULE: do not tell the user they are right or validate their claim as correct. Treat every user assertion as an UNVERIFIED hypothesis — verify it with a tool call, then state only what the check SHOWED (which may confirm OR refute them). Delete the agreement phrase; lead with the verified finding, not praise."
fi

# NO-YIELD-ON-PROMISE: never end a turn by promising future action instead of doing it. If the
# final message says you are about to / will / are "now" doing something (digging in, checking,
# investigating, pulling, verifying, etc.), you must have DONE it this turn, not yielded.
if printf '%s' "$last_text" | grep -qiE "\b(digging|looking|investigating|checking|pulling|verifying|working|drilling) (in|into|on|at|through)[^.]*\bnow\b|\b(digging|investigating|checking|pulling) in now\b|let me (go |now )?(check|look|dig|pull|verify|investigate|confirm|grep|read|run|start|trace|map)|i'?ll (now |go |then )?(check|look|dig|pull|verify|investigate|confirm|grep|read|run|start|do|handle|fix|get|trace|map)\b|\b(starting|on it|doing (that|this|it)|running (it|that|this)|kicking off)\b[^.]*\bnow\b" ; then
  block "NO-YIELD-ON-PROMISE RULE: your final message promises action ('digging in now', 'let me check', \"I'll verify\", etc.) but you are yielding instead of doing it. DO the work in THIS turn with real tool calls BEFORE replying. When told to do the work, keep calling tools until it's actually done; never end on a promise or a 'want me to…'. Go run the investigation/edits now, then report what you FOUND."
fi

correctness_claim="this is the (right |real |correct |complete |consistent )?fix|the fix (we )?need|(fully )?consistent (with|across|everywhere)|it'?s (the )?(correct|complete|consistent)|that'?s the fix|this (fully )?fixes it|the fix is (correct|complete|consistent|right)|it is consistent|fully covered|covers everything"
# Mutable-state claim: a definitive on/off/running/count statement about something the user or
# environment can change between turns. If asserted with no tool call this turn, it's stale.
state_claim="(flag|feature ?flag|the server|the service|dead jobs?|the queue|the branch|the worktree|the task|the pipeline) (is|are|was|were|isn'?t|aren'?t|'?s)( (currently|already|still|now))? (on|off|enabled|disabled|running|down|up|dead|empty|stale|present|gone|set)|is (currently |already |still |now )?(on|off|enabled|disabled|running|down|up)\b|(isn'?t|is not|not) running|already (on|off|enabled|running)"
printf '%s' "$last_text" | grep -qiE "$correctness_claim|$state_claim" || { rm -f "$attempts_file"; exit 0; }

investigated=$(jq -rs '
  (reduce range(0; length) as $i (null;
     if (.[$i].message.role == "user")
        and ((.[$i].message.content | type == "string")
             or ((.[$i].message.content // []) | all(.type != "tool_result")))
     then $i else . end)) as $u
  | [ .[(($u // -1) + 1):][] | select(.message.role == "assistant")
      | (.message.content // []) | any(.type == "tool_use") ] | any
' "$transcript" 2>/dev/null)

if [ "$investigated" != "true" ]; then
  block "PROOF RULE violation: you asserted a fix's correctness/completeness OR a mutable current-state fact (a flag on/off, a service running/down, a branch, a count, data present/gone) WITHOUT any tool call THIS turn. State verified in an earlier turn is STALE — the user can change a flag/process/data between turns. Re-verify it NOW with a command that can fail, base the claim on that output, THEN answer. If you can't verify this turn, say 'not checked this turn' instead of asserting."
fi
rm -f "$attempts_file"
exit 0
