-- Fury Focus: what we can know about a spell, and which key it's bound to.
--
-- WoW Forever runs Midnight's addon rules: in combat your Rage, the target's
-- health and auras are "secret" (addons can't read them). What stays
-- readable, and what this file relies on:
--   C_Spell.IsSpellUsable  -> usable? (right stance, enough Rage, Execute
--                             range) and "not enough Rage?" as booleans
--   C_Spell.GetSpellCooldown -> isActive / isOnGCD (never secret)
--   C_Spell.IsCurrentSpell -> Heroic Strike already queued for the next swing?
--   your stance, your own action bars and key bindings
-- Spells are looked up by name, so every rank works.

local _, ns = ...

local Spells = {}
ns.Spells = Spells

local function Secret(value)
    return issecretvalue and issecretvalue(value)
end
ns.Secret = Secret

---------------------------------------------------------------------------
-- Known / ready
---------------------------------------------------------------------------

local known = {}
local onGCD = {}       -- name -> isOnGCD, noted while the game reports a cooldown change
local glowing = {}     -- name -> true while the game highlights the spell's button

function Spells:Reset()
    wipe(known)
    wipe(onGCD)
end

-- Blizzard's API notes say isOnGCD can only be trusted while handling
-- SPELL_UPDATE_COOLDOWN, so we write it down then and use that copy.
function Spells:NoteCooldowns()
    for name, yes in pairs(known) do
        if yes then
            local cd = C_Spell.GetSpellCooldown(name)
            local flag = cd and cd.isOnGCD
            if Secret(flag) then flag = nil end
            onGCD[name] = flag and true or false
        end
    end
end

-- True if the player has this spell (any rank).
function Spells:Known(name)
    local value = known[name]
    if value == nil then
        value = C_Spell.GetSpellInfo(name) ~= nil
        known[name] = value
    end
    return value
end

function Spells:Texture(name)
    return C_Spell.GetSpellTexture(name)
end

-- On a real cooldown (not just the global cooldown)?
function Spells:OnCooldown(name)
    local cd = C_Spell.GetSpellCooldown(name)
    if not cd then return false end
    local active, gcd = cd.isActive, onGCD[name]
    if not Secret(active) and active ~= nil then
        if not active then return false end
        if gcd == nil then gcd = cd.isOnGCD end
        return not (not Secret(gcd) and gcd)
    end
    -- older API shape: work it out from start/duration when they're readable
    local start, duration = cd.startTime, cd.duration
    if Secret(start) or Secret(duration) or not start or not duration then return false end
    return duration > 1.5 and start + duration > GetTime()
end

-- Seconds each cooldown lasts. Corrected below whenever the game lets us
-- read the real one (out of combat).
local COOLDOWN = { ["Spearing Strike"] = 15, ["Bloodrage"] = 60, ["Berserker Rage"] = 30, ["Death Wish"] = 180,
                   ["Recklessness"] = 1800, ["Blood Fury"] = 120, ["Berserking"] = 180 }
local readyAt = {}     -- name -> GetTime() when it comes back

-- You pressed it: start our own countdown, because combat hides the game's.
function Spells:NoteCast(name)
    if COOLDOWN[name] then readyAt[name] = GetTime() + COOLDOWN[name] end
end

-- Seconds until a cooldown is back: 0 when ready, nil when it isn't ready
-- and we don't know how long is left (used before you logged in, say).
function Spells:CooldownLeft(name)
    if not self:OnCooldown(name) then return 0 end
    local cd = C_Spell.GetSpellCooldown(name)
    local start, duration = cd.startTime, cd.duration
    if not Secret(start) and not Secret(duration) and start and duration and duration > 1.5 then
        COOLDOWN[name] = duration
        readyAt[name] = start + duration
    end
    local left = readyAt[name] and readyAt[name] - GetTime()
    return left and left > 0 and left or nil
end

-- usable, notEnoughRage. "Usable" already covers stance, Rage and target
-- conditions such as Execute range.
function Spells:Usable(name)
    local usable, noPower = C_Spell.IsSpellUsable(name)
    if Secret(usable) then usable = false end
    if Secret(noPower) then noPower = false end
    return usable and true or false, noPower and true or false
end

-- Known, off cooldown, and usable right now.
function Spells:Ready(name)
    if not self:Known(name) or self:OnCooldown(name) then return false end
    return (self:Usable(name))
end

-- The player's Rage, or nil when the game hides it (in combat on Forever).
function Spells:Rage()
    local rage = UnitPower("player", (Enum and Enum.PowerType and Enum.PowerType.Rage) or 1)
    if Secret(rage) or rage == nil then return nil end
    return rage
end

-- Is this on-next-swing ability already queued? Pressing it again would
-- cancel it, so the icon hides once it's queued.
function Spells:Queued(name)
    if not C_Spell.IsCurrentSpell then return false end
    local ok, queued = pcall(C_Spell.IsCurrentSpell, name)
    return ok and not Secret(queued) and queued and true or false
end

---------------------------------------------------------------------------
-- Stance and button highlights
---------------------------------------------------------------------------

local STANCE_BY_BAR = { "Battle Stance", "Defensive Stance", "Berserker Stance" }

-- Which stance page the main bar is on, 0 for none. The old global names only
-- exist while the game's "loadDeprecationFallbacks" setting is on.
local function BonusBar()
    local get = (C_ActionBar and C_ActionBar.GetBonusBarOffset) or GetBonusBarOffset
    return get and get() or 0
end

-- Your current stance by name, or nil when there isn't one.
function Spells:Stance()
    if GetNumShapeshiftForms and GetShapeshiftFormInfo then
        for i = 1, GetNumShapeshiftForms() do
            local _, active, _, spellID = GetShapeshiftFormInfo(i)
            if not Secret(active) and active and spellID and not Secret(spellID) then
                return C_Spell.GetSpellName(spellID)
            end
        end
    end
    return STANCE_BY_BAR[BonusBar()]
end

-- The game highlights a button when a proc makes it usable. That's how we
-- hear about Overpower while still in Berserker Stance.
function Spells:SetGlow(spellID, on)
    if not spellID or Secret(spellID) then return end
    local name = C_Spell.GetSpellName(spellID)
    if name then glowing[name] = on or nil end
end

function Spells:Glowing(name)
    if glowing[name] then return true end
    local overlay = C_SpellActivationOverlay
    if not (overlay and overlay.IsSpellOverlayed) then return false end
    local info = C_Spell.GetSpellInfo(name)
    if not info or not info.spellID then return false end
    local ok, on = pcall(overlay.IsSpellOverlayed, info.spellID)
    return ok and not Secret(on) and on and true or false
end

---------------------------------------------------------------------------
-- Key bindings
---------------------------------------------------------------------------

-- Action slot ranges and the binding command for their buttons.
local BARS = {
    { first = 1,   last = 24,  command = "ACTIONBUTTON", main = true },   -- main bar, pages 1-2
    { first = 25,  last = 36,  command = "MULTIACTIONBAR3BUTTON" },        -- right bar
    { first = 37,  last = 48,  command = "MULTIACTIONBAR4BUTTON" },        -- right bar 2
    { first = 49,  last = 60,  command = "MULTIACTIONBAR2BUTTON" },        -- bottom right
    { first = 61,  last = 72,  command = "MULTIACTIONBAR1BUTTON" },        -- bottom left
    { first = 73,  last = 120, command = "ACTIONBUTTON", main = true },   -- main bar in each stance
    { first = 145, last = 156, command = "MULTIACTIONBAR5BUTTON" },
    { first = 157, last = 168, command = "MULTIACTIONBAR6BUTTON" },
    { first = 169, last = 180, command = "MULTIACTIONBAR7BUTTON" },
}

-- First slot of the main bar page on screen right now. Warrior stances
-- swap the main bar: Battle 73-84, Defensive 85-96, Berserker 97-108.
local function MainPageStart()
    local offset = BonusBar()
    if offset > 0 then
        return 73 + (offset - 1) * 12
    end
    local get = (C_ActionBar and C_ActionBar.GetActionBarPage) or GetActionBarPage
    local page = get and get() or 1
    return (page - 1) * 12 + 1
end

-- "SHIFT-NUMPAD1" -> "SN1", "BUTTON4" -> "M4", "CTRL-Q" -> "CQ"
local function ShortKey(key)
    key = key:upper()
    key = key:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("META%-", "M")
    key = key:gsub("NUMPAD", "N"):gsub("MOUSEWHEELUP", "WU"):gsub("MOUSEWHEELDOWN", "WD")
    key = key:gsub("MIDDLEMOUSE", "M3"):gsub("BUTTON", "M")
    key = key:gsub("BACKSPACE", "Bs"):gsub("SPACE", "Sp"):gsub("CAPSLOCK", "Cap")
    return key
end

-- The spell a slot casts: a spell, or the spell a macro would cast now. For
-- a macro the game gives that spell's ID directly (subtype "spell"); without
-- the subtype the number is the macro itself. Empty slots give nothing.
local function SlotSpellName(slot)
    local actionType, id, subType = GetActionInfo(slot)
    if not id or Secret(id) then return nil end
    if actionType == "spell" or (actionType == "macro" and subType == "spell") then
        return C_Spell.GetSpellName(id)
    elseif actionType == "macro" and subType ~= "item" and GetMacroSpell then
        local ok, spellID = pcall(GetMacroSpell, id)
        if ok and spellID then return C_Spell.GetSpellName(spellID) end
    end
end

local bindings = {}
local bindingsDirty = true

function Spells:MarkBindingsDirty()
    bindingsDirty = true
end

-- Rebuild the spell name -> key text table. Slots on the main bar page you
-- can see win over other bars; main bar slots on hidden pages are skipped.
function Spells:ScanBindings()
    bindingsDirty = false
    wipe(bindings)
    local mainStart = MainPageStart()
    for pass = 1, 2 do
        for _, bar in ipairs(BARS) do
            if (pass == 1) == (bar.main == true) then
                for slot = bar.first, bar.last do
                    local visible = not bar.main or (slot >= mainStart and slot < mainStart + 12)
                    if visible then
                        local name = SlotSpellName(slot)
                        if name and not Secret(name) and not bindings[name] then
                            local key = GetBindingKey(bar.command .. ((slot - bar.first) % 12 + 1))
                            if key then bindings[name] = ShortKey(key) end
                        end
                    end
                end
            end
        end
    end
    -- the stance bar has its own bindings
    if GetNumShapeshiftForms and GetShapeshiftFormInfo then
        for i = 1, GetNumShapeshiftForms() do
            local spellID = select(4, GetShapeshiftFormInfo(i))
            local name = spellID and not Secret(spellID) and C_Spell.GetSpellName(spellID)
            if name and not bindings[name] then
                local key = GetBindingKey("SHAPESHIFTBUTTON" .. i)
                if key then bindings[name] = ShortKey(key) end
            end
        end
    end
end

-- Key text for a spell ("3", "SQ"), or "" when it isn't bound.
function Spells:Key(name)
    if bindingsDirty then self:ScanBindings() end
    return bindings[name] or ""
end
