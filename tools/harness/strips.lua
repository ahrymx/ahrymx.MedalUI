-- tools/harness/strips.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local AuraData, TAB_ART, alertAnchor, buffs, cancelled, dockAnchor, events, isSecret, modsDown, ns, pass, secret, toastAnchor = H.AuraData, H.TAB_ART, H.alertAnchor, H.buffs, H.cancelled, H.dockAnchor, H.events, H.isSecret, H.modsDown, H.ns, H.pass, H.secret, H.toastAnchor
if pass.strips then
    -- the screen in console units: the console's top-left is (612, 916)
    UIParent.fixed = { -612, -916, 1308, 164 }
    local function screen(tag, f, extra)
        local r = resolve(f)
        print(string.format("%s\t%.1f\t%.1f\t%.1f\t%.1f\t%s", tag, r[1] + 612, r[2] + 916, r[3] + 612,
            r[4] + 916, extra or ""))
    end
    screen("stripLeft", ns.strips[-1])
    screen("stripRight", ns.strips[1])
    -- Blizzard's buff and debuff rows: out of sight by default, back on
    -- UIParent with the option, and a change in combat waits for its end
    local function rows(tag)
        local function where(f) return f.parent == UIParent and "UIParent" or f.parent == ns.hidden and "hidden"
            or tostring(f.parent) end
        print("blizzard auras " .. tag, "option=" .. tostring(ns.db.blizzardAuras),
            "buffs=" .. where(BuffFrame), "debuffs=" .. where(DebuffFrame))
    end
    rows("at login")
    page.settings.blizzardAuras:Set(true)
    rows("on")
    inCombat = true
    page.settings.blizzardAuras:Set(false)
    rows("off in combat")
    inCombat = false
    for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
    rows("after combat")
    if modern then
        -- Blizzard's own passes, after login: they must not undo the strips
        BagsBar.layoutAtLoad(BagsBar)
        for _, b in ipairs({ MainMenuBarBackpackButton, CharacterReagentBag0Slot, CharacterBag0Slot }) do
            b:UpdateTextures()
            b:SetBarExpanded(false)
        end
        CharacterBag0Slot.SlotHighlightTexture:SetShown(true)     -- its bag is open
        for _, f in ipairs(all) do
            if f.layoutIndex then f:SetHighlightAtlas("UI-HUD-MicroMenu-Down"); f:SetPushedAtlas("x") end
        end
        -- and straight on the textures: LoadMicroButtonTextures' colour (no
        -- alpha), then SetPushed's highlight at .5 and the normal back to 1
        -- as the mouse leaves
        for _, f in ipairs(all) do
            if f.layoutIndex then
                for _, t in ipairs({ f:GetNormalTexture(), f:GetPushedTexture(), f:GetDisabledTexture(),
                    f:GetHighlightTexture() }) do t:SetVertexColor(1, 0.82, 0) end
                f:GetHighlightTexture():SetAlpha(0.5)
                f:GetNormalTexture():SetAlpha(1)
            end
        end
    end
    -- how much of a button's Blizzard state art shows, the most of any
    -- state: its alpha and its colour's alpha apart, since either one
    -- given back by Blizzard would be a bug
    local function lit(f)
        local alpha, vertex = 0, 0
        for _, t in ipairs({ f:GetNormalTexture() or false, f:GetPushedTexture() or false,
            f:GetDisabledTexture() or false, f:GetHighlightTexture() or false }) do
            if t then
                alpha = math.max(alpha, t.alpha or 1)
                vertex = math.max(vertex, t.vertex and t.vertex[4] or 1)
            end
        end
        return string.format("a%gv%g", alpha, vertex)
    end
    -- the textures a button draws whatever its state: shown, seen, and not
    -- one of its state slots (those draw only in their state)
    local function drawn(f)
        local states = {}
        for _, t in ipairs({ f:GetNormalTexture() or false, f:GetPushedTexture() or false,
            f:GetDisabledTexture() or false, f:GetHighlightTexture() or false,
            f.GetCheckedTexture and f:GetCheckedTexture() or false }) do
            if t then states[t] = true end
        end
        local n = 0
        for _, t in ipairs(f.all_ or {}) do
            if t.kind == "Texture" and t.shown and not states[t] and t.layer ~= "HIGHLIGHT"
                and (t.alpha or 1) > 0 and not (t.vertex and t.vertex[4] == 0)
                and (t.texture or t.atlas or t.color and t.color[4] ~= 0) then
                n = n + 1
            end
        end
        return n
    end
    local micro = {}
    for _, f in ipairs(all) do
        if type(f.name) == "string" and f.name:match("MicroButton$") and _G[f.name] == f then table.insert(micro, f) end
    end
    table.sort(micro, function(a, b) return (resolve(a)[1] or 1e9) < (resolve(b)[1] or 1e9) end)
    -- a notification: the diamond unseen, the glyph blue instead; gone, gold
    if GuildMicroButton and GuildMicroButton.NotificationOverlay then
        local g = GuildMicroButton
        local function tint()
            local v = g.medalui.tex.vertex or { 1, 1, 1 }
            return string.format("%.2f,%.2f,%.2f", v[1], v[2], v[3])
        end
        g:SetHasNotification(true)
        print("micro notification", "diamond alpha=" .. tostring(g.NotificationOverlay.alpha),
            "shown=" .. tostring(g.NotificationOverlay:IsShown()), "glyph=" .. tint())
        g:SetHasNotification(false)
        print("micro notification gone", "glyph=" .. tint())
    end
    for _, f in ipairs(micro) do
        if f.shown and resolve(f)[1] then
            local m, hl = f.medalui, f:GetHighlightTexture()
            screen(f.name, f, string.format("parent=%s glyph=%s hl.alpha=%s lit=%s", tostring(f.parent.name),
                m and m.tex.texture and m.tex.texture:match("[^\\]+$") or "-",
                hl and hl.vertex and tostring(hl.vertex[4]) or "-", tostring(lit(f))))
        else
            print(f.name, "hidden")
        end
    end
    local blizzPortrait = MicroButtonPortrait or CharacterMicroButton.Portrait
    screen("portrait", CharacterMicroButton, "blizzard=" .. tostring(blizzPortrait.alpha))
    -- queue eye: in group finder, the eye appears over the character medallion, hiding the portrait
    QueueStatusButton:Show()
    print("queue eye queued", "shown=" .. tostring(QueueStatusButton.shown),
        "portrait=" .. tostring(CharacterMicroButton.medalui.tex.shown),
        "level=" .. tostring(QueueStatusButton.level),
        "over=" .. tostring(QueueStatusButton.level > CharacterMicroButton.level))
    screen("queueEye", QueueStatusButton)
    QueueStatusButton:Hide()
    print("queue eye unqueued", "shown=" .. tostring(QueueStatusButton.shown),
        "portrait=" .. tostring(CharacterMicroButton.medalui.tex.shown))
    -- the leave-vehicle seat: Blizzard's button over the backpack's well
    -- while a vehicle can be left, wearing our round art through Blizzard's
    -- own passes (Edit Mode placing it, Update's square highlight)
    local seat = MainMenuBarVehicleLeaveButton
    if seat then
        local function art(t)
            if not t then return "-" end
            return string.format("%s@%s%s%s", tostring(t.texture):match("[^\\]+$"),
                t.coords and table.concat(t.coords, ",") or "full",
                t.vertex and ("/" .. tostring(t.vertex[1])) or "", t.desaturated and "/grey" or "")
                .. (t.alpha and t.alpha < 1 and ("/a" .. t.alpha) or "")
        end
        local function seatState(tag)
            print("vehicle " .. tag, "shown=" .. tostring(seat.shown), "parent=" .. tostring(seat.parent.name),
                "packAlpha=" .. tostring(MainMenuBarBackpackButton.alpha),
                "over=" .. tostring(seat.level > MainMenuBarBackpackButton.level),
                "under art=" .. tostring(seat.level < ns.levels.stripArt))
        end
        seatState("parked")
        seat:Show()
        seatState("can leave")
        screen("vehicleSeat", seat, string.format("normal=%s pushed=%s disabled=%s highlight=%s",
            art(seat:GetNormalTexture()), art(seat:GetPushedTexture()), art(seat:GetDisabledTexture()),
            art(seat:GetHighlightTexture())))
        -- Edit Mode puts it back where its layout says; Update and the
        -- taxi click set Blizzard's square highlight
        seat:SetScale(1.4)
        print("vehicle rescaled", "scale=" .. tostring(seat.scale))
        seat:SetParent(MainActionBar)
        print("vehicle reparented", "parent=" .. tostring(seat.parent.name))
        seat:ClearAllPoints()
        seat:SetPoint("BOTTOMLEFT", MainActionBar, "BOTTOMLEFT", 0, 0)
        -- in WoW a path lands on the texture already there (our glow), so
        -- the square is put on it first
        seat:GetHighlightTexture():SetTexture("Interface\\Buttons\\ButtonHilight-Square")
        seat:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        seat:SetNormalTexture("Interface\\Vehicles\\UI-Vehicles-Button-Exit-Up")
        screen("vehicleSeat placed again", seat, string.format("scale=%s normal=%s highlight=%s",
            tostring(seat.scale), art(seat:GetNormalTexture()), art(seat:GetHighlightTexture())))
        seat:Hide()
        seatState("left")
        -- a skinned vehicle (the Darkmoon Faire's): the override state,
        -- where Blizzard's rule hides it; it shows, as the vehicle can be left
        harnessCanExit, harnessBarMain = true, false
        seat:UpdateShownState()
        seatState("override bar")
        harnessCanExit = false
        seat:UpdateShownState()
        seatState("override bar, left")
        harnessBarMain = true
        -- possessed (the Darkmoon Faire's Steam Tonk, 2026-11-11): no vehicle
        -- to leave, the possession to cancel; the possess bar parked
        harnessPossess = true
        for _, f in ipairs(events.UPDATE_POSSESS_BAR or {}) do f.scripts.OnEvent(f, "UPDATE_POSSESS_BAR") end
        seatState("possessed")
        if seat.scripts.OnClick then seat.scripts.OnClick(seat, "LeftButton") end
        print("vehicle possessed, clicked", "cancels=" .. harnessPossessCancels,
            "possess bar parked=" .. tostring(PossessActionBar.parent ~= UIParent))
        harnessPossess = false
        for _, f in ipairs(events.UPDATE_POSSESS_BAR or {}) do f.scripts.OnEvent(f, "UPDATE_POSSESS_BAR") end
        seatState("possession over")
    else
        print("vehicle", "no leave button")
    end
    local pack = MainMenuBarBackpackButton
    local mark = pack.SlotHighlightTexture
    screen("backpack", pack, string.format("picture=%s drawn=%d open=%s", tostring(pack.icon.texture):match("[^\\]+$"),
        drawn(pack), mark and (mark.atlas or tostring(mark.texture):match("[^\\]+$") .. "@" .. tostring(mark.vertex and mark.vertex[1])) or "-"))
    -- no bag drawer (removed 2026-11-01): the slots stay with Blizzard's BagsBar
    local left = {}
    for _, n in ipairs({ "CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot",
        "CharacterReagentBag0Slot", "KeyRingButton" }) do
        local b = _G[n]
        if b then table.insert(left, n:gsub("Character", ""):gsub("Slot", "") .. "@" .. tostring(b.parent and b.parent.name)) end
    end
    print("bags", "drawer=" .. tostring(_G.MedalUIBagDrawer ~= nil), table.concat(left, " "))
    for _, f in ipairs(all) do
        if f.kind == "FontString" and f.parent and (f.parent.parent == ns.strips[1]
            or f.parent.parent == ns.stripDrawers[1].keys) and f.text then
            screen("stat", f.parent, string.format("%q", f.text))
        end
    end
    -- their tooltips, handed to the companion as specs; and the lines they
    -- still write into the game's tooltip
    local lines
    local set, add, double = GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine
    GameTooltip.SetText = function(_, t) lines = { t } end
    GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
    GameTooltip.AddDoubleLine = function(_, l, r) table.insert(lines, l .. " = " .. r) end
    XP = XP or "Experience"
    GameTime_GetLocalTime = GameTime_GetLocalTime or function() return "9:15 PM" end
    GameTime_GetGameTime = GameTime_GetGameTime or function() return "8:15 PM" end
    GetInventoryItemLink = GetInventoryItemLink or function(_, slot) return "[Item " .. slot .. "]" end
    GetInventoryItemTexture = GetInventoryItemTexture or function(_, slot) return "slot" .. slot end
    for _, f in ipairs(all) do
        if f.kind == "FontString" and f.parent and (f.parent.parent == ns.strips[1]
            or f.parent.parent == ns.stripDrawers[1].keys) and f.text
            and f.parent.scripts.OnEnter then
            f.parent.scripts.OnEnter(f.parent)
            print("stat tip", table.concat(lines, " | "), tipSpec())
        end
    end
    -- a SetOwner from anyone else ends it; so does an owner changed under it
    GameTooltip:ClearLines()
    print("stat tip cleared", tipSpec())
    ns.xpBar.hit.scripts.OnEnter(ns.xpBar.hit)
    print("xp tip", table.concat(lines, " | "), tipSpec())
    GameTooltip.owner = UIParent
    print("xp tip other owner", tipSpec())
    ns.repBar.hit.scripts.OnEnter(ns.repBar.hit)
    print("rep tip", table.concat(lines, " | "), tipSpec())
    GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine = set, add, double

    -- the medallions' rings (mockup A): the arc's atlas frame and colour,
    -- flipped on the right; their numbers in the medallions' tooltips
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do
            if f.scripts.OnEvent then f.scripts.OnEvent(f, e, ...) end
        end
    end
    -- (2026-11-26) on their own frame over the art: the bezel (track, glint)
    -- and the gauge (arc)
    local function ring(tag, side)
        local r = ns.stripRings[side]
        local arc, track = r.arc, r.track
        local c, v = arc.coords or {}, arc.vertex or {}
        screen(tag, arc, string.format("shown=%s coords=%.3f,%.3f,%.3f,%.3f colour=%.2f,%.2f,%.2f"
            .. " track=%s glint=%s level=art+%d",
            tostring(arc.shown), c[1] or -1, c[2] or -1, c[3] or -1, c[4] or -1, v[1] or -1, v[2] or -1, v[3] or -1,
            tostring(track.coords and table.concat(track.coords, ",")), tostring(r.glint.blend),
            r.frame.level - ns.strips[side].art.level))
    end
    local function tip(tag, b)
        b.scripts.OnEnter(b)
        print(tag, tipSpec())
    end
    ring("ring durability", -1)
    tip("ring durability tip", CharacterMicroButton)
    ring("ring bags", 1)
    tip("ring bags tip", MainMenuBarBackpackButton)
    -- 72 slots: from nearly empty (green) to full (red), then no bags
    for _, free in ipairs({ 60, 30, 13, 3, 0 }) do
        harnessBags.free = free
        fire("BAG_UPDATE", 0)
        ring("ring bags free=" .. free, 1)
    end
    tip("ring bags full tip", MainMenuBarBackpackButton)
    harnessBags.none = true
    fire("BAG_UPDATE", 0)
    ring("ring bags none", 1)
    harnessBags.free, harnessBags.none = nil, nil
    fire("BAG_UPDATE", 0)
    local said = {}

    -- the right strip's shortcuts: those something answers, from the
    -- medallion outward, the clock last and wider; a click runs one
    local sh = ns.stripShortcuts
    local function row(tag)
        local out = {}
        for _, b in ipairs(sh.keys) do
            if b.shown then table.insert(out, b.shortcut[2]) end
        end
        print(tag, table.concat(out, ", "))
        for _, b in ipairs(sh.keys) do if b.shown then screen(tag .. " key", b, b.shortcut[2]) end end
        screen(tag .. " clock", sh.clock)
    end
    row("shortcuts load")
    local hadMacro = SlashCmdList.MACRO
    SlashCmdList.MACRO = function(msg) table.insert(said, "/macro " .. tostring(msg)) end
    SLASH_MACRO1 = "/macro"
    ToggleFriendsFrame = ToggleFriendsFrame or function(i) table.insert(said, "ToggleFriendsFrame " .. i) end
    ToggleGuildFrame = ToggleGuildFrame or function() table.insert(said, "ToggleGuildFrame") end
    sh.Arrange()
    row("shortcuts world")
    said = {}
    for _, b in ipairs(sh.keys) do
        if b.shown then b.scripts.OnClick(b) end
    end
    print("shortcut clicks", table.concat(said, ", "))
    SlashCmdList.MACRO, SLASH_MACRO1 = hadMacro, nil

    -- the corner strips as drawers (2026-11-23, strips/drawer.lua and
    -- strips/infocells.lua): the cells resting on each row, the drawer key
    -- unrolling the menu keys over them, the roll, the linger, combat
    do
        local D, info = ns.stripDrawers, ns.stripInfo
        local was = { UnitClass = UnitClass, ammoSlot = CharacterAmmoSlot, count = C_Item and C_Item.GetItemCount,
            known = IsPlayerSpell, profs = GetProfessions, prof = GetProfessionInfo, inv = GetInventoryItemCount,
            invTex = GetInventoryItemTexture, book = C_SpellBook, ts = C_TradeSkillUI, spellName = C_Spell.GetSpellName,
            spellTex = C_Spell.GetSpellTexture, link = GetInventoryItemLink }
        local bags, known = {}, {}
        C_Item = C_Item or {}
        C_Item.GetItemCount = function(id) return bags[id] or 0 end
        C_Item.GetItemIconByID = C_Item.GetItemIconByID or function(id) return 7000 + id end
        C_Item.GetItemNameByID = C_Item.GetItemNameByID or function(id) return "item" .. id end
        IsPlayerSpell = function(id) return known[id] or false end
        C_Spell.GetSpellName = function(id) return "spell" .. id end
        C_Spell.GetSpellTexture = function(id) return 5000 + id end
        GetInventoryItemTexture = function(_, slot)
            if slot == 0 then return bags.ammoIcon end
            return 600 + slot
        end
        GetInventoryItemLink = GetInventoryItemLink or function(_, slot) return "[slot" .. slot .. "]" end
        local function class(c) UnitClass = function() return c, c end end
        -- a cell's engraved frame (pick D of "Plates: engraved tabs"): its
        -- art, its ends' tex coords, widths and points, the middle between
        local function frame(b)
            local f = b.frame
            local function tc(t)
                local c = t.coords or {}
                return string.format("%.3f-%.3f/%g-%g", c[1] or -1, c[2] or -1, c[3] or -1, c[4] or -1)
            end
            local l, r = f[1].points.LEFT, f[3].points.RIGHT
            local m = f[2].points
            return string.format(" frame=%s h%g L(%s w%g @%s%+g) M(%s %s) R(%s w%g @%s%+g)",
                tostring(f[1].texture):match("[^\\]+$"), f[1].h,
                tc(f[1]), f[1].w, l and l[1] == b and l[2] or "?", l and l[3] or 0,
                tc(f[2]), (m.LEFT and m.LEFT[1] == f[1] and m.RIGHT and m.RIGHT[1] == f[3]) and "between" or "loose",
                tc(f[3]), f[3].w, r and r[1] == b and r[2] or "?", r and r[3] or 0)
        end
        local function cells(tag, side)
            local d = D[side]
            local out = {}
            for _, b in ipairs(info.pool[side]) do
                if b.shown and not b.spec then table.insert(out, "(a cell with nothing)") end
                if b.shown and b.spec then
                    local c = b.count.textColor or {}
                    local at, ct, st = b.icon.points.LEFT, b.count.points.LEFT, b.sub.points.LEFT
                    -- a gauge's pips (pick C of "Plates: gauges"): # lit, unlit;
                    -- the first's and last's x, their width, the icon's lift
                    local pips = ""
                    local shown, lit, first, last = 0, 0, nil, nil
                    for _, t in ipairs(b.pips) do
                        if t.shown then
                            shown = shown + 1
                            local col = t.color or {}
                            if (col[1] or 0) > 0.5 then lit = lit + 1 end
                            local p = t.points.BOTTOMLEFT or t.points.BOTTOMRIGHT
                            first = first or (p and string.format("%s%+.1f%s", t.points.BOTTOMLEFT and "L" or "R", p[3],
                                col[2] and string.format("(%.2f,%.2f,%.2f)", col[1], col[2], col[3]) or ""))
                            last = p and string.format("%+.1f/w%.1f h%g y%g%s", p[3], t.w, t.h, p[4],
                                col[2] and string.format("(%.2f,%.2f,%.2f)", col[1], col[2], col[3]) or "")
                        end
                    end
                    if shown > 0 then
                        pips = string.format(" pips=%d/%d %s..%s lift=%s count=%s", lit, shown, first, last,
                            tostring(b.icon.points.LEFT and b.icon.points.LEFT[4]), tostring(b.count.shown))
                    end
                    table.insert(out, string.format("%s %s%s(%.2f,%.2f,%.2f)%s icon=%s%s w=%s share=%s"
                        .. " icon@%s count@%s sub@%s/%.2f%s%s%s%s", b.spec.id,
                        tostring(b.count.text), b.sub.shown and tostring(b.sub.text) or "", c[1] or -1, c[2] or -1,
                        c[3] or -1, b.icon.desaturated and " grey" or "",
                        tostring(b.icon.texture), b:GetAttribute("type") and (" casts=" .. tostring(b:GetAttribute("spell")))
                            or "", tostring(b.fit), tostring(b.share),
                        at and (at[1] == b and "cell" or "?") .. "+" .. at[3] or "-",
                        ct and (ct[1] == b.icon and "icon" or "?") .. "+" .. ct[3] or "-",
                        st and (st[1] == b.count and "count" or "?") .. "+" .. st[3] or "-",
                        b.sub.textColor and b.sub.textColor[4] or -1,
                        frame(b), "",
                        b.tab.shown and string.format(" tab=w%g,h%g@%+g%s%s", b.tab.w or 0, b.tab.h or 0,
                            b.tab.points.BOTTOM and b.tab.points.BOTTOM[4] or 0,
                            b.tab.color and string.format("(%.2f,%.2f,%.2f)", b.tab.color[1], b.tab.color[2],
                                b.tab.color[3]) or "", b.tabGlow.shown and " lit" or "") or "", pips))
                end
            end
            print("drawer " .. tag, side < 0 and "left" or "right", "on=" .. tostring(d.On()),
                "key=" .. tostring(d.key.shown), "| " .. table.concat(out, " | "))
        end
        local function state(tag, side)
            local d = D[side]
            local ch = resolve(ns.strips[side].channel)
            print(string.format("drawer %s %s: open=%s reach=%.2f keys=%s info=%s channel=%.1f-%.1f turn=%.2f"
                .. " desat=%s glow=%s vertex=%s",
                tag, side < 0 and "left" or "right", tostring(d.open), d.reach, tostring(d.keys.shown),
                tostring(d.info.shown), ch[1] + 612, ch[3] + 612, d.key.tex.rotation or 0,
                tostring(d.key.tex.desaturated),
                d.key.glow.shown and string.format("%.2f%s@%.2f,%.2f,%.2f", d.key.glow.alpha or 1,
                    d.key.glow.desaturated and "/grey" or "",
                    d.key.glow.vertex and d.key.glow.vertex[1] or 1, d.key.glow.vertex and d.key.glow.vertex[2] or 1,
                    d.key.glow.vertex and d.key.glow.vertex[3] or 1) or "off",
                d.key.tex.vertex and string.format("%.2f,%.2f,%.2f", d.key.tex.vertex[1], d.key.tex.vertex[2],
                    d.key.tex.vertex[3]) or "-"))
            if d.keys.shown then screen("drawer " .. tag .. " keys layer", d.keys) end
            if d.info.shown then screen("drawer " .. tag .. " info layer", d.info) end
        end
        local function tick(side, dt) D[side].ticker.scripts.OnUpdate(D[side].ticker, dt) end

        -- the left: a mage with powder and runes, and a feather known with none carried
        CharacterAmmoSlot = CharacterAmmoSlot or CreateFrame("Button", "CharacterAmmoSlot")
        class("MAGE")
        bags[17020], bags[17031] = 18, 5
        known[23028], known[3561], known[130] = true, true, true
        info.Refresh(-1)
        cells("mage", -1)
        -- a gauge on the left strip fills from its medallion too, the left
        do
            local d = info.pool[-1][1]
            local spec = d.spec
            d.spec = setmetatable({ pips = 0.5 }, { __index = spec })
            d:Fitted(d.fit)
            cells("a gauge on the left", -1)
            d.spec = spec
            d:Fitted(d.fit)
        end
        state("mage closed", -1)
        screen("drawer key left", D[-1].key)
        -- the chevron's parts: the frame cut round it, its shadow and halo, all turned as one
        do
            local k = D[-1].key
            local function part(t)
                local p = t.points.CENTER
                return string.format("%s %gx%g @%s%+g,%+g turn=%.2f vertex=%s alpha=%.2f layer=%s/%s",
                    tostring(t.texture):match("[^\\]+$"), t.w, t.h, p and (p[1] == k and "key" or "?") or "-",
                    p and p[3] or 0, p and p[4] or 0, t.rotation or 0,
                    t.vertex and string.format("%.2f,%.2f,%.2f", t.vertex[1], t.vertex[2], t.vertex[3]) or "-",
                    t.alpha or 1, tostring(t.layer), tostring(t.sub))
            end
            for _, n in ipairs({ "frame", "halo", "shadow", "tex", "glow" }) do
                print("drawer chevron " .. n, part(k[n]), k[n].blend or "-")
            end
        end
        for _, b in ipairs(info.pool[-1]) do if b.shown then screen("drawer cell left", b, b.spec.id) end end
        for _, b in ipairs(D[-1].keyList) do screen("drawer menu key left", b, b.name) end
        tip("drawer cell tip powder", info.pool[-1][2])
        cells("pointer on a reagent, a readout that casts", -1)
        info.pool[-1][2].scripts.OnLeave(info.pool[-1][2])
        tip("drawer cell tip runes", info.pool[-1][3])
        tip("drawer cell tip durability", info.pool[-1][1])
        tip("drawer key tip", D[-1].key)
        state("mage closed, chevron under the pointer", -1)
        D[-1].key.scripts.OnLeave(D[-1].key)
        state("mage closed, pointer gone", -1)
        -- (2026-12-07, the user's) the pointer opens it; a click straight
        -- after keeps it open, a later one shuts it
        D[-1].key.scripts.OnClick(D[-1].key)
        state("hovered open, clicked at once", -1)
        now = (now or 0) + 1
        D[-1].key.scripts.OnClick(D[-1].key)
        state("hovered open, clicked a second later", -1)
        D[-1].Set(false, true)
        -- no spell known and none carried: no cell; carried, unknown: a cell, no click
        known[130] = nil
        info.Refresh(-1)
        cells("mage, no feather", -1)
        bags[17056] = 2
        info.Refresh(-1)
        cells("mage, feathers, no Slow Fall", -1)
        bags[17056] = nil
        -- each class: what its row rests on
        for _, c in ipairs({ "PRIEST", "DRUID", "PALADIN", "SHAMAN", "WARLOCK", "ROGUE", "WARRIOR" }) do
            class(c)
            bags, known = {}, {}
            for _, r in ipairs(ns.stripReagents[c] or {}) do
                for _, s in ipairs(r.spells or {}) do known[s] = true end
            end
            bags[17028], bags[22147], bags[17038], bags[17037], bags[6265] = 4, 0, 2, 3, 7
            info.Refresh(-1)
            cells(c:lower(), -1)
        end
        -- a hunter: ammo, the equipped stack's icon; a gauge of a full quiver
        -- (stripAmmoFull, 2000 by default), red under 200, green full; the
        -- count in its tooltip
        class("HUNTER")
        GetInventoryItemCount = function(_, slot) return slot == 0 and bags.ammo or 0 end
        bags.ammo, bags.ammoIcon = 1842, 132382
        info.Refresh(-1)
        cells("hunter", -1)
        do
            local said, add = {}, GameTooltip.AddLine
            GameTooltip.AddLine = function(_, t) table.insert(said, tostring(t)) end
            info.pool[-1][1].scripts.OnEnter(info.pool[-1][1])
            GameTooltip.AddLine = add
            print("drawer ammo tip", table.concat(said, " | "))
            info.pool[-1][1].scripts.OnLeave(info.pool[-1][1])
        end
        bags.ammo = 2000
        info.Refresh(-1)
        cells("hunter, a full quiver", -1)
        bags.ammo = 1842
        ns.SetOption("stripAmmoFull", 1000)
        cells("hunter, a full quiver set to 1000", -1)
        ns.SetOption("stripAmmoFull", 2000)
        cells("hunter, set back to 2000", -1)
        bags.ammo = 150
        info.Refresh(-1)
        cells("hunter, low", -1)
        bags.ammo, bags.ammoIcon = 0, nil
        info.Refresh(-1)
        cells("hunter, none", -1)
        tip("drawer cell tip no ammo", info.pool[-1][1])
        -- retail's world (no ammo slot): a mage's reagents and a hunter's ammo are gone
        local slot = CharacterAmmoSlot
        CharacterAmmoSlot = nil
        info.Refresh(-1)
        cells("hunter, retail", -1)
        class("MAGE")
        bags[17020], known[23028] = 9, true
        info.Refresh(-1)
        cells("mage, retail", -1)
        CharacterAmmoSlot = slot
        info.Refresh(-1)
        cells("mage, before the fight", -1)

        -- the right: the professions, secondaries then primaries
        state("right, no professions", 1)
        GetProfessions = function() return 1, 2, nil, 4, 5, 3 end
        local P = { { "Tailoring", 136249, 280, 300, 1, 10 }, { "Herbalism", 136246, 300, 300, 1, 12 },
            { "First Aid", 135966, 225, 225, 1, 14 }, { "Fishing", 136245, 150, 225, 1, 16 },
            { "Cooking", 133971, 225, 300, 1, 18 } }
        GetProfessionInfo = function(i) return unpack(P[i]) end
        local spells = { [11] = 3908, [13] = 2383, [15] = 3273, [17] = 7620, [19] = 2550 }
        C_SpellBook = setmetatable({ GetSpellBookItemInfo = function(slot)
            return spells[slot] and { spellID = spells[slot], name = "book" .. slot } end }, { __index = was.book })
        local hadEnum = Enum
        Enum = Enum or {}
        local hadBank = Enum.SpellBookSpellBank
        Enum.SpellBookSpellBank = Enum.SpellBookSpellBank or { Player = 0 }
        local crafts = { [3908] = true, [3273] = true, [2550] = true }
        C_TradeSkillUI = setmetatable({ CanTradeSkillShowCraftingUI = function(id) return crafts[id] or false end },
            { __index = was.ts })
        info.Refresh(1)
        cells("professions", 1)
        -- a primary's "/300" fits the cell's width but not within its
        -- padding: dropped (Tailoring's 280/300, 67 wide, in 70)
        do
            local t = info.pool[1][4]
            local was = t.fit
            t:Fitted(70)
            print("drawer Tailoring narrowed to 70", "sub=" .. tostring(t.sub.shown), "count=" .. tostring(t.count.shown))
            t:Fitted(was)
        end
        -- a secondary's gauge: one pip lit for any skill at all, none at
        -- none, every one at its cap (green); its pips laid again when its
        -- cell narrows, and gone, the number back, when it has no cap
        P[4][3] = 1
        info.Refresh(1)
        cells("fishing at 1", 1)
        P[4][3] = 0
        info.Refresh(1)
        cells("fishing at 0", 1)
        P[4][3] = 225
        info.Refresh(1)
        cells("fishing at its cap", 1)
        do
            local t = info.pool[1][3]
            local was = t.fit
            t:Fitted(30)
            cells("fishing's cell at 30, the fewest pips", 1)
            t:Fitted(200)
            cells("fishing's cell at 200, the most", 1)
            t:Fitted(was)
        end
        P[4][3], P[4][4] = 150, 0
        info.Refresh(1)
        cells("fishing with no cap", 1)
        P[4][4] = 225
        info.Refresh(1)
        state("right closed", 1)
        for _, b in ipairs(info.pool[1]) do if b.shown then screen("drawer cell right", b, b.spec.id) end end
        screen("drawer key right", D[1].key)
        for _, b in ipairs(D[1].keyList) do screen("drawer menu key right", b, b.shortcut and b.shortcut[2] or "clock") end
        tip("drawer cell tip cooking", info.pool[1][1])
        cells("pointer on Cooking, a window", 1)
        info.pool[1][1].scripts.OnLeave(info.pool[1][1])
        tip("drawer cell tip herbalism", info.pool[1][5])
        cells("pointer on Herbalism, a readout", 1)
        info.pool[1][5].scripts.OnLeave(info.pool[1][5])
        cells("pointer gone", 1)

        -- (2026-12-05, the user's: modular, food and water) the elements
        -- set per drawer in order (stripCells): food, drink, bandages and
        -- potions totalled, a click using the best; bag space, gold, the
        -- hearthstone; one moved, one gone; more than the channel holds
        do
            local had = { slots = C_Container, instant = C_Item.GetItemInfoInstant, spell = C_Item.GetItemSpell,
                info = C_Item.GetItemInfo, money = GetMoney, time = GetTime, level = UnitLevel,
                bagCount = ns.stripBagCount, toggle = ToggleAllBags }
            -- itemID = { class, subclass, spell, level needed, sell price }
            local I = {
                [2001] = { 0, 5, "spell433", 5, 10 }, [2002] = { 0, 5, "spell433", 15, 25 },
                [2003] = { 0, 5, "spell433", 15, 0 }, [2004] = { 0, 5, "spell433", 70, 80 },
                [3001] = { 0, 5, "spell430", 5, 10 }, [3002] = { 0, 5, "spell167152", 10, 0 },
                [4001] = { 0, 7, "spell746", 0, 20 }, [4002] = { 0, 7, "spell1159", 20, 40 },
                [5001] = { 7, 0, nil, 0, 5 },
            }
            local stacks = { { 2001, 20 }, { 2002, 5 }, { 2003, 8 }, { 2004, 2 }, { 3001, 10 }, { 3002, 4 },
                { 4001, 6 }, { 4002, 3 }, { 5001, 40 } }
            C_Container = setmetatable({
                GetContainerNumSlots = function(bag) return bag == 0 and #stacks or 0 end,
                GetContainerItemInfo = function(bag, slot)
                    local s = bag == 0 and stacks[slot]
                    return s and { itemID = s[1], stackCount = s[2] } or nil
                end,
                GetItemCooldown = function(id) if id == 6948 then return bags.hearthStart or 0, 1800, 1 end return 0, 0, 1 end,
            }, { __index = had.slots })
            C_Item.GetItemInfoInstant = function(id)
                local i = I[id]
                if i then return id, "", "", "", 0, i[1], i[2] end
                return id, "", "", "", 0, 15, 0
            end
            C_Item.GetItemSpell = function(id) return I[id] and I[id][3] or nil end
            C_Item.GetItemInfo = function(id)
                local i = I[id]
                return "item" .. id, nil, 1, 1, i and i[4] or 0, nil, nil, 20, nil, nil, i and i[5] or 0
            end
            UnitLevel = function() return 20 end
            local money = 1234567
            GetMoney = function() return money end
            local t = 1000
            GetTime = function() return t end
            ns.stripBagCount = function() return bags.used or 70, 80 end
            local opened = 0
            ToggleAllBags = function() opened = opened + 1 end
            bags[929], bags[5512], bags[6948] = 2, 1, 1
            bags.hearthStart = 1000 - 900
            local function uses(tag, side)
                local out = {}
                for _, b in ipairs(info.pool[side]) do
                    if b.shown and b.spec then
                        table.insert(out, string.format("%s=%s%s%s%s", b.spec.id, tostring(b.count.text),
                            b.sub.shown and tostring(b.sub.text) or "", b.icon.desaturated and " grey" or "",
                            b:GetAttribute("type") and (" " .. b:GetAttribute("type") .. ":"
                                .. tostring(b:GetAttribute("item") or b:GetAttribute("spell"))) or ""))
                    end
                end
                print("drawer elements " .. tag, side < 0 and "left" or "right", table.concat(out, " | "))
            end
            ns.SetStripCells({ "food", "water", "bandages", "potions" }, { "bags", "gold", "hearth", "primary" })
            uses("set", -1)
            uses("set", 1)
            tip("drawer cell tip food", info.pool[-1][1])
            tip("drawer cell tip gold", info.pool[1][2])
            tip("drawer cell tip hearth", info.pool[1][3])
            -- the bags' cell opens them, on the release only
            info.pool[1][1].scripts.OnClick(info.pool[1][1], "LeftButton", true)
            info.pool[1][1].scripts.OnClick(info.pool[1][1], "LeftButton", false)
            print("drawer bags click", "opened=" .. opened)
            -- eaten down, earned, the hearthstone cooling down to ready; low on room
            stacks[3] = { 2003, 0 }
            table.remove(stacks, 3)
            money = money + 50000
            bags.used = 79
            ns.stripInfo.Refresh(-1)
            ns.stripInfo.Refresh(1)
            uses("the conjured eaten, bags full", -1)
            uses("the conjured eaten, bags full", 1)
            tip("drawer cell tip gold after", info.pool[1][2])
            t = 1000 + 880
            ns.stripInfo.Refresh(1)
            uses("hearth at 20s", 1)
            t = 1000 + 1000
            ns.stripInfo.Refresh(1)
            uses("hearth ready", 1)
            -- none of a kind: greyed, no click
            stacks = { { 5001, 40 } }
            bags[929], bags[5512] = 0, 0
            ns.stripInfo.Refresh(-1)
            uses("none carried", -1)
            -- moved: the potions to the right's front, the water off
            ns.SetStripCells({ "food", "bandages" }, { "potions", "bags", "gold", "hearth", "primary" })
            uses("potions moved, water off", -1)
            uses("potions moved, water off", 1)
            -- every element on the left: as many as the channel holds
            local all = {}
            for _, e in ipairs(ns.stripElements) do table.insert(all, e.id) end
            ns.SetStripCells(all, {})
            local n = 0
            for _, b in ipairs(info.pool[-1]) do if b.shown then n = n + 1 end end
            print("drawer every element left", "cells=" .. n, "room=" .. D[-1].room)
            uses("every element", -1)
            uses("none", 1)
            -- a saved list with an unknown id and one twice: dropped
            ns.SetOption("stripCells", { left = { "food", "bogus", "food" }, right = { "food", "gold" } })
            local l, r = ns.StripCellLists()
            print("drawer lists cleaned", table.concat(l, ","), table.concat(r, ","))
            ns.SetOption("stripCells", false)
            C_Container, C_Item.GetItemInfoInstant, C_Item.GetItemSpell = had.slots, had.instant, had.spell
            C_Item.GetItemInfo, GetMoney, GetTime, UnitLevel = had.info, had.money, had.time, had.level
            ns.stripBagCount, ToggleAllBags = had.bagCount, had.toggle
            bags[929], bags[5512], bags[6948], bags.hearthStart, bags.used = nil, nil, nil, nil, nil
            ns.stripInfo.Refresh(-1)
            ns.stripInfo.Refresh(1)
            uses("defaults back", -1)
            uses("defaults back", 1)
        end

        -- the roll: a click, then the frames until it is out
        mouseOver = ns.strips[-1]
        D[-1].key.scripts.OnClick(D[-1].key)
        state("clicked", -1)
        tick(-1, 0.09)
        state("half out", -1)
        tick(-1, 0.09)
        tick(-1, 0.01)
        state("out", -1)
        tip("drawer key tip open", D[-1].key)
        state("open, chevron under the pointer", -1)
        D[-1].key.scripts.OnLeave(D[-1].key)
        state("open, pointer off the chevron", -1)
        -- the pointer stays on the strip: it stays; off it, a second, then back
        tick(-1, 5)
        state("pointer on it", -1)
        mouseOver = false
        tick(-1, 0.6)
        state("off 0.6s", -1)
        tick(-1, 0.5)
        state("off 1.1s", -1)
        tick(-1, 0.09)
        state("rolling back", -1)
        tick(-1, 0.2)
        state("back", -1)
        print("drawer ticker after", tostring(D[-1].ticker.shown))
        -- clicked open and shut again before the roll ends
        D[-1].key.scripts.OnClick(D[-1].key)
        tick(-1, 0.05)
        D[-1].key.scripts.OnClick(D[-1].key)
        print("drawer ticker, shut mid-roll", tostring(D[-1].ticker.shown))
        tick(-1, 0.03)
        state("changed its mind", -1)
        tick(-1, 0.1)
        state("changed its mind, done", -1)

        -- combat: no click moves it; a fight starting mid-roll ends the roll at once
        inCombat = true
        D[-1].key.scripts.OnClick(D[-1].key)
        state("clicked in combat", -1)
        tip("drawer key tip in combat", D[-1].key)
        D[-1].key.scripts.OnLeave(D[-1].key)
        inCombat = false
        mouseOver = ns.strips[-1]
        D[-1].key.scripts.OnClick(D[-1].key)
        tick(-1, 0.05)
        fire("PLAYER_REGEN_DISABLED")
        inCombat = true
        state("fight mid-roll", -1)
        mouseOver = false
        tick(-1, 3)
        state("fight, pointer away", -1)
        -- in combat the keys' own changes wait too (Blizzard hides one)
        local keysWere = D[-1].keyList
        local first = keysWere[2]
        local function at(b) local r = resolve(b) return string.format("%.1f-%.1f", r[1] + 612, r[3] + 612) end
        local before = at(first)
        D[-1].Keys({ keysWere[2], keysWere[3] })
        print("drawer keys changed in combat", before, at(first))
        -- in combat the numbers change, a cell come waits for its end
        bags[17020] = 3
        bags[17032] = 1
        info.Refresh(-1)
        cells("in combat", -1)
        inCombat = false
        for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
        cells("after combat", -1)
        print("drawer keys changed, after combat", at(first))
        D[-1].Keys(keysWere)
        tick(-1, 0.5)
        state("after combat, 0.5s away", -1)
        tick(-1, 0.6)
        tick(-1, 0.3)
        state("after combat, away", -1)

        -- something new behind a key: the drawer key turns blue while closed
        local mk = D[-1].keyList[1]
        if mk and mk.NotificationOverlay then
            mk.NotificationOverlay:Show()
            if mk.NotificationOverlay.scripts.OnShow then mk.NotificationOverlay.scripts.OnShow(mk.NotificationOverlay) end
            state("notice", -1)
            D[-1].key.scripts.OnEnter(D[-1].key)
            state("notice, chevron under the pointer", -1)
            D[-1].key.scripts.OnLeave(D[-1].key)
            D[-1].Set(true, true)
            state("notice, open", -1)
            D[-1].Set(false, true)
            mk.NotificationOverlay:Hide()
            if mk.NotificationOverlay.scripts.OnHide then mk.NotificationOverlay.scripts.OnHide(mk.NotificationOverlay) end
            state("notice gone", -1)
        else
            D[-1].keyList[1].NotificationOverlay = CreateFrame("Frame")
            D[-1].Notice()
            state("notice", -1)
            D[-1].key.scripts.OnEnter(D[-1].key)
            state("notice, chevron under the pointer", -1)
            D[-1].key.scripts.OnLeave(D[-1].key)
            D[-1].Set(true, true)
            state("notice, open", -1)
            D[-1].Set(false, true)
            D[-1].keyList[1].NotificationOverlay:Hide()
            D[-1].Notice()
            state("notice gone", -1)
            D[-1].keyList[1].NotificationOverlay = nil
        end

        -- the options: off, the keys have the row back; on, the drawer again (closed)
        D[1].key.scripts.OnClick(D[1].key)
        tick(1, 0.2)
        state("right open", 1)
        page.settings.stripDrawerRight:Set(false)
        state("right option off", 1)
        cells("right option off", 1)
        for _, b in ipairs(D[1].keyList) do screen("drawer off menu key right", b, b.shortcut and b.shortcut[2] or "clock") end
        page.settings.stripDrawerRight:Set(true)
        state("right option on", 1)
        -- no professions left: no drawer
        GetProfessions = function() end
        info.Refresh(1)
        state("right, professions gone", 1)

        UnitClass, CharacterAmmoSlot, C_Item.GetItemCount, IsPlayerSpell = was.UnitClass, was.ammoSlot, was.count,
            was.known
        GetProfessions, GetProfessionInfo, GetInventoryItemCount, GetInventoryItemTexture = was.profs, was.prof,
            was.inv, was.invTex
        C_SpellBook, C_TradeSkillUI, C_Spell.GetSpellName, C_Spell.GetSpellTexture = was.book, was.ts,
            was.spellName, was.spellTex
        GetInventoryItemLink = was.link
        Enum.SpellBookSpellBank = hadBank
        Enum = hadEnum
        mouseOver = false
        info.Refresh(-1)
        info.Refresh(1)
    end

    -- the chat panel: the art, where the messages and the edit box go, and
    -- Blizzard's art hidden on a docked window and kept hidden
    local chat = ns.chat
    local function art(f)
        local shown = 0
        for _, part in ipairs(CHAT_FRAME_TEXTURES) do
            if _G[f.name .. part].shown then shown = shown + 1 end
        end
        local box = f.editBox
        for _, t in ipairs({ _G[box.name .. "Left"], _G[box.name .. "Mid"], box.focusLeft }) do
            if t.shown then shown = shown + 1 end
        end
        return shown .. "/" .. (#CHAT_FRAME_TEXTURES + 3) .. " shown, grip=" .. tostring(f.ResizeButton.shown)
    end
    local function tab(f)
        local t, lit = _G[f.name .. "Tab"], {}
        for _, k in ipairs(TAB_ART) do
            if t[k].shown then table.insert(lit, k) end
        end
        local c = t.Text.textColor
        local slot = ""
        if t.medaluiSlot and f.isDocked and next(t.points) then
            local sr, hr = resolve(t.medaluiSlot), resolve(ns.chat.head)
            slot = string.format(" slot=%.1f..%.1f, %.1f high, %.1f over the hairline, text=%s",
                sr[1] + 612, sr[3] + 612, sr[4] - sr[2], hr[4] - sr[4],
                tostring(t.Text.points.CENTER and t.Text.points.CENTER[1] == t.medaluiSlot))
        end
        local faced = "-"
        for _, g in ipairs({ t:GetRegions() }) do
            if g.all == t.medaluiSlot and t.medaluiSlot then faced = "slot" end
        end
        local w = t.medaluiWell and t.medaluiWell.color
        return "regions=" .. select("#", t:GetRegions()) .. " face=" .. faced .. slot
            .. (w and string.format(" well=%.2f,%.2f,%.2f", w[1], w[2], w[3]) or "")
            .. string.format(" alpha=%g", t:GetAlpha()) .. " blizzard=" .. (#lit > 0 and table.concat(lit, ",") or "none") .. " selected="
            .. tostring(t.medalui and t.mark.shown)
            .. (c and string.format(" text=%.2f,%.2f,%.2f", c[1], c[2], c[3]) or "")
    end
    local function chatState(tag)
        local r = ChatFrame1:GetEffectiveScale() / chat.panel:GetEffectiveScale()
        print(tag, string.format("scale %.3f", r))
        screen("chatArea", chat.area)
        screen("ChatFrame1", ChatFrame1, art(ChatFrame1) .. " " .. tab(ChatFrame1))
        screen("ChatFrame2", ChatFrame2, art(ChatFrame2) .. " " .. tab(ChatFrame2))
        screen("ChatFrame3", ChatFrame3, art(ChatFrame3) .. " " .. tab(ChatFrame3))
        screen("editBox", ChatFrame1.editBox)
        -- the head: Blizzard's buttons at the tab row's right end, each
        -- with its glyph and its own art's alpha, the column's art gone
        local hairline = "-"
        for _, g in ipairs({ chat.head:GetRegions() }) do
            if g.h == 1 then hairline = "1px" end
        end
        screen("head", chat.head, "column art=" .. tostring(ChatFrame1ButtonFrameBackground.shown) .. " hairline=" .. hairline)
        screen("  cog", chat.cog, string.format("glyph=%s lit=%s strata=%s level=%s over the chat=%s regions=%d",
            chat.cog.glyph and chat.cog.glyph.texture:match("[^\\]+$") or "-",
            tostring(chat.cog.highlightLocked), tostring(chat.cog.strata), tostring(chat.cog.level),
            tostring(chat.cog.level > ChatFrame1:GetFrameLevel()), select("#", chat.cog:GetRegions())))
        screen("  drawer", chat.drawer, string.format("shown=%s strata=%s level=%s regions=%d", tostring(chat.drawer.shown),
            tostring(chat.drawer.strata), tostring(chat.drawer.level), select("#", chat.drawer:GetRegions())))
        for _, n in ipairs({ "ChatFrameMenuButton", "QuickJoinToastButton", "ChatFrameChannelButton",
            "MedalUIChatLogButton", "ChatFrameToggleVoiceDeafenButton", "ChatFrameToggleVoiceMuteButton" }) do
            local b = _G[n]
            local g, own = b.medaluiGlyph, {}
            for _, t in ipairs({ b:GetNormalTexture(), b:GetPushedTexture(), b.Icon, b.FriendsButton }) do
                table.insert(own, string.format("%g", t:GetAlpha()))
            end
            if b.shown then
                -- the glyph's middle: in line with the others' (the toast's held
                -- in its slot, wherever Blizzard's stack leaves the button)
                local gr = g and resolve(g)
                screen("  " .. n, b, string.format("glyph=%s %s art=%s drawer=%s glyph@%s",
                    g and g.texture:match("[^\\]+$") or "-", g and string.format("%.1fx%.1f", g.w, g.h) or "",
                    table.concat(own, ","), tostring(b.parent == chat.drawer),
                    gr and string.format("%.1f,%.1f", (gr[1] + gr[3]) / 2, (gr[2] + gr[4]) / 2) or "-"))
            else
                print("  " .. n, "hidden")
            end
        end
        screen("  alerts", ChatAlertFrame, "moves=" .. ChatAlertFrame.moves)
        local d, first = resolve(GENERAL_CHAT_DOCK), resolve(chat.cog)
        local ys = {}
        for i = 1, GENERAL_CHAT_DOCK:GetNumPoints() do
            local point, _, _, _, y = GENERAL_CHAT_DOCK:GetPoint(i)
            ys[point] = y
        end
        screen("  dock", GENERAL_CHAT_DOCK, string.format("clear of the cog=%.1f fitted=%d clamp=%s y=%s/%s",
            first[1] - d[3], tabsFitted, table.concat({ ChatFrame1:GetClampRectInsets() }, ","),
            tostring(ys.BOTTOMLEFT), tostring(ys.BOTTOMRIGHT)))
        local dv = resolve(chat.divider)
        print("  divider", string.format("%.1f high, %.1f clear of the dock, %.1f before the cog, foot %.1f over the hairline",
            dv[4] - dv[2], dv[1] - d[3], first[1] - dv[3], resolve(chat.head)[4] - dv[4]))
        print("  friend count", string.format("alpha=%g", QuickJoinToastButton.FriendCount:GetAlpha()))
    end
    if not chat then
        print("chat none")
        screen("ChatFrame1", ChatFrame1, art(ChatFrame1) .. " " .. tab(ChatFrame1))
    else
        local b = chat.box
        screen("chatBox", b, string.format("strata=%s dress=%s rule=%s", tostring(b.strata),
            tostring(chat.dress:IsShown()), resolve(b)[4] - resolve(chat.dress.rule)[4]))
        screen("chatPanel", chat.panel)
        chatState("chat")
        -- the cog opens the drawer
        chat.cog.scripts.OnClick(chat.cog)
        chatState("chat drawer")
        -- Blizzard's passes: its saved layout puts the frame back, a fade
        -- shows the background, the edit box takes focus, the tab changes
        ChatFrame1:ClearAllPoints()
        ChatFrame1:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32, 95)
        ChatFrame1Background:Show()
        ChatFrame1.ResizeButton:Show()
        ChatFrame1.editBox.focusLeft:SetShown(true)
        ChatAlertFrame:ClearAllPoints()
        alertAnchor()
        QuickJoinToastButton:ClearAllPoints()
        toastAnchor()
        ChatFrame1:SetClampRectInsets(-35, 35, 38, -50)
        dockAnchor()
        ChatFrameMenuButton:ClearAllPoints()
        ChatFrameMenuButton:SetPoint("BOTTOM", ChatFrame1.buttonFrame, "BOTTOM")
        ChatFrameChannelButton:SetNormalAtlas("voicechat-channellist-icon-headphone-on")
        ChatFrame1ButtonFrameBackground:Show()
        selectedChat = ChatFrame2
        FCFTab_UpdateColors(ChatFrame1Tab, false)
        FCFTab_UpdateColors(ChatFrame2Tab, true)
        chatState("chat after blizzard")
        -- the combat log torn off, the third window docked
        FCF_UnDockFrame(ChatFrame2)
        FCF_DockFrame(ChatFrame3)
        chatState("chat redocked")
        -- voice on: its two toggles join the head, keeping their own art
        ChatFrameToggleVoiceDeafenButton:Show()
        ChatFrameToggleVoiceMuteButton:Show()
        chatState("chat voice")
        ChatFrameToggleVoiceDeafenButton:Hide()
        ChatFrameToggleVoiceMuteButton:Hide()
        chatState("chat voice off")
        screen("ChatFrame2EditBox", ChatFrame2.editBox)
        -- the box's backing: only while it is typed in
        local function lit(box) return tostring(box.medalui and box.medalui[1].shown) end
        local b1 = ChatFrame1.editBox
        local rest = lit(b1)
        b1:SetFocus()
        local typing = lit(b1)
        b1:ClearFocus()
        print("editBox backing", "rest=" .. rest, "typing=" .. typing, "after=" .. lit(b1))
        -- (2026-11-26) its rim the dark gold as themed (a class's colour under
        -- the theme pass), never a copy of its numbers
        do
            local c, d = b1.medalui[1].color, ns.gold.dark
            print("editBox rim", string.format("%.3f,%.3f,%.3f", c[1], c[2], c[3]), "themed="
                .. tostring(c[1] == d[1] and c[2] == d[2] and c[3] == d[3]))
        end
        -- typed in, then a click elsewhere: the text stays, and so does the
        -- box over the buffs (its text lay over them), its border dimmed
        b1:SetFocus()
        b1:SetText("teeext")
        b1.scripts.OnTextChanged(b1, true)
        b1:ClearFocus()
        local held, border = lit(b1), tostring(b1.medalui[1].alpha)
        b1:SetText("")
        b1.scripts.OnTextChanged(b1, false)
        print("editBox left with text", "backing=" .. held, "border=" .. border, "cleared=" .. lit(b1))
        -- Immersion Mode: bare when idle, the box on use; each line on a
        -- band that follows the line's own alpha, as much as the box is not
        do
            local drawerWas = chat.drawer.shown
            if drawerWas then chat.cog.scripts.OnClick(chat.cog) end
            local function fire(e)
                for _, h in ipairs(events[e] or {}) do h.scripts.OnEvent(h, e) end
            end
            local watch, chrome = ns.chatBareWatch, ns.chatChrome
            local function step(sec)
                for _ = 1, math.floor(sec * 10 + 0.5) do
                    watch.scripts.OnUpdate(watch, 0.1)
                    if chrome.driver.shown then chrome.driver.scripts.OnUpdate(chrome.driver, 0.1) end
                end
            end
            local function bare(tag)
                local shown, alphas = 0, {}
                for _, line in ipairs(ChatFrame1.visibleLines) do
                    local band = ns.chatBands[line]
                    if band and band.shown then
                        shown = shown + 1
                        table.insert(alphas, string.format("%.2f", band:GetAlpha()))
                    end
                end
                local band = ns.chatBands[ChatFrame1.visibleLines[1]]
                local ink = band and band.parts and band.parts[1].vertex
                print("chat bare " .. tag, string.format("box=%.2f tab1=%.2f tab3=%.2f bar=%.2f undocked tab2=%.2f",
                    chat.box:GetAlpha(), ChatFrame1Tab:GetAlpha(), ChatFrame3Tab:GetAlpha(),
                    ChatFrame1.ScrollBar:GetAlpha(), ChatFrame2Tab:GetAlpha()),
                    "bands=" .. shown .. (#alphas > 0 and " @" .. table.concat(alphas, ",") or ""),
                    ink and string.format("pill ink %.2f", ink[4]) or "",
                    "frame2 bands=" .. tostring(ns.chatBands[ChatFrame2.visibleLines[1]] ~= nil),
                    string.format("well=%s@%.2f", tostring(chat.well:IsVisible()), (function()
                        local x, f = 1, chat.well
                        while f do x = x * (f.alpha or 1); f = f.parent end
                        return x
                    end)()))
            end
            -- the medallion's corner: from the box's edge to the edit box,
            -- its rule meeting the trim at the edge, beside the box (not in it)
            local w = chat.well
            print("chat bare well", string.format("%.1f..%.1f (box %.1f, edit %.1f), top %.1f, rule %.1f..%.1f",
                w:GetLeft(), w:GetRight(), chat.box:GetLeft(), chat.edit:GetLeft(), w:GetTop(),
                w.rule:GetLeft(), w.rule:GetRight()), "in the box=" .. tostring(w:GetParent() == chat.box))
            chat.box:Hide()
            local hidden = tostring(w:IsShown())
            chat.box:Show()
            print("chat bare well with the box", "hidden=" .. hidden, "shown=" .. tostring(w:IsShown()))
            mouseOver = false
            bare("off")
            step(6)
            bare("off, idle 6s")
            ns.SetOption("chatImmersion", true)
            bare("on")
            step(3.5)
            bare("idle 3.5s")
            step(0.8)
            bare("idle 4.3s")
            step(0.5)
            bare("idle 4.8s")
            -- Blizzard's tab fade and its own tab update write past us
            ChatFrame1Tab:SetAlpha(1)
            ChatFrame1.ScrollBar:SetAlpha(1)
            FCFTab_UpdateAlpha(ChatFrame3)
            print("chat bare tab write", string.format("tab1=%.2f tab3=%.2f", ChatFrame1Tab:GetAlpha(), ChatFrame3Tab:GetAlpha()),
                -- the scroll bar held at once, not at the next look
                string.format("bar at once=%.2f", ChatFrame1.ScrollBar:GetAlpha()))
            step(0.1)
            bare("tab written, a tick on")
            -- the pointer over the box, Blizzard fading its bar out each
            -- frame: the bar stays shown, no flicker between looks
            do
                mouseOver = true
                step(0.3)
                local seen = {}
                for _, x in ipairs({ 0.9, 0.6, 0.3, 0 }) do
                    ChatFrame1.ScrollBar:SetAlpha(x)
                    ChatFrame1.buttonFrame:SetAlpha(x)
                    table.insert(seen, string.format("%.2f/%.2f", ChatFrame1.ScrollBar:GetAlpha(),
                        ChatFrame1.buttonFrame:GetAlpha()))
                end
                print("chat bare hover, blizzard fading", "box=" .. string.format("%.2f", chat.box:GetAlpha()),
                    "bar/buttons=" .. table.concat(seen, " "))
                mouseOver = false
                step(6)
            end
            -- a line fading out (Blizzard's chat fade): its band with it
            ChatFrame1.visibleLines[2]:SetAlpha(0.5)
            ChatFrame1.visibleLines[4]:Hide()
            step(0.1)
            bare("lines fading")
            ChatFrame1.visibleLines[2]:SetAlpha(1)
            ChatFrame1.visibleLines[4]:Show()
            -- laid out again with fewer lines (RefreshLayout: the pool
            -- released, hidden, the top line left out): no band over nothing
            ;(function()
                local gone = ChatFrame1.visibleLines[4]
                local function all()
                    local n = 0
                    for _, band in pairs(ns.chatBands) do
                        if band.frame == ChatFrame1 and band.shown then n = n + 1 end
                    end
                    return n
                end
                step(0.1)
                print("chat bare relaid before", "frame1 bands shown=" .. all())
                gone:Hide()
                ChatFrame1.visibleLines[4] = nil
                step(0.1)
                print("chat bare relaid fewer", "frame1 bands shown=" .. all(),
                    "gone's band=" .. tostring(ns.chatBands[gone] and ns.chatBands[gone].shown))
                ChatFrame1.visibleLines[4] = gone
                gone:Show()
                step(0.1)
                print("chat bare relaid back", "frame1 bands shown=" .. all())
                -- a wrapped message pushes the top lines past the window's
                -- top, where Blizzard's container clips them: their bands too
                local band = ns.chatBands[ChatFrame1.visibleLines[1]]
                local clip = band.parent
                local tl, br = clip.points.TOPLEFT, clip.points.BOTTOMRIGHT
                print("chat bare clipped", "on the window=" .. tostring(clip == ChatFrame1),
                    "clips=" .. tostring(clip.clipsChildren), "parent=" .. tostring(clip.parent == ChatFrame1),
                    "top=" .. tostring(tl and tl[1] == ChatFrame1 and tl[2] .. "@" .. tl[3] .. "," .. tl[4]),
                    "bottom=" .. tostring(br and br[1] == ChatFrame1 and br[2] .. "@" .. br[3] .. "," .. br[4]),
                    "level=" .. tostring(clip.level) .. " window=" .. tostring(ChatFrame1.level))
            end)()
            -- (2026-11-25, chat-A) the pills: rounded (7 parts), as wide as
            -- their words and the padding, under the lines; a secret line's
            -- the window's, its measure never tested
            do
                local line = ChatFrame1.visibleLines[1]
                local band = ns.chatBands[line]
                local wasText, wasWidth = line.text, line.w
                line.text, line.w = "Ilrana waves.", 400            -- 13 letters: 91 wide
                step(0.1)
                local tl = band.points.TOPLEFT
                print("chat bare pill", "parts=" .. #band.parts, "w=" .. tostring(band.w),
                    "words=" .. tostring(line:GetStringWidth()), "window=" .. tostring(line:GetWidth()),
                    "at=" .. tostring(tl and tl[3] .. "," .. tl[4]), "level=" .. tostring(band.level)
                    .. " clip=" .. tostring(band.parent.level))
                local was, wasW = issecretvalue, line.GetStringWidth
                issecretvalue = function(v) return v == 77777 end
                line.GetStringWidth = function() return 77777 end
                step(0.1)
                print("chat bare pill secret", "w=" .. tostring(band.w), "window=" .. tostring(line:GetWidth()))
                -- (2026-11-27, a 264x error on Retail) the line's own width
                -- secret too: the chat window's, never added to
                local hidden, wasGW = secret(), line.GetWidth
                issecretvalue = function(v) return v == 77777 or v == hidden end
                line.GetWidth = function() return hidden end
                local ok, err = pcall(step, 0.1)
                print("chat bare pill width secret", "ok=" .. tostring(ok), err and tostring(err):match("[^:]+$") or "",
                    "w=" .. tostring(band.w), "chat window=" .. tostring(ChatFrame1:GetWidth()))
                line.GetWidth = wasGW
                issecretvalue, line.GetStringWidth = was, wasW
                line.text = string.rep("a long message ", 40)      -- wider than the window: wrapped
                step(0.1)
                print("chat bare pill wrapped", "w=" .. tostring(band.w))
                -- (2026-11-30, the user's: dark blocks at the chat's left) a
                -- line with no words has no pill; words again, it is back
                line.text = ""
                step(0.1)
                print("chat bare pill no words", "shown=" .. tostring(band.shown), "w=" .. tostring(band.w))
                line.text = "Ilrana waves."
                step(0.1)
                print("chat bare pill words again", "shown=" .. tostring(band.shown), "w=" .. tostring(band.w))
                line.text, line.w = wasText, wasWidth
                step(0.1)
            end
            -- (2026-11-25, the user's: the top entries fade out sooner) a
            -- line's time shortens with its height: the bottom's Blizzard's
            -- 120s, the top's 15s (here 0, 14, 28, 42 of 56: 120s, 93.75s,
            -- 67.5s, 41.25s), then Blizzard's 3s fade; Blizzard's own
            -- alpha, written again, kept under it; no stamp, left alone
            do
                local f = ChatFrame1
                local saved = { f.GetFading, f.GetTimeVisible, f.GetFadeDuration, f.GetBottom, f.GetTop }
                f.GetFading = function() return true end
                f.GetTimeVisible = function() return 120 end
                f.GetFadeDuration = function() return 3 end
                f.GetBottom = function() return 0 end
                f.GetTop = function() return 56 end
                local ages = { 100, 92, 69, 42.25 }
                local lineBottoms, lineTops = {}, {}
                for i, line in ipairs(f.visibleLines) do
                    lineBottoms[i], lineTops[i] = line.GetBottom, line.GetTop
                    local y = (i - 1) * 14
                    line.GetBottom = function() return y end
                    line.GetTop = function() return y + 14 end
                    line.messageInfo = { timestamp = GetTime() - ages[i] }
                end
                local function alphas(tag)
                    local o = {}
                    for i, line in ipairs(f.visibleLines) do
                        local band = ns.chatBands[line]
                        table.insert(o, string.format("%g:%.2f/%.2f", ages[i], line:GetAlpha(), band and band:GetAlpha() or -1))
                    end
                    print("chat bare sooner " .. tag, table.concat(o, " "))
                end
                step(0.1)
                alphas("ages")
                f.visibleLines[4]:SetAlpha(1)                   -- Blizzard's write: ours laid over it
                alphas("blizzard writes")
                -- (2026-11-25) bare, the lines unclipped at the top; the top
                -- line pushed past it (wrapped below it): whole, gone in 1.5s
                local high = f.visibleLines[4]
                local wasTop = high.GetTop
                high.GetTop = function() return 70 end
                step(0.1)
                alphas("pushed past the top")
                now = now + 0.75
                step(0.1)
                alphas("0.75s past")
                now = now + 1
                step(0.1)
                alphas("1.75s past")
                print("chat bare spill", "container clips=" .. tostring(f.FontStringContainer.clipsChildren),
                    "bands' clip clips=" .. tostring(ns.chatBands[high].parent.clipsChildren))
                high.GetTop = wasTop
                -- (2026-11-27, a 1420x error on Retail) a line holding a secret
                -- message has its place secret: left alone, as a secret stamp
                -- is, never compared (the client refuses); bare again so Spill
                -- reads the places too
                do
                    local wasIs, wasB = issecretvalue, high.GetBottom
                    local hidden = secret()
                    issecretvalue = function(v) return v == hidden or (wasIs ~= nil and wasIs(v)) end
                    high.GetTop = function() return hidden end
                    high.GetBottom = function() return hidden end
                    local ok, err = pcall(step, 0.1)
                    print("chat bare secret place", "ok=" .. tostring(ok), err and tostring(err):match("[^:]+$") or "")
                    alphas("secret place")
                    high.GetTop, high.GetBottom, issecretvalue = wasTop, wasB, wasIs
                end
                for _, line in ipairs(f.visibleLines) do line.messageInfo = nil end
                step(0.1)
                alphas("no stamps")
                for i, line in ipairs(f.visibleLines) do line.GetBottom, line.GetTop = lineBottoms[i], lineTops[i] end
                f.GetFading, f.GetTimeVisible, f.GetFadeDuration, f.GetBottom, f.GetTop = unpack(saved)
            end
            ns.SetOption("chatBands", 0.8)
            step(0.1)
            bare("bands 80%")
            ns.SetOption("chatBands", 0.45)
            -- what brings the box: each, alone, from bare
            local function brings(tag, on, off)
                on()
                step(0.1)
                local mid = chat.box:GetAlpha()
                step(0.2)
                bare(tag .. string.format(" (%.2f a tick in)", mid))
                off()
                step(3.5)
                local held = chat.box:GetAlpha()
                step(1.5)
                print("chat bare after " .. tag, string.format("held 3.5s=%.2f, gone 5s=%.2f", held, chat.box:GetAlpha()))
            end
            brings("mouse on the box", function() mouseOver = chat.box end, function() mouseOver = false end)
            brings("mouse on the lines", function() mouseOver = ChatFrame1 end, function() mouseOver = false end)
            brings("typing", function() ChatFrame1.editBox:SetFocus() end, function() ChatFrame1.editBox:ClearFocus() end)
            brings("scrolled up", function() ChatFrame3.scrolledUp = true end, function() ChatFrame3.scrolledUp = nil end)
            brings("drawer open", function() chat.cog.scripts.OnClick(chat.cog) end,
                function() chat.cog.scripts.OnClick(chat.cog) end)
            -- something standing on the box: a window docked above it, the
            -- tracker's full view over it (not one faded to nothing)
            print("chat bare stood before", tostring(ns.chat.Stood()))
            brings("tracker over it", function() ns.chat.Reach(true, 1) end, function() ns.chat.Reach(false) end)
            ns.chat.Reach(true, 0)
            step(0.3)
            bare("tracker faded to nothing")
            ns.chat.Reach(false)
            brings("npc window", function() ns.chat.Hold(true) end, function() ns.chat.Hold(false) end)
            brings("lfg window", function() ns.chat.Hold(true, "lfg") end, function() ns.chat.Hold(false, "lfg") end)
            -- two at once: shown till the last goes
            ns.chat.Hold(true)
            ns.chat.Hold(true, "lfg")
            ns.chat.Hold(false)
            step(5)
            bare("npc gone, lfg still up")
            ns.chat.Hold(false, "lfg")
            step(5)
            inCombat = true
            fire("PLAYER_REGEN_DISABLED")
            step(0.3)
            bare("combat, unticked")
            inCombat = false
            fire("PLAYER_REGEN_ENABLED")
            ns.SetOption("chatBareCombat", true)
            brings("combat, ticked", function() inCombat = true; fire("PLAYER_REGEN_DISABLED") end,
                function() inCombat = false; fire("PLAYER_REGEN_ENABLED") end)
            ns.SetOption("chatBareCombat", false)
            ns.SetOption("chatBareDelay", 1)
            brings("delay 1s", function() mouseOver = chat.box end, function() mouseOver = false end)
            ns.SetOption("chatBareDelay", 4)
            -- the medallions' corners (strips/corners.lua): their boxes go
            -- with the chrome, their glyphs chatBareDelay later; the pointer
            -- near a corner brings its glyphs back, not its boxes
            do
                local C, D, side = ns.corners, ns.stripDrawers, ns.side
                local function tick(sec)
                    for _ = 1, math.floor(sec * 10 + 0.5) do
                        watch.scripts.OnUpdate(watch, 0.1)
                        if chrome.driver.shown then chrome.driver.scripts.OnUpdate(chrome.driver, 0.1) end
                        C.watch.scripts.OnUpdate(C.watch, 0.1)
                        for _, k in ipairs({ -1, 1 }) do
                            local f = C[k].fader
                            if f.driver.shown then f.driver.scripts.OnUpdate(f.driver, 0.1) end
                        end
                    end
                end
                local function corner(tag)
                    local l, r = C[-1], C[1]
                    local lit, unlit
                    for _, v in ipairs(side.views or {}) do
                        if v.tab then
                            if v.tab.mark:IsShown() then lit = lit or v.tab else unlit = unlit or v.tab end
                        end
                    end
                    local function tab(t)
                        return t and string.format("%.2f/%.2f", t.edge:GetAlpha(), t.glyph:GetAlpha()) or "-"
                    end
                    print("corners " .. tag, string.format("left box=%.2f show=%.2f well=%.2f key=%.2f/%.2f",
                        l.box, l.show, chat.well:GetAlpha(), D[-1].key.frame:GetAlpha(), D[-1].key.tex:GetAlpha()),
                        string.format("right box=%.2f show=%.2f well=%.2f key=%.2f/%.2f", r.box, r.show,
                            side.well and side.well:GetAlpha() or -1, D[1].key.frame:GetAlpha(), D[1].key.tex:GetAlpha()),
                        "tabs lit " .. tab(lit) .. " unlit " .. tab(unlit),
                        "closed=" .. tostring(side.Closed and side.Closed()))
                end
                mouseOver = chat.box
                tick(0.5)
                corner("in use")
                mouseOver = false
                tick(4.5)
                corner("box fading")
                tick(1)
                corner("bare, glyphs held")
                tick(3.5)
                corner("bare 9s")
                tick(1)
                corner("bare 10s, glyphs gone")
                mouseOver = D[-1].key
                tick(0.3)
                corner("pointer on the left chevron")
                mouseOver = side.row
                tick(0.3)
                corner("pointer on the tabs")
                mouseOver = false
                tick(3.5)
                corner("pointer gone 3.5s")
                tick(1.2)
                corner("pointer gone 4.7s")
                -- the side panel closed to its tabs: the backpack's corner
                -- goes with the chat's chrome, as the character's
                local lit
                for _, v in ipairs(side.views) do
                    if v.tab and v.tab.mark:IsShown() then lit = v.tab end
                end
                lit.scripts.OnClick(lit)
                tick(0.3)
                corner("panel closed")
                tick(5)
                corner("panel closed, 5.3s")
                -- a drawer open holds its corner's glyphs (the right one has
                -- no cells here: no drawer)
                D[-1].Set(true, true)
                tick(0.3)
                corner("left drawer open, open=" .. tostring(D[-1].open))
                D[-1].Set(false, true)
                tick(5)
                corner("left drawer shut 5s")
                lit.scripts.OnClick(lit)
                tick(0.3)
                corner("panel open again")
                ns.SetOption("chatImmersion", false)
                tick(0.3)
                corner("immersion off")
                ns.SetOption("chatImmersion", true)
                tick(10)
            end
            ns.SetOption("chatImmersion", false)
            bare("turned off")
            step(6)
            bare("off again, idle 6s")
            -- the drawer as the passes after expect it
            if drawerWas then chat.cog.scripts.OnClick(chat.cog) end
        end
        local temp = FCF_OpenTemporaryWindow()
        print("whisper", art(temp), tab(temp))
        -- the arrow keys move the cursor in every box, Alt or not
        print("chat arrows", "alt only: ChatFrame1=" .. tostring(ChatFrame1.editBox.altArrows),
            "ChatFrame2 (undocked)=" .. tostring(ChatFrame2.editBox.altArrows),
            "whisper=" .. tostring(temp.editBox.altArrows))
        -- a channel's tag is its number alone; a notice keeps its name, a
        -- secret line and anything else pass as they came
        local lines = {
            "|Hchannel:channel:1|h[1. General - Elwynn Forest]|h |Hplayer:Bob|h[Bob]|h: hi",
            "12:01 |Hchannel:channel:2|h[2. Trade - City]|h |Hplayer:Ann|h[Ann]|h: WTS [1. ore]",
            "|Hchannel:channel:14|h[14. MyChannel]|h |Hplayer:Kim|h[Kim]|h: yo",
            "Joined Channel: |Hchannel:CHANNEL:1|h[1. General - Elwynn Forest]|h",
            "|Hplayer:Bob|h[Bob]|h whispers: [1. not a tag]",
        }
        for _, frame in ipairs({ ChatFrame1, temp }) do
            frame.said = {}
            for _, line in ipairs(lines) do frame:AddMessage(line, 1, 1, 1) end
            -- the game's secret is a string to type(): never matched (only
            -- where the client has secrets: the Classic world has none)
            if issecretvalue then
                local plain = type
                type = function(v) if isSecret(v) then return "string" end return plain(v) end
                frame:AddMessage(secret())
                type = plain
            end
            frame:AddMessage(nil)
            for i, line in ipairs(frame.said) do
                print("chat tag " .. frame:GetName() .. " " .. i,
                    isSecret(line.text) and "<secret>" or tostring(line.text), "args=" .. line.n .. " r=" .. tostring(line.r))
            end
        end
        -- a speaker's name: their class's colour, their level before it
        local function hear(e, ...) for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end end
        -- a secret only where the client has them (the Classic world: nothing)
        local function hush() if issecretvalue then return secret() end end
        chatSenders[101], guidInfo["G-Bob"] = "G-Bob", { "WARRIOR", 42 }
        chatSenders[102] = hush()
        chatSenders[103], guidInfo["G-Kim"] = "G-Kim", { "MAGE", nil }
        chatSenders[104], guidInfo["G-Lu"] = "G-Lu", { hush(), hush() }
        harnessGuild = { { "Ann-MedalUI", 17 }, { "Lu-MedalUI", 0 }, { "Bob-MedalUI", 40 } }
        hear("GUILD_ROSTER_UPDATE")
        harnessWho = { { fullName = "Kim-Other", level = 33 }, { fullName = hush(), level = 9 },
            { fullName = "Pip", level = hush() } }
        hear("WHO_LIST_UPDATE")
        -- a nameplate whose name is secret: not kept
        local fullName = UnitFullName
        UnitFullName = function() return hush(), nil end
        hear("NAME_PLATE_UNIT_ADDED", "player")
        UnitFullName = function() return "Pip", hush() end
        hear("NAME_PLATE_UNIT_ADDED", "player")
        UnitFullName = fullName
        local kept, secrets = {}, 0
        for k, v in pairs(ns.chatLevels) do
            if isSecret(k) then secrets = secrets + 1 else table.insert(kept, k .. "=" .. v) end
        end
        table.sort(kept)
        print("chat names seen", table.concat(kept, " "), "secret keys=" .. secrets)
        harnessFriends = { { name = "Zed", level = 5 } }
        hear("FRIENDLIST_UPDATE")
        local names = {
            "|Hplayer:Bob-MedalUI:101:CHANNEL:1|h[|cffaabbccBob|r]|h: hi",
            "|Hplayer:Eve-MedalUI:102:SAY|h[Eve]|h says: secret sender",
            "|Hplayer:Ann|h[Ann]|h has come online.",
            "|Hplayer:Kim-Other:103:YELL|h[Kim-Other]|h yells: from afar",
            "|Hplayer:Lu-MedalUI:104:GUILD|h[Lu]|h: secret class",
            "|Hplayer:Zed:105:WHISPER|h[Zed]|h whispers: no sender",
            "|Hplayer:Ahrymx-MedalUI:106:SAY|h[Ahrymx]|h says: me",
            "|HBNplayer:Kay:1:107|h[Kay]|h: battle.net",
        }
        local function names_(tag)
            ChatFrame1.said = {}
            for _, line in ipairs(names) do ChatFrame1:AddMessage(line, 1, 1, 1) end
            for i, line in ipairs(ChatFrame1.said) do print("chat name " .. tag .. " " .. i, tostring(line.text)) end
        end
        names_("on")
        hear("PLAYER_LEVEL_UP", 31)
        -- (2026-12-02, the user's) the guild's roster naming you at a level
        -- it last heard: your own line is as you are now
        do
            local was = harnessGuild
            harnessGuild = { { "Ahrymx-MedalUI", 20 } }
            hear("GUILD_ROSTER_UPDATE")
            ChatFrame1.said = {}
            ChatFrame1:AddMessage(names[7], 1, 1, 1)
            print("chat name yours, the roster behind", tostring(ChatFrame1.said[1].text),
                "kept=" .. tostring(ns.chatLevels.Ahrymx), "you=" .. tostring(UnitLevel("player")))
            -- the link's realm spelt otherwise; a name not yours, by GUID
            local guidWas = UnitGUID
            UnitGUID = function(u) return u == "player" and "G-Me" or nil end
            chatSenders[108], guidInfo["G-Me"] = "G-Me", { "SHAMAN", nil }
            for _, line in ipairs({ "|Hplayer:Ahrymx-Medal UI:106:SAY|h[Ahrymx]|h says: realm spelt apart",
                "|Hplayer:Ahry Medalluin-MedalUI:108:GUILD|h[Ahry Medalluin]|h: by GUID",
                "|Hplayer:Ahrymx-ElseWhere:106:SAY|h[Ahrymx]|h says: another realm's" }) do
                ChatFrame1.said = {}
                ChatFrame1:AddMessage(line, 1, 1, 1)
                print("chat name yours, spelt", tostring(ChatFrame1.said[1].text))
            end
            UnitGUID, chatSenders[108], guidInfo["G-Me"] = guidWas, nil, nil
            harnessGuild = was
        end
        -- (2026-12-04, the user's: a party leader of 58 named 55) the roster
        -- behind a level seen: it stays; a speaker the game sees, as now
        do
            local was, exists, lvl, token = harnessGuild, UnitExists, UnitLevel, UnitTokenFromGUID
            ns.chatLevels.Aowyn = 58
            harnessGuild = { { "Aowyn-MedalUI", 55 } }
            hear("GUILD_ROSTER_UPDATE")
            print("chat level kept over the roster's", tostring(ns.chatLevels.Aowyn))
            chatSenders[109], guidInfo["G-Aow"] = "G-Aow", { "DRUID", nil }
            UnitTokenFromGUID = function(g) return g == "G-Aow" and "party1" or nil end
            UnitLevel = function(u) if u == "party1" then return 59 end return lvl(u) end
            ChatFrame1.said = {}
            ChatFrame1:AddMessage("|Hplayer:Aowyn-MedalUI:109:PARTY|h[Aowyn]|h: Heyo", 1, 1, 1)
            print("chat name in the party, as now", tostring(ChatFrame1.said[1].text), "kept=" .. tostring(ns.chatLevels.Aowyn))
            UnitTokenFromGUID, UnitLevel, UnitExists = token, lvl, exists
            chatSenders[109], guidInfo["G-Aow"], ns.chatLevels.Aowyn = nil, nil, nil
            harnessGuild = was
        end
        -- (2026-12-06, the user's: guild members' levels not updating) the
        -- roster asked for on a guild line, not again within the half
        -- minute; /who's one-line answer read for its level
        do
            local inGuild, gi, asks, clock = IsInGuild, C_GuildInfo, 0, now
            IsInGuild = function() return true end
            C_GuildInfo = { GuildRoster = function() asks = asks + 1 end }
            hear("CHAT_MSG_GUILD", "ding 50", "Meister-MedalUI")
            hear("CHAT_MSG_GUILD", "gz", "Caera-MedalUI")
            local first = asks
            now = now + 31
            hear("CHAT_MSG_OFFICER", "later", "Caera-MedalUI")
            print("chat roster asked", "first=" .. first, "after a half minute=" .. asks)
            IsInGuild = function() return false end
            now = now + 31
            hear("CHAT_MSG_GUILD", "no guild", "Caera-MedalUI")
            print("chat roster not in a guild", "asks=" .. asks)
            IsInGuild, C_GuildInfo, now = inGuild, gi, clock
            local wl, wg = WHO_LIST_FORMAT, WHO_LIST_GUILD_FORMAT
            WHO_LIST_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s - %s"
            WHO_LIST_GUILD_FORMAT = "|Hplayer:%s|h[%s]|h: Level %d %s %s <%s> - %s"
            ns.chatLevels.Meister = 45
            hear("CHAT_MSG_SYSTEM", "|Hplayer:Meister-MedalUI|h[Meister]|h: Level 50 Gnome Mage <Order of Theramore> - Stormwind City")
            hear("CHAT_MSG_SYSTEM", "|Hplayer:Solo-Other|h[Solo-Other]|h: Level 12 Orc Rogue - Durotar")
            hear("CHAT_MSG_SYSTEM", "Meister has come online.")
            print("chat /who line", "Meister=" .. tostring(ns.chatLevels.Meister),
                "Solo-Other=" .. tostring(ns.chatLevels["Solo-Other"]))
            ns.chatLevels.Meister, ns.chatLevels["Solo-Other"] = nil, nil
            WHO_LIST_FORMAT, WHO_LIST_GUILD_FORMAT = wl, wg
            -- the roster spells the realm apart from the chat's links (yours
            -- and another's): its levels reach their lines
            local was = harnessGuild
            ns.chatLevels.Elaine = 41
            harnessGuild = { { "Elaine-Medal UI", 45 }, { "Faye-Living Flame", 30 } }
            hear("GUILD_ROSTER_UPDATE")
            ChatFrame1.said = {}
            ChatFrame1:AddMessage("|Hplayer:Elaine-MedalUI:110:GUILD|h[Elaine]|h: beyond me", 1, 1, 1)
            ChatFrame1:AddMessage("|Hplayer:Faye-LivingFlame:111:GUILD|h[Faye-LivingFlame]|h: all good", 1, 1, 1)
            print("chat roster realm spelt apart", tostring(ChatFrame1.said[1].text), tostring(ChatFrame1.said[2].text))
            ns.chatLevels.Elaine, ns.chatLevels["Faye-LivingFlame"] = nil, nil
            harnessGuild = was
        end
        ns.SetOption("chatLevels", false)
        names_("no levels")
        ns.SetOption("chatLevels", true)
        ns.SetOption("chatClassColors", false)
        names_("no colours")
        ns.SetOption("chatClassColors", true)
        -- docked again: wrapped once, not once more
        local wrapped = ChatFrame2.AddMessage
        FCF_DockFrame(ChatFrame2)
        print("chat tag redocked", "same=" .. tostring(ChatFrame2.AddMessage == wrapped))
        FCF_UnDockFrame(ChatFrame2)
        print("undocked clamp", table.concat({ ChatFrame2:GetClampRectInsets() }, ","),
            "docked", table.concat({ temp:GetClampRectInsets() }, ","))
        -- the console at a 1080-high UI: Blizzard's pieces need less room
        ns.console:SetScale(1)
        chatState("chat rescaled")
        chat.cog.scripts.OnClick(chat.cog)
        chatState("chat drawer shut")
        chat.cog.scripts.OnEnter(chat.cog)
        print("chat cog tip", tipSpec())

        -- the log: the drawer's button opens a detached box of the chosen
        -- window's lines, as plain text in a read-only edit box
        local logButton = chat.log
        logButton.scripts.OnEnter(logButton)
        print("chat log button", "tip=" .. tipSpec(), "in the drawer=" .. tostring(logButton.parent == chat.drawer))
        local log = ns.chatLog
        local lw, lbox = log.window, log.box
        local scroll = lbox:GetParent():GetParent()
        local function logState(tag)
            local lines = {}
            for l in ((lbox.text or "") .. "\n"):gmatch("(.-)\n") do table.insert(lines, l) end
            local band = {}
            for _, r in ipairs({ log.W.Current().band:GetRegions() }) do
                if r.text then table.insert(band, r.text) end
            end
            print("chat log " .. tag, "shown=" .. tostring(lw:IsShown()), "lines=" .. #lines,
                "last=" .. tostring(lines[#lines]), "band=" .. table.concat(band, " | "),
                string.format("scroll=%.0f/%.0f", scroll:GetVerticalScroll(), scroll:GetVerticalScrollRange()),
                string.format("text width=%.0f of %.0f", resolve(lbox)[3] - resolve(lbox)[1], lw.w),
                string.format("box height=%.0f", lbox.h))
        end
        logButton.scripts.OnClick(logButton, "LeftButton")
        lw.scripts.OnUpdate(lw, 0.01)
        local at, rel, rp, x, y = lw:GetPoint()
        print("chat log place", string.format("%s %s %+.0f,%+.0f", at, rp, x, y), "view glyph=" .. tostring(lw.view),
            "grip=" .. tostring(lw.grip and lw.grip.shown), "medallion=" .. tostring(lw.medal.shown),
            "tab=" .. tostring(log.W.Current().tab and log.W.Current().tab.w))
        logState("opened")
        -- (2026-12-05, the user's pick C of /workspace/chatlog-iron-sheet.png)
        -- in iron: the head's title, the page's ink under a shelf of plate,
        -- the tabs' row on it in a recess, the foot plate and its grip, the
        -- scroll bar's pill; where each stands from the window's top left
        do
            local iron = lw.chrome and lw.chrome.iron or log.W.chrome and log.W.chrome.iron
            local function rel(f)
                local r, wr = resolve(f), resolve(lw)
                return string.format("%.0f,%.0f..%.0f,%.0f", r[1] - wr[1], r[2] - wr[2], r[3] - wr[1], r[4] - wr[2])
            end
            local h = log.W.dropdown and log.W.dropdown.head
            print("chat log iron", "iron=" .. tostring(iron ~= nil),
                "title=" .. tostring(h and h.label and h.label.text), "medallion=" .. tostring(h and h.medal and h.medal.shown),
                "page=" .. (iron and rel(iron.page) or "-"), "row=" .. rel(log.row),
                "recess=" .. tostring(log.row.recess ~= nil), "foot=" .. (iron and rel(iron.foot) or "-"),
                "grip=" .. rel(lw.grip), "scroll bar=" .. tostring(log.W.Current().body ~= nil))
            -- (2026-12-05, the user's: "the visual mess of the title bar")
            -- never mirrored in iron: the medallion at the left, the cross
            -- at the right; the head's hover its title brighter, no wash
            local glowParked = h and h.glow and h.glow:GetParent() == iron.park
            h.scripts.OnEnter(h)
            local c = h.label.textColor
            local lit = c and string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3])
            h.scripts.OnLeave(h)
            print("chat log iron head", "medallion=" .. rel(h.medal), "cross=" .. rel(lw.close),
                "head=" .. rel(h), "glow parked=" .. tostring(glowParked), "title lit=" .. tostring(lit))
        end
        local text = lbox.text or ""
        local i = 0
        for l in (text .. "\n"):gmatch("(.-)\n") do
            i = i + 1
            print("chat log line " .. i, l)
        end
        -- plain text: a link's words, no icon, no colour
        ChatFrame1:AddMessage("|cffff8000|Hitem:19019|h[Thunderfury]|h|r |TInterface\\Icons\\x:0|t sold |Kq7|k")
        lw.scripts.OnUpdate(lw, 0.01)
        logState("a link, an icon, a colour")
        -- a key changes nothing
        lbox.text = "typed over"
        lbox.scripts.OnTextChanged(lbox, true)
        logState("typed in")
        -- selected (it has focus): new lines wait, and the band says so
        lbox:SetFocus()
        ChatFrame1:AddMessage("one while selecting")
        ChatFrame1:AddMessage("two while selecting")
        lw.scripts.OnUpdate(lw, 0.01)
        logState("selecting, two new")
        lbox:ClearFocus()
        lw.scripts.OnUpdate(lw, 0.01)
        logState("left")
        -- another window's lines are not this one's; choosing it shows them
        ChatFrame3:AddMessage("in chat 3")
        lw.scripts.OnUpdate(lw, 0.01)
        logState("another window's line")
        local wasSelected = SELECTED_CHAT_FRAME
        SELECTED_CHAT_FRAME = ChatFrame3
        lw.scripts.OnUpdate(lw, 0.01)
        logState("ChatFrame3 chosen")
        -- the combat log is no chat the log reads: chosen, the log stays on the general window
        SELECTED_CHAT_FRAME = ChatFrame2
        lw.scripts.OnUpdate(lw, 0.01)
        logState("the combat log chosen")
        SELECTED_CHAT_FRAME = wasSelected
        lw.scripts.OnUpdate(lw, 0.01)
        -- the last thousand kept
        for n = 1, 1300 do ChatFrame1:AddMessage("line " .. n) end
        lw.scripts.OnUpdate(lw, 0.01)
        logState("1300 more")
        print("chat log kept", #log.logs[ChatFrame1], "first=" .. tostring(log.logs[ChatFrame1][1]))
        -- the list follows the cursor past its edges
        lbox.scripts.OnCursorChanged(lbox, 0, -10, 0, 14)
        print("chat log cursor at the top", string.format("scroll=%.0f", scroll:GetVerticalScroll()))
        lbox.scripts.OnCursorChanged(lbox, 0, -2000, 0, 14)
        print("chat log cursor 2000 down", string.format("scroll=%.0f", scroll:GetVerticalScroll()))
        -- scrolled up, a new line leaves the list where the reader put it
        lw.scripts.OnUpdate(lw, 0.01)
        ChatFrame1:AddMessage("while scrolled up")
        lw.scripts.OnUpdate(lw, 0.01)
        logState("a line while scrolled up")
        -- (2026-12-05, the user's) the foot's key with the glyph: to the newest
        -- line, and kept there as lines come
        do
            local b = log.bottom
            b.scripts.OnEnter(b)
            print("chat log bottom key", "tip=" .. tipSpec(), "glyph=" .. tostring(b.glyph.texture),
                string.format("%.0fx%.0f", b.w, b.h))
            b.scripts.OnLeave(b)
            b.scripts.OnClick(b, "LeftButton")
            for _ = 1, 30 do lw.scripts.OnUpdate(lw, 0.05) end
            logState("the bottom key")
            ChatFrame1:AddMessage("after the bottom key")
            lw.scripts.OnUpdate(lw, 0.01)
            logState("a line after it")
        end
        -- a line longer than the box is wide wraps, and the list is taller
        ChatFrame1:AddMessage(string.rep("a long line ", 60))
        lw.scripts.OnUpdate(lw, 0.01)
        logState("a line that wraps")
        -- sized by its grip: the text follows the window's width, the long
        -- line in fewer rows
        ns.SetOption("chatLogPlace", { point = "TOPLEFT", relative = "TOPLEFT", x = 40, y = -80, w = 600, h = 400 })
        logState("sized 600 wide")
        lw.close.scripts.OnClick(lw.close, "LeftButton")
        logState("closed")
        logButton.scripts.OnClick(logButton, "LeftButton")
        logState("again")

        -- a tab for each chat window in the log's head, in its page's
        -- tab's place (not the combat log): the chat's own window marked as it opens; a tab shows its
        -- window's lines, whatever the chat has chosen
        do
            -- the head's tabs: the words, where each stands in the window
            -- and how wide, "*" for the marked (its underline, floating)
            local function tabsState(tag)
                local list = {}
                -- (2026-12-05, iron) the log's own keys in a recess on the
                -- plate over the ink: "*" for the raised one
                for _, b in ipairs(log.tabs) do
                    if b.shown then
                        local on = b.key[1].shown ~= false
                        table.insert(list, (on and "*" or "") .. tostring(b.label.text)
                            .. string.format("@%.0f+%.0f/%.0f", resolve(b)[1] - resolve(lw)[1], b.w or 0, b.label.w or 0))
                    end
                end
                print("chat log tabs " .. tag, table.concat(list, " "))
            end
            for i = 4, NUM_CHAT_WINDOWS do _G["ChatFrame" .. i]:Hide() end
            logButton.scripts.OnClick(logButton, "LeftButton")
            logButton.scripts.OnClick(logButton, "LeftButton")
            lw.scripts.OnUpdate(lw, 0.01)
            tabsState("opened")
            logState("tabs opened")
            local second = log.tabs[2]
            second.scripts.OnClick(second, "LeftButton")
            lw.scripts.OnUpdate(lw, 0.01)
            tabsState("second clicked")
            logState("second tab")
            -- the chat's choice changes; the tab's stays
            SELECTED_CHAT_FRAME = ChatFrame1
            lw.scripts.OnUpdate(lw, 0.01)
            logState("chat chose General, tab kept")
            second.scripts.OnEnter(second)
            print("chat log tab tip", tipSpec())
            -- (2026-12-05) Clear: the shown window's log emptied, the others'
            -- kept; where the foot's keys and note stand
            do
                local c = log.clear
                local function rel(f)
                    local r, wr = resolve(f), resolve(lw)
                    return string.format("%.0f..%.0f", r[1] - wr[1], r[3] - wr[1])
                end
                c.scripts.OnEnter(c)
                print("chat log clear key", "tip=" .. tipSpec(), "word=" .. tostring(c.label.text),
                    "clear@" .. rel(c), "bottom@" .. rel(log.bottom), "grip@" .. rel(lw.grip))
                c.scripts.OnClick(c, "LeftButton")
                lw.scripts.OnUpdate(lw, 0.01)
                logState("cleared")
                print("chat log cleared", "ChatFrame3=" .. #log.logs[ChatFrame3], "ChatFrame1=" .. #log.logs[ChatFrame1])
                ChatFrame3:AddMessage("in chat 3 again")
                lw.scripts.OnUpdate(lw, 0.01)
                logState("a line after the clear")
            end
            -- (2026-12-06, the user's) copying from the chat itself
            -- (strips/chatcopy.lua): Alt over a window lays its lines as
            -- text over it, the messages hidden; selected, it stays when Alt
            -- is let go; read only; Ctrl+C, Escape or a click out end it
            do
                local cc = ns.chatCopy
                local f = ChatFrame1
                local over = true
                local isOver = f.IsMouseOver
                f.IsMouseOver = function() return over end
                local timers = {}
                local timer = C_Timer
                C_Timer = setmetatable({ After = function(_, fn) table.insert(timers, fn) end }, { __index = timer })
                local function say(tag)
                    local b = cc.box
                    print("chat copy " .. tag, "shown=" .. tostring(cc.Shown()),
                        "over=" .. tostring(cc.Frame() and cc.Frame():GetName()),
                        "messages alpha=" .. tostring(f.FontStringContainer.alpha or 1),
                        b and ("text=" .. tostring(b.text):gsub("\n", " / ")) or "")
                end
                local function alt(down)
                    modsDown.ALT = down or nil
                    fire("MODIFIER_STATE_CHANGED", "LALT", down and 1 or 0)
                end
                f.visibleLines[2].text = "|cff40ff40|Hitem:6948::|h[Hearthstone]|h|r for |T136235:0|tsale"
                local chatFont = { f:GetFont() }
                f:SetFont("Fonts\\ARIALN.TTF", 14, "")
                say("before")
                alt(true)
                say("alt over the chat")
                print("chat copy font", "box=" .. tostring(cc.box.font) .. " " .. tostring(cc.box.size),
                    "chat=" .. tostring((f:GetFont())) .. " " .. tostring((select(2, f:GetFont()))))
                -- a key that would change it: put back
                cc.box:SetText("typed over")
                cc.box.scripts.OnTextChanged(cc.box, true)
                say("typed in")
                -- selected (the box has focus), Alt let go: it stays
                cc.box:SetFocus()
                alt(false)
                say("selected, Alt let go")
                -- Ctrl+C: copied, gone the next frame
                modsDown.CTRL = true
                cc.box.scripts.OnKeyDown(cc.box, "C")
                modsDown.CTRL = nil
                say("Ctrl+C, this frame")
                for _, fn in ipairs(timers) do fn() end
                timers = {}
                say("Ctrl+C, the next frame")
                -- Alt, then the pointer leaves: gone; Alt let go with nothing selected: gone
                alt(true)
                over = false
                cc.Watch()
                say("pointer away")
                over = true
                cc.Watch()
                alt(false)
                say("Alt let go")
                -- Escape on a selection
                alt(true)
                cc.box:SetFocus()
                cc.box.scripts.OnEscapePressed(cc.box)
                alt(false)
                say("Escape")
                -- with Shift or Ctrl too: not opened
                modsDown.SHIFT = true
                alt(true)
                say("Alt with Shift")
                alt(false)
                modsDown.SHIFT = nil
                -- the option off
                ns.SetOption("chatCopy", false)
                alt(true)
                say("option off")
                alt(false)
                ns.SetOption("chatCopy", true)
                f.visibleLines[2].text = "Message 2"
                f:SetFont(chatFont[1], chatFont[2], chatFont[3])
                f.IsMouseOver, C_Timer = isOver, timer
            end
            -- renamed, and a window more: the tabs follow
            _G.ChatFrame3Tab.Text:SetText("Trade and LookingForGroup")
            for i = 4, 9 do _G["ChatFrame" .. i]:Show() end
            hear("UPDATE_CHAT_WINDOWS")
            tabsState("renamed, six more")
            for i = 4, 9 do _G["ChatFrame" .. i]:Hide() end
            _G.ChatFrame3Tab.Text:SetText("Chat 3")
            hear("UPDATE_CHAT_WINDOWS")
            -- closed and opened again: on the chat's own window
            lw.close.scripts.OnClick(lw.close, "LeftButton")
            logButton.scripts.OnClick(logButton, "LeftButton")
            lw.scripts.OnUpdate(lw, 0.01)
            tabsState("reopened")
            SELECTED_CHAT_FRAME = wasSelected
        end
        logButton.scripts.OnClick(logButton, "LeftButton")

        -- a link's tooltip stands outside the box, at its right, as a docked
        -- window's do: hovered (GameTooltip, owned by the window) and clicked
        -- (ItemRefTooltip); a modified click shows nothing, and a window torn
        -- out of the box is left to the game
        do
            local function at(tip)
                local p, rel, rp, x, y = tip:GetPoint(1)
                local name = rel == chat.box and "chat box" or rel and (rel.name or "?") or "nil"
                return string.format("%s %s %s %+.0f,%+.0f", tostring(p), name, tostring(rp), x or 0, y or 0)
            end
            local modified = IsModifiedClick
            IsModifiedClick = function() return false end
            GameTooltip:SetOwner(ChatFrame1, "ANCHOR_CURSOR")
            print("chat link hovered", at(GameTooltip))
            GameTooltip:Hide()
            SetItemRef("item:19019", "[Thunderfury]", "LeftButton", ChatFrame1)
            print("chat link clicked", "shown=" .. tostring(ItemRefTooltip:IsShown()), at(ItemRefTooltip))
            ItemRefTooltip:Hide()
            ItemRefTooltip:ClearAllPoints()
            ItemRefTooltip:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 80)
            IsModifiedClick = function() return true end
            SetItemRef("item:19019", "[Thunderfury]", "LeftButton", ChatFrame1)
            IsModifiedClick = function() return false end
            print("chat link shift-clicked", "shown=" .. tostring(ItemRefTooltip:IsShown()), at(ItemRefTooltip))
            SetItemRef("item:19019", "[Thunderfury]", "LeftButton", ChatFrame2)
            print("chat link in a torn-out window", "docked=" .. tostring(ChatFrame2.isDocked), at(ItemRefTooltip))
            ItemRefTooltip:Hide()
            IsModifiedClick = modified
        end

        -- the level in the colour of its difficulty against yours
        do
            local difficulty = GetQuestDifficultyColor
            GetQuestDifficultyColor = function(level)
                local d = level - 31
                if d >= 5 then return { r = 1, g = 0.1, b = 0.1 } end
                if d >= -2 then return { r = 1, g = 1, b = 0 } end
                if d >= -8 then return { r = 0.25, g = 0.75, b = 0.25 } end
                return { r = 0.5, g = 0.5, b = 0.5 }
            end
            ns.chatLevels.Low, ns.chatLevels.Even, ns.chatLevels.High = 10, 31, 40
            ChatFrame1.said = {}
            for _, who in ipairs({ "Low", "Even", "High" }) do
                ChatFrame1:AddMessage("|Hplayer:" .. who .. "|h[" .. who .. "]|h: hi", 1, 1, 1)
            end
            for _, line in ipairs(ChatFrame1.said) do print("chat level colour", tostring(line.text)) end
            GetQuestDifficultyColor = difficulty
        end

        -- the saved history: each window's last chatHistory lines as shown,
        -- links kept but a player's line ID, at logout; back at the next
        -- login, dimmed under a divider, in the window and the log
        do
            local hist, clock = MedalUICharDB, time
            time = function() return 1763320800 end
            log.Clear()
            for n = 1, 600 do ChatFrame1:AddMessage("said " .. n, 1, 0.5, 0) end
            ChatFrame1:AddMessage("|Hplayer:Bob-MedalUI:101:CHANNEL:1|h[Bob]|h: linked", 1, 1, 1)
            ChatFrame1:AddMessage("|HBNplayer:Kay:1:107|h[Kay]|h: |Kq7|k battle.net", 1, 1, 1)
            ChatFrame1:AddMessage(hush(), 1, 1, 1)
            ChatFrame2:AddMessage("a combat log line")
            log.Save()
            local saved = hist.chatHistory
            local windows = {}
            for n, w in pairs(saved.windows) do table.insert(windows, n .. "=" .. tostring(w.name) .. ":" .. #w.lines) end
            table.sort(windows)
            local lines = saved.windows[1].lines
            print("chat history saved", "at=" .. tostring(saved.saved), table.concat(windows, " "),
                "first=" .. tostring(lines[1][1]), string.format("colour=%s,%s,%s", tostring(lines[1][2]),
                    tostring(lines[1][3]), tostring(lines[1][4])))
            print("chat history saved links", lines[#lines - 1][1], "|", lines[#lines][1])
            -- the next login
            ChatFrame1.said = {}
            wipe(log.logs[ChatFrame1])
            log.Clear()
            hist.chatHistory = saved
            log.Restore(true)
            local said = ChatFrame1.said
            print("chat history restored", "window lines=" .. #said, "first=" .. tostring(said[1] and said[1].text),
                "second=" .. tostring(said[2] and said[2].text),
                string.format("second colour=%.2f,%.2f,%.2f", said[2].r or -1, said[2].g or -1, said[2].b or -1),
                "log=" .. #log.logs[ChatFrame1], "log first=" .. tostring(log.logs[ChatFrame1][1]),
                "log second=" .. tostring(log.logs[ChatFrame1][2]), "held=" .. #log.raw[ChatFrame1])
            -- the window renamed since: its lines are someone else's
            ChatFrame1.said = {}
            saved.windows[1].name = "Trade"
            log.Restore(true)
            print("chat history renamed window", "window lines=" .. #ChatFrame1.said)
            -- off: nothing kept, nothing saved
            ns.SetOption("chatHistory", 0)
            ChatFrame1:AddMessage("while off")
            log.Save()
            print("chat history off", "saved=" .. tostring(hist.chatHistory), "held=" .. #(log.raw[ChatFrame1] or {}))
            ns.SetOption("chatHistory", 500)
            ChatFrame1:AddMessage("on again")
            log.Save()
            print("chat history on again", "lines=" .. #hist.chatHistory.windows[1].lines)
            log.Clear()
            print("chat history cleared", "saved=" .. tostring(hist.chatHistory), "held=" .. #(log.raw[ChatFrame1] or {}))
            time = clock
        end
    end

    -- the timeless buffs above the medallion; a right click cancels one
    -- (the timeless buffs are the modern world's: the Classic one has none)
    if not ns.buffs or not modern then
        print("buffs none")
    else
        local function buffState(tag)
            local list = {}
            for _, b in ipairs(ns.buffs) do
                if b.shown then
                    local r = resolve(b)
                    table.insert(list, string.format("%s(%s)@%.0f-%.0f,%.0f-%.0f", tostring(b.icon.texture),
                        tostring(b.count.text), r[1] + 612, r[3] + 612, r[2] + 916, r[4] + 916))
                end
            end
            print(tag, #list > 0 and table.concat(list, " ") or "none")
            -- the chat's edit box shares the row's margin: at rest it
            -- takes the pointer only right of the row
            local box = ChatFrame1 and ChatFrame1.editBox
            if box then
                local i, r = box.hitInsets or {}, resolve(box)
                print("  edit box", string.format("left inset=%.1f at=%.0f..%.0f", i[1] or 0, r[1] + 612, r[3] + 612))
            end
        end
        buffState("buffs")
        local box = ChatFrame1 and ChatFrame1.editBox
        if box then
            box:SetFocus()
            buffState("buffs, chat typed in")
            box:SetText("half a message")
            box:ClearFocus()
            buffState("buffs, chat left with text")
            box:SetText("")
            if box.scripts.OnTextChanged then box.scripts.OnTextChanged(box, false) end
        end
        local function aura(info)
            for _, f in ipairs(events.UNIT_AURA) do f.scripts.OnEvent(f, "UNIT_AURA", "player", info) end
        end
        -- in combat: a new buff cannot be sorted, one runs out, a stack drops
        inCombat = true
        table.insert(buffs, { id = 40, icon = "aura", timed = false })
        buffs[3].count = 2
        aura({ addedAuras = { AuraData(buffs[4]) }, removedAuraInstanceIDs = { 31 },
            updatedAuraInstanceIDs = { 17 } })
        table.remove(buffs, 1)
        buffState("buffs in combat")
        -- a full read in combat: the buffs sorted already keep their place
        -- (the game will not sort them again), the new one still waits
        aura({ isFullUpdate = true })
        buffState("buffs in combat, read again")
        ns.buffs[1].scripts.OnClick(ns.buffs[1], "RightButton")
        print("cancel in combat", #cancelled)
        inCombat = false
        for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
        buffState("buffs after combat")
        ns.buffs[1].scripts.OnClick(ns.buffs[1], "RightButton")
        print("cancel", table.concat(cancelled, ","))
        -- the edit box follows the row as it shortens, and the console's scale
        local gone = ns.buffs[1].id
        for i = #buffs, 1, -1 do if buffs[i].id == gone then table.remove(buffs, i) end end
        aura({ removedAuraInstanceIDs = { gone } })
        buffState("buffs, one cancelled")
        local k = ns.console:GetScale()
        ns.console:SetScale(1.25)
        buffState("buffs, console at 125%")
        ns.console:SetScale(k)
        -- minimal mode, the chat bare: the row as soft tiles, the icons'
        -- corners rounded, a shadow and a light edge, no rim
        ns.SetOption("chatImmersion", true)
        buffState("buffs, minimal mode, the chat shown")
        ns.chatChrome:Go(0.6, 0)
        buffState("buffs, the chat 60% faded in")
        ns.chatChrome:Go(0, 0)
        local w = resolve(ns.chat.well)
        local function trayState(tag)
            local soft = {}
            for _, t in ipairs(ns.buffs[1].soft) do
                table.insert(soft, tostring(t.shown) .. (t.vertex and string.format("@%.2f", t.vertex[4]) or ""))
            end
            print(tag, "the margin " .. string.format("x %.0f-%.0f, y %.0f-%.0f", w[1] + 612, w[3] + 612,
                w[2] + 916, w[4] + 916), "tile " .. table.concat(soft, ","),
                "squares shown=" .. tostring(ns.buffs[1].icon.shown))
        end
        trayState("buffs as tiles")
        buffState("buffs as tiles")
        local added = {}
        for i = 1, 6 do
            local b = { id = 60 + i, icon = "more" .. i, timed = false }
            table.insert(buffs, b)
            table.insert(added, AuraData(b))
        end
        aura({ addedAuras = added })
        trayState("buffs as tiles, eight")
        buffState("buffs as tiles, eight")
        for i = #buffs, 1, -1 do if buffs[i].id > 60 then table.remove(buffs, i) end end
        aura({ removedAuraInstanceIDs = { 61, 62, 63, 64, 65, 66 } })
        ns.chatChrome:Go(1, 0)
        trayState("buffs, the chat back")
        buffState("buffs, the chat back")
        ns.chatChrome:Go(0, 0)
        ns.SetOption("chatImmersion", false)
        buffState("buffs, minimal mode off")
    end
    do return end
end
return true
