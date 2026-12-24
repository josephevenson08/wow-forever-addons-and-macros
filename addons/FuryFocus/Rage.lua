-- Fury Focus: showing your Rage without reading it.
--
-- In combat the game won't tell an addon how much Rage you have. It does let
-- an addon hand Blizzard a "curve" (at this much Rage, use this value) and
-- put the hidden answer straight onto the screen. So we ask for "invisible
-- below 40 Rage, visible from 40 up" and pass the result to an icon's
-- opacity. The addon never learns the number, and nothing here may branch on
-- it: these values are only ever handed to SetAlpha, SetValue and SetText.
--
--   UnitPowerPercent(unit, power, unmodified, curve), C_CurveUtil.CreateCurve
--   (Blizzard_APIDocumentationGenerated, forever branch)

local _, ns = ...

local Rage = {}
ns.Rage = Rage

local POWER = (Enum and Enum.PowerType and Enum.PowerType.Rage) or 1
local RAMP = 0.005   -- half a Rage point: a sharp step from hidden to visible

local curves = {}
local failed          -- error text once the game refuses the curve

-- Your maximum Rage (100, unless the game says otherwise).
function Rage:Max()
    local max = UnitPowerMax and UnitPowerMax("player", POWER)
    if ns.Secret(max) or type(max) ~= "number" or max <= 0 then return 100 end
    return max
end

local function CurveFor(threshold)
    local at = math.min(1, threshold / Rage:Max())
    local curve = curves[at]
    if not curve then
        curve = C_CurveUtil.CreateCurve()
        curve:SetType(Enum.LuaCurveType.Linear)
        curve:AddPoint(0, 0)
        curve:AddPoint(at - RAMP, 0)
        curve:AddPoint(at, 1)
        if at < 1 then curve:AddPoint(1, 1) end
        curves[at] = curve
    end
    return curve
end

-- Returns works, opacity. The opacity is 1 when you have at least
-- `threshold` Rage and 0 when you don't, and in combat it's a hidden value:
-- branch on `works` (a plain true/false), never on the opacity, not even to
-- compare it with nil. When it doesn't work, callers use the cooldown rule.
function Rage:Alpha(threshold)
    if failed then return false end
    if not (UnitPowerPercent and C_CurveUtil and C_CurveUtil.CreateCurve and Enum.LuaCurveType) then
        failed = "not in this client"
        return false
    end
    local ok, alpha = pcall(function()
        return UnitPowerPercent("player", POWER, false, CurveFor(threshold))
    end)
    if not ok then
        failed = tostring(alpha)
        return false
    end
    if ns.Secret(alpha) or type(alpha) == "number" then return true, alpha end
    failed = "no value"
    return false
end

-- Can we light Heroic Strike by Rage? And if not, why?
function Rage:Works()
    local works = self:Alpha(ns.db.dumpRage)
    return works, failed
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

-- For tests and /fury reset: try the game's curve again.
function Rage:Retry()
    failed = nil
    wipe(curves)
end
