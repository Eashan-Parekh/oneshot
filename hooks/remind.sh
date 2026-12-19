#!/bin/sh
# SessionStart hook: points a resumed or compacted session back to the state on disk.
P=${CLAUDE_PROJECT_DIR:-.}/.persist
[ -f "$P/run" ] || exit 0
S=$(cd "$(dirname "$0")/../skills/persist/scripts" && pwd); . "$S/lib.sh"
status=$(run_get status); [ "$status" != done ] || exit 0
input=$(cat)
if [ "$(json_field session_id)" = "$(run_get session)" ] && [ "$status" = running ]; then
  echo "This session owns an active Persist run. Before continuing, read .persist/now.md, .persist/criteria.md and .persist/brief.md; they are more reliable than a summary of the conversation."
  echo "State script: sh \"$S/persist.sh\" status"
  CLAUDE_PROJECT_DIR=${CLAUDE_PROJECT_DIR:-.} sh "$S/persist.sh" status
else
  echo "This folder has an unfinished Persist run (status: $status). It belongs to another session. Do not continue it unless the user asks; /persist resume takes it over."
fi
