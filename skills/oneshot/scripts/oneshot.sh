#!/bin/sh
# Run state for a OneShot project.
#   oneshot.sh start [deadline text]   begin a run in the current folder
#   oneshot.sh resume                  make this session the owner and continue
#   oneshot.sh status                  state, time and open criteria
#   oneshot.sh set <running|paused|blocked|done> [reason]
set -u
here=$(cd "$(dirname "$0")" && pwd); . "$here/lib.sh"

find_root
need_run() { [ -f "$P/run" ] || { echo "No OneShot run in $root" >&2; exit 1; }; }
own() { run_set session "${CLAUDE_CODE_SESSION_ID:-}"; rm -f "$P/gate"; }

case ${1:-status} in
  start)
    if [ -f "$P/run" ] && [ "$(run_get status)" != done ]; then
      echo "A run already exists here ($(run_get status)). Use resume, or set it to done first." >&2; exit 1
    fi
    git -C "$root" rev-parse --git-dir >/dev/null 2>&1 || { echo "Not a Git repository yet. Run git init in $root first." >&2; exit 1; }
    mkdir -p "$P" || exit 1
    [ "$(count '[ xX!]')" -gt 0 ] || { echo "Write $P/criteria.md first, with lines like: - [ ] criterion" >&2; exit 1; }
    printf 'run\nrun.tmp.*\ngate\nlock/\n' > "$P/.gitignore"; rm -f "$P/run"
    # Parallel builders work in copies here. Without this, "git add -A" would commit those copies.
    ignore=$(cd "$root" && git rev-parse --git-path info/exclude); case $ignore in /*) ;; *) ignore=$root/$ignore ;; esac
    grep -qsF '**/.claude/worktrees/' "$ignore" || { mkdir -p "$(dirname "$ignore")"; printf '\n**/.claude/worktrees/\n' >> "$ignore"; }
    run_set status running; run_set started "$(date +%s)"; own
    [ -z "${2:-}" ] || run_set deadline "$2"
    echo "Run started in $root" ;;
  resume)
    need_run; own; run_set status running; run_set reason ""; run_set revivals 0; "$0" status ;;
  set)
    need_run
    case ${2:-} in
      running|paused|blocked) ;;
      done) [ "$(count ' ')" = 0 ] || { echo "$(count ' ') criteria are still open. Meet them, or mark them [!] with the reason." >&2; exit 1; } ;;
      *) echo "Status must be running, paused, blocked or done" >&2; exit 2 ;;
    esac
    run_set status "$2"; run_set reason "${3:-}"; [ "$2" != done ] || run_set finished "$(date +%s)"
    echo "Status: $2"; [ "$2" != done ] || unmerged ;;
  status)
    need_run; now=$(date +%s); end=$(run_get finished); start=$(run_get started)
    echo "Status:   $(run_get status) $(run_get reason)"
    echo "Criteria: $(count '[xX]') met, $(count ' ') open, $(count '!') blocked"
    echo "Time now: $(date '+%Y-%m-%d %H:%M'), $(elapsed $(( ${end:-$now} - ${start:-$now} ))) since the start, waiting included"
    [ -z "$(run_get deadline)" ] || echo "Deadline: $(run_get deadline)"
    [ -z "$(run_get last_failure)" ] || echo "Last interruption: $(run_get last_failure)"
    unmerged ;;
  *) sed -n '2,6p' "$0"; exit 2 ;;
esac
