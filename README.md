# WoW Forever Addons and Macros

Addons, macros and guides for World of Warcraft: Forever, Blizzard's level-60
original-Azeroth mode on the modern client (interface 16001), with notes
for Classic WoW where things differ.

## Macros

| Class | What's there |
| ----- | ------------ |
| [Warrior](macros/warrior/README.md) | 30+ macros for stance dancing, PvE tanking and DPS, and PvP, each tagged Forever, Classic, or Both |

The big Forever difference for warriors: a macro that swaps stance and then
casts needs **two presses** on Forever (one press in Classic). The warrior
guide explains this and is written around it. See [macros/](macros/README.md)
for how to add a macro in game.

## Guides

| Guide | What's there |
| ----- | ------------ |
| [Fury warrior](guides/warrior/README.md) | What the top Fury parses in Barrow Deeps and Hyjal Summit run: raid comp, talents, enchants, rotation and burst timing, and what each raid buff is worth |
| [Fury warrior consumables](guides/warrior/consumables.md) | The best consumable for every slot, its DPS value, cheaper swaps, what stacks and where to get it |

## Addons

| Addon | What it does | Open with | Version |
| ----- | ------------ | --------- | ------- |
| [Wyvern Wits](addons/WyvernWits) | Reverse-trivia minigame on flight paths: rarer valid answers send an 8-bit Thrall diving deeper | `/wits`, or it opens on takeoff | 0.1.0 |
| [Fury Focus](addons/FuryFocus) | Fury warrior raid rotation icons with your keybinds: Whirlwind, Bloodthirst, stance swaps, Rage cooldowns, and Death Wish and Recklessness timed for the kill. Only shows in raids | `/fury` | 0.4.0 |
| [Ore Atlas](addons/OreAtlas) | Mining leveling guide: every ore's skill colors, where to find it, and your Mining progress. Pairs with GatherMate2 | `/ore` | 0.3.0 |

The addons haven't been fully tested in game yet. If you hit a Lua error, turn on
`/console scriptErrors 1` and open an issue with the error text.

## Wyvern Wits

A reverse-trivia game that pops up when you take a flight path. Each prompt
("Name a boss in Molten Core") has a 20 second timer. Any valid answer
counts, but rarer ones score more. Every point drops Thrall on his wind
rider 10 yards deeper: through the clouds, over Durotar, down the canyons,
through Ragefire and the molten core.

<p>
  <img src="docs/screenshots/wyvern-wits-round.png" width="49%" alt="Wyvern Wits mid-game: a Molten Core prompt with Thrall diving past canyon walls">
  <img src="docs/screenshots/wyvern-wits-reveal.png" width="49%" alt="Wyvern Wits reveal: a Far Seer answer, deep in Ragefire">
</p>

_Preview rendered from the addon's own sprite, colors and layout. Real in-game screenshots will replace these once it's been tested._

- **Five tiers:** Peon 10, Grunt 25, Blademaster 45, Far Seer 70,
  Warchief 100.
- **No penalty for wrong guesses:** keep trying until the timer runs out.
  The reveal shows the rarest answer you could have given.
- **Fits the flight:** it times each route, fits the number of prompts to
  the flight, and keeps your best depth per route.
- **Forgiving answers:** short names like STV, BRD and Domo work, and a
  typo or two is forgiven.
- **20 prompts so far:** zones, dungeons, raid bosses, herbs, ores, orc and
  troll lore, dragons, factions, flight points, lore weapons and more.
- **Commands:** `/wits play` for a practice game without flying,
  `/wits auto on` to skip the Start button, `/wits stats` for your records.

[Full Wyvern Wits README](addons/WyvernWits/README.md)

## Fury Focus

A raid rotation helper for Fury warriors. A small, movable set of icons shows
what to press next, with the key it's bound to. It only shows in raids.

- **Next ability:** one large icon, from Whirlwind and Bloodthirst to
  Execute. A blue border means a quick stance swap, for Overpower or
  Spearing Strike.
- **Rage dump:** Heroic Strike lights up at 40 Rage, or Cleave at 25 in AoE
  mode.
- **Burst:** a gold icon times Death Wish for the last 30 seconds of a boss
  fight and Recklessness for the last 15.
- **Cooldown row:** Battle Shout, Spearing Strike, Bloodrage, Berserker Rage,
  Death Wish and Recklessness with countdowns, and a gold edge when it's time
  to press.
- **Checked against real data:** the priority was compared in the WoWSims
  Forever simulator and with 23 top Warcraft Logs parses.
- **Commands:** `/fury unlock` to move it, `/fury show combat` to practice
  on a dummy, `/fury status` to see what the game lets it read.

[Full Fury Focus README](addons/FuryFocus/README.md)

## Ore Atlas

Your Mining leveling guide: one scrollable pane with every ore you can mine,
from Copper to Forever's new Heavy Thorium. It pairs with GatherMate2:
GatherMate2 shows every node on the map, and Ore Atlas tells you which ore to
chase and where.

- **Live Mining skill:** the header shows your rank, trainer hints like
  "Capped at 150. Train Expert…", and skill-ups this session.
- **Best now:** the ore to mine at your skill and where to find it.
- **Ore cards:** each one has a color bar for its orange, yellow, green and
  gray ranges, with a marker at your skill, plus the exact thresholds.
- **Zone buttons:** with GatherMate2 installed, each card lists the zones
  where that ore really spawns, busiest first, with node counts (read from
  your own install, never copied). Click a zone and the world map opens
  there with GatherMate2's node icons.
- **Alts and alerts:** your other characters' Mining levels, and chat
  alerts when your best ore changes.
- **Commands:** `/ore` to open it, `/ore alerts off` to turn off alerts,
  `/ore debug` to check what the game reports.

[Full Ore Atlas README](addons/OreAtlas/README.md)

## Install

Copy an addon folder from `addons/` into
`World of Warcraft\_forever_\Interface\AddOns\`, so you end up with
`AddOns\OreAtlas\OreAtlas.toc` (for example). Then restart the game.

## Development

Requirements: Windows with PowerShell 7, and WoW Forever installed. Node.js
is only needed to rebuild pixel art. VS Code with the recommended extensions
(Lua + WoW API) gives autocomplete for the game API.

```powershell
git clone https://github.com/josephevenson08/wow-forever-addons-and-macros.git
cd wow-forever-addons-and-macros

# Create a new addon from the template and link it into the game
.\scripts\new-addon.ps1 -Name MyAddon -Title "My Addon" -Slash myaddon -Notes "What it does." -Link

# Link every addon in addons\ into the game (directory junctions)
.\scripts\link-addons.ps1

# Build release zips in dist\
.\scripts\package.ps1

# Rebuild sprite textures from the text pixel art in art\
node scripts/build-art.js art/flight-trivia addons/WyvernWits/media
```

The scripts assume the game is at `D:\World of Warcraft\_forever_`. For a
different path, pass `-WowPath` or write the path into
`scripts\wow-path.local.txt`.

After editing Lua, type `/reload` in game. New files or TOC changes need a
full restart. Turn on error popups with `/console scriptErrors 1`.

### Repo layout

```
addons/<Name>/            one folder per addon (folder name = TOC name), each with a README
macros/<class>/           macro guides, one README per class
guides/<class>/           raid guides: comp, talents, rotation, consumables
templates/AddonTemplate/  starting point for new addons
art/                      text pixel-art sources for sprites
scripts/                  new-addon, link-addons, package, build-art
docs/                     Forever API notes and design docs
```

See [docs/forever-api-notes.md](docs/forever-api-notes.md) for what the
Forever API allows and blocks, and
[docs/flight-trivia-design.md](docs/flight-trivia-design.md) for the
Wyvern Wits design.
