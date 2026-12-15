-- tools/harness/cdm.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, events, isSecret, ns, pass, secret = H.Region, H.events, H.isSecret, H.ns, H.pass, H.secret
if pass.cdm then (function()
    local W = cdmWorld
    local f = CooldownViewerSettings
    local C = ns.cooldownWindow
    local D = ns.cooldownDisplay
    local function rect(f2)
        local ok, q = pcall(resolve, f2)
        return ok and q and q[4] and string.format("%.0f,%.0f-%.0f,%.0f", q[1], q[2], q[3], q[4]) or "unresolved"
    end
    local function has(fs) return fs and fs.font and (fs.font[1] or "?"):match("([^\\]+)$") or "theirs" end
    print("cdm", "window=" .. tostring(ns.db.cdmWindow), "display=" .. tostring(ns.db.cdmDisplay),
        "adopted=" .. tostring(C.frame ~= nil), "viewers=" .. tostring(next(D.viewers) ~= nil))
    -- who holds the chat box's reach down
    local holds = {}
    local hold = ns.chat.Hold
    ns.chat.Hold = function(on, who)
        if who == "cdm" then table.insert(holds, tostring(on)) end
        return hold(on, who)
    end
    SlashCmdList.COOLDOWNVIEWERSETTINGS("")
    print("cdm open", "shown=" .. tostring(f.shown), "rect=" .. rect(f), "chat=" .. rect(ns.chat.box),
        "lfg box=" .. rect(ns.lfg.box))
    print("cdm art", "nineslice=" .. tostring(f.NineSlice.shown), "portrait=" .. tostring(f.PortraitContainer.shown),
        "bg alpha=" .. tostring(f.Background.alpha), "inset alpha=" .. tostring(f.Inset.alpha),
        "close art=" .. tostring(f.CloseButton.art.alpha))
    local function tabs(tag)
        local out = {}
        for _, t in ipairs(f.TabButtons) do
            local words
            for _, r in ipairs({ t:GetRegions() }) do if r.kind == "FontString" then words = r end end
            table.insert(out, string.format("%s[%s %s bg=%s%s]", t.displayMode, rect(t), words and words.text or "-",
                tostring(t.Background.alpha), t.displayMode == f.displayMode and " on" or ""))
        end
        print(tag, table.concat(out, " "))
    end
    tabs("cdm tabs")
    local function cats(tag)
        local out = {}
        for c in f.categoryPool:EnumerateActive() do
            local n, round, rims, hl = 0, 0, 0, 0
            for item in c.itemPool:EnumerateActive() do
                n = n + 1
                if item.Highlight.alpha == 0 then hl = hl + 1 end
                for _, r in ipairs(item.all_) do
                    if r.kind == "MaskTexture" then round = round + 1 end
                    if r.kind == "Texture" and r.layer == "BACKGROUND" then rims = rims + 1 end
                end
            end
            local signs = {}
            for _, r in ipairs({ c.Header:GetRegions() }) do
                if r.kind == "FontString" and r ~= c.Header.Name then table.insert(signs, r.text) end
            end
            table.insert(out, string.format("%s(%d: masks=%d rims=%d hl-hidden=%d slice=%s sign=%s font=%s)",
                c.Header.Name.text, n, round, rims, hl, tostring(c.Header.Left.alpha), table.concat(signs, ""),
                has(c.Header.Name)))
        end
        print(tag, table.concat(out, " "))
    end
    cats("cdm categories")
    if not C.frame then
        local e = W.viewers.EssentialCooldownViewer
        print("cdm display off", rect(e), string.format("scale=%.2f", e:GetScale()),
            "overlay=" .. tostring(e.items[1].Overlay.alpha))
        -- nothing to simulate: the dress is off
        ns.SetOption("simCdm", true)
        print("cdm sim display off", "running=" .. tostring(ns.cdmSim.Running()),
            "panel=" .. tostring(_G.MedalUICdmSimPanel ~= nil))
        ns.SetOption("simCdm", false)
        return
    end
    -- a heading folded
    local first = f.categoryPool.list[1]
    first.Header.scripts.OnClick(first.Header)
    cats("cdm folded")
    first.Header.scripts.OnClick(first.Header)
    -- Not displayed: a line each, in the game's order; the other sections a grid
    local function lines(tag)
        local out = {}
        for c in f.categoryPool:EnumerateActive() do
            local row = {}
            local placed = {}
            for _, item in ipairs(c.itemPool.list) do table.insert(placed, item) end
            table.sort(placed, function(x, y)
                local px, py = x.points.TOPLEFT or { 0, 0, 0, 0 }, y.points.TOPLEFT or { 0, 0, 0, 0 }
                if px[4] ~= py[4] then return px[4] > py[4] end
                return px[3] < py[3]
            end)
            for _, item in ipairs(placed) do
                local name
                for _, r in ipairs({ item:GetRegions() }) do
                    if r.kind == "FontString" and r.shown ~= false and r.text then name = r.text end
                end
                local p = item.points and item.points.TOPLEFT
                table.insert(row, string.format("%s@%s,%s %dx%d icon=%dx%d%s", name or "-", p and tostring(p[3]) or "?",
                    p and tostring(p[4]) or "?", item:GetWidth(), item:GetHeight(), item.Icon:GetWidth(),
                    item.Icon:GetHeight(), name and item.IsKnown and not item:IsKnown() and " dim" or ""))
            end
            table.insert(out, string.format("%s[box %dx%d: %s]", c.Header.Name.text, c.Container:GetWidth(),
                c.Container:GetHeight(), table.concat(row, "; ")))
        end
        print(tag, table.concat(out, " "))
    end
    lines("cdm lines")
    local hid = f.categoryPool.list[3].itemPool.list[1]
    hid.scripts.OnEnter(hid)
    local row
    for _, r in ipairs(hid.all_) do if r.kind == "Texture" and r.sub == -8 then row = r end end
    print("cdm line hover", "row=" .. tostring(row and row.shown))
    hid.scripts.OnLeave(hid)
    f:Hover(first.itemPool.list[2], true)
    print("cdm marker icon", (function()
        local m = f.ReorderMarker
        local l
        for _, r in ipairs(m.all_) do if r ~= m.Texture and r.kind == "Texture" then l = r end end
        local p = m.points[m.order[1]]
        return string.format("line %dx%d at %s, glow alpha=%s", l.w, l.h, p[2], tostring(m.Texture.alpha))
    end)())
    f:Hover(hid, false)
    print("cdm marker line", (function()
        local m = f.ReorderMarker
        local l
        for _, r in ipairs(m.all_) do if r ~= m.Texture and r.kind == "Texture" then l = r end end
        local p = m.points[m.order[1]]
        return string.format("line %dx%d at %s %s", l.w, l.h, p[2], tostring(p[4]))
    end)())
    f.ReorderMarker:SetIsLegalTarget(false)
    f.ReorderMarker:SetIsLegalTarget(true)
    -- only the list scrolls: the sections over it in our block, its heading too
    local content = f.CooldownScroll.Content
    local function where(fr)
        local p = fr:GetParent()
        return p == content and "scroll" or p == f and "window" or p and p.parent == f and "block"
            or p and p.parent == p and "?" or (p == nil and "none") or "own"
    end
    local function still(tag)
        local out = {}
        for c in f.categoryPool:EnumerateActive() do
            table.insert(out, string.format("%s(in %s, heading %s %s)", c.Header.Name.text, where(c),
                where(c.Header), rect(c.Header)))
        end
        print(tag, table.concat(out, " "), "scroll=" .. rect(f.CooldownScroll),
            "marker=" .. where(content.ReorderMarker))
    end
    still("cdm still")
    -- folding a still section: the list's heading and scroll follow it up
    first.Header.scripts.OnClick(first.Header)
    still("cdm still folded")
    first.Header.scripts.OnClick(first.Header)
    -- no room left for the list: the game's scroll, all of it
    local bottom = f.GetBottom
    local h = f.categoryPool.list[3].Header
    f.GetBottom = function() return h:GetBottom() - 100 end
    C.Stand(f)
    still("cdm still no room")
    f.GetBottom = bottom
    C.Stand(f)
    still("cdm still room again")
    local item = first.itemPool.list[1]
    local function rim(it)
        for _, r in ipairs(it.all_) do
            if r.kind == "Texture" and r.layer == "BACKGROUND" then
                local c = r.vertex or r.color or {}
                return string.format("%.2f,%.2f", c[1] or -1, c[4] or -1)
            end
        end
        return "none"
    end
    local before = rim(item)
    item.scripts.OnEnter(item)
    local lit = rim(item)
    item.scripts.OnLeave(item)
    print("cdm hover", "rim " .. before .. " -> " .. lit .. " -> " .. rim(item))
    -- the spell's own tooltip (the game's SetOwner, at its right): beside the
    -- window instead, level with the spell
    GameTooltip.points = {}
    GameTooltip:SetOwner(item, "ANCHOR_RIGHT")
    do
        local at = GameTooltip.points.TOPLEFT or GameTooltip.points.TOPRIGHT
        local top, edge = item:GetTop(), f:GetTop()
        print("cdm tip beside", at and string.format("%s>%s %s %d", GameTooltip.points.TOPLEFT and "TOPLEFT"
            or "TOPRIGHT", at[1] == f and "window" or "?", at[2], at[3]) or "unplaced",
            "level=" .. tostring(at and top and edge and math.abs(at[4] - (top - edge) * f:GetEffectiveScale()
                / GameTooltip:GetEffectiveScale()) < 0.01))
    end
    GameTooltip:Hide()
    -- the Buffs tab: bars
    f.TabButtons[2].scripts.OnClick(f.TabButtons[2])
    tabs("cdm tabs buffs")
    cats("cdm categories buffs")
    lines("cdm lines buffs")
    -- back: the frame that was Not displayed is Utility again, a grid
    f.TabButtons[1].scripts.OnClick(f.TabButtons[1])
    lines("cdm lines back")
    still("cdm still back")
    local was = f.categoryPool.list[3]
    f.TabButtons[3].scripts.OnClick(f.TabButtons[3])
    print("cdm group buffs", "sections=" .. #f.categoryPool.list, "list's heading home=" ..
        tostring(was.Header:GetParent() == was), "section shown=" .. tostring(was.shown),
        "scroll=" .. rect(f.CooldownScroll))
    f.TabButtons[2].scripts.OnClick(f.TabButtons[2])
    f.TabButtons[2].scripts.OnClick(f.TabButtons[2])
    local bar = f.categoryPool.list[2].itemPool.list[1].Bar
    if not CreateColor then function CreateColor(r, g, b, a) return { r, g, b, a } end end
    if not Region.IsDesaturated then function Region:IsDesaturated() return self.desaturated end end
    if not Region.SetGradient then function Region:SetGradient(o, a, b) self.gradient = { o, a, b } end end
    local function barState(tag, it)
        local b = it.Bar
        local fill, sheen
        for _, r in ipairs(b.all_) do
            if r.kind == "Texture" and r.layer == "ARTWORK" and r.sub == 1 then fill = r end
            if r.kind == "Texture" and r.layer == "ARTWORK" and r.sub == 2 then sheen = r end
        end
        local c = fill and fill.color or {}
        print(tag, "art alpha=" .. tostring(b.art.alpha), "their fill alpha=" .. tostring(b.FillTexture.alpha),
            string.format("ours=%.2f,%.2f,%.2f@%.2f", c[1] or -1, c[2] or -1, c[3] or -1, c[4] or -1),
            "sheen=" .. tostring(sheen and sheen.color and sheen.color[4]),
            "name=" .. has(b.Name) .. string.format(" %.2f", b.Name.textColor and b.Name.textColor[1] or -1),
            "icon crop=" .. tostring(it.Icon.coords and it.Icon.coords[1]))
    end
    local function badge(tag, it)
        local o = it.AlertTypesOverlay
        if not o then print(tag, "none") return end
        local p = o.points[o.order and o.order[1] or "CENTER"] or {}
        local c = o.BG.color or {}
        print(tag, string.format("bg=%.2f,%.2f,%.2f@%.2f", c[1] or -1, c[2] or -1, c[3] or -1, c[4] or -1),
            "edge=" .. tostring(o.all_[3] and o.all_[3].shown), "glyph alpha=" .. tostring(o.icons[1].alpha),
            "pip=" .. tostring(o.all_[4] and o.all_[4].shown), "at=" .. tostring(o.order and o.order[1]) .. " of " .. (p[1] == it.Icon and "icon" or p[1] == it and "item"
                or "?") .. " " .. tostring(p[2]), "edges=" .. #o.all_)
    end
    -- dragging: the spell at the cursor a medallion; the marker a gold line
    local function line()
        local m = f.ReorderMarker
        local l
        for _, r in ipairs(m.all_) do if r ~= m.Texture and r.kind == "Texture" then l = r end end
        local p = m.points[m.order and m.order[1] or "CENTER"] or {}
        local c = l and l.color or {}
        return string.format("line %dx%d %s glow alpha=%s at %s of %s", l and l.w or -1, l and l.h or -1,
            (c[2] or 0) > 0.5 and "gold" or "red", tostring(m.Texture.alpha), tostring(p[2]),
            p[1] and (p[1].Bar and "bar" or "item") or "?")
    end
    CooldownViewerDraggedItem_Pickup("spell")
    local dr = W.dragged
    local drim
    for _, r in ipairs(dr.all_) do if r ~= dr.Icon and r.kind == "Texture" then drim = r end end
    local masks = 0
    for _, r in ipairs(dr.all_) do if r.kind == "MaskTexture" then masks = masks + 1 end end
    print("cdm dragged", "masks=" .. masks, "crop=" .. tostring(dr.Icon.coords and dr.Icon.coords[1]),
        "rim=" .. string.format("%.2f", drim and drim.vertex and drim.vertex[2] or -1))
    CooldownViewerDraggedItem_SetIsLegalTarget(false)
    print("cdm dragged illegal", "rim=" .. string.format("%.2f,%.2f", drim.vertex[1], drim.vertex[2]))
    CooldownViewerDraggedItem_SetIsLegalTarget(true)
    -- the search leaving spells out: faded in their rings, no black squares
    local function filtered(tag, it)
        local o = it.FilterOverlay or it.BarFilterOverlay
        local d
        for _, r in ipairs(it.all_) do
            -- (2026-11-26) its rim the medallions' bezel, over the icon
            if r.kind == "Texture" and tostring(r.texture):match("bezel%-[sml]$") then d = r end
        end
        print(tag, "square alpha=" .. tostring(o and o.alpha), "icon alpha=" .. tostring(it.Icon.alpha),
            "ring=" .. string.format("%.2f", d and d.vertex and d.vertex[4] or -1),
            it.Bar and ("name=" .. string.format("%.2f", it.Bar.Name.textColor[1])) or "")
    end
    local out1 = f.categoryPool.list[1].itemPool.list[1]
    out1:ApplyFilter(false)
    filtered("cdm filtered icon", out1)
    out1:ApplyFilter(true)
    filtered("cdm filter cleared", out1)
    local outBar = f.categoryPool.list[2].itemPool.list[2]
    outBar:ApplyFilter(false)
    filtered("cdm filtered bar", outBar)
    outBar:ApplyFilter(true)
    local bars = f.categoryPool.list[2].itemPool.list
    f:Hover(bars[1])
    print("cdm marker bar", line())
    print("cdm bar strata", bars[1].Bar:GetFrameStrata(), "level=" .. tostring(bars[1].Bar:GetFrameLevel()),
        "row=" .. bars[1]:GetFrameStrata() .. "/" .. tostring(bars[1]:GetFrameLevel()))
    local notShown = f.categoryPool.list[3].itemPool.list
    for _, it in ipairs(f.categoryPool.list[1].itemPool.list) do
        if it.spell == "Frost Nova" or it.spell == "Blink" then badge("cdm badge buff " .. it.spell, it) end
    end
    for _, it in ipairs(notShown) do
        if it.spell == "Frost Nova" or it.spell == "Blink" then badge("cdm badge line " .. it.spell, it) end
    end
    -- the game refreshing a spell after us: its orange, our gold again
    bars[1]:RefreshIconState()
    barState("cdm bar", bars[1])
    bars[1].spell = "Slow Fall"
    bars[1]:RefreshIconState()
    barState("cdm bar unknown", bars[1])
    bars[1].spell = "Frost Nova"
    bars[1]:RefreshIconState()
    -- the layout button: its box and the gear's glyph kept through layouts
    local function kept(fr)
        local n, on = 0, 0
        for _, r in ipairs({ fr:GetRegions() }) do
            if r.kind == "Texture" then
                n = n + 1
                if r.alpha ~= 0 then on = on + 1 end
            end
        end
        return on .. "/" .. n
    end
    f:RefreshLayout()
    C.Dress()
    print("cdm controls kept", "layout drawn=" .. kept(f.LayoutDropdown), "gear drawn=" .. kept(f.SettingsDropdown),
        "undo drawn=" .. kept(f.UndoButton))
    -- its menu: ours while open, the game's again after
    local menu = W.menu
    local function look(tag)
        local function tint(t)
            local v = t.vertex
            return v and string.format("%.2f,%.2f@%.2f%s", v[1], v[2], v[4] or 1, t.desaturated and " grey" or "")
                or "theirs"
        end
        local panel
        for _, c in ipairs(menu.all_) do if c.kind == "Frame" then panel = c end end
        print(tag, "bg alpha=" .. tostring(menu.bg.alpha), "panel=" .. tostring(panel and panel.shown),
            "ring=" .. tint(menu.radio.ring), "tick=" .. tint(menu.radio.tick), "rule=" .. tint(menu.divider.rule),
            "glow=" .. tint(menu.radio.glow), "plus=" .. tint(menu.new.plus))
    end
    f.LayoutDropdown:OpenMenu()
    look("cdm menu open")
    f.LayoutDropdown:CloseMenu()
    look("cdm menu closed")
    -- Revert under the mouse: its tooltip; the gear's rule
    local said = {}
    local tip = { SetOwner = function() end, Hide = function() end, Show = function() end,
        ClearAllPoints = function() end, SetPoint = function(self, ...) self.at = { ... } end,
        GetEffectiveScale = function() return 1 end,
        SetText = function(_, t) table.insert(said, t) end, AddLine = function(_, t) table.insert(said, t) end }
    local realTip = GameTooltip
    GameTooltip = tip
    f.UndoButton.scripts.OnEnter(f.UndoButton)
    local hoverW = f.UndoButton:GetWidth()
    f.UndoButton.scripts.OnLeave(f.UndoButton)
    print("cdm revert square", "hover w=" .. tostring(hoverW), "after w=" .. tostring(f.UndoButton:GetWidth()))
    GameTooltip = realTip
    local undoGlyph
    for _, r in ipairs({ f.UndoButton:GetRegions() }) do
        if r.texture and r.texture:match("side%-reset") then undoGlyph = r end
    end
    print("cdm revert", "tip=" .. table.concat(said, " / "), "beside=" ..
        tostring(tip.at and tip.at[1] .. ">" .. (tip.at[2] == f and "window" or "?") .. " " .. tip.at[3]),
        "glyph mirrored=" ..
        tostring(undoGlyph and undoGlyph.coords and undoGlyph.coords[1] == 1),
        "words alpha=" .. tostring(f.UndoButton.text.alpha))
    print("cdm controls", "search=" .. rect(f.SearchBox), "gear=" .. rect(f.SettingsDropdown),
        "layout=" .. rect(f.LayoutDropdown), "list=" .. rect(f.CooldownScroll), "undo=" .. rect(f.UndoButton))
    -- the panel manager moving it: back on the LFG place
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    print("cdm moved", rect(f))
    -- the LFG window opening closes it; it opening closes the LFG window
    ns.lfg.Open("browse")
    print("cdm lfg opens", "cdm=" .. tostring(f.shown), "lfg=" .. tostring(ns.lfg.IsShown()))
    SlashCmdList.COOLDOWNVIEWERSETTINGS("")
    print("cdm opens over lfg", "cdm=" .. tostring(f.shown), "lfg=" .. tostring(ns.lfg.IsShown()),
        "chat holds=" .. table.concat(holds, ","))
    SlashCmdList.COOLDOWNVIEWERSETTINGS("")
    print("cdm closed", "cdm=" .. tostring(f.shown), "chat holds=" .. table.concat(holds, ","))
    -- the display: over the console
    local function viewers(tag)
        local out = {}
        for _, name in ipairs({ "BuffIconCooldownViewer", "EssentialCooldownViewer", "UtilityCooldownViewer" }) do
            local v = W.viewers[name]
            local it = v.items[1]
            table.insert(out, string.format("%s[%s scale=%.2f drawn=%.0f overlay=%s oor=%s flash=%s font=%s]",
                name:gsub("CooldownViewer", ""), rect(v), v:GetScale(), it:GetWidth() * v:GetScale(),
                tostring(it.Overlay.alpha),
                tostring(it.OutOfRange.texture and it.OutOfRange.texture:match("round") and "round" or "theirs"),
                tostring(it.CooldownFlash.alpha), has(it.ChargeCount.Current)))
        end
        print(tag, table.concat(out, " "))
    end
    print("cdm console", rect(ns.console))
    viewers("cdm display")
    -- Edit Mode's own boxes: out of sight and let through to the movers
    local boxes = {}
    for _, name in ipairs({ "BuffIconCooldownViewer", "EssentialCooldownViewer", "UtilityCooldownViewer",
        "BuffBarCooldownViewer" }) do
        local sel = W.viewers[name].Selection
        table.insert(boxes, name:gsub("CooldownViewer", "") .. "[alpha=" .. sel:GetAlpha()
            .. " mouse=" .. tostring(sel:IsMouseEnabled()) .. "]")
    end
    print("cdm edit mode boxes", table.concat(boxes, " "))
    -- a spell new in combat: dressed, nothing moved; Edit Mode moving one, undone after
    inCombat = true
    local e = W.viewers.EssentialCooldownViewer
    local new = e:Add()
    e:ClearAllPoints()
    e:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
    print("cdm in combat", "new overlay=" .. tostring(new.Overlay.alpha), "essential=" .. rect(e))
    inCombat = false
    for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
    viewers("cdm after combat")

    -- each viewer on its own holder, on the screen's bottom (not the console)
    local function n1(v) return string.format("%.1f", v):gsub("%.0$", ""):gsub("^%-0$", "0") end
    local function holders(tag)
        local out = {}
        for _, key in ipairs({ "essential", "utility", "buffs" }) do
            local h = D.holders[key]
            local p = h.points.BOTTOM or {}
            local v = D.viewers[key]
            local vp = v.points.CENTER or {}
            table.insert(out, string.format("%s[%s %s %s,%s scale=%.2f %sx%s viewer=%s]", key,
                p[1] == UIParent and "screen" or tostring(p[1] and p[1].name), tostring(p[2]), n1(p[3] or 0),
                n1(p[4] or 0), h:GetScale(), n1(h:GetWidth()), n1(h:GetHeight()),
                vp[1] == h and "on it" or "elsewhere"))
        end
        print(tag, table.concat(out, " "))
    end
    holders("cdm holders")
    -- (2026-12-05) growing right or left: the holder held by that end, where
    -- one icon would stand centred; the arch always by its middle
    do
        local h = D.holders.essential
        local function held(tag)
            local name, p = next(h.points)
            print("cdm holder " .. tag, tostring(name), p and tostring(p[2]) or "-", n1(p and p[3] or 0),
                n1(p and p[4] or 0), "w=" .. n1(h:GetWidth()))
        end
        held("grows middle")
        ns.SetOption("cdmEGrows", "right")
        held("grows right")
        ns.SetOption("cdmEGrows", "left")
        held("grows left")
        ns.SetOption("cdmELayout", "arch")
        held("grows left, arch")
        ns.SetOption("cdmELayout", "bar")
        ns.SetOption("cdmEGrows", "middle")
        held("grows middle again")
    end
    -- every viewer option kept per profile, as the console's are
    local all, kept = 0, 0
    for _, v in ipairs(ns.CDM_VIEWERS) do
        local fields = { "Size" }
        for field in pairs(ns.CDM_FIELDS) do table.insert(fields, field) end
        for _, field in ipairs(fields) do
            all = all + 1
            if ns.PER_PROFILE["cdm" .. v[1] .. field] then kept = kept + 1 end
        end
    end
    print("cdm per profile", kept .. " of " .. all)
    -- the geometry alone (cooldowns/layout.lua): by rank, from the set's middle
    local Lay = ns.cdmLayout
    local function geo(tag, n, spec)
        spec.size, spec.spacing = spec.size or 40, spec.spacing or 4
        spec.layout, spec.order = spec.layout or "bar", spec.order or "start"
        local at, w, h = Lay.Place(n, spec)
        local out = {}
        for _, p in ipairs(at) do table.insert(out, n1(p[1]) .. "," .. n1(p[2])) end
        print("cdm layout " .. tag, table.concat(out, " "), "box=" .. n1(w) .. "x" .. n1(h))
    end
    geo("bar start", 5, {})
    geo("bar middle", 5, { order = "middle" })
    geo("bar middle even", 4, { order = "middle" })
    geo("bar finish", 5, { order = "finish" })
    geo("bar rows of 3", 5, { perRow = 3 })
    geo("bar down", 3, { orient = "down" })
    geo("bar down rows of 2", 3, { orient = "down", perRow = 2 })
    -- (2026-12-05, the user's) growing right or left: a short row at the held end
    geo("bar rows of 3, grows right", 5, { perRow = 3, grows = "right" })
    geo("bar rows of 3, grows left", 5, { perRow = 3, grows = "left" })
    geo("bar down rows of 2, grows left", 3, { orient = "down", perRow = 2, grows = "left" })
    geo("arch up 180", 5, { layout = "arch", span = 180, opens = "up" })
    geo("arch up 90", 5, { layout = "arch", span = 90, opens = "up" })
    geo("arch down 90 middle", 5, { layout = "arch", span = 90, opens = "down", order = "middle" })
    geo("arch one", 1, { layout = "arch", span = 90 })
    geo("none", 0, {})
    -- the viewers' icons on their holders, in the Cooldown Manager's order
    local function placed(key)
        local out = {}
        for i, item in ipairs(D.viewers[key].items) do
            local p = item.points.CENTER
            local k = D.holders[key]:GetEffectiveScale() / item:GetEffectiveScale()
            table.insert(out, (item.layoutIndex or i) .. (item.shown == false and "-" or "") .. "@"
                .. (p and p[1] == D.holders[key] and (n1(p[3] / k) .. "," .. n1(p[4] / k)) or "theirs"))
        end
        return table.concat(out, " ")
    end
    print("cdm arranged", "essential " .. placed("essential"), "buffs " .. placed("buffs"))
    -- the buffs in the game's order (layoutIndex), two more acquired
    local bv = W.viewers.BuffIconCooldownViewer
    bv:Add()
    bv:Add()
    for i, item in ipairs(bv.items) do item.layoutIndex, item.shown = 5 - i, true end
    D.Arrange("buffs")
    print("cdm buffs ordered", placed("buffs"))
    -- a buff gone in combat: the rest close ranks there and then
    inCombat = true
    bv.items[2]:Hide()
    print("cdm buff gone in combat", placed("buffs"), "holder=" .. n1(D.holders.buffs:GetWidth()))
    bv.items[2]:Show()
    print("cdm buff back", placed("buffs"))
    inCombat = false
    -- gaps kept: a buff gone leaves its place empty
    ns.SetOption("cdmBGaps", false)
    bv.items[3]:Hide()
    print("cdm buff gone, gaps kept", placed("buffs"))
    bv.items[3]:Show()
    ns.SetOption("cdmBGaps", true)
    -- Essential as an arch, middle out, then a bar again
    ns.SetOption("cdmELayout", "arch")
    ns.SetOption("cdmESpan", 90)
    print("cdm essential arch", placed("essential"), "holder=" .. n1(D.holders.essential:GetWidth()) .. "x"
        .. n1(D.holders.essential:GetHeight()))
    ns.SetOption("cdmEOrder", "start")
    print("cdm essential arch from the start", placed("essential"))
    ns.SetOption("cdmELayout", "bar")
    ns.SetOption("cdmEOrder", "middle")
    -- its size: scaled out of combat, the step with it
    ns.SetOption("cdmESize", 60)
    print("cdm essential size 60", string.format("drawn=%.0f", e.items[1]:GetWidth() * e:GetScale()
        / D.holders.essential:GetScale()), placed("essential"))
    ns.SetOption("cdmESize", 44)
    -- the shapes: mask, its inset, rim, sweep
    local it = e.items[1]
    local function base(t) return t and tostring(t):match("([^\\]+)$") or "none" end
    for _, shape in ipairs({ "rounded", "square", "bare", "round" }) do
        ns.SetOption("cdmEShape", shape)
        local mask
        for _, r in ipairs(it.all_) do if r.kind == "MaskTexture" and r ~= it.mask then mask = r end end
        local tl = mask and mask.points.TOPLEFT
        local rim
        for _, r in ipairs({ it:GetRegions() }) do
            if r.kind == "Texture" and r.layer == "BACKGROUND" then rim = r end
        end
        print("cdm shape " .. shape, "mask=" .. base(mask and mask.texture), "inset=" .. tostring(tl and tl[3]),
            "rim=" .. (rim and rim.shown ~= false and base(rim.texture) or "hidden"),
            "sweep=" .. base(it.Cooldown.swipeTexture), "circular=" .. tostring(it.Cooldown.circular),
            "oor=" .. base(it.OutOfRange.texture))
    end
    -- the texts: the cooldown's number bigger at the top, the count hidden, then below
    ns.SetOption("cdmECdSize", 1.5)
    ns.SetOption("cdmECdPos", "top")
    ns.SetOption("cdmECountSize", 0)
    local t = it.Cooldown.timer
    local c = it.ChargeCount.Current
    local function at(fs)
        local pt, q = next(fs.points or {})
        return pt and (pt .. ">" .. tostring(q[2]) .. " " .. n1(q[3]) .. "," .. n1(q[4])) or "-"
    end
    print("cdm texts", "number=" .. tostring(t.font and t.font[2]) .. " " .. at(t) .. " alpha=" .. tostring(t.alpha),
        "count alpha=" .. tostring(c.alpha))
    ns.SetOption("cdmECountSize", 1.25)
    ns.SetOption("cdmECountPos", "below")
    print("cdm count below", "size=" .. tostring(c.font and c.font[2]), at(c), "alpha=" .. tostring(c.alpha))
    -- the cooldown's look, kept over the game's own refreshes
    ns.SetOption("cdmESwipe", false)
    ns.SetOption("cdmEDesat", false)
    ns.SetOption("cdmERange", false)
    -- the game's own refresh after: put back
    it.Cooldown:SetDrawSwipe(true)
    it.Icon:SetDesaturated(true)
    print("cdm look off", "sweep=" .. tostring(it.Cooldown.drawSwipe), "grey=" .. tostring(it.Icon.desaturated),
        "oor alpha=" .. tostring(it.OutOfRange.alpha))
    -- in combat the game's sweep and greying can be secret (the client
    -- raises on testing them: the harness's secrets test true, so only the
    -- result shows here): put back as off all the same
    it.Cooldown:SetDrawSwipe(secret())
    it.Icon:SetDesaturated(secret())
    print("cdm look off, secret", "sweep=" .. tostring(it.Cooldown.drawSwipe),
        "grey=" .. tostring(it.Icon.desaturated))
    ns.SetOption("cdmESwipe", true)
    ns.SetOption("cdmEDesat", true)
    ns.SetOption("cdmERange", true)
    -- (the look before 2026-12-05's defaults: the round sweep, plain, as
    -- the checks below start from)
    ns.SetOption("cdmESweep", "radial")
    ns.SetOption("cdmEInvert", false)
    ns.SetOption("cdmEEdge", false)
    ns.SetOption("cdmEFlash", false)
    ns.SetOption("cdmECdColor", false)
    ns.SetOption("cdmEPulse", false)
    it.Cooldown:SetDrawSwipe(true)
    it.Icon:SetDesaturated(true)
    print("cdm look on", "sweep=" .. tostring(it.Cooldown.drawSwipe), "grey=" .. tostring(it.Icon.desaturated),
        "oor alpha=" .. tostring(it.OutOfRange.alpha))
    -- (2026-12-05, the user's: "give cdm the horizontal sweep, text options,
    -- and other upgrades") the auras' look on a viewer's icons
    do
        local cd = it.Cooldown
        local d = ns.cooldownDisplay
        local function c3(t) return t and string.format("%.2f,%.2f,%.2f", t[1] or -1, t[2] or -1, t[3] or -1) or "-" end
        local function line()
            local bar
            for _, f in ipairs(it.all_) do if f.kind == "StatusBar" and f.fill then bar = f end end
            return bar
        end
        local function sweep(tag)
            local bar = line()
            print("cdm sweep " .. tag, "round=" .. tostring(cd.drawSwipe), "edge=" .. tostring(cd.drawEdge),
                "flash=" .. tostring(cd.drawBling), "reverse=" .. tostring(cd.reverse),
                "shade=" .. tostring(cd.swipeColor and cd.swipeColor[4]),
                "line=" .. (bar and tostring(bar.shown ~= false) or "none"),
                "timer=" .. tostring(bar and bar.timer and bar.timer[1] and bar.timer[1].set and table.concat(
                    { tostring(bar.timer[1].set[1]), tostring(bar.timer[1].set[2]) }, "+") or "-"),
                "fill/gone=" .. (bar and (tostring(bar.fill.vertex and bar.fill.vertex[4]) .. "/"
                    .. tostring(bar.gone.vertex and bar.gone.vertex[4])) or "-"),
                "under the numbers=" .. tostring(bar and bar:GetFrameLevel() < cd:GetFrameLevel()))
        end
        cd:SetCooldown(100, 30)
        sweep("round, as it was")
        ns.SetOption("cdmESweep", "line")
        sweep("line")
        cd:SetCooldown(200, 12)
        sweep("line, a new cooldown")
        ns.SetOption("cdmEInvert", true)
        ns.SetOption("cdmEShade", 0.5)
        sweep("line inverted, half shade")
        cd:Clear()
        sweep("line, cleared")
        cd:SetCooldown(300, 0)
        sweep("line, the simulation's 0")
        cd:SetCooldown(secret(), secret())
        sweep("line, secret times")
        ns.SetOption("cdmESweep", "radial")
        ns.SetOption("cdmEInvert", false)
        ns.SetOption("cdmEEdge", true)
        ns.SetOption("cdmEFlash", true)
        sweep("round, edge and flash")
        -- the game's own refresh: ours kept
        cd:SetSwipeColor(0, 0, 0, 0.9)
        cd:SetDrawEdge(false)
        cd:SetDrawBling(secret())
        sweep("round, the game's refresh after")
        ns.SetOption("cdmESwipe", false)
        cd:SetDrawSwipe(true)
        sweep("no sweep")
        for _, k in ipairs({ "Swipe", "Edge", "Flash" }) do ns.SetOption("cdmE" .. k, k == "Swipe") end
        ns.SetOption("cdmEShade", 0.7)
        -- the texts: colours, a shadow, nudges
        ns.SetOption("cdmECdColour", "ff40c0ff")
        ns.SetOption("cdmECountColour", "ffff8000")
        ns.SetOption("cdmEOutline", "SHADOW")
        ns.SetOption("cdmECdX", 3)
        ns.SetOption("cdmECdY", -4)
        ns.SetOption("cdmECountX", -2)
        local t, c = cd.timer, it.ChargeCount.Current
        local function at(fs)
            local pt, q = next(fs.points or {})
            return pt and (pt .. " " .. tostring(q[3]) .. "," .. tostring(q[4])) or "-"
        end
        print("cdm texts dressed", "number " .. c3(t.textColor) .. " " .. tostring(t.font and t.font[3]) .. " shadow="
            .. tostring(t.shadowOffset and t.shadowOffset[1]) .. " at " .. at(t),
            "count " .. c3(c.textColor) .. " at " .. at(c))
        ns.SetOption("cdmEOutline", "THICKOUTLINE")
        print("cdm texts thick", tostring(t.font and t.font[3]), "shadow=" .. tostring(t.shadowOffset and t.shadowOffset[1]))
        -- the last seconds: red and the throb, by the icon's time
        ns.SetOption("cdmECdColor", true)
        ns.SetOption("cdmEPulse", true)
        cd:SetCooldown(400, 20)
        local function last(tag)
            d.Tick()
            local dd = d.Deco(it)
            print("cdm last seconds " .. tag, "number " .. c3(t.textColor),
                "throb=" .. (dd.throb and string.format("%.2f x %.2f", dd.throbFrame.alpha or 1, dd.throb.alpha or 1)
                    or "none"))
        end
        harnessCdmLeft = 10
        last("10 s left")
        harnessCdmLeft = 2
        last("2 s left")
        cd:Clear()
        last("cleared")
        -- (the evaluation refused: at the pass's end, its error's garbage
        -- reorders what the simulation's draws follow)
        harnessCdmLast = { last = last, cd = cd }
        ns.SetOption("cdmECdColor", false)
        ns.SetOption("cdmEPulse", false)
        for _, k in ipairs({ "CdX", "CdY", "CountX" }) do ns.SetOption("cdmE" .. k, 0) end
        ns.SetOption("cdmECdColour", "ffffffff")
        ns.SetOption("cdmECountColour", "ffffffff")
        ns.SetOption("cdmEOutline", "OUTLINE")
        harnessCdmLeft = 10
    end
    -- its tooltip, gone with Tooltips off
    it:SetScript("OnEnter", it.scripts.OnEnter)
    local function hover()
        GameTooltip:SetOwner(it, "ANCHOR_RIGHT")
        GameTooltip:Show()
        it.scripts.OnEnter(it)
        return tostring(GameTooltip.shown)
    end
    local on = hover()
    ns.SetOption("cdmETips", false)
    print("cdm tooltips", "on=" .. on, "off=" .. hover())
    ns.SetOption("cdmETips", true)
    GameTooltip:Hide()
    -- (2026-12-05, the user's) the viewers' own Visibility gone: a value
    -- stored from before not heeded, whole out of combat
    ns.db.cdmEVis, ns.db.cdmEFaded = ns.VISIBILITY.COMBAT, 0.2
    D.Fade("essential", true)
    print("cdm fade, an old Visibility", "alpha=" .. n1(e:GetAlpha()))
    ns.db.cdmEVis, ns.db.cdmEFaded = nil, nil
    -- the fade, now Minimal OoC Mode's alone: in combat, then on mouseover
    local was = {}
    local MIN = { "cdmMinimal", "cdmMinimalAlpha", "cdmMinimalTarget", "cdmMinimalHurt", "cdmMinimalGroup",
        "cdmMinimalMouse" }
    for _, k in ipairs(MIN) do was[k] = ns.db[k] end
    ns.SetOption("cdmEFadeTime", 0)
    ns.SetOption("cdmMinimalTarget", false)
    ns.SetOption("cdmMinimalHurt", false)
    ns.SetOption("cdmMinimalGroup", false)
    ns.SetOption("cdmMinimalMouse", false)
    ns.SetOption("cdmMinimalAlpha", 0.2)
    ns.SetOption("cdmMinimal", true)
    local a1 = e:GetAlpha()
    inCombat = true
    for _, fr in ipairs(events.PLAYER_REGEN_DISABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
    local a2 = e:GetAlpha()
    inCombat = false
    for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
    print("cdm fade in combat", "out=" .. n1(a1), "in=" .. n1(a2), "out again=" .. n1(e:GetAlpha()),
        "utility=" .. n1(W.viewers.UtilityCooldownViewer:GetAlpha()))
    ns.SetOption("cdmMinimalMouse", true)
    local away = e:GetAlpha()
    mouseOver = D.holders.essential
    D.Fade("essential")
    local over = e:GetAlpha()
    mouseOver = false
    D.Fade("essential")
    print("cdm fade mouseover", "away=" .. n1(away), "over=" .. n1(over), "left=" .. n1(e:GetAlpha()))
    f:Show()
    print("cdm fade while /cdm open", "alpha=" .. n1(e:GetAlpha()))
    f:Hide()
    -- faded to nothing, nothing to wake it for the pointer: out of its way,
    -- its tooltip gone; an icon come since too; back while /cdm is open,
    -- or seen at all
    ;(function()
        local function m(tag)
            print("cdm untouchable " .. tag, "alpha=" .. n1(e:GetAlpha()), "icon=" .. tostring(it:IsMouseEnabled()),
                "tip=" .. tostring(GameTooltip.shown))
        end
        ns.SetOption("cdmMinimal", false)
        ns.SetOption("cdmMinimalMouse", false)
        ns.SetOption("cdmMinimalAlpha", 0)
        GameTooltip:SetOwner(it, "ANCHOR_RIGHT")
        GameTooltip:Show()
        ns.SetOption("cdmMinimal", true)
        m("idle")
        local late = CreateFrame("Frame", nil, e)
        D.Arrange("essential")
        print("cdm untouchable a new icon", tostring(late:IsMouseEnabled()))
        late:SetParent(UIParent)
        inCombat = true
        for _, fr in ipairs(events.PLAYER_REGEN_DISABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
        m("in combat")
        inCombat = false
        for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
        m("combat over")
        f:Show()
        D.Fade("essential")
        m("/cdm open")
        f:Hide()
        D.Fade("essential")
        ns.SetOption("cdmMinimalAlpha", 0.3)
        m("faded 30%")
        ns.SetOption("cdmMinimalAlpha", 0)
        ns.SetOption("cdmMinimalMouse", true)
        m("on mouseover")
        -- a fade that takes time: back as it starts in, away once it is out
        ns.SetOption("cdmMinimalMouse", false)
        ns.SetOption("cdmEFadeTime", 0.2)
        local d = D.faders[e].driver
        local function step(n) for _ = 1, n do if d.shown then d.scripts.OnUpdate(d, 0.05) end end end
        inCombat = true
        for _, fr in ipairs(events.PLAYER_REGEN_DISABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
        step(1)
        m("fading in, 0.05s of 0.2s")
        step(4)
        inCombat = false
        for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
        step(2)
        m("fading out, 0.1s of 0.2s")
        step(3)
        m("faded out")
        ns.SetOption("cdmEFadeTime", 0)
    end)()
    for _, k in ipairs(MIN) do ns.SetOption(k, was[k]) end
    -- Minimal OoC Mode (Shared > Immersion Mode): every viewer at its
    -- opacity out of combat, over each one's own Visibility (essential's
    -- Always here); back in combat, for a target, on mouseover, as ticked;
    -- at 0% without mouseover, out of the pointer's way
    ;(function()
        local u = W.viewers.UtilityCooldownViewer
        for _, l in ipairs({ "E", "U", "B", "T" }) do ns.SetOption("cdm" .. l .. "FadeTime", 0) end
        local function m(tag)
            print("cdm minimal " .. tag, "essential=" .. n1(e:GetAlpha()), "utility=" .. n1(u:GetAlpha()),
                "icon=" .. tostring(it:IsMouseEnabled()))
        end
        local had = hasTarget
        hasTarget = true
        ns.SetOption("cdmMinimalAlpha", 0.1)
        ns.SetOption("cdmMinimal", true)
        m("idle, a target unticked")
        inCombat = true
        for _, fr in ipairs(events.PLAYER_REGEN_DISABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
        m("in combat")
        inCombat = false
        for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
        m("combat over")
        ns.SetOption("cdmMinimalTarget", true)
        m("back with a target")
        hasTarget = false
        for _, fr in ipairs(events.PLAYER_TARGET_CHANGED or {}) do fr.scripts.OnEvent(fr, "PLAYER_TARGET_CHANGED") end
        m("target gone")
        mouseOver = D.holders.essential
        D.Fade("essential")
        m("pointer over essential")
        mouseOver = false
        D.Fade("essential")
        ns.SetOption("cdmMinimalAlpha", 0)
        m("at 0%, mouseover ticked")
        ns.SetOption("cdmMinimalMouse", false)
        m("at 0%, mouseover unticked")
        ns.SetOption("cdmMinimal", false)
        m("off")
        ns.SetOption("cdmMinimalMouse", true)
        ns.SetOption("cdmMinimalTarget", false)
        ns.SetOption("cdmMinimalAlpha", 0)
        hasTarget = had
    end)()
    -- its movers: placed, not scaled; the page's sliders
    local mv = {}
    for _, c2 in ipairs(ns.CONSOLE_MOVERS) do
        if c2.id:match("^cdm") then
            table.insert(mv, c2.id .. "(" .. c2.name .. " noScale=" .. tostring(c2.noScale) .. " frame="
                .. tostring(c2.frame() == D.holders[c2.id == "cdmE" and "essential" or c2.id == "cdmU" and "utility"
                    or c2.id == "cdmT" and "bars" or "buffs"]) .. " shown=" .. tostring(c2.shown()) .. ")")
        end
    end
    local g = ns.ConsolePlaceGroups(function(title, ...) return { title = title, items = { ... } } end,
        { { "cdmU", "Place" } })[1]
    local labels = {}
    for _, spec in ipairs(g.items) do table.insert(labels, spec.key or spec.label) end
    print("cdm movers", table.concat(mv, " "), "page=" .. table.concat(labels, ","))
    -- moved by its slider: the holder moves, the console's place untouched
    ns.SetOption("cdmUX", 40)
    ns.SetOption("cdmUY", -25)
    holders("cdm utility moved")
    ns.ResetConsolePlace("cdmU")
    holders("cdm utility reset")
    -- the Cooldowns page's Essential tab: each group's options, by key
    for _, page in ipairs(ns.OptionPages()) do
        if page.id == "cooldowns" then
            local out = {}
            for _, g in ipairs(page.tabs[1].groups) do
                local keys = {}
                for _, spec in ipairs(g.items) do table.insert(keys, ((spec.key or spec.label):gsub("^cdmE", ""))) end
                table.insert(out, g.title .. "/" .. tostring(g.sheet) .. "[" .. table.concat(keys, ",") .. "]")
            end
            print("cdm page essential", table.concat(out, " "),
                "aside=" .. tostring(page.tabs[1].aside and page.tabs[1].aside.key))
        end
    end
    -- its mover's popup in Edit Mode: its place, and beside it its look,
    -- only what its layout uses
    ns.ShowConsoleMovers(true)
    local em = ns.consoleMovers.cdmE
    em.scripts.OnMouseDown(em, "LeftButton")
    em.scripts.OnMouseUp(em, "LeftButton")
    local P = MedalUIMoverPopup
    local function popupShown(tag)
        local out = {}
        for _, ctl in ipairs(P.controls) do
            if ctl:IsShown() then
                local _, _, _, x, y = ctl:GetPoint(1)
                local v = ctl.value and ctl.value.text or ctl.button and ctl.button.value.text or "-"
                table.insert(out, ctl.spec.key .. "=" .. tostring(v) .. "@" .. tostring(x) .. "," .. tostring(y))
            end
        end
        print(tag, "size=" .. P:GetWidth() .. "x" .. P:GetHeight(), table.concat(out, " "))
    end
    popupShown("cdm popup")
    ns.SetOption("cdmELayout", "arch")
    popupShown("cdm popup arch")
    -- its Size's +, as on the page: the viewer follows
    local before = W.viewers.EssentialCooldownViewer:GetScale()
    for _, ctl in ipairs(P.controls) do
        if ctl.spec.key == "cdmESize" then ctl.more.scripts.OnClick(ctl.more, "LeftButton") end
    end
    print("cdm popup size +", "saved=" .. tostring(ns.db.cdmESize),
        string.format("scale %.3f>%.3f", before, W.viewers.EssentialCooldownViewer:GetScale()))
    ns.SetOption("cdmELayout", "bar")
    ns.SetOption("cdmESize", ns.OptionBase("cdmESize"))
    -- another console's popup: narrow again, no look
    local om = ns.consoleMovers.console
    om.scripts.OnMouseDown(om, "LeftButton")
    om.scripts.OnMouseUp(om, "LeftButton")
    popupShown("cdm popup console")
    -- the tracked bars' popup: their own look
    local tm = ns.consoleMovers.cdmT
    tm.scripts.OnMouseDown(tm, "LeftButton")
    tm.scripts.OnMouseUp(tm, "LeftButton")
    popupShown("cdm popup bars")
    ns.ShowConsoleMovers(false)
    -- the Cooldown Manager's window open: the viewers' movers alone, no
    -- Edit Mode; dragged, clicked for their popup; with Edit Mode too,
    -- every one; out of the way in combat
    ;(function()
        local function out(tag)
            local on = {}
            for _, c2 in ipairs(ns.CONSOLE_MOVERS) do
                local m = ns.consoleMovers[c2.id]
                if m and m:IsShown() then table.insert(on, c2.id) end
            end
            print("cdm window movers " .. tag, #on > 0 and table.concat(on, ",") or "none",
                "popup=" .. tostring(P:IsShown() and P.console and P.console.id or false),
                "console whole=" .. tostring(ns.ConsoleMoversShown()))
        end
        f:Show()
        out("open")
        local realCursor = GetCursorPosition
        local cx, cy = 500, 400
        GetCursorPosition = function() return cx, cy end
        local h = D.holders.essential
        local _, _, _, hx0, hy0 = h:GetPoint(1)
        em.scripts.OnMouseDown(em, "LeftButton")
        cx, cy = 530, 380
        em.scripts.OnUpdate(em, 0.02)
        em.scripts.OnMouseUp(em, "LeftButton")
        local _, _, _, hx1, hy1 = h:GetPoint(1)
        print("cdm window drag", "saved=" .. tostring(ns.db.cdmEX) .. "," .. tostring(ns.db.cdmEY),
            string.format("holder moved=%s", tostring(hx1 ~= hx0 or hy1 ~= hy0)))
        GetCursorPosition = realCursor
        out("dragged and clicked")
        ns.ResetConsolePlace("cdmE")
        ns.ShowConsoleMovers(true)
        out("Edit Mode too")
        om.scripts.OnMouseDown(om, "LeftButton")
        om.scripts.OnMouseUp(om, "LeftButton")
        ns.ShowConsoleMovers(false)
        out("Edit Mode closed with the console's popup")
        ns.ShowConsoleMovers(true)
        f:Hide()
        out("window closed, Edit Mode open")
        ns.ShowConsoleMovers(false)
        out("both closed")
        f:Show()
        inCombat = true
        for _, fr in ipairs(events.PLAYER_REGEN_DISABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_DISABLED") end
        out("in combat")
        inCombat = false
        for _, fr in ipairs(events.PLAYER_REGEN_ENABLED or {}) do fr.scripts.OnEvent(fr, "PLAYER_REGEN_ENABLED") end
        out("combat over")
        f:Hide()
        out("closed")
    end)()

    -- the tracked bars (BuffBarCooldownViewer): dressed, a column on their
    -- own holder, each bar at their Width and Size
    local tv = W.viewers.BuffBarCooldownViewer
    local tb = tv.items[1]
    local function fsize(fs) return tostring(fs.font and fs.font[2]) .. "/" .. tostring(fs.alpha or 1) end
    local function dressed(tag)
        -- ours: a mask made on the icon's frame, beside the game's
        local masks, tmask = 0, nil
        for _, m in ipairs(tb.Icon.all_ or {}) do
            if m.kind == "MaskTexture" and m ~= tb.Icon.mask then
                masks = masks + 1
                tmask = m.texture
            end
        end
        local rim
        for _, r in ipairs({ tb.Icon:GetRegions() }) do
            if r.kind == "Texture" and r.layer == "BACKGROUND" then rim = r end
        end
        print(tag, "overlay=" .. tostring(tb.Icon.Overlay.alpha), "bg=" .. tostring(tb.Bar.BarBG.alpha),
            "pip=" .. tostring(tb.Bar.Pip.alpha), "fill=" .. base(tb.Bar.statusTexture),
            "colour=" .. string.format("%.2f,%.2f,%.2f", tb.Bar.barColor[1], tb.Bar.barColor[2], tb.Bar.barColor[3]),
            "masks=" .. masks .. "(" .. base(tmask) .. ")",
            "rim=" .. (rim and rim.shown ~= false and base(rim.texture) or "hidden"),
            "name=" .. fsize(tb.Bar.Name), "time=" .. fsize(tb.Bar.Duration),
            "stacks=" .. fsize(tb.Icon.Applications))
    end
    dressed("cdm bars dressed")
    local function pt(f2, which)
        local q = f2.points[which]
        if not q then return "-" end
        local rel = q[1] == f2:GetParent() and "parent" or q[1] == tb.Icon and "icon" or q[1] == tb and "item"
            or q[1] == UIParent and "screen" or "?"
        return which .. ">" .. rel .. "." .. tostring(q[2]) .. " " .. n1(q[3]) .. "," .. n1(q[4])
    end
    local function bars(tag)
        local h = D.holders.bars
        local hp = h.points.BOTTOM and "BOTTOM " .. n1(h.points.BOTTOM[3]) .. "," .. n1(h.points.BOTTOM[4])
            or h.points.TOP and "TOP " .. n1(h.points.TOP[3]) .. "," .. n1(h.points.TOP[4]) or "-"
        local out = {}
        for i, item in ipairs(tv.items) do
            local p = item.points.CENTER
            local k = h:GetEffectiveScale() / item:GetEffectiveScale()
            table.insert(out, (item.layoutIndex or i) .. (item.shown == false and "-" or "") .. "@"
                .. (p and p[1] == h and (n1(p[3] / k) .. "," .. n1(p[4] / k)) or "theirs")
                .. " " .. n1(item:GetWidth()) .. "x" .. n1(item:GetHeight()))
        end
        print(tag, "holder=" .. hp .. " " .. n1(h:GetWidth()) .. "x" .. n1(h:GetHeight()),
            "viewer=" .. ((tv.points.CENTER or {})[1] == h and "on it" or "elsewhere"), table.concat(out, " "),
            "icon=" .. n1(tb.Icon:GetWidth()) .. " " .. pt(tb.Icon, "LEFT") .. pt(tb.Icon, "RIGHT")
                .. " alpha=" .. tostring(tb.Icon.alpha or 1),
            "bar=" .. n1(tb.Bar:GetHeight()) .. " " .. pt(tb.Bar, "LEFT") .. " " .. pt(tb.Bar, "RIGHT"))
    end
    bars("cdm bars placed")
    ns.SetOption("cdmTGrow", "down")
    bars("cdm bars grow down")
    ns.SetOption("cdmTGrow", "up")
    ns.SetOption("cdmTIcon", "right")
    bars("cdm bars icon right")
    ns.SetOption("cdmTIcon", "none")
    bars("cdm bars no icon")
    ns.SetOption("cdmTIcon", "left")
    ns.SetOption("cdmTWidth", 300)
    ns.SetOption("cdmTSize", 30)
    ns.SetOption("cdmTSpacing", 8)
    bars("cdm bars 300x30")
    -- the game setting its width again (a new spell): ours after
    tb:SetBarWidth(220)
    tb:SetBarContent(1)
    bars("cdm bars game's width")
    -- (2026-11-22) a bar's name ends short of its time, on one line: the
    -- game's ran under a three-figure time ("Strength of Earth Totem III283")
    do
        local bar = tv.items[1].Bar
        local name, time = bar.Name, bar.Duration
        local out = {}
        for _, p in ipairs({ "LEFT", "RIGHT", "TOPLEFT", "BOTTOMRIGHT" }) do
            local at = name.points and name.points[p]
            if at then
                local to = at[1] == bar and "bar" or at[1] == time and "time" or tostring(at[1])
                out[#out + 1] = string.format("%s>%s.%s(%d)", p, to, tostring(at[2]), at[3] or 0)
            end
        end
        print("cdm bars name", table.concat(out, " "), "wrap=" .. tostring(name.wrap),
            "justify=" .. tostring(name.justifyH))
    end
    -- (2026-11-22) a bar the game left without a name (two totems dropped
    -- together): its own lookup again, then its spell's name; a name it
    -- has, or one hidden, or a name the bar does not show, left alone
    do
        local item = tv.items[1]
        local name = item.Bar.Name
        local was = { name:GetText(), C_Spell.GetSpellName, C_Timer }
        local later = {}
        C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
        C_Spell.GetSpellName = function(id) return id == 8512 and "Windfury Totem" or nil end
        local function case(label, text, lookup, spell, hidden, how)
            name:SetText(text)
            item.nameText, item.spellID = lookup, spell
            if hidden then name:Hide() end
            if how == "totem" then
                for _, f in ipairs(events.PLAYER_TOTEM_UPDATE or {}) do f.scripts.OnEvent(f, "PLAYER_TOTEM_UPDATE") end
            elseif how == "later" then
                item:RefreshData()
                item.nameText = "Grace of Air Totem"
                for _, fn in ipairs(later) do fn() end
            else
                item:RefreshData()
            end
            later = {}
            local got = name:GetText()
            print("cdm bars name fill " .. label, "[" .. (secretOf and secretOf(got) or tostring(got)) .. "]")
            name:Show()
        end
        case("lookup", "", "Strength of Earth Totem")
        case("spell", "", "", 8512)
        case("has one", "Lightning Shield", "Strength of Earth Totem")
        case("hidden name", secret(), "Strength of Earth Totem")
        case("not shown", "", "Strength of Earth Totem", nil, true)
        case("nothing to go on", "", "", nil)
        case("totem update", "", "Strength of Earth Totem", nil, false, "totem")
        case("a frame later", "", "", nil, false, "later")
        name:SetText(was[1])
        C_Spell.GetSpellName, C_Timer = was[2], was[3]
        item.nameText, item.spellID = nil, nil
    end
    ns.SetOption("cdmTWidth", 220)
    ns.SetOption("cdmTSize", 24)
    ns.SetOption("cdmTSpacing", 4)
    -- a buff not up: the rest close ranks; with gaps kept, not
    tv:Add("Earth Shield")
    tv.items[1]:Hide()
    bars("cdm bars one gone")
    ns.SetOption("cdmTGaps", false)
    bars("cdm bars one gone, gaps kept")
    ns.SetOption("cdmTGaps", true)
    -- none up: the holder (and its mover) keeps a bar's room
    for _, item in ipairs(tv.items) do item:Hide() end
    print("cdm bars none up", "holder=" .. n1(D.holders.bars:GetWidth()) .. "x" .. n1(D.holders.bars:GetHeight()))
    for _, item in ipairs(tv.items) do item:Show() end
    -- shape and texts
    ns.SetOption("cdmTShape", "square")
    ns.SetOption("cdmTNameSize", 0)
    ns.SetOption("cdmTTimeSize", 1.5)
    ns.SetOption("cdmTCountSize", 0.8)
    dressed("cdm bars square, texts")
    ns.SetOption("cdmTShape", "round")
    ns.SetOption("cdmTNameSize", 1)
    ns.SetOption("cdmTTimeSize", 1)
    ns.SetOption("cdmTCountSize", 1)
    -- its tooltip, gone with Tooltips off
    local function barTip()
        GameTooltip:SetOwner(tb, "ANCHOR_RIGHT")
        GameTooltip:Show()
        tb.scripts.OnEnter(tb)
        return tostring(GameTooltip.shown)
    end
    local tipOn = barTip()
    ns.SetOption("cdmTTips", false)
    print("cdm bars tooltips", "on=" .. tipOn, "off=" .. barTip())
    ns.SetOption("cdmTTips", true)
    GameTooltip:Hide()
    -- its fade: Minimal OoC Mode's, at its own fade time
    local hadMin, hadAlpha = ns.db.cdmMinimal, ns.db.cdmMinimalAlpha
    ns.SetOption("cdmTFadeTime", 0)
    ns.SetOption("cdmEFadeTime", 0)
    ns.SetOption("cdmMinimalAlpha", 0.3)
    ns.SetOption("cdmMinimal", true)
    print("cdm bars fade", "bars=" .. n1(tv:GetAlpha()), "essential=" .. n1(e:GetAlpha()))
    ns.SetOption("cdmMinimal", hadMin)
    ns.SetOption("cdmMinimalAlpha", hadAlpha)
    -- the page's tab, and its options kept per profile
    for _, page in ipairs(ns.OptionPages()) do
        if page.id == "cooldowns" then
            local tab = page.tabs[#page.tabs]
            local out = {}
            for _, g in ipairs(tab.groups) do
                local keys = {}
                for _, spec in ipairs(g.items) do table.insert(keys, ((spec.key or spec.label):gsub("^cdmT", ""))) end
                table.insert(out, g.title .. "/" .. tostring(g.sheet) .. "[" .. table.concat(keys, ",") .. "]")
            end
            print("cdm page bars", tab.id .. "/" .. tab.name, table.concat(out, " "),
                "aside=" .. tostring(tab.aside and tab.aside.key))
        end
    end
    local tAll, tKept = 0, 0
    local tFields = { "Size" }
    for field in pairs(ns.CDM_BAR_FIELDS) do table.insert(tFields, field) end
    for _, field in ipairs(tFields) do
        tAll = tAll + 1
        if ns.PER_PROFILE["cdmT" .. field] then tKept = tKept + 1 end
    end
    print("cdm bars per profile", tKept .. " of " .. tAll)

    -- the simulation (cooldowns/simulate.lua): icons of ours on each holder,
    -- in that viewer's dress; the game's viewers faded out meanwhile
    local Sim = ns.cdmSim
    local spb = ns.simButtons
    local function click(id) spb[id].scripts.OnClick(spb[id]) end
    for i, item in ipairs(e.items) do item.Icon:SetTexture("Interface\\Icons\\Mine" .. i) end
    local function sim(tag)
        local out = {}
        for _, key in ipairs({ "essential", "utility", "buffs" }) do
            local set = Sim.sets[key]
            local icons, up = {}, 0
            for _, item in ipairs(set and set.items or {}) do
                local p = item.points.CENTER
                up = up + (item.shown == false and 0 or 1)
                table.insert(icons, base(item.Icon.texture) .. (item.shown == false and "-" or "")
                    .. "@" .. (p and p[1] == D.holders[key] and (n1(p[3]) .. "," .. n1(p[4])) or "-"))
            end
            -- an icon of an earlier, bigger draw left showing
            local extra = 0
            if set then
                local mine = {}
                for _, item in ipairs(set.items) do mine[item] = true end
                for _, c3 in ipairs({ set.root:GetChildren() }) do
                    if not mine[c3] and c3.shown ~= false then extra = extra + 1 end
                end
            end
            if extra > 0 then table.insert(icons, "+" .. extra .. " stray") end
            local v = D.viewers[key]
            table.insert(out, string.format("%s[%d up=%d viewer=%s ours=%s %sx%s: %s]", key, #(set and set.items or {}), up,
                n1(v:GetAlpha()), set and set.root.shown ~= false and n1(set.root:GetAlpha()) or "hidden",
                n1(D.holders[key]:GetWidth()), n1(D.holders[key]:GetHeight()), table.concat(icons, " ")))
        end
        print(tag, table.concat(out, " "))
    end
    sim("cdm sim before")
    function Region:SetCooldown(start, duration) self.start, self.duration = start, duration end
    ns.SetOption("simCdm", true)
    local sp = _G.MedalUICdmSimPanel
    print("cdm sim panel", "shown=" .. tostring(sp.shown ~= false), "running=" .. tostring(Sim.Running()),
        "count less=" .. tostring(spb["cdm.count.essential.less"]:IsEnabled()),
        "again=" .. tostring(spb["cdm.again"]:IsEnabled()), "label=" .. tostring(spb["cdm.count.buffs"].label.text))
    sim("cdm sim random")
    -- the simulated tracked bars: shaped like the game's, dressed and stacked, each running down
    local function simBars(tag)
        local set, out = Sim.sets.bars, {}
        for _, item in ipairs(set and set.items or {}) do
            local p = item.points.CENTER
            local b = item.Bar
            table.insert(out, tostring(item.spellName) .. (item.shown == false and "-" or "") .. "@"
                .. (p and p[1] == D.holders.bars and (n1(p[3]) .. "," .. n1(p[4])) or "-")
                .. " " .. n1(item:GetWidth()) .. "x" .. n1(item:GetHeight())
                .. " " .. n1(b.value or -1) .. "/" .. n1(b.max or -1) .. " '" .. tostring(b.Duration.text) .. "'"
                .. " x" .. tostring(item.Icon.Applications.text)
                .. " fill=" .. base(b.statusTexture))
        end
        print(tag, "label=" .. tostring(spb["cdm.count.bars"] and spb["cdm.count.bars"].label.text),
            "viewer=" .. n1(D.viewers.bars:GetAlpha()), #out .. ": " .. table.concat(out, " "))
    end
    simBars("cdm sim bars")
    -- one icon's dress: the viewer's shape, its sweep and its count
    local one = Sim.sets.essential.items[2]
    local mask
    for _, r in ipairs(one.all_) do if r.kind == "MaskTexture" then mask = r end end
    print("cdm sim dress", "mask=" .. base(mask and mask.texture), "sweep=" .. base(one.Cooldown.swipeTexture),
        "cd=" .. tostring(one.Cooldown.start) .. "+" .. tostring(one.Cooldown.duration),
        "swipe=" .. tostring(one.Cooldown.drawSwipe),
        "grey=" .. tostring(one.Icon.desaturated), "first grey=" .. tostring(Sim.sets.essential.items[1].Icon.desaturated),
        "charges=" .. tostring(one.ChargeCount.Current.text),
        "size=" .. n1(one:GetWidth()))
    -- more Essential, fewer buffs: drawn again
    click("cdm.count.essential.more")
    click("cdm.count.buffs.less")
    sim("cdm sim counts")
    -- the options apply: Square, an arch; Swipe and grey off stay off over our own calls
    ns.SetOption("cdmEShape", "square")
    ns.SetOption("cdmELayout", "arch")
    ns.SetOption("cdmESwipe", false)
    ns.SetOption("cdmEDesat", false)
    Sim.Draw()
    local grey = false
    for _, item in ipairs(Sim.sets.essential.items) do grey = grey or item.Icon.desaturated == true end
    print("cdm sim options", "rim=" .. base(one.all_ and (function()
            for _, r in ipairs({ one:GetRegions() }) do
                if r.kind == "Texture" and r.layer == "BACKGROUND" then return r.texture end
            end
        end)()), "sweep=" .. tostring(one.Cooldown.drawSwipe), "any grey=" .. tostring(grey))
    sim("cdm sim arch")
    ns.SetOption("cdmEShape", "round")
    ns.SetOption("cdmELayout", "bar")
    ns.SetOption("cdmESwipe", true)
    ns.SetOption("cdmEDesat", true)
    print("cdm sim look back", "sweep=" .. tostring(one.Cooldown.drawSwipe),
        "first grey=" .. tostring(Sim.sets.essential.items[1].Icon.desaturated))
    -- with no game viewer (its addon not loaded), ours still take the options
    local uv = D.viewers.utility
    D.viewers.utility = nil
    ns.SetOption("cdmUShape", "bare")
    local u1 = Sim.sets.utility.items[1]
    local urim
    for _, r in ipairs({ u1:GetRegions() }) do
        if r.kind == "Texture" and r.layer == "BACKGROUND" then urim = r end
    end
    print("cdm sim no viewer", "utility rim=" .. (urim and urim.shown ~= false and base(urim.texture) or "hidden"))
    D.viewers.utility = uv
    ns.SetOption("cdmUShape", "round")
    ns.SetOption("cdmESize", 60)
    print("cdm sim size 60", "icon=" .. n1(one:GetWidth()), "holder=" .. n1(D.holders.essential:GetWidth()))
    ns.SetOption("cdmESize", 44)
    -- buffs coming and going: one gone, the rest close ranks; with gaps kept, not
    local was = now
    local b1 = Sim.sets.buffs.items[1].sim
    now = b1.start + b1.dur + 0.5
    Sim.Draw()
    sim("cdm sim buff gone")
    ns.SetOption("cdmBGaps", false)
    sim("cdm sim buff gone, gaps kept")
    ns.SetOption("cdmBGaps", true)
    now = b1.start + b1.dur + b1.gone + 0.5
    Sim.Draw()
    print("cdm sim buff back", "up=" .. tostring(Sim.sets.buffs.items[1].shown ~= false),
        "from=" .. tostring(Sim.sets.buffs.items[1].Cooldown.start == now))
    now = was
    -- cooling off: no sweeps, no grey; out of range on
    click("cdm.cooling")
    click("cdm.away")
    local cds, tinted = {}, 0
    for _, item in ipairs(Sim.sets.essential.items) do
        table.insert(cds, tostring(item.Cooldown.duration))
        tinted = tinted + (item.OutOfRange.shown and 1 or 0)
    end
    print("cdm sim still", "durations=" .. table.concat(cds, ","), "out of range=" .. tinted)
    click("cdm.cooling")
    click("cdm.away")
    -- Minimal OoC Mode: faded until the panel plays a fight
    local hadMin, hadAlpha = ns.db.cdmMinimal, ns.db.cdmMinimalAlpha
    ns.SetOption("cdmMinimalAlpha", 0.2)
    ns.SetOption("cdmMinimal", true)
    local out1 = Sim.sets.essential.root:GetAlpha()
    click("cdm.combat")
    print("cdm sim combat", "out=" .. n1(out1), "in=" .. n1(Sim.sets.essential.root:GetAlpha()),
        "viewer=" .. n1(e:GetAlpha()))
    click("cdm.combat")
    ns.SetOption("cdmMinimal", hadMin)
    ns.SetOption("cdmMinimalAlpha", hadAlpha)
    -- your spells: the viewers' own, in their order (the Cooldown Manager's, not the frames')
    for i, item in ipairs(e.items) do item.layoutIndex = #e.items - i + 1 end
    click("cdm.source.yours")
    print("cdm sim yours panel", "count less=" .. tostring(spb["cdm.count.essential.less"]:IsEnabled()),
        "again=" .. tostring(spb["cdm.again"]:IsEnabled()))
    sim("cdm sim yours")
    -- the tooltip names the spell, and is gone with Tooltips off
    local first = Sim.sets.essential.items[1]
    local function tip()
        GameTooltip:Hide()
        first.scripts.OnEnter(first)
        return tostring(GameTooltip.shown) .. "(" .. tostring(GameTooltip.owner == first) .. ")"
    end
    local tipOn = tip()
    ns.SetOption("cdmETips", false)
    print("cdm sim tooltips", "on=" .. tipOn, "off=" .. tip())
    ns.SetOption("cdmETips", true)
    GameTooltip:Hide()
    -- ended: ours gone, the viewers back
    click("cdm.end")
    print("cdm sim ended", "simCdm=" .. tostring(ns.db.simCdm), "panel=" .. tostring(sp.shown ~= false),
        "running=" .. tostring(Sim.Running()))
    sim("cdm sim after")
    print("cdm sim bars after", "viewer=" .. n1(D.viewers.bars:GetAlpha()),
        "ours=" .. tostring(Sim.sets.bars.root.shown ~= false), "game's on the holder=" .. tostring(
            (W.viewers.BuffBarCooldownViewer.items[2].points.CENTER or {})[1] == D.holders.bars))
    for i, item in ipairs(e.items) do item.layoutIndex = i end
    holders("cdm holders after sim")
    -- the window's gear menu: the simulation's switch under the game's
    -- entries, while both parts are on
    ;(function()
        local had = ns.db.simCdm
        local text, clicks = harnessMenu("COOLDOWN_VIEWER_SETTINGS_MENU")
        print("cdm gear menu", text ~= "" and text or "none")
        clicks[ns.L["Simulate cooldowns"]]()
        text, clicks = harnessMenu("COOLDOWN_VIEWER_SETTINGS_MENU")
        print("cdm gear menu ticked", text, "simCdm=" .. tostring(ns.db.simCdm),
            "panel=" .. tostring(_G.MedalUICdmSimPanel and _G.MedalUICdmSimPanel:IsShown()))
        clicks[ns.L["Simulate cooldowns"]]()
        ns.SetOption("cdmDisplay", false)
        text = harnessMenu("COOLDOWN_VIEWER_SETTINGS_MENU")
        print("cdm gear menu, medallions off", text ~= "" and text or "none")
        ns.SetOption("cdmDisplay", true)
        ns.SetOption("simCdm", had)
    end)()
    -- (2026-12-05) the last seconds' evaluation refused (a secret the client
    -- would not hand on): the number back to its own colour, no throb
    if harnessCdmLast then
        ns.SetOption("cdmECdColor", true)
        ns.SetOption("cdmEPulse", true)
        harnessCdmLast.cd:SetCooldown(500, 20)
        harnessCdmLeft = 2
        harnessCdmLast.last("2 s left, again")
        harnessCdmEvalFails = true
        harnessCdmLast.last("evaluation refused")
        harnessCdmEvalFails = nil
        ns.SetOption("cdmECdColor", false)
        ns.SetOption("cdmEPulse", false)
    end
    -- (2026-12-05) the tracked bars' texts: colours, a thick outline, nudges
    do
        local bar = W.viewers.BuffBarCooldownViewer.items[1].Bar
        local function texts(tag)
            local function one(fs, pt)
                local p = fs.points[pt]
                return string.format("%.2f,%.2f,%.2f %s %s %s,%s", fs.textColor and fs.textColor[1] or -1,
                    fs.textColor and fs.textColor[2] or -1, fs.textColor and fs.textColor[3] or -1,
                    tostring(fs.font and fs.font[3]), pt, n1(p and p[3] or 0),
                    n1(p and p[4] or 0))
            end
            print("cdm bar texts " .. tag, "name " .. one(bar.Name, "LEFT"), "time " .. one(bar.Duration, "RIGHT"))
        end
        texts("as drawn")
        ns.SetOption("cdmTNameColour", "ff80ff80")
        ns.SetOption("cdmTTimeColour", "ffff4040")
        ns.SetOption("cdmTOutline", "THICKOUTLINE")
        ns.SetOption("cdmTNameX", 4)
        ns.SetOption("cdmTNameY", 2)
        ns.SetOption("cdmTTimeX", -3)
        texts("dressed")
        for _, k in ipairs({ "NameX", "NameY", "TimeX" }) do ns.SetOption("cdmT" .. k, 0) end
        ns.SetOption("cdmTNameColour", "fff2ead2")
        ns.SetOption("cdmTTimeColour", "fff2ead2")
        ns.SetOption("cdmTOutline", "OUTLINE")
    end
    -- (2026-12-05, the user's: "show only when the cooldown is active") an
    -- icon there only while the game greys it (its own cooldown): by the
    -- game's calls, a secret one handed on; all whole in Edit Mode
    do
        local e1, e2 = e.items[1], e.items[2]
        local function only(tag)
            print("cdm only cooling " .. tag, "first=" .. tostring(e1.alpha) .. (e1.alphaSecret and " (secret)" or ""),
                "second=" .. tostring(e2.alpha))
        end
        e1.Icon:SetDesaturated(false)
        e2.Icon:SetDesaturated(false)
        ns.SetOption("cdmEOnlyCooling", false)
        only("off")
        ns.SetOption("cdmEOnlyCooling", true)
        only("on, both ready")
        e1.Icon:SetDesaturated(true)
        only("the first cooling")
        local s1 = secret()
        rawset(s1, "v", true)
        e1.Icon:SetDesaturated(s1)
        only("the first, in combat, cooling")
        s1 = secret()
        rawset(s1, "v", false)
        e1.Icon:SetDesaturated(s1)
        only("the first, in combat, ready")
        local cw = _G.CooldownViewerSettings
        local had = cw.shown
        cw:Show()
        only("the Cooldown Manager open")
        cw:Hide()
        only("the Cooldown Manager shut")
        if had then cw:Show() end
        -- (2026-12-06, the user's: hidden icons "have their tooltips appear
        -- when I mouseover them") the pointer on one: the game's tooltip
        -- shown, then ours on it: gone while it is out of sight, kept while
        -- it cools; in combat (the secret) none, and never a secret alpha on it
        local function hover(tag)
            GameTooltip:SetOwner(e1, "ANCHOR_RIGHT")
            GameTooltip:Show()
            GameTooltip.alpha, GameTooltip.alphaSecret = 1, nil
            -- (2026-12-09) as the game: a secret boolean's type is "boolean"
            -- (a type test let it through to a boolean test, which raised)
            local realType = type
            type = function(v)
                if isSecret(v) and realType(rawget(v, "v")) == "boolean" then return "boolean" end
                return realType(v)
            end
            if e1.scripts.OnEnter then e1.scripts.OnEnter(e1) end
            type = realType
            local shown, a = GameTooltip.shown, GameTooltip.alpha
            if e1.scripts.OnLeave then e1.scripts.OnLeave(e1) end
            print("cdm only cooling tooltip " .. tag, "item alpha=" .. tostring(e1.alpha), "shown=" .. tostring(shown),
                "alpha=" .. tostring(a) .. (GameTooltip.alphaSecret and " (secret)" or ""),
                "after leaving=" .. tostring(GameTooltip.alpha))
            GameTooltip:Hide()
        end
        e1.Icon:SetDesaturated(false)
        hover("ready, hidden")
        e1.Icon:SetDesaturated(true)
        hover("cooling, shown")
        s1 = secret()
        rawset(s1, "v", false)
        e1.Icon:SetDesaturated(s1)
        hover("in combat, ready")
        s1 = secret()
        rawset(s1, "v", true)
        e1.Icon:SetDesaturated(s1)
        hover("in combat, cooling")
        ns.SetOption("cdmEOnlyCooling", false)
        e1.Icon:SetDesaturated(false)
        hover("the option off, ready")
        only("off again")
        e1.Icon:SetDesaturated(false)
    end
end)() end
return true
