# Fury Focus

A Fury warrior rotation helper for WoW Forever. A small, movable set of
icons shows what to press next, with the key it's bound to in the corner:

- **Large icon:** the next ability to press. A **blue border** means a stance
  swap: press it, and the ability you swapped for shows up next.
- **Small icon beside it:** Heroic Strike (or Cleave in AoE mode). It lights
  up at 40 Rage (25 for Cleave) and disappears once it's queued, because
  pressing it twice cancels it.
- **Rage bar:** your Rage, with a white mark at that amount. The edge turns
  gold when you reach it.
- **Battle Shout timer:** the first icon in the bottom row, always on screen.
  It turns red under 10 seconds. It's grey with a "?" until the addon knows
  when you last shouted.
- **Rest of the row:** Death Wish, Recklessness, Bloodrage and your racial
  (Blood Fury or Berserking), each popping up when it's ready.
- **Execute phase:** once the boss is in Execute range, the big icon gets a
  red border and an "EXECUTE" banner, and the burst cooldowns light up gold.

Interface 16001 (WoW Forever). Version 0.2.1. Not tested in game yet.

## Install and set up

1. Copy the `FuryFocus` folder into
   `World of Warcraft\_forever_\Interface\AddOns\`, then restart the game.
   (0.2 adds a file, so `/reload` isn't enough when you update.)
2. Type `/fury unlock`, drag the icons where you want them, then
   `/fury lock`. You can also click Fury Focus in the minimap addon menu to
   unlock or lock.
3. Type `/fury status` once out of combat and once while hitting a target
   dummy. It lists your keybinds and what the game lets the addon see.

The icons show in combat or while you target an enemy. Use
`/fury show always` to keep them up.

## The priority

Level 60 raid Fury, dual-wielding, one target:

1. **Battle Shout** if it has run out.
2. **Execute** below 20%, and nothing else. Reckless Swings when you're short
   on Rage.
3. **Sunder Armor**, 3 at the pull.
4. **Whirlwind** on cooldown.
5. **Bloodthirst** on cooldown.
6. While both are more than one global cooldown away:
   - refresh Battle Shout under 10 seconds
   - swap to **Battle Stance** for **Spearing Strike** and **Rend** (and
     **Overpower** when it lights up), then back to Berserker Stance
   - **Reckless Swings**
   - **Hamstring**, only with a Shaman in the group (it fishes for Windfury)
   - **Berserker Rage**
7. **Heroic Strike** on top of all that, at 40 Rage or more. Not in the
   execute phase.

**AoE mode** (`/fury aoe`): Whirlwind, Execute, Bloodthirst, with Cleave from
25 Rage all the way to the end. No Sunder and no stance swaps. Make a macro
with `/fury aoe` to flip it with one key.

**Burst:** use Death Wish and Recklessness for the last 30 to 40 seconds of a
short fight. Death Wish has a 3 minute cooldown, so in a longer fight use it
early as well. The addon can't know how long a fight will last, so the icons
just show when they're ready, and glow gold in the execute phase.

### Stance swaps on one key

Swapping leaves you at most 25 Rage, so swap when you're low. These macros
swap and attack from the same button, and the addon shows the key for both
halves:

```
#showtooltip
/cast [stance:1] Spearing Strike; Battle Stance
```

```
#showtooltip
/cast [stance:3] Whirlwind; Berserker Stance
```

If you'd rather stay in Berserker Stance, type `/fury swaps off`.

### Recommended talents (18/33/0)

- **Arms 18:** Improved Heroic Strike 3, Improved Rend 3, Improved Tactical
  Mastery 3, Improved Overpower 2, Anger Management 1, Deep Wounds 3,
  Spearing Strike 1, Impale 2.
- **Fury 33:** Cruelty 5, Unbridled Wrath 5, Furious Precision 3, Enrage 3,
  Dual Wield Specialization 5, Reckless Swings 1, Improved Execute 2,
  Improved Berserker Rage 2, Death Wish 1, Improved Whirlwind 2, Flurry 3,
  Bloodthirst 1.

Build link: [Timesaver talent calculator](https://timesaver.gg/tools/wow-forever/talent-calculator/warrior?b=30303213102-050530035122100231).
Abilities you haven't learned are skipped, so other builds work too.

## Where the priority comes from

Checked on 24 December 2026 against two things: 13 top Fury parses from
Hyjal Summit on Warcraft Logs (12 players, 991 to 1,618 DPS) and the WoWSims
Forever simulator (3 minute fight, one target, full raid buffs).

| Rotation | BiS gear DPS | Pre-BiS gear DPS |
| --- | --- | --- |
| Simulator's own best rotation | 1,180 | 1,024 |
| Heroic Strike at 30 Rage | 1,179 | 1,027 |
| Heroic Strike at 50 Rage | 1,176 | 1,017 |
| Heroic Strike at 60 Rage | 1,170 | 1,010 |
| Bloodthirst before Whirlwind | 1,174 | 1,019 |
| **Fury Focus 0.2** | **1,171** | **1,018** |
| Fury Focus 0.2 without Hamstring | 1,154 | 1,008 |
| Fury Focus 0.2 without Rend | 1,150 | 996 |
| Fury Focus 0.2 without stance swaps | 1,134 | not run |
| Fury Focus 0.1.0 | 1,068 | 911 |

These model perfect play, so treat them as a comparison between rotations,
not a DPS promise. Things worth knowing:

- **Heroic Strike:** 30 and 40 are a tie, and 50 is close behind. The logs
  can't settle it: top players land Heroic Strike anywhere from under 20 to
  100 Rage. Change the number with `/fury rage 50`.
- **Hamstring:** the simulator rates it higher than top players use it (0 to 6
  casts a fight).
- **Execute phase:** Whirlwind or Execute first is a tie in the simulator.
  Fury Focus goes with the logs, where all six single-target parses pressed
  only Execute.
- **Sunder Armor:** the logs have a median of 3 per fight. The simulator
  assumes someone else keeps it up.

## What the addon can and can't see

WoW Forever uses Midnight's addon rules. In combat, the game hides your
Rage, the boss's health and the debuffs on it from addons. Fury Focus only
uses what stays visible: whether an ability is usable and off cooldown, your
stance, which buttons the game highlights, and your own casts.

- **Rage:** the addon never learns the number. Blizzard provides a way to
  hand the hidden value straight to the screen, with a rule like "invisible
  below 40". Fury Focus uses that for the bar and for Heroic Strike. If the
  game refuses it, Heroic Strike shows while Bloodthirst and Whirlwind are
  both on cooldown instead, which simulates 0 to 6 DPS lower. `/fury status` says
  which one you're getting.
- **Overpower:** in Berserker Stance the addon only knows it's up if the game
  highlights the button. If it doesn't, you'll see Overpower only while
  you're in Battle Stance anyway (7 DPS lower in the simulator).
- **Sunder count:** it counts **your** Sunders on your current target, not the
  tank's.
- **Rend:** it assumes 21 seconds from your last Rend and can't see bleed
  immunity. Use `/fury rend off` for bosses that can't bleed.
- **Battle Shout:** out of combat the timer reads your actual buff. In combat
  it counts down from the last shout it saw, so it won't notice another
  warrior refreshing it.

`/fury mode blizzard` uses Blizzard's own Rotation Assistant suggestion for
the big icon instead, if the game offers it (turn it on under Options >
Combat).

## Keybinds

The key text comes from your action bars. It finds the spell on any Blizzard
action bar, including the stance pages of your main bar, on the stance bar,
and through macros: a macro counts as the spell its icon shows
(`#showtooltip`). Spells on bars from other addons (Bartender, Dominos,
ElvUI) aren't detected yet. Key names are shortened: `S` = Shift, `C` = Ctrl,
`A` = Alt, `N` = numpad, `M4` = mouse button 4.

## Commands

| Command | What it does |
| --- | --- |
| `/fury unlock`, `/fury lock` | Move the icons, then lock them in place |
| `/fury scale 1.2` | Icon size, 0.5 to 3 |
| `/fury aoe [on\|off]` | AoE mode: Cleave instead of Heroic Strike, no stance swaps |
| `/fury rage 40` | Rage at which Heroic Strike lights up |
| `/fury cleave 25` | Rage at which Cleave lights up |
| `/fury swaps [on\|off]` | Trips to Battle Stance |
| `/fury rend [on\|off]` | Rend |
| `/fury hamstring auto\|on\|off` | Hamstring filler; `auto` means with a Shaman in the group |
| `/fury sunder on\|off\|1-5` | 1 to 4: that many at the pull. 5: keep it up yourself |
| `/fury bar [on\|off]` | The Rage bar |
| `/fury cds [on\|off]` | Cooldown icons |
| `/fury show combat\|always` | When the icons show |
| `/fury mode fury\|blizzard` | Our priority, or Blizzard's Rotation Assistant |
| `/fury status` | What the game lets the addon see, and your keybinds |
| `/fury reset` | Reset settings and position |

`/furyfocus` works too. The icons stay hidden on characters that aren't
warriors.

## Files

| File | Purpose |
| --- | --- |
| `Core.lua` | Settings, events, slash commands |
| `Spells.lua` | Spell usable/cooldown checks, stance, keybind lookup |
| `Rage.lua` | Showing Rage without reading it |
| `Rotation.lua` | The Fury priority, execute phase, Sunder, Rend and Battle Shout tracking |
| `Display.lua` | The movable icons, the Rage bar and the Battle Shout timer |

## Sources

- Priority: [WoWSims Forever Fury simulator](https://wowsims.com/forever/warrior/dps/)
  and [its rotation file](https://github.com/wowsims/forever/blob/master/ui/specs/warrior/dps/apls/fury.apl.json);
  [Warcraft Logs, Hyjal Summit](https://forever.warcraftlogs.com/), including
  [the top-ranked Fury parse](https://forever.warcraftlogs.com/reports/wxpDvN4XM7tkQWVF?fight=1&type=damage-done&source=13)
- What addons can see: Blizzard's own
  [API documentation for Forever](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated)
  (UnitPowerPercent, C_CurveUtil, C_Spell, C_SpellActivationOverlay)
