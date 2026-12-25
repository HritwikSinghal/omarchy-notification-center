# omarchy-notification-center -- Todo

## Notes & Conventions
- This repo is public: nothing personal in `claude/` (no usernames, home paths with names,
  hardware models, accounts, or the maintainer's other repos and configs).
- Develop here; load into the installed plugin by fast-forwarding its clone and restarting
  the shell (workstream "Where things live").
- A shortcut is added in one place, `Shortcuts.js`; the footer hint and the key handler both
  read that table.
- Before calling a change done: `tests/run.sh`, then `tests/e2e/smoke.py <dir>` and
  `tests/e2e/fulltext.py <dir>`, and look at their screenshots against the checklist in `docs/TESTING.md`. New logic gets a test that
  fails on a broken copy (mutation check), not just one that passes.

## Open
- [ ] `notification-panel`: full-text rows on top of 2.0.0, loaded; tests pass (66 unit,
  31 + 36 e2e checks). Next = push and cut 2.1.0; optional e2e for the Spanish UI. Live action buttons PARKED
  (minimal Service.qml patch vs upstream API request)
  -> `claude/workstreams/notification-panel.md`
