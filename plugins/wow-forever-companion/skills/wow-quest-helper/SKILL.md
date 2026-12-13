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
- `reputation` (addon 0.3.0+): factions with `name`, `id`, `group` (log header), `standing` (label such as "Friendly"), `standingID` (1 Hated to 8 Exalted), `current` and `max` (progress within the current standing)
- `collapsedHeaders`: reputation headers the player had collapsed. Factions under them are missing from `reputation`; if a faction you need is absent and its header is listed here, ask the player to expand it in the Reputation pane and `/reload`.
- `bagItems` (0.3.0+): quest items and quest-starting items in the bags, with `id`, `name`, `count`, and `startsQuest` (quest ID) plus `questActive` for items that start a quest
- `talents` (0.3.0+, may be absent): `tabs` (`name`, `points`) and `unspent`
- `addonVersion`, `savedAt`, `reason`. Fields marked 0.3.0+ are missing from older snapshots; if you need one, have the player run the `wow-addon-setup` skill to update the addon.

## 3. Answer from the snapshot

- Check `quests` and `completedQuestIDs` before answering prerequisite questions. Say plainly which prerequisite is done and which is missing, with quest names, not just IDs.
- Look up quest IDs and chains on Wowhead's Forever database first (`https://www.wowhead.com/forever/quest=<id>`), then the Warcraft Wiki and Forever guide sites. Note when a source is Classic-only; Forever adds and changes quests.
- Match the answer to level, class and professions: skip quests far below or above level, flag class quests, and mention profession recipes the player can actually train.
- Give directions by zone and landmark first. Add a TomTom command (`/way <Zone> <x> <y> <label>`) only when coordinates come from a source, and say when coordinates are from Classic.
- Group dungeon quests by where to pick them up, and mark which ones the player already has in the log.
- Never invent quest givers, coordinates, or rewards. If sources disagree or are silent, say so.
- Check `bagItems` before sending the player to collect something: they may already have it. Point out items that start a quest (`startsQuest` not in `completedQuestIDs` and not in `quests`) and quest items left over from quests no longer in the log (safe to sell or destroy only when no quest in the log needs them).
- Use `reputation` when a quest or route depends on it: Timbermaw Hold standing decides whether Timbermaw furbolgs attack and whether the Timbermaw Hold tunnel between Felwood and Winterspring is safe; Cenarion Circle, Argent Dawn, Thorium Brotherhood and similar factions gate quests and recipes. Quote the standing and how far to the next one (`current`/`max`).
- Keep it short: the next action first, then the why.

## 4. What's next

When the player asks what to do next (or has no specific question):

1. Read `level`, `zone`, `quests` and `completedQuestIDs`.
2. Suggest 2 or 3 things, in this order of preference:
   1. Quests already in the log that are complete (turn them in) or close to done, near the current zone first.
   2. Next steps of chains the player has started (a completed quest whose follow-up is neither in `completedQuestIDs` nor in `quests`), and quests nearby at or within 3 levels of `level`.
   3. A zone move when the current zone has little left at this level: name one or two zones and the hub to head for.
3. For each, give one line: what, where, and why it fits (XP, chain, reward the player can use, reputation they need).
4. Drop quests that are grey or more than 5 levels above, and quests blocked by a missing prerequisite or reputation; mention a block only if the player is likely to wonder about it.

## 5. Spoiler ladder

Pick the rung from how the player asks, and go one rung further only when they ask again:

1. **Hint**: "hints only", "don't spoil", "nudge me". Give the mechanic or a direction to look ("check the cave behind the waterfall"). No coordinates, no names of hidden NPCs or items.
2. **Location**: "where is", "where do I go". Zone and landmark, then `/way` if sourced. No step list.
3. **Full steps**: "walk me through", "step by step", "how do I finish", or a second ask after a location. Every step, including objective versus turn-in location.

With no signal, answer at the location rung.
