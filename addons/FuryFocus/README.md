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
- **Bottom row:** Battle Shout, Spearing Strike, Bloodrage, Berserker Rage,
  Death Wish, Recklessness and your racial (Blood Fury or Berserking). Grey
  with a countdown while on cooldown, in color when ready, and a **gold edge**
  when it's time to press it. Battle Shout turns red under 10 seconds, and
  shows a "?" until the addon knows when you last shouted.
- **Execute phase:** once the boss is in Execute range you get an "EXECUTE"
  banner. If the gold icon is still up, press it first. Then it's Execute
  until the boss is dead.
- **Trash:** no gold icon and no Rend. In Execute range, just Execute.

Interface 16001 (WoW Forever), English client only, because it looks spells up
by their English names. Version 0.4.0. It passes our mock tests, but it hasn't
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
2. **Execute phase:** Death Wish and Recklessness if you haven't pressed them
   yet (the gold icon), then **Execute**. See [below](#the-execute-phase) for
   the two buttons that help when you run dry. Recklessness needs Berserker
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

Death Wish lasts 30 seconds and Recklessness 15, and both should run until the
boss dies. In a quick kill the last 20% goes by in 10 to 15 seconds, so waiting
for Execute range wastes part of both.

The addon can't see the boss's health, but it knows how long the fight has
lasted, so it moves the marks for you:

| Time since the pull | Death Wish lights up at | Recklessness lights up at |
| --- | --- | --- |
| 30 seconds | 50% boss health | 39.5% |
| 1 minute | 36.5% | 26% |
| 1.5 minutes | 29% | 22% |
| 2 minutes | 24% | 21.5% |
| 3 minutes | 21.5% | 21% |

The marks stay a little above 20% even in long fights. That way both are
pressed before the first Execute instead of taking the place of one. They also
allow for raids bursting at the end: in 47 logged kills, the last 20% took
about a quarter less time than the rest of the fight would suggest.

If the boss is dying so slowly that Death Wish will be back before the end, it
lights up early in the fight as well (from 15 seconds in).

**Recklessness** has a 30 minute cooldown, so if you're saving it for a later
boss, just ignore the icon. Execute still shows next to it.

### The execute phase

It's one button: **Execute**. Every Execute spends all your Rage, so sometimes
you can't afford the next one. Only then, the addon shows something else:

1. **Bloodrage** gets its gold edge. It costs no global cooldown.
2. **Battle Stance**, then **Spearing Strike**, if it's ready. It's free and
   gives 15 Rage, which pays for the next Execute. Execute works in Battle
   Stance too, so you stay there until you run dry again.

Whirlwind, Bloodthirst, Reckless Swings and Heroic Strike aren't worth it here
on one target. With adds, switch to AoE mode: it keeps Whirlwind and Cleave
going.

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

Checked on 31 December 2026 against the WoWSims Forever simulator and 23 top
Fury parses from Barrow Deeps and Hyjal Summit on Warcraft Logs. The
simulations use raid gear, full raid buffs and one target. Differences under 5
DPS are noise.

**Burst timing**, by fight length, with the 18/33/0 build:

| Fight | Fury Focus 0.4 | Fury Focus 0.3 (Recklessness at 20%) |
| --- | --- | --- |
| 1 minute | **1,194** | 1,153 |
| 1 minute 40 | **1,090** | 1,083 |
| 3 minutes | **1,030** | 1,020 |

**Spearing Strike and the execute phase**, 3 minutes, 18/33/0, everything else
as in 0.3:

| Change | DPS |
| --- | --- |
| Fury Focus 0.3 | 1,020 |
| Never pressing Spearing Strike | **1,003** |
| Execute phase: Spearing Strike when you can't afford Execute (in 0.4) | 1,021 |
| The same, plus Reckless Swings | 1,019 |
| The same, plus Whirlwind on cooldown | 1,019 |
| The same, plus Heroic Strike from 60 Rage | 1,021 |
| Saving the Mighty Rage Potion for the execute phase | 1,014 |

So Spearing Strike is worth 17 DPS, nearly all of it before Execute range. In
the execute phase it only fills a gap, and nothing else beats plain Execute.

**What each piece is worth** in a 3 minute fight. This one and the next are
from 26 December, with a 17/34/0 build without Spearing Strike:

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

- **Recklessness:** 19 of the 23 used it, 16 of them before their first
  Execute, and half of them with more than 22 seconds left.
- **Execute phase:** in phases under 30 seconds, 140 of about 178 global
  cooldowns were Execute. The rest was mostly Whirlwind on bosses with two
  targets, then Reckless Swings and Spearing Strike.
- **Spearing Strike:** 19 of the 23 pressed it, about twice a minute, starting
  8 to 20 seconds in. They were back in Berserker Stance 2 seconds later.
- **Our marks:** replayed on 19 of those kills, Death Wish would have gone out
  25 to 38 seconds before the end in 14 (6 with the old marks). Recklessness
  would have had a median of 17 seconds left.

And from the first 13 parses, checked on 24 December:

- **Rend:** 9 of the 13 used it, 1 to 3 times per fight, nearly always on a
  Battle Stance trip they were making anyway.
- **Bloodrage** hardly matters in the simulator, but it's free. Top players
  press it at around 40 Rage.
- **Heroic Strike:** they land it anywhere from under 20 to 100 Rage. Change
  the number with `/fury rage 50`.
- **Hamstring:** the simulator rates it higher than top players use it (0 to 6
  casts a fight).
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
  Strike, stance swaps, Bloodrage, Death Wish and Recklessness. If the game
  refuses it, Heroic Strike shows while Bloodthirst and Whirlwind are both on
  cooldown, swaps show at any Rage, Bloodrage's edge is gold whenever it's
  ready, and Death Wish and Recklessness wait for Execute range.
  `/fury status` says which one you're getting.
- **Spearing Strike:** it hits much harder on Giants, Dragonkin and mounted
  targets, but the addon doesn't treat those bosses differently.
- **Potions:** not shown. In the simulator, a Mighty Rage Potion is best used
  as soon as you drop to 30 Rage, not saved for Execute.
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
