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
4. Check `savedAt`. The game only writes SavedVariables on `/reload` or logout. If the snapshot is older than the player's question implies (they mention progress since), ask them to left-click the Claude Context minimap button (or `/cc sync`) and then re-read. Don't ask mid-fight.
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
- `travel` (addon 0.5.0+): `spells` (teleport/portal spells), `hearth`, `hearthCooldown` (seconds), `flightPaths` (names the character can fly to, recorded whenever a flight map was opened).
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

## 6. Send a route into the game

When the player wants directions for several stops (turn-ins, a quest hub sweep, dungeon prep), write a route instead of a list:

1. Write `<install>/_forever_/Interface/AddOns/ClaudeContext/ClaudeRoute.lua` on the player's machine using the format in the template comment. Never write routes into the plugin's own copy.
2. Give the route a new `id` every time; progress is tracked per `id`.
3. For each step set `zone`, `mapID`, `x`, `y` (map percentages from a source), a short `label` ("NPC: what to do") and an optional `note`. Order steps by travel: teleports and flight paths first, finish where the next activity starts.
4. Plan travel as its own steps, using `travel` from the snapshot (`spells` for teleports and portals, `hearth` and `hearthCooldown` in seconds, `flightPaths` the character knows). Only route through flight paths in that list; if it's empty, ask the player to open any flight master's map once and save. Give each travel step `kind` (`teleport`, `fly`, `boat`, `zeppelin`, `hearth`, `walk`), a `label` naming the destination, a `note` with the exact action ("Cast Teleport: Darnassus", "Vesprystus by the dock"), coordinates of the flight master or dock if sourced, and `arrive = { zone = "...", subzone = "..." }`. The step ticks off when the player arrives, and any travel steps before a finished step tick off too.
5. Give every quest step `questID` and `action`:
   - `turnin`: done when the quest is flagged completed.
   - `pickup`: done when the quest is in the log (or already completed).
   - `complete`: done when its objectives are finished.
   The addon ticks steps off by itself on turn-in or accept, removes the TomTom arrow, and prints the next step. Steps without a quest stay until the route is replaced.
6. Overlap objectives that share an area instead of sending the player back and forth one quest at a time. Use area steps: a step with `tasks = { { questID = ..., action = "complete" | "turnin" | "pickup", label = "..." }, ... }` plus the usual `zone`, `mapID`, `x`, `y`, `label` and `note`. Tasks use the same `action` rules as quest steps; the step is done when every task is done, in any order.
   - Group kill and collect quests whose mobs or items are in the same area into one area step (three kill/collect quests in one loop), with the step's coordinates at the middle of that area and a `note` giving the loop order if a source supports it.
   - Put kill/collect tasks that can be done on the way into the travel leg: give the travel step (`kind` and `arrive`) its own `tasks`. It then needs the arrival and its tasks, so only add tasks whose mobs are really along the path.
   - Keep turn-ins and pickups as tasks of the area step where the NPC stands, not of the step where the objectives were done.
   - Keep single-quest steps for lone stops; mixing them with area steps is fine.
   The tracker lists each task on its own line with its objective progress ("Blood Amber 7/15"), and the addon announces each task and the step as they finish.
7. Take quest IDs from the snapshot's `quests` and from the source you looked them up in; don't guess IDs.
8. Steps the addon can't detect (talk to an NPC, discover a flight path) stay open until the player types `/cc skip`. Keep them rare.
9. Tell the player to `/reload`. If an older route's arrows are still in TomTom, suggest `/way reset all` first. The current step shows in an on-screen tracker under the minimap (`/cc tracker` hides it).

Common classic `mapID`s: Elwynn Forest 1429, Stormwind City 1453, Ironforge 1455, Dun Morogh 1426, Burning Steppes 1428, Searing Gorge 1427, Redridge Mountains 1433, Blasted Lands 1419, Swamp of Sorrows 1435, Western Plaguelands 1422, Eastern Plaguelands 1423, The Hinterlands 1425, Tanaris 1446, Un'Goro Crater 1449, Felwood 1448, Feralas 1444, Winterspring 1452, Azshara 1447. For anything else, omit `mapID` and the addon falls back to TomTom's `/way` zone-name lookup.
