# Shared helpers for OneShot. Sourced, not run. POSIX sh only.
# $P is the run's .oneshot directory; run state is one key=value per line.

run_get() { sed -n "s/^$1=//p" "$P/run" 2>/dev/null | head -n 1; }

run_set() { # key value
  value=$(printf '%s' "$2" | tr '\n\r' '  ')
  { grep -v "^$1=" "$P/run" 2>/dev/null; printf '%s=%s\n' "$1" "$value"; } > "$P/run.tmp.$$" && mv "$P/run.tmp.$$" "$P/run"
}

count() { # pattern: criteria lines matching it
  n=$(grep -cE "^[[:space:]]*[-*] \[$1\]" "$P/criteria.md" 2>/dev/null); echo "${n:-0}"
}

# Changes whenever a commit, a project file or a criterion changes. Notes such as now.md do not count.
fingerprint() {
  (
    cd "$P/.." || exit 0
    cat .oneshot/criteria.md 2>/dev/null
    if git rev-parse -q --verify HEAD >/dev/null 2>&1; then
      git rev-parse HEAD 2>/dev/null
      git diff HEAD -- . ':(exclude).oneshot' 2>/dev/null
      git ls-files -o --exclude-standard -- . ':(exclude).oneshot' 2>/dev/null | while IFS= read -r f; do ls -ln "$f" 2>/dev/null; done
    else
      find . \( -name .oneshot -o -name node_modules \) -prune -o -type f -exec ls -ln {} + 2>/dev/null
    fi
  ) | cksum | tr ' ' '-'
}

# Work by parallel builders that has not reached the project's current branch.
unmerged() {
  top=$(git -C "$P/.." rev-parse HEAD 2>/dev/null) || return 0
  git -C "$P/.." worktree list --porcelain 2>/dev/null | sed -n 's/^worktree //p' | while IFS= read -r w; do
    case $w in */.claude/worktrees/agent-*) ;; *) continue ;; esac
    commits=$(git -C "$w" rev-list --count "$top..HEAD" 2>/dev/null); files=$(git -C "$w" status --porcelain 2>/dev/null | grep -c .)
    [ "${commits:-0}" = 0 ] && [ "$files" = 0 ] || echo "Unmerged: ${commits:-0} commits and $files uncommitted files on $(git -C "$w" branch --show-current) in $w"
  done
}

json_field() { # name: first string value of that field in the JSON held in $input
  printf '%s' "$input" | grep -o "\"$1\" *: *\"[^\"]*\"" | head -n 1 | sed 's/.*: *"\(.*\)"$/\1/'
}

elapsed() { # seconds -> "2h 5m"
  echo "$(( $1 / 3600 ))h $(( $1 % 3600 / 60 ))m"
}

find_root() { # project root: where Claude Code says, else the nearest folder with .oneshot, else here
  root=${CLAUDE_PROJECT_DIR:-}
  if [ -z "$root" ]; then
    root=$PWD
    while [ ! -d "$root/.oneshot" ] && [ "$root" != / ]; do root=$(dirname "$root"); done
    [ -d "$root/.oneshot" ] || root=$PWD
  fi
  P=$root/.oneshot
}
