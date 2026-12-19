# Security

## What OneShot runs

- Three hooks, all short shell scripts in `hooks/`. They act only in folders with a `.oneshot/run` file, write only inside `.oneshot/`, and make no network requests.
- Two state scripts in `skills/oneshot/scripts/`. Starting a run also adds one line to the project's `.git/info/exclude`, so that builders' working copies are never committed. The overnight script also starts and stops Claude Code background sessions.
- It collects no data, stores no credentials and bundles no third-party code.

## What to keep in mind

An autonomous run executes code and installs packages with your permissions. The limits in the instructions are guidance to the model. The enforced limits are Claude Code's permission system and, overnight, the deny rules in `overnight.sh`. Deny rules match command text, so they stop ordinary use, not every possible disguise.

For stronger isolation, turn on [Claude Code's sandbox](https://code.claude.com/docs/en/sandboxing) or use a container or a separate user account. Don't run it in a folder holding production credentials. Review the result before deploying it.

Opening someone else's project that contains a `.oneshot/` folder doesn't start anything: the run file is excluded from Git, and a run belongs to one session.

## Reporting a problem

Please report vulnerabilities privately through the repository's **Security → Report a vulnerability** page, not in a public issue.
