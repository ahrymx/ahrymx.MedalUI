-- tools/harness/bar.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local MinimapButton, classOf, events, manaShort, ns, pass, rangeOf = H.MinimapButton, H.classOf, H.events, H.manaShort, H.ns, H.pass, H.rangeOf
if pass.bar then
    -- the screen in console units: the console's top-left is (612, 916)
    UIParent.fixed = { -612, -916, 1308, 164 }
    local function screen(tag, f, extra)
        local r = resolve(f)
        print(string.format("%s\t%.1f\t%.1f\t%.1f\t%.1f\t%s", tag, r[1] + 612, r[2] + 916, r[3] + 612,
            r[4] + 916, extra or ""))
    end
    print("page", page.name, page.registered and "registered" or "-", "proxy settings=" .. page.proxies)
    -- Options > AddOns > MedalUI: its words in order, and its one button
    local function texts(f, out)
        for _, r in ipairs(f.all_ or {}) do
            if r.kind == "FontString" and r.text then table.insert(out, r.text) end
            texts(r, out)
        end
        return out
    end
    print("info", table.concat(texts(page.frame, {}), " | "))
    for _, r in ipairs(page.frame.all_) do
        if r.kind == "Button" then
            SettingsPanel.shown = true
            r.scripts.OnClick(r)
            print("info button", "opens=" .. tostring(page.opened), "panel closed=" .. tostring(not SettingsPanel.shown))
        end
    end
    -- the window: each page, its tree row, its controls in order
    -- (where each sits on the page, what it shows, whether it can be changed)
    local win = MedalUIOptions
    local shows = optionShown
    -- (2026-12-08, the user's) the grip in its corner: dragged, the window
    -- taller or shorter, its top left still and its width and scale kept;
    -- past the screen or above its shortest, held; a right-click, the
    -- usual height. Its scale by Overview > General's slider, its top left
    -- still
    ;(function()
        ns.OpenOptions("general")
        local g = win.corner
        local function tl()
            local k = win:GetScale() or 1
            return string.format("%.0f,%.0f", (win:GetLeft() or 0) * k, (win:GetTop() or 0) * k)
        end
        local function size() return string.format("%.0fx%.0f@%.2f", win:GetWidth(), win:GetHeight(), win:GetScale()) end
        local realCursor = GetCursorPosition
        local from, fromSize = tl(), size()
        local k = win:GetScale()
        local x0, y0 = win:GetLeft() * k, win:GetTop() * k
        local cx, cy = x0 + 300, y0 - 720 * k
        GetCursorPosition = function() return cx * UIParent:GetEffectiveScale(), cy * UIParent:GetEffectiveScale() end
        local function drag()
            g.scripts.OnMouseDown(g, "LeftButton")
            g.scripts.OnUpdate(g, 0.02)
            g.scripts.OnMouseUp(g, "LeftButton")
            return size() .. " at " .. tl() .. " kept=" .. tostring(ns.db.optionsHeight)
        end
        local taller = drag()
        cy = y0 - 100
        local shortest = drag()
        cx, cy = 99999, -99999
        local most = drag()
        g.scripts.OnClick(g, "RightButton")
        local reset = size() .. " at " .. tl() .. " kept=" .. tostring(ns.db.optionsHeight)
        GetCursorPosition = realCursor
        print("window grip", "from=" .. fromSize .. " at " .. from, "720 tall: " .. taller, "100: " .. shortest,
            "past the screen: " .. most, "right-click: " .. reset)
        ns.SetOption("optionsScale", 1.2)
        local scaled = size() .. " at " .. tl()
        ns.SetOption("optionsScale", 9)
        local big = size() .. " kept=" .. tostring(ns.db.optionsScale)
        ns.SetOption("optionsScale", 1)
        print("window scale", "1.2: " .. scaled, "9: " .. big, "1: " .. size() .. " at " .. tl(),
            "point=" .. table.concat(ns.db.optionsPoint or {}, ","))
    end)()
    -- (2026-12-08, the user's) every section starts folded and the window
    -- keeps which are open (optionsOpen), so a reload brings them back
    -- open; the survey below opens them all, as a player would, to see
    -- their rows
    ;(function()
        local n, shut, keys = 0, 0, {}
        for _, f in pairs(ns.optionPages) do
            for _, s in ipairs(f.sections or {}) do
                if s.foldKey then
                    n = n + 1
                    if s.folded then shut = shut + 1 end
                    keys[#keys + 1] = s
                end
            end
        end
        print("options.fold default", "sections=" .. n, "folded=" .. shut, "saved=" .. tostring(ns.db.optionsOpen))
        for _, s in ipairs(keys) do ns.OptionsFold(s, false) end
        local kept = 0
        for _ in pairs(ns.db.optionsOpen or {}) do kept = kept + 1 end
        local seen, twins = {}, {}
        for _, s in ipairs(keys) do
            if seen[s.foldKey] then twins[#twins + 1] = s.foldKey end
            seen[s.foldKey] = true
        end
        table.sort(twins)
        print("options.fold all opened", "kept open=" .. kept, "shared keys=" .. table.concat(twins, "; "))
    end)()
    local function lit(list, on)
        local o = {}
        for _, x in ipairs(list) do
            if x.shown ~= false then table.insert(o, (on(x) and "*" or "") .. x.text.text) end
        end
        return table.concat(o, " ")
    end
    local function dump(path)
        ns.OpenOptions(path)
        local f = ns.optionPages[page.opened]
        print("window " .. tostring(page.opened), "tree=" .. lit(win.tree.rows, function(r) return r.lit.shown end),
            "height=" .. f.h, "range=" .. win.scroll:GetVerticalScrollRange(),
            "thumb=" .. tostring(win.thumb.shown))
        -- the header (2026-11-26: no title, no crumb): the page's name for
        -- its tip, its height, what sits at the strip's right; the master's
        -- switch; then each section's column and top
        local m = f.master
        local function at(c)
            local p = c and c.points and c.points.RIGHT
            return p and (tostring(p[1] == f.head and "head" or "prev") .. " " .. p[3] .. "," .. p[4]) or "-"
        end
        print("  header", f.head.name, "h=" .. f.head.h, "rule=" .. tostring(f.head.rule.shown ~= false),
            "master@" .. at(m), "aside@" .. at(f.aside), "more@" .. at(f.head.more), m and ("switch=" .. (m.label and m.label.text or "")
            .. (m.tick.shown and " on" or " off") .. (m:IsEnabled() and "" or " grey")) or "switch=-")
        -- the intro, one line; the rest in the header's (?)
        print("  intro", f.intro and f.intro.text or "-", "lines=" .. (f.intro and f.intro:GetStringHeight() or 0),
            "more=" .. (f.head.more and f.head.more.tip:gsub("\n", "/") or "-"))
        -- its sheets' tabs, the one shown starred; the aside at their right
        if f.tabs then
            local tabs = {}
            for _, b in ipairs(f.tabs) do
                if b.shown ~= false then table.insert(tabs, (b.sheet == f.sheet and "*" or "") .. b.text.text) end
            end
            local a = f.aside
            print("  sheets", table.concat(tabs, " | "), "aside=" .. (a and (a.segment and ("Editing " .. a:Shown())
                or ((a.label and a.label.text or "") .. (a.tick.shown and " on" or " off"))) or "-"))
        end
        -- what the sheet shown holds; on a page with sheets, each in turn
        local function body()
        -- each section shown: its column and top, its switch, whether it is a card
        local secs = {}
        for _, s in ipairs(f.sections) do
          if s.shown ~= false then
            local w = s.switch
            table.insert(secs, s.title.text .. "@" .. tostring(s.col) .. "," .. s.top .. " h" .. s.h
                .. (w and (" [" .. (w.label and w.label.text or "") .. (w.tick.shown and " on" or " off")
                    .. (w:IsEnabled() and "" or " grey") .. "]") or "")
                .. (s.accent and (" card " .. (s.accent.shown and "lit" or "plain")) or "")
                .. (s.chip and (" (" .. s.chip.text.text .. ")") or ""))
          end
        end
        print("  sections", table.concat(secs, "; "))
        -- a card's title band: its title and switch centred in it, the rows under
        local s1
        for _, s in ipairs(f.sections) do
            if s.shown ~= false then s1 = s; break end
        end
        local r1
        for _, c in ipairs(f.controls) do
            if c.parent == s1 then r1 = c; break end
        end
        if s1 then
            local tp = s1.title.points.LEFT and "LEFT" or next(s1.title.points)
            local t, w = s1.title.points[tp], s1.switch and s1.switch.points.TOPRIGHT
            print("  card", s1.title.text, "band=" .. s1.band.h .. "@" .. s1.band.points.TOPLEFT[4],
                "title=" .. tp .. ">" .. t[2] .. " " .. t[3] .. "," .. t[4],
                "switch=" .. (w and (w[3] .. "," .. w[4] .. " h" .. s1.switch.h) or "-"),
                "row=" .. (r1 and r1.points.TOPLEFT and (r1.points.TOPLEFT[3] .. "," .. r1.points.TOPLEFT[4]) or "-"),
                "tip=" .. (function()
                    -- the tip: its notice's words (2026-12-09: a placard), else
                    -- the one plain line under the band that is not the title
                    if s1.tip and s1.tip.text and s1.tip.text.text then
                        return s1.tip.text.text .. (s1.tip.glyph and " [notice]" or "")
                    end
                    for _, g in ipairs({ s1:GetRegions() }) do
                        if g.kind == "FontString" and g ~= s1.title and g.text and g.text ~= ""
                            and not (s1.chip and g == s1.chip.text) then
                            return g.text
                        end
                    end
                    return "-"
                end)())
        end
        local top = resolve(f)
        -- a control shown: none of its frames up to the page hidden (its
        -- section on another sheet, its row one its layout leaves off)
        local function out(c)
            local p = c
            while p and p ~= f do
                if p.shown == false then return false end
                p = p.parent
            end
            return p == f
        end
        for _, c in ipairs(f.controls) do
          -- a frame's Own mark (a choice of its own over Shared's): only
          -- while it has one; a grid, its columns and rows
          if not out(c) then
            -- the header's, or one off the sheet shown
          elseif c.spec.kind == "grid" then
            local rows = {}
            -- (a row of samples: how many; a choice's box: its value)
            for i, row in ipairs(c.spec.rows) do
                local cells = {}
                for j in ipairs(c.spec.cols) do
                    local cell = c.cells[i] and c.cells[i][j]
                    local mark = cell and cell.corner.shown and "*" or ""
                    if not cell then cells[j] = "-"
                    elseif cell.tick then cells[j] = (cell.tick.shown and "x" or "o") .. mark
                    else cells[j] = "[" .. cell.button.value.text .. "]" .. mark end
                end
                rows[i] = row.label .. "=" .. (row.kind == "sample" and (#c.samples .. " samples")
                    or table.concat(cells))
            end
            local r = resolve(c)
            print("  grid", string.format("at=%d,%d %dx%d", r[1] - top[1], r[2] - top[2], c.w, c.h),
                "cols=" .. #c.spec.cols, table.concat(rows, " "))
          elseif not (c.spec.label == ns.L["Own"] and not c.shown) and not (c.track and c:GetParent().switch == c) then
            local r = resolve(c)
            local choices = {}
            for _, ch in ipairs(c.spec.choices or {}) do table.insert(choices, tostring(ch[1]) .. "=" .. ch[2]) end
            local hit = c.spec.kind == "choice" and c.button or c.less or c.box or c
            print("  " .. c.spec.kind .. (c.segment and " (segmented)" or ""), c.spec.label, tostring(c.spec.key),
                "shows=" .. shows(c), hit:IsEnabled() and "live" or "grey", string.format("at=%d,%d %dx%d",
                    r[1] - top[1], r[2] - top[2], c.w, c.h), c.spec.reload and "reload" or "",
                table.concat(choices, "; "))
          end
        end
        end
        if not f.tabs then return body() end
        local was = f.sheet
        for _, b in ipairs(f.tabs) do
            if b.shown ~= false then
                b.scripts.OnClick(b)
                print("  sheet " .. b.text.text, "height=" .. f.h, "range=" .. win.scroll:GetVerticalScrollRange(),
                    "head=" .. f.head.h)
                body()
            end
        end
        for _, b in ipairs(f.tabs) do
            if b.sheet == was then b.scripts.OnClick(b) end
        end
    end
    print("window", "size=" .. win.w .. "x" .. win.h, "strata=" .. tostring(win.strata),
        "esc=" .. tostring(UISpecialFrames[1]), "title=" .. win.title.text)
    -- (2026-12-13, the user's pick B) General as cards (options/general.lua):
    -- its sections the index's three; each picker writes its option and lights
    -- the choice; the medallion menu picks nothing; search finds them there
    ;(function()
        ns.OpenOptions("general")
        local f = ns.optionPages["general"]
        local names = {}
        for _, sec in ipairs(f.sections) do names[#names + 1] = sec.chipName .. " h" .. tostring(sec.h) end
        local chips = {}
        for _, b in ipairs(f.chips or {}) do
            if b.shown ~= false then chips[#chips + 1] = b.text.text end
        end
        print("general cards", "sections=" .. table.concat(names, ", "), "index=" .. table.concat(chips, " "),
            "controls=" .. #f.controls)
        local function picker(key)
            for _, c in ipairs(f.controls) do
                if c.spec and c.spec.key == key and c.buttons then return c end
            end
        end
        local function lit(c)
            local o = {}
            for _, b in ipairs(c.buttons) do
                if b.ring[1].shown ~= false then o[#o + 1] = tostring(b.value) end
            end
            return table.concat(o, ",")
        end
        local was = { theme = ns.db.theme, medaluiFace = ns.db.medaluiFace, gameMenu = ns.db.gameMenu }
        for _, key in ipairs({ "theme", "medaluiFace", "gameMenu" }) do
            local c = picker(key)
            if not c then
                print("general " .. key, "no picker")
            else
                local pick = c.buttons[#c.buttons]
                if key == "gameMenu" then
                    for _, b in ipairs(c.buttons) do if b.value == "docked" then pick = b end end
                end
                pick.scripts.OnClick(pick)
                local after = ns.db[key]
                local wip = "-"
                for _, b in ipairs(c.buttons) do
                    if b.wip then
                        b.scripts.OnClick(b)
                        wip = "after the WIP click=" .. tostring(ns.db[key])
                    end
                end
                print("general " .. key, "choices=" .. #c.buttons, "picked=" .. tostring(pick.value),
                    "now=" .. tostring(after), "lit=" .. lit(c), wip,
                    "found by key=" .. tostring(ns.optionControls[key] == c))
            end
        end
        for key, v in pairs(was) do ns.SetOption(key, v) end
        local tools = {}
        for _, c in ipairs(f.controls) do
            if c.spec and c.spec.click and c.scripts and c.scripts.OnClick then tools[#tools + 1] = c.spec.label end
        end
        print("general tools", table.concat(tools, ", "))
        -- (2026-12-13) the UI scale: MedalUI's text times it, the unit frames'
        -- and auras' (ns.UnitText) their own; this window's scale renamed
        local sliders = {}
        for _, c in ipairs(f.controls) do
            if c.spec and c.spec.kind == "slider" then
                sliders[#sliders + 1] = c.spec.label .. (c.spec.reload and " (reload)" or "") .. ": " .. tostring(c.spec.tip)
            end
        end
        print("general sliders", table.concat(sliders, " | "))
        -- the presets: points added by size, Larger outlined; the unit
        -- frames' text its own; a line of fixed width too long stepped down,
        -- never under its own size
        local keep = ns.db.textSize
        local function size(fs) local _, sz, fl = fs:GetFont() return tostring(sz) .. (fl ~= "" and fl and (" " .. fl) or "") end
        for _, preset in ipairs({ "normal", "large", "larger" }) do
            ns.db.textSize = preset
            ns.SettleTextScale()
            local fit = ns.Text(UIParent, 10)
            fit:SetWidth(60)
            fit:SetWordWrap(false)
            fit.GetStringWidth = function(self)
                local _, sz = self:GetFont()
                return #(self.text or "") * sz * 0.5
            end
            fit:SetText("twelve chars")     -- 12 letters: 60 wide at size 10
            print("general text " .. preset, "Text 10/12/15=" .. size(ns.Text(UIParent, 10)) .. ", "
                .. size(ns.Text(UIParent, 12)) .. ", " .. size(ns.Text(UIParent, 15)),
                "PlainText 10=" .. size(ns.PlainText(UIParent, 10)), "UnitText 10=" .. size(ns.UnitText(UIParent, 10)),
                "fitted 10 in 60=" .. size(fit))
        end
        ns.db.textSize = keep
        ns.SettleTextScale()
        local found = ns.SearchOptions("Theme")
        local here = {}
        for _, e in ipairs(found) do
            if e.path == "general" then here[#here + 1] = e.label .. ">" .. tostring(e.section and e.section.chipName) end
        end
        print("general search", table.concat(here, "; "))
        ns.SearchOptions("")
    end)()
    for _, path in ipairs({ "shared/visibility", "shared/auras", "shared/minimap", "shared/sounds",
        "shared/look", "console/general", "console/layout", "console/bar", "console/paging", "console/cast",
        "console/overhead", "units/general", "units/party", "units/raid", "units/battleground", "units/boss",
        "units/arena", "chat", "side", "strips", "windows", "toasts" }) do dump(path) end
    -- (2026-12-06, the user's: the hybrid cast bar's options in a menu of
    -- their own) Console > Cast Bars: the row's and the other cast bars'
    -- options, gone from General and Action Bars; the row's greyed with
    -- the action bar off, the other cast bars not
    do
        local function keys(path)
            local o = {}
            for _, c in ipairs(ns.optionPages[path].controls) do
                if c.spec and c.spec.key then
                    o[#o + 1] = c.spec.key .. (c.spec.needs and ("<" .. c.spec.needs) or "")
                end
            end
            return table.concat(o, " ")
        end
        ns.OpenOptions("console/cast")
        print("options.cast page", "shown=" .. tostring(ns.optionPages["console/cast"].shown), keys("console/cast"))
        local function has(path, key) return (" " .. keys(path) .. " "):find(" " .. key .. "[ <]") ~= nil end
        print("options.cast moved", "general xpCast=" .. tostring(has("console/general", "xpCast")),
            "bar barLowRow=" .. tostring(has("console/bar", "barLowRow")),
            "bar barSpareFood=" .. tostring(has("console/bar", "barSpareFood")))
        -- (2026-12-07, the user's) Long Resource Bar's Class Resource
        -- sub-section: its rows greyed while the row shows something else,
        -- the tints while the cast covers it
        ;(function()
            local subs = {}
            for _, c in ipairs(ns.optionPages["console/cast"].controls or {}) do
                if c.spec and c.spec.kind == "sub" then subs[#subs + 1] = c.spec.title end
            end
            local was = { ns.db.barLowRow, ns.db.barCastOver }
            local function can(key)
                local spec = ns.optionControls[key] and ns.optionControls[key].spec
                return spec and tostring(not spec.can or spec.can()) or "missing"
            end
            local o = {}
            for _, st in ipairs({ { "resource", "cover" }, { "resource", "both" }, { "mana", "both" } }) do
                ns.db.barLowRow, ns.db.barCastOver = st[1], st[2]
                o[#o + 1] = st[1] .. "/" .. st[2] .. ": stacks=" .. can("barStackBuffs") .. " over=" .. can("barCastOver")
                    .. " tint=" .. can("barCastTint") .. " spent=" .. can("barCastSpent")
            end
            ns.db.barLowRow, ns.db.barCastOver = was[1], was[2]
            print("options.cast class resource", "subs=" .. table.concat(subs, ","), table.concat(o, " | "))
            -- (2026-12-08, the user's pick B of section-tabs-sheet.png) its
            -- options in tabs under Shows, a row of keys; only the held
            -- tab's rows; held kept; a search or a link to an option in
            -- another tab holds that tab for the look
            local lrb
            for _, sx in ipairs(ns.optionPages["console/cast"].sections) do
                if sx.tabs then lrb = sx end
            end
            local function shown()
                local o2 = {}
                for _, r in ipairs(lrb.rows) do
                    local c = r.control
                    if c.shown ~= false and c:IsShown() then o2[#o2 + 1] = c.spec.key or c.spec.label or c.spec.kind end
                end
                return table.concat(o2, ",")
            end
            local names = {}
            for i, t in ipairs(lrb.tabs) do names[i] = t.title end
            ns.OptionsFold(lrb, false)
            print("options.tabs", lrb.title.text, "tabs=" .. table.concat(names, "|"), "held=" .. lrb.held,
                "h=" .. lrb.h, "rows=" .. shown(), "tip=" .. tostring(lrb.tabs[1].tip and lrb.tabs[1].tip.shown ~= false))
            for i, b in ipairs(lrb.tabbar.keys) do
                b.scripts.OnClick(b)
                print("options.tabs " .. names[i], "held=" .. lrb.held, "lit=" .. tostring(b.on), "key=" .. tostring(b.key[1].shown ~= false),
                    "h=" .. lrb.h, "rows=" .. shown(), "kept=" .. tostring(ns.db.optionsTabs and ns.db.optionsTabs[lrb.foldKey]))
            end
            lrb.tabbar.keys[1].scripts.OnClick(lrb.tabbar.keys[1])
            ns.SearchOptions("Point gained")
            print("options.tabs search", "lent held=" .. lrb.held, "rows=" .. shown(),
                "kept=" .. tostring(ns.db.optionsTabs and ns.db.optionsTabs[lrb.foldKey]))
            ns.SearchOptions("")
            ns.OpenOptions("console/cast")
            lrb.tabbar.keys[1].scripts.OnClick(lrb.tabbar.keys[1])
            -- (2026-12-07, the user's pick B of stackbuffs-ledger-B.png) the
            -- buffs' ledger: this character's class's, a box each per talent
            -- group, the character's own; the one now dotted. (2026-12-09,
            -- the user's: "remove the text field, instead make it fully
            -- interactive via the /cdm menu") the player's own a row each,
            -- added on the Cooldown Manager's tray; a last row saying so
            local wasPicks, wasChar, wasOwn = ns.db.barStackBuffs, MedalUICharDB and MedalUICharDB.stackBuffs,
                ns.db.barStackCustom
            local paladin = ns.optionControls.barStackBuffs
            print("options.cast ledger a paladin", "rows=" .. #paladin.rows, "add=" .. tostring(paladin.rows[1].row.add),
                "boxes=" .. #paladin.rows[1].cells)
            local uc = UnitClass
            UnitClass = function() return "Shaman", "SHAMAN" end
            local lc = ns.OptionsUI.Ledger(paladin:GetParent(), ns.StackLedgerSpec(), 629)
            UnitClass = uc
            local function ledger(tag)
                lc:Refresh(true)
                local heads, rows = {}, {}
                for _, h in ipairs(lc.heads) do heads[#heads + 1] = h.text .. (h.dot.shown ~= false and "*" or "") end
                for _, fr in ipairs(lc.rows) do
                    local ticks = {}
                    for _, cell in ipairs(fr.cells) do ticks[#ticks + 1] = cell.tick.shown ~= false and "x" or "-" end
                    rows[#rows + 1] = fr.name.text .. (fr.sub and fr.sub.text and fr.sub.text ~= ""
                            and (" (" .. tostring(fr.sub.text) .. ")") or "")
                        .. (fr.fix and fr.fix.shown ~= false and (" {" .. tostring(fr.fix.text.text) .. "}") or "")
                        .. (fr.most and (" [" .. fr.most.text .. "]") or "") .. " " .. table.concat(ticks)
                end
                print("options.cast ledger " .. tag, "kind=" .. lc.spec.kind, "line=" .. tostring(lc.line.text),
                    table.concat(heads, ","), table.concat(rows, " | "), string.format("h=%d", lc:GetHeight()))
            end
            ns.SetOption("barStackCustom", {})
            ledger("as it comes")
            -- (2026-12-11) the speaker box at each row's end: a buff muted
            -- alone, its glyph struck; the add row none
            ;(function()
                local fr
                for _, r in ipairs(lc.rows) do if r.row.id == "waterShield" then fr = r end end
                local function g()
                    local w = fr.mute.well.color
                    return tostring(fr.mute.glyph.texture):match("[^\\]+$")
                        .. string.format("(well %.2f,%.2f,%.2f)", w[1], w[2], w[3])
                end
                local before = g()
                fr.mute.scripts.OnClick(fr.mute)
                local after, muted, other = g(), ns.StackMuted("waterShield"), ns.StackMuted("maelstrom")
                fr.mute.scripts.OnClick(fr.mute)
                print("options.cast ledger mute", "before=" .. before, "clicked=" .. after,
                    "muted=" .. tostring(muted), "maelstrom=" .. tostring(other), "again=" .. g() .. "/"
                    .. tostring(ns.StackMuted("waterShield")), "add row=" .. tostring(lc.rows[#lc.rows].mute ~= nil),
                    "head=" .. tostring(lc.muteHead ~= nil))
                -- (2026-12-12) the column's head tells what it mutes
                local tip = {}
                local st, al = GameTooltip.SetText, GameTooltip.AddLine
                GameTooltip.SetText = function(_, t) tip = { tostring(t) } end
                GameTooltip.AddLine = function(_, t) tip[#tip + 1] = tostring(t) end
                if lc.muteHit then lc.muteHit.scripts.OnEnter(lc.muteHit) end
                print("options.cast ledger mute head", table.concat(tip, " / "))
                if lc.muteHit then lc.muteHit.scripts.OnLeave(lc.muteHit) end
                tip = {}
                fr.mute.scripts.OnEnter(fr.mute)
                print("options.cast ledger mute row tip", table.concat(tip, " / "))
                fr.mute.scripts.OnLeave(fr.mute)
                GameTooltip.SetText, GameTooltip.AddLine = st, al
            end)()
            lc.rows[1].cells[2].scripts.OnClick(lc.rows[1].cells[2])
            ns.AddStackOwn("Lightning Shield")
            local own = lc.rows[3]
            ledger("first off on secondary, own added")
            own = lc.rows[3]
            own.more.scripts.OnClick(own.more)
            own.cells[2].scripts.OnClick(own.cells[2])
            ledger("own: a segment more, on secondary too")
            local saved = {}
            for id, t in pairs(MedalUICharDB.stackBuffs) do
                saved[#saved + 1] = id .. "=" .. tostring(t[1]) .. "/" .. tostring(t[2])
            end
            table.sort(saved)
            local ag = C_SpecializationInfo
            C_SpecializationInfo = setmetatable({ GetActiveSpecGroup = function() return 2 end }, { __index = ag })
            ledger("on the secondary group")
            print("options.cast ledger kept", table.concat(saved, " "), "profile=" .. tostring(ns.db.barStackBuffs),
                "on now: first=" .. tostring(ns.StackBuffOn(lc.rows[1].row.id))
                    .. " own=" .. tostring(ns.StackBuffOn("own:Lightning Shield")))
            C_SpecializationInfo = ag
            own.off.scripts.OnClick(own.off)
            ledger("own removed")
            -- kept before, one name (a string) and its segments: read as a
            -- list of that one, its ticks still its own
            ns.SetOption("barStackCustom", " Earth Shield ")
            ns.SetOption("barStackCustomMax", 7)
            MedalUICharDB.stackBuffs.custom = { [1] = false, [2] = true }
            ledger("kept as a name before")
            ns.AddStackOwn("Lightning Shield")
            print("options.cast ledger kept, one added", "list=" .. (function()
                local o = {}
                for _, e in ipairs(ns.StackOwns()) do o[#o + 1] = e.id .. ":" .. e.name .. "/" .. e.max end
                return table.concat(o, ",")
            end)(), "stored=" .. type(ns.db.barStackCustom))
            ns.SetOption("barStackCustom", {})
            ns.SetOption("barStackCustomMax", 5)
            MedalUICharDB.stackBuffs.custom = nil
            MedalUICharDB.stackBuffs["own:Lightning Shield"] = nil
            -- (2026-12-07, the user's: "build the assisted version") a buff
            -- ticked that the Cooldown Manager does not track: said, and a
            -- button opening it; tracked, the line its own again; one the
            -- Cooldown Manager cannot track: said, no button
            ;(function()
                local sec, cv, viewer, settings = C_Secrets, C_CooldownViewer, _G.BuffIconCooldownViewer,
                    _G.CooldownViewerSettings
                C_Secrets = { HasSecretRestrictions = function() return true end }
                local offered = { [1] = 344179, [2] = 52127 }
                C_CooldownViewer = {
                    GetCooldownViewerCategorySet = function(cat) return cat == 2 and { 1, 2 } or {} end,
                    GetCooldownViewerCooldownInfo = function(id)
                        return offered[id] and { cooldownID = id, spellID = offered[id], linkedSpellIDs = {} } or nil
                    end }
                local items = {}
                _G.BuffIconCooldownViewer = { GetItemFrames = function() return items end }
                local win = CreateFrame("Frame", "CooldownViewerSettings", UIParent)
                win:SetSize(460, 600)
                win:Hide()
                _G.CooldownViewerSettings = win
                ledger("cdm, none tracked")
                local ws = lc.rows[2]
                ws.fix.scripts.OnClick(ws.fix)
                print("options.cast ledger track it", "window shown=" .. tostring(win:IsShown()))
                local item = {}
                function item:GetSpellID() return 52127 end
                items[1] = item
                win:Hide()
                ledger("cdm, water shield added, its window closed")
                local add = lc.rows[#lc.rows]
                add.fix.scripts.OnClick(add.fix)
                print("options.cast ledger open it", "window shown=" .. tostring(win:IsShown()))
                win:Hide()
                -- (in game: none of Water Shield's ids this client's) its icon
                -- from the Cooldown Manager's spell, else by its name
                local cs = C_Spell
                local function icons(tag, tex)
                    C_Spell = setmetatable({ GetSpellTexture = tex,
                        GetSpellName = function(id) if id == 999052 then return "Water Shield" end return cs and cs.GetSpellName and cs.GetSpellName(id) end },
                        { __index = cs })
                    lc:Refresh(true)
                    print("options.cast ledger icons " .. tag, tostring(lc.rows[2].icon.texture or lc.rows[2].icon.tex))
                end
                function item:GetSpellID() return 999052 end
                ns.RESOURCE_STACKS[4].cdm = nil
                icons("by the cdm's spell", function(id) return id == 999052 and 4001 or nil end)
                icons("by its name", function(id) return id == "Water Shield" and 4002 or nil end)
                icons("none", function() return nil end)
                C_Spell = cs
                function item:GetSpellID() return 52127 end
                offered[1] = nil
                ledger("cdm, maelstrom not offered")
                -- (2026-12-09) the Resource bar tray on the Cooldown
                -- Manager's Buffs tab: a buff carried from its lists, let go
                -- on the tray, added and ticked where it counts now; the tray
                -- lit while carried; let go elsewhere, cancelled by the right
                -- button, or a click's release ignored. Over a medallion the
                -- wheel sets its segments, a right-click removes it. Six at
                -- most. A spellbook spell dropped on the ledger's last row.
                local tray = ns.cooldownTray
                local names = { [51530] = "Maelstrom Weapon", [324] = "Lightning Shield", [8042] = "Earth Shock",
                    [974] = "Earth Shield", [16166] = "Elemental Mastery", [30823] = "Shamanistic Rage",
                    [2645] = "Ghost Wolf" }
                C_Spell = setmetatable({ GetSpellName = function(id) return names[id] end }, { __index = cs })
                win.displayMode = "spells"
                tray.Place(win)
                print("options.cast tray on cooldowns", "shown=" .. tostring(tray.box:IsShown()),
                    "height=" .. tray.Height(win))
                win.displayMode = "auras"
                win:Show()
                tray.Place(win)
                local pt = tray.box.points.TOPLEFT
                print("options.cast tray on buffs, undressed", "shown=" .. tostring(tray.box:IsShown()),
                    "height=" .. tray.Height(win), "hung=" .. tostring(pt and pt[2]) .. "," .. tostring(pt and pt[4]))
                local cw, dressed = ns.cooldownWindow.frame, ns.db.cdmWindow
                ns.cooldownWindow.frame, ns.db.cdmWindow = win, true
                tray.Place(win)
                local bl = tray.box.points.BOTTOMLEFT
                print("options.cast tray on buffs, dressed", "height=" .. tray.Height(win),
                    "over the foot=" .. tostring(bl and bl[2]) .. "," .. tostring(bl and bl[4]))
                ns.cooldownWindow.frame, ns.db.cdmWindow = cw, dressed
                local mio, over = MouseIsOver, false
                MouseIsOver = function(w) return over and w == tray.box end
                local function tr(tag)
                    local o = {}
                    for _, e in ipairs(ns.StackOwns()) do
                        local t = MedalUICharDB.stackBuffs[e.id] or {}
                        o[#o + 1] = e.name .. "/" .. e.max .. "=" .. tostring(t[1]) .. "/" .. tostring(t[2])
                    end
                    local slots = 0
                    for _, s in ipairs({ tray.box:GetChildren() }) do
                        if s.id and s:IsShown() then slots = slots + 1 end
                    end
                    print("options.cast tray " .. tag, table.concat(o, " "), "slots=" .. slots,
                        "plus=" .. tostring(tray.box.plus:IsShown()), "hint=" .. tostring(tray.box.hint.text),
                        "ring=" .. (tray.box.plus.ring.vertex and string.format("%.2f,%.2f,%.2f",
                            unpack(tray.box.plus.ring.vertex, 1, 3)) or "-"))
                end
                local carried = {}
                function carried:GetCooldownID() return 7 end
                function carried:GetSpellID() return 51530 end
                tr("empty")
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                tr("carried")
                ns.CdmRelease("LeftButton")
                tr("let go elsewhere")
                over = true
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                ns.CdmRelease("RightButton")
                tr("over it, right button")
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                ns.CdmRelease("LeftButton")
                tr("over it, let go")
                function carried:GetSpellID() return 324 end
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried, "LeftButton")
                ns.CdmRelease("LeftButton")
                tr("picked by a click, its release")
                ns.CdmRelease("LeftButton")
                tr("then let go")
                function carried:GetSpellID() return 51530 end
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                ns.CdmRelease("LeftButton")
                tr("the same again")
                ledger("two added on the tray")
                local first
                for _, s in ipairs({ tray.box:GetChildren() }) do
                    if s.id == "own:Maelstrom Weapon" then first = s end
                end
                first.scripts.OnMouseWheel(first, 1)
                first.scripts.OnMouseWheel(first, 1)
                first.scripts.OnMouseWheel(first, -1)
                tr("wheel up, up, down")
                for _, id in ipairs({ 974, 16166, 30823, 2645 }) do
                    function carried:GetSpellID() return id end
                    EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                    ns.CdmRelease("LeftButton")
                end
                tr("four more: six, full")
                function carried:GetSpellID() return 8042 end
                EventRegistry:TriggerEvent("CooldownViewerSettings.BeginOrderChange", carried)
                ns.CdmRelease("LeftButton")
                tr("a seventh, full")
                first.scripts.OnClick(first, "RightButton")
                tr("first right-clicked")
                MouseIsOver = mio
                local add = lc.rows[#lc.rows]
                local gci = GetCursorInfo
                GetCursorInfo = function() return "spell", 12, "spell", 8042 end
                add.scripts.OnReceiveDrag(add)
                tr("from the spellbook")
                GetCursorInfo = function() return "item", 6948 end
                add.scripts.OnReceiveDrag(add)
                tr("an item")
                GetCursorInfo, C_Spell = gci, cs
                win:Hide()
                ns.SetOption("barStackCustom", {})
                for id in pairs(MedalUICharDB.stackBuffs) do
                    if ns.IsStackOwn(id) then MedalUICharDB.stackBuffs[id] = nil end
                end
                C_Secrets, C_CooldownViewer, _G.BuffIconCooldownViewer, _G.CooldownViewerSettings = sec, cv, viewer, settings
                for _, e in ipairs(ns.RESOURCE_STACKS) do e.cdm = nil end
            end)()
            ns.SetOption("barStackCustom", wasOwn)
            MedalUICharDB.stackBuffs = wasChar
            ns.SetOption("barStackBuffs", wasPicks)
        end)()
        local was = ns.db.actionBar
        for _, on in ipairs({ false, true }) do
            ns.db.actionBar = on
            ns.OpenOptions("console/cast")
            local g = {}
            for _, c in ipairs(ns.optionPages["console/cast"].controls) do
                if c.spec and c.spec.key then
                    local hit = c.spec.kind == "choice" and c.button or c.less or c.box
                        or c.rows and c.rows[1] and (c.rows[1].cells[1] or c.rows[1].fix) or c
                    g[#g + 1] = c.spec.key .. "=" .. (hit:IsEnabled() and "live" or "grey")
                end
            end
            print("options.cast actionBar=" .. tostring(on), table.concat(g, " "))
        end
        ns.db.actionBar = was
    end
    -- (2026-12-05, the user's pick A of /workspace/strips-page-sheet.png)
    -- Interface > Corner strips: each drawer's elements in order, the
    -- first's up and the last's down greyed; one moved, one sent across,
    -- one off, one added back; a drawer off greys its list
    do
        ns.OpenOptions("strips")
        local f = ns.optionPages["strips"]
        local orders = {}
        for _, c in ipairs(f.controls) do
            if c.spec and c.spec.kind == "order" then table.insert(orders, c) end
        end
        local function show(tag)
            for _, o in ipairs(orders) do
                local rows = {}
                for _, r in ipairs(o.rows) do
                    if r.shown ~= false then
                        table.insert(rows, r.label.text .. (r.up:IsEnabled() and "" or " ^-")
                            .. (r.down:IsEnabled() and "" or " v-") .. (r.off:IsEnabled() and "" or " grey"))
                    end
                end
                local adds = {}
                for _, c in ipairs(o.add.spec.list()) do table.insert(adds, c[2]) end
                print("options.strips " .. tag, o.spec.side, "h=" .. tostring(o.h), table.concat(rows, " | "),
                    "add=" .. (o.add.shown ~= false and o.add.button.value.text .. " [" .. table.concat(adds, ", ")
                        .. "]" or "none"), "empty=" .. tostring(o.none.shown), string.format("alpha=%.2f", o.alpha or 1))
            end
        end
        local function click(b) b.scripts.OnClick(b) end
        show("default")
        click(orders[1].rows[1].down)
        show("ammo down")
        click(orders[1].rows[1].across)
        show("durability across")
        click(orders[2].rows[1].off)
        show("secondary off")
        orders[1].add.spec.set("food")
        show("food added")
        for _ = 1, 3 do click(orders[1].rows[1].off) end
        show("the left emptied")
        ns.SetOption("stripDrawerLeft", false)
        show("left drawer off")
        ns.SetOption("stripDrawerLeft", true)
        ns.SetOption("stripCells", false)
        show("default again")
    end
    -- (2026-11-30, the user's) Shared > Sound Effects: each option, its
    -- value, greyed or not; Play it plays the skill up's sound on its channel
    do
        ns.OpenOptions("shared/sounds")
        local f = ns.optionPages["shared/sounds"]
        local play
        local function rows(tag)
            local out = {}
            for _, c in ipairs(f.controls) do
                local spec = c.spec
                if spec and c.shown ~= false then
                    local hit = spec.kind == "choice" and c.button or c.less or c.box or c
                    out[#out + 1] = tostring(spec.label) .. (spec.key and ("=" .. tostring(ns.db[spec.key])) or "")
                        .. (hit:IsEnabled() and "" or "(grey)")
                    if spec.kind == "button" and not play then play = c end     -- (the first: the skill up's)
                end
            end
            print(tag, table.concat(out, " | "))
        end
        rows("options.sounds")
        -- the skill up's sound off: its channel greyed
        ns.SetOption("skillUpSound", false)
        rows("options.sounds skill up off")
        ns.SetOption("skillUpSound", true)
        local heard, real = {}, PlaySoundFile
        PlaySoundFile = function(path, ch) heard[#heard + 1] = tostring(path):match("([^\\/]+)$") .. ":" .. tostring(ch) end
        ns.SetOption("skillUpSoundChannel", "SFX")
        if play then play.scripts.OnClick(play, "LeftButton") end
        ns.SetOption("skillUpSoundChannel", "Master")
        PlaySoundFile = real
        print("options.sounds play", play and "button" or "no button", table.concat(heard, ","))
        -- (2026-11-30, the user's) a sound's list: MedalUI's own, then those
        -- shared by LibSharedMedia (asked as it opens, its "None" left out);
        -- the one picked kept and heard; a shared one whose addon is gone
        -- listed as not loaded, the default played meanwhile
        local stub = LibStub
        local shared = { names = { "None", "Raid Warning", "Bell Toll" } }
        function shared:List() return self.names end
        function shared:Fetch(_, name)
            return name ~= "Missing" and "Sound\\Shared\\" .. name:gsub(" ", "") .. ".ogg" or nil
        end
        LibStub = function(major) if major == "LibSharedMedia-3.0" then return shared end end
        local choice = ns.optionControls.skillUpSoundFile
        local function list(tag)
            choice.button.scripts.OnClick(choice.button)
            local out = {}
            for _, row in ipairs(MedalUIOptionsMenu.rows) do
                if row.shown then out[#out + 1] = (row.mark.shown and "*" or "") .. row.text.text end
            end
            print(tag, table.concat(out, " | "))
        end
        local function pick(value)
            for _, row in ipairs(MedalUIOptionsMenu.rows) do
                if row.shown and row.value == value then row.scripts.OnClick(row) end
            end
        end
        PlaySoundFile = function(path, ch) heard[#heard + 1] = tostring(path):match("([^\\/]+)$") .. ":" .. tostring(ch) end
        heard = {}
        list("options.sounds list")
        pick("lsm:Bell Toll")
        print("options.sounds picked shared", tostring(ns.db.skillUpSoundFile), "heard=" .. table.concat(heard, ","))
        heard = {}
        list("options.sounds list again")
        pick("skill-up-harp")
        print("options.sounds picked own", tostring(ns.db.skillUpSoundFile), "heard=" .. table.concat(heard, ","))
        -- the shared one chosen, its addon gone
        ns.SetOption("skillUpSoundFile", "lsm:Bell Toll")
        LibStub = stub
        heard = {}
        list("options.sounds list gone")
        choice.button.scripts.OnClick(choice.button)
        ns.PlaySound("skillUp")
        print("options.sounds gone plays", "heard=" .. table.concat(heard, ","))
        -- a choice unknown (a setting from a later version): the default
        ns.SetOption("skillUpSoundFile", "skill-up-nothing")
        heard = {}
        ns.PlaySound("skillUp")
        print("options.sounds unknown plays", "heard=" .. table.concat(heard, ","))
        -- the Roll window's two, each its own choice on the Roll window's channel
        ns.SetOption("skillUpSoundFile", "skill-up")
        ns.SetOption("rollsSoundOpenFile", "rolls-horn")
        ns.SetOption("rollsSoundLateFile", "rolls-pulse")
        ns.SetOption("rollsSoundChannel", "Dialog")
        heard = {}
        ns.PlaySound("rollsOpen")
        ns.PlaySound("rollsTick")
        print("options.sounds rolls", "heard=" .. table.concat(heard, ","))
        ns.SetOption("rollsSoundOpenFile", "rolls-drop")
        ns.SetOption("rollsSoundLateFile", "rolls-tick")
        ns.SetOption("rollsSoundChannel", "Master")
        PlaySoundFile = real
    end
    -- (2026-11-25, mockup C) a section folds to its heading, kept; a chip
    -- opens it for a look and scrolls to it; a search shows it open, and it
    -- is folded again after
    do
        ns.OpenOptions("shared/visibility")
        local f = ns.optionPages["shared/visibility"]
        local sec
        for _, x in ipairs(f.sections) do
            if not sec and x.shown ~= false and x.foldKey and #x.rows > 1 then sec = x end
        end
        local open = sec.h
        sec.foldButton.scripts.OnClick(sec.foldButton)
        local rows = 0
        for _, r in ipairs(sec.rows) do if r.control.shown ~= false then rows = rows + 1 end end
        print("options.fold", sec.title.text, "open h=" .. open, "folded h=" .. sec.h, "rows shown=" .. rows,
            "sum=" .. tostring(sec.sum.text), "caret=" .. string.format("%.2f", sec.caret.rotation or 0),
            "open kept=" .. tostring(ns.db.optionsOpen and ns.db.optionsOpen[sec.foldKey]))
        local chip, names = nil, {}
        for _, b in ipairs(f.chips or {}) do
            if b.shown ~= false then table.insert(names, b.text.text) end
            if b.section == sec then chip = b end
        end
        local lit = "-"
        for _, b in ipairs(f.chips or {}) do
            if b.shown ~= false and b.gem.shown ~= false then lit = b.text.text end
        end
        print("options.chips", "shown=" .. table.concat(names, " "), "head=" .. f.head.h,
            "rail=" .. tostring(f.head.indexOn == true), "lit=" .. lit,
            "rest=" .. tostring(f.head.rest and f.head.rest.shown ~= false and f.head.rest.text.text),
            "tab=" .. (f.tabs and f.tabs[1].text.text or f.head.only and ("only " .. f.head.only.text.text) or "-"))
        -- (2026-12-09, pick 1a) the index a timeline: each node past (a
        -- gold dot), lit (the jewel) or ahead (a ring); the line gold to
        -- the lit node, faint past it; the held tab in its cartouche
        local function timeline(label)
            local h, o = f.head, {}
            for _, b in ipairs(f.chips or {}) do
                if b.shown ~= false then
                    local k = b.gem.shown ~= false and "lit" or b.hole.shown ~= false and "ahead" or "past"
                    table.insert(o, b.text.text .. ":" .. k .. "@" .. b.nodeX)
                end
            end
            local function span(t)
                if t.shown == false then return "-" end
                return t.points.LEFT[3] .. ".." .. t.points.RIGHT[3]
            end
            local held = f.tabs and f.tabs[1] or h.only
            print("options.timeline " .. label, table.concat(o, " "), "gold=" .. span(h.lineOn),
                "faint=" .. span(h.lineOff), "fade=" .. tostring(h.lineFade.shown ~= false),
                "step=" .. tostring(h.stepShade.shown ~= false),
                "cartouche=" .. tostring(held and held.foot.shown ~= false) .. "/" .. #(held and held.sides or {}))
        end
        timeline("top")
        local realScroll = MedalUIOptions.scroll.GetVerticalScroll
        do
            local third = f.chips and f.chips[3]
            local sc = third and third.section and third.section.top
            local sf = MedalUIOptions.scroll
            if sc and sf then
                sf.GetVerticalScroll = function() return sc end
                ns.LightChips()
                timeline("third")
                sf.GetVerticalScroll = realScroll
                ns.LightChips()
                -- (2026-12-09, the user's screenshot) at the top, a lower
                -- section opened: it is lit, not the first; shut, the first
                local fourth = f.chips[4] and f.chips[4].section
                if fourth then
                    -- (a window's view: the stub's scroll has no height of its own)
                    local realHeight = sf.GetHeight
                    sf.GetVerticalScroll = function() return 0 end
                    sf.GetHeight = function() return 800 end
                    local was = fourth.folded
                    ns.OptionsFold(fourth, false)
                    timeline("fourth opened")
                    ns.OptionsFold(fourth, true)
                    timeline("fourth shut")
                    -- opened, then scrolled past: the scroll's again
                    ns.OptionsFold(fourth, false)
                    sf.GetVerticalScroll = function() return fourth.top + 200 end
                    ns.LightChips()
                    timeline("fourth scrolled past")
                    ns.OptionsFold(fourth, true)
                    if not was then ns.OptionsFold(fourth, false) end
                    sf.GetVerticalScroll, sf.GetHeight = realScroll, realHeight
                    ns.LightChips()
                end
            else
                print("options.timeline third", "scroll=" .. tostring(sf ~= nil), "top=" .. tostring(sc))
            end
        end
        -- the names past the strip's right: a "+N" opens a list of them on
        -- the iron menu; a pick opens its section (a narrow head, so some
        -- are past it)
        local realW = f.head.GetWidth
        f.head.GetWidth = function() return 380 end
        ns.OpenOptions(f.path)
        if f.head.rest and f.head.rest.shown ~= false then
            f.head.rest.scripts.OnClick(f.head.rest)
            local frame = _G.MedalUIOptionsIndexMenu
            local menu, picks = frame and frame.menu, {}
            for _, r in ipairs(menu and menu.rows or {}) do
                if r.shown ~= false then table.insert(picks, r.word.text) end
            end
            print("options.chips rest menu", "rest=" .. f.head.rest.text.text, "open=" .. tostring(menu and menu.IsOpen()),
                "title=" .. tostring(frame and frame.title.text))
            local last = menu.rows[#picks]
            last.scripts.OnClick(last, "LeftButton")
            local want = f.head.rest.secs[#f.head.rest.secs]
            print("options.chips rest", "list=" .. table.concat(picks, ","), "picked=" .. want.chipName,
                "open=" .. tostring(menu.IsOpen()), "peek=" .. tostring(want.peek or not want.folded),
                "focus=" .. tostring(f.focus == want))
        else
            print("options.chips rest", "NOT SHOWN")
        end
        f.head.GetWidth = realW
        ns.OpenOptions(f.path)
        chip.scripts.OnClick(chip)
        print("options.chip click", chip.text.text, "peek=" .. tostring(sec.peek), "h=" .. sec.h,
            "scroll=" .. win.scroll:GetVerticalScroll(), "top=" .. tostring(sec.top),
            "open kept=" .. tostring(ns.db.optionsOpen[sec.foldKey]))
        ns.OpenOptions("general")
        ns.OpenOptions("shared/visibility")
        print("options.fold kept", "h=" .. sec.h, "peek=" .. tostring(sec.peek))
        local label = sec.rows[#sec.rows].control.spec.label
        ns.SearchOptions(label)
        print("options.fold search", label, "lent=" .. tostring(sec:GetParent() == win.finds), "h=" .. sec.h)
        ns.SearchOptions("")
        ns.OpenOptions("shared/visibility")
        print("options.fold after search", "h=" .. sec.h, "home=" .. tostring(sec:GetParent() == f))
        ns.OptionsFold(sec, false)
        print("options.fold open again", "h=" .. sec.h, "open kept=" .. tostring(ns.db.optionsOpen[sec.foldKey]))
        -- a page of one or two sections has no chips
        ns.OpenOptions("shared/minimap")
        local mf = ns.optionPages["shared/minimap"]
        local n = 0
        for _, b in ipairs(mf.chips or {}) do if b.shown ~= false then n = n + 1 end end
        print("options.chips minimap", "sections=" .. #mf.sections, "chips=" .. n, "head=" .. mf.head.h,
            "rail=" .. tostring(mf.head.indexOn == true))
        -- a page of no sheets: one tab, its name, lit
        ns.OpenOptions("console/paging")
        local pf = ns.optionPages["console/paging"]
        print("options.tab only", pf.head.only and pf.head.only.text.text, "lit=" .. tostring(pf.head.only.foot.shown),
            "tabs=" .. tostring(pf.tabs ~= nil))
    end
    -- a card's switch off greys its card's rows, not the others; the footer
    -- asks for a reload
    page.settings.bags:Set(false)
    dump("windows")
    print("  footer", win.footProfile.text, "reload=" .. tostring(win.footReload.shown))
    page.settings.bags:Set(true)
    print("  bags back", "reload=" .. tostring(win.footReload.shown))
    -- Cooldowns: a viewer's tab; an arch greys the bar's rows, and the
    -- bar's the arch's; the display off greys the whole tab
    dump("cooldowns/essential")
    ns.SetOption("cdmELayout", "arch")
    dump("cooldowns/essential")
    ns.SetOption("cdmELayout", "bar")
    ns.SetOption("cdmDisplay", false)
    dump("cooldowns/buffs")
    ns.SetOption("cdmDisplay", true)
    -- every dropdown as wide as its longest choice (by the 7px a character
    -- above), else its value one line ending in "..."; never wrapped
    ;(function()
        local short, wraps, stacked, n = {}, {}, {}, 0
        for path, f in pairs(ns.optionPages) do
            for _, c in ipairs(f.controls or {}) do
                if c.spec and c.spec.kind == "choice" and c.button and not c.picker then
                    n = n + 1
                    local long = 0
                    for _, ch in ipairs(c.spec.choices or {}) do long = math.max(long, #ch[2] * 7) end
                    local w = c.stacked and c.w or c.button.w
                    if long + 32 > w then
                        table.insert(short, path .. ":" .. c.spec.key .. " " .. w .. "<" .. (long + 32))
                    end
                    if c.stacked then table.insert(stacked, path .. ":" .. c.spec.key .. " h" .. c.h) end
                    if c.button.value.wrap ~= false then table.insert(wraps, c.spec.key) end
                end
            end
        end
        table.sort(short)
        table.sort(wraps)
        table.sort(stacked)
        print("options.choices fit", n .. " dropdowns", "short=" .. (#short > 0 and table.concat(short, " ") or "none"),
            "wrap=" .. (#wraps > 0 and table.concat(wraps, " ") or "none"),
            "stacked=" .. (#stacked > 0 and table.concat(stacked, " ") or "none"))
    end)()
    -- Paging: its own page, indented under Action Bars in the sidebar, its
    -- crumb through Action Bars; greyed while the action bar is off
    ns.OpenOptions("console/paging")
    local subs = {}
    for _, r in ipairs(win.tree.rows) do
        if r.shown ~= false then table.insert(subs, r.text.text .. "@" .. r.text.points.LEFT[3]) end
    end
    print("options.paging sidebar", table.concat(subs, " "))
    -- (2026-12-09) the elbow a groove in the iron: its lip and stud gold
    -- while Paging is shown, plain once another page is; the key starting
    -- past the groove's turn, not over it
    local function elbow(label)
        for _, r in ipairs(win.tree.rows) do
            if r.elbow then
                local lip, stud = r.elbow[1].lip.color, r.elbow.stud.vertex
                print("options.paging elbow " .. label,
                    "lip=" .. string.format("%.2f", lip[4]), "stud=" .. string.format("%.2f", stud[4]),
                    "key@" .. r.lit.points.TOPLEFT[3], "turn@" .. r.elbow[1].cut.points.TOPLEFT[3],
                    "pit@" .. r.elbow.pit.points.CENTER[3])
            end
        end
    end
    elbow("shown")
    ns.OpenOptions("console/general")
    elbow("away")
    ns.OpenOptions("console/paging")
    local function greyed(label)
        local o = {}
        for _, c in ipairs(ns.optionPages["console/paging"].controls) do
            local hit = c.spec.kind == "choice" and c.button or c
            table.insert(o, (c.spec.key or c.spec.label) .. "=" .. (hit:IsEnabled() and "live" or "grey"))
        end
        print("options.paging " .. label, table.concat(o, " "))
    end
    page.settings.actionBar:Set(false)
    greyed("bar off")
    page.settings.actionBar:Set(true)
    greyed("bar on")
    -- the grid's switches: only while its Pages is Forms, stealth, flying
    local function gridSwitches(label)
        local o = {}
        for _, c in ipairs(ns.optionPages["console/paging"].controls) do
            if tostring(c.spec.key):match("^gridPage%u") then
                table.insert(o, c.spec.label:gsub("\194\183", "-") .. "=" .. (c:IsShown() and "shown" or "hidden"))
            end
        end
        print("options.paging grid " .. label, table.concat(o, ", "))
    end
    gridSwitches("default")
    ns.SetOption("gridPaging", "page9")
    gridSwitches("page9")
    ns.SetOption("gridPaging", "default")
    gridSwitches("default again")
    -- the conditional they make: one off leaves the grid on page 7 there
    local function gridCond(label) print("options.paging grid conditional " .. label, ns.PagingConditional("gridPaging")) end
    gridCond("all on")
    ns.SetOption("gridPageStealth", false)
    gridCond("stealth off")
    ns.SetOption("gridPageFlying", false)
    ns.SetOption("gridPageForm1", false)
    gridCond("flying, first form off too")
    print("options.paging grid custom starts", ns.PagingStart("gridPaging"))
    for _, k in ipairs({ "gridPageStealth", "gridPageFlying", "gridPageForm1" }) do ns.SetOption(k, true) end
    gridCond("all on again")
    -- paging is the class's (per profile): another class keeps its own, and
    -- starts from what the profile held
    ;(function()
        local profile = ns.db.consoleProfile
        MedalUIDB.profiles[profile].row2Paging = "page4"     -- as kept before paging moved
        ns.SetOption("gridPageStealth", false)
        ns.SetOption("row3Paging", "page2")
        local mine = { stealth = ns.db.gridPageStealth, row3 = ns.db.row3Paging, row2 = ns.db.row2Paging }
        classOf.player = "ROGUE"
        local rogue = { stealth = ns.db.gridPageStealth, row3 = ns.db.row3Paging, row2 = ns.db.row2Paging }
        classOf.player = nil
        print("options.paging per class", "mine=" .. tostring(mine.stealth) .. "/" .. mine.row3 .. "/" .. mine.row2,
            "rogue=" .. tostring(rogue.stealth) .. "/" .. rogue.row3 .. "/" .. rogue.row2,
            "kept in=" .. tostring(MedalUIDB.classes and MedalUIDB.classes[(select(2, UnitClass("player")))]
                and MedalUIDB.classes[(select(2, UnitClass("player")))][profile].gridPageStealth))
        ns.SetOption("gridPageStealth", true)
        ns.SetOption("row3Paging", "default")
        MedalUIDB.profiles[profile].row2Paging = nil
    end)()
    -- Settings > Shared: one value for an option many frames have, which a
    -- frame's own choice overrides (marked Own on its page, a gold corner
    -- in the grid); the frames following it hear its change
    ;(function()
        -- each family starts where its frames did: nothing changes for a
        -- player until the shared value is set
        -- (but a loose family's: its pieces start apart, each as it was)
        local off = {}
        for shared, keys in pairs(ns.SHARED) do
            for _, k in ipairs(keys) do
                if ns.OptionDefault(k) ~= ns.OptionDefault(shared) and not ns.SHARED_LOOSE[shared] then
                    table.insert(off, k)
                end
            end
        end
        table.sort(off)
        print("shared defaults differ", #off == 0 and "none" or table.concat(off, ","))
        local heard = {}
        for _, k in ipairs({ "raidDebuffs", "arenaMine", "auraDebuffs", "bossMine" }) do
            ns.OnSetting(k, function(v) table.insert(heard, k .. "=" .. tostring(v)) end)
        end
        local function state(tag)
            local o = {}
            for _, k in ipairs({ "auraDebuffs", "raidDebuffs", "bossMine", "arenaMine" }) do
                table.insert(o, k .. "=" .. tostring(ns.db[k]) .. (ns.OptionOwn(k) and " own" or ""))
            end
            print("shared " .. tag, "all=" .. tostring(ns.db.sharedDebuffs), table.concat(o, " "),
                "heard=" .. table.concat(heard, ","))
            for i = #heard, 1, -1 do heard[i] = nil end
        end
        state("start")
        ns.SetOption("sharedDebuffs", false)
        state("all off")
        ns.SetOption("raidDebuffs", true)
        state("raid its own")
        ns.SetOption("sharedDebuffs", true)
        ns.SetOption("sharedDebuffs", false)
        state("all on and off again")
        -- the raid's page: its Own mark, and the mark's click following Shared again
        local function own(path, key)
            ns.OpenOptions(path)
            for _, c in ipairs(ns.optionPages[page.opened].controls) do
                if c.spec.label == ns.L["Own"] and c:GetParent().spec.key == key then return c end
            end
        end
        local mark = own("units/raid", "raidDebuffs")
        print("shared own mark", "raid=" .. tostring(mark and mark.shown),
            "party's=" .. tostring(own("units/party", "partyDebuffs").shown))
        mark = own("units/raid", "raidDebuffs")
        mark.scripts.OnClick(mark)
        ns.RefreshOptions()
        state("own clicked")
        print("shared own mark after", "raid=" .. tostring(mark.shown))
        -- the grid: a box sets its frame's own; All moves the rest, not it
        ns.OpenOptions("shared/auras")
        local grid
        for _, c in ipairs(ns.optionPages[page.opened].controls) do
            if c.spec.kind == "grid" and c.spec.label == ns.L["Auras"] then grid = c end
        end
        local function row(label)
            for i, r in ipairs(grid.spec.rows) do
                if r.label == ns.L[label] then
                    local cells = {}
                    for j in ipairs(grid.spec.cols) do
                        local cell = grid.cells[i][j]
                        cells[j] = not cell and "-" or ((cell.tick.shown and "x" or "o") .. (cell.corner.shown and "*" or ""))
                    end
                    return label .. "=" .. table.concat(cells), grid.cells[i]
                end
            end
        end
        local _, cells = row("Debuffs")
        print("shared grid keys", (function()
            local o = {}
            for j, cell in pairs(cells) do o[j] = grid.spec.cols[j].label .. ":" .. cell.spec.key end
            return table.concat(o, " ")
        end)())
        cells[#grid.spec.cols].scripts.OnClick(cells[#grid.spec.cols])
        ns.RefreshOptions()
        state("grid arena on")
        print("shared grid", (row("Debuffs")))
        cells[1].scripts.OnClick(cells[1])
        ns.RefreshOptions()
        state("grid all on")
        print("shared grid", (row("Debuffs")))
        -- the console's party is kept per profile: its own goes with it
        ns.SetOption("auraDebuffs", false)
        state("console its own")
        ns.SetOption("consoleProfile", "reticule")
        state("reticule profile")
        ns.SetOption("consoleProfile", "arena")
        state("arena profile")
        ns.SetOption("auraDebuffs", true)
        ns.SetOption("arenaMine", true)
        state("restored")
    end)()
    -- (2026-11-30) Shared > Auras, Look: a loose family. Each piece starts as
    -- it was drawn; All, once set, moves every piece without its own; the
    -- icons are drawn again as their piece's option changes
    ;(function()
        local b = ns.units.target
        local row, cc, boss = b.buffWidgets[1], b.ccWidget, b.bossDebuff
        local heard = {}
        for _, k in ipairs({ "lookRowEdge", "lookCCEdge", "lookBossEdge" }) do
            ns.OnSetting(k, function(v) table.insert(heard, k .. "=" .. tostring(v)) end)
        end
        local function icon(btn)
            local cd, t = btn.cooldown, btn.timer
            local p = t.points and next(t.points)
            return string.format("swipe=%s edge=%s reverse=%s timer=%s@%s size=%s", tostring(cd.swipeColor
                and cd.swipeColor[4]), tostring(cd.drawEdge), tostring(cd.reverse), tostring(t.shown ~= false),
                tostring(p), tostring(select(2, t:GetFont())))
        end
        local function state(tag)
            local o = {}
            for _, k in ipairs({ "lookRowEdge", "lookCCEdge", "lookBossEdge" }) do
                table.insert(o, k .. "=" .. tostring(ns.db[k]) .. (ns.OptionOwn(k) and " own" or ""))
            end
            print("look " .. tag, "all=" .. tostring(ns.db.lookEdge), table.concat(o, " "),
                "heard=" .. table.concat(heard, ","))
            for i = #heard, 1, -1 do heard[i] = nil end
        end
        print("look row", icon(row))
        print("look cc", icon(cc))
        print("look boss", icon(boss))
        state("start")
        ns.SetOption("lookEdge", false)
        state("all off")
        ns.SetOption("lookEdge", true)
        state("all on")
        ns.SetOption("lookRowEdge", false)
        state("rows their own")
        ns.SetOption("lookInvert", true)
        ns.SetOption("lookShade", 0.4)
        ns.SetOption("lookEdge", false)
        -- the countdown's place and size: each frame's, in the editor (a
        -- row's every icon by the row)
        local E, console = ns.editor, nil
        for _, fr in ipairs(E.FRAMES) do if fr.id == "unit" then console = fr end end
        E.Set(console, "cc", { tpos = "below", tsize = 14 })
        E.Set(console, "buffs", { tpos = "topleft", tcd = true })
        E.Set(console, "boss", { tcd = false })
        E.Apply(console)
        print("look row moved", icon(row), "its 2nd " .. icon(b.buffWidgets[2]))
        print("look cc moved", icon(cc))
        ns.SetOption("lookCCEdge", true)
        print("look cc its edge", icon(cc), "boss " .. icon(boss))
        -- (2026-12-01) the line sweep: no spiral, a bar filled by the time
        -- left (its top the line), the shade under it, over it inverted
        local function lineOf(btn)
            local bar, cd = btn.lineBar, btn.cooldown
            if not bar then return "no bar" end
            local f, g = bar.fill.vertex or {}, bar.gone.vertex or {}
            return string.format("bar=%s value=%s fill=%s gone=%s spiral=%s edge=%s", tostring(bar:IsShown()),
                tostring(bar.value and math.floor(bar.value * 100 + 0.5) / 100), tostring(f[4]), tostring(g[4]),
                tostring(cd.drawSwipe), tostring(cd.drawEdge))
        end
        ns.SetOption("lookCCSweep", "line")
        cc.cooldown:SetCooldown(GetTime() - 2, 10)
        cc:GetScript("OnUpdate")(cc, 0.2)
        print("look cc line", lineOf(cc))
        ns.SetOption("lookCCInvert", false)
        print("look cc line not inverted", lineOf(cc))
        cc.cooldown:Clear()
        print("look cc line cleared", lineOf(cc))
        ns.SetOption("lookCCSweep", "radial")
        print("look cc radial again", lineOf(cc), "boss " .. lineOf(boss))
        -- (2026-12-01, the user's error) a live icon's line: the client's bar
        -- (SetDurationBar), the spiral's child, its shown state never asked
        -- (secret in combat: asking it is an error)
        do
            local rowT, live = nil, nil
            for _, u in ipairs({ "player", "target" }) do
                local r = ns.units[u] and ns.units[u].buffWidgets
                local f = r and r.live and r.live.GetAuraGroupFrame and r.live:GetAuraGroupFrame("row", 1)
                if f and not live then rowT, live = r, f end
            end
            if live then
                local cd = live.cooldown
                local asked = 0
                cd.IsShown = function() asked = asked + 1 error("secret: IsShown") end
                local ok, err = pcall(ns.SetOption, "lookRowSweep", "line")
                local bar = live.lineBar
                print("look live line", "ok=" .. tostring(ok) .. (ok and "" or (" " .. tostring(err))),
                    "asked=" .. asked, "bound=" .. tostring(bar ~= nil and live.barEl == bar),
                    "parent=" .. tostring(bar and bar:GetParent() == cd), "shown=" .. tostring(bar and bar:IsShown()),
                    "spiral=" .. tostring(cd.drawSwipe), "timer over=" .. tostring(live.timer:GetParent() ~= cd))
                ns.SetOption("lookRowSweep", "radial")
                print("look live radial", "shown=" .. tostring(bar and bar:IsShown()), "spiral=" .. tostring(cd.drawSwipe))
                cd.IsShown = nil
            else
                print("look live line", "no live row")
            end
        end
        -- (2026-12-10, the user's) a group frame's icons sweep as its own
        -- tab says (partySweep...), horizontal by default; the target's
        -- keep the shared look's
        do
            local pc, tc = ns.units.party1.ccWidget, ns.units.target.ccWidget
            ns.SetOption("lookCCSweep", "radial")
            pc.cooldown:SetCooldown(GetTime() - 2, 10)
            pc:GetScript("OnUpdate")(pc, 0.2)
            print("sweep party default", "option=" .. tostring(ns.db.partySweep), "party " .. lineOf(pc),
                "target " .. lineOf(tc))
            ns.SetOption("partySweep", "radial")
            print("sweep party radial", "party " .. lineOf(pc), "target " .. lineOf(tc))
            ns.SetOption("partySweep", "line")
            pc.cooldown:Clear()
        end
        E.ResetPiece(console, "cc")
        E.ResetPiece(console, "buffs")
        E.ResetPiece(console, "boss")
        E.Apply(console)
        -- (the shared values unset, then each piece told: back to its own)
        for k in pairs(ns.SHARED_LOOSE) do MedalUIDB.global[k] = nil end
        for k in pairs(ns.SHARED_LOOSE) do
            for _, f in ipairs(ns.SHARED[k]) do
                MedalUIDB.global[f] = nil
                ns.SetOption(f, ns.db[f])
            end
        end
        print("look restored", icon(row), "cc " .. icon(cc))
    end)()
    -- the side panel off greys its page, each tab's own switch too
    page.settings.side:Set(false)
    dump("side")
    page.settings.side:Set(true)
    -- (2026-12-02, the user's) the global fade's Exclude: a list of the
    -- panel's tabs, several picked, the list open between clicks
    ;(function()
        ns.OpenOptions("side")
        local c = ns.optionControls.sideHideExclude
        local function list(tag)
            local out = {}
            for _, row in ipairs(MedalUIOptionsMenu.rows) do
                if row.shown then out[#out + 1] = (row.mark.shown and "*" or "") .. row.text.text end
            end
            c:Refresh(true)
            print(tag, table.concat(out, " | "), "open=" .. tostring(MedalUIOptionsMenu.shown),
                "shows=" .. c.button.value.text, "db=" .. (function()
                    local t, o = ns.db.sideHideExclude, {}
                    if type(t) ~= "table" then return tostring(t) end
                    for k in pairs(t) do o[#o + 1] = k end
                    table.sort(o)
                    return table.concat(o, ",")
                end)())
        end
        local function pick(value)
            for _, row in ipairs(MedalUIOptionsMenu.rows) do
                if row.shown and row.value == value then row.scripts.OnClick(row) end
            end
        end
        c.button.scripts.OnClick(c.button)
        list("side exclude list")
        pick("meter")
        pick("loot")
        list("side exclude meter, loot")
        pick("meter")
        pick("loot")
        list("side exclude none again")
        ns.UICloseMenu = nil
        ns.OptionsUI.CloseMenu()
    end)()
    -- (2026-11-23) the Quests page: the game's marker in the world, greyed
    -- with why while the game's reads nil (as Forever's since 21 November)
    page.settings.quests:Set(false)
    dump("quests")
    page.settings.quests:Set(true)
    do
        local seen = {}
        local function find(t)
            if type(t) ~= "table" or seen[t] then return end
            seen[t] = true
            if t.key == "questsNavigation" and t.tip then return t end
            for _, v in pairs(t) do
                local got = find(v)
                if got then return got end
            end
        end
        local spec = find(ns.OptionPages())
        print("quests navigation note", spec and spec.tip, "can=" .. tostring(spec and spec.can and spec.can()))
        -- the game's back (it reads): live, the tracker off or not
        harnessCVars.showInGameNavigation = "0"
        page.settings.quests:Set(false)
        dump("quests")
        page.settings.quests:Set(true)
        harnessCVars.showInGameNavigation = nil
    end
    -- a section's switch greys its rows: the console's Visibility
    page.settings.consoleFade:Set(true)
    dump("console/general")
    page.settings.consoleFade:Set(false)
    -- the chat box off greys the gossip card's switch and its rows with it
    page.settings.chat:Set(false)
    ns.OpenOptions("windows")
    for _, c in ipairs(ns.optionPages.windows.controls) do
        if c.spec.key == "npcWindows" or c.spec.key == "npcSpace" or c.spec.key == "bagsView" then
            local hit = c.button or c.box or c
            print("windows chat off", c.spec.key, hit:IsEnabled() and "live" or "grey")
        end
    end
    page.settings.chat:Set(true)
    ;(function()
        -- the sidebar: only the shown page's category open, its items and
        -- their dots; each folded one its count
        local function sidebar(label)
            local o = {}
            for _, h in ipairs(win.tree.heads) do
                local items = {}
                for _, r in ipairs(h.rows) do
                    if r.shown ~= false then
                        table.insert(items, (r.lit.shown and "*" or "") .. r.text.text
                            .. (r.dot and (r.dot.on and "(on)" or "(off)") or ""))
                    end
                end
                if h.single then
                    -- one page of its own name: the heading alone, lit while
                    -- its page shows, its dot beside it, no count
                    local dot = h.rows[1].dot
                    table.insert(o, (h.open and "*" or "") .. h.cat.name .. " (heading"
                        .. (dot and (dot.parent == h and (dot.on and ", on" or ", off") or ", dot lost") or "")
                        .. (h.pill.shown ~= false and ", pill" or "") .. ")"
                        .. (#items > 0 and (": " .. table.concat(items, ", ")) or ""))
                else
                    table.insert(o, h.cat.name .. (h.open and "" or ("+" .. h.sign.text)) .. ": "
                        .. table.concat(items, ", "))
                end
            end
            print("options.sidebar " .. label, ns.OptionsShown(), "height=" .. win.nav.scrollChild.h,
                table.concat(o, " | "))
        end
        ns.OpenOptions("windows#bags")
        sidebar("bags")
        -- (2026-12-12, the user's) each dot's tooltip says what it means:
        -- one on, one off, as each shows
        do
            local said, tip, last = {}, ns.Tip, nil
            ns.Tip = function(_, _, spec) last = spec end
            for _, h in ipairs(win.tree.heads) do
                for _, r in ipairs(h.rows) do
                    if r.dotHit and said[r.dot.on] == nil then
                        last = nil
                        r.dotHit.scripts.OnEnter(r.dotHit)
                        said[r.dot.on] = (r.text.text or "?") .. ": " .. tostring(last and last.title)
                            .. " / " .. tostring(last and last[1] and last[1][2])
                    end
                end
            end
            ns.Tip = tip
            print("options.sidebar dot tips", "on=" .. tostring(said[true]), "off=" .. tostring(said[false]))
        end
        -- the ledger: each heading's scope under its name, the hair above all
        -- but the first, the open category's rail down its pages
        do
            local o = {}
            for _, h in ipairs(win.tree.heads) do
                table.insert(o, h.text.text .. "[" .. (h.sub and h.sub.text or "-") .. "]"
                    .. (h.rule.shown ~= false and "~" or ""))
            end
            local rail = win.tree.rail
            print("options.sidebar ledger", "heads=" .. table.concat(o, ","), "font=" .. tostring(win.tree.heads[1].text.font
                and win.tree.heads[1].text.font[2]), "rail=" .. tostring(rail and rail.shown ~= false)
                .. ":" .. tostring(rail and rail.w))
        end
        local function head(name)
            for _, h in ipairs(win.tree.heads) do if h.cat.name == ns.L[name] then return h end end
        end
        -- a folded heading opens on its first item, then on the one last shown
        head("Unit frames").scripts.OnClick(head("Unit frames"))
        sidebar("unit frames clicked")
        ns.OpenOptions("units/raid")
        head("Console").scripts.OnClick(head("Console"))
        sidebar("console clicked")
        head("Unit frames").scripts.OnClick(head("Unit frames"))
        sidebar("unit frames again")
        -- the open one's heading does nothing
        head("Unit frames").scripts.OnClick(head("Unit frames"))
        print("options.sidebar open heading", ns.OptionsShown())
        -- one never shown opens on its first
        head("Extensions").scripts.OnClick(head("Extensions"))
        sidebar("extensions clicked")
        -- the Overhead's heading is its page: it opens it, lit, no row under
        head("Overhead").scripts.OnClick(head("Overhead"))
        sidebar("overhead clicked")
        page.settings.overhead:Set(false)
        sidebar("overhead off")
        page.settings.overhead:Set(true)
        -- Modules: a card a part, under its category
        ns.OpenOptions("modules")
        local mods = ns.optionPages.modules
        local function cards(label)
            local o = {}
            for _, c in ipairs(mods.cards) do
                table.insert(o, c.name.text .. (c.tag.shown ~= false and ("[" .. c.tag.text.text .. "]") or "")
                    .. (c.switch and ((c.switch.tick.shown and " on" or " off")
                        .. (c.switch:IsEnabled() and "" or " grey")) or "") .. ">" .. c.path
                    .. (c.content.group and ("#" .. c.content.group.id) or ""))
            end
            print("options.modules " .. label, table.concat(o, "; "))
        end
        local secs = {}
        for _, s in ipairs(mods.sections) do table.insert(secs, s.title.text .. " (" .. s.note.text .. ")") end
        print("options.modules sections", table.concat(secs, "; "))
        -- (2026-11-25) every category one under another, each folding to its
        -- heading; the chips over them
        local function shownSecs()
            local o = {}
            for _, s in ipairs(mods.sections) do
                if s.shown ~= false then
                    table.insert(o, s.cat .. "@" .. select(5, s:GetPoint(1)) .. "h" .. s.h)
                end
            end
            return table.concat(o, ",")
        end
        local chipNames = {}
        for _, b in ipairs(mods.chips or {}) do
            if b.shown ~= false then table.insert(chipNames, b.text.text) end
        end
        print("options.modules column", "tabs=" .. tostring(mods.tabs ~= nil), "shown=" .. shownSecs(),
            "chips=" .. table.concat(chipNames, " "))
        local interface
        for _, s in ipairs(mods.sections) do if s.cat == ns.L["Interface"] then interface = s end end
        ns.OptionsFold(interface, true)
        print("options.modules Interface folded", "shown=" .. shownSecs(),
            "open kept=" .. tostring(ns.db.optionsOpen and ns.db.optionsOpen[interface.foldKey]))
        ns.OptionsFold(interface, false)
        print("options.modules Interface open", "open kept=" .. tostring(ns.db.optionsOpen[interface.foldKey]))
        cards("all on")
        page.settings.side:Set(false)
        cards("side off")
        page.settings.side:Set(true)
        local function card(id)
            for _, c in ipairs(mods.cards) do if c.content.group and c.content.group.id == id then return c end end
        end
        local bags = card("bags")
        bags.switch.scripts.OnClick(bags.switch)
        print("options.modules bags switch", "bags=" .. tostring(ns.db.bags), "reload=" .. tostring(win.footReload.shown),
            "header=" .. tostring(ns.optionControls.bags.tick.shown))
        bags.switch.scripts.OnClick(bags.switch)
        -- a part's card opens its page at its card, outlined
        for _, id in ipairs({ "bags", "npc", "side/loot" }) do
            ns.OpenOptions("modules")
            local c = card(id)
            c.scripts.OnClick(c)
            print("options.modules card click", id, "opens=" .. tostring(ns.OptionsShown()),
                "scroll=" .. win.scroll:GetVerticalScroll(), "flash=" .. tostring(win.flash.shown) .. " on "
                .. tostring(win.flash.control and win.flash.control.title and win.flash.control.title.text))
        end
        -- /mdlui's words: each opens a page the window has
        local missing = {}
        for _, word in ipairs({ "bags", "bank", "character", "spellbook", "talents", "professions", "questlog",
            "lfg", "npc", "side", "meter", "loot", "auras", "quests", "tray", "chat", "windows", "paging", "bar" }) do
            SlashCmdList.MDLUI(word)
            local shown = ns.OptionsShown()
            local f = ns.optionPages[shown]
            table.insert(missing, word .. ">" .. tostring(shown) .. "@" .. win.scroll:GetVerticalScroll()
                .. (win.flash.shown and win.flash.control.title and ("(" .. win.flash.control.title.text .. ")") or ""))
            if not f then table.insert(missing, "NONE") end
        end
        print("options./mdlui words", table.concat(missing, " "))
        -- search: matches, where they are; choosing one opens its page at its
        -- section and outlines it; Esc gives the sidebar back
        -- search: what it found on the right, each section under where it
        -- is (lent: its options work there); a line opens the page at its
        -- section and outlines the match; Esc gives the page back
        ns.OpenOptions("windows")
        local function found(label)
            local o = {}
            for _, b in ipairs(win.finds.links) do
                if b.shown ~= false then table.insert(o, b.text.text) end
            end
            local lent = {}
            for _, s in ipairs(win.finds.lent) do
                local r = resolve(s)
                local top = resolve(win.finds)
                table.insert(lent, s.title.text .. string.format("@%d,%d", r[1] - top[1], r[2] - top[2]))
            end
            print("options.search " .. label, win.finds.head.crumb.text, "lines=" .. table.concat(o, "; "),
                "sections=" .. table.concat(lent, "; "), "shown=" .. tostring(win.finds.shown),
                "page=" .. tostring(ns.optionPages.windows.shown), "lit=" .. tostring(win.tree.rows[1].lit.shown))
        end
        -- the queries in the language under test (ruRU: also its case folding)
        local RU = { sweep = "затемнение", ["edit conditional"] = "Изменить Условие", bags = "сумк",
            ["fade when idle"] = "скрывать в покое", s = "з", fade = "исчезан",
            ["skill up"] = "росте навыка" }
        local search = ns.SearchOptions
        local function Search(q, ...) return search(argLocale == "ruRU" and RU[q] or q, ...) end
        -- (2026-11-30, the user's: Sound Effects found, but not in the
        -- sidebar) every page and tab not in the sidebar's categories: a new
        -- tab left out shows here
        do
            local listed, out = {}, {}
            for _, cat in ipairs(ns.OptionCategories()) do
                for _, item in ipairs(cat.items) do listed[item] = true end
            end
            for _, page in ipairs(ns.OptionPages()) do
                if page.tabs then
                    for _, t in ipairs(page.tabs) do
                        local path = page.id .. "/" .. t.id
                        if not listed[path] then out[#out + 1] = path end
                    end
                elseif not listed[page.id] then
                    out[#out + 1] = page.id
                end
            end
            print("options.unlisted", #out > 0 and table.concat(out, " ") or "none")
        end
        Search("skill up")
        found("skill up")
        Search("sweep")
        found("sweep")
        local sweep = ns.optionControls.cooldownSwipe
        local was = ns.db.cooldownSwipe
        sweep.scripts.OnClick(sweep)
        print("options.search toggled there", "cooldownSwipe " .. tostring(was) .. "->" .. tostring(ns.db.cooldownSwipe),
            "tick=" .. tostring(sweep.tick.shown))
        sweep.scripts.OnClick(sweep)
        Search("edit conditional")
        found("edit conditional")
        Search("bags")
        found("bags")
        Search("zzzq")
        found("none")
        -- a section's switch is found by its own name
        Search("fade when idle")
        found("switch")
        Search("s")
        print("options.search one letter", "shown=" .. tostring(win.finds.shown), ns.OptionsShown())
        -- (the second find: the first is Shared > Auras, Look's Sweep edge)
        Search("sweep", 2)
        local f = ns.optionPages[ns.OptionsShown()]
        print("options.search chosen", ns.OptionsShown(), "scroll=" .. win.scroll:GetVerticalScroll(),
            "flash=" .. tostring(win.flash.shown) .. " on " .. tostring(win.flash.control and win.flash.control.spec.label),
            "box=" .. tostring(win.search:GetText()), "finds=" .. tostring(win.finds.shown),
            "home=" .. tostring(sweep:GetParent() and sweep:GetParent():GetParent() == f))
        Search("fade")
        found("fade")
        win.search.scripts.OnEscapePressed(win.search)
        print("options.search cleared", ns.OptionsShown(), "finds=" .. tostring(win.finds.shown),
            "page=" .. tostring(ns.optionPages["console/bar"].shown), "lent=" .. #win.finds.lent)
        SlashCmdList.MDLUI("modules")
        print("options./mdlui modules", ns.OptionsShown())
        SlashCmdList.MDLUI("bar")
        print("options./mdlui bar", ns.OptionsShown())
        -- sheets: the one shown, by path; each page remembers its own
        local function sheet(p) return tostring((ns.optionPages[p] or {}).sheet) end
        Search("sweep", 2)
        print("options.sheet search chosen", ns.OptionsShown(), "sheet=" .. sheet("console/bar"))
        ns.OpenOptions("console/bar#visibility")
        local direct = sheet("console/bar")
        ns.OpenOptions("console/overhead#elements")
        ns.OpenOptions("console/bar")
        local kept = sheet("console/bar")
        ns.OpenOptions("console/bar#nope")
        print("options.sheet open", "#visibility=" .. direct, "overhead=" .. sheet("console/overhead"),
            "back=" .. kept, "#nope=" .. sheet("console/bar"), ns.OptionsShown())
        -- (2026-12-02, the user's) Immersion Mode's side panel: one section,
        -- a subsection each (General, Background, Global fade); the chat its own
        ;(function()
            local path
            for p in pairs(ns.optionPages) do if p:match("^shared") and p:match("visib") then path = p end end
            if not path then print("options.subsections", "no page") return end
            ns.OpenOptions(path)
            local page = ns.optionPages[path]
            for _, sec in ipairs(page.sections or {}) do
                if sec.title and (sec.title:GetText() == "Side panel" or sec.title:GetText() == "Chat") then
                    local out = {}
                    for _, r in ipairs(sec.rows) do
                        local sp = r.control.spec
                        out[#out + 1] = sp.kind == "sub" and ("[" .. sp.title .. "]")
                            or (sp.label or sp.key or "?")
                    end
                    sec:Summary()
                    print("options.subsections " .. path, sec.title:GetText(), "variant=" .. tostring(sec.variant),
                        "rows: " .. table.concat(out, " | "), "count=" .. tostring(sec.sum:GetText()),
                        "lift on a heading=" .. tostring(sec.rows[1].control.lift ~= nil))
                end
            end
        end)()
        -- a tab clicked: its sheet, its cards shown and the others' hidden
        local bar = ns.optionPages["console/bar"]
        for _, b in ipairs(bar.tabs) do
            if b.sheet == "look" then b.scripts.OnClick(b) end
        end
        local vis = {}
        for _, s in ipairs(bar.sections) do
            table.insert(vis, s.title.text .. (s.shown == false and "-" or "+"))
        end
        print("options.sheet tab", "sheet=" .. bar.sheet, table.concat(vis, " "))
        -- a segmented choice: its button writes the option, and lights
        local cd = ns.optionControls.cooldownText
        local was = ns.db.cooldownText
        -- (wider labels, as in Russian, make it a dropdown instead)
        if not cd.buttons then print("options.segment", "cooldownText a dropdown: its choices too wide") end
        for _, b in ipairs(cd.buttons or {}) do
            if b.value == "hide" then b.scripts.OnClick(b) end
        end
        local lit = {}
        for _, b in ipairs(cd.buttons or {}) do
            if b.chosen then table.insert(lit, b.value) end
        end
        print("options.segment", "cooldownText " .. tostring(was) .. "->" .. tostring(ns.db.cooldownText),
            "lit=" .. table.concat(lit, ","), "shows=" .. tostring(cd.Shown and cd:Shown()))
        ns.SetOption("cooldownText", was)
        -- a row its layout does not use: off the card, the rows under it moved up
        ns.OpenOptions("cooldowns/essential#position")
        local ess = ns.optionPages["cooldowns/essential"]
        local function rows(label)
            local o = {}
            for _, c in ipairs(ess.controls) do
                local k = c.spec and c.spec.key
                if k and k:match("^cdmE") and c:GetParent() and c:GetParent().title and c:GetParent().title.text == ns.L["Layout"] then
                    table.insert(o, k:gsub("^cdmE", "") .. (c.shown == false and "-" or ("@" .. c.points.TOPLEFT[4])))
                end
            end
            print("options.sheet hidden rows " .. label, "layout=" .. tostring(ns.db.cdmELayout), table.concat(o, " "))
        end
        local lay = ns.db.cdmELayout
        for _, b in ipairs(ns.optionControls.cdmELayout.buttons) do
            if b.value == "bar" then b.scripts.OnClick(b) end
        end
        rows("bar")
        for _, b in ipairs(ns.optionControls.cdmELayout.buttons) do
            if b.value == "arch" then b.scripts.OnClick(b) end
        end
        rows("arch")
        ns.SetOption("cdmELayout", lay)
        -- Party: one set of rows, the party frames', no Editing switch
        ns.OpenOptions("units/party#auras")
        local party = ns.optionPages["units/party"]
        local function keys(label)
            local o = {}
            for _, c in ipairs(party.controls) do
                local p, shown = c, true
                while p and p ~= party do
                    if p.shown == false then shown = false end
                    p = p.parent
                end
                if shown and c.spec and c.spec.key then table.insert(o, c.spec.key) end
            end
            print("options.party " .. label, "switch=" .. tostring(party.variantSeg ~= nil),
                "sheet=" .. tostring(party.sheet), "keys=" .. table.concat(o, ","))
        end
        keys("auras")
        for _, b in ipairs(party.tabs) do
            if b.sheet == "position" then b.scripts.OnClick(b) end
        end
        keys("position")
        -- the window's head: its name, the version, a close that goes red
        -- under the pointer; the head is the grip
        -- (iron: the plate, the band, the medallion; the cross a seated
        -- key, its highlight the key's own, its glyph lit under the pointer)
        local x = win.closeX
        local function tint(t) return t.vertex and string.format("%.2f", t.vertex[1]) or "-" end
        local rest = "glyph=" .. tint(x.glyph)
        x.scripts.OnEnter(x)
        local over = "glyph=" .. tint(x.glyph)
        x.scripts.OnLeave(x)
        print("options.head", win.title.text, win.version.text, "bar=" .. win.titleBox.h,
            "close=" .. x.w .. "x" .. x.h, "rest " .. rest, "over " .. over,
            "left " .. tint(x.glyph), "grip=" .. tostring(win.titleBox.scripts.OnDragStart ~= nil))
        local g = win.corner
        print("options.iron", "plate=" .. tostring(win.plate ~= nil), "band=" .. tostring(win.band ~= nil),
            "medal=" .. tostring(win.medal and win.medal.w), "seat=" .. tostring(x.ironSeat ~= nil),
            "key=" .. tostring(x.ironKey ~= nil and #x.ironKey), "lit=" .. tostring(x.ironLit ~= nil),
            "foot=" .. tostring(win.foot and win.foot.h), "pits=" .. tostring(g and g.pits and #g.pits),
            "keyed=" .. tostring(win.footButton.ironKey ~= nil),
            "side well=" .. tostring(win.side and win.side.sunk and win.side.sunk.ink ~= nil))
        -- (2026-12-09) the search page's header: the pages' raised plate
        -- (I.Cap: a lift and four edges), its shadow on the page
        local f = win.finds and win.finds.head
        print("options.plates", "search plaque=" .. tostring(f and f.lane and #f.lane),
            "lift=" .. string.format("%.3f", f.lane[1].color[4]), "drop=" .. tostring(f.drop ~= nil))
        -- the sidebar: an item lifts under the pointer, the lit one doesn't;
        -- a heading brightens
        ns.OpenOptions("console/bar")
        local items = {}
        for _, r in ipairs(win.tree.rows) do
            if r.path == "console/bar" then items.lit = r elseif r.path == "console/overhead" then items.other = r end
        end
        local C = ns.OptionsUI.colors
        local function col(fs) return fs.textColor and string.format("%.2f", fs.textColor[1]) or "-" end
        local function item(r)
            r.scripts.OnEnter(r)
            local on = "lift=" .. tostring(r.lift.shown) .. " text=" .. col(r.text)
            r.scripts.OnLeave(r)
            return on .. " / left lift=" .. tostring(r.lift.shown) .. " text=" .. col(r.text)
        end
        local folded
        for _, h in ipairs(win.tree.heads) do
            if not h.open and not folded then folded = h end
        end
        folded.scripts.OnEnter(folded)
        local head = folded.text.text .. " text=" .. col(folded.text) .. " lift=" .. tostring(folded.lift.shown)
            .. " pill=" .. tostring(folded.pill.shown)
            .. "(" .. folded.sign.text .. ")"
        folded.scripts.OnLeave(folded)
        print("options.sidebar hover", "other: " .. item(items.other), "lit: " .. item(items.lit),
            "heading: " .. head .. " / left text=" .. col(folded.text),
            "colours text=" .. string.format("%.2f", C.text[1]) .. " dim=" .. string.format("%.2f", C.dim[1]))
        -- (2026-12-09, the user's pick A of /workspace/dashboard-mockup-a.png)
        -- Overview > Dashboard: first in Overview; a sidebar row's
        -- right-click its menu (the page put in a tray, ticked, taken out);
        -- tiles opening a page or a window; trays new, renamed, moved,
        -- removed (asked first); a page gone and a window not here skipped;
        -- the Ko-fi copy box
        ;(function()
            local D = ns.Dashboard
            local s = D and D.section
            local win = _G.MedalUIOptions
            if not (s and win) then print("dashboard", "section=" .. tostring(s ~= nil)) return end
            local menu = D.Menu()
            local function rows()
                local o = {}
                for _, r in ipairs(menu.rows) do
                    if r.shown ~= false then
                        if r.item.rule then table.insert(o, "--") else
                            table.insert(o, (r.check.shown and "[x]" or "") .. tostring(r.word:GetText())) end
                    end
                end
                return table.concat(o, " / ")
            end
            local function pick(label)
                for _, r in ipairs(menu.rows) do
                    if r.shown ~= false and r.item.label == label then return r.scripts.OnClick(r, "LeftButton") end
                end
                print("dashboard pick", "NO ROW " .. label)
            end
            local function saved()
                local o = {}
                for _, t in ipairs(D.Trays()) do
                    local its = {}
                    for _, it in ipairs(t.items) do table.insert(its, it.path or ("win:" .. it.id)) end
                    table.insert(o, t.name .. "{" .. table.concat(its, ",") .. "}")
                end
                return (type(ns.db.dashboard) == "table" and "" or "(default) ") .. table.concat(o, " ")
            end
            local function drawn()
                local o = {}
                for _, t in ipairs(s.trays) do
                    if t.shown ~= false then
                        local its = {}
                        for _, b in ipairs(t.tiles) do
                            if b.shown ~= false then
                                local p = b.points.TOPLEFT
                                table.insert(its, tostring(b.name:GetText()) .. "<" .. tostring(b.crumb:GetText()) .. ">"
                                    .. "{" .. tostring(b.glyph) .. "}@"
                                    .. p[3] .. "," .. p[4])
                            end
                        end
                        table.insert(o, tostring(t.name:GetText()) .. "(" .. tostring(t.count:GetText()) .. ")"
                            .. (t.empty.shown ~= false and " empty" or "") .. "[" .. table.concat(its, " ") .. "]")
                    end
                end
                return table.concat(o, " ") .. " tall=" .. tostring(s.tall)
            end
            local first
            for _, c in ipairs(ns.OptionCategories()) do
                if c.name == ns.L["Overview"] then first = table.concat(c.items, ",") end
            end
            print("dashboard page", "overview=" .. tostring(first), "hero=" .. tostring(s.hero.title:GetText()),
                "logo=" .. tostring(s.hero.logo.texture), "kofi=" .. tostring(s.hero.kofi.word:GetText()), saved(), drawn())
            -- the rest from one empty tray
            ns.db.dashboard = { trays = { { name = ns.L["Favourites"], items = {} } } }
            D.Draw()
            -- a sidebar row right-clicked: its menu, the page shown unchanged
            ns.OpenOptions("units/party")
            local row
            for _, r in ipairs(win.tree.rows) do if r.path == "units/raid" then row = r end end
            row.scripts.OnClick(row, "RightButton")
            print("dashboard sidebar right", "menu=" .. tostring(menu.IsOpen()), "title=" .. tostring(menu.frame.title:GetText()),
                "rows=" .. rows(), "shown=" .. tostring(ns.OptionsShown()))
            pick(ns.L["Favourites"])
            print("dashboard add", "menu=" .. tostring(menu.IsOpen()), saved())
            row.scripts.OnClick(row, "RightButton")
            print("dashboard ticked", rows())
            pick(ns.L["Favourites"])
            print("dashboard taken out", saved())
            -- the Dashboard's own row: only Open
            for _, r in ipairs(win.tree.rows) do
                if r.path == "dashboard" then
                    r.scripts.OnClick(r, "RightButton")
                    print("dashboard own row", "rows=" .. rows())
                    menu.Close()
                end
            end
            row.scripts.OnClick(row, "LeftButton")
            print("dashboard sidebar left", "menu=" .. tostring(menu.IsOpen()), "shown=" .. tostring(ns.OptionsShown()))
            -- the trays filled: a page, a window, a page gone, a window not here
            D.Toggle(1, { kind = "page", path = "units/raid" })
            D.Toggle(1, { kind = "page", path = "console/bar" })
            local popups = {}
            local realShow = StaticPopup_Show
            StaticPopup_Show = function(which, a, _, data)
                table.insert(popups, which .. ":" .. tostring(a))
                return { which = which, data = data }
            end
            D.Ask = function(title, text, Done) table.insert(popups, "ask:" .. title .. ":" .. text) Done(text == "" and "Raid night" or "Raids") end
            D.NewTray("Raid night")
            local cant = { id = "nothere", name = "Not here", glyph = "help", can = function() return false end, open = function() end }
            table.insert(D.WINDOWS, cant)
            D.Toggle(2, { kind = "window", id = "editor" })
            D.Toggle(2, { kind = "page", path = "gonepage" })
            D.Toggle(2, { kind = "window", id = "nothere" })
            D.Toggle(2, { kind = "page", path = "chat" })
            print("dashboard trays", saved())
            print("dashboard drawn", drawn())
            -- "+ Add a window": only those this client has
            s.trays[2].add.scripts.OnClick(s.trays[2].add)
            print("dashboard windows menu", rows())
            menu.Close()
            -- tiles: a page opens it, a window runs, a right-click its menu
            local t1, t2 = s.trays[1], s.trays[2]
            t1.tiles[2].scripts.OnClick(t1.tiles[2], "LeftButton")
            print("dashboard tile page", "shown=" .. tostring(ns.OptionsShown()))
            -- (pick B) the struck glyph: worn at rest, gold under the pointer
            ns.OpenOptions("dashboard")
            do
                local tb = s.trays[1].tiles[1]
                local function face()
                    -- (2026-12-13) no glow behind it: the tile's gold edge
                    return string.format("%.2f", tb.face.vertex[1]) .. "/edge " .. tostring(tb.edge[1].shown ~= false)
                        .. " glow=" .. tostring(tb.glow ~= nil)
                end
                local rest = face()
                tb.scripts.OnEnter(tb)
                local over = face()
                tb.scripts.OnLeave(tb)
                print("dashboard struck", "glyph=" .. tostring(tb.face.texture), "rest=" .. rest, "over=" .. over,
                    "left=" .. face(), "lip=" .. tostring(tb.lip.texture == tb.face.texture),
                    "cut=" .. tostring(tb.cut.texture == tb.face.texture), "medal=" .. tostring(tb.medal ~= nil))
            end
            local realEditor, opened = ns.OpenEditor, 0
            ns.OpenEditor = function() opened = opened + 1 end
            t2.tiles[1].scripts.OnClick(t2.tiles[1], "LeftButton")
            ns.OpenEditor = realEditor
            print("dashboard tile window", "editor opened=" .. opened, "options shown=" .. tostring(win.shown))
            ns.OpenOptions("dashboard")
            t1 = s.trays[1]
            t1.tiles[1].scripts.OnClick(t1.tiles[1], "RightButton")
            print("dashboard tile menu", "title=" .. tostring(menu.frame.title:GetText()), rows())
            pick(ns.L["Move right"])
            print("dashboard moved right", saved())
            s.trays[1].tiles[2].scripts.OnClick(s.trays[1].tiles[2], "RightButton")
            pick(string.format(ns.L["Move to %s"], "Raid night"))
            print("dashboard moved to", saved())
            -- trays: renamed, moved, removed (empty at once; else asked)
            s.trays[2].head.scripts.OnClick(s.trays[2].head, "RightButton")
            print("dashboard tray menu", rows())
            pick(ns.L["Rename"])
            s.trays[2].head.scripts.OnClick(s.trays[2].head, "RightButton")
            pick(ns.L["Move up"])
            print("dashboard tray renamed+moved", saved(), "asked=" .. table.concat(popups, ","))
            s.trays[1].head.scripts.OnClick(s.trays[1].head, "RightButton")
            pick(ns.L["Remove tray"])
            local confirm = _G.MedalUIDashboardConfirm
            print("dashboard tray remove asks", "confirm=" .. tostring(confirm and confirm.shown ~= false and confirm:GetParent().shown),
                saved())
            local yes
            for _, k in ipairs({ confirm:GetChildren() }) do
                if k.word and k.word:GetText() == ns.L["Remove"] then yes = k end
            end
            yes.scripts.OnClick(yes)
            print("dashboard tray removed", saved(), drawn())
            D.NewTray("Empty one")
            s.trays[2].head.scripts.OnClick(s.trays[2].head, "RightButton")
            pick(ns.L["Remove tray"])
            print("dashboard empty tray removed", "confirm=" .. tostring(confirm:GetParent().shown), saved())
            -- the Ko-fi key: its copy box holds the link, typed over or not
            s.hero.kofi.scripts.OnClick(s.hero.kofi)
            local dlg = StaticPopupDialogs.MEDALUI_KOFI
            local box = CreateFrame("EditBox")
            local fake = { editBox = box }
            dlg.OnShow(fake)
            local a = box:GetText()
            box:SetText("oops")
            dlg.EditBoxOnTextChanged(box)
            print("dashboard kofi", "popups=" .. popups[#popups], "box=" .. tostring(a), "typed over=" .. tostring(box:GetText()))
            StaticPopup_Show = realShow
            table.remove(D.WINDOWS)
            ns.db.dashboard = false
            D.Draw()
        end)()
        -- (2026-12-02, the user's mockups 1-3) Overview > Tutorials: the
        -- guides' cards (Tour where it has one); each guide opened (its
        -- heads, its buttons, Back to the cards); a tour: its steps there or
        -- passed by, a click on the part going on, combat ending it, the
        -- window back on the guide
        ;(function()
            local T = ns.Tutorials
            local s = T and T.section
            local page = ns.optionPages.tutorials
            if not (s and page) then print("tutorials", "page=" .. tostring(page ~= nil)) return end
            local cards = {}
            for _, c in ipairs(s.cards) do
                local p = c.points and c.points.TOPLEFT
                table.insert(cards, tostring(c.name:GetText()) .. (c.tag and "[Tour]" or "") .. "@"
                    .. (p and (tostring(p[3]) .. "," .. tostring(p[4])) or "?") .. " w=" .. tostring(c:GetWidth()))
            end
            print("tutorials cards", #s.cards, table.concat(cards, " | "))
            print("tutorials grid", "tall=" .. tostring(s.tall), "page height=" .. tostring(page.h or page.height))
            for _, g in ipairs(T.guides) do
                s.Open(g)
                local gf = s.view
                print("tutorials guide " .. g.id, "shown=" .. tostring(gf.shown) .. " grid=" .. tostring(s.grid.shown),
                    "title=" .. tostring(gf.title:GetText()), "heads=" .. table.concat(gf.heads, "/"),
                    "show=" .. tostring(gf.show ~= nil) .. " settings=" .. tostring(gf.settings ~= nil),
                    "tall=" .. tostring(s.tall))
                gf.back.scripts.OnClick(gf.back)
            end
            print("tutorials back", "grid=" .. tostring(s.grid.shown), "open=" .. tostring(s.open))
            -- a tour, its timers at once
            local timer = C_Timer
            C_Timer = { After = function(_, fn) fn() end }
            local tour = ns.Tour
            local function name(f) return f and (f.name or f.GetName and f:GetName() or tostring(f)) or "-" end
            local g = T.Find("side")
            tour.Start(g)
            local on, at, target = tour.Going()
            local shade = _G.MedalUITourShade
            local card = _G.MedalUITour
            print("tutorials tour start", "going=" .. tostring(on), "at=" .. tostring(at), "target=" .. name(target),
                "shade=" .. tostring(shade and shade.shown) .. " strata=" .. tostring(shade and shade.strata),
                "ignores=" .. tostring(shade and shade.ignoreParentAlpha),
                "card=" .. tostring(card and card.title:GetText()) .. " " .. tostring(card and card.count:GetText()),
                "window=" .. tostring(_G.MedalUIOptions and _G.MedalUIOptions.shown))
            local seen = {}
            for _ = 1, #g.tour + 1 do
                on, at, target = tour.Going()
                if not on then break end
                table.insert(seen, at .. ":" .. name(target) .. (card.wait.shown and "(click)" or "")
                    .. (card.note.shown and "(passed)" or ""))
                if card.wait.shown and target.scripts.OnMouseUp then
                    target.scripts.OnMouseUp(target, "LeftButton")
                else
                    card.next.scripts.OnClick(card.next)
                end
            end
            print("tutorials tour steps", table.concat(seen, " "), "ended=" .. tostring(not tour.Going()),
                "back on=" .. tostring(s.open and s.open.id),
                "window=" .. tostring(_G.MedalUIOptions and _G.MedalUIOptions.shown))
            -- a fight ends one
            tour.Start(T.Find("console"))
            local was = tour.Going()
            for _, f in ipairs(events.PLAYER_REGEN_DISABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_DISABLED") end
            if tour.Going() then tour.End() print("tutorials tour combat", "NOT ended") else
                print("tutorials tour combat", "started=" .. tostring(was), "ended=true") end
            -- (2026-12-06, the user's) every guide's tour: each part readied
            -- (the panel opened on its tab, a window opened, the Edge Draw
            -- held out) or a sample put out (target, overhead, cooldown rows);
            -- all as it was after
            local function state()
                local side = ns.side
                local tb = ns.units and ns.units.target
                local o = {}
                for _, u in ipairs({ "focus", "targettarget", "pet" }) do
                    local b = _G["MedalUIUnit_" .. u]
                    table.insert(o, u .. "=" .. tostring(b and b.shown and b.stub ~= nil))
                end
                return table.concat({ "sideClosed=" .. tostring(side and side.Closed()),
                    "tab=" .. tostring(ns.db.sideTab), "zoneRoute=" .. tostring(ns.db.zoneRoute),
                    "zoneSort=" .. tostring(ns.db.zoneSort),
                    "target=" .. tostring(tb and tb.shown) .. "/" .. tostring(tb and tb.stub and tb.stub.name),
                    table.concat(o, ","), "cdmSim=" .. tostring(ns.cdmSim and ns.cdmSim.Running()),
                    "tray=" .. tostring(ns.tray and ns.tray.held) }, " ")
            end
            -- the panel closed first: the tours open it, and close it again
            if ns.side and not ns.side.Closed() then
                for _, v in ipairs(ns.side.views) do
                    if v.tab and v.tab.Pick and ns.side.IsCurrent(v) and not ns.side.Closed() then v.tab:Pick() end
                end
            end
            local hadTarget = hasTarget
            hasTarget = false
            for _, f in ipairs(events.PLAYER_TARGET_CHANGED or {}) do f.scripts.OnEvent(f, "PLAYER_TARGET_CHANGED") end
            -- a step's part: its global name, else the side view's or route's field it is
            local function part(f)
                local n = f and f.GetName and f:GetName()
                if type(n) == "string" then return n end
                for _, v in ipairs(ns.side.views) do
                    for k, x in pairs(v) do if x == f then return v.key .. "." .. k end end
                end
                for k, x in pairs(ns.zoneRoute or {}) do if x == f then return "route." .. k end end
                return f and "?" or "-"
            end
            -- a client with the Cooldown Manager, its rows empty: they are sampled
            local viewerStub
            if modern and not _G.EssentialCooldownViewer then
                viewerStub = new("Frame", UIParent, "EssentialCooldownViewer")
                viewerStub:Hide()
            end
            print("tutorials tour before", state())
            for _, tg in ipairs(T.guides) do
                if tg.tour then
                    tour.Start(tg)
                    local steps = {}
                    for _ = 1, #tg.tour + 1 do
                        local going, at2, tgt = tour.Going()
                        if not going then break end
                        table.insert(steps, at2 .. ":" .. part(tgt) .. (tg.tour[at2].sample and "(sample)" or "")
                            .. (card.note.shown and not tg.tour[at2].sample and "(passed)" or ""))
                        if at2 == 1 or tg.tour[at2].sample then
                            print("tutorials tour " .. tg.id .. " at " .. at2, state())
                        end
                        card.next.scripts.OnClick(card.next)
                    end
                    print("tutorials tour " .. tg.id, table.concat(steps, " "), "ended=" .. tostring(not tour.Going()))
                    print("tutorials tour " .. tg.id .. " after", state())
                end
            end
            if viewerStub then _G.EssentialCooldownViewer = nil end
            hasTarget = hadTarget
            for _, f in ipairs(events.PLAYER_TARGET_CHANGED or {}) do f.scripts.OnEvent(f, "PLAYER_TARGET_CHANGED") end
            T.Back()
            C_Timer = timer
        end)()
        -- a row lifts under the pointer, and lets go
        local was = mouseOver
        mouseOver = true
        local row = win.Hover()
        local lifted = row and row.lift.shown
        mouseOver = false
        win.Hover()
        print("options.row hover", "row=" .. tostring(row and row.spec and row.spec.label), "lift=" .. tostring(lifted),
            "after=" .. tostring(row and row.lift.shown))
        mouseOver = was
        -- buttons: a press darkens and drops the text; disabled fades;
        -- Reload UI is gold while a reload waits
        local b = win.footButton
        local function look(bt)
            local p = bt.text.points.CENTER
            return bt.style .. "/" .. tostring(bt.state) .. " bg=" .. string.format("%.2f", bt.bg.color[1])
                .. " text@" .. (p and p[4] or "?")
        end
        local at = { look(b) }
        b.scripts.OnMouseDown(b)
        table.insert(at, look(b))
        b.scripts.OnMouseUp(b)
        table.insert(at, look(b))
        b:Refresh(false)
        table.insert(at, "off alpha=" .. tostring(b.alpha))
        b:Refresh(true)
        ns.SetOption("bags", not ns.db.bags)
        table.insert(at, "reload " .. look(b) .. " pill=" .. tostring(win.footReload.pill.shown))
        ns.SetOption("bags", not ns.db.bags)
        table.insert(at, "back " .. look(b) .. " pill=" .. tostring(win.footReload.pill.shown))
        print("options.button", table.concat(at, "; "))
    end)()
    -- a dropdown's list: its choices, the one in use marked; a row chosen
    ns.OpenOptions("units/party")
    local range = ns.optionControls.partyRange
    range.button.scripts.OnClick(range.button)
    local menu = MedalUIOptionsMenu
    local rows = {}
    for _, row in ipairs(menu.rows) do
        if row.shown then table.insert(rows, (row.mark.shown and "*" or "") .. row.text.text) end
    end
    print("menu partyRange", "shown=" .. tostring(menu.shown), "strata=" .. tostring(menu.strata), table.concat(rows, " | "))
    for _, row in ipairs(menu.rows) do
        if row.value == 30 then row.scripts.OnClick(row) end
    end
    print("menu chosen", "partyRange=" .. tostring(ns.db.partyRange), "shows=" .. shows(range),
        "menu shown=" .. tostring(menu.shown))
    range.button.scripts.OnClick(range.button)
    range.button.scripts.OnClick(range.button)
    print("menu again closes", "shown=" .. tostring(menu.shown))
    -- a font's list: each in its own font, asked as it opens (a shared one
    -- registered since), and past sixteen in columns
    ns.OpenOptions("quests")
    local fontChoice = ns.optionControls.questsTitleFont
    local stub = LibStub
    local shared = { names = {} }
    for i = 1, 14 do table.insert(shared.names, "Shared " .. i) end
    table.insert(shared.names, "Marcellus Again")
    function shared:List() return self.names end
    function shared:Fetch(_, name)
        return name == "Marcellus Again" and ns.font or "Fonts\\" .. name:gsub(" ", "") .. ".ttf"
    end
    LibStub = function(major) if major == "LibSharedMedia-3.0" then return shared end end
    local function fonts(tag)
        fontChoice.button.scripts.OnClick(fontChoice.button)
        local out = {}
        for _, row in ipairs(menu.rows) do
            if row.shown then
                local p = row.points.TOPLEFT
                table.insert(out, string.format("%s%s(%s)@%d,%d", row.mark.shown and "*" or "", row.text.text,
                    tostring(row.text.font[1]):match("[^\\]+$"), p[3], p[4]))
            end
        end
        print(tag, "size=" .. menu.w .. "x" .. menu.h, table.concat(out, " "))
        fontChoice.button.scripts.OnClick(fontChoice.button)
    end
    fonts("menu fonts")
    for _, row in ipairs(menu.rows) do
        if row.value == "lsm:Shared 3" then row.scripts.OnClick(row) end
    end
    print("menu font chosen", tostring(ns.db.questsTitleFont), "shows=" .. shows(fontChoice))
    LibStub = stub
    ns.RefreshOptions()
    print("menu font gone", "shows=" .. shows(fontChoice), "path=" .. ns.FontPath(ns.db.questsTitleFont))
    page.settings.questsTitleFont:Set("marcellus")
    menu:SetSize(0, 0)
    fonts("menu fonts plain")
    -- (2026-12-13, the user's) the Quests page: a sheet for each part, the
    -- Zone tab's only while that tab is on; the parts' options in tabs
    -- inside their cards; the quest log's switch moved here
    ;(function()
        local f = ns.optionPages.quests
        local function sheets()
            local o = {}
            for _, b in ipairs(f.tabs or {}) do if b.shown and b.any then o[#o + 1] = b.sheet end end
            return table.concat(o, ",") .. " on=" .. tostring(f.sheet)
        end
        local was = { ns.db.side, ns.db.sideZone }
        ns.SetOption("side", true)
        ns.SetOption("sideZone", true)
        local on = sheets()
        for _, b in ipairs(f.tabs or {}) do
            if b.sheet == "zone" then b.scripts.OnClick(b) end
        end
        local held = tostring(f.sheet)
        ns.SetOption("sideZone", false)
        print("options quests sheets", "zone on=" .. on, "held=" .. held, "zone off=" .. sheets())
        ns.SetOption("sideZone", true)
        print("options quests sheets back", sheets())
        local cards = {}
        for _, sec in ipairs(f.sections) do
            local t = {}
            for _, tab in ipairs(sec.tabs or {}) do t[#t + 1] = tab.title end
            cards[#cards + 1] = tostring(sec.sheet) .. "[" .. table.concat(t, "/") .. "]"
        end
        local function has(pg, key)
            for _, c in ipairs(ns.optionPages[pg] and ns.optionPages[pg].controls or {}) do
                if c.spec.key == key then return true end
            end
            return false
        end
        -- the tab row: as wide as the card's rows, its keys sharing it
        for _, sec in ipairs(f.sections) do
            if sec.sheet == "tracker" and sec.tabbar then
                local tb = sec.tabbar
                local w = {}
                for _, k in ipairs(tb.keys) do
                    w[#w + 1] = math.floor(k:GetWidth()) .. (k.line.shown and "*" or "")
                end
                print("options quests tab row", "card=" .. math.floor(sec:GetWidth()), "row=" .. math.floor(tb:GetWidth()),
                    "keys=" .. table.concat(w, ","), "rule=" .. tostring(tb.rule ~= nil))
                -- the lit edge starts under the row, not beside it
                local ap, bp = sec.accent.points.TOPLEFT, tb.points.TOPLEFT
                local function y(p) return p and p[#p] end
                print("options quests tab edge", "row top=" .. tostring(y(bp)) .. " h=" .. math.floor(tb:GetHeight()),
                    "edge top=" .. tostring(y(ap)))
            end
        end
        ns.OpenOptions("side")
        ns.OpenOptions("windows")
        print("options quests cards", table.concat(cards, " "),
            "zone sort here=" .. tostring(has("quests", "zoneSort")) .. " side=" .. tostring(has("side", "zoneSort")),
            "log here=" .. tostring(has("quests", "questLog")) .. " windows=" .. tostring(has("windows", "questLog")))
        ns.SetOption("side", was[1])
        ns.SetOption("sideZone", was[2])
        ns.OpenOptions("quests")
    end)()
    page.settings.partyRange:Set(40)
    -- the Game menu's medallion choice, being built: "(WIP)", dimmed, its
    -- click picks nothing (a segment or the dropdown, whichever it drew)
    ;(function()
        for _, path in ipairs({ "overview/general", "general" }) do
            ns.OpenOptions(path)
            if ns.optionControls.gameMenu then break end
        end
        local c = ns.optionControls.gameMenu
        if not c then print("menu gameMenu", "no control") return end
        local was = ns.db.gameMenu
        local out = {}
        if c.buttons then
            for _, b in ipairs(c.buttons) do
                if b.value == "medallion" then
                    b.scripts.OnClick(b)
                    table.insert(out, "segment " .. b.text.text .. " alpha=" .. tostring(b.text.alpha or 1))
                end
            end
        else
            c.button.scripts.OnClick(c.button)
            for _, row in ipairs(menu.rows) do
                if row.shown and row.value == "medallion" then
                    local tc = row.text.textColor
                    table.insert(out, "row " .. row.text.text .. " colour=" .. (tc and string.format("%.2f,%.2f,%.2f", tc[1], tc[2], tc[3]) or "-"))
                    row.scripts.OnEnter(row)
                    table.insert(out, "lit=" .. tostring(row.lit.shown))
                    row.scripts.OnLeave(row)
                    row.scripts.OnClick(row)
                end
            end
            table.insert(out, "menu still open=" .. tostring(menu.shown))
            if menu.shown then ns.OptionsUI.CloseMenu() end
        end
        print("menu gameMenu wip", table.concat(out, " "), "gameMenu=" .. tostring(ns.db.gameMenu), "was=" .. tostring(was))
    end)()
    -- the colour swatch: the game's picker, turned, then cancelled
    local art = ns.optionControls.artColor
    art.scripts.OnClick(art)
    local info = ColorPickerFrame.info
    print("colour picker", "shown=" .. tostring(ColorPickerFrame.shown), "from=" .. table.concat(ColorPickerFrame.rgb, ","))
    ColorPickerFrame.rgb = { 1, 0.5, 0 }
    info.swatchFunc()
    print("colour turned", "artColor=" .. ns.db.artColor, "swatch=" .. shows(art))
    info.cancelFunc()
    print("colour cancelled", "artColor=" .. ns.db.artColor, "swatch=" .. shows(art))
    -- the long page scrolls, and a new page starts at its top
    ns.OpenOptions("console/overhead")
    win.scroll.scripts.OnMouseWheel(win.scroll, -1)
    print("scroll overhead", "at=" .. win.scroll:GetVerticalScroll(), "thumb=" .. tostring(win.thumb.shown))
    win.scroll.scripts.OnMouseWheel(win.scroll, -100)
    print("scroll overhead bottom", "at=" .. win.scroll:GetVerticalScroll() .. "/" .. win.scroll:GetVerticalScrollRange())
    ns.OpenOptions("console/bar")
    print("scroll bar", "at=" .. win.scroll:GetVerticalScroll(), "thumb at=" .. win.thumb.points.TOPRIGHT[4])
    -- the Console page comes back on the tab it was left on
    ns.OpenOptions("console/overhead")
    ns.OpenOptions("general")
    ns.OpenOptions("console")
    print("console again", tostring(page.opened))
    -- the title drags the window; where it is left is kept
    harnessDropAt = { "TOPLEFT", "TOPLEFT", 120.4, -80.6 }
    local grip = win.titleBox
    grip.scripts.OnDragStart(grip)
    grip.scripts.OnDragStop(grip)
    print("dragged", "optionsPoint=" .. table.concat(ns.db.optionsPoint, ","))
    win.closeX.scripts.OnClick(win.closeX)
    print("closed", "opened=" .. tostring(page.opened))
    SlashCmdList.MEDALUI()
    print("/medalui opens", tostring(page.opened))
    -- /medalui and /mui are one command; /mdlui is its own, to the same place
    local slashes = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^SLASH_") then slashes[#slashes + 1] = k .. "=" .. tostring(v) end
    end
    table.sort(slashes)
    print("slash commands", table.concat(slashes, " "), "same=" .. tostring(SlashCmdList.MEDALUI == SlashCmdList.MDLUI))
    SlashCmdList.MDLUI("console")
    print("/mdlui console opens", tostring(page.opened))
    SlashCmdList.MDLUI()
    print("/mdlui opens", tostring(page.opened))
    SlashCmdList.MDLUI("unit")
    print("/mdlui unit opens", tostring(page.opened))
    -- MedalUI's minimap button: in the drawer, or on the minimap without one
    do
        local mb = ns.minimapButton
        local where = mb.parent == ns.drawer and "drawer" or mb.parent == Minimap and "minimap" or tostring(mb.parent)
        local p = mb.points.CENTER
        print("minimapButton", where, "texture=" .. tostring(mb.icon.texture):match("[^\\]+$"),
            "size=" .. mb.w .. "x" .. mb.h, "above the map=" .. tostring(mb.level > Minimap.level),
            mb.parent == Minimap and p and ("at=" .. p[2] .. string.format("%+.0f,%+.0f", p[3], p[4])
                .. " of " .. string.format("%.0f", Minimap.w)) or "")
        local lines = {}
        local add = GameTooltip.AddLine
        GameTooltip.AddLine = function(_, t) table.insert(lines, t) end
        local function tip(tag)
            lines = {}
            mb.scripts.OnEnter(mb)
            print(tag, GameTooltip.text, table.concat(lines, " | "), tipSpec())
        end
        tip("minimapButton tip")
        page.opened = nil
        mb.scripts.OnClick(mb, "LeftButton")
        print("minimapButton left", "opens=" .. tostring(page.opened), "simParty=" .. tostring(ns.db.simParty))
        mb.scripts.OnClick(mb, "RightButton")
        print("minimapButton right", "simParty=" .. tostring(ns.db.simParty),
            "window shows=" .. optionShows("simParty"), "opens=" .. tostring(page.opened))
        tip("minimapButton tip on")
        mb.scripts.OnClick(mb, "RightButton")
        print("minimapButton right again", "simParty=" .. tostring(ns.db.simParty))
        -- middle: the unit frame editor, and again closes it
        mb.scripts.OnClick(mb, "MiddleButton")
        print("minimapButton middle", "editor=" .. tostring(_G.MedalUIEditor and _G.MedalUIEditor.shown),
            "opens=" .. tostring(page.opened))
        mb.scripts.OnClick(mb, "MiddleButton")
        print("minimapButton middle again", "editor=" .. tostring(_G.MedalUIEditor and _G.MedalUIEditor.shown))
        GameTooltip.AddLine = add
    end
    if StatusTrackingBarManager then
        local c = MainStatusTrackingBarContainer
        print("status bars", "manager=" .. (StatusTrackingBarManager.parent == ns.hidden and "hidden" or "kept"),
            "container in manager=" .. tostring(c.parent == StatusTrackingBarManager),
            "silenced=" .. tostring(c.unregistered and SecondaryStatusTrackingBarContainer.unregistered or false),
            "edit mode=" .. (pcall(c.UpdateShownState, c) and "ok" or "error"))
    end
    if not ns.actionBar then
        print("tray none")
        -- no bar, no cast bar of MedalUI's: Blizzard's stays
        for _, k in ipairs({ "CastingBarFrame", "PlayerCastingBarFrame" }) do
            if _G[k] then print(k .. ".parent", _G[k].parent == ns.hidden and "hidden" or "kept") end
        end
    else
        screen("bar", ns.actionBar)
        screen("plate", ns.barPlate, "texture=" .. tostring(ns.barPlate.texture):match("[^\\]+$")
            .. " level=" .. ns.barPlate.parent.level)
        -- behind the slots, a dark band; the plate stands over the bars and
        -- the toggle, so its trapezoid and round window crop them
        local bk = ns.barBacking
        screen("backing", bk, "colour=" .. (bk.color and string.format("%.2f,%.2f,%.2f,%s", bk.color[1],
            bk.color[2], bk.color[3], tostring(bk.color[4] or 1)) or "-") .. " level=" .. bk.parent.level)
        local stoneLevel = ns.barPlate.parent.level
        print("under the plate", "power=" .. tostring(ns.barPower.level < stoneLevel),
            "cast=" .. tostring(ns.barCast.level < stoneLevel), "toggle=" .. tostring(ns.drawerToggle.level < stoneLevel),
            "backing=" .. tostring(bk.parent.level < stoneLevel))
        print("over the plate", "buttons=" .. tostring(ActionButton1.level > stoneLevel),
            "pager=" .. tostring(not ns.pager or ns.pager.level > stoneLevel),
            "cast text inset=" .. ns.barCast.name.points.LEFT[3] .. "," .. ns.barCast.clock.points.RIGHT[3])
        local strip, shown = ns.barPower, {}
        screen("lowRow", strip, "level=" .. strip.level)
        -- the hybrid row: the lower row on its own frame, its piece under
        -- the bars, so it outlives Bar 1's fade
        local hy, hb = ns.hybridBar, ns.hybridBacking
        if hy then
            screen("hybrid", hb, "texture=" .. tostring(hb.texture):match("[^\\]+$") .. " layer=" .. tostring(hb.layer)
                .. " level=" .. hy.level .. " holds power=" .. tostring(strip.parent == hy)
                .. " cast=" .. tostring(ns.barCast.parent == hy) .. " in the tray=" .. tostring(hy.parent == ns.actionBar))
        else
            print("hybrid", "none")
        end
        for i, b in ipairs(strip.segments) do
            if b.shown then table.insert(shown, i) end
        end
        print("power", class, "segments=" .. #shown)
        if class == "DRUID" then
            -- into cat form: the combo points come up
            catForm = true
            for _, f in ipairs(events.UPDATE_SHAPESHIFT_FORM or {}) do f.scripts.OnEvent(f, "UPDATE_SHAPESHIFT_FORM") end
            shown = {}
            for i, b in ipairs(strip.segments) do
                if b.shown then table.insert(shown, i) end
            end
            print("power", "cat form", "segments=" .. #shown)
        end
        for _, i in ipairs({ shown[1], shown[#shown] }) do
            local b = strip.segments[i]
            screen("segment" .. i, b, string.format("min=%s max=%s value=%s", b.min, b.max, tostring(b.value)))
        end
        -- dragonriding: mounting a skyriding mount shows 6 vigor charges in cyan
        isDragonriding = true
        vigorCharges = 4
        vigorStart = now - 2.5
        vigorDur = 5
        for _, f in ipairs(events.PLAYER_CAN_GLIDE_CHANGED or {}) do f.scripts.OnEvent(f, "PLAYER_CAN_GLIDE_CHANGED", true) end
        local vigorShown = {}
        for i, b in ipairs(strip.segments) do
            if b.shown then table.insert(vigorShown, i) end
        end
        local col = strip.segments[1].barColor
        print("dragonriding", "segments=" .. #vigorShown,
            string.format("colour=%.2f,%.2f,%.2f", col[1], col[2], col[3]),
            "val=" .. tostring(strip.segments[5].value))
        isDragonriding = false
        for _, f in ipairs(events.PLAYER_CAN_GLIDE_CHANGED or {}) do f.scripts.OnEvent(f, "PLAYER_CAN_GLIDE_CHANGED", false) end
        local backShown = {}
        for i, b in ipairs(strip.segments) do
            if b.shown then table.insert(backShown, i) end
        end
        col = strip.segments[1].barColor
        print("dismounted", "segments=" .. #backShown,
            string.format("colour=%.2f,%.2f,%.2f", col[1], col[2], col[3]))
        -- the cast bar over the class resource: idle, a cast, its interruption
        local cb = ns.barCast
        local function castState(tag)
            print(tag, string.format("alpha=%s value=%s name=%s clock=%s colour=%s", tostring(cb.alpha),
                tostring(cb.value), tostring(cb.name.text), tostring(cb.clock.text),
                cb.barColor and string.format("%.2f", cb.barColor[1]) or "-"))
        end
        screen("cast", cb, "level=" .. cb.level .. " over power=" .. tostring(cb.level > strip.level))
        castState("cast idle")
        -- a unit event reaches the frames registered for that unit only
        local function cast(e, id, unit)
            unit = unit or "player"
            for _, f in ipairs(events[e] or {}) do
                if not f.unitOf or f.unitOf[e] == unit then f.scripts.OnEvent(f, e, unit, id) end
            end
            cb.scripts.OnUpdate(cb, 0.1)
        end
        casting = true
        cast("UNIT_SPELLCAST_START", 7)
        castState("cast start")
        cast("UNIT_SPELLCAST_INTERRUPTED", 7)
        castState("cast interrupted")
        casting = false
        now = now + 1
        cb.scripts.OnUpdate(cb, 1)
        castState("cast faded")
        now = now - 1
        -- a cast that completes: full, then fades in gold
        casting = true
        cast("UNIT_SPELLCAST_START", 7)
        casting = false
        cast("UNIT_SPELLCAST_STOP", 7)
        castState("cast done")
        now = now + 1
        cb.scripts.OnUpdate(cb, 1)
        castState("cast done, faded")
        now = now - 1

        -- (2026-12-13, the user's) a batch of three crafts, 2 s each: the bar
        -- over all three, the clock to the batch's end, which one of three;
        -- held between two crafts, faded after the last (Forever's count
        -- still holds the one being made)
        do
            local left = 3
            local s0 = now
            castOverride = function(u)
                if casting and u == "player" then
                    local st = (s0 + (3 - left) * 2) * 1000
                    return "Linen Bandage", nil, nil, st, st + 2000, true, 20 + left
                end
            end
            GetTradeskillRepeatCount = function() return left end
            local function at(tag)
                print("cast craft " .. tag, string.format("value=%.2f clock=%s name=%s alpha=%s", cb.value or -1,
                    tostring(cb.clock.text), tostring(cb.name.text), tostring(cb.alpha)))
            end
            casting = true
            cast("UNIT_SPELLCAST_START", 23)
            now = now + 1
            cb.scripts.OnUpdate(cb, 0)
            at("1 of 3, a second in")
            now = now + 1
            casting = false
            cast("UNIT_SPELLCAST_STOP", 23)
            left = 2
            at("between 1 and 2")
            casting = true
            cast("UNIT_SPELLCAST_START", 22)
            now = now + 1
            cb.scripts.OnUpdate(cb, 0)
            at("2 of 3, a second in")
            now = now + 1
            casting = false
            cast("UNIT_SPELLCAST_STOP", 22)
            left = 1
            casting = true
            cast("UNIT_SPELLCAST_START", 21)
            now = now + 1
            cb.scripts.OnUpdate(cb, 0)
            at("3 of 3, a second in")
            now = now + 1
            casting = false
            cast("UNIT_SPELLCAST_STOP", 21)
            at("the last done")
            -- stopped mid-batch: given up after the gap
            left = 3
            s0 = now
            casting = true
            cast("UNIT_SPELLCAST_START", 23)
            now = now + 2
            casting = false
            cast("UNIT_SPELLCAST_STOP", 23)
            now = now + 1.5
            cb.scripts.OnUpdate(cb, 0)
            now = now + 1
            cb.scripts.OnUpdate(cb, 1)
            at("stopped after 1 of 3")
            now = now - 10.5      -- (six seconds over the batch, four and a half after)
            castOverride, GetTradeskillRepeatCount = nil, nil
        end

        -- the lower row's other two, chosen on the page: the swing timer
        -- (Forever's PLAYER_SWING) and mana; the cast bar over each
        local sw, mn = ns.barSwing, ns.barMana
        local function heard(f, e)
            for _, g in ipairs(events[e] or {}) do
                if g == f then return "y" end
            end
            return "n"
        end
        local function rowState(tag)
            local function one(b)
                return string.format("%s value=%.2f/%s clock=%s", b.shown and "shown" or "hidden", b.value,
                    tostring(b.max), tostring(b.clock.text))
            end
            print("low row " .. tag, "resource=" .. tostring(strip.shown), "swing " .. one(sw), "mana " .. one(mn),
                "hears swing=" .. heard(sw, "PLAYER_SWING") .. " mana=" .. heard(mn, "UNIT_POWER_FREQUENT"))
        end
        ns.BuildOptions()
        print("low row", "choices=" .. #ns.optionControls.barLowRow.spec.choices,
            string.format("swing colour=%.2f,%.2f,%.2f", sw.barColor[1], sw.barColor[2], sw.barColor[3]),
            string.format("mana colour=%.2f,%.2f,%.2f", mn.barColor[1], mn.barColor[2], mn.barColor[3]),
            "level=" .. sw.level .. "," .. mn.level .. " cast over=" .. tostring(cb.level > sw.level),
            "on the row=" .. tostring(sw.points.TOPLEFT[4] == strip.points.TOPLEFT[4]
                and mn.points.BOTTOMRIGHT[3] == strip.points.BOTTOMRIGHT[3]))
        rowState("as saved")
        local function swing(d, hand)
            for _, f in ipairs(events.PLAYER_SWING or {}) do f.scripts.OnEvent(f, "PLAYER_SWING", d, hand) end
        end
        local function later(s)
            now = now + s
            if sw.shown and sw.scripts.OnUpdate then sw.scripts.OnUpdate(sw, s) end
        end
        page.settings.barLowRow:Set("swing")
        rowState("swing, idle")
        swing(2.6, 0)
        rowState("swing, main hand")
        later(1.3)
        rowState("swing, halfway")
        swing(1.4, 1)
        rowState("swing, the off hand's")
        swing(3, 2)
        rowState("swing, a ranged shot")
        later(1.5)
        rowState("swing, ranged halfway")
        later(1.5)
        rowState("swing, landed")
        local ticking = sw.scripts.OnUpdate ~= nil
        local realPower = UnitPower
        UnitPower = function(_, kind) return kind == 0 and 12345 or 60 end
        page.settings.barLowRow:Set("mana")
        rowState("mana")
        UnitPower = function(_, kind) return kind == 0 and 777 or 60 end
        local function power(kind)
            for _, f in ipairs(events.UNIT_POWER_FREQUENT or {}) do
                if f == mn then f.scripts.OnEvent(f, "UNIT_POWER_FREQUENT", "player", kind) end
            end
        end
        power("ENERGY")
        rowState("mana, energy changed")
        power("MANA")
        rowState("mana, mana changed")
        local realMax = UnitPowerMax
        UnitPowerMax = function() return 0 end
        power("MANA")
        rowState("mana, a class without")
        UnitPowerMax = realMax
        swing(2, 0)
        print("low row", "swing ticking after it landed=" .. tostring(ticking),
            "swing heard while hidden=" .. tostring(sw.scripts.OnUpdate ~= nil))
        -- retail: no swing timer, and a profile holding it shows the resource
        local realSwing = C_SwingTimer
        C_SwingTimer = nil
        page.settings.barLowRow:Set("swing")
        rowState("swing, on retail")
        C_SwingTimer = realSwing
        UnitPower = realPower
        page.settings.barLowRow:Set("resource")
        rowState("resource again")

        -- (2026-12-05, the user's) the row's spare uses (bars/spare.lua):
        -- while the row is free, the first thing with something to say takes
        -- it, its own faded under it; each thing from its own stubs
        do
            local sp = ns.barSpare
            local nowWas = now          -- (the flights move the clock: put back after)
            local function spare(tag)
                local c = sp.barColor or {}
                print("spare row " .. tag, "key=" .. tostring(sp.key), "shown=" .. tostring(sp.shown),
                    "name=" .. tostring(sp.name.text), "right=" .. tostring(sp.clock.text),
                    string.format("value=%.2f colour=%.2f,%.2f,%.2f", sp.value or -1, c[1] or -1, c[2] or -1, c[3] or -1),
                    "row's own alpha=" .. tostring(strip.alpha or 1) .. "," .. tostring(sw.alpha or 1) .. ","
                        .. tostring(mn.alpha or 1),
                    "watcher=" .. tostring(sp.watcher.shown))
            end
            print("spare row", "level=" .. sp.level .. " cast over=" .. tostring(cb.level > sp.level),
                "on the row=" .. tostring(sp.points.TOPLEFT[4] == strip.points.TOPLEFT[4]
                    and sp.points.BOTTOMRIGHT[3] == strip.points.BOTTOMRIGHT[3]))
            sp.Draw()
            spare("as the pass stands")
            local T = ns.spareThings
            local saved = {}
            for k, f in pairs(T) do saved[k] = f end
            local function only(key, thing)
                for k in pairs(saved) do T[k] = function() return nil end end
                if key then T[key] = thing end
                sp.Draw()
            end
            only(nil)
            spare("nothing to say")
            -- (2026-12-07, the user's) in an instance the class resource
            -- keeps the row out of combat (barKeepInInstance, on by default)
            ;(function()
                local inst, pw = IsInInstance, ns.barPower
                local count = pw.Count
                local kind = "none"
                IsInInstance = function() return kind ~= "none", kind end
                pw.Count = function() return 5 end
                local thing = function() return { label = "A quest", right = "1:00", value = 0.5, color = { 1, 1, 1 } } end
                only("quest", thing)
                spare("instance: outside")
                kind = "party"
                only("quest", thing)
                spare("instance: in a dungeon")
                -- (2026-12-10, the user's) eating and drinking still take it
                only("food", function() return { label = "Drink", right = "0:18", value = 0.5, color = { 1, 1, 1 } } end)
                spare("instance: in a dungeon, drinking")
                kind = "raid"
                page.settings.barKeepInInstance:Set(false)
                only("quest", thing)
                spare("instance: in a raid, kept off")
                page.settings.barKeepInInstance:Set(true)
                pw.Count = function() return 0 end
                only("quest", thing)
                spare("instance: in a raid, no resource")
                page.settings.barLowRow:Set("mana")
                pw.Count = function() return 5 end
                only("quest", thing)
                spare("instance: in a raid, row shows mana")
                page.settings.barLowRow:Set("resource")
                IsInInstance, pw.Count = inst, count
                only(nil)
            end)()
            -- each thing as the row draws it (the real ones, from stubs)
            local was = { UnitBuff = UnitBuff, C_UnitAuras = C_UnitAuras, GetQuestTimers = GetQuestTimers,
                GetQuestIndexForTimer = GetQuestIndexForTimer, GetQuestLogTitle = GetQuestLogTitle,
                UnitOnTaxi = UnitOnTaxi, TaxiNodeName = TaxiNodeName, NumTaxiNodes = NumTaxiNodes,
                TaxiNodeGetType = TaxiNodeGetType, GetWeaponEnchantInfo = GetWeaponEnchantInfo,
                GetPetHappiness = GetPetHappiness, UnitExists = UnitExists, UnitClass = UnitClass,
                CharacterAmmoSlot = _G.CharacterAmmoSlot, GetInventoryItemCount = GetInventoryItemCount,
                UnitPowerMax = UnitPowerMax, UnitPower = UnitPower, IsResting = IsResting,
                GetInventoryItemID = GetInventoryItemID, MedalUIDB = MedalUIDB, GetSpellInfo = GetSpellInfo,
                C_Spell = C_Spell }
            -- the spells' names the row knows Food, Drink and Feed Pet by
            local NAMES = { [430] = "Drink", [433] = "Food", [167152] = "Refreshment", [1539] = "Feed Pet Effect",
                [6991] = "Feed Pet" }
            C_Spell = nil
            GetSpellInfo = function(id) return NAMES[id] end
            local drink = "Drink"
            local auras = {}
            C_UnitAuras = nil
            UnitBuff = function(unit, i)
                local a = auras[unit] and auras[unit][i]
                if a then return a[1], nil, 0, nil, a[2], a[3] end
            end
            -- drinking: 14 s of 18 left, mana at 78%
            auras.player = { { drink, 18, now + 14 } }
            UnitPowerMax = function(_, kind) return kind == 0 and 1000 or 100 end
            UnitPower = function(_, kind) return kind == 0 and 780 or 0 end
            T.food = saved.food
            sp.Draw()
            spare("drinking")
            -- (2026-12-06, the user's report) the aura read raising, as the
            -- game's does while the auras are secret: no error out of the row
            do
                local ub = UnitBuff
                C_UnitAuras = { GetAuraDataByIndex = function()
                    error("GetAuraDataByIndex(): Auras cannot be accessed when secret while tainted by 'MedalUI'")
                end }
                local ok, err = pcall(sp.Draw)
                print("spare row auras secret", "drawn=" .. tostring(ok), ok and "" or tostring(err),
                    "key=" .. tostring(sp.key))
                C_UnitAuras, UnitBuff = nil, ub
                sp.Draw()
            end
            -- in combat with a resource shown: the resource keeps the row
            local realCount = strip.Count
            strip.Count = function() return 5 end
            inCombat = true
            sp.Draw()
            spare("drinking, in combat with combo points")
            -- in combat without one: still free
            strip.Count = function() return 0 end
            sp.Draw()
            spare("drinking, in combat, no resource")
            inCombat = false
            strip.Count = realCount
            -- switched off: the next thing, or nothing
            page.settings.barSpareFood:Set(false)
            spare("drinking, Eating and drinking off")
            page.settings.barSpareFood:Set(true)
            auras.player = {}
            -- a timed quest: the shortest, by its title; red under a minute
            T.quest = saved.quest
            GetQuestTimers = function() return 375, 50 end
            GetQuestIndexForTimer = function(i) return i == 2 and 7 or 3 end
            GetQuestLogTitle = function(i) return i == 7 and "The Escort of Ruul" or "Other" end
            sp.Draw()
            spare("a timed quest, 50 s")
            GetQuestTimers = function() return nil end
            -- a flight: taken at the flight master, timed; the route kept;
            -- the second time, the time left
            T.flight = saved.flight
            MedalUIDB = MedalUIDB or {}
            MedalUIDB.flightTimes = nil
            NumTaxiNodes = function() return 2 end
            TaxiNodeName = function(i) return i == 1 and "Ironforge, Dun Morogh" or "Thelsamar, Loch Modan" end
            TaxiNodeGetType = function(i) return i == 1 and "CURRENT" or "REACHABLE" end
            local onTaxi = false
            UnitOnTaxi = function() return onTaxi end
            -- (the harness has no TakeTaxiNode for the hook: its function, as the hook calls it)
            local function TakeTaxiNode(i) sp.Taken(i) end
            local function flyFor(s, tag)
                TakeTaxiNode(2)
                print("spare row flight taken", "watcher=" .. tostring(sp.watcher.shown))
                onTaxi = true
                sp.watcher.scripts.OnUpdate(sp.watcher, 1)
                now = now + s / 2
                sp.watcher.scripts.OnUpdate(sp.watcher, 1)
                spare(tag .. ", halfway")
                now = now + s / 2
                onTaxi = false
                sp.watcher.scripts.OnUpdate(sp.watcher, 1)
                spare(tag .. ", landed")
            end
            flyFor(90, "first flight")
            print("spare row flight kept", "Ironforge, Dun Morogh > Thelsamar, Loch Modan="
                .. tostring(MedalUIDB.flightTimes["Ironforge, Dun Morogh > Thelsamar, Loch Modan"]))
            flyFor(80, "second flight")
            -- left early: not kept
            TakeTaxiNode(2)
            onTaxi = true
            sp.watcher.scripts.OnUpdate(sp.watcher, 1)
            now = now + 20
            TaxiRequestEarlyLanding = TaxiRequestEarlyLanding or function() end
            if ns.spareFlight then ns.spareFlight.early = true end
            onTaxi = false
            sp.watcher.scripts.OnUpdate(sp.watcher, 1)
            print("spare row flight left early", "kept=" .. tostring(MedalUIDB.flightTimes["Ironforge, Dun Morogh > Thelsamar, Loch Modan"]))
            -- a weapon's enchant: under two minutes; gone, out of combat
            T.weapon = saved.weapon
            GetWeaponEnchantInfo = function() return true, 95000, 0, 3021, false end
            GetInventoryItemID = function(_, slot) return slot == 16 and 1234 or nil end
            sp.Draw()
            spare("a weapon's enchant, 95 s")
            GetWeaponEnchantInfo = function() return true, 1500000, 0, 3021, false end
            sp.Draw()
            spare("a weapon's enchant, 25 min")
            -- (2026-12-06, the user's: Windfury Weapon did not show) a fresh
            -- imbue's whole five minutes; red in its last half minute
            GetWeaponEnchantInfo = function() return true, 300000, 0, 283, false end
            sp.Draw()
            spare("a weapon's imbue, 5 min")
            GetWeaponEnchantInfo = function() return true, 20000, 0, 283, false end
            sp.Draw()
            spare("a weapon's imbue, 20 s")
            GetWeaponEnchantInfo = function() return false end
            IsResting = function() return false end
            sp.Draw()
            spare("a weapon's enchant gone")
            IsResting = function() return true end
            sp.Draw()
            spare("a weapon's enchant gone, in town")
            GetWeaponEnchantInfo = nil
            -- a hunter: the pet content, then happy; the quiver
            T.pet, T.ammo = saved.pet, saved.ammo
            UnitClass = function() return "Hunter", "HUNTER" end
            UnitExists = function(u) return u == "pet" or (was.UnitExists and was.UnitExists(u)) end
            GetPetHappiness = function() return 2 end
            _G.CharacterAmmoSlot = _G.CharacterAmmoSlot or {}
            GetInventoryItemCount = function(_, slot) return slot == 0 and 150 or 0 end
            sp.Draw()
            spare("a hunter, the pet content")
            GetPetHappiness = function() return 3 end
            sp.Draw()
            spare("a hunter, the pet happy, the quiver low")
            GetInventoryItemCount = function(_, slot) return slot == 0 and 1400 or 0 end
            sp.Draw()
            spare("a hunter, the quiver fuller")
            -- the stubs back, the things back, drawn again
            for k, v in pairs(was) do _G[k] = v end
            for k, f in pairs(saved) do T[k] = f end
            now = nowWas
            sp.Draw()
            spare("back")
        end
        casting = true
        cast("UNIT_SPELLCAST_START", 7)
        castState("cast over the row")
        casting = false
        cast("UNIT_SPELLCAST_STOP", 7)
        now = now + 1
        cb.scripts.OnUpdate(cb, 1)
        now = now - 1 - 4.3
        -- the beam as cast bars: off by default; on, the player's casts over
        -- experience and the target's over reputation, each clear while its
        -- unit is idle
        local beam = ns.beamCast
        local function tick()
            for _, b in pairs(beam) do b.scripts.OnUpdate(b, 0.1) end
        end
        local function beamState(tag)
            local function one(b)
                return string.format("shown=%s alpha=%s value=%s timer=%s", tostring(b.shown), tostring(b.alpha),
                    tostring(b.value), b.timer and "yes" or "-")
            end
            print(tag, "player " .. one(beam.player), "target " .. one(beam.target))
        end
        for _, k in ipairs({ "player", "target" }) do
            local b = beam[k]
            local spark, ink
            for _, t in ipairs(b.all_) do
                if t.points.CENTER then spark = t end
                if t.color and t.color[1] == ns.colors.ink[1] then ink = t.layer end
            end
            screen("beam " .. k, b, string.format("reverse=%s level=%d spark=%s ink=%s", tostring(b.reverse),
                b.level, spark.points.CENTER[2], tostring(ink)))
        end
        beamState("beam as saved")
        casting = true
        cast("UNIT_SPELLCAST_START", 7)
        beamState("beam off, casting")
        casting = false
        cast("UNIT_SPELLCAST_STOP", 7)
        page.settings.xpCast:Set(true)
        page.settings.repCast:Set(true)
        beamState("beam on")
        casting = true
        cast("UNIT_SPELLCAST_START", 7)
        tick()
        beamState("beam player casting")
        casting = false
        cast("UNIT_SPELLCAST_STOP", 7)
        now = now + 1
        tick()
        now = now - 1
        beamState("beam player done")
        castUnit, casting = "target", true
        cast("UNIT_SPELLCAST_START", 7, "target")
        tick()
        beamState("beam target casting")
        -- a new target that is not casting
        casting = false
        for _, f in ipairs(events.PLAYER_TARGET_CHANGED or {}) do
            if f.scripts.OnEvent then f.scripts.OnEvent(f, "PLAYER_TARGET_CHANGED") end
        end
        beamState("beam target changed")
        -- the option switched off mid-cast
        castUnit, casting = "player", true
        cast("UNIT_SPELLCAST_START", 7)
        page.settings.xpCast:Set(false)
        beamState("beam option off")
        -- and on again, the cast still under way
        page.settings.xpCast:Set(true)
        beamState("beam option on mid-cast")
        page.settings.xpCast:Set(false)
        casting = false
        cast("UNIT_SPELLCAST_STOP", 7)
        now = now + 1
        cb.scripts.OnUpdate(cb, 1)
        now = now - 1
        page.settings.repCast:Set(false)
        -- the minimap button drawer: closed, then open each way
        local toggle, drawer = ns.drawerToggle, ns.drawer
        local function glyph()
            local function name(t) return tostring(t and t.texture):match("[^\\]+$") end
            return name(toggle:GetNormalTexture()) .. "/" .. name(toggle:GetPushedTexture())
                .. " lit=" .. tostring(toggle.highlightLocked)
        end
        local function drawerState(tag)
            local names = {}
            for _, f in ipairs(Minimap.all_ or {}) do      -- made there, wherever they are now
                if f.parent == drawer then table.insert(names, f.name) end
            end
            print(tag, "glyph=" .. glyph(), "open=" .. tostring(drawer.shown), "taken=" .. table.concat(names, ","))
            if drawer.shown then
                screen("drawer", drawer, "level=" .. drawer.level)
                for _, name in ipairs({ "BagnonMinimapButton", "LibDBIcon10_Zeta", "LibDBIcon10_Late" }) do
                    local b = _G[name]
                    if b and b.parent == drawer and b.shown then
                        screen(name, b, string.format("scale=%.3f level=%d", b:GetScale(), b.level))
                    end
                end
            end
        end
        screen("drawerToggle", toggle, "level=" .. toggle.level)
        drawerState("drawer closed")
        toggle.scripts.OnClick(toggle)
        drawerState("drawer open")
        -- LibDBIcon re-places a button round the minimap: it goes back
        LibDBIcon10_Zeta:ClearAllPoints()
        LibDBIcon10_Zeta:SetPoint("CENTER", Minimap, "CENTER", 80, 0)
        screen("Zeta re-placed", LibDBIcon10_Zeta)
        page.settings.drawer:Set(2)
        drawerState("drawer up")
        -- an addon hides its button, and one loads late
        BagnonMinimapButton:Hide()
        BagnonMinimapButton.scripts.OnHide(BagnonMinimapButton)
        MinimapButton("LibDBIcon10_Late", 31)
        QuestieLate()
        toggle.scripts.OnClick(toggle)
        toggle.scripts.OnClick(toggle)
        drawerState("drawer rescanned")
        -- a secure button taken makes the line protected: what comes in
        -- combat (an addon loading, a button shown) waits for its end
        drawer.IsProtected = function() return true end
        inCombat = true
        BagnonMinimapButton:Show()
        BagnonMinimapButton.scripts.OnShow(BagnonMinimapButton)
        ns.drawerScan()
        print("drawer in combat", string.format("%.0fx%.0f", drawer.w, drawer.h))
        inCombat = false
        for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
        print("drawer after combat", string.format("%.0fx%.0f", drawer.w, drawer.h))
        drawer.IsProtected = nil
        BagnonMinimapButton:Hide()
        BagnonMinimapButton.scripts.OnHide(BagnonMinimapButton)
        -- the pointer on the open drawer, outside the tray, keeps a faded bar up
        page.settings.visibility:Set(3)
        mouseOver = drawer
        for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
        print("drawer hover", string.format("%.2f", ns.actionBar.alpha or 1))
        mouseOver = false
        -- (2026-11-23, the user's) a flyout open from a bar 1 button keeps
        -- the faded bar whole while the pointer is on it; one from a button
        -- elsewhere, or shut, does not
        do
            local function bar1(tag)
                for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
                local x = ns.extraBarFade
                for _ = 1, 20 do x.scripts.OnUpdate(x, 0.05) end
                print("bar1 flyout " .. tag, string.format("bar1=%.2f extra=%.2f",
                    ns.actionBar.alpha or 1, ns.extraBars.alpha or 1))
            end
            local extraWas = ns.db.extraVisibility
            ns.db.extraVisibility = ns.db.visibility
            local fly = CreateFrame("Frame", "SpellFlyout", UIParent)
            fly:Hide()
            bar1("shut")
            fly:SetParent(ns.actionButtons[1])
            fly:SetPoint("BOTTOM", ns.actionButtons[1], "TOP")
            fly:Show()
            bar1("open from button 1")
            local away = CreateFrame("Button", nil, UIParent)
            fly:SetParent(away)
            fly:ClearAllPoints()
            fly:SetPoint("BOTTOM", away, "TOP")
            bar1("open from elsewhere")
            fly:SetParent(ns.actionButtons[1])
            fly:Hide()
            bar1("shut on button 1")
            SpellFlyout = nil
            if ns.drawer then
                ns.drawer:Show()
                bar1("minimap drawer open")
                ns.drawer:Hide()
                bar1("minimap drawer shut")
            end
            ns.db.extraVisibility = extraWas
        end
        -- in a vehicle, on an override bar, controlling a Steam Tonk: bar 1 whole
        for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
        local out = { string.format("on foot %.2f", ns.actionBar.alpha or 1) }
        for _, k in ipairs({ "UnitInVehicle", "HasOverrideActionBar", "IsPossessBarVisible" }) do
            local was = _G[k]
            _G[k] = function() return true end
            for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
            table.insert(out, string.format("%s %.2f", k, ns.actionBar.alpha or 1))
            _G[k] = was
            for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
        end
        table.insert(out, string.format("out again %.2f", ns.actionBar.alpha or 1))
        print("bar1 driving", table.concat(out, " | "))
        -- faded to nothing on In combat: out of the pointer's way, its
        -- tooltip gone; back the moment it is wanted, before it fades in
        ;(function()
            local b1 = ns.actionButtons[1]
            local never = CreateFrame("Frame", nil, ns.actionBar)
            never:EnableMouse(false)
            local function tick(n) for _ = 1, n or 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end end
            local function untouch(tag)
                print(tag, string.format("alpha=%.2f", ns.actionBar.alpha or 1), "button=" .. tostring(b1:IsMouseEnabled()),
                    "never=" .. tostring(never:IsMouseEnabled()), "tip=" .. tostring(GameTooltip.shown))
            end
            page.settings.visibility:Set(1)
            tick()
            page.settings.visibility:Set(2)
            tick(1)
            GameTooltip:SetOwner(b1, "ANCHOR_RIGHT")
            GameTooltip:Show()
            untouch("bar1 untouchable fading, its tooltip up")
            tick()
            untouch("bar1 untouchable idle")
            for _, f in ipairs(events.PLAYER_REGEN_DISABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_DISABLED") end
            untouch("bar1 untouchable combat starts")
            inCombat = true
            tick()
            untouch("bar1 untouchable in combat")
            inCombat = false
            for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
            tick(1)
            untouch("bar1 untouchable combat over, fading")
            tick()
            untouch("bar1 untouchable combat over")
            local cursor = GetCursorInfo
            GetCursorInfo = function() return "spell", 1 end
            tick(1)
            untouch("bar1 untouchable spell on the cursor")
            GetCursorInfo = cursor
            tick()
            ns.keybinding = true
            tick(1)
            untouch("bar1 untouchable binding keys")
            ns.keybinding = nil
            tick()
            page.settings.visibility:Set(3)
            tick()
            untouch("bar1 untouchable on mouseover")
            -- (2026-12-07, the user's) Fade ticked: faded part way, to its
            -- slider's opacity, and its buttons take the pointer
            page.settings.visibility:Set(2)
            tick()
            untouch("bar1 fade off, idle")
            ns.SetOption("barFade", true)
            ns.SetOption("barFadeAlpha", 0.4)
            tick()
            untouch("bar1 fade to 40%, idle")
            ns.SetOption("barFadeAlpha", 0.15)
            tick()
            untouch("bar1 fade to 15%, idle")
            inCombat = true
            for _, f in ipairs(events.PLAYER_REGEN_DISABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_DISABLED") end
            tick()
            untouch("bar1 fade to 15%, in combat")
            inCombat = false
            for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
            tick()
            ns.SetOption("barFade", false)
            ns.SetOption("barFadeAlpha", 0.3)
            tick()
            untouch("bar1 fade off again")
            page.settings.visibility:Set(3)
            tick()
            -- a protected button: a change asked in combat waits for its end
            page.settings.visibility:Set(2)
            tick()
            b1.IsProtected = function() return true end
            b1.mouseInCombat = nil
            inCombat = true
            page.settings.visibility:Set(3)
            tick()
            untouch("bar1 untouchable protected, asked in combat")
            inCombat = false
            for _, f in ipairs(events.PLAYER_REGEN_ENABLED or {}) do f.scripts.OnEvent(f, "PLAYER_REGEN_ENABLED") end
            untouch("bar1 untouchable protected, combat over")
            print("bar1 untouchable protected set in combat", tostring(b1.mouseInCombat == true))
            b1.IsProtected = nil
            never:Hide()
            never:SetParent(UIParent)
            GameTooltip:Hide()
        end)()
        page.settings.visibility:Set(1)
        for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
        BagnonMinimapButton:Show()
        page.settings.drawer:Set(1)
        toggle.scripts.OnClick(toggle)
        for _, k in ipairs({ "CastingBarFrame", "PlayerCastingBarFrame" }) do
            if _G[k] then print(k .. ".parent", _G[k].parent == ns.hidden and "hidden" or "kept") end
        end
        if ns.pager then
            local p = ns.pager
            screen("pager", p, "parent=" .. tostring(p.parent == ns.actionBar and "bar" or "other")
                .. " level=" .. p.level .. " scale=" .. p:GetScale() .. " text=" .. tostring(p.Text.text))
            for _, k in ipairs({ "UpButton", "DownButton" }) do
                local b, tex = p[k], {}
                for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Disabled" }) do
                    local t = b["Get" .. state .. "Texture"](b)
                    table.insert(tex, (t and t.texture and t.texture:match("[^\\]+$") or "-")
                        .. (t and t.desaturated and "(grey)" or ""))
                end
                screen(k, b, table.concat(tex, " "))
            end
            local t = p.Text
            resolve(t)
            print(string.format("pagerText\t%.1f\t%.1f", t.cx + 612, t.cy + 916))
        else
            print("pager none")
        end
    end
    local adopted = {}
    for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton" }) do
        local n = 0
        for i = 1, 12 do
            local b = _G[prefix .. i]
            if (ns.actionBar and b.parent == ns.actionBar) or (ns.extraBars and b.parent == ns.extraBars) then
                n = n + 1
                if i == 1 or i == 12 then
                    screen(b.name, b, "level=" .. b.level .. " scale=" .. b:GetScale()
                        .. " styled=" .. tostring(b.medaluiIcon ~= nil))
                    if b.HotKey then
                        print(b.name .. ".hotkey", tostring(b.HotKey.text), tostring(b.HotKey.shown))
                    end
                end
            end
        end
        table.insert(adopted, prefix .. "=" .. n)
    end
    print("adopted", table.concat(adopted, " "))
    -- a tenth of a second on every frame that is shown and updating: a
    -- ticker that should be hidden would run over Blizzard's own buttons
    local ticking = 0
    for _, f in ipairs(all) do
        if f.shown and f.scripts.OnUpdate and f ~= ns.barFade and f ~= ns.extraBarFade then
            f.scripts.OnUpdate(f, 0.2)
            ticking = ticking + 1
        end
    end
    print("ticking", ticking)
    for _, bar in ipairs({ "MainActionBar", "MainMenuBar", "MultiBarBottomLeft", "MultiBarBottomRight" }) do
        if _G[bar] then print(bar .. ".parent", _G[bar].parent == ns.hidden and "hidden" or "kept") end
    end
    if not ns.actionBar then return end

    -- the live options, as the panel changes them
    local S = page.settings
    local function v(t) return t.vertex and string.format("%.2f,%.2f,%.2f", t.vertex[1], t.vertex[2], t.vertex[3]) end
    local tex = ns.barPlate
    print("tint", v(tex))
    S.artColor:Set("ff806040")
    print("tint ff806040", v(tex))
    -- the range tint: red only out of range of an enemy target, and the
    -- usable colour back after it (Blizzard's numbers, or the bare icons')
    do
        local b = ActionButton1
        local function range(tag, inRange, hostile, target)
            rangeOf[b.action], targetHostile, hasTarget = inRange, hostile, target
            ActionButton_UpdateRangeIndicator(b, inRange ~= nil, inRange)
            print("range " .. tag, "icon=" .. tostring(v(b.icon)))
        end
        b:UpdateUsable()
        print("range usable", "icon=" .. tostring(v(b.icon)))
        range("enemy out", false, true, true)
        b:UpdateUsable()
        print("range enemy out, usable update", "icon=" .. tostring(v(b.icon)))
        range("enemy in", true, true, true)
        range("friend out", false, false, true)
        range("enemy out again", false, true, true)
        hasTarget = false
        for _, f in ipairs(events.PLAYER_TARGET_CHANGED or {}) do f.scripts.OnEvent(f, "PLAYER_TARGET_CHANGED") end
        print("range target cleared", "icon=" .. tostring(v(b.icon)))
        range("no range check", nil, true, true)
        manaShort[b.action] = true
        b:UpdateUsable()
        range("short of mana, enemy out", false, true, true)
        range("short of mana, enemy in", true, true, true)
        manaShort[b.action] = nil
        -- walking into range with the target held: no event, no usable
        -- update, only the ticker (2026-11-05: with the art it stuck red)
        local function walk(tag, inRange)
            rangeOf[b.action] = inRange
            ns.barTicker.scripts.OnUpdate(ns.barTicker, 0.2)
            print("range " .. tag, "ticker=" .. tostring(ns.barTicker.shown), "icon=" .. tostring(v(b.icon)))
        end
        walk("walked out, ticker", false)
        walk("walked in, ticker", true)
        b:UpdateUsable()
        rangeOf[b.action], targetHostile, hasTarget = nil, true, true
    end
    if ns.pager then
        actionPage = 2
        for _, f in ipairs(events.ACTIONBAR_PAGE_CHANGED or {}) do f.scripts.OnEvent(f, "ACTIONBAR_PAGE_CHANGED") end
        print("page 2", tostring(ns.pager.Text.text))
    end
    local function fire(e)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e) end
    end
    local function settle()
        for _ = 1, 20 do ns.barFade.scripts.OnUpdate(ns.barFade, 0.05) end
        return string.format("%.2f", ns.actionBar.alpha or 1)
    end
    -- what is left of the lower row: its alpha down the parents
    local function low()
        local a, r = 1, ns.barPower
        while r do a, r = a * (r.alpha or 1), r.parent end
        return string.format("%.2f", a)
    end
    local function settleExtra()
        for _ = 1, 20 do ns.extraBarFade.scripts.OnUpdate(ns.extraBarFade, 0.05) end
        return string.format("%.2f", ns.extraBars.alpha or 1)
    end
    for mode = 1, 4 do
        S.visibility:Set(mode)
        local line = {}
        mouseOver, cursor = false, nil
        table.insert(line, "idle=" .. settle() .. "(low=" .. low() .. ")")
        mouseOver = true
        table.insert(line, "hover=" .. settle())
        mouseOver = false
        fire("PLAYER_REGEN_DISABLED")
        table.insert(line, "combat=" .. settle())
        fire("PLAYER_REGEN_ENABLED")
        cursor = "spell"
        table.insert(line, "dragging=" .. settle())
        cursor = nil
        print("visibility " .. mode, table.concat(line, " "))
    end
    S.visibility:Set(1)
    settle()
    S.extraStandIn = CreateFrame("Button", nil, ns.extraBars)     -- a button on the extra bars
    for mode = 1, 4 do
        S.extraVisibility:Set(mode)
        local line = {}
        mouseOver, cursor = false, nil
        table.insert(line, "idle=" .. settleExtra() .. "(bar1=" .. settle() .. ")")
        -- at nothing on In combat, out of the pointer's way (core.lua)
        table.insert(line, "mouse=" .. tostring(S.extraStandIn:IsMouseEnabled()))
        mouseOver = true
        table.insert(line, "hover=" .. settleExtra())
        mouseOver = false
        fire("PLAYER_REGEN_DISABLED")
        table.insert(line, "combat=" .. settleExtra())
        fire("PLAYER_REGEN_ENABLED")
        cursor = "spell"
        table.insert(line, "dragging=" .. settleExtra())
        cursor = nil
        print("extraVisibility " .. mode, table.concat(line, " "))
    end
    TipOutsideCases()
    return
end
return true
