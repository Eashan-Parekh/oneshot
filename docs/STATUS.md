# Project status

Read this first when resuming work. Design: `ARCHITECTURE.md`.

## Now

- **Current step:** 4, evaluation. Trial 1 is a provisional pass: function, design and honesty were good when tested independently. Details are in `TRIALS.md`.
- **Installed for the trial:** commit `5739ef3`, copied to the owner's Claude skills folder on 2026-12-18 with every file verified. Remove it by deleting that `oneshot` folder. Rehearsed: no commands, hooks or settings remain; Claude Code keeps two usage counters in `.claude.json` and the old transcripts.
- **Next action:** the owner tries the trial 1 result with a real bank file and says whether they would use it. Then build the same idea without OneShot, to see what OneShot adds and whether it is worth its cost. That takes roughly half a Pro 5-hour window, so ask first. Overnight tests come after that, when the owner says so.
- **How to run the tests here:** `sh tests/unit.sh`, and `CLAUDE="<desktop app's claude binary>" bash tests/integration.sh [scenario...]`. `KEEP=<dir>` keeps the logs. The binary is under `~/Library/Application Support/Claude/claude-code/<version>/`.

## Milestones

| Step | Status |
|---|---|
| 0. Open questions | Done, except two that need the owner's signed-in CLI (below) |
| 1. Core skill | Works. One real project built end to end |
| 2. Hooks and loop safeguards | Done and tested |
| 3. Overnight mode | Start, wait, restart and stop work in simulation. Not tested at a real limit, through real sleep or after a real reboot. Starting by itself at login isn't built |
| 4. Evaluation and audits | Instructions checked against the main `prompt-audit` patterns, three changes made. Trial 1 done. The full `prompt-audit` and `harness-audit` procedures and the comparison with plain Claude Code are not done |
| 5. Release | Documents, licence and CI workflow written; install, run and uninstall pass in a clean configuration. Not published; CI has never run; Linux and Windows untested |

## Needs the owner

- A verdict on trial 1, using a real bank file, and a double-click test of its launcher.
- The CLI installed and signed in, for the overnight tests that remain.
- A public name and repository address. Several projects are already called "claude-persist". `<owner>/<repo>` in the README is a placeholder.

## Step 0 results

Claude Code 2.1.353, macOS, isolated configurations, local fake API server.

| Question | Result |
|---|---|
| Can background sessions deny prompts instead of waiting? | **Yes**, with `permissions.denyInsteadOfPrompting` in `--settings`. `--permission-prompts none` is accepted with `--bg` but does nothing: the session hangs on the prompt |
| Does a waiting session continue after being suspended? | **Yes, simulated**: process frozen before the reset and thawed after it, then finished. Real system sleep not tested |
| Is a killed worker restarted? | **Yes**, natively, with the same session ID. It finished after the reset |
| Can a run be resumed after the service and worker both die? | **Yes**: listed as `failed` with no process; `claude --bg --resume <id>` finished with the original prompt |
| Can mods replace the hooks? | **No**: on Team, Enterprise and managed machines a built-in guard skips the hook the gate needs |
| Is the login available to a job started at login? | **Not tested**: needs the CLI installed and signed in by the owner |
| Does a real subscription limit behave like the simulated one? | **Not tested**: needs the same sign-in |

Consequence: the reboot job that starts by itself at login is **not built** until the last two pass. Everything else in overnight mode uses mechanisms that passed.

## Decisions

- No push, publication, CLI installation or system job on the owner's machine without asking first.
- Version 1 bundles no third-party code.
- Scripts are POSIX `sh`, not Python, so macOS and Linux need nothing extra. Criteria are a Markdown checklist (`criteria.md`) and run state is `key=value` (`run`), so no JSON parser is needed.

## Found by testing

- Background sessions move into a separate Git worktree by default. `worktree.bgIsolation: none` keeps the work in the project folder.
- An overnight session could be refused its own state script and never finish. It now has a narrow allow rule.
- `claude agents` can list a dead process as alive, or a new one without a pid. The script checks the process itself and waits for a new session to be listed.
- Resuming a dead background session continues the conversation under a new session ID, so the run's owner is updated.
- Started from inside another Claude session, the background run works normally.
