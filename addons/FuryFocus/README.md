# Fury Focus

A Fury warrior raid rotation helper for WoW Forever. A small, movable set of
icons shows what to press next, with the key it's bound to in the corner. It
**only shows in raids** (and on world bosses while you're in a raid group).

- **Large icon:** the next ability to press. A **blue border** means a stance
  swap: press it, and the ability you swapped for shows up next.
- **Small icon beside it:** Heroic Strike (or Cleave in AoE mode). It lights
  up at 40 Rage (25 for Cleave) and disappears once it's queued, because
  pressing it twice cancels it.
- **Gold icon next to that:** burst. Death Wish, then Recklessness, then your
  racial, each popping up when it's time on a boss. It has its own spot, so
  saving one for later never hides the rotation.
- **Rage bar:** your Rage, with a white mark at that amount. The edge turns
  gold when you reach it.
- **Bottom row:** Battle Shout, Bloodrage, Berserker Rage, Death Wish,
  Recklessness and your racial (Blood Fury or Berserking). Grey with a
  countdown while on cooldown, in color when ready, and a **gold edge** when
  it's time to press it. Battle Shout turns red under 10 seconds, and shows a
  "?" until the addon knows when you last shouted.
- **Execute phase:** once the boss is in Execute range you get an "EXECUTE"
  banner. Press the gold icon until it's gone, then Execute until it's dead.
- **Trash:** no gold icon and no Rend. In Execute range, just Execute.

Interface 16001 (WoW Forever), English client only, because it looks spells up
by their English names. Version 0.3.1. It passes our mock tests, but it hasn't
been tested in game yet.

## Install and set up

1. Copy the `FuryFocus` folder into
   `World of Warcraft\_forever_\Interface\AddOns\`, then restart the game.
2. Type `/fury unlock`, drag the icons where you want them, then
   `/fury lock`. You can also click Fury Focus in the minimap addon menu to
   unlock or lock.
3. Type `/fury status` once out of combat and once while hitting a target
   dummy. It lists your keybinds and what the game lets the addon see.

Outside a raid the icons stay hidden, dungeons included. To practice on a
target dummy, type `/fury show combat`, and `/fury show raid` when you're
done. Inside a raid they show in combat or while you target an enemy.

**Updating:** delete the old `FuryFocus` folder, copy in the new one and
restart the game. The first line of `/fury` shows the version you're running.
Your settings and icon position are kept. The one change coming from 0.2: the
icons switch to raids only, unless you had picked `/fury show always`.

## The priority

Level 60 raid Fury, dual-wielding, one target:

1. **Battle Shout** if it has run out.
2. **Execute phase:** Death Wish and Recklessness if they're ready (the gold
   icon), then **Execute** and nothing else. Recklessness needs Berserker
   Stance, so if you're in Battle Stance on a boss, it sends you back first.
3. **Sunder Armor**, 3 at the pull.
4. **Overpower** when it lights up and you're at 35 Rage or less: swap to
   Battle Stance, hit it, swap back.
5. **Whirlwind** on cooldown.
6. **Bloodthirst** on cooldown.
7. When neither is an option:
   - refresh **Battle Shout** under 10 seconds
   - swap to Battle Stance for **Spearing Strike**, at 35 Rage or less
   - **Hamstring**, only with a Shaman in the raid (it fishes for Windfury
     Totem, which reaches the whole raid within 30 yards)
   - **Reckless Swings**
   - **Berserker Rage**
8. **Heroic Strike** on top of all that, at 40 Rage or more. Not in the
   execute phase.

Everything in 7 except Reckless Swings waits until Whirlwind and Bloodthirst
are both more than one global cooldown away.

**Rend** is worth it, but only as an extra. While you're in Battle Stance for
Overpower or Spearing Strike, the addon adds Rend if it has 15 seconds or less
left. It never sends you to Battle Stance just for Rend, and it skips Rend on
trash.

**AoE mode** (`/fury aoe`): Whirlwind, Execute, Bloodthirst, with Cleave from
25 Rage all the way to the end. No Sunder and no stance swaps. Make a macro
with `/fury aoe` to flip it with one key.

### Rage

- **Swapping stance** keeps at most 25 Rage, so the swap icon only appears at
  35 Rage or less. Above that you see the filler underneath.
- **Bloodrage** costs no global cooldown. Its edge turns gold at 50 Rage or
  less. In the execute phase it waits until you can't afford Execute.
- **Berserker Rage** and **Reckless Swings** do cost a global cooldown, so
  they go in the gaps.

### Burst

Death Wish lasts 30 seconds and should cover the end of the fight. "At 20%" is
right for a fight of 2.5 minutes or more. In a quick kill the last 20% goes by
in 10 to 15 seconds, so waiting for it wastes half of Death Wish.

The addon can't see the boss's health, but it knows how long the fight has
lasted, so it moves the mark for you:

| Time since the pull | Death Wish lights up at |
| --- | --- |
| 30 seconds | 50% boss health |
| 1 minute | 33% |
| 1.5 minutes | 25% |
| 2 minutes or more | 20% |

If the boss is dying so slowly that Death Wish will be back before the end, it
lights up early in the fight as well (from 15 seconds in).

**Recklessness** follows at 20%, right before you start pressing Execute. It
has a 30 minute cooldown, so if you're saving it for a later boss, just ignore
the icon. All 10 top parses that used it did so 14 to 23 seconds before the
kill.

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

Checked on 26 December 2026 against the WoWSims Forever simulator, and on
24 December against 13 top Fury parses from Hyjal Summit on Warcraft Logs (12
players, 991 to 1,618 DPS). The simulations use pre-BiS raid gear, a 17/34/0
build without Spearing Strike, full raid buffs and one target. Differences
under 5 DPS are noise.

**Death Wish timing**, by fight length:

| Fight | Fury Focus 0.3 | Death Wish at 20% | Fury Focus 0.2 |
| --- | --- | --- | --- |
| 1 minute | **1,131** | 1,061 | 1,046 |
| 1.5 minutes | **1,084** | 1,056 | not run |
| 2 minutes | **1,034** | 1,022 | 1,013 |
| 3 minutes | **1,003** | 1,003 | 988 |

In 4 and 5 minute fights, the extra early Death Wish adds 13 to 14 DPS.

**What each piece is worth** in a 3 minute fight:

| Fury Focus 0.3 | DPS |
| --- | --- |
| Everything | **1,003** |
| No Bloodrage | 1,003 |
| No Berserker Rage | 1,000 |
| No Death Wish | 992 |
| No Recklessness | 992 |
| No Rend | 984 |
| No stance swaps | 950 |

**Rage settings**, tested on the simulator's own rotation (960 DPS, no
Recklessness):

| Change | DPS |
| --- | --- |
| Heroic Strike from 25 Rage | 951 |
| Heroic Strike from 30 Rage | 958 |
| Heroic Strike from 35 Rage (simulator's choice) | 960 |
| **Heroic Strike from 40 Rage** | **962** |
| Heroic Strike from 50 Rage | 961 |
| Heroic Strike from 60 Rage | 952 |
| Swapping stance at any Rage, not just 35 or less | 955 |
| Holding Reckless Swings for a gap | 952 |

These model perfect play, so treat them as a comparison between rotations,
not a DPS promise. What the logs add:

- **Rend:** 9 of the 13 parses used it, 1 to 3 times per fight, nearly always
  on a Battle Stance trip they were making anyway.
- **Bloodrage** hardly matters in the simulator, but it's free. Top players
  press it at around 40 Rage.
- **Heroic Strike:** they land it anywhere from under 20 to 100 Rage. Change
  the number with `/fury rage 50`.
- **Hamstring:** the simulator rates it higher than top players use it (0 to 6
  casts a fight).
- **Execute phase:** all six single-target parses pressed only Execute.
- **Sunder Armor:** a median of 3 per fight. The simulator assumes someone
  else keeps it up.

## What the addon can and can't see

WoW Forever uses Midnight's addon rules. In combat, the game hides your
Rage, the boss's health and the debuffs on it from addons. Fury Focus only
uses what stays visible: whether an ability is usable and off cooldown, your
stance, which buttons the game highlights, and your own casts.

- **Rage and boss health:** the addon never learns either number. Blizzard
  provides a way to hand the hidden value straight to the screen, with a rule
  like "invisible below 40". Fury Focus uses that for the Rage bar, Heroic
  Strike, stance swaps, Bloodrage and Death Wish. If the game refuses it,
  Heroic Strike shows while Bloodthirst and Whirlwind are both on cooldown,
  swaps show at any Rage, Bloodrage's edge is gold whenever it's ready, and
  Death Wish waits for Execute range. `/fury status` says which one you're
  getting.
- **Overpower:** in Berserker Stance the addon only knows it's up if the game
  highlights the button. If it doesn't, you'll see Overpower only while
  you're in Battle Stance anyway.
- **Sunder count:** it counts **your** Sunders on your current target, not the
  tank's.
- **Rend:** it assumes 21 seconds from your last Rend and can't see bleed
  immunity. Use `/fury rend off` for bosses that can't bleed.
- **Cooldown timers:** they count from your own presses. If you log in with
  something on cooldown, its icon is grey, and the number appears once
  you're out of combat.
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
| `/fury` | Your version and the list of commands |
| `/fury unlock`, `/fury lock` | Move the icons, then lock them in place |
| `/fury scale 1.2` | Icon size, 0.5 to 3 |
| `/fury aoe [on\|off]` | AoE mode: Cleave instead of Heroic Strike, no Sunder, no stance swaps |
| `/fury rage 40` | Rage at which Heroic Strike lights up, 15 to 100 |
| `/fury cleave 25` | Rage at which Cleave lights up, 15 to 100 |
| `/fury swaps [on\|off]` | Trips to Battle Stance for Overpower and Spearing Strike |
| `/fury rend [on\|off]` | Add Rend to those trips |
| `/fury hamstring auto\|on\|off` | Hamstring filler; `auto` means with a Shaman in the raid or party |
| `/fury sunder on\|off\|1-5` | 1 to 4: that many at the pull. 5: keep it up yourself |
| `/fury bar [on\|off]` | The Rage bar |
| `/fury cds [on\|off]` | The cooldown row (except Battle Shout) and the gold burst icon |
| `/fury show raid\|combat\|always` | Only in raids (default), in any fight, or all the time |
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
| `Rage.lua` | Showing Rage and boss health without reading them |
| `Rotation.lua` | The Fury priority, burst timing, Sunder, Rend and Battle Shout tracking |
| `Display.lua` | The movable icons, the Rage bar and the cooldown row |

## Sources

- Priority: [WoWSims Forever Fury simulator](https://wowsims.com/forever/warrior/dps/)
  and [its rotation file](https://github.com/wowsims/forever/blob/master/ui/specs/warrior/dps/apls/fury.apl.json);
  [Warcraft Logs, Hyjal Summit](https://forever.warcraftlogs.com/), including
  [the top-ranked Fury parse](https://forever.warcraftlogs.com/reports/wxpDvN4XM7tkQWVF?fight=1&type=damage-done&source=13)
- What addons can see: Blizzard's own
  [API documentation for Forever](https://github.com/Gethe/wow-ui-source/tree/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated)
  (UnitPowerPercent, UnitHealthPercent, C_CurveUtil, C_Spell, C_SpellActivationOverlay)
