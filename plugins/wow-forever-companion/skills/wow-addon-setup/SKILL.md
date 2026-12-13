---
name: wow-addon-setup
description: Installs or updates the Claude Context addon into the player's World of Warcraft Forever AddOns folder so Claude can read their character. Use when the player says "set up the WoW addon", "install Claude Context", "connect my WoW character", or when the wow-quest-helper skill finds no snapshot file.
---

# Install the Claude Context addon

The addon files ship with this plugin in `${CLAUDE_PLUGIN_ROOT}/addon/ClaudeContext/`:
`ClaudeContext.toc`, `ClaudeContext_Camelot.toc` (the Forever-specific table of contents) and `ClaudeContext.lua`.

1. Find the player's WoW Forever install. Defaults: `/Applications/World of Warcraft` on macOS, `C:\Program Files (x86)\World of Warcraft` on Windows. If not there, check other drives for a `World of Warcraft` folder containing `_forever_`.
2. Ask for access to `<install>/_forever_/Interface/AddOns` only.
3. Copy the three files into `<install>/_forever_/Interface/AddOns/ClaudeContext/`. Overwrite older versions of the same three files; touch nothing else in AddOns.
4. List the folder afterwards and check the three files are there with the same sizes as the plugin's copies. If a copy tool reports success but the size is wrong, copy again.
5. Tell the player:
   - Restart WoW Forever, or `/reload` if it's running.
   - If the AddOns list shows it as out of date, tick "Load out of date AddOns".
   - `/cc` (or `/claude`) takes a snapshot and prints a count; `/reload` or logging out writes it to disk.
6. Ask for access to `<install>/_forever_/WTF` so the `wow-quest-helper` skill can read the snapshot.

The addon only reads game state through the normal WoW API and writes one SavedVariables file. It makes no network calls and does not automate gameplay.

If a future Forever patch changes the interface version, update the `## Interface:` line in both `.toc` files (find the current number in any recently updated Forever addon's `.toc`).
