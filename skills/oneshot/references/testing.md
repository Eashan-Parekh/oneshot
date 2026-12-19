# How much to test

Testing should buy confidence in proportion to what could go wrong. These are targets for planning, not limits or quotas:

| Project | Testing and QA |
|---|---|
| Small or ordinary | 10–30 minutes |
| Medium | 30–60 minutes |
| Large | up to 90 minutes for the first full pass |

Start where failure hurts most: data loss, login and permissions, money, and the main task the product exists for. Automate checks that will be run again. Try the rest by hand once.

Before anything likely to take more than five minutes, ask what it would reveal and whether something quicker would reveal the same. Run independent checks side by side. Repeat a check only when something it covers has changed.

Going over the target is fine when real defects are still turning up. Note the reason in `now.md`.

Never weaken, skip or delete a test to make it pass. If a test is wrong, fix it and say why.
