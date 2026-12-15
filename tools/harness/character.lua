-- tools/harness/character.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, isSecret, ns, pass, secret = H.events, H.isSecret, H.ns, H.pass, H.secret
if pass.character then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local C = ns.character
    local w = _G.MedalUICharacter
    print("char", "window=" .. tostring(w ~= nil), "setting=" .. tostring(ns.db.character),
        "parked=" .. tostring(CharacterFrame.parent == ns.hidden))
    if not w then return end
    local function frame()
        if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0) end
    end
    local function current()
        for _, p in ipairs(C.pages) do
            if p.body and p.body.shown then return p end
        end
    end
    -- the events the window listens to now
    local function heard()
        local n = 0
        for _, list in pairs(events) do
            for _, f in ipairs(list) do
                if f == C.listener then n = n + 1 end
            end
        end
        return n
    end
    local function state(tag)
        local p = current()
        print(tag, "shown=" .. tostring(w.shown), "blizzard=" .. tostring(CharacterFrame.shown),
            "page=" .. (p and p.key or "none"), string.format("size=%dx%d", w.w, w.h),
            "details=" .. tostring(p and p.foot.shown), "heard=" .. heard())
    end
    local function tabs(tag)
        local list = {}
        for _, p in ipairs(C.pages) do
            if p.tab then
                local glyph = (p.tab.icon.texture or ""):match("strips\\(.+)$") or "?"
                table.insert(list, glyph .. (p.tab.mark.shown and "*" or "") .. "@" .. p.tab.w
                    .. string.format("(%.1f)", p.tab.icon.alpha or 1) .. (p.tab.top and "!open" or ""))
            end
        end
        local close = C.window.close
        print(tag, table.concat(list, " "), "close=" .. ((close.icon.texture or ""):match("strips\\(.+)$") or "?")
            .. "@" .. close.w, "toggles=" .. table.concat(charWorld.toggles, ","))
    end
    local function where(r)
        -- the first point by name: next() would pick by hash order, which
        -- shifts as the harness's own code changes
        local point
        for k in pairs(r.points) do if not point or k < point then point = k end end
        if not point then return "nowhere" end
        local p = r.points[point]
        return string.format("%s %s %s %d,%d", point, p[1] and (p[1].name or (p[1] == r.parent and "parent")
            or "?") or "-", p[2] or "-", p[3] or 0, p[4] or 0)
    end
    local function txt(t) return isSecret(t) and "secret" or t end
    local function character(tag)
        local S = C.slots
        local cols = {}
        for _, b in ipairs(S.columns) do
            local p = b.points.TOPLEFT or b.points.TOPRIGHT
            table.insert(cols, string.format("%s%s%d", b.slotName, b.side < 0 and "<" or ">", -p[4])
                .. (b.level.text ~= "" and ("=" .. b.level.text) or "")
                .. string.format("(%.2f)", b.edge.color[1]))
        end
        print(tag .. " columns", "parent=" .. tostring(S.columns[1].parent == current().body), table.concat(cols, " "))
        local row = {}
        for _, b in ipairs(S.weapons) do
            if b.shown then
                local p = b.points.TOPLEFT
                table.insert(row, string.format("%s@%d,%d", b.slotName, p[3], -p[4])
                    .. (b.level.text ~= "" and ("=" .. b.level.text) or ""))
            else
                table.insert(row, b.slotName .. " hidden")
            end
        end
        print(tag .. " weapons", table.concat(row, " "))
        local body = current().body
        local texts = {}
        -- (the name and its line in the panel joined under the head, when there is one)
        for _, holder in ipairs({ current().panel or false, body }) do
            for _, r in ipairs(holder and holder.all_ or {}) do
                if r.kind == "FontString" and r.text and r.text ~= "" then table.insert(texts, r.text) end
            end
        end
        print(tag .. " head", table.concat(texts, " | "), "model=" .. tostring(S.model.unit) .. " x"
            .. tostring(S.model.unitSets), "muted=" .. tostring(S.columns[1].normal.vertex
            and S.columns[1].normal.vertex[4] == 0))
        local st = C.stats
        local cells = {}
        for _, c in ipairs(st.ribbon.cells) do table.insert(cells, c.label.text .. " " .. c.value.text) end
        print(tag .. " ribbon", table.concat(cells, " | "), "ilvl=" .. st.badge.value.text)
        for _, side in ipairs({ "left", "right" }) do
            local rows = {}
            for _, r in ipairs(st.columns[side]) do
                if r.shown then
                    local p = r.points.TOPLEFT or r.points.TOPRIGHT
                    table.insert(rows, r.label.text .. "=" .. txt(r.value.text) .. "@" .. -p[4])
                end
            end
            print(tag .. " " .. side, table.concat(rows, " "))
        end
        if st.resist then
            local rs = {}
            for _, c in ipairs(st.resist.cells) do table.insert(rs, c.school .. "=" .. c.value.text) end
            print(tag .. " resist", table.concat(rs, " "))
        end
    end

    -- 1. at login: Blizzard's window out of sight, ours closed
    state("char.login")
    print("char.anchor", where(w), "parent=" .. tostring(w.parent == ns.strips[-1]), "strata=" .. tostring(w.strata),
        "ignoresParentAlpha=" .. tostring(w.ignoreParentAlpha))
    tabs("char.tabs")

    -- 2. C opens Blizzard's window on its Character page: ours follows
    ToggleCharacter("PaperDollFrame")
    frame()
    state("char.open")
    character("char")

    -- 3. the row: the tabs flush in the corner, the cross in the top right
    -- behind a divider
    do
        local function at(f)
            local ok, q = pcall(resolve, f)
            local ok2, o = pcall(resolve, w)
            if not (f and ok and q and q[4] and ok2 and o) then return "unresolved" end
            return string.format("%.0f,%.0f-%.0f,%.0f", q[1] - o[1], q[2] - o[2], q[3] - o[1], q[4] - o[2])
        end
        -- the pages as one dropdown: the head across the row up to the
        -- cross, the page's name, a chevron; its list beside the window
        local d = w.dropdown
        local h = d.head
        local function glyph(t) return tostring(t.texture):match("([%w-]+)$") end
        print("char.row", "head=" .. at(h), "cross=" .. at(w.close), "name=" .. h.label.text,
            "icon=" .. glyph(h.icon), "chevron=" .. tostring(h.chevron.shown) .. ":" .. glyph(h.chevron))
        local function list(tag)
            local f = d.list
            local which = f.points.TOPLEFT and "TOPLEFT" or f.points.TOPRIGHT and "TOPRIGHT" or "?"
            local pt = f.points[which]
            local rows = {}
            for _, r in ipairs(d.rows) do
                if r.shown then
                    local _, _, _, _, y = r:GetPoint(1)
                    table.insert(rows, r.label.text .. (r.mark.shown and "*" or "") .. "@" .. tostring(y))
                end
            end
            print(tag, "open=" .. tostring(d.IsOpen()), which .. ">" .. tostring(pt and pt[1] == w and "window")
                .. ":" .. tostring(pt and pt[2]) .. " " .. tostring(pt and pt[3]) .. "," .. tostring(pt and pt[4]),
                "size=" .. tostring(f.w) .. "x" .. tostring(f.h), table.concat(rows, " "),
                "chevron=" .. glyph(h.chevron), "name=" .. h.label.text)
        end
        h.scripts.OnClick(h, "LeftButton")
        list("char.list open")
        -- Gilded: the head's band and lit edge, "1 of 6", the chevron's
        -- cell; the list's heading, its notch towards the window at the
        -- head's middle, the hairlines (none under the last), "open"
        do
            local f = d.list
            local np = f.notch.points.CENTER
            local hairs = {}
            for _, r in ipairs(d.rows) do
                if r.shown then table.insert(hairs, r.hair.shown and "-" or ".") end
            end
            local function tc(fs) local c = fs.textColor or {} return string.format("%.2f,%.2f,%.2f", c[1] or -1, c[2] or -1, c[3] or -1) end
            print("char.gilded", "metal=" .. harnessMetal(h), "cross=" .. harnessMetal(w.close),
                "title=" .. tc(h.label) .. " count=" .. tc(h.count) .. " chevron=" .. string.format("%.2f",
                (h.chevron.vertex or {})[1] or -1),
                "count=" .. tostring(h.count.text), "split=" .. tostring(h.split.shown),
                "title=" .. tostring(f.title.text), "notch=" .. tostring(np and np[2]) .. "," .. tostring(np and np[4]),
                "hairs=" .. table.concat(hairs), "open=" .. tostring(d.rows[1].open.text) .. "/"
                .. tostring(d.rows[1].mark.shown) .. "," .. tostring(d.rows[2].mark.shown))
            -- under the mouse: a row lifts, its words bright; back on leaving
            local r2 = d.rows[2]
            r2.scripts.OnEnter(r2)
            local lit = r2.label.textColor
            local on = tostring(r2.lift.shown) .. string.format("(%.2f)", lit[1])
            r2.scripts.OnLeave(r2)
            print("char.gilded hover", on, tostring(r2.lift.shown) .. string.format("(%.2f)", r2.label.textColor[1]))
            -- the fades from the screen's edge: a left-hand window's band
            -- and held row bright at the left (">" left to right: brighter at the left)
            -- the medallion on the window's inner edge (the right: mirrored),
            -- its top the window's; the step under the head's foot by it;
            -- the count beside it, the name centred
            local function pt(f, i)
                local a1, rel, a2, x, y = f:GetPoint(i or 1)
                return tostring(a1) .. ">" .. (rel == w and "window" or rel == h and "head" or tostring(rel))
                    .. ":" .. tostring(a2) .. " " .. tostring(x) .. "," .. tostring(y)
            end
            print("char.medal", "medal=" .. pt(h.medal) .. " " .. h.medal.w .. "x" .. h.medal.h,
                "shown=" .. tostring(h.medal.shown), "step=" .. pt(h.step) .. " " .. h.step.w .. "x" .. h.step.h,
                "count=" .. pt(h.count), "name=" .. pt(h.label, 1) .. " / " .. pt(h.label, 2)
                .. " " .. tostring(h.label.justifyH))
            do  -- (2026-11-25) no shadow, docked or floating
                print("char.shadow docked", "none=" .. tostring(w.chrome.shadow == nil))
            end
            do  -- the margin (docked): no rail (2026-11-26), a recess over the head;
                -- the swell round the medallion, the step's foot into it
                local ch = w.chrome
                local bg, rc, sw = ch.bg, ch.recess, ch.swell
                local function grad(t)
                    local g = t.gradient
                    if not g then return "flat" end
                    local function c(x) return ("%.3f"):format(x[1] or x.r) end
                    return c(g[2]) .. ">" .. c(g[3])
                end
                print("char.margin", "rail=" .. tostring(w.metal ~= nil),
                    "recess=" .. tostring(rc.shown) .. " " .. pt(rc) .. " / " .. pt(rc, 2) .. " h" .. tostring(rc.h)
                    .. " " .. grad(rc),
                    "swell=" .. tostring(sw.shown) .. " " .. pt(sw) .. " " .. sw.w .. "x" .. sw.h
                    .. " lvl+" .. (sw.level - h.level) .. " medal+" .. (h.medal.level - h.level)
                    .. " step+" .. (h.step.level - h.level)
                    .. " coords=" .. (sw.line.coords and table.concat(sw.line.coords, ",") or "-"),
                    "foot=" .. pt(h.step.foot) .. " / " .. pt(h.step.foot, 2),
                    "bg=" .. pt(bg) .. " / " .. pt(bg, 2),
                    "close=" .. pt(w.close), "head=" .. pt(h) .. " w" .. tostring(h.w),
                    "first=" .. tostring(select(5, ns.character.pages[1].body:GetPoint(1))))
            end
            do  -- the page's pieces, gilded: the switch, the ribbon, the ring, the rows, the resistances
                local st, pd = ns.character.stats, nil
                for _, p in ipairs(ns.character.pages) do if p.key == "character" then pd = p end end
                local sw = pd and pd.switch
                local function held()
                    local o = {}
                    for _, b in ipairs(sw.buttons) do
                        if b.shown then o[#o + 1] = b.label.text .. (b.mark.shown and "*" or "") end
                    end
                    return table.concat(o, " ")
                end
                local hairs = {}
                for _, r in ipairs(st.columns.left) do
                    if r.shown then hairs[#hairs + 1] = r.hair.shown and "_" or "." end
                end
                local cells = {}
                for _, c in ipairs(st.resist and st.resist.cells or {}) do
                    cells[#cells + 1] = c.name.text .. "=" .. tostring(c.value.text)
                        .. string.format("(%.2f)", c.tint.color and c.tint.color[1] or -1)
                end
                print("char.sleek", "switch=" .. (sw and (tostring(sw.buttons[1].tabs) .. ":" .. held()) or "-"),
                    "hair=" .. tostring(sw and sw.hair and sw.hair.shown ~= false),
                    "ribbon=" .. tostring(#(st.ribbon.edges or {})) .. " edges", "ring=" .. #(st.badge.rings or {})
                        .. " " .. tostring(st.badge.value.text) .. "/" .. tostring(st.badge.label.text),
                    "rows=" .. table.concat(hairs), "resist=" .. table.concat(cells, " "))
                -- (2026-11-19) each stat's tooltip, through its OnEnter
                do
                    local lines = {}
                    local set, add, two = GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine
                    GameTooltip.SetText = function(_, t) lines = { tostring(t) } end
                    GameTooltip.AddLine = function(_, t) lines[#lines + 1] = tostring(t) end
                    GameTooltip.AddDoubleLine = function(_, l, r) lines[#lines + 1] = tostring(l) .. "=" .. tostring(r) end
                    local function hover(tag, f)
                        lines = {}
                        local on = f and f.scripts and f.scripts.OnEnter
                        if on then on(f) end
                        print("char.tip " .. tag, (#lines > 0 and table.concat(lines, "; "):gsub("|c%x%x%x%x%x%x%x%x", "")
                            :gsub("|r", "") or "(none)"), "wash=" .. tostring(f and f.wash and f.wash.shown))
                        local off = f and f.scripts and f.scripts.OnLeave
                        if off then off(f) end
                    end
                    local function row(name)
                        for _, side in ipairs({ "left", "right" }) do
                            for _, r in ipairs(st.columns[side]) do
                                if r.shown and r.label.text == name then return r end
                            end
                        end
                    end
                    for _, name in ipairs({ "Health", "Strength", "Agility", "Spirit", "Attack Power", "Spell Power",
                        "Defense", "Block" }) do
                        hover(name, row(name))
                    end
                    -- (2026-12-13, the user's: Spirit 51, Base 51, Bonus +12) Forever's
                    -- UnitStat gives the total as its base: the base worked out
                    do
                        local us, gmr, upt = UnitStat, GetManaRegen, UnitPowerType
                        UnitPowerType = function() return 0, "MANA" end
                        UnitStat = function(_, i) if i == 5 then return 51, 51, 12, 0 end return us(_, i) end
                        GetManaRegen = function() return 1.6, 0 end
                        hover("Spirit, a bonus", row("Spirit"))
                        GetManaRegen = nil
                        hover("Spirit, no regen call", row("Spirit"))
                        UnitStat, GetManaRegen, UnitPowerType = us, gmr, upt
                    end
                    hover("ribbon1", st.ribbon.cells[1])
                    hover("ribbon4", st.ribbon.cells[4])
                    hover("badge", st.badge)
                    if st.resist then hover("fire", st.resist.cells[2]) end
                    GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine = set, add, two
                end
                if sw and sw.byKey.titles then
                    sw.byKey.titles.scripts.OnClick(sw.byKey.titles, "LeftButton")
                    print("char.sleek titles", held())
                    sw.byKey.stats.scripts.OnClick(sw.byKey.stats, "LeftButton")
                end
            end
            h.medal.scripts.OnClick(h.medal, "LeftButton")
            print("char.medal click", "open=" .. tostring(d.IsOpen()))
            h.medal.scripts.OnClick(h.medal, "LeftButton")
            -- (2026-11-26) the list casts no shadow: nothing under its notch
            do
                local under = 0
                for _, r in ipairs(d.list.all_ or {}) do
                    if r.kind == "Texture" and r.layer == "BACKGROUND" and (r.sub or 0) < 0 then under = under + 1 end
                end
                print("char.list shadow", "under the edge=" .. under)
            end
            print("char.fades", "metal=" .. harnessMetal(h),
                "held=" .. fadeDir(d.rows[1].fill), "bar=" .. tostring(d.list.edge))
        end
        local escape = false
        for _, n in ipairs(UISpecialFrames or {}) do if n == d.list:GetName() then escape = true end end
        print("char.list escape", tostring(d.list:GetName()), tostring(escape))
        -- a click elsewhere shuts it; the head again too
        d.catcher.scripts.OnClick(d.catcher, "LeftButton")
        list("char.list elsewhere")
        h.scripts.OnClick(h, "LeftButton")
        h.scripts.OnClick(h, "LeftButton")
        list("char.list head again")
        -- a pick opens its page and shuts the list; the head follows
        h.scripts.OnClick(h, "LeftButton")
        for _, r in ipairs(d.rows) do
            if r.shown and r.label.text == "Statistics" then r.scripts.OnClick(r, "LeftButton") end
        end
        list("char.list picked")
        local open_
        for _, p in ipairs(C.pages) do if p.body and p.body.shown then open_ = p.key end end
        print("char.list page", tostring(open_))
        h.scripts.OnClick(h, "LeftButton")
        for _, r in ipairs(d.rows) do
            if r.shown and r.label.text == "Character" then r.scripts.OnClick(r, "LeftButton") end
        end
        list("char.list back")
        -- a row whose page says more than its name: its tip
        for _, r in ipairs(d.rows) do
            if r.shown and r.label.text == "PvP" then
                r.scripts.OnEnter(r)
                print("char.list pvp tip", tostring(GameTooltip.text), "anchor=" .. tostring(GameTooltip.anchor))
                r.scripts.OnLeave(r)
            end
        end
    end

    -- 3b. the window is the screen's height, and the page spreads out over
    -- it; folded details give the page their room
    local function pageOf(key)
        for _, p in ipairs(C.pages) do
            if p.key == key then return p end
        end
    end
    local function fit(tag)
        local f = pageOf("character").fit
        print(tag, string.format("slot=%d pitch=%d top=%d cols=%d", f.size, f.pitch, f.top, f.cols),
            string.format("size=%dx%d", w.w, w.h))
    end
    fit("char.fit")
    -- the uplift: the crest in the class's colour over the wash, the stage
    -- (its ground, light, floor, frame and brackets), each slot's plate,
    -- glow and hairline, the belt's fading rules and points
    local function uplift(tag, d)
        local pn = current and current().panel
        print(tag .. " joined", pn and ("h=" .. tostring(pn.h) .. " name in panel=" .. tostring(d.name.parent == pn)
            .. " at=" .. tostring(d.name.points.TOP and d.name.points.TOP[4])) or "none")
        print(tag .. " head", "wash h=" .. tostring(d.wash.h) .. " shown=" .. tostring(d.wash.shown), "crest=" .. tostring(d.crest), "divider="
            .. tostring(d.divider), "belt=" .. tostring(d.belt))
        local st = d.stage
        -- (2026-11-27) no light: a vignette over it all, a shadow under the feet
        local function tint(t)
            local v = t.vertex or {}
            return string.format("%s %.2f,%.2f,%.2f@%.2f %s", tostring(t.texture):match("[^\\]+$"), v[1] or -1,
                v[2] or -1, v[3] or -1, v[4] or -1, tostring(t.blend or "BLEND"))
        end
        local sp = st.shadow.points and st.shadow.points.CENTER or {}
        print(tag .. " stage", string.format("%dx%d", st.w or -1, st.h or -1),
            "light=" .. tostring(st.light), "vignette=" .. tint(st.vignette) .. " all=" .. tostring(st.vignette.all == st),
            string.format("shadow=%s %dx%d at %s+%.0f", tint(st.shadow), st.shadow.w or -1, st.shadow.h or -1,
                tostring(sp[2]), sp[4] or -1),
            "floor=" .. tostring(st.floor),
            "edges=" .. #st.edges, "brackets=" .. #st.brackets)
        local out = {}
        for _, b in ipairs(d.slots) do
            local p1 = b.plate.points and (b.plate.points.CENTER or {})
            table.insert(out, b.slotName .. (b.plate.shown == false and "" or ("[" .. b.level.text .. "@"
                .. tostring(p1 and p1[2]) .. "]")) .. (b.wire and "~" or ""))
        end
        print(tag .. " slots", table.concat(out, " "))
        local w = {}
        for _, b in ipairs(d.weapons) do
            if b.shown ~= false then
                local p1 = b.plate.points and (b.plate.points.CENTER or {})
                table.insert(w, b.slotName .. "@" .. tostring(p1 and p1[2]))
            end
        end
        print(tag .. " weapons", "plates " .. table.concat(w, " "))
    end
    uplift("char.uplift", pageOf("character").doll)
    -- a short screen: the divider first, then the crest, before bigger slots
    do
        local pg = pageOf("character")
        local kept = pg.doll.height
        for _, more in ipairs({ 10, 40, 100 }) do
            pg.Fit(pg.height + more)
            local f = pg.fit
            print("char.fit +" .. more, string.format("slot=%d pitch=%d top=%d", f.size, f.pitch, f.top))
        end
        pg.Fit(kept)
    end
    -- the medallion over the window's margin: the portrait lifted to the
    -- window's strata, the medallion's art copied over it
    local function medallion(tag)
        local b = CharacterMicroButton
        print(tag, "portrait=" .. tostring(b.strata) .. "/" .. tostring(b.level),
            "window=" .. tostring(w.strata) .. "/" .. tostring(w.level),
            "art=" .. tostring(w.medal.level) .. string.format(" %dx%d", w.medal.w, w.medal.h)
                .. " " .. where(w.medal),
            "margin=" .. where(w.bandRule))
        -- the gauge over the medallion's copy while the window is open (2026-11-26)
        local g = ns.stripRings[-1].frame
        print(tag .. " gauge", tostring(g.strata) .. "/" .. tostring(g.level), "over the copy="
            .. tostring(g.strata == w.strata and g.level > w.medal.level))
        -- (2026-11-27) the drawer's chevron too: its frame's groove starts
        -- under the copy's last columns
        local k = ns.stripDrawers[-1].key
        print(tag .. " chevron", tostring(k.strata) .. "/" .. tostring(k.level), "over the copy="
            .. tostring(k.strata == w.strata and k.level > w.medal.level))
    end
    medallion("char.medallion")
    -- the chevron alone put back down: lifted again
    do
        local k = ns.stripDrawers[-1].key
        k:SetFrameStrata(ns.strips[-1]:GetFrameStrata())
        k:SetFrameLevel(ns.levels.stripTop)
        w.scripts.OnUpdate(w, 0.1)
        w.scripts.OnUpdate(w, 0.2)
        medallion("char.medallion chevron sunk, lifted again")
    end
    -- put back on the strip under the open window (another window that
    -- lifts it closed): the window lifts it again within a quarter second
    do
        local b = CharacterMicroButton
        b:SetFrameStrata(ns.strips[-1]:GetFrameStrata())
        b:SetFrameLevel(ns.levels.stripWell)
        w.scripts.OnUpdate(w, 0.1)
        medallion("char.medallion sunk")
        w.scripts.OnUpdate(w, 0.2)
        medallion("char.medallion lifted again")
    end
    -- the shortcuts: secure clicks on Blizzard's micro buttons, on the strip,
    -- following the window out of combat and hidden by a driver in it
    local row = _G.MedalUICharacterShortcuts
    local function shortcuts(tag)
        local out = {}
        for _, b in ipairs(row.buttons) do
            table.insert(out, b.label.text .. ">" .. tostring(b.attrs.clickbutton and b.attrs.clickbutton.name)
                .. "(" .. tostring(b.attrs.type) .. ")@" .. tostring(b.points.TOPLEFT[3]) .. ","
                .. tostring(b.points.TOPLEFT[4]) .. "+" .. tostring(b.w) .. "x" .. tostring(b.h)
                .. (b.slot and "[slot]" or ""))
        end
        print(tag, "shown=" .. tostring(row.shown), "driver=" .. tostring(row.stateDrivers
            and row.stateDrivers.visibility), "parent=" .. tostring(row.parent == ns.strips[-1]),
            table.concat(out, " "))
    end
    shortcuts("char.shortcuts")
    -- (2026-12-12, the user's) another addon's badge past a left slot's
    -- outer edge (GearWise's seal) mirrored to its inner corner; a right
    -- slot's left as it is
    do
        local head, wrist = _G.CharacterHeadSlot, _G.CharacterHandsSlot
        -- (the stub slot's level field holds MedalUI's label: the child
        -- made under UIParent, then hung on the slot)
        local function child(of)
            local c = CreateFrame("Button", nil, UIParent)
            c.parent = of
            of.all_ = of.all_ or {}
            table.insert(of.all_, c)
            return c
        end
        local left = child(head)
        left:SetPoint("TOPLEFT", head, "TOPLEFT", -15.7, 7.7)
        local right = wrist and child(wrist)
        if right then right:SetPoint("TOPRIGHT", wrist, "TOPRIGHT", 15.7, 7.7) end
        ns.character.Inward()
        local function at(b)
            if not b then return "-" end
            local p, _, r, x, y = b:GetPoint(1)
            return string.format("%s>%s(%.1f,%.1f)", p, r, x, y)
        end
        local was = at(left)
        ns.character.Inward()
        print("char.badge inward", "left=" .. was, "again=" .. at(left), "right=" .. at(right))
        left:Hide(); left:ClearAllPoints()
        if right then right:Hide(); right:ClearAllPoints() end
    end
    -- (2026-12-11, the user's pick A) the item level's medallion folds the
    -- stats to their ribbon: the window ends under it, standing that much
    -- off the strip (the chat under it seen), its medallion art and the
    -- shortcuts gone; Titles open full; a click again unfolds
    do
        local st = ns.character.stats
        local function fold(tag)
            local p = w.points and (w.points.BOTTOMLEFT or w.points.BOTTOMRIGHT)
            local rowsShown = 0
            for _, r in ipairs(st.columns.left) do if r.shown then rowsShown = rowsShown + 1 end end
            print("char.fold " .. tag, "saved=" .. tostring(ns.db.characterFold), "h=" .. tostring(w.h),
                "off strip=" .. tostring(p and p[4]), "rows=" .. rowsShown,
                "resist=" .. tostring(st.resist and st.resist.shown),
                "medal=" .. tostring(w.medal and w.medal.shown), "shortcuts=" .. tostring(row.shown),
                "margin rule=" .. tostring(w.bandRule and w.bandRule.shown ~= false),
                -- the chat meets the window's foot, and stays dressed
                "chat box=" .. tostring(ns.chat and ns.chat.box.h) .. " meets=" .. tostring(ns.chat and p
                    and ns.chat.box.h == p[4] - ns.stripLayout.stripHeight),
                "chat held=" .. tostring(ns.chat and ns.chat.Stood()),
                -- (2026-12-12) held, the box's ink solid across, the margin's too
                "ink solid=" .. tostring(ns.chat and ns.chat.dress.ink.solid) .. "/"
                    .. tostring(ns.chat and ns.chat.well.ink.solid))
        end
        fold("open")
        -- the chevron beside "ilvl": up while open, its own tooltip; a click
        -- on it folds, and it turns down
        local key = st.badge.fold
        local function chevron(tag)
            local lines = {}
            local set, add, two = GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine
            GameTooltip.SetText = function(_, t) lines = { tostring(t) } end
            GameTooltip.AddLine = function(_, t) lines[#lines + 1] = (tostring(t):gsub("|T.-|t ", "")) end
            GameTooltip.AddDoubleLine = function(_, l, r)
                lines[#lines + 1] = (tostring(l):gsub("|T.-|t ", "")) .. "=" .. tostring(r) end
            key.scripts.OnEnter(key)
            key.scripts.OnLeave(key)
            GameTooltip.SetText, GameTooltip.AddLine, GameTooltip.AddDoubleLine = set, add, two
            print("char.fold chevron " .. tag, "glyph=" .. tostring(key.glyph.texture):match("[^\\]+$"),
                "beside ilvl=" .. tostring(select(2, key:GetPoint(1)) == st.badge.label), table.concat(lines, "; "))
        end
        chevron("open")
        key.scripts.OnClick(key, "LeftButton")
        chevron("folded")
        key.scripts.OnClick(key, "LeftButton")
        chevron("open again")
        st.badge.scripts.OnMouseUp(st.badge, "LeftButton")
        fold("folded")
        local pg
        for _, p in ipairs(ns.character.pages) do if p.key == "character" then pg = p end end
        local titles = pg and pg.switch
        if titles and titles.byKey.titles then
            titles.byKey.titles.scripts.OnClick(titles.byKey.titles, "LeftButton")
            fold("titles, full")
            titles.byKey.stats.scripts.OnClick(titles.byKey.stats, "LeftButton")
            fold("stats, folded again")
        end
        -- closed while folded: the chat back as drawn, let go
        if pg then
            pg.Showing(false)
            fold("closed folded")
            pg.Showing(true)
        end
        st.badge.scripts.OnMouseUp(st.badge, "LeftButton")
        fold("unfolded")
    end


    charWorld.gear[1] = { 4, 22 }
    fire("PLAYER_EQUIPMENT_CHANGED", 1, true)
    print("char.equip before the frame", "head=" .. C.slots.columns[1].level.text)
    frame()
    print("char.equip", "head=" .. C.slots.columns[1].level.text, string.format("(%.2f)",
        C.slots.columns[1].edge.color[1]), "model x" .. C.slots.model.unitSets)

    -- 5. Blizzard places a slot of its own (it does, for the main hand):
    -- it goes back; the ammo slot shown closes the row up round four
    CharacterMainHandSlot:ClearAllPoints()
    CharacterMainHandSlot:SetPoint("BOTTOM", UIParent, "BOTTOM", -40, 30)
    character("char.replaced")
    if CharacterAmmoSlot then
        CharacterAmmoSlot:Show()
        character("char.ammo")
        CharacterAmmoSlot:Hide()
    end

    -- 6. the model turns as it is dragged
    local m = C.slots.model
    local realCursor = GetCursorPosition
    local cx = 100
    function GetCursorPosition() return cx, 0 end
    m.scripts.OnMouseDown(m, "LeftButton")
    cx = 150
    m.scripts.OnUpdate(m, 0.1)
    m.scripts.OnMouseUp(m, "LeftButton")
    cx = 300
    m.scripts.OnUpdate(m, 0.1)
    print("char.turned", string.format("%.2f", m.facing or 0))
    GetCursorPosition = realCursor

    -- 7. a stat this client lacks drops its row and the column closes up
    local parry = GetParryChance
    GetParryChance = nil
    fire("UNIT_STATS", "player")
    frame()
    character("char.no parry")
    GetParryChance = parry

    -- 7b. the shortcuts in combat: the driver hides them; closed in combat,
    -- they are put away when it ends; opened in combat, they wait for its end
    local function combat(on)
        harnessHolds.combat = on or nil
        inCombat = on
        stateTick()
        if not on then
            for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
        end
    end
    combat(true)
    shortcuts("char.shortcuts in combat")
    HideUIPanel(CharacterFrame)
    shortcuts("char.shortcuts closed in combat")
    medallion("char.medallion closed")
    combat(false)
    shortcuts("char.shortcuts closed after combat")
    combat(true)
    ToggleCharacter("PaperDollFrame")
    frame()
    shortcuts("char.shortcuts opened in combat")
    combat(false)
    shortcuts("char.shortcuts after combat")
    -- another tab puts them away
    pageOf("reputation").tab.scripts.OnClick(pageOf("reputation").tab)
    frame()
    shortcuts("char.shortcuts on reputation")
    print("rep.margin", "ornament=" .. tostring(#pageOf("reputation").band.all_ > 0))
    pageOf("character").tab.scripts.OnClick(pageOf("character").tab)
    frame()
    shortcuts("char.shortcuts back")

    -- 8. Escape closes Blizzard's window: ours follows, and stops listening;
    -- a change while closed is drawn at the next opening
    HideUIPanel(CharacterFrame)
    state("char.closed")
    shortcuts("char.shortcuts closed")
    charWorld.gear[1] = nil
    fire("PLAYER_EQUIPMENT_CHANGED", 1, false)
    ToggleCharacter("PaperDollFrame")
    frame()
    print("char.reopened", "head=" .. C.slots.columns[1].level.text, string.format("(%.2f)",
        C.slots.columns[1].edge.color[1]))
    -- C again: Blizzard closes it
    ToggleCharacter("PaperDollFrame")
    state("char.toggled shut")

    -- ------------------------------------------------- the list pages
    local function page(key)
        -- the Character page's titles and sets are lists of their own
        if C[key] and C[key].list then return { list = C[key].list, body = C[key].list.body } end
        for _, p in ipairs(C.pages) do
            if p.key == key then return p end
        end
    end
    local function rows(tag, key)
        local list = page(key).list
        local out = {}
        for _, r in ipairs(list.rows) do
            if r.shown then
                local d = r.data
                local bit = string.rep(".", d.depth or 0) .. d.label
                if d.header then bit = "[" .. bit .. " " .. harnessSign(r) .. "]" end
                if r.fill.gradient then bit = bit .. " fade" end    -- the quest tracker's alone
                if d.icon then bit = bit .. "{" .. tostring(d.icon) .. "}" end
                if r.bar.shown then
                    bit = bit .. string.format(" <%s %s/%s>", r.bar.text.text, tostring(r.bar.bar.value),
                        tostring(r.bar.bar.max))
                end
                if r.value.shown then bit = bit .. " =" .. r.value.text end
                if r.nums.shown then bit = bit .. " #" .. r.nums.text end
                if r.mark.shown then bit = bit .. " *" end
                if d.dim then bit = bit .. " dim" end
                table.insert(out, bit)
            end
        end
        print(tag .. " look", harnessLook(list))
        print(tag, "body=" .. page(key).body.h, "rows=" .. #list.data, "drawn=" .. #out
            .. (list.empty.shown and " empty:" .. list.empty.text or "")
            .. (list.track.shown and string.format(" thumb=%d@%d", list.thumb.h, -list.thumb.points.TOP[4]) or ""),
            table.concat(out, " | "))
    end
    local function details(tag, key)
        local d = page(key).details
        if d.nothing.shown then
            print(tag, "nothing: " .. d.nothing.text)
            return
        end
        local ticks = {}
        for _, t in ipairs(d.ticks) do
            table.insert(ticks, t.label.text .. "=" .. tostring(t.on) .. (t.enabled and "" or "(off)"))
        end
        print(tag, d.title.text, "| " .. tostring(d.sub.text), d.bar.shown and string.format("| <%s %s/%s>",
            d.bar.text.text, tostring(d.bar.bar.value), tostring(d.bar.bar.max)) or "| no bar",
            "| " .. tostring(d.text.text):gsub("\n", " / "), table.concat(ticks, " "))
    end
    local function click(key, label, button)
        for _, r in ipairs(page(key).list.rows) do
            if r.shown and r.data.label == label then
                r.scripts.OnClick(r, button or "LeftButton")
                frame()
                return
            end
        end
        print("  no row " .. label)
    end
    local function tick(key, i)
        local t = page(key).details.ticks[i]
        t.scripts.OnClick(t)
        frame()
    end
    local function calls(tag)
        print(tag, table.concat(charWorld.calls, "; "))
        charWorld.calls = {}
    end

    -- 8b. the Character page's details: Stats, Titles, Sets, each the stats'
    -- height, so the window keeps its own
    ToggleCharacter("PaperDollFrame")
    frame()
    local views = page("character").views
    local function view(tag)
        local on = {}
        for _, k in ipairs({ "stats", "titles", "sets" }) do
            local v = views[k]
            if v then
                table.insert(on, k .. (v.button.mark.shown and "*" or "") .. (v.frame.shown and "+" or "")
                    .. "@" .. v.button.points.TOPLEFT[3] .. "/" .. v.frame.h)
            end
        end
        print(tag, table.concat(on, " "), string.format("size=%dx%d", w.w, w.h))
    end
    local function press(key)
        views[key].button.scripts.OnClick(views[key].button)
        frame()
    end
    view("gear.views")
    press("titles")
    view("gear.titles")
    rows("gear.titles", "titles")
    click("titles", "Corporal")
    rows("gear.title worn", "titles")
    click("titles", "No Title")
    rows("gear.title none", "titles")
    calls("gear.title calls")
    -- a title the game no longer counts as known is not marked worn
    charWorld.title = 4
    fire("KNOWN_TITLES_UPDATE")
    frame()
    rows("gear.title unknown", "titles")

    press("sets")
    view("gear.sets")
    rows("gear.sets", "sets")
    local function buttons(tag)
        local out = {}
        for _, b in ipairs(C.sets.buttons) do table.insert(out, b.label.text .. "=" .. tostring(b.enabled)) end
        print(tag, table.concat(out, " "))
    end
    local function act(label)
        for _, b in ipairs(C.sets.buttons) do
            if b.label.text == ns.L[label] then b.scripts.OnClick(b) end
        end
        frame()
    end
    buttons("gear.sets none")
    act("Remove")
    print("gear.sets refused", "popups=" .. table.concat(charWorld.popups, ","))
    click("sets", "Healing")
    buttons("gear.sets healing")
    act("Equip")
    fire("EQUIPMENT_SETS_CHANGED")
    frame()
    rows("gear.sets equipped", "sets")
    harnessBeside("char sets tips", MedalUICharacter)
    buttons("gear.sets worn")
    -- Save asks first; its answer keeps the set's own ignored slots
    charWorld.sets[2].worn = false
    fire("EQUIPMENT_SETS_CHANGED")
    frame()
    act("Save")
    StaticPopupDialogs[charWorld.popup.which].OnAccept({}, charWorld.popup.data)
    -- New asks for a name; the head's icon, and the shirt and tabard ignored
    act("New")
    local dialog = { editBox = { GetText = function() return "  PvP " end } }
    StaticPopupDialogs[charWorld.popup.which].OnAccept(dialog)
    frame()
    rows("gear.sets new", "sets")
    buttons("gear.sets full")
    -- a name already taken makes nothing
    StaticPopupDialogs.MEDALUI_SET_NEW.OnAccept({ editBox = { GetText = function() return "PvP" end } })
    act("Remove")
    StaticPopupDialogs[charWorld.popup.which].OnAccept({}, charWorld.popup.data)
    fire("EQUIPMENT_SETS_CHANGED")
    frame()
    rows("gear.sets removed", "sets")
    print("gear.popups", table.concat(charWorld.popups, ","))
    calls("gear.set calls")
    press("stats")
    view("gear.stats again")
    ToggleCharacter("PaperDollFrame")

    -- 9. the reputation key opens Blizzard's window on its page: ours follows
    ToggleCharacter("ReputationFrame")
    frame()
    state("rep.open")
    tabs("rep.tabs")
    rows("rep", "reputation")
    details("rep.none", "reputation")
    click("reputation", "Darnassus")
    rows("rep.chosen", "reputation")
    details("rep.chosen", "reputation")
    -- the ticks: inactive moves it under Inactive and it stays chosen
    tick("reputation", 2)
    rows("rep.inactive", "reputation")
    details("rep.inactive", "reputation")
    tick("reputation", 3)
    details("rep.watched", "reputation")
    -- and off again: no faction followed
    tick("reputation", 3)
    tick("reputation", 3)
    -- at war is greyed for Darnassus; the Argent Dawn's can be ticked
    tick("reputation", 1)
    click("reputation", "Argent Dawn")
    tick("reputation", 1)
    details("rep.war", "reputation")
    calls("rep.calls")
    -- a heading folds
    click("reputation", "Alliance")
    rows("rep.folded", "reputation")
    click("reputation", "Alliance")
    calls("rep.fold calls")
    -- a short screen: the list gives up height and scrolls by the wheel
    local realHeight = UIParent.GetHeight
    function UIParent:GetHeight() return 240 end
    fire("UI_SCALE_CHANGED")
    frame()
    rows("rep.short", "reputation")
    local list = page("reputation").list
    list.scripts.OnMouseWheel(list, -1)
    rows("rep.scrolled", "reputation")
    list.scripts.OnMouseWheel(list, -5)
    rows("rep.scrolled to the end", "reputation")
    UIParent.GetHeight = realHeight
    fire("UI_SCALE_CHANGED")
    frame()
    state("rep.tall again")

    -- 10. a tab asks Blizzard for its page out of combat; in combat it turns
    -- ours only
    charWorld.toggles = {}
    page("currency").tab.scripts.OnClick(page("currency").tab)
    frame()
    state("cur.tab")
    tabs("cur.tabs")
    print("cur.blizzard on", TokenFrame.shown and "TokenFrame" or "?")
    rows("cur", "currency")
    harnessBeside("char currency tips", MedalUICharacter)
    click("currency", "Honor Points")
    details("cur.honor", "currency")
    click("currency", "Arena Points")
    details("cur.arena", "currency")
    tick("currency", 1)
    tick("currency", 1)
    tick("currency", 1)
    tick("currency", 2)
    rows("cur.unused", "currency")
    details("cur.ticked", "currency")
    -- a shift click links it, and chooses nothing
    charWorld.modified = true
    click("currency", "Honor Points")
    charWorld.modified = false
    details("cur.linked", "currency")
    click("currency", "Player vs. Player")
    rows("cur.folded", "currency")
    calls("cur.calls")
    -- no currencies at all, as a new character has
    local saved = {}
    for i, c in ipairs(charWorld.currencies) do saved[i] = c end
    for i = #charWorld.currencies, 1, -1 do charWorld.currencies[i] = nil end
    fire("CURRENCY_DISPLAY_UPDATE")
    frame()
    rows("cur.empty", "currency")
    details("cur.empty", "currency")
    for i, c in ipairs(saved) do charWorld.currencies[i] = c end

    if page("skills").available then
        inCombat = true
        charWorld.toggles = {}
        page("skills").tab.scripts.OnClick(page("skills").tab)
        frame()
        inCombat = false
        state("skills.tab in combat")
        tabs("skills.tabs")
        rows("skills", "skills")
        -- in combat defense's bonus is a secret: the one read before stands
        -- (only where the client has secrets: the Classic world has none)
        if issecretvalue then
            local defense = UnitDefenseSkill
            UnitDefenseSkill = function() return 60, secret() end
            fire("SKILL_LINES_CHANGED")
            frame()
            rows("skills.secret bonus", "skills")
            UnitDefenseSkill = defense
            fire("SKILL_LINES_CHANGED")
            frame()
        end
        click("skills", "Defense")
        details("skills.defense", "skills")
        click("skills", "Herbalism")
        details("skills.herbalism", "skills")
        click("skills", "Weapon Skills")
        rows("skills.folded", "skills")
        calls("skills.calls")
        -- Gathering: the nodes of the gathering professions known, coloured
        -- by the chance of a skill point (Herbalism 45, Mining 140)
        local function nodes(tag)
            local out = {}
            for _, r in ipairs(page("skills").list.data) do
                if not r.header and r.depth == 2 then
                    table.insert(out, string.format("%s=%s(%.2f,%.2f,%.2f)", r.label, r.value, unpack(r.color)))
                end
            end
            print(tag, #out, table.concat(out, " "))
        end
        local function heading(label)
            for _, r in ipairs(page("skills").list.rows) do
                if r.shown and r.data.header and r.data.label == label and r.data.depth == 1 then
                    r.scripts.OnClick(r, "LeftButton")
                    frame()
                    return
                end
            end
            print("  no heading " .. label)
        end
        rows("skills.gathering", "skills")
        nodes("skills.nodes")
        for _, name in ipairs({ "Iron Deposit", "Tin Vein", "Copper Vein", "Indurium Mineral Vein", "Mageroyal",
            "Earthroot", "Peacebloom" }) do
            click("skills", name)
            details("skills.node " .. name, "skills")
        end
        -- the Professions heading folded: its lines are not given, the nodes stay
        click("skills", "Professions")
        nodes("skills.professions folded")
        details("skills.professions folded", "skills")
        click("skills", "Professions")
        -- a profession's heading, then Gathering's, folded
        heading("Mining")
        nodes("skills.mining folded")
        heading("Mining")
        click("skills", "Gathering")
        rows("skills.gathering folded", "skills")
        click("skills", "Gathering")
        -- Herbalism unlearned: its nodes go, and the chosen one with them
        local herb = table.remove(charWorld.skills, 7)
        fire("SKILL_LINES_CHANGED")
        frame()
        nodes("skills.herbalism unlearned")
        details("skills.herbalism unlearned", "skills")
        -- none known: no Gathering
        local mining = table.remove(charWorld.skills, 8)
        fire("SKILL_LINES_CHANGED")
        frame()
        rows("skills.none gathering", "skills")
        table.insert(charWorld.skills, 7, herb)
        table.insert(charWorld.skills, mining)
        fire("SKILL_LINES_CHANGED")
        frame()

        -- the page's countdown ticker, caught to beat by hand
        local realTimer = C_Timer
        C_Timer = setmetatable({}, { __index = realTimer })
        C_Timer.NewTicker = function(secs, fn)
            local t = { fn = fn, secs = secs }
            function t:Cancel() self.cancelled = true end
            return t
        end
        ToggleCharacter("PVPRankFrame")
        frame()
        local pv = page("pvp")
        state("pvp.key")
        print("pvp", pv.season.text, "|", pv.rank.text, "|", pv.emblem.atlas, "|", pv.bar.text.text)
        details("pvp", "pvp")
        print("pvp.fit", "emblem=" .. pv.emblemSize, "icon=" .. pv.iconSize, "gap=" .. pv.gap,
            "season " .. where(pv.season))
        -- the three sections: where each stands, and the lot's foot inside the body
        local function pvpParts(tag)
            local at = {}
            for _, sct in ipairs(pv.sections) do table.insert(at, sct.label.text .. "@" .. -sct.points.TOPLEFT[4]) end
            print(tag .. " sections", table.concat(at, " "), "body=" .. pv.body.h)
            -- the ladder: rank, state (R reached, o open, l locked), * the
            -- glow, + a reward; and the insignia's alpha
            local out = {}
            for _, t in ipairs(pv.tiles) do
                if t.shown then
                    table.insert(out, t.number.text .. (t.state == "reached" and "R" or t.state == "open" and "o" or "l")
                        .. (t.glow.shown and "*" or "") .. (t.pip.shown and "+" or "")
                        .. string.format("(%.1f%s)", t.icon.alpha or 1, t.icon.desaturated and "d" or ""))
                end
            end
            print(tag .. " ladder", #out, table.concat(out, " "))
            local sb = pv.seasonBar
            print(tag .. " season bar", sb.text.text, tostring(sb.bar.value) .. "/" .. tostring(sb.bar.max),
                "cap=" .. (sb.cap.shown and tostring(sb.cap.w) or "none"),
                "legend=" .. pv.legend[1].text.text .. " / " .. pv.legend[2].text.text .. " / " .. pv.legend[3].text.text)
            local k = {}
            for _, c in ipairs(pv.kills) do
                table.insert(k, c.shown and (c.label.text .. " " .. c.value.text) or "-")
            end
            print(tag .. " kills", table.concat(k, " | "))
        end
        pvpParts("pvp")
        -- a rank's tooltip: rank 10, locked, with its reward; then the held one
        local function pvpTip(n)
            local t = pv.tiles[n]
            t.scripts.OnEnter(t)
            local spec = MedalUI_TooltipSpec(GameTooltip)
            local parts = {}
            for _, p in ipairs(spec or {}) do
                if p then table.insert(parts, table.concat({ tostring(p[1]), tostring(p[2]),
                    type(p[3]) == "table" and (p[3] == ns.colors.dim and "dim" or p[3][1] > 0.9 and p[3][2] < 0.9 and "gold"
                    or "white") or tostring(p[3] or "") }, ":")) end
            end
            print("pvp tip " .. n, spec and spec.title, table.concat(parts, " | "))
            t.scripts.OnLeave(t)
        end
        pvpTip(10)
        pvpTip(2)
        -- the countdown a minute on: under a day, hours and minutes
        charWorld.pvp.ends = 5 * 3600 + 7 * 60
        if pv.ticker and pv.ticker.fn then pv.ticker.fn() end
        print("pvp.countdown", pv.season.text, "ticker=" .. tostring(pv.ticker ~= nil))
        -- a day and three hours: days and hours
        charWorld.pvp.ends = 86400 + 3 * 3600
        pv.ticker.fn()
        print("pvp.countdown day", pv.season.text)
        -- a new season while the page is open: the lot drawn again (rank 3 now)
        local realInfo, realSeason = C_MajorFactions.GetMajorFactionProgressionInfo, GetCurrentArenaSeason
        C_MajorFactions.GetMajorFactionProgressionInfo = function(id)
            local info = realInfo(id)
            if info then info.renownLevel = 3 end
            return info
        end
        function GetCurrentArenaSeason() return 2 end
        pv.ticker.fn()
        print("pvp.new season", pv.season.text, "|", pv.rank.text)
        C_MajorFactions.GetMajorFactionProgressionInfo, GetCurrentArenaSeason = realInfo, realSeason
        pv.ticker.fn()
        print("pvp.old season", pv.season.text, "|", pv.rank.text)
        -- the season's end unknown: no countdown; no kills read: no cells; a
        -- rank never held: none
        charWorld.pvp.ends = 0
        local sess, yest, life = GetPVPSessionStats, GetPVPYesterdayStats, GetPVPLifetimeStats
        GetPVPSessionStats, GetPVPYesterdayStats = nil, nil
        charWorld.pvp.life = { 1234, 0 }
        fire("PLAYER_PVP_KILLS_CHANGED")
        frame()
        print("pvp.bare", pv.season.text)
        pvpParts("pvp.bare")
        GetPVPSessionStats, GetPVPYesterdayStats, GetPVPLifetimeStats = sess, yest, life
        charWorld.pvp.ends, charWorld.pvp.life = 41 * 86400 + 6 * 3600 + 120, { 1234, 8 }
        fire("PLAYER_PVP_KILLS_CHANGED")
        frame()
        -- a short screen: a fixed page keeps the Character page's height,
        -- the tallest, and the emblem its least
        local realHeight = UIParent.GetHeight
        function UIParent:GetHeight() return 240 end
        fire("UI_SCALE_CHANGED")
        frame()
        state("pvp.short")
        print("pvp.short fit", "emblem=" .. pv.emblemSize, "icon=" .. pv.iconSize, "gap=" .. pv.gap,
            "season " .. where(pv.season))
        pvpParts("pvp.short")
        -- the least the page takes: the emblem and insignia at their least,
        -- the gaps too; then a little more, which the emblem takes first
        for _, h in ipairs({ pv.height, pv.height + 40, pv.height + 200 }) do
            pv.Fit(h)
            print("pvp.least fit", h, "emblem=" .. pv.emblemSize, "icon=" .. pv.iconSize, "gap=" .. pv.gap,
                "season " .. where(pv.season), "kills@" .. -pv.sections[3].points.TOPLEFT[4])
        end
        pv.Fit(pv.body.h)
        UIParent.GetHeight = realHeight
        fire("UI_SCALE_CHANGED")
        frame()

        local pvTicker = pv.ticker
        page("statistics").tab.scripts.OnClick(page("statistics").tab)
        frame()
        print("pvp.left", "ticker cancelled=" .. tostring(pvTicker and pvTicker.cancelled), "now=" .. tostring(pv.ticker))
        C_Timer = realTimer
        state("stats.tab")
        rows("stats", "statistics")
        click("statistics", "Total kills")
        details("stats.chosen", "statistics")
        click("statistics", "Kills")
        rows("stats.folded", "statistics")
        tabs("stats.tabs")
    else
        print("char.retail pages", "skills=" .. tostring(page("skills").available), "pvp=" .. tostring(page("pvp")
            .available), "stats=" .. tostring(page("statistics").available))
    end
    HideUIPanel(CharacterFrame)
    harnessBeside("char tips", MedalUICharacter)
    do
        local p = CharacterFeetSlot.parent
        local f = p and p.flyoutSettings
        print("char flyout", "parent ours=" .. tostring(p ~= PaperDollItemsFrame),
            "settings=" .. tostring(f and f ~= PaperDollItemsFrame.flyoutSettings),
            "shown over=" .. tostring(f and f.parent == p), "copied=" .. tostring(f and f.anchorY == -3 and f.hasPopouts))
    end
    do
        local gear = {}
        for _, n in ipairs({ "Head", "Chest", "MainHand", "Trinket0" }) do gear[_G["Character" .. n .. "Slot"]] = true end
        harnessBeside("char gear tips", MedalUICharacter, nil, nil, gear)
        for b in pairs(gear) do gear[b] = "default" end
        harnessBeside("char gear default tips", MedalUICharacter, nil, nil, gear)
    end
    harnessBeside("char tips, no width", MedalUICharacter, true)
    do  -- (2026-11-26) the Character page's linen: over the ink, under the
        -- page, its tile a texel a point; on the other pages too (the
        -- user's, the same day: every page without a ground of its own)
        local ln, pd, rp = w.chrome.linen, nil, nil
        for _, p in ipairs(C.pages) do
            if p.key == "character" then pd = p elseif p.key == "reputation" then rp = p end
        end
        local function weave()
            local c = ln.coords or {}
            return "shown=" .. tostring(ln.shown == true) .. " coords=" .. string.format("%.2f,%.2f",
                c[2] or -1, c[4] or -1) .. " want=" .. string.format("%.2f,%.2f", w.w / 128, w.h / 128)
                .. " dye=" .. (ln.dye and string.format("%.2f,%.2f,%.2f", ln.dye[1], ln.dye[2], ln.dye[3]) or "-")
                -- (2026-11-28) the list pages' leather, under its vignette
                .. " leather=" .. tostring(w.chrome.leather.shown == true) .. "/"
                .. tostring(w.chrome.vignette.shown == true)
        end
        local was = current()
        C.Select(pd)
        local on = weave()
        C.Select(rp)
        local off = weave()
        C.Select(pd)
        print("char.linen", "layer=" .. tostring(ln.layer) .. " " .. tostring(ln.sub),
            "on=" .. tostring(ln.all == w.chrome.bg),
            "texture=" .. tostring(ln.texture):match("([^\\]+)$"), "character " .. on,
            "reputation " .. off, "back " .. weave())
        -- a page with no colour of its own: the theme's (a class theme's
        -- stand-in)
        local keep = ns.gold.linen
        ns.gold.linen = { 0.2, 0.4, 0.6 }
        C.Select(pd)
        print("char.linen themed", "character " .. weave())
        -- every page's ground: the lists' leather, the rest linen
        local grounds = {}
        for _, p in ipairs(C.pages) do
            if p.available then
                C.Select(p)
                grounds[#grounds + 1] = p.key .. "=" .. (w.chrome.leather.shown and "leather" or "")
                    .. (w.chrome.linen.shown and "linen" or "")
            end
        end
        print("char.grounds", table.concat(grounds, " "))
        -- (2026-11-26) the joined panel (the name's banner): no linen (the
        -- user's), a matte shade over its ink, light at the top only, untinted;
        -- no diamond or rule on its foot (removed 2026-11-29)
        do
            local pn = pd.panel
            local g = pn.shade.gradient or {}
            local function rgba(c)
                if type(c) ~= "table" then return "-" end
                local r, gg, bb, a = c.r or c[1], c.g or c[2], c.b or c[3], c.a or c[4]
                if c.GetRGBA then r, gg, bb, a = c:GetRGBA() end
                return string.format("%.2f,%.2f,%.2f/%.2f", r or -1, gg or -1, bb or -1, a or -1)
            end
            print("char.banner", "linen=" .. tostring(pn.linen ~= nil), "shade=" .. tostring(pn.shade.sub) .. ">"
                .. tostring(pn.fill.sub) .. " foot=" .. rgba(g[2]) .. " top=" .. rgba(g[3]),
                "gem=" .. tostring(pn.gem) .. " rule=" .. tostring(pn.gemRule))
        end
        ns.gold.linen = keep
        if was then C.Select(was) end
    end
    state("char.end")
    return
end
return true
