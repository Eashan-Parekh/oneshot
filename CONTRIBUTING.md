# Contributing

```bash
sh tests/unit.sh
```

```bash
CLAUDE=$(command -v claude) bash tests/integration.sh
```

The unit tests take seconds. The integration tests install the plugin into empty configurations and drive real Claude Code against a fake local API, so they need Python 3 but no account and use no quota. Run one scenario by naming it: `install`, `levels`, `copy`, `finish`, `stall`, `split`, `night`, `splitnight` or `crash`.

## Where things are

| Folder | What it holds |
|---|---|
| `.claude-plugin/` | The plugin manifest, and the marketplace file that lets this repository be installed directly |
| `skills/oneshot/` | The core skill: `SKILL.md`, longer guidance in `references/`, state and overnight scripts in `scripts/`. Its own `LICENSE` travels with it when the folder is copied alone |
| `skills/oneshot-fast/`, `skills/oneshot-max/` | The two commands that start a run at a higher level |
| `agents/` | The low-cost builder used for parallel work |
| `hooks/` | The hooks that keep a run going and restore it |
| `tests/` | Unit tests, real-session tests, and the fake API they use |
| `docs/` | Design (`ARCHITECTURE.md`), current state (`STATUS.md`) and trial results (`TRIALS.md`) |

## Ground rules

- **Keep it light.** Every instruction and mechanism must say why it exists. If Claude does well without it, remove it. State goals and reasons rather than step-by-step procedures, and avoid emphatic wording.
- **Don't claim what you haven't tested.** Mark it unverified in `docs/STATUS.md` and the README.
- Scripts are POSIX `sh` with no dependencies. No personal paths or machine-specific settings.
- Before a release, and when a new model arrives, run `/claude-api prompt-audit` on `skills/` and `/claude-api harness-audit` on the hooks and scripts. Keep a suggestion only if results hold up.

## Releasing

Update the version in `plugin.json` and `SKILL.md`, update the changelog and compatibility table, run all tests, then `claude plugin validate --strict .`
