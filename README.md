# OneShot

A Claude Code plugin that takes a whole project, or a large task in an existing one, from a single request to a finished, tested result. You describe what you want, answer a few questions and approve a short plan. Claude then builds, tests and refines it without needing a prompt at every step, and builds independent parts at the same time to finish sooner.

```
/oneshot a web app that organises my assignments and builds a study plan
```

> **Status: pre-release.** The mechanics are tested and one real project has been built and independently checked ([results](docs/TRIALS.md)). That is not yet a range of projects. See [what has been verified](docs/STATUS.md).

## Install

You need [Claude Code](https://code.claude.com/docs/en/setup) and Git. OneShot works wherever Claude Code does: in a terminal, the desktop app or an editor.

**In a terminal**, run:

```bash
claude plugin install oneshot --marketplace Eashan-Parekh/oneshot
```

If that says `--marketplace` is unknown, your Claude Code is older than 2.1.292. Update it, or run these two instead:

```bash
claude plugin marketplace add Eashan-Parekh/oneshot
```

```bash
claude plugin install oneshot@oneshot
```

**Inside a Claude Code session**, type `/plugin marketplace add Eashan-Parekh/oneshot`, then `/plugin install oneshot@oneshot`.

Then start a **new** session in your project's folder and type `/oneshot`, followed by your idea. Sessions that were already open don't see it.

To install it for one project only, add `--scope project` to the install command and run it in that project's folder. OneShot is then turned on in that project only, through its `.claude/settings.json`.

### Update

```bash
claude plugin marketplace update oneshot
```

```bash
claude plugin update oneshot@oneshot
```

### Without the plugin system

Copy this whole repository into `~/.claude/skills/oneshot`, or `.claude/skills/oneshot` inside one project. Claude Code loads it as a plugin from there, with its commands and hooks. Delete the folder to remove it.

## Uninstall

```bash
claude plugin uninstall oneshot@oneshot
claude plugin marketplace remove oneshot
```

This removes everything OneShot added outside your projects. Each project keeps its `.oneshot/` folder, which you can delete. If an overnight run is active, stop it first by asking Claude to stop it.

## What happens in a run

1. **Discovery.** Claude asks only what changes the result, recommends useful tools, and agrees with you what "done" means. Say "don't ask me anything" to skip this; it then picks sensible defaults and records them.
2. **Building.** It works through that list, committing as it goes. Larger projects are divided between several builders (see below). If it tries to stop early, a check sends it back to the open items.
3. **Finishing.** It tests the whole project, gets one independent review, fixes what is real, and reports honestly what works and what doesn't.

Projects with an interface are also used in a real browser, reviewed from screenshots at phone, tablet and desktop sizes, and refined.

| Command | Does |
|---|---|
| `/oneshot <idea or task>` | Starts a project, or a large task in the current one, at the efficient level |
| `/oneshot-fast <idea or task>` | The same with more builders at once. Sooner, but uses more |
| `/oneshot-max <idea or task>` | Full strength. Uses far more |
| `/oneshot status` | Shows progress |
| `/oneshot resume` | Continues an interrupted run |
| `/oneshot overnight` | Moves the run to the background |

If another command is already called `oneshot`, use `/oneshot:oneshot`.

## How much of your plan it uses

| | Efficient (default) | `/oneshot-fast` | `/oneshot-max` |
|---|---|---|---|
| What gets built | What you asked for, done well | Same | Also additions that make it clearly better |
| Parts built at once | Up to two | Up to five | Up to five |
| Model for those parts | A cheaper one | A cheaper one | The one your session uses |
| Final review | One reviewer | One reviewer | One per area |

To change the level of a run that has already started, type `/oneshot-fast` or `/oneshot-max` without an idea, or ask for the efficient level.

The main session always uses the model and effort you picked in Claude Code, so those matter too. A whole project is heavy work at any level: expect it to take a large part of a 5-hour limit on a Pro plan.

## Building in parallel

On a project with parts that don't depend on each other, Claude first builds the foundation they share. Then it starts several subagents at once. Each one builds a part in its own copy of the repository, and Claude merges, connects and tests the parts one by one.

If the limit runs out, everything waits for the reset, so on a smaller plan more builders are not always faster. Small projects are never divided.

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
| Linux | All automated tests pass on GitHub's Linux machines, including overnight mode, using the stand-in API. Not yet used for a real project |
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
