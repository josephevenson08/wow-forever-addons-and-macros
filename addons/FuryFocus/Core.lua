-- Fury Focus: settings, events, slash commands.
-- Built for WoW Forever (interface 16001). See CLAUDE.md for API rules.

local ADDON_NAME, ns = ...

local GetMetadata = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local VERSION = GetMetadata(ADDON_NAME, "Version") or "dev"
local PREFIX = "|cffff4020Fury Focus|r:"

-- Settings saved in FuryFocusDB. New keys added here are filled in for
-- existing users on next login without touching what they already set.
local defaults = {
    locked = true,
    scale = 1,
    show = "raid",      -- "raid": only in raids; "combat": any fight; "always"
    mode = "fury",      -- "fury": our priority; "blizzard": Blizzard's Rotation Assistant pick
    sunder = true,      -- Sunder Armor at the pull
    sunderStacks = 3,   -- 1-4: that many at the pull; 5: keep all 5 up yourself
    aoe = false,        -- adds: Cleave as the Rage dump, no Sunder, no stance swaps
    swaps = true,       -- swap to Battle Stance for Overpower and Spearing Strike
    rend = true,        -- add Rend to those trips (off for bosses that can't bleed)
    hamstring = "auto", -- Hamstring as a filler: "on", "off", or "auto" (Shaman in the group)
    dumpRage = 40,      -- light Heroic Strike at this much Rage
    cleaveRage = 25,    -- light Cleave at this much Rage
    rageBar = true,     -- the Rage bar under the icons
    cooldowns = true,   -- track Spearing Strike, Bloodrage, Berserker Rage, Death Wish, Recklessness, racials
}

-- Settings saved by an older version still hold its defaults. Move those to
-- the new ones, and leave anything you changed yourself alone.
local DB_VERSION = 3
local OLD_DEFAULTS = {
    { sunderStacks = 5, dumpRage = 60 },   -- version 1 (0.1.0)
    { show = "combat" },                   -- version 2 (0.2.x)
}
local function Upgrade(db)
    for version = db.version or 1, DB_VERSION - 1 do
        for key, old in pairs(OLD_DEFAULTS[version]) do
            if db[key] == old then db[key] = nil end
        end
    end
    db.version = DB_VERSION
end

local UPDATE_EVERY = 0.1

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------

function ns.Print(...)
    local parts = { PREFIX }
    for i = 1, select("#", ...) do
        parts[#parts + 1] = tostring((select(i, ...)))
    end
    print(table.concat(parts, " "))
end

local function ApplyDefaults(db, defs)
    for key, value in pairs(defs) do
        if type(value) == "table" then
            if type(db[key]) ~= "table" then db[key] = {} end
            ApplyDefaults(db[key], value)
        elseif db[key] == nil then
            db[key] = value
        end
    end
end

local function OnOff(value)
    return value and "|cff40c040on|r" or "|cffff5050off|r"
end

---------------------------------------------------------------------------
-- Events: add a function to `handlers` named after the event, then
-- register it with ns.RegisterEvent("EVENT_NAME").
---------------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
local handlers = {}
ns.handlers = handlers

function ns.RegisterEvent(event)
    eventFrame:RegisterEvent(event)
end

function ns.UnregisterEvent(event)
    eventFrame:UnregisterEvent(event)
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handler = handlers[event]
    if handler then handler(...) end
end)

function handlers.ADDON_LOADED(name)
    if name ~= ADDON_NAME then return end
    ns.UnregisterEvent("ADDON_LOADED")
    FuryFocusDB = FuryFocusDB or {}
    Upgrade(FuryFocusDB)
    ApplyDefaults(FuryFocusDB, defaults)
    ns.db = FuryFocusDB
end

function handlers.PLAYER_LOGIN()
    local _, class = UnitClass("player")
    if class ~= "WARRIOR" then
        ns.Print("you're not a warrior, so Fury Focus stays hidden.")
        return
    end
    ns.Display:Create()
    ns.Rotation:CheckGroup()
    if UnitAffectingCombat("player") then ns.Rotation:OnCombat(true) end
    local elapsed = 0
    eventFrame:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < UPDATE_EVERY then return end
        elapsed = 0
        ns.Display:Update()
    end)
end

-- Your own casts: ability timing, Battle Shout, Rend and your Sunder count.
function handlers.UNIT_SPELLCAST_SUCCEEDED(unit, _, spellID)
    if unit ~= "player" or not spellID or ns.Secret(spellID) then return end
    local name = C_Spell.GetSpellName(spellID)
    if name and not ns.Secret(name) then ns.Rotation:OnOwnCast(name) end
end

function handlers.PLAYER_TARGET_CHANGED()
    ns.Rotation:OnTargetChanged()
end

function handlers.PLAYER_REGEN_DISABLED()
    ns.Rotation:OnCombat(true)
    ns.Rage:Retry()
end
function handlers.PLAYER_REGEN_ENABLED() ns.Rotation:OnCombat(false) end
function handlers.ENCOUNTER_START() ns.Rotation:OnEncounter(true) end
function handlers.ENCOUNTER_END() ns.Rotation:OnEncounter(false) end
function handlers.GROUP_ROSTER_UPDATE() ns.Rotation:CheckGroup() end
function handlers.SPELL_UPDATE_COOLDOWN() ns.Spells:NoteCooldowns() end
function handlers.SPELL_ACTIVATION_OVERLAY_GLOW_SHOW(spellID) ns.Spells:SetGlow(spellID, true) end
function handlers.SPELL_ACTIVATION_OVERLAY_GLOW_HIDE(spellID) ns.Spells:SetGlow(spellID, false) end

local function BindingsChanged()
    ns.Spells:MarkBindingsDirty()
end
handlers.ACTIONBAR_SLOT_CHANGED = BindingsChanged
handlers.UPDATE_BINDINGS = BindingsChanged
handlers.UPDATE_BONUS_ACTIONBAR = BindingsChanged
handlers.ACTIONBAR_PAGE_CHANGED = BindingsChanged
handlers.UPDATE_MACROS = BindingsChanged
handlers.PLAYER_ENTERING_WORLD = BindingsChanged

-- Stance macros switch spells a moment after the stance does, so look twice.
function handlers.UPDATE_SHAPESHIFT_FORM()
    BindingsChanged()
    C_Timer.After(0.2, BindingsChanged)
end

function handlers.SPELLS_CHANGED()
    ns.Spells:Reset()
    ns.Spells:MarkBindingsDirty()
end

for _, event in ipairs({ "ADDON_LOADED", "PLAYER_LOGIN", "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_TARGET_CHANGED",
                         "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "UPDATE_BONUS_ACTIONBAR",
                         "ACTIONBAR_PAGE_CHANGED", "UPDATE_SHAPESHIFT_FORM", "UPDATE_MACROS",
                         "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "PLAYER_REGEN_DISABLED",
                         "PLAYER_REGEN_ENABLED", "ENCOUNTER_START", "ENCOUNTER_END", "GROUP_ROSTER_UPDATE", "SPELL_UPDATE_COOLDOWN",
                         "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" }) do
    ns.RegisterEvent(event)
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------

local commands = {}

local function Toggle(key, label, arg)
    arg = (arg or ""):lower()
    if arg == "on" then
        ns.db[key] = true
    elseif arg == "off" then
        ns.db[key] = false
    else
        ns.db[key] = not ns.db[key]
    end
    ns.Print(label .. ": " .. OnOff(ns.db[key]))
end

function commands.help()
    ns.Print("v" .. VERSION .. " commands:")
    print("  /fury unlock | lock - move the icons, then lock them in place")
    print("  /fury scale 1.2 - icon size, 0.5 to 3")
    print("  /fury aoe [on|off] - AoE mode: Cleave instead of Heroic Strike, no stance swaps (" .. OnOff(ns.db.aoe) .. ")")
    print("  /fury swaps [on|off] - Battle Stance trips for Overpower and Spearing Strike (" .. OnOff(ns.db.swaps) .. ")")
    print("  /fury rend [on|off] - add Rend to those trips; off when the boss can't bleed (" .. OnOff(ns.db.rend) .. ")")
    print("  /fury hamstring auto|on|off - Hamstring filler; auto = with a Shaman in your group (" .. ns.db.hamstring .. ")")
    print("  /fury sunder on|off|1-5 - Sunders at the pull; 5 = keep it up yourself (" .. OnOff(ns.db.sunder)
        .. ", " .. ns.db.sunderStacks .. ")")
    print("  /fury rage 40 - light Heroic Strike at this much Rage (" .. ns.db.dumpRage .. ")")
    print("  /fury cleave 25 - light Cleave at this much Rage (" .. ns.db.cleaveRage .. ")")
    print("  /fury bar [on|off] - the Rage bar (" .. OnOff(ns.db.rageBar) .. ")")
    print("  /fury cds [on|off] - Spearing Strike, Rage and burst cooldown icons (" .. OnOff(ns.db.cooldowns) .. ")")
    print("  /fury show raid|combat|always - only in raids, in any fight, or all the time (" .. ns.db.show .. ")")
    print("  /fury mode fury|blizzard - our priority, or Blizzard's Rotation Assistant (" .. ns.db.mode .. ")")
    print("  /fury status - what the game lets the addon see")
    print("  /fury reset - reset settings and position")
end

-- So nobody wonders where the icons went.
local function HiddenNote()
    if ns.db.show ~= "raid" or not ns.Display.frame or ns.Display:InRaid() then return "" end
    return " The icons are hidden until you're in a raid. To practice on a dummy: /fury show combat"
end

function commands.unlock()
    ns.db.locked = false
    if ns.Display.frame then ns.Display:ApplyLock() end
    ns.Print("unlocked. Drag the icons, then type /fury lock.")
end

function commands.lock()
    ns.db.locked = true
    if ns.Display.frame then ns.Display:ApplyLock() end
    ns.Print("locked." .. HiddenNote())
end

function commands.scale(arg)
    local value = tonumber(arg)
    if not value or value < 0.5 or value > 3 then
        ns.Print("scale must be a number from 0.5 to 3, like /fury scale 1.2")
        return
    end
    ns.db.scale = value
    if ns.Display.frame then ns.Display.frame:SetScale(value) end
    ns.Print("scale " .. value)
end

function commands.aoe(arg) Toggle("aoe", "AoE mode", arg) end
function commands.cds(arg) Toggle("cooldowns", "Cooldown icons", arg) end
function commands.swaps(arg) Toggle("swaps", "Stance swaps", arg) end
function commands.rend(arg) Toggle("rend", "Rend", arg) end
function commands.bar(arg) Toggle("rageBar", "Rage bar", arg) end

function commands.hamstring(arg)
    arg = (arg or ""):lower()
    if arg ~= "auto" and arg ~= "on" and arg ~= "off" then
        ns.Print("use /fury hamstring auto, on or off")
        return
    end
    ns.db.hamstring = arg
    ns.Print("Hamstring filler: " .. arg .. (arg == "auto"
        and (ns.Rotation:HamstringOn() and " (on now: Shaman in the group)" or " (off now: no Shaman in the group)") or ""))
end

function commands.sunder(arg)
    local stacks = tonumber(arg)
    if stacks then
        ns.db.sunderStacks = math.max(1, math.min(5, math.floor(stacks)))
        ns.db.sunder = true
        ns.Print("Sunder Armor: " .. OnOff(true) .. ", " .. (ns.db.sunderStacks == 5
            and "keep 5 stacks up" or (ns.db.sunderStacks .. " at the pull")))
    else
        Toggle("sunder", "Sunder Armor", arg)
    end
end

local function RageSetting(key, command, label, arg)
    local value = tonumber(arg)
    if not value or value < 15 or value > 100 then
        ns.Print(command .. " must be a number from 15 to 100, like /fury " .. command .. " " .. defaults[key])
        return
    end
    ns.db[key] = math.floor(value)
    ns.Print(label .. " lights up at " .. ns.db[key] .. " Rage")
end
function commands.rage(arg) RageSetting("dumpRage", "rage", "Heroic Strike", arg) end
function commands.cleave(arg) RageSetting("cleaveRage", "cleave", "Cleave", arg) end

function commands.show(arg)
    arg = (arg or ""):lower()
    if arg ~= "raid" and arg ~= "combat" and arg ~= "always" then
        ns.Print("use /fury show raid, combat or always")
        return
    end
    ns.db.show = arg
    ns.Print("icons show: " .. arg .. "." .. HiddenNote())
end

function commands.mode(arg)
    arg = (arg or ""):lower()
    if arg ~= "fury" and arg ~= "blizzard" then
        ns.Print("use /fury mode fury or /fury mode blizzard")
        return
    end
    ns.db.mode = arg
    if arg == "blizzard" then
        local available, reason = ns.Rotation:AssistantAvailable()
        if not available then
            ns.Print("Blizzard's Rotation Assistant isn't available (" .. tostring(reason)
                .. "). Turn it on under Options > Combat, or Fury Focus uses its own priority meanwhile.")
        end
    end
    ns.Print("mode: " .. arg)
end

-- What the game lets the addon see right now. Run it in and out of combat.
function commands.status()
    ns.Print("status (" .. (UnitAffectingCombat("player") and "in combat" or "out of combat") .. "):")
    local rage = ns.Spells:Rage()
    print("  Rage readable: " .. (rage and ("yes (" .. rage .. ")") or "no (normal in combat)"))
    local lit, why = ns.Rage:Works()
    print("  Heroic Strike lit by Rage: " .. (lit and "yes"
        or ("no (" .. tostring(why) .. "), so it shows while Bloodthirst and Whirlwind are both on cooldown")))
    local health, whyNot = ns.Rage:HealthWorks()
    print("  Death Wish and Recklessness lit by boss health: " .. (health and "yes"
        or ("no (" .. tostring(whyNot) .. "), so they wait for Execute range")))
    print("  Spearing Strike learned: " .. (ns.Spells:Known("Spearing Strike") and "yes" or "no, so no trips for it"))
    print("  Icons: " .. ns.db.show .. (ns.Display.frame and ns.Display:InRaid() and " (in a raid now)" or " (not in a raid now)")
        .. ", target is " .. (ns.Rotation:OnBoss() and "a boss" or "not a boss"))
    print("  Stance: " .. tostring(ns.Spells:Stance()))
    print("  Overpower highlighted: " .. tostring(ns.Spells:Glowing("Overpower")))
    print("  Hamstring filler: " .. ns.db.hamstring .. (ns.Rotation:HamstringOn() and " (on now)" or " (off now)"))
    print("  Execute phase now: " .. tostring(ns.Rotation:ExecutePhase()))
    print("  Your Sunder count on this target: " .. ns.Rotation:SunderCount())
    local available, reason = ns.Rotation:AssistantAvailable()
    print("  Blizzard Rotation Assistant: " .. (available and "available" or ("no (" .. tostring(reason) .. ")")))
    local keys = {}
    for _, name in ipairs({ "Bloodthirst", "Whirlwind", "Execute", "Heroic Strike", "Cleave", "Reckless Swings",
                            "Battle Stance", "Berserker Stance", "Spearing Strike", "Overpower", "Rend", "Hamstring",
                            "Berserker Rage", "Sunder Armor", "Battle Shout", "Death Wish", "Recklessness",
                            "Bloodrage" }) do
        if ns.Spells:Known(name) then
            local key = ns.Spells:Key(name)
            keys[#keys + 1] = name .. " = " .. (key ~= "" and key or "not bound")
        end
    end
    print("  Keybinds: " .. (#keys > 0 and table.concat(keys, ", ") or "none of the Fury spells known yet"))
end

function commands.reset()
    local position = ns.db.position
    wipe(ns.db)
    ns.db.version = DB_VERSION
    ApplyDefaults(ns.db, defaults)
    ns.Rage:Retry()
    if ns.Display.frame then
        ns.Display:RestorePosition()
        ns.Display:ApplyLock()
    end
    ns.Print("settings reset" .. (position and " and the icons moved back to the middle." or "."))
end

SLASH_FURYFOCUS1 = "/fury"
SLASH_FURYFOCUS2 = "/furyfocus"
SlashCmdList["FURYFOCUS"] = function(msg)
    local cmd, rest = strtrim(msg or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    local fn = commands[cmd] or commands.help
    fn(rest)
end

-- Clicking the addon in the minimap addon menu toggles moving the icons.
function FuryFocusCompartment_OnClick()
    if ns.db.locked then commands.unlock() else commands.lock() end
end
