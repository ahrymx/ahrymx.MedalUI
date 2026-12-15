-- tools/harness/unbound_units.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local ns = H.ns
function UnboundUnitsCases(at, fire)
    local E = ns.editor
    local function pt(r)
        local k = r.order and r.order[1]
        local q = k and r.points[k]
        if not q then return "none" end
        local rel = q[1] == r.parent and "parent" or q[1] and q[1].unit and "b" or "?"
        for _, u in ipairs({ "player", "target" }) do
            if q[1] == ns.units[u] then rel = "b" end
            if q[1] == ns.units[u].health then rel = "health" end
        end
        return string.format("%s>%s.%s(%g,%g)", k, rel, q[2], q[3], q[4])
    end
    local function one(u, tag)
        local b = ns.units[u]
        local f = b.face
        print("unbound face " .. u .. (tag or ""), "shown=" .. tostring(f and b.portrait:IsShown()),
            "portrait=" .. tostring(f and b.portrait.portrait), "at=" .. (f and at(f) or "none"),
            "pt=" .. (f and pt(f) or "none"), "holder=" .. at(ns.unboundHolders[u]),
            "fills=" .. (function()
                local fl = ns.unboundHolders[u].fills
                if not fl then return "none" end
                return at(fl[1]) .. " / " .. at(fl[2]) .. (fl[2]:IsShown() and "" or " hidden")
            end)())
        print("unbound cast " .. u .. (tag or ""), "on=" .. tostring(b.castOn),
            "shown=" .. tostring(b.cast and b.cast:IsShown()), "at=" .. (b.cast and at(b.cast) or "none"),
            "pt=" .. (b.cast and pt(b.cast) or "none"))
        local buff, deb = b.buffWidgets[1], b.mineWidgets[1]
        print("unbound auras " .. u .. (tag or ""), "buff=" .. at(buff) .. " " .. pt(buff),
            "buff2=" .. at(b.buffWidgets[2]), "debuff=" .. at(deb) .. " " .. pt(deb),
            "debuff2=" .. at(b.mineWidgets[2]), "most=" .. tostring(ns.RowMax(b, "mine")))
    end
    one("player")
    one("target")
    local pieces = table.concat(E.byId.unit.pieces, ",")
    print("unbound editor unit", "pieces=" .. pieces, "castShows=" .. tostring(E.byId.unit.shows.cast),
        "changed=" .. tostring(E.Changed and E.Changed(E.byId.unit, "mine")))
    -- the editor's copies: each window's face at its outer end (the
    -- target's, with none targeted, the player's class circle)
    ns.BuildEditor()
    ns.OpenEditor("unit")
    harnessCopyFace("unbound unit")
    -- a face with nothing drawn (no target): the player's class circle
    local coordsWas = CLASS_ICON_TCOORDS
    CLASS_ICON_TCOORDS = { PALADIN = { 0, 0.25, 0.5, 0.75 }, WARRIOR = { 0, 0.25, 0, 0.25 } }
    ns.units.target.portrait:Hide()
    harnessCopyFace("unbound unit, the target's face undrawn")
    ns.units.target.portrait:Show()
    CLASS_ICON_TCOORDS = coordsWas
    MedalUIEditor:Hide()
    -- the target's face drawn again as the target changes
    ns.units.target.portrait.portrait = nil
    fire("PLAYER_TARGET_CHANGED")
    print("unbound face target changed", "portrait=" .. tostring(ns.units.target.portrait.portrait))
    -- (2026-11-30, the user's) no target: nothing of its frame, its rim,
    -- ink and backing too; the player's stay; a relay keeps it so
    local function dressed(tag)
        local o = {}
        for _, u in ipairs({ "player", "target" }) do
            local h = ns.unboundHolders[u]
            local tex = ns.WindowBacking("unit", ns.slots[u][2])
            -- the textures under the holder still drawn (the rim's eight and the ink's two)
            local seen = 0
            for _, r in ipairs(all) do
                if r.kind == "Texture" and r:IsVisible() then
                    local p = r.parent
                    while p and p ~= h do p = p.parent end
                    if p == h then seen = seen + 1 end
                end
            end
            o[#o + 1] = u .. ": drawn=" .. seen .. " window=" .. tostring(ns.units[u]:IsShown()) .. " dress="
                .. tostring(h.dress and h.dress:IsShown()) .. " backing=" .. tostring(tex and tex:IsShown())
        end
        print("unbound target dress " .. tag, table.concat(o, " | "))
    end
    dressed("with a target")
    ns.units.target:Hide()
    dressed("no target")
    ns.RelayBackings()
    ns.RelayUnbound()
    dressed("no target, relaid")
    ns.units.target:Show()
    dressed("target back")
    -- the target casts on its strip
    local castWas, unitWas = casting, castUnit
    casting, castUnit = true, "target"
    local tc = ns.units.target.cast
    tc.scripts.OnEvent(tc, "UNIT_SPELLCAST_START", "target")
    print("unbound cast target casts", "alpha=" .. tostring(tc.alpha), "name=" .. tostring(tc.name.text))
    casting, castUnit = castWas, unitWas
    tc.scripts.OnEvent(tc, "UNIT_SPELLCAST_STOP", "target")
    -- the strips off: no room under the windows, the faces as tall as them
    ns.SetOption("unitCast", false)
    one("player", " off")
    one("target", " off")
    ns.SetOption("unitCast", true)
    one("player", " on again")
    -- the editor's Cast bar height: the strip, the face and the holder with it
    local was = ns.db.editUnit
    local t = {}
    for k, v in pairs(was or {}) do t[k] = v end
    t.cast = { ch = 16 }
    ns.SetOption("editUnit", t)
    E.Apply(E.byId.unit)
    one("player", " ch 16")
    ns.SetOption("editUnit", was)
    E.Apply(E.byId.unit)
    one("player", " ch back")
    -- (2026-11-30, the user's: the box scaled, the frame did not) the
    -- player's holder at 1.5: its window, face, auras and backing with it
    do
        local h, b = ns.unboundHolders.player, ns.units.player
        local tex = ns.WindowBacking("unit", ns.slots.player[2])
        local function scaled(tag)
            local hk = h:GetEffectiveScale()
            local function w(r) return string.format("%.1f", (r:GetWidth() or 0) * r:GetEffectiveScale() / hk) end
            local q = b.points and b.order and b.points[b.order[1]]
            print("unbound scaled player " .. tag, string.format("holder=%.2f window=%.2f face=%.2f buff=%.2f",
                h.scale or 1, b:GetEffectiveScale() / hk, b.face:GetEffectiveScale() / hk,
                b.buffWidgets[1]:GetEffectiveScale() / hk),
                "width in the holder's units: window=" .. w(b) .. " backing=" .. w(tex),
                "window at=" .. (q and string.format("%s>%s(%g,%g)", b.order[1], q[2], q[3], q[4]) or "none"),
                "backing at=" .. (tex.points and tex.order and string.format("(%g,%g)", tex.points[tex.order[1]][3],
                    tex.points[tex.order[1]][4]) or "none"))
        end
        scaled("at 1")
        ns.db.playerScale = 1.5
        ns.PlaceUnbound("player")
        scaled("at 1.5")
        ns.db.playerScale = nil
        ns.PlaceUnbound("player")
        scaled("back at 1")
    end
end
return true
