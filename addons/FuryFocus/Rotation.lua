-- Fury Focus: the Fury priority.
--
-- Level 60 raid Fury, dual-wielding, living in Berserker Stance. The order
-- comes from 13 top Warcraft Logs parses and the WoWSims Forever simulator
-- (numbers and links in the README). Each update picks:
--   main      the next global-cooldown ability to press (or a stance swap)
--   queue     the on-next-swing Rage dump: Heroic Strike, or Cleave in AoE
--   cooldowns the burst buttons that are ready
--
-- Priority for the main icon, single target:
--   1. Battle Shout if it has run out (or is about to, out of combat)
--   2. Execute phase: Execute and nothing else; Reckless Swings when short
--      on Rage
--   3. Sunder Armor, a few at the pull (or kept up, if you set 5)
--   4. Whirlwind, then Bloodthirst
--   5. Only while both of those are more than one global cooldown away:
--      refresh Battle Shout, swap to Battle Stance for Spearing Strike and
--      Rend, Reckless Swings, Hamstring, Berserker Rage
-- AoE mode: Whirlwind, Execute, Bloodthirst, no Sunder and no stance swaps.

local _, ns = ...

local Rotation = {}
ns.Rotation = Rotation

local S = ns.Spells

local SHOUT, SHOUT_DURATION, SHOUT_REFRESH = "Battle Shout", 120, 10
local SUNDER, SUNDER_DURATION, SUNDER_REFRESH = "Sunder Armor", 30, 8
local SUNDER_OPENING = 15      -- seconds into a fight that opening Sunders are suggested
local REND, REND_DURATION = "Rend", 21
local BATTLE, BERSERKER = "Battle Stance", "Berserker Stance"

local GCD = 1.5
local LAG = 0.2                -- how far a filler may push Bloodthirst or Whirlwind back
local SWAP_REST = 5            -- seconds between suggested trips to Battle Stance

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

local COOLDOWNS = { "Death Wish", "Recklessness", "Bloodrage", "Blood Fury", "Berserking" }
local BURST = { ["Death Wish"] = true, ["Recklessness"] = true, ["Blood Fury"] = true, ["Berserking"] = true }

---------------------------------------------------------------------------
-- Things we track ourselves from your own casts
---------------------------------------------------------------------------

local lastCast = {}            -- Bloodthirst / Whirlwind -> GetTime()
local lastGCD = 0
local lastShout                -- GetTime() of your last Battle Shout
local sunders, lastSunder = 0, 0
local lastRend
local lastBerserker = 0        -- when you last went back to Berserker Stance
local fightStart
local executeSeen = false      -- Execute has been usable on this target

function Rotation:OnOwnCast(name)
    local now = GetTime()
    if ON_GCD[name] then lastGCD = now end
    if CORE_COOLDOWN[name] then lastCast[name] = now end
    if name == SHOUT then
        lastShout = now
    elseif name == SUNDER then
        if now - lastSunder > SUNDER_DURATION then sunders = 0 end
        sunders = math.min(5, sunders + 1)
        lastSunder = now
    elseif name == REND then
        lastRend = now
    elseif name == BERSERKER then
        lastBerserker = now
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

local function RendDue()
    if not ns.db.rend or not S:Known(REND) then return false end
    return not lastRend or GetTime() - lastRend >= REND_DURATION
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

-- Bloodthirst / Whirlwind: is there room for a whole other global cooldown
-- before it comes back? Not learned counts as room.
local function Away(name)
    if not S:Known(name) then return true end
    if not S:OnCooldown(name) or not lastCast[name] then return false end
    local now = GetTime()
    local left = lastCast[name] + CORE_COOLDOWN[name] - now
    local gcdLeft = math.max(0, lastGCD + GCD - now)
    return left >= gcdLeft + GCD - LAG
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

-- Hamstring only pays off with Windfury Totem, so "auto" means "there's a
-- Shaman in your group".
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

-- Walks the priority and returns the first ability that's ready.
local function FuryPick(execute)
    local db = ns.db
    local stance = S:Stance()
    local inBattle = stance == BATTLE
    local inBerserker = stance == BERSERKER
    local swaps = db.swaps and S:Known(BATTLE) and S:Known(BERSERKER)

    local pick
    local function Try(name)
        if not pick and S:Ready(name) then pick = name end
        return pick
    end

    local shoutLeft, shoutDue = Rotation:ShoutState()
    if shoutDue and (shoutLeft <= 0 or not UnitAffectingCombat("player")) and Try(SHOUT) then return pick end

    if execute then
        if db.aoe and Try("Whirlwind") then return pick end
        if Try("Execute") then return pick end
        -- short on Rage: go home, then make some
        if swaps and inBattle and Try(BERSERKER) then return pick end
        return Try("Reckless Swings")
    end

    if SunderDue() and Try(SUNDER) then return pick end

    if db.aoe then
        if swaps and inBattle and not Busy("Whirlwind") and Try(BERSERKER) then return pick end
        if Try("Whirlwind") or Try("Bloodthirst") then return pick end
    elseif inBattle then
        -- Whirlwind and most of your crit need Berserker Stance, so finish
        -- what we came for and go back.
        if Try("Overpower") or Try("Spearing Strike") or Try("Bloodthirst") then return pick end
        if RendDue() and Try(REND) then return pick end
        if swaps and Try(BERSERKER) then return pick end
    else
        local rested = GetTime() - lastBerserker >= SWAP_REST
        if swaps and inBerserker and rested and S:Glowing("Overpower")
            and not S:OnCooldown("Overpower") and Try(BATTLE) then
            return pick
        end
        if Try("Whirlwind") or Try("Bloodthirst") then return pick end
        if swaps and inBerserker and rested and Room() then
            local spear = S:Known("Spearing Strike") and not S:OnCooldown("Spearing Strike")
            if (spear or RendDue()) and not shoutDue and Try(BATTLE) then return pick end
        end
    end

    -- Fillers: Reckless Swings also helps when you can't afford the big two.
    local room = Room()
    if room and shoutDue and Try(SHOUT) then return pick end
    if (room or Starved("Bloodthirst") or Starved("Whirlwind")) and Try("Reckless Swings") then return pick end
    if room then
        if not db.aoe and Rotation:HamstringOn() and Try("Hamstring") then return pick end
        Try("Berserker Rage")
    end
    return pick
end

-- Returns main, queue, cooldowns (list of names), executePhase, burstNames (set)
function Rotation:Pick()
    local db = ns.db
    local execute = self:ExecutePhase()
    local main
    if db.mode == "blizzard" then main = AssistantPick() end
    if not main then main = FuryPick(execute) end

    -- Rage dump. On one target it stops in the execute phase; with adds the
    -- top parses keep cleaving. When the game lets us light the icon by Rage
    -- (Display does that), it's always a candidate here.
    local queue
    local dump = db.aoe and "Cleave" or "Heroic Strike"
    if (not execute or db.aoe) and S:Known(dump) and S:Ready(dump) and not S:Queued(dump)
        and (ns.Rage:Works() or RageToSpare()) then
        queue = dump
    end

    -- Burst and Rage cooldowns that are ready now
    local cooldowns = {}
    if db.cooldowns then
        for _, name in ipairs(COOLDOWNS) do
            if S:Known(name) and S:Ready(name) then cooldowns[#cooldowns + 1] = name end
        end
    end

    return main, queue, cooldowns, execute, BURST
end
