# Addon development guide (WoW Forever)

Rules for changing the Claude Context addon. Sources: Warcraft Wiki's [TOC format](https://warcraft.wiki.gg/wiki/TOC_format), [Saved variables](https://warcraft.wiki.gg/wiki/Saved_variables), [Secure Execution and Tainting](https://warcraft.wiki.gg/wiki/Secure_Execution_and_Tainting) and [Lua variable scoping](https://warcraft.wiki.gg/wiki/Lua_variable_scoping), plus what we learned testing on a real Forever client.

## TOC

- Forever's interface number is `16001`. List several with commas: `## Interface: 16001, 11508`.
- Forever reads `AddOnName_Forever.toc` or `AddOnName_Camelot.toc` before the plain `AddOnName.toc`. We ship `_Camelot` and the plain file; keep them identical (CI checks).
- The folder name must match the TOC name. Use backslashes in file paths. Lines over 1024 characters are cut.
- `/reload` picks up new files, new addons and TOC edits. Deleting or renaming a TOC the game already loaded needs a full restart.
- Set `IconTexture`, `Category`, `Notes` and `X-Website` so the AddOns list looks finished.
- Forever supports the AddOn Compartment: `AddonCompartmentFunc` (plus `...OnEnter` / `...OnLeave`) name global functions.

## SavedVariables

- The client runs the addon's files first, then loads saved variables, then fires `ADDON_LOADED`. Defaults set at file scope get overwritten: initialise in `ADDON_LOADED`, checking for `nil`.
- Data reaches disk only on logout, disconnect, quit or `/reload`. `PLAYER_LOGOUT` is the last chance to change it.
- At logout the client may already have emptied the quest log and skill list. Never overwrite a good section with an empty one (see `KEEP` in `ClaudeContext.lua`).
- Only strings, numbers, booleans and tables are saved. Shared table references become separate copies.
- Editing a SavedVariables file while the game runs is pointless: the next save overwrites it. Data Claude sends into the game goes in an addon Lua file instead (`ClaudeRoute.lua`), which `/reload` re-reads.

## Code

- Everything `local` except the saved-variable globals, slash command globals and compartment handlers. Prefix globals with `ClaudeContext`.
- Call every game API through `safe()` and feature-detect: Forever mixes Classic and newer APIs (`C_QuestLog`, `C_Container`, `C_Reputation`). Try the Classic call, fall back to the newer one.
- Register events through `safe()` so unknown events don't error.
- No protected actions, no automation, no network. Don't touch Blizzard frames beyond anchoring our own.
- Minimap buttons: radius from `Minimap:GetWidth()/2 + 5`, square-minimap aware, like LibDBIcon.

## Testing

- Syntax: Lua 5.1 (`lupa.lua51`, `loadstring`), not 5.4.
- Parser: `python3 -m unittest discover -s tests`.
- Route and tracker logic: `python3 tests/lua/run_tests.py` (needs `pip install lupa`) runs the addon against stubbed WoW APIs. Add a case there when you change routes or the tracker; extend `tests/lua/wow_stubs.lua` for new APIs.
- In game: `/cc` prints counts; left-click the minimap button to save and reload; then read `WTF/Account/<acct>/<realm-id>/<Character>/SavedVariables/ClaudeContext.lua`. The realm folder can be a number (`91`), not a name.
- Record anything surprising in `docs/ux-findings.md`.
