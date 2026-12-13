# UX findings

Friction noticed while using Claude for WoW Forever questions during real play. Newest first. Each entry: what was asked, what went wrong or was slow, and what would fix it.

## 2026-12 sessions before the plugin existed (level 34 to 50, Alliance mage)

- **Classic data presented for Forever.** Several answers relied on Classic sources (Sully McCleary's location, Kalaran Windblade's spot). Fix: corrections file and always labelling Classic-only facts.
- **Missing prerequisites were the top blocker.** "Why can't I see this quest" came up for Krol'dok, the Drowned City, Sully McCleary and the Sunken Temple. Fix: check `completedQuestIDs` against chain prerequisites before answering.
- **Coordinates were useless without TomTom.** The player wanted zone and landmark directions until TomTom was installed. Fix: landmark first, `/way` second.
- **NPC state changes confused answers.** Kalaran Windblade is replaced by Squire Maltrake after his chain; Sanath Lim-yo respawns. Fix: note NPCs that despawn, transform or move.
- **Quest objectives in a different place from the marker.** Release Them's artifact is above ground but the turn-in is in the Slag Pit, not Blackrock Depths. Fix: split objective and turn-in locations in answers.
- **Wanted maps for dungeons.** A text boss list was hard to follow inside the Drowned City and Sunken Temple. Fix: dungeon run sheets with a schematic.
