#!/bin/bash
# Installs the plugin into empty configurations and drives real Claude Code against a fake local API.
# Uses no account, quota or network. Scenarios run side by side. CLAUDE=/path/to/claude overrides the binary.
repo=$(cd "$(dirname "$0")/.." && pwd); CLAUDE=${CLAUDE:-$(command -v claude)}
[ -x "$CLAUDE" ] || { echo "Set CLAUDE to a Claude Code binary"; exit 2; }
tmp=$(cd "$(mktemp -d)" && pwd -P); D0=$tmp; base=${PORT:-18950}
trap 'kill $(cat "$tmp"/*/api.pid 2>/dev/null) 2>/dev/null; rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"; printf '#!/bin/sh\nexec "%s" "$@"\n' "$CLAUDE" > "$tmp/bin/claude"; chmod +x "$tmp/bin/claude"

check() { if eval "$2"; then echo "ok   [$name] $1"; else echo "FAIL [$name] $1"; [ -z "$CI" ] || debug | sed "s/^/debug [$name] /"; fi; }
debug() { echo "status=$(state status) reason=$(state reason) launched=$(state launched) gate=$(cat "$W/.oneshot/gate" 2>/dev/null)"; tail -3 "$D/start" 2>/dev/null; night check 2>&1 | head -3; run claude agents --json --all 2>&1 | head -c 600; echo
  grep -o '"t": [0-9.]*\|"session": [^,]*\|"status": [0-9]*' "$D/api.log" | paste -d" " - - - | tail -8; }
run() { (cd "$W" && env -i HOME="$D/home" CLAUDE_CONFIG_DIR="$D/cfg" PATH="$tmp/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" USER=test TERM=xterm DISABLE_AUTOUPDATER=1 \
  CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1 ANTHROPIC_BASE_URL="http://127.0.0.1:$port" ANTHROPIC_API_KEY=fake-key ONESHOT_PERMISSION_MODE=acceptEdits $EXTRA "$@"); }
setup() { # name port limit steps-json
  name=$1 port=$2 EXTRA=; D="$tmp/$1"; W="$D/my project"; mkdir -p "$D/home" "$D/cfg" "$W/.claude" "$W/.oneshot"
  echo "{\"hasCompletedOnboarding\":true,\"customApiKeyResponses\":{\"approved\":[\"fake-key\"]},\"projects\":{\"$W\":{\"hasTrustDialogAccepted\":true}}}" > "$D/cfg/.claude.json"
  echo '{"permissions":{"allow":["Bash(sh -c *)","Bash(git rev-parse *)","Bash(git push *)"]}}' > "$W/.claude/settings.json"
  printf -- '- [ ] one\n' > "$W/.oneshot/criteria.md"; (cd "$W"; git init -q; git config user.email t@t; git config user.name t; git add -A; git commit -qm start)
  echo "$4" > "$D/steps.json"; python3 -c "import time; print(time.time())" > "$D/api.start"; python3 "$repo/tests/fake_api.py" "$port" "$3" "$D/api.log" "$D/steps.json" & echo $! > "$D/api.pid"
  mkdir "$D/src"; (cd "$repo" && git ls-files -co --exclude-standard | tar -cf - -T -) | tar -xf - -C "$D/src"
  run claude plugin marketplace add "$D/src" >"$D/install.txt" 2>&1; run claude plugin install oneshot@oneshot >>"$D/install.txt" 2>&1
}
O() { printf 'sh "%s/src/skills/oneshot/scripts/overnight.sh"' "$tmp/$1"; }
P() { printf 'sh "%s/src/skills/oneshot/scripts/oneshot.sh"' "$tmp/$1"; }
S() { run sh "$D/src/skills/oneshot/scripts/oneshot.sh" "$@"; }
night() { run sh "$D/src/skills/oneshot/scripts/overnight.sh" "$@"; }
state() { sed -n "s/^$1=//p" "$W/.oneshot/run" 2>/dev/null; }
is_claude() { # by name, or by the file it runs: installers name the binary after its version
  c=$(ps -o comm= -p "$1"); e=$(readlink "/proc/$1/exe" 2>/dev/null || readlink -f "$c" 2>/dev/null)
  basename "$c" | grep -q "^claude" || [ "$e" = "$(readlink -f "$CLAUDE")" ]; }
after() { python3 - "$D/api.log" "$1" "$(cat "$D/api.start")" <<'PY'
import json, sys
for line in open(sys.argv[1]):
    e = json.loads(line)
    if e["main"] and e["status"] == 200 and e["t"] + float(sys.argv[3]) > float(sys.argv[2]): print(e["session"])
PY
}
until_() { i=0; while [ $i -lt "$1" ]; do eval "$2" && return 0; sleep 1; i=$((i+1)); done; return 1; }

install_() { setup install $base 0 "$(python3 -c 'import json,sys; print(json.dumps([sys.argv[1]+" status"]+[None]*9))' "$(P install)")"; S start >/dev/null
  check "installs and lists" 'run claude plugin list 2>&1 | grep -q "oneshot@oneshot"'
  run claude -p "/oneshot status" --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "/oneshot works without a prefix" 'grep -rqs "You own the outcome" "$D/cfg/projects"'
  check "skill path resolves" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$D/src/skills/oneshot/scripts/oneshot.sh"'
  check "state script needs no approval" 'grep "toolu_0" "$D/api.log" | grep -q "Status: *running"'
  run claude plugin uninstall oneshot@oneshot >/dev/null 2>&1; run claude plugin marketplace remove oneshot >/dev/null 2>&1
  check "uninstalls and leaves nothing enabled" '! run claude plugin list 2>&1 | grep -q "oneshot@oneshot" && ! grep -rqs "oneshot@oneshot\": *true" "$D/cfg/settings.json"'
  check "project notes survive uninstall" '[ -f "$W/.oneshot/criteria.md" ]'; }
levels_() { setup levels $((base+8)) 0 "$(python3 -c 'import json,sys; print(json.dumps({"You own the outcome": [None, sys.argv[1]+" status"]+[None]*9, "Level: max": [[{"name":"Skill","input":{"skill":"oneshot","args":"Level: max\nTESTIDEA"}}]], "": [None]}))' "$(P levels)")"; S start >/dev/null
  run claude -p "/oneshot-max TESTIDEA" --allowedTools Skill --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "/oneshot-max passes the level and the idea on" 'grep -rhs "The request is: Level: max" "$D/cfg/projects" | grep -q TESTIDEA'
  check "state script still needs no approval" 'grep "toolu_" "$D/api.log" | grep -q "Status: *running"'
  : > "$D/api.log"; run claude -p "/oneshot-fast" </dev/null >/dev/null 2>&1; check "/oneshot-fast works" 'grep -rqs "Level: fast" "$D/cfg/projects"'
  check "the extra commands add nothing to other sessions" 'grep -q "\"main\": true" "$D/api.log" && ! grep -q "\"lists_max\": true" "$D/api.log"'; }
copy_() { setup copy $((base+5)) 0 '[null]'; S start >/dev/null; run claude plugin uninstall oneshot@oneshot >/dev/null 2>&1; K="$D/cfg/skills/oneshot"
  mkdir -p "$D/cfg/skills"; cp -R "$D/src" "$K"; run claude -p "/oneshot status" </dev/null >/dev/null 2>&1
  check "whole repository works from the skills folder" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$K/skills/oneshot/scripts/oneshot.sh"'
  check "its completion check runs" 'grep -q "still open" "$D/api.log"'
  rm -rf "$K"; cp -R "$D/src/skills/oneshot" "$K"; run claude -p "/oneshot status" </dev/null >/dev/null 2>&1
  check "skill folder works alone" 'grep -rhs "You own the outcome" "$D/cfg/projects" | grep -qF "$K/scripts/oneshot.sh"'; }
finish_() { setup finish $((base+1)) 0 "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps([p+" resume", None, "sh -c \"echo \\\"- [x] one\\\" > .oneshot/criteria.md\"", p+" set done", None]))' "$(P finish)")"
  S start >/dev/null; run claude -p "go" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "gate sends an early stop back to work" 'grep -q "still open" "$D/api.log"'; check "run ends once done" '[ "$(state status)" = done ]'; }
stall_() { setup stall $((base+2)) 0 "$(python3 -c 'import json,sys; print(json.dumps([sys.argv[1]+" resume"]+[None]*30))' "$(P stall)")"
  S start >/dev/null; run claude -p "go" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/out" 2>&1
  check "unproductive loop is stopped" '[ "$(state status)" = stalled ]'; check "within 6 model turns" '[ "$(grep -c "\"main\": true" "$D/api.log")" -le 6 ]'; }
night_() { setup night $((base+3)) "16@~You own the outcome" "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps({"UNRELATED": [], "HANDOFF": [sys.argv[2]+" start", None], "": [p+" resume", "sh -c \"git rev-parse --show-toplevel > where.txt\"", "git push origin main", "curl -s http://127.0.0.1:1/", "sh -c \"echo \\\"- [x] one\\\" > .oneshot/criteria.md\"", p+" set done", None]}))' "$(P night)" "$(O night)")"
  run claude --bg "UNRELATED" >/dev/null 2>&1; S start >/dev/null; run claude -p "HANDOFF" --allowedTools Bash --output-format stream-json --verbose </dev/null >"$D/start" 2>&1
  check "starts from inside another Claude session" 'grep -q "Running in the background" "$D/start"'
  check "waits at the usage limit" 'until_ 15 "grep -q \"\\\"status\\\": 429\" \"\$D/api.log\"" && [ "$(state status)" = running ]'
  check "finishes by itself after the reset" 'until_ 40 "[ \"\$(state status)\" = done ]"'
  check "state script allowed by the narrow rule" 'grep "toolu_0" "$D/api.log" | grep -q "Status: *running"'
  check "works in the project folder" '[ "$(cat "$W/where.txt" 2>/dev/null)" = "$W" ]'
  check "push refused despite an allow rule" 'grep -q "git push origin main has been denied" "$D/api.log"'
  check "unapproved command refused, not left waiting" 'grep "toolu_3" "$D/api.log" | grep -q "requires approval"'
  check "nothing to restart when done" 'night check | grep -q "Nothing to restart"'; run claude daemon stop --any >/dev/null 2>&1; }
crash_() { setup crash $((base+4)) "24@~You own the outcome" "$(python3 -c 'import json,sys; p=sys.argv[1]; print(json.dumps([p+" resume", "sh -c \"echo \\\"- [x] one\\\" > .oneshot/criteria.md\"", p+" set done", None]))' "$(P crash)")"
  S start >/dev/null; night start >"$D/start" 2>&1; sid=$(state session); check "session recorded" '[ ${#sid} = 36 ]'; check "check leaves a live run alone" 'night check | grep -q "^Running"'
  # Power cut: kill the worker and the service above it, and only those (claude processes started by this test).
  w=$(run claude agents --json --all | sed -n 's/.*"pid": *\([0-9]*\).*/\1/p' | head -1); p=$w; kills=
  while [ "${p:-1}" -gt 1 ] && is_claude "$p"; do kills="$kills $p"; p=$(ps -o ppid= -p "$p" | tr -d ' '); done
  kill -9 $kills; sleep 1; cut=$(python3 -c "import time; print(time.time())"); [ -n "$w" ] || run claude agents --json --all; check "power cut really killed it ($(echo $kills | wc -w | tr -d ' ') processes)" '[ -n "$w" ] && ! kill -0 "$w" 2>/dev/null'
  check "check restarts a dead run" 'night check > "$D/check" 2>&1; grep -q "^Restarted" "$D/check"'; check "repeating the check does nothing" 'night check >/dev/null 2>&1; [ "$(state revivals)" = 1 ]'
  check "new session recorded at once" '[ -n "$(state session)" ]'
  check "original conversation kept" 'until_ 10 "grep -qs \"You own the outcome\" \"$D\"/cfg/projects/*/$(state session).jsonl"'
  check "restarted run finishes" 'until_ 45 "[ \"\$(state status)\" = done ]"'
  check "only the new session works after the restart" '[ "$(after "$cut" | sort -u)" = "$(state session)" ]'; run claude daemon stop --any >/dev/null 2>&1; }

split_() { builders split $((base+6)) 0; git_ push -q origin main; git_ remote set-head origin main; git_ commit -q --allow-empty -m newer; git_ tag newest
  S start >/dev/null; run claude -p "/oneshot resume" --allowedTools Bash Agent --output-format stream-json --verbose </dev/null >"$D/out" 2>&1; merged
  check "copies from an old commit caught up" '[ "$(git_ log --format=%P -1 "$(git_ log --format=%H --grep "^A$")")" = "$(git_ rev-parse newest)" ]'; }
splitnight_() { builders splitnight $((base+7)) "12@$D0/splitnight/together.A"; git_ tag newest; S start >/dev/null; night start >"$D/start" 2>&1; until_ 60 '[ "$(state status)" = done ]'; merged
  check "builders hit the usage limit and waited" '[ "$(grep "\"turn\": 1," "$D/api.log" | grep -c "\"status\": 429")" -ge 2 ]'; run claude daemon stop --any >/dev/null 2>&1; }
git_() { git -C "$W" "$@" 2>/dev/null; }
builders() { # name port limit: a lead that starts builders A and B together, waits, then merges their branches
  setup "$1" "$2" "$3" "$(python3 -c 'import json,sys; d,p=sys.argv[1:]
agent=lambda n: {"name":"Agent","input":{"description":n,"prompt":"BUILDER"+n,"subagent_type":"oneshot:builder"}}
build=lambda n,o: [f"sh -c \". {d}/build.sh {n} {o}\" {n} {o}", None]
print(json.dumps({"You own the outcome": [p+" resume", [agent("A"), agent("B")], None, f"sh -c \". {d}/merge.sh\"", p+" set done"]+[None]*5, "BUILDERA": build("A","B"), "BUILDERB": build("B","A"), "": [None]}))' "$D0/$1" "$(P "$1")")"
  # Each builder waits for the other to start, so both finish only if they really run side by side.
  cat > "$D/build.sh" <<EOF
touch "$D/up.\$0"; i=0; until [ -f "$D/up.\$1" ] || [ \$i -ge 40 ]; do sleep .25; i=\$((i+1)); done; [ \$i -ge 40 ] || touch "$D/together.\$0"
sleep 4; git merge -q --ff-only newest; echo \$0 > \$0.txt; git add .; git commit -qm \$0; echo built
EOF
  cat > "$D/merge.sh" <<EOF
i=0; until [ "\$(git log --all --oneline --grep '^[AB]\$' | grep -c .)" = 2 ] || [ \$i -ge 60 ]; do sleep .5; i=\$((i+1)); done
sh "$D/src/skills/oneshot/scripts/oneshot.sh" status > "$D/status"; git add -A; git commit -qm "lead's own work"
git for-each-ref --format='%(refname:short)' refs/heads | grep -v '^main\$' | while read -r b; do git merge -q --no-edit "\$b"; done; echo '- [x] one' > .oneshot/criteria.md
EOF
  (cd "$W"; git branch -M main; git init -q --bare "$D/origin.git"; git remote add origin "$D/origin.git"); }
merged() { check "two builders work at the same time" '[ -f "$D/together.A" ] && [ -f "$D/together.B" ]'
  check "they use the cheaper model and effort" '[ "$(grep "\"main\": true, \"turn\": 0," "$D/api.log" | grep "\"model\": \"claude-sonnet" | grep -c "\"effort\": \"medium\"")" = 2 ]'
  check "the lead may wait for them" '! grep -q "still open" "$D/api.log"'
  check "status lists their unmerged work" '[ "$(grep -c "Unmerged: 1 commits and 0" "$D/status")" = 2 ]'
  check "their copies are not committed" '! git_ ls-files | grep -q worktrees'
  check "both parts end up in the project" '[ -f "$W/A.txt" ] && [ -f "$W/B.txt" ] && [ "$(state status)" = done ]'; }

for t in ${*:-install levels copy finish stall split night splitnight crash}; do ( ${t}_ ) > "$tmp/$t.txt" 2>&1 & done; wait
cat "$tmp"/*.txt | grep -E '^(ok|FAIL|debug)'; n=$(cat "$tmp"/*.txt | grep -c '^FAIL'); [ -z "$KEEP" ] || { rm -rf "$KEEP"; cp -R "$tmp" "$KEEP"; }
echo "integration: $(cat "$tmp"/*.txt | grep -c '^ok') passed, $n failed"; [ "$n" = 0 ]
