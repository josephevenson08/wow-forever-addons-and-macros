-- Fury Focus: the icons on screen. They only show in raids unless you change
-- that with /fury show.
--
--   [ main ] [queue] [burst]
--   [== rage |  ==]         main  = next ability to press (large). A swap to
--   [BS][SS][BR][ZR][DW][RK]        Battle Stance covers it at low Rage
--                           queue = Heroic Strike / Cleave when Rage allows
--                           burst = Death Wish, Recklessness: press it now
--                           rage  = your Rage, with a mark at that amount
--                           BS    = Battle Shout timer
--                           rest  = Spearing Strike, Bloodrage, Berserker
--                                   Rage, Death Wish, Recklessness: grey with
--                                   a countdown, in color when ready, gold
--                                   edge = press it
--
-- Each icon shows the key it's bound to in its top-right corner. Unlock
-- with /fury unlock to drag it anywhere; lock again with /fury lock.

local _, ns = ...

local Display = {}
ns.Display = Display

local MAIN, SMALL, CD = 52, 38, 30
local COOLDOWNS = 6   -- icons in the bottom row after Battle Shout
local GAP = 4
local BAR = 10
local RED = { 0.9, 0.15, 0.1 }
local GOLD = { 1, 0.82, 0.2 }
local BLUE = { 0.3, 0.65, 1 }
local STANCES = { ["Battle Stance"] = true, ["Berserker Stance"] = true }

local function Solid(parent, layer, r, g, b, a)
    local tex = parent:CreateTexture(nil, layer)
    tex:SetColorTexture(r, g, b, a or 1)
    return tex
end

-- An icon: spell texture, thin black edge, a colored border for highlights,
-- and the keybind text.
local function Icon(parent, size)
    local icon = CreateFrame("Frame", nil, parent)
    icon:SetSize(size, size)

    icon.glow = Solid(icon, "BACKGROUND", 1, 1, 1)
    icon.glow:SetPoint("TOPLEFT", -3, 3)
    icon.glow:SetPoint("BOTTOMRIGHT", 3, -3)
    icon.glow:Hide()

    local edge = Solid(icon, "BORDER", 0, 0, 0)
    edge:SetPoint("TOPLEFT", -1, 1)
    edge:SetPoint("BOTTOMRIGHT", 1, -1)

    icon.tex = icon:CreateTexture(nil, "ARTWORK")
    icon.tex:SetAllPoints()
    icon.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)

    icon.key = icon:CreateFontString(nil, "OVERLAY")
    icon.key:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(size * 0.3)), "OUTLINE")
    icon.key:SetPoint("TOPRIGHT", -2, -2)
    icon.key:SetTextColor(1, 1, 1)

    icon:Hide()
    return icon
end

-- The colored edge around an icon, or none.
local function Edge(icon, color)
    icon.glow:SetAlpha(1)
    if color then
        icon.glow:SetColorTexture(color[1], color[2], color[3], 1)
        icon.glow:Show()
    else
        icon.glow:Hide()
    end
end

local function ShowIcon(icon, name, glow)
    if not name then
        icon:Hide()
        return
    end
    icon.tex:SetTexture(ns.Spells:Texture(name))
    icon.key:SetText(ns.Spells:Key(name))
    Edge(icon, glow)
    icon:Show()
end

-- An icon that Rage.lua fades in and out: the game decides whether you see
-- it (`works, alpha`). When it can't, `fallback` decides.
local function ShowFaded(icon, name, glow, fallback, works, alpha)
    if not name or not (works or fallback) then
        icon:Hide()
        return
    end
    ShowIcon(icon, name, glow)
    if works then icon:SetAlpha(alpha) else icon:SetAlpha(1) end
end

-- The Rage bar: fill, number, a white mark at the Heroic Strike (or Cleave)
-- threshold, and a gold edge that lights up at the same moment the icon does.
local function RageBar(parent, width)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(width, BAR)
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetStatusBarColor(0.85, 0.15, 0.1)
    bar:SetMinMaxValues(0, 1)

    bar.hot = Solid(bar, "BACKGROUND", GOLD[1], GOLD[2], GOLD[3])
    bar.hot:SetPoint("TOPLEFT", -2, 2)
    bar.hot:SetPoint("BOTTOMRIGHT", 2, -2)
    bar.hot:SetAlpha(0)
    local back = Solid(bar, "BORDER", 0.08, 0.02, 0.02)
    back:SetAllPoints()

    bar.mark = Solid(bar, "OVERLAY", 1, 1, 1)
    bar.mark:SetSize(2, BAR)
    bar.text = bar:CreateFontString(nil, "OVERLAY")
    bar.text:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    bar.text:SetPoint("CENTER")
    bar.text:SetTextColor(1, 1, 1)
    bar.width = width
    return bar
end

-- 1500 -> "25m", 125 -> "2:05", 42 -> "42", nil -> "?"
local function FormatTime(seconds)
    if not seconds then return "?" end
    seconds = math.ceil(seconds)
    if seconds >= 600 then return math.ceil(seconds / 60) .. "m" end
    if seconds >= 60 then return format("%d:%02d", math.floor(seconds / 60), seconds % 60) end
    return tostring(seconds)
end

function Display:Create()
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetSize(math.max(MAIN + GAP + SMALL, (COOLDOWNS + 1) * (CD + GAP)), MAIN + GAP + BAR + 6 + CD)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        local point, _, relPoint, x, y = frame:GetPoint(1)
        ns.db.position = { point, relPoint, x, y }
    end)

    -- only visible while unlocked, so you can see what you're dragging
    f.handle = Solid(f, "BACKGROUND", 0.1, 0.1, 0.1, 0.6)
    f.handle:SetPoint("TOPLEFT", -6, 6)
    f.handle:SetPoint("BOTTOMRIGHT", 6, -6)
    f.label = f:CreateFontString(nil, "OVERLAY")
    f.label:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    f.label:SetPoint("BOTTOM", f, "TOP", 0, 8)
    f.label:SetText("Fury Focus: drag me, then /fury lock")

    self.main = Icon(f, MAIN)
    self.main:SetPoint("TOPLEFT")
    self.swap = Icon(f, MAIN)
    self.swap:SetAllPoints(self.main)
    self.swap:SetFrameLevel(self.main:GetFrameLevel() + 2)   -- covers the main icon
    self.queue = Icon(f, SMALL)
    self.queue:SetPoint("BOTTOMLEFT", self.main, "BOTTOMRIGHT", GAP, 0)
    self.burst = Icon(f, SMALL)
    self.burst:SetPoint("LEFT", self.queue, "RIGHT", GAP + 4, 0)

    self.rage = RageBar(f, MAIN + GAP + SMALL)
    self.rage:SetPoint("TOPLEFT", self.main, "BOTTOMLEFT", 0, -GAP - 1)

    self.banner = f:CreateFontString(nil, "OVERLAY")
    self.banner:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    self.banner:SetPoint("BOTTOM", self.main, "TOP", 0, 3)
    self.banner:SetTextColor(RED[1], RED[2], RED[3])
    self.banner:SetText("EXECUTE")
    self.banner:Hide()

    -- Battle Shout timer: red when it's missing or ending
    self.shout = Icon(f, CD)
    self.shout:SetPoint("TOPLEFT", self.main, "BOTTOMLEFT", 0, -GAP - BAR - 6)
    self.cds = {}
    for i = 1, COOLDOWNS do
        local icon = Icon(f, CD)
        icon:SetPoint("LEFT", self.cds[i - 1] or self.shout, "RIGHT", GAP, 0)
        self.cds[i] = icon
    end
    for i = 0, COOLDOWNS do
        local icon = self.cds[i] or self.shout
        icon.timer = icon:CreateFontString(nil, "OVERLAY")
        icon.timer:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        icon.timer:SetPoint("BOTTOM", 0, 2)
    end

    self.frame = f
    self:RestorePosition()
    self:ApplyLock()
    return f
end

function Display:RestorePosition()
    local f = self.frame
    f:ClearAllPoints()
    local pos = ns.db.position
    if pos then
        f:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
    end
    f:SetScale(ns.db.scale or 1)
end

function Display:ApplyLock()
    local f = self.frame
    local unlocked = not ns.db.locked
    f:EnableMouse(unlocked)
    f.handle:SetShown(unlocked)
    f.label:SetShown(unlocked)
end

-- Everything in here may be a hidden value: it goes to the widgets as is,
-- never into a comparison or a sum.
function Display:UpdateRage()
    local bar = self.rage
    if not ns.db.rageBar then
        bar:Hide()
        return
    end
    bar:Show()
    local threshold = ns.Rotation:DumpThreshold()
    if bar.threshold ~= threshold then
        bar.threshold = threshold
        bar.mark:ClearAllPoints()
        bar.mark:SetPoint("LEFT", bar, "LEFT", bar.width * math.min(1, threshold / ns.Rage:Max()) - 1, 0)
    end
    local works, fill = ns.Rage:Fill()
    if works then
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(fill)
    else
        bar:SetMinMaxValues(0, ns.Rage:Max())
        bar:SetValue(ns.Rage:Amount())
    end
    if not pcall(bar.text.SetText, bar.text, ns.Rage:Amount()) then bar.text:Hide() end
    local lit, alpha = ns.Rage:AtLeast(threshold)
    if lit then bar.hot:SetAlpha(alpha) else bar.hot:SetAlpha(0) end
end

-- Show sample icons while unlocked so there's something to drag.
local SAMPLE = { main = "Bloodthirst", queue = "Heroic Strike", burst = "Death Wish",
                 cds = { "Spearing Strike", "Bloodrage", "Berserker Rage", "Death Wish", "Recklessness" } }

-- In a raid: inside a raid instance, or on a world boss with a raid group.
function Display:InRaid()
    local inside, kind = IsInInstance()
    if inside then return kind == "raid" end
    if not IsInRaid() then return false end
    local rank = UnitClassification("target")
    return not ns.Secret(rank) and rank == "worldboss"
end

-- Should the icons be on screen at all?
local function WantVisible()
    if not ns.db.locked or ns.db.show == "always" then return true end
    if ns.db.show == "raid" and not Display:InRaid() then return false end
    if UnitAffectingCombat("player") then return true end
    local exists = UnitExists("target")
    if ns.Secret(exists) then return true end
    if not exists then return false end
    local dead = UnitIsDead("target")
    local canAttack = UnitCanAttack("player", "target")
    if ns.Secret(dead) or ns.Secret(canAttack) then return true end
    return canAttack and not dead
end

-- Battle Shout: grey with "?" until we know when you last shouted.
function Display:UpdateShout()
    if not ns.Spells:Known("Battle Shout") then
        self.shout:Hide()
        return
    end
    local left, due = ns.Rotation:ShoutState()
    ShowIcon(self.shout, "Battle Shout", due and RED or nil)
    self.shout.tex:SetDesaturated(left == nil)
    self.shout.timer:SetText(FormatTime(left))
    if due then
        self.shout.timer:SetTextColor(RED[1], RED[2], RED[3])
    else
        self.shout.timer:SetTextColor(1, 1, 1)
    end
end

-- Spearing Strike, Bloodrage, Berserker Rage, Death Wish, Recklessness and
-- racials.
function Display:UpdateTracked(pick)
    local list = ns.db.cooldowns and ns.Rotation:Tracked(pick) or nil
    for i, icon in ipairs(self.cds) do
        local entry = list and list[i]
        ShowIcon(icon, entry and entry.name, entry and entry.cue and GOLD or nil)
        if entry then
            local ready = entry.left == 0
            icon.tex:SetDesaturated(not ready)
            icon.timer:SetText(ready and "" or entry.left and FormatTime(entry.left) or "")
            -- the gold edge fades in by your Rage or the boss's health
            local works, alpha
            if entry.cue == "rage" then
                works, alpha = ns.Rage:AtMost(ns.Rotation.BLOODRAGE_RAGE)
            elseif entry.cue == "swap" then
                works, alpha = ns.Rage:AtMost(ns.Rotation.SWAP_RAGE)
            elseif entry.cue == "health" then
                works, alpha = ns.Rage:Target(ns.Rotation:BurstMarks(entry.name))
                if not works then icon.glow:Hide() end
            end
            if works then icon.glow:SetAlpha(alpha) end
        end
    end
end

function Display:Update()
    local f = self.frame
    if not f then return end
    if not WantVisible() then
        f:Hide()
        return
    end
    f:Show()

    if not ns.db.locked then
        ShowIcon(self.main, SAMPLE.main)
        self.swap:Hide()
        ShowIcon(self.queue, SAMPLE.queue)
        self.queue:SetAlpha(1)
        ShowIcon(self.burst, SAMPLE.burst, GOLD)
        self.burst:SetAlpha(1)
        self:UpdateRage()
        ShowIcon(self.shout, "Battle Shout")
        self.shout.tex:SetDesaturated(false)
        self.shout.timer:SetText("2:00")
        self.shout.timer:SetTextColor(1, 1, 1)
        for i, icon in ipairs(self.cds) do
            ShowIcon(icon, SAMPLE.cds[i])
            icon.tex:SetDesaturated(false)
            icon.timer:SetText("")
        end
        self.banner:Hide()
        return
    end

    local Rage, Rotation = ns.Rage, ns.Rotation
    local pick = Rotation:Pick()
    local main = pick.main
    ShowIcon(self.main, main, main and (STANCES[main] and BLUE or pick.execute and RED) or nil)
    -- a swap throws Rage away, so it only shows while you're low on it
    if pick.swap then
        ShowFaded(self.swap, pick.swap, BLUE, true, Rage:AtMost(Rotation.SWAP_RAGE))
    else
        self.swap:Hide()
    end
    if pick.burst and pick.byHealth then
        -- Death Wish and Recklessness start a little before Execute range
        ShowFaded(self.burst, pick.burst, GOLD, false, Rage:Target(Rotation:BurstMarks(pick.burst)))
    else
        ShowIcon(self.burst, pick.burst, GOLD)
        self.burst:SetAlpha(1)
    end
    ShowIcon(self.queue, pick.queue)
    if pick.queue then
        -- invisible below the Rage threshold, fully visible from it up
        local works, alpha = Rage:AtLeast(Rotation:DumpThreshold())
        if works then self.queue:SetAlpha(alpha) else self.queue:SetAlpha(1) end
    end
    self.banner:SetShown(pick.execute)
    self:UpdateRage()
    self:UpdateShout()
    self:UpdateTracked(pick)
end
