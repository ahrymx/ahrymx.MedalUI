-- The bags' iron (2026-12-04, the user's pick "C2b" of
-- /workspace/bags-C2b-iron-plates.png: "C's idea, but a more iron style
-- akin to bar1 unbound profile and the zone tabs foot plate"): Unbound bar
-- 1's plate (media/bar, art/bars/gen_plate.py) as a window, its pieces cut
-- into it. The face is the bags' own (media/bags/face, art/bags/gen_bags.py),
-- one wide tile ("texture repeats too much" with bar 1's). (Round 4, their
-- pick "D2" of /workspace/bags-axis-sheet.png) all of it iron: the face
-- brushed, bar 1's pieces greyed (media/bags' copies), and the head the
-- house's floating head in iron (I.Head).
--
--   I.Box(frame)                 the window as a plate: bar 1's rim round its
--                                edge (its outer edge on the frame's), the
--                                face under it, tiled to the frame's size
--   I.Plate(parent)              a slim plate, as the Zone tab's foot plate:
--                                anchor it and give it its height
--   I.Recess(owner, region, h)   a recess cut round a region h high (22, 16
--                                or 12): its ends at the art's scale, its
--                                middle stretched; .Show / .Hide / .SetShown
--   I.Socket(owner, region)      a button's recess round a slot (bar 1's)
--   I.Well(owner, region)        the same recess round a box of any shape: its
--                                corners at the art's scale, its sides stretched
--   I.Key(owner, region, layer, sub)  a raised iron key over region (its art
--                                media/bags/key: ends a quarter of it, the
--                                middle stretched); .SetAlpha, .SetBlendMode
--   I.Medallion(parent, size, glyph)  an ink face, the glyph, the Glint bezel
--   I.Rule(owner)                bar 1's engraved rule, to place
--   I.Engrave(fs)                words cut into the iron: a dark line over them
--   I.Head(frame, right)         the head: a band HEAD_H tall across the top,
--                                the step under it at the left (by the
--                                medallion), a gold line along the band's foot;
--                                right: a second step under it at the right,
--                                that wide (the step's art mirrored, its run
--                                stretched), the gold line between the two
local _, ns = ...

local I = {}
ns.iron = I

local BAGS = ns.media .. "bags\\"
local BAR = BAGS                -- bar 1's pieces, in iron (gen_bags.py's copies)
local UA = 224 / 80             -- bar 1's art rows a game unit (its grain)
local EDGE, JOIN, CUT = 16, 48, 24      -- the plate's outer edge, its end's width, its corners' cut (art columns)
local BODY = { 246 / 256, 250 / 256 }   -- the body column: the rim alone
local TOP, BOT = 64, 192                -- the end's rows: its top corner, the side stretched, its foot corner
local RIM = 13                          -- the rim's bar, in art columns: the face starts past it
local FACE_UNITS = 512 / 1.2            -- the face's tile, in game units (gen_bags.py's FACE_UA)
local PAD = 1.5                         -- a recess round its box (gen_plate.py's SEAT_PAD, SOCK_PAD)
local HEIGHTS = { 12, 16, 22 }          -- the recesses made (gen_bags.py)
local HEAD_H, HEAD_UNITS = 30, 120      -- the head's band: its height, its tile across (gen_bags.py)
local STEP_W, STEP_H, STEP_TOP = 72, 18, 16     -- the step's box; its foot under the band's
local STEP_X = 66               -- where the step's slant meets the band (gen_bags.py's STEP): the gold line's start
local END_W = 15                                -- the band's ends, their corners cut (head-end)
-- the band as it shows, the rim over its top: its middle, down from the top
I.UA, I.HEAD_H, I.STEP = UA, HEAD_H, STEP_TOP
I.HEAD_MID = (RIM / UA + HEAD_H - 1) / 2

local function Tex(owner, layer, sub, file)
    local t = owner:CreateTexture(nil, layer, nil, sub)
    if file then t:SetTexture(file) end
    return t
end

-- the face, tiled from the region's top left at its size
function I.Tile(t, w, h)
    if not (w and h) or w <= 0 or h <= 0 then return end
    t:SetTexCoord(0, w / FACE_UNITS, 0, h / FACE_UNITS)
end

local function Face(owner, layer, sub)
    local t = Tex(owner, layer or "BACKGROUND", sub or -8)
    t:SetTexture(BAGS .. "face", "REPEAT", "REPEAT")
    if t.SetHorizTile then t:SetHorizTile(true) end
    if t.SetVertTile then t:SetVertTile(true) end
    return t
end

-- ------------------------------------------------------------ the window
function I.Box(frame)
    local box = {}
    local px = 1 / UA
    local out = EDGE * px                       -- the art's shadow, past the frame
    local ew = JOIN * px
    -- the face, inside the rim's bar (the cut corners' too)
    box.face = Face(frame)
    box.face:SetPoint("TOPLEFT", RIM * px, -RIM * px)
    box.face:SetPoint("BOTTOMRIGHT", -RIM * px, RIM * px)
    -- the rim: the end's columns down each side (the right mirrored), the
    -- body column along the top and the foot
    local function piece(u0, u1, v0, v1)
        local t = Tex(frame, "BACKGROUND", -6, BAR .. "plate")
        t:SetTexCoord(u0, u1, v0 / 256, v1 / 256)
        return t
    end
    for side = 1, 2 do
        local left = side == 1
        local u0, u1 = left and 0 or JOIN / 256, left and JOIN / 256 or 0
        local h = left and "LEFT" or "RIGHT"
        local x = left and -out or out
        local top = piece(u0, u1, 0, TOP)
        top:SetSize(ew, TOP * px)
        top:SetPoint("TOP" .. h, x, out)
        local foot = piece(u0, u1, BOT, 256)
        foot:SetSize(ew, (256 - BOT) * px)
        foot:SetPoint("BOTTOM" .. h, x, -out)
        local mid = piece(u0, u1, TOP, BOT)
        mid:SetPoint("TOP" .. h, top, "BOTTOM" .. h)
        mid:SetPoint("BOTTOM" .. h, foot, "TOP" .. h)
        mid:SetWidth(ew)
        box[left and "left" or "right"] = { top = top, mid = mid, foot = foot }
    end
    box.top = piece(BODY[1], BODY[2], 0, TOP)
    box.top:SetHeight(TOP * px)
    box.top:SetPoint("TOPLEFT", box.left.top, "TOPRIGHT")
    box.top:SetPoint("TOPRIGHT", box.right.top, "TOPLEFT")
    box.foot = piece(BODY[1], BODY[2], BOT, 256)
    box.foot:SetHeight((256 - BOT) * px)
    box.foot:SetPoint("BOTTOMLEFT", box.left.foot, "BOTTOMRIGHT")
    box.foot:SetPoint("BOTTOMRIGHT", box.right.foot, "BOTTOMLEFT")
    local function Fit()
        I.Tile(box.face, frame:GetWidth() - 2 * RIM * px, frame:GetHeight() - 2 * RIM * px)
    end
    frame:HookScript("OnSizeChanged", Fit)
    box.Fit = Fit
    Fit()
    return box
end

-- ------------------------------------------------------- the slim plate
-- (the Zone tab's step row's, strips/zoneroute.lua: its ends plate-foot,
-- square at the top, the body column's rim between; the face under it)
function I.Plate(parent)
    local row = CreateFrame("Frame", nil, parent)
    row.face = Face(row, "BACKGROUND", -3)
    row.endL = Tex(row, "BACKGROUND", -2, BAR .. "plate-foot")
    row.endL:SetTexCoord(0, JOIN / 256, 0, 1)
    row.endR = Tex(row, "BACKGROUND", -2, BAR .. "plate-foot")
    row.endR:SetTexCoord(JOIN / 256, 0, 0, 1)
    row.body = Tex(row, "BACKGROUND", -2, BAR .. "plate")
    row.body:SetTexCoord(BODY[1], BODY[2], 0, 1)
    -- laid at its height: the art's 224 plate rows the row's height
    local function Lay()
        local h = row:GetHeight()
        if not h or h <= 0 then return end
        local px = h / 224
        local out = EDGE * px
        row.endL:ClearAllPoints()
        row.endL:SetSize(JOIN * px, 256 * px)
        row.endL:SetPoint("TOPLEFT", -out, out)
        row.endR:ClearAllPoints()
        row.endR:SetSize(JOIN * px, 256 * px)
        row.endR:SetPoint("TOPRIGHT", out, out)
        row.body:ClearAllPoints()
        row.body:SetPoint("TOPLEFT", row.endL, "TOPRIGHT")
        row.body:SetPoint("TOPRIGHT", row.endR, "TOPLEFT")
        row.body:SetHeight(256 * px)
        row.face:ClearAllPoints()
        row.face:SetPoint("TOPLEFT", RIM * px, -RIM * px)
        row.face:SetPoint("BOTTOMRIGHT", -RIM * px, RIM * px)
        I.Tile(row.face, row:GetWidth() - 2 * RIM * px, h - 2 * RIM * px)
    end
    row:SetScript("OnSizeChanged", Lay)
    row.Lay = Lay
    return row
end

-- --------------------------------------------------------- the recesses
-- The art's recess for a box h high: 128 x 64 for (2h + 3) x (h + 3) units,
-- so its ends, a quarter of its columns each, are (2h + 3) / 4 units wide
-- for h + 3 tall. (2026-12-04, polished) laid round region, dx out at its
-- sides (a pair: { left, right }) and dy above and below it (PAD when
-- left out); its ends as wide as
-- the art's for the height drawn, so their corners keep their cut (made
-- for a 22 and drawn 22 tall, they were stretched across).
function I.Recess(owner, region, h, layer, sub, dx, dy)
    local made = HEIGHTS[#HEIGHTS]
    for _, v in ipairs(HEIGHTS) do
        if v >= h then made = v break end
    end
    local file = BAGS .. "recess-" .. made
    local lx, rx = dx or PAD, dx or PAD
    if type(dx) == "table" then lx, rx = dx[1], dx[2] end
    local ry = dy or PAD
    local ratio = (2 * made + 3) / (4 * (made + 3))
    local r = {}
    for i, part in ipairs({ { 0, 0.25 }, { 0.495, 0.505 }, { 0.75, 1 } }) do
        local t = Tex(owner, layer or "BACKGROUND", sub or 1, file)
        t:SetTexCoord(part[1], part[2], 0, 1)
        r[i] = t
    end
    local left, mid, right = r[1], r[2], r[3]
    left:SetPoint("TOPLEFT", region, "TOPLEFT", -lx, ry)
    left:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", -lx, -ry)
    right:SetPoint("TOPRIGHT", region, "TOPRIGHT", rx, ry)
    right:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", rx, -ry)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    r.left, r.mid, r.right = left, mid, right
    -- the ends' width from the height drawn: the region's (h when unset)
    function r.Fit()
        local rh = region:GetHeight()
        local drawn = ((rh and rh > 0) and rh or h) + 2 * ry
        left:SetWidth(drawn * ratio)
        right:SetWidth(drawn * ratio)
    end
    r.Fit()
    function r.SetShown(on) for _, t in ipairs(r) do t:SetShown(on) end end
    function r.Show() r.SetShown(true) end
    function r.Hide() r.SetShown(false) end
    function r.SetAlpha(a) for _, t in ipairs(r) do t:SetAlpha(a) end end
    return r
end

function I.Key(owner, region, layer, sub)
    local k = {}
    for i, part in ipairs({ { 0, 0.25 }, { 0.495, 0.505 }, { 0.75, 1 } }) do
        local t = Tex(owner, layer or "BORDER", sub or 0, BAGS .. "key")
        t:SetTexCoord(part[1], part[2], 0, 1)
        k[i] = t
    end
    local left, mid, right = k[1], k[2], k[3]
    -- the art's end: 32 of its 64 rows' width, so half the height drawn
    local cap = (region:GetHeight() or 22) / 2
    left:SetPoint("TOPLEFT", region)
    left:SetPoint("BOTTOMLEFT", region)
    left:SetWidth(cap)
    right:SetPoint("TOPRIGHT", region)
    right:SetPoint("BOTTOMRIGHT", region)
    right:SetWidth(cap)
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    function k.SetAlpha(a) for _, t in ipairs(k) do t:SetAlpha(a) end end
    function k.SetBlendMode(m) for _, t in ipairs(k) do t:SetBlendMode(m) end end
    return k
end

-- bar 1's socket in nine: 128 art pixels for 36 + 2 PAD units, its corners
-- WELL_CUT pixels square
local WELL_CUT, WELL_UNITS = 18, 36 + 2 * PAD
function I.Well(owner, region, layer, sub)
    local c, u = WELL_CUT / 128, WELL_CUT / 128 * WELL_UNITS
    local w = {}
    local cols = { { 0, c }, { c, 1 - c }, { 1 - c, 1 } }
    for row = 1, 3 do
        for col = 1, 3 do
            local t = Tex(owner, layer or "BACKGROUND", sub or -8, BAR .. "socket")
            t:SetTexCoord(cols[col][1], cols[col][2], cols[row][1], cols[row][2])
            w[(row - 1) * 3 + col] = t
        end
    end
    local tl, tr, bl, br = w[1], w[3], w[7], w[9]
    tl:SetPoint("TOPLEFT", region, "TOPLEFT", -PAD, PAD)
    tr:SetPoint("TOPRIGHT", region, "TOPRIGHT", PAD, PAD)
    bl:SetPoint("BOTTOMLEFT", region, "BOTTOMLEFT", -PAD, -PAD)
    br:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", PAD, -PAD)
    for _, t in ipairs({ tl, tr, bl, br }) do t:SetSize(u, u) end
    w[2]:SetPoint("TOPLEFT", tl, "TOPRIGHT")
    w[2]:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
    w[8]:SetPoint("TOPLEFT", bl, "TOPRIGHT")
    w[8]:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
    w[4]:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
    w[4]:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
    w[6]:SetPoint("TOPLEFT", tr, "BOTTOMLEFT")
    w[6]:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    w[5]:SetPoint("TOPLEFT", tl, "BOTTOMRIGHT")
    w[5]:SetPoint("BOTTOMRIGHT", br, "TOPLEFT")
    return w
end

function I.Socket(owner, region, layer, sub)
    local t = Tex(owner, layer or "BACKGROUND", sub or -8, BAR .. "socket")
    t:SetPoint("TOPLEFT", region, "TOPLEFT", -PAD, PAD)
    t:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", PAD, -PAD)
    return t
end

function I.Rule(owner)
    local t = Tex(owner, "ARTWORK", 0, BAR .. "rule")
    t:SetHeight(2)
    return t
end

-- ---------------------------------------------------------- the medallion
-- (the windows' head medallion, window/shell.lua: an ink face lifted at
-- its top, the Glint bezel round it, the glyph bare on it)
function I.Medallion(parent, size, glyph)
    local m = {}
    local ink = ns.colors.ink
    m.face = Tex(parent, "BACKGROUND", 1, ns.media .. "strips\\round")
    m.face:SetSize(size - 4, size - 4)
    if m.face.SetGradient and CreateColor then
        m.face:SetVertexColor(1, 1, 1, 1)
        m.face:SetGradient("VERTICAL", CreateColor(ink[1], ink[2], ink[3], 1),
            CreateColor(ink[1] + 0.07, ink[2] + 0.07, ink[3] + 0.07, 1))
    else
        m.face:SetVertexColor(ink[1] + 0.03, ink[2] + 0.03, ink[3] + 0.03, 1)
    end
    m.rim = ns.Bezel(parent, size, "BORDER", 1)
    m.glyph = Tex(parent, "ARTWORK", 1, ns.media .. "strips\\" .. glyph)
    m.glyph:SetSize(size - 16, size - 16)      -- (the house medallion's icon, window/shell.lua)
    local g = ns.gold.light
    m.glyph:SetVertexColor(g[1], g[2], g[3], 1)
    function m.Place(...)
        m.face:ClearAllPoints()
        m.face:SetPoint(...)
        m.rim:ClearAllPoints()
        m.rim:SetPoint("CENTER", m.face)
        m.glyph:ClearAllPoints()
        m.glyph:SetPoint("CENTER", m.face, "CENTER", 0, 0)
    end
    return m
end

function I.Engrave(fs)
    fs:SetShadowColor(0, 0, 0, 0.9)
    fs:SetShadowOffset(0, 1)
    return fs
end

-- ---------------------------------------------------------------- the head
-- the step's art: its run (stretched for a wider step) and its slant's end,
-- kept at its own width; the slant's top STEP_W - STEP_X from the box's end
local STEP_RUN = 40
function I.Head(frame, right)
    -- (2026-12-04, the user's: "polish up the visual misalignments") the band
    -- and the step under the rim, which runs round them as round the rest:
    -- the band's square ends were over the rim's corners
    local h = {}
    local rim = RIM / UA
    h.band = Tex(frame, "BACKGROUND", -7)
    h.band:SetTexture(BAGS .. "head", "REPEAT", "CLAMP")
    if h.band.SetHorizTile then h.band:SetHorizTile(true) end
    h.band:SetPoint("TOPLEFT", END_W, 0)
    h.band:SetPoint("TOPRIGHT", -END_W, 0)
    h.band:SetHeight(HEAD_H)
    -- its ends cut at the corner as the rim is (the rim's corner shows through)
    for side = 1, 2 do
        local t = Tex(frame, "BACKGROUND", -7, BAGS .. "head-end")
        t:SetSize(END_W, HEAD_H)
        if side == 1 then
            t:SetPoint("TOPLEFT")
        else
            t:SetPoint("TOPRIGHT")
            t:SetTexCoord(1, 0, 0, 1)
        end
        h[side == 1 and "endL" or "endR"] = t
    end
    h.step = Tex(frame, "BACKGROUND", -7, BAGS .. "step")
    h.step:SetSize(STEP_W, STEP_H)
    h.step:SetPoint("TOPLEFT", 0, -(HEAD_H - 1))
    -- the gold line along the band's foot, from the step's slant to the end
    h.hair = Tex(frame, "BORDER", 2)
    h.hair:SetColorTexture(ns.gold.dark[1], ns.gold.dark[2], ns.gold.dark[3], 0.65)
    h.hair:SetHeight(1)
    h.hair:SetPoint("TOPLEFT", STEP_X, -(HEAD_H - 1))
    h.hair:SetPoint("TOPRIGHT", -rim, -(HEAD_H - 1))       -- to the rim's inner edge
    -- (2026-12-04, the user's: "another step on the opposite side of the
    -- medallion, under the buttons") the step mirrored at the right, its
    -- run stretched to right's width, its slant's end as drawn; the gold
    -- line from the one slant to the other
    if right then
        local run, tail = STEP_RUN / STEP_W, (STEP_W - STEP_RUN)
        h.stepR = {
            run = Tex(frame, "BACKGROUND", -7, BAGS .. "step"),
            tail = Tex(frame, "BACKGROUND", -7, BAGS .. "step"),
        }
        h.stepR.run:SetTexCoord(run, 0, 0, 1)
        h.stepR.run:SetPoint("TOPRIGHT", 0, -(HEAD_H - 1))
        h.stepR.run:SetSize(right - tail, STEP_H)
        h.stepR.tail:SetTexCoord(1, run, 0, 1)
        h.stepR.tail:SetPoint("TOPRIGHT", h.stepR.run, "TOPLEFT", 0, 0)
        h.stepR.tail:SetSize(tail, STEP_H)
        h.hair:SetPoint("TOPRIGHT", -(right - (STEP_W - STEP_X)), -(HEAD_H - 1))
        h.right = right
    end
    local function Fit()
        local w = frame:GetWidth()
        -- going on from the left end's columns
        if w and w > 0 then h.band:SetTexCoord(END_W / HEAD_UNITS, (w - END_W) / HEAD_UNITS, 0, 1) end
    end
    frame:HookScript("OnSizeChanged", Fit)
    Fit()
    return h
end
