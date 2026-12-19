# Changelog

This project follows [semantic versioning](https://semver.org).

## Unreleased

### Added
- `/oneshot` skill: discovery, planning, building, testing, design review and finishing.
- Completion check that sends an early stop back to open criteria, with a backstop that ends unproductive runs.
- State in `.oneshot/`, so any session can resume a run.
- Overnight mode: background sessions that wait for usage limits to reset and can be restarted after a crash or reboot.
- Unit and integration tests that need no account and use no quota.
