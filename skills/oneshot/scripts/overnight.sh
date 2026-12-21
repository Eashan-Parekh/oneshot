#!/bin/sh
# Runs a OneShot project in a Claude Code background session.
#   overnight.sh start [--allow-push]   hand the run to a background session
#   overnight.sh check                  restart it if its session has died
#   overnight.sh stop                   pause the run and stop the session
set -u
here=$(cd "$(dirname "$0")" && pwd); . "$here/lib.sh"; find_root
claude=${ONESHOT_CLAUDE:-claude}
mode=${ONESHOT_PERMISSION_MODE:-auto}
die() { echo "$1" >&2; exit 1; }
[ -f "$P/run" ] || die "No OneShot run in $root. Finish discovery first."

settings() {
  deny='"Bash(sudo *)","Bash(npm publish *)"'; [ "$(run_get allow_push)" = yes ] || deny="$deny,\"Bash(git push *)\""
  # denyInsteadOfPrompting: a prompt would hang the session all night.
  # bgIsolation none: work in the project folder, not a separate worktree. baseRef head: parallel workers start from current work.
  # RETRY_WATCHDOG: wait for a usage limit to reset, then continue.
  # The allow rules cover only OneShot's own state script, or the run could never mark itself done.
  printf '{"permissions":{"denyInsteadOfPrompting":true,"allow":["Bash(sh %s/oneshot.sh *)","Bash(sh \\"%s/oneshot.sh\\" *)"],"deny":[%s]},"worktree":{"bgIsolation":"none","baseRef":"head"},"env":{"CLAUDE_CODE_RETRY_WATCHDOG":"1"}}' "$here" "$here" "$deny"
}
agent_field() { # session-id field: value from `claude agents`, empty if absent
  "$claude" agents --json --all 2>/dev/null | awk -v id="$1" -v f="\"$2\"" 'BEGIN{RS="}"} index($0,"\"sessionId\": \"" id) && match($0, f ": *\"?[^\",\n]*") {v=substr($0,RSTART,RLENGTH); sub(/^[^:]*: *"?/,"",v); print v; exit}'
}
alive() { # session id: is its process really there? The list can name a process that has just died.
  [ -n "$1" ] || return 1
  pid=$(agent_field "$1" pid); [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null
}
launch() { # claude arguments...
  out=$(cd "$root" && CLAUDE_CODE_RETRY_WATCHDOG=1 "$claude" --bg --permission-mode "$mode" --settings "$(settings)" "$@" 2>&1)
  id=$(printf '%s\n' "$out" | sed -n 's/.*backgrounded[^0-9a-f]*\([0-9a-f]\{8\}\).*/\1/p' | head -n 1)
  [ -n "$id" ] || { echo "$out" >&2; return 1; }
  i=0; until alive "$id" || [ $i -ge 15 ]; do sleep 1; i=$((i + 1)); done # a new session takes a moment to be listed
  # On a slow machine it can take longer. Note when it started, so a check meanwhile doesn't start a second copy.
  if alive "$id"; then run_set launched ""; else run_set launched "$(date +%s)"; fi
  run_set session "$(agent_field "$id" sessionId)"; run_set mode overnight
  if [ -n "$pid" ] && command -v caffeinate >/dev/null 2>&1; then nohup caffeinate -i -w "$pid" >/dev/null 2>&1 & fi
}

case ${1:-} in
  start)
    command -v "$claude" >/dev/null 2>&1 || die "The claude command is not installed. See https://code.claude.com/docs/en/setup"
    "$claude" auth status >/dev/null 2>&1 || die "The claude command is signed out. Run: claude auth login"
    [ "$(count ' ')" -gt 0 ] || die "No open criteria in .oneshot/criteria.md."
    if [ "$(run_get mode)" = overnight ] && alive "$(run_get session)"; then die "Already running in the background: $(run_get session)"; fi
    [ "${2:-}" = --allow-push ] && run_set allow_push yes || run_set allow_push no
    rm -f "$P/gate"; run_set status running; run_set reason ""; run_set revivals 0
    launch "/oneshot resume" || die "The background session did not start."
    echo "Running in the background. Follow it with: claude attach $id" ;;
  check)
    [ "$(run_get mode)" = overnight ] && [ "$(run_get status)" = running ] || { echo "Nothing to restart: status is $(run_get status)."; exit 0; }
    find "$P/lock" -prune -mmin +10 -exec rmdir {} \; 2>/dev/null
    mkdir "$P/lock" 2>/dev/null || { echo "Another check is in progress."; exit 0; }
    trap 'rmdir "$P/lock" 2>/dev/null' EXIT
    sid=$(run_get session)
    if alive "$sid" || { sleep 5; alive "$sid"; }; then run_set launched ""; echo "Running: $sid"; exit 0; fi
    t=$(run_get launched); if [ -n "$t" ] && [ $(( $(date +%s) - t )) -lt 120 ]; then echo "Still starting: $sid"; exit 0; fi
    fp=$(fingerprint); n=$(run_get revivals)
    if [ "$fp" = "$(run_get revival_fp)" ]; then n=$(( ${n:-0} + 1 )); else n=1; fi
    if [ "$n" -gt 3 ]; then
      run_set status stalled; run_set reason "restarted 3 times without progress"; die "Stopped: restarted 3 times without progress."
    fi
    run_set revivals "$n"; run_set revival_fp "$fp"
    launch --resume "$sid" "Your session was interrupted. Read .oneshot/now.md and continue the OneShot run." || launch "/oneshot resume" || die "Could not restart the run."
    echo "Restarted: $id" ;;
  stop)
    sid=$(run_get session); run_set status paused; run_set reason "stopped by the user"
    "$claude" stop "$(printf '%.8s' "$sid")" >/dev/null 2>&1; echo "Paused. Continue with /oneshot resume or overnight.sh start." ;;
  *) sed -n '3,5p' "$0"; exit 2 ;;
esac
