-- The minimap moves into the ring: reparented to the console, masked round,
-- a touch larger than the hole so its edge tucks under the gold. Zoom is on
-- the mouse wheel. (The combat swap to the CC tracker comes later.)
local _, ns = ...
local Tr = ns.L

local console = ns.console
-- the hover label's look: the window trim on a brown well, both see-through
local GOLD_D = ns.gold.dark
local AREA_BROWN = { 0.165, 0.125, 0.071 }      -- #2a2012
local AREA_ALPHA = 0.8
local AREA_SIZE, AREA_PAD, AREA_INSET = 10, 3, 4
local AREA_FADE_IN, AREA_FADE_OUT = 0.5, 1      -- seconds it takes to come and to go
-- the corner's frame (below): its plate, rules and words, at rest and lit
local PLATE, PLATE_LIT = { 0.114, 0.094, 0.063 }, AREA_BROWN
local RULE, RULE_LIT = { 0.239, 0.196, 0.110 }, { 0.353, 0.290, 0.157 }
local GOLD_B, GOLD_L = ns.Themed({ 0.851, 0.718, 0.353 }), ns.Themed({ 0.941, 0.831, 0.541 })
local DIM = { 0.659, 0.604, 0.486 }
local HEAD_H, FOOT_H = 22, 18

-- ------------------------------------------------------------ where it goes
-- The Reticule's minimap stands in the screen's top-right corner, and the
-- console's bay is the 2x5 grid's (console/bar7.lua); the console's art
-- follows (console/frame.lua). (2026-12-01, the user's: it no longer moves
-- into the bay, by a key or by itself.) Unbound's is in the corner too.
local lent                                  -- the side panel's Zone tab's well, while it has the map
local lentAs                                -- how: { cover, wheel } (the Zone tab's route, close in)

function ns.MinimapMoves()
    local mm = ns.layout and ns.layout.minimap
    return mm and mm.relocate and true or false
end

-- the corner's, wherever a profile has one (the Reticule, Unbound)
function ns.MinimapInCorner() return ns.MinimapMoves() end

ns.On("PLAYER_LOGIN", function()
    local _, r, top, bottom = unpack(ns.windows.ring)
    local size = 2 * r + 2 * ns.layout.minimapBleed
    local mmCfg = ns.layout.minimap

    -- The minimap draws true only when it is square: on a wider frame the
    -- ground stretches to fill it while the icons keep a square's spacing, so
    -- they drift off what they mark. So it stays square, as wide as the
    -- longer side of where it shows, and its mask keeps that place's shape:
    -- the bay's (art/console/gen_light_console.py) is a band across the
    -- middle. A parent that clips its children does not crop it: the client
    -- draws the minimap past its parent's edges.
    --
    -- The mask hides only the ground, though, and the pins addons hang on
    -- the minimap are frames of their own, drawn over the whole square. The
    -- parent that cannot crop the ground does crop them (measured in game,
    -- in and out of combat): the minimap sits in a frame of the shown shape,
    -- clipping, so nothing on it shows past the gold. A pin floated to the
    -- edge of a round map past the band is cut off with it.
    local round = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
    local square = "Interface\\Buttons\\WHITE8X8"
    local clip = CreateFrame("Frame", "MedalUIMinimapClip", console)
    clip:SetFrameLevel(math.max(0, ns.levels.bars - 1))
    clip:SetClipsChildren(true)
    clip:SetPoint("CENTER", Minimap, "CENTER")
    Minimap:SetParent(clip)
    Minimap:SetFrameStrata(console:GetFrameStrata())
    Minimap:SetFrameLevel(ns.levels.bars)
    Minimap:SetScale(1)
    -- the square's side and the mask for w x h shown (or always square)
    local function Shape(w, h, always)
        local side = math.max(w, h)
        if always then return side, square end
        if not (mmCfg and mmCfg.square) then return side, round end
        if w ~= h and mmCfg.bayMask then return side, ns.media .. mmCfg.bayMask end
        return side, square
    end
    -- w x h shown, from a square as big as the longer side; what the mask
    -- hides takes no clicks, pings or the wheel either
    -- (2026-12-01, the user's: "much larger than the zone tab") lent to the
    -- route's frame, close in: the map's own drawing ignores its parent's
    -- clipping, so a band mask the frame's shape cuts the square to it
    -- (art/minimap/gen_bands.py: the middle k of 128, rounded down: never
    -- past the frame, at most a pixel or two short of it)
    local function Band(w, h)
        local long, short = math.max(w, h), math.min(w, h)
        local k = long > 0 and math.floor(128 * short / long) or 128
        if k >= 128 then return square end
        return ns.media .. "minimap\\band-" .. (w > h and "h" or "v") .. "-" .. math.max(8, k)
    end
    local function Fit(w, h, always, band)
        local side, mask = Shape(w, h, always)
        if band then mask = Band(w, h) end
        ns.minimapShape = mask == round and "ROUND" or "SQUARE"
        Minimap:SetSize(side, side)
        clip:SetSize(w, h)
        Minimap:SetHitRectInsets((side - w) / 2, (side - w) / 2, (side - h) / 2, (side - h) / 2)
        Minimap:SetMaskTexture(mask)
    end

    -- While the side panel's Zone tab has the map (strips/zone.lua), its
    -- place here stands empty: black, in the shape the map shows there.
    -- (Something else is to fill it later.)
    local hole = CreateFrame("Frame", "MedalUIMinimapEmpty", console)
    hole:SetFrameLevel(clip:GetFrameLevel())
    hole:SetClipsChildren(true)
    local dark = hole:CreateTexture(nil, "BACKGROUND")
    dark:SetPoint("CENTER")
    dark:SetColorTexture(0, 0, 0, 1)
    local darkMask
    if hole.CreateMaskTexture and dark.AddMaskTexture then
        darkMask = hole:CreateMaskTexture()
        darkMask:SetAllPoints(dark)
        dark:AddMaskTexture(darkMask)
    end
    hole:Hide()
    ns.minimapEmpty = hole
    -- The client rings the quest, bonus-objective and dig-site areas at a
    -- round minimap's edge, where the area runs off the map: on the square
    -- map that ring sits inside the square, a hatched circle round the
    -- player. The areas themselves still show. (Clients without them: Era.)
    if mmCfg and mmCfg.square then
        for _, kind in ipairs({ "Quest", "Task", "Arch" }) do
            for _, what in ipairs({ "Scalar", "Alpha" }) do
                local set = Minimap["Set" .. kind .. "BlobRing" .. what]
                if set then set(Minimap, 0) end
            end
        end
    end

    -- The shape addons ask for (the minimap-shape convention LibDBIcon and
    -- HereBeDragons read): a pin past the map's edge floats to it, so on a
    -- square map they must know it is square. Unanswered they take it for
    -- round, and Questie's far pins stood in a ring inside the square
    -- (2026-11-13). A shape another addon has already claimed is left be.
    if not GetMinimapShape then
        function GetMinimapShape() return ns.minimapShape or "ROUND" end
    end

    -- Far pins (2026-11-21): HereBeDragons floats a pin its addon asked to
    -- float (Questie asks for all of them) to the map's edge however far away
    -- it is, and a zone's worth of quests stood round the square. A pin more
    -- than FAR times the map's reach from the player is not floated: the
    -- library hides it, as it hides any pin past the edge; back in reach, it
    -- floats again. Only a flag this turned off is ever turned back on.
    local FAR = 1.5
    -- the map's reach, in yards, where the client cannot say it
    -- (HereBeDragons' table: the map's width at each zoom)
    local ZOOMS = {
        indoor = { [0] = 300, 240, 180, 120, 80, 50 },
        outdoor = { [0] = 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 6, 200, 133 + 1 / 3 },
    }
    local function Reach()
        if C_Minimap and C_Minimap.GetViewRadius then return C_Minimap.GetViewRadius() end
        local zoom = Minimap:GetZoom()
        local outdoor = tonumber(GetCVar and GetCVar("minimapZoom")) == zoom
        local width = ZOOMS[outdoor and "outdoor" or "indoor"][zoom]
        return width and width / 2
    end
    local grounded = setmetatable({}, { __mode = "k" })    -- a pin's data whose float this turned off
    local function FarPins()
        local lib = LibStub and LibStub("HereBeDragons-Pins-2.0", true)
        local hbd = LibStub and LibStub("HereBeDragons-2.0", true)
        if not (lib and lib.minimapPins and hbd and hbd.GetPlayerWorldPosition and hbd.GetWorldDistance) then
            return
        end
        local reach = Reach()
        if not reach or reach <= 0 then return end
        local x, y, instance = hbd:GetPlayerWorldPosition()
        local changed = false
        for _, data in pairs(lib.minimapPins) do
            if type(data) == "table" and (data.floatOnEdge or grounded[data]) then
                local far = false
                if x and y and data.x and data.y and instance == data.instanceID then
                    local d = hbd:GetWorldDistance(instance, x, y, data.x, data.y)
                    far = d ~= nil and d > FAR * reach
                end
                if far and data.floatOnEdge then
                    grounded[data], data.floatOnEdge, changed = true, false, true
                elseif not far and grounded[data] then
                    grounded[data], data.floatOnEdge, changed = nil, true, true
                end
            end
        end
        -- drawn again at once: standing still, the library would wait for a move
        if changed and lib.SetMinimapObject then lib:SetMinimapObject(lib.Minimap) end
    end
    ns.MinimapFarPins = FarPins             -- the harness's
    local farWatch, farWait = CreateFrame("Frame"), 0
    farWatch:SetScript("OnUpdate", function(_, elapsed)
        farWait = farWait - elapsed
        if farWait > 0 then return end
        farWait = 0.25
        FarPins()
    end)

    local area                              -- the area's name over the hovered map, below

    -- The map at its place, w x h shown, centred on (to, rel, x, y); or,
    -- while it is lent, the empty place there and the map in the well,
    -- square and as big as the well, on the well's strata and above it.
    local function Place(to, rel, x, y, w, h)
        Minimap:ClearAllPoints()
        if not lent then
            hole:Hide()
            clip:SetParent(console)
            clip:SetFrameStrata(console:GetFrameStrata())
            clip:SetFrameLevel(math.max(0, ns.levels.bars - 1))
            Minimap:SetFrameStrata(console:GetFrameStrata())
            Minimap:SetFrameLevel(ns.levels.bars)
            Minimap:SetPoint("CENTER", to, rel, x, y)
            Fit(w, h)
            return
        end
        local side, mask = Shape(w, h)
        hole:ClearAllPoints()
        hole:SetPoint("CENTER", to, rel, x, y)
        hole:SetSize(w, h)
        dark:SetSize(side, side)
        if darkMask then darkMask:SetTexture(mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
        hole:Show()
        clip:SetParent(lent)
        clip:SetFrameStrata(lent:GetFrameStrata())
        clip:SetFrameLevel(lent:GetFrameLevel() + 1)
        Minimap:SetFrameStrata(lent:GetFrameStrata())
        Minimap:SetFrameLevel(lent:GetFrameLevel() + 2)
        Minimap:SetPoint("CENTER", lent, "CENTER")
        if lentAs and lentAs.cover then
            -- (2026-12-01) the route's frame, close in: all of it, a square
            -- as wide as its longer side, clipped to it
            Fit(lent:GetWidth(), lent:GetHeight(), true, true)
        else
            local s = math.min(lent:GetWidth(), lent:GetHeight())
            Fit(s, s, true)
        end
        if area then area:Hide() end
    end
    -- the profiles whose map stays in the ring; the moving one's is below
    local function Locate()
        Place(console, "TOP", 0, -(top + bottom) / 2, size, mmCfg and mmCfg.square and (bottom - top) or size)
    end
    Locate()
    if mmCfg and mmCfg.relocate then
        -- The corner's frame (mockup A, 2026-11-24): a plate round the map, a
        -- header bar flush on its top with the area's name, a footer under
        -- it (where you stand, the time), one gold hairline round all three
        -- and a black line outside it. Under the pointer, or while dragged,
        -- the hairline and the name brighten and the grip's dots show.
        -- The bezel is the map's square (the mover's frame); the header and
        -- the footer hang off it.
        local bezel = CreateFrame("Frame", "MedalUIMinimapBezel", console)
        bezel:SetFrameLevel(ns.levels.art)
        bezel:Hide()
        ns.minimapBezel = bezel
        -- in the corner they are not the console's body, and keep their own
        -- alpha while it fades (console/fade.lua)
        if bezel.SetIgnoreParentAlpha then bezel:SetIgnoreParentAlpha(true) end
        local function Fill(parent, layer, c, sub)
            local t = parent:CreateTexture(nil, layer, nil, sub)
            t:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
            return t
        end
        -- four lines round frame f, d outside its edge
        local function Ring(f, layer, c, d)
            local t = {}
            for i = 1, 4 do t[i] = Fill(f, layer, c) end
            t[1]:SetPoint("TOPLEFT", -d, d); t[1]:SetPoint("TOPRIGHT", d, d); t[1]:SetHeight(1)
            t[2]:SetPoint("BOTTOMLEFT", -d, -d); t[2]:SetPoint("BOTTOMRIGHT", d, -d); t[2]:SetHeight(1)
            t[3]:SetPoint("TOPLEFT", -d, d); t[3]:SetPoint("BOTTOMLEFT", -d, -d); t[3]:SetWidth(1)
            t[4]:SetPoint("TOPRIGHT", d, d); t[4]:SetPoint("BOTTOMRIGHT", d, -d); t[4]:SetWidth(1)
            return t
        end
        -- nothing is drawn on the bezel itself: it sits over the map, and a
        -- fill there would hide it (the plate is the header's and footer's)

        -- The grip: the header bar. A drag moves the corner, as its mover
        -- does (Console > Minimap: In the corner); nothing in it is
        -- protected, so in combat too. With Movers only on mouseover it is
        -- clear until the pointer is over the minimap or it.
        local grip = CreateFrame("Button", nil, bezel)
        grip:SetFrameLevel(bezel:GetFrameLevel() + 2)
        grip:SetPoint("BOTTOMLEFT", bezel, "TOPLEFT")
        grip:SetPoint("BOTTOMRIGHT", bezel, "TOPRIGHT")
        grip:SetHeight(HEAD_H)
        grip.bg = Fill(grip, "BACKGROUND", PLATE)
        grip.bg:SetAllPoints()
        grip.rule = Fill(grip, "BORDER", RULE)
        grip.rule:SetPoint("BOTTOMLEFT")
        grip.rule:SetPoint("BOTTOMRIGHT")
        grip.rule:SetHeight(1)
        grip.label = ns.Text(grip, 12)
        grip.label:SetPoint("CENTER", 0, 0)
        grip.label:SetWordWrap(false)
        -- the grip's six dots, at the bar's left: only while lit
        grip.dots = CreateFrame("Frame", nil, grip)
        grip.dots:SetSize(6, 10)
        grip.dots:SetPoint("LEFT", 8, 0)
        for i = 0, 5 do
            local d = Fill(grip.dots, "ARTWORK", GOLD_B)
            d:SetSize(2, 2)
            d:SetPoint("TOPLEFT", (i % 2) * 4, -math.floor(i / 2) * 4)
        end
        grip.dots:Hide()

        -- the footer: where you stand on the zone's map (none in an
        -- instance) at its left, the time (as the game menu's clock has it)
        -- at its right
        local foot = CreateFrame("Frame", nil, bezel)
        foot:SetFrameLevel(bezel:GetFrameLevel() + 2)
        foot:SetPoint("TOPLEFT", bezel, "BOTTOMLEFT")
        foot:SetPoint("TOPRIGHT", bezel, "BOTTOMRIGHT")
        foot:SetHeight(FOOT_H)
        foot.bg = Fill(foot, "BACKGROUND", PLATE)
        foot.bg:SetAllPoints()
        foot.rule = Fill(foot, "BORDER", RULE)
        foot.rule:SetPoint("TOPLEFT")
        foot.rule:SetPoint("TOPRIGHT")
        foot.rule:SetHeight(1)
        foot.at = ns.Text(foot, 10)
        foot.at:SetPoint("LEFT", 7, 0)
        foot.at:SetTextColor(unpack(DIM))
        foot.time = ns.Text(foot, 10)
        foot.time:SetPoint("RIGHT", -7, 0)
        foot.time:SetTextColor(unpack(DIM))
        ns.minimapFoot = foot

        -- the hairline round header, map and footer, and the black outside it
        local edge = CreateFrame("Frame", nil, bezel)
        edge:SetFrameLevel(bezel:GetFrameLevel() + 3)
        edge:SetPoint("TOPLEFT", grip, "TOPLEFT")
        edge:SetPoint("BOTTOMRIGHT", foot, "BOTTOMRIGHT")
        edge.gold = Ring(edge, "BORDER", GOLD_D, 1)
        edge.black = Ring(edge, "BACKGROUND", { 0, 0, 0 }, 2)
        bezel.edge = edge

        local drag = ns.ConsoleDragger("minimap")
        grip:SetScript("OnMouseDown", function(_, button) if button == "LeftButton" then drag.Start() end end)
        grip:SetScript("OnUpdate", drag.Update)
        grip:SetScript("OnMouseUp", function(_, button) if button == "LeftButton" then drag.Stop() end end)
        grip:SetScript("OnEnter", function(self)
            ns.Tip(self, "ANCHOR_TOP", { title = self.label:GetText(), color = ns.colors.white,
                { "hint", Tr["Drag to move."] } })
        end)
        grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
        ns.minimapGrip = grip
        local function Hovered()
            return drag.from ~= nil or bezel:IsMouseOver() or grip:IsMouseOver() or foot:IsMouseOver()
        end
        ns.WatchMover({ hover = "minimapMoverHover", tabs = { grip }, Hovered = Hovered })

        -- lit (under the pointer, or dragged) or not
        local lit
        local function Light(on)
            if on == lit then return end
            lit = on
            local line, rule, bg = on and GOLD_B or GOLD_D, on and RULE_LIT or RULE, on and PLATE_LIT or PLATE
            for _, t in ipairs(edge.gold) do t:SetColorTexture(line[1], line[2], line[3], 1) end
            grip.rule:SetColorTexture(rule[1], rule[2], rule[3], 1)
            foot.rule:SetColorTexture(rule[1], rule[2], rule[3], 1)
            grip.bg:SetColorTexture(bg[1], bg[2], bg[3], 1)
            local c = on and GOLD_L or ns.colors.text
            grip.label:SetTextColor(c[1], c[2], c[3])
            grip.dots:SetShown(on)
        end
        Light(false)
        local function Stand()
            local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
            local x, y
            if pos then x, y = pos:GetXY() end
            foot.at:SetText(x and y and (x > 0 or y > 0) and string.format("%.1f, %.1f", x * 100, y * 100) or "")
            local stamp = ns.gameMenu and ns.gameMenu.Stamp
            foot.time:SetText(stamp and stamp() or (date and date("%H:%M")) or "")
        end
        ns.MinimapFootUpdate = Stand        -- the harness's
        local lightWait, standWait = 0, 0
        bezel:SetScript("OnUpdate", function(_, elapsed)
            lightWait, standWait = lightWait - elapsed, standWait - elapsed
            if lightWait <= 0 then
                lightWait = 0.1
                Light(Hovered() and true or false)
            end
            if standWait <= 0 then
                standWait = 0.5
                Stand()
            end
        end)
        bezel:SetScript("OnShow", function() lightWait, standWait = 0, 0 end)
        ns.MinimapLight = function() Light(Hovered() and true or false) end    -- the harness's

        -- the area's name, no wider than the bar leaves between the dots
        local function Name()
            grip.label:SetText(GetMinimapZoneText())
            grip.label:SetWidth(0)
            local most = bezel:GetWidth() - 2 * 22
            if grip.label:GetStringWidth() > most then grip.label:SetWidth(most) end
        end
        for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
            ns.On(e, Name)
        end

        -- The screen's edges hold the whole frame: the map's square, the
        -- header over it, the footer under it and the lines round them. The
        -- place (minimapX, minimapY: the TOPRIGHT's offset from the corner's
        -- own) is kept to what leaves all of it on the screen; the dragger
        -- asks too (movers.lua), so a drag past an edge stops at it.
        function ns.ClampMinimap(x, y)
            local k = tonumber(ns.db.consoleScale) or 1
            if k <= 0 then k = 1 end
            local side = mmCfg.topRightSize * (tonumber(ns.db.minimapScale) or 1)
            -- the screen in the bezel's units (its scale is the console's / k)
            local per = UIParent:GetEffectiveScale() / (console:GetEffectiveScale() / k)
            local sw, sh = (UIParent:GetWidth() or 0) * per, (UIParent:GetHeight() or 0) * per
            -- a screen not measured (yet) holds nothing back
            if not (sw > 0 and sh > 0) then return x, y end
            local inset, line = mmCfg.topRightInset, 2
            local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end
            -- right edge: -inset + x <= -line; left: sw - inset + x - size >= line
            x = Clamp(x, side + line + inset - sw, inset - line)
            -- top: -inset + y + HEAD_H + line <= 0; bottom: the footer's foot on it
            y = Clamp(y, side + FOOT_H + line + inset - sh, inset - HEAD_H - line)
            return x, y
        end

        -- The corner, at the player's size and place (Console > Minimap, or
        -- its Edit Mode mover): in design units, whatever the console's own
        -- scale, as the corner strips are. The minimap is the console's child,
        -- so its size in the corner undoes the console's scale.
        local function Corner()
            local k = tonumber(ns.db.consoleScale) or 1
            if k <= 0 then k = 1 end
            local s = tonumber(ns.db.minimapScale) or 1
            bezel:SetScale(1 / k)
            bezel:SetSize(mmCfg.topRightSize * s, mmCfg.topRightSize * s)
            bezel:ClearAllPoints()
            local x, y = ns.ClampMinimap(tonumber(ns.db.minimapX) or 0, tonumber(ns.db.minimapY) or 0)
            bezel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -mmCfg.topRightInset + x, -mmCfg.topRightInset + y)
            return mmCfg.topRightSize * s / k        -- the map fills the plate's square
        end

        local function UpdateLocation()
            local _, rx, rTop, rBottom = unpack(ns.windows.ring)
            local w = 2 * rx + 2 * ns.layout.minimapBleed
            local h = rBottom - rTop
            local corner = ns.MinimapInCorner()
            local inner = Corner()
            if Minimap.SetIgnoreParentAlpha then Minimap:SetIgnoreParentAlpha(corner and not lent) end
            if hole.SetIgnoreParentAlpha then hole:SetIgnoreParentAlpha(corner) end
            if corner then
                Place(bezel, "CENTER", 0, 0, inner, inner)
                -- the corner is the map's alone: while the side panel has
                -- it, the corner goes too (its grip with it), nothing left
                -- empty there
                if lent then hole:Hide() end
                bezel:SetShown(not lent)
                Name()
                if area then area:Hide() end
            else
                Place(console, "TOP", 0, -(rTop + rBottom) / 2, w, h)
                bezel:Hide()
            end
            -- In the corner, tooltips stand outside the frame (header to
            -- footer), on the side towards the screen's middle: the map's
            -- (its pins, the buttons on it, the game's blips) and the header's.
            -- In the bay the console's place rules them, as before.
            local win = ns.window
            if win and win.Mark then
                if corner and not lent then
                    win.Mark(Minimap, 1, bezel.edge)
                    win.Mark(bezel, 1, bezel.edge)
                else
                    win.Unmark(Minimap)
                    win.Unmark(bezel)
                end
            end
            if ns.UpdateConsoleArt then ns.UpdateConsoleArt() end
            if ns.UpdateBar7Visibility then ns.UpdateBar7Visibility(corner) end
        end
        ns.UpdateMinimapLocation = UpdateLocation
        ns.PlaceMinimap = UpdateLocation
        Locate = UpdateLocation
        for _, key in ipairs({ "minimapScale", "minimapX", "minimapY", "consoleScale" }) do
            ns.OnSetting(key, UpdateLocation)
        end
        ns.On("PLAYER_ENTERING_WORLD", UpdateLocation)
        UpdateLocation()
    end

    Minimap:EnableMouseWheel(true)
    Minimap:SetScript("OnMouseWheel", function(self, delta)
        -- lent to the route, close in: its wheel (it steps the zoom itself)
        if lent and lentAs and lentAs.wheel then return lentAs.wheel(delta) end
        local zoom = self:GetZoom() + (delta > 0 and 1 or -1)
        self:SetZoom(math.max(0, math.min(self:GetZoomLevels() - 1, zoom)))
    end)

    -- The area, at the top's middle of the shown map while the pointer is
    -- over it, fading out once it has shown for as long as Console > Minimap
    -- says (or never): the zone text the cluster had, gone with it below.
    -- Not in the corner, whose grip wears the name.
    -- The minimap's child, so it keeps the map's alpha in the corner, but
    -- placed on the clip, whose top is the one shown. A pin is a frame of
    -- its own and takes the pointer from the map, so it hides when the
    -- pointer leaves the shown shape, not the map.
    area = CreateFrame("Frame", "MedalUIMinimapArea", Minimap)
    area:SetFrameLevel(ns.levels.text)
    area:SetPoint("TOP", clip, "TOP", 0, -AREA_INSET)
    area:Hide()
    local well = area:CreateTexture(nil, "BACKGROUND")
    well:SetAllPoints()
    well:SetColorTexture(AREA_BROWN[1], AREA_BROWN[2], AREA_BROWN[3], AREA_ALPHA)
    -- the trim in four lines: under a well that is not opaque, one gold
    -- square would show through
    for _, side in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
        local line = area:CreateTexture(nil, "BORDER")
        line:SetPoint(side[1])
        line:SetPoint(side[2])
        if side[3] == 1 then line:SetWidth(1) else line:SetHeight(1) end
        line:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], AREA_ALPHA)
    end
    local label = ns.Text(area, AREA_SIZE)
    label:SetPoint("LEFT", AREA_PAD, 0)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    local function ShowArea()
        label:SetText(GetMinimapZoneText())
        -- no wider than the shown map; a longer name ends in an ellipsis
        local most = clip:GetWidth() - 2 * (AREA_INSET + AREA_PAD)
        label:SetWidth(math.min(label:GetStringWidth() + 1, most))
        area:SetSize(label:GetWidth() + 2 * AREA_PAD, label:GetStringHeight() + 2 * AREA_PAD)
    end
    -- One visit shows it once. A pin takes the pointer and gives it back,
    -- and the map's OnEnter comes again, which must not start it over: so
    -- it stays shown, at no alpha once its time is up, until the pointer
    -- leaves the shown shape, and fades in and out on the way. Back on the
    -- map while it fades out is a new visit. Its time counts while the
    -- pointer is on the shape, from naught each time it is off it, so it
    -- is naught again whenever it has hidden.
    local shownFor = 0
    Minimap:HookScript("OnEnter", function()
        if area:IsShown() or lent or ns.MinimapInCorner() then return end
        ShowArea()
        area:SetAlpha(0)
        area:Show()
    end)
    area:SetScript("OnUpdate", function(self, elapsed)
        local hold = tonumber(ns.db.minimapAreaTime) or 0
        local over = clip:IsMouseOver()
        shownFor = over and shownFor + elapsed or 0
        local a = self:GetAlpha()
        if over and (hold <= 0 or shownFor < hold) then
            a = math.min(1, a + elapsed / AREA_FADE_IN)
        else
            a = math.max(0, a - elapsed / AREA_FADE_OUT)
        end
        self:SetAlpha(a)
        if a == 0 and not over then self:Hide() end
    end)
    for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
        ns.On(e, ShowArea)
    end

    -- The round border, zoom buttons, zone text and the rest of the cluster
    -- belong to the default frame. Mail and tracking are children of the
    -- minimap itself and come along until they get their corner pips.
    for _, name in ipairs({ "MinimapBorder", "MinimapBorderTop", "MinimapZoomIn", "MinimapZoomOut",
        "MinimapZoneTextButton", "MiniMapWorldMapButton", "MinimapToggleButton",
        "MinimapNorthTag", "MinimapCompassTexture", "GameTimeFrame", "TimeManagerClockButton",
        -- Forever and retail hang their ring art (and the landing-page
        -- button) on the minimap itself, and the zoom buttons by key
        "MinimapBackdrop", "ZoomIn", "ZoomOut", "ZoomHitArea" }) do
        local f = _G[name]
        if type(f) ~= "table" then f = rawget(Minimap, name) end
        if type(f) == "table" then
            if f.UnregisterAllEvents then f:UnregisterAllEvents() end
            f:SetParent(ns.hidden)
        end
    end
    ns.Kill(MinimapCluster)

    -- The side panel's Zone tab takes the map into its well (a frame), and
    -- gives it back (nil). The well clips the pins, as the clip here does.
    -- (2026-12-01, the user's) the side panel faded away (Auto hide): the
    -- map lent to it hidden outright, its blips with it (they draw at whole
    -- alpha whatever the map's); shown again as it comes back, or as the
    -- Zone tab gives it back
    -- (2026-12-01, the user's) lent away (opts.away: the Zone tab's route
    -- up, the map's home the corner): kept, hidden, so the corner shows
    -- nothing while the Zone tab is open
    local veiled, hidByVeil = false, false
    local function Veiled()
        local hide = lent ~= nil and (veiled or (lentAs and lentAs.away) or false)
        if hide and Minimap:IsShown() then
            Minimap:Hide()
            hidByVeil = true
        elseif not hide and hidByVeil then
            hidByVeil = false
            Minimap:Show()
        end
    end
    function ns.VeilMinimap(on)
        veiled = on and true or false
        Veiled()
    end
    -- opts (the route's, close in): cover, the map over all the frame;
    -- wheel, its wheel's; and its zoom its own while lent, as it was after
    local heldZoom
    function ns.LendMinimap(to, opts)
        if not to then opts = nil end
        if to == lent and (opts and opts.cover or false) == (lentAs and lentAs.cover or false)
            and (opts and opts.away or false) == (lentAs and lentAs.away or false) then return end
        if heldZoom and not (opts and opts.cover) then
            Minimap:SetZoom(heldZoom)
            heldZoom = nil
        elseif opts and opts.cover and not heldZoom then
            heldZoom = Minimap:GetZoom()
        end
        lent, lentAs = to, opts
        Locate()
        Veiled()
        ns.RouteMinimapArrow()
    end
    -- (2026-12-06, the user's: "The arrow should be removed with route
    -- markers enabled") the minimap's own arrow to the waypoint, at the
    -- edge of its view, cleared while it is lent under the route's map
    -- (cover) and the route's marks are drawn, whose line already leads
    -- there; the game's arrow back otherwise. Its texture setters are the
    -- minimap's own, undocumented: asked for by name, and through pcall.
    local GUIDE = "Interface\\Minimap\\ROTATING-MINIMAPGUIDEARROW"
    local BLANK = ns.media .. "blank"                    -- media/blank.tga: clear
    local marks, cleared = false, false
    function ns.RouteMinimapArrow(on)
        if on ~= nil then marks = on and true or false end
        local clear = marks and lent ~= nil and lentAs ~= nil and lentAs.cover == true
        if clear == cleared then return end
        cleared = clear
        for _, set in ipairs({ "SetStaticPOIArrowTexture", "SetPOIArrowTexture" }) do
            local fn = Minimap[set]
            if type(fn) == "function" then
                if clear then
                    pcall(fn, Minimap, BLANK)
                else
                    pcall(fn, Minimap, GUIDE)
                end
            end
        end
    end
    function ns.RouteMinimapArrowCleared() return cleared end
    -- (2026-12-01) the well it is lent to resized (the side panel's height
    -- dragged): fitted to it again
    function ns.RefitMinimap()
        if lent then Locate() end
    end
end)
