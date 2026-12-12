-- Unbound (2026-11-27): the Reticule's frames and bars with no console under
-- them. The Reticule's tables are loaded as they are (console/frame.lua's
-- ApplyLightProfile), so every piece is drawn as it is there; then each is
-- taken off the console onto a holder of its own, placed and scaled on its
-- own in Edit Mode (movers.lua):
--
--   player, target   the unit windows, each in a rim of its own
--   xp               the experience and reputation halves, side by side
--   bar1 .. bar8     the action bars (bars/free.lua)
--   cast, power      the lower row's cast bar and class resource
--
-- A holder is the console's child, so it fades with it (console/fade.lua)
-- and takes its scale, the art's share of the screen: a holder's place is in
-- design units, as the console's is. The console itself shows nothing: its
-- art and combat tint are hidden. It holds secure buttons, so a holder only
-- moves out of combat.
--
-- The windows are placed through ns.PlaceOn: a window a holder took is laid
-- on the holder, at its place in the holder's span.
local _, ns = ...

local console = ns.console

-- Where each piece stands by default: its point, the screen's point, and
-- the offset in design units (a 1080-high screen). The player and target
-- either side of the middle over the bars; bars 4 and 5 upright on the
-- right edge, 6 to 8 on the left.
local AT = {
    player = { "BOTTOMRIGHT", "BOTTOM", -110, 200 },
    target = { "BOTTOMLEFT", "BOTTOM", 110, 200 },
    xp = { "BOTTOM", "BOTTOM", 0, 4 },
    cast = { "BOTTOM", "BOTTOM", 0, 260 },
    power = { "BOTTOM", "BOTTOM", 0, 172 },
    bar1 = { "BOTTOM", "BOTTOM", 0, 16 },
    bar2 = { "BOTTOM", "BOTTOM", 0, 64 },
    bar3 = { "BOTTOM", "BOTTOM", 0, 104 },
    bar4 = { "RIGHT", "RIGHT", -6, 0 },
    bar5 = { "RIGHT", "RIGHT", -48, 0 },
    bar6 = { "LEFT", "LEFT", 6, 0 },
    bar7 = { "LEFT", "LEFT", 48, 0 },
    bar8 = { "LEFT", "LEFT", 90, 0 },
}
ns.UNBOUND_AT = AT
-- (2026-11-29) bar 1 taller by its two strips (bars/free.lua): the bars
-- over it lifted by as much
local LIFT = { bar2 = true, bar3 = true }

-- The windows each holder takes: (window, side) pairs.
local TAKES = {
    player = { { "unit", -1 } },
    target = { { "unit", 1 } },
    xp = { { "xp", -1 }, { "xp", 1 } },
}

local holders = {}
ns.unboundHolders = holders
local Shape
-- by window and side: the holder, and the span's top left in the console's
-- window units (x from the centre line, y down from the top)
local taken = {}

local function Number(key, default)
    local v = tonumber(ns.db and ns.db[key])
    return v or default
end

-- Place a holder where its options say: its default, moved by its offset,
-- at its scale. The offset is in design units; SetPoint's are the holder's
-- own, so it is divided by its scale (as console/frame.lua's Rescale).
function ns.PlaceUnbound(id)
    local h = holders[id]
    if not h then return end
    ns.OutOfCombat(function()
        local at = AT[id]
        local lift = LIFT[id] and ns.unboundStrips and 2 * (ns.FREE_BAND or 0) or 0
        local k = Number(id .. "Scale", 1)
        if k <= 0 then k = 1 end
        h:SetScale(k)
        h:ClearAllPoints()
        -- (2026-12-12) the pieces standing on the screen's foot rise clear
        -- of the overhead standing there, together, keeping their spacing
        if at[2] == "BOTTOM" and ns.OverheadRoom then lift = lift + ns.OverheadRoom() end
        local x, y = at[3] + Number(id .. "X", 0), at[4] + lift + Number(id .. "Y", 0)
        h:SetPoint(at[1], UIParent, at[2], x / k, y / k)
        -- (2026-11-30, the user's: the box scaled, the frame did not) what
        -- the holder took, laid again at its scale
        for _, ws in ipairs(TAKES[id] or {}) do
            local t = taken[ws[1]] and taken[ws[1]][ws[2]]
            for region in pairs(t and t.regions or {}) do ns.PlaceOn(region, console, ws[1], ws[2]) end
        end
    end)
end

-- A holder for a piece: the console's child, w by h, at its place (placed
-- again as its options change: movers.lua).
function ns.UnboundHolder(id, w, h, parent)
    local f = holders[id]
    if not f then
        f = CreateFrame("Frame", "MedalUIUnbound_" .. id, parent or console)
        f:SetFrameLevel(console:GetFrameLevel() + 1)
        holders[id] = f
    end
    ns.OutOfCombat(function() f:SetSize(w, h) end)
    ns.PlaceUnbound(id)
    return f
end

-- A rim round a window: an ink band outside its edge, a gold hairline
-- outside that. Edges only, so the window's own backing shows through.
local INK, RIM = 2, 1
local function Band(f, d, w, c)
    local o = d + w
    for _, e in ipairs({
        { "TOPLEFT", -o, o, "TOPRIGHT", o, d },             -- top
        { "BOTTOMLEFT", -o, -d, "BOTTOMRIGHT", o, -o },     -- bottom (its top left from the foot's)
        { "TOPLEFT", -o, d, "BOTTOMLEFT", -d, -d },         -- left
        { "TOPRIGHT", d, d, "BOTTOMRIGHT", o, -d },         -- right
    }) do
        local t = f:CreateTexture(nil, "BACKGROUND")
        t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
        t:SetPoint("TOPLEFT", f, e[1], e[2], e[3])
        t:SetPoint("BOTTOMRIGHT", f, e[4], e[5], e[6])
    end
end
-- (2026-11-30, the user's) what a holder wears, the rim and the ink, on a
-- frame of its own: the target's goes with the target (unbound_units.lua),
-- which a holder, the anchor of a secure window, could not do in combat
local function Dress(f)
    if not f.dress then
        f.dress = CreateFrame("Frame", nil, f)
        f.dress:SetAllPoints()
    end
    return f.dress
end
local function Rim(f)
    local d = Dress(f)
    Band(d, 0, INK, ns.colors.ink)
    Band(d, INK, RIM, ns.gold.dark)
    f.rimmed = true
end

-- (2026-11-30, the user's) The player's and target's windows carry a face
-- at their outer end and a cast strip under them (console/unbound_units.lua),
-- all in the one rim: the holder spans the face, a gap, and the window over
-- its strip. The face is as tall as the window and strip together.
local FACE_GAP, CAST_GAP = 2, 2
ns.UNBOUND_CAST_H = 10
ns.UNBOUND_FACE_GAP = FACE_GAP
local UNIT = { player = true, target = true }

-- The room under a window its cast strip takes (none while it is off).
function ns.UnboundCastRoom()
    if not (ns.unbound and ns.db.unitCast ~= false) then return 0 end
    local h = ns.CastHeight and ns.CastHeight("unit", ns.UNBOUND_CAST_H) or ns.UNBOUND_CAST_H
    return CAST_GAP + h
end
ns.UNBOUND_CAST_GAP = CAST_GAP

-- The face's side: the window's height and the strip's room.
function ns.UnboundFace()
    local _, _, _, h = ns.Rect("unit", -1)
    return h + ns.UnboundCastRoom()
end

-- The room past a window's outer end a row outside must clear: the face,
-- its gap, and the rim (editor.lua's OutRow). None but on Unbound's units.
function ns.UnboundUnitRoom(b)
    if not (ns.unbound and b and UNIT[b.unit] and holders[b.unit]) then return 0 end
    return ns.UnboundFace() + FACE_GAP + INK + RIM
end

-- The ink between the pieces in the rim: the face's column (with its gap)
-- and the strip's row under the window; the window's own backing shows
-- through the rest.
local function Fills(f, side, winW)
    if not f.fills then
        f.fills = {}
        for i = 1, 2 do
            local t = Dress(f):CreateTexture(nil, "BACKGROUND")
            local c = ns.colors.ink
            t:SetColorTexture(c[1], c[2], c[3], 1)
            f.fills[i] = t
        end
    end
    local face, room = ns.UnboundFace() + FACE_GAP, ns.UnboundCastRoom()
    local outer, inner = side == 1 and "RIGHT" or "LEFT", side == 1 and "LEFT" or "RIGHT"
    local col, row = f.fills[1], f.fills[2]
    col:ClearAllPoints()
    col:SetPoint("TOP" .. outer, f, "TOP" .. outer, 0, 0)
    col:SetPoint("BOTTOM" .. outer, f, "BOTTOM" .. outer, 0, 0)
    col:SetWidth(face)
    row:ClearAllPoints()
    row:SetPoint("BOTTOM" .. inner, f, "BOTTOM" .. inner, 0, 0)
    row:SetSize(winW, math.max(room, 0.001))
    row:SetShown(room > 0)
end

-- The pointer over any of the holders (console/fade.lua's mouseover)
function ns.UnboundOver()
    for _, f in pairs(holders) do
        if f:IsVisible() and f:IsMouseOver() then return true end
    end
    return false
end

-- Lay a window on its holder, else on the console as ever. (2026-11-29)
-- With the bars built, both experience halves lie on bar 1's beam
-- (bars/free.lua), one over the other: console/xp.lua shows one of them.
local placeOn = ns.PlaceOn
function ns.PlaceOn(region, on, name, side)
    if name == "xp" and ns.unboundStrips then
        local ref, b = ns.barRefs.xp, ns.unboundBeam
        region:ClearAllPoints()
        if ref and b then
            region:SetPoint("TOPLEFT", ref[1], ref[2], b[1], b[3])
            region:SetPoint("BOTTOMRIGHT", ref[1], ref[2], b[2], b[4])
        end
        return
    end
    local t = taken[name] and taken[name][side]
    if not t then return placeOn(region, on, name, side) end
    local x, y, w, h = ns.Rect(name, side)
    local bleed = ns.windowBleed[name] or 0
    -- (2026-11-30) at the holder's scale: a frame takes it (its children,
    -- the auras, the face, with it); a texture, its parent's, is laid in
    -- its parent's units
    local parent = region:GetParent()
    local k = t.holder:GetEffectiveScale() / (parent and parent:GetEffectiveScale() or 1)
    local frame = region.IsObjectType and region:IsObjectType("Frame")
    if frame then
        region:SetScale(k)
        k = 1
    end
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT", t.holder, "TOPLEFT", (x - t.x) * k, -(y - t.y - bleed) * k)
    region:SetSize(w * k, (h + 2 * bleed) * k)
    -- (laid again as the holder's scale changes: PlaceUnbound)
    t.regions = t.regions or {}
    t.regions[region] = true
end

-- A holder spans the windows it takes; the player's and target's the face
-- and gap past the window's outer end, and the strip's room under it.
Shape = function(id)
    local list = TAKES[id]
    local x0, y0, x1, y1
    for _, ws in ipairs(list) do
        local x, y, w, h = ns.Rect(ws[1], ws[2])
        x0, y0 = math.min(x0 or x, x), math.min(y0 or y, y)
        x1, y1 = math.max(x1 or x + w, x + w), math.max(y1 or y + h, y + h)
    end
    local w, h, left = x1 - x0, y1 - y0, x0
    if UNIT[id] then
        local side, face = list[1][2], ns.UnboundFace() + FACE_GAP
        -- the face on the left of the player's (its outer end): the window
        -- that far in from the holder's left
        if side == -1 then left = x0 - face end
        Fills(holders[id] or ns.UnboundHolder(id, w, h), side, w)
        w, h = w + face, h + ns.UnboundCastRoom()
    end
    local f = ns.UnboundHolder(id, w, h)
    if id ~= "xp" and not f.rimmed then Rim(f) end
    for _, ws in ipairs(list) do
        taken[ws[1]] = taken[ws[1]] or {}
        local was = taken[ws[1]][ws[2]]
        taken[ws[1]][ws[2]] = { holder = f, x = left, y = y0, regions = was and was.regions }
    end
end

-- Take the pieces off the console: after the Reticule's tables are in
-- (settings.lua, at ADDON_LOADED), before anything is laid at login.
function ns.Unbind()
    -- the console shows nothing of its own, and has no grid
    if ns.consoleArtFrame then ns.consoleArtFrame:Hide() end
    ns.bar7 = nil
    -- (2026-11-29, the user's) with the action bars built, bar 1 in
    -- Blizzard's style carries the lower row over its buttons and one
    -- experience bar under them (bars/free.lua): no holders of their own
    ns.unboundStrips = ns.db.actionBar and true or false
    if not ns.unboundStrips then
        -- the lower row stands alone: its window from its holder's foot
        local low = ns.barLow
        local lowW, lowH = low[2] - low[1], low[3] - low[4]
        ns.barLow = { 0, lowW, lowH, 0 }
        for _, id in ipairs({ "cast", "power" }) do
            ns.barRefs[id] = { ns.UnboundHolder(id, lowW, lowH), "BOTTOMLEFT" }
        end
    end
    -- the windows: each holder spans the ones it takes
    for id in pairs(TAKES) do
        if not (id == "xp" and ns.unboundStrips) then Shape(id) end
    end
    -- the faces and strips on the player's and target's windows
    if ns.UnboundUnits then ns.UnboundUnits() end
    -- the window backings, the unit frames and the halves, onto them
    if ns.RelayoutUnits then ns.RelayoutUnits() end
    if ns.RelayoutXP then ns.RelayoutXP() end
    if ns.RelayBackings then ns.RelayBackings() end
end

-- The player's and target's holders again, as their strips' room changed
-- (its option, its height in the editor): out of combat, the windows being
-- secure buttons.
function ns.RelayUnbound()
    if not ns.unbound then return end
    ns.OutOfCombat(function()
        for id in pairs(UNIT) do Shape(id) end
        if ns.RelayoutUnits then ns.RelayoutUnits() end
        if ns.RelayBackings then ns.RelayBackings() end
        if ns.LayUnboundUnits then ns.LayUnboundUnits() end
        -- the rows outside, past the face again (editor.lua's OutRow)
        local E = ns.editor
        if E and E.byId and E.byId.unit then E.Apply(E.byId.unit) end
    end)
end
