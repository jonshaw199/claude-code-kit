#!/usr/bin/env bash
# UserPromptSubmit — fires when you submit a prompt, BEFORE Claude sees it.
# stdin (JSON): { session_id, cwd, prompt, ... }
# Anything printed to stdout is injected into Claude's context for this turn.
# exit 2 = block the prompt entirely (stderr shown to you).
#
# This hook is pure machinery: it stamps every numbered rule file under
# rules/prompt-stamps/ (lexically sorted) so the rules are DATA, not code. Add a
# rule by dropping an NN-*.md file; no script edit. Keep private/org-specific rules
# in a gitignored NN-*.local.md and they load the same way (README.md and *.example
# are skipped by the numeric-prefix glob). See rules/prompt-stamps/.
#
# It also auto-arms the PERSISTENCE deadline (read by stop.sh) when the prompt names an
# explicit timeframe, so enforcement never depends on the agent remembering to set it.
# A bare "don't stop" with no duration does NOT arm; a cancel word clears it.
input=$(cat)

state_dir="${CLAUDE_PROJECT_DIR:-.}/.claude/state"
prompt_lc=$(printf '%s' "$input" | jq -r '.prompt // ""' 2>/dev/null | tr 'A-Z' 'a-z')
if printf '%s' "$prompt_lc" | grep -qiE "for +([0-9]+|an?|the next|a few|a couple|several) +(hour|hr|minute|min)s?\b|\buntil +[0-9]{1,2}(:[0-9]{2})? *(am|pm|o'?clock)\b"; then
  h=$(printf '%s' "$prompt_lc" | grep -oE '[0-9]+ *(hour|hr)' | grep -oE '[0-9]+' | head -1)
  m=$(printf '%s' "$prompt_lc" | grep -oE '[0-9]+ *min' | grep -oE '[0-9]+' | head -1)
  secs=$(( ${h:-0} * 3600 + ${m:-0} * 60 ))
  [ "$secs" -gt 0 ] || secs=3600
  mkdir -p "$state_dir"
  echo $(( $(date +%s) + secs )) > "$state_dir/keep-working-until"
elif printf '%s' "$prompt_lc" | sed -E "s/(don'?t|do not|never) stop//g" | grep -qiE "\b(stop|cancel|abort|pause|that'?s enough|never ?mind|hold on|nvm)\b"; then
  rm -f "$state_dir/keep-working-until"
fi

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
stamps="$here/../rules/prompt-stamps"
for f in "$stamps"/[0-9]*.md; do
  [ -f "$f" ] || continue
  cat "$f"
  echo
done
exit 0
