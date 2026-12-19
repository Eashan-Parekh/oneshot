#!/bin/sh
# Fast tests for the state scripts and hooks. No network, no model.
repo=$(cd "$(dirname "$0")/.." && pwd); tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
pass=0; fail=0
ok() { if eval "$2"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $1"; fi; }
new() { W="$tmp/$1 dir"; mkdir -p "$W/.oneshot"; cd "$W" || exit 1; git init -q; git config user.email t@t; git config user.name t; printf -- '- [ ] one\n- [ ] two\n' > .oneshot/criteria.md; echo a > a.txt; git add a.txt; git commit -qm a; }
ps_() { (unset CLAUDE_PROJECT_DIR; cd "$W" && CLAUDE_CODE_SESSION_ID=${S:-owner} sh "$repo/skills/oneshot/scripts/oneshot.sh" "$@") 2>&1; }
hook() { h=$1; s=$2; shift 2; printf '{"session_id":"%s","cwd":"x","hook_event_name":"X","background_tasks":[%s],"error":"%s","last_assistant_message":"say \\"session_id\\":\\"fake\\" ok"}' "$s" "${1:-}" "${2:-}" | CLAUDE_PROJECT_DIR=$W sh "$repo/hooks/$h.sh"; }
st() { sed -n 's/^status=//p' "$W/.oneshot/run"; }

new none; rm -r .oneshot; ok "no run: gate silent" '[ -z "$(hook gate owner)" ]'; ok "no run: remind silent" '[ -z "$(hook remind owner)" ]'
new empty; : > .oneshot/criteria.md; ps_ start >/dev/null; ok "start needs criteria" '[ ! -f .oneshot/run ]'
new basic; ps_ start >/dev/null
ok "started" '[ "$(st)" = running ]'
ok "second start refused" '! ps_ start >/dev/null'
ok "state kept out of git" '! git status --porcelain -uall | grep -q "oneshot/run"'
o=$(hook gate owner); ok "gate blocks with open criteria" 'echo "$o" | grep -q "\"decision\":\"block\""'
ok "gate output is valid JSON" 'echo "$o" | python3 -c "import json,sys; json.load(sys.stdin)"'
ok "unrelated session may stop" '[ -z "$(hook gate other)" ]'
sub='{"id":"1","type": "subagent"}'; shl='{"id":"1","type": "shell"}'
o=$(hook gate owner "$sub"); ok "waiting on a subagent may stop" '[ -z "$o" ]'
o=$(hook gate owner "$shl"); ok "dev server is no excuse, but waiting is explained" 'echo "$o" | grep -q "block.*foreground command"'
ok "done refused while open" '! ps_ set done >/dev/null && [ "$(st)" = running ]'
ps_ set paused >/dev/null; ok "paused run may stop" '[ -z "$(hook gate owner)" ]'
printf -- '- [x] one\n- [!] two\n' > .oneshot/criteria.md; ps_ set running >/dev/null
ok "asks to finish when all closed" 'hook gate owner | grep -q "not finished"'
ok "done accepted with a blocked item" 'ps_ set done | grep -q "Status: done"'; ok "done run may stop" '[ -z "$(hook gate owner)" ]'

new stall; ps_ start >/dev/null; for i in 1 2 3; do hook gate owner >/dev/null; done
ok "not stalled after 3" '[ "$(st)" = running ]'; echo note > .oneshot/now.md; o=$(hook gate owner)
ok "stalls on no change, notes do not count" '[ "$(st)" = stalled ]'; ok "stall lets the session stop" '! echo "$o" | grep -q block'
ps_ resume >/dev/null; ok "resume clears the stall" '[ "$(st)" = running ] && [ ! -f .oneshot/gate ]'
new edits; ps_ start >/dev/null; for i in 1 2 3 4 5 6 7 8 9 10; do echo $i >> a.txt; hook gate owner >/dev/null; done
ok "edits count as progress" '[ "$(st)" = running ]'; echo x >> a.txt; hook gate owner >/dev/null; ok "but not for ever" '[ "$(st)" = stalled ]'
new unborn; rm -rf .git; git init -q; ps_ start >/dev/null; for i in 1 2 3 4 5 6; do echo $i >> a.txt; git add a.txt; hook gate owner >/dev/null; done
ok "changes count before the first commit" '[ "$(st)" = running ]'
new progress; ps_ start >/dev/null; for i in 1 2 3 4 5 6 7 8 9 10 11 12 13; do echo "- [x] n$i" >> .oneshot/criteria.md; sed -i.b "1s/.*/- [ ] one $i/" .oneshot/criteria.md; rm -f .oneshot/*.b; [ $((i%5)) = 0 ] && echo "- [ ] more $i" >> .oneshot/criteria.md; hook gate owner >/dev/null; done
ok "closing criteria never stalls" '[ "$(st)" = running ]'

new fail; ps_ start >/dev/null; hook failure owner "" rate_limit; ok "limit recorded, still running" 'grep -q "last_failure=rate_limit" .oneshot/run && [ "$(st)" = running ]'
hook failure other "" billing_error; ok "other session ignored" '[ "$(st)" = running ]'
hook failure owner "" authentication_failed; ok "login failure blocks" '[ "$(st)" = blocked ]'
new remind; ps_ start "Monday 9am" >/dev/null; ok "owner reminded" 'hook remind owner | grep -q "Deadline: Monday 9am"'; ok "others told to leave it" 'hook remind other | grep -q "another session"'
mkdir -p sub/deep; W="$W/sub/deep"; ok "found from a subfolder" 'ps_ status | grep -q "2 open"'
S=second; ps_ resume >/dev/null; ok "resume changes owner" 'grep -q "^session=second" .oneshot/run'

new nogit; rm -rf .git; ok "start needs Git" '! ps_ start >/dev/null && [ ! -f .oneshot/run ]'
S=owner; new split; ps_ start >/dev/null; ok "nothing unmerged at first" '! ps_ status | grep -q Unmerged'
git worktree add -q -b mine ../mine; mkdir -p .claude/worktrees; for b in a b; do git worktree add -q -b "w-$b" ".claude/worktrees/agent-$b"; done
ok "untouched copies not listed" '! ps_ status | grep -q Unmerged'
(cd .claude/worktrees/agent-a && echo 1 > one.txt && git add . && git commit -qm one); echo 2 > .claude/worktrees/agent-b/two.txt; echo 3 > ../mine/three.txt
ok "commits listed" 'ps_ status | grep -q "Unmerged: 1 commits and 0 uncommitted files on w-a in "'; ok "uncommitted files listed" 'ps_ status | grep -q "0 commits and 1 uncommitted files on w-b"'
ok "the user's own worktrees left out" '! ps_ status | grep -q "on mine"'; ok "resumed session is told" 'hook remind owner | grep -q "Unmerged: 1 commits"'
git add -A; ok "copies never get committed" '! git diff --cached --name-only | grep -q worktrees'
git merge -q w-a 2>/dev/null; ok "merged work not listed" '! ps_ status | grep -q "on w-a"'
printf -- '- [x] one\n' > .oneshot/criteria.md; ok "finishing warns about unmerged work" 'ps_ set done | grep -q "Unmerged.*w-b"'
ps_ start >/dev/null; ok "ignore rule added once" '[ "$(grep -c worktrees .git/info/exclude)" = 1 ]'
echo "unit: $pass passed, $fail failed"; [ "$fail" = 0 ]
