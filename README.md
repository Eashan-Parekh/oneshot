# OneShot

A Claude Code plugin that turns a rough idea into a finished, tested project. You describe what you want, answer a few questions and approve a short plan. Claude then builds, tests and refines it without needing a prompt at every step.

```
/oneshot a web app that organises my assignments and builds a study plan
```

> **Status: pre-release.** The mechanics are tested and one real project has been built and independently checked ([results](docs/TRIALS.md)). That is not yet a range of projects. See [what has been verified](docs/STATUS.md).

## Install

You need [Claude Code](https://code.claude.com/docs/en/setup) and Git. Replace `<owner>/<repo>` with this repository's address.

```bash
claude plugin install oneshot --marketplace <owner>/<repo>
```

On versions before 2.1.292, run `claude plugin marketplace add <owner>/<repo>` and then `claude plugin install oneshot@oneshot`. In the desktop app, use the plugin manager to add the same marketplace.

Start a new session in your project's folder and type `/oneshot`, followed by your idea.

## Uninstall

```bash
claude plugin uninstall oneshot@oneshot
claude plugin marketplace remove oneshot
```

This removes everything OneShot added outside your projects. Each project keeps its `.oneshot/` folder, which you can delete. If an overnight run is active, stop it first by asking Claude to stop it.

## What happens in a run

1. **Discovery.** Claude asks only what changes the result, recommends useful tools, and agrees with you what "done" means.
2. **Building.** It works through that list, committing as it goes. If it tries to stop early, a check sends it back to the open items.
3. **Finishing.** It tests the whole project, gets one independent review, fixes what is real, and reports honestly what works and what doesn't.

Projects with an interface are also used in a real browser, reviewed from screenshots at phone, tablet and desktop sizes, and refined.

| Command | Does |
|---|---|
| `/oneshot <idea>` | Starts a project |
| `/oneshot status` | Shows progress |
| `/oneshot resume` | Continues an interrupted run |
| `/oneshot overnight` | Moves the run to the background |

If another command is already called `oneshot`, use `/oneshot:oneshot`.

## Usage limits

OneShot never bypasses limits. It saves its state and continues when usage is available again.

| | Session left open | Overnight mode |
|---|---|---|
| 5-hour limit | Claude Code waits and continues. In the desktop app, tick **Auto-continue when limits reset** | Waits and continues |
| Weekly limit | Doesn't wait by itself if the reset is over 24 hours away | Waits |
| Closing the terminal or app | Stops the run | Keeps going |
| Computer restarted | `/oneshot resume` | Ask Claude to check the overnight run; it restarts where it left off |
| Computer asleep | Paused | Paused |

Overnight mode needs the `claude` command installed and signed in (`claude auth login`). Expect bursts of work with long waits on smaller plans. With an API key, every request is billed, so set a spending limit first.

## Safety

- OneShot is meant for Claude Code's auto mode, which reviews risky actions. It never turns permission checks off. In stricter modes it works, but stops to ask for approvals.
- It won't spend money, use `sudo`, or publish and push without being asked to. Overnight, `sudo`, `npm publish` and (unless you allow it) `git push` are blocked outright.
- System-wide installs and third-party skills happen only if you approved them in the plan. Everything installed is listed in `.oneshot/installed.md`.

It still runs code on your computer with your permissions. Read [SECURITY.md](SECURITY.md) before leaving it unattended.

## Compatibility

Only combinations that have actually been tested are marked as working.

| | Status |
|---|---|
| macOS 26, Claude Code 2.1.353 | Tested with a simulated Claude API and simulated usage limits. Not yet tested against a real subscription limit |
| Linux | Not tested yet; written for it |
| Windows | Not tested. Needs Git Bash or WSL for the hooks |
| Other Agent Skills tools | Not tested. The instructions load, but nothing enforces completion and there is no overnight mode |

Without a marketplace, copy this whole repository to `~/.claude/skills/oneshot`; it loads as a plugin with everything included. Copying only `skills/oneshot` there gives you the instructions without the completion check or reminders.

## Troubleshooting

- **`/oneshot` isn't found:** start a new session after installing, and check `claude plugin list`.
- **The run says `stalled`:** Claude stopped making progress. Read `.oneshot/now.md`, remove the obstacle, then `/oneshot resume`.
- **The run says `blocked`:** it needs something from you. `/oneshot status` shows what.
- **Claude keeps working when you want it to stop:** ask it to pause the run.
- **An overnight run gets nothing done:** auto mode may be unavailable on your account, so actions are refused. Use a normal session instead.

## More

[Architecture](docs/ARCHITECTURE.md) · [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md) · [MIT licence](LICENSE)
