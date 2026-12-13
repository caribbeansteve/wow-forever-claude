# WoW Forever for Claude

A Claude plugin for World of Warcraft Forever players. A tiny in-game addon saves your character's state (quest log with objectives, every completed quest, professions, level, zone), and Claude reads it so quest answers start from where you actually are: which prerequisites you've done, what's left in a chain, which dungeon quests you're carrying.

## What's inside

| Part | What it does |
|---|---|
| `Claude Context` addon | Saves a snapshot of your character to SavedVariables on `/reload` or logout. No network calls, no automation. |
| `wow-addon-setup` skill | Installs or updates the addon into your WoW Forever AddOns folder. |
| `wow-quest-helper` skill | Reads the snapshot and answers quest, dungeon, leveling and profession questions with sources and TomTom-ready directions. |

## Install

**Claude Code**

```
/plugin marketplace add caribbeansteve/wow-forever-claude
/plugin install wow-forever-companion@wow-forever-claude
```

**Claude desktop app**: add `caribbeansteve/wow-forever-claude` as a plugin marketplace, then install **wow-forever-companion**.

Then ask Claude: "set up the WoW addon". It copies the addon into `_forever_/Interface/AddOns`. Restart WoW, type `/reload` once, and ask away.

### Manual addon install

Copy `plugins/wow-forever-companion/addon/ClaudeContext` into `World of Warcraft/_forever_/Interface/AddOns/`.

## In game

- `/cc` or `/claude`: take a snapshot now and print what was captured.
- `/reload` or log out: writes the snapshot to disk. Do this before asking Claude a question.

The snapshot lives at `_forever_/WTF/Account/<ACCOUNT>/<Realm>/<Character>/SavedVariables/ClaudeContext.lua`.

## Limits

- It is only as fresh as your last `/reload` or logout; WoW doesn't let addons write files any other way.
- Quest chain lookups come from Wowhead's Forever database and community wikis, which are still filling in for new Forever content.

## License

MIT
