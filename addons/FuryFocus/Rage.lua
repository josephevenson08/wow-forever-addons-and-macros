-- Fury Focus: showing your Rage and the boss's health without reading them.
--
-- In combat the game won't tell an addon how much Rage you have or how much
-- health the boss has left. It does let an addon hand Blizzard a "curve" (at
-- this much Rage, use this value) and put the hidden answer straight onto
-- the screen. So we ask for "invisible below 40 Rage, visible from 40 up"
-- and pass the result to an icon's opacity. The addon never learns the
-- number, and nothing here may branch on it: these values are only ever
-- handed to SetAlpha, SetValue and SetText.
--
--   UnitPowerPercent(unit, power, unmodified, curve)
--   UnitHealthPercent(unit, predicted, curve)
--   C_CurveUtil.CreateCurve
--   (Blizzard_APIDocumentationGenerated, forever branch)

local _, ns = ...

local Rage = {}
ns.Rage = Rage

local POWER = (Enum and Enum.PowerType and Enum.PowerType.Rage) or 1
local RAMP = 0.005   -- half a point: a sharp step from hidden to visible

local curves = {}
local failed = {}    -- "rage" / "health" -> error text once the game refuses it

-- Your maximum Rage (100, unless the game says otherwise).
function Rage:Max()
    local max = UnitPowerMax and UnitPowerMax("player", POWER)
    if ns.Secret(max) or type(max) ~= "number" or max <= 0 then return 100 end
    return max
end

-- A curve that is 1 (visible) up to `low` and from `high` up, and 0 in
-- between. Both are shares of the maximum, 0 to 1; leave one out with nil.
local function Curve(low, high)
    local key = (low or "") .. "-" .. (high or "")
    local curve = curves[key]
    if not curve then
        curve = C_CurveUtil.CreateCurve()
        curve:SetType(Enum.LuaCurveType.Linear)
        curve:AddPoint(0, low and 1 or 0)
        if low and low < 1 then
            curve:AddPoint(low, 1)
            curve:AddPoint(low + RAMP, 0)
        end
        if high then
            curve:AddPoint(high - RAMP, 0)
            curve:AddPoint(high, 1)
        end
        if (high or low + RAMP) < 1 then curve:AddPoint(1, high and 1 or 0) end
        curves[key] = curve
    end
    return curve
end

-- Runs one of Blizzard's percentage functions through a curve. Returns
-- works, opacity. In combat the opacity is a hidden value: branch on `works`
-- (a plain true/false), never on the opacity, not even to compare it with
-- nil. When it doesn't work, callers have a rule that needs no hidden value.
local function Ask(kind, get)
    if failed[kind] then return false end
    if not (C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then
        failed[kind] = "not in this client"
        return false
    end
    local ok, alpha = pcall(get)
    if not ok then
        failed[kind] = tostring(alpha)
        return false
    end
    if ns.Secret(alpha) or type(alpha) == "number" then return true, alpha end
    failed[kind] = "no value"
    return false
end

-- Visible when you have at least `threshold` Rage.
function Rage:AtLeast(threshold)
    return Ask("rage", function()
        return UnitPowerPercent("player", POWER, false, Curve(nil, math.min(1, threshold / Rage:Max())))
    end)
end

-- Visible when you have `threshold` Rage or less.
function Rage:AtMost(threshold)
    return Ask("rage", function()
        return UnitPowerPercent("player", POWER, false, Curve(threshold / Rage:Max()))
    end)
end

-- Visible when your target has `low` percent of its health left or less, or
-- (optional) `high` percent or more.
function Rage:Target(low, high)
    return Ask("health", function()
        return UnitHealthPercent("target", true, Curve(low / 100, high and high / 100))
    end)
end

-- Can we light icons by Rage? And if not, why?
function Rage:Works()
    local works = self:AtLeast(ns.db.dumpRage)
    return works, failed.rage
end

-- Can we light the burst icon by the boss's health? And if not, why?
function Rage:HealthWorks()
    local works = self:Target(50)
    return works, failed.health
end

-- Returns works, fill: the bar's fill from 0 to 1, possibly hidden.
function Rage:Fill()
    if not UnitPowerPercent then return false end
    local ok, fill = pcall(UnitPowerPercent, "player", POWER)
    if ok and (ns.Secret(fill) or type(fill) == "number") then return true, fill end
    return false
end

-- The Rage number for the bar's label, possibly hidden.
function Rage:Amount()
    return UnitPower("player", POWER)
end

-- At each fight start and on /fury reset: try the game's curves again.
function Rage:Retry()
    wipe(failed)
    wipe(curves)
end
