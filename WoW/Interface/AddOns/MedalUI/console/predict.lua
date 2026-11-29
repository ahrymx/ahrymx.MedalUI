-- Heal prediction on every health bar (2026-11-29, the user's): the heals on
-- their way (yours, then everyone else's) filling the missing health, a
-- glow at the bar's full end while a heal on its way reaches it (it heals to
-- full), a damage shield
-- as a striped tint laid back from the full end, and a heal absorb as a dark
-- tint laid back from the health's end over the health it would eat.
--
-- The numbers are secret in combat, and Lua may not add or compare a
-- secret. So the client's calculator (CreateUnitHealPredictionCalculator,
-- UnitGetDetailedHealPrediction) clamps them, and widgets do the rest:
-- each layer is a status bar as wide as the health, its range the health's,
-- anchored to the health's fill (or to the bar before it). The glow is
-- clipped to what the heals fill, so it shows only while a heal reaches the
-- full end (2026-11-29, the user's: on the heal cast, never at rest), and
-- its alpha comes from the calculator's "clamped" flag too. Nothing
-- draws past the bar: the consoles' art covers anything outside its window.
--
-- ns.AttachPrediction(b) builds the layers on b.health; ns.UpdatePrediction(b)
-- feeds them, from the health updates (units.lua, overhead.lua) and the
-- prediction events (ns.PREDICTION_EVENTS). Options: healPrediction (heals
-- and the glow), absorbPrediction (shields and heal absorbs).
local _, ns = ...

local MINE = { 0.38, 0.80, 0.46, 0.85 }
local OTHERS = { 0.22, 0.58, 0.34, 0.85 }
local SHIELD = { 0.78, 0.88, 1.00, 0.30 }
local HEAL_ABSORB = { 0.40, 0.04, 0.06, 0.80 }
local GLOW = { 0.55, 1.00, 0.60 }
local GLOW_W = 10                   -- the overheal glow's width, inside the full end
local STRIPES = ns.media .. "predict-shield"

ns.PREDICTION_EVENTS = { "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED",
    "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "UNIT_MAX_HEALTH_MODIFIERS_CHANGED" }

local function Mode(enum, key, value)
    local t = Enum and Enum[enum]
    return t and t[key] or value
end

-- The calculator: incoming heals up to the missing health and no further
-- (overflow 1: none), so "clamped" means a heal past full; shields up to the
-- most health; heal absorbs up to the health there is, less the heals.
local function Calculator()
    local calc = CreateUnitHealPredictionCalculator()
    if calc.SetIncomingHealClampMode then
        calc:SetIncomingHealClampMode(Mode("UnitIncomingHealClampMode", "MissingHealth", 0))
    end
    if calc.SetIncomingHealOverflowPercent then calc:SetIncomingHealOverflowPercent(1) end
    if calc.SetDamageAbsorbClampMode then
        calc:SetDamageAbsorbClampMode(Mode("UnitDamageAbsorbClampMode", "MaximumHealth", 2))
    end
    if calc.SetHealAbsorbClampMode then
        calc:SetHealAbsorbClampMode(Mode("UnitHealAbsorbClampMode", "CurrentHealth", 0))
    end
    if calc.SetHealAbsorbMode then
        calc:SetHealAbsorbMode(Mode("UnitHealAbsorbMode", "ReducedByIncomingHeals", 0))
    end
    return calc
end

local function Layer(parent, texture, c)
    local s = CreateFrame("StatusBar", nil, parent)
    s:SetStatusBarTexture(texture)
    s:SetStatusBarColor(c[1], c[2], c[3])
    s:SetAlpha(c[4])
    s:SetMinMaxValues(0, 1)
    s:SetValue(0)
    return s
end

-- Where each layer starts, by the way the health fills: a layer begins
-- where the one under it ends. Laid again only when the fill's direction
-- or the bar's width changes.
local function Lay(p, health)
    local rev = health:GetReverseFill() and true or false
    local w = health:GetWidth()
    if p.rev == rev and p.width == w then return end
    -- a bar not sized yet is laid again once it is
    p.rev, p.width = rev, (w and w > 0) and w or nil
    local start, finish = "LEFT", "RIGHT"
    if rev then start, finish = "RIGHT", "LEFT" end
    -- a layer as wide as the bar, its own edge on another's: `own` of the
    -- layer on `edge` of `under`, filling from `own`
    local function From(layer, own, under, edge)
        layer:ClearAllPoints()
        layer:SetPoint("TOP" .. own, under, "TOP" .. edge)
        layer:SetPoint("BOTTOM" .. own, under, "BOTTOM" .. edge)
        if w and w > 0 then layer:SetWidth(w) end
        layer:SetReverseFill(own == "RIGHT")
    end
    local fill = health:GetStatusBarTexture()
    -- the heals: from the health's end on, then from yours on
    From(p.mine, start, fill, finish)
    From(p.others, start, p.mine:GetStatusBarTexture(), finish)
    -- a heal absorb: back from the health's end, over the health
    From(p.healAbsorb, finish, fill, finish)
    -- a shield: back from the bar's full end
    p.shield:SetReverseFill(not rev)
    -- the heals' reach: from where yours starts to where the others' ends
    p.reach:ClearAllPoints()
    p.reach:SetPoint("TOP" .. start, p.mine:GetStatusBarTexture(), "TOP" .. start)
    p.reach:SetPoint("BOTTOM" .. finish, p.others:GetStatusBarTexture(), "BOTTOM" .. finish)
    p.glow:ClearAllPoints()
    p.glow:SetPoint("TOP" .. finish, health, "TOP" .. finish)
    p.glow:SetPoint("BOTTOM" .. finish, health, "BOTTOM" .. finish)
    if p.glow.SetGradient and CreateColor then
        local clear, lit = CreateColor(GLOW[1], GLOW[2], GLOW[3], 0), CreateColor(GLOW[1], GLOW[2], GLOW[3], 0.9)
        if rev then p.glow:SetGradient("HORIZONTAL", lit, clear) else p.glow:SetGradient("HORIZONTAL", clear, lit) end
    end
end

function ns.AttachPrediction(b)
    local health = b and b.health
    if not health or health.predict or not (CreateUnitHealPredictionCalculator and UnitGetDetailedHealPrediction) then
        return
    end
    local p = { calc = Calculator() }
    -- one frame over the bar, clipping all of it to the bar
    local holder = CreateFrame("Frame", nil, health)
    holder:SetAllPoints(health)
    holder:SetFrameLevel(health:GetFrameLevel() + 1)
    holder:SetClipsChildren(true)
    p.holder = holder
    p.shield = Layer(holder, ns.bar, SHIELD)
    p.shield:SetAllPoints(health)
    p.stripes = p.shield:CreateTexture(nil, "OVERLAY")
    p.stripes:SetTexture(STRIPES, "REPEAT", "REPEAT")
    p.stripes:SetHorizTile(true)
    p.stripes:SetVertTile(true)
    p.stripes:SetAllPoints(p.shield:GetStatusBarTexture())
    p.mine = Layer(holder, ns.bar, MINE)
    p.others = Layer(holder, ns.bar, OTHERS)
    p.healAbsorb = Layer(holder, ns.bar, HEAL_ABSORB)
    -- the glow, clipped to the heals' reach (Lay): no heal, no glow
    p.reach = CreateFrame("Frame", nil, holder)
    p.reach:SetClipsChildren(true)
    p.reach:SetFrameLevel(p.others:GetFrameLevel() + 1)
    local lamp = CreateFrame("Frame", nil, p.reach)
    lamp:SetAllPoints(health)
    p.glow = lamp:CreateTexture(nil, "OVERLAY")
    p.glow:SetColorTexture(1, 1, 1, 1)
    p.glow:SetBlendMode("ADD")
    p.glow:SetWidth(GLOW_W)
    p.glow:SetAlpha(0)
    health.predict = p
    -- a bar sized again (a layout, the editor): its layers as wide at once
    health:HookScript("OnSizeChanged", function()
        p.width = nil
        if p.holder:IsShown() then Lay(p, health) end
    end)
end

local function Lit(glow, clamped)
    if glow.SetAlphaFromBoolean then
        glow:SetAlphaFromBoolean(clamped, 1, 0)
    elseif not ns.IsSecret(clamped) then
        glow:SetAlpha(clamped and 1 or 0)
    end
end

function ns.UpdatePrediction(b)
    local health = b and b.health
    local p = health and health.predict
    if not p then return end
    local db = ns.db or {}
    local heals, absorbs = db.healPrediction ~= false, db.absorbPrediction ~= false
    local unit = b.unit
    if b.stub or not unit or not UnitExists(unit) or not UnitIsConnected(unit) or UnitIsDeadOrGhost(unit) then
        heals, absorbs = false, false
    end
    p.holder:SetShown(heals or absorbs)
    if not (heals or absorbs) then return end
    Lay(p, health)
    UnitGetDetailedHealPrediction(unit, "player", p.calc)
    local max = UnitHealthMax(unit)
    if not ns.IsSecret(max) and max <= 0 then max = 1 end
    p.mine:SetShown(heals)
    p.others:SetShown(heals)
    p.reach:SetShown(heals)
    if heals then
        local _, mine, others, clamped = p.calc:GetIncomingHeals()
        p.mine:SetMinMaxValues(0, max)
        p.mine:SetValue(mine)
        p.others:SetMinMaxValues(0, max)
        p.others:SetValue(others)
        Lit(p.glow, clamped)
    end
    p.shield:SetShown(absorbs)
    p.healAbsorb:SetShown(absorbs)
    if absorbs then
        p.shield:SetMinMaxValues(0, max)
        p.shield:SetValue((p.calc:GetDamageAbsorbs()))
        p.healAbsorb:SetMinMaxValues(0, max)
        p.healAbsorb:SetValue((p.calc:GetHealAbsorbs()))
    end
end

-- every frame that has the layers, again (an option ticked or unticked)
local attached = {}
local attach = ns.AttachPrediction
function ns.AttachPrediction(b)
    attach(b)
    if b and b.health and b.health.predict then attached[b] = true end
end
local function All()
    for b in pairs(attached) do ns.UpdatePrediction(b) end
end
ns.OnSetting("healPrediction", All)
ns.OnSetting("absorbPrediction", All)
