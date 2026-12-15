-- tools/harness/minimap.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local BlobRing, events, ns = H.BlobRing, H.events, H.ns
function MinimapPass()
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local bezel = _G.MedalUIMinimapBezel
    -- (an option on no page now, Area name's: set as the page would)
    local function set(k, v)
        local c = page.settings[k]
        if c then c:Set(v) else ns.SetOption(k, v) end
    end
    -- the frame the map sits in, the shape shown, clipping what is on it
    local function clip()
        local c = _G.MedalUIMinimapClip
        if not c then return "clip=none" end
        local p = c.points.CENTER
        return string.format("clip=%.0fx%.0f clips=%s parent=%s on=%s", c.w, c.h, tostring(c.clipsChildren),
            tostring(Minimap.parent == c), tostring(p and p[1] == Minimap))
    end
    -- (2026-11-21) a pin floated to the edge from more than 1.5 times the
    -- map's reach is grounded (the library hides it), and floats again in reach
    ;(function()
        local made = {}
        local function pin(name, x, y, float, instance)
            local icon = new("Frame", Minimap, name)
            hbdPins.minimapPins[icon] = { x = x, y = y, instanceID = instance or 0, floatOnEdge = float }
            made[name] = hbdPins.minimapPins[icon]
        end
        -- outdoors at zoom 0 the map reaches 233 yards: far is past 350
        local cvar, zoom = GetCVar, Minimap.GetZoom
        GetCVar = function(k) if k == "minimapZoom" then return "0" end end
        pin("PinNear", 300, 0, true)
        pin("PinFar", 400, 0, true)
        pin("PinFarStill", 0, -400, false)
        pin("PinElsewhere", 400, 0, true, 1)
        local function pins(tag)
            local out = {}
            for _, n in ipairs({ "PinNear", "PinFar", "PinFarStill", "PinElsewhere" }) do
                table.insert(out, n .. "=" .. tostring(made[n].floatOnEdge))
            end
            print("minimap far pins " .. tag, table.concat(out, " "), "redraws=" .. hbdPins.redraws)
        end
        ns.MinimapFarPins()
        pins("at the start")
        ns.MinimapFarPins()
        pins("again, nothing new")
        hbdCore.x = 200
        ns.MinimapFarPins()
        pins("walked 200 east")
        hbdCore.x = 0
        ns.MinimapFarPins()
        pins("back")
        -- indoors, zoom 0: 150 yards
        GetCVar = function(k) if k == "minimapZoom" then return "3" end end
        ns.MinimapFarPins()
        pins("indoors")
        -- where the client says how far the map reaches
        local had = C_Minimap
        C_Minimap = { GetViewRadius = function() return 300 end }
        ns.MinimapFarPins()
        pins("the client's 300")
        C_Minimap, GetCVar, Minimap.GetZoom = had, cvar, zoom
        for icon in pairs(hbdPins.minimapPins) do
            if made[icon:GetName() or ""] then hbdPins.minimapPins[icon] = nil end
        end
    end)()
    -- the square map drops the round map's edge rings; the round one keeps them
    print("minimap blob rings", ns.layout.minimap and ns.layout.minimap.square and "square" or "round", BlobRing())
    local function greyed()
        -- (2026-12-01, the user's) Shared > Minimap, its corner's alone
        ns.OpenOptions("shared/minimap")
        local out = {}
        for _, key in ipairs({ "minimapScale", "minimapMoverHover" }) do
            local c = ns.optionControls[key]
            -- a slider is greyed through its - and + buttons, a choice through its box
            local hit = c.box or c.less or c.button or c
            table.insert(out, key .. "=" .. (hit:IsEnabled() and "on" or "grey"))
        end
        ns.CloseOptions()
        return table.concat(out, " ")
    end
    -- the area at the shown map's top left: shown with the pointer on the
    -- map, kept over a pin, renamed by a zone event, gone off the shape
    local function area()
        local a, c = _G.MedalUIMinimapArea, _G.MedalUIMinimapClip
        local text, well, trim = a.all_[#a.all_], 0, 0
        for _, t in ipairs(a.all_) do
            if t.layer == "BACKGROUND" then well = t.color end
            if t.layer == "BORDER" then trim = trim + 1 end
        end
        local top = Minimap.level
        for _, f in ipairs({ Minimap:GetChildren() }) do
            if f ~= a then top = math.max(top, f.level) end
        end
        local function show(tag)
            local at, p = next(a.points)
            print("minimap area " .. tag, "shown=" .. tostring(a.shown), "alpha=" .. tostring(a.alpha),
                "text=" .. tostring(text.text),
                string.format("size=%.0fx%.0f at=%s%+.0f,%+.0f of clip=%s text=%.0f/%.0f wide", a.w, a.h, at, p[3], p[4],
                    tostring(p[1] == c), text.w, c.w), "above the pins=" .. tostring(top < a.level))
        end
        show("at rest")
        mouseOver = c
        Minimap.scripts.OnEnter(Minimap)
        print("minimap area look", string.format("well=%.3f,%.3f,%.3f,%.2f trim=%d size=%s", well[1], well[2], well[3],
            well[4], trim, tostring(select(2, text:GetFont()))))
        show("hovered")
        -- it comes over half a second
        a.scripts.OnUpdate(a, 0.25)
        show("0.25s")
        a.scripts.OnUpdate(a, 0.35)
        show("0.6s")
        -- a pin takes the pointer and gives it back: the same visit
        Minimap.scripts.OnEnter(Minimap)
        show("back from a pin")
        subzone = "The Sanctuary of Shadows and the Very Long Name of a Den"
        fire("ZONE_CHANGED")
        show("zone changed")
        -- its time (3s by default), then a second's fade, then nothing
        -- until the pointer leaves, whatever pins it crosses
        a.scripts.OnUpdate(a, 2.3)
        show("2.9s")
        a.scripts.OnUpdate(a, 0.6)
        show("3.5s")
        a.scripts.OnUpdate(a, 0.6)
        show("4.1s")
        Minimap.scripts.OnEnter(Minimap)
        a.scripts.OnUpdate(a, 0.1)
        show("4.2s, back from a pin")
        mouseOver = false
        a.scripts.OnUpdate(a, 0.1)
        show("left")
        -- a new visit; left halfway, it goes over a second
        mouseOver = c
        Minimap.scripts.OnEnter(Minimap)
        a.scripts.OnUpdate(a, 0.5)
        show("entered again, 0.5s")
        mouseOver = false
        a.scripts.OnUpdate(a, 0.5)
        show("left, 0.5s")
        -- back while it goes: a new visit, coming again
        mouseOver = c
        a.scripts.OnUpdate(a, 0.1)
        show("back while it goes")
        set("minimapAreaTime", 0)
        a.scripts.OnUpdate(a, 100)
        show("Always, 100s")
        set("minimapAreaTime", 3)
        mouseOver = false
        a.scripts.OnUpdate(a, 1)
        show("left, 1s")
        subzone = "Illidari Training Grounds"
    end
    area()
    if not bezel then
        -- the Medallion: nothing moves, the page says so, the key says so
        print("minimap medallion", "moves=" .. tostring(ns.MinimapMoves()), "corner=" .. tostring(ns.MinimapInCorner()),
            "page " .. greyed())
        print("minimap shape medallion", string.format("map=%.0fx%.0f mask=%s hit insets=%s", Minimap.w, Minimap.h,
            tostring(Minimap.mask):match("[^\\]+$"), table.concat(Minimap.hitInsets or {}, ",")), clip())
    else
        -- how many grid buttons take the pointer, and whether any was set
        -- during the lockdown (blocked on a protected button)
        local function gridMouse()
            local n, locked = 0, false
            for _, b in ipairs(ns.bar7Buttons) do
                if b:IsMouseEnabled() then n = n + 1 end
                locked = locked or b.mouseInCombat == true
            end
            return n .. "/" .. #ns.bar7Buttons .. (locked and " SET IN LOCKDOWN" or "")
        end
        local function where(tag)
            print("minimap " .. tag, "corner=" .. tostring(Minimap.points.CENTER[1] == bezel),
                "bezel=" .. tostring(bezel.shown), "grid=" .. tostring(ns.bar7Frame.alpha),
                "art=" .. tostring(ns.consoleTex.texture):match("[^\\]+$"), "grid mouse=" .. gridMouse())
        end
        -- (2026-12-01, the user's) in the corner, the bay the grid's,
        -- whatever happens: no target, a target, combat
        inCombat, hasTarget = false, false
        fire("PLAYER_REGEN_ENABLED")
        fire("PLAYER_TARGET_CHANGED")
        where("explore")
        local function shape(tag)
            local i = Minimap.hitInsets or {}
            local _, _, _, x, y = Minimap:GetPoint()
            print("minimap shape " .. tag, string.format("map=%.0fx%.0f mask=%s hit insets=%s,%s,%s,%s at=%.0f,%.0f",
                Minimap.w, Minimap.h, tostring(Minimap.mask):match("[^\\]+$"), tostring(i[1]), tostring(i[2]),
                tostring(i[3]), tostring(i[4]), x, y), clip())
        end
        shape("in the corner")
        hasTarget = true
        fire("PLAYER_TARGET_CHANGED")
        where("target")
        inCombat = true
        fire("PLAYER_REGEN_DISABLED")
        where("combat and target")
        inCombat, hasTarget = false, false
        fire("PLAYER_REGEN_ENABLED")
        fire("PLAYER_TARGET_CHANGED")
        where("after")
        print("minimap page", greyed())

        -- size and place, in the corner; the console's scale leaves them be

        local function corner(tag)
            local _, _, rp, x, y = bezel:GetPoint()
            print("minimap corner " .. tag, string.format("%s %d,%d size=%d onScreen=%.3f map=%.1f mapOnScreen=%.1f",
                rp, x, y, bezel.w, bezel:GetEffectiveScale(), Minimap.w, Minimap.w * Minimap:GetEffectiveScale()))
        end
        corner("drawn")
        set("minimapScale", 1.5)
        set("minimapX", -100)
        set("minimapY", -50)
        corner("size 150%, 100 left, 50 down")
        set("consoleScale", 1.2)
        corner("console at 120%")
        set("consoleScale", 1)
        local reset = MedalUIMoverPopup
        EventRegistry:TriggerEvent("EditMode.Enter")
        print("minimap mover", "shown=" .. tostring(ns.consoleMovers.minimap and ns.consoleMovers.minimap.shown),
            "over the corner=" .. tostring(ns.consoleMovers.minimap and ns.consoleMovers.minimap.all == bezel))
        EventRegistry:TriggerEvent("EditMode.Exit")
        ns.ResetConsolePlace("minimap")
        corner("reset")

        -- the grip: the header bar flush on the corner's top edge, the area's
        -- name on it, no wider than the bar leaves; a drag moves the corner,
        -- as its mover does
        local grip = ns.minimapGrip
        local function gripLine(tag)
            local p, rel, rp, x, y = grip:GetPoint()
            print("minimap grip " .. tag, "visible=" .. tostring(grip:IsVisible()), "alpha=" .. tostring(grip.alpha),
                "text=" .. tostring(grip.label.text), string.format("w=%.0f of %.0f label=%.0f",
                    grip:GetRight() - grip:GetLeft(), bezel.w, grip.label.w or 0), string.format("%s>%s of bezel=%s %+.0f,%+.0f", p, rp, tostring(rel == bezel),
                    x, y))
        end
        gripLine("in the corner")
        local wasZone = subzone
        subzone = "The Sanctuary of Shadows and the Very Long Name of a Den"
        fire("ZONE_CHANGED")
        gripLine("long name")
        subzone = "Dalaran"
        fire("ZONE_CHANGED_NEW_AREA")
        gripLine("short name")
        local us = UIParent:GetEffectiveScale() / ((ns.layout.designHeight or 1080) / UIParent:GetHeight())
        local cursorX, cursorY = 500, 500
        local realCursor = GetCursorPosition
        function GetCursorPosition() return cursorX, cursorY end
        grip.scripts.OnMouseDown(grip, "LeftButton")
        cursorX, cursorY = 500 + 2 * us, 500
        grip.scripts.OnUpdate(grip, 0.01)
        print("minimap grip nudged 2", "x=" .. tostring(ns.db.minimapX), "y=" .. tostring(ns.db.minimapY))
        cursorX, cursorY = 500 - 60 * us, 500 - 30 * us
        grip.scripts.OnUpdate(grip, 0.01)
        set("minimapMoverHover", true)
        mouseOver = false
        ns.UpdateGroupMovers()
        gripLine("dragging, on mouseover, pointer away")
        grip.scripts.OnMouseUp(grip, "LeftButton")
        GetCursorPosition = realCursor
        print("minimap grip dragged 60 left, 30 down", "x=" .. tostring(ns.db.minimapX),
            "y=" .. tostring(ns.db.minimapY))
        corner("grip dragged")
        -- the screen's edges hold the whole frame (header, map, footer, the
        -- lines round them): a drag past one stops at it, and so does a saved
        -- place past one; the gaps are each side's room, in the bezel's units
        local function edges(tag)
            local _, _, _, ox, oy = bezel:GetPoint()
            local per = UIParent:GetEffectiveScale() / bezel:GetEffectiveScale()
            local sw, sh = UIParent:GetWidth() * per, UIParent:GetHeight() * per
            local head, foot = grip:GetHeight(), ns.minimapFoot:GetHeight()
            print("minimap edges " .. tag, string.format("x=%s y=%s gaps right=%.0f top=%.0f left=%.0f bottom=%.0f",
                tostring(ns.db.minimapX), tostring(ns.db.minimapY), -ox - 2, -oy - head - 2,
                sw + ox - bezel.w - 2, sh + oy - bezel.h - foot - 2))
        end
        local function drag(dx, dy)
            local cx, cy = 500, 500
            local was = GetCursorPosition
            function GetCursorPosition() return cx, cy end
            grip.scripts.OnMouseDown(grip, "LeftButton")
            cx, cy = 500 + dx * us, 500 + dy * us
            grip.scripts.OnUpdate(grip, 0.01)
            grip.scripts.OnMouseUp(grip, "LeftButton")
            GetCursorPosition = was
        end
        drag(3000, 3000)
        edges("dragged past the top right")
        drag(-5000, -5000)
        edges("dragged past the bottom left")
        set("minimapScale", 1.5)
        edges("bigger, there")
        set("minimapX", 900)
        set("minimapY", -2000)
        edges("saved past the right and the bottom")
        set("minimapScale", 1)
        set("minimapX", -60)
        set("minimapY", -30)
        corner("put back")
        -- tooltips stand outside the frame, towards the screen's middle: the
        -- map's (the game's blips), a pin's on it, the header's
        local pin = CreateFrame("Button", nil, Minimap)
        local function tip(tag, owner)
            GameTooltip:ClearAllPoints()
            GameTooltip:SetOwner(owner, "ANCHOR_CURSOR")
            local p, rel, rp, x, y = GameTooltip:GetPoint()
            print("minimap tip " .. tag, string.format("%s>%s %s %+.0f,%+.0f", tostring(p),
                rel == bezel.edge and "frame" or rel == nil and "none" or "other", tostring(rp), x or 0, y or 0))
            GameTooltip:Hide()
        end
        tip("map", Minimap)
        tip("pin", pin)
        tip("header", grip)
        set("minimapX", -5000)
        tip("map, the corner at the left", Minimap)
        set("minimapX", -60)
        -- lent to the side panel's well, the corner's rule is off: the
        -- well's place rules its tooltips
        local well = CreateFrame("Frame", nil, UIParent)
        well:SetSize(200, 200)
        ns.LendMinimap(well)
        tip("map, lent to the side panel", Minimap)
        ns.LendMinimap(nil)
        tip("map, given back", Minimap)
        ns.UpdateGroupMovers()
        gripLine("on mouseover, pointer away")
        mouseOver = bezel                   -- the map, in the corner's square
        ns.UpdateGroupMovers()
        gripLine("on mouseover, pointer on the map")
        mouseOver = grip
        ns.UpdateGroupMovers()
        gripLine("on mouseover, pointer on it")
        -- the frame round it: lit under the pointer (the hairline, the name,
        -- the bar; the grip's dots), at rest away from it; the footer says
        -- where you stand and the time
        local function plate(tag)
            ns.MinimapLight()
            local e = bezel.edge
            local function c(t)
                local v = t.textColor or t.color or {}
                return string.format("%.2f,%.2f,%.2f", v[1] or -1, v[2] or -1, v[3] or -1)
            end
            local foot = ns.minimapFoot
            print("minimap plate " .. tag, "edge=" .. c(e.gold[1]) .. " all=" .. tostring(c(e.gold[1]) == c(e.gold[4])),
                "black=" .. c(e.black[1]), "label=" .. c(grip.label), "bar=" .. c(grip.bg), "dots=" .. tostring(grip.dots.shown),
                string.format("frame=%.0f..%.0f over the map %.0f..%.0f", e:GetBottom(), e:GetTop(), bezel:GetBottom(),
                    bezel:GetTop()), string.format("foot=%.0f", foot:GetTop() - foot:GetBottom()))
        end
        -- the map shows through: nothing drawn on the bezel, over its square
        local fills = 0
        for _, r in ipairs({ bezel:GetRegions() }) do if r.color or r.texture then fills = fills + 1 end end
        print("minimap plate over the map", "fills=" .. fills)
        plate("pointer on it")
        mouseOver = false
        plate("pointer away")
        ns.MinimapFootUpdate()
        print("minimap foot", "at=" .. tostring(ns.minimapFoot.at.text), "time=" .. tostring(ns.minimapFoot.time.text))
        -- standing on a map: where, to a tenth
        local realMap = C_Map
        C_Map = setmetatable({ GetBestMapForUnit = function() return 1 end,
            GetPlayerMapPosition = function() return { GetXY = function() return 0.4263, 0.6128 end } end },
            { __index = realMap })
        ns.MinimapFootUpdate()
        print("minimap foot on a map", "at=" .. tostring(ns.minimapFoot.at.text))
        C_Map = realMap
        -- the console's hover label is the bay's: not over the corner
        mouseOver = _G.MedalUIMinimapClip
        Minimap.scripts.OnEnter(Minimap)
        print("minimap grip, area in the corner", "shown=" .. tostring(_G.MedalUIMinimapArea.shown))
        mouseOver = false
        ns.UpdateGroupMovers()
        set("minimapMoverHover", false)
        ns.ResetConsolePlace("minimap")
        gripLine("mouseover off")
        subzone = wasZone

        -- (2026-12-01) the minimap key, gone: a key it held let go once per
        -- binding set, a key it never held left be
        ;(function()
            local db = MedalUICharDB   -- the harness's set is the character's
            local function bound(tag)
                print("minimap old key " .. tag, "binding=" .. tostring((GetBindingKey("MEDALUI_MINIMAP"))),
                    "ctrl-m=" .. tostring(GetBindingAction("CTRL-M")), "once=" .. tostring(db.keyDefaults
                    and db.keyDefaults["-MEDALUI_MINIMAP"]))
            end
            db.keyDefaults = nil
            SetBinding("CTRL-M", "MEDALUI_MINIMAP")
            ns.DefaultKeys()
            bound("held, then a login: let go")
            SetBinding("CTRL-M", "MEDALUI_MINIMAP")
            ns.DefaultKeys()
            bound("bound again later: left be")
            SetBinding("CTRL-M")
            print("minimap binding", "global=" .. tostring(_G.MedalUIToggleMinimap),
                "name=" .. tostring(_G.BINDING_NAME_MEDALUI_MINIMAP), "header=" .. tostring(_G.BINDING_HEADER_MEDALUI))
        end)()
    end
    print("minimap saved", "reticule=" .. tostring(MedalUIDB.profiles.reticule.minimapScale),
        "arena=" .. tostring(MedalUIDB.profiles.arena.minimapScale), "window stale=" .. optionsStale())
end
return true
