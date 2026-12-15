-- tools/harness/unbound_strips.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local ns = H.ns
function UnboundStrips(tag)
    local h = ns.unboundHolders.bar1
    local hr = resolve(h)
    local function rel(f)
        if not f then return "none" end
        local r = resolve(f)
        return string.format("%.1f,%.1f w=%.1f h=%.1f", r[1] - hr[1], hr[4] - r[4], r[3] - r[1], r[4] - r[2])
    end
    local g = ns.barGryphons or {}
    local function art(t)
        if not t then return "none" end
        local c = t.coords or {}
        return tostring(t.atlas or t.texture) .. "[" .. table.concat(c, ",") .. "] " .. rel(t)
            .. (t.shown == false and " hidden" or "")
    end
    print("unbound strips" .. (tag or ""), "holder w=" .. string.format("%.1f h=%.1f", hr[3] - hr[1], hr[4] - hr[2]),
        "cast=" .. rel(ns.barCast), "power=" .. rel(ns.barPower), "xp=" .. rel(ns.xpBar), "rep=" .. rel(ns.repBar),
        "b1=" .. rel(ActionButton1), "left=" .. art(g[1]), "right=" .. art(g[2]),
        "castParent=" .. tostring(ns.barCast.parent == h), "powerParent=" .. tostring(ns.barPower.parent == h))
    -- (2026-11-29) the plate: its pieces' rects and columns, the face's
    -- tiling; the grooves, sockets and seats; the gryphons' frame between
    -- the strips and the buttons
    local p = ns.freePlate
    if not p then print("unbound plate" .. (tag or ""), "none") return end
    local function piece(k, t)
        return k .. "=" .. (t.shown == false and "hidden" or (tostring(t.texture):match("[^\\]+$") or "?")
            .. "[" .. table.concat(t.coords or {}, ",") .. "] " .. rel(t) .. " " .. tostring(t.layer)
            .. "/" .. tostring(t.sub) .. (t.parent == h and "" or " over"))
    end
    local o = {}
    for _, k in ipairs({ "endL", "body", "endR", "face" }) do
        o[#o + 1] = piece(k, p[k])
    end
    -- the piers behind the gryphons: top, middle, foot, each side
    for i, t in ipairs(p.pier) do o[#o + 1] = piece("pier" .. i, t) end
    -- its art is gilt: a theme tints it (theme.lua)
    o[#o + 1] = "gilt=" .. tostring(ns.IsGilt(p.body.texture)) .. "," .. tostring(ns.IsGilt(p.face.texture))
        .. "," .. tostring(ns.IsGilt(p.sockets[1].texture)) .. " wrap=" .. tostring(p.face.wrapH) .. "," .. tostring(p.face.wrapV)
    print("unbound plate" .. (tag or ""), table.concat(o, " "))
    for _, k in ipairs({ "low", "beam" }) do
        local g = p[k]
        o = {}
        for i = 1, 6 do o[#o + 1] = piece(i, g[i]) end
        o[#o + 1] = piece("capL", g.capL)
        o[#o + 1] = piece("capR", g.capR)
        if g.glass then o[#o + 1] = piece("glass", g.glass) end
        print("unbound plate groove " .. k .. (tag or ""), table.concat(o, " "))
    end
    -- (2026-11-29) the XP bar's segments: each divider a hairline
    o = {}
    for i, t in ipairs(p.ticks) do
        o[#o + 1] = i .. "=" .. rel(t) .. " " .. table.concat(t.color or {}, ",")
            .. (t.parent == h and "" or " over") .. " " .. tostring(t.layer) .. "/" .. tostring(t.sub)
    end
    print("unbound plate segments" .. (tag or ""), #p.ticks, table.concat(o, " "))
    -- (2026-12-05, the user's pick C of /workspace/unbound-vial-sheet.png)
    -- the strips as vials: the empty glass under each, the fills on the
    -- liquid's texture in their colours, the cast's spark and the
    -- experience's end the meniscus
    do
        local function file(t) return tostring(t and t.texture):match("[^\\]+$") or "-" end
        local function bar(b)
            if not b then return "-" end
            local c = b.barColor or {}
            local st = b.statusTexture or (b.GetStatusBarTexture and b:GetStatusBarTexture())
            return file(type(st) == "string" and { texture = st } or st) .. string.format(
                " %.2f,%.2f,%.2f", c[1] or -1, c[2] or -1, c[3] or -1) .. " ink=" .. file(b.ink)
        end
        print("unbound vial" .. (tag or ""), "empty low=" .. piece("e", p.low.empty) .. " beam=" .. piece("e", p.beam.empty),
            "cast=" .. bar(ns.barCast) .. " fill=" .. table.concat(ns.barCast.vialFill or {}, ",")
                .. " lip=" .. file(ns.barCast.spark) .. string.format(" w=%.1f", ns.barCast.spark.w or 0),
            "xp=" .. bar(ns.xpBar) .. " lip=" .. file(ns.xpBar.lip), "rested=" .. bar(ns.xpRested),
            "spare=" .. bar(ns.barSpare), "mana=" .. bar(ns.barMana), "power ink=" .. file(ns.barPower.ink)
                .. " seg=" .. file(ns.barPower.segments[1]:GetStatusBarTexture()))
    end
    -- (2026-11-29, "cut into the plate") the rules between the buttons'
    -- recesses and each strip's channel
    o = {}
    for i, t in ipairs(p.rules) do o[#o + 1] = piece(i, t) end
    o[#o + 1] = "gilt=" .. tostring(ns.IsGilt(p.rules[1].texture))
    print("unbound plate rules" .. (tag or ""), table.concat(o, " "))
    o = {}
    for i, t in ipairs(p.sockets) do o[#o + 1] = t.shown == false and (i .. "=hidden") or piece(i, t) end
    print("unbound plate sockets" .. (tag or ""), table.concat(o, " "))
    local function arts(b)
        if not b then return "none" end
        local o = {}
        for _, k in ipairs({ "normalTex", "pushedTex", "disabledTex", "highlightTex" }) do
            local t = rawget(b, k)
            o[#o + 1] = t and ((tostring(t.texture):match("[^\\]+$") or "?") .. (t.coords and ("[" .. table.concat(t.coords, ",") .. "]") or "")
                .. (t.desaturated and "~" or "")) or "nil"
        end
        return rel(b) .. " " .. table.concat(o, ",")
    end
    local pg = MainActionBar and MainActionBar.ActionBarPageNumber
    print("unbound plate seats" .. (tag or ""), piece("drawer", p.drawer), piece("pager", p.pager),
        "toggle=" .. arts(ns.drawerToggle), "up=" .. arts(pg and pg.UpButton), "down=" .. arts(pg and pg.DownButton),
        "page=" .. (pg and pg.Text and (rel(pg.Text) .. " " .. table.concat(pg.Text.textColor or pg.Text.color or {}, ",")) or "none"),
        -- the boxes the stepper and drawer are laid in (the stepper itself
        -- is the client's: absent here)
        "boxes=" .. (function()
            local o, b = {}, ns.barPager
            for _, k in ipairs({ "up", "down", "number" }) do o[#o + 1] = k .. "[" .. table.concat(b[k], ",") .. "]" end
            return table.concat(o, " ") .. " drawer[" .. table.concat(ns.barDrawer, ",") .. "]"
        end)())
    local stand = g[1] and g[1].parent
    print("unbound plate levels" .. (tag or ""), "gryphons=" .. tostring(stand and stand.level),
        "cast=" .. tostring(ns.barCast.level), "xp=" .. tostring(ns.xpBar.level), "holder=" .. tostring(h.level),
        "button=" .. tostring(ActionButton1.level), "castName=" .. tostring(ns.barCast.name.points and ns.barCast.name.points.LEFT and ns.barCast.name.points.LEFT[3]),
        "castClock=" .. tostring(ns.barCast.clock.points and ns.barCast.clock.points.RIGHT and ns.barCast.clock.points.RIGHT[3]))
end
return true
