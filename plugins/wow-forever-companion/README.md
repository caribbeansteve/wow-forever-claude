<p align="center"><img src="https://raw.githubusercontent.com/caribbeansteve/wow-forever-claude/main/assets/icon.png" width="128" alt="WoW Forever for Claude icon"></p>

<h1 align="center">WoW Forever for Claude</h1>

<p align="center">Ask Claude about your quests and get answers that start from where your character actually is.</p>

<p align="center">
  <a href="https://github.com/caribbeansteve/wow-forever-claude/actions/workflows/ci.yml"><img src="https://github.com/caribbeansteve/wow-forever-claude/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <img src="https://img.shields.io/badge/WoW-Forever-f2b632" alt="WoW Forever">
  <img src="https://img.shields.io/badge/license-MIT-1d4a3a" alt="MIT license">
</p>

---

Most "where is this quest" answers fail the same way: they don't know what you've already done. This plugin pairs a tiny in-game addon with two Claude skills. The addon saves your quest log, every quest you've completed, your professions and where you are. Claude reads that snapshot, checks prerequisites against your real history, and tells you the next step.

## Ask things like

- "Why can't I see the Sunken Temple quests?"
- "I'm on Release Them, where do I go?"
- "Which Maraudon quests am I carrying and which wing are they in?"
- "What should I do next at my level?"
- "Hints only: where's the Evoroot?"

## Install

**Claude Code**

```
/plugin marketplace add caribbeansteve/wow-forever-claude
/plugin install wow-forever-companion@wow-forever-claude
```

**Claude desktop app:** add `caribbeansteve/wow-forever-claude` as a plugin marketplace, then install **wow-forever-companion**.

Then tell Claude **"set up the WoW addon"**. It finds your WoW Forever folder and installs the Claude Context addon. Restart the game, type `/reload` once, and ask away.

<details>
<summary>Install the addon by hand</summary>

Download `ClaudeContext-vX.Y.Z.zip` from [Releases](https://github.com/caribbeansteve/wow-forever-claude/releases), or copy `plugins/wow-forever-companion/addon/ClaudeContext`, into:

- macOS: `/Applications/World of Warcraft/_forever_/Interface/AddOns/`
- Windows: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\` (or wherever your WoW is installed)
</details>

## In game

| Control | What it does |
|---|---|
| Minimap button, left-click (or `/cc sync`) | Saves your character for Claude and reloads the UI so it's written to disk |
| Minimap button, right-click (or `/cc`) | Shows what's captured |
| Minimap button, hover | Shows Claude's current goal and your next step |
| `/cc route` | Re-adds the current route's TomTom arrows |
| `/cc skip` | Marks the current route step done |
| `/cc tracker` | Hides or shows the on-screen route tracker |
| `/cc button` | Hides or shows the minimap button |

### Routes

Ask Claude for a route ("route me to turn all of this in") and it writes the stops into the addon. After `/reload` they appear as numbered TomTom arrows, and each step ticks itself off when you turn in or pick up its quest, then tells you the next one. Travel is part of the route: teleports, flights and boats are their own steps that tick off when you arrive, and an on-screen tracker under the minimap shows what to do now.

The addon only reads game state through the normal WoW API and writes one SavedVariables file. It makes no network calls and automates nothing.

## What's inside

| Part | Purpose |
|---|---|
| **Claude Context** addon | Saves level, XP, zone, position, quest log, completed quests, professions, reputation, quest items and talents; shows Claude's routes in TomTom |
| `wow-addon-setup` skill | Installs or updates the addon |
| `wow-quest-helper` skill | Reads the snapshot, answers quest, dungeon, leveling and profession questions, and writes in-game routes |
| `parse_snapshot.py` | Turns the SavedVariables file into JSON |

## Limits

- The snapshot is as fresh as your last `/reload` or logout. WoW gives addons no other way to write files.
- Quest data comes from Wowhead's Forever database and community wikis, which are still filling in for new Forever content. Claude says when an answer leans on Classic data.

## Contributing

Corrections to Forever quest data are the most useful thing you can send: open an issue with the quest, what the guides say, and what you saw in game. See [ROADMAP.md](ROADMAP.md) and [CHANGELOG.md](CHANGELOG.md).

Not affiliated with or endorsed by Blizzard Entertainment. World of Warcraft is a trademark of Blizzard Entertainment, Inc.

## License

[MIT](LICENSE)
