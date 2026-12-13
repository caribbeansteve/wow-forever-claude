# Changelog

## Unreleased

- Addon 0.3.0: snapshot now includes reputation standings (`reputation`, plus `collapsedHeaders` for headers whose factions were hidden), quest and quest-starting items in bags (`bagItems`), and a talent summary (`talents`). Each new section is feature-detected and fails on its own without breaking the snapshot.
- Addon: `safe()` now passes through every return value (it dropped values past the eighth, which would have lost `GetFactionInfo`'s header flag and faction ID).
- Addon: snapshots refresh on reputation, bag and talent changes; events a client doesn't know are skipped instead of erroring.
- `wow-quest-helper`: documents the new fields, adds a "what's next" procedure and a hint / location / full-steps spoiler ladder, and uses reputation and bag items when answering.
- Parser: empty Lua tables now parse as `[]` instead of `{}`.
- Tests cover reputation, bag items, talents and empty tables.

## 0.2.0 (2026-12-13)

- Plugin icon, homepage and repository metadata.
- Addon records its own version and the game build in each snapshot.
- Parser keeps UTF-8 character names intact and handles WoW's string escapes.
- Parser tests with a sample SavedVariables file.
- CI: Lua syntax check, manifest validation, TOC parity and parser tests.
- Release workflow: tagging `vX.Y.Z` publishes `ClaudeContext-vX.Y.Z.zip`.
- README rewrite, roadmap, contributor notes, UX findings log.

## 0.1.0 (2026-12-13)

- First release: Claude Context addon, `wow-addon-setup` and `wow-quest-helper` skills, SavedVariables parser.
