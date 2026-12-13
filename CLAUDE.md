# Working on this repo

A Claude plugin marketplace with one plugin, `wow-forever-companion`, for World of Warcraft Forever players.

## Layout

- `.claude-plugin/marketplace.json`: marketplace manifest. Bump the plugin `version` here and in `plugins/wow-forever-companion/.claude-plugin/plugin.json` together.
- `plugins/wow-forever-companion/addon/ClaudeContext/`: the WoW addon (Lua 5.1). `ClaudeContext.toc` and `ClaudeContext_Camelot.toc` must stay identical. Forever's interface version is `16001`.
- `plugins/wow-forever-companion/skills/`: `wow-addon-setup` and `wow-quest-helper`. Skill bodies are instructions for Claude, written as directives.
- `plugins/wow-forever-companion/skills/wow-quest-helper/references/`: parser and reference data the skill loads on demand.
- `tests/`: parser tests with a fixture SavedVariables file. Run `python3 -m unittest discover -s tests`.
- `docs/ux-findings.md`: friction found while using the plugin for real. Add to it; don't rewrite others' entries.

## Rules

- Read `docs/addon-dev-guide.md` before changing the addon.
- Keep player data out of the repo. Routes, snapshots, character and account names, install paths and play-session specifics stay on the player's machine. `ClaudeRoute.lua` is committed only as the empty template. UX findings describe the problem in general terms (class and level are fine; names are not).
- Addon: read-only use of the WoW API, no network, no automation, wrap every API call in `safe()`. Forever may lack retail APIs.
- Data: every quest fact in reference files needs a source URL and a note on whether it is Forever-confirmed or Classic-only. Never invent givers, coordinates or rewards.
- Keep `CHANGELOG.md` current under `## Unreleased`.
- Check before pushing: `luac5.1 -p` on the addon if available, JSON manifests parse, tests pass.
- Work on a branch named for the change and push it; don't push to `main` unless asked.
