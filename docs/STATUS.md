# Project status

Read this first when resuming work. Design: `ARCHITECTURE.md`.

## Now

- **Current step:** 3, overnight mode. `sh tests/unit.sh` passes (30). In `tests/integration.sh`, install, finish, stall and night pass; `crash` is being fixed.
- **Bug being fixed:** just after `overnight.sh start`, `claude agents --json` may not show a pid yet, so `check` started a duplicate. Fix: `launch` waits for the pid, and `check` confirms a death twice before restarting.
- **How to run the integration tests here:** `CLAUDE="<desktop app's claude binary>" bash tests/integration.sh [scenario...]`; `KEEP=<dir>` keeps the logs. The binary is under `~/Library/Application Support/Claude/claude-code/<version>/`.
- **Next action:** get `crash` passing, rerun everything, commit. Then README, LICENSE (MIT), CHANGELOG, SECURITY, CONTRIBUTING, CI workflow.
- **After that:** one real-model trial of `/persist` on a small project, then `prompt-audit` and `harness-audit`. Update `ARCHITECTURE.md` where the build differs: shell instead of Python, `criteria.md` and `run` instead of JSON, reboot job deferred, `overnight/` folded into `skills/persist/scripts/`.

## Milestones

| Step | Status |
|---|---|
| 0. Open questions | Done, two items need the owner (below) |
| 1. Core skill | Written; not yet tried with a real model |
| 2. Hooks and loop safeguards | Done: unit and real-session tests pass |
| 3. Overnight mode | In progress |
| 4. Evaluation and audits | Not started |
| 5. Release | Not started |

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
- `claude agents` can list a dead process as alive, or a new one without a pid. The script checks the process itself.
