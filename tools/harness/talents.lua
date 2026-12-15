-- tools/harness/talents.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local classOf, events, ns, pass = H.classOf, H.events, H.ns, H.pass
if pass.talent then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local T = talentWorld
    local W = ns.talents
    local w = _G.MedalUITalents
    print("talents", "window=" .. tostring(w ~= nil), "setting=" .. tostring(ns.db.talents))
    if not w then return end
    local book = _G.MedalUISpellbook
    local function frame()
        bookWorld.Tick()
        if w.shown and w.scripts.OnUpdate then w.scripts.OnUpdate(w, 0) end
    end
    local function where(r)
        local point, p = next(r.points)
        if not point then return "nowhere" end
        return string.format("%s %s %s %d,%d", point, p[1] and (p[1].name or (p[1] == r.parent and "parent")
            or "?") or "-", p[2] or "-", p[3] or 0, p[4] or 0)
    end
    local function state(tag)
        local p = W.Current()
        print(tag, "shown=" .. tostring(w.shown), "book=" .. tostring(book and book.shown),
            "blizzard=" .. tostring(PlayerSpellsFrame and PlayerSpellsFrame.shown),
            "parked=" .. tostring(PlayerSpellsFrame and PlayerSpellsFrame.parent == ns.hidden),
            "page=" .. (p and p.key or "none"))
    end
    -- (2026-11-21) the trees' tabs are the panel's: name, count, held,
    -- width; and the head as it reads (the window's name, no count)
    local function tabs(tag)
        local list = {}
        local p = W.Current()
        local c = p and p.console
        for i, cell in ipairs(c and c.cells or {}) do
            if cell:IsShown() then
                local page
                for _, q in ipairs(W.pages) do if q.tree == i then page = q end end
                table.insert(list, tostring(cell.name.text) .. (cell.line:IsShown() and "*" or "")
                    .. "@" .. cell.points.TOPLEFT[3] .. "+" .. cell.w .. " ~" .. cell.name.points.CENTER[3]
                    .. "/" .. tostring(cell.name.font and cell.name.font[2]) .. " " .. tostring(cell.count.text)
                    .. " gem=" .. (cell.gem.stone.color and string.format("%.2f", cell.gem.stone.color[1]) or "-") .. "[" .. tostring(page and page.tip) .. "]")
            end
        end
        local h = W.dropdown and W.dropdown.head
        print(tag, table.concat(list, " "), h and ("head=" .. tostring(h.label.text) .. " count="
            .. tostring(h.count.text) .. " chevron=" .. tostring(h.chevron:IsShown()) .. " glyph="
            .. tostring(h.icon.texture):match("[^\\]+$")) or "head=-")
    end
    -- a tree viewed by its tab in the panel (the page's own, as a player)
    local function view(page)
        local c = W.Current().console
        local cell = c and c.cells[page.tree]
        if cell then cell.scripts.OnClick(cell) else print("talents no tab for " .. page.key .. ": selected") W.Select(page) end
        if W.Current() ~= page then print("talents tab click did not view " .. page.key) W.Select(page) end
    end
    local function c3(c) return c and string.format("%.2f", c[1]) or "-" end
    local function tree(tag)
        local p = W.Current()
        local list = {}
        for _, b in ipairs(p.nodes) do
            if b.shown and b.node then
                local pt = b.points.CENTER
                table.insert(list, string.format("%s@%d,%d %s%s edge=%s", b.talent.name, pt[3], -pt[4], b.rank.text,
                    b.icon.desaturated and " dim" or "", c3(b.edge.color))
                    .. (b.halo.shown and string.format(" halo=%.2f", b.halo.color[4]) or ""))
            end
        end
        print(tag, "body=" .. p.body.w .. "x" .. p.body.h, table.concat(list, " | "))
        local lines = {}
        for _, l in ipairs(p.edges) do
            if l.shown then
                table.insert(lines, l.from[2].talent.name .. ">" .. l.to[2].talent.name .. "(" .. c3(l.color) .. ")")
            end
        end
        print(tag .. " lines", table.concat(lines, " "))
    end
    local function foot(tag)
        local p = W.Current()
        local d = p.details
        print(tag, d.nothing.shown and ("nothing: " .. d.nothing.text)
            or (d.title.text .. " | " .. d.sub.text .. " | " .. d.text.text), "points=" .. TalentConsole(p.console),
            "apply=" .. tostring(p.apply.on), "reset=" .. tostring(p.reset.on))
        local specs = {}
        for _, b in ipairs(p.specs) do
            table.insert(specs, b.label.text .. (b.mark.shown and "*" or "") .. "(" .. c3(b.label.textColor)
                .. (b.enabled and "" or ",off") .. ")")
        end
        print(tag .. " margin", table.concat(specs, " "), "activate=" .. tostring(p.margin.byKey.activate ~= nil),
            "calls=" .. table.concat(T.calls, ","))
    end
    local function node(name)
        for _, b in ipairs(W.Current().nodes) do
            if b.shown and b.talent.name == name then return b end
        end
    end
    local function click(name, button)
        local b = node(name)
        b.scripts.OnClick(b, button or "LeftButton")
        frame()
    end
    local function pageOf(key)
        for _, p in ipairs(W.pages) do
            if p.key == key then return p end
        end
    end

    -- a talent's tooltip, as its lines
    local function tip(tag, name)
        local lines = {}
        local set, add = GameTooltip.SetText, GameTooltip.AddLine
        GameTooltip.SetText = function(_, t, r) lines = { t .. string.format("(%.2f)", r or 1) } end
        GameTooltip.AddLine = function(_, t, r)
            table.insert(lines, t .. ((r or 1) ~= 1 and string.format("(%.2f)", r) or ""))
        end
        local b = node(name)
        b.scripts.OnEnter(b)
        GameTooltip.SetText, GameTooltip.AddLine = set, add
        print(tag, table.concat(lines, " | "), tipSpec())
    end
    -- the points' row: where it, its text and its buttons stand
    local function row(tag)
        local p = W.Current()
        local c = p.console
        -- the row laid out at a width (the stub's frames have none of their own)
        c.row.w = 600
        c.row.scripts.OnSizeChanged(c.row)
        local function at(b)
            local q = b.points.TOPLEFT
            return string.format("%s@%s,%s %dx%d", b.on and "on" or "off", tostring(q[3]), tostring(q[4]), b.w, b.h)
        end
        print(tag, "h=" .. c.h, "body=" .. tostring(c.parent == p.body), "head=" .. W.head,
            "row=" .. c.row.h, "reset=" .. at(p.reset), "follow=" .. at(p.follow), "apply=" .. at(p.apply),
            "applyWord=" .. c3(p.apply.label.textColor), "resetWord=" .. c3(p.reset.label.textColor))
    end

    -- 1. at login: a tab per tree, in the trees' order
    state("talents.login")
    print("talents.anchor", where(w), "parent=" .. tostring(w.parent == ns.strips[1]))
    -- (2026-11-19) each tree's console in the panel joined under the head;
    -- its readouts parted top to bottom, solid; the tree from just under it
    do
        local p = W.pages[1]
        if p.panel then
            local c = p.console
            print("talents.joined", "under=" .. tostring(p.under) .. " h=" .. tostring(p.panel.h),
                "console in panel=" .. tostring(c and c.parent == p.panel and c.all == p.panel),
                "tabs h=" .. tostring(c.tabs.h) .. " row h=" .. tostring(c.row.h), "over=" .. tostring(p.over),
                "tabless=" .. tostring(p.tabless), "head=" .. tostring(p.heading) .. "/" .. tostring(p.headGlyph))
        else
            print("talents.joined", "not built")
        end
    end
    tabs("talents.tabs")

    -- 2. N opens Blizzard's frame on its talents tab: ours shows, parked
    bookWorld.Toggle("talents")
    frame()
    state("talents.open")
    tree("talents.elemental")
    foot("talents.foot")

    -- the effects: a can-take talent's green glow (pulsing), a maxed one's
    -- gold glow, sheen and inner line, a lit line's halo; and the sounds
    local function fx(tag)
        local p = W.Current()
        local list = {}
        for _, b in ipairs(p.nodes) do
            if b.shown and b.node then
                local a = b.aura
                local c = a.vertex or {}
                table.insert(list, b.talent.name .. "=" .. (a.shown and string.format("%s%.2f",
                    (c[3] or 0) > 0.9 and "blue" or (c[1] or 1) < 0.5 and "green" or "gold", c[4] or -1) or "-")
                    .. (b.pulse and "~" or "") .. (b.sheen.shown and "+sheen" or "")
                    .. (b.inner[1].shown and "+inner" or "") .. ((b.flashUntil or 0) > 0 and "+flash" or ""))
            end
        end
        local lit, halos = 0, 0
        for i, l in ipairs(p.edges) do
            if l.shown then
                if l.color and l.color[4] == 1 then lit = lit + 1 end
                if p.halos[i].shown then halos = halos + 1 end
            end
        end
        print(tag, table.concat(list, " "), "| lit=" .. lit .. " halos=" .. halos)
    end
    local function sounds(tag)
        print(tag, "sounds=" .. (#T.sounds > 0 and table.concat(T.sounds, ",") or "-"))
        T.sounds = {}
    end
    fx("talents.fx")
    -- each tree's ground: its clouds' colour and strength, the shade over them
    do
        local list = {}
        for _, page in ipairs(W.pages) do
            local g = page.ground
            if g then
                local v = g.clouds.vertex or {}
                table.insert(list, string.format("%s=%.2f,%.2f,%.2f@%.2f/%s shade=%.2f/%s grid=%s", page.key,
                    v[1] or -1, v[2] or -1, v[3] or -1, v[4] or -1, tostring(g.clouds.layer and g.clouds.sub),
                    (g.shade.vertex or {})[4] or -1, tostring(g.shade.sub), tostring(g.grid.shown)))
            end
        end
        print("talents.ground", table.concat(list, " "))
        -- (2026-11-26) the window's linen: off over a tree (its ground its
        -- own), on over Plans
        local was, woven = W.Current(), {}
        for _, page in ipairs(W.pages) do
            if page.available then
                W.Select(page)
                woven[#woven + 1] = page.key .. "=" .. tostring(W.window.chrome.linen.shown == true)
                    .. (W.window.chrome.leather.shown and " leather" or "")
            end
        end
        if was then W.Select(was) end
        print("talents.linen", table.concat(woven, " "))
        -- the role by class and place: a mage's are all damage, a paladin's
        -- healer, tank, damage; a class unknown, by place
        local roles = {}
        for _, class in ipairs({ "SHAMAN", "MAGE", "PALADIN", "PRIEST", "DRUID", "NOBODY" }) do
            table.insert(roles, class .. "=" .. W.Role(class, 1) .. "/" .. W.Role(class, 2) .. "/" .. W.Role(class, 3))
        end
        print("talents.roles", table.concat(roles, " "))
    end
    -- the pulse: the can-take glows swing with the time
    local clock = GetTime
    for _, t in ipairs({ 0, 0.4 }) do
        GetTime = function() return 100 + t end
        W.Current().body.scripts.OnUpdate(W.Current().body, 0)
        fx("talents.fx pulse " .. t)
    end
    GetTime = clock
    T.sounds = {}

    -- 3. a click stages a rank; the details read the talent
    click("Concussion")
    fx("talents.fx staged")
    sounds("talents.sounds staged")
    tree("talents.staged")
    foot("talents.staged")
    row("talents.row")
    tip("talents.tip", "Concussion")
    tip("talents.tip words", "Convection")
    tip("talents.tip spell", "Elemental Mastery")
    -- (2026-12-06, the user's) a description not loaded yet: the game's
    -- tooltip has no description line ("Passive" alone) and the spell's own
    -- is empty; each talent's spell asked for as the tree is drawn, and the
    -- tooltip under the pointer drawn again when it comes
    do
        local ctt, cs, timer = C_TooltipInfo.GetTraitEntry, C_Spell, C_Timer
        local loaded, asked = {}, {}
        C_Spell = setmetatable({
            RequestLoadSpellData = function(id) table.insert(asked, id) end,
            IsSpellDataCached = function(id) return loaded[id] or false end,
            GetSpellDescription = function(id) return loaded[id] and cs.GetSpellDescription(id) or "" end,
        }, { __index = cs })
        C_TooltipInfo.GetTraitEntry = function(entry, rank)
            local d = ctt(entry, rank)
            if not d then return d end
            if not loaded[entry] then
                return { lines = { d.lines[1], d.lines[2], { leftText = "Passive" } } }
            end
            return d
        end
        C_Timer = { After = function(_, fn) fn() end }
        W.Refresh()
        frame()
        table.sort(asked)
        print("talents.tip asked", "spells=" .. #asked)
        local b = node("Concussion")
        local wasOver = mouseOver
        mouseOver = b
        tip("talents.tip not loaded", "Concussion")
        local lines = {}
        local set, add = GameTooltip.SetText, GameTooltip.AddLine
        GameTooltip.SetText = function(_, t) lines = { t } end
        GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
        for _, id in ipairs(asked) do
            loaded[id] = true
            fire("SPELL_DATA_LOAD_RESULT", id, true)
        end
        GameTooltip.SetText, GameTooltip.AddLine = set, add
        print("talents.tip loaded", "redrawn=" .. table.concat(lines, " | "))
        -- once asked, not again
        asked = {}
        W.Refresh()
        print("talents.tip asked again", "spells=" .. #asked)
        mouseOver = wasOver
        C_TooltipInfo.GetTraitEntry, C_Spell, C_Timer = ctt, cs, timer
    end
    -- (2026-12-06, the user's) a learned spell to cast drags onto a bar;
    -- a passive, one not learned, in combat or the other spec's: nothing
    do
        local cs, ips = C_Spell, IsPlayerSpell
        local em, conv, conc = node("Elemental Mastery"), node("Convection"), node("Concussion")
        local known = { [em.talent.spell] = true, [conv.talent.spell] = true }
        local picked = {}
        IsPlayerSpell = function(id) return known[id] or false end
        C_Spell = setmetatable({
            IsSpellPassive = function(id) return id ~= em.talent.spell end,
            PickupSpell = function(id) table.insert(picked, T.names[id / 10] or id) end,
        }, { __index = cs })
        local function drag(tag, b)
            picked = {}
            local lines = {}
            local set, add = GameTooltip.SetText, GameTooltip.AddLine
            GameTooltip.SetText = function(_, t) lines = { t } end
            GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
            b.scripts.OnEnter(b)
            GameTooltip.SetText, GameTooltip.AddLine = set, add
            b.scripts.OnDragStart(b)
            print("talents.drag " .. tag, "picked=" .. table.concat(picked, ","), "tip=" .. lines[#lines])
        end
        print("talents.drag registered", "buttons=" .. tostring(em.drag and em.drag[1]))
        drag("learned spell", em)
        drag("passive", conv)
        drag("not learned", conc)
        local lock = InCombatLockdown
        InCombatLockdown = function() return true end
        drag("in combat", em)
        InCombatLockdown = lock
        C_Spell, IsPlayerSpell = cs, ips
    end
    -- a right-click takes it back; a locked talent stages nothing
    click("Concussion", "RightButton")
    sounds("talents.sounds refund")
    click("Elemental Mastery")
    sounds("talents.sounds locked")
    foot("talents.locked")
    -- two ranks, then Reset
    click("Concussion")
    click("Concussion")
    -- a third: its points allocated fill it, the pulse blue, swinging
    click("Concussion")
    do
        local clock = GetTime
        for _, t in ipairs({ 1, 1.4 }) do
            GetTime = function() return 100 + t end
            W.Current().body.scripts.OnUpdate(W.Current().body, 0)
            fx("talents.fx staged full " .. t)
        end
        GetTime = clock
    end
    T.sounds = {}
    W.Current().reset.scripts.OnClick(W.Current().reset)
    frame()
    foot("talents.reset")
    -- a rank, then Apply
    click("Concussion")
    T.sounds = {}
    W.Current().apply.scripts.OnClick(W.Current().apply)
    sounds("talents.sounds apply")
    fire("TRAIT_CONFIG_UPDATED", 1)
    frame()
    sounds("talents.sounds learned")
    fx("talents.fx learned")
    -- the flash fades: gone a moment later
    do
        local now = GetTime()
        GetTime = function() return now + 1 end
        W.Current().body.scripts.OnUpdate(W.Current().body, 0)
        GetTime = clock
        fx("talents.fx flash gone")
    end
    tree("talents.applied")
    foot("talents.applied")

    -- 4. the next tree
    local enh = pageOf("tree2")
    view(enh)
    frame()
    tree("talents.enhancement")
    tabs("talents.tabs")
    do  -- a tab's tip: its tree and its points, outside the window's top
        local cell = W.Current().console.cells[1]
        cell.scripts.OnEnter(cell)
        print("talents.tab tip", tipSpec())
    end
    -- the panel narrowed, and a tree's name too long for its share: the
    -- tabs re-share the width, the long name drops a size or more
    do
        local c = W.Current().console
        local was = C_Traits.GetGroupDisplayInfoByTreeID
        C_Traits.GetGroupDisplayInfoByTreeID = function(...)
            local list = was(...)
            for _, g in ipairs(list) do if g.groupID == 13 then g.displayName = "Restoration of the Earthen Ring" end end
            return list
        end
        W.Refresh()
        local w = c.tabs.w
        c.tabs.w = 360
        local sized = c.tabs.scripts.OnSizeChanged
        if sized then sized(c.tabs) else print("talents.tabs no size script") end
        tabs("talents.tabs narrow")
        C_Traits.GetGroupDisplayInfoByTreeID = was
        c.tabs.w = w
        if sized then sized(c.tabs) end
        tabs("talents.tabs wide again")
    end
    -- Enhancement's deepest talent stands inside the page
    do
        local p, low = W.Current(), 0
        for _, b in ipairs(p.nodes) do
            if b.shown and b.node then low = math.max(low, -b.points.CENTER[4] + 36 / 2) end
        end
        print("talents.inside", "lowest=" .. low, "body=" .. p.body.h, tostring(low <= p.body.h))
    end
    -- (2026-11-23, Forever's hunter tree) a place with a nought too many,
    -- on each axis, stands where its true place does; the rest unmoved
    do
        local p = W.Current()
        local function places()
            local out = {}
            for _, b in ipairs(p.nodes) do
                if b.shown and b.node then
                    out[#out + 1] = b.node.ID .. "@" .. b.points.CENTER[3] .. "," .. b.points.CENTER[4]
                end
            end
            return table.concat(out, " ")
        end
        -- (the hunter's: a nought too many on a column's x, on the deepest
        -- tier's y; a deep tier of a sparse tree is no slip, and stays)
        local across, deep = T.nodes[6], T.nodes[8]
        local before = places()
        across[3] = across[3] * 10
        W.Refresh()
        print("talents.slipped nought, x", "same=" .. tostring(places() == before))
        across[3], deep[4] = across[3] / 10, deep[4] * 10
        W.Refresh()
        local why
        for _, b in ipairs(p.nodes) do if b.shown and b.node and b.node.ID == 8 then why = b.refusal end end
        print("talents.slipped nought, y", "same=" .. tostring(places() == before), "why=" .. tostring(why))
        across[3] = across[3] * 10
        W.Refresh()
        print("talents.slipped nought, both", "same=" .. tostring(places() == before))
        across[3], deep[4] = across[3] / 10, deep[4] / 10
        across[4] = across[4] * 3
        W.Refresh()
        print("talents.slipped nought, a true deep place", "moved=" .. tostring(places() ~= before))
        across[4] = across[4] / 3
        W.Refresh()
        print("talents.slipped nought, back", "same=" .. tostring(places() == before), before)
    end

    -- 5. Secondary: not learned, then learned; it reads, and Activate
    local sec = W.Current().specs[2]
    sec.scripts.OnClick(sec)
    frame()
    foot("talents.no secondary")
    click("Ancestral Knowledge")
    click("Ancestral Knowledge", "RightButton")
    foot("talents.no secondary click")
    T.groups = 2
    -- (2026-12-06, the user's) a click on Secondary casts the switch too;
    -- until it lands, the tree reads
    T.calls = {}
    sec.scripts.OnClick(sec)
    frame()
    print("talents.secondary pressed", "calls=" .. table.concat(T.calls, ","))
    tree("talents.secondary")
    foot("talents.secondary")
    click("Ancestral Knowledge")
    foot("talents.secondary click")
    -- the cast landed
    T.active = 2
    fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
    frame()
    foot("talents.activated")
    local prim = W.Current().specs[1]
    T.calls = {}
    prim.scripts.OnClick(prim)
    frame()
    foot("talents.primary viewed")
    print("talents.primary pressed", "calls=" .. table.concat(T.calls, ","))
    -- the one in use pressed: nothing cast
    T.calls = {}
    sec.scripts.OnClick(sec)
    frame()
    print("talents.in use pressed", "calls=" .. table.concat(T.calls, ","))
    prim.scripts.OnClick(prim)
    frame()
    -- in combat: only the view turns
    local lock = InCombatLockdown
    InCombatLockdown = function() return true end
    T.calls = {}
    prim.scripts.OnClick(prim)
    print("talents.combat pressed", "calls=" .. table.concat(T.calls, ","), "viewing primary")
    InCombatLockdown = lock
    prim.scripts.OnClick(prim)
    frame()
    -- (2026-12-06, the user's report) every page gone for a moment (the
    -- switch's PLAYER_TALENT_UPDATE, Retab) and its event after: no error,
    -- its events let go; back when they are
    do
        local avail, was = {}, W.Current()
        for _, pg in ipairs(W.pages) do avail[pg] = pg.Available; pg.Available = function() return false end end
        W.Retab()
        local ok, err = pcall(fire, "PLAYER_TALENT_UPDATE")
        print("talents.no page left", "event ok=" .. tostring(ok), ok and "" or tostring(err),
            "current=" .. tostring(W.Current() ~= nil))
        for pg, f in pairs(avail) do pg.Available = f end
        W.Retab()
        frame()
        print("talents.pages back", "current=" .. tostring(W.Current() ~= nil))
        W.Select(was)
        frame()
    end

    -- 6. combat: it reads, and changes nothing
    T.active = 1
    fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
    frame()
    -- the spec changed elsewhere: the window turns to the one in use
    prim.scripts.OnClick(prim)
    frame()
    T.active = 2
    fire("ACTIVE_TALENT_GROUP_CHANGED", 2, 1)
    frame()
    foot("talents.swapped elsewhere")
    T.active = 1
    fire("ACTIVE_TALENT_GROUP_CHANGED", 1, 2)
    frame()
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    frame()
    click("Ancestral Knowledge")
    foot("talents.combat")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    frame()
    foot("talents.after combat")

    -- 7. the plan. Elemental, with Convection 5/5 and Concussion 1/3 learned
    local elemT = pageOf("tree1")
    view(elemT)
    frame()
    -- the plans kept for a specialisation: each name, its talents, the
    -- active one starred
    local function plan(tag, spec)
        local b = MedalUICharDB.talentPlans and MedalUICharDB.talentPlans[spec or 1]
        local list = {}
        for k, kept in ipairs(b and b.list or {}) do
            local names = {}
            for _, id in ipairs(kept.steps) do table.insert(names, T.names[id]) end
            table.insert(list, kept.name .. (k == b.active and "*" or "") .. " " .. #names .. ": "
                .. table.concat(names, ", "))
        end
        print(tag, #list == 0 and "none" or table.concat(list, " / "))
    end
    local function strip(tag)
        local p = W.Current()
        local g = p.ground
        local function on(b) return b.shown == false and "hidden" or tostring(b.on) end
        print(tag, "points=" .. TalentConsole(p.console), "plan=" .. (p.exit.shown and "on" or "off"),
            "ground=" .. (g.grid.shown and "grid" or "") .. (g.clouds.shown ~= false and "clouds" or ""),
            "follow=" .. on(p.follow), "exit=" .. on(p.exit), "checkpoint=" .. on(p.checkpoint),
            "save=" .. on(p.save), "name=" .. (p.name.shown and tostring(p.name.text) or "off"),
            "details=" .. (p.details.nothing.shown and "-" or tostring(p.details.title.text) .. " | "
                .. tostring(p.details.sub.text)),
            "row=" .. (p.planLine.shown ~= false and tostring(p.planLine.text) or "off"))
    end
    local function press(b)
        b.scripts.OnClick(b, "LeftButton")
        frame()
    end
    -- the plan's mode on (Create Plan, on the plans' page, back to the
    -- tree it was opened from) or off (Exit plan)
    local function toggle()
        local p = W.Current()
        if p.exit and p.exit.shown then
            press(p.exit)
        else
            press(p.plans)
            press(pageOf("plans").create)
        end
    end
    -- Save plan, its name typed and Enter pressed
    local function save(name)
        press(elemT.save)
        local box = elemT.name
        print("talents.plan name offered", "shown=" .. tostring(box.shown), "text=" .. tostring(box.text),
            "focus=" .. tostring(box:HasFocus()), "highlighted=" .. tostring(box.highlighted))
        box:SetText(name)
        box.scripts.OnEnterPressed(box)
        frame()
    end
    -- Plan: a simulation from nothing, the talents learned (Convection 5/5,
    -- Concussion 1/3, Call of Flame) left out
    T.committed[1][3] = 1
    toggle()
    plan("talents.plan none kept")
    tree("talents.plan tree")
    -- the chrome: the points' row over the tree, the plan's in the foot
    -- (no chevron folds it), the buttons soft (each texture's alpha: edge,
    -- well, mark, glow), a hairline before Plans
    do
        local function face(b)
            local a = {}
            for _, t in ipairs({ b:GetRegions() }) do
                if t.color then table.insert(a, string.format("%.2f", t.color[4] or 1)) end
            end
            return table.concat(a, ",")
        end
        local function row(b)
            -- the frame the button stands in that hangs from the foot or the
            -- body (the console's column hangs from the console)
            local h = b.parent
            while h.parent and h.parent ~= elemT.foot and h.parent ~= elemT.body do h = h.parent end
            local host = h.parent == elemT.foot and "foot" or h.parent == elemT.body and "body" or "?"
            return host .. (h.points.TOPLEFT and string.format("%d", -h.points.TOPLEFT[4]) or "?")
        end
        print("talents.chrome", "exit@" .. row(elemT.exit), "checkpoint@" .. row(elemT.checkpoint),
            "save@" .. row(elemT.save), "name@" .. row(elemT.name), "console@" .. row(elemT.console.number),
            "reset@" .. row(elemT.reset), "apply@" .. row(elemT.apply), "follow@" .. row(elemT.follow),
            "face=" .. face(elemT.exit), "margin=" .. face(elemT.specs[1]),
            "row=" .. (function()
                -- the margin's buttons, joined (left+width), and the divider;
                -- the band as wide as the game makes it (the harness resolves
                -- no width from two anchors): the window less the medallion's
                -- room
                local m, t = elemT.margin, {}
                m.w = W.window.w - (ns.stripWell.x + ns.stripLayout.ringRadius + 5)
                m:Layout()
                for _, b in ipairs(m.buttons) do
                    if b.shown then table.insert(t, b.data.label .. "@" .. b.points.TOPLEFT[3] .. "+" .. b.w) end
                end
                for _, g in ipairs(m.gaps) do table.insert(t, "gap@" .. g) end
                return table.concat(t, " ") .. " h=" .. m.h
            end)())
        -- (2026-11-25, the user's pick A of /workspace/tabs-mock-sheet.png)
        -- the band's buttons engraved slots in a sunk tray: each its slot,
        -- in from the band's top and foot; the held one's lip gold, its
        -- face and underline shown, the others' lip gold_d
        do
            local t = {}
            for _, b in ipairs(elemT.margin.buttons) do
                if b.shown then
                    local v = b.slot and b.slot[1].vertex
                    table.insert(t, string.format("%s%s y=%s h=%s lip=%s held=%s under=%s", b.slotOn and "*" or "",
                        b.data.label, tostring(b.points.TOPLEFT[4]), tostring(b.h),
                        v and string.format("%.2f", v[1]) or "-", tostring(b.slotHeld and b.slotHeld.shown),
                        tostring(b.slotUnder and b.slotUnder[1].shown)))
                end
            end
            -- (2026-12-13, the user's: "just border highlight") the held mark a
            -- 1 px gold border round the slot: four lines, no texture, no glow
            ;(function()
                local f = CreateFrame("Button")
                f:SetSize(40, 28)
                ns.reskin.Slot(f)
                ns.reskin.Under(f, 16)
                local g = f.slotUnder
                local ws = {}
                for _, t in ipairs(g) do table.insert(ws, tostring(t.w) .. "x" .. tostring(t.h)) end
                ns.reskin.Held(f, true)
                local on = g[1].shown
                ns.reskin.Held(f, false)
                print("slot border", "pieces=" .. #g, "sizes=" .. table.concat(ws, ","),
                    "at=" .. tostring(g[1].points.TOPLEFT and g[1].points.TOPLEFT[1] == f),
                    "tex=" .. tostring(g[1].texture), "held=" .. tostring(on), "let go=" .. tostring(g[1].shown))
            end)()
            print("talents.chrome engraved", "slots=" .. #(elemT.margin.buttons[1].slot or {}),
                "recess=" .. tostring(elemT.margin.recess and #elemT.margin.recess) .. " (its gold edge: 4)",
                table.concat(t, " | "))
        end
        local hint = elemT.planLine
        print("talents.chrome foot", "height=" .. elemT.footHeight, "shown=" .. tostring(elemT.foot.shown),
            "chevron=" .. tostring(W.window.chevron ~= nil), "hint@" .. tostring(hint.parent == elemT.foot and "foot"
                or "?") .. " " .. hint.points.BOTTOMLEFT[3] .. "," .. hint.points.BOTTOMLEFT[4] .. ">"
                .. hint.points.BOTTOMRIGHT[3], "name@" .. (elemT.name.parent == elemT.console.say
                    and "console" or "?"))
    end
    strip("talents.plan fresh")
    -- the draft: Convection's points, of one talent only
    click("Convection")
    click("Convection")
    strip("talents.plan draft")
    -- in the mode only the draft's talent glows (pulsing)
    fx("talents.fx plan draft")
    click("Concussion")
    foot("talents.plan draft refused")
    tip("talents.plan draft tip", "Concussion")
    -- Save plan waits for the checkpoint
    press(elemT.save)
    strip("talents.plan save refused")
    -- the draft's own last point off, then on again, and every rank
    click("Convection", "RightButton")
    strip("talents.plan draft less")
    for _ = 1, 5 do click("Convection") end
    foot("talents.plan every rank")
    press(elemT.checkpoint)
    strip("talents.plan checkpoint")
    -- the gate: 8 points in Elemental (the condition's), 5 planned
    click("Elemental Mastery")
    foot("talents.plan gate why")
    tip("talents.plan tip", "Elemental Mastery")
    for _ = 1, 3 do click("Concussion") end
    press(elemT.checkpoint)
    click("Elemental Mastery")
    press(elemT.checkpoint)
    click("Call of Flame")
    tree("talents.plan full")
    strip("talents.plan full")
    -- a rank of Convection off its checkpoint: Call of Flame (the draft)
    -- needs it whole, and Elemental Mastery the gate's point, so both go
    click("Convection", "RightButton")
    tree("talents.plan cascade tree")
    strip("talents.plan cascade")
    -- Convection again: one point, its own checkpoint's run going on
    click("Convection")
    press(elemT.checkpoint)
    -- the cap: the top level less 9
    GetMaxLevelForPlayerExpansion = function() return 17 end
    click("Elemental Mastery")
    foot("talents.plan cap why")
    GetMaxLevelForPlayerExpansion = nil
    click("Elemental Mastery")
    press(elemT.checkpoint)
    -- the tiers' own gate where no condition says: Shamanistic Focus, six
    -- tiers down, wants 30 in Enhancement
    local enhT = pageOf("tree2")
    view(enhT)
    frame()
    click("Shamanistic Focus")
    foot("talents.plan tier gate")
    view(elemT)
    frame()
    -- nothing kept until Save plan: the name offered, Enter keeps it
    plan("talents.plan unsaved")
    save("Fire")
    plan("talents.plan saved")
    strip("talents.plan saved")
    -- Escape keeps nothing; a blank name keeps nothing
    press(elemT.save)
    elemT.name.scripts.OnEscapePressed(elemT.name)
    frame()
    strip("talents.plan escaped")
    save("   ")
    plan("talents.plan blank")
    -- (2026-12-07, the user's) Save again, the box open: kept under the
    -- name in it, not offered afresh. The press takes the box's focus,
    -- the pointer on Save: the box stays for that click.
    press(elemT.save)
    elemT.name:SetText("Fire")
    local overSave = elemT.save.IsMouseOver
    elemT.save.IsMouseOver = function() return true end
    elemT.name.scripts.OnEditFocusLost(elemT.name)
    print("talents.plan twice open", "name=" .. (elemT.name.shown and tostring(elemT.name.text) or "off"))
    press(elemT.save)
    elemT.save.IsMouseOver = overSave
    frame()
    plan("talents.plan saved twice")
    strip("talents.plan saved twice")
    -- a point added while the name is asked for: Enter keeps nothing until
    -- it is checkpointed
    press(elemT.save)
    click("Call of Flame")
    elemT.name:SetText("Draft")
    elemT.name.scripts.OnEnterPressed(elemT.name)
    frame()
    plan("talents.plan draft unsaved")
    click("Call of Flame", "RightButton")
    -- the box goes with the mode
    press(elemT.save)
    toggle()
    strip("talents.plan box left")
    toggle()
    -- out of the mode: the active plan's glow, the next brightest; Follow
    -- stages the next entries for Apply
    elemT.chosen = nil
    toggle()
    tree("talents.plan glow")
    strip("talents.plan next")
    T.calls = {}
    T.sounds = {}
    press(elemT.follow)
    sounds("talents.sounds followed")
    tree("talents.followed")
    strip("talents.followed")
    foot("talents.followed")
    press(elemT.reset)
    -- one point left: Follow stages one
    local points = T.points
    T.points = T.points - 4       -- 7 spent: one left
    T.calls = {}
    press(elemT.follow)
    print("talents.followed one", table.concat(T.calls, ","))
    press(elemT.reset)
    T.points = points
    -- Shift-click (2026-11-16): the talent's spell linked, the chat opened
    -- with it (no box open), nothing learned or planned
    ;(function()
        local opened, open, util, insert, active = {}, ChatFrame_OpenChat, ChatFrameUtil, ChatEdit_InsertLink,
            ChatEdit_GetActiveWindow
        local modified, getLink = IsModifiedClick, C_Spell.GetSpellLink
        ChatFrameUtil, ChatEdit_GetActiveWindow = nil, function() return nil end
        ChatEdit_InsertLink = function() return false end
        ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
        C_Spell.GetSpellLink = function(id) return "spell:" .. tostring(id) end
        IsModifiedClick = function(action) return action == "CHATLINK" end
        local calls = T.calls
        T.calls = {}
        click("Concussion")
        local made = table.concat(T.calls, ",")
        T.calls = calls
        IsModifiedClick, C_Spell.GetSpellLink = modified, getLink
        ChatFrameUtil, ChatEdit_InsertLink, ChatEdit_GetActiveWindow = util, insert, active
        ChatFrame_OpenChat = open
        print("talents.shift-click", "opened=" .. table.concat(opened, ","), "calls=" .. made)
    end)()
    -- talents staged are not the plan's: Apply and Reset wait out the mode
    click("Concussion")
    toggle()
    foot("talents.plan staged")
    toggle()
    press(elemT.reset)
    -- unsaved work is lost: leaving the mode, closing the window, or
    -- viewing the other specialisation
    toggle()
    click("Concussion")
    toggle()
    toggle()
    strip("talents.plan left unsaved")
    click("Concussion")
    W.window:Hide()
    W.window:Show()
    frame()
    strip("talents.plan window closed")
    T.groups = 2
    toggle()
    click("Concussion")
    local sec2 = W.Current().specs[2]
    press(sec2)
    strip("talents.plan secondary")
    plan("talents.plan kept still")
    -- its own plans; Follow stages nothing in talents not in use
    toggle()
    click("Convection")
    press(elemT.checkpoint)
    save("Water")
    toggle()
    T.calls = {}
    press(elemT.follow)
    print("talents.plan secondary follow", "calls=" .. table.concat(T.calls, ","))
    plan("talents.plan secondary kept", 2)
    local prim2 = W.Current().specs[1]
    press(prim2)
    -- Plans: the plans kept and the active one's checkpoints, no tab
    local ord = pageOf("plans")
    print("talents.plans tab", tostring(ord.tab ~= nil))
    press(elemT.plans)
    local function plans(tag)
        local p = W.Current()
        local list = {}
        -- heads and checkpoints in the list's order, each at its top
        for _, h in ipairs(p.heads) do
            if h.shown then
                table.insert(list, { -h.points.TOPLEFT[4], string.format("[%s %s%s | %s%s]@%d",
                    (h.fold.rotation or 0) == 0 and "v" or ">", h.name.text, "(" .. c3(h.name.textColor) .. ")", h.count.text, h.use.shown and " Use" or "", -h.points.TOPLEFT[4]) })
            end
        end
        for _, l in ipairs(p.labels) do
            if l.shown then
                table.insert(list, { -l.points.TOPLEFT[4], string.format("{%s|%s|%s|%s|%s}@%d", l.at.text, l.name.text,
                    l.goal.text, l.progress.text, l.spec.text, -l.points.TOPLEFT[4]) })
            end
        end
        for _, r in ipairs(p.rows) do
            if r.shown then
                table.insert(list, { -r.points.TOPLEFT[4], string.format("%s|%s|%s|%s|%s%s a%.2f@%d", r.at.text, r.name.text,
                    r.goal.text, (r.progress.shown and r.progress.text or "") .. (r.tick.shown and "✓" or ""),
                    tostring(r.spec.texture), r.mark.shown and " <" or "", r.alpha or 1, -r.points.TOPLEFT[4]) })
            end
        end
        table.sort(list, function(a, b) return a[1] < b[1] end)
        for k, e in ipairs(list) do list[k] = e[2] end
        print(tag, "page=" .. p.key, "list@" .. string.format("%d", -p.list.scroll.parent.points.TOPLEFT[4]),
            "edit=" .. tostring(p.edit.shown) .. "@" .. (p.edit.parent.parent == p.foot and "foot" or "?")
                .. string.format("%d", -p.edit.parent.points.TOPLEFT[4]),
            "remove=" .. tostring(p.remove.shown) .. "(" .. p.remove.label.text .. ")",
            "plans=" .. tostring(p.plans.mark.shown), "rows: " .. table.concat(list, "; "))
        print(tag .. " foot", p.hint.text, "foot=" .. p.footHeight .. "/" .. tostring(p.foot.shown))
        -- the heads' plates and the rows' stripes and threads, top down (as
        -- harnessLook writes a shared list's)
        local look = {}
        for _, h in ipairs(p.heads) do
            if h.shown then
                table.insert(look, { -h.points.TOPLEFT[4], "H" .. ((h.fold.rotation or 0) ~= 0 and "+" or "-") })
            end
        end
        for _, r in ipairs(p.rows) do
            if r.shown then
                local t = r.thread
                table.insert(look, { -r.points.TOPLEFT[4], (t.stripe.shown and "s" or ".")
                    .. (r.mark.shown and (r.markEdges[1].shown and "*" or "*?") or "") })
            end
        end
        -- the learned checkpoints' one line: its words, how many icons
        for _, f in ipairs(p.dones or {}) do
            if f.shown then
                local n = 0
                for _, t in ipairs(f.icons) do if t.shown then n = n + 1 end end
                table.insert(look, { -f.points.TOPLEFT[4], "{" .. f.text.text .. " icons=" .. n
                    .. ((f.fold.rotation or 0) ~= 0 and " folded" or " open") .. "}" })
            end
        end
        for _, c in ipairs(p.cards) do
            if c.shown then
                local top = -c.points.TOPLEFT[4]
                table.insert(look, { top - 0.5, c.card.paper.shown and "[" or "p" })
                table.insert(look, { top + c.h - 0.5, "]" })
            end
        end
        table.sort(look, function(x, y) return x[1] < y[1] end)
        for k, e in ipairs(look) do look[k] = e[2] end
        print(tag .. " look", table.concat(look, " "))
    end
    plans("talents.plans")
    -- a short window: the list scrolls under the wheel
    local ordH = ord.body.h
    ord.body.h = 120
    ord.list.scroll.h = 120 - 26
    ord.Refresh()
    local area = ord.list.scroll.parent
    area.scripts.OnMouseWheel(area, -1)
    print("talents.plans scroll", "range=" .. ord.list.scroll:GetVerticalScrollRange(), "target=" .. ord.list.target,
        "bar=" .. tostring(ord.list.bar.shown))
    ord.list.To(0, true)
    ord.body.h, ord.list.scroll.h = ordH, 0
    ord.Refresh()
    -- a checkpoint's row opens its talent's tree, the talent chosen
    press(ord.rows[2])
    foot("talents.plans opened")
    -- Plans from Enhancement, and back to it
    view(enhT)
    frame()
    press(W.Current().plans)
    press(ord.plans)
    print("talents.plans back", "page=" .. W.Current().key)
    -- Edit: the active plan drawn again; saved under a new name, a second
    -- plan, the active one
    press(W.Current().plans)
    press(ord.edit)
    strip("talents.plan edit")
    print("talents.plan edit page", W.Current().key)
    view(elemT)
    frame()
    -- opened at its last checkpoint: Elemental Mastery is the draft, and
    -- another talent waits for its Checkpoint
    click("Concussion")
    foot("talents.plan edit locked")
    click("Concussion", "RightButton")
    strip("talents.plan edited")
    save("Frost")
    plan("talents.plan saved as")
    -- the same name replaces
    click("Call of Flame")
    press(elemT.checkpoint)
    -- a step in another tree: its row wears that tree's icon
    view(enhT)
    frame()
    click("Ancestral Knowledge")
    press(enhT.checkpoint)
    view(elemT)
    frame()
    save("Fire")
    plan("talents.plan replaced")
    toggle()
    -- each plan under its head; Use makes another active
    press(elemT.plans)
    plans("talents.plans two")
    press(ord.heads[2].use)
    plans("talents.plans chosen")
    -- a head folds its checkpoints away, and back; kept with the plan
    press(ord.heads[1])
    plans("talents.plans folded")
    print("talents.plans folded kept", tostring(MedalUICharDB.talentPlans[1].list[1].collapsed))
    press(ord.heads[1])
    plans("talents.plans unfolded")
    -- Remove asks twice; leaving disarms it. The first plan removed, none
    -- is active
    press(ord.heads[1].use)
    press(ord.remove)
    plans("talents.plans remove armed")
    ord.remove.scripts.OnLeave(ord.remove)
    press(ord.remove)
    press(ord.remove)
    plans("talents.plans removed")
    plan("talents.plans removed kept")
    press(ord.heads[1].use)
    press(ord.remove)
    press(ord.remove)
    plans("talents.plans none")
    -- Import: a Wowhead build pasted (its link, WHML or embed), opened in
    -- the plan's mode; the stub's trees by row then column are Convection,
    -- Concussion, Call of Flame, Elemental Mastery | Ancestral Knowledge,
    -- Shield Specialization, Shamanistic Focus | Improved Healing Wave
    local function import(tag, text)
        press(ord.import)
        print(tag .. " box", "shown=" .. tostring(ord.paste.shown), "hint=" .. tostring(ord.hint.shown),
            "focus=" .. tostring(ord.paste:HasFocus()))
        ord.paste:SetText(text)
        ord.paste.scripts.OnEnterPressed(ord.paste)
        frame()
        local p = W.Current()
        if p.key == "plans" then
            print(tag, "refused", "box=" .. tostring(ord.paste.shown), "hint=" .. tostring(p.hint.text))
        else
            strip(tag)
            save("Wowhead")
            plan(tag .. " kept")
            toggle()
            press(W.Current().plans)
            press(ord.heads[1].use)
            press(ord.remove)
            press(ord.remove)
        end
    end
    print("talents.import tip", tostring(ord.import.label.text))
    -- the decoder on a real Forever build (Wowhead's three shares of it): the
    -- trees' ranks, then the order, tree:talent x ranks
    local REAL = "shaman/vkndmh053303102-05303031002121221-053_t0/1BEcchGcnPmmSRqt2BC0BFCgdddJ"
    for k, text in ipairs({ "https://www.wowhead.com/forever/talent-calc/" .. REAL, "[talent=" .. REAL .. "]",
        "https://www.wowhead.com/forever/talent-calc/embed/" .. REAL, "[talent=shaman/vk05/1B3]",
        "[talent=shaman/vk05/1Bb]", "[talent=shaman/vk05/B]" }) do
        local kind = ({ "link", "whml", "embed", "unknown letter", "counts off", "no tree first" })[k]
        local build = ns.WowheadBuild(text)
        local o, trees, n = {}, {}, 0
        for k, list in ipairs(build and build.trees or {}) do trees[k] = table.concat(list) end
        for _, e in ipairs(build and build.order or {}) do
            table.insert(o, (e[1] - 1) .. ":" .. e[2] .. "x" .. e[3])
            n = n + e[3]
        end
        print("talents.import read " .. kind, build and (build.class .. " "
            .. table.concat(trees, "-") .. " points=" .. n .. " | " .. table.concat(o, " ")) or "nil")
    end
    -- the foot's buttons, edge to edge: Import at the right, clear of Remove
    -- (shown while a plan is active)
    local function edges(tag)
        local at = ord.foot:GetLeft() or 0
        local function x(b) local l = b:GetLeft() return l and string.format("%d-%d", l - at, l - at + b:GetWidth()) or "?" end
        print(tag, "create=" .. x(ord.create), "edit=" .. x(ord.edit), "remove=" .. x(ord.remove),
            "import=" .. x(ord.import))
    end
    edges("talents.import buttons")
    -- the build's own class only
    import("talents.import other class", "https://www.wowhead.com/forever/talent-calc/shaman/vk531-2/0Abbb1aa0c")
    classOf.player = "SHAMAN"
    import("talents.import link", "https://www.wowhead.com/forever/talent-calc/shaman/vk531-2_t0/0Abbb1aa0c")
    import("talents.import whml", "[talent=shaman/vk531-2_t0/0Abbb1aa0c]")
    -- without an order: tree by tree, each top down
    import("talents.import no order", "https://www.wowhead.com/forever/talent-calc/embed/shaman/vk531-2")
    -- Call of Flame before Convection is full: left out, and said
    import("talents.import out of order", "[talent=shaman/vk531-2/0cAbbb1aa]")
    import("talents.import misfit", "[talent=shaman/vk531-2003]")
    import("talents.import nothing", "a Wowhead page, but no build")
    import("talents.import warrior", "[talent=warrior/vk53]")
    classOf.player = nil
    -- the one plan of before becomes "Plan", active
    MedalUICharDB.talentPlans = nil
    local id = {}
    for k, name in pairs(T.names) do id[name] = k end
    MedalUICharDB.talentPlan = { { id.Convection, id.Convection, id.Concussion, id.Concussion } }
    ord.Refresh()
    plans("talents.plans migrated")
    print("talents.plans migrated old", tostring(MedalUICharDB.talentPlan[1]))
    -- Edit reopens the whole last checkpoint: both Concussion ranks are the
    -- draft, so one off leaves one to checkpoint
    press(ord.edit)
    view(elemT)
    frame()
    click("Concussion", "RightButton")
    strip("talents.plan edit run")
    toggle()
    press(elemT.plans)
    -- from the plans, Plans again goes back to the trees, then a tab
    press(elemT.plans)
    view(enhT)
    frame()

    -- 8. the book takes the frame, and the talents take it back
    bookWorld.Toggle("spellbook")
    frame()
    state("talents.book")
    bookWorld.Toggle("talents")
    frame()
    state("talents.again")
    w.close.scripts.OnClick(w.close)
    frame()
    state("talents.closed")

    -- 8b. in combat the frame cannot be moved: left under UIParent (the
    -- specialisations' tab, not ours), the talents asked for in combat
    -- leave it unseen, and parked at the fight's end
    local function spells(tag)
        state(tag)
        print(tag .. " frame", "parent=" .. (PlayerSpellsFrame.parent == ns.hidden and "hidden"
            or PlayerSpellsFrame.parent == UIParent and "UIParent" or "?"),
            "alpha=" .. PlayerSpellsFrame:GetAlpha())
    end
    ShowUIPanel(PlayerSpellsFrame)
    PlayerSpellsFrame:TrySetTab(1)
    frame()
    HideUIPanel(PlayerSpellsFrame)
    frame()
    spells("talents.specs left")
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    bookWorld.Toggle("talents")
    frame()
    spells("talents.combat N")
    -- turned to a tab not ours in combat, it is seen again; back, unseen
    PlayerSpellsFrame:TrySetTab(1)
    frame()
    spells("talents.combat specs")
    PlayerSpellsFrame:TrySetTab(2)
    frame()
    spells("talents.combat talents again")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    frame()
    spells("talents.combat N ended")
    HideUIPanel(PlayerSpellsFrame)
    frame()
    -- entering the world in combat (a reload mid-fight) leaves the load to
    -- the first N; the mock forgets it loaded, and is told again after
    bookWorld.loaded = false
    inCombat = true
    fire("PLAYER_ENTERING_WORLD")
    print("talents.world in combat", "loaded=" .. tostring(bookWorld.loaded))
    inCombat = false
    bookWorld.loaded = true

    -- 9. Forever's own N with another panel open (the parked character
    -- frame): Blizzard minimises the frame onto the book; ours turns it back
    bookWorld.others = true
    -- (2026-12-13, the user's ADDON_ACTION_BLOCKED) the frame's tab never
    -- turned from MedalUI's code: that wrote its fields under our taint
    local ourTurns = 0
    local trySetTab = PlayerSpellsFrame.TrySetTab
    PlayerSpellsFrame.TrySetTab = function(...)
        if debug.traceback():find("MedalUI[/\\]") then ourTurns = ourTurns + 1 end
        return trySetTab(...)
    end
    PlayerSpellsUtil.TogglePlayerSpellsFrame(PlayerSpellsUtil.FrameTabs.ClassTalents)
    frame()
    state("talents.N minimised")
    PlayerSpellsUtil.TogglePlayerSpellsFrame(PlayerSpellsUtil.FrameTabs.ClassTalents)
    frame()
    state("talents.N again")
    -- the book's own toggle is left on the book
    PlayerSpellsUtil.TogglePlayerSpellsFrame(PlayerSpellsUtil.FrameTabs.SpellBook)
    frame()
    state("talents.P minimised")
    print("talents.taint", "tab turns from MedalUI=" .. ourTurns)
    PlayerSpellsFrame.TrySetTab = trySetTab
    HideUIPanel(PlayerSpellsFrame)
    PlayerSpellsUtil.OpenToClassTalentsTab()
    frame()
    state("talents.opened to")
    harnessBeside("talents tips", MedalUITalents)
    HideUIPanel(PlayerSpellsFrame)
    frame()
    bookWorld.others = false
end
return true
