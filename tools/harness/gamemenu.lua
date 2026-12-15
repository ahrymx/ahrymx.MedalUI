-- tools/harness/gamemenu.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, fire, ns, pass, secret = H.Region, H.fire, H.ns, H.pass, H.secret
if pass.gamemenu then (function()
    local W = gmWorld
    local M = ns.gameMenu
    local f = GameMenuFrame
    print("gamemenu", "style=" .. M.Style(), "holder=" .. tostring(M.holder ~= nil))
    -- the medallion menu is being built: a profile that chose it, or the
    -- ribbon before it, gets the docked one, and is moved there; the rest
    -- of this pass opens it (menu.wipOpen) to test the ring as it stands
    ;(function()
        local was, got = ns.db.gameMenu, {}
        for _, s in ipairs({ "medallion", "ribbon", "game", "docked" }) do
            ns.db.gameMenu = s
            table.insert(got, s .. ">" .. M.Style() .. "/" .. tostring(ns.db.gameMenu))
        end
        ns.db.gameMenu = was
        print("gamemenu wip", table.concat(got, " "))
    end)()
    M.wipOpen = true
    local function rect(f2)
        local ok, q = pcall(resolve, f2)
        return ok and q and q[4] and string.format("%.0f,%.0f-%.0f,%.0f", q[1], q[2], q[3], q[4]) or "unresolved"
    end
    local function state(tag)
        local out = {}
        for _, b in ipairs(f.buttons or {}) do
            local kind = M.Kind(b, f.closeButton)
            local inOurs = b.parent == M.docked and "docked" or b.parent == M.ring and "ring"
                or b.parent == f and "theirs" or "?"
            table.insert(out, kind .. "@" .. inOurs .. "[" .. rect(b) .. "]")
        end
        print(tag, "shown=" .. tostring(f.shown) .. "/" .. tostring(M.holder and M.holder.shown),
            "alpha=" .. tostring(f.alpha), "inits=" .. W.inits)
        print(tag .. " buttons", table.concat(out, " "))
    end
    f:Show()
    local strip = ns.strips[-1]
    -- another addon's frame whose answers are secret: left as it is
    local aura = CreateFrame("Frame", "ShadowflareAuraContainer", UIParent)
    aura.ignoreParentAlpha = true
    function aura:IsIgnoringParentAlpha() return secret() end
    local veiled = CreateFrame("Frame", nil, UIParent)
    veiled.ignoreParentAlpha = true
    function veiled:IsForbidden() return secret() end
    local function ui(tag)
        print(tag, "ui=" .. tostring(UIParent.alpha), "strip ignores=" .. tostring(strip.ignoreParentAlpha),
            "ours ignores=" .. tostring(M.holder and M.holder.ignoreParentAlpha),
            "secret ones ignore=" .. tostring(aura.ignoreParentAlpha) .. "," .. tostring(veiled.ignoreParentAlpha),
            "minimap=" .. tostring(Minimap.shown))
    end
    state("gamemenu open")
    ui("gamemenu ui open")
    if not M.holder then return end
    local function shortcuts(tag)
        local out = {}
        for _, cmd in ipairs({ "/mui", "/cdm", "/cc" }) do
            table.insert(out, cmd .. "=" .. tostring(M.Handler(cmd) and true or false))
        end
        print(tag, table.concat(out, " "))
    end
    shortcuts("gamemenu shortcuts answer")
    -- our shortcut rows, docked: under the game's, their own section, the command at the end
    local rows = {}
    -- ours are made on the holder and moved: found there
    for _, c in ipairs(M.holder.all_ or {}) do
        if c.kind == "Button" and c.parent == M.docked and c.shown and not c.layoutIndex and M.Command(c) then
            table.insert(rows, tostring(M.Words(c)) .. "(" .. tostring(M.Command(c)) .. ")[" .. rect(c) .. "]"
                .. " own=" .. tostring(c:GetText()))
        end
    end
    print("gamemenu shortcuts docked", table.concat(rows, " "))
    -- the docked panel as mockup E2 draws it, redrawn 2026-11-14: windows
    -- (word or tabs, note, where, the scroll), the friends' rows, the guild,
    -- the clock; the panel's children and the layer over the windows
    local function under(f)
        local out = {}
        for _, c in ipairs(f.all_ or {}) do
            table.insert(out, c)
            if c.kind == "Frame" and not c.word and c.all_ then
                for _, cc in ipairs(c.all_) do table.insert(out, cc) end
            end
        end
        return out
    end
    local function title(c)
        local t = {}
        for _, b in ipairs(c.tabs) do
            if b.shown then table.insert(t, b.word.text .. " " .. b.count.text .. (b.on and "*" or "")) end
        end
        return (c.word.shown and c.word.text or "") .. (#t > 0 and ("{" .. table.concat(t, " | ") .. "}") or "")
    end
    -- the Social window's strip (each tab: where, how wide, its ring, lit:
    -- wash and bar) and the honeycomb behind its list (where, its crop,
    -- its fade top to foot)
    local function strip(c)
        local t = {}
        for _, b in ipairs(c.tabs) do
            if b.shown then
                local q = b.points.TOPLEFT
                table.insert(t, string.format("%s@%d,%d %dx%d ring=%d%s", b.key, q[3], q[4], b.w, b.h, b.ring.w,
                    (b.wash.shown and "+wash" or "") .. (b.bar.shown and "+bar" or "")))
            end
        end
        local m, comb = c.comb, "-"
        if m.shown then
            local q, g = m.points.TOPLEFT, m.gradient
            local tc = m.coords or {}
            comb = string.format("@%d,%d %dx%d uv=%.3f,%.3f", q[3], q[4], m.w, m.h, tc[2] or -1, tc[4] or -1)
                .. (g and string.format(" %s %.2f>%.2f", g[1], g[3][4] or -1, g[2][4] or -1) or "")
        end
        return table.concat(t, " ") .. " sep=" .. tostring(c.sep.shown) .. " rule=" .. tostring(c.rule.shown)
            .. " comb=" .. comb
    end
    local function clockOf()
        local c = M.clock
        if not c then return "none" end
        return "shown=" .. tostring(c.shown) .. " alpha=" .. string.format("%.2f", c.alpha or 1) .. " time="
            .. tostring(c.time.text) .. " line=" .. (c.line.shown and tostring(c.line.text) or "-")
    end
    local function docked(tag)
        local heads = {}
        for _, c in ipairs(M.docked.all_ or {}) do
            if c.word and c.track and c.shown then
                table.insert(heads, title(c) .. (c.note.shown and ("(" .. tostring(c.note.text) .. ")") or "")
                    .. "[" .. rect(c) .. "]"
                    .. (c.thumb.shown and string.format("~%.0f@%.0f", c.thumb.h, -c.thumb.points.TOPRIGHT[4]) or "")
                    .. (c.comb.shown and "+comb" or ""))
            end
        end
        print(tag .. " windows", table.concat(heads, ", "))
        for _, c in ipairs(M.docked.all_ or {}) do
            if c.word and c.track and c.shown and c.rule.shown then print(tag .. " social", strip(c)) end
        end
        local people, misc = {}, {}
        for _, c in ipairs(under(M.docked)) do
            if c.shown and c.person then
                local p = c.person
                table.insert(people, p.more or (p.name .. "/" .. tostring(p.level) .. "/" .. tostring(p.status) .. "/"
                    .. tostring(p.class) .. "@" .. tostring(p.where) .. (p.rank and ("/" .. p.rank) or "")))
            elseif c.shown and c.text and c.label and c.label.text == "Message of the day" then
                table.insert(misc, "motd " .. tostring(c.text.text) .. " h=" .. tostring(c.h))
            end
        end
        print(tag .. " people", #people, table.concat(people, " "))
        print(tag .. " clock", clockOf(), table.concat(misc, " | "))
    end
    -- the cog's window, as it is open: its page, its lines and marks
    local P = M.Setup
    local function pop(tag)
        if not (P.frame and P.frame.shown) then
            return print(tag .. " options", "shut", "catcher=" .. tostring(P.catcher and P.catcher.shown),
                "cog=" .. tostring(M.cog.held))
        end
        local out = {}
        for _, l in ipairs(P.lines) do
            if l.shown then
                local w = l.word.shown and l.word.text or ""
                table.insert(out, (l.kind == "label" and (w .. ":") or l.kind == "rule" and "|"
                    or (l.kind == "radio" or l.kind == "check") and ((l.on and "(x)" or "( )") .. w) or w)
                    .. (l.aside.shown and ("<" .. l.aside.text .. ">") or ""))
            end
        end
        local segs = {}
        for _, k in ipairs(P.segs) do
            if k.shown then table.insert(segs, k.word.text .. (k.held and "*" or "")) end
        end
        local pages = {}
        for _, k in ipairs(P.keys) do table.insert(pages, k.word.text .. (k.on and "*" or "")) end
        local q = P.frame.points.CENTER
        print(tag .. " options", tostring(P.page), table.concat(pages, "/"), table.concat(out, " "),
            "sort=" .. table.concat(segs, "/"), "catcher=" .. tostring(P.catcher.shown), "cog=" .. tostring(M.cog.held),
            "at=" .. tostring(q and q[1] == UIParent and q[2]) .. string.format("%dx%d", P.frame.w, P.frame.h))
    end
    -- a window by its title, or by its section's key (the people's by its tab)
    local function win(word)
        for _, c in ipairs(M.docked.all_ or {}) do
            if c.word and c.track and c.shown and (c.word.text == word or c.key == word:lower()) then return c end
        end
    end
    local function line(word)
        for _, l in ipairs(P.lines or {}) do
            if l.shown and l.word.text == ns.L[word] then return l end
        end
    end
    local function seg(word)
        for _, k in ipairs(P.segs or {}) do
            if k.shown and k.word.text == ns.L[word] then return k end
        end
    end
    local function click(b) b.scripts.OnClick(b) end
    local function page(name)
        for _, k in ipairs(P.keys) do if k.page == name then return click(k) end end
    end
    -- a tab of the people's window, by its key
    local function tab(key)
        for _, c in ipairs(M.docked.all_ or {}) do
            if c.tabs and c.shown then
                for _, b in ipairs(c.tabs) do if b.shown and b.key == key then return click(b) end end
            end
        end
    end
    print("gamemenu migrate", "clock=" .. tostring(ns.db.gameMenuHidden and ns.db.gameMenuHidden.clock),
        "session=" .. tostring(ns.db.gameMenuHidden and ns.db.gameMenuHidden.session))
    -- a 1080p screen's panel (the harness's is 768)
    local tall = M.docked.GetHeight
    M.docked.GetHeight = function() return 1100 end
    M.Relayout()
    docked("gamemenu friends tab")
    -- a list taller than the honeycomb: it is scaled up evenly, its cells
    -- kept their shape (both crops alike)
    M.docked.GetHeight = function() return 1600 end
    M.Relayout()
    docked("gamemenu tall comb")
    M.docked.GetHeight = function() return 1100 end
    M.Relayout()
    -- the guild's tab: its list, its message; saved
    tab("guild")
    print("gamemenu tab saved", tostring(ns.db.gameMenuTab))
    docked("gamemenu no motd yet")
    -- no GUILD_MOTD yet: the guild's community's broadcast stands for it
    C_Club = { GetGuildClubId = function() return 7 end,
        GetClubInfo = function(id) return id == 7 and { broadcast = "Raid reset Tuesday" } or nil end }
    fire("PLAYER_GUILD_UPDATE")
    M.Relayout()
    docked("gamemenu club motd")
    C_Club = nil
    fire("GUILD_MOTD", "MC Friday 8pm server")
    docked("gamemenu")
    -- a long message of the day wraps, its box as tall as it takes; the
    -- guild's rows below it move down
    fire("GUILD_MOTD", "Tea and Biscuits are a fitting way to enjoy a small break between raids; bring your own, share the rest")
    docked("gamemenu long motd")
    -- a secret message (in combat, in game) is shown as it came: it cannot
    -- be measured, so its box holds two lines
    fire("GUILD_MOTD", secret())
    docked("gamemenu secret motd")
    fire("GUILD_MOTD", "MC Friday 8pm server")
    -- the cog: its window at the screen's centre, on Sections
    pop("gamemenu before")
    click(M.cog)
    pop("gamemenu cog")
    -- the guild's page: all of them; then picked, a check each, the top
    -- ranks ticked until one is toggled (Sorrel's Member added, the Raid
    -- Officer taken off); sorted by rank; the message of the day left out,
    -- then back; the tab's count follows what it lists
    page("guild")
    pop("gamemenu guild page")
    click(line("All"))
    docked("gamemenu guild all")
    pop("gamemenu guild all")
    click(line("Ranks"))
    docked("gamemenu guild ranks")
    pop("gamemenu guild ranks")
    click(line("Member"))
    click(line("Raid Officer"))
    docked("gamemenu guild picked")
    pop("gamemenu guild picked")
    click(seg("Rank"))
    docked("gamemenu guild by rank")
    click(line("Message of the day"))
    click(line("Name as title"))
    docked("gamemenu guild bare")
    pop("gamemenu guild bare")
    click(line("Message of the day"))
    click(line("Name as title"))
    click(seg("Name"))
    -- the cog again shuts it; the catcher (a click outside) too; Done; its close
    click(M.cog)
    pop("gamemenu cog again")
    click(M.cog)
    click(P.catcher)
    pop("gamemenu catcher")
    click(M.cog)
    click(P.done)
    pop("gamemenu done")
    click(M.cog)
    click(P.close)
    pop("gamemenu close")
    -- Escape: the window shut, the key kept from the game (the menu stays);
    -- another key goes on
    click(M.cog)
    P.frame.scripts.OnKeyDown(P.frame, "W")
    local passW = P.frame.propagate
    P.frame.scripts.OnKeyDown(P.frame, "ESCAPE")
    pop("gamemenu escape")
    print("gamemenu escape keys", "W=" .. tostring(passW), "ESCAPE=" .. tostring(P.frame.propagate),
        "menu=" .. tostring(f.shown) .. "/" .. tostring(M.holder.shown))
    print("gamemenu guild saved", tostring(ns.db.gameMenuGuild), (function()
        local out = {}
        for k in pairs(ns.db.gameMenuGuildRanks or {}) do table.insert(out, k) end
        table.sort(out)
        return table.concat(out, ",")
    end)())
    ns.db.gameMenuGuild = "officers"
    M.Relayout()
    docked("gamemenu guild officers")
    print("gamemenu asked", tostring(W.asked))
    local xp = nil
    for _, c in ipairs(M.docked.all_ or {}) do if c.fill and c.rest and c.left then xp = c end end
    print("gamemenu xp", xp and tostring(xp.shown), xp and xp.left.text, xp and xp.right.text)
    -- the cards: the game's buttons and ours, a card a row: look, words,
    -- the line under, the hint, where
    local cardsOf = {}
    local function cardOf(b, kind)
        local d = M.Deco(b)
        if d and d.look then
            table.insert(cardsOf, kind .. ":" .. d.look .. "=" .. tostring(d.label.text)
                .. (d.desc.shown and ("/" .. tostring(d.desc.text)) or "") .. (d.sub.shown and ("/" .. tostring(d.sub.text)) or "")
                .. (d.hint.shown and ("<" .. tostring(d.hint.text) .. ">") or "") .. (d.dot.shown and "*" or "")
                .. "[" .. rect(b) .. "]")
        end
    end
    for _, b in ipairs(f.buttons) do cardOf(b, M.Kind(b, f.closeButton)) end
    for _, c in ipairs(M.holder.all_ or {}) do
        if c.kind == "Button" and c.parent == M.docked and c.shown and M.Command(c) then cardOf(c, "shortcut") end
    end
    print("gamemenu cards", table.concat(cardsOf, " "))
    -- the friends' tab and page: all (the offline one listed, not counted),
    -- by level, then Battle.net
    tab("friends")
    click(M.cog)
    page("friends")
    pop("gamemenu friends page")
    click(line("All"))
    docked("gamemenu all friends")
    click(seg("Level"))
    docked("gamemenu friends by level")
    click(seg("Zone"))
    docked("gamemenu friends by zone")
    click(seg("Name"))
    if line("Battle.net") then click(line("Battle.net")) end
    docked("gamemenu bnet")
    pop("gamemenu bnet")
    click(line("Online"))
    -- Sections: Friends unticked, its tab gone (the guild's shown); the
    -- guild too, the window gone; the game's menu; the clock
    page("sections")
    click(line("Friends"))
    pop("gamemenu hid friends")
    docked("gamemenu friends hidden")
    click(line("Guild"))
    docked("gamemenu people hidden")
    click(line("Game menu"))
    click(line("Clock & session"))
    docked("gamemenu menu hidden")
    pop("gamemenu menu hidden")
    print("gamemenu hidden saved", (function()
        local out = {}
        for k, v in pairs(ns.db.gameMenuHidden or {}) do if v then table.insert(out, k) end end
        table.sort(out)
        return table.concat(out, ",")
    end)())
    for _, w in ipairs({ "Friends", "Guild", "Game menu", "Clock & session" }) do click(line(w)) end
    tab("friends")
    docked("gamemenu shown again")
    -- the clock's page: 12 hours, the realm's time, the session line off;
    -- the fade
    page("clock")
    pop("gamemenu clock page")
    click(seg("12-hour"))
    docked("gamemenu clock 12h")
    function GetGameTime() return 7, 5 end
    click(line("Realm time"))
    docked("gamemenu clock realm")
    pop("gamemenu clock realm")
    click(line("Local time"))
    click(seg("24-hour"))
    click(line("Gold, session and latency"))
    docked("gamemenu clock no session")
    click(line("Gold, session and latency"))
    click(P.close)
    local c = M.clock
    c.scripts.OnUpdate(c, 4)
    docked("gamemenu clock at 4s")
    c.scripts.OnUpdate(c, 1.5)
    docked("gamemenu clock at 5.5s")
    c.scripts.OnUpdate(c, 1)
    docked("gamemenu clock at 6.5s")
    c.scripts.OnEnter(c)
    docked("gamemenu clock under the mouse")
    c.scripts.OnUpdate(c, 10)
    docked("gamemenu clock under the mouse, 10s")
    c.scripts.OnLeave(c)
    c.scripts.OnUpdate(c, 6)
    docked("gamemenu clock left")
    ns.db.gameMenuClockFade = false
    c.scripts.OnUpdate(c, 6)
    docked("gamemenu clock no fade")
    ns.db.gameMenuClockFade = nil
    c.scripts.OnUpdate(c, 0.1)
    -- the menu shut with the options open: they shut too; opened again the
    -- clock is full
    click(M.cog)
    M.holder:Hide()
    pop("gamemenu escaped")
    M.holder:Show()
    docked("gamemenu clock reopened")
    -- the fold (2026-11-15): left alone 8 s the panel slides out over
    -- 0.35 s, the world undimmed, the camera turning; the rail fades as the
    -- clock does; the mouse resting on it (0.25 s) or a click brings the
    -- panel back, the camera stopped. The rail is the same open (on the
    -- panel's right edge, its chevron in): a click folds it, the mouse on
    -- it does not; the options, the mouse on the panel, or the option off
    -- keep it out
    local spins = {}
    function MoveViewLeftStart(v) table.insert(spins, "start" .. v) end
    function MoveViewLeftStop() table.insert(spins, "stop") end
    local F = M.fold
    local function run(dt) F.drive.scripts.OnUpdate(F.drive, dt) end
    local function folded(tag)
        local q = M.docked.points.TOPLEFT
        local turn = F.rail.chevron.rotation or 0
        print(tag, string.format("p=%.2f want=%s x=%d shade=%.2f rail=%s/%.2f@%s chevron=%s spin=%s", F.p,
            tostring(F.want), q[3], M.shade.alpha or 1, tostring(F.rail.shown), F.rail.alpha or 1,
            tostring(F.rail.points.TOPLEFT[1] == M.docked and F.rail.points.TOPLEFT[2]),
            turn > 0 and "in" or turn < 0 and "out" or "?", table.concat(spins, ",")))
        spins = {}
    end
    folded("gamemenu fold open")
    run(5.5)
    folded("gamemenu fold open rail at 5.5s")
    F.rail.scripts.OnEnter(F.rail)
    run(10)
    folded("gamemenu fold open rail under the mouse, 10s")
    F.rail.scripts.OnLeave(F.rail)
    run(7.9)
    folded("gamemenu fold at 7.9s")
    local wasOver = mouseOver
    mouseOver = M.docked
    run(10)
    folded("gamemenu fold mouse on the panel, 10s")
    mouseOver = wasOver
    run(7.9)
    run(0.1)
    folded("gamemenu fold sliding")
    run(0.3)
    folded("gamemenu folded")
    -- laid out again while folded: the shade stays away
    M.Relayout()
    folded("gamemenu folded, laid out again")
    run(5.5)
    folded("gamemenu fold rail at 5.5s")
    run(1)
    folded("gamemenu fold rail at 6.5s")
    F.rail.scripts.OnEnter(F.rail)
    run(0.1)
    folded("gamemenu fold rail under the mouse")
    run(0.2)
    folded("gamemenu fold rail rested on")
    F.rail.scripts.OnLeave(F.rail)
    run(0.5)
    folded("gamemenu fold opened")
    click(F.rail)
    run(0.4)
    folded("gamemenu fold rail clicked open")
    click(F.rail)
    run(0.4)
    folded("gamemenu fold rail clicked")
    ns.db.gameMenuSpin = false
    click(F.rail)
    run(0.4)
    folded("gamemenu fold no spin")
    ns.db.gameMenuSpin = nil
    click(F.rail)
    run(0.4)
    ns.db.gameMenuFoldIdle = false
    run(20)
    folded("gamemenu fold idle off, 20s")
    ns.db.gameMenuFoldIdle = nil
    -- the clock's Fade off: the clock stays, the rail fades still
    ns.db.gameMenuClockFade = false
    click(F.rail)
    run(0.4)
    run(6.5)
    folded("gamemenu fold rail, clock fade off, 6.5s")
    M.clock.scripts.OnUpdate(M.clock, 6.5)
    print("gamemenu fold clock, clock fade off", string.format("%.2f", M.clock.alpha or 1))
    ns.db.gameMenuClockFade = nil
    click(F.rail)
    run(0.4)
    click(M.cog)
    run(20)
    folded("gamemenu fold options open, 20s")
    page("sections")
    click(line("Fold the panel in"))
    click(line("Turn the camera while folded"))
    pop("gamemenu fold options")
    print("gamemenu fold saved", tostring(ns.db.gameMenuFoldIdle), tostring(ns.db.gameMenuSpin))
    click(line("Fold the panel in"))
    click(line("Turn the camera while folded"))
    click(F.rail)
    pop("gamemenu fold shuts the options")
    run(0.4)
    M.holder:Hide()
    folded("gamemenu fold menu closed")
    M.holder:Show()
    folded("gamemenu fold reopened")
    -- left alone 7 s, closed and opened again: the wait starts over
    run(7)
    M.holder:Hide()
    M.holder:Show()
    run(1.5)
    folded("gamemenu fold reopened after 7s alone, 1.5s")
    -- folded, then the Medallion ring: its shade over the world again
    run(10)
    folded("gamemenu fold before the ring")
    local style = ns.db.gameMenu
    ns.db.gameMenu = "medallion"
    M.Arrange()
    print("gamemenu fold the ring's shade", string.format("%.2f", M.shade:GetAlpha()))
    ns.db.gameMenu = style
    M.Arrange()
    folded("gamemenu fold docked after the ring")
    -- the filter over the world (2026-11-15): a vignette by default, black
    -- at half strength (its corners 0.75); the Filter page: on or off,
    -- shape, strength, tint; even, the old shade fading out across
    local function filter(tag)
        local t = M.shade
        local function c4(c) return c and string.format("%.2f,%.2f,%.2f,%.2f", c[1], c[2], c[3], c[4] or 1) or "-" end
        local g = t.gradient
        print(tag, "shown=" .. tostring(t.shown), "tex=" .. tostring(t.texture and t.texture:match("([^\\]+)$")),
            "vertex=" .. c4(t.vertex), "color=" .. c4(t.color),
            "gradient=" .. (g and (g[1] .. " " .. c4(g[2]) .. ">" .. c4(g[3])) or "-"),
            string.format("alpha=%.2f", t:GetAlpha()))
    end
    filter("gamemenu filter default")
    click(M.cog)
    page("filter")
    pop("gamemenu filter page")
    local sw = {}
    for _, k in ipairs(P.segs) do
        if k.shown then
            local c = k.swatch.shown and k.swatch.color
            table.insert(sw, k.word.text .. (c and string.format("[%.2f,%.2f,%.2f]", c[1], c[2], c[3]) or ""))
        end
    end
    print("gamemenu filter swatches", table.concat(sw, " "))
    click(seg("Night"))
    click(seg("20%"))
    filter("gamemenu filter night 20%")
    click(seg("80%"))
    filter("gamemenu filter night 80%")
    click(seg("Even"))
    filter("gamemenu filter even")
    pop("gamemenu filter even page")
    click(line("Dim and tint it"))
    filter("gamemenu filter off")
    print("gamemenu filter saved", tostring(ns.db.gameMenuFilter), tostring(ns.db.gameMenuFilterShape),
        tostring(ns.db.gameMenuFilterStrength), tostring(ns.db.gameMenuFilterTint))
    -- a strength saved out of reach is held to full
    ns.db.gameMenuFilterStrength = 3
    M.Relayout()
    filter("gamemenu filter strength 3, even")
    click(line("Dim and tint it"))
    click(seg("Vignette"))
    click(seg("Black"))
    click(seg("50%"))
    filter("gamemenu filter back")
    click(P.close)
    MoveViewLeftStart, MoveViewLeftStop = nil, nil
    -- the sound (2026-11-15): Master at the bottom centre, a chevron
    -- opening the tray of the other four above it and Audio settings; a
    -- click or drag on a bar sets it (held to 0..1, a step of 0.05), the
    -- wheel a step, the speaker the channel off or on; the game's changes
    -- drawn as they come; it fades as the clock does, always, the tray shut
    -- once faded
    local SO = M.sound
    local function sound(tag)
        local rows = {}
        for _, r in ipairs(SO.rows) do
            if r:IsVisible() then
                local g = r.speaker.glyph
                table.insert(rows, string.format("%s=%s[%d]%s", r.ch[1], r.value.text,
                    r.fill.shown and r.fill:GetWidth() or 0,
                    g.texture:match("sound%-off$") and "/off" or ""))
            end
        end
        local q = SO.points.BOTTOM
        print(tag, string.format("shown=%s alpha=%.2f tray=%s at=%s%s,%d", tostring(SO:IsVisible()),
            SO.alpha or 1, tostring(SO.tray.shown), q[1] == UIParent and "screen " or "?", q[2], q[4]),
            table.concat(rows, " "))
    end
    local function vars()
        local out = {}
        for _, k in ipairs({ "Master", "Music", "SFX", "Ambience", "Dialog" }) do
            table.insert(out, k .. "=" .. gmSound["Sound_" .. k .. "Volume"])
        end
        return table.concat(out, " ") .. " musicOn=" .. gmSound.Sound_EnableMusic
    end
    sound("gamemenu sound")
    click(SO.more)
    sound("gamemenu sound tray")
    -- a click at 30% along Music's bar; a drag from half way past its end
    local mb = SO.rows[2].bar
    local realCursor, cx = GetCursorPosition, 0
    function GetCursorPosition() return cx * mb:GetEffectiveScale(), 300 end
    cx = mb:GetLeft() + 0.3 * mb:GetWidth()
    mb.scripts.OnMouseDown(mb)
    mb.scripts.OnMouseUp(mb)
    sound("gamemenu sound music 30%")
    cx = mb:GetLeft() + 0.5 * mb:GetWidth()
    mb.scripts.OnMouseDown(mb)
    cx = mb:GetLeft() + 0.73 * mb:GetWidth()
    mb.scripts.OnUpdate(mb, 0.1)
    sound("gamemenu sound music dragging")
    cx = mb:GetLeft() + 1.4 * mb:GetWidth()
    mb.scripts.OnUpdate(mb, 0.1)
    mb.scripts.OnMouseUp(mb)
    cx = mb:GetLeft()
    mb.scripts.OnUpdate(mb, 0.1)
    sound("gamemenu sound music past its end, let go")
    GetCursorPosition = realCursor
    -- the wheel over Effects: up a step, held at full; down at Master
    local er = SO.rows[3]
    er.scripts.OnMouseWheel(er, 1)
    sound("gamemenu sound effects wheel up")
    er.scripts.OnMouseWheel(er, 1)
    er.scripts.OnMouseWheel(er, 1)
    SO.rows[1].scripts.OnMouseWheel(SO.rows[1], -1)
    sound("gamemenu sound effects wheel past full, master down")
    print("gamemenu sound cvars", vars())
    -- Music's speaker: off, dimmed; on again
    click(SO.rows[2].speaker)
    sound("gamemenu sound music off")
    print("gamemenu sound cvars off", vars())
    click(SO.rows[2].speaker)
    -- the game's own change, drawn as it comes
    gmSound.Sound_AmbienceVolume = "0.25"
    fire("CVAR_UPDATE", "Sound_AmbienceVolume", "0.25")
    sound("gamemenu sound changed by the game")
    -- the fade: full to 5 s, faded by 6, the tray shut; the mouse over it
    -- full; the clock's Fade off is the clock's alone
    SO.scripts.OnUpdate(SO, 4)
    sound("gamemenu sound at 4s")
    SO.scripts.OnUpdate(SO, 1.5)
    sound("gamemenu sound at 5.5s")
    SO.scripts.OnUpdate(SO, 1)
    sound("gamemenu sound at 6.5s")
    mouseOver = SO
    SO.scripts.OnUpdate(SO, 10)
    sound("gamemenu sound under the mouse, 10s")
    click(SO.more)
    mouseOver = SO.tray
    SO.scripts.OnUpdate(SO, 10)
    sound("gamemenu sound over the tray, 10s")
    mouseOver = false
    ns.db.gameMenuClockFade = false
    SO.scripts.OnUpdate(SO, 6.5)
    sound("gamemenu sound clock fade off, 6.5s")
    ns.db.gameMenuClockFade = nil
    SO.scripts.OnUpdate(SO, 0)
    -- Audio settings: the game's Audio page, beside the menu
    mouseOver = SO
    SO.scripts.OnUpdate(SO, 0)
    mouseOver = false
    local realOpen, audioAt = Settings.OpenToCategory, nil
    Settings.OpenToCategory = function(id)
        audioAt = id
        realOpen(id)
        SettingsPanel:Open()
    end
    click(SO.more)
    click(SO.audio)
    print("gamemenu sound audio settings", "category=" .. tostring(audioAt), "beside=" .. tostring(M.Beside()),
        "settings=" .. tostring(SettingsPanel.shown), "menu=" .. tostring(f.shown) .. "/" .. tostring(M.holder.shown))
    -- (2026-11-25, the user's: Options and Macros opened from the menu were
    -- invisible) the window lent its own alpha stays so: the hook on
    -- SetIgnoreParentAlpha (the game's method tables; none here, so called
    -- as the game would) and the sweep leave a lent frame alone
    if M.under then
        local before = SettingsPanel.ignoreParentAlpha
        M.under.Noted(SettingsPanel, true)
        local hooked = SettingsPanel.ignoreParentAlpha
        M.under.Sweep()
        M.under.Step()
        print("gamemenu lent window", "lent=" .. tostring(before), "after the hook=" .. tostring(hooked),
            "after a sweep=" .. tostring(SettingsPanel.ignoreParentAlpha))
    end
    Settings.OpenToCategory = realOpen
    SettingsPanel:Close()
    print("gamemenu sound audio settings closed", "beside=" .. tostring(M.Beside()),
        "menu=" .. tostring(f.shown) .. "/" .. tostring(M.holder.shown))
    sound("gamemenu sound back")
    -- unticked on the Sections page: gone
    click(M.cog)
    page("sections")
    click(line("Sound"))
    sound("gamemenu sound hidden")
    click(line("Sound"))
    click(P.close)
    sound("gamemenu sound shown again")
    -- a row under the mouse: whisper and invite; a click on it whispers
    for _, c in ipairs(M.docked.all_ or {}) do
        if c.shown and c.person and c.person.name == "Thalen" then
            c.scripts.OnEnter(c)
            print("gamemenu row lit", "where=" .. tostring(c.where.shown), "whisper=" .. tostring(c.whisper.shown),
                "invite=" .. tostring(c.invite.shown))
            c.invite.scripts.OnClick(c.invite)
            c.whisper.scripts.OnClick(c.whisper)
        end
    end
    print("gamemenu people clicked", table.concat(W.clicked, ","))
    f:Show()
    -- a short screen: the people cut to the room, each list scrolled by
    -- the wheel (over its window, or over a row in it)
    M.docked.GetHeight = function() return 800 end
    for i = 1, 12 do table.insert(harnessFriends, { name = "F" .. i, level = 10, className = "Mage", area = "X",
        connected = true }) end
    M.Relayout()
    docked("gamemenu short")
    local fw = win("Friends")
    fw.scripts.OnMouseWheel(fw, -1)
    fw.scripts.OnMouseWheel(fw, -1)
    docked("gamemenu short wheel down")
    for _, c in ipairs(M.docked.all_ or {}) do
        if c.shown and c.person and c.win == fw then c.scripts.OnMouseWheel(c, -20) break end
    end
    docked("gamemenu short wheel end")
    fw.scripts.OnMouseWheel(fw, 30)
    docked("gamemenu short wheel back")
    M.docked.GetHeight = tall
    for _ = 1, 12 do table.remove(harnessFriends) end
    M.Relayout()
    print("gamemenu who", M.docked and "docked=" .. tostring(M.docked.shown), "ring=" .. tostring(M.ring.shown))
    -- the dress: Blizzard's words hidden, ours drawn
    local opts = f.buttons[1]
    for _, r in ipairs({ opts:GetRegions() }) do
        if r.kind == "FontString" and r.text then
            print("gamemenu text", r.text, "alpha=" .. tostring(r.alpha), "shown=" .. tostring(r.shown))
        end
    end
    print("gamemenu slices", "alpha=" .. tostring(opts.slices.alpha))
    -- a click is still the game's
    f.buttons[#f.buttons - 2].scripts.OnClick(f.buttons[#f.buttons - 2])
    print("gamemenu clicked", table.concat(W.clicked, ","), "shown=" .. tostring(f.shown) .. "/"
        .. tostring(M.holder.shown))
    ui("gamemenu ui closed")
    -- (2026-12-02, the user's: the console and side panel over the menu,
    -- opened in a fight) a protected strip in combat: the game blocks its
    -- SetIgnoreParentAlpha, so its alpha is held at 0 against its own fades
    -- (one asking 0.6 meanwhile), and given back as they last asked
    ;(function()
        local strip = ns.strips[-1]
        local was = strip.alpha
        strip.IsProtected = function() return true end
        strip.SetIgnoreParentAlpha = function(self, on)
            if inCombat then return end         -- (blocked: no error, as the game's)
            Region.SetIgnoreParentAlpha(self, on)
        end
        inCombat = true
        f:Show()
        local open = string.format("alpha=%s ignores=%s", tostring(strip.alpha), tostring(strip.ignoreParentAlpha))
        strip:SetAlpha(0.6)
        local faded = string.format("alpha=%s", tostring(strip.alpha))
        f:Hide()
        print("gamemenu in combat, a protected strip", "open " .. open, "its fade asks 0.6: " .. faded,
            string.format("closed alpha=%s ignores=%s", tostring(strip.alpha), tostring(strip.ignoreParentAlpha)))
        inCombat = false
        -- (2026-12-09) opened out of a fight, closed in one: its own alpha
        -- cannot be given back then; it is as the fight ends
        strip:SetAlpha(1)
        f:Show()
        local taken = tostring(strip.ignoreParentAlpha)
        inCombat = true
        f:Hide()
        local inFight = tostring(strip.ignoreParentAlpha)
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        print("gamemenu closed in a fight", "open ignores=" .. taken, "closed in it=" .. inFight,
            "the fight over=" .. tostring(strip.ignoreParentAlpha))
        -- the same, opened again before the fight ended: that opening's to
        -- give back, and given back at its close
        f:Show()
        inCombat = true
        f:Hide()
        f:Show()
        inCombat = false
        fire("PLAYER_REGEN_ENABLED")
        local during = tostring(strip.ignoreParentAlpha)
        f:Hide()
        print("gamemenu closed in a fight, open again", "the fight over, open=" .. during,
            "closed=" .. tostring(strip.ignoreParentAlpha))
        -- (2026-12-09, the user's: the side panel over the open menu, now
        -- and then) a frame left over it is named in the chat, once
        local stray = CreateFrame("Frame", "HarnessStray", UIParent)
        local said, realPrint = {}, print
        f:Show()
        stray.ignoreParentAlpha = true          -- (as if the menu never heard)
        print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
        M.under.Audit()
        M.under.Audit()                         -- (once a session: not twice)
        print = realPrint
        f:Hide()
        stray:Hide()
        local named = 0
        for _, l in ipairs(said) do if l:find("shown over the game menu", 1, true) and l:find("Stray") then named = named + 1 end end
        print("gamemenu a frame left over it", "named=" .. named, said[1] and said[1]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") or "")
        strip.IsProtected, strip.SetIgnoreParentAlpha = nil, nil
        strip:SetAlpha(was or 1)
    end)()
    -- opened again: the pool given out again, taken again
    W.noStore = true
    f:Show()
    state("gamemenu again")
    f:Hide()
    -- the Medallion ring, from its old name
    ns.db.gameMenu = "ribbon"
    f:Show()
    print("gamemenu medallion", "style=" .. M.Style(), "ring=" .. tostring(M.ring.shown),
        "docked=" .. tostring(M.docked.shown), "sound=" .. tostring(M.sound.shown))
    -- each medallion's centre: its angle and distance from the ring's centre
    local R = 0.30 * UIParent:GetHeight()
    local function centre(b)
        local p = b.points.TOP
        local size = b.h - 24
        return p[3], p[4] - size / 2
    end
    local out = {}
    for _, b in ipairs(f.buttons) do
        local x, y = centre(b)
        local deg = math.deg(math.atan2(y, x)) % 360
        table.insert(out, string.format("%s@%d/%s", M.Kind(b, f.closeButton), math.floor(deg + 0.5),
            math.abs(math.sqrt(x * x + y * y) - R) < 0.5 and "R" or string.format("%.0f", math.sqrt(x * x + y * y))))
    end
    for _, c in ipairs(M.holder.all_ or {}) do
        if c.kind == "Button" and c.parent == M.ring and c.shown and not c.layoutIndex then
            local x, y = centre(c)
            local deg = math.deg(math.atan2(y, x)) % 360
            table.insert(out, string.format("%s@%d/%s", tostring(M.Words(c)), math.floor(deg + 0.5),
                math.abs(math.sqrt(x * x + y * y) - R) < 0.5 and "R" or "off"))
        end
    end
    print("gamemenu medallion places", table.concat(out, " "))
    -- the chains: a bar from each centre to the next, its length and its turn
    local shown = {}
    for _, t in ipairs(M.bars) do
        if t.shown then
            local p = t.points.CENTER
            table.insert(shown, string.format("%.0f@%.0f(%.0f,%.0f)", t.w, math.deg(t.rotation or 0), p[3], p[4]))
        end
    end
    print("gamemenu medallion bars", #shown, table.concat(shown, " "))
    local d = {}
    for _, b in ipairs(f.buttons) do
        local kind = M.Kind(b, f.closeButton)
        for _, r in ipairs({ b:GetRegions() }) do
            if r.kind == "FontString" and r.text == b:GetText() then
                table.insert(d, kind .. "=" .. string.format("%.2f", r.textColor[1]))
            end
        end
    end
    print("gamemenu medallion words", table.concat(d, " "))
    -- a shortcut clicked (docked; the ring has none): the menu closes, the command runs
    f:Hide()
    ns.db.gameMenu = "docked"
    W.clicked = {}
    for _, words in ipairs({ "Cooldown Manager", "Click Casting" }) do
        f:Show()
        for _, c in ipairs(M.holder.all_ or {}) do
            if c.kind == "Button" and c.shown and M.Words(c) == words then c.scripts.OnClick(c) end
        end
    end

    print("gamemenu shortcut clicked", table.concat(W.clicked, ","), "shown=" .. tostring(f.shown) .. "/"
        .. tostring(M.holder.shown), "ui=" .. tostring(UIParent.alpha))
    f:Hide()

    -- Options and AddOns open beside the menu (docked); a click as the client
    -- gives it: PreClick, OnClick, PostClick; a frame later, the timers
    local function press(b)
        for _, k in ipairs({ "PreClick", "OnClick", "PostClick" }) do
            if b.scripts[k] then b.scripts[k](b, "LeftButton", false) end
        end
    end
    local function card(kind)
        for _, b in ipairs(f.buttons) do if M.Kind(b, f.closeButton) == kind then return b end end
    end
    local function frame()
        local t = W.timers
        W.timers = {}
        for _, fn in ipairs(t) do fn() end
    end
    local function win(w)
        return tostring(w.shown) .. "@" .. w:GetFrameStrata() .. "/" .. tostring(w.level)
            .. (w.ignoreParentAlpha and "+own" or "")
    end
    local proxy = CreateFrame("Frame", nil, UIParent)
    local function beside(tag)
        local kind = M.Beside()
        local lit = {}
        for _, b in ipairs(f.buttons) do
            local d = M.Deco(b)
            if d and d.held then table.insert(lit, M.Kind(b, f.closeButton) .. (d.fill.shown and "*" or "")) end
        end
        print(tag, "menu=" .. tostring(f.shown) .. "/" .. tostring(M.holder.shown), "beside=" .. tostring(kind),
            "lit=" .. table.concat(lit, ","), "ui=" .. tostring(UIParent.alpha),
            "settings=" .. win(SettingsPanel), "addons=" .. win(AddonList),
            "lent=" .. tostring(GameTooltip.ignoreParentAlpha) .. "," .. tostring(StaticPopup1.ignoreParentAlpha)
                .. "," .. tostring(proxy.ignoreParentAlpha),
            "catch=" .. tostring(M.holder:IsMouseEnabled()), "clicked=" .. table.concat(W.clicked, ","))
        W.clicked = {}
    end
    W.clicked = {}
    f:Show()
    press(card("options"))
    EventRegistry:TriggerEvent("MenuProxy.OnShow", proxy)
    beside("gamemenu beside options")
    frame()
    beside("gamemenu beside options, a frame on")
    -- a window beside the menu keeps the panel out, left alone or not
    M.fold.drive.scripts.OnUpdate(M.fold.drive, 20)
    print("gamemenu beside fold", string.format("p=%.2f want=%s", M.fold.p, tostring(M.fold.want)))
    -- Escape, or its own close: the game's way back to the menu
    SettingsPanel:Close()
    EventRegistry:TriggerEvent("MenuProxy.OnHide", proxy)
    frame()
    beside("gamemenu beside settings closed")
    press(card("addons"))
    beside("gamemenu beside addons")
    -- another card while one is beside: the first closed, with no way back
    press(card("options"))
    frame()
    beside("gamemenu beside addons to options")
    -- Return to Game: both go at once, not a frame later
    press(f.closeButton)
    beside("gamemenu beside return")
    frame()
    ui("gamemenu beside ui returned")
    -- the AddOns list's own close: back to the menu
    f:Show()
    press(card("addons"))
    HideUIPanel(AddonList)
    frame()
    beside("gamemenu beside addons closed")
    -- closed with no way back (another's Close(true)): the menu goes a frame later
    press(card("options"))
    SettingsPanel:Close(true)
    beside("gamemenu beside settings shut")
    frame()
    beside("gamemenu beside settings shut, a frame on")
    -- a card of the rest while one is beside, and a shortcut: both close
    f:Show()
    press(card("options"))
    press(card("macros"))
    frame()
    beside("gamemenu beside then macros")
    f:Show()
    press(card("addons"))
    for _, c in ipairs(M.holder.all_ or {}) do
        if c.kind == "Button" and c.shown and M.Words(c) == "Cooldown Manager" then c.scripts.OnClick(c) end
    end
    frame()
    beside("gamemenu beside then shortcut")
    -- the Medallion ring: Options closes the menu, as it did
    ns.db.gameMenu = "medallion"
    f:Show()
    press(card("options"))
    frame()
    beside("gamemenu beside medallion")
    -- the filter over the whole screen: the vignette as docked; even, two
    -- fifths of its strength
    filter("gamemenu filter medallion")
    ns.db.gameMenuFilterShape = "even"
    M.Arrange()
    filter("gamemenu filter medallion even")
    ns.db.gameMenuFilterShape = nil
    SettingsPanel:Close(true)
    ns.db.gameMenu = "docked"
end)() end
return true
