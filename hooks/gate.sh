#!/bin/sh
# Stop hook: keeps the session that owns an active run working while criteria are open,
# and ends the run when continuing has stopped achieving anything.
P=${CLAUDE_PROJECT_DIR:-.}/.persist
[ -f "$P/run" ] || exit 0
. "$(dirname "$0")/../skills/persist/scripts/lib.sh"
[ "$(run_get status)" = running ] || exit 0

input=$(cat); sid=$(json_field session_id); owner=$(run_get session)
[ -n "$owner" ] || { owner=$sid; run_set session "$sid"; }
[ "$sid" = "$owner" ] || exit 0

# A finishing subagent or workflow wakes the session by itself, so waiting is fine.
# A background shell command may be a dev server that never ends, so that is not a reason to stop.
printf '%s' "$input" | grep -qE '"type" *: *"(subagent|workflow|teammate)"' && exit 0

open=$(count ' '); fp=$(fingerprint)
same=0; stuck=0; last_fp=; last_open=
[ ! -f "$P/gate" ] || read -r same stuck last_fp last_open < "$P/gate"
if [ "$fp" = "$last_fp" ]; then same=$((same + 1)); else same=0; fi
if [ "$open" = "$last_open" ]; then stuck=$((stuck + 1)); else stuck=0; fi
echo "$same $stuck $fp $open" > "$P/gate"

if [ "$same" -ge 3 ] || [ "$stuck" -ge 10 ]; then
  if [ "$same" -ge 3 ]; then why="nothing changed in the last $same attempts"; else why="no criterion was closed in the last $stuck attempts"; fi
  run_set status stalled; run_set reason "$why"
  echo "{\"systemMessage\":\"Persist stopped this run: $why. $open criteria are still open. See .persist/now.md, then use /persist resume.\"}"
  exit 0
fi

if [ "$open" -gt 0 ]; then
  msg="$open criteria in .persist/criteria.md are still open. Continue with the most valuable one. If you need the user, set the run to blocked or paused first."
else
  msg="Every criterion is met or blocked, but the run is not finished. Complete the final check if you have not, then set the run to done and give the user the final report."
fi
if printf '%s' "$input" | grep -qE '"type" *: *"(shell|monitor)"'; then
  msg="$msg If you are only waiting for a background command, wait for it with a foreground command instead of ending your turn."
fi
[ "$same" -eq 0 ] || msg="$msg Nothing has changed since the last attempt, so try a different kind of approach, or mark the item [!] with what you tried."
echo "{\"decision\":\"block\",\"reason\":\"$msg\"}"
