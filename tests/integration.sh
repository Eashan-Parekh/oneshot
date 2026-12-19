#!/bin/bash
# Installs the plugin into empty configurations and drives real Claude Code against a fake local API.
# Uses no account, quota or network. Scenarios run side by side. CLAUDE=/path/to/claude overrides the binary.
repo=$(cd "$(dirname "$0")/.." && pwd); CLAUDE=${CLAUDE:-$(command -v claude)}
[ -x "$CLAUDE" ] || { echo "Set CLAUDE to a Claude Code binary"; exit 2; }
tmp=$(cd "$(mktemp -d)" && pwd -P); base=${PORT:-18950}
trap 'kill $(cat "$tmp"/*/api.pid 2>/dev/null) 2>/dev/null; rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"; printf '#!/bin/sh\nexec "%s" "$@"\n' "$CLAUDE" > "$tmp/bin/claude"; chmod +x "$tmp/bin/claude"

check() { if eval "$2"; then echo "ok   [$name] $1"; else echo "FAIL [$name] $1"; fi; }
run() { (cd "$W" && env -i HOME="$D/home" CLAUDE_CONFIG_DIR="$D/cfg" PATH="$tmp/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" USER=test TERM=xterm DISABLE_AUTOUPDATER=1 \
  CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 ANTHROPIC_BASE_URL="http://127.0.0.1:$port" ANTHROPIC_API_KEY=fake-key PERSIST_PERMISSION_MODE=acceptEdits $EXTRA "$@"); }
setup() { # name port limit steps-json
  name=$1 port=$2 EXTRA=; D="$tmp/$1"; W="$D/my project"; mkdir -p "$D/home" "$D/cfg" "$W/.claude" "$W/.persist"
  echo "{\"hasCompletedOnboarding\":true,\"customApiKeyResponses\":{\"approved\":[\"fake-key\"]},\"projects\":{\"$W\":{\"hasTrustDialogAccepted\":true}}}" > "$D/cfg/.claude.json"
  echo '{"permissions":{"allow":["Bash(sh -c *)","Bash(git rev-parse *)","Bash(git push *)"]}}' > "$W/.claude/settings.json"
  printf -- '- [ ] one\n' > "$W/.persist/criteria.md"; (cd "$W"; git init -q; git config user.email t@t; git config user.name t; git add -A; git commit -qm start)
  echo "$4" > "$D/steps.json"; python3 "$repo/tests/fake_api.py" "$port" "$3" "$D/api.log" "$D/steps.json" & echo $! > "$D/api.pid"
  mkdir "$D/src"; (cd "$repo" && git ls-files -co --exclude-standard | tar -cf - -T -) | tar -xf - -C "$D/src"
  run claude plugin marketplace add "$D/src" >"$D/install.txt" 2>&1; run claude plugin install persist@persist >>"$D/install.txt" 2>&1
}
O() { printf 'sh "%s/src/skills/persist/scripts/overnight.sh"' "$tmp/$1"; }
P() { printf 'sh "%s/src/skills/persist/scripts/persist.sh"' "$tmp/$1"; }
S() { run sh "$D/src/skills/persist/scripts/persist.sh" "$@"; }
night() { run sh "$D/src/skills/persist/scripts/overnight.sh" "$@"; }
state() { sed -n "s/^$1=//p" "$W/.persist/run" 2>/dev/null; }
until_() { i=0; while [ $i -lt "$1" ]; do eval "$2" && return 0; sleep 1; i=$((i+1)); done; return 1; }

install_() { setup install $base 0 "$(python3 -c 'import json,sys; print(json.dumps([sys.argv[1]+" status"]+[None]*9))' "$(P install)")"; S start >/dev/null
  check "installs and lists" 'run claude plugin list 2>&1 | grep -q "persist@persist"'
  run claude -p "/persist status" --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "/persist works without a prefix" 'grep -rqs "You own the outcome" "$D/cfg/projects"'
  check "skill path resolves" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$D/src/skills/persist/scripts/persist.sh"'
  check "state script needs no approval" 'grep "toolu_0" "$D/api.log" | grep -q "Status: *running"'
  run claude plugin uninstall persist@persist >/dev/null 2>&1; run claude plugin marketplace remove persist >/dev/null 2>&1
  check "uninstalls and leaves nothing enabled" '! run claude plugin list 2>&1 | grep -q "persist@persist" && ! grep -rqs "persist@persist\": *true" "$D/cfg/settings.json"'
  check "project notes survive uninstall" '[ -f "$W/.persist/criteria.md" ]'; }
copy_() { setup copy $((base+5)) 0 '[null]'; S start >/dev/null; run claude plugin uninstall persist@persist >/dev/null 2>&1; K="$D/cfg/skills/persist"
  mkdir -p "$D/cfg/skills"; cp -R "$D/src" "$K"; run claude -p "/persist status" </dev/null >/dev/null 2>&1
  check "whole repository works from the skills folder" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$K/skills/persist/scripts/persist.sh"'
  check "its completion check runs" 'grep -q "still open" "$D/api.log"'
  rm -rf "$K"; cp -R "$D/src/skills/persist" "$K"; run claude -p "/persist status" </dev/null >/dev/null 2>&1
  check "skill folder works alone" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$K/scripts/persist.sh"'; }
finish_() { setup finish $((base+1)) 0 "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps([p+" resume", None, "sh -c \"echo \\\"- [x] one\\\" > .persist/criteria.md\"", p+" set done", None]))' "$(P finish)")"
  S start >/dev/null; run claude -p "go" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "gate sends an early stop back to work" 'grep -q "still open" "$D/api.log"'; check "run ends once done" '[ "$(state status)" = done ]'; }
stall_() { setup stall $((base+2)) 0 "$(python3 -c 'import json,sys; print(json.dumps([sys.argv[1]+" resume"]+[None]*30))' "$(P stall)")"
  S start >/dev/null; run claude -p "go" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "unproductive loop is stopped" '[ "$(state status)" = stalled ]'; check "within 6 model turns" '[ "$(grep -c "\"main\": true" "$D/api.log")" -le 6 ]'; }
night_() { setup night $((base+3)) 16 "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps({"UNRELATED": [], "HANDOFF": [sys.argv[2]+" start", None], "": [p+" resume", "sh -c \"git rev-parse --show-toplevel > where.txt\"", "git push origin main", "curl -s http://127.0.0.1:1/", "sh -c \"echo \\\"- [x] one\\\" > .persist/criteria.md\"", p+" set done", None]}))' "$(P night)" "$(O night)")"
  run claude --bg "UNRELATED" >/dev/null 2>&1; S start >/dev/null; run claude -p "HANDOFF" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/start" 2>&1
  check "starts from inside another Claude session" 'grep -q "Running in the background" "$D/start"'
  check "waits at the usage limit" 'sleep 2; grep -q "\"status\": 429" "$D/api.log" && [ "$(state status)" = running ]'
  check "finishes by itself after the reset" 'until_ 40 "[ \"\$(state status)\" = done ]"'
  check "state script allowed by the narrow rule" 'grep "toolu_0" "$D/api.log" | grep -q "Status: *running"'
  check "works in the project folder" '[ "$(cat "$W/where.txt" 2>/dev/null)" = "$W" ]'
  check "push refused despite an allow rule" 'grep -q "git push origin main has been denied" "$D/api.log"'
  check "unapproved command refused, not left waiting" 'grep "toolu_3" "$D/api.log" | grep -q "requires approval"'
  check "nothing to restart when done" 'night check | grep -q "Nothing to restart"'; run claude daemon stop --any >/dev/null 2>&1; }
crash_() { setup crash $((base+4)) 24 "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps([p+" resume", "sh -c \"echo \\\"- [x] one\\\" > .persist/criteria.md\"", p+" set done", None]))' "$(P crash)")"
  S start >/dev/null; night start >"$D/start" 2>&1; sid=$(state session); check "session recorded" '[ ${#sid} = 36 ]'; check "check leaves a live run alone" 'night check | grep -q "^Running"'
  # Power cut: kill the worker and the service above it, and only those (claude processes started by this test).
  w=$(run claude agents --json --all | sed -n 's/.*"pid": *\([0-9]*\).*/\1/p' | head -1); p=$w; kills=
  while [ "${p:-1}" -gt 1 ] && basename "$(ps -o comm= -p "$p")" | grep -q "^claude"; do kills="$kills $p"; p=$(ps -o ppid= -p "$p" | tr -d ' '); done
  kill -9 $kills; sleep 1; check "power cut really killed it ($(echo $kills | wc -w | tr -d ' ') processes)" '[ -n "$w" ] && ! kill -0 "$w" 2>/dev/null'
  check "check restarts a dead run" 'night check > "$D/check" 2>&1; grep -q "^Restarted" "$D/check"'; check "repeating the check does nothing" 'night check >/dev/null 2>&1; [ "$(state revivals)" = 1 ]'
  check "new session recorded at once" '[ -n "$(state session)" ]'
  check "original conversation kept" 'until_ 10 "grep -qs \"You own the outcome\" \"$D\"/cfg/projects/*/$(state session).jsonl"'
  check "restarted run finishes" 'until_ 45 "[ \"\$(state status)\" = done ]"'
  check "only one session did the work" '[ -z "$(grep "\"main\": true" "$D/api.log" | grep "\"status\": 200" | grep -o "\"turn\": [0-9]*" | sort | uniq -d)" ]'; run claude daemon stop --any >/dev/null 2>&1; }

for t in ${*:-install copy finish stall night crash}; do ( ${t}_ ) > "$tmp/$t.txt" 2>&1 & done; wait
cat "$tmp"/*.txt | grep -E '^(ok|FAIL)'; n=$(cat "$tmp"/*.txt | grep -c '^FAIL'); [ -z "$KEEP" ] || { rm -rf "$KEEP"; cp -R "$tmp" "$KEEP"; }
echo "integration: $(cat "$tmp"/*.txt | grep -c '^ok') passed, $n failed"; [ "$n" = 0 ]
