# Changelog

This project follows [semantic versioning](https://semver.org).

## Unreleased

### Added
- `/oneshot` skill: discovery, planning, building, testing, design review and finishing.
- Completion check that sends an early stop back to open criteria, with a backstop that ends unproductive runs.
- State in `.oneshot/`, so any session can resume a run.
- Parallel building: independent parts of a larger project are built at the same time by subagents, each in its own copy of the repository.
- Three levels of usage: efficient by default, `/oneshot-fast` and `/oneshot-max` to turn it up.
- Large tasks in existing projects, and runs without questions when the user asks for that.
- Overnight mode: background sessions that wait for usage limits to reset and can be restarted after a crash or reboot.
- Unit and integration tests that need no account and use no quota.

### Changed
- Renamed from Persist to OneShot before any release. The state folder is now `.oneshot/`.
