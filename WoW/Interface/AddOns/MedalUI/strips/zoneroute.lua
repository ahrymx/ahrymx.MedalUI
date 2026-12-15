-- The Zone tab's route (2026-12-01, the user's): the Guide's list drawn on
-- the zone's map. BetterZoneMap's route on the Shift+M map was the model
-- for the idea (numbered stops joined by a line from you); none of its code
-- or data is here, its ways on foot neither: a leg here is a straight
-- dashed line.
--
-- (2026-12-01, the user's: "the route mode should be the only mode") The
-- tab's map is the zone's own, always (the minimap, close in: below); in an
-- instance the minimap, as before. Its corner button spreads it over the
-- list too (zoneRoute "wide", else "well"; the minimap too, in an instance,
-- 2026-12-04); (2026-12-02, the user's) no
-- strip at its foot: the list under it always shows a row. The route button in the
-- tab's column (strips/zone.lua) shows or hides the route's marks on the
-- map, its stops and line (zoneRouteMarks); the list's badges stay. Away
-- from the map, the minimap goes back to its own place (the console's; not
-- the corner's: zone.lua keeps it, hidden).
--
-- The stops are the Guide's rows in its order (quests/guide.lua), the
-- skipped ones left out: a number for work, "?" for a hand-in, "!" for a
-- quest to take; the list's rows carry the same badges. A dashed line runs
-- from you through them all, the leg from you to the waypoint's stop (the
-- Guide's head, ringed in white) the brightest. A stop out of this zone,
-- or out of the view, waits on the map's rim, smaller, toward where it is.
-- A stop clicks and tips as its row does, and lights its row (and its row
-- it).
--
-- The view (2026-12-01, the user's: "it should center on player"): you in
-- its middle always, the map moving under you as the minimap's does. Its
-- size takes in the head and the next few stops of this zone, at the
-- frame's shape (no narrower than LEAST of the zone, no wider than all of
-- it), sized again when the plan's stops change, not as you move. The
-- mouse wheel zooms about you, in to ZOOM_MAX and out till the whole zone
-- is in view from anywhere in it; while zoomed, a new plan keeps the zoom.
--
-- Close in (2026-12-01, the user's): wheeled in past the scale of the
-- minimap's widest step, the zone's painted map gives way to the minimap
-- itself, lent under the route (console/minimap.lua's ns.LendMinimap,
-- covering the frame): the zone's map zooms to that very scale, then fades
-- out over it, you in the middle of both, so only the art changes. In
-- there the wheel steps the minimap's own zooms, and out past its widest
-- the zone's map fades back in at its scale and the minimap goes home (its
-- zoom as it was). The stops, the line and the arrow stay over it, placed
-- by the yards from you. Not with the minimap turning with you (Rotate
-- Minimap: the zone's map is north up), nor without the zone's size in
-- yards.
--
-- In an instance, or with another order than the Guide, the route stands
-- aside (zone.lua's Guide()); the button turns the Guide on too.
local _, ns = ...
local Tr = ns.L

local R = {}
ns.zoneRoute = R

local GOLD, GOLD_D = ns.gold.light, ns.gold.dark
local INK = { 0.078, 0.063, 0.039 }
local ROUND = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local ARROW = "Interface\\Minimap\\MinimapArrow"
-- (2026-12-02, the user's) the row as Unbound bar 1's plate (bars/free.lua's
-- numbers, media/bar's art): its holder HOLD_H tall, the plate PLATE_PAD
-- past it. (2026-12-02, the user's: flush with the map's borders; then
-- "it should not stick to the map, just its container") it hangs from the
-- map's frame's foot, its visible ends (the art's shadow, PLATE_EDGE
-- columns, past them) on the frame's sides, whatever the zoom draws in it
-- (RowPlace). ("a bit bulky", twice) slimmer than bar 1's proportions: a
-- thinner pad, so a thinner rim; ("bigger text ... a little taller") 22
-- tall, its words the list's size
local BAR = ns.media .. "bar\\"
local PLATE_ROWS, PLATE_EDGE, PLATE_PAD = 224, 16, 3
local PLATE_JOIN, PLATE_FADE = 48, 8
local PLATE_BODY = { 246, 250 }
local UA = 224 / 80             -- bar 1's art rows per game unit (art/bars/gen_plate.py): the face's grain
local HOLD_H = 16
local SEAT = 1.5                -- a seat round its box
local KEY, COUNT_W = 14, 30     -- the stepper's keys, and its count between them
local TIME_PAD = 6              -- the time's seat round its words, each side
local STOP, PIP = 20, 16        -- a stop's ring, and a rim pip's, in pixels (2026-12-01: were 15, 11)
local SPREAD = 18               -- stops nearer than this are pushed apart
local ARROW_SIZE = 27.5         -- the player's arrow (2026-12-01: was 22)
-- (2026-12-01, the user's) the map's icons, its stops and arrow, scaled by
-- zoneRouteScale (Interface > Side panel > Zone tab)
local SCALE_MIN, SCALE_MAX = 0.6, 1.8
local function IconScale()
    local k = tonumber(ns.db and ns.db.zoneRouteScale) or 1
    return math.max(SCALE_MIN, math.min(SCALE_MAX, k))
end
local MARGIN = 0.15             -- room round the stops, of the view's size
local LEAST = 0.33              -- the view at its narrowest, of the zone's width
local ZOOM_MAX = 4
local TICK = 0.1                -- seconds between looks at where you stand

local hooks                     -- zone.lua's: Guide, Click, Tip, Light, Refresh, Holds, Lend
local well, list, frame, canvas, pins, back, arrow, widen, eta
local row                       -- the wide map's step row, over the list's head line
local RowFace, RowPlace         -- (below)
local rowAt                     -- where RowPlace put the plate
local stepAt, stepCount         -- the head's place among the route's stops, in the Guide's order
local stepOrder = {}            -- those stops in that order: { entry, label }
local tiles, stops = {}, {}
local explored = {}             -- the explored areas' textures, over the tiles
local art                       -- the map's art: { map, w, h, tw, th, textures }
local fit                       -- the view fitted, in the art's pixels: { x, y, w, h }
local zoom = 1                  -- the wheel's zoom, about you
local route, labels = {}, {}    -- the stops in order; entry -> its label
local you                       -- where you stand: { x, y } of the map, 0-1
local WayTip, WayClick
local head                      -- the Guide's head (the waypoint's); a /way pin's, while one stands
local guided                    -- the Guide's head, for its steps (a /way's stop aside)
local zone                      -- the map drawn
local lit                       -- the quest id lit (its stop, its rows)

-- close in: the minimap under the route
-- (its width in yards at each zoom: HereBeDragons' table, as minimap.lua's)
local MM = {
    indoor = { [0] = 300, 240, 180, 120, 80, 50 },
    outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 },
}
local MM_MOST = 5               -- the minimap's closest zoom
local FADE = 0.25               -- seconds, the zone's map fading out over it or back in
local CLOSE_TICK = 0.03         -- the view's look at you while on the minimap (it moves as you do)
local close = false             -- on the minimap
local mmZoom = 0                -- its zoom, while close
local blend, blendGoal = 1, 1   -- the zone's map's alpha over it

-- ---------------------------------------------------------------- state
-- ("off", from before the map was the only one, is "well")
local function Mode()
    return ns.db.zoneRoute == "wide" and "wide" or "well"
end
function R.Mode() return Mode() end
-- up: the tab is built, and you are not in an instance
function R.Shown()
    if hooks == nil then return false end
    return not (IsInInstance and IsInInstance())
end
-- (2026-12-04, the user's: in a dungeon "no easy way to change it back")
-- wide or not in an instance too: the minimap spread over the list then
function R.Wide() return hooks ~= nil and Mode() == "wide" end
-- the route's marks on the map: chosen, and the Guide the tab's order.
-- (2026-12-14, the user's: "turn off routes on the zone map when the
-- character is in inns or cities") none while resting (an inn, a city):
-- the option is kept, the marks back as you leave
local function Resting() return IsResting and IsResting() and true or false end
-- chosen: the button's (lit, and turned off by it, while resting too)
function R.Chosen()
    return R.Shown() and ns.db.zoneRouteMarks ~= false and hooks.Guide() and true or false
end
function R.Marks() return R.Chosen() and not Resting() end
-- the list's badges: with the Guide, the marks on the map or not
function R.Label(e) return labels[e] end

-- ---------------------------------------------------------------- places
local function Try(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end
local function Plain(v) return type(v) == "number" and not ns.IsSecret(v) end

-- the zone you stand in: its map (a cave or district's zone)
local function ZoneMap()
    local best = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local G = ns.questGuide
    return best and (G and G.ZoneOf and G.ZoneOf(best) or best) or nil
end

-- A Guide place ({ map, x, y out of 100, cont, wx, wy }) on this zone's
-- map: x, y (0-1; beyond them off the map), or nil when it cannot be told
local function OnMap(p)
    if not p then return end
    if p.map == zone and Plain(p.x) and Plain(p.y) then return p.x / 100, p.y / 100 end
    if p.cont and Plain(p.wx) and Plain(p.wy) and C_Map.GetMapPosFromWorldPos and CreateVector2D then
        local _, pos = Try(C_Map.GetMapPosFromWorldPos, p.cont, CreateVector2D(p.wx, p.wy), zone)
        if pos and pos.GetXY then
            local x, y = pos:GetXY()
            if Plain(x) and Plain(y) then return x, y end
        end
    end
end

local function Me()
    local pos = zone and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(zone, "player")
    if not (pos and pos.GetXY) then return end
    local x, y = pos:GetXY()
    if not (Plain(x) and Plain(y)) or (x == 0 and y == 0) then return end
    return { x = x, y = y }
end

-- ------------------------------------------------------------------ art
-- The zone's art: its first layer's tiles, row by row (C_Map's)
local function Art(map)
    if art and art.map == map then return art end
    art = nil
    local layers = map and Try(C_Map.GetMapArtLayers, map)
    local l = type(layers) == "table" and layers[1]
    local textures = l and Try(C_Map.GetMapArtLayerTextures, map, 1)
    if not (l and type(textures) == "table" and #textures > 0) then return end
    if not (Plain(l.layerWidth) and l.layerWidth > 0 and Plain(l.tileWidth) and l.tileWidth > 0) then return end
    art = { map = map, w = l.layerWidth, h = l.layerHeight, tw = l.tileWidth, th = l.tileHeight,
        textures = textures }
    return art
end

-- (2026-12-01, the user's: "map is shrouded?") The base art is the zone
-- unexplored; each place you have explored is painted over it, as the
-- game's own map does (its MapExplorationPinMixin): every place's pieces,
-- 256 pixels square but the last of a row or column, cut from a file the
-- next power of two up. Those shown only under the pointer are left out.
-- Each { x, y, w, h (layer pixels), file, u, v (texture coordinates) }
local TILE = 256
local function Explored(map)
    if art.explored then return art.explored end
    local out = {}
    local get = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
    local list = get and Try(get, map)
    for _, info in ipairs(type(list) == "table" and list or {}) do
        local files = info.fileDataIDs
        if not info.isShownByMouseOver and type(files) == "table" and Plain(info.textureWidth) then
            local wide = math.ceil(info.textureWidth / TILE)
            local tall = math.ceil(info.textureHeight / TILE)
            local function Piece(n, total, size)
                if n < total then return TILE, TILE end
                local px = size % TILE
                if px == 0 then px = TILE end
                local file = 16
                while file < px do file = file * 2 end
                return px, file
            end
            for row = 1, tall do
                local ph, fh = Piece(row, tall, info.textureHeight)
                for col = 1, wide do
                    local pw, fw = Piece(col, wide, info.textureWidth)
                    local file = files[(row - 1) * wide + col]
                    if file then
                        out[#out + 1] = { x = info.offsetX + TILE * (col - 1), y = info.offsetY + TILE * (row - 1),
                            w = pw, h = ph, file = file, u = pw / fw, v = ph / fh }
                    end
                end
            end
        end
    end
    art.explored = out
    return out
end

-- (2026-12-01, the user's: "it should center on player") the view now:
-- you in its middle (the zone's, while where you stand is not known), the
-- fit's size, zoomed. Near the zone's edge it stops at the edge, you off
-- its middle, rather than show the void past it (the user's, after: black
-- past the map); a view wider than the zone is centred on it.
local function Keep(c, size, whole)
    if size >= whole then return (whole - size) / 2 end
    return math.max(0, math.min(whole - size, c - size / 2))
end
local Size, CloseView
local function View()
    if not fit then return end
    if close then return CloseView() end
    local w, h = fit.w / zoom, fit.h / zoom
    local cx, cy = (you and you.x or 0.5) * art.w, (you and you.y or 0.5) * art.h
    return { x = Keep(cx, w, art.w), y = Keep(cy, h, art.h), w = w, h = h }
end


-- the view's scale (screen pixels an art pixel), and a map point (0-1) on
-- the frame: x right, y down from its top left
-- the frame's size: the well's, inside its edge (wide or not)
function Size() return math.max(0, well:GetWidth() - 2), math.max(0, well:GetHeight() - 2) end
local function Scale(v) return (Size()) / v.w end

-- the whole zone's width at the frame's shape
local function Whole()
    local fw, fh = Size()
    local shape = fh > 0 and fw / fh or 1
    return art.w / art.h > shape and art.w or art.h * shape
end
-- the least zoom: the whole zone in view
local function Least()
    if not fit then return 1 end
    return math.min(1, fit.w / Whole())
end
-- (each way its own scale: the same for the zone's view, at the frame's
-- shape; on the minimap, its yards each way)
local function Screen(v, x, y)
    local fw, fh = Size()
    return (x * art.w - v.x) * fw / v.w, (y * art.h - v.y) * fh / v.h
end

-- ---------------------------------------------------------------- close
-- The zone's size in yards: C_Map's, else its corners' world places
-- (world x runs north, y west). Kept on the art; false when not told.
local function WorldSize()
    if art.yw == nil then
        art.yw = false
        local w, h = Try(C_Map.GetMapWorldSize, art.map)
        if not (Plain(w) and w > 0 and Plain(h) and h > 0) and C_Map.GetWorldPosFromMapPos and CreateVector2D then
            local _, a = Try(C_Map.GetWorldPosFromMapPos, art.map, CreateVector2D(0, 0))
            local _, b = Try(C_Map.GetWorldPosFromMapPos, art.map, CreateVector2D(1, 1))
            if a and b and a.GetXY and b.GetXY then
                local ax, ay = a:GetXY()
                local bx, by = b:GetXY()
                if Plain(ax) and Plain(ay) and Plain(bx) and Plain(by) then
                    w, h = math.abs(ay - by), math.abs(ax - bx)
                end
            end
        end
        if Plain(w) and w > 0 and Plain(h) and h > 0 then art.yw, art.yh = w, h end
    end
    if art.yw then return art.yw, art.yh end
end

-- the minimap's width in yards at zoom z, where you are
local function Across(z)
    return MM[IsIndoors and IsIndoors() and "indoor" or "outdoor"][z]
end

-- the minimap may take over: it is there to lend, it does not turn, the
-- zone's yards are known and where you stand
local function CanClose()
    if not (art and fit and you and Minimap and Minimap.SetZoom and ns.LendMinimap) then return false end
    if GetCVar and GetCVar("rotateMinimap") == "1" then return false end
    return WorldSize() ~= nil
end
R.CanClose = CanClose

-- the minimap, lent, is a square as wide as the frame's longer side: its
-- width in yards across that many pixels. The view on it, in the art's
-- pixels, you in its middle.
function CloseView(z)
    local fw, fh = Size()
    local yw, yh = WorldSize()
    local side = math.max(fw, fh)
    if not (yw and side > 0) then return end
    local yards = Across(z or mmZoom) / side            -- a pixel's
    local w, h = fw * yards * art.w / yw, fh * yards * art.h / yh
    local cx, cy = (you and you.x or 0.5) * art.w, (you and you.y or 0.5) * art.h
    return { x = cx - w / 2, y = cy - h / 2, w = w, h = h }
end

-- the zoom at which the zone's map is at the minimap's widest
local function Match()
    local v = fit and CloseView(0)
    if not v or v.w <= 0 then return end
    return fit.w / v.w
end
R.Match = Match

-- onto the minimap, or off it: the zone's map fades out over it, or back
-- in (and the minimap goes home once it is whole: zone.lua's Lend asks
-- R.MinimapHere)
local function Close(on)
    on = on and true or false
    if close == on then return end
    close = on
    blendGoal = on and 0 or 1
    if on then
        mmZoom = 0
        if hooks.Lend then hooks.Lend() end
        Minimap:SetZoom(mmZoom)
    elseif blend >= 1 and hooks.Lend then
        -- (2026-12-12) off again before the zone's map had begun to fade
        -- (in and out within a frame: the zoom bar dragged): no fade back
        -- to send the minimap home, so home now
        hooks.Lend()
    end
end
R.Close = Close
function R.Closed() return close end
function R.MinimapZoom() return close and mmZoom or nil end
-- where the minimap is, for zone.lua's Lend: the route's frame while close
-- or fading back from it; else nil (home)
function R.MinimapHere()
    if frame and frame:IsVisible() and R.Shown() and (close or blend < 1) then return frame end
end

-- The view's size round you: room for the head and the next NEXT stops
-- of this zone, at the frame's shape; no narrower than LEAST of the zone,
-- no wider than all of it. The rest wait on its rim.
local NEXT = 3
local function Fit()
    local fw, fh = Size()
    if not (art and fw > 0 and fh > 0) then fit = nil return end
    local shape = fw / fh
    local cx, cy = (you and you.x or 0.5) * art.w, (you and you.y or 0.5) * art.h
    local dx, dy, taken = 0, 0, 0
    for _, s in ipairs(route) do
        if not s.away and (taken < NEXT or s.entry == head) then
            taken = taken + 1
            dx = math.max(dx, math.abs(s.x * art.w - cx))
            dy = math.max(dy, math.abs(s.y * art.h - cy))
        end
    end
    local w = math.max(2 * dx, 2 * dy * shape) * (1 + 2 * MARGIN)
    w = math.min(Whole(), math.max(w, art.w * LEAST))
    fit = { w = w, h = w / shape, fw = fw, fh = fh }
    zoom = 1
end

-- ---------------------------------------------------------------- draw
local function Tiles(v)
    local k = Scale(v)
    local across = math.ceil(art.w / art.tw)
    for i, tex in ipairs(art.textures) do
        local t = tiles[i]
        if not t then
            t = canvas:CreateTexture(nil, "ARTWORK")
            tiles[i] = t
        end
        local col, row = (i - 1) % across, math.floor((i - 1) / across)
        t:SetTexture(tex)
        t:SetSize(art.tw * k, art.th * k)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", canvas, "TOPLEFT", (col * art.tw - v.x) * k, -(row * art.th - v.y) * k)
        t:Show()
    end
    for i = #art.textures + 1, #tiles do tiles[i]:Hide() end
    local places = Explored(art.map)
    for i, p in ipairs(places) do
        local t = explored[i]
        if not t then
            t = canvas:CreateTexture(nil, "ARTWORK", nil, 1)
            explored[i] = t
        end
        t:SetTexture(p.file)
        t:SetTexCoord(0, p.u, 0, p.v)
        t:SetSize(p.w * k, p.h * k)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", canvas, "TOPLEFT", (p.x - v.x) * k, -(p.y - v.y) * k)
        t:Show()
    end
    for i = #places + 1, #explored do explored[i]:Hide() end
end

-- (2026-12-02, the user's pick A of the "route lines" mockups: Thread)
-- the line: each leg one solid line over a soft shadow (two wide faint
-- lines under it); your leg to the head the brightest and widest; past it,
-- a step at a time, warm gold cooling to slate and fainter (the legs
-- before the head, the faintest). Each leg cut to the frame first (the
-- user's: "they sometimes show as dark straight lines": the dashes there
-- were ran out on a leg's length off the frame, its shade alone left).
local WARM, COOL = { 1, 0.84, 0.43 }, { 0.59, 0.69, 0.80 }
local FAR = 6                   -- steps past the head to the coolest
local SHADOW = { { 6, 0.10 }, { 3, 0.22 } }   -- the shadow's lines: wider by, alpha
local lines, drawn = {}, 0

local function Line(sub)
    drawn = drawn + 1
    local l = lines[drawn]
    if not l then
        l = pins:CreateLine(nil, "ARTWORK")
        lines[drawn] = l
    end
    l:SetDrawLayer("ARTWORK", sub)
    return l
end

-- a to b cut to the frame (Liang-Barsky): its ends inside, or nil
local function Clip(ax, ay, bx, by, fw, fh)
    local t0, t1 = 0, 1
    local dx, dy = bx - ax, by - ay
    for _, e in ipairs({ { -dx, ax }, { dx, fw - ax }, { -dy, ay }, { dy, fh - ay } }) do
        local p, q = e[1], e[2]
        if p == 0 then
            if q < 0 then return end
        else
            local u = q / p
            if p < 0 then
                if u > t1 then return end
                if u > t0 then t0 = u end
            else
                if u < t0 then return end
                if u < t1 then t1 = u end
            end
        end
    end
    return ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1
end

-- a leg from a to b (frame pixels), its ends cut back by cutA and cutB;
-- step: how many past the head (0 your own leg; nil before the head)
local function Leg(ax, ay, bx, by, cutA, cutB, step, fw, fh, k)
    local dx, dy = bx - ax, by - ay
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= cutA + cutB + 1 then return end
    local ux, uy = dx / length, dy / length
    local x0, y0, x1, y1 = Clip(ax + ux * cutA, ay + uy * cutA, bx - ux * cutB, by - uy * cutB, fw, fh)
    if not x0 then return end
    local t = step == nil and 1 or math.min(1, step / FAR)
    local mine = step == 0
    local c = {}
    for n = 1, 3 do c[n] = WARM[n] + (COOL[n] - WARM[n]) * t end
    local alpha = 1 - 0.6 * t
    local width = (mine and 3.4 or 2.4 - 0.8 * t) * k
    for n, sh in ipairs(SHADOW) do
        local l = Line(n - 1)
        l:SetThickness(width + sh[1] * k)
        l:SetColorTexture(0, 0, 0, sh[2] * (1 - 0.5 * t))
        l:SetStartPoint("TOPLEFT", frame, x0, -y0)
        l:SetEndPoint("TOPLEFT", frame, x1, -y1)
        l:Show()
    end
    local l = Line(2)
    l:SetThickness(width)
    l:SetColorTexture(c[1], c[2], c[3], alpha)
    l:SetStartPoint("TOPLEFT", frame, x0, -y0)
    l:SetEndPoint("TOPLEFT", frame, x1, -y1)
    l:Show()
end

local function Disc(parent, layer, sub, inset, dx, dy)
    local t = parent:CreateTexture(nil, layer, nil, sub)
    t:SetPoint("TOPLEFT", inset + (dx or 0), -inset + (dy or 0))
    t:SetPoint("BOTTOMRIGHT", -inset + (dx or 0), inset + (dy or 0))
    if parent.CreateMaskTexture and t.AddMaskTexture then
        local m = parent:CreateMaskTexture()
        m:SetAllPoints(t)
        m:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        t:AddMaskTexture(m)
    end
    return t
end

-- A badge (a stop's, a row's): a disc in a gold ring, a soft
-- shadow under it; the head's with a pale halo round it; a "+n" at its
-- foot for stops that share it
function R.Badge(parent, size)
    local b = CreateFrame("Frame", nil, parent)
    b:SetSize(size, size)
    b.halo = Disc(b, "BACKGROUND", 0, -3)
    b.halo:SetColorTexture(1, 0.97, 0.85, 0.9)
    b.halo:Hide()
    b.shadow = Disc(b, "BORDER", 0, -1, 1, -1.5)
    b.shadow:SetColorTexture(0, 0, 0, 0.55)
    b.ring = Disc(b, "ARTWORK", 1, 0)
    b.ink = Disc(b, "ARTWORK", 2, size >= STOP and 2 or 1.5)
    b.label = ns.Text(b, size >= STOP and 12 or size >= PIP and 10 or 9)
    b.label:SetPoint("CENTER", 0.5, 0)
    b.more = ns.Text(b, 9)
    b.more:SetFont(ns.font, 9, "OUTLINE")
    b.more:SetPoint("TOPLEFT", b, "BOTTOMRIGHT", -7, 5)
    b.more:SetTextColor(1, 0.95, 0.8)
    return b
end
-- (2026-12-01, the user's pick of the mockups) two looks of their own, the
-- plates hidden; their art is art/quests/gen_route.py's, white to tint:
--   lozenge  the map's stops: a small dark diamond, gold-edged, its mark in
--            it; nothing round to mistake for the game's own markers. The
--            head's larger, filled pale gold, its mark dark; a stop off the
--            map drawn out to a point toward where it is
--   keel     the list's: the heavy mark alone, dark-edged
local ART = ns.media .. "quests\\route-"
local MARK = { ["!"] = "bang", ["?"] = "ask" }
local LOZ_INK = { 0.10, 0.08, 0.05, 0.85 }
local LOZ_EDGE = { 0.94, 0.80, 0.47 }
local HEAD_FILL, HEAD_EDGE = { 1, 0.91, 0.59 }, { 1, 0.98, 0.88 }
local CREAM = { 1, 0.95, 0.8 }
local MARK_GOLD = { 1, 0.82, 0.2 }
local function Plates(b, look)
    b.look = look
    for _, t in ipairs({ b.halo, b.shadow, b.ring, b.ink }) do t:Hide() end
    b.mark = b:CreateTexture(nil, "OVERLAY", nil, 2)
    b.mark:SetPoint("CENTER")
end
function R.Lozenge(b)
    Plates(b, "lozenge")
    b.drop = b:CreateTexture(nil, "BORDER")
    b.fill = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.edge = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.drop:SetPoint("CENTER", 1, -1)
    b.fill:SetPoint("CENTER")
    b.edge:SetPoint("CENTER")
    b.drop:SetVertexColor(0, 0, 0, 0.55)
end
function R.Keel(b)
    Plates(b, "keel")
    b.markEdge = b:CreateTexture(nil, "OVERLAY", nil, 1)
    b.markEdge:SetPoint("CENTER")
    b.markEdge:SetVertexColor(0, 0, 0, 0.85)
end

-- a mark's texture at h pixels tall (the art's marks are 13 of its 16)
local function Mark(t, label, h, edge)
    t:SetTexture(ART .. MARK[label] .. (edge and "-edge" or ""))
    t:SetSize(h * 16 / 13, h * 16 / 13)
end

local function PaintLozenge(b, label, head, turn)
    local s = (b.size or STOP) * (head and 1.15 or 1)
    local shape = turn and "point" or "lozenge"
    -- the pointed art's body is smaller of its square: drawn larger to match
    local ts = turn and s * 1.4 or s
    for _, t in ipairs({ b.drop, b.fill, b.edge }) do
        t:SetSize(ts, ts)
        t:SetRotation(turn or 0)
    end
    b.drop:SetTexture(ART .. shape)
    b.fill:SetTexture(ART .. shape)
    b.edge:SetTexture(ART .. shape .. "-edge")
    local fill, edge = head and HEAD_FILL or LOZ_INK, head and HEAD_EDGE or LOZ_EDGE
    b.fill:SetVertexColor(fill[1], fill[2], fill[3], fill[4] or 1)
    b.edge:SetVertexColor(edge[1], edge[2], edge[3])
    local ink = head and INK or nil
    if MARK[label] then
        Mark(b.mark, label, s * 0.52)
        local c = ink or MARK_GOLD
        b.mark:SetVertexColor(c[1], c[2], c[3])
        b.mark:Show()
        b.label:Hide()
    else
        b.mark:Hide()
        b.label:SetFont(ns.font, math.floor(s * 0.55 + 0.5), head and "" or "OUTLINE")
        local c = ink or CREAM
        b.label:SetTextColor(c[1], c[2], c[3])
        b.label:SetShadowOffset(head and 0 or 1, head and 0 or -1)
        b.label:Show()
    end
end

local KEEL = 13                 -- the list's mark, in pixels tall
local function PaintKeel(b, label)
    if MARK[label] then
        Mark(b.mark, label, KEEL)
        Mark(b.markEdge, label, KEEL, true)
        b.mark:SetVertexColor(MARK_GOLD[1], MARK_GOLD[2], MARK_GOLD[3])
        b.mark:Show()
        b.markEdge:Show()
        b.label:Hide()
    else
        b.mark:Hide()
        b.markEdge:Hide()
        b.label:SetFont(ns.font, KEEL + 1, "OUTLINE")
        b.label:SetTextColor(CREAM[1], CREAM[2], CREAM[3])
        b.label:Show()
    end
end

-- Its look: work a cream number on ink; a quest to take ("!") and a
-- hand-in ("?") dark on gold, as the game's own marks; more: stops it
-- stands for besides; turn: a stop off the map, the way to it (radians, as
-- SetRotation's, from up)
function R.Paint(b, label, head, more, turn)
    b.label:SetText(label)
    b.more:SetText(more and more > 0 and ("+" .. more) or "")
    b.head = head and true or false
    if b.look == "lozenge" then return PaintLozenge(b, label, head, turn) end
    if b.look == "keel" then return PaintKeel(b, label) end
    if label == "!" or label == "?" then
        b.ring:SetColorTexture(GOLD_D[1] * 0.7, GOLD_D[2] * 0.7, GOLD_D[3] * 0.7, 1)
        b.ink:SetColorTexture(1, 0.82, 0.2, 1)
        b.label:SetTextColor(INK[1], INK[2], INK[3])
    else
        b.ring:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        b.ink:SetColorTexture(INK[1], INK[2], INK[3], 1)
        b.label:SetTextColor(1, 0.95, 0.8)
    end
    b.halo:SetShown(head and true or false)
end

-- the /way pin's stop: its name and place; a right-click clears it, a
-- left-click opens the world map on it
local WAY = "X"
WayTip = function(b)
    local t = ns.way and ns.way.Target()
    if not t then return end
    GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
    GameTooltip:AddLine(b.entry.title, GOLD[1], GOLD[2], GOLD[3])
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(t.map)
    GameTooltip:AddLine(format("%s %.1f, %.1f", info and info.name or "", t.x, t.y), 1, 0.95, 0.8)
    GameTooltip:AddLine(Tr["Your /way pin: ahead of the Guide until you reach it."], 0.7, 0.7, 0.7, true)
    GameTooltip:AddLine(Tr["Click: the world map. Right-click: clear it."], 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end
WayClick = function(b, mouse)
    local t = ns.way and ns.way.Target()
    if not t then return end
    if mouse == "RightButton" then
        GameTooltip:Hide()
        ns.way.Clear()
    elseif OpenWorldMap then
        pcall(OpenWorldMap, t.map)
    end
end

local function Stop(i)
    local b = stops[i]
    if b then return b end
    b = CreateFrame("Button", nil, pins)
    b:SetSize(STOP, STOP)
    b.badge = R.Badge(b, STOP)
    b.badge:SetAllPoints()
    R.Lozenge(b.badge)
    b.glow = b:CreateTexture(nil, "BACKGROUND")
    b.glow:SetTexture(ART .. "lozenge")
    b.glow:SetVertexColor(1, 0.9, 0.5, 0.6)
    b.glow:SetPoint("CENTER")
    b.glow:SetSize(STOP + 10, STOP + 10)
    b.glow:Hide()
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    b:SetScript("OnClick", function(self, mouse)
        if self.entry and self.entry.way then return WayClick(self, mouse) end
        hooks.Click(self, self.line, mouse)
    end)
    b:SetScript("OnEnter", function(self)
        if self.entry and self.entry.way then return WayTip(self) end
        hooks.Light(self.line.quest.id)
        hooks.Tip(self)
        -- a shared badge: the others under it, by their labels
        if #self.members > 1 and GameTooltip:IsOwned(self) then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(Tr["Here too:"], GOLD[1], GOLD[2], GOLD[3])
            for _, s in ipairs(self.members) do
                if s.entry ~= self.entry then
                    GameTooltip:AddLine(s.label .. "  " .. tostring(s.entry.title), 1, 0.95, 0.8)
                end
            end
            GameTooltip:Show()
        end
    end)
    b:SetScript("OnLeave", function()
        hooks.Light(nil)
        GameTooltip:Hide()
    end)
    b:SetScript("OnMouseWheel", function(_, delta) R.Zoom(delta) end)
    stops[i] = b
    return b
end

local function Glow()
    for _, b in ipairs(stops) do
        local on = false
        if b:IsShown() and lit ~= nil then
            for _, s in ipairs(b.members or {}) do if s.entry.id == lit then on = true end end
        end
        b.glow:SetShown(on)
    end
end
function R.Light(id)
    lit = id
    if frame then Glow() end
end

-- a point off the frame, on its rim, toward it from the middle
local function Rim(x, y, fw, fh, pad)
    local cx, cy = fw / 2, fh / 2
    local dx, dy = x - cx, y - cy
    local sx = dx ~= 0 and (cx - pad) / math.abs(dx) or math.huge
    local sy = dy ~= 0 and (cy - pad) / math.abs(dy) or math.huge
    local k = math.min(sx, sy, 1)
    return cx + dx * k, cy + dy * k
end

local function Arrow(v)
    if not (you and v) then arrow:Hide() return end
    local x, y = Screen(v, you.x, you.y)
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER", frame, "TOPLEFT", x, -y)
    arrow:SetSize(ARROW_SIZE * IconScale(), ARROW_SIZE * IconScale())
    local facing = GetPlayerFacing and GetPlayerFacing()
    if Plain(facing) then arrow:SetRotation(facing) end
    arrow:Show()
end

-- (2026-12-02, the user's) the time to the head: the yards to it, straight
-- (from the zone's yards where you stand now; else the Guide's, as it
-- planned), at your speed: running (a mount's bonus in it, mounted),
-- flying or swimming. "~m:ss", or nil when it cannot be told.
local RUN = 7                   -- yards a second, on foot, when the game will not say
local function Speed()
    if not GetUnitSpeed then return RUN end
    local _, run, flight, swim = GetUnitSpeed("player")
    local v = run
    if IsFlying and IsFlying() then v = flight
    elseif IsSwimming and IsSwimming() then v = swim end
    if not (Plain(v) and v > 0) then v = Plain(run) and run > 0 and run or RUN end
    return v
end
local function Yards()
    if not head then return end
    local way = head.way and ns.way
    local yw, yh
    if art then yw, yh = WorldSize() end
    if yw and yh and you then
        for _, st in ipairs(route) do
            if st.entry == head and not st.away then
                local dx, dy = (st.x - you.x) * yw, (st.y - you.y) * yh
                return math.sqrt(dx * dx + dy * dy)
            end
        end
    end
    if way then return way.Yards() end
    local g = head.guide
    return g and Plain(g.yards) and g.yards or nil
end
local function Clock()
    local yards = Yards()
    if not yards then return end
    local t = math.floor(yards / Speed() + 0.5)
    local h, m = math.floor(t / 3600), math.floor(t % 3600 / 60)
    if h > 0 then return format("~%d:%02d:%02d", h, m, t % 60) end
    return format("~%d:%02d", math.floor(t / 60), t % 60)
end
R.Clock = Clock

-- the head's time, by its stop: at its right (its left near the frame's
-- right edge)
local function Timer(at)
    local c = at and Clock()
    if not c then eta:Hide() return end
    eta.text:SetText(c)
    local w = math.ceil(eta.text:GetStringWidth() or 20) + 2
    eta:SetWidth(w)
    eta:ClearAllPoints()
    local h = (at.size or STOP) / 2 + 3
    local fw = Size()
    if at.x + h + w > fw - 2 then
        eta:SetPoint("RIGHT", frame, "TOPLEFT", at.x - h, -at.y)
    else
        eta:SetPoint("LEFT", frame, "TOPLEFT", at.x + h, -at.y)
    end
    eta:Show()
end

-- (2026-12-02, the user's pick "A, Stepper first") the wide map's row,
-- in the list's head line (zone.lua hides its counts and coordinates
-- then): < 3/7 > stepping through the Guide, the route's steps as their
-- badges (Pips: the title off the plate, 2026-12-02, the user's; the list
-- edges the step's row), the time to reach it at the right. Only with the
-- Guide's order: its steps.
-- (2026-12-02, the user's pick 6 "A", "instead of diamonds, use the icon
-- of the step") the plate's middle: the route's steps in the Guide's order,
-- each its map stop's badge (its mark or number); the head's as on the map,
-- those before it dimmed. As many as fit between the stepper's seat and the
-- time's, round the head. Each tips and clicks as its quest's row.
local PIP_S, PIP_GAP = 15, 4
local DONE_PIP = 0.4
local function Pip(i)
    local b = row.pip[i]
    if b then return b end
    b = CreateFrame("Button", nil, row.pips)
    b:SetSize(PIP_S, PIP_S)
    b.badge = R.Badge(b, PIP_S)
    b.badge:SetAllPoints()
    R.Lozenge(b.badge)
    b.badge.size = PIP_S
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp", "MiddleButtonUp")
    b:SetScript("OnClick", function(self, mouse) if self.line then hooks.Click(self, self.line, mouse) end end)
    b:SetScript("OnEnter", function(self)
        if not self.line then return end
        hooks.Light(self.line.quest.id)
        hooks.Tip(self)
    end)
    b:SetScript("OnLeave", function()
        hooks.Light(nil)
        GameTooltip:Hide()
    end)
    row.pip[i] = b
    return b
end
local function Pips()
    if not (row and row:IsShown()) then return end
    local px = (HOLD_H + 2 * PLATE_PAD) / PLATE_ROWS
    local holdW = (row.span or 0) - 2 * (PLATE_JOIN - PLATE_EDGE) * px
    local wellW = row.well:IsShown() and (row.well:GetWidth() or 0) - SEAT or 0
    local room = math.max(0, holdW - (2 * KEY + COUNT_W) - 8 - wellW - 8)
    local pitch = PIP_S + PIP_GAP
    local n = #stepOrder
    local fit = math.min(n, math.max(0, math.floor((room + PIP_GAP) / pitch)))
    local at = stepAt or 1
    local from = math.max(1, math.min(at - math.floor(fit / 2), n - fit + 1))
    local x0 = (room - (fit * pitch - PIP_GAP)) / 2 + PIP_S / 2
    for j = 1, fit do
        local i = from + j - 1
        local s = stepOrder[i]
        local b = Pip(j)
        b:ClearAllPoints()
        b:SetPoint("CENTER", row.pips, "LEFT", x0 + (j - 1) * pitch, 0)
        b.line = { quest = s.entry }
        ns.QuestHover(b, s.entry and s.entry.id)
        b.step = i
        R.Paint(b.badge, s.label, i == stepAt)
        b:SetAlpha(stepAt and i < stepAt and DONE_PIP or 1)
        b:Show()
    end
    for j = fit + 1, #row.pip do
        row.pip[j]:Hide()
        row.pip[j].line = nil
    end
end

local function RowTime()
    if not (row and row:IsShown()) then return end
    local c = head and Clock() or ""
    if row.time:GetText() == c then return end
    row.time:SetText(c)
    -- the time's seat as wide as its words; none without a time
    row.well:SetShown(c ~= "")
    row.well:SetWidth(c ~= "" and math.ceil(row.time:GetStringWidth() or 0) + 2 * TIME_PAD + 2 * SEAT or 0.01)
    Pips()
end
-- The plate on the map's frame: its foot and sides, the frame's (not the
-- art drawn in it, which zooming moves). Kept in rowAt (x0, x1, foot, from
-- the frame's top left) for the rim (Paint).
function RowPlace()
    if not row then return end
    local fw, fh = Size()
    local x0, x1, foot = 0, fw, fh
    x0, x1, foot = math.floor(x0 + 0.5), math.floor(x1 + 0.5), math.floor(foot + 0.5)
    local at = rowAt
    if at and at[1] == x0 and at[2] == x1 and at[3] == foot then return end
    rowAt = { x0, x1, foot }
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", frame, "TOPLEFT", x0, -foot)
    row:SetPoint("TOPRIGHT", frame, "TOPLEFT", x1, -foot)
    row.span = x1 - x0
    RowFace()
    Pips()
end
-- the face's band of rows and its tiles, for the plate's size
function RowFace()
    if not row then return end
    -- (the placed width: the holder is its, less the ends)
    local px = (HOLD_H + 2 * PLATE_PAD) / PLATE_ROWS
    local w = math.max(0, (row.span or 0) - 2 * (PLATE_JOIN - PLATE_EDGE) * px)
    local fade = PLATE_FADE * px
    local rows = math.min(256, (HOLD_H + 2 * PLATE_PAD) * UA)
    local top = (256 - rows) / 2
    row.face:SetTexCoord(0, (w + 2 * fade) / (256 / UA), top / 256, (top + rows) / 256)
end
local function StepRow()
    if not row then return end
    local on = R.Wide() and hooks.Guide() and true or false
    local was = row:IsShown()
    row:SetShown(on)
    if on ~= was and hooks.HeadLine then hooks.HeadLine(on) end
    if not on then return end
    RowFace()
    row.count:SetText(stepAt and format("%d/%d", stepAt, stepCount) or "-")
    local G = ns.questGuide
    for _, b in ipairs({ row.back, row.next }) do
        local can = G ~= nil and guided ~= nil
            and (b == row.next and G.CanNext(guided) or b == row.back and G.CanBack(guided)) or false
        b:SetEnabled(can)
        b:GetNormalTexture():SetDesaturated(not can)
        b:SetAlpha(can and 1 or 0.45)
    end
    RowTime()
    Pips()
end
function R.StepRow() return row end

-- every stop, leg, tile and the arrow, for the view as it is
local SliderSync                -- the zoom bar (below), kept with the view
local slider
local SLIDER_LINGER = 2         -- seconds the zoom bar stays after the wheel's last turn
local groups = {}               -- the badges drawn: stops close together share one
function R.Groups() return groups end
local function Paint()
    local v = View()
    RowPlace()
    SliderSync()
    -- the minimap's own arrow to the waypoint gone while the marks are
    -- drawn over it (console/minimap.lua)
    if ns.RouteMinimapArrow then ns.RouteMinimapArrow(R.Marks() and v ~= nil and art ~= nil) end
    if not (v and art) then
        for _, t in ipairs(tiles) do t:Hide() end
        for _, t in ipairs(explored) do t:Hide() end
        for _, b in ipairs(stops) do b:Hide() end
        for _, l in ipairs(lines) do l:Hide() end
        arrow:Hide()
        eta:Hide()
        return
    end
    if blend > 0 or blendGoal > 0 then Tiles(v) end
    -- the marks hidden: the map and you on it alone
    if not R.Marks() then
        wipe(groups)
        for _, b in ipairs(stops) do b:Hide() end
        for _, l in ipairs(lines) do l:Hide() end
        eta:Hide()
        Arrow(v)
        return
    end
    local fw, fh = Size()
    -- the rim stays clear of the wide view's foot: above the step row's
    -- plate, while it shows
    local rh = fh
    if row and row:IsShown() and rowAt then rh = math.min(fh, rowAt[3]) end
    local k = IconScale()
    local STOP, PIP, SPREAD = STOP * k, PIP * k, SPREAD * k     -- (this paint's, scaled)
    -- each stop's place; out of this zone or the view, on the rim toward it.
    -- Stops close together share a badge (the head's, else the first's),
    -- the rest pushed off those before them (flight.lua's rule)
    wipe(groups)
    for _, s in ipairs(route) do
        local x, y = Screen(v, s.x, s.y)
        s.rim = s.away or x < 0 or y < 0 or x > fw or y > rh
        s.lx, s.ly = x, y               -- (its legs go to where it is, clipped)
        if s.rim then x, y = Rim(x, y, fw, rh, PIP / 2 + 2) end
        local near = (s.rim and PIP or STOP) * 0.8
        local into
        for _, g in ipairs(groups) do
            if g.rim == s.rim then
                local dx, dy = x - g.x, y - g.y
                if dx * dx + dy * dy < near * near then into = g break end
            end
        end
        if into then
            into.members[#into.members + 1] = s
            if s.entry == head then into.lead = s end
        else
            groups[#groups + 1] = { x = x, y = y, rim = s.rim, members = { s }, lead = s }
        end
    end
    for i, g in ipairs(groups) do
        local x, y = g.x, g.y
        local gap = g.rim and PIP + 2 or SPREAD
        for j = 1, i - 1 do
            local o = groups[j]
            local dx, dy = x - o.x, y - o.y
            local d2 = dx * dx + dy * dy
            if d2 < gap * gap then
                local push = d2 > 0 and gap / math.sqrt(d2) or 1
                x, y = o.x + (d2 > 0 and dx * push or gap), o.y + (d2 > 0 and dy * push or 0)
            end
        end
        g.x, g.y = x, y
    end
    -- the legs: through the stops in order, each by its steps past the
    -- head; from you to the head, your own
    drawn = 0
    local cut = STOP / 2 + 1
    local at                    -- the head's place among the stops in this zone
    local n = 0
    for _, s in ipairs(route) do
        if not s.away then
            n = n + 1
            if s.entry == head then at = n end
        end
    end
    local prev
    n = 0
    for _, s in ipairs(route) do
        if not s.away then
            n = n + 1
            if prev then
                local step = (at == nil and n - 1) or (n > at and n - at) or nil
                Leg(prev.lx, prev.ly, s.lx, s.ly, cut, cut, step, fw, fh, k)
            end
            prev = s
        end
    end
    if you then
        local yx, yy = Screen(v, you.x, you.y)
        for _, s in ipairs(route) do
            if s.entry == head and not s.away then Leg(yx, yy, s.lx, s.ly, 10 * k, cut, 0, fw, fh, k) end
        end
    end
    for i = drawn + 1, #lines do lines[i]:Hide() end
    for i, g in ipairs(groups) do
        local b = Stop(i)
        local s = g.lead
        b.members, b.entry, b.line = g.members, s.entry, { quest = s.entry }
        ns.QuestHover(b, s.entry and s.entry.id)
        b.head = s.entry == head
        local size = g.rim and PIP or STOP
        b:SetSize(size, size)
        b.badge.size = size
        b.glow:SetSize(size + 10 * k, size + 10 * k)
        -- off the map: pointed from the middle out to it
        local turn = g.rim and math.atan2(-(g.x - fw / 2), -(g.y - rh / 2)) or nil
        R.Paint(b.badge, s.label, b.head, #g.members - 1, turn)
        b:ClearAllPoints()
        b:SetPoint("CENTER", frame, "TOPLEFT", g.x, -g.y)
        b:SetFrameLevel(pins:GetFrameLevel() + (b.head and 4 or g.rim and 2 or 3))
        b:Show()
    end
    for i = #groups + 1, #stops do
        stops[i]:Hide()
        stops[i].line, stops[i].entry, stops[i].members = nil, nil, nil
    end
    Arrow(v)
    Glow()
    -- the head's time, over its stop (not on the rim)
    local top
    for _, g in ipairs(groups) do
        if not g.rim then
            for _, m in ipairs(g.members) do if m.entry == head then top = g end end
        end
    end
    if top then top.size = STOP end
    Timer(top)
end

-- The Guide's list drawn: called by zone.lua's Refresh, before its rows
function R.Draw(plan, top)
    wipe(labels)
    wipe(route)
    if not frame then return end
    local shown = R.Shown()
    frame:SetShown(shown)
    stepAt, stepCount = nil, 0
    stepOrder = {}
    if not shown then StepRow() return end
    local before = zone
    zone = ZoneMap()
    if zone ~= before then fit = nil end
    Art(zone)
    head, guided = top, top
    local n = 0
    local G = ns.questGuide
    for _, e in ipairs(plan or {}) do
        local g = e.guide
        if g and not (G and G.Skipped(e)) then
            local x, y = OnMap(g.where)
            local away = g.away == true or (x ~= nil and (x < 0 or x > 1 or y < 0 or y > 1))
            if x then
                local label
                if g.kind == "pick" then label = "!"
                elseif g.kind == "turnin" then label = "?"
                else n = n + 1; label = tostring(n) end
                labels[e] = label
                route[#route + 1] = { entry = e, x = x, y = y, away = away, label = label }
            end
        end
    end
    -- (2026-12-02, the user's: the line after a turn-in stepped to went on
    -- to the next turn-in, past the work before it at Fire Plume Ridge) the
    -- route from you: the head first, then the rest still to do in the
    -- Guide's order, those before the head among them (their labels kept)
    stepCount = #route
    stepOrder = {}
    for i, s in ipairs(route) do stepOrder[i] = { entry = s.entry, label = s.label } end
    for i, s in ipairs(route) do
        if s.entry == head then
            stepAt = i
            if i > 1 then table.insert(route, 1, table.remove(route, i)) end
            break
        end
    end
    -- (2026-12-07, the user's) a /way pin leads: its stop first, the head
    -- ringed, your leg and the time to it (quests/way.lua); the Guide's
    -- steps go on under it
    local way = ns.way and ns.way.Entry()
    if way then
        local x, y = OnMap(way.guide.where)
        if x then
            labels[way] = WAY
            table.insert(route, 1, { entry = way, x = x, y = y, away = x < 0 or x > 1 or y < 0 or y > 1,
                label = WAY })
        end
        head = way
    end
    you = Me()
    -- fitted again for a new plan's stops (zoomed in, kept till you leave it)
    local key = {}
    -- (2026-12-01, the user's: the wheel's zoom thrown away) the stops and
    -- their order, not their places: a wide quest's nearest spot moves as you do
    for _, s in ipairs(route) do key[#key + 1] = s.label .. ":" .. tostring(s.entry.id) end
    key = table.concat(key, " ")
    -- (and for a frame of another size: wide, or back)
    local fw, fh = Size()
    if not fit or fit.fw ~= fw or fit.fh ~= fh or key ~= frame.fitted and zoom == 1 then
        frame.fitted = key
        Fit()
    end
    Paint()
    StepRow()
end

-- where you stand, every TICK: the view follows you
local function Tick()
    if not (art and fit) then return end
    you = Me()
    if close then
        if not CanClose() then
            Close(false)
        elseif Minimap:GetZoom() ~= mmZoom then
            Minimap:SetZoom(mmZoom)
        end
    end
    Paint()
    RowTime()
end

-- The mouse wheel: in about you, to ZOOM_MAX; out till the whole zone is
-- in view from anywhere in it; through the fit on the way
function R.Zoom(delta)
    if not fit then return end
    if slider then slider.till = GetTime() + SLIDER_LINGER end
    -- on the minimap: its own steps; out past its widest, the zone's map
    -- back at its scale
    if close then
        if delta > 0 then
            mmZoom = math.min(MM_MOST, mmZoom + 1)
        elseif mmZoom > 0 then
            mmZoom = mmZoom - 1
        else
            zoom = Match() or zoom
            Close(false)
            Paint()
            return
        end
        Minimap:SetZoom(mmZoom)
        Paint()
        return
    end
    local was = zoom
    local want = zoom * (delta > 0 and 1.5 or 1 / 1.5)
    -- in to the minimap's widest scale (or the zone's closest): onto it
    if delta > 0 and CanClose() then
        local match = Match()
        if match and (want >= match * 0.999 or was >= ZOOM_MAX) then
            zoom = match
            Close(true)
            Paint()
            return
        end
    end
    zoom = math.max(Least(), math.min(ZOOM_MAX, want))
    if (was - 1) * (zoom - 1) < 0 then zoom = 1 end
    if math.abs(zoom - 1) < 0.01 then zoom = 1 end
    Paint()
end

-- ---------------------------------------------------------- the zoom bar
-- (2026-12-12, the user's pick B2: art/strips/gen_zoom_slider_mockups.py) a
-- bare bar along the map's top: its left part the zone's map, from the fit in to where the
-- minimap takes over, its right part the minimap's steps, the gap between
-- them the switch; gold up to a slim white knob. No words. Dragged or
-- clicked, it zooms; the wheel on it zooms as on the map. (2026-12-12, the
-- user's) it shows only as you wheel, and fades SLIDER_LINGER seconds after
-- the last turn (held while dragged or under the pointer). Without the
-- minimap to take over (CanClose), the zone's part is the whole bar.
local SLIDER_INSET, SLIDER_TOP, SLIDER_H = 28, 12, 4
local SLIDER_GAP, KNOB_W, KNOB_H = 3, 4, 14
local SLIDER_SHARE = 0.4        -- the zone's part, of the bar, with the minimap's beside it
local SLIDER_FADE = 0.2         -- seconds, in or out

-- where the zone's map hands over (the wheel's rule, R.Zoom)
local function ZoneTop()
    local m = CanClose() and Match()
    return m and math.min(m, ZOOM_MAX) or ZOOM_MAX
end
local function Share() return (CanClose() and Match()) and SLIDER_SHARE or 1 end

-- the knob's place on the bar, 0 to 1, for the zoom as it stands
local function SliderPos()
    local share = Share()
    if close then return share + (1 - share) * mmZoom / MM_MOST end
    local top = ZoneTop()
    if zoom <= 1 or top <= 1 then return 0 end
    return share * math.min(1, math.log(zoom) / math.log(top))
end
R.SliderPos = SliderPos

-- the zoom for a place on the bar: the zone's part smooth (as the wheel's
-- scale grows), the minimap's in its steps
function R.SliderTo(pos)
    if not fit then return end
    pos = math.max(0, math.min(1, pos))
    local share = Share()
    if share < 1 and pos > share then
        local step = math.floor((pos - share) / (1 - share) * MM_MOST + 0.5)
        if not close then
            zoom = Match() or zoom
            Close(true)
        end
        if mmZoom ~= step then
            mmZoom = step
            Minimap:SetZoom(mmZoom)
        end
    else
        if close then
            zoom = Match() or zoom
            Close(false)
        end
        zoom = math.max(1, math.min(ZOOM_MAX, ZoneTop() ^ (pos / share)))
        if math.abs(zoom - 1) < 0.01 then zoom = 1 end
    end
    Paint()
end

local function Bar(layer, sub, r, g, b, a)
    local t = slider.bar:CreateTexture(nil, layer, nil, sub)
    t:SetColorTexture(r, g, b, a)
    return t
end

local function BuildSlider()
    slider = CreateFrame("Frame", nil, frame)
    slider:SetPoint("TOPLEFT", SLIDER_INSET - 6, -(SLIDER_TOP - KNOB_H / 2 - 2))
    slider:SetPoint("TOPRIGHT", -(SLIDER_INSET - 6), -(SLIDER_TOP - KNOB_H / 2 - 2))
    slider:SetHeight(KNOB_H + 4)
    slider:SetFrameLevel(eta:GetFrameLevel() + 2)
    slider:EnableMouse(true)
    slider:EnableMouseWheel(true)
    slider:SetAlpha(0)
    slider:Hide()
    slider.alpha, slider.goal = 0, 0
    local bar = CreateFrame("Frame", nil, slider)
    bar:SetPoint("LEFT", 6, 0)
    bar:SetPoint("RIGHT", -6, 0)
    bar:SetHeight(SLIDER_H)
    slider.bar = bar
    slider.zoneTrack = Bar("BACKGROUND", 0, 0, 0, 0, 0.55)
    slider.mapTrack = Bar("BACKGROUND", 0, 0, 0, 0, 0.55)
    slider.zoneFill = Bar("ARTWORK", 0, GOLD[1] * 0.85, GOLD[2] * 0.85, GOLD[3] * 0.85, 1)
    slider.mapFill = Bar("ARTWORK", 0, GOLD[1], GOLD[2], GOLD[3], 1)
    for _, t in ipairs({ slider.zoneTrack, slider.mapTrack, slider.zoneFill, slider.mapFill }) do
        t:SetHeight(SLIDER_H)
    end
    slider.knobEdge = Bar("OVERLAY", 0, 0, 0, 0, 0.65)
    slider.knobEdge:SetSize(KNOB_W + 2, KNOB_H + 2)
    slider.knob = Bar("OVERLAY", 1, 1, 1, 1, 1)
    slider.knob:SetSize(KNOB_W, KNOB_H)
    slider.knob:SetPoint("CENTER", slider.knobEdge, "CENTER")
    local function At()
        local x = GetCursorPosition() / slider:GetEffectiveScale()
        local left, w = bar:GetLeft(), bar:GetWidth()
        if not (left and w and w > 0) then return end
        return (x - left) / w
    end
    slider:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        self.dragging = true
        local p = At()
        if p then R.SliderTo(p) end
    end)
    slider:SetScript("OnMouseUp", function(self)
        self.dragging = false
        SliderSync()
    end)
    slider:SetScript("OnHide", function(self) self.dragging = false end)
    slider:SetScript("OnMouseWheel", function(_, delta) R.Zoom(delta) end)
    slider:SetScript("OnUpdate", function(self, elapsed)
        if self.dragging then
            local p = At()
            if p and math.abs(p - (self.last or -1)) > 0.002 then
                self.last = p
                R.SliderTo(p)
            end
        end
        -- the linger run out, the pointer gone: fading
        local stay = self.dragging or (self.till or 0) > GetTime() or (self.alpha > 0 and self:IsMouseOver())
        self.goal = stay and 1 or 0
        if self.alpha ~= self.goal then
            local step = elapsed / SLIDER_FADE
            self.alpha = self.goal < self.alpha and math.max(self.goal, self.alpha - step)
                or math.min(self.goal, self.alpha + step)
            self:SetAlpha(self.alpha)
        end
        -- gone, never left shown at nothing (it would take the clicks)
        if self.alpha == 0 and self.goal == 0 then self:Hide() end
    end)
end

-- the bar laid for the zoom as it stands, shown while zoomed in past the fit
function SliderSync()
    if not slider then return end
    local want = fit and art and (slider.dragging or (slider.till or 0) > GetTime()
        or (slider:IsShown() and slider.alpha > 0 and slider:IsMouseOver())) and true or false
    slider.goal = want and 1 or 0
    if want and not slider:IsShown() then slider:Show() end
    if not want and slider.alpha == 0 then slider:Hide() end
    local w = slider.bar:GetWidth()
    if not (w and w > 0) then return end
    local share = Share()
    local zoneEnd = share < 1 and share * w - SLIDER_GAP / 2 or w
    local mapStart = share * w + SLIDER_GAP / 2
    local kx = SliderPos() * w
    local bar = slider.bar
    local function lay(t, a, b)
        if b - a < 0.5 then t:Hide() return end
        t:ClearAllPoints()
        t:SetPoint("LEFT", bar, "LEFT", a, 0)
        t:SetWidth(b - a)
        t:Show()
    end
    lay(slider.zoneTrack, 0, zoneEnd)
    lay(slider.zoneFill, 0, math.min(kx, zoneEnd))
    if share < 1 then
        lay(slider.mapTrack, mapStart, w)
        lay(slider.mapFill, mapStart, kx)
    else
        slider.mapTrack:Hide()
        slider.mapFill:Hide()
    end
    slider.knobEdge:ClearAllPoints()
    slider.knobEdge:SetPoint("CENTER", bar, "LEFT", kx, 0)
end
function R.Slider() return slider end

-- ------------------------------------------------------------- the buttons
local function Say(text)
    if UIErrorsFrame then UIErrorsFrame:AddMessage("MedalUI: " .. text, 1, 0.82, 0) end
end

-- the column's button: the route's marks on the map, or away (on, the
-- Guide on too)
function R.Toggle()
    if R.Chosen() then
        ns.SetOption("zoneRouteMarks", false)
        return
    end
    if ns.db.zoneSort ~= "guide" then ns.SetOption("zoneSort", "guide") end
    ns.SetOption("zoneRouteMarks", true)
end

-- the corner's: over the list too, or back in the well (not in combat
-- while a quest item's button is out over the list)
function R.Widen()
    if hooks.Holds() then
        Say(Tr["Its quest items are out: after combat."])
        return
    end
    ns.SetOption("zoneRoute", Mode() == "wide" and "well" or "wide")
end

function R.ButtonTip()
    if R.Chosen() then
        local line = Tr["Hide the route's stops and line on the map."]
        if Resting() then line = line .. " " .. Tr["Not shown in an inn or a city."] end
        return Tr["Route"], line
    end
    local line = Tr["The Guide's quests on the zone's map, in its order, a line from you through them."]
    if ns.db.zoneSort ~= "guide" then line = line .. " " .. Tr["Turns the Guide on."] end
    return Tr["Route"], line
end

-- ---------------------------------------------------------------- build
function R.Build(well_, list_, hooks_)
    well, list, hooks = well_, list_, hooks_
    if ns.db.zoneRoute == "off" then ns.db.zoneRoute = "well" end
    frame = CreateFrame("Frame", "MedalUIZoneRoute", well)
    frame:SetPoint("TOPLEFT", 1, -1)
    frame:SetPoint("BOTTOMRIGHT", -1, 1)
    frame:SetFrameLevel(well:GetFrameLevel() + 2)
    frame:SetClipsChildren(true)
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(_, delta) R.Zoom(delta) end)
    back = frame:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    -- past the zone's art (a view wider than it): its parchment, darkened
    back:SetColorTexture(0.13, 0.105, 0.07, 1)
    -- (the minimap, lent while close, sits at the frame's level + 2, its
    -- addons' pins a few over it: the zone's map over them all, then the
    -- route's)
    canvas = CreateFrame("Frame", nil, frame)
    canvas:SetAllPoints()
    canvas:SetFrameLevel(frame:GetFrameLevel() + 10)
    pins = CreateFrame("Frame", nil, frame)
    pins:SetAllPoints()
    pins:SetFrameLevel(frame:GetFrameLevel() + 12)
    -- you, over the stops (2026-12-01: larger, on a layer of its own)
    local over = CreateFrame("Frame", nil, frame)
    over:SetAllPoints()
    over:SetFrameLevel(pins:GetFrameLevel() + 5)
    arrow = over:CreateTexture(nil, "OVERLAY", nil, 7)
    arrow:SetTexture(ARROW)
    arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
    arrow:Hide()
    -- the head's time: (2026-12-02, the user's: "less obtrusive, more
    -- minimal") small words by its stop, no box: cream, a dark shadow under
    eta = CreateFrame("Frame", nil, frame)
    eta:SetFrameLevel(pins:GetFrameLevel() + 6)
    eta:SetHeight(12)
    eta.text = ns.Text(eta, 9)
    eta.text:SetPoint("CENTER", 0, 0)
    eta.text:SetTextColor(1, 0.95, 0.8, 0.85)
    eta.text:SetShadowColor(0, 0, 0, 1)
    eta.text:SetShadowOffset(1, -1)
    eta:Hide()
    BuildSlider()
    -- the wide map's step row (StepRow), over the list's head line:
    -- (2026-12-02, the user's) Unbound bar 1's plate, hung from the map's
    -- foot: its own textures laid as bars/free.lua lays bar 1's (the face
    -- tiled, the ends at the art's scale, the body column stretched), the
    -- stepper's keys (bar 1's, turned) in its stepper's seat, the time in
    -- the drawer's; the title on the face
    row = CreateFrame("Frame", nil, list)
    row:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 0)
    row:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, 0)
    row:SetHeight(HOLD_H + 2 * PLATE_PAD)
    -- (over the map's pins and its labels: it may lie on the frame)
    row:SetFrameLevel(math.max(list:GetFrameLevel() + 20, eta:GetFrameLevel() + 4))
    -- the holder the plate stands round: PLATE_PAD past it above (its top
    -- on the drawn map's foot) and below
    local px = (HOLD_H + 2 * PLATE_PAD) / PLATE_ROWS
    local reach, tall = PLATE_JOIN * px, 256 * px
    local inset = (PLATE_JOIN - PLATE_EDGE) * px        -- the end's visible part
    local hold = CreateFrame("Frame", nil, row)
    hold:SetPoint("TOPLEFT", inset, -PLATE_PAD)
    hold:SetPoint("TOPRIGHT", -inset, -PLATE_PAD)
    hold:SetHeight(HOLD_H)
    row.hold = hold
    local function tex(layer, sub, file)
        local t = hold:CreateTexture(nil, layer, nil, sub)
        if file then t:SetTexture(BAR .. file) end
        return t
    end
    local artTop = PLATE_PAD + PLATE_EDGE * px          -- the art's top, over the holder's
    -- the face at bar 1's own grain (not stretched to this short plate):
    -- a band of its rows as tall as the plate at bar 1's scale, tiled across
    -- every 256 / UA (RowFace)
    row.face = tex("BACKGROUND", -2)
    row.face:SetTexture(BAR .. "plate-face", "REPEAT", "CLAMP")
    row.face:SetPoint("TOPLEFT", -PLATE_FADE * px, PLATE_PAD)
    row.face:SetPoint("BOTTOMRIGHT", PLATE_FADE * px, -PLATE_PAD)
    -- (2026-12-02, the user's pick "A") the ends' top corners square, flush
    -- with the map's: plate-foot, the plate's end so cut (art/bars/gen_plate.py)
    row.endL = tex("BACKGROUND", -1, "plate-foot")
    row.endL:SetTexCoord(0, PLATE_JOIN / 256, 0, 1)
    row.endL:SetSize(reach, tall)
    row.endL:SetPoint("TOPRIGHT", hold, "TOPLEFT", 0, artTop)
    row.endR = tex("BACKGROUND", -1, "plate-foot")
    row.endR:SetTexCoord(PLATE_JOIN / 256, 0, 0, 1)
    row.endR:SetSize(reach, tall)
    row.endR:SetPoint("TOPLEFT", hold, "TOPRIGHT", 0, artTop)
    row.body = tex("BACKGROUND", -1, "plate")
    row.body:SetTexCoord(PLATE_BODY[1] / 256, PLATE_BODY[2] / 256, 0, 1)
    row.body:SetPoint("TOPLEFT", 0, artTop)
    row.body:SetPoint("TOPRIGHT", 0, artTop)
    row.body:SetHeight(tall)
    -- the stepper: its seat, a key at each end, the count between
    local stepW = 2 * KEY + COUNT_W
    row.seat = tex("BACKGROUND", 1, "seat-pager")
    row.seat:SetPoint("TOPLEFT", -SEAT, SEAT)
    row.seat:SetSize(stepW + 2 * SEAT, HOLD_H + 2 * SEAT)
    local function Step(file, by, tip)
        local b = CreateFrame("Button", nil, hold)
        b:SetSize(KEY, KEY)
        for _, part in ipairs({ { "SetNormalTexture", "" }, { "SetPushedTexture", "-pushed" } }) do
            b[part[1]](b, BAR .. file .. part[2])
        end
        b:SetHighlightTexture(BAR .. "key-highlight", "ADD")
        for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b:GetHighlightTexture() }) do
            t:SetRotation(math.pi / 2)
        end
        b:SetScript("OnClick", function()
            local G = ns.questGuide
            if G and guided and (by > 0 and G.Next(guided) or by < 0 and G.Back(guided)) then hooks.Refresh() end
        end)
        b:SetScript("OnEnter", function(self) ns.Tip(self, ns.side.Beside, { title = tip }) end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return b
    end
    -- (key-up turned a quarter left points left; key-down, right)
    row.back = Step("key-up", -1, Tr["Back a step"])
    row.back:SetPoint("LEFT", 0.5, 0)
    row.count = ns.Text(hold, 11)
    row.count:SetPoint("LEFT", KEY, 0)
    row.count:SetWidth(COUNT_W)
    row.count:SetJustifyH("CENTER")
    row.count:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    row.next = Step("key-down", 1, Tr["On a step"])
    row.next:SetPoint("LEFT", KEY + COUNT_W - 0.5, 0)
    -- the time, in the drawer's seat at the right (as wide as its words)
    row.well = tex("BACKGROUND", 1, "seat-drawer")
    row.well:SetPoint("TOPRIGHT", SEAT, SEAT)
    row.well:SetHeight(HOLD_H + 2 * SEAT)
    row.time = ns.Text(hold, 11)
    row.time:SetPoint("RIGHT", -TIME_PAD, 0)
    row.time:SetJustifyH("RIGHT")
    row.time:SetWordWrap(false)
    row.time:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    -- the route's steps between the stepper's seat and the time's (Pips)
    row.pips = CreateFrame("Frame", nil, hold)
    row.pips:SetPoint("TOPLEFT", stepW + 8, 0)
    row.pips:SetPoint("BOTTOMLEFT", stepW + 8, 0)
    row.pips:SetPoint("RIGHT", row.well, "LEFT", -8, 0)
    row.pip = {}
    -- the face's tiling, for the plate's width
    hold:SetScript("OnSizeChanged", function() RowFace() end)
    row:Hide()
    -- the corner's button: wide, or back
    -- (2026-12-01) in the windows' gold edge, the double chevron turned
    -- outward to widen, inward to narrow (R.Layout)
    -- (on the well, not the route: its corner in an instance too, over the minimap)
    widen = CreateFrame("Button", nil, well)
    widen:SetSize(20, 20)
    widen:SetPoint("TOPRIGHT", -5, -5)
    -- (over the zone's name, the band zone.lua shows under the pointer)
    widen:SetFrameLevel(well:GetFrameLevel() + 24)
    ns.window.Face(widen)
    widen.glyph = widen:CreateTexture(nil, "ARTWORK")
    widen.glyph:SetSize(20, 20)
    widen.glyph:SetPoint("CENTER")
    widen.glyph:SetTexture(ns.media .. "strips\\chevron-double")
    widen.lit = widen:CreateTexture(nil, "HIGHLIGHT")
    widen.lit:SetAllPoints()
    widen.lit:SetColorTexture(1, 1, 1, 0.08)
    widen:SetScript("OnClick", function(self)
        R.Widen()
        if GameTooltip:IsOwned(self) then self:GetScript("OnEnter")(self) end
    end)
    widen:SetScript("OnEnter", function(self)
        local wide = Mode() == "wide"
        ns.Tip(self, "ANCHOR_TOP", { title = wide and Tr["Narrow"] or Tr["Widen"], color = GOLD, wrap = true,
            { "body", wide and Tr["The map back in its well, the list beside it."]
                or Tr["The map over the list too; the Guide's step in a row under it."] } })
    end)
    widen:SetScript("OnLeave", function() GameTooltip:Hide() end)
    -- (2026-12-01, the user's) only while the pointer is over the map: it
    -- fades in, and out after (R.frame's OnUpdate)
    widen:SetAlpha(0)
    local WIDEN_FADE = 0.15
    widen:SetScript("OnUpdate", function(_, elapsed)
        -- under the pointer only (over the minimap too, close in or in an
        -- instance: the well's rect, whatever is on it)
        local a, want = widen:GetAlpha(), well:IsMouseOver() and 1 or 0
        if a ~= want then
            local step = elapsed / WIDEN_FADE
            widen:SetAlpha(want > a and math.min(want, a + step) or math.max(want, a - step))
        end
    end)
    frame:Hide()
    local wait = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        -- the zone's map fading over the minimap, or back
        if blend ~= blendGoal then
            local step = elapsed / FADE
            blend = blendGoal < blend and math.max(blendGoal, blend - step) or math.min(blendGoal, blend + step)
            canvas:SetAlpha(blend)
            if blend == 1 and not close then
                if hooks.Lend then hooks.Lend() end     -- whole again: the minimap home
                Paint()
            end
        end
        wait = wait - elapsed
        if wait > 0 then return end
        wait = close and CLOSE_TICK or TICK
        Tick()
    end)
    frame:SetScript("OnSizeChanged", function()
        fit = nil
        if frame:IsShown() then
            Fit()
            if close then
                zoom = Match() or zoom
                if ns.RefitMinimap then ns.RefitMinimap() end
            end
            Paint()
        end
    end)
    -- gone (the route away, the tab or the panel): off the minimap at once,
    -- at its scale
    frame:SetScript("OnHide", function()
        if close or blend < 1 then
            if close then zoom = Match() or zoom end
            close, blend, blendGoal = false, 1, 1
            canvas:SetAlpha(1)
        end
    end)
    R.frame, R.widen, R.row = frame, widen, row
end

-- the corner button's mark: spread or gather
function R.Layout()
    if not widen then return end
    -- (the chevrons point down: a quarter turn to the right, or the left)
    widen.glyph:SetRotation(Mode() == "wide" and -math.pi / 2 or math.pi / 2)
end

-- (the harness's look in)
function R.Stops() return route, stops end
function R.Tiles() return tiles end
function R.ForgetYards() if art then art.yw = nil end end
function R.Explored() return explored end

ns.OnSetting("zoneRouteMarks", function()
    if frame and frame:IsShown() then Paint() end
end)
ns.OnSetting("zoneRouteScale", function()
    if frame and frame:IsShown() then Paint() end
end)

-- in or out of an inn or a city: the marks off or back
ns.On("PLAYER_UPDATE_RESTING", function()
    if frame and frame:IsShown() then Paint() end
end)

-- a place newly explored: painted in at once
ns.On("MAP_EXPLORATION_UPDATED", function()
    if art then art.explored = nil end
    if frame and frame:IsShown() then Paint() end
end)
function R.Arrow() return arrow end
function R.Eta() return eta end
function R.HeadEntry() return head end
