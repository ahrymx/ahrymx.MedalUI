-- tools/harness/light.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local EditorPass, KeybindPass, PagingPass, args, events, ns, pass = H.EditorPass, H.KeybindPass, H.PagingPass, H.args, H.events, H.ns, H.pass
if pass.light then
    UIParent.fixed = { -648, -904, 1272, 176 }
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    print("profile", ns.db.consoleProfile, string.format("console=%dx%d", ns.art.width, ns.art.height),
        "bar=" .. tostring(ns.barArt.file), "rows=" .. ns.db.rows)
    -- Initially hasTarget is true, so combat/target mode is active
    print("initial(targeted)", "art=" .. tostring(ns.consoleTex.texture):match("[^\\]+$"),
        "minimapRelocated=" .. tostring(Minimap.points.CENTER[1] == _G.MedalUIMinimapBezel),
        "bezelShown=" .. tostring(_G.MedalUIMinimapBezel.shown),
        "bar7Alpha=" .. tostring(ns.bar7Frame.alpha),
        "bar7Buttons=" .. #ns.bar7Buttons,
        "bar7Slot1=" .. tostring(ns.bar7Buttons[1].action),
        "bar7Slot10=" .. tostring(ns.bar7Buttons[10].action),
        "stateDriver=" .. tostring(ns.bar7Frame.stateDrivers and ns.bar7Frame.stateDrivers.page))
    -- (2026-12-11) the lower row 14 tall, its words 12
    print("low row", "window=" .. table.concat(ns.barLow, ","),
        "cast=" .. tostring(ns.barCast and ns.barCast.name.madeSize),
        "spare=" .. tostring(ns.barSpare and ns.barSpare.clock.madeSize),
        "hybrid=" .. tostring(ns.barArt.hybridHeight) .. "/" .. tostring(ns.barArt.hybridTexHeight))
    -- (2026-12-11, pick A) lacquered: its fill, the spent part's ghost in
    -- its colour, the glow, the words outlined over it, the points too
    ;(function()
        local sp = ns.barSpare
        local L = sp and sp.lacquer
        sp:SetStatusBarColor(0.5, 0.3, 0.8)
        local gv, wv = L and L.ghost.vertex or {}, L and L.glow.vertex or {}
        local _, _, flags = sp.clock:GetFont()
        print("low row lacquer", "spare=" .. tostring(L ~= nil),
            string.format("ghost=%.2f,%.2f,%.2f glow=%.2f,%.2f,%.2f@%.2f", gv[1] or -1, gv[2] or -1, gv[3] or -1,
                wv[1] or -1, wv[2] or -1, wv[3] or -1, wv[4] or -1),
            "words over=" .. tostring(sp.clock:GetParent() == sp.words), "outline=" .. tostring(flags),
            "cast=" .. tostring(ns.barCast.lacquer ~= nil) .. " spark=" .. tostring(ns.barCast.lacquer.spark ~= nil),
            "point sheen=" .. tostring(ns.barPower.segments[1].sheen ~= nil))
    end)()
    -- (2026-12-11, pick C) threat on the player's own frame: the band, its
    -- edge and the red name come with threat and go with it
    ;(function()
        local b = ns.units.player
        local function state(tag)
            local c = b.name.textColor or {}
            local r, g = c[1], c[2]
            local f = b.threatCap
            print("player threat band", tag, "on=" .. tostring(ns.PlayerThreatBand()),
                string.format("name=%.2f,%.2f", r or -1, g or -1),
                f and ("cap=" .. tostring(f.light:GetHeight()) .. " shown=" .. tostring(f.frame.shown)
                    .. " under words=" .. tostring(f.frame.level < b.text.level)) or "")
        end
        ns.PreviewTint("combat")
        state("combat")
        ns.PreviewTint("threat")
        state("threat")
        ns.PreviewTint(nil)
        state("out")
    end)()
    -- (2026-12-01) in the corner from the load
    print("minimap at load", "corner=" .. tostring(Minimap.points.CENTER[1] == _G.MedalUIMinimapBezel))
    print("bar7 buttons", ns.bar7Buttons[1]:GetName(), "parent=" .. tostring(ns.bar7Buttons[1].parent == ns.bar7Frame),
        "tainted=" .. tostring(ns.bar7Buttons[1].taintedBy), "key G=" .. tostring(bindings.G),
        "spare11=" .. tostring(_G.MultiBar6Button11 and _G.MultiBar6Button11.parent == ns.hidden),
        "bar=" .. tostring(_G.MultiBar6 and _G.MultiBar6.parent == ns.hidden))
    out("player.health", ns.units.player.health)
    out("player.power", ns.units.player.power)
    out("target.health", ns.units.target.health)
    out("target.power", ns.units.target.power)
    out("xp", ns.xpBar)
    out("rep", ns.repBar)
    out("ActionButton1", _G.ActionButton1, "level=" .. _G.ActionButton1.level)
    out("ActionButton12", _G.ActionButton12, "level=" .. _G.ActionButton12.level)
    out("MultiBarBottomLeftButton1", _G.MultiBarBottomLeftButton1, "level=" .. _G.MultiBarBottomLeftButton1.level)
    out("MultiBarBottomLeftButton6", _G.MultiBarBottomLeftButton6, "level=" .. _G.MultiBarBottomLeftButton6.level)
    out("MultiBarBottomRightButton1", _G.MultiBarBottomRightButton1, "level=" .. _G.MultiBarBottomRightButton1.level)
    out("MultiBarBottomRightButton6", _G.MultiBarBottomRightButton6, "level=" .. _G.MultiBarBottomRightButton6.level)
    out("grid button 1", ns.bar7Buttons[1], "level=" .. ns.bar7Buttons[1].level)
    out("grid button 10", ns.bar7Buttons[10], "level=" .. ns.bar7Buttons[10].level)
    out("barLow", ns.barPower)
    out("drawerToggle", ns.drawerToggle)
    -- Clear target out of combat -> exploration mode: square minimap in center bay
    hasTarget = false
    fire("PLAYER_TARGET_CHANGED")
    print("explore(no target, no combat)", "art=" .. tostring(ns.consoleTex.texture):match("[^\\]+$"),
        "minimapInConsole=" .. tostring(Minimap.points.CENTER[1] == ns.console),
        "bezelShown=" .. tostring(_G.MedalUIMinimapBezel.shown),
        "bar7Alpha=" .. tostring(ns.bar7Frame.alpha))
    out("minimap(explore)", Minimap)
    -- (2026-12-01) the grid out always: skyriding moves nothing
    -- Enter combat without target -> combat mode: minimap moves to TOPRIGHT bezel, bar7 revealed
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    print("combat(no target)", "art=" .. tostring(ns.consoleTex.texture):match("[^\\]+$"),
        "minimapRelocated=" .. tostring(Minimap.points.CENTER[1] == _G.MedalUIMinimapBezel),
        "bezelShown=" .. tostring(_G.MedalUIMinimapBezel.shown),
        "bar7Alpha=" .. tostring(ns.bar7Frame.alpha))
    out("minimap(combat)", Minimap)
    -- the combat aura: a glow round each piece shown, under all the art
    local function aura(tag)
        local on = {}
        for _, t in ipairs(ns.console.all_) do
            local file = t.kind == "Texture" and tostring(t.texture):match("console%-light%-aura%-(%w+)$")
            if file and t.shown then
                local p, vc = t.points.TOPLEFT, t.vertex or {}
                table.insert(on, string.format("%s@%d,%d %dx%d %s/%s %g,%g,%g@%.2f", file, p[3], p[4], t.w, t.h,
                    tostring(t.layer), tostring(t.sub), vc[1] or -1, vc[2] or -1, vc[3] or -1, vc[4] or -1))
            end
        end
        table.sort(on)
        print("aura " .. tag, #on > 0 and table.concat(on, "  ") or "none")
    end
    aura("combat")
    threatOf = 1
    fire("UNIT_THREAT_SITUATION_UPDATE", "player")
    aura("threat")
    threatOf = 0
    fire("UNIT_THREAT_SITUATION_UPDATE", "player")
    ns.actionBar:SetAlpha(0.5)
    aura("bar 1 half faded")
    ns.actionBar:SetAlpha(1)
    -- two rows: one wing, so one wing's glow
    local right = ns.barWingPlates[2]
    ns.barWingPlates[2] = nil
    ns.UpdateConsoleAura()
    aura("two rows")
    ns.barWingPlates[2] = right
    ns.UpdateConsoleAura()
    -- The game's update pages Bar 7: cat form (Bar 8, slots 85..94), then
    -- stealth in combat (Bar 10, slots 109..118); MedalUI's code never does
    stateTick()
    harnessHolds["bonusbar:1"] = true
    stateTick()
    print("bar7(cat form)", "slot1=" .. tostring(ns.bar7Buttons[1].action),
        "slot10=" .. tostring(ns.bar7Buttons[10].action))
    harnessHolds["bonusbar:1"] = nil
    harnessHolds.stealth = true
    inCombat = true
    stateTick()
    print("bar7(stealth in combat)", "slot1=" .. tostring(ns.bar7Buttons[1].action),
        "tainted=" .. tostring(ns.bar7Buttons[1].taintedBy))
    harnessHolds.stealth = nil
    stateTick()
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    aura("out of combat")
    -- the party frames, in their box
    for i = 1, 4 do out("party" .. i, ns.units["party" .. i]) end
    -- the light profile's windows are rectangles: no glow traces a cut
    local cuts = {}
    for _, u in ipairs({ "player", "target", "party1", "party2", "party3", "party4" }) do
        local b = ns.units[u]
        local function Cut(g) return g and g.cut and tostring(g.cut.shown) or "none" end
        table.insert(cuts, u .. "=" .. Cut(b.dispelGlow) .. "/" .. Cut(b.threatGlow) .. "/" .. Cut(b.liveGlow))
    end
    print("glow cuts", table.concat(cuts, " "))
    if pass.keybind then KeybindPass() end
    if pass.paging then PagingPass() end
    if pass.editor then EditorPass() end
    if pass.minimap then MinimapPass() end
    if pass.fade then FadePass() end
    -- (2026-11-30, the user's) the Reticule's tooltips: rows 2 and 3 and the
    -- grid on the cast bar, bar 1 and the windows over the console
    if args[3] == nil then TipOutsideCases() end
    do return end
end
return true
