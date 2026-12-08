#!/usr/bin/env bash
# SessionStart — fires at session start, resume, clear, or after compaction.
# stdin (JSON): { session_id, cwd, source: "startup"|"resume"|"clear"|"compact", ... }
# Anything printed to stdout is injected as context for the session.
# On "compact": re-inject the workspace CLAUDE.md + .claude/rules so they survive the summary.
input=$(cat)
source=$(printf '%s' "$input" | jq -r '.source // empty')
[ "$source" = "compact" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$(cd "$(dirname "$0")/../.." && pwd)}"
echo "Context was just compacted. Re-injected project instructions follow; they are binding."
for f in "$root/CLAUDE.md" "$root"/.claude/rules/*.md; do
  [ -f "$f" ] || continue
  echo
  echo "===== ${f#$root/} ====="
  cat "$f"
done
