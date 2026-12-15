-- The Cooldown Manager's display: the game's own viewers (Blizzard_CooldownViewer),
-- their spells drawn in MedalUI's dress, each viewer where the player puts it.
--
--          [==tracked bar===]                  BuffBarCooldownViewer: the tracked bars
--                 (b) (b) (b)                  BuffIconCooldownViewer: the tracked buffs
--          (E)  (E)  (E)  (E)   (u) (u) (u)    Essential, the biggest; Utility at its right
--        +-----------------------------+
--        |         the console         |      (where they stand untouched; each moves on its own)
--
-- The viewers still track everything themselves (cooldowns, charges, auras,
-- totems, alerts, their secret values in combat): only their look and their
-- place are ours. Each viewer has its own options (Cooldowns, per profile):
--
--   place    a holder of ours on the screen (movers.lua: dragged in Edit
--            Mode, or its sliders); the viewer stands on it
--   layout   its icons as a bar or an arch (cooldowns/layout.lua), in the
--            Cooldown Manager's own order, its first where Fill order says;
--            with Close gaps an icon that is hidden (a buff not up) leaves
--            no hole, the others closing ranks as it comes and goes
--   look     the shape (a round medallion, a rounded or plain square, or
--            bare), the size and spacing, the texts' sizes, places, nudges,
--            colours and outline, the sweep (round or a line across, its
--            side and darkness, its edge, the flash as it ends), the last
--            seconds (the number red, the icon throbbing), the grey while
--            cooling down, the out-of-range tint, and the tooltips
--   fade     its alpha by its Visibility: always, in combat, on mouseover
--
-- The viewers are placed and scaled out of combat only; Edit Mode moving one
-- is undone once combat allows. The icons are the game's plain frames (no
-- secure template), so they are laid out in combat too, as a buff comes and
-- goes. Our parts sit in a side table (deco), never as fields on theirs.
--
-- The tracked bars are a bar each, not an icon: their own dress (the bar's
-- well and gold fill, the icon's shape at one end, the texts' sizes), their
-- own layout (a column, cooldowns/layout.lua's Stack) and their own options
-- (settings.lua's CDM_BAR_FIELDS, keyed cdmT...). Each bar is sized here, in
-- the screen's units, so the viewer itself is never scaled.
local _, ns = ...

local L = ns.cdmLayout
local GOLD_D = ns.gold.dark
local ROUND = ns.media .. "strips\\round"
local ROUNDED = ns.media .. "strips\\rounded"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local GAP = 14                  -- between the console and the rows, and between rows, untouched

-- each shape: its mask, how far in from the icon's edge it is cut, its rim
-- under the icon (none: bare), and its sweep's edge
local SHAPES = {
    round = { tex = ROUND, inset = 2, rim = ROUND, circular = true },
    rounded = { tex = ROUNDED, inset = 2, rim = ROUNDED },
    square = { tex = WHITE, inset = 2, rim = WHITE },
    bare = { tex = WHITE, inset = 0 },
}
-- where a text stands on its icon: its point, the icon's, and the offset
local POINTS = {
    center = { "CENTER", "CENTER", 0, 0 },
    top = { "TOP", "TOP", 0, -2 },
    bottom = { "BOTTOM", "BOTTOM", 0, 2 },
    bottomright = { "BOTTOMRIGHT", "BOTTOMRIGHT", -2, 2 },
    topright = { "TOPRIGHT", "TOPRIGHT", -2, -2 },
    bottomleft = { "BOTTOMLEFT", "BOTTOMLEFT", 2, 2 },
    topleft = { "TOPLEFT", "TOPLEFT", 2, -2 },
    below = { "TOP", "BOTTOM", 0, -1 },
}
local CD_FONT, COUNT_FONT = 14, 13  -- the texts' sizes at Normal, in the icon's own units
local BAR_FONT = 12                 -- a tracked bar's name and time at Normal
local BAR_GAP = 3                   -- between a bar's icon and its bar

local display = {}
ns.cooldownDisplay = display

local deco = {}                 -- our dress, by the game's frame
local viewers = {}              -- ours, by key: the game's viewer frames
local holders = {}              -- ours, by key: where each stands
local sims = {}                 -- ours, by key: the simulation's icons and their frame (cooldowns/simulate.lua)
local touches = {}              -- by the frame faded: out of the pointer's way at nothing (core.lua)
local LETTER, DEFAULT_SIZE = {}, {}
local placing, started = false, false
display.viewers, display.holders, display.sims = viewers, holders, sims

local ALL = {}                   -- the four: the icon viewers, then the bars
for _, v in ipairs(ns.CDM_VIEWERS) do table.insert(ALL, v) end
table.insert(ALL, ns.CDM_BARS)
for _, v in ipairs(ALL) do
    LETTER[v[2]], DEFAULT_SIZE[v[2]] = v[1], v[4]
    local h = CreateFrame("Frame", "MedalUICooldowns_" .. v[2], UIParent)
    h:SetSize(v[4], v[4])
    holders[v[2]] = h
end
local BARS = ns.CDM_BARS[2]

-- A viewer's option, by its field (settings.lua's CDM_FIELDS)
local function Opt(key, field) return ns.db["cdm" .. LETTER[key] .. field] end
local function Num(key, field) return tonumber(Opt(key, field)) or 0 end

local function Viewer(key)
    return key == "essential" and _G.EssentialCooldownViewer or key == "utility" and _G.UtilityCooldownViewer
        or key == "buffs" and _G.BuffIconCooldownViewer or key == BARS and _G.BuffBarCooldownViewer or nil
end

local function Items(v)
    if v.GetItemFrames then
        local ok, frames = pcall(v.GetItemFrames, v)
        if ok and type(frames) == "table" then return frames end
    end
    local out = {}
    if v.itemFramePool and v.itemFramePool.EnumerateActive then
        for item in v.itemFramePool:EnumerateActive() do table.insert(out, item) end
    end
    return out
end

-- A viewer's icons as they are laid out: the simulation's while it runs
local function List(key)
    local sim = sims[key]
    if sim then return sim.items end
    return viewers[key] and Items(viewers[key]) or nil
end

function display.On() return started end

-- ---------------------------------------------------------------- the dress
-- (2026-12-05, the user's: "text options") an outline, a thick one, or
-- none and a drop shadow
local function Font(fs, size, outline)
    if not fs or not fs.SetFont then return end
    if outline == "SHADOW" then
        fs:SetFont(ns.font, size, "")
        if fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 1) end
        if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    else
        fs:SetFont(ns.font, size, outline == "THICKOUTLINE" and "THICKOUTLINE" or "OUTLINE")
        if fs.SetShadowOffset then fs:SetShadowOffset(0, 0) end
    end
end
local function Colour(key, field) return ns.HexColor(Opt(key, field)) end

local Arrange

-- The cooldown's numbers: its own FontStrings, and the countdown's where
-- the client makes it apart
local function CooldownTexts(cd)
    local out = {}
    for _, r in ipairs({ cd:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "FontString" then table.insert(out, r) end
    end
    local fs = cd.GetCountdownFontString and cd:GetCountdownFontString()
    if fs then
        local there = false
        for _, r in ipairs(out) do there = there or r == fs end
        if not there then table.insert(out, fs) end
    end
    return out
end

-- A text: its size as a scale of Normal (0: hidden), its place on the
-- icon nudged by dx, dy, its outline and its colour
local function Text(fs, base, scale, pos, icon, outline, r, g, b, dx, dy)
    if not fs then return end
    if scale <= 0 then
        fs:SetAlpha(0)
        return
    end
    fs:SetAlpha(1)
    Font(fs, base * scale, outline)
    if r and fs.SetTextColor then fs:SetTextColor(r, g, b) end
    local p = POINTS[pos] or POINTS.center
    fs:ClearAllPoints()
    fs:SetPoint(p[1], icon, p[2], p[3] + (dx or 0), p[4] + (dy or 0))
end

-- ------------------------------------------------------------ the sweep
-- (2026-12-05, the user's: "give cdm the horizontal sweep ... and other
-- upgrades": the auras' Look, console/auras.lua) The sweep round, as the
-- game's, or a line across the icon going down as the time runs (the
-- shade under it, or over it inverted), its darkness, its edge, its flash.
-- In combat the game's times are secret: never read here. Each icon keeps
-- a duration object the game's own calls set (SetTimeFromStart takes the
-- secret times), the line a status bar run on it (SetTimerDuration), the
-- last seconds' red and throb colours and alphas evaluated on it, all
-- handed on untested.
local LAST = 3                  -- the last seconds, as the auras'
local LATE = { 1, 0.25, 0.2 }
local REMAINING = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime

local function SweepOf(key)
    if not Opt(key, "Swipe") then return "off" end
    return Opt(key, "Sweep") == "line" and "line" or "radial"
end
local function Shade(key)
    local v = tonumber(Opt(key, "Shade"))
    return v and math.max(0, math.min(1, v)) or 0.7
end

-- the step curves: the number's colour (red under LAST seconds), the
-- throb's (whole under them); by viewer, made again as its colour changes
local curves = {}
local function Step(curve)
    local step = Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step
    if step and curve.SetType then pcall(curve.SetType, curve, step) end
end
local function Curves(key)
    local c = curves[key]
    local colour = tostring(Opt(key, "CdColour"))
    if c and c.colour == colour then return c end
    c = { colour = colour }
    local U = C_CurveUtil
    if U and U.CreateColorCurve and CreateColor then
        local ok, curve = pcall(U.CreateColorCurve)
        if ok and curve and pcall(function()
            Step(curve)
            local r, g, b = ns.HexColor(colour)
            curve:AddPoint(0, CreateColor(LATE[1], LATE[2], LATE[3], 1))
            curve:AddPoint(LAST, CreateColor(r, g, b, 1))
        end) then c.red = curve end
    end
    if U and U.CreateCurve then
        local ok, curve = pcall(U.CreateCurve)
        if ok and curve and pcall(function()
            Step(curve)
            curve:AddPoint(0, 1)
            curve:AddPoint(LAST, 0)
        end) then c.throb = curve end
    end
    curves[key] = c
    return c
end

-- The line: a vertical bar under the cooldown's frame (its numbers stay
-- over it), in the icon's shape, filled from the bottom by the time left;
-- its fill's top the line.
local function LineBar(item, d)
    if d.line then return d.line end
    local cd = item.Cooldown
    local bar = CreateFrame("StatusBar", nil, item)
    local level = cd:GetFrameLevel()
    bar:SetFrameLevel(level)
    cd:SetFrameLevel(level + 1)
    bar:SetAllPoints(cd)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    local fill = bar:GetStatusBarTexture()
    local gone = bar:CreateTexture(nil, "ARTWORK")
    gone:SetTexture(WHITE)
    gone:SetPoint("TOPLEFT")
    gone:SetPoint("TOPRIGHT")
    gone:SetPoint("BOTTOM", fill, "TOP")
    local line = bar:CreateTexture(nil, "OVERLAY")
    line:SetColorTexture(1, 1, 1, 0.9)
    line:SetHeight(1)
    line:SetPoint("LEFT", bar, "LEFT")
    line:SetPoint("RIGHT", bar, "RIGHT")
    line:SetPoint("TOP", fill, "TOP")
    if bar.CreateMaskTexture then
        bar.mask = bar:CreateMaskTexture()
        bar.mask:SetAllPoints(bar)
        for _, t in ipairs({ fill, gone, line }) do
            if t.AddMaskTexture then t:AddMaskTexture(bar.mask) end
        end
    end
    bar.fill, bar.gone, bar.line = fill, gone, line
    bar:Hide()
    d.line = bar
    return bar
end

-- the line run on the icon's time, or away
local function Run(item, d)
    local bar = d.line
    if not bar then return end
    local on = d.active and SweepOf(d.key) == "line" and d.dur ~= nil and bar.SetTimerDuration ~= nil
    if on then on = pcall(bar.SetTimerDuration, bar, d.dur, 0, REMAINING) end
    bar:SetShown(on and true or false)
end

-- the last seconds: the number's colour, the throb (Tick, below)
local function Plain(item, d)
    if not item.Cooldown then return end
    local r, g, b = Colour(d.key, "CdColour")
    for _, fs in ipairs(CooldownTexts(item.Cooldown)) do
        if fs.SetTextColor then fs:SetTextColor(r, g, b) end
    end
    if d.throb then d.throb:SetAlpha(0) end
end

-- the throb: a dark wash over the icon in its shape, whole in the last
-- seconds (an alpha the client evaluates); its frame's alpha the wave
local function Throb(item, d)
    if d.throb then return d.throb end
    local f = CreateFrame("Frame", nil, item)
    f:SetAllPoints(item.Icon)
    f:SetFrameLevel(item.Cooldown and item.Cooldown:GetFrameLevel() or item:GetFrameLevel())
    local t = f:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints(f)
    t:SetColorTexture(0, 0, 0, 1)
    t:SetAlpha(0)
    if f.CreateMaskTexture and t.AddMaskTexture then
        f.mask = f:CreateMaskTexture()
        t:AddMaskTexture(f.mask)
    end
    d.throbFrame, d.throb = f, t
    return t
end

-- The viewer's options on one of its icons: its shape, its texts, its
-- cooldown's look. Again on each option changed.
local RestyleBar

local function Restyle(item)
    local d = deco[item]
    if not d then return end
    if d.bar then return RestyleBar(item) end
    local key, icon = d.key, item.Icon
    local shape = SHAPES[Opt(key, "Shape")] or SHAPES.round
    local i = shape.inset
    local function Inset(r)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", icon, "TOPLEFT", i, -i)
        r:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -i, i)
    end
    if d.mask then
        d.mask:SetTexture(shape.tex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        Inset(d.mask)
    end
    if shape.rim then
        d.rim:SetTexture(shape.rim)
        d.rim:SetVertexColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        d.rim:Show()
    else
        d.rim:Hide()
    end
    -- out of range: a red tint in the icon's shape, not the square shadow
    local oor = item.OutOfRange
    if oor then
        oor:SetTexture(shape.tex)
        Inset(oor)
        oor:SetVertexColor(0.8, 0.1, 0.08, 0.45)
        oor:SetAlpha(Opt(key, "Range") and 1 or 0)
    end
    local cd = item.Cooldown
    local outline = Opt(key, "Outline")
    if cd then
        if cd.SetSwipeTexture then cd:SetSwipeTexture(shape.tex) end
        if cd.SetUseCircularEdge then cd:SetUseCircularEdge(shape.circular and true or false) end
        Inset(cd)
        -- the sweep: round, a line, or none; its side, darkness, edge, flash
        local sweep = SweepOf(key)
        d.swiping = true
        if cd.SetReverse then cd:SetReverse(Opt(key, "Invert") and true or false) end
        if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, Shade(key)) end
        if cd.SetDrawSwipe then cd:SetDrawSwipe(sweep == "radial") end
        if cd.SetDrawEdge then cd:SetDrawEdge(sweep == "radial" and Opt(key, "Edge") and true or false) end
        if cd.SetDrawBling then cd:SetDrawBling(Opt(key, "Flash") and true or false) end
        d.swiping = nil
        if sweep == "line" or d.line then
            local bar = LineBar(item, d)
            local invert = Opt(key, "Invert")
            bar.fill:SetVertexColor(0, 0, 0, invert and 0 or Shade(key))
            bar.gone:SetVertexColor(0, 0, 0, invert and Shade(key) or 0)
            if bar.mask then bar.mask:SetTexture(shape.tex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
            Run(item, d)
        end
        local r, g, b = Colour(key, "CdColour")
        for _, fs in ipairs(CooldownTexts(cd)) do
            Text(fs, CD_FONT, Num(key, "CdSize"), Opt(key, "CdPos"), icon, outline, r, g, b,
                Num(key, "CdX"), Num(key, "CdY"))
        end
        if Opt(key, "Pulse") or d.throb then
            Throb(item, d)
            if d.throbFrame.mask then
                d.throbFrame.mask:SetTexture(shape.tex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                Inset(d.throbFrame.mask)
            end
            d.throb:SetAlpha(0)
        end
    end
    if not Opt(key, "Desat") and icon.SetDesaturated then icon:SetDesaturated(false) end
    display.Only(item, d)
    local scale, pos = Num(key, "CountSize"), Opt(key, "CountPos")
    local r, g, b = Colour(key, "CountColour")
    local dx, dy = Num(key, "CountX"), Num(key, "CountY")
    if item.ChargeCount then Text(item.ChargeCount.Current, COUNT_FONT, scale, pos, icon, outline, r, g, b, dx, dy) end
    if item.Applications then
        Text(item.Applications.Applications, COUNT_FONT, scale, pos, icon, outline, r, g, b, dx, dy)
    end
end
display.Restyle = Restyle

-- (2026-12-05, the user's: "show only when the cooldown is active") An
-- icon of a viewer with Only while cooling down: whole while its spell is
-- on its own cooldown, else not there (its place kept: in combat whether
-- it cools is the client's secret, handed on to SetAlphaFromBoolean, never
-- tested). All of them whole while the Cooldown Manager's window or Edit
-- Mode is open, to be arranged.
local function Editing()
    local s, e = _G.CooldownViewerSettings, _G.EditModeManagerFrame
    return (s and s:IsShown()) or (e and e:IsShown()) or false
end

-- (2026-12-11, the user's: "can tracked buffs usual cdm icon be hidden if
-- the spell/buff is on the long resource bar?") the buff the long resource
-- bar shows (bars/power.lua's Claim) is still tracked here, for the bar
-- reads its stacks off this icon in combat: the icon only out of sight, at
-- an alpha of 0 (a plain one, its frame never hidden nor moved), its
-- tooltip none, and no place kept for it in the layout. Whole while the
-- Cooldown Manager's window or Edit Mode is open.
local claimed, held              -- the bar's icon, and whether it is out of sight now
local function Claimed(item) return item ~= nil and item == claimed and not Editing() end
display.Claimed = Claimed
local function Rearrange()
    if Arrange then
        Arrange("buffs")
        Arrange(BARS)
    end
end
-- given back: whole, or as Only says
local function Release(item)
    if not (item and item.SetAlpha) then return end
    item:SetAlpha(1)
    if type(deco[item]) == "table" then display.Only(item, deco[item]) end
end
-- out of sight while claimed, whole again while editing; the others
-- closing ranks as it goes and comes
local function Hold()
    local now = Claimed(claimed)
    if now and claimed.SetAlpha then claimed:SetAlpha(0) end
    if now == (held or false) then return end
    held = now
    if not now then Release(claimed) end
    Rearrange()
end
display.Hold = Hold
function display.Claim(item)
    if item == claimed then return Hold() end
    local was = claimed
    claimed, held = item, false
    Release(was)
    Hold()
    Rearrange()
end
function display.Only(item, d)
    if not item.SetAlpha or d.bar then
        if Claimed(item) then item:SetAlpha(0) end
        return
    end
    if Claimed(item) then
        item:SetAlpha(0)
        return
    end
    if not Opt(d.key, "OnlyCooling") or Editing() then
        if d.only then
            d.only = nil
            item:SetAlpha(1)
        end
        return
    end
    d.only = true
    local cooling = d.cooling
    if cooling == nil then cooling = false end
    if item.SetAlphaFromBoolean and pcall(item.SetAlphaFromBoolean, item, cooling, 1, 0) then return end
    item:SetAlpha((not ns.IsSecret(cooling) and cooling) and 1 or 0)
end

-- A spell's frame in our dress: its masks swapped for ours, its overlay
-- hidden, a rim under it; and the hooks that keep the viewer's options
-- over the game's own refreshes. Once a frame; the shape is Restyle's.
local function DressIcon(item, key)
    local icon = item and item.Icon
    if not icon or deco[item] then return end
    local d = { key = key }
    deco[item] = d
    if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
        for i = (icon:GetNumMaskTextures() or 0), 1, -1 do
            local m = icon:GetMaskTexture(i)
            if m then icon:RemoveMaskTexture(m) end
        end
    end
    -- the icon's own square border cut off, so the mask shows its face
    -- (with the game's masks off: tex coords are refused on a masked texture)
    if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
    if item.CreateMaskTexture and icon.AddMaskTexture then
        d.mask = item:CreateMaskTexture()
        icon:AddMaskTexture(d.mask)
    end
    -- the square overlay (its frame art): put away; the icon and the shadow kept
    for _, r in ipairs({ item:GetRegions() }) do
        if r ~= icon and r ~= item.OutOfRange and r.GetObjectType and r:GetObjectType() == "Texture" then
            r:SetAlpha(0)
        end
    end
    d.rim = item:CreateTexture(nil, "BACKGROUND", nil, -6)
    d.rim:SetAllPoints(icon)
    local cd = item.Cooldown
    if cd then
        -- the game sets its sweep, its colour and its edge on each refresh:
        -- ours put back after. What it sets can be secret in combat, never
        -- tested: ours is set again whatever it was. A round sweep wanted
        -- keeps the game's own (it is off while nothing cools).
        local function Keep(method, want)
            if not cd[method] then return end
            hooksecurefunc(cd, method, function(self)
                if d.swiping then return end
                local args = want()
                if args == nil then return end
                d.swiping = true
                self[method](self, unpack(args))
                d.swiping = nil
            end)
        end
        Keep("SetDrawSwipe", function() if SweepOf(key) ~= "radial" then return { false } end end)
        Keep("SetSwipeColor", function() return { 0, 0, 0, Shade(key) } end)
        Keep("SetDrawEdge", function() return { SweepOf(key) == "radial" and Opt(key, "Edge") and true or false } end)
        Keep("SetDrawBling", function() return { Opt(key, "Flash") and true or false } end)
        -- its time, for the line and the last seconds: the game's own calls
        d.dur = C_DurationUtil and C_DurationUtil.CreateDuration and C_DurationUtil.CreateDuration() or nil
        local function Active(on)
            d.active = on and true or false
            Run(item, d)
            if not d.active then Plain(item, d) end
        end
        hooksecurefunc(cd, "SetCooldown", function(_, start, dur, modRate)
            if not d.dur then return end
            -- (the simulation's 0, 0 clears; a secret is never compared)
            if not ns.IsSecret(dur) and (tonumber(dur) or 0) <= 0 then return Active(false) end
            local ok = pcall(d.dur.SetTimeFromStart, d.dur, start, dur, modRate or 1)
            Active(ok)
        end)
        if cd.SetCooldownFromDurationObject then
            hooksecurefunc(cd, "SetCooldownFromDurationObject", function(_, obj)
                if not d.dur then return end
                Active(pcall(d.dur.Assign, d.dur, obj))
            end)
        end
        if cd.Clear then hooksecurefunc(cd, "Clear", function() Active(false) end) end
        if cd.HasScript and cd:HasScript("OnCooldownDone") then
            cd:HookScript("OnCooldownDone", function() Active(false) end)
        end
    end
    -- the game greys a cooling-down icon: put back, if this viewer says not
    -- to (a secret greying, in combat, untested: put back as not grey).
    -- What it says is kept too: whether the spell is on its own cooldown
    -- (not the global one; a charge left is not), for Only while cooling
    if icon.SetDesaturated then
        hooksecurefunc(icon, "SetDesaturated", function(self, on)
            if d.greying then return end
            d.cooling = on
            display.Only(item, d)
            if Opt(key, "Desat") then return end
            if ns.IsSecret(on) or on then
                d.greying = true
                self:SetDesaturated(false)
                d.greying = nil
            end
        end)
    end
    -- the GCD's square flash: put away
    if item.CooldownFlash then item.CooldownFlash:SetAlpha(0) end
    if item.HookScript then
        -- its tooltip, gone again if this viewer has none
        item:HookScript("OnEnter", function(self)
            local tip = GameTooltip
            if not (tip and tip:GetOwner() == self) then return end
            if not Opt(key, "Tips") or Claimed(self) then tip:Hide() return end
            -- (2026-12-06, the user's: hidden icons "have their tooltips appear
            -- when I mouseover them") put out of sight by Only while cooling
            -- down: none. In combat whether it cools is a secret, and then
            -- none at all (the user's call, 2026-12-11).
            -- (2026-12-11) never SetAlphaFromBoolean on the tooltip: a
            -- secret alpha sticks to GameTooltip, SetAlpha(1) does not clear
            -- it, and every tooltip after drew undressed, its comparison
            -- adrift, until a reload (found with /mdltip trace: "alpha secret")
            if not d.only then return end
            local cooling = d.cooling
            if cooling == nil then cooling = false end
            -- (a secret boolean's type is "boolean" too: asked first)
            if ns.IsSecret(cooling) or not cooling then tip:Hide() end
        end)
        -- a buff coming or going: the others close ranks
        local function Moved() if Opt(key, "Gaps") then Arrange(key) end end
        item:HookScript("OnShow", Moved)
        item:HookScript("OnHide", Moved)
    end
    Restyle(item)
end

-- ------------------------------------------------------ the tracked bars
-- A bar's icon in a shape (the other viewers' masks and rims); its texts'
-- sizes. Again on each option changed; its size and its parts' places are
-- Arrange's (they follow its Width and Size).
local function Fontsize(fs, base, scale, colour, outline)
    if not fs then return end
    if scale <= 0 then
        fs:SetAlpha(0)
        return
    end
    fs:SetAlpha(1)
    Font(fs, base * scale, outline)
    if colour and fs.SetTextColor then fs:SetTextColor(colour[1], colour[2], colour[3]) end
end

function RestyleBar(item)
    local d = deco[item]
    local key, frame = d.key, item.Icon
    local icon = frame and frame.Icon
    if icon then
        local shape = SHAPES[Opt(key, "Shape")] or SHAPES.round
        local i = shape.inset
        if d.mask then
            d.mask:SetTexture(shape.tex, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            d.mask:ClearAllPoints()
            d.mask:SetPoint("TOPLEFT", icon, "TOPLEFT", i, -i)
            d.mask:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -i, i)
        end
        if shape.rim then
            d.rim:SetTexture(shape.rim)
            d.rim:SetVertexColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
            d.rim:Show()
        else
            d.rim:Hide()
        end
        local r, g, b = Colour(key, "CountColour")
        Text(frame.Applications, COUNT_FONT, Num(key, "CountSize"), "bottomright", icon, Opt(key, "Outline"), r, g, b)
    end
    local bar = item.Bar
    if bar then
        local outline = Opt(key, "Outline")
        Fontsize(bar.Name, BAR_FONT, Num(key, "NameSize"), { Colour(key, "NameColour") }, outline)
        Fontsize(bar.Duration, BAR_FONT, Num(key, "TimeSize"), { Colour(key, "TimeColour") }, outline)
    end
end

-- (2026-11-22) A bar's name, when the game left it empty. The game writes
-- it only as the bar's data refreshes or the bar becomes active, from the
-- totem's or the aura's data first; dropped together, a second totem's
-- bar came up with its time and no name. Its own lookup again, then its
-- spell's name. A name the game hid (a secret) is a name: left alone.
local function NameText(item)
    local ok, text = pcall(item.GetNameText, item)
    if ok and (ns.IsSecret(text) or (type(text) == "string" and text ~= "")) then return text end
    for _, method in ipairs({ "GetSpellID", "GetBaseSpellID" }) do
        local fine, id = pcall(item[method], item)
        if fine and id and not ns.IsSecret(id) and C_Spell and C_Spell.GetSpellName then
            local got, name = pcall(C_Spell.GetSpellName, id)
            if got and type(name) == "string" and name ~= "" then return name end
        end
    end
end

local function FillName(item)
    local name = item.Bar and item.Bar.Name
    if not (name and item:IsShown() and name:IsShown()) then return end
    local text = name:GetText()
    if ns.IsSecret(text) or (text and text ~= "") then return end
    local fill = NameText(item)
    if fill then name:SetText(fill) end
end
display.FillName = FillName

-- after the game's own writes, and a frame later, as a totem's data comes
-- after the bar it fills
local function FillSoon(item)
    FillName(item)
    if C_Timer and C_Timer.After then C_Timer.After(0, function() FillName(item) end) end
end

-- A bar in our dress: the game's art put away (its well, its pip, the
-- icon's square frame and mask), an ink well with a gold edge, a gold fill.
-- The fill is the bar's own (it runs on values the game may keep secret),
-- only its texture and colour ours.
local function DressBar(item, key)
    if deco[item] then return end
    local d = { key = key, bar = true }
    deco[item] = d
    local frame, bar = item.Icon, item.Bar
    local icon = frame and frame.Icon
    if icon then
        if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
            for i = (icon:GetNumMaskTextures() or 0), 1, -1 do
                local m = icon:GetMaskTexture(i)
                if m then icon:RemoveMaskTexture(m) end
            end
        end
        if icon.SetTexCoord then icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
        if frame.CreateMaskTexture and icon.AddMaskTexture then
            d.mask = frame:CreateMaskTexture()
            icon:AddMaskTexture(d.mask)
        end
        for _, r in ipairs({ frame:GetRegions() }) do
            if r ~= icon and r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
        end
        d.rim = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
        d.rim:SetAllPoints(icon)
    end
    if bar then
        for _, r in ipairs({ bar:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
        end
        if bar.SetStatusBarTexture then
            bar:SetStatusBarTexture(WHITE)
            local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
            if fill and fill.SetAlpha then fill:SetAlpha(1) end
        end
        if bar.SetStatusBarColor then bar:SetStatusBarColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.85) end
        d.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
        d.edge:SetPoint("TOPLEFT", -1, 1)
        d.edge:SetPoint("BOTTOMRIGHT", 1, -1)
        d.edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        d.well = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
        d.well:SetAllPoints()
        local ink = ns.colors and ns.colors.ink or { 0.05, 0.04, 0.03 }
        d.well:SetColorTexture(ink[1], ink[2], ink[3], 0.95)
        d.sheen = bar:CreateTexture(nil, "OVERLAY", nil, -1)
        d.sheen:SetColorTexture(1, 1, 1, 0.06)
        d.sheen:SetPoint("TOPLEFT")
        d.sheen:SetPoint("BOTTOMRIGHT", bar, "RIGHT")
        -- (2026-11-22) the name ends short of the time, on one line, cut with
        -- "…": the game's stops 25 in from the bar's end, where a three-figure
        -- time at our size already stands ("Strength of Earth Totem III283")
        local name, time = bar.Name, bar.Duration
        if name and time and name.ClearAllPoints then
            name:ClearAllPoints()
            name:SetPoint("LEFT", bar, "LEFT", 5, 0)
            name:SetPoint("RIGHT", time, "LEFT", -6, 0)
            if name.SetWordWrap then name:SetWordWrap(false) end
            if name.SetJustifyH then name:SetJustifyH("LEFT") end
        end
    end
    if item.HookScript then
        item:HookScript("OnEnter", function(self)
            if (not Opt(key, "Tips") or Claimed(self)) and GameTooltip
                and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
        end)
        local function Moved() if Opt(key, "Gaps") then Arrange(key) end end
        item:HookScript("OnShow", Moved)
        item:HookScript("OnHide", Moved)
    end
    -- the game setting its width or its parts' places again (a new spell,
    -- Edit Mode's bar settings): ours after
    for _, method in ipairs({ "SetBarWidth", "SetBarContent" }) do
        if type(item[method]) == "function" then
            hooksecurefunc(item, method, function() Arrange(key) end)
        end
    end
    for _, method in ipairs({ "RefreshData", "RefreshName", "OnActiveStateChanged" }) do
        if type(item[method]) == "function" then
            hooksecurefunc(item, method, function(self) FillSoon(self) end)
        end
    end
    item:HookScript("OnShow", FillSoon)
    RestyleBar(item)
end

-- a frame of either kind, in its viewer's dress
local function Dress(item, key)
    if key == BARS then return DressBar(item, key) end
    return DressIcon(item, key)
end
display.Dress = Dress

local function DressAll(v, key)
    for _, item in ipairs(Items(v)) do Dress(item, key) end
end

-- --------------------------------------------------------------- the layout
local function Spec(key)
    return {
        layout = Opt(key, "Layout"), orient = Opt(key, "Orient"), perRow = Num(key, "PerRow"),
        span = Num(key, "Span"), opens = Opt(key, "Opens"), order = Opt(key, "Order"),
        grows = Opt(key, "Layout") ~= "arch" and Opt(key, "Grows") or "middle",
        size = Num(key, "Size"), spacing = Num(key, "Spacing"),
    }
end

-- Its icons on the holder, in the Cooldown Manager's order (layoutIndex):
-- each where the layout puts its rank, the holder sized to them all
local arranging = {}
-- its frames in the Cooldown Manager's order, those hidden left out with Close gaps
local function Ranked(key, items)
    local gaps, list = Opt(key, "Gaps"), {}
    for i, item in ipairs(items) do
        if (not gaps or item:IsShown()) and not Claimed(item) then table.insert(list, { item, tonumber(item.layoutIndex)
            or i, i }) end
    end
    table.sort(list, function(a, b)
        if a[2] ~= b[2] then return a[2] < b[2] end
        return a[3] < b[3]
    end)
    return list
end

-- A tracked bar at its Width and Size, its icon at the end Icon says (or
-- none) and the bar beside it. In the bar's own units: u is a screen unit.
local function Shape(item, key, u)
    local width, size = Num(key, "Width"), Num(key, "Size")
    item:SetSize(width * u, size * u)
    local frame, bar, side = item.Icon, item.Bar, Opt(key, "Icon")
    if frame then
        frame:ClearAllPoints()
        frame:SetSize(size * u, size * u)
        frame:SetPoint(side == "right" and "RIGHT" or "LEFT", item, side == "right" and "RIGHT" or "LEFT", 0, 0)
        frame:SetAlpha(side == "none" and 0 or 1)
    end
    if bar then
        bar:ClearAllPoints()
        bar:SetHeight(size * u)
        if side == "none" or not frame then
            bar:SetPoint("LEFT", item, "LEFT", 0, 0)
            bar:SetPoint("RIGHT", item, "RIGHT", 0, 0)
        elseif side == "right" then
            bar:SetPoint("LEFT", item, "LEFT", 0, 0)
            bar:SetPoint("RIGHT", frame, "LEFT", -BAR_GAP * u, 0)
        else
            bar:SetPoint("LEFT", frame, "RIGHT", BAR_GAP * u, 0)
            bar:SetPoint("RIGHT", item, "RIGHT", 0, 0)
        end
        -- (2026-12-05) the name and the time nudged (the game's own places,
        -- 5 in from the left and 8 from the right, at none)
        local name, time = bar.Name, bar.Duration
        if time and time.ClearAllPoints then
            time:ClearAllPoints()
            time:SetPoint("RIGHT", bar, "RIGHT", -8 + Num(key, "TimeX") * u, Num(key, "TimeY") * u)
        end
        if name and name.ClearAllPoints then
            name:ClearAllPoints()
            name:SetPoint("LEFT", bar, "LEFT", 5 + Num(key, "NameX") * u, Num(key, "NameY") * u)
            if time then name:SetPoint("RIGHT", time, "LEFT", -6, 0) end
        end
    end
end

-- The tracked bars on their holder: a column (layout.lua's Stack), each
-- bar shaped; the holder sized to them, a bar's room at least
local function ArrangeBars(key, h, items)
    local list = Ranked(key, items)
    local s = { size = Num(key, "Size"), spacing = Num(key, "Spacing"), width = Num(key, "Width"),
        grow = Opt(key, "Grow") }
    local at, w, ht = L.Stack(#list, s)
    pcall(function()
        for rank, e in ipairs(list) do
            local item = e[1]
            local k = h:GetEffectiveScale() / item:GetEffectiveScale()
            item:ClearAllPoints()
            item:SetPoint("CENTER", h, "CENTER", at[rank][1] * k, at[rank][2] * k)
            Shape(item, key, k)
        end
    end)
    h:SetSize(math.max(w, s.width), math.max(ht, s.size))
end

-- icons come and go: one faded to nothing is out of the pointer's way too
local function Retouch(key)
    for _, f in ipairs({ viewers[key] or false, sims[key] and sims[key].root or false }) do
        if f and touches[f] then touches[f]:Refresh() end
    end
end
function Arrange(key)
    local h, items = holders[key], List(key)
    if not items or arranging[key] then return end
    Retouch(key)
    arranging[key] = true
    if key == BARS then
        ArrangeBars(key, h, items)
        arranging[key] = nil
        return
    end
    local list = Ranked(key, items)
    local s = Spec(key)
    local at, w, ht = L.Place(#list, s)
    pcall(function()
        for rank, e in ipairs(list) do
            local item = e[1]
            local k = h:GetEffectiveScale() / item:GetEffectiveScale()
            item:ClearAllPoints()
            item:SetPoint("CENTER", h, "CENTER", at[rank][1] * k, at[rank][2] * k)
        end
    end)
    h:SetSize(math.max(w, s.size), math.max(ht, s.size))
    arranging[key] = nil
end
display.Arrange = Arrange

-- ---------------------------------------------------------------- the place
-- A viewer's scale, for its spells to stand at its Size (Edit Mode's own
-- icon size inside it kept as the base)
local function Fit(v, key)
    if key == BARS then return end      -- each bar sized itself (Arrange)
    local item = Items(v)[1]
    if not item then return end
    local w = (item:GetWidth() or 0) * (item:GetScale() or 1)
    if w > 0 then v:SetScale(Num(key, "Size") / w) end
end

-- Where each stands at Across and Up 0, its bottom from the screen's: over
-- the console as the profile draws it, in the screen's middle, the buffs
-- over Essential (Utility's place at its right is its default Across,
-- settings.lua). The console moving does not take them along.
-- In design units; k turns the screen's into them (Essential's row is drawn
-- in the screen's).
local function Base(key, k)
    local art = ns.art or {}
    -- (2026-12-12) over the console where it rose clear of the overhead
    local foot = math.max(art.bottomGap or 0, ns.OverheadRoom and ns.OverheadRoom() or 0)
    local top = foot + (art.height or 0) + GAP
    if key == "buffs" then return 0, top + (DEFAULT_SIZE.essential + GAP) / k end
    -- the tracked bars over the buffs: their first bar's foot
    if key == BARS then return 0, top + (DEFAULT_SIZE.essential + GAP + DEFAULT_SIZE.buffs + GAP) / k end
    return 0, top
end

-- The holders on the screen, and the viewers on them. A place is in design
-- units (a 1080-high screen, as the consoles' are, so a mover's drag
-- follows the pointer); an icon's Size is in the screen's own, as the
-- game's icons are.
local function Place()
    if placing then return end
    if InCombatLockdown and InCombatLockdown() then
        ns.OutOfCombat(Place)
        return
    end
    placing = true
    local design = ns.layout and ns.layout.designHeight or 1080
    pcall(function()
        for key, h in pairs(holders) do
            local k = UIParent:GetHeight() / design
            local bx, by = Base(key, k)
            h:ClearAllPoints()
            local x, y = (bx + Num(key, "X")) * k, (by + Num(key, "Y")) * k
            if key == BARS and Opt(key, "Grow") == "down" then
                -- growing down, held by its top: the first bar stays where it was
                h:SetPoint("TOP", UIParent, "BOTTOM", x, y + Num(key, "Size"))
            elseif key ~= BARS and Opt(key, "Layout") ~= "arch" and (Opt(key, "Grows") == "right"
                or Opt(key, "Grows") == "left") then
                -- (Grows) held by an end: where one icon would stand
                -- centred, its end; the bar widens the other way
                local half = Num(key, "Size") / 2
                if Opt(key, "Grows") == "right" then
                    h:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", x - half, y)
                else
                    h:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOM", x + half, y)
                end
            else
                h:SetPoint("BOTTOM", UIParent, "BOTTOM", x, y)
            end
            local v = viewers[key]
            if v then
                Fit(v, key)
                v:ClearAllPoints()
                v:SetPoint("CENTER", h, "CENTER", 0, 0)
            end
        end
    end)
    placing = false
    for key in pairs(holders) do Arrange(key) end
end
display.Place = Place

-- ---------------------------------------------------------------- the fade
-- Each viewer's alpha: whole, but under Minimal OoC Mode; whole while the
-- Cooldown Manager or Edit Mode is open, so it can be seen to be set. The
-- alpha alone, so it is allowed in combat.
local faders, goals = {}, {}   -- by the frame faded: a viewer, or the simulation's
display.faders = faders
local inCombat = false
display.simCombat = false       -- the simulation playing a fight, for Minimal

-- Minimal OoC Mode (Shared > Immersion Mode): every viewer faded out of
-- combat, back for what is ticked; each viewer at its own fade time.
local function Minimal() return ns.db.cdmMinimal and true or false end

-- (2026-12-05, the user's) the viewers' own Visibility gone from the page,
-- and a value stored from before not heeded: whole, but under Minimal
local function Wanted(key)
    if not Minimal() then return true end
    local s = _G.CooldownViewerSettings
    local e = _G.EditModeManagerFrame
    if (s and s:IsShown()) or (e and e:IsShown()) then return true end
    local over = holders[key]:IsMouseOver()
    local fighting = inCombat or (sims[key] ~= nil and display.simCombat)
    local db = ns.db
    return fighting
        or (db.cdmMinimalTarget and UnitExists("target"))
        or (db.cdmMinimalHurt and ns.PlayerHurt and ns.PlayerHurt())
        or (db.cdmMinimalGroup and IsInGroup())
        or (db.cdmMinimalMouse and over)
        or false
end

-- The viewer's alpha, or, while the simulation runs, the simulation's (the
-- viewer then out of sight)
local function Fader(f)
    faders[f] = faders[f] or ns.Fader(f)
    return faders[f]
end
-- at nothing on In combat, out of the pointer's way: no tooltips, as the
-- pointer cannot wake it; back the moment it is wanted, before it fades in
local function Touch(key, f)
    touches[f] = touches[f] or ns.Untouchable(f, function()
        -- (nothing that wakes it for the pointer: In combat, or Minimal
        -- OoC Mode without mouseover)
        local blind = Minimal() and not ns.db.cdmMinimalMouse
        return blind and goals[f] == 0 and Fader(f).alpha == 0
    end)
    touches[f].name = touches[f].name or ("cdm " .. tostring(key))
    return touches[f]
end
local function Fade(key, now)
    local v, sim = viewers[key], sims[key]
    local f = sim and sim.root or v
    if not f then return end
    if sim and v and now then
        Fader(v):Go(0, 0)
        goals[v] = 0
        Touch(key, v):Update()
    end
    local faded = Minimal() and (tonumber(ns.db.cdmMinimalAlpha) or 0) or 1
    local goal = Wanted(key) and 1 or math.max(0, math.min(1, faded))
    if goals[f] == goal and not now then return end
    goals[f] = goal
    local touch = Touch(key, f)
    Fader(f):Go(goal, not now and Num(key, "FadeTime") or 0, function() touch:Update() end)
    touch:Update()
end
display.Fade = Fade

local function FadeAll(now)
    for key in pairs(holders) do Fade(key, now) end
    -- (Edit Mode or the window opened or shut: Only while cooling's icons)
    for item, d in pairs(deco) do
        if type(d) == "table" then display.Only(item, d) end
    end
    Hold()
end

-- the pointer over a viewer whose Visibility asks for it: a look each tenth
local watch = CreateFrame("Frame")
watch:Hide()
local since = 0
watch:SetScript("OnUpdate", function(_, dt)
    since = since + dt
    if since < 0.1 then return end
    since = 0
    FadeAll()
end)
local function Watch()
    local any = false
    for key in pairs(holders) do
        local mouse = Minimal() and ns.db.cdmMinimalMouse
        any = any or ((viewers[key] or sims[key]) and mouse and true or false)
    end
    watch:SetShown(any)
end

ns.On("PLAYER_REGEN_DISABLED", function() inCombat = true; FadeAll() end)
ns.On("PLAYER_REGEN_ENABLED", function() inCombat = false; FadeAll() end)
-- what brings the Minimal OoC Mode's viewers back
local function Minimally() if Minimal() then FadeAll() end end
ns.On("PLAYER_TARGET_CHANGED", Minimally)
ns.On("GROUP_ROSTER_UPDATE", Minimally)
local health = CreateFrame("Frame")
health:RegisterUnitEvent("UNIT_HEALTH", "player")
health:SetScript("OnEvent", Minimally)
for _, key in ipairs({ "cdmMinimal", "cdmMinimalAlpha", "cdmMinimalTarget", "cdmMinimalHurt", "cdmMinimalGroup",
    "cdmMinimalMouse" }) do
    ns.OnSetting(key, function()
        Watch()
        FadeAll(true)
    end)
end

-- ------------------------------------------------------------- the options
-- A viewer's option changed: its icons dressed again and laid out again;
-- its size placed (out of combat); its fade. Its place is movers.lua's.
local BY_LETTER = {}
for _, v in ipairs(ALL) do BY_LETTER[v[1]] = v[2] end
ns.OnAnySetting(function(setting)
    local letter, field = tostring(setting):match("^cdm([EUBT])(%u%a*)$")
    local key = letter and BY_LETTER[letter]
    if not key or not List(key) or field == "X" or field == "Y" then return end
    if field == "FadeTime" then
        Watch()
        Fade(key, true)
        return
    end
    for _, item in ipairs(List(key)) do Restyle(item) end
    if field == "Size" or field == "Grows" or field == "Layout" or (key == BARS and field == "Grow") then
        if sims[key] then sims[key].Resize() end
        ns.OutOfCombat(Place)
    end
    Arrange(key)
end)

-- ------------------------------------------------------ the last seconds
-- (2026-12-05, the user's) Red in last seconds and Pulse in last seconds,
-- as the auras' (console/auras.lua): each running icon of a viewer with
-- either on, ten times a second. The colour and the throb's alpha are the
-- client's evaluation of the icon's time against the viewer's curves,
-- handed on untested; the throb's wave is the clock's, as the auras' is.
local function Wave(at) return 0.65 + 0.35 * math.abs(math.sin(at * 3)) end
local lastWait = 0
local ticker = CreateFrame("Frame")
ticker:SetScript("OnUpdate", function(_, elapsed)
    lastWait = lastWait - elapsed
    if lastWait > 0 then return end
    lastWait = 0.1
    local wave
    for item, d in pairs(deco) do
        if type(d) == "table" and not d.bar and d.active and d.dur and item.Cooldown then
            local key = d.key
            local red, throb = Opt(key, "CdColor"), Opt(key, "Pulse")
            if red or throb then
                local c = Curves(key)
                if red and c.red then
                    local ok = pcall(function()
                        local colour = d.dur:EvaluateRemainingDuration(c.red)
                        local r, g, b = colour:GetRGB()
                        for _, fs in ipairs(CooldownTexts(item.Cooldown)) do fs:SetTextColor(r, g, b) end
                    end)
                    if not ok then Plain(item, d) end
                end
                if throb and c.throb then
                    Throb(item, d)
                    wave = wave or Wave(GetTime())
                    d.throbFrame:SetAlpha(1 - wave)
                    if not pcall(function() d.throb:SetAlpha(d.dur:EvaluateRemainingDuration(c.throb)) end) then
                        d.throb:SetAlpha(0)
                    end
                elseif d.throb then
                    d.throb:SetAlpha(0)
                end
            end
        end
    end
end)
display.Deco = function(item) return deco[item] end   -- (the harness's)
display.Tick = function() lastWait = 0; ticker:GetScript("OnUpdate")(ticker, 0) end   -- (the harness's)

-- a totem dropped or gone: the bars' names again, once the game has
-- refreshed them
ns.On("PLAYER_TOTEM_UPDATE", function()
    local items = viewers[BARS] and Items(viewers[BARS])
    for _, item in ipairs(items or {}) do FillSoon(item) end
end)

-- ------------------------------------------------------------- the takeover
local function Adopt(key)
    local v = Viewer(key)
    if not v or viewers[key] then return end
    viewers[key] = v
    -- Edit Mode's own box for the viewer (its Selection) is sized to the
    -- game's grid, which no longer holds the icons: it drew inside our mover,
    -- which covers them where they are. Out of sight and let through to the
    -- mover; Edit Mode never sets either itself. Widget state only, no field
    -- written on the game's frames, so nothing is tainted.
    local box = v.Selection
    if box and box.SetAlpha then
        box:SetAlpha(0)
        if box.EnableMouse then box:EnableMouse(false) end
    end
    DressAll(v, key)
    if v.OnAcquireItemFrame then
        hooksecurefunc(v, "OnAcquireItemFrame", function(_, item) Dress(item, key) end)
    end
    if v.RefreshLayout then
        hooksecurefunc(v, "RefreshLayout", function()
            DressAll(v, key)
            ns.OutOfCombat(Place)
        end)
    end
    -- the game's grid laying the icons out: ours over it, after
    local ok, c = pcall(function() return v.GetItemContainerFrame and v:GetItemContainerFrame() end)
    c = ok and c or v
    if c and c.Layout then
        hooksecurefunc(c, "Layout", function() Arrange(key) end)
    end
    -- Edit Mode (or the game) moving it: back on its holder once combat allows
    hooksecurefunc(v, "SetPoint", function()
        if not placing then ns.OutOfCombat(Place) end
    end)
    Fade(key, true)
end

local function AdoptAll()
    for _, v in ipairs(ALL) do Adopt(v[2]) end
    if next(viewers) then
        started = true
        ns.OutOfCombat(Place)
        Watch()
        -- the Cooldown Manager's window showing each viewer whole while open
        local s = _G.CooldownViewerSettings
        if s and s.HookScript and not deco[s] then
            deco[s] = true
            s:HookScript("OnShow", function() FadeAll(true) end)
            s:HookScript("OnHide", function() FadeAll(true) end)
        end
    end
end
display.Adopt = AdoptAll

local function Start()
    if not (ns.db.cdmWindow and ns.db.cdmDisplay) then return end
    inCombat = InCombatLockdown and InCombatLockdown() or false
    AdoptAll()
    ns.On("ADDON_LOADED", function(_, name)
        if name == "Blizzard_CooldownViewer" then AdoptAll() end
    end)
    local e = _G.EditModeManagerFrame
    if e and e.HookScript then
        e:HookScript("OnShow", function() FadeAll(true) end)
        e:HookScript("OnHide", function() FadeAll(true) end)
    end
end

-- The simulation's icons (cooldowns/simulate.lua) standing in for a
-- viewer's: { root, items, Resize }, or nil to give the viewer back. The
-- holders are placed for it even with no viewer.
function display.Simulate(key, sim)
    sims[key] = sim
    if sim then
        for _, item in ipairs(sim.items) do Dress(item, key) end
    end
    ns.OutOfCombat(Place)
    Arrange(key)
    Watch()
    Fade(key, true)
end

ns.On("PLAYER_LOGIN", Start)
