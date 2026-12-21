# Project status

Read this first when resuming work. Design: `ARCHITECTURE.md`.

## Now

- **Name:** OneShot since 2026-12-19, Persist before that.
- **Current step:** 4, evaluation. The efficient default and the two stronger commands are built, and one builder was measured at 59% less than in trial 2 at list prices. Details are in `TRIALS.md`.
- **Not proven yet:** that OneShot finishes a large project by itself. Trial 2 hit the usage limit after 38 minutes and the owner stopped it later. It is paused in its own folder, with one of the four parallel parts merged and three finished but unmerged. No complete run has been done at the efficient level.
- **Installed on the owner's machine:** OneShot, commit `38611f8`, in the Claude skills folder as `oneshot`, replacing Persist on 2026-12-20 with the owner's approval. The copied files match the commit. A new session loads `oneshot:oneshot` and `oneshot:builder`, and no longer loads Persist. Deleting that folder removes it completely.
- **Next action:** finish trial 2, or run a new project, at the efficient level, and compare its cost with trials 1 and 2. Ask first, because it uses a large share of a 5-hour limit. Overnight tests come after that, when the owner says so.
- **How to run the tests here:** `sh tests/unit.sh`, and `CLAUDE="<desktop app's claude binary>" bash tests/integration.sh [scenario...]`. `KEEP=<dir>` keeps the logs. The binary is under `~/Library/Application Support/Claude/claude-code/<version>/`.

## Milestones

| Step | Status |
|---|---|
| 0. Open questions | Done, except two that need the owner's signed-in CLI (below) |
| 1. Core skill | Works. One medium project built end to end. Parallel building works in simulation and in trial 2 up to the first merge; a complete large project is still to come |
| 2. Hooks and loop safeguards | Done and tested |
| 3. Overnight mode | Start, wait, restart and stop work in simulation. Not tested at a real limit, through real sleep or after a real reboot. Starting by itself at login isn't built |
| 4. Evaluation and audits | Instructions checked against the main `prompt-audit` patterns, three changes made. Trial 1 done, trial 2 paused. The full `prompt-audit` and `harness-audit` procedures and the comparison with plain Claude Code are not done |
| 5. Release | Documents, licence and CI workflow written; install, run and uninstall pass in a clean configuration. Published at github.com/Eashan-Parekh/oneshot on 2026-12-20. Every automated test passes on GitHub on Linux and macOS. Windows untested |

## Needs the owner

- A verdict on trial 1, using a real bank file, and a double-click test of its launcher.
- The CLI installed and signed in, for the overnight tests that remain.
- Something that tells this OneShot apart from other skills with the same name, for listings.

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

- On GitHub's machines the installed binary runs under its version number, not "claude", and setup is slow enough to use up a fixed test limit. The tests now find the service by the file it runs and start their limits at the run's first request. OneShot itself needed no change for those.
- On a slow machine a restarted overnight session can take more than 15 seconds to appear, and a second check in that time started another copy. Fixed: a check now waits up to two minutes for a session that is still starting.
- Open: in one of about eight runs on GitHub's Mac, an overnight run that had just hit the usage limit briefly showed as stalled, then finished normally. It hasn't happened again in five runs since, and the tests now print the details if it does. If it is real, a run could stop at a real usage limit instead of waiting.

- Parallel builders can start from an old commit on the remote, and their working copies show up as untracked files. Both are handled.
- Hitting a usage limit with several builders open is expensive in itself: each conversation is loaded again in full afterwards, about 15% of a Pro window in trial 2.

- Background sessions move into a separate Git worktree by default. `worktree.bgIsolation: none` keeps the work in the project folder.
- An overnight session could be refused its own state script and never finish. It now has a narrow allow rule.
- `claude agents` can list a dead process as alive, or a new one without a pid. The script checks the process itself and waits for a new session to be listed.
- Resuming a dead background session continues the conversation under a new session ID, so the run's owner is updated.
- Started from inside another Claude session, the background run works normally.
