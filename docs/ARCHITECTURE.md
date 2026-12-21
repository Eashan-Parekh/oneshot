# OneShot: architecture

Approved design, revised before Phase 2. `docs/STATUS.md` records what has actually been built and verified.

OneShot is a Claude Code plugin that takes a rough idea or a large task, asks the questions that matter, and then builds, tests and finishes it without being prompted at each step. The user types `/oneshot <idea>`. It was called Persist until December 2026.

Each claim about Claude Code is marked by how it was checked, against version 2.1.353 on macOS:

- **[T]** tested with real Claude Code and a local fake API server
- **[D]** stated in the official docs, not tested
- **[U]** not verified; must be tested before we rely on it

## 1. Summary of the design

1. **One long session leads the work.** Claude Code already compacts context, retries errors and resumes sessions. We don't rebuild any of that. On larger projects the lead gives independent parts to subagents that build at the same time.
2. **Project state lives in files**, so any session can pick up the work, including one that has never seen the conversation.
3. **A completion gate** (a Stop hook) keeps Claude working while agreed criteria are still open.
4. **Claude Code's own retry watchdog and background service** carry a run across usage limits.
5. **One small script, `overnight.sh`**, starts a background run and restarts it if it dies. It is optional, and runs only when asked.

### What can and can't be promised

| Goal | Verdict |
|---|---|
| Work for hours without "continue" prompts | Yes |
| Continue by itself after a 5-hour limit resets | Yes: in an open session [D], or in a background run [T, simulated limit] |
| Continue by itself after a weekly limit resets | Background runs only [D]. An open session doesn't start that wait by itself when the reset is over 24 hours away |
| Survive a killed process | Yes. The background service restarts a killed worker by itself [T]. If the service died too, `overnight.sh check` restarts the run with its conversation [T] |
| Survive a reboot | With one command after logging in: `overnight.sh check`. Same situation as a killed service and worker [T]; an actual reboot is [U]. Nothing starts by itself yet (section 5) |
| Work while the laptop sleeps or the lid is closed | No, not locally. A cloud session is the alternative |
| Finish any project overnight | No. On smaller plans, usage runs out long before the night does (section 5) |
| Guarantee zero interruptions | No. Expired logins, spending and missing credentials need a person |

## 2. Native capabilities

| Capability | Use here | Main limits | Needs | Verdict |
|---|---|---|---|---|
| Skills | The `/oneshot` entry point and instructions | Only the first 5,000 tokens are restored after compaction [D] | Nothing extra | Core |
| Custom commands | None; skills replace them | Same as skills | Nothing extra | Not used |
| Subagents | Parallel building of independent parts, large reads, the final review | Each starts without context and uses more quota | Nothing extra | Core for larger projects, unused for small ones |
| Agent teams | None | Experimental, off by default, known problems with resuming [D] | Opt-in variable | Not used |
| Dynamic workflows | Claude's choice for very wide tasks | Heavy usage; Pro users must turn it on [D] | Paid plan or API | Optional |
| Hooks | Completion gate, state reminder, failure record | Can't restart a process that has died | Trusted folder | Core |
| `/goal` | Fallback gate when our hooks can't run | A model judges from the transcript only, and some errors clear the goal [D] | Trusted folder | Fallback |
| Session resumption | Recovery with the same session ID [T] | Needs something to start it | Nothing extra | Core |
| Compaction | Handles a full context window | Early detail can be lost, so state goes in files | Nothing extra | Core |
| Persistent memory | Not used for project state | Meant for preferences and facts | Nothing extra | Not used |
| Background sessions | Host for overnight runs; no terminal needed | Stopped by shutdown [D] | CLI installed and signed in | Overnight mode |
| Retry watchdog | Waits for a limit to reset, then continues [T] | Stops on spend limits and exhausted credits [D] | An environment variable | Overnight mode |
| Scheduled tasks: `/loop` | None | Needs an open session | Nothing extra | Not used |
| Scheduled tasks: desktop | Could run `overnight.sh check` | App must be open and the computer awake [D] | Desktop app | Later option |
| Scheduled tasks: cloud | None | Research preview, fresh clone, rejected at the usage limit [D] | Paid plan | Not used |
| Cloud sessions | Runs with the computer off | Works on a copy of the repo; behaviour at a usage limit isn't documented in the pages read [U] | Paid plan, usually GitHub | Later option |
| Remote Control | Check on or steer a run from a phone | Computer stays on; automatic waiting must be started by hand [D] | Subscription | Optional |
| MCP | Only what a project needs | Each server adds context and trust risk | Varies | Optional |
| Permissions: auto mode | Default for unattended work | A classifier can still block a legitimate action | Supported model | Core |
| CLI automation (`claude -p`) | Test harness; fallback host | Without the watchdog, exits at once on a limit [T] | CLI signed in | Testing |

**Must be built:** the skill text, the state files, three hooks, two state scripts, and the tests around them.

**Can't be done reliably:** predicting a limit before it hits (section 5), running while asleep, starting after a reboot before login, and bypassing any usage limit. The last is also out of scope by policy.

## 3. How a run works

### Discovery

This is the one interactive stage. The skill gives Claude a goal, not a questionnaire:

- Turn the idea into a concrete product, and suggest features the user may have missed.
- Ask only about things that change what gets built and can't be looked up or sensibly defaulted.
- Build follow-up questions on earlier answers, and stop once the rest has a reasonable default.
- Ask now for anything that would otherwise interrupt later: credentials, paid services, system-wide installs, publishing, deadlines.

Claude also researches and recommends the skills, libraries and tools the project would benefit from. The user is never expected to name them. Each recommendation says what it adds, its source and licence, and whether it needs approval under section 7.

It ends with a short plan: what will be built, the main decisions, the assumptions, the recommended tools, and what "done" means. The user approves once. That approval covers the plan and the installs and actions it names, and nothing beyond them.

### Building

Claude writes the plan and criteria to disk, then works through them in whatever order it judges best. It commits each time something works. Routine technical decisions are made and recorded, not asked.

### Parallel building

Parallel building is used wherever a project divides into at least two sizeable, independent parts, within the limits of the level (below). `references/parallel.md` holds the method: the lead builds the shared foundation alone, divides by feature with one owner per file, starts the builders together, then merges and connects one part at a time.

| Finding | Consequence |
|---|---|
| Subagents started in one message run at the same time, each in its own worktree and branch [T] | No extra machinery is needed |
| On some plans the subagent tool tells Claude not to use it unless the user asks | The skill states that running OneShot is that request |
| A worktree starts from the remote's default branch, not from current work, unless `worktree.baseRef` is `head` [T] | Builders first fast-forward to the commit they are given. Overnight runs also set `baseRef` |
| The copies live in `.claude/worktrees/` and show up as untracked files [T] | Starting a run excludes that folder, so `git add -A` can't commit them |
| A builder's commits stay on its branch if it dies | `oneshot.sh status` lists unmerged copies, and the reminder after a resume or compaction shows them |
| Overnight, builders wait through a usage limit and then finish [T, simulated] | Nothing extra needed. In an open session, a builder that hits a limit ends with an error [D], and the lead continues from its branch |

### Levels

Trial 2 ran four builders on the session's own model and used a full Pro 5-hour window in 38 minutes. The owner then asked for about half the usage by default, with commands to turn it up.

| Level | Started with | Differences |
|---|---|---|
| Efficient | `/oneshot` | Scope as asked, up to two builders on a cheaper model at medium effort, one reviewer on a cheaper model |
| Fast | `/oneshot-fast` | Up to five builders |
| Max | `/oneshot-max` | Up to five builders on the session's model, useful additions to the scope, one reviewer per area |

The number of builders was not the main cost. Their model, their thinking, their screenshots and the 48,000 tokens of tools and skills that each one loaded were. So the cheap settings are enforced, not only requested: builders are a separate agent type, `agents/builder.md`, which fixes the model, the effort, a short tool list (about 3,000 tokens to start with [T]) and the working rules. The two extra commands are hidden from Claude's own skill list, so they add nothing to other sessions [T].

Dynamic workflows were considered as the engine. They scale further, but on Pro the user must switch them on first, and building connected parts needs judgement between steps. Agent teams are experimental and off by default.

When something is blocked, Claude tries alternatives, then marks that item blocked and carries on with the rest. A run ends early only when everything left is blocked.

### Unproductive loops

Repeating a failed approach is the most expensive way to make no progress. There are two safeguards:

- **Judgement, in the skill.** When an approach fails twice for the same reason, Claude stops repeating it, states what the failures have in common, and tries something different in kind. If that fails too, the item is marked blocked with what was tried, the evidence, and what would unblock it.
- **A backstop, in the gate.** The Stop hook notes whether anything changed since it last kept Claude working: a commit, a project file, or a criterion's status. After 3 continuations in a row with no change, or 10 without a criterion being closed, it lets the session stop and marks the run stalled [T].

A stalled run is reported, not restarted.

### Design quality

For any project with a user interface, design is part of the Definition of Done, at the same level as working features:

- A design direction chosen for this product, written in `brief.md` before building: type, colour, spacing, tone, and what it should not look like.
- A suitable design skill if one is installed. Otherwise the skill's own short design reference.
- The real product used in a real browser: main tasks completed, console free of errors, keyboard and contrast checked.
- Screenshots taken and actually looked at, on phone, tablet and desktop widths, including empty, loading and error states.
- At least one round of refinement based on what the screenshots show. More only while they still show real problems.

If no browser is available, the criterion stays open or is marked blocked. It is never passed from reading code.

### Finishing

1. Claude compares the product with the original request, looks for placeholders and unreachable features, and runs the checks for every criterion.
2. An independent reviewer with fresh context uses the product and compares it with the brief. Large products get several, one per area.
3. Real gaps go back to Claude once. There is no fixed number of polish rounds.
4. The final report says what works, what doesn't, what was installed, and how to run it.

## 4. State files

Everything lives in `.oneshot/` inside the project.

| File | Contents | Written by |
|---|---|---|
| `brief.md` | Goal, answers, constraints, decisions and reasons | Claude |
| `criteria.md` | A checklist: each criterion, how it is checked, its status and evidence | Claude |
| `plan.md` | Larger projects only: the parts, what each owns and needs, and its state | Claude |
| `now.md` | Current task, exact next action, open problems. Rewritten each time, not appended | Claude |
| `installed.md` | What was installed, why, source, licence, how to remove it | Claude |
| `run` | Session ID, mode, status, start time, deadline, failures, as `key=value` lines. Kept out of Git | Scripts and hooks |

Git history is the record of completed work. Secrets are never written to any of these files.

**Claude marks its own criteria**, so each one needs evidence such as a command and its result. The independent review at the end is the safeguard.

### Hooks

| Hook | Does | Safeguards |
|---|---|---|
| `Stop` | If criteria are open, tells Claude which ones and keeps it working [T] | Acts only on the session that owns the run. Allows stopping when the run is paused, blocked, done or waiting on a subagent [T]. A background shell command doesn't count, because it may be a dev server that never ends. Claude Code ends the loop itself after 8 blocks in a row without a tool call [D] |
| `SessionStart` | On resume or compaction, points Claude to `.oneshot/` and gives the time and deadline | Short, and safe to repeat |
| `StopFailure` | Records the failure type and time in `run` [T] | Marks the run blocked only for problems a person must fix: login, account or billing |

If the hooks can't run, the skill still works, but nothing enforces completion.

## 5. Long runs and usage limits

### Two ways to run

| | Attached | Overnight (background) |
|---|---|---|
| Where | The session the user is in, terminal or desktop app | `claude --bg` with the retry watchdog on |
| Setup | None. In the desktop app, tick **Auto-continue when limits reset** on the limit card | CLI installed and signed in once |
| 5-hour limit | Waits and continues [D] | Waits and continues [T, simulated] |
| Weekly limit | No automatic wait if the reset is over 24 hours away [D] | Waits [D] |
| Repeated limits | The terminal stops after 3 automatic continuations [D] | No cap by default [D] |
| Closing the app or terminal | Ends the wait [D] | No effect [D] |
| Sleep over 30 minutes across the reset | Needs a key press [D] | Continues [T, with a suspended process; real sleep is U] |
| Reboot | Stops | Stops; `overnight.sh check` continues it |

Attached is the default because it needs no setup.

### Restarting a dead run

`overnight.sh check` does nothing unless a background run is marked `running` and its process is really gone. It then resumes the same conversation, or starts a new session from `.oneshot/` if that fails. A lock prevents two checks at once. After 3 restarts with no change in the project, it marks the run stalled.

**Running it automatically at login is deliberately not built yet.** That depends on the saved login being available to a job the system starts, which can only be tested once the CLI is installed and signed in. If that passes, the job would be a launchd agent on macOS, a systemd user timer on Linux, or a Task Scheduler entry on Windows, each a separate, explicit choice with one command to remove it.

OneShot doesn't send notifications. A stalled or blocked run shows in `/oneshot status`.

### Response to each kind of interruption

| Situation | How it is recognised | Response |
|---|---|---|
| Context window full | Claude Code compacts; `SessionStart` fires | Re-read state, carry on |
| Short rate limit or overload | 429 or 529 without a plan limit | Native retries |
| Usage limit | Retry event with limit type and reset time [T] | Wait for the reset, then continue |
| Spend limit or no credits | Billing error | Mark blocked. Never buy anything |
| Login expired | `authentication_failed` [T] | Mark blocked. Only the user can sign in |
| Process died | Run is `running` but its session is gone | The background service restarts it, or `overnight.sh check` |
| Shutdown or reboot | Same, after login | `overnight.sh check` |
| Network down | Connection errors | Native retries, then `overnight.sh check` |
| Project failure, such as failing tests | Ordinary tool output | Claude's job: diagnose, try alternatives, or mark blocked |

### Approaching a limit

There is no dependable advance warning in unattended runs. Claude Code gives usage percentages to a status line script for Pro, Max and Ultra users [D], but a headless test with "92% used" headers produced no event [T, with an API key; subscriptions may differ].

So the design doesn't depend on a warning. State is saved at every step, and a sudden stop loses at most the uncommitted step in progress. Some plans also get a small wrap-up allowance at the limit [D].

### Usage is the real constraint

Phase 1 itself took about 35 points of a Pro 5-hour window and 5 points of the weekly limit in minutes of intensive research. At that ratio, a week holds roughly seven full windows. This is one measurement, so treat it as a rough guide.

On Pro, expect a night to be bursts of work with long waits between them. Larger plans wait less. The skill tells the user this before an overnight run.

## 6. Time and testing

The budgets below are information for Claude to plan with, not limits that cut work off.

| Project | Testing and QA target |
|---|---|
| Ordinary | 10–30 minutes |
| Medium | 30–60 minutes |
| Large | Up to 90 minutes for the first QA phase |

- Test effort follows risk: login, payments, data loss and core features first.
- Before any check likely to take over 5 minutes, Claude states what it would reveal, and looks for a cheaper way to learn the same thing.
- A check is repeated only when something relevant has changed.
- Going over a target needs a recorded reason, such as a serious bug still open.
- A status command shows elapsed time, deadline and testing time used.

## 7. Setup, installs and safety

Order of preference: already installed, then official, then reputable open source, then light, then free. Before adding anything, Claude checks the source, licence, maintenance and size. Afterwards it verifies that the tool works and records it in `installed.md`.

| Action | Policy |
|---|---|
| Project dependencies (npm, pip in a virtual environment, and similar) | Automatic |
| System-wide tools (Homebrew, apt, winget) | Only if named in the approved plan |
| Large downloads, such as models | Only if named in the plan, after a disk space check |
| Third-party skills, plugins, MCP servers | Read first. Only if named in the plan, because they can run code and steer Claude |
| Paid services, purchases | Never automatic |
| `sudo`, global configuration, deleting outside the project | Never automatic |
| Pushing, publishing, deploying | Only if the user asked for that specific destination |

Three layers enforce this:

1. **Auto mode**, where a separate classifier reviews risky actions. OneShot never uses `bypassPermissions` on a normal machine.
2. **Deny rules** for the "never" rows. Limits stated only in conversation can be lost in compaction [D], so the important ones are rules.
3. **The operating system sandbox**, offered where supported (macOS, Linux, WSL2).

Overnight runs must not hang on a permission prompt. The `denyInsteadOfPrompting` setting refuses the action and lets the run continue [T]. `--permission-prompts none` works only with `claude -p`; background sessions ignore it and hang [T]. Because prompts are refused, the state script has its own narrow allow rule, or a run could never mark itself done [T].

## 8. Keeping the harness light

This follows Anthropic's [Unhobbling Agent Harnesses](https://claude.dev/blog/unhobbling-agent-harnesses/) (8 December 2026). On its small support-desk benchmark:

| Habit | Effect on cost per ticket |
|---|---|
| Reviewer on every tool call | +89%, no accuracy gain |
| Mandatory delegation | +55%. Parallel building accepts this kind of cost for speed, only where a project really divides |
| Repeated verification rituals | +23%, no accuracy gain |
| "Be extra careful" wording | +11% |

The post keeps completion criteria, one final check, real safety boundaries, and a way to report problems. So does this design.

Every piece of structure must have a stated reason and a test that would justify removing it:

| Piece | Why it exists | Remove it when |
|---|---|---|
| Completion gate | Claude may stop with work left | Runs without it finish equally often |
| State files | Sessions die and context is compacted | Never entirely: no process survives a reboot |
| Stall backstop | A stuck run can burn a whole usage window | Runs without it never repeat failed approaches |
| Final independent review | Claude grades its own criteria | It stops finding real gaps |
| Reviver | No native restart after a reboot | Claude Code adds one |
| Testing targets | Past over-testing | Claude paces itself well without them |
| Parallel method | Parts that don't fit together, stale copies | Claude divides and merges as well without it |

### The audit tools

- **`prompt-audit`: a direct fit.** It covers skills and agent configuration files. `/doctor prompt-audit` is the version for Claude Code instructions.
- **`harness-audit`: a partial fit.** It is aimed at code that runs its own agent loop, and here Claude Code owns the loop. It is still useful for the hooks and scripts, especially its check that resume code is safe to repeat.

Run both before each release and when a new model arrives. Both only propose changes; keep one only if the evals hold.

## 9. Packaging

```
oneshot/
  .claude-plugin/                  plugin manifest, and a marketplace file so the repo installs directly
  skills/oneshot/
    SKILL.md                       short core instructions
    references/                    design quality, parallel work, tools and installs, testing, overnight
    scripts/                       oneshot.sh (state), overnight.sh (background runs), lib.sh
  skills/oneshot-fast, oneshot-max the same with a different level
  agents/builder.md                the low-cost parallel builder
  hooks/                           the three hooks
  tests/                           unit tests, fake API server, real-session tests
  docs/  README  CHANGELOG  LICENSE  SECURITY  CONTRIBUTING
```

- **Command name.** In a plugin the full name is `/oneshot:oneshot`. Plain `/oneshot` also works unless another command has that name [T].
- **Standard format.** `SKILL.md` uses only Agent Skills fields, so other compatible tools can load it. They get discovery, planning and state, without hooks or overnight mode.
- **No fixed paths.** Files are found through `${CLAUDE_PLUGIN_ROOT}` and `${CLAUDE_SKILL_DIR}`, both confirmed to resolve [T].
- **No top-level `bin/`**, because claude.ai and Cowork reject plugins that have one [D].
- **Script language.** POSIX `sh`, with no dependencies. Python was the first choice, but macOS's `python3` can open an install dialog and Windows often lacks it. Claude Code's in-process "mods" can't replace the hooks: they are skipped on Team, Enterprise and managed machines [D].

### What works where

| Feature | Requirement | If missing |
|---|---|---|
| Core skill | Any Agent Skills tool | – |
| Completion gate and reminders | Claude Code; Git Bash on Windows | Claude follows the instructions unenforced |
| Automatic continue, attached | Claude Code 2.1.234+, claude.ai subscription | User types "continue" |
| Overnight runs | Signed-in CLI | Attached mode |
| Restart after reboot | Signed-in CLI | User runs `/oneshot resume` |

API-key users have no plan windows to wait for, but every request is billed. The skill warns them and asks for a spending cap.

### Distribution

1. **GitHub repository as its own marketplace** (primary): `claude plugin install oneshot --marketplace Eashan-Parekh/oneshot`. Needs 2.1.292 or later; older versions add the marketplace first.
2. **Manual copy** of `skills/oneshot/` into `~/.claude/skills/`: core skill only, without the two extra commands and the builder type.
3. **Anthropic's directory**, submitted from a paid account after the first stable release.

**Install and uninstall** are each one command, documented together at the top of the README. Uninstalling removes everything OneShot added outside projects. A project's `.oneshot/` folder stays, because it belongs to the user.

**A release needs** a complete README, a compatibility table listing only tested combinations, and a passing install, run and uninstall test in a clean configuration.

**Licence: MIT.** It is the simplest for people who copy a skill folder into their own projects. Nothing third-party is bundled in version 1, and CI checks that this stays true.

### Similar projects

- [ralph-claude-code](https://github.com/frankbria/ralph-claude-code) (MIT, about 9,700 stars): a shell loop around the CLI that waits out limits.
- Ralph Loop, in Anthropic's official marketplace: a Stop-hook loop, with no limit handling described.
- [TaskWake](https://github.com/Mira190/TaskWake) (no recognised licence): wakes sessions after resets.

None appears to combine discovery, criteria, recovery and final review, though their code wasn't reviewed. We reuse none of it. The owner chose the name OneShot. Other skills use the same name (for example in the Soleur, Catalyst and aiblueprint collections), so a public listing needs something that tells them apart.

## 10. Phase 2 plan

Each step ends with something that works by itself.

| Step | Delivers | Done when |
|---|---|---|
| 0. Open questions | Tests for every [U] that affects the design | Each is confirmed, or the design is changed. Overnight mode uses only mechanisms that passed |
| 1. Core skill | Discovery, plan, state files, finishing | A small project goes from idea to finished in one attached session |
| 2. Hooks | Gate, reminder, failure record | Fault tests pass, and the gate never traps a paused or unrelated session |
| 3. Overnight mode | Background launch, restart, stop | A run survives a simulated limit and a kill on macOS; Linux and Windows pass in CI or are labelled untested |
| 4. Evaluation | Plugin compared with plain Claude Code; both audits | Better completion at an acceptable cost, or the failing piece is removed |
| 5. Release | Docs, clean-machine install and removal, version 1.0 | A fresh configuration installs, runs and uninstalls cleanly |

**Testing without burning quota.** The fake API server from Phase 1 simulates limits, outages and kills at no cost. Real-model evaluations use few, small projects and are scheduled around the plan's limits.

**Measured in evaluation:** criteria passed as judged independently, times the user had to step in, usage consumed, and time taken.

### Still open

Step 0's results are in `STATUS.md`. Two questions need the owner's signed-in CLI: whether the login is available to a job started at login, and whether a real subscription limit behaves like the simulated one.

## Sources

Claude Code documentation: [interactive mode](https://code.claude.com/docs/en/interactive-mode), [errors and retries](https://code.claude.com/docs/en/errors), [goal](https://code.claude.com/docs/en/goal), [background sessions](https://code.claude.com/docs/en/agent-view), [headless](https://code.claude.com/docs/en/headless), [hooks](https://code.claude.com/docs/en/hooks), [skills](https://code.claude.com/docs/en/skills), [permission modes](https://code.claude.com/docs/en/permission-modes), [scheduled tasks](https://code.claude.com/docs/en/desktop-scheduled-tasks), [cloud sessions](https://code.claude.com/docs/en/claude-code-on-the-web), [plugins](https://code.claude.com/docs/en/plugins/components), [publishing](https://code.claude.com/docs/en/plugins/publish), [plugin evals](https://code.claude.com/docs/en/plugin-evals).
Others: [Agent Skills specification](https://agentskills.io/specification), [wrap-up allowance](https://support.claude.com/en/articles/17040437-claude-code-wrap-up-allowance), and the `claude-api` skill's audit guides.
