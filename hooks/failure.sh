#!/bin/sh
# StopFailure hook: records why a turn ended, so the user and the overnight script can see it.
P=${CLAUDE_PROJECT_DIR:-.}/.persist
[ -f "$P/run" ] || exit 0
. "$(dirname "$0")/../skills/persist/scripts/lib.sh"
input=$(cat); [ "$(json_field session_id)" = "$(run_get session)" ] || exit 0
kind=$(json_field error)
run_set last_failure "${kind:-unknown} at $(date '+%Y-%m-%d %H:%M')"
case $kind in # only a person can fix these, so restarting would waste effort
  authentication_failed|oauth_org_not_allowed|account_on_hold|billing_error) run_set status blocked; run_set reason "$kind" ;;
esac
