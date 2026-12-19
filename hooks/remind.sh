#!/bin/sh
# SessionStart hook: points a resumed or compacted session back to the state on disk.
P=${CLAUDE_PROJECT_DIR:-.}/.oneshot
[ -f "$P/run" ] || exit 0
S=$(cd "$(dirname "$0")/../skills/oneshot/scripts" && pwd); . "$S/lib.sh"
status=$(run_get status); [ "$status" != done ] || exit 0
input=$(cat)
if [ "$(json_field session_id)" = "$(run_get session)" ] && [ "$status" = running ]; then
  echo "This session owns an active OneShot run. Before continuing, read .oneshot/now.md, .oneshot/criteria.md, .oneshot/brief.md and, if it exists, .oneshot/plan.md; they are more reliable than a summary of the conversation."
  echo "State script: sh \"$S/oneshot.sh\" status"
  CLAUDE_PROJECT_DIR=${CLAUDE_PROJECT_DIR:-.} sh "$S/oneshot.sh" status
else
  echo "This folder has an unfinished OneShot run (status: $status). It belongs to another session. Do not continue it unless the user asks; /oneshot resume takes it over."
fi
