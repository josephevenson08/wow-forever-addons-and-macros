-- Fury Focus: the Fury priority for raids.
--
-- Level 60 raid Fury, dual-wielding, living in Berserker Stance. The order
-- comes from the WoWSims Forever simulator and 23 top Warcraft Logs parses
-- (numbers and links in the README). Each update picks:
--   main    the next global-cooldown ability to press
--   swap    Battle Stance, when a trip is worth it. Swapping throws away Rage
--           above 25, so Display lays this icon over the main one only while
--           you're low on Rage.
--   burst   Death Wish, Recklessness, then your racial, on bosses only. It
--           has its own icon, so saving one for later never hides the
--           rotation. Before Execute range it's the first two, and Display
--           lights them by the boss's health (see BurstMarks).
--   queue   the on-next-swing Rage dump: Heroic Strike, or Cleave in AoE
--
-- Priority for the main icon, single target:
--   1. Battle Shout if it has run out (or is about to, out of combat)
--   2. Execute phase: Execute. Only when you can't afford it: a trip to
--      Battle Stance for Spearing Strike, which is free and gives 15 Rage
--   3. Sunder Armor, a few at the pull (or kept up, if you set 5)
--   4. Whirlwind, then Bloodthirst
--   5. Reckless Swings when neither is an option
--   6. Only while both are more than one global cooldown away: refresh
--      Battle Shout and Hamstring (both before 5), Berserker Rage (after)
-- Battle Stance trips are for Overpower and Spearing Strike. Rend is only
-- pressed while you're over there anyway.
-- AoE mode: Whirlwind, Execute, Bloodthirst, no Sunder and no stance swaps.

local _, ns = ...

local Rotation = {}
ns.Rotation = Rotation

local S = ns.Spells

local SHOUT, SHOUT_DURATION, SHOUT_REFRESH = "Battle Shout", 120, 10
local SUNDER, SUNDER_DURATION, SUNDER_REFRESH = "Sunder Armor", 30, 8
local SUNDER_OPENING = 15      -- seconds into a fight that opening Sunders are suggested
local REND, REND_DURATION = "Rend", 21
local REND_REFRESH = 15        -- in Battle Stance anyway: recast with this much or less left
local BATTLE, BERSERKER = "Battle Stance", "Berserker Stance"
local SPEAR = "Spearing Strike"

local GCD = 1.5
local LAG = 0.2                -- how far a filler may push Bloodthirst or Whirlwind back
local SWAP_REST = 5            -- after a trip to Battle Stance that got you nothing, wait this long

-- With Improved Whirlwind; every top parse shows exactly these gaps.
local CORE_COOLDOWN = { ["Bloodthirst"] = 6, ["Whirlwind"] = 8 }

-- Your casts that start the global cooldown (Heroic Strike, Cleave, stances,
-- Bloodrage and potions don't).
local ON_GCD = {}
for _, name in ipairs({ "Bloodthirst", "Whirlwind", "Execute", "Overpower", "Spearing Strike", "Hamstring", "Slam",
                        "Reckless Swings", "Berserker Rage", "Victory Rush", "Death Wish", "Recklessness",
                        REND, SUNDER, SHOUT }) do
    ON_GCD[name] = true
end

-- The tracked row: what makes Rage, then what you burst with.
local TRACKED = { SPEAR, "Bloodrage", "Berserker Rage", "Death Wish", "Recklessness", "Blood Fury", "Berserking" }
local BURST = { "Death Wish", "Recklessness", "Blood Fury", "Berserking" }

Rotation.SWAP_RAGE = 35        -- a swap keeps 25 Rage, so go at this much or less
Rotation.BLOODRAGE_RAGE = 50   -- Bloodrage lights up at this much Rage or less
local DEATH_WISH_COOLDOWN = 180

-- When to press the big two before Execute range, in seconds:
--   cover  how long before the kill (Recklessness lasts 15, plus its own
--          global cooldown)
--   lead   at the latest, this long before Execute range starts, so it doesn't
--          cost you an Execute
local TIMING = { ["Death Wish"] = { cover = 30, lead = 3.5 }, ["Recklessness"] = { cover = 17, lead = 2 } }

-- Raids burst at the end: in 47 logged kills the last 20% took about a quarter
-- less time than the rest of the fight would suggest. So it counts as 15%.
local FINISH = 5

---------------------------------------------------------------------------
-- Things we track ourselves from your own casts
---------------------------------------------------------------------------

local lastCast = {}            -- Bloodthirst / Whirlwind -> GetTime()
local lastGCD = 0
local lastShout                -- GetTime() of your last Battle Shout
local sunders, lastSunder = 0, 0
local lastRend
local tripPaid = true          -- did this trip to Battle Stance land anything?
local noSwapBefore = 0         -- GetTime() before which we don't suggest another trip
local fightStart               -- when you got into combat
local bossStart                -- when the boss was pulled, if the game said so
local executeSeen = false      -- Execute has been usable on this target

function Rotation:OnOwnCast(name)
    local now = GetTime()
    if ON_GCD[name] then lastGCD = now end
    if CORE_COOLDOWN[name] then lastCast[name] = now end
    S:NoteCast(name)
    if name == SHOUT then
        lastShout = now
    elseif name == SUNDER then
        if now - lastSunder > SUNDER_DURATION then sunders = 0 end
        sunders = math.min(5, sunders + 1)
        lastSunder = now
    elseif name == BATTLE then
        tripPaid = false
    elseif name == BERSERKER then
        -- a highlight that never turned into an Overpower: don't loop on it
        if not tripPaid then noSwapBefore = now + SWAP_REST end
        tripPaid = true
    elseif name == REND then
        lastRend = now
        tripPaid = true
    elseif name == "Overpower" or name == SPEAR then
        tripPaid = true
    end
end

function Rotation:OnTargetChanged()
    sunders, lastSunder = 0, 0
    lastRend = nil
    executeSeen = false
end

function Rotation:OnCombat(started)
    fightStart = started and GetTime() or nil
end

-- Kept apart from OnCombat: dying and getting a battle res restarts your
-- combat, but not the boss fight.
function Rotation:OnEncounter(started)
    bossStart = started and GetTime() or nil
    if started then fightStart = bossStart end
end

-- The boss's health (in percent) when it has `seconds` to live, going by how
-- fast it has dropped so far:
--   seconds left = elapsed * (health - FINISH) / (100 - health)
local function HealthAt(seconds, elapsed)
    return (100 * seconds + FINISH * elapsed) / (seconds + elapsed)
end

-- When to press Death Wish or Recklessness, as marks on the boss's health
-- bar. We can't see the health, but we do know how long the fight has lasted:
-- after 60 seconds, a boss at 36.5% has about 30 to go.
-- Returns low, high in percent. Press it at `low` or below. Death Wish also
-- goes at `high` or above (nil at first): that fight will last longer than
-- its cooldown, so you get it back for the end.
function Rotation:BurstMarks(name)
    local start, timing = bossStart or fightStart, TIMING[name]
    if not start or not timing then return 20 end
    local elapsed = math.max(1, GetTime() - start)
    local low = math.max(HealthAt(timing.cover, elapsed), 20 + 80 * timing.lead / elapsed)
    low = math.floor(2 * math.min(50, low) + 0.5) / 2
    local high
    if name == "Death Wish" and elapsed >= 15 then
        high = math.max(low + 2, math.ceil(HealthAt(DEATH_WISH_COOLDOWN + 5, elapsed)))
    end
    return low, high
end

function Rotation:SunderCount()
    if GetTime() - lastSunder > SUNDER_DURATION then sunders = 0 end
    return sunders
end

-- Set to 1-4: that many at the pull, then leave Sunder to whoever keeps it
-- up. Set to 5: you're the one keeping it up, so stack and refresh it.
local function SunderDue()
    local db = ns.db
    if not db.sunder or db.aoe then return false end
    local count = Rotation:SunderCount()
    if db.sunderStacks >= 5 then
        return count < 5 or SUNDER_DURATION - (GetTime() - lastSunder) < SUNDER_REFRESH
    end
    if fightStart and GetTime() - fightStart > SUNDER_OPENING then return false end
    return count < db.sunderStacks
end

-- A boss, not trash? None of these three are ever hidden from addons.
function Rotation:OnBoss()
    local boss = UnitIsBossMob and UnitIsBossMob("target")
    if boss and not ns.Secret(boss) then return true end
    local level = UnitLevel("target")
    if not ns.Secret(level) and level == -1 then return true end
    local kind = UnitClassification("target")
    return not ns.Secret(kind) and kind == "worldboss"
end

-- Rend needs time to pay off, so bosses only.
local function RendDue()
    if not ns.db.rend or not S:Known(REND) or not Rotation:OnBoss() then return false end
    return not lastRend or REND_DURATION - (GetTime() - lastRend) <= REND_REFRESH
end

-- Battle Shout: seconds left (nil when unknown) and whether it's due.
-- Out of combat we read the buff itself and sync our timer to it, which
-- also catches another warrior's shout. In combat buffs are hidden, so we
-- count down from your last shout.
function Rotation:ShoutState()
    if not S:Known(SHOUT) then return nil, false end
    if not UnitAffectingCombat("player") and C_UnitAuras and C_UnitAuras.GetAuraDataBySpellName then
        local ok, aura = pcall(C_UnitAuras.GetAuraDataBySpellName, "player", SHOUT, "HELPFUL")
        if ok and not ns.Secret(aura) then
            if not aura then
                -- remember it's missing, so we still say so once combat hides buffs
                lastShout = GetTime() - SHOUT_DURATION
                return 0, true
            end
            local expires = aura.expirationTime
            if not ns.Secret(expires) and expires and expires > 0 then
                lastShout = expires - SHOUT_DURATION
                local left = expires - GetTime()
                return left, left < SHOUT_REFRESH
            end
        end
    end
    if not lastShout then return nil, false end
    local left = math.max(0, SHOUT_DURATION - (GetTime() - lastShout))
    return left, left < SHOUT_REFRESH
end

---------------------------------------------------------------------------
-- Conditions
---------------------------------------------------------------------------

-- In Execute range: Execute is usable. Once it has been usable on this
-- target, "only lacks Rage" counts too, so the phase doesn't flicker off
-- between Executes. (Lacking Rage alone isn't enough: the game may report
-- that above 20% as well.)
function Rotation:ExecutePhase()
    if not S:Known("Execute") then return false end
    local usable, noRage = S:Usable("Execute")
    if usable then
        executeSeen = true
        return true
    end
    return noRage and executeSeen
end

local function GCDLeft()
    return math.max(0, lastGCD + GCD - GetTime())
end

-- Bloodthirst / Whirlwind: is there room for a whole other global cooldown
-- before it comes back? Not learned counts as room.
local function Away(name)
    if not S:Known(name) then return true end
    if not S:OnCooldown(name) or not lastCast[name] then return false end
    return lastCast[name] + CORE_COOLDOWN[name] - GetTime() >= GCDLeft() + GCD - LAG
end

local function Room()
    return Away("Bloodthirst") and Away("Whirlwind")
end

-- Off cooldown but you can't afford it.
local function Starved(name)
    if not S:Known(name) or S:OnCooldown(name) then return false end
    local usable, noRage = S:Usable(name)
    return noRage and not usable
end

-- Hamstring only pays off with Windfury Totem, which reaches the whole raid
-- on Forever. So "auto" means "there's a Shaman in your raid or party".
local shaman = false
function Rotation:CheckGroup()
    shaman = false
    local count = GetNumGroupMembers and GetNumGroupMembers() or 0
    if ns.Secret(count) then return end
    local raid = IsInRaid and IsInRaid()
    for i = 1, count do
        local unit = (raid and "raid" or "party") .. i
        local _, class = UnitClass(unit)
        if not ns.Secret(class) and class == "SHAMAN" then
            shaman = true
            return
        end
    end
end

function Rotation:HamstringOn()
    local setting = ns.db.hamstring
    if setting == "auto" then return shaman end
    return setting == "on"
end

local function Busy(name)
    return not S:Known(name) or S:OnCooldown(name)
end

-- Rage needed for Heroic Strike, or for Cleave in AoE mode.
function Rotation:DumpThreshold()
    return ns.db.aoe and ns.db.cleaveRage or ns.db.dumpRage
end

-- Only used when the game won't light the icon by Rage (see Rage.lua).
local function RageToSpare()
    local rage = S:Rage()
    if rage then return rage >= Rotation:DumpThreshold() end
    return Busy("Bloodthirst") and Busy("Whirlwind")
end

---------------------------------------------------------------------------
-- Blizzard's own Rotation Assistant suggestion, when that mode is on
---------------------------------------------------------------------------

local function AssistantPick()
    local AC = C_AssistedCombat
    if not (AC and AC.IsAvailable and AC.GetNextCastSpell) then return nil end
    local ok, available = pcall(AC.IsAvailable)
    if not ok or ns.Secret(available) or not available then return nil end
    local okNext, spellID = pcall(AC.GetNextCastSpell, false)
    if not okNext or ns.Secret(spellID) or not spellID then return nil end
    return C_Spell.GetSpellName(spellID)
end

function Rotation:AssistantAvailable()
    local AC = C_AssistedCombat
    if not (AC and AC.IsAvailable) then return false, "not in this client" end
    local ok, available, reason = pcall(AC.IsAvailable)
    if not ok then return false, "error" end
    return available and true or false, reason
end

---------------------------------------------------------------------------
-- The pick
---------------------------------------------------------------------------

-- Walks the priority. Returns the first ability that's ready, and Battle
-- Stance as well when a trip there beats it at low Rage.
local function FuryPick(execute)
    local db = ns.db
    local stance = S:Stance()
    local inBattle = stance == BATTLE
    local canSwap = db.swaps and not db.aoe and stance == BERSERKER and GetTime() >= noSwapBefore and S:Ready(BATTLE)
    local canReturn = db.swaps and inBattle

    local pick
    local function Try(name)
        if not pick and S:Ready(name) then pick = name end
        return pick
    end

    if execute then
        -- in Battle Stance anyway: 15 free Rage for the next Execute
        if inBattle and not db.aoe and Try(SPEAR) then return pick end
        -- Recklessness needs Berserker Stance, so on a boss go home for it first
        if canReturn and db.cooldowns and Rotation:OnBoss() and not Busy("Recklessness") and Try(BERSERKER) then
            return pick
        end
        if db.aoe and Try("Whirlwind") then return pick end
        if Try("Execute") then return pick end
        -- short on Rage: Bloodrage and your swings bring it back
        if inBattle and Try("Overpower") then return pick end
        -- Execute always empties your Rage, so only go for Spearing Strike if
        -- you still can't afford the next one once the global cooldown is up
        if canSwap and Starved("Execute") and GCDLeft() <= LAG and S:Known(SPEAR) and not S:OnCooldown(SPEAR)
            and Try(BATTLE) then
            return pick
        end
        if canReturn and Try(BERSERKER) then return pick end
        if db.aoe then Try("Reckless Swings") end
        return pick
    end

    local shoutLeft, shoutDue = Rotation:ShoutState()
    if shoutDue and (shoutLeft <= 0 or not UnitAffectingCombat("player")) and Try(SHOUT) then return pick end
    if SunderDue() and Try(SUNDER) then return pick end

    local room = Room()
    local swap
    if canSwap then
        local overpower = S:Glowing("Overpower") and not S:OnCooldown("Overpower")
        local spear = room and not shoutDue and S:Known(SPEAR) and not S:OnCooldown(SPEAR)
        if overpower or spear then swap = BATTLE end
    end

    if inBattle and not db.aoe then
        -- finish what we came for, add Rend, and go back
        if Try("Overpower") or Try(SPEAR) or Try("Bloodthirst") then return pick end
        if room and shoutDue and Try(SHOUT) then return pick end
        if RendDue() and Try(REND) then return pick end
        if canReturn and Try(BERSERKER) then return pick end
    elseif canReturn and not Busy("Whirlwind") and Try(BERSERKER) then
        return pick
    end
    if Try("Whirlwind") or Try("Bloodthirst") then return pick, swap end

    -- Fillers. Reckless Swings doesn't wait for a gap: pressing it the moment
    -- the big two aren't an option beats holding it.
    if room and shoutDue and Try(SHOUT) then return pick, swap end
    if room and not db.aoe and Rotation:HamstringOn() and Try("Hamstring") then return pick, swap end
    if Try("Reckless Swings") then return pick, swap end
    if room then Try("Berserker Rage") end
    return pick, swap
end

local picked = {}

-- The next burst ability, and whether Display should light it by health.
local function BurstPick(execute)
    if not ns.db.cooldowns or not UnitAffectingCombat("player") or not Rotation:OnBoss() then return nil end
    for _, name in ipairs(BURST) do
        if S:Ready(name) and (execute or TIMING[name]) then return name, not execute end
    end
end

-- Returns a table with main, swap, burst, queue (spell names or nil),
-- byHealth (light the burst icon by the boss's health) and execute (true in
-- the execute phase). The same table is reused every time.
function Rotation:Pick()
    local db = ns.db
    local execute = self:ExecutePhase()
    wipe(picked)
    picked.execute = execute
    if db.mode == "blizzard" then picked.main = AssistantPick() end
    if not picked.main then picked.main, picked.swap = FuryPick(execute) end

    picked.burst, picked.byHealth = BurstPick(execute)

    -- Rage dump. On one target it stops in the execute phase; with adds the
    -- top parses keep cleaving. When the game lets us light the icon by Rage
    -- (Display does that), it's always a candidate here.
    local dump = db.aoe and "Cleave" or "Heroic Strike"
    if (not execute or db.aoe) and S:Ready(dump) and not S:Queued(dump) and (ns.Rage:Works() or RageToSpare()) then
        picked.queue = dump
    end
    return picked
end

local tracked = {}

-- The tracked row, always in the same order. Each entry has the name, the
-- seconds left (0 = ready, nil = on cooldown for an unknown time) and `cue`:
--   "now"    press it
--   "rage"   press it if you're low on Rage (Display lights it by Rage)
--   "swap"   the same, for a trip to Battle Stance
--   "health" press it if the boss is low (Display lights it by health)
function Rotation:Tracked(pick)
    local n = 0
    for _, name in ipairs(TRACKED) do
        if S:Known(name) then
            n = n + 1
            local entry = tracked[n] or {}
            tracked[n] = entry
            entry.name, entry.left, entry.cue = name, S:CooldownLeft(name), nil
            if entry.left == 0 and UnitAffectingCombat("player") then
                if name == pick.main then
                    entry.cue = "now"
                elseif name == pick.burst then
                    entry.cue = pick.byHealth and "health" or "now"
                elseif name == SPEAR then
                    if pick.main == BATTLE then
                        entry.cue = "now"
                    elseif pick.swap then
                        entry.cue = "swap"
                    end
                elseif name == "Bloodrage" then
                    -- off the global cooldown: in the execute phase it's for
                    -- the moment you can't afford Execute
                    if not pick.execute then
                        entry.cue = "rage"
                    elseif Starved("Execute") then
                        entry.cue = "now"
                    end
                end
            end
        end
    end
    for i = n + 1, #tracked do tracked[i] = nil end
    return tracked
end
