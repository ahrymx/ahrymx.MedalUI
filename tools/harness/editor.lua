-- tools/harness/editor.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, events, isSecret, modsDown, ns, secret = H.Region, H.events, H.isSecret, H.modsDown, H.ns, H.secret
function EditorPass()
    local E = ns.editor
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local function n(v)
        if isSecret(v) then return "S" end
        return v and string.format("%.0f", v) or "-"
    end
    local function rel(b, r)
        if r == b then return "frame" elseif r == b.health then return "health"
        elseif r == b.power then return "power" elseif r == b.name then return "name"
        elseif r == b.text then return "text" end
        return r and (r.GetName and r:GetName() or "other") or "nil"
    end
    local function pts(b, r)
        local o = {}
        for i = 1, r:GetNumPoints() do
            local p, to, rp, x, y = r:GetPoint(i)
            o[#o + 1] = p .. ">" .. rel(b, to) .. "." .. rp .. "," .. n(x) .. "," .. n(y)
        end
        return table.concat(o, " ")
    end
    local function fonts(r)
        local f, s, fl = r:GetFont()
        return f and (n(s) .. (fl and fl ~= "" and "/" .. fl or "")) or "nofont"
    end
    local function piece(tag, b, id)
        local got = E.PIECES[id].get(b)
        if not got then print("  " .. tag, id, "none"); return end
        local r = E.PIECES[id].type == "row" and got[1] or got
        print("  " .. tag, id, pts(b, r), n(r.w) .. "x" .. n(r.h), "alpha=" .. n((r.alpha or 1) * 100),
            E.PIECES[id].type == "text" and ("font=" .. fonts(r) .. " justify=" .. tostring(r.justifyH)
                .. " text=" .. tostring(r.text)) or "")
    end
    -- every piece of every button on every frame, to compare before and after
    local function everything()
        local o = {}
        for _, frame in ipairs(E.FRAMES) do
            for i, b in ipairs(frame.buttons()) do
                for _, id in ipairs(frame.pieces) do
                    local got = E.PIECES[id].get and E.PIECES[id].get(b)
                    if got then
                        for k, r in ipairs(E.PIECES[id].type == "row" and got or { got }) do
                            o[#o + 1] = frame.id .. i .. id .. k .. "=" .. pts(b, r) .. " " .. n(r.w) .. "x"
                                .. n(r.h) .. " " .. fonts(r) .. " " .. tostring(r.GetJustifyH and r:GetJustifyH())
                        end
                    end
                end
            end
        end
        return o
    end
    local function same(a, b)
        local diff = 0
        for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then diff = diff + 1 end end
        return #a .. " pieces, " .. diff .. " moved"
    end
    local function stored(key)
        local p = MedalUIDB.profiles and MedalUIDB.profiles[ns.db.consoleProfile]
        local function s(t)
            if type(t) ~= "table" then return tostring(t) end
            local k = {}
            for piece, f in pairs(t) do
                local fs = {}
                for field, v in pairs(f) do fs[#fs + 1] = field .. "=" .. tostring(v) end
                table.sort(fs)
                k[#k + 1] = piece .. "{" .. table.concat(fs, ",") .. "}"
            end
            table.sort(k)
            return table.concat(k, " ")
        end
        return "profile=" .. s(p and p[key]) .. " global=" .. s(MedalUIDB.global and MedalUIDB.global[key])
    end
    local P, T = ns.units.player, ns.units.target

    -- untouched: the editor's apply moves nothing
    ns.SetOption("simParty", true)
    stateTick()
    local before = everything()
    E.ApplyAll()
    print("editor untouched", same(before, everything()))

    -- the level: on every frame, shown but on the raid and the arena; an
    -- enemy's coloured by difficulty, a friend's dim, a boss's "??" in red
    for _, frame in ipairs(E.FRAMES) do
        local list = frame.buttons()
        if not list[1] then print("level " .. frame.id, "no buttons") end
        for i = 1, frame.id == "unit" and 2 or math.min(1, #list) do
            local b = list[i]
            local r = E.PIECES.level.get(b)
            local c = r and r.textColor or {}
            print("level " .. frame.id, tostring(b.unit), "shown=" .. tostring(E.Shown(frame, "level")),
                r and ("text=" .. tostring(r.text) .. " colour=" .. table.concat({ n((c[1] or 0) * 100),
                    n((c[2] or 0) * 100), n((c[3] or 0) * 100) }, ",") .. " at=" .. pts(b, r)
                    .. " font=" .. fonts(r) .. " alpha=" .. n((r.alpha or 1) * 100)) or "none")
        end
    end
    piece("level target", T, "level")

    -- the window: its tabs, the pieces of the chosen frame
    ns.BuildEditor()
    ns.OpenEditor("unit")
    local w = MedalUIEditor
    local function window(tag)
        local t, r = {}, {}
        for _, b in ipairs(w.tabs) do t[#t + 1] = b.text.text end
        for _, row in ipairs(w.list.rows) do
            if row.shown and row.heading then r[#r + 1] = "[" .. row.heading .. "]"
            elseif row.shown then
                r[#r + 1] = row.text.text .. (row.mark.shown and "*" or "") .. (row.lit.shown and "<" or "")
            end
        end
        local c = {}
        for field, ctl in pairs(w.controls) do if ctl.shown then c[#c + 1] = field end end
        table.sort(c)
        local pt = {}
        for _, b in ipairs(w.body.tabStrip.tabs) do
            if b.shown and w.body.tabStrip.shown then pt[#pt + 1] = b.id .. (b.id == w.tab and "<" or "") end
        end
        print("editor window " .. tag, "shown=" .. tostring(w.shown), "tabs=" .. table.concat(t, ","),
            "pieces=" .. table.concat(r, ","), "piece tabs=" .. table.concat(pt, ","), "controls=" .. table.concat(c, ","))
        print("  title=" .. tostring(w.body.title.text), "changed=" .. tostring(w.body.changed:IsShown()),
            "crumb=" .. tostring(w.crumb.text), "scope=" .. tostring(w.stage.scope.text))
    end
    window("unit")
    -- the Settings window's shell: the head, the sidebar's headings and the
    -- piece lit, Shown in the piece's band, its tabs across the card
    ;(function()
        local heads, lit = {}, {}
        for _, row in ipairs(w.list.rows) do
            if row.shown and row.heading then heads[#heads + 1] = row.head.text end
            if row.shown and row.piece and row.bar:IsShown() then lit[#lit + 1] = row.text.text end
        end
        local sh, st = w.controls.shown, w.body.tabStrip
        local t1, tn = st.tabs[1], st.tabs[2]
        local on, widths, hairs = {}, {}, 0
        for _, b in ipairs(w.tabs) do if b.foot:IsShown() then on[#on + 1] = b.text.text end end
        for _, b in ipairs(st.tabs) do if b.shown then widths[#widths + 1] = string.format("%.0f", b:GetWidth()) end end
        for _, c in pairs(w.controls) do if c.hair and c.shown and c.hair:IsShown() then hairs = hairs + 1 end end
        print("editor shell tabs", "frame lit=" .. table.concat(on, ","), "piece tabs=" .. table.concat(widths, ","),
            "hairlines=" .. hairs)
        print("editor shell", "head=" .. tostring(w.title.text) .. "|" .. tostring(w.version.text):gsub("%d[%d.]*", "v"),
            "size=" .. w:GetWidth() .. "x" .. w:GetHeight(), "heads=" .. table.concat(heads, ","), "lit=" .. table.concat(lit, ","),
            "shown in band=" .. tostring(sh:GetTop() > w.body:GetTop() - 36 and sh:GetRight() <= w.body:GetRight()),
            "strip=" .. string.format("%.0f..%.0f of %.0f", t1:GetLeft() - w.body:GetLeft(), tn:GetRight() - w.body:GetLeft(),
                w.body:GetWidth()), "close=" .. tostring(w.close.text.text) .. ":" .. tostring(w.close.style))
    end)()
    local function choose(id, which)
        for _, b in ipairs(w.tabs) do if b.frame.id == id then b.scripts.OnClick(b) end end
        for _, row in ipairs(w.list.rows) do
            if row.shown and row.piece == which then row.scripts.OnClick(row) end
        end
    end
    local function set(field, v) w.controls[field].spec.set(v) end
    local function get(field) return w.controls[field].spec.get() end
    -- the piece's tabs: click one by name; the shown tabs and their fields
    local function pickTab(id)
        for _, b in ipairs(w.body.tabStrip.tabs) do if b.shown and b.id == id then b.scripts.OnClick(b) end end
    end
    local function shownTabs()
        local t = {}
        if not w.body.tabStrip.shown then return t end
        for _, b in ipairs(w.body.tabStrip.tabs) do if b.shown then t[#t + 1] = b.id end end
        return t
    end
    local function fields()
        local order = {}
        for field, ctl in pairs(w.controls) do
            if ctl.shown and field ~= "reset" then order[#order + 1] = { field, -(ctl:GetTop() or 0) } end
        end
        -- (2026-11-30) a tab's headings, among its rows (#icon, #text)
        for id, h in pairs(w.heads or {}) do
            if h.shown then order[#order + 1] = { id, -(h:GetTop() or 0) } end
        end
        table.sort(order, function(a, b) return a[2] < b[2] end)
        local f = {}
        for i, o in ipairs(order) do f[i] = o[1] end
        return table.concat(f, ",")
    end
    -- every tab of every piece of every frame, a row in its frame and out
    -- of it, inside the body: nothing under the footer or past the right
    -- (2026-11-13: the console party's debuffs ran Columns into the footer).
    -- Outside is read off a stand-in E.Edits, so nothing is written.
    ;(function()
        local realEdits = E.Edits
        local checked, bad, tallest, closest = 0, {}, 0, math.huge
        local body = w.body
        for _, f in ipairs(E.FRAMES) do
            for _, id in ipairs(f.pieces) do
                local outs = E.PIECES[id].type == "row" and { false, true } or { false }
                for _, out in ipairs(outs) do
                    E.Edits = function(fr, pc)
                        local e = realEdits(fr, pc)
                        if not out or pc ~= id then return e end
                        local copy = {}
                        for k, v in pairs(e or {}) do copy[k] = v end
                        copy.out = true
                        return copy
                    end
                    choose(f.id, id)
                    for _, row in ipairs(w.list.rows) do
                        checked = checked + 1
                        if row.shown and row:GetBottom() < w.list:GetBottom() then
                            bad[#bad + 1] = f.id .. ":list " .. tostring(row.piece or row.heading)
                        end
                    end
                    local tabsOf = shownTabs()
                    if #tabsOf == 0 then tabsOf = { false } end
                    for _, t in ipairs(tabsOf) do
                        if t then pickTab(t) end
                        local parts = {}
                        for field, ctl in pairs(w.controls) do if ctl.shown then parts[field] = ctl end end
                        for id, h in pairs(w.heads or {}) do if h.shown then parts[id] = h end end
                        if body.tabStrip.shown then parts.tabs = body.tabStrip end
                        -- the space between one line and the next
                        local down = {}
                        for field, ctl in pairs(parts) do if field ~= "reset" then down[#down + 1] = ctl end end
                        table.sort(down, function(a, b) return a:GetTop() > b:GetTop() end)
                        for k = 2, #down do closest = math.min(closest, down[k - 1]:GetBottom() - down[k]:GetTop()) end
                        for field, ctl in pairs(parts) do
                            checked = checked + 1
                            if field ~= "tabs" and field ~= "reset" then tallest = math.max(tallest, ctl:GetHeight()) end
                            if ctl:GetBottom() < body:GetBottom() - 0.01 or ctl:GetRight() > body:GetRight() + 0.01 then
                                bad[#bad + 1] = f.id .. "/" .. id .. (out and "/out" or "") .. "/" .. tostring(t)
                                    .. ":" .. field
                            end
                        end
                    end
                end
            end
        end
        E.Edits = realEdits
        table.sort(bad)
        print("editor tabs in the body", "checked=" .. checked, "tallest=" .. tallest, "closest=" .. closest, "past it=" .. (bad[1] and table.concat(bad, " ") or "none"))
        -- each kind's tabs and what each holds, the chosen tab kept from
        -- piece to piece where the next has it
        local function tabs(tag, frameId, id)
            choose(frameId, id)
            local o = {}
            local ts = shownTabs()
            if #ts == 0 then o[1] = "(no strip) " .. fields() end
            for _, t in ipairs(ts) do
                pickTab(t)
                o[#o + 1] = t .. "=" .. fields()
            end
            print("  tabs " .. tag, table.concat(o, " | "))
        end
        tabs("text name", "unit", "name")
        tabs("text level", "unit", "level")
        tabs("icon role", "party", "role")
        tabs("row buffs", "party", "mine")
        -- (2026-11-22) the player's buffs: Right-click to cancel on its Auras tab
        tabs("row unit buffs", "unit", "buffs")
        tabs("row unit debuffs", "unit", "mine")
        do
            local keep = ns.db.editUnit
            choose("unit", "buffs")
            pickTab("auras")
            local function cancel(tag)
                local e = E.Edits(E.byId.unit, "buffs")
                print("  cancel " .. tag, "get=" .. tostring(get("cancel")), "stored=" .. tostring(e and e.cancel),
                    "BuffsCancel=" .. tostring(ns.BuffsCancel()))
            end
            cancel("default")
            set("cancel", false)
            cancel("off")
            set("cancel", true)
            cancel("on again")
            ns.SetOption("editUnit", keep)
        end
        tabs("row widget", "party", "buffs")
        tabs("bar", "party", "power")
        tabs("cell", "raid", "cell")
        choose("unit", "name")
        pickTab("look")
        local kept = { w.tab }
        choose("unit", "buffs"); kept[#kept + 1] = "buffs:" .. w.tab
        choose("unit", "power"); kept[#kept + 1] = "power:" .. w.tab .. (w.body.tabStrip.shown and "+strip" or "")
        choose("unit", "name"); kept[#kept + 1] = "name:" .. w.tab
        pickTab("auras")
        choose("unit", "buffs"); pickTab("auras")
        choose("unit", "level"); kept[#kept + 1] = "auras, then level:" .. w.tab
        pickTab("place")
        print("  tab kept", table.concat(kept, " "))
        -- the frames as the header's sheets: the console's, a gap, the widgets'
        local first = {}
        for _, b in ipairs(w.tabs) do
            first[#first + 1] = (b.console and "c" or "w") .. string.format("%.0f", b:GetLeft() - w.tabs[1]:GetLeft())
        end
        print("  frame tabs", "lefts=" .. table.concat(first, ","), "note=" .. tostring(w.groups.text),
            "in the header=" .. tostring(w.tabs[#w.tabs]:GetRight() < w.groups:GetLeft()))
        -- the rail: a track per set, its segments end to end inside it, a
        -- hairline between them, the chosen one lit; the note up on the
        -- title's line (over the crumb), clear of the title, above the rail
        local tracks, lit = {}, {}
        for _, t in ipairs(w.railTracks) do
            local segs, flush = 0, true
            for _, b in ipairs(w.tabs) do
                if b:GetParent() == t then
                    segs = segs + 1
                    if b:GetLeft() < t:GetLeft() - 0.5 or b:GetRight() > t:GetRight() + 0.5 then flush = false end
                    if b.sep.shown ~= (b:GetLeft() > t:GetLeft() + 0.5) then flush = false end
                end
            end
            tracks[#tracks + 1] = t.set .. ":" .. segs .. (flush and "" or "!") .. "@" .. string.format("%.0f", t:GetLeft()
                - w.tabs[1]:GetLeft()) .. "+" .. string.format("%.0f", t:GetWidth())
        end
        for _, b in ipairs(w.tabs) do
            if b.lit.shown or b.foot.shown then
                lit[#lit + 1] = b.frame.id .. (b.lit.shown and "" or "-fill") .. (b.foot.shown and "" or "-foot")
            end
        end
        print("  rail", table.concat(tracks, " "), "lit=" .. table.concat(lit, ","),
            "note over the crumb=" .. tostring(w.groups:GetTop() > w.crumb:GetTop()
                and w.groups:GetBottom() > w.rail:GetTop() and w.groups:GetLeft() > w.pageTitle:GetRight()))
        -- the previews: two wells under the canvas, inside its card
        local card, st = w.canvasCard, w.stage
        local glow, show = w.glowChips, w.showChips
        local ids = { glow = {}, show = {} }
        for _, b in ipairs(w.chips) do
            local well = b:GetParent():GetParent() == glow and "glow" or "show"
            ids[well][#ids[well] + 1] = b.id
        end
        print("  chips", "glow=" .. table.concat(ids.glow, ","), "show=" .. table.concat(ids.show, ","),
            "under the canvas=" .. tostring(glow:GetTop() < st:GetBottom() and show:GetTop() < glow:GetBottom()),
            "in the card=" .. tostring(show:GetBottom() > card:GetBottom() and glow:GetRight() < card:GetRight()
                and show:GetRight() < card:GetRight()))
        print("  header", "title=" .. tostring(w.pageTitle.text), "crumb=" .. tostring(w.crumb.text),
            "more=" .. tostring(w.more.tip), "zoom=" .. tostring(st.zoom.text.text),
            "band=" .. tostring(card.title.text) .. "|" .. tostring(w.fit.text.text) .. "|" .. tostring(w.reset.text.text))
        print("  scope", "on the canvas=" .. tostring(w.stage.scope.text ~= nil and w.stage.scope.text ~= ""),
            "in the body=" .. tostring(w.body.scope ~= nil))
        -- a frame with no icons: no Icons heading
        choose("boss", "cell")
        window("boss grouped")
        choose("unit", "name")
    end)()
    -- Match buffs icon (its size): offered on the debuffs while both rows are out; the
    -- debuffs then take the buffs' size, and follow it; a row brought in
    -- leaves the tick stored and idle; a widget's sides stay its own
    ;(function()
        local keptUnit, keptWidget = ns.db.editUnit, ns.db.editParty
        local function w1(b, id)
            local list = E.PIECES[id].get(b)
            return list and list[1] and string.format("%.0f", list[1]:GetWidth()) or "?"
        end
        local function state(tag, b, frameId)
            choose(frameId, "mine")
            pickTab("look")
            local size = w.controls.size
            print("  match " .. tag, "look=" .. fields(), "buffs=" .. w1(b, "buffs"), "debuffs=" .. w1(b, "mine"),
                "slider=" .. tostring(get("size")) .. (size.alpha and size.alpha < 1 and " (greyed)" or ""),
                "stored=" .. tostring((E.Edits(E.byId[frameId], "mine") or {}).match))
        end
        choose("unit", "buffs")
        set("out", true)
        set("size", 22)
        state("buffs out, debuffs in", P, "unit")
        set("out", true)
        state("both out", P, "unit")
        set("match", true)
        state("matched", P, "unit")
        choose("unit", "buffs")
        set("size", 30)
        state("buffs 30", P, "unit")
        choose("unit", "buffs")
        set("out", false)
        state("buffs back in", P, "unit")
        choose("unit", "buffs")
        set("out", true)
        state("buffs out again", P, "unit")
        set("match", false)
        state("unticked", P, "unit")
        -- (2026-11-30) Match buffs text: the debuffs' countdown placed and
        -- sized as the buffs', following them, its two rows greyed
        local function text(tag)
            choose("unit", "mine")
            pickTab("look")
            local mine, buffs = P.mineWidgets, P.buffWidgets      -- (the rows hold it)
            print("  match text " .. tag, "buffs=" .. tostring(buffs.timerSpot) .. "/" .. tostring(buffs.timerSize),
                "debuffs=" .. tostring(mine.timerSpot) .. "/" .. tostring(mine.timerSize),
                "rows=" .. tostring(get("tpos")) .. "/" .. tostring(get("tsize"))
                .. ((w.controls.tpos.alpha or 1) < 1 and " (greyed)" or ""))
        end
        choose("unit", "buffs")
        pickTab("look")
        -- (2026-12-01) whether it shows, and where: each frame's, here; by
        -- default as E.TIMER_DEFAULTS has it, place and size greyed while off
        for _, fr in ipairs(E.FRAMES) do
            local o = {}
            for _, pc in ipairs({ "buffs", "mine", "cc", "boss" }) do
                local spot, _, shown = E.TimerOf(fr, pc)
                if E.PIECES[pc].timed then o[#o + 1] = pc .. "=" .. (shown and spot or "off") end
            end
            print("  countdown default " .. fr.id, table.concat(o, " "))
        end
        print("  countdown buffs " .. tostring(get("tcd")) .. ((w.controls.tpos.alpha or 1) < 1 and " (greyed)" or ""),
            "shown=" .. tostring(P.buffWidgets[1].timer.shown ~= false))
        set("tcd", false)
        print("  countdown buffs " .. tostring(get("tcd")) .. ((w.controls.tpos.alpha or 1) < 1 and " (greyed)" or ""),
            "shown=" .. tostring(P.buffWidgets[1].timer.shown ~= false))
        set("tcd", true)
        print("  countdown buffs " .. tostring(get("tcd")) .. ((w.controls.tpos.alpha or 1) < 1 and " (greyed)" or ""),
            "shown=" .. tostring(P.buffWidgets[1].timer.shown ~= false))
        set("tpos", "topleft")
        set("tsize", 13)
        choose("unit", "mine")
        set("tcd", true)
        set("tpos", "bottom")
        text("own")
        set("tmatch", true)
        text("matched")
        choose("unit", "buffs")
        set("tpos", "below")
        text("buffs below")
        choose("unit", "mine")
        set("tmatch", false)
        text("unticked")
        -- (2026-12-01, the user's) the stacks: where and how large, each
        -- piece's; off the countdown's place; matched with the text
        local function stacks(tag)
            local function of(row)
                local c = row[1] and row[1].count
                if not c then return "none" end
                local at = c.points and next(c.points)
                return tostring(at) .. "/" .. tostring(select(2, c:GetFont()))
            end
            print("  stacks " .. tag, "buffs=" .. of(P.buffWidgets), "debuffs=" .. of(P.mineWidgets),
                "rows=" .. tostring(get("spos")) .. "/" .. tostring(get("ssize"))
                .. ((w.controls.spos.alpha or 1) < 1 and " (greyed)" or ""))
        end
        stacks("default")
        set("spos", "top")
        set("ssize", 12)
        stacks("debuffs top, 12")
        set("spos", "bottom")
        stacks("debuffs where their countdown is")
        set("tmatch", true)
        choose("unit", "buffs")
        set("spos", "topleft")
        set("ssize", 14)
        choose("unit", "mine")
        stacks("matched, buffs top left 14")
        set("tmatch", false)
        stacks("unticked")
        -- (2026-12-11, the user's) the party's debuffs over the icon untouched;
        -- the raid's and the player's as before
        local byId = {}
        for _, fr in ipairs(E.FRAMES) do byId[fr.id] = fr end
        print("  stacks frame defaults", "party debuffs=" .. tostring((E.StacksOf(byId.party, "mine"))),
            "party buffs=" .. tostring((E.StacksOf(byId.party, "buffs"))),
            "raid debuffs=" .. tostring(byId.raid and (E.StacksOf(byId.raid, "mine"))),
            "unit debuffs=" .. tostring((E.StacksOf(byId.unit, "mine"))))
        print("  stacks boss default", tostring(E.StacksOf(console or E.FRAMES[1], "boss")),
            tostring(select(2, E.StacksOf(console or E.FRAMES[1], "boss"))))
        ns.SetOption("editUnit", keptUnit)
        ns.SetOption("editParty", keptWidget)
        choose("unit", "name")
        pickTab("place")
        print("  match restored", "debuffs=" .. w1(P, "mine"), "buffs=" .. w1(P, "buffs"))
    end)()
    -- Next to buffs: offered on the debuffs while both rows are out on one
    -- side; the debuffs' first icon under, over, past or inside the buffs'
    -- block (the buffs moving out for inner), never on it
    ;(function()
        local keptUnit = ns.db.editUnit
        local function at(id)
            local r = E.PIECES[id].get(P)[1]
            local pt, rel, rp, x, y = r:GetPoint(1)
            return string.format("%s>%s,%.0f,%.0f", pt, rp, x, y)
        end
        local function show(tag)
            choose("unit", "mine")
            pickTab("place")
            print("  next to buffs " .. tag, "place=" .. fields(), "by=" .. tostring(get("by")),
                "buffs " .. at("buffs"), "debuffs " .. at("mine"))
        end
        choose("unit", "mine")
        set("out", true)
        show("buffs in")
        choose("unit", "buffs")
        set("out", true)
        set("size", 20)
        set("cols", 3)
        show("both out")
        for _, by in ipairs({ "above", "outer", "inner", "below" }) do
            set("by", by)
            show(by)
        end
        print("  next to buffs choices", (function()
            local o = {}
            for _, c in ipairs(w.controls.by.spec.choices) do o[#o + 1] = c[1] .. "=" .. c[2] end
            return table.concat(o, ",")
        end)(), "stored=" .. tostring((E.Edits(E.byId.unit, "mine") or {}).by))
        ns.SetOption("editUnit", keptUnit)
        choose("unit", "name")
        pickTab("place")
    end)()
    -- drag the chosen piece's box on the copy of button b so the piece's
    -- point (h left|center|right, v top|middle|bottom) lands dx right, dy
    -- down of that point of what it is on (the cursor moved to put it there)
    local function drop(b, h, v, dx, dy, shift)
        local cv = w.stage
        local o
        for _, bx in ipairs(cv.boxes) do
            if bx.shown and cv.proxies[bx.copy].button == b then o = bx end
        end
        if not o then return print("  drop: no box on " .. tostring(b.unit)) end
        local x0, y0 = 100, 100
        local realCursor, cx, cy = GetCursorPosition, x0, y0
        function GetCursorPosition() return cx, cy end
        o.scripts.OnMouseDown(o)
        local f = o.from
        local p = cv.proxies[o.copy]
        local onId = get("on") or "health"
        local on = onId == "power" and p.power or onId == "name" and p.pieces.name or onId == "frame" and p or p.health
        local function x(l, r, which) return which == "left" and l or which == "right" and r or (l + r) / 2 end
        local function y(t, bt, which) return which == "top" and t or which == "bottom" and bt or (t + bt) / 2 end
        local mx = x(f.rect.l, f.rect.r, h)
        local my = y(f.rect.t, f.rect.b, v)
        local tx = x(on:GetLeft(), on:GetRight(), h) + dx
        local ty = y(on:GetTop(), on:GetBottom(), v) - dy
        cx, cy = x0 + (tx - mx) * f.scale, y0 + (ty - my) * f.scale
        modsDown.SHIFT = shift or nil
        o.scripts.OnUpdate(o)
        local seen = {}
        for _, g in ipairs(cv.guides) do if g.shown then seen[#seen + 1] = "guide" end end
        local lit = 0
        for _, d in ipairs(cv.dots) do if d.shown then lit = lit + 1 end end
        o.scripts.OnMouseUp(o)
        modsDown.SHIFT = nil
        GetCursorPosition = realCursor
        local after = 0
        for _, d in ipairs(cv.dots) do if d.shown then after = after + 1 end end
        return "dots=" .. lit .. "/after " .. after .. " " .. table.concat(seen, ",")
    end

    -- a move of the name: the target's is the player's mirror
    piece("player before", P, "name")
    piece("target before", T, "name")
    choose("unit", "name")
    print("  seed", "on=" .. tostring(get("on")), "x=" .. tostring(get("x")), "y=" .. tostring(get("y")),
        "size=" .. tostring(get("size")), "outline=" .. tostring(get("outline")))
    set("x", 20)
    piece("player x20", P, "name")
    piece("target x20", T, "name")
    print("  stored", stored("editUnit"))
    set("y", -5)
    set("size", 16)
    set("outline", "thick")
    piece("player y-5 16 thick", P, "name")
    piece("target y-5 16 thick", T, "name")
    window("unit name edited")

    -- dropped: the party's role at its copy's top inner corner, 9,7 px in,
    -- snaps to the dot 8 in, inner-top, mirrored across the wings
    choose("party", "role")
    window("party role")
    piece("party1 role before", ns.units.party1, "role")
    piece("party3 role before", ns.units.party3, "role")
    local inner = E.Side(ns.units.party1, E.byId.party) == -1 and "right" or "left"
    print("  dropped inner-top", drop(ns.units.party1, inner, "top", inner == "left" and 9 or -9, 7))
    set("size", 20)
    for i = 1, 4 do piece("party" .. i .. " role inner-top 20", ns.units["party" .. i], "role") end
    print("  stored", stored("editParty"))

    -- Shown: a faded piece, and an aura's option
    choose("party", "status")
    set("shown", false)
    piece("party1 status hidden", ns.units.party1, "status")
    set("shown", true)
    piece("party1 status shown", ns.units.party1, "status")
    choose("party", "cc")
    local key = E.byId.party.shows.cc
    print("  cc shown", tostring(get("shown")), key .. "=" .. tostring(ns.db[key]))
    set("shown", not get("shown"))
    print("  cc toggled", tostring(get("shown")), key .. "=" .. tostring(ns.db[key]))
    set("shown", not get("shown"))
    -- a bigger name: the cell's band grows with it (groups/box.lua)
    choose("party", "name")
    local band = ns.units.party1.band
    print("  party band before", tostring(band and band.body.h))
    set("size", 17)
    print("  party band name 17", tostring(band and band.body.h), "font=" .. tostring(ns.units.party1.name.font[2])
        .. "/" .. tostring(ns.units.party1.name.font[3]))
    set("size", 13)
    print("  party band name 13", tostring(band and band.body.h), "font=" .. tostring(ns.units.party1.name.font[2]))
    -- (2026-11-27) the party's debuffs start outside the box on the right,
    -- running rightward; Inside sticks; both resets come back to the default
    do
        local fr, b1, was = E.byId.party, ns.units.party1, ns.db.editParty
        local function row(label)
            local m = b1.mineWidgets
            local p, q = { m[1]:GetPoint(1) }, { m[2]:GetPoint(1) }
            local on = p[2] == b1 and "cell" or p[2] == b1.health and "health" or "?"
            print("  " .. label, "out=" .. tostring((E.Edits(fr, "mine") or {}).out),
                "first=" .. tostring(p[1]) .. ">" .. on .. ":" .. tostring(p[3]) .. "," .. tostring(p[4]) .. ","
                .. tostring(p[5]), "next=" .. tostring(q[1]) .. "," .. tostring(q[4]),
                "stored=" .. stored("editParty"), "changed=" .. tostring(E.Changed(fr, "mine")))
        end
        E.ResetFrame(fr)
        row("party debuffs default")
        choose("party", "mine")
        print("  party debuffs place", tostring(get("side")))
        set("side", "in")
        row("party debuffs inside")
        E.ResetPiece(fr, "mine")
        row("party debuffs piece reset")
        set("side", "in")
        E.ResetFrame(fr)
        row("party debuffs frame reset")
        ns.SetOption("editParty", was)
    end
    choose("party", "value")
    print("  party value shown=" .. tostring(get("shown")))
    piece("party1 value default", ns.units.party1, "value")
    set("shown", true)
    piece("party1 value on", ns.units.party1, "value")

    -- formats
    choose("unit", "value")
    for _, f in ipairs({ "percent", "current", "both", "deficit", "stacked" }) do
        set("format", f)
        local function line(t) return (tostring(t):gsub("\n", "/")) end
        print("  value " .. f, line(P.value.text), line(T.value.text))
    end
    set("format", "deficit")
    choose("unit", "powerValue")
    for _, f in ipairs({ "both", "current", "percent" }) do
        set("format", f)
        print("  power " .. f, tostring(P.powerValue and P.powerValue.text))
    end
    choose("party", "name")
    set("format", "short")
    set("len", 4)
    for i = 1, 2 do ns.unitEvents.UNIT_NAME_UPDATE(ns.units["party" .. i]) end
    print("  party names short len4", tostring(ns.units.party1.name.text), tostring(ns.units.party2.name.text))
    set("len", 0)
    print("  len 0 stored", stored("editParty"))
    set("format", "full")
    ns.unitEvents.UNIT_NAME_UPDATE(ns.units.party1)
    print("  party name full", tostring(ns.units.party1.name.text))
    choose("unit", "name")
    set("format", "short")
    ns.unitEvents.UNIT_NAME_UPDATE(T)
    print("  target initials", tostring(T.name.text))
    set("len", 5)
    ns.unitEvents.UNIT_NAME_UPDATE(T)
    print("  target initials len5", tostring(T.name.text))
    set("format", E.NIL)
    set("len", 0)
    ns.unitEvents.UNIT_NAME_UPDATE(T)
    print("  target full again", tostring(T.name.text), stored("editUnit"))
    print("  cut", ns.CutName("Ähryméx", 3), ns.CutName("Bob", 10), tostring(ns.CutName(nil, 3)))
    if modern then print("  secret cut is whole", ns.CutName(secret(), 3) ~= nil and ns.IsSecret(ns.CutName(secret(), 3))) end

    -- a piece whose last field is cleared goes, and the frame is false again
    choose("boss", "name")
    set("len", 3)
    print("  boss len3", stored("editBoss"))
    set("len", 0)
    print("  boss len0", stored("editBoss"))

    -- cells
    for _, id in ipairs({ "raid", "boss", "arena", "party" }) do
        choose(id, "cell")
        local cw, ch = ns.CellSize(id)
        set("w", cw + 20)
        set("h", ch + 4)
        local b = E.byId[id].buttons()[1]
        print("  cell " .. id, cw .. "x" .. ch, "->", table.concat({ ns.CellSize(id) }, "x"),
            "button=" .. (b and n(b.w) .. "x" .. n(b.h) or "none"), "buttons=" .. #E.byId[id].buttons())
    end
    window("party widget cell")

    -- per profile, or shared
    print("editor storage", "unit " .. stored("editUnit"))
    print("  raid " .. stored("editRaid"))
    ns.SetOption("consoleProfile", ns.db.consoleProfile == "reticule" and "arena" or "reticule")
    print("  other profile", "editUnit=" .. tostring(ns.db.editUnit), "editRaid=" .. tostring(ns.db.editRaid ~= false))
    piece("player other profile", P, "name")
    -- the other profile's party is unedited: the role's place is read off
    -- the button (still laid as at login: a console profile takes effect
    -- after a reload)
    choose("party", "role")
    print("  other profile role seed", "on=" .. tostring(get("on")), "x=" .. tostring(get("x")),
        "y=" .. tostring(get("y")), "anchor=" .. tostring(E.Seed(E.byId.party, "role").h) .. "-"
        .. tostring(E.Seed(E.byId.party, "role").v))
    ns.SetOption("consoleProfile", ns.db.consoleProfile == "reticule" and "arena" or "reticule")
    piece("player back", P, "name")

    -- the party's edits: party2's buffs two to a line, a left copy in its
    -- cell; the crown moved and made bigger, its own size in its own place
    local wasEdits = ns.db.editParty
    local edits = {}
    for k, v in pairs(type(wasEdits) == "table" and wasEdits or {}) do edits[k] = v end
    edits.buffs = { cols = 2 }
    edits.leader = { size = 18, h = "inner", v = "middle", x = 30, y = 0 }
    ns.SetOption("editParty", edits)
    local function buffs2(tag)
        local r = ns.units.party2.buffWidgets
        local p1, _, _, x1 = r[1]:GetPoint(1)
        local _, _, _, x2 = r[2]:GetPoint(1)
        print("  party2 buffs " .. tag, p1 .. "," .. x1, "second " .. x2)
    end
    buffs2("in the box")
    ns.OpenEditor("party")
    window("party")
    choose("party", "name")
    print("  party scope", w.stage.scope.text)
    choose("party", "cell")
    piece("party1 in the box", ns.units.party1, "role")
    piece("party1 in the box", ns.units.party1, "leader")
    print("  party1 cell", n(ns.units.party1.w) .. "x" .. n(ns.units.party1.h), "buttons=" .. #E.byId.party.buttons())
    -- Outside on a widget: a side to choose (Place), or toward the screen's
    -- edge (0.35's Outside); on the console's frames, outward only
    ;(function()
        local pw = E.byId.party
        local cell = pw.buttons()[1]
        local function controls()
            local shown = {}
            for _, k in ipairs({ "out", "side", "by" }) do if w.controls[k].shown then shown[#shown + 1] = k end end
            return "controls=" .. table.concat(shown, ",")
        end
        local function rows(tag, b, ids)
            local o = {}
            for _, id in ipairs(ids or { "buffs", "mine" }) do
                local list = E.PIECES[id].get(b)
                o[#o + 1] = id .. " " .. pts(b, list[1]) .. " / 2nd " .. pts(list[1], list[2])
            end
            print("  widget outside " .. tag, table.concat(o, " | "))
        end
        -- (the debuffs inside to start: their default is outside, 2026-11-27)
        E.Set(pw, "mine", { out = E.NIL })
        choose("party", "buffs")
        print("  widget outside controls", controls(), "place=" .. tostring(get("side")))
        rows("inside", cell)
        set("side", "left")
        rows("buffs left", cell)
        print("  widget outside controls, out", controls(), "place=" .. tostring(get("side")),
            "stored=" .. tostring(E.Edits(pw, "buffs").out))
        set("side", "right")
        rows("buffs right", cell)
        set("side", "edge")
        rows("buffs to the edge", cell)
        print("  widget outside edge stored", tostring(E.Edits(pw, "buffs").out), "place=" .. tostring(get("side")))
        -- a cell on the screen's right half: toward the right edge
        -- (the harness's regions have no centre: EdgeSide reads that as left)
        local width = UIParent.GetWidth
        UIParent.GetWidth = function() return 2 end
        Region.GetCenter = function() return 1.5, 0 end
        ns.SetOption("editParty", ns.db.editParty)
        rows("buffs to the edge, right half", cell)
        Region.GetCenter = nil
        UIParent.GetWidth = width
        ns.SetOption("editParty", ns.db.editParty)
        set("side", "left")
        choose("party", "mine")
        set("side", "left")
        rows("both left", cell)
        -- Next to buffs, both on the left: Left is past the buffs, Right
        -- between them and the frame
        print("  widget next to buffs", controls(), "choices=" .. (function()
            local o = {}
            for _, c in ipairs(w.controls.by.spec.choices) do o[#o + 1] = c[1] end
            return table.concat(o, ",")
        end)())
        for _, by in ipairs({ "above", "left", "right", "below" }) do
            set("by", by)
            rows("both left, " .. by, cell)
        end
        set("side", "right")
        print("  widget next to buffs, apart", controls())
        rows("buffs left, debuffs right", cell)
        -- Match buffs size across the two sides: the debuffs as large as the
        -- buffs, each still on its own side
        choose("party", "buffs")
        set("size", 18)
        choose("party", "mine")
        set("match", true)
        local function first(id) return string.format("%.0f", E.PIECES[id].get(cell)[1]:GetWidth()) end
        print("  widget match, left and right", "buffs=" .. first("buffs") .. " " .. tostring(get("side") and
            E.Edits(pw, "buffs").out), "debuffs=" .. first("mine") .. " " .. tostring(get("side")))
        rows("matched, left and right", cell)
        set("match", false)
        choose("party", "buffs")
        set("size", E.NIL)
        choose("party", "mine")
        set("side", "in")
        rows("debuffs back in", cell)
        print("  widget outside in stored", tostring(E.Edits(pw, "mine") and E.Edits(pw, "mine").out))
        E.ResetPiece(pw, "mine")
        E.ResetPiece(pw, "buffs")
        local raid = E.byId.raid.buttons()[1]
        if raid then
            choose("raid", "mine")
            set("side", "right")
            rows("raid right", raid, { "mine" })
            E.ResetPiece(E.byId.raid, "mine")
        end
        -- the console's: the box, and outward whatever is stored
        choose("unit", "buffs")
        print("  console outside controls", controls())
        local was = ns.db.editUnit
        ns.SetOption("editUnit", { buffs = { out = "right" }, mine = { out = "right" } })
        rows("console, stored right", P)
        ns.SetOption("editUnit", was)
        choose("party", "cell")
    end)()
    -- Unit Frames > General: one shortcut, on the editor's first tab
    ;(function()
    ns.OpenOptions("units/general")
    local labels = {}
    for _, c in ipairs(ns.optionPages["units/general"].controls or {}) do
        if c.spec and c.spec.kind == "button" then table.insert(labels, c.spec.label) end
        if c.spec and c.spec.label == ns.L["Edit unit frames"] then c.scripts.OnClick(c) end
    end
    local chosen = E.ui.Chosen()
    print("  units general shortcut", table.concat(labels, ","), "frame=" .. tostring(chosen and chosen.id))
    -- and without a frame asked for (/mdlui edit, the minimap button)
    ns.OpenEditor()
    chosen = E.ui.Chosen()
    print("  editor default", "frame=" .. tostring(chosen and chosen.id))
    end)()
    ns.SetOption("editParty", wasEdits)

    -- the canvas: the middle of the editor's window, the chosen piece boxed
    -- and nothing else
    choose("unit", "name")
    local cv = w.stage
    local function canvas(tag)
        local k, chosen, copies = 0, 0, 0
        for _, o in ipairs(cv.boxes) do
            if o.shown then k = k + 1; if o.label.text ~= "" then chosen = chosen + 1 end end
        end
        local icons = {}
        for c, p in ipairs(cv.proxies) do
            if p.shown then
                copies = copies + 1
                for id, r in pairs(p.pieces) do
                    local row = rawget(r, 1) ~= nil
                    local list = rawget(r, "tex") and { r } or row and r or {}
                    local on = 0
                    for _, f in ipairs(list) do if f.shown then on = on + 1 end end
                    if on > 0 then icons[#icons + 1] = c .. ":" .. id .. (row and ("x" .. on) or "") end
                end
            end
        end
        table.sort(icons)
        print("canvas " .. tag, "shown=" .. tostring(cv:IsVisible()), "in editor=" .. tostring(cv:GetParent() == w.canvasCard),
            "keys=" .. tostring(w.keyboard), "copies=" .. copies, "scale=" .. string.format("%.2f", cv.holder.scale or 1),
            k .. " boxes, " .. chosen .. " labelled", "note=" .. tostring(cv.note.shown and cv.note.text))
        -- the copy's health: the button's colour, else (no unit yet: the
        -- game's white) the player's class
        local fill = cv.proxies[1] and cv.proxies[1].shown and cv.proxies[1].health.fill.color
        print("  title=" .. tostring(w.canvasCard.title.text) .. "  >  " .. tostring(w.body.title.text), "icons shown=" .. table.concat(icons, ","),
            "health=" .. (fill and string.format("%.2f,%.2f,%.2f", fill[1], fill[2], fill[3]) or "-"))
    end
    canvas("unit")
    -- a live row turned off: its copy shows none of the client's icons
    ns.SetOption("auraBuffs", false)
    canvas("unit, buffs off")
    ns.SetOption("auraBuffs", true)
    canvas("unit, buffs on")
    -- the texts' points kept secret (their words are): the copy places them
    -- as their code first did, or by the point's name, or in what holds them
    local function at(tag)
        local p = cv.proxies[1]
        print("  secret points " .. tag, "value " .. pts(p, p.pieces.value), "power " .. pts(p, p.pieces.powerValue)
            .. " in " .. tostring(p.pieces.powerValue.points[next(p.pieces.powerValue.points)][1]
            == p.powerBox and "powerBox" or "?"))
    end
    local getPoint = Region.GetPoint
    local function hide(r, how)
        r.GetPoint = function(self, i)
            local point, rel, relPoint, x, y = getPoint(self, i)
            if how == "offsets" then return point, rel, relPoint, secret(), secret() end
            return secret(), rel, secret(), secret(), secret()
        end
    end
    hide(P.value, "offsets")
    hide(P.powerValue, "offsets")
    E.onApply()
    at("offsets, first laid")
    local shots = P.editShots
    P.editShots = nil
    E.Shot(P, "value")
    E.Shot(P, "powerValue")
    E.onApply()
    at("offsets, never read plain")
    hide(P.value, "all")
    hide(P.powerValue, "all")
    P.editShots = nil
    E.Shot(P, "value")
    E.Shot(P, "powerValue")
    E.onApply()
    at("all secret")
    -- moved in the editor while secret: the copy follows (the record)
    local edits = ns.db.editUnit
    choose("unit", "value")
    local outerSide = E.Side(P, E.byId.unit) == -1 and "left" or "right"
    print("  dropped", drop(P, outerSide, "top", outerSide == "left" and 8 or -8, 8))
    at("all secret, value moved outer-top")
    ns.SetOption("editUnit", edits)
    at("all secret, put back")
    -- and with no record (a text not made by ns.Text): the older ways
    local recV, recP = P.value.medaluiPoints, P.powerValue.medaluiPoints
    P.value.medaluiPoints, P.powerValue.medaluiPoints = nil, nil
    E.onApply()
    at("all secret, no record")
    P.value.medaluiPoints, P.powerValue.medaluiPoints = recV, recP
    choose("unit", "name")
    P.value.GetPoint, P.powerValue.GetPoint, P.editShots = nil, nil, shots
    E.onApply()
    -- each copy is its button, read off it: the same points, the same words
    for k, p in ipairs(cv.proxies) do
        if p.shown then
            local real = p.button
            print("  copy " .. k, "of " .. tostring(real.unit), "side=" .. p.side,
                "name " .. pts(p, p.pieces.name):gsub("other", "?") .. " / real " .. pts(real, real.name),
                "words=" .. tostring(p.pieces.name.text), "font=" .. fonts(p.pieces.name),
                "width=" .. n(p.pieces.name.w) .. "/real " .. n(real.name.w),
                "wrap=" .. tostring(p.pieces.name:CanWordWrap()) .. "/real " .. tostring(real.name:CanWordWrap()),
                "height=" .. n(p.pieces.name.h) .. "/real " .. n(real.name:GetHeight()))
        end
    end
    -- a value the game keeps secret (none here: blank) shows a sample, in
    -- the format chosen
    do
        local edits, vt, pt = ns.db.editUnit, P.value.text, P.powerValue.text
        local proxy
        for _, p in ipairs(cv.proxies) do if p.shown and p.button == P then proxy = p end end
        for _, f in ipairs({ { nil, nil }, { "both", "current" }, { "stacked", "percent" }, { "deficit", nil } }) do
            local t = {}
            for k, v in pairs(edits or {}) do t[k] = v end
            t.value = f[1] and { format = f[1] } or nil
            t.powerValue = f[2] and { format = f[2] } or nil
            ns.SetOption("editUnit", t)
            P.value.text, P.powerValue.text = "", ""
            E.onApply()
            print("  sample " .. tostring(f[1]) .. "/" .. tostring(f[2]),
                "value=" .. tostring(proxy and proxy.pieces.value.text):gsub("\n", "\\n"),
                "power=" .. tostring(proxy and proxy.pieces.powerValue.text))
        end
        ns.SetOption("editUnit", edits)
        P.value.text, P.powerValue.text = vt, pt
        E.onApply()
    end
    -- only the chosen piece is boxed
    local function boxed()
        local o = {}
        for _, b in ipairs(cv.boxes) do
            if b.shown then
                -- and what it is round: the copy's region for that piece
                local copy = cv.proxies[b.copy]
                local _, at = next(b.points)
                local on, what = at[1], "?"
                for id, r in pairs(copy.pieces) do if r == on then what = id end end
                if on == copy.power then what = "the copy's power bar" end
                -- a text's box hangs where the text does: from its point
                local name = next(b.points)
                for id, r in pairs(copy.pieces) do
                    if what == "?" and r.GetStringWidth and r:GetNumPoints() == 1 then
                        local pt, rel, relPt = r:GetPoint(1)
                        if pt == name and rel == on and relPt == at[2] then what, on = id .. " (by its point)", r end
                    end
                end
                -- a text's box is its words' size, not its region's
                local size = ""
                if on.GetStringWidth then
                    size = string.format(" %gx%g words %gx%g", b.w or -1, b.h or -1, on:GetStringWidth() or -1,
                        on:GetStringHeight() or -1)
                end
                o[#o + 1] = b.piece .. "@" .. b.side .. " round " .. what .. size
            end
        end
        return table.concat(o, ",")
    end
    print("  boxed", boxed())
    -- each anchor, dropped there: the box hangs where the name does, the
    -- name its own width
    local follows, edits = {}, ns.db.editUnit
    for _, v in ipairs({ "top", "middle", "bottom" }) do
        for _, h in ipairs({ "left", "center", "right" }) do
            drop(P, h, v, h == "left" and 8 or h == "right" and -8 or 0, v == "top" and 8 or v == "bottom" and -8 or 0)
            local ok = true
            for k, p in ipairs(cv.proxies) do
                if p.shown then
                    local nm, o = p.pieces.name, nil
                    for _, bx in ipairs(cv.boxes) do if bx.shown and bx.copy == k then o = bx end end
                    local tp, bp = next(nm.points), o and next(o.points)
                    ok = ok and tp == bp and o.points[bp][1] == nm.points[tp][1] and (nm.w or 0) == 0
                end
            end
            local f = E.ui.PlaceField
            follows[#follows + 1] = h .. "-" .. v .. "=" .. tostring(f("h")) .. "/" .. tostring(f("v")) .. "/"
                .. tostring(f("x")) .. "," .. tostring(f("y")) .. ":" .. tostring(ok)
        end
    end
    print("  box follows the anchor", table.concat(follows, " "))
    -- near a dot, pulled onto it; with Shift, left where it is dropped
    local function place()
        local f = E.ui.PlaceField
        return tostring(f("h")) .. "/" .. tostring(f("v")) .. "/" .. tostring(f("x")) .. "," .. tostring(f("y"))
    end
    local outer = E.Side(P, E.byId.unit) == -1 and "left" or "right"
    local how = drop(P, outer, "top", outer == "left" and 11 or -11, 5)
    print("  dropped 11,5 in", place(), how)
    how = drop(P, outer, "top", outer == "left" and 11 or -11, 5, true)
    print("  dropped 11,5 in with Shift", place(), how)
    ns.SetOption("editUnit", edits)
    choose("unit", "value")
    print("  boxed after the list", boxed())
    -- drag the target's copy of the value: the editor's place, every button
    local o
    for _, b in ipairs(cv.boxes) do if b.shown and b.piece == "value" and b.side == 1 then o = b; break end end
    local scale = o:GetEffectiveScale()
    local cursorX, cursorY = 100, 100
    local realCursor = GetCursorPosition
    function GetCursorPosition() return cursorX, cursorY end
    o.scripts.OnMouseDown(o)
    local was = { o:GetLeft(), o:GetTop() }
    cursorX, cursorY = 100 + 10 * scale, 100 + 3 * scale
    modsDown.SHIFT = true
    o.scripts.OnUpdate(o)
    modsDown.SHIFT = nil
    o.scripts.OnMouseUp(o)
    GetCursorPosition = realCursor
    E.onApply()
    print("  dragged value 10,3 frame pixels (Shift)", stored("editUnit"),
        "box moved " .. tostring(o:GetLeft() - was[1]) .. "," .. tostring(o:GetTop() - was[2]))
    piece("target value dragged", T, "value")
    for k, p in ipairs(cv.proxies) do
        if p.shown then
            print("  copy " .. k .. " value", pts(p, p.pieces.value), "words=" .. tostring(p.pieces.value.text),
                "alpha=" .. tostring(p.pieces.value.alpha), "cc shown=" .. tostring(p.pieces.cc.shown))
        end
    end
    canvas("dragged")
    window("dragged")
    -- Outside: past the frame's outer end, toward the screen's edge; both
    -- rows out, the buffs along its top and the debuffs its bottom
    local function out(tag)
        local o = {}
        for _, b in ipairs({ P, T }) do
            for _, id in ipairs({ "buffs", "mine" }) do
                local list = E.PIECES[id].get(b)
                o[#o + 1] = b.unit .. "." .. id .. " " .. pts(b, list[1]) .. " / 2nd " .. pts(list[1], list[2])
            end
        end
        print("  outside " .. tag, table.concat(o, " | "))
    end
    choose("unit", "buffs")
    set("out", true)
    window("buffs outside")
    out("buffs")
    choose("unit", "mine")
    set("out", true)
    out("both")
    -- the canvas fits the rows outside too: every shown piece of every
    -- copy within the stage, none clipped at its edge
    local function within(tag)
        -- (on the screen: the copies are drawn at the holder's scale)
        local k = cv:GetEffectiveScale()
        local sl, sr, st, sb = cv:GetLeft() * k, cv:GetRight() * k, cv:GetTop() * k, cv:GetBottom() * k
        local past, span = {}, {}
        for c, p in ipairs(cv.proxies) do
            if p.shown then
                local q0 = p:GetEffectiveScale()
                span[c] = { p:GetTop() * q0, p:GetBottom() * q0 }
                for id, r in pairs(p.pieces) do
                    for i, one in ipairs(rawget(r, 1) ~= nil and r or { r }) do
                        if one.shown and one.GetLeft and one:GetLeft() then
                            local q = one:GetEffectiveScale()
                            span[c][1] = math.max(span[c][1], one:GetTop() * q)
                            span[c][2] = math.min(span[c][2], one:GetBottom() * q)
                            if one:GetLeft() * q < sl or one:GetRight() * q > sr or one:GetTop() * q > st
                                or one:GetBottom() * q < sb then
                                past[#past + 1] = c .. ":" .. id .. i
                            end
                        end
                    end
                end
            end
        end
        table.sort(past)
        -- and one copy wholly over the next: nothing of one reaches the other
        local over = {}
        for c = 2, #span do
            if span[c - 1] and span[c] and span[c][1] >= span[c - 1][2] then over[#over + 1] = (c - 1) .. "/" .. c end
        end
        print("  canvas " .. tag, "scale=" .. string.format("%.2f", cv.holder.scale or 1),
            "past the stage=" .. (past[1] and table.concat(past, ",") or "none"),
            "copies overlap=" .. (over[1] and table.concat(over, ",") or "none"))
    end
    within("both outside")
    -- a piece hung above the frame: room above it too
    E.Set(E.byId.unit, "level", { on = "frame", h = "center", v = "top", x = 0, y = 40 })
    within("level above")
    E.Set(E.byId.unit, "level", { on = "frame", h = "center", v = "bottom", x = 0, y = -40 })
    within("level below")
    E.ResetPiece(E.byId.unit, "level")
    -- a press on a row's box: a click writes nothing; held and moved, the
    -- canvas keeps the fit it started on, so the place stays where the
    -- pointer put it frame after frame (2026-11-13: it ran away)
    local keptEdits, keptShots = ns.db.editUnit, P.editShots
    choose("unit", "buffs")
    local function press(moves)
        local o
        for _, bx in ipairs(cv.boxes) do
            if bx.shown and cv.proxies[bx.copy].button == P then o = bx end
        end
        local realCursor, cx, cy = GetCursorPosition, 100, 100
        function GetCursorPosition() return cx, cy end
        o.scripts.OnMouseDown(o)
        local seen = {}
        for _, m in ipairs(moves) do
            cx, cy = 100 + m[1], 100 + m[2]
            o.scripts.OnUpdate(o)
            local e = E.Edits(E.byId.unit, "buffs") or {}
            seen[#seen + 1] = string.format("%s:%s,%s/%.2f", tostring(e.out),
                tostring(e.out and e.ox or e.x), tostring(e.out and e.oy or e.y), cv.holder.scale or 1)
        end
        o.scripts.OnMouseUp(o)
        GetCursorPosition = realCursor
        return table.concat(seen, " "), string.format("%.2f", cv.holder.scale or 1)
    end
    print("  pressed, 2px", press({ { 0, 0 }, { 2, 1 }, { 2, 1 } }))
    print("  held, 40px in", press({ { 40, 0 }, { 40, 0 }, { 40, 0 }, { 40, 0 } }))
    -- the offsets the game reads back as floats: to the hundredth, seeded
    -- and shown
    local realPoint = Region.GetPoint
    local lv = E.PIECES.level.get(P)
    function lv:GetPoint(i)
        local point, rel, relPoint, x, y = realPoint(self, i)
        return point, rel, relPoint, (x or 0) - 2.0000002384186, (y or 0) + 1.9999997615814
    end
    P.editShots = nil
    choose("unit", "level")
    print("  float offsets", "seed x=" .. tostring(E.Seed(E.byId.unit, "level").x),
        "y=" .. tostring(E.Seed(E.byId.unit, "level").y))
    lv.GetPoint = nil
    P.editShots = nil
    E.Set(E.byId.unit, "level", { h = "center", v = "top", on = "frame", x = 3.0000001192093, y = -2.0000002384186 })
    print("  float offsets stored", "Inward shows " .. tostring(w.controls.x.value.text),
        "Up shows " .. tostring(w.controls.y.value.text))
    -- Reset piece at the foot of the piece's card, whatever is over it
    local rp = w.controls.reset.points.BOTTOMRIGHT
    print("  reset piece at", rp and (tostring(rp[1] == w.controls.reset.parent and "body") .. "." .. tostring(rp[2])
        .. "," .. tostring(rp[3]) .. "," .. tostring(rp[4])) or "elsewhere")
    -- the view: the wheel zooms about the pointer, a drag off the box pans,
    -- a double click fits; a new tab fits, another piece keeps the view
    do
        choose("unit", "buffs")
        local realCursor = GetCursorPosition
        local cx, cy = 0, 0
        function GetCursorPosition() return cx, cy end
        local k = cv:GetEffectiveScale()
        local midX = (cv:GetLeft() + cv:GetRight()) / 2 * k
        local midY = (cv:GetTop() + cv:GetBottom()) / 2 * k
        local fitS = cv.holder.scale
        local fitLeft, fitTop
        local p1 = cv.proxies[1]
        -- the copy's own point under the pointer, in its units
        local function under()
            local q = p1:GetEffectiveScale()
            return cx / q - p1:GetLeft(), cy / q - p1:GetTop(), q
        end
        -- (+ 0 turns a -0 into 0: which zero the sum lands on is the interpreter's)
        local function zoom() return string.format("zoom=%.2f pan=%.1f,%.1f", cv.view.zoom, cv.view.x + 0, cv.view.y + 0) end
        local function wheel(tag, x, y, delta)
            cx, cy = x, y
            local ux, uy = under()
            cv.scripts.OnMouseWheel(cv, delta)
            local vx, vy, q = under()
            print("  view wheel " .. tag, zoom(), string.format("drift=%.2f,%.2f", (vx - ux) * q, (vy - uy) * q))
        end
        local function hl() return cv.holder:GetLeft() * cv.holder:GetEffectiveScale() end
        local function ht() return cv.holder:GetTop() * cv.holder:GetEffectiveScale() end
        -- two presses, gap seconds apart (a double click when close)
        local function click(gap)
            cx, cy = midX, midY
            cv.scripts.OnMouseDown(cv, "LeftButton")
            cv.scripts.OnMouseUp(cv, "LeftButton")
            now = now + gap
            cv.scripts.OnMouseDown(cv, "LeftButton")
            cv.scripts.OnMouseUp(cv, "LeftButton")
            now = now + 1
        end
        -- the grid: its lines down and across, and whether a major one runs
        -- down the first copy's left edge (its pixel 0)
        local function grid(tag)
            local g = cv.grid
            local p = cv.proxies[1]
            local q = p:GetEffectiveScale() / k
            local ox = p:GetLeft() * q - cv:GetLeft()
            local on = false
            for i = 1, g.across do
                local t = g.v[i]
                local pt = t.points.TOPLEFT
                if t.color and t.color[4] > 0.1 and math.abs(pt[3] - ox) < 0.01 then on = true end
            end
            print("  view grid " .. tag, "lines=" .. g.across .. " down, " .. g.down .. " across",
                "major on the copy's edge=" .. tostring(on))
        end
        local function pan(tag, dx, dy)
            cx, cy = midX + 50, midY + 20
            local l0, t0 = hl(), ht()
            cv.scripts.OnMouseDown(cv, "LeftButton")
            cx, cy = cx + dx, cy + dy
            cv.scripts.OnUpdate(cv, 0)
            cv.scripts.OnMouseUp(cv, "LeftButton")
            now = now + 1
            print("  view pan " .. tag, zoom(), string.format("moved=%.2f,%.2f", hl() - l0, ht() - t0))
        end
        fitLeft, fitTop = hl(), ht()
        pan("at the fit", 40, 0)
        wheel("in, middle", midX, midY, 1)
        grid("zoomed in")
        -- (sideways: zoomed this little, the drawing still fits the room's
        -- height, and the clamp holds it level, as it should)
        wheel("in, off the middle", midX + 100, midY, 1)
        pan("zoomed", 40, -10)
        pan("zoomed, 2px (a press, not a pan)", 2, 0)
        -- far: the drawing's left edge stops at the room's (20 in)
        pan("far right", 5000, 0)
        print("  view clamp", string.format("left edge - room's=%.2f", hl() - (cv:GetLeft() + 20) * k))
        grid("panned far")
        wheel("out, to the floor", midX, midY, -20)
        grid("at the floor")
        click(0.1)
        grid("at the fit")
        print("  view fitted", string.format("scale=fit %s", tostring(math.abs(cv.holder.scale - fitS) < 1e-9)),
            string.format("holder moved=%.2f,%.2f", hl() - fitLeft, ht() - fitTop))
        -- a double click: two presses close in time fit again; far apart, not
        wheel("in again", midX, midY, 2)
        click(0.5)
        print("  view slow clicks", zoom())
        click(0.1)
        print("  view double click", zoom())
        -- the canvas card's Fit does what the double click does; the zoom on its chip
        wheel("in for Fit", midX, midY, 2)
        local before = w.stage.zoom.text.text
        w.fit.scripts.OnClick(w.fit)
        print("  view Fit", "chip " .. tostring(before) .. "->" .. tostring(w.stage.zoom.text.text), zoom())
        -- another piece keeps the view; another tab fits
        wheel("in for pieces", midX, midY, 2)
        choose("unit", "mine")
        print("  view another piece", zoom())
        choose("raid", "value")
        choose("unit", "buffs")
        print("  view another tab and back", zoom())
        -- a box dragged while zoomed lands where it lands at the fit
        local function placed() local e = E.Edits(E.byId.unit, "buffs") or {}
            return tostring(e.h) .. "/" .. tostring(e.v) .. " " .. tostring(e.x) .. "," .. tostring(e.y) end
        GetCursorPosition = realCursor
        -- (in the frame: a place to compare; the buffs start outside since 2026-11-27)
        local function inside() E.ResetPiece(E.byId.unit, "buffs"); E.Set(E.byId.unit, "buffs", { out = E.NIL }) end
        inside()
        drop(P, "left", "bottom", 30, -12)
        local atFit = placed()
        inside()
        function GetCursorPosition() return cx, cy end
        wheel("in to drag", midX, midY, 3)
        GetCursorPosition = realCursor
        drop(P, "left", "bottom", 30, -12)
        print("  view box drag", "fit " .. atFit, "zoomed " .. placed(), zoom())
        -- the wheel while a box is dragged: nothing
        function GetCursorPosition() return cx, cy end
        local o
        for _, bx in ipairs(cv.boxes) do if bx.shown and cv.proxies[bx.copy].button == P then o = bx end end
        local before = zoom()
        cx, cy = midX, midY
        o.scripts.OnMouseDown(o)
        cx = cx + 20
        o.scripts.OnUpdate(o)
        cv.scripts.OnMouseWheel(cv, 1)
        local during = zoom()
        o.scripts.OnMouseUp(o)
        print("  view wheel in a box drag", before, during)
        GetCursorPosition = realCursor
        choose("raid", "value")
        choose("unit", "level")
    end
    -- all as it was before this
    P.editShots = keptShots
    ns.SetOption("editUnit", keptEdits)
    choose("unit", "mine")
    set("cols", 2)
    out("debuffs in 2 columns")
    -- a drag moves it from its place outside, outside still (beside the
    -- buffs: its own offset on theirs); Outside unticked puts it in
    drop(P, "left", "bottom", 8, -8)
    print("  dragged", "out=" .. tostring(E.Edits(E.byId.unit, "mine").out))
    window("debuffs dragged")
    out("debuffs dragged")
    set("out", false)
    out("debuffs in")
    E.ResetPiece(E.byId.unit, "mine")
    E.ResetPiece(E.byId.unit, "buffs")
    out("reset")
    w.scripts.OnKeyDown(w, "LEFT")
    w.scripts.OnKeyDown(w, "UP")
    print("  nudged", stored("editUnit"), "propagate=" .. tostring(w.propagate))
    w.scripts.OnKeyDown(w, "A")
    print("  other key propagate=" .. tostring(w.propagate))
    choose("raid", "value")
    canvas("raid")
    choose("raid", "cc")
    canvas("raid cc")
    window("raid cc")
    set("shown", false)
    print("  raid cc off", "copy alpha=" .. tostring(cv.proxies[1].pieces.cc.alpha), ns.db.raidCC)
    set("shown", true)
    print("  raid cc on", "copy alpha=" .. tostring(cv.proxies[1].pieces.cc.alpha), ns.db.raidCC)
    choose("party", "cc")
    canvas("party widget, layout console")
    choose("party", "cc")
    canvas("party")
    within("party")
    -- the role: the real one's icon, cut from its sheet; else the player's own
    local function role(tag)
        local o = {}
        for k, p in ipairs(cv.proxies) do
            local r = p.shown and p.pieces.role
            if r then
                o[#o + 1] = k .. ":" .. tostring(r.shown) .. " " .. tostring(r.tex.texture):match("[^\\]*$") .. " "
                    .. table.concat(r.tex.coords or {}, ",") .. " real=" .. tostring(p.button.roleFrame.shown)
            end
        end
        print("  role " .. tag, table.concat(o, "  "))
    end
    choose("party", "role")
    role("chosen")
    local wasRole = GetSpecializationRole
    GetSpecializationRole = function() return "HEALER" end
    local wasSpec = GetSpecialization
    GetSpecialization = GetSpecialization or function() return 1 end
    choose("party", "name")
    choose("party", "role")
    role("chosen, a healer's spec")
    -- no group role on the buttons: the copies show the player's
    local hidden = {}
    for _, p in ipairs(cv.proxies) do
        if p.shown then p.button.roleFrame:Hide(); hidden[#hidden + 1] = p.button.roleFrame end
    end
    choose("party", "name")
    choose("party", "role")
    role("no group role, a healer's spec")
    GetSpecializationRole = function() return "TANK" end
    choose("party", "name")
    choose("party", "role")
    role("no group role, a tank's spec")
    GetSpecializationRole = nil
    choose("party", "name")
    choose("party", "role")
    role("no group role, no spec")
    for _, f in ipairs(hidden) do f:Show() end
    -- the ready check, with none running: ready, cut from its sheet
    choose("party", "status")
    local o = {}
    for k, p in ipairs(cv.proxies) do
        local r = p.shown and p.pieces.status
        if r then
            o[#o + 1] = k .. ":" .. tostring(r.shown) .. " " .. tostring(r.tex.texture):match("[^\\]*$") .. " "
                .. table.concat(r.tex.coords or {}, ",") .. " real=" .. tostring(p.button.statusWidget.shown)
        end
    end
    print("  ready check idle", table.concat(o, "  "))
    GetSpecializationRole, GetSpecialization = wasRole, wasSpec
    -- the preview chips: one dispel type at a time, drawn on the copies by
    -- the frame's own glow; crowd control with its sweep; the console's tint
    choose("party", "name")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    local function chip(id) for _, b in ipairs(w.chips) do if b.id == id then b.scripts.OnClick(b) end end end
    local function previews(tag)
        local lit = {}
        for _, b in ipairs(w.chips) do
            if E.preview[b.id] then lit[#lit + 1] = b.id .. (b.foot:IsShown() and "_" or "") end
        end
        local p = cv.proxies[1]
        local g, cc = p.glow, p.pieces.cc
        local edge, colour = nil, "-"
        if g and g.shown then
            for _, r in ipairs(g.all_ or {}) do if r.vertex then edge = r end end
        end
        if edge and edge.vertex then
            colour = table.concat({ n(edge.vertex[1] * 255), n(edge.vertex[2] * 255), n(edge.vertex[3] * 255) }, ",")
        end
        print("  chips " .. tag, "lit=" .. table.concat(lit, ","), "glow=" .. tostring(g and g.shown or false)
            .. " " .. colour, "cc=" .. tostring(cc.shown) .. " " .. tostring(cc.tex.texture) .. " sweep="
            .. tostring(cc.cd.shown) .. " timer=" .. tostring(cc.timer.text),
            "tint=" .. tostring(ns.tint.shown) .. " " .. (ns.tint.vertex and n(ns.tint.vertex[1] * 100) or "-"),
            "says=" .. tostring(cv.preview.text))
    end
    previews("none")
    chip("Curse")
    previews("curse")
    chip("Poison")
    previews("poison over curse")
    -- the dispel as the health's colour: the copy's tint held whole, the
    -- swell and sweep over it (2026-12-09, D2); chosen away, both gone
    do
        local p = cv.proxies[1]
        local function tinted(tag)
            if E.onPreview then E.onPreview() end
            local t, w = p.health and p.health.tint, p.health and p.health.waves
            print("  chips tint " .. tag, "shown=" .. tostring(t and t.shown or false),
                "alpha=" .. (t and string.format("%.2f", t.alpha or 1) or "-"),
                "waves=" .. tostring(w and w.shown ~= false or false) .. " clip=" .. tostring(w and w.clipsChildren)
                .. " level=" .. tostring(w and p.text and w:GetFrameLevel() < p.text:GetFrameLevel()))
        end
        ns.SetOption("dispelStyle", "health")
        tinted("health, poison")
        ns.SetOption("dispelStyle", "glow")
        tinted("glow, poison")
    end
    chip("cc")
    cv.scripts.OnUpdate(cv, 1)
    previews("poison, cc")
    -- (2026-12-10, the user's) the previewed crowd control sweeps as the
    -- party's Timer sweep says: a line across by default, round by choice
    do
        local function swept(tag)
            if E.onPreview then E.onPreview() end
            local cc = cv.proxies[1].pieces.cc
            local line = cc.line
            print("  chips sweep " .. tag, "option=" .. tostring(ns.db.partySweep),
                "line=" .. tostring(line and line.shown or false) .. " value="
                    .. tostring(line and line.value and string.format("%.2f", line.value)),
                "spiral=" .. tostring(cc.cd.drawSwipe), "timer=" .. tostring(cc.timer.text))
        end
        swept("party default")
        ns.SetOption("partySweep", "radial")
        swept("party radial")
        ns.SetOption("partySweep", "line")
    end
    -- (2026-12-10, the user's) previewed auras show their stacks: the
    -- rows' and the boss debuff's, at their place on the icon; crowd
    -- control counts none
    do
        local was = { buffs = E.preview.buffs, boss = E.preview.boss, mine = E.preview.mine }
        E.preview.buffs, E.preview.boss, E.preview.mine = true, true, true
        if E.onPreview then E.onPreview() end
        local p = cv.proxies[1]
        local function count(f)
            if not f then return "-" end
            local c = f.count
            local pt = c.points and next(c.points)
            return tostring(c.shown) .. ":" .. tostring(c.text) .. "@" .. tostring(pt) .. "/"
                .. tostring(select(2, c:GetFont()))
        end
        local buffs = p.pieces.buffs
        print("  preview stacks", "buffs " .. count(buffs and buffs[1]) .. " " .. count(buffs and buffs[2]),
            "mine " .. count(p.pieces.mine and p.pieces.mine[1]), "boss " .. count(p.pieces.boss),
            "cc " .. count(p.pieces.cc))
        E.preview.buffs, E.preview.boss, E.preview.mine = was.buffs, was.boss, was.mine
        if E.onPreview then E.onPreview() end
    end
    chip("Poison")
    chip("threat")
    previews("threat, cc")
    chip("threat")
    chip("combat")
    previews("combat, cc")
    canvas("chips")
    w:Hide()
    w.scripts.OnHide(w)
    previews("editor closed")
    ns.OpenEditor("unit")

    -- a row: its own way and length, then Grow, Columns and Most icons;
    -- the rest of its icons hang from the first
    local function row(tag, b, id)
        local got = E.PIECES[id].get(b)
        local o = {}
        for k, r in ipairs(got) do
            if k > 1 and k <= 5 then o[#o + 1] = k .. ":" .. (pts(b, r):gsub("^CENTER>.-%.CENTER,", "")) end
        end
        local shows, live = harnessRowShows(got)
        print("  " .. tag, id, "max=" .. ns.RowMax(b, id), "shown=" .. #shows, "first=" .. pts(b, got[1]),
            table.concat(o, " "))
        -- the row's container, laid as its icons are: its corner on the
        -- first's, its way (h, v), its line, its icons' size and gap
        if live then
            local c, fl = got.live, got.live.flow
            local lay = c.groups.row.layout or {}
            local at = c.points[fl.point]
            print("  " .. tag, id, "container", fl.point .. ">" .. (at and at[1] == got[1] and "first." or "?.")
                .. tostring(at and at[2]), "axis=" .. tostring(fl.axis), "way=" .. tostring(fl.h) .. "," .. tostring(fl.v),
                "line=" .. tostring(fl.line), "size=" .. tostring(lay.elementWidth) .. "+" .. tostring(lay.elementSpacing),
                "max=" .. tostring(c.groups.row.max))
        end
    end
    local function labels()
        local o = {}
        for _, c in ipairs(w.controls.grow.spec.choices) do o[#o + 1] = c[1] .. "=" .. c[2] end
        return table.concat(o, ",")
    end
    choose("unit", "buffs")
    print("editor row unit", "grow=" .. tostring(get("grow")), "cols=" .. tostring(get("cols")),
        "max=" .. tostring(get("max")), labels())
    row("player own", P, "buffs")
    row("target own", T, "buffs")
    set("max", 6)
    set("grow", "up")
    set("cols", 2)
    row("player up, 2 columns", P, "buffs")
    row("target up, 2 columns", T, "buffs")
    set("grow", "inner")
    set("size", 20)
    row("player inward, 2, size 20", P, "buffs")
    row("target inward, 2, size 20", T, "buffs")
    set("grow", "outer")
    row("target outward, 2", T, "buffs")
    -- a row outside, dragged: it moves from its place there (its ox
    -- outward, oy up) and stays outside, running as it ran (2026-11-17:
    -- a drag turned Outside off); an arrow key nudges it so too
    do
        local keep = ns.db.editUnit
        ns.SetOption("editUnit", false)
        choose("unit", "buffs")
        set("out", true)
        row("target outside", T, "buffs")
        local win = E.ui.Window()
        local function stored()
            local e = E.Edits(E.byId.unit, "buffs")
            return "out=" .. tostring(get("out")) .. " ox=" .. tostring(e.ox) .. " oy=" .. tostring(e.oy)
                .. " grow=" .. tostring(e.grow) .. " h=" .. tostring(e.h)
        end
        print("  outside dragged", drop(T, "left", "top", 10, 4), stored(), "fields=" .. fields())
        row("target outside, dragged", T, "buffs")
        row("player outside, dragged", P, "buffs")
        win.scripts.OnKeyDown(win, "LEFT")
        print("  outside nudged left", stored())
        row("player outside, nudged", P, "buffs")
        ns.SetOption("editUnit", keep)
        choose("unit", "buffs")
    end
    set("cols", 10)
    print("  one line", stored("editUnit"))
    set("max", 2)
    row("player most 2", P, "buffs")
    row("target most 2", T, "buffs")
    local copies = {}
    for _, p in ipairs(cv.proxies) do
        if p.shown and p.pieces.buffs then
            local k = 0
            for _, r in ipairs(p.pieces.buffs) do if r.shown then k = k + 1 end end
            copies[#copies + 1] = k
        end
    end
    print("  canvas row copies", table.concat(copies, ","))
    -- the power bar's height: the frame's own, the editor's, none; the
    -- health takes the rest (and the seam, with none)
    local function bars(tag, b)
        print("  power " .. tag, tostring(b.unit), "frame=" .. n(b:GetHeight()), "power=" .. n(b.power:GetHeight())
            .. " alpha=" .. n((b.power.alpha or 1) * 100), "health=" .. n(b.health:GetHeight()),
            "control=" .. tostring(get("ph")))
    end
    choose("unit", "power")
    bars("own", P)
    set("ph", 8)
    bars("8", P)
    bars("8", T)
    set("ph", 0)
    bars("none", P)
    print("  power canvas", boxed())
    w.controls.reset.scripts.OnClick(w.controls.reset)
    bars("reset", P)
    local raid1 = E.byId.raid.buttons()[1]
    choose("raid", "power")
    bars("raid own", raid1)
    set("ph", 9)
    bars("raid 9", raid1)
    set("w", 130)
    set("h", 50)
    bars("raid 9, cell 130x50", raid1)
    E.ResetFrame(E.byId.raid)
    bars("raid reset", raid1)
    local boss = E.byId.boss.buttons()[1]
    choose("boss", "mine")
    print("editor row boss", "grow=" .. tostring(get("grow")), "max=" .. tostring(get("max")), labels())
    row("boss own", boss, "mine")
    set("grow", "down")
    set("max", 5)
    row("boss down", boss, "mine")
    set("grow", "outer")
    set("cols", 2)
    row("boss left, 2", boss, "mine")

    -- reset
    choose("unit", "name")
    w.controls.reset.scripts.OnClick(w.controls.reset)
    piece("player name reset", P, "name")
    piece("target name reset", T, "name")
    print("  stored", stored("editUnit"))
    w.reset.scripts.OnClick(w.reset)
    print("  frame reset", stored("editUnit"))
    for _, frame in ipairs(E.FRAMES) do E.ResetFrame(frame) end
    stateTick()
    local after = everything()
    print("editor all reset", same(before, after))
    for i = 1, #before do if before[i] ~= after[i] then print("  moved", before[i], "->", after[i]) end end

    -- the overhead's cells: the Overhead frame on it, Undocked Overhead off
    -- it on a holder; each frame's edits theirs only while they are its, a
    -- cell moving over shedding the one and taking the other
    ;(function()
        local realExists = UnitExists
        UnitExists = function(u) return u == "focus" or u == "targettarget" or realExists(u) end
        local F, ToT = ns.overheadCells[2], ns.overheadCells[3]
        local function look(b)
            return n(b:GetWidth()) .. "x" .. n(b:GetHeight())
                .. " name=" .. pts(b, b.name) .. "/" .. fonts(b.name) .. "/" .. n((b.name.alpha or 1) * 100)
                .. "/" .. tostring(b.name.justifyH) .. "/" .. tostring(b.name.text)
                .. " value=" .. pts(b, b.value) .. "/" .. fonts(b.value) .. "/" .. tostring(b.value.text)
                .. " power=" .. n(b.power:GetHeight()) .. "/" .. n((b.power.alpha or 1) * 100)
                .. " health=" .. pts(b, b.health)
        end
        local function of(b) return tostring(E.FrameOf(b) and E.FrameOf(b).id) end
        local function on()
            return "docked=" .. #E.byId.overhead.buttons() .. " undocked=" .. #E.byId.undocked.buttons()
        end
        ns.SetOption("detachFocus", false)
        ns.UpdateOverhead()
        stateTick()
        local docked = look(F)
        print("editor overhead docked", "frame=" .. of(F), on(), docked)
        ns.SetOption("detachFocus", true)
        stateTick()
        local off = look(F)
        print("editor overhead detached", "frame=" .. of(F), on(),
            "first=" .. tostring(E.byId.undocked.buttons()[1] == F), off)
        local tot = look(ToT)
        local totDocked = tot
        ns.OpenEditor("undocked")
        local tabs = {}
        for _, b in ipairs(w.tabs) do tabs[#tabs + 1] = b.frame.id .. "@" .. n(b:GetLeft() and b:GetLeft()
            - w.tabs[1]:GetLeft()) end
        print("  tabs", table.concat(tabs, " "), "crumb=" .. tostring(w.crumb.text), "groups=" .. tostring(w.groups.text))
        choose("undocked", "cell")
        set("w", 240)
        set("h", 30)
        local h = F:GetParent()
        print("  cell 240x30", look(F), "holder=" .. n(h:GetWidth()) .. "x" .. n(h:GetHeight()))
        choose("undocked", "name")
        set("x", 12)
        set("size", 14)
        set("len", 3)
        print("  name x12 size14 len3", look(F))
        choose("undocked", "value")
        set("format", "both")
        print("  value both", look(F))
        choose("undocked", "power")
        set("ph", 0)
        print("  power 0", look(F))
        set("ph", 6)
        print("  power 6", look(F))

        print("  tot on the overhead", look(ToT) == tot and "as it was" or look(ToT))
        local edited = look(F)
        -- the Overhead frame: the docked cells, never the undocked one
        choose("overhead", "name")
        local pieces = {}
        for _, row in ipairs(w.list.rows) do if row.shown and row.piece then pieces[#pieces + 1] = row.piece end end
        print("  overhead pieces", table.concat(pieces, ","))
        set("x", 20)
        set("size", 12)
        choose("overhead", "value")
        set("format", "current")
        choose("overhead", "power")
        set("ph", 2)
        print("  overhead tot", look(ToT))
        print("  undocked focus", look(F) == edited and "as it was" or look(F))
        -- docked again: Undocked Overhead's gone, Overhead's taken; both kept
        ns.SetOption("detachFocus", false)
        stateTick()
        print("editor overhead docked again", "frame=" .. of(F), on(), look(F))
        print("  same as tot", (look(F):gsub("^%S+", ""):gsub("/focus", "/"):gsub("/[%w ]+ |", "|")) ==
            (look(ToT):gsub("^%S+", ""):gsub("/targettarget", "/"):gsub("/[%w ]+ |", "|")))
        print("  stored", stored("editOverhead"), stored("editUndocked"))
        -- and off again: Undocked Overhead's come back with it
        ns.SetOption("detachFocus", true)
        stateTick()
        print("editor overhead detached again", look(F) == edited and "as edited" or look(F))
        E.ResetFrame(E.byId.undocked)
        stateTick()
        print("editor undocked reset", look(F) == off and "as it was" or look(F))
        -- docked under Overhead's edits, then off with none of Undocked's:
        -- it sheds Overhead's
        ns.SetOption("detachFocus", false)
        stateTick()
        ns.SetOption("detachFocus", true)
        stateTick()
        print("  off again, Overhead's shed", look(F) == off and "as it was" or look(F))
        E.ResetFrame(E.byId.overhead)
        ns.SetOption("detachFocus", false)
        stateTick()
        print("editor overhead reset", look(F) == docked and "as it was" or look(F))
        ns.SetOption("detachFocus", true)
        stateTick()
        print("  tot reset", look(ToT) == totDocked and "as it was" or look(ToT))

        -- (2026-11-27) off the overhead: the icon, the cast strip, the aura
        -- rows; none of them docked
        local coordsWas, playerWas = CLASS_ICON_TCOORDS, UnitIsPlayer
        CLASS_ICON_TCOORDS = { MAGE = { 0.25, 0.49, 0, 0.25 }, WARRIOR = { 0, 0.25, 0, 0.25 },
            PRIEST = { 0.49, 0.73, 0.25, 0.5 }, PALADIN = { 0, 0.25, 0.5, 0.75 } }
        local function icon(b)
            local c = b.portrait.coords
            return "mode=" .. tostring(b.iconMode) .. " chip=" .. tostring(b.chip:IsShown())
                .. " portrait=" .. tostring(b.portrait:IsShown()) .. "/" .. tostring(b.portrait.texture)
                .. "/" .. tostring(b.portrait.portrait) .. "/" .. (c and table.concat(c, ",") or "-")
                .. " size=" .. n(b.portrait:GetWidth()) .. " trough=" .. n(select(4, b.trough:GetPoint(1)))
                .. " window=" .. n(select(4, b.window:GetPoint(1)))
        end
        for _, mode in ipairs({ "glyph", "face", "class" }) do
            ns.SetOption("undockedIcon", mode)
            stateTick()
            print("undocked icon " .. mode, icon(F))
            -- (2026-11-30, the user's) the editor's copy shows the cell's
            -- portrait as the cell does: none for the glyph
            ns.OpenEditor("undocked")
            harnessCopyFace("undocked " .. mode)
        end
        UnitIsPlayer = function(u) return u ~= "focus" and playerWas(u) end
        ns.OverheadFace(F)
        print("  an npc under class", icon(F))
        UnitIsPlayer = playerWas
        choose("undocked", "cell")
        set("h", 40)
        print("  cell 40 tall", icon(F))
        E.ResetPiece(E.byId.undocked, "cell")
        stateTick()
        ns.SetOption("detachFocus", false)
        stateTick()
        print("  docked", icon(F))
        ns.SetOption("detachFocus", true)
        stateTick()
        print("  the tot docked", icon(ToT))
        ns.SetOption("undockedIcon", "class")

        local function cast(b)
            return "on=" .. tostring(b.castOn) .. " shown=" .. tostring(b.cast:IsShown()) .. " alpha="
                .. n((b.cast.alpha or 1) * 100) .. " name=" .. tostring(b.cast.name.text) .. " h="
                .. n(b.cast:GetHeight()) .. " at=" .. pts(b, b.cast) .. " holder=" .. n(b:GetParent():GetHeight())
        end
        print("undocked cast", cast(F))
        local castWas, unitWas = casting, castUnit
        casting, castUnit = true, "focus"
        F.cast.scripts.OnEvent(F.cast, "UNIT_SPELLCAST_START", "focus")
        print("  focus casts", cast(F))
        -- the target's target: no event; its cast found by the bar's ticker
        casting, castUnit = false, "targettarget"
        ns.SetOption("detachToT", true)
        stateTick()
        casting = true
        print("  tot before the poll", cast(ToT))
        ToT.cast.scripts.OnUpdate(ToT.cast, 0.1)
        print("  tot, a tick short", cast(ToT))
        ToT.cast.scripts.OnUpdate(ToT.cast, 0.1)
        print("  tot polled", cast(ToT), "spark=" .. tostring(ToT.cast.spark:IsShown()))
        casting = false
        ToT.cast.scripts.OnUpdate(ToT.cast, 0.2)
        print("  tot done", "spark=" .. tostring(ToT.cast.spark:IsShown()))
        ns.SetOption("detachToT", false)
        stateTick()
        print("  tot docked", cast(ToT))
        choose("undocked", "cast")
        local pieces = {}
        for _, row in ipairs(w.list.rows) do if row.shown and row.piece then pieces[#pieces + 1] = row.piece end end
        print("  undocked pieces", table.concat(pieces, ","), "shown=" .. tostring(w.controls.shown:IsShown()),
            "ch=" .. tostring(w.controls.ch:IsShown()))
        set("ch", 16)
        local copy = cv.proxies[1].pieces.cast
        print("  ch 16", cast(F), "canvas=" .. tostring(copy and copy.shown) .. "/" .. n(copy and copy:GetHeight())
            .. "/" .. n(copy and (copy.alpha or 1) * 100), "box=" .. boxed())
        ns.SetOption("undockedCast", false)
        stateTick()
        print("  option off", cast(F))
        ns.SetOption("undockedCast", true)
        stateTick()
        E.ResetPiece(E.byId.undocked, "cast")
        ns.SetOption("detachFocus", false)
        stateTick()
        print("  docked", cast(F))
        ns.SetOption("detachFocus", true)
        stateTick()
        casting, castUnit = castWas, unitWas
        local d, Pet = ns.overheadDock, ns.overheadCells[1]
        local existsNow = UnitExists
        UnitExists = function(u) return u == "pet" or existsNow(u) end
        for _, on in ipairs({ false, true }) do
            ns.SetOption("detachPet", on)
            stateTick()
            print("  pet dock " .. (on and "detached" or "docked"), "y=" .. n(select(5, d:GetPoint(1))),
                "room=" .. n(ns.OverheadCastRoom(Pet)), "cast=" .. tostring(Pet.castOn))
        end
        ns.SetOption("undockedCast", false)
        stateTick()
        print("  pet dock, no cast bar", "y=" .. n(select(5, d:GetPoint(1))))
        ns.SetOption("undockedCast", true)
        ns.SetOption("detachPet", false)
        stateTick()
        UnitExists = existsNow

        local function rows(b)
            local out = {}
            for _, id in ipairs({ "buffWidgets", "mineWidgets" }) do
                local row, k = b[id], 0
                for _, btn in ipairs(row) do if btn:IsShown() then k = k + 1 end end
                out[#out + 1] = id:sub(1, 4) .. "=" .. k .. "/" .. tostring(row.liveState and row.liveState.shown)
                    .. "@" .. pts(b, row[1])
            end
            return table.concat(out, " ")
        end
        -- (a client with no aura reads, none to stub)
        local stubbed = C_UnitAuras
        local readWas, listWas = stubbed and C_UnitAuras.GetAuraDataByIndex, stubbed and C_UnitAuras.GetUnitAuras
        local function aura(i, filter)
            return { auraInstanceID = 900 + i, icon = "Interface\\Icons\\Spell_Holy_Renew", applications = 0,
                duration = 0, expirationTime = 0, isHarmful = filter:find("HARMFUL") ~= nil }
        end
        if stubbed then
            C_UnitAuras.GetAuraDataByIndex = function(u, i, filter)
                if u == "focus" then return i <= 2 and aura(i, filter) or nil end
                return readWas(u, i, filter)
            end
            C_UnitAuras.GetUnitAuras = function(u, filter, ...)
                if u == "focus" then return { aura(1, filter), aura(2, filter) } end
                return listWas and listWas(u, filter, ...)
            end
        end
        ns.UpdateUnitAuras(F)
        print("undocked auras", rows(F))
        ns.SetOption("undockedBuffs", false)
        print("  buffs off", rows(F))
        ns.SetOption("undockedBuffs", true)
        ns.SetOption("detachFocus", false)
        stateTick()
        ns.UpdateUnitAuras(F)
        print("  docked", rows(F))
        ns.SetOption("detachFocus", true)
        stateTick()
        print("  detached again", rows(F))
        -- the editor's size on the rows, given back when the cell docks:
        -- a reset after it finds the rows' own
        choose("undocked", "buffs")
        set("size", 20)
        print("  buffs size 20", n(F.buffWidgets[1]:GetWidth()))
        ns.SetOption("detachFocus", false)
        stateTick()
        print("  docked", n(F.buffWidgets[1]:GetWidth()))
        ns.SetOption("detachFocus", true)
        stateTick()
        E.ResetFrame(E.byId.undocked)
        stateTick()
        print("  reset after", n(F.buffWidgets[1]:GetWidth()), pts(F, F.buffWidgets[2]))
        if stubbed then C_UnitAuras.GetAuraDataByIndex, C_UnitAuras.GetUnitAuras = readWas, listWas end
        CLASS_ICON_TCOORDS = coordsWas
        ns.SetOption("detachFocus", false)
        UnitExists = realExists
        ns.UpdateOverhead()
    end)()

    -- a first touch in a group: the name's point on the value (a text whose
    -- size the modern client keeps secret) cannot be read; the canvas copies
    -- the rest, and Reset gives back what the game lets it
    ns.OpenEditor("unit")
    choose("unit", "name")
    P.editShots, P.editDone, T.editShots, T.editDone = nil, nil, nil, nil
    E.ApplyAll()
    for k, p in ipairs(cv.proxies) do
        if p.shown then print("editor untouched copy " .. k .. " name", pts(p, p.pieces.name)) end
    end
    set("x", 12)
    piece("player name first touch", P, "name")
    w.controls.reset.scripts.OnClick(w.controls.reset)
    piece("player name reset", P, "name")
    cv:Hide()
    cv.scripts.OnHide(cv)

    -- the footer's Preview is simulate.lua's; the slash word opens the window
    local was = ns.db.simParty
    w.preview.scripts.OnClick(w.preview)
    print("editor preview", tostring(was) .. "->" .. tostring(ns.db.simParty), w.preview.text.text,
        "pill=" .. tostring(w.preview.tick:IsShown()))
    w.preview.scripts.OnClick(w.preview)
    -- (2026-11-30) the footer's ways to the settings, left of Close: each
    -- opens its page over the editor, which stays open
    do
        local o = {}
        for _, b in ipairs(w.settingsButtons) do
            local p = b.points.RIGHT
            b.scripts.OnClick(b)
            table.insert(o, b.text.text .. "@" .. (p[1] == w.close and "close" or p[1] == w.settingsButtons[2] and "auras" or "?") .. "->"
                .. tostring(ns.OptionsShown()) .. "#" .. tostring((ns.optionPages[ns.OptionsShown()] or {}).sheet))
        end
        print("editor settings", table.concat(o, " "), "editor shown=" .. tostring(w.shown))
        ns.CloseOptions()
    end
    w:Hide()
    w.scripts.OnHide(w)
    SlashCmdList.MDLUI("edit")
    print("editor /mdlui edit", "shown=" .. tostring(w.shown), "title=" .. tostring(w.body.title.text))
    w:Hide()
    w.scripts.OnHide(w)
end
return true
