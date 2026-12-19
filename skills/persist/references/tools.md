# Choosing and installing tools

Recommend what the project needs without waiting to be asked. For each suggestion, tell the user what it adds, where it comes from, its licence, and whether it needs their approval.

## Finding them

Check what is already installed first, including skills and plugins in this session. Then look at official sources: the framework's own documentation, package registries, the Claude plugin directory and Anthropic's skills repository. Prefer, in order: already installed, official, reputable open source, lightweight, free.

Skip anything that saves only a few lines of code or duplicates a tool the project has.

## Before installing

Confirm the exact name on its official page, because look-alike packages are a common attack. Check the licence suits the project, that it is maintained, and how big it is. Check free disk space before large downloads.

| What | Approval |
|---|---|
| Project dependencies, inside the project | None needed |
| System-wide tools, large downloads such as models | Must be named in the approved plan |
| Third-party skills, plugins, MCP servers | Must be named in the approved plan, after you have read their contents. They can run code and change how you behave |
| Anything paid, or needing `sudo` | Never on your own |

If you find out after approval that something in the middle rows would help, look for a project-local alternative. If there is none, mark what depends on it blocked and say what approval would unlock.

## After installing

Run it once to confirm it works, pin the version in the project's lock file, and record it in `installed.md`. If an install fails, read the error, then try a supported version or an alternative. Do not force past a dependency conflict without understanding it.
