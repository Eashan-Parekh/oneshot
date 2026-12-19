# Overnight mode

Moves an approved run into a Claude Code background session. It keeps going after the terminal closes and continues by itself when a usage limit resets.

Finish discovery and have `.persist/` written first. Nobody will be there to answer questions.

## Tell the user first

- The computer must stay on and awake, with the lid open. On macOS the script prevents idle sleep only.
- Work comes in bursts. When the plan's limit is reached, the run waits for the reset. Smaller plans may need several nights.
- Anything that would ask for permission is refused instead, and the run works around it or marks it blocked.
- After a restart of the computer, run `overnight.sh check` once to continue. It does not start by itself.
- With an API key there is no plan limit to stop at and every request is billed. Ask them to set a spending limit first.

## Commands

`overnight.sh` is in `scripts/` beside the skill. Run it from the project folder.

| Command | Does |
|---|---|
| `overnight.sh start` | Hands the run to a background session |
| `overnight.sh check` | Restarts the run if its session has died. Does nothing otherwise |
| `overnight.sh stop` | Pauses the run and stops the session |

Pushing to a Git remote is blocked. Pass `--allow-push` to `start` only if the user asked for pushes.

After `start`, confirm the session ID it prints, tell the user how to follow along (`claude attach <id>`), and end your turn. The background session owns the run now.

If it says the `claude` command is missing or signed out, the user needs to install the CLI and run `claude auth login` themselves. Until then, the run can continue in this session. While that session stays open, it waits out 5-hour limits by itself (in the desktop app, tick **Auto-continue when limits reset** on the limit card).
