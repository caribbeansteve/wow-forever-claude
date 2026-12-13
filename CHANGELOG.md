# Changelog

## Unreleased

## 0.6.1 (2026-12-13)

- Addon: the TomTom arrow only shows the current step. When that step has no coordinates (a teleport or a walk to another zone), the arrow clears instead of pointing ahead at a later step.

- Addon 0.6.0: area steps. A route step can carry `tasks = { {questID, action, label}, ... }` and is done when every task is; tasks finish in any order and each is announced once in chat. The tracker lists every task on its own line, with objective progress for `complete` tasks ("Blood Amber 7/15", from the Classic leaderboard or `C_QuestLog.GetQuestObjectives`), "ready to turn in" for hand-ins, and a dimmed check for finished ones; it resizes to fit. Task state persists per route. Travel steps can carry tasks too (kill on the way) and then need both the arrival and the tasks. Single-quest and travel steps work as before.
- Addon: "next step" is only announced when a step finishes, not on every task.
- `wow-quest-helper`: routes group objectives that share an area into area steps, put on-the-way kills into travel legs, and keep turn-ins with the NPC's area step.
- Tests: Lua 5.1 harness (`tests/lua/`, lupa) that runs the addon against stubbed WoW APIs and checks tracker text and chat announcements; runs in CI.

## 0.5.1 (2026-12-13)

- Addon: teleport spells and flight paths came back empty on a real Forever client. Spells now also read through `C_SpellBook`, flight paths through `C_TaxiMap.GetAllTaxiNodes`, with the Classic calls as fallback.

## 0.5.0 (2026-12-13)

- Addon: travel steps. Route steps can be `kind = "teleport" | "fly" | "boat" | "zeppelin" | "hearth" | "walk"` with `arrive = { zone, subzone }`; they tick off on arrival, and earlier travel steps tick off when a later step finishes.
- Addon: on-screen tracker under the minimap with the current step's instruction (drag to move, `/cc tracker` to hide). `/cc skip` finishes a step the addon can't detect.
- Addon: snapshot `travel` section with teleport/portal spells, hearth location and cooldown, and known flight paths (recorded whenever a flight map opens).
- `wow-quest-helper`: plans travel from the snapshot's real options.

## 0.4.1 (2026-12-13)

- Addon: TomTom's arrow now points at the next open route step instead of the last waypoint added (waypoints are added with `crazy = false`, then the arrow is aimed explicitly, and re-aimed after each step completes).

## 0.4.0 (2026-12-13)

- Skills: `wow-addon-setup` confirms the player's machine, keeps an existing route file, and explains the minimap button; `wow-quest-helper` documents writing routes and asks for a minimap-button save when the snapshot is stale.
- `ClaudeRoute.lua` ships as an empty template; contributor rule against committing player data.
- Addon 0.4.0: routes track themselves. Steps carry `questID` and `action` (`turnin`, `pickup`, `complete`); on turn-in, accept or quest-log change the addon ticks the step off, removes its TomTom arrow, prints the next step and plays a sound. Progress persists per route. Steps with `mapID` use TomTom's API directly (session waypoints that can be removed).
- Addon 0.3.3: routes from Claude. `ClaudeRoute.lua` holds a goal and ordered steps; on load the addon adds them as TomTom waypoints (once per route, `/cc route` to re-add). The minimap tooltip shows the goal and next step.
- Addon 0.3.3: minimap button sits on the rim (radius from the minimap's size, square-minimap aware); AddOn Compartment entry, list icon and category in the TOC.
- `docs/addon-dev-guide.md`: TOC, SavedVariables and API rules for Forever addon work.
- Addon 0.3.1: fixes an empty quest log in real Forever play. The logout save ran after the client had cleared the quest log and overwrote the good snapshot; empty quest, skill, reputation and bag sections now keep the last good copy (listed in `kept`).
- Addon 0.3.1: falls back to `C_QuestLog` for the quest log and `GetProfessions` for professions when the Classic calls return nothing; realm name falls back to `GetNormalizedRealmName`.
- Addon 0.3.1: minimap button. Left-click saves and reloads so the snapshot is on disk in one step; right-click shows what's captured; drag to move. `/cc sync` does the same from chat, `/cc button` hides or shows it.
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
