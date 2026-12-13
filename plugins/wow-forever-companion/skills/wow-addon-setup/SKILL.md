---
name: wow-addon-setup
description: Installs or updates the Claude Context addon into the player's World of Warcraft Forever AddOns folder so Claude can read their character. Use when the player says "set up the WoW addon", "install Claude Context", "connect my WoW character", or when the wow-quest-helper skill finds no snapshot file.
---

# Install the Claude Context addon

The addon ships with this plugin in `${CLAUDE_PLUGIN_ROOT}/addon/ClaudeContext/`: `ClaudeContext.toc`, `ClaudeContext_Camelot.toc` (Forever's own table of contents), `ClaudeContext.lua` and `ClaudeRoute.lua` (an empty route template).

1. Confirm which computer the player is playing on before touching files. If the session is linked to a different machine, say so and stop; don't install somewhere they aren't playing.
2. Find the WoW Forever install. Defaults: `/Applications/World of Warcraft` on macOS, `C:\Program Files (x86)\World of Warcraft` on Windows. Players often install elsewhere: check other drives for a `World of Warcraft` folder containing `_forever_`.
3. Ask for access to `<install>/_forever_/Interface/AddOns` only.
4. Copy the files into `<install>/_forever_/Interface/AddOns/ClaudeContext/`:
   - Always copy `ClaudeContext.toc`, `ClaudeContext_Camelot.toc` and `ClaudeContext.lua`, overwriting older versions.
   - Copy `ClaudeRoute.lua` only if it doesn't exist yet. An existing one holds the player's current route.
   - Touch nothing else in AddOns.
5. List the folder afterwards and compare sizes with the plugin's copies. If a copy tool reports success but a size is wrong, copy that file again under a fresh name and retry.
6. Tell the player:
   - `/reload` loads it (a full restart isn't needed). If it shows as out of date, tick "Load out of date AddOns".
   - Left-click the map-icon minimap button (or `/cc sync`) to save their character for Claude. It reloads the UI for a few seconds; WoW only writes addon data on reload or logout.
   - Right-click shows what's captured; drag moves the button; `/cc button` hides it.
7. Ask for access to `<install>/_forever_/WTF` so the `wow-quest-helper` skill can read the snapshot.

The addon only reads game state through the normal WoW API and writes one SavedVariables file. It makes no network calls and does not automate gameplay.

If a Forever patch changes the interface version, update the `## Interface:` line in both `.toc` files (copy the number from any recently updated Forever addon).
