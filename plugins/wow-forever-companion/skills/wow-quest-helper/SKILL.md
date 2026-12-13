---
name: wow-quest-helper
description: Answers World of Warcraft Forever quest, dungeon, leveling and profession questions using the player's real character snapshot from the Claude Context addon. Use when the player asks "where do I go next", "what's the prerequisite for X", "why can't I see this quest", "what quests do I have for this dungeon", "how do I finish this quest", or anything about their WoW Forever character's progress.
---

# WoW Forever quest helper

Answer WoW Forever questions from the player's actual state, not from guesses. The Claude Context addon (installed by the `wow-addon-setup` skill) saves a snapshot of the character to a SavedVariables file.

## 1. Load the snapshot

1. Find the file. It lives at:
   `<WoW install>/_forever_/WTF/Account/<ACCOUNT>/<Realm>/<Character>/SavedVariables/ClaudeContext.lua`
   - macOS default install: `/Applications/World of Warcraft`
   - Windows default install: `C:\Program Files (x86)\World of Warcraft`, but players often use another drive (check `D:\`, `E:\` for a `World of Warcraft` folder).
   - If several characters have the file, pick the one the player names, else the most recently modified.
2. Get access to the file with whatever local file tools the session has (a connected folder, a device bridge, or a file the player attaches). Request only the `_forever_/WTF` folder, never the whole drive.
3. Read it. It is a Lua table assignment `ClaudeContextDB = { ... }`. For large files run `python3 ${CLAUDE_PLUGIN_ROOT}/skills/wow-quest-helper/references/parse_snapshot.py <file>` to get JSON.
4. Check `savedAt`. The game only writes SavedVariables on `/reload` or logout. If the snapshot is more than an hour old, or the player says they've progressed since, ask them to type `/reload` and then re-read.
5. If the file is missing, the addon is not installed or has never been reloaded. Run the `wow-addon-setup` skill or ask the player to `/reload` once.

## 2. What the snapshot contains

- `name`, `realm`, `race`, `class`, `level`, `xp`, `xpMax`, `rested`, `money` (copper)
- `zone`, `subzone`, `position` (`map`, `x`, `y` as map percentages, may be nil), `bindLocation`
- `quests`: the quest log. Each has `title`, `id`, `level`, `zone` (the log header), `complete` (true, false or "failed"), `group`, and `objectives` (`text`, `done`)
- `completedQuestIDs`: every quest ID this character has turned in
- `skills`: professions and weapon skills with `rank` and `max`

## 3. Answer from the snapshot

- Check `quests` and `completedQuestIDs` before answering prerequisite questions. Say plainly which prerequisite is done and which is missing, with quest names, not just IDs.
- Look up quest IDs and chains on Wowhead's Forever database first (`https://www.wowhead.com/forever/quest=<id>`), then the Warcraft Wiki and Forever guide sites. Note when a source is Classic-only; Forever adds and changes quests.
- Match the answer to level, class and professions: skip quests far below or above level, flag class quests, and mention profession recipes the player can actually train.
- Give directions by zone and landmark first. Add a TomTom command (`/way <Zone> <x> <y> <label>`) only when coordinates come from a source, and say when coordinates are from Classic.
- Group dungeon quests by where to pick them up, and mark which ones the player already has in the log.
- Never invent quest givers, coordinates, or rewards. If sources disagree or are silent, say so.
- Keep it short: the next action first, then the why.

## 4. Spoilers

Default to the direct answer. If the player asks for hints only, give the nearest landmark or mechanic and stop; reveal exact steps only when asked.
