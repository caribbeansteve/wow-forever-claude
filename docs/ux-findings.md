# UX findings

Friction noticed while using Claude for WoW Forever questions during real play. Newest first. Each entry: what was asked, what went wrong or was slow, and what would fix it.

## 2026-12-13 first real snapshot (level 54 mage, Windows PC)

- **Routes included quests above the player's level and turn-ins with no known NPC.** The player (55) was sent at level-58/59 quests and told to "check quest text" for most hand-ins. Fix: the route builder should read each quest's level from the snapshot, drop or flag anything 3+ levels up, and look up every turn-in NPC before adding the step; quests whose turn-in is in another zone go on a trip list, not in the current loop.
- **One unfinishable task froze the tracker.** A step held a turn-in whose NPC turned out to be in another zone, so the tracker sat on that step while the player finished later steps. Fix: don't put a task in a step until its turn-in location is known, and let the tracker move past a step whose remaining tasks are all for other zones.
- **Travel step ticked before the player got there.** A "walk to <zone>" step later in the route was marked done because the player happened to be standing in that zone when the route loaded, so the tracker skipped ahead once the earlier steps finished. Fix: only check a step's `arrive` once it is the current step (or the player enters the zone after the previous step is done).
- **Quests that need a far trip got buried.** Felbound Ancients needs a Darnassus round trip; the player preferred to keep questing. Fix: routes should hold far-off turn-ins in a "next city trip" list instead of a step.
- **Arrow out of sync with the tracker.** The tracker said "walk to Moonglade" while the arrow pointed at Talonbranch Glade, a later step. Fixed in 0.6.1: the arrow follows the current step only.
- **Routes were strictly one stop at a time.** Efficient questing overlaps objectives (kill mobs on the way to an NPC, do three kill/collect quests in one loop), but each step held one quest action. Fixed in 0.6.0 with area steps: several tasks per step with live objective progress in the tracker.
- **Installed to the wrong machine.** The chat was linked to the Mac while the player was on the PC. Fix: the setup skill should confirm which computer the player is on before installing.
- **New addon didn't appear until a full client restart.** Players expect `/reload` to be enough. Fix: say "quit and relaunch" up front in setup.
- **Quest log and professions came back empty.** Completed quests (801) worked; the logout save overwrote the in-session snapshot after the client cleared the log. Fixed in addon 0.3.1 by keeping the last good copy.
- **Travel data empty on first try.** A mage's teleports and known flight paths came back empty; Forever uses the newer spellbook and taxi APIs. Fixed in 0.5.1 with fallbacks.
- **Player went off-route before the route caught up.** They took a different path (into Winterspring first), so the route's first steps no longer applied. Routes need to be cheap to rebuild from the latest save.
- **Arrows don't capture travel.** A TomTom arrow across a continent is useless when the real move is "teleport, take the portal, fly". Fixed in 0.5.0 with travel steps, an on-screen tracker and recorded flight paths.
- **TomTom arrow pointed at the last step.** TomTom aims at each new waypoint, so a 10-step route aimed at step 10. Fixed in 0.4.1.
- **Leveling routes had few arrows.** Most open-quest objectives have no sourced coordinates, so only hubs and flight points got TomTom arrows; the rest relied on quest-ID ticking. Fix: an objective-coordinates reference (data agent) and a "where am I" feed so routes can adapt.
- **Route went stale after a turn-in.** The tooltip still said "turn in The Bearer of Bad News" after it was done. Fixed in 0.4.0: steps carry quest IDs and update themselves on turn-in.
- **Minimap button drew over the map, not on the rim.** Hard-coded radius of 80. Fixed in 0.3.3 with LibDBIcon-style placement.
- **Claude wrongly said new addons need a full restart.** The Warcraft Wiki says `/reload` picks up new addons; the real problem was the wrong machine. Now in the dev guide.
- **Wanted directions fed into TomTom and the current goal on hover.** Added Claude-written routes in 0.3.3.
- **Two-step save was clunky.** `/cc` then `/reload` was easy to forget. Fixed with a one-click minimap button (save + reload).

## 2026-12 sessions before the plugin existed (level 34 to 50, Alliance mage)

- **Classic data presented for Forever.** Several answers relied on Classic sources (Sully McCleary's location, Kalaran Windblade's spot). Fix: corrections file and always labelling Classic-only facts.
- **Missing prerequisites were the top blocker.** "Why can't I see this quest" came up for Krol'dok, the Drowned City, Sully McCleary and the Sunken Temple. Fix: check `completedQuestIDs` against chain prerequisites before answering.
- **Coordinates were useless without TomTom.** The player wanted zone and landmark directions until TomTom was installed. Fix: landmark first, `/way` second.
- **NPC state changes confused answers.** Kalaran Windblade is replaced by Squire Maltrake after his chain; Sanath Lim-yo respawns. Fix: note NPCs that despawn, transform or move.
- **Quest objectives in a different place from the marker.** Release Them's artifact is above ground but the turn-in is in the Slag Pit, not Blackrock Depths. Fix: split objective and turn-in locations in answers.
- **Wanted maps for dungeons.** A text boss list was hard to follow inside the Drowned City and Sunken Temple. Fix: dungeon run sheets with a schematic.
