-- tools/harness/lfg.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, ns, pass, secret = H.events, H.ns, H.pass, H.secret
if pass.lfg then (function()
    local W = lfgWorld
    local G = ns.lfg
    local box = _G.MedalUILFG
    -- a frame passing: the box draws what changed
    local function frame() if box and box.shown and box.scripts.OnUpdate then box.scripts.OnUpdate(box, 0.016) end end
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
        frame()
    end
    print("lfg", "box=" .. tostring(box ~= nil), "setting=" .. tostring(ns.db.lfgWindow), "shown=" .. tostring(box and
        box.shown), "tool=" .. tostring(ns.lfgData.Has()))
    if not box then return end
    local function calls(tag)
        print(tag, #W.calls > 0 and table.concat(W.calls, ", ") or "none")
        W.calls = {}
    end
    local function rect(tag, f)
        local ok, q = pcall(resolve, f)
        print(tag, ok and q and string.format("%.0f,%.0f-%.0f,%.0f", q[1], q[2], q[3], q[4]) or "unresolved")
    end
    local function seg(row)
        local out = {}
        for _, b in ipairs(row.buttons) do
            if b.shown and b.data then
                table.insert(out, (b.label.text or "") .. (b.enabled and "" or "/off") .. (b.selected and "*" or ""))
            end
        end
        return table.concat(out, " | ")
    end
    local function press(row, key, mouse)
        local b = row.byKey[key]
        b.scripts.OnClick(b, mouse or "LeftButton")
        frame()
    end
    local function state(tag)
        print(tag, "shown=" .. tostring(box.shown), "page=" .. tostring(G.Current()), "title=" .. tostring(G.title.text),
            "tabs=" .. seg(G.tabs), "band=" .. seg(G.band),
            "theirs=" .. tostring(LFGParentFrame and LFGParentFrame.shown))
    end
    -- a dropdown: what it says (red when it wants a pick, dim when off)
    local function picker(p)
        local c = p.edge.color or {}
        return tostring(p.text.text) .. (p.off and " (off)" or "") .. ((c[1] or 0) > 0.8 and (c[2] or 1) < 0.4
            and " (red)" or "")
    end
    -- its list opened, and the choice starting with these words clicked
    local function menu()
        local out = {}
        for _, r in ipairs(_G.MedalUIOptionsMenu.rows) do
            if r.shown then table.insert(out, (r.mark.shown and "[v]" or "") .. r.text.text) end
        end
        return table.concat(out, " | ")
    end
    local function choose(p, words, show)
        p.scripts.OnClick(p, "LeftButton")
        local m = _G.MedalUIOptionsMenu
        if not (m and m.shown) then
            print("  no list for", picker(p))
            return
        end
        if show then print(show, menu()) end
        for _, r in ipairs(m.rows) do
            if r.shown and r.text.text:sub(1, #words) == words then
                r.scripts.OnClick(r, "LeftButton")
                break
            end
        end
        ns.OptionsUI.CloseMenu()
        frame()
    end
    local function shownRows(list)
        local out = {}
        for _, pool in pairs(list.pools) do
            for _, r in ipairs(pool) do if r.shown then table.insert(out, r) end end
        end
        table.sort(out, function(a, b) return a.points.TOPLEFT[4] > b.points.TOPLEFT[4] end)
        return out
    end
    -- the slots: T/H/D lit, t/h/d a ghost (wanted), o an open place, - none
    local function slots(r)
        local s = ""
        for _, d in ipairs(r.slots) do
            s = s .. (d.shown == false and "-" or d.state == "empty" and "o" or d.state == "on" and d.role:sub(1, 1)
                or d.role:sub(1, 1):lower())
        end
        return s
    end
    local function results(tag)
        local out = {}
        for _, r in ipairs(shownRows(G.browse.list)) do
            if r.gap then
                table.insert(out, "_")          -- a pane's gap
            elseif r.actions and not r.name then
                -- (2026-12-10) an open group's buttons, a row of their own
                table.insert(out, "  [" .. seg(r.actions) .. "]" .. (r.pane[4].shown and " ]" or ""))
            elseif r.what then
                -- and each member
                table.insert(out, "  " .. r.icon.role:sub(1, 1) .. ":" .. r.name.text
                    .. (r.tag.text ~= "" and " " .. r.tag.text or "") .. "(" .. r.what.text .. ")"
                    .. (r.mark.shown and "" or " (unmarked)"))
            elseif r.word then
                table.insert(out, "# " .. r.sign.text .. r.word.text .. " " .. r.count.text
                    .. (r.pane[4].shown and " ]" or ""))
            else
                local style = r.style.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                -- (2026-12-01) its activities, a line each: "+"-joined, the
                -- text size after them when more than one
                local acts = {}
                for _, t in ipairs(r.acts or { r.act }) do
                    if t.shown ~= false and (t.text or "") ~= "" then acts[#acts + 1] = t.text end
                end
                local actText = table.concat(acts, " + ")
                    .. (#acts > 1 and ("@" .. tostring(r.act.font and r.act.font[2])) or "")
                table.insert(out, string.format("%s %s%s / %s / %s%s [%s] %s%s%s%s", r.name.text, tostring(r.lvl.text),
                    r.new.shown and " (new)" or "", actText, r.zebra.shown and "~ " or "", style, slots(r), r.meta.text,
                    r.mark.shown and " OPEN" or "", r.pane[4].shown and " ]" or "", ""))
            end
        end
        print(tag, #out > 0 and table.concat(out, " || ") or ("empty: " .. tostring(G.browse.list.empty.text)))
    end
    local function row(list, field, text)
        for _, r in ipairs(shownRows(list)) do
            if r[field] and r[field].text and r[field].text:sub(1, #text) == text then return r end
        end
    end
    local function click(list, field, text, mouse)
        local r = row(list, field, text)
        if not r then
            print("  no row", text)
            return
        end
        r.scripts.OnClick(r, mouse or "LeftButton")
        frame()
    end

    -- 1. at login: Blizzard's addon asked for, its frame parked; Escape knows ours
    print("lfg login", "parked=" .. tostring(LFGParentFrame and LFGParentFrame.parent == ns.hidden),
        "escape=" .. tostring(table.concat(UISpecialFrames or {}, ","):find("MedalUILFG") ~= nil),
        "binding=" .. tostring(BINDING_NAME_MEDALUI_LFG))
    calls("lfg login calls")
    if lfgRetail then
        MedalUIToggleLFG()
        state("lfg retail open")
        G.who.list.frame.h = 200
        press(G.who.quick, "zone")
        calls("lfg retail who")
        harnessWho = { { fullName = "Arlenne", level = 24, raceStr = "Gnome", classStr = "Mage", filename = "MAGE",
            area = "Westfall", fullGuildName = "Silver Hand" } }
        fire("WHO_LIST_UPDATE")
        print("lfg retail found", G.who.found.text)
        calls("lfg retail answered")
        return
    end
    -- 2. the game's LFG button opens ours, on Browse. (2026-11-25, the
    -- user's: /who's answer shows the game's window too, with no click, and
    -- the search there was blocked) Opened by the game's window: nothing
    -- sent, the list waiting for Search; pressed, it asks for everything
    -- that suits
    ToggleLFGParentFrame()
    state("lfg open")
    rect("lfg box", box)
    calls("lfg open by theirs: nothing sent")
    frame()
    results("lfg open waits")
    G.browse.go.scripts.OnClick(G.browse.go)
    calls("lfg open calls")
    print("lfg pickers", picker(G.browse.cat), picker(G.browse.acts))
    -- no categories yet (the game's finder not loaded): the pickers and the
    -- page drawn, no error (11-20: "table index is nil")
    do
        local cats = W.cats
        W.cats = {}
        local ok, err = pcall(function() G.Refresh() end)
        print("lfg no categories", "ok=" .. tostring(ok) .. (ok and "" or (" " .. tostring(err))),
            picker(G.browse.cat), picker(G.browse.acts))
        W.cats = cats
        G.Refresh()
    end
    G.browse.list.frame.h = 600
    fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    results("lfg results")
    -- (2026-11-25, the user's: each section its own window) each pane's
    -- head: its title, its columns (from a row's left), its top and foot
    do
        local out = {}
        for _, r in ipairs(shownRows(G.browse.list)) do
            if r.cols then
                local function x(w) local pt = w.points.LEFT or w.points.RIGHT return tostring(pt and pt[3]) end
                table.insert(out, string.format("%s: %s@%s %s@%s %s@%s %s@%s top=%s h=%s", r.word.text,
                    r.cols.leader.text, x(r.cols.leader), r.cols.act.text, x(r.cols.act), r.cols.roles.text,
                    x(r.cols.roles), r.cols.age.text, x(r.cols.age), tostring(r.pane[3].shown), tostring(r.h)))
            end
        end
        print("lfg panes", table.concat(out, " | "), "list@" .. tostring(G.browse.list.frame.points.TOPLEFT[4]))
    end
    print("lfg band", seg(G.band))
    -- 3. the role filter: groups needing a tank, players offering it; then healers; then words
    G.browse.discs[1].scripts.OnClick(G.browse.discs[1])
    frame()
    results("lfg need tank")
    G.browse.discs[1].scripts.OnClick(G.browse.discs[1])
    G.browse.discs[2].scripts.OnClick(G.browse.discs[2])
    frame()
    results("lfg need healer")
    G.browse.discs[2].scripts.OnClick(G.browse.discs[2])
    G.browse.search:SetText("sfk")
    G.browse.search.scripts.OnTextChanged(G.browse.search, true)
    frame()
    results("lfg words sfk")
    G.browse.search:SetText("")
    G.browse.search.scripts.OnTextChanged(G.browse.search, true)
    -- 4. a section folded
    click(G.browse.list, "word", "Players")
    results("lfg players folded")
    click(G.browse.list, "word", "Players")
    -- 5. a group opened: its members, Send message; no invite for a group
    click(G.browse.list, "name", "Thalric")
    results("lfg group open")
    -- (2026-11-27, the user's) a member's name stops short of its level and
    -- class (under Activity): a long one cut, "(leader)" kept after it
    do
        local out = {}
        for _, x in ipairs(shownRows(G.browse.list)) do
            if x.what then
                local p = x.what.points.LEFT
                local right = 48 + (x.name.w and x.name.w > 0 and x.name.w or x.name:GetStringWidth())
                    + (x.tag.text ~= "" and 6 + x.tag:GetStringWidth() or 0)
                table.insert(out, string.format("%s w=%s ends=%d level at=%d clear=%s", x.name.text,
                    tostring(x.name.w), right, p[3], tostring(right + 8 <= p[3])))
            end
        end
        print("lfg member names", table.concat(out, " | "))
    end
    print("lfg group band", seg(G.band))
    do
        local act
        for _, r in ipairs(shownRows(G.browse.list)) do if r.actions and not r.name then act = r end end
        press(act.actions, "message")
    end
    click(G.browse.list, "name", "Thalric", "RightButton")
    calls("lfg group calls")
    click(G.browse.list, "name", "Thalric")
    -- (2026-12-10, the user's) a raid of forty opened after another group
    -- was open: every row after it was hidden (the group one row, taller
    -- than the list). Its members rows of their own: drawn as far as the
    -- list goes, the rest reached by scrolling, the Players after them
    do
        local function person(name, level, file, className, role, roles, leader)
            return { name = name, level = level, classFilename = file, className = className, assignedRole = role,
                lfgRoles = roles, isLeader = leader }
        end
        local function counts(t, h, d)
            return { TANK_REMAINING = t, HEALER_REMAINING = h, DAMAGER_REMAINING = d }
        end
        local people = { person("Samantha", 60, "PRIEST", "Priest", "HEALER", { healer = true }, true) }
        local classes = { { "WARRIOR", "Warrior", "TANK" }, { "MAGE", "Mage", "DAMAGER" }, { "PRIEST", "Priest", "HEALER" } }
        for i = 2, 40 do
            local c = classes[i % 3 + 1]
            people[i] = person("Raider" .. i, 60, c[1], c[2], c[3], { dps = true })
        end
        W.results[15] = { info = { searchResultID = 15, activityIDs = { 796 }, leaderName = "Samantha", numMembers = 40,
            age = 400, comment = "LFM Onyxia 40M", generalPlaystyle = 2, voiceMode = 0, newPlayerFriendly = false },
            people = people, counts = counts(0, 0, 0) }
        table.insert(W.order, 3, 15)
        fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
        click(G.browse.list, "name", "Thalric")
        click(G.browse.list, "name", "Samantha")
        local function tally(tag)
            local rows, members, last, heads = shownRows(G.browse.list), 0, nil, {}
            for _, r in ipairs(rows) do
                if r.what then members = members + 1; last = r.name.text end
                if r.word then heads[#heads + 1] = r.word.text end
            end
            print("lfg raid " .. tag, "rows=" .. #rows, "members=" .. members, "last member=" .. tostring(last),
                "heads=" .. table.concat(heads, ","), "first=" .. G.browse.list.first)
        end
        tally("opened")
        -- (2026-12-10, the user's) its members by role, x/x/x, under its slots;
        -- a five-man's none
        do
            local sam, thal = row(G.browse.list, "name", "Samantha"), row(G.browse.list, "name", "Thalric")
            local function plain(t) return (t or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") end
            print("lfg raid tally", "raid=" .. tostring(sam.tally.shown) .. " " .. plain(sam.tally.text),
                "at=" .. tostring(sam.tally.points.TOPLEFT[4] and sam.tally.points.TOPLEFT[3]) .. ","
                    .. tostring(sam.tally.points.TOPLEFT[4]),
                "five-man=" .. tostring(thal.tally.shown))
        end
        G.browse.list:Scroll(100)
        tally("scrolled to the end")
        G.browse.list:Scroll(-100)
        click(G.browse.list, "name", "Samantha")
        W.results[15] = nil
        table.remove(W.order, 3)
        fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    end
    -- 6. a player picked: Invite
    click(G.browse.list, "name", "Ilrana")
    print("lfg player band", seg(G.band))
    press(G.band, "invite")
    press(G.band, "message")
    calls("lfg player calls")
    -- 7. the activity filter, then another category
    choose(G.browse.acts, "The Deadmines", "lfg activities list")
    -- a dropdown's pick does not search (the game refuses it there,
    -- 2026-11-09 and 2026-11-12): the list waits for Search
    calls("lfg filtered: nothing sent")
    print("lfg pickers filtered", picker(G.browse.acts), G.browse.list.empty.text, "band=" .. seg(G.band))
    G.browse.go.scripts.OnClick(G.browse.go)
    calls("lfg filtered, searched")
    choose(G.browse.acts, "The Deadmines")
    calls("lfg unfiltered: nothing sent")
    choose(G.browse.cat, "Quests", "lfg categories list")
    calls("lfg category, while one is out")
    fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    -- the answer is of the old picks: not shown; the search waits for a click
    calls("lfg category, answered: nothing sent from the event")
    print("lfg stale", G.browse.list.empty.text, "band=" .. seg(G.band))
    print("lfg pickers again", picker(G.browse.cat), picker(G.browse.acts), "saved=" .. tostring(ns.db.lfgCategory))
    G.browse.go.scripts.OnClick(G.browse.go)
    calls("lfg search clicked")
    state("lfg searching")
    fire("LFG_LIST_SEARCH_FAILED")
    -- the game refuses a search: not stuck searching, the list waits for a click
    local search = C_LFGList.Search
    C_LFGList.Search = function() fire("ADDON_ACTION_BLOCKED", "MedalUI", "UNKNOWN()") end
    choose(G.browse.cat, "Dungeons")
    G.browse.go.scripts.OnClick(G.browse.go)
    print("lfg refused", "searching=" .. tostring(ns.lfgData.searching), G.browse.list.empty.text,
        "band=" .. seg(G.band))
    C_LFGList.Search = search
    G.browse.go.scripts.OnClick(G.browse.go)
    calls("lfg refused, then clicked")
    fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    results("lfg results again")
    -- results the game keeps secret (the modern client in an instance or a
    -- fight; every field but the partyGUID, 2026-11-12): not read, and the
    -- list says so. A part kept secret in a plain one is left out
    if issecretvalue then
        local saved, savedOrder = W.results, W.order
        local function kept(id)
            local t = { partyGUID = "Party-6943-1-" .. id }
            for _, k in ipairs({ "searchResultID", "activityIDs", "leaderName", "numMembers", "age", "comment",
                "generalPlaystyle", "voiceMode", "newPlayerFriendly", "isDelisted", "hasSelf", "name" }) do
                t[k] = secret()
            end
            return { info = t, people = {}, counts = {} }
        end
        local part = { info = saved[11].info,
            counts = { TANK_REMAINING = secret(), HEALER_REMAINING = 1, DAMAGER_REMAINING = 0 },
            people = { saved[11].people[1], { name = secret(), level = 20, classFilename = "MAGE", className = "Mage",
                assignedRole = "DAMAGER", lfgRoles = { dps = true } }, saved[11].people[3] } }
        W.results = { [21] = kept(21), [22] = kept(22), [11] = part }
        W.order = { 21, 11, 22 }
        G.browse.go.scripts.OnClick(G.browse.go)
        fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
        results("lfg some secret")
        local r = ns.lfgData.results[1]
        print("lfg some secret", "hidden=" .. ns.lfgData.hidden, "members=" .. (r and #r.members or -1),
            "needs tank=" .. tostring(r and r.needs.TANK), G.browse.list.empty.text)
        W.order = { 21, 22 }
        G.browse.go.scripts.OnClick(G.browse.go)
        fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
        print("lfg all secret", "hidden=" .. ns.lfgData.hidden, "shown=" .. #ns.lfgData.results,
            G.browse.list.empty.text)
        W.results, W.order = saved, savedOrder
        G.browse.go.scripts.OnClick(G.browse.go)
        fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    end
    W.calls = {}
    -- 8. List me: Blizzard's note box moved in; nothing posts until a playstyle
    press(G.tabs, "list")
    G.listme.list.frame.h = 300
    G.Refresh()
    state("lfg list")
    print("lfg note hosted", "parent=" .. tostring(LFGListingComment.parent == G.listme.note),
        "missing=" .. tostring(G.listme.missing.shown), "count=" .. G.listme.count.text,
        "border=" .. tostring(LFGListingComment.TopLeftTex:GetAlpha() == 0 and LFGListingComment.MiddleTex:GetAlpha() == 0
            and "hidden" or "shown"))
    -- the medallions: lit (rim bright) as T/H/D, dark as t/h/d, x when the class cannot
    local function medals()
        local out = ""
        for _, m in ipairs(G.listme.medals) do
            local l = m.role:sub(1, 1)
            out = out .. (not m.can and "x" or m.on and l or l:lower())
        end
        return out .. " (" .. tostring(G.listme.chosen.text) .. " / " .. tostring(G.listme.as.text) .. ")"
    end
    local function medal(role)
        for _, m in ipairs(G.listme.medals) do
            if m.role == role then
                m.scripts.OnClick(m, "LeftButton")
                frame()
            end
        end
    end
    local function answer(tag)
        W.roles = table.remove(W.sent, 1) or W.roles
        fire("LFG_LIST_ROLE_UPDATE")
        print(tag, "roles=" .. medals())
    end
    local function acts(tag)
        local out = {}
        for _, x in ipairs(shownRows(G.listme.list)) do
            if x.gap then
            elseif x.word then table.insert(out, "#" .. tostring(x.tick.state) .. " " .. x.word.text .. " " .. x.count.text)
            else table.insert(out, (x.tick.state and "[v]" or "[ ]") .. x.name.text .. " " .. x.range.text
                .. (x.pane[4].shown and " ]" or "")) end
        end
        print(tag, "roles=" .. medals(), "new=" .. tostring(G.listme.new.tick.state), "cat=" .. picker(G.listme.cat),
            "style=" .. picker(G.listme.style), "voice=" .. picker(G.listme.voice),
            "all=" .. tostring(G.listme.all.tick.state), "heading=" .. G.listme.acts.word.text .. " " .. G.listme.acts.count.text)
        print(tag .. " rows", table.concat(out, " | "))
        print(tag .. " status", tostring(G.listme.status.text), "band=" .. seg(G.band))
    end
    acts("lfg list rows")
    -- the group's tick picks all its activities; All level ranges shows the raids too
    click(G.listme.list, "word", "Dungeons")
    acts("lfg list all dungeons")
    -- (2026-11-25, the user's pick: List me's plates) each activity a plate,
    -- the picked lit (its edge gold, its glow shown); the roles on a plate
    do
        local out = {}
        for _, x in ipairs(shownRows(G.listme.list)) do
            if x.p then
                local e = x.p.plate.edges[3].color
                table.insert(out, string.format("%s:h%s edge=%.2f glow=%s tag=%s", x.name.text, tostring(x.p.h),
                    e and e[1] or -1, tostring(x.p.plate.halo[1].shown), tostring(x.tag.shown)))
            end
        end
        print("lfg list plates", "roles plate=" .. tostring(G.listme.roles and G.listme.roles.plate ~= nil),
            table.concat(out, " | "))
    end
    click(G.listme.list, "name", "Wailing Caverns")
    click(G.listme.list, "name", "Scarlet Monastery")
    G.listme.all.scripts.OnClick(G.listme.all)
    frame()
    acts("lfg list all levels")
    G.listme.all.scripts.OnClick(G.listme.all)
    frame()
    calls("lfg list cvar")
    -- roles: each click lights what was clicked, the game's answers late
    print("lfg roles at first", medals())
    -- under the mouse a medallion lights itself (its rim), with no halo
    for _, m in ipairs(G.listme.medals) do
        -- (2026-11-26) the rim the medallions' bezel: tinted, not painted
        local function red() return m.art.rim.vertex and m.art.rim.vertex[1] end
        local before = red()
        m.scripts.OnEnter(m)
        local hot = red()
        m.scripts.OnLeave(m)
        print("lfg medal hover", m.role, string.format("%.2f>%.2f>%.2f", before or -1, hot or -1,
            red() or -1), "halo=" .. tostring(m.halo ~= nil))
    end
    medal("TANK")
    print("lfg roles tank (the class cannot)", medals())
    medal("DAMAGER")
    print("lfg roles damage", medals())
    medal("HEALER")
    print("lfg roles healer off", medals())
    calls("lfg roles sent")
    answer("lfg roles the first answer, a moment after: kept back")
    answer("lfg roles the second")
    local timers = W.timers
    W.timers = {}
    for _, fn in ipairs(timers) do fn() end
    frame()
    print("lfg roles the game's word", medals())
    medal("HEALER")
    W.sent = {}
    W.roles = W.asked
    now = now + 5
    fire("LFG_LIST_ROLE_UPDATE")
    print("lfg roles answered at once", medals())
    -- then the playstyle (its list), new players, the voice, the note
    choose(G.listme.style, "Relaxed", "lfg playstyles")
    G.listme.new.scripts.OnClick(G.listme.new)
    -- (2026-12-13, the user's) New players on the plate's foot, the roles'
    -- words bounded at its right: nothing runs under anything at larger text
    ;(function()
        local np, cp = G.listme.new.points, G.listme.chosen.points
        local function at(p) return p and (p[2] .. " " .. p[3] .. "," .. p[4]) or "-" end
        print("lfg listme layout", "plate h=" .. math.floor(G.listme.roles:GetHeight()),
            "new=" .. at(np.BOTTOMLEFT) .. (np.TOPRIGHT and " topright!" or ""),
            "words right=" .. at(cp.RIGHT), "wrap=" .. tostring(G.listme.chosen.wordWrap))
    end)()
    choose(G.listme.voice, "Discord", "lfg voices")
    LFGListingComment.EditBox:SetText("Tank, quests for both")
    LFGListingComment.EditBox.scripts.OnTextChanged(LFGListingComment.EditBox, true)
    acts("lfg list ready")
    print("lfg note", G.listme.count.text)
    press(G.band, "post")
    -- listed: Browse, picked as the listing is; not searched in the same
    -- click (the game runs one restricted call a click: 2026-11-12, refused)
    calls("lfg listed")
    print("lfg listed, browsing", "page=" .. tostring(ns.db.lfgPage), picker(G.browse.cat), picker(G.browse.acts),
        G.browse.go.label.text, G.browse.list.empty.text)
    G.browse.go.scripts.OnClick(G.browse.go)
    calls("lfg listed, then Search")
    fire("LFG_LIST_SEARCH_RESULTS_RECEIVED")
    press(G.tabs, "list")
    fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    W.applicants = { 1, 2 }
    now = now + 240
    W.entry.duration = 240
    fire("LFG_LIST_ACTIVE_ENTRY_UPDATE")
    acts("lfg list listed")
    -- an update keeps the playstyle: it is not sent, and its dropdown is off
    click(G.listme.list, "name", "Shadowfang Keep")
    press(G.band, "post")
    calls("lfg updated")
    print("lfg updated, stays", "page=" .. tostring(ns.db.lfgPage))
    press(G.tabs, "browse")
    print("lfg browse band listed", seg(G.band))
    press(G.tabs, "list")
    press(G.band, "delist")
    calls("lfg delisted")
    acts("lfg list delisted")
    -- the listing timed out
    fire("LFG_LIST_ENTRY_EXPIRED_TIMEOUT")
    print("lfg expired", G.listme.status.text)
    -- in a group, led by someone else: their call
    grouped = true
    W.groupRole = "HEALER"
    fire("GROUP_ROSTER_UPDATE")
    acts("lfg list in a group")
    medal("DAMAGER")
    print("lfg group role asked", medals())
    calls("lfg group role")
    fire("PLAYER_ROLES_ASSIGNED")
    print("lfg group role assigned", medals())
    grouped = false
    W.groupRole = nil
    fire("GROUP_ROSTER_UPDATE")
    -- no playstyle: refused before the game is asked
    ns.db.lfgPlaystyle = false
    local ok, why = ns.lfgData.Post({ ids = { 796 }, voice = 0 })
    print("lfg no playstyle", tostring(ok), tostring(why))
    calls("lfg no playstyle calls")
    -- 9. Who: a quick pick, the filters, the sort, the answer
    press(G.tabs, "who")
    G.who.list.frame.h = 140
    G.Refresh()
    state("lfg who")
    print("lfg who empty", G.who.list.empty.text, "quick=" .. seg(G.who.quick))
    press(G.who.quick, "zone")
    calls("lfg who asked")
    print("lfg who pending", G.who.found.text, G.who.query.edit:GetText())
    choose(G.who.class, "Mage", "lfg who classes")
    choose(G.who.race, "Gnome", "lfg who races")
    choose(G.who.zone, "Westfall", "lfg who zones")
    calls("lfg who filtered")
    print("lfg who pickers", picker(G.who.class), picker(G.who.race), picker(G.who.zone), picker(G.who.sort))
    choose(G.who.sort, "Level", "lfg who sorts")
    calls("lfg who sorted")
    print("lfg who sort", picker(G.who.sort), "saved=" .. tostring(ns.db.lfgWhoSort))
    harnessWho = {}
    for i, n in ipairs({ "Arlenne", "Ahrymx", "Coldrin", "Dessa", "Erwin", "Fiora", "Gallo" }) do
        table.insert(harnessWho, { fullName = n, level = 20 + i, raceStr = "Gnome", classStr = "Mage", filename = "MAGE",
            area = "Westfall", fullGuildName = i % 2 == 0 and "Silver Hand" or "" })
    end
    local numWho = C_FriendList.GetNumWhoResults
    C_FriendList.GetNumWhoResults = function() return #harnessWho, 120 end
    fire("WHO_LIST_UPDATE")
    C_FriendList.GetNumWhoResults = numWho
    calls("lfg who answered")
    local function people(tag)
        local out = {}
        for _, x in ipairs(shownRows(G.who.list)) do
            table.insert(out, x.name.text .. " " .. x.what.text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. " "
                .. x.zone.text .. " " .. x.guild.text .. (x.invite.shown and " [Invite]" or "") .. (x.mark.shown and " *" or ""))
        end
        print(tag, G.who.found.text, "quick=" .. seg(G.who.quick), table.concat(out, " | "))
    end
    people("lfg who rows")
    click(G.who.list, "name", "Coldrin")
    people("lfg who picked")
    print("lfg who band", seg(G.band))
    press(G.band, "whisper")
    press(G.band, "invite")
    press(G.band, "friend")
    local r = row(G.who.list, "name", "Arlenne")
    r.invite.scripts.OnClick(r.invite, "LeftButton")
    click(G.who.list, "name", "Dessa", "RightButton")
    calls("lfg who calls")
    click(G.who.list, "name", "Ahrymx")
    print("lfg who band, you", seg(G.band))
    G.who.list:Scroll(3)
    people("lfg who scrolled")
    press(G.who.quick, "clear")
    people("lfg who cleared")
    print("lfg who pickers cleared", picker(G.who.class), picker(G.who.race), picker(G.who.zone))
    -- 10. the game's own ways in and out
    ToggleLFGParentFrame()
    state("lfg game closes theirs: Who stays")
    ToggleLFGParentFrame()
    state("lfg game opens: Browse")
    ToggleLFGParentFrame()
    state("lfg game closes: ours too")
    MedalUIToggleLFG()
    state("lfg binding opens")
    MedalUIToggleLFG()
    state("lfg binding closes")
    MedalUIToggleLFG()
    G.box.scripts.OnHide(G.box)          -- Escape's Hide, as the harness has it
    box.shown = false
    state("lfg escape")
    ShowUIPanel(FriendsFrame)
    WhoFrame:Show()
    state("lfg who tab")
    MedalUIToggleLFG()
    LFGWhoListFrame:Show()
    state("lfg their who tab")
    -- /who with theirs open: the panel manager shows theirs again, then the Who tab
    MedalUIToggleLFG()
    ToggleLFGParentFrame()
    state("lfg theirs open again")
    W.calls = {}
    LFGParentFrame:Show()
    WhoFrame:Show()
    state("lfg slash who over theirs")
    calls("lfg slash who calls")
    -- (2026-11-25, the user's: /who opened Browse) /who's answer with both
    -- closed: the panel manager shows theirs, its Who list already the tab
    -- shown (no Show of it): ours on Who, nothing sent
    -- (as WhoList.lua's UpdateWhoList: theirs set to its Who tab, then shown;
    -- its list frame not shown)
    if ns.lfg.IsShown() then MedalUIToggleLFG() end
    LFGParentFrame:Hide()
    W.calls = {}
    PanelTemplates_SetTab(LFGParentFrame, 3)
    ShowUIPanel(LFGParentFrame)
    state("lfg slash who, both closed")
    calls("lfg slash who, both closed calls")
    -- the game's button after: theirs shown (its Who tab still the one
    -- chosen; set again as it shows), ours on Browse
    MedalUIToggleLFG()
    LFGParentFrame:Hide()
    local realShow = LFGParentFrame.Show
    LFGParentFrame.Show = function(self)
        self.shown = true
        PanelTemplates_SetTab(self, self.selectedTab)
        self.shown = false
        realShow(self)
    end
    LFGParentFrame:Show()
    LFGParentFrame.Show = realShow
    state("lfg game opens after a /who: Browse")
    -- /who again, ours open on Browse: ours to Who
    PanelTemplates_SetTab(LFGParentFrame, 3)
    ShowUIPanel(LFGParentFrame)
    state("lfg slash who, ours open on Browse")
    print("lfg friends", "shown=" .. tostring(FriendsFrame.shown))
    -- 11. covered by the character window; closed by an NPC window
    local char = ns.character and ns.character.window
    if char then
        char:Show()
        if char.scripts.OnShow then char.scripts.OnShow(char) end
        state("lfg under character")
        char:Hide()
        if char.scripts.OnHide then char.scripts.OnHide(char) end
        state("lfg character gone")
    end
    local npc = ns.npc and ns.npc.box
    if npc then
        npc:Show()
        if npc.scripts.OnShow then npc.scripts.OnShow(npc) end
        state("lfg npc opens")
        npc:Hide()
    end
    print("lfg dump")
    ns.lfgData.Dump()
end)() end
return true
