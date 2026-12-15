-- Aura management on unit frames:
--   1. Border / taint glow for debuffs the player can dispel (green for Poison,
--      purple for Curse, blue for Magic, orange for Disease, red for Bleed;
--      each type's on and colour are options), else for the unit's aggro.
--   2. Crowd Control (CC): large centered icon with radial timer sweep and
--      countdown numbers.
--   3. Player-applied buffs: compact row on the outer corner of the health bar
--      (the side health decreases toward).
--   4. Boss debuffs: a large icon in the centre of the health, in the slot
--      crowd control uses (crowd control wins it).
--   5. Your debuffs on an enemy (the group frames' boss and arena cells, the
--      overhead's bosses): a row of small icons in the health's top right.
--
-- The console's frames answer to Unit Frames > Party; a group frame's cell is
-- given its pieces and its tab's options by ns.AttachAuras (the raid's
-- switch to the Battleground tab's inside one).
local _, ns = ...
local Tr = ns.L

local Auras = C_UnitAuras
local LossOfControl = C_LossOfControl

-- The dispel types, in the order a frame with several shows them. Each has
-- an option (dispel<Type>) and a colour (dispelColor<Type>, settings.lua).
local DISPEL_PRIORITY = { "Magic", "Curse", "Poison", "Disease", "Bleed" }
ns.DISPEL_TYPES = DISPEL_PRIORITY

-- What dispels what: the class, the spell's name, the types, its ids.
-- Retail and Forever share some ids under other names (527 is Purify on
-- retail, Dispel Magic on Forever), so an id counts only under its own
-- name; a spell whose id is not here is found by its name in the
-- spellbook, the class's only (two classes have a Purify). On a client in
-- another language the names are not these: there an id counts on its
-- own, and an id the two share counts only on its own client (retail, or
-- Forever: the one with SkillsFrame).
local DISPEL_SPELLS = {
    { "SHAMAN", "Cure Poison", { "Poison" }, 526 },
    { "SHAMAN", "Cure Disease", { "Disease" }, 2870 },
    { "SHAMAN", "Cleanse Spirit", { "Curse" }, 51886 },
    { "SHAMAN", "Purify Spirit", { "Magic", "Curse" }, 77130 },
    { "DRUID", "Remove Curse", { "Curse" }, 2782, forever = true },
    { "DRUID", "Cure Poison", { "Poison" }, 8946 },
    { "DRUID", "Abolish Poison", { "Poison" }, 2893 },
    { "DRUID", "Remove Corruption", { "Curse", "Poison" }, 2782, retail = true },
    { "DRUID", "Nature's Cure", { "Magic", "Curse", "Poison" }, 88423 },
    { "PRIEST", "Dispel Magic", { "Magic" }, 527, 988, forever = true },
    { "PRIEST", "Cure Disease", { "Disease" }, 528 },
    { "PRIEST", "Abolish Disease", { "Disease" }, 552 },
    { "PRIEST", "Purify", { "Magic", "Disease" }, 527, retail = true },
    { "PRIEST", "Purify Disease", { "Disease" }, 213634 },
    { "PALADIN", "Purify", { "Poison", "Disease" }, 1152 },
    { "PALADIN", "Cleanse", { "Magic", "Poison", "Disease" }, 4987 },
    { "PALADIN", "Cleanse Toxins", { "Poison", "Disease" }, 213644 },
    { "MAGE", "Remove Lesser Curse", { "Curse" }, 475, forever = true },
    { "MAGE", "Remove Curse", { "Curse" }, 475, retail = true },
    { "MONK", "Detox", { "Magic", "Poison", "Disease" }, 115450 },
    { "MONK", "Detox", { "Poison", "Disease" }, 218164 },
    { "EVOKER", "Naturalize", { "Magic", "Poison" }, 360823 },
    { "EVOKER", "Expunge", { "Poison" }, 365585 },
    { "EVOKER", "Cauterizing Flame", { "Bleed", "Poison", "Curse", "Disease" }, 374251 },
    -- the felhunter's and the imp's, on the pet's bar
    { "WARLOCK", "Devour Magic", { "Magic" }, 19505, 19731, 19734, 19736, 27276, 27277, pet = true },
    { "WARLOCK", "Singe Magic", { "Magic" }, 89808, 132411, pet = true },
}

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id))
end

local function Known(id, pet)
    if pet then return IsSpellKnown and IsSpellKnown(id, true) or false end
    return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) or false
end

-- A spell in the spellbook by its name (the client answers only for one
-- the player has).
local function InBook(name)
    local ok, info = pcall(C_Spell and C_Spell.GetSpellInfo or GetSpellInfo, name)
    return ok and info ~= nil
end

local ENGLISH = (GetLocale and GetLocale() or "enUS"):match("^en") ~= nil

-- an id's spell is the one listed: by its English name, or (in another
-- language) by the client it is listed for
local function Listed(s, id)
    if ENGLISH then return SpellName(id) == s[2] end
    local forever = SkillsFrame ~= nil
    return not (s.forever and not forever or s.retail and forever)
end

local playerDispels = {}    -- type -> true
local dispelSpells = {}     -- the names of the spells that grant them

local function UpdatePlayerDispels()
    wipe(playerDispels)
    wipe(dispelSpells)
    local _, class = UnitClass("player")
    for _, s in ipairs(DISPEL_SPELLS) do
        if s[1] == class then
            local have, name = false, s[2]
            for k = 4, #s do
                if Known(s[k], s.pet) and Listed(s, s[k]) then have, name = true, SpellName(s[k]) or s[2] end
            end
            if not have and not s.pet and ENGLISH then have = InBook(s[2]) end
            if have then
                for _, t in ipairs(s[3]) do playerDispels[t] = true end
                local listed = false
                for _, n in ipairs(dispelSpells) do if n == name then listed = true end end
                if not listed then table.insert(dispelSpells, name) end
            end
        end
    end
end

-- What the player dispels: the types (in DISPEL_PRIORITY's order) and the
-- spells that do it (the Unit Frames page says so).
function ns.PlayerDispels()
    local types = {}
    for _, t in ipairs(DISPEL_PRIORITY) do if playerDispels[t] then table.insert(types, t) end end
    return types, dispelSpells
end

-- A type's colour, as the player set it.
local function DispelColor(t) return ns.HexColor(ns.db["dispelColor" .. t]) end
-- A type glows when the player dispels it and has it on.
local function Glows(t) return playerDispels[t] and ns.db["dispel" .. t] ~= false end

-- A dispel shown as the health bar in its type's colour (dispelStyle
-- "health"), not the border's glow: a tint over the bar's fill, following
-- it as it empties, under the bar's text. The aggro glow then shows beside it.
local TINT_ALPHA, LIVE_TINT_ALPHA = 0.9, 0.6
local function Tinted() return ns.db.dispelStyle == "health" end

-- (2026-12-09, the user's pick D2 of the dispel mockups) The tint no
-- longer breathes: it is held, and a rolling swell of light bands and a
-- bright sweep move over it instead, so a debuff whose colour is near the
-- class's (Disease on a druid) still reads. Both are the client's
-- animations (Translation, looping): nothing is called each frame, so they
-- run in combat on the live tint as well (LiveGlow), where this addon may
-- not touch what it made.
--
-- ns.DispelWaves(parent, area, span): the swell and sweep, in a frame of
-- parent's clipped to area (the fill), laid out over span (the whole bar,
-- so the bands keep their size as the fill shrinks). Returns the frame;
-- frame.Fit() lays them out again for span's size now (out of combat).
local WAVES, SWEEP = ns.media .. "dispel-waves", ns.media .. "dispel-sweep"
local WAVE_W, WAVE_H, WAVE_ROLL = 64, 16, 4.8       -- the tile (two bands down), its time up one tile
local SWEEP_W, SWEEP_TIME, SWEEP_ALPHA = 60, 1.2, 0.7
ns.WAVE_H, ns.SWEEP_W = WAVE_H, SWEEP_W
local function Loop(r, dx, dy, time)
    if not r.CreateAnimationGroup then return end
    local g = r:CreateAnimationGroup()
    g:SetLooping("REPEAT")
    local m = g:CreateAnimation("Translation")
    m:SetDuration(time)
    g.move = m
    r.loop = g
    return g
end
function ns.DispelWaves(parent, area, span)
    local f = CreateFrame("Frame", nil, parent)
    f:SetClipsChildren(true)
    f:SetAllPoints(area)
    f:SetFrameLevel(parent:GetFrameLevel() + 1)
    local swell = f:CreateTexture(nil, "ARTWORK")
    swell:SetTexture(WAVES, "REPEAT", "REPEAT")
    local sweep = f:CreateTexture(nil, "OVERLAY")
    sweep:SetTexture(SWEEP)
    sweep:SetBlendMode("ADD")
    sweep:SetAlpha(SWEEP_ALPHA)
    Loop(swell, 0, WAVE_H, WAVE_ROLL)
    Loop(sweep, 0, 0, SWEEP_TIME)
    f.swell, f.sweep = swell, sweep
    function f.Fit()
        local w, h = span:GetWidth() or 0, span:GetHeight() or 0
        if w <= 0 or h <= 0 or f.size == w .. "x" .. h then return end
        f.size = w .. "x" .. h
        -- one tile taller than the bar, its foot a tile below: rolled up by
        -- a tile, it still covers the bar, and the loop's restart is the
        -- same picture
        swell:ClearAllPoints()
        swell:SetSize(w, h + WAVE_H)
        swell:SetPoint("BOTTOMLEFT", span, "BOTTOMLEFT", 0, -WAVE_H)
        swell:SetTexCoord(0, w / WAVE_W, 0, (h + WAVE_H) / WAVE_H)
        sweep:ClearAllPoints()
        sweep:SetSize(SWEEP_W, h)
        sweep:SetPoint("LEFT", span, "LEFT", -SWEEP_W, 0)
        for _, r in ipairs({ swell, sweep }) do
            local g = r.loop
            if g then
                g:Stop()
                if r == swell then g.move:SetOffset(0, WAVE_H) else g.move:SetOffset(w + SWEEP_W, 0) end
                g:Play()
            end
        end
    end
    f.Fit()
    return f
end

local function Tint(b, t)
    if not t then
        if b.dispelTint then
            b.dispelTint:Hide()
            b.dispelWaves:Hide()
        end
        return
    end
    if not b.health then return end
    if not b.dispelTint then
        local tex = b.health:CreateTexture(nil, "ARTWORK", nil, 7)
        tex:SetTexture(ns.bar)
        tex:SetAllPoints(b.health:GetStatusBarTexture())
        b.dispelTint = tex
        b.dispelWaves = ns.DispelWaves(b.health, b.health:GetStatusBarTexture(), b.health)
    end
    local r, g, bl = DispelColor(t)
    b.dispelTint:SetVertexColor(r, g, bl, TINT_ALPHA)
    b.dispelTint:Show()
    b.dispelWaves.Fit()
    b.dispelWaves:Show()
end
-- b's dispel of type t (nil: none), as the glow or the tint
local function ShowDispel(b, t)
    local tint = t and Tinted() and b.health and true or false
    Tint(b, tint and t or nil)
    if b.dispelGlow then
        if t and not tint then
            b.dispelGlow:SetGlowColor(DispelColor(t))
            b.dispelGlow:Show()
        else
            b.dispelGlow:Hide()
        end
    end
end

-- Common CC spell IDs across Classic and modern expansions
local CC_SPELLS = {
    [118] = true, [28271] = true, [28272] = true, [61305] = true, [61721] = true,
    [3355] = true, [2094] = true, [6770] = true, [20066] = true, [115078] = true,
    [51514] = true, [360806] = true, [99] = true, [31661] = true, [203340] = true,
    [853] = true, [408] = true, [1833] = true, [5211] = true, [107570] = true,
    [119381] = true, [108194] = true, [19577] = true, [305483] = true,
    [5782] = true, [5246] = true, [8122] = true, [6789] = true, [64044] = true,
    [33786] = true, [710] = true, [15487] = true, [47476] = true,
    [339] = true, [122] = true, [113724] = true,
}

local function IsCCAura(aura)
    if not aura or ns.IsSecret(aura.isHarmful) or not aura.isHarmful then return false end
    local id = aura.spellId
    if id and not ns.IsSecret(id) and CC_SPELLS[id] then return true end
    local name = aura.name
    if name and not ns.IsSecret(name) and (name:find("Polymorph") or name:find("Freezing Trap") or name:find("Fear")
        or name:find("Hammer of Justice") or name:find("Stun") or name:find("Cyclone")
        or name:find("Blind") or name:find("Sap") or name:find("Paralysis")
        or name:find("Sleep") or name:find("Silence") or name:find("Horror")
        or name:find("Incapacitate") or name:find("Hex")) then
        return true
    end
    return false
end

-- Its brightness as it pulses, from its running time.
local function Pulse(at) return 0.65 + 0.35 * math.abs(math.sin(at * 3)) end

-- ------------------------------------------------------------ the look
-- (2026-11-30) Settings > Shared > Auras, Look (settings.lua's LOOK_PARTS):
-- each piece's countdown, shade and effects. The pieces: the rows' icons
-- ("row"), the crowd control and the boss debuff in the middle ("cc",
-- "boss"). Every icon is drawn by StyleIcon, and drawn again as an option
-- of its piece changes.
local PIECE_KEY = {}
for _, piece in ipairs(ns.LOOK_PIECES) do PIECE_KEY[piece[1]] = piece[2] end
local LAST = 3                          -- the last seconds: red, and the pulse
local TIME = { 1, 0.9, 0.2 }
local TIME_LATE = { 1, 0.25, 0.2 }

-- A piece's look, as its options are now.
function ns.AuraLook(piece)
    local k, db = "look" .. PIECE_KEY[piece], ns.db
    return { sweep = db[k .. "Sweep"] == "line" and "line" or "radial", color = db[k .. "CdColor"] and true or false,
        invert = db[k .. "Invert"] and true or false,
        shade = tonumber(db[k .. "Shade"]) or 0.6, edge = db[k .. "Edge"] and true or false,
        flash = db[k .. "Flash"] and true or false, pulse = db[k .. "Pulse"] and true or false }
end

-- The countdown's place on the icon: its point, the icon's, a nudge in.
-- (Each frame's, set on its pieces' Look tab in the unit-frame editor:
-- ns.AuraTimerAt.)
local SPOTS = {
    center = { "CENTER", "CENTER", 0, 0 }, top = { "TOP", "TOP", 0, -1 }, bottom = { "BOTTOM", "BOTTOM", 0, 1 },
    topleft = { "TOPLEFT", "TOPLEFT", 1, -1 }, topright = { "TOPRIGHT", "TOPRIGHT", -1, -1 },
    bottomleft = { "BOTTOMLEFT", "BOTTOMLEFT", 1, 1 }, bottomright = { "BOTTOMRIGHT", "BOTTOMRIGHT", -1, 1 },
    below = { "TOP", "BOTTOM", 0, -1 }, above = { "BOTTOM", "TOP", 0, 1 },
}

-- The client's own time on a live row's icon (Blizzard's aura container,
-- whose times this addon may not read in combat): red in the last seconds
-- by a colour curve the client follows, where it has them.
local lateCurve
local function LateCurve()
    if lateCurve == nil then
        lateCurve = false
        local Curve, Step = C_CurveUtil and C_CurveUtil.CreateColorCurve, Enum and Enum.LuaCurveType
        if Curve and Step and CreateColor then
            local ok, curve = pcall(Curve)
            if ok and curve and pcall(function()
                curve:SetType(Step.Step)
                curve:AddPoint(0, CreateColor(TIME_LATE[1], TIME_LATE[2], TIME_LATE[3], 1))
                curve:AddPoint(LAST, CreateColor(TIME[1], TIME[2], TIME[3], 1))
            end) then
                lateCurve = curve
            end
        end
    end
    return lateCurve or nil
end
local function BindTime(btn, look)
    if not btn.SetDurationText then return end
    local PROPERTY = Enum and Enum.DurationTextBindingProperty
    local curve = look.color and PROPERTY and LateCurve()
    pcall(btn.SetDurationText, btn, btn.timer,
        curve and { textColor = { curve = curve, property = PROPERTY.RemainingDuration } } or nil)
end

-- A countdown fs put at spot on the icon f.
function ns.AuraTimerSpot(fs, f, spot)
    local at = SPOTS[spot] or SPOTS.center
    fs:ClearAllPoints()
    fs:SetPoint(at[1], f, at[2], at[3], at[4])
end

local styled = setmetatable({}, { __mode = "k" })   -- every icon drawn, and its piece

-- (2026-12-01, the user's) The line sweep: a line across the icon going
-- down from its top as the aura runs, the shade under it (the time left)
-- or, inverted, over it. A vertical bar filled from the bottom by the
-- time left, its fill's top the line. A live icon's bar is the client's
-- (SetDurationBar, the container's times secret in combat); another's is
-- set as its spiral is: the times it is given, read each frame
-- (OnTimerUpdate), or a duration object's (SetTimerDuration).
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local REMAINING = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
local function LineSweep(btn)
    if btn.lineBar then return btn.lineBar end
    local cd = btn.cooldown
    -- (2026-12-01) the spiral's child: shown as it is, never asked (a live
    -- icon's spiral is the client's, whether it shows secret in combat:
    -- "Secret values are only allowed during untainted execution")
    local bar = CreateFrame("StatusBar", nil, cd)
    bar:SetAllPoints(cd)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE8)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    local fill = bar:GetStatusBarTexture()
    local gone = bar:CreateTexture(nil, "ARTWORK")
    gone:SetTexture(WHITE8)
    gone:SetPoint("TOPLEFT")
    gone:SetPoint("TOPRIGHT")
    gone:SetPoint("BOTTOM", fill, "TOP")
    local line = bar:CreateTexture(nil, "OVERLAY")
    line:SetColorTexture(1, 1, 1, 0.9)
    line:SetHeight(1)
    line:SetPoint("LEFT", bar, "LEFT")
    line:SetPoint("RIGHT", bar, "RIGHT")
    line:SetPoint("TOP", fill, "TOP")
    bar.fill, bar.gone, bar.line = fill, gone, line
    bar:Hide()
    btn.lineBar = bar
    -- the countdown over the line's shade: on a frame of the spiral's above
    -- the bar, shown as the spiral is
    if btn.timer then
        local top = CreateFrame("Frame", nil, cd)
        top:SetAllPoints(cd)
        top:SetFrameLevel(bar:GetFrameLevel() + 1)
        btn.timer:SetParent(top)
    end
    if btn.live then
        -- the client's: the time left, and the spiral shown with it
        pcall(btn.SetDurationBar, btn, bar, { direction = REMAINING })
        btn.lineActive = true
    else
        -- ours: running while its spiral is (lineActive), from the times
        -- it is given or from a duration object
        local function Active(on)
            btn.lineActive = on
            bar:SetShown(on and btn.look and btn.look.sweep == "line" or false)
        end
        hooksecurefunc(cd, "SetCooldown", function(_, start, dur)
            btn.lineStart, btn.lineDur = start, dur
            Active((dur or 0) > 0)
        end)
        if cd.SetCooldownFromDurationObject then
            hooksecurefunc(cd, "SetCooldownFromDurationObject", function(_, d)
                btn.lineStart, btn.lineDur = nil, nil
                local ok = bar.SetTimerDuration and REMAINING and pcall(bar.SetTimerDuration, bar, d, 0, REMAINING)
                Active(ok and true or false)
            end)
        end
        hooksecurefunc(cd, "Clear", function()
            btn.lineStart, btn.lineDur = nil, nil
            Active(false)
        end)
        if cd.HasScript and cd:HasScript("OnCooldownDone") then
            cd:HookScript("OnCooldownDone", function() Active(false) end)
        end
    end
    return bar
end

-- A non-live icon's line, where it went (each frame, from OnTimerUpdate).
local function LineAt(btn)
    local bar = btn.lineBar
    if not (bar and btn.lineActive and btn.lineDur and btn.lineDur > 0) then return end
    local left = (btn.lineStart + btn.lineDur - GetTime()) / btn.lineDur
    bar:SetValue(math.max(0, math.min(1, left)))
end

-- An icon drawn as its piece's look says: the shade (its side and
-- darkness), the sweep's edge, the flash; the countdown's place and size
-- as its frame's editor has them (on the icon, else on the row it is of:
-- timerSpot, timerSize, timerShown), the stacks as it has them too to the top right when it takes theirs.
local SweepKey             -- (below) the sweep option of the frame set an icon is on, or nil
local function StyleIcon(btn, piece)
    styled[btn] = piece
    local look = ns.AuraLook(piece)
    -- (2026-12-10, the user's) a group frame's icons sweep as its own tab
    -- says (partySweep, raidSweep...), over the shared look's
    local key = SweepKey and SweepKey(btn)
    if key then look.sweep = ns.db[key] == "radial" and "radial" or "line" end
    local at = btn.lookRow or btn
    look.pos, look.size = at.timerSpot or "center", at.timerSize or 10
    -- (shown as its frame's editor has it; else the rows' not, the
    -- middle's as ever)
    if at.timerShown ~= nil then look.cd = at.timerShown else look.cd = piece ~= "row" end
    btn.look = look
    local cd = btn.cooldown
    local line = look.sweep == "line"
    if cd then
        if cd.SetReverse then cd:SetReverse(look.invert) end
        cd:SetSwipeColor(0, 0, 0, look.shade)
        cd:SetDrawSwipe(not line and look.shade > 0)
        cd:SetDrawEdge(not line and look.edge)
        if cd.SetDrawBling then cd:SetDrawBling(look.flash) end
    end
    -- the line sweep: its shade under the line, or over it inverted
    if cd and (line or btn.lineBar) then
        local bar = LineSweep(btn)
        bar.fill:SetVertexColor(0, 0, 0, look.invert and 0 or look.shade)
        bar.gone:SetVertexColor(0, 0, 0, look.invert and look.shade or 0)
        bar:SetShown(line and btn.lineActive or false)
    end
    local t = btn.timer
    if t then
        ns.AuraTimerSpot(t, btn, look.pos)
        t:SetFont(ns.font, look.size, "")
        t:SetTextColor(TIME[1], TIME[2], TIME[3])
        t:SetShown(look.cd)
        if btn.live then BindTime(btn, look) end
    end
    -- the stacks where and as large as the frame's editor has them
    -- (stackSpot, stackSize; 2026-12-01), out of the countdown's way: off
    -- its place to the top right (or, there, the bottom right)
    if btn.count then
        local spot = at.stackSpot or "bottomright"
        if look.cd and spot == look.pos then spot = spot == "topright" and "bottomright" or "topright" end
        ns.AuraTimerSpot(btn.count, btn, spot)
        local size = at.stackSize or btn.count.madeSize or 9
        local face, _, flags = btn.count:GetFont()
        btn.count:SetFont(face or ns.font, size, flags or "")
    end
    if not btn.live and not look.pulse and btn.pulseAt then
        btn.pulseAt = nil
        btn:SetAlpha(1)
    end
end

-- (the unit-frame editor's, editor.lua) the countdown's place and size on
-- an icon, or on every icon of a row (its own and its live ones)
function ns.AuraTimerAt(target, spot, size, shown)
    if target.timerSpot == spot and target.timerSize == size and target.timerShown == shown then return end
    target.timerSpot, target.timerSize, target.timerShown = spot, size, shown
    for btn, piece in pairs(styled) do
        if btn == target or btn.lookRow == target then StyleIcon(btn, piece) end
    end
end

-- (2026-12-01) the stacks' place and size, as the countdown's above
function ns.AuraStacksAt(target, spot, size)
    if target.stackSpot == spot and target.stackSize == size then return end
    target.stackSpot, target.stackSize = spot, size
    for btn, piece in pairs(styled) do
        if btn == target or btn.lookRow == target then StyleIcon(btn, piece) end
    end
end

for _, part in ipairs(ns.LOOK_PARTS) do
    for _, piece in ipairs(ns.LOOK_PIECES) do
        ns.OnSetting("look" .. piece[2] .. part[1], function()
            for btn, p in pairs(styled) do
                if p == piece[1] then StyleIcon(btn, p) end
            end
        end)
    end
end

-- Timer text OnUpdate with throttling; its colour and pulse in the last
-- seconds, as the look says
local function OnTimerUpdate(self, elapsed)
    local look = self.look
    LineAt(self)
    if look and look.pulse and self.expires then
        local rem = self.expires - GetTime()
        if rem > 0 and rem < LAST then
            self.pulseAt = (self.pulseAt or 0) + elapsed
            self:SetAlpha(Pulse(self.pulseAt))
        elseif self.pulseAt then
            self.pulseAt = nil
            self:SetAlpha(1)
        end
    end
    self.throttle = (self.throttle or 0) + elapsed
    if self.throttle < 0.1 then return end
    self.throttle = 0
    if self.stubText then
        self.timer:SetText(self.stubText)
        return
    end
    if not self.expires then
        self.timer:SetText("")
        return
    end
    local rem = self.expires - GetTime()
    if look and look.color then
        local c = rem < LAST and TIME_LATE or TIME
        self.timer:SetTextColor(c[1], c[2], c[3])
    end
    if rem <= 0 then
        self.timer:SetText("")
    elseif rem >= 10 then
        self.timer:SetFormattedText("%d", math.floor(rem + 0.5))
    elseif rem >= 3 then
        self.timer:SetFormattedText("%d", math.ceil(rem))
    else
        self.timer:SetFormattedText("%.1f", rem)
    end
end

-- The glow's edges on f, a frame the unit's size (h high): its four sides,
-- and the window's cut where it has one; the edges and the cut.
local function GlowEdges(f, h, side, window)
    local t = 3
    local top = f:CreateTexture(nil, "OVERLAY")
    top:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    top:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    top:SetHeight(t)
    top:SetBlendMode("ADD")

    local btm = f:CreateTexture(nil, "OVERLAY")
    btm:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
    btm:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    btm:SetHeight(t)
    btm:SetBlendMode("ADD")

    local left = f:CreateTexture(nil, "OVERLAY")
    left:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -t)
    left:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, t)
    left:SetWidth(t)
    left:SetBlendMode("ADD")

    local right = f:CreateTexture(nil, "OVERLAY")
    right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -t)
    right:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, t)
    right:SetWidth(t)
    right:SetBlendMode("ADD")

    local edges = { top, btm, left, right }

    -- 45-degree diagonal cut on the inner end of the window, built for the
    -- windows that have one in the medallion's art and shown only while the
    -- layout says the window is cut (ns.ShapeDispelGlows)
    local cut
    if window == "party1" or window == "unit" then
        if f.CreateLine then
            local line = f:CreateLine(nil, "OVERLAY")
            if side == -1 then
                line:SetStartPoint("TOPRIGHT", f, -h, 0)
                line:SetEndPoint("BOTTOMRIGHT", f, 0, 0)
            else
                line:SetStartPoint("TOPLEFT", f, h, 0)
                line:SetEndPoint("BOTTOMLEFT", f, 0, 0)
            end
            line:SetThickness(t)
            line:SetBlendMode("ADD")
            table.insert(edges, line)
            cut = line
        else
            local diag = f:CreateTexture(nil, "OVERLAY")
            local len = math.ceil(math.sqrt(h * h + h * h))
            diag:SetSize(len, t)
            if side == -1 then
                diag:SetPoint("CENTER", f, "TOPRIGHT", -h / 2, -h / 2)
                if diag.SetRotation then diag:SetRotation(-math.pi / 4) end
            else
                diag:SetPoint("CENTER", f, "TOPLEFT", h / 2, -h / 2)
                if diag.SetRotation then diag:SetRotation(math.pi / 4) end
            end
            diag:SetBlendMode("ADD")
            table.insert(edges, diag)
            cut = diag
        end
    end
    for _, e in ipairs(edges) do e:SetColorTexture(1, 1, 1, 1) end
    return edges, cut
end

-- A glow round a frame's edges, behind the stone console art, pulsing: a
-- debuff the player dispels, in its type's colour, or the unit's aggro.
-- The canvas's copies draw theirs with it too (options/canvas.lua).
local function CreateDispelGlow(btn, side, window)
    local f = CreateFrame("Frame", nil, btn)
    f:SetAllPoints(btn)
    f:SetFrameStrata(btn:GetFrameStrata())
    f:SetFrameLevel(ns.levels.art - 1)
    f.window, f.side = window, side
    local edges, cut = GlowEdges(f, btn:GetHeight(), side, window)
    f.cut = cut

    function f:SetGlowColor(r, g, b, a)
        for _, e in ipairs(edges) do e:SetVertexColor(r, g, b, a or 0.85) end
    end

    f:SetScript("OnUpdate", function(self, elapsed)
        self.pulse = (self.pulse or 0) + elapsed
        self:SetAlpha(Pulse(self.pulse))
    end)
    f:Hide()
    return f
end
ns.EdgeGlow = CreateDispelGlow

-- (2026-12-10, the user's pick from PugUnitFrames' Threat.lua) the aggro
-- glow in a fight, where the threat level comes back secret: an unseen bar
-- from 1 to 2 is handed the level, and the glow is clipped to its fill, so
-- the client shows it from 2 (tanking) up. Out of a fight the bar is kept
-- full and the glow shown or hidden as the level is read.
local function ThreatGlow(btn, side, window)
    local g = CreateDispelGlow(btn, side, window)
    local gauge = CreateFrame("StatusBar", nil, btn)
    gauge:SetAllPoints(btn)
    gauge:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    gauge:SetStatusBarColor(0, 0, 0, 0)
    gauge:SetMinMaxValues(1, 2)
    gauge:SetValue(2)
    local clip = CreateFrame("Frame", nil, btn)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", gauge:GetStatusBarTexture(), "BOTTOMRIGHT", 0, 0)
    local level = g:GetFrameLevel()
    g:SetParent(clip)
    g:SetAllPoints(btn)
    g:SetFrameLevel(level)
    g.gauge, g.clip = gauge, clip
    return g
end

-- (2026-12-11, the user's: "same for group frames?", after pick C of
-- art/console/gen_threat_mockups.py went on the player's frame) a group
-- cell's aggro is no longer a pulsing border, which read as the dispel
-- glow's: a red light down from the top of its health, under the words, and
-- a red line along its top edge. Clipped to the same unseen gauge as the
-- glow, so in a fight the client still decides it from the secret level.
-- Same face as ThreatGlow's for UpdateThreat: SetGlowColor, gauge, Show/Hide.
-- (2026-12-11, the user's: "needs to be more apparent/stronger", then
-- "doesnt appear well over health") a solid cap over the top third of the
-- health in the aggro colour, a dark line under it, and the whole breathing
-- slowly: a gradient faded into a bright class fill and was lost
-- (2026-12-11, the user's: "too obstructive now. give it the fade back") the
-- player's crest instead: the aggro colour fading down from a bright line
-- along the top to nothing half way, breathing gently; no dark line
-- (2026-12-11, the user's: "slightly stronger at the top, and blend into the
-- health bars colour") two stops: full strength down a quarter of the
-- health to 0.6, then a long tail to nothing at 0.7 of it, so the colour
-- holds at the top and melts into the fill under it
-- (2026-12-11, the user's: "run to 33%") the whole fade a third of the
-- health deep, its strong head the top eighth
local CAP, EDGE_H = 0.33, 2
local HEAD, MID = 0.12, 0.6               -- the first stop: its depth (of the health), its alpha
local BREATH = 1.6                        -- seconds a breath takes
local LOW, HIGH = 0.75, 1
local function ThreatBand(btn)
    local gauge = CreateFrame("StatusBar", nil, btn)
    gauge:SetAllPoints(btn)
    gauge:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    gauge:SetStatusBarColor(0, 0, 0, 0)
    gauge:SetMinMaxValues(1, 2)
    gauge:SetValue(2)
    local clip = CreateFrame("Frame", nil, btn)
    clip:SetClipsChildren(true)
    clip:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    clip:SetPoint("BOTTOMRIGHT", gauge:GetStatusBarTexture(), "BOTTOMRIGHT", 0, 0)
    local health = btn.health or btn
    -- (2026-12-11, the user's: "Threat not appearing above health") what a
    -- clipping frame holds is drawn at the clipping frame's own level: left
    -- at the cell's +1, the health's, the cap went under its fill. Over the
    -- health's fill, under its words (the text frame sits at +2)
    clip:SetFrameLevel(health:GetFrameLevel() + 1)
    local g = CreateFrame("Frame", nil, clip)
    g:SetAllPoints(health)
    g:SetFrameLevel(health:GetFrameLevel() + 1)
    local head = g:CreateTexture(nil, "ARTWORK")
    head:SetPoint("TOPLEFT", health, "TOPLEFT")
    head:SetPoint("TOPRIGHT", health, "TOPRIGHT")
    head:SetColorTexture(1, 1, 1, 1)
    local light = g:CreateTexture(nil, "ARTWORK")
    light:SetPoint("TOPLEFT", head, "BOTTOMLEFT")
    light:SetPoint("TOPRIGHT", head, "BOTTOMRIGHT")
    light:SetColorTexture(1, 1, 1, 1)
    g.head = head
    local edge = g:CreateTexture(nil, "ARTWORK", nil, 1)
    edge:SetPoint("TOPLEFT", health, "TOPLEFT")
    edge:SetPoint("TOPRIGHT", health, "TOPRIGHT")
    edge:SetHeight(EDGE_H)
    edge:SetColorTexture(1, 1, 1, 1)
    g.light, g.edge = light, edge
    -- the cap a third of the health, however tall the cell is drawn
    local function Size()
        local h = health:GetHeight()
        if ns.IsSecret(h) or not h or h <= 0 then h = 30 end
        local top = math.max(2, math.floor(h * HEAD + 0.5))
        head:SetHeight(top)
        light:SetHeight(math.max(2, math.floor(h * CAP + 0.5) - top))
    end
    Size()
    health:HookScript("OnSizeChanged", Size)
    function g:SetGlowColor(r, gr, b)
        if light.SetGradient and CreateColor then
            head:SetGradient("VERTICAL", CreateColor(r, gr, b, MID), CreateColor(r, gr, b, 1))
            light:SetGradient("VERTICAL", CreateColor(r, gr, b, 0), CreateColor(r, gr, b, MID))
        else
            head:SetVertexColor(r, gr, b, 0.8)
            light:SetVertexColor(r, gr, b, 0.3)
        end
        -- the line: the colour lightened toward white
        edge:SetVertexColor(r + (1 - r) * 0.45, gr + (1 - gr) * 0.45, b + (1 - b) * 0.45, 1)
    end
    g:SetScript("OnUpdate", function(self, elapsed)
        self.breath = ((self.breath or 0) + elapsed) % BREATH
        local t = 0.5 - 0.5 * math.cos(self.breath / BREATH * 2 * math.pi)
        self:SetAlpha(LOW + (HIGH - LOW) * t)
    end)
    g.band = true
    g.gauge, g.clip = gauge, clip
    g:Hide()
    return g
end

-- CC Centerpiece widget
local function CreateCCWidget(parent, size)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(size, size)
    f:SetPoint("CENTER", parent, "CENTER", 0, 0)
    f:SetFrameLevel(ns.levels.text + 2)

    local border = f:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(unpack(ns.colors.ink))

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetPoint("TOPLEFT", 1, -1)
    f.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    f.cooldown = CreateFrame("Cooldown", nil, f, "CooldownFrameTemplate")
    f.cooldown:SetAllPoints(f.icon)
    if f.cooldown.SetHideCountdownNumbers then
        f.cooldown:SetHideCountdownNumbers(true)
    end

    f.timer = ns.UnitText(f.cooldown, 10)
    StyleIcon(f, "cc")

    f:SetScript("OnUpdate", OnTimerUpdate)
    f:Hide()
    return f
end

-- An aura's tooltip, the first way the client has: by its instance as a
-- buff or a debuff (with the filter it was found by: an aura looked up
-- with the wrong one is no aura, and the tooltip stays empty), by its
-- instance alone, else by its index (the older clients). Each may refuse
-- an aura the game keeps secret; the next is tried.
local function AuraTip(self)
    local unit, id, filter = self.unit, self.auraInstanceID, self.filter
    local harmful = filter and filter:find("HARMFUL") and true or false
    local typed = harmful and GameTooltip.SetUnitDebuffByAuraInstanceID or GameTooltip.SetUnitBuffByAuraInstanceID
    for _, try in ipairs({
        { typed, unit, id, filter },
        { GameTooltip.SetUnitAuraByAuraInstanceID, unit, id, filter },
        { self.auraIndex and GameTooltip.SetUnitAura, unit, self.auraIndex, filter },
    }) do
        if try[1] and try[3] and pcall(try[1], GameTooltip, try[2], try[3], try[4]) and GameTooltip:NumLines() > 0 then
            return true
        end
    end
    return false
end

local function AttachTooltip(btn)
    btn:SetScript("OnEnter", function(self)
        if not self.auraInstanceID and not self.auraIndex and not self.tooltipTitle then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.tooltipTitle then
            GameTooltip:SetText(self.tooltipTitle, 1, 1, 1)
            if self.tooltipDesc then
                GameTooltip:AddLine(self.tooltipDesc, 0.7, 0.7, 0.7, true)
            end
        elseif not (self.unit and AuraTip(self)) then
            GameTooltip:Hide()
            return
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", GameTooltip_Hide)
end

-- Which aura a widget shows, for its tooltip: unit, instance, the filter
-- and index it was read by (nil for a widget filled another way).
local function Holds(btn, unit, aura, filter, index)
    btn.unit, btn.auraInstanceID, btn.filter, btn.auraIndex = unit, aura and aura.auraInstanceID, filter, index
    btn.tooltipTitle, btn.tooltipDesc = nil, nil
end

-- The rows: buffs at the health's outer corner (where health decreases toward),
-- debuffs at its inner one.
-- A row's icons: as many as the editor's Max may ask for, of which the
-- row shows its default (buttons.default) until it does (ns.RowMax).
local POOL = 10

local ICON, GAP = 15, 2

-- The row from its outer corner inward.
local function LayBuffs(health, buttons, side)
    local point = (buttons.isParty and "TOP" or "BOTTOM") .. (side == -1 and "LEFT" or "RIGHT")
    local offsetY = buttons.isParty and -2 or 2
    for i, btn in ipairs(buttons) do
        local step = (i - 1) * (ICON + GAP)
        btn:ClearAllPoints()
        btn:SetPoint(point, health, point, side == -1 and (2 + step) or (-2 - step), offsetY)
    end
end

-- A frame's debuffs, level with its buffs at the other (inner) end, running
-- outward. Only the rows laid by side (a console unit's, the Party
-- group frame's): the group frames' own stay where they were made.
local function LayDebuffs(health, buttons, side)
    local point = (buttons.isParty and "TOP" or "BOTTOM") .. (side == -1 and "RIGHT" or "LEFT")
    local offsetY = buttons.isParty and -2 or 2
    for i, btn in ipairs(buttons) do
        local step = (i - 1) * (ICON + GAP)
        btn:ClearAllPoints()
        btn:SetPoint(point, health, point, side == -1 and (-2 - step) or (2 + step), offsetY)
    end
end

function ns.LayBuffs(b, side)
    if b.buffWidgets then LayBuffs(b.health, b.buffWidgets, side) end
    if b.mineWidgets and b.mineWidgets.bySide then LayDebuffs(b.health, b.mineWidgets, side) end
end

-- An icon of a row: an inked square, the aura's icon, its spiral, its stacks.
local function RowIcon(health, size)
    local btn = CreateFrame("Button", nil, health)
    btn:SetSize(size, size)
    local border = btn:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(unpack(ns.colors.ink))
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 1, -1)
    btn.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    btn.cooldown = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    btn.cooldown:SetAllPoints(btn.icon)
    if btn.cooldown.SetHideCountdownNumbers then btn.cooldown:SetHideCountdownNumbers(true) end
    btn.count = ns.UnitText(btn, 9)
    btn.count:SetTextColor(1, 1, 1)
    -- its time (the look's Countdown), ticking as the middle's do
    btn.timer = ns.UnitText(btn.cooldown, 10)
    StyleIcon(btn, "row")
    btn:SetScript("OnUpdate", OnTimerUpdate)
    AttachTooltip(btn)
    btn:Hide()
    return btn
end

-- (2026-11-22) a right click on one of the player's buffs takes it off,
-- out of combat (where the client has no container, so the row is these
-- icons): the aura it holds, by its instance
local function CancelOnRightClick(btn)
    btn:RegisterForClicks("RightButtonUp")
    btn:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" or InCombatLockdown() or not ns.BuffsCancel() then return end
        if self.unit ~= "player" or not self.auraInstanceID or ns.IsSecret(self.auraInstanceID) then return end
        if self.filter and not self.filter:find("HELPFUL", 1, true) then return end
        if Auras and Auras.CancelAuraByInstanceID then
            pcall(Auras.CancelAuraByInstanceID, "player", self.auraInstanceID)
        end
    end)
end

local function CreateBuffWidgets(health, side, isParty)
    local buttons = { default = isParty and 3 or 4, isParty = isParty, from = "mine" }

    for _ = 1, POOL do
        local btn = RowIcon(health, ICON)
        btn.lookRow = buttons
        CancelOnRightClick(btn)
        btn:SetFrameLevel(ns.levels.text + 1)
        table.insert(buttons, btn)
    end
    LayBuffs(health, buttons, side)
    return buttons
end

-- Boss debuff centerpiece widget: shares the center threat slot with CC (Priority B)
local function CreateBossDebuffWidget(health, size)
    local btn = CreateFrame("Button", nil, health)
    btn:SetSize(size, size)
    btn:SetPoint("CENTER", health, "CENTER", 0, 0)
    btn:SetFrameLevel(ns.levels.text + 2)

    local rim = btn:CreateTexture(nil, "BACKGROUND")
    rim:SetAllPoints()
    rim:SetColorTexture(0.90, 0.15, 0.15, 1)

    local ink = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
    ink:SetPoint("TOPLEFT", 1, -1)
    ink:SetPoint("BOTTOMRIGHT", -1, 1)
    ink:SetColorTexture(unpack(ns.colors.ink))

    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", 1.5, -1.5)
    btn.icon:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
    btn.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    btn.cooldown = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
    btn.cooldown:SetAllPoints(btn.icon)
    if btn.cooldown.SetHideCountdownNumbers then
        btn.cooldown:SetHideCountdownNumbers(true)
    end

    btn.timer = ns.UnitText(btn.cooldown, 10)

    btn.count = ns.UnitText(btn, 10)
    btn.count:SetTextColor(1, 1, 1)
    StyleIcon(btn, "boss")

    btn:SetScript("OnUpdate", OnTimerUpdate)
    AttachTooltip(btn)
    btn:Hide()
    return btn
end

-- (2026-11-30) A piece's icon for the settings (Shared > Auras, Look's
-- sample row): made as the frames' are, drawn by the same look, over a
-- ten-second aura that starts again as it runs out.
local SAMPLE_ICONS = { row = "Interface\\Icons\\Spell_Nature_Rejuvenation",
    cc = "Interface\\Icons\\Spell_Nature_Polymorph", boss = "Interface\\Icons\\Ability_Creature_Cursed_01" }
local SAMPLE_TIME = 10
function ns.AuraSample(parent, piece)
    local btn
    if piece == "row" then
        btn = RowIcon(parent, 20)
    elseif piece == "cc" then
        btn = CreateCCWidget(parent, 30)
    else
        btn = CreateBossDebuffWidget(parent, 30)
    end
    btn:ClearAllPoints()
    btn:SetFrameLevel(parent:GetFrameLevel() + 2)
    btn:SetScript("OnEnter", nil)
    btn:SetScript("OnLeave", nil)
    btn.icon:SetTexture(SAMPLE_ICONS[piece])
    ns.AuraTimerAt(btn, "center", 10, true)         -- (its countdown always: the style's sample)
    btn:SetScript("OnUpdate", function(self, elapsed)
        if not self.expires or self.expires <= GetTime() then
            local now = GetTime()
            self.expires = now + SAMPLE_TIME
            self.cooldown:SetCooldown(now, SAMPLE_TIME)
        end
        OnTimerUpdate(self, elapsed)
    end)
    btn:Show()
    return btn
end

-- The preview's auras, by unit: a debuff to dispel, crowd control, your
-- buffs, a boss debuff, and how many of your debuffs (an enemy).
-- The simulated auras: each the simulation panel has on falls on at least
-- one frame of its set (ns.SimHas, core.lua). A unit's set, its place in it
-- and how many the set shows:
local function SimPlace(unit)
    local kind, i = (unit or ""):match("^(%a+)(%d+)$")
    i = tonumber(i)
    if kind == "party" then return "party", i, ns.sim.party.count end
    if kind == "raidpreview" then return "raid", i, ns.sim.raid.groups * 5 end
    if kind == "boss" then return "enemies", i, ns.sim.enemies.bosses end
    if kind == "arena" then return "enemies", i, ns.sim.enemies.arena end
end

local MINE = { 3, 1, 2 }    -- how many of your debuffs, enemy by enemy
-- A simulated frame's debuff to dispel: the types the player glows for,
-- frame by frame; every type in turn when none does, to see the colours.
local function SimDispel(i)
    local types = {}
    for _, t in ipairs(DISPEL_PRIORITY) do if Glows(t) then table.insert(types, t) end end
    if not types[1] then types = DISPEL_PRIORITY end
    return types[(i - 1) % #types + 1]
end
local function StubAuras(unit)
    local set, i, n = SimPlace(unit)
    if not set then return {} end
    local function has(key) return ns.SimHas(set, key, i, n) end
    return { glow = has("glow") and SimDispel(i), cc = has("cc"), buffs = has("buffs"), boss = has("boss"),
        mine = has("mine") and MINE[(i - 1) % 3 + 1] }
end
local STUB_TIMES = { "14", "6", "22" }   -- the preview's debuffs' times
local MINE_ICONS = { "Spell_Shadow_ShadowWordPain", "Spell_Holy_SearingLight", "Spell_Shadow_AbominationExplosion" }
-- The preview's icons, for the editor's canvas too (options/canvas.lua).
ns.STUB_ICONS = {
    cc = "Interface\\Icons\\Spell_Nature_Polymorph",
    boss = "Interface\\Icons\\Ability_Creature_Cursed_01",
    buffs = { "Interface\\Icons\\Spell_Nature_Rejuvenation", "Interface\\Icons\\Spell_Nature_ResistNature",
        "Interface\\Icons\\Spell_Holy_Renew" },
    mine = {},
}
for k, icon in ipairs(MINE_ICONS) do ns.STUB_ICONS.mine[k] = "Interface\\Icons\\" .. icon end

-- Whether a frame shows one kind of aura: the option its tab gives it. The
-- party's buttons answer to the Party tab's; the player's and target's to
-- the console's.
local CONSOLE_KEYS = { glow = "auraGlow", threat = "auraThreat", cc = "auraCC", buffs = "auraBuffs", boss = "auraBoss",
    mine = "auraDebuffs" }
local PARTY_KEYS = { glow = "partyGlow", threat = "partyThreat", cc = "partyCC",
    buffs = "partyBuffs", boss = "partyBoss", mine = "partyDebuffs", sweep = "partySweep", stack = "partyStackAt" }
-- the cell an icon is on (up through its row's frames), and its set's keys
local function CellOf(btn)
    local f = btn
    for _ = 1, 6 do
        f = f.GetParent and f:GetParent()
        if not f then return end
        if f.health and (f.auraKeys or type(f.unit) == "string") then
            local keys = f.auraKeys or (type(f.unit) == "string" and f.unit:match("^party%d$") and PARTY_KEYS)
            if type(keys) == "function" then keys = keys() end
            return f, keys
        end
    end
end
SweepKey = function(btn)
    local _, keys = CellOf(btn)
    return keys and keys.sweep
end

-- (2026-12-10, the user's pick from CoTankAuras) a debuff's icon outlined
-- once it has the set's "Highlight at" stacks (0: never). Read, it is this
-- addon's to show; on the client's live icons (combat) SetApplicationBar
-- hands the outline over, shown by the client from that many stacks on.
local STACK_C = { 1.00, 0.55, 0.10, 1 }
local liveStacked = setmetatable({}, { __mode = "k" })
local function StackEdge(btn)
    if btn.stackEdge then return btn.stackEdge end
    local bar = CreateFrame("StatusBar", nil, btn)
    bar:SetAllPoints(btn)
    bar:SetFrameLevel(btn:GetFrameLevel() + 3)
    for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 2 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 2 },
        { "TOPLEFT", "BOTTOMLEFT", 2 }, { "TOPRIGHT", "BOTTOMRIGHT", 2 } }) do
        local t = bar:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(unpack(STACK_C))
        t:SetPoint(e[1], bar, e[1], 0, 0)
        t:SetPoint(e[2], bar, e[2], 0, 0)
        if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
    end
    bar:Hide()
    btn.stackEdge = bar
    return bar
end
-- how many stacks light this icon: 0 for none, or not a debuff's
local function StackAt(btn)
    local cell, keys = CellOf(btn)
    if not (cell and keys and keys.stack) then return 0 end
    local row = btn.lookRow
    local harmful = btn == cell.bossDebuff or row == cell.bossDebuff or row == cell.mineWidgets
    for _, w in ipairs(cell.mineWidgets or {}) do if w == btn then harmful = true end end
    if not harmful then return 0 end
    return math.max(0, math.floor(tonumber(ns.db[keys.stack]) or 0))
end
ns.AuraStackAt = StackAt
-- a read icon's outline, by the stacks read (a secret one: none)
local function Stacked(btn, n)
    local at = StackAt(btn)
    local on = at > 0 and n ~= nil and not ns.IsSecret(n) and n >= at
    if on then StackEdge(btn):Show() elseif btn.stackEdge then btn.stackEdge:Hide() end
end
-- a live icon's, given to the client
local function LiveStacks(btn)
    if not btn.SetApplicationBar then return end
    liveStacked[btn] = true
    local at = StackAt(btn)
    if at > 0 then
        pcall(btn.SetApplicationBar, btn, StackEdge(btn), { minApplications = at, maxApplications = at })
    else
        if btn.ClearApplicationBar then pcall(btn.ClearApplicationBar, btn) end
        if btn.stackEdge then btn.stackEdge:Hide() end
    end
end
-- restyled as a set's option changes, and as a battleground comes or goes
local function Restyle()
    for b, p in pairs(styled) do StyleIcon(b, p) end
    for btn in pairs(liveStacked) do LiveStacks(btn) end
end
for _, key in ipairs({ "partyStackAt", "raidStackAt", "bgStackAt" }) do
    ns.OnSetting(key, Restyle)
end
for _, key in ipairs({ "partySweep", "raidSweep", "bgSweep", "bossSweep", "arenaSweep" }) do
    ns.OnSetting(key, Restyle)
end
ns.On("PLAYER_ENTERING_WORLD", Restyle)
local function Shows(b, kind)
    local keys = b.auraKeys or (b.unit:match("^party%d$") and PARTY_KEYS) or CONSOLE_KEYS
    if type(keys) == "function" then keys = keys() end
    local key = keys[kind]
    return key and ns.db[key] ~= false or false
end

-- Applies stub simulation auras when simParty is true
local function ApplyStubAuras(b)
    local want = StubAuras(b.unit)
    -- Dispel glow stub (or the health's tint)
    if b.dispelGlow then ShowDispel(b, want.glow and Shows(b, "glow") and want.glow or nil) end

    -- CC Centerpiece stub (sheeped)
    local cc = false
    if b.ccWidget then
        if want.cc and Shows(b, "cc") then
            b.ccWidget.icon:SetTexture("Interface\\Icons\\Spell_Nature_Polymorph")
            b.ccWidget.stubText = "4"
            b.ccWidget.expires = nil
            b.ccWidget.timer:SetText("4")
            b.ccWidget:Show()
            cc = true
        else
            b.ccWidget:Hide()
        end
    end

    -- Player buffs stub (personal HoTs)
    if b.buffWidgets then
        for _, btn in ipairs(b.buffWidgets) do btn:Hide() end
        if want.buffs and Shows(b, "buffs") then
            local max = ns.RowMax(b, "buffs")
            local b1 = max >= 1 and b.buffWidgets[1]
            if b1 then
                b1.icon:SetTexture("Interface\\Icons\\Spell_Nature_Rejuvenation")
                b1.count:SetText("")
                b1.stubText, b1.expires = "12", nil
                b1.tooltipTitle = Tr["Rejuvenation"]
                b1.tooltipDesc = Tr["Heals 1,420 over 15 sec."]
                b1:Show()
            end
            local b2 = max >= 2 and b.buffWidgets[2]
            if b2 then
                b2.icon:SetTexture("Interface\\Icons\\Spell_Nature_ResistNature")
                b2.count:SetText("3")
                b2.stubText, b2.expires = "5", nil
                b2.tooltipTitle = Tr["Lifebloom (3)"]
                b2.tooltipDesc = Tr["Heals 3,150 over 15 sec. When it expires, blooms for direct healing."]
                b2:Show()
            end
        end
    end

    -- Boss debuff stub (a critical boss aura, shown in the centerpiece)
    if b.bossDebuff then
        if want.boss and Shows(b, "boss") and not cc then
            b.bossDebuff.icon:SetTexture("Interface\\Icons\\Ability_Creature_Cursed_01")
            b.bossDebuff.stubText = "8"
            b.bossDebuff.expires = nil
            b.bossDebuff.timer:SetText("8")
            b.bossDebuff.count:SetText("2")
            b.bossDebuff.tooltipTitle = Tr["Cursed Agony"]
            b.bossDebuff.tooltipDesc = Tr["Critical encounter mechanic. Inflicts heavy shadow damage every 2 sec."]
            b.bossDebuff:Show()
        else
            b.bossDebuff:Hide()
        end
    end

    -- Debuffs stub (an enemy with your damage over time on it, a member hurt)
    if b.mineWidgets then
        local n = want.mine and Shows(b, "mine") and math.min(want.mine, ns.RowMax(b, "mine")) or 0
        for k, btn in ipairs(b.mineWidgets) do
            if k <= n then
                btn.icon:SetTexture("Interface\\Icons\\" .. MINE_ICONS[k])
                btn.count:SetText("")
                btn.stubText, btn.expires = STUB_TIMES[k], nil
                btn.tooltipTitle = format(Tr["Debuff %d"], k)
                btn.tooltipDesc = Tr["Simulated"]
            end
            btn:SetShown(k <= n)
        end
    end
end

local function IsTimeless(unit, aura)
    if not aura then return false end
    if Auras and Auras.DoesAuraHaveExpirationTime and not ns.IsSecret(aura.auraInstanceID) then
        local ok, timed = pcall(Auras.DoesAuraHaveExpirationTime, unit, aura.auraInstanceID)
        if ok and not ns.IsSecret(timed) and timed ~= nil then
            return not timed
        end
    end
    local exp = aura.expirationTime
    local dur = aura.duration
    if not ns.IsSecret(exp) and not ns.IsSecret(dur) then
        if (exp == nil or exp == 0) and (dur == nil or dur == 0) then
            return true
        end
    end
    return false
end

-- One aura by index, or nil past the last. The client can refuse the read
-- outright: an aura it holds secret is an error to addon code, not a secret
-- value (C_UnitAuras' RequiresUnitAuraAccess). It does so inside a secure
-- call such as TargetUnit (a key bound to Target self), whose
-- PLAYER_TARGET_CHANGED reaches this before the call returns. A refused read
-- ends its list as if the list had, and is marked: the frame scans again once
-- the call is over (UpdateUnitAuras).
-- In combat the client may also hand back a secret in place of the aura,
-- whose fields cannot be read: that ends the list the same way.
local refused = false
local function Read(unit, i, filter)
    local ok, aura = pcall(Auras.GetAuraDataByIndex, unit, i, filter)
    if ok and not ns.IsSecret(aura) then return aura end
    refused = true
    return nil
end

-- A row's auras by filter, at most max, less those skip(aura) turns away:
-- a list of { aura, index }, and the filter read. Read by index, as the
-- tooltips want; where that is refused in combat, the client's whole list
-- (GetUnitAuras, which holds there; no index: the tooltip goes by the
-- aura's instance); where that is too, the player's own of them (the
-- client answers "|PLAYER" where it refuses all; strips/auras.lua). nil
-- when nothing could be read: the row keeps what it shows until it can.
local function List(unit, filter, max, skip)
    local out, broken = {}, false
    local i = 1
    while #out < max and i <= 40 do
        local ok, aura = pcall(Auras.GetAuraDataByIndex, unit, i, filter)
        if not ok or ns.IsSecret(aura) then broken = true; break end
        if not aura then break end
        if not (skip and skip(aura)) then out[#out + 1] = { aura, i } end
        i = i + 1
    end
    if not broken then return out, filter end
    if Auras.GetUnitAuras then
        local ok, all = pcall(Auras.GetUnitAuras, unit, filter)
        if ok and type(all) == "table" and not ns.IsSecret(all) then
            out = {}
            for _, aura in ipairs(all) do
                if #out >= max then break end
                if not ns.IsSecret(aura) and not (skip and skip(aura)) then out[#out + 1] = { aura } end
            end
            return out, filter
        end
    end
    if not filter:find("|PLAYER", 1, true) then return List(unit, filter .. "|PLAYER", max, skip) end
    return nil
end

-- A cooldown's spiral from its aura's duration object, for times that are
-- secret: SetCooldown takes no secret from an addon, the object it may.
-- Cleared, and left so where the client has neither call (or no aura).
local function Spiral(cd, unit, id)
    cd:Clear()
    local ok, dur = pcall(Auras and Auras.GetAuraDuration, unit, id)
    if ok then pcall(cd.SetCooldownFromDurationObject, cd, dur) end
end

-- ------------------------------------------------------------ live rows
-- A row of a real unit is Blizzard's aura container (Blizzard_AuraContainer,
-- whose template is made for addons to create): the client fills it, in
-- combat too, where this addon may read no aura at all (2026-11-13, measured
-- by /mdlui probe: every read refused, "Auras cannot be accessed when secret
-- while tainted"). The row's own icons stay, hidden, as the place the row is
-- laid at (its own code's, the editor's): the container copies their first
-- icon's corner, their way, their gap and where they wrap. The preview's
-- auras are still those icons. A client with no such container (no
-- template) keeps reading the auras itself.
local LIVE = "CustomAuraContainerTemplate"

-- An icon of a live row, as RowIcon draws one: an inked square, the aura's
-- icon, its spiral, its stacks. Its size is the row's (live.size).
local function LiveIcon(row)
    return function(btn)
        btn:SetSize(row.liveSize or ICON, row.liveSize or ICON)
        local border = btn:CreateTexture(nil, "BACKGROUND")
        border:SetAllPoints()
        border:SetColorTexture(unpack(ns.colors.ink))
        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        btn:SetIcon(icon)
        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetAllPoints(icon)
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        btn:SetDurationCooldown(cd)
        local count = ns.UnitText(btn, 9)
        count:SetTextColor(1, 1, 1)
        btn:SetApplicationCount(count)
        -- (2026-11-30) its look: the time is the client's (BindTime), as
        -- the container's times are secret in combat
        btn.live, btn.cooldown, btn.count, btn.lookRow = true, cd, count, row
        btn.timer = ns.UnitText(cd, 10)
        StyleIcon(btn, "row")
        -- (2026-11-22) your own buffs: a right click takes it off, as the
        -- side panel's Auras tab does (the client's, so in combat too)
        if row.cancels then pcall(btn.SetCancelAuraButtons, btn, "RightButtonUp") end
        LiveStacks(btn)
    end
end

-- The row's container, made the first time a real unit shows it: false
-- where the client cannot make one (the row reads the auras itself).
local function MakeLive(row)
    local first = row[1]
    if not first then return false end
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, first:GetParent(), LIVE)
    if not ok or not c then return false end
    c:SetFrameLevel(first:GetFrameLevel())
    local made = pcall(c.AddAuraGroup, c, "row", "HELPFUL", { maxFrameCount = 0, initializeFrame = LiveIcon(row) })
    if not made then
        c:Hide()
        return false
    end
    c:Hide()
    -- (its icons cancel a buff on a right click, or not, as made)
    row.liveState = { cancels = row.cancels }
    -- (by the size its icons are made at: one a size, kept for its return)
    row.liveAt = row.liveAt or {}
    row.liveAt[row.liveSize] = { c, row.liveState }
    return c
end

-- Where icon i sits from the first, as its own anchors say: hung from the
-- first, or from the same point of the same frame (nil: neither).
local function From(icon, first)
    local p, to, rp, x, y = icon:GetPoint(1)
    if to == first then return x or 0, y or 0 end
    local p1, to1, rp1, x1, y1 = first:GetPoint(1)
    if to ~= nil and to == to1 and p == p1 and rp == rp1 then return (x or 0) - (x1 or 0), (y or 0) - (y1 or 0) end
end

local function Sign(v) return v < 0 and -1 or 1 end

-- The row's flow, read off its icons: the axis, the way along it (dx, dy),
-- the way a new line goes (wrap), the icons on a line, the step.
local function Flow(row)
    local first = row[1]
    local size = first:GetWidth() or ICON
    local dx, dy, step = 1, 0, size + GAP
    local x2, y2
    if row[2] then x2, y2 = From(row[2], first) end
    if x2 and (x2 ~= 0 or y2 ~= 0) then
        if math.abs(x2) >= math.abs(y2) then dx, dy, step = Sign(x2), 0, math.abs(x2)
        else dx, dy, step = 0, Sign(y2), math.abs(y2) end
    end
    local cols, wrap = #row, nil
    for i = 3, #row do
        local x, y = From(row[i], first)
        if not x then break end
        local across = dx ~= 0 and y or x
        if math.abs(across) > 0.5 then
            cols, wrap = i - 1, Sign(across)
            break
        end
    end
    return { size = size, gap = math.max(0, step - size), dx = dx, dy = dy, cols = cols, wrap = wrap }
end

-- The container laid as the icons are: its corner on the first icon's,
-- growing their way, a line as long as theirs.
local function Lay(c, row)
    local f = Flow(row)
    local horizontal = f.dx ~= 0
    local h, v
    if horizontal then
        h, v = f.dx, f.wrap or -1
    else
        h, v = f.wrap or 1, f.dy
    end
    local corner = (v > 0 and "BOTTOM" or "TOP") .. (h > 0 and "LEFT" or "RIGHT")
    local key = table.concat({ corner, f.size, f.gap, horizontal and "h" or "v", h, v, f.cols }, " ")
    local st = row.liveState
    if st.lay == key then return end
    st.lay, st.size = key, f.size
    row.liveSize = f.size
    c:ClearAllPoints()
    c:SetPoint(corner, row[1], corner, 0, 0)
    local Axis, Way = AnchorUtil and AnchorUtil.FlowLayoutAxis, AnchorUtil and AnchorUtil.FlowDirection
    if Axis and Way then
        c:SetFlowLayoutAxis(horizontal and Axis.Horizontal or Axis.Vertical)
        c:SetFlowLayoutGrowthDirection(h > 0 and Way.Right or Way.Left, v > 0 and Way.Up or Way.Down)
    end
    c:SetFlowLayoutAnchorPoint(corner)
    c:SetFlowLayoutMaximumLineSize(f.cols * f.size + (f.cols - 1) * f.gap + 0.5)
    c:SetAuraGroupLayout("row", { elementSpacing = f.gap, lineSpacing = f.gap,
        elementWidth = f.size, elementHeight = f.size })
end

-- A real unit's row: its container, shown (on) with the auras of filter,
-- at most max, the timeless left out (timeless). false where the row has
-- no container, so reads them itself.
-- (2026-12-10, the user's: the boss's debuff on the tanks, in a fight) the
-- boss aura where this addon may not read: one icon on the client's
-- container, the debuffs the game calls a boss's or the unit's role's
-- (isBossOrRoleAura: DandersFrames' and CoTankAuras' way, the game testing
-- each). Made out of combat only, a container a size (its icons keep the
-- size they are made at); refused, said once, and the last seen held instead.
local BOSS_CANDIDATES = { isBossOrRoleAura = true }
local bossRefusalSaid = false
local function LiveBoss(w)
    local size = math.floor((w:GetWidth() or 20) + 0.5)
    w.liveBossAt = w.liveBossAt or {}
    local c = w.liveBossAt[size]
    if c ~= nil then return c end
    if InCombatLockdown() then return nil end
    local ok, made = pcall(CreateFrame, "AuraContainer", nil, w:GetParent(), LIVE)
    if not ok or not made then
        w.liveBossAt[size] = false
        return false
    end
    c = made
    c:SetFrameLevel(w:GetFrameLevel())
    c:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
    if c.SetFlowLayoutAnchorPoint then c:SetFlowLayoutAnchorPoint("TOPLEFT") end
    local added, err = pcall(c.AddAuraGroup, c, "boss", "HARMFUL", {
        maxFrameCount = 1,
        candidateFilters = BOSS_CANDIDATES,
        layout = { elementWidth = size, elementHeight = size },
        initializeFrame = function(btn)
            btn:SetSize(size, size)
            local rim = btn:CreateTexture(nil, "BACKGROUND")
            rim:SetAllPoints()
            rim:SetColorTexture(0.90, 0.15, 0.15, 1)
            local ink = btn:CreateTexture(nil, "BACKGROUND", nil, 1)
            ink:SetPoint("TOPLEFT", 1, -1)
            ink:SetPoint("BOTTOMRIGHT", -1, 1)
            ink:SetColorTexture(unpack(ns.colors.ink))
            local icon = btn:CreateTexture(nil, "ARTWORK")
            icon:SetPoint("TOPLEFT", 1.5, -1.5)
            icon:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            btn:SetIcon(icon)
            local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
            cd:SetAllPoints(icon)
            if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
            btn:SetDurationCooldown(cd)
            local count = ns.UnitText(btn, 10)
            count:SetTextColor(1, 1, 1)
            btn:SetApplicationCount(count)
            -- its look as the boss icon's, placed as the frame's editor has it
            btn.live, btn.cooldown, btn.count, btn.lookRow = true, cd, count, w
            btn.timer = ns.UnitText(cd, 10)
            StyleIcon(btn, "boss")
            LiveStacks(btn)
        end,
    })
    c:Hide()
    if not added then
        w.liveBossAt[size] = false
        if not bossRefusalSaid then
            bossRefusalSaid = true
            print("|cffe0b84aMedalUI|r the game refused the boss-aura filter (" .. tostring(err)
                .. "); boss auras show from out of combat only.")
        end
        return false
    end
    w.liveBossAt[size] = c
    w.liveBossState = {}
    return c
end

-- The boss icon's containers all hidden, or all but c.
local function HideLiveBoss(w, c)
    for _, other in pairs(w and w.liveBossAt or {}) do
        if other and other ~= c then other:Hide() end
    end
end

local function Live(b, row, on, filter, max, timeless)
    -- (2026-11-22) the player's buffs cancel on a right click (the
    -- Player · Target buffs' Right-click to cancel): a row whose frame is
    -- the player's for good (the console's, the party frames' own). Set
    -- before its icons are made; a change, on those made, out of combat
    -- (the client's buttons take their clicks then), else at the next pass
    local cancels = b.unit == "player" and row == b.buffWidgets and ns.BuffsCancel()
    local size = row[1] and row[1]:GetWidth() or ICON
    if row.live == nil then
        row.liveSize = size
        row.cancels = cancels
        row.live = MakeLive(row)
    elseif row.live and row.cancels ~= cancels and not InCombatLockdown() then
        row.cancels = cancels
        local okN, n = pcall(row.live.GetAuraGroupFrameCount, row.live, "row")
        for i = 1, (okN and not ns.IsSecret(n) and n) or 0 do
            local okF, btn = pcall(row.live.GetAuraGroupFrame, row.live, "row", i)
            if okF and btn then pcall(btn.SetCancelAuraButtons, btn, cancels and "RightButtonUp" or nil) end
        end
        row.liveState.cancels = cancels
    end
    local c = row.live
    if not c then return false end
    -- The icons are made at the row's size, and keep it: a container's
    -- frames are the client's, resized by no one after (2026-11-23: the
    -- target's debuffs drawn at 15 px a 40 px step apart, once the editor's
    -- size came after them; in combat, and wherever the client keeps their
    -- count secret, the old resize never ran). A new size, the container
    -- whose icons are made at it (made the first time); the old one hidden
    -- and emptied, kept for its size's return: an editor's size stepped up
    -- and down makes one a size, no more.
    if row.liveState.size and row.liveState.size ~= size then
        -- (one kept from before the buffs' right click changed is not
        -- reused: its icons click as they were made)
        local kept = row.liveAt[size]
        if kept and kept[2].cancels ~= row.cancels then kept = nil end
        local made
        row.liveSize = size
        if kept then
            made, row.liveState = kept[1], kept[2]
            pcall(made.SetAuraGroupEnabled, made, "row", true)
        else
            made = MakeLive(row)
        end
        if made then
            c:Hide()
            pcall(c.SetAuraGroupEnabled, c, "row", false)
            row.live, c = made, made
        end
    end
    for _, btn in ipairs(row) do btn:Hide() end
    local st = row.liveState
    st.shown = on and true or false
    if not on then
        c:Hide()
        return true
    end
    if st.unit ~= b.unit then
        c:SetUnit(b.unit)
        st.unit = b.unit
    end
    Lay(c, row)
    if st.filter ~= filter then
        c:SetAuraGroupFilterString("row", filter)
        st.filter = filter
    end
    if st.max ~= max then
        c:SetAuraGroupMaxFrameCount("row", max)
        st.max = max
    end
    if st.timeless ~= timeless then
        -- (any longest duration leaves out the auras with none)
        c:SetAuraGroupCandidateFilters("row", timeless and { maxDuration = math.huge } or nil)
        st.timeless = timeless
    end
    -- read again: the container hears the unit's aura events, not what
    -- else scans the frame (a unit come or changed, its frame shown again)
    c:UpdateAllAuras()
    c:Show()
    return true
end

-- ------------------------------------------------------------ the live dispel glow
-- In combat the client refuses this addon every aura read (2026-11-13), so
-- the dispel glow went dark there (2026-11-15: poison and curse glows not
-- updating in combat, aggro still did). There it is drawn by a container of
-- the client's instead: one aura frame the unit frame's size, holding the
-- first debuff the player can dispel (LIVE_GLOW_FILTER), its edges coloured
-- by the client from that debuff's type through the glow's colours; a type
-- not glowing (switched off, or one the player does not dispel) is clear
-- in that map. Nothing reads it back: its frame's every state is secret.
-- Out of combat the glow is read here as before, which also knows which
-- type comes first when several are on.
local LIVE_GLOW_FILTER = "HARMFUL|RAID_PLAYER_DISPELLABLE"

-- The colours the client paints the edges with, by dispel type.
local function GlowColours(alpha)
    local map = {}
    if not CreateColor then return map end
    for _, t in ipairs(DISPEL_PRIORITY) do
        local r, g, bl = DispelColor(t)
        map[t] = CreateColor(r, g, bl, Glows(t) and (alpha or 0.85) or 0)
    end
    map.None = CreateColor(0, 0, 0, 0)
    return map
end
-- The swell's and sweep's: white (their own light, unchanged), gone for a
-- type that does not glow, as the tint under them is.
local function WaveColours()
    local map = {}
    if not CreateColor then return map end
    for _, t in ipairs(DISPEL_PRIORITY) do map[t] = CreateColor(1, 1, 1, Glows(t) and 1 or 0) end
    map.None = CreateColor(0, 0, 0, 0)
    return map
end

-- Each edge handed to the client, with the colours as they are now. The
-- client shows what it is handed while the aura is on, whatever this addon
-- hid, so the 45-degree cut goes only where the frame's own glow traces it
-- (ns.ShapeDispelGlows): handed to it on a Reticule's or the party frames'
-- rectangle, it drew the medallion's cut there (2026-11-16).
--
-- What this addon made on the client's aura frame is the client's in combat
-- too: a Hide on it raises ("calling 'Hide' on bad self", 2026-11-21: the
-- health's tint redressed as a spell was learned mid-fight). Its
-- IsForbidden says false all the while (a reload in combat, the same day),
-- so nothing asks first: in combat a piece is left as it is, and out of it
-- the call is tried. The client is still handed the colours at once; a
-- piece left, or refused, waits for the next combat end, where the glows
-- are dressed again.
local RedressLiveGlows
local redressWaits
local function ShowPiece(r, on)
    if not InCombatLockdown() and pcall(r.SetShown, r, on and true or false) then return true end
    redressWaits = true
end
ns.On("PLAYER_REGEN_ENABLED", function()
    if not redressWaits then return end
    redressWaits = nil
    RedressLiveGlows()
end)

local function DressLiveGlow(lg)
    local btn = lg.btn
    if not btn then return end
    local STYLE = Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    if btn.ClearDispelTypeTextures then pcall(btn.ClearDispelTypeTextures, btn) end
    -- the cut only where the frame's own glow traces it (ShapeDispelGlows)
    if lg.cut then ShowPiece(lg.cut, lg.cutShown) end
    -- the health's tint instead: one texture over the bar's fill, the client
    -- colouring it; above the bar (the client's frame is), so lighter
    if lg.tint then ShowPiece(lg.tint, false) end
    -- the swell and sweep over it (DispelWaves): their frame shown with the
    -- tint, each texture the client's to show by type, as the tint is
    if lg.waves then
        -- (2026-12-09) whether it shows is kept here, never asked: on the
        -- client's frame the answer is a secret after a reload in combat
        if lg.wavesOn ~= Tinted() and ShowPiece(lg.waves, Tinted()) then lg.wavesOn = Tinted() end
        ShowPiece(lg.waves.swell, false)
        ShowPiece(lg.waves.sweep, false)
    end
    if lg.tint and Tinted() then
        for _, e in ipairs(lg.edges) do ShowPiece(e, false) end
        pcall(btn.AddDispelTypeTexture, btn, lg.tint, { style = STYLE and STYLE.PreserveAsset,
            showWhenHarmful = true, customDispelColorMap = GlowColours(LIVE_TINT_ALPHA) })
        if lg.waves then
            local white = WaveColours()
            for _, r in ipairs({ lg.waves.swell, lg.waves.sweep }) do
                pcall(btn.AddDispelTypeTexture, btn, r, { style = STYLE and STYLE.PreserveAsset,
                    showWhenHarmful = true, customDispelColorMap = white })
            end
        end
        return
    end
    local colours = GlowColours()
    for _, e in ipairs(lg.edges) do
        if e ~= lg.cut or lg.cutShown then
            pcall(btn.AddDispelTypeTexture, btn, e, { style = STYLE and STYLE.PreserveAsset, showWhenHarmful = true,
                customDispelColorMap = colours })
        end
    end
end

local liveGlows = {}        -- every live glow made, for a colour changed

-- The frame's live glow, made the first time it is wanted: false where the
-- client cannot make one. Over the frame's own glows (its aggro's too, which
-- cannot know it is there), pulsing as they do.
local function MakeLiveGlow(b)
    local own = b.dispelGlow
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, b, LIVE)
    if not ok or not c then return false end
    local lg = { container = c, edges = {} }
    c:SetFrameStrata(own:GetFrameStrata())
    c:SetFrameLevel(own:GetFrameLevel() + 1)
    c:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0)
    c:SetFlowLayoutAnchorPoint("TOPLEFT")
    local w, h = b:GetWidth(), b:GetHeight()
    local made = pcall(c.AddAuraGroup, c, "dispel", LIVE_GLOW_FILTER, {
        maxFrameCount = 1,
        layout = { elementWidth = w, elementHeight = h },
        initializeFrame = function(btn)
            btn:SetSize(w, h)
            lg.btn = btn
            lg.edges, lg.cut = GlowEdges(btn, h, own.side, own.window)
            lg.cutShown = lg.cut and own.cut and own.cut:IsShown() or false
            if lg.cut then lg.cut:SetShown(lg.cutShown) end
            if b.health then
                lg.tint = btn:CreateTexture(nil, "ARTWORK")
                lg.tint:SetTexture(ns.bar)
                lg.tint:SetAllPoints(b.health:GetStatusBarTexture())
                lg.tint:Hide()
                -- made as it is to be: shown later, in combat, it is refused
                lg.waves = ns.DispelWaves(btn, b.health:GetStatusBarTexture(), b.health)
                lg.waves:SetShown(Tinted())
                lg.wavesOn = Tinted()
            end
            DressLiveGlow(lg)
        end,
    })
    if not made then
        c:Hide()
        return false
    end
    lg.size = w .. "x" .. h
    c:Hide()
    local pulse = CreateFrame("Frame", nil, b)
    pulse:Hide()
    pulse:SetScript("OnUpdate", function(self, elapsed)
        self.at = (self.at or 0) + elapsed
        c:SetAlpha(lg.tinted and 1 or Pulse(self.at))
    end)
    lg.pulse = pulse
    liveGlows[#liveGlows + 1] = lg
    return lg
end

-- The live glow shown (on) or hidden.
local function LiveGlow(b, on)
    if not on then
        if b.liveGlow then
            b.liveGlow.container:Hide()
            b.liveGlow.pulse:Hide()
        end
        return
    end
    if b.liveGlow == nil then b.liveGlow = MakeLiveGlow(b) end
    local lg = b.liveGlow
    if not lg then return end
    local c = lg.container
    if lg.unit ~= b.unit then
        c:SetUnit(b.unit)
        lg.unit = b.unit
    end
    -- a frame laid out again at another size: the aura frame follows (out of
    -- combat: in it the client keeps its frames from this addon)
    local w, h = b:GetWidth(), b:GetHeight()
    if lg.size ~= w .. "x" .. h and not InCombatLockdown() then
        lg.size = w .. "x" .. h
        c:SetAuraGroupLayout("dispel", { elementWidth = w, elementHeight = h })
        if lg.btn then pcall(lg.btn.SetSize, lg.btn, w, h) end
        if lg.waves then pcall(lg.waves.Fit) end
    end
    c:UpdateAllAuras()
    c:Show()
    -- a glow pulses; the health's tint is held, its swell rolling (DispelWaves)
    lg.tinted = lg.tint and Tinted() and true or false
    lg.pulse:Show()
end

-- Both rows' containers hidden: the preview's icons, or nothing, instead.
local function HideLive(b)
    LiveGlow(b, false)
    for _, row in ipairs({ b.buffWidgets or false, b.mineWidgets or false }) do
        if row and row.live then
            row.live:Hide()
            row.liveState.shown = false
        end
    end
end
-- A unit's auras of filter, as a list: the client's (sorted by rule) where
-- it hands one over, else by index. Out of combat only: in it the client
-- raises (callers pcall).
function ns.ListAuras(unit, filter, rule)
    local CUA = C_UnitAuras
    if CUA and CUA.GetUnitAuras then return CUA.GetUnitAuras(unit, filter, nil, rule) or {} end
    local list = {}
    for i = 1, 40 do
        local a = CUA and CUA.GetAuraDataByIndex and CUA.GetAuraDataByIndex(unit, i, filter)
        if not a then break end
        list[i] = a
    end
    return list
end

-- What a live row shows, for the editor's copy of its frame: the icons of
-- the auras its container lists, read here out of combat (the container's
-- own frames answer nothing, not even whether they are shown: a secret),
-- in the client's default order, all of them (the canvas stops the copy's
-- row at its Max); nil where the row is not live, is hidden, or it is combat.
function ns.LiveIcons(row)
    local st = row and row.live and row.liveState
    if not st or not st.shown or not st.unit or InCombatLockdown() then return nil end
    local SORT = Enum and Enum.UnitAuraSortRule
    local ok, out = pcall(function()
        local list = {}
        for _, a in ipairs(ns.ListAuras(st.unit, st.filter, SORT and SORT.Default)) do
            if not (st.timeless and a.duration == 0) then list[#list + 1] = a.icon end
        end
        return list
    end)
    return ok and out or nil
end

-- Live aura scanning for active units
local function ScanUnitAuras(b)
    local unit = b.unit
    local isAlly = unit == "player" or (UnitIsFriend and UnitIsFriend("player", unit))

    -- 1. Dispel Glow: read here where the client lets this addon, else the
    -- client's (LiveGlow)
    local bestDispel, unread = nil, false
    local glowing = isAlly and b.dispelGlow and Shows(b, "glow")
    if glowing and Auras and Auras.GetAuraDataByIndex then
        local i = 1
        while true do
            local aura = Read(unit, i, "HARMFUL")
            if not aura then break end
            local d = aura.dispelName
            if ns.IsSecret(d) then unread = true end
            if d and not ns.IsSecret(d) and Glows(d) then
                if not bestDispel then
                    bestDispel = d
                else
                    for _, p in ipairs(DISPEL_PRIORITY) do
                        if p == d then bestDispel = d; break
                        elseif p == bestDispel then break end
                    end
                end
            end
            i = i + 1
        end
    end
    -- (in combat every read is refused; where the client hands a debuff's
    -- type over as a secret, it is unread. Only the reads above have run:
    -- none while the frame does not glow)
    local live = (refused or unread) and true or false
    if b.dispelGlow then ShowDispel(b, bestDispel) end
    LiveGlow(b, live)

    -- 2. Crowd Control (CC)
    local ccAura, ccIndex = nil, nil
    if b.ccWidget and Shows(b, "cc") then
        if unit == "player" and LossOfControl and LossOfControl.GetActiveLossOfControlDataCount then
            local count = LossOfControl.GetActiveLossOfControlDataCount()
            if count and count > 0 then
                local loc = LossOfControl.GetActiveLossOfControlData(1)
                if loc and loc.iconTexture then
                    -- its times are secret in combat: no sum of them then
                    -- (the spiral comes from its aura's duration instead)
                    local start, duration = loc.startTime, loc.duration
                    local open = not ns.IsSecret(start) and not ns.IsSecret(duration)
                    ccAura = {
                        icon = loc.iconTexture,
                        duration = duration,
                        expirationTime = open and start and duration and (start + duration) or nil,
                        auraInstanceID = loc.auraInstanceID,
                    }
                end
            end
        end
        if not ccAura and Auras and Auras.GetAuraDataByIndex then
            local i = 1
            while true do
                local aura = Read(unit, i, "HARMFUL")
                if not aura then break end
                if IsCCAura(aura) then
                    ccAura, ccIndex = aura, i
                    break
                end
                i = i + 1
            end
        end
    end
    if b.ccWidget then
        if ccAura then
            b.ccWidget.icon:SetTexture(ccAura.icon)
            -- (the loss of control's: by its instance, when it has one)
            Holds(b.ccWidget, unit, ccAura, "HARMFUL", ccIndex)
            b.ccWidget.stubText = nil
            if ccAura.duration and ccAura.expirationTime and not ns.IsSecret(ccAura.duration)
                and ccAura.duration > 0 then
                b.ccWidget.cooldown:SetCooldown(ccAura.expirationTime - ccAura.duration, ccAura.duration)
                b.ccWidget.expires = ccAura.expirationTime
            else
                b.ccWidget.expires = nil
                b.ccWidget.timer:SetText("")
                Spiral(b.ccWidget.cooldown, unit, ccAura.auraInstanceID)
            end
            b.ccWidget:Show()
        else
            b.ccWidget:Hide()
        end
    end

    -- 3. Buffs: yours, or all (the row's From); an enemy's all, whatever
    -- From says, as you cast none on it (the player and the target share
    -- one From); not the timeless ones on the player frame
    local buffFilter = (ns.RowFrom(b, "buffs") == "all" or UnitCanAttack("player", unit)) and "HELPFUL"
        or "HELPFUL|PLAYER"
    local liveBuffs = b.buffWidgets and Live(b, b.buffWidgets, Shows(b, "buffs"), buffFilter,
        ns.RowMax(b, "buffs"), unit == "player")
    if b.buffWidgets and not liveBuffs then
        local list, filter
        if Shows(b, "buffs") and Auras and Auras.GetAuraDataByIndex then
            -- (not the timeless ones on the player frame)
            list, filter = List(unit, buffFilter, ns.RowMax(b, "buffs"),
                unit == "player" and function(aura) return IsTimeless(unit, aura) end)
            if not list then refused = true end
        else
            list = {}
        end
        if list then
            for _, btn in ipairs(b.buffWidgets) do btn:Hide() end
            for k, got in ipairs(list) do
                local aura, btn = got[1], b.buffWidgets[k]
                Holds(btn, unit, aura, filter, got[2])
                btn.icon:SetTexture(aura.icon)
                local n = aura.applications
                btn.count:SetText((n and not ns.IsSecret(n) and n > 1) and tostring(n) or "")
                btn.stubText, btn.expires = nil, nil
                if aura.duration and aura.expirationTime and not ns.IsSecret(aura.duration)
                    and not ns.IsSecret(aura.expirationTime) and aura.duration > 0 then
                    btn.cooldown:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
                    btn.expires = aura.expirationTime
                end
                btn:Show()
            end
        end
    end

    -- 4. Boss Debuffs (shares the center threat slot with CC; P0 is CC, P1 is Boss Debuff)
    local bossAura, bossIndex, bossBlind = nil, nil, false
    if b.bossDebuff and Shows(b, "boss") and not ccAura and Auras and Auras.GetAuraDataByIndex then
        local i = 1
        while true do
            local ok, aura = pcall(Auras.GetAuraDataByIndex, unit, i, "HARMFUL")
            if not ok or ns.IsSecret(aura) then
                refused, bossBlind = true, true
                break
            end
            if not aura then break end
            if ns.IsSecret(aura.isBossAura) then bossBlind = true
            elseif aura.isBossAura then
                bossAura, bossIndex = aura, i
                break
            end
            i = i + 1
        end
    end
    -- (made while it can be, out of combat; shown where the reads failed)
    local liveBoss = b.bossDebuff and Shows(b, "boss") and LiveBoss(b.bossDebuff) or nil
    if liveBoss and bossBlind and not ccAura then
        -- the client's: it reads what this addon may not
        b.bossDebuff.held = nil
        b.bossDebuff:Hide()
        HideLiveBoss(b.bossDebuff, liveBoss)
        local st = b.bossDebuff.liveBossState
        if st[liveBoss] ~= unit then
            liveBoss:SetUnit(unit)
            st[liveBoss] = unit
        end
        liveBoss:UpdateAllAuras()
        liveBoss:Show()
    elseif b.bossDebuff then
        HideLiveBoss(b.bossDebuff)
    end
    if b.bossDebuff and liveBoss and bossBlind and not ccAura then -- luacheck: ignore 542
        -- (shown by the client's above)
    elseif b.bossDebuff then
        -- (2026-12-10, the user's: no boss debuff on the tanks in a fight)
        -- where the client's container could not be had: what showed stays
        -- through the refused reads, till its time is up (its expiry, when
        -- known) or the fight ends (PLAYER_REGEN_ENABLED scans again)
        local held = bossBlind and not bossAura and not ccAura and b.bossDebuff:IsShown()
            and not (b.bossDebuff.expires and b.bossDebuff.expires <= GetTime())
        if held then
            b.bossDebuff.held = true
        elseif bossAura and not ccAura then
            b.bossDebuff.held = nil
            Holds(b.bossDebuff, unit, bossAura, "HARMFUL", bossIndex)
            b.bossDebuff.icon:SetTexture(bossAura.icon)
            b.bossDebuff.stubText = nil
            local n = bossAura.applications
            b.bossDebuff.count:SetText((n and not ns.IsSecret(n) and n > 1) and tostring(n) or "")
            Stacked(b.bossDebuff, n)
            if bossAura.duration and bossAura.expirationTime and not ns.IsSecret(bossAura.duration)
                and bossAura.duration > 0 then
                b.bossDebuff.cooldown:SetCooldown(bossAura.expirationTime - bossAura.duration, bossAura.duration)
                b.bossDebuff.expires = bossAura.expirationTime
            else
                b.bossDebuff.expires = nil
                b.bossDebuff.timer:SetText("")
            end
            b.bossDebuff:Show()
        else
            b.bossDebuff.held = nil
            b.bossDebuff:Hide()
        end
    end

    -- 5. Debuffs: yours (on an enemy), or all (the row's From)
    if b.mineWidgets and not Live(b, b.mineWidgets, Shows(b, "mine"),
        ns.RowFrom(b, "mine") == "all" and "HARMFUL" or "HARMFUL|PLAYER", ns.RowMax(b, "mine"), false) then
        local list, filter
        if Shows(b, "mine") and Auras and Auras.GetAuraDataByIndex then
            list, filter = List(unit, ns.RowFrom(b, "mine") == "all" and "HARMFUL" or "HARMFUL|PLAYER",
                ns.RowMax(b, "mine"))
            if not list then refused = true end
        else
            list = {}
        end
        if list then
            for n, got in ipairs(list) do
                local aura, btn = got[1], b.mineWidgets[n]
                Holds(btn, unit, aura, filter, got[2])
                btn.icon:SetTexture(aura.icon)
                local stacks = aura.applications
                btn.count:SetText((stacks and not ns.IsSecret(stacks) and stacks > 1) and tostring(stacks) or "")
                Stacked(btn, stacks)
                btn.stubText, btn.expires = nil, nil
                if aura.duration and aura.expirationTime and not ns.IsSecret(aura.duration)
                    and not ns.IsSecret(aura.expirationTime) and aura.duration > 0 then
                    btn.cooldown:SetCooldown(aura.expirationTime - aura.duration, aura.duration)
                    btn.expires = aura.expirationTime
                end
            end
            for k, btn in ipairs(b.mineWidgets) do btn:SetShown(k <= #list) end
        end
    end
end

-- The aggro glow: the unit is tanking something (a threat situation of 2
-- or more), and the border is not the dispel glow's. Not in the preview
-- (the editor's canvas shows it); where the game keeps the level secret,
-- the client decides through the glow's gauge (ThreatGlow).
local function UpdateThreat(b)
    local g = b.threatGlow
    if not g then return end
    local show = false
    -- (2026-12-11) a band (group cells) shows beside the dispel glow, which
    -- has the border; a glow (the player's and target's frames) shares it
    local beside = g.band or not (b.dispelGlow and b.dispelGlow:IsShown())
    -- (2026-12-11, pick A) the player's frame shows its threat as the crest
    -- (console/frame.lua), not this border too
    if ns.units and b == ns.units.player then beside = false end
    if Shows(b, "threat") and UnitExists(b.unit) and beside then
        local s = UnitThreatSituation and UnitThreatSituation(b.unit)
        if ns.IsSecret(s) then
            -- the client's answer: the gauge's fill is where the glow shows
            show = true
            if g.gauge then g.gauge:SetValue(s) end
        else
            show = s ~= nil and s >= 2
            if g.gauge then g.gauge:SetValue(2) end
        end
    end
    if show then g:SetGlowColor(ns.HexColor(ns.db.threatColor)) end
    g:SetShown(show)
end

-- Every aura piece a frame has, hidden.
local function HideAuras(b)
    if b.dispelGlow then b.dispelGlow:Hide() end
    Tint(b, nil)
    if b.threatGlow then b.threatGlow:Hide() end
    if b.ccWidget then b.ccWidget:Hide() end
    if b.bossDebuff then
        b.bossDebuff:Hide()
        HideLiveBoss(b.bossDebuff)
    end
    for _, btn in ipairs(b.buffWidgets or {}) do btn:Hide() end
    for _, btn in ipairs(b.mineWidgets or {}) do btn:Hide() end
    HideLive(b)
end

-- What /mdlui probe reports per unit: aura events heard (in combat of
-- them), scans run, the last error a scan raised and when.
local probe = {}
for _, u in ipairs({ "player", "target" }) do probe[u] = { events = 0, fighting = 0, scans = 0 } end

local UpdateUnitAuras
-- retry: the scan again after a refused read, which is not tried a third time
-- (the next aura event scans anyway)
function UpdateUnitAuras(b, retry)
    if not b then return end
    local unit = b.unit
    if not unit or (not UnitExists(unit) and not b.stub) then
        HideAuras(b)
        return
    end

    -- Ready checks and role checks hide buffs and debuffs while active
    if b.isChecking or (b.statusWidget and b.statusWidget:IsShown()) then
        HideAuras(b)
        return
    end

    if b.stub and not UnitExists(unit) then
        HideLive(b)
        ApplyStubAuras(b)
    else
        refused = false
        -- an error is kept for /mdlui probe, then reported as any other
        local ok, err = pcall(ScanUnitAuras, b)
        local seen = probe[unit]
        if seen then
            seen.scans = seen.scans + 1
            if not ok then seen.err, seen.errAt = tostring(err), InCombatLockdown() and "combat" or "out" end
        end
        if not ok then geterrorhandler()(err) end
        if refused and not retry and C_Timer and C_Timer.After then
            C_Timer.After(0, function() UpdateUnitAuras(b, true) end)
        end
    end
    UpdateThreat(b)
end
ns.UpdateUnitAuras = UpdateUnitAuras

-- The group frames' cells and the overhead's bosses that carry auras (ns.AttachAuras).
local carriers = {}

local function UpdateAllAuras()
    UpdatePlayerDispels()
    for _, b in pairs(ns.units or {}) do
        UpdateUnitAuras(b)
    end
    if ns.partyPlayer and ns.partyPlayer.inBox then
        UpdateUnitAuras(ns.partyPlayer)
    end
    for b in pairs(carriers) do UpdateUnitAuras(b) end
end
ns.UpdateAllAuras = UpdateAllAuras   -- the simulation panel's aura toggles (simulate.lua)

-- Debuffs: three icons (the editor's Max more), from point inward along
-- the health's edge (right to left from a right corner). from: whose, as
-- the row has it untouched (ns.RowFrom).
local function CreateMineWidgets(health, size, point, y, from)
    local buttons = { default = 3, from = from or "mine" }
    local dir = point:find("LEFT") and 1 or -1
    for i = 1, POOL do
        local btn = RowIcon(health, size)
        btn.lookRow = buttons
        btn:SetPoint(point, health, point, dir * (2 + (i - 1) * (size + 2)), y)
        buttons[i] = btn
    end
    return buttons
end

-- A console unit's (or the party frames' player's) debuffs: every one on
-- it, at the inner end level with its buffs (LayDebuffs).
local function CreateUnitDebuffs(health, side, isParty)
    local buttons = CreateMineWidgets(health, ICON, "CENTER", 0, "all")
    buttons.default, buttons.isParty, buttons.bySide = isParty and 3 or 4, isParty, true
    for _, btn in ipairs(buttons) do btn:SetFrameLevel(ns.levels.text + 1) end
    LayDebuffs(health, buttons, side)
    return buttons
end

-- Initialize widgets on each unit frame
for unit, b in pairs(ns.units or {}) do
    local window, side = unpack(ns.slots[unit])
    local isParty = window ~= "unit"

    b.dispelGlow = CreateDispelGlow(b, side, window)
    -- a party cell's aggro is the band; the player's and target's the glow
    b.threatGlow = isParty and ThreatBand(b) or ThreatGlow(b, side, window)
    b.ccWidget = CreateCCWidget(b.health, isParty and 24 or 32)
    b.buffWidgets = CreateBuffWidgets(b.health, side, isParty)
    b.mineWidgets = CreateUnitDebuffs(b.health, side, isParty)
    b.bossDebuff = CreateBossDebuffWidget(b.health, isParty and 24 or 32)
end
if ns.partyPlayer then
    local b = ns.partyPlayer
    b.auraKeys = PARTY_KEYS
    b.dispelGlow = CreateDispelGlow(b, -1)
    b.threatGlow = ThreatBand(b)
    b.ccWidget = CreateCCWidget(b.health, 24)
    b.buffWidgets = CreateBuffWidgets(b.health, -1, true)
    b.mineWidgets = CreateUnitDebuffs(b.health, -1, true)
    b.bossDebuff = CreateBossDebuffWidget(b.health, 24)
    b:HookScript("OnHide", HideAuras)
end

-- In a battleground, the raid's cells answer to the Battleground tab.
local RAID_KEYS = { glow = "raidGlow", threat = "raidThreat", cc = "raidCC", boss = "raidBoss", mine = "raidDebuffs",
    buffs = "raidBuffs", sweep = "raidSweep", stack = "raidStackAt" }
local BG_KEYS = { glow = "bgGlow", threat = "bgThreat", cc = "bgCC", mine = "bgDebuffs", buffs = "bgBuffs",
    sweep = "bgSweep", stack = "bgStackAt" }
function ns.InBattleground()
    local _, kind = IsInInstance()
    return kind == "pvp"
end
local function RaidKeys() return ns.InBattleground() and BG_KEYS or RAID_KEYS end
ns.RaidAuraKeys = RaidKeys

-- A group frame's cell, given its aura pieces and the options that rule them
-- (Unit Frames' tabs), by kind:
--   "raid": the dispel glow on the border; crowd control or a boss debuff
--           in the middle of the health (the draft's A, gen_cell_auras.py);
--           every debuff on it in the health's bottom right
--   "boss", "arena": your debuffs in the health's top right; on arena,
--           crowd control in the middle
function ns.AttachAuras(b, kind)
    local level = b:GetFrameLevel()
    local function Over(f, by) f:SetFrameLevel(level + by) end
    if kind == "raid" then
        b.auraKeys = RaidKeys
        b.dispelGlow = CreateDispelGlow(b, 1)
        Over(b.dispelGlow, 3)
        b.threatGlow = ThreatBand(b)
        b.ccWidget = CreateCCWidget(b.health, 20)
        Over(b.ccWidget, 4)
        b.bossDebuff = CreateBossDebuffWidget(b.health, 20)
        Over(b.bossDebuff, 4)
        b.mineWidgets = CreateMineWidgets(b.health, 12, "BOTTOMRIGHT", 2, "all")
        -- (2026-12-09, the user's: "player own buffs ... the same as party")
        -- the party's row: your buffs on the member, top left
        b.buffWidgets = CreateBuffWidgets(b.health, -1, true)
        for _, btn in ipairs(b.buffWidgets) do Over(btn, 4) end
    elseif kind == "arena" then
        b.auraKeys = { cc = "arenaCC", mine = "arenaMine", sweep = "arenaSweep" }
        b.ccWidget = CreateCCWidget(b.health, 20)
        Over(b.ccWidget, 4)
    elseif kind == "overhead" then
        -- (2026-11-27) an overhead cell's buffs and debuffs, the party's
        -- rows, shown only while it is off the overhead (b.mounted,
        -- console/overhead.lua): docked, it answers no to every kind
        local keys, none = { buffs = "undockedBuffs", mine = "undockedDebuffs" }, {}
        b.auraKeys = function() return b.mounted and keys or none end
        b.buffWidgets = CreateBuffWidgets(b.health, -1, true)
        b.mineWidgets = CreateUnitDebuffs(b.health, -1, true)
        for _, btn in ipairs(b.buffWidgets) do Over(btn, 4) end
    else
        b.auraKeys = { mine = "bossMine", sweep = "bossSweep" }
    end
    if kind == "boss" or kind == "arena" then
        b.mineWidgets = CreateMineWidgets(b.health, 14, "TOPRIGHT", -2)
    end
    for _, btn in ipairs(b.mineWidgets or {}) do Over(btn, 4) end
    -- a cell gone takes its auras with it; shown, its owner draws them again
    b:HookScript("OnHide", HideAuras)
    carriers[b] = true
end

-- The glow's cut follows the layout's. A cut is built shown, which is the
-- medallion's; the Reticule swaps its layout in after this file has run,
-- and ns.RelayoutUnits (called by ns.ApplyLightProfile) reshapes the glows.
function ns.ShapeDispelGlows()
    local cuts = ns.layout.cuts or {}
    for _, b in pairs(ns.units or {}) do
        -- a party button in the box is a plain rectangle (groups/party.lua)
        for _, g in ipairs({ b.dispelGlow, b.threatGlow }) do
            if g and g.cut then g.cut:SetShown(cuts[g.window] and not b.inBox and true or false) end
        end
        -- the live glow's too: what the client is handed (DressLiveGlow)
        local lg = b.liveGlow
        if lg and lg.cut then
            local on = b.dispelGlow.cut and b.dispelGlow.cut:IsShown() or false
            if lg.cutShown ~= on then
                lg.cutShown = on
                DressLiveGlow(lg)
            end
        end
    end
end

-- A listener per unit: RegisterUnitEvent keeps one unit list per frame
-- and event, each call replacing the last, so one frame registered unit
-- by unit heard party4 only (2026-11-13: the player's and target's rows
-- showed what the last full scan found, until an option scanned again).
local function OnAura(_, _, unit)
    local seen = probe[unit]
    if seen then
        seen.events = seen.events + 1
        if InCombatLockdown() then seen.fighting = seen.fighting + 1 end
    end
    if ns.units and ns.units[unit] then
        UpdateUnitAuras(ns.units[unit])
    end
    if unit == "player" and ns.partyPlayer and ns.partyPlayer.inBox then
        UpdateUnitAuras(ns.partyPlayer)
    end
end
for _, unit in ipairs({ "player", "target", "party1", "party2", "party3", "party4" }) do
    local events = CreateFrame("Frame")
    ns.RegisterUnitEvent(events, "UNIT_AURA", unit)
    events:SetScript("OnEvent", OnAura)
end
-- (2026-11-27) the overhead's pet and focus cells, off the overhead with
-- their rows (the target's target is told nothing: console/overhead.lua
-- asks again on a ticker)
local function OnCarrierAura(_, _, unit)
    for b in pairs(carriers) do
        if b.unit == unit then UpdateUnitAuras(b) end
    end
end
for _, unit in ipairs({ "pet", "focus" }) do
    local events = CreateFrame("Frame")
    ns.RegisterUnitEvent(events, "UNIT_AURA", unit)
    events:SetScript("OnEvent", OnCarrierAura)
end

-- A unit's aggro, wherever its frames are.
local threat = CreateFrame("Frame")
threat:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE")
threat:RegisterEvent("UNIT_THREAT_LIST_UPDATE")
threat:SetScript("OnEvent", function(_, _, unit)
    if not unit then return end
    if ns.units and ns.units[unit] then UpdateThreat(ns.units[unit]) end
    if unit == "player" and ns.partyPlayer and ns.partyPlayer.inBox then
        UpdateThreat(ns.partyPlayer)
    end
    -- (2026-12-11, the user's: "it's not showing all the time") a raid
    -- cell's unit is not always the one the event names (the game may name
    -- the member by another token), so every group cell is asked again,
    -- once a frame however many events come
    if not threat.queued and C_Timer and C_Timer.After then
        threat.queued = true
        C_Timer.After(0, function()
            threat.queued = nil
            for c in pairs(carriers) do
                if c.threatGlow and c.threatGlow.band and c.unit then UpdateThreat(c) end
            end
        end)
    end
    for b in pairs(carriers) do if b.unit == unit then UpdateThreat(b) end end
end)

local loc = CreateFrame("Frame")
loc:RegisterEvent("LOSS_OF_CONTROL_UPDATE")
loc:RegisterEvent("LOSS_OF_CONTROL_ADDED")
loc:SetScript("OnEvent", function()
    if ns.units and ns.units.player then
        UpdateUnitAuras(ns.units.player)
    end
    if ns.partyPlayer and ns.partyPlayer.inBox then
        UpdateUnitAuras(ns.partyPlayer)
    end
end)

UpdatePlayerDispels()
ns.On("PLAYER_SPECIALIZATION_CHANGED", UpdateAllAuras)
ns.On("SPELLS_CHANGED", UpdateAllAuras)
ns.On("GROUP_ROSTER_UPDATE", UpdateAllAuras)
ns.On("PLAYER_TARGET_CHANGED", function()
    if ns.units and ns.units.target then
        UpdateUnitAuras(ns.units.target)
    end
end)
ns.On("PLAYER_ENTERING_WORLD", UpdateAllAuras)
ns.On("ADDON_LOADED", UpdateAllAuras)

-- the glow passes to the client's as a fight starts, and back as it ends
ns.On("PLAYER_REGEN_DISABLED", UpdateAllAuras)
ns.On("PLAYER_REGEN_ENABLED", UpdateAllAuras)
-- a live glow's colours are handed to the client once: again as they change
function RedressLiveGlows()
    for _, lg in ipairs(liveGlows) do DressLiveGlow(lg) end
end
ns.On("SPELLS_CHANGED", RedressLiveGlows)
ns.OnSetting("auraGlow", UpdateAllAuras)
ns.OnSetting("auraCC", UpdateAllAuras)
ns.OnSetting("auraBuffs", UpdateAllAuras)
ns.OnSetting("auraBoss", UpdateAllAuras)
ns.OnSetting("auraThreat", UpdateAllAuras)
ns.OnSetting("threatColor", UpdateAllAuras)
ns.OnSetting("dispelStyle", RedressLiveGlows)
ns.OnSetting("dispelStyle", UpdateAllAuras)
for _, t in ipairs(DISPEL_PRIORITY) do
    ns.OnSetting("dispel" .. t, RedressLiveGlows)
    ns.OnSetting("dispelColor" .. t, RedressLiveGlows)
    ns.OnSetting("dispel" .. t, UpdateAllAuras)
    ns.OnSetting("dispelColor" .. t, UpdateAllAuras)
end
for _, key in ipairs({ "raidGlow", "raidCC", "raidBoss", "bgGlow", "bgCC", "bossMine", "arenaCC",
    "arenaMine", "partyGlow", "partyCC", "partyBuffs", "partyBoss",
    "partyThreat", "raidThreat", "bgThreat", "auraDebuffs", "partyDebuffs", "raidDebuffs",
    "bgDebuffs", "raidBuffs", "bgBuffs" }) do
    ns.OnSetting(key, UpdateAllAuras)
end
ns.OnSetting("simParty", UpdateAllAuras)

-- /mdlui probe: what the client hands this addon for the player's and the
-- target's auras, as it is now (in combat is the case it is for), printed
-- for a screenshot. Each read: whether it raised (ERR), handed back a
-- secret (SECRET), a table whose fields are secret (stable), or a table it
-- forbids reading (forbidden); then how many came back, and the first
-- one's icon, instance id and duration as plain or secret.
local function Kind(v)
    if ns.IsSecret(v) then return "SECRET" end
    if v == nil then return "nil" end
    if type(v) == "table" then
        if canaccesstable and not canaccesstable(v) then return "forbidden" end
        if issecrettable and issecrettable(v) then return "stable" end
    end
    return type(v)
end
local function Fields(aura)
    if type(aura) ~= "table" or ns.IsSecret(aura) or (canaccesstable and not canaccesstable(aura)) then return "" end
    return " icon=" .. Kind(aura.icon) .. " id=" .. Kind(aura.auraInstanceID) .. " dur=" .. Kind(aura.duration)
end
function ns.AuraProbe()
    local say = function(t) print("|cffe0b84aMedalUI auras|r " .. t) end
    say((InCombatLockdown() and "IN COMBAT" or "out of combat") .. ", client " .. tostring((select(4, GetBuildInfo()))))
    for _, unit in ipairs({ "player", "target" }) do
        local seen, b = probe[unit], ns.units and ns.units[unit]
        -- a row: its container's (the client's, its count unread), or
        -- how many of its own icons show
        local function Row(row)
            local live = row and row.live
            if live then return row.liveState.shown and "live" or "live, hidden" end
            local n = 0
            for _, btn in ipairs(row or {}) do if btn:IsShown() then n = n + 1 end end
            return tostring(n)
        end
        say(unit .. (UnitExists(unit) and "" or " (none)") .. ": events " .. seen.events .. " (combat " .. seen.fighting
            .. "), scans " .. seen.scans .. ", row buffs " .. Row(b and b.buffWidgets) .. " debuffs "
            .. Row(b and b.mineWidgets)
            .. (seen.err and (", last error (" .. seen.errAt .. "): " .. seen.err) or ", no error"))
        if UnitExists(unit) then
            for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
                local ok, a = pcall(Auras.GetAuraDataByIndex, unit, 1, filter)
                local line = filter .. " index: " .. (ok and (Kind(a) .. Fields(a)) or ("ERR " .. tostring(a)))
                if Auras.GetUnitAuras then
                    local ok2, all = pcall(Auras.GetUnitAuras, unit, filter)
                    local n = ok2 and type(all) == "table" and not ns.IsSecret(all)
                        and (not canaccesstable or canaccesstable(all)) and #all or nil
                    line = line .. " | list: " .. (ok2 and (Kind(all) .. (n and (" n=" .. n .. Fields(all[1])) or ""))
                        or ("ERR " .. tostring(all)))
                end
                if Auras.GetUnitAuraInstanceIDs then
                    local ok3, ids = pcall(Auras.GetUnitAuraInstanceIDs, unit, filter)
                    local n = ok3 and type(ids) == "table" and not ns.IsSecret(ids)
                        and (not canaccesstable or canaccesstable(ids)) and #ids or nil
                    line = line .. " | ids: "
                        .. (ok3 and (Kind(ids) .. (n and (" n=" .. n) or "")) or ("ERR " .. tostring(ids)))
                    local id = n and n > 0 and ids[1]
                    if id and ns.Present(id) then
                        local ok4, a4 = pcall(Auras.GetAuraDataByAuraInstanceID, unit, id)
                        line = line .. " first=" .. Kind(id) .. " byId: "
                            .. (ok4 and (Kind(a4) .. Fields(a4)) or ("ERR " .. tostring(a4)))
                    end
                end
                say(line)
            end
        end
    end
end
