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

-- (2026-11-29, the user's picks from art/bars/mock_predict.py: 1C animated,
-- 2A, 3C, 4A in white gold) Each pattern is a tile (art/bars/gen_predict.py)
-- repeated by texture coordinates over the whole bar, inside a clip frame
-- over its layer's fill: the pattern stays still as the fill moves, and no
-- secret is read. The heals' motes rise and twinkle (one driver, Drift).
-- (2026-11-30, the user's pick B from art/bars/mock_heal_anim.py: rising
-- sparkles) Each heal layer has two mote sheets, the second turned over and
-- half a tile on: they rise at two speeds and twinkle in turn, and the
-- overheal flare pulses with them (by its lamp's alpha: the flare's own is
-- the client's secret flag).
local MINE = { 0.38, 0.80, 0.46, 0.70 }
local OTHERS = { 0.22, 0.58, 0.34, 0.70 }
local SHIELD = { 0.78, 0.88, 1.00 }
local SHIELD_INNER, SHIELD_OUTER = 0.24, 0.11    -- its tint's alpha: brightest at its leading end
local HEAL_ABSORB = { 0.40, 0.04, 0.06, 0.78 }
local GLOW_W = 16                   -- the overheal flare's width, inside the full end
local ART = {
    motes = { ns.media .. "predict-motes", 32 },        -- file, the tile's UI size
    shield = { ns.media .. "predict-shield", 16 },
    healAbsorb = { ns.media .. "predict-healabsorb", 16 },
}
local FLARE = ns.media .. "predict-overheal"
local MOTES_C, MOTES_A = 0.55, 0.75     -- the motes: the layer's colour lightened, and their alpha
local STRIPES_C, STRIPES_A = { 0.80, 0.90, 1.00 }, 0.38
local EDGE_C = { 0.90, 0.97, 1.00, 0.95 }  -- the shield's bright leading edge
local HATCH_C = { 1.00, 0.92, 0.70, 0.55 } -- the heal absorb's crosshatch, white gold
local RISE = { 10, 5 }                  -- the two sheets' rise, UI px a second
local TWINKLE = 1.6                     -- seconds: one sheet bright, the other, and back
local TWINKLE_LOW = 0.35                -- a sheet's alpha at its faintest (of MOTES_A)
local FLARE_LOW = 0.7                   -- the flare's lamp at its faintest
local DRIFT_LOOP = 32                   -- seconds: RISE times it is whole tiles of 32,
                                        -- and it is whole twinkles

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

-- A pattern over a layer's fill: a clip frame on the fill, the tile across
-- the whole bar inside it. Returns the clip and the texture.
local function Pattern(holder, layer, health, art, c, a, blend)
    local clip = CreateFrame("Frame", nil, holder)
    clip:SetClipsChildren(true)
    clip:SetFrameLevel(layer:GetFrameLevel() + 1)
    clip:SetAllPoints(layer:GetStatusBarTexture())
    local sheet = CreateFrame("Frame", nil, clip)
    sheet:SetAllPoints(health)
    local tex = sheet:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(art[1], "REPEAT", "REPEAT")
    tex:SetAllPoints(health)
    tex:SetVertexColor(c[1], c[2], c[3], a)
    if blend then tex:SetBlendMode(blend) end
    tex.tile, clip.sheet = art[2], sheet
    return clip, tex
end

-- a pattern's texture coordinates for a bar w x h, shifted by (du, dv) tiles;
-- turned: upside down and mirrored (its coordinates run backward)
local function Tile(tex, w, h, du, dv, turned)
    if not (w and w > 0 and h and h > 0) then return end
    du, dv = du or 0, dv or 0
    if turned then
        tex:SetTexCoord(du + w / tex.tile, du, dv + h / tex.tile, dv)
    else
        tex:SetTexCoord(du, du + w / tex.tile, dv, dv + h / tex.tile)
    end
end

-- The motes over the heals, rising: their coordinates shifted by the time,
-- the two sheets' alphas crossing (one driver for every bar, ticking while
-- one shows heals). A turned sheet rises as its coordinates fall.
local drifting, clock = {}, 0
local function Drift(p)
    local w, h = p.width, p.height
    local s = clock
    local tw = 0.5 - 0.5 * math.cos(2 * math.pi * s / TWINKLE)
    local lo = TWINKLE_LOW
    for _, pair in ipairs({ { p.mineMotes, p.mineMotes2 }, { p.othersMotes, p.othersMotes2 } }) do
        local a, b = pair[1], pair[2]
        Tile(a, w, h, 0, s * RISE[1] / a.tile)
        Tile(b, w, h, 0.5, 0.5 - s * RISE[2] / b.tile, true)
        a:SetAlpha(lo + (1 - lo) * tw)
        b:SetAlpha(lo + (1 - lo) * (1 - tw))
    end
    p.lamp:SetAlpha(FLARE_LOW + (1 - FLARE_LOW) * tw)
end
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self, elapsed)
    -- (a whole number of tiles each way in DRIFT_LOOP: no jump as it wraps)
    clock = (clock + elapsed) % DRIFT_LOOP
    for p in pairs(drifting) do
        if p.holder:IsVisible() then Drift(p) end
    end
    if not next(drifting) then self:Hide() end
end)
ns.predictDriver = driver   -- (the harness's way in)
local function Drifting(p, on)
    drifting[p] = on or nil
    if on then driver:Show() end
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
    -- the flare's rim is drawn at its right: turned for a bar full at its left
    if rev then p.glow:SetTexCoord(1, 0, 0, 1) else p.glow:SetTexCoord(0, 1, 0, 1) end
    -- the shield's tint brightest at its leading end (the shield's start:
    -- it grows back from the full end), and its bright edge there
    if p.shieldFill.SetGradient and CreateColor then
        local inner = CreateColor(SHIELD[1], SHIELD[2], SHIELD[3], SHIELD_INNER)
        local outer = CreateColor(SHIELD[1], SHIELD[2], SHIELD[3], SHIELD_OUTER)
        if rev then p.shieldFill:SetGradient("HORIZONTAL", outer, inner)
        else p.shieldFill:SetGradient("HORIZONTAL", inner, outer) end
    end
    p.edge:ClearAllPoints()
    p.edge:SetPoint("TOP" .. start, p.stripesClip, "TOP" .. start)
    p.edge:SetPoint("BOTTOM" .. start, p.stripesClip, "BOTTOM" .. start)
    -- the patterns across the bar, again for its size
    local h = health:GetHeight()
    p.height = h
    for _, tex in ipairs({ p.stripes, p.hatch }) do Tile(tex, w, h) end
    Drift(p)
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
    -- (over a dispel's pattern, at the health's level + 1: console/auras.lua)
    holder:SetFrameLevel(health:GetFrameLevel() + 2)
    holder:SetClipsChildren(true)
    p.holder = holder
    -- a shield: a pale tint (its gradient: Lay), stripes, a bright edge
    p.shield = Layer(holder, ns.bar, { 1, 1, 1, 1 })
    p.shield:SetAllPoints(health)
    p.shieldFill = p.shield:GetStatusBarTexture()
    p.stripesClip, p.stripes = Pattern(holder, p.shield, health, ART.shield, STRIPES_C, STRIPES_A, "ADD")
    p.edge = p.stripesClip.sheet:CreateTexture(nil, "OVERLAY")
    p.edge:SetColorTexture(EDGE_C[1], EDGE_C[2], EDGE_C[3], EDGE_C[4])
    p.edge:SetWidth(1)
    -- the heals: a tint and drifting motes each
    p.mine = Layer(holder, ns.bar, MINE)
    p.others = Layer(holder, ns.bar, OTHERS)
    local function Light(c)
        return { math.min(1, c[1] + MOTES_C), math.min(1, c[2] + MOTES_C), math.min(1, c[3] + MOTES_C) }
    end
    p.mineClip, p.mineMotes = Pattern(holder, p.mine, health, ART.motes, Light(MINE), MOTES_A, "ADD")
    p.othersClip, p.othersMotes = Pattern(holder, p.others, health, ART.motes, Light(OTHERS), MOTES_A, "ADD")
    -- each one's second sheet, in the same clip (turned and moved: Drift)
    local function Second(clip, c)
        local t = clip.sheet:CreateTexture(nil, "ARTWORK")
        t:SetTexture(ART.motes[1], "REPEAT", "REPEAT")
        t:SetAllPoints(health)
        t:SetVertexColor(c[1], c[2], c[3], MOTES_A)
        t:SetBlendMode("ADD")
        t.tile = ART.motes[2]
        return t
    end
    p.mineMotes2 = Second(p.mineClip, Light(MINE))
    p.othersMotes2 = Second(p.othersClip, Light(OTHERS))
    -- a heal absorb: crimson under a white-gold crosshatch
    p.healAbsorb = Layer(holder, ns.bar, HEAL_ABSORB)
    p.hatchClip, p.hatch = Pattern(holder, p.healAbsorb, health, ART.healAbsorb, HATCH_C, HATCH_C[4])
    -- the glow, clipped to the heals' reach (Lay): no heal, no glow
    p.reach = CreateFrame("Frame", nil, holder)
    p.reach:SetClipsChildren(true)
    p.reach:SetFrameLevel(p.othersClip:GetFrameLevel() + 1)
    local lamp = CreateFrame("Frame", nil, p.reach)
    lamp:SetAllPoints(health)
    p.lamp = lamp
    p.glow = lamp:CreateTexture(nil, "OVERLAY")
    p.glow:SetTexture(FLARE)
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
    if not (heals or absorbs) then Drifting(p, false) return end
    Lay(p, health)
    UnitGetDetailedHealPrediction(unit, "player", p.calc)
    local max = UnitHealthMax(unit)
    if not ns.IsSecret(max) and max <= 0 then max = 1 end
    p.mine:SetShown(heals)
    p.others:SetShown(heals)
    p.mineClip:SetShown(heals)
    p.othersClip:SetShown(heals)
    p.reach:SetShown(heals)
    Drifting(p, heals)
    if heals then
        local _, mine, others, clamped = p.calc:GetIncomingHeals()
        p.mine:SetMinMaxValues(0, max)
        p.mine:SetValue(mine)
        p.others:SetMinMaxValues(0, max)
        p.others:SetValue(others)
        Lit(p.glow, clamped)
    end
    p.shield:SetShown(absorbs)
    p.stripesClip:SetShown(absorbs)
    p.healAbsorb:SetShown(absorbs)
    p.hatchClip:SetShown(absorbs)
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
