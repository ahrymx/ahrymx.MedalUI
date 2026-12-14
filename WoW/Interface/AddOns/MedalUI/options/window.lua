-- MedalUI's settings window: a sidebar down the left lists the pages
-- under their categories (pages.lua's), each heading with its glyph, with a
-- search over every option above them; the page shown has a header (its
-- title, where it sits, its master's switch) over its options, each group a
-- card of rows under a title band, each row its label, a line saying what
-- it does, and its control at the right. A page whose groups are on two
-- sheets or more has a tab for each under its header, its cards one column
-- across the page; another has its cards in two columns. Modules, the page
-- it opens on, has a card for each part with a master, a tab for each
-- category with one. The head across its top, or the window itself, drags
-- it; where it is left is kept. The grip in its bottom right corner
-- (2026-12-08, the user's) makes it taller or shorter, its top kept still,
-- so more of a page shows; its scale is Overview > General's
-- (optionsScale); both kept too. The
-- footer names the profile being edited and, once an option that waits for
-- one has changed, asks for a reload.
--
-- Built the first time it opens (/mdlui, the minimap button, the button on
-- Options > AddOns > MedalUI); pages.lua says what is on it.
local _, ns = ...
local Tr = ns.L

local UI = ns.OptionsUI
local C = UI.colors

local W, H = 900, 600
-- (2026-12-08, the user's pick B of /workspace/settings-iron-sheet.png:
-- "start making the /mui menu follow the new metallic style") in the iron
-- of the bags and the iron windows (inventory/iron.lua): the window a
-- plate, its head the band with the medallion over the corner, the cross a
-- seated key; the sidebar's words cut in the plate, the page shown a raised
-- key; each section's rows sunk in ink of their own under its heading on
-- the iron; the foot a slim plate, its buttons seated keys, the pit grip
local SIDE_W, BAR_H, FOOT, EDGE = 200, 40, 34, 10 -- the sidebar; the head and footer; in from the plate's edge
local HEAD_TOP, RIGHT = EDGE + BAR_H, 16         -- a page's header: its top, and its right margin
local SEC_GAP, CARD_PAD, BAND_H = 8, 12, 28
local ROW_GAP = 4                       -- between a card's rows
-- a page's header: one plate flush under the window's head, its tabs' tier
-- then, when the page has one, its index's (Header, Chips)
local TAB_H, INDEX_H = 32, 32
-- (2026-12-09, the user's pick 1a of /workspace/tiered-head-mockup.png) the
-- index a timeline: a name a section over a line, a node under each, the
-- gap between names; the line's foot up from the plate's
local CHIP_GAP, LINE_UP = 22, 8
local CART_FILL = { 0.18, 0.145, 0.078, 0.92 }  -- the held tab's cartouche
local HEAD_H = TAB_H
local ITEM_H, CAT_H, SEARCH_H, LINK_H = 28, 42, 26, 20
-- a page under another (Paging): its elbow's groove under its parent's
-- name, its key's left (past the elbow's pit), its name in from the key as
-- a page's is from its own (34 - 20)
local ELBOW_X, SUB_X, KEY_IN = 40, 54, 14
local CARD_H, CARD_GAP = 44, 8
local X = EDGE + SIDE_W + 18            -- the body's left
local HEAD_X = EDGE + SIDE_W            -- the header's rails' left, against the sidebar
local PAD = X - HEAD_X                  -- the rails' words in line with the body
-- (2026-12-08, the user's pick B of /workspace/settings-heads-sheet.png)
-- the header's plaque: a lane cut in the plate over it, in line with the
-- sections' heading lanes (the page's width, 2 in from each side)
local LANE_L, LANE_R = PAD + 3, RIGHT + 13 - EDGE
local GREEN = { 0.42, 0.78, 0.36 }
local SCALE_MIN, SCALE_MAX = 0.7, 1.6   -- the window's scale (optionsScale; and the screen's size)
local H_MIN = 480                       -- the shortest the grip makes it
local GRIP = 14                         -- the grip in its bottom right corner
local I = ns.iron
local ROUND = ns.media .. "strips\\round"
local MEDAL, NUDGE = 46, 3              -- the head's medallion, up and out over the corner (the bags')
local GOLD_L = ns.gold.light            -- the iron's gold
local CUT = { 0.8, 0.77, 0.67 }         -- engraved words on a key (the shell's IRON_DIM)

-- a line cut in the iron or the ink, across owner at y down from its top
-- (or anchored after): dark, a faint lit lip under it
local function Cut(owner, layer, sub)
    local f = CreateFrame("Frame", nil, owner)
    f:SetHeight(2)
    local dark = f:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    dark:SetColorTexture(0, 0, 0, 0.6)
    dark:SetPoint("TOPLEFT")
    dark:SetPoint("TOPRIGHT")
    dark:SetHeight(1)
    local lit = f:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    lit:SetColorTexture(1, 0.95, 0.85, 0.08)
    lit:SetPoint("BOTTOMLEFT")
    lit:SetPoint("BOTTOMRIGHT")
    lit:SetHeight(1)
    f.dark, f.lit = dark, lit
    return f
end

-- (2026-12-13, the user's: "Remove this glow effect ... just border
-- highlight") the held mark: a 1 px gold border round the key (region, or
-- owner), hidden; once a soft gold light under its words
local function Glow(owner, region)
    return ns.reskin.Border(owner, region or owner)
end

-- a button (UI.Button's: its states, its press) as a seated iron key: its
-- box and edge gone, its words cut; primary (the footer's Reload UI while
-- a reload waits) its words gold, the held glow under them
local function IronKey(b)
    b.bg:SetAlpha(0)
    for _, t in ipairs(b.edge) do t:SetAlpha(0) end
    I.Keyed(b)
    I.Cut(b.text)
    b.held = Glow(b)
    local show = b.Show_
    function b:Show_(state)
        show(self, state)
        local primary = self.style == "primary"
        local c = self.off and C.dim or primary and GOLD_L or state == "rest" and CUT or C.text
        self.text:SetTextColor(c[1], c[2], c[3])
        self.held:SetShown(primary and not self.off)
    end
    b:Show_(b.state or "rest")
    return b
end

-- a section's rows sunk in ink of their own, under its heading (pick B):
-- the well a frame at the section's own level (its rows over it), shown
-- while it is open. (2026-12-09, the user's pick B of /workspace/wells-
-- mockup.png) under the heading's raised cap, set in from its ends, the
-- cap's shadow falling into it.
local function Sunk(s)
    local w = CreateFrame("Frame", nil, s)
    w:SetPoint("TOPLEFT", 6, -BAND_H)
    w:SetPoint("BOTTOMRIGHT", -6, 2)
    w:SetFrameLevel(s:GetFrameLevel())
    w.sunk = I.Sunk(w, w)
    w.shadow = I.CapShadow(w, w)
    return w
end

local pages        -- pages.lua's, built at login
local categories
local window, side, nav, navChild, search, body, scroll, thumb, flash
local openHeard = {}                    -- ns.OnOptionsOpen's
local finds        -- a search's page: the sections it matched, lent by their own
local footProfile, footReload, footDot, footChip, footButton
local built = {}   -- page frames by path ("general", "console/unit")
ns.optionPages = built
local current      -- the path shown
local lastTab = {} -- each tabbed page's tab, by page id
local lastIn = {}  -- each category's item last shown, by name
local reloadAt     -- what the reload options were at login
local controls = {}
ns.optionControls = controls
local place = {}   -- each path's category and sidebar item
local index = {}   -- what search looks through
local query        -- what it is looking for, while it shows what it found
local results = {}

-- ------------------------------------------------------------ pages
local function Find(path)
    local id, tab = tostring(path):match("^([^/]+)/?(.*)$")
    for _, page in ipairs(pages) do
        if page.id == id then
            if not page.tabs then return page, nil end
            tab = tab ~= "" and tab or lastTab[id] or page.tabs[1].id
            for _, t in ipairs(page.tabs) do
                if t.id == tab then return page, t end
            end
            return page, page.tabs[1]
        end
    end
end

local function Each(fn)
    for _, page in ipairs(pages) do
        if page.tabs then
            for _, tab in ipairs(page.tabs) do fn(tab, page.id .. "/" .. tab.id, page, tab) end
        else
            fn(page, page.id, page, nil)
        end
    end
end

-- A sidebar item's name.
local function ItemName(item)
    local page, tab = Find(item)
    if not page then return item end
    return tab and tab.name or page.name
end

-- A category of one page named as it is (the Overhead): its heading opens
-- the page, no row under it, and the crumb says the name once.
local function Single(cat)
    return #cat.items == 1 and ItemName(cat.items[1]) == cat.name
end

-- A tab's parent (a tab `under` another, as Paging under Action Bars): its
-- name, for the crumb, or nil.
local function Parent(item)
    local page, tab = Find(item)
    if not (tab and tab.under) then return nil end
    for _, t in ipairs(page.tabs) do
        if t.id == tab.under then return t.name end
    end
end

-- A sheet's name: its page's own (Party's "Position & look"), or the
-- vocabulary's (pages.lua's OPTION_SHEETS).
local function SheetName(content, id)
    if content.sheetNames and content.sheetNames[id] then return content.sheetNames[id] end
    for _, sh in ipairs(ns.OPTION_SHEETS) do
        if sh[1] == id then return sh[2] end
    end
    return id
end

-- Where an option is, for search: "Console > Action Bars > Elements > Text".
local function Where(path, title, sheet)
    local at = place[path]
    local up = at and Parent(at.item)
    local w = at and (at.cat.name .. " > " .. (up and (up .. " > ") or "") .. ItemName(at.item)) or path
    if at and Single(at.cat) then w = at.cat.name end
    if sheet then w = w .. " > " .. sheet end
    return title and (w .. " > " .. title) or w
end

-- (the dashboard's tiles) a path's name, its category's name and glyph; nil
-- where no page has it
function ns.OptionsItem(path)
    local page, tab = Find(path)
    if not page then return end
    local at = place[tab and (page.id .. "/" .. tab.id) or page.id]
    local up = at and Parent(at.item)
    return { name = tab and tab.name or page.name, cat = at and (up or at.cat.name) or nil,
        glyph = at and at.cat.glyph or nil }
end

-- Every path's category and item.
local function Places()
    for _, cat in ipairs(categories) do
        for _, item in ipairs(cat.items) do
            local page, tab = Find(item)
            if page then
                place[tab and (page.id .. "/" .. tab.id) or page.id] = { cat = cat, item = item }
            end
        end
    end
end

-- The options that take effect after a reload, and the profile: what they
-- were at login.
local function ReloadKeys(fn)
    fn("consoleProfile")
    Each(function(content)
        if content.master and content.master.reload then fn(content.master.key) end
        for _, group in ipairs(content.groups) do
            if group.switch and group.switch.reload then fn(group.switch.key) end
            for _, item in ipairs(group.items) do
                if item.reload then fn(item.key) end
            end
        end
    end)
end
local function NeedsReload()
    local needs = false
    ReloadKeys(function(key)
        if ns.db[key] ~= reloadAt[key] then needs = true end
    end)
    return needs
end

-- ------------------------------------------------------------ a page
-- An option's control: in a section's row (row true), or a header's switch
-- (row "switch", label by it).
local function Control(parent, spec, width, row, label)
    local c
    if row == "switch" then
        c = UI.Switch(parent, spec, label)
    elseif spec.kind == "check" then
        c = UI.Check(parent, spec, width, row)
    elseif spec.kind == "choice" then
        -- two or three short answers, side by side, in a row with room
        if row == true and UI.Segmentable(spec, width) then
            c = UI.Segment(parent, spec, width)
        else
            c = UI.Choice(parent, spec, width, row)
        end
    elseif spec.kind == "color" then
        c = UI.Color(parent, spec, width, row)
    elseif spec.kind == "slider" then
        c = UI.Slider(parent, spec, width, row)
    elseif spec.kind == "key" then
        c = UI.Key(parent, spec, width)
    elseif spec.kind == "note" then
        c = UI.Note(parent, spec, width)
    elseif spec.kind == "sub" then
        c = UI.Sub(parent, spec, width)
    elseif spec.kind == "grid" then
        c = UI.Grid(parent, spec, width)
    elseif spec.kind == "ledger" then
        c = UI.Ledger(parent, spec, width)
    elseif spec.kind == "order" then
        c = UI.Order(parent, spec, width)
    elseif spec.kind == "text" then
        c = UI.Text(parent, spec, width, row)
    else
        c = UI.Button(parent, spec.label, math.min(width, 200), 24, spec.click, spec.tip)
    end
    -- a control drawn greyed while another option is off, or while its
    -- page's own test says no (spec.needs; content.enabled) unless it is
    -- for every profile there (spec.always)
    c.needs, c.always, c.can = spec.needs, spec.always, spec.can
    -- a key control is found by its binding's name
    if spec.key or spec.command then controls[spec.key or spec.command] = c end
    return c
end

local ShowSheet, SetVariant
local Layout, Found, Thumb, Choose, Whens   -- (folding, the chips: defined further down)

-- The index (2026-12-09, the user's pick 1a): the header plate's lower
-- tier, each section by name (its title up to a ":") over a timeline, when
-- there are three or more; a click opens its section there and scrolls to
-- it. The section in view is lit (ns.LightChips). Names past the tier's
-- right go in a "+N" word's list.
local restMenu      -- the "+N" list (I.Menu), made on its first click
local function Chips(f)
    local head = f.head
    f.chips = f.chips or {}
    local shown = {}
    for _, sec in ipairs(f.sections) do
        if sec.chipName and (not f.sheet or sec.sheet == f.sheet) and (not sec.variant or sec.variant == f.variant) then
            table.insert(shown, sec)
        end
    end
    -- (2026-12-13, the user's rule) a page laid out as cards of its own
    -- (f.cardLayout: General, Modules, the Dashboard, Tutorials) has no index
    local on = #shown >= 3 and not f.cardLayout
    local y = -(TAB_H + 11)             -- the names' middle, over the timeline
    head.indexOn = on
    head.rule:SetShown(on)
    head.stepShade:SetShown(on)
    head:SetHeight(TAB_H + (on and INDEX_H or 0))
    local x = PAD + 12
    local room = head:GetWidth()
    if not room or room <= 0 then room = W - HEAD_X - EDGE end
    room = room - (RIGHT - EDGE)
    -- how many fit: all, or as many as leave room for the "+N"
    head.measure = head.measure or UI.Plain(head, 12)
    head.measure:Hide()
    local function Width(name)
        head.measure:SetText(name)
        return math.ceil(head.measure:GetStringWidth() or 0) + 4
    end
    local fit, used = 0, x
    for i, sec in ipairs(on and shown or {}) do
        local nw = Width(sec.chipName)
        if used + nw > room then break end
        fit, used = i, used + nw + CHIP_GAP
    end
    if on and fit < #shown then
        fit, used = 0, x
        for _, sec in ipairs(shown) do
            local nw = Width(sec.chipName)
            if used + nw + CHIP_GAP + Width("+" .. #shown) + 24 > room then break end
            fit, used = fit + 1, used + nw + CHIP_GAP
        end
    end
    for i, sec in ipairs(on and shown or {}) do
        local b = f.chips[i]
        if not b then
            b = CreateFrame("Button", nil, head)
            b:SetHeight(INDEX_H - 4)
            b.text = I.Engrave(UI.Plain(b, 13, C.dim))
            b.text:SetPoint("CENTER", 0, 0)
            -- its node on the timeline (b.dot): a dot past, a ring ahead;
            -- the one in view a jewel (2026-12-13: no glow under it)
            local function Round(size, sub)
                local t = head:CreateTexture(nil, "ARTWORK", nil, sub)
                t:SetTexture(ns.media .. "strips\\round")
                t:SetSize(size, size)
                return t
            end
            b.dot = Round(7, 2)
            b.hole = Round(4, 3)
            b.hole:SetVertexColor(0.086, 0.078, 0.067, 1)
            b.ring = Round(11, 4)
            b.ring:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3], 1)
            b.well = Round(8, 5)
            b.well:SetVertexColor(0.118, 0.094, 0.055, 1)
            b.gem = Round(5, 6)
            b.gem:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3], 1)
            b:SetScript("OnClick", function(self)
                Choose({ path = f.path, section = self.section, control = self.section })
            end)
            b:SetScript("OnEnter", function(self)
                self.text:SetTextColor(C.text[1], C.text[2], C.text[3])
            end)
            b:SetScript("OnLeave", function() ns.LightChips() end)
            f.chips[i] = b
        end
        b.section = sec
        b.text:SetText(sec.chipName)
        local bw = math.ceil(b.text:GetStringWidth() or 0) + 4
        b:SetWidth(bw)
        b:ClearAllPoints()
        b:SetPoint("LEFT", head, "TOPLEFT", x, y)
        local fits = i <= fit
        b:SetShown(fits)
        b.nodeX = x + bw / 2
        for _, t in ipairs({ b.dot, b.hole, b.ring, b.well, b.gem }) do
            t:ClearAllPoints()
            t:SetPoint("CENTER", head, "TOPLEFT", b.nodeX, -(TAB_H + INDEX_H - LINE_UP))
        end
        b.dot:SetShown(fits)
        if fits then x = x + bw + CHIP_GAP end
    end
    -- the timeline: from the first node to past the last name (the "+N" too)
    head.lineFrom = on and f.chips[1] and f.chips[1].nodeX or nil
    head.lineTo = x
    -- the rest, in a list under a "+N"
    local rest = on and #shown - fit or 0
    if rest > 0 and not head.rest then
        local r = CreateFrame("Button", nil, head)
        r:SetHeight(INDEX_H - 4)
        r.text = I.Engrave(UI.Plain(r, 12, C.gold))
        r.text:SetPoint("CENTER", 0, 0)
        -- (2026-12-09, the user's) its list on the iron menu, under it
        r:SetScript("OnClick", function(self)
            local items = {}
            for i = self.fit + 1, #self.secs do
                local sec = self.secs[i]
                items[#items + 1] = { label = sec.chipName,
                    Click = function() Choose({ path = f.path, section = sec, control = sec }) end }
            end
            restMenu = restMenu or I.Menu({ name = "MedalUIOptionsIndexMenu", width = 200 })
            restMenu.Open(Tr["More sections"], items, self)
        end)
        r:SetScript("OnEnter", function(self)
            self.text:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3])
        end)
        r:SetScript("OnLeave", function(self) self.text:SetTextColor(C.gold[1], C.gold[2], C.gold[3]) end)
        head.rest = r
    end
    if head.rest then
        head.rest.secs, head.rest.fit = shown, fit
        head.rest:SetShown(rest > 0)
        if rest > 0 then
            head.rest.text:SetText("+" .. rest)
            head.rest:SetWidth(math.ceil(head.rest.text:GetStringWidth() or 0) + 4)
            head.rest:ClearAllPoints()
            head.rest:SetPoint("LEFT", head, "TOPLEFT", x, y)
        end
    end
    for i = (on and #shown or 0) + 1, #f.chips do
        local b = f.chips[i]
        b:Hide()
        for _, t in ipairs({ b.dot, b.hole, b.ring, b.well, b.gem }) do t:Hide() end
    end
    if head.rest and head.rest:IsShown() then head.lineTo = x + head.rest:GetWidth() + 6 end
    local ly = -(TAB_H + INDEX_H - LINE_UP)
    for _, t in ipairs({ head.lineCut, head.lineOn, head.lineOff, head.lineFade }) do t:ClearAllPoints() end
    if on and head.lineFrom then
        head.lineCut:SetPoint("LEFT", head, "TOPLEFT", head.lineFrom, ly - 1)
        head.lineCut:SetPoint("RIGHT", head, "TOPLEFT", head.lineTo, ly - 1)
        head.lineFade:SetPoint("LEFT", head, "TOPLEFT", head.lineTo, ly)
        head.lineFade:SetWidth(18)
    end
    head.lineCut:SetShown(on and head.lineFrom ~= nil)
    head.lineFade:SetShown(on and head.lineFrom ~= nil)
    ns.LightChips()
end

-- the name of the section at the scroll's top lit, the rest dim
function ns.LightChips()
    local f = current and built[current]
    if not (f and f.chips and scroll) then return end
    local at = scroll:GetVerticalScroll() or 0
    local view = scroll:GetHeight() or 0
    local lit
    for _, b in ipairs(f.chips) do
        if b:IsShown() and b.section and b.section.top then
            if not lit or b.section.top <= at + 4 then lit = b end
        end
    end
    -- the section last opened, while its heading is in view: a page that
    -- cannot scroll it to the top (its foot) still lights it
    local fs = f.focus
    if fs and fs.top and fs.top >= at - 4 and fs.top <= at + view - BAND_H then
        for _, b in ipairs(f.chips) do
            if b:IsShown() and b.section == fs then lit = b end
        end
    end
    -- (pick 1a) the timeline: gold up to the one in view, faint past it;
    -- the nodes behind it gold dots, it a jewel, those ahead rings
    local seen, litX = true, nil
    for _, b in ipairs(f.chips) do
        local on = b == lit
        local shown = b:IsShown()
        local t = on and GOLD_L or C.dim
        b.text:SetTextColor(t[1], t[2], t[3])
        b.ring:SetShown(shown and on)
        b.well:SetShown(shown and on)
        b.gem:SetShown(shown and on)
        b.dot:SetShown(shown and not on)
        b.hole:SetShown(shown and not on and not seen)
        local c = seen and C.gold or C.goldDark
        b.dot:SetVertexColor(c[1], c[2], c[3], 1)
        if on then seen, litX = false, b.nodeX end
    end
    local head = f.head
    if not (head and head.lineOn) then return end
    local ly = -(TAB_H + INDEX_H - LINE_UP)
    local from, to = head.lineFrom, head.lineTo
    local live = from and to and head.lineCut:IsShown()
    litX = litX or from
    head.lineOn:ClearAllPoints()
    head.lineOff:ClearAllPoints()
    if live then
        head.lineOn:SetPoint("LEFT", head, "TOPLEFT", from, ly)
        head.lineOn:SetPoint("RIGHT", head, "TOPLEFT", litX, ly)
        head.lineOff:SetPoint("LEFT", head, "TOPLEFT", litX, ly)
        head.lineOff:SetPoint("RIGHT", head, "TOPLEFT", to, ly)
    end
    head.lineOn:SetShown(live and litX > from or false)
    head.lineOff:SetShown(live and to > litX or false)
end

-- (2026-12-13, the user's: the Quests page's Zone tab sheet "if enabled")
-- a section is there while its group's when says so (none: always)
local function Present(sec)
    return not sec.when or sec.when() and true or false
end

-- The tabs shown: each sheet with a section of the variant shown, left to
-- right; the one shown in its cartouche.
local function Strip(f)
    local x = PAD + 4
    for _, b in ipairs(f.tabs or { f.head.only }) do
        local any = b == f.head.only
        for _, sec in ipairs(f.sections) do
            if sec.sheet == b.sheet and (not sec.variant or sec.variant == f.variant) and Present(sec) then
                any = true
            end
        end
        b.any = any
        b:SetShown(any)
        if any then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", f.head, "TOPLEFT", x, -5)
            x = x + b:GetWidth() + 2
        end
        local on = b.sheet == f.sheet
        b.foot:SetShown(on)
        for _, e in ipairs(b.sides) do e:SetShown(on) end
        local c = on and GOLD_L or C.dim
        b.text:SetTextColor(c[1], c[2], c[3])
    end
    Chips(f)
end

-- A page's header, over its body (2026-11-26: no title and no crumb, the
-- sidebar says where it is): a plate flush under the window's head, its
-- upper tier its sheets' tabs at the
-- left (a page of no sheets: one tab, its name); at its right its master's
-- switch, the variant's switch or an aside (Simulate), and a (?) holding the
-- rest of its intro, its own scope and where else its options are. Under
-- it, the index's rail (Chips). Shown with its page.
-- a header plate's shadow on the page under it (a page's, search's)
local function PlateDrop(head)
    local t = I.CapShadow(head, head.plaque)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", head.plaque, "BOTTOMLEFT", 2, 0)
    t:SetPoint("TOPRIGHT", head.plaque, "BOTTOMRIGHT", -2, 0)
    t:SetHeight(3)
    return t
end

local function Header(f, content, path, page, tab)
    local head = CreateFrame("Frame", nil, window)
    head:SetPoint("TOPLEFT", window, "TOPLEFT", HEAD_X, -HEAD_TOP)
    head:SetPoint("TOPRIGHT", window, "TOPRIGHT", -EDGE, -HEAD_TOP)
    head:SetHeight(HEAD_H)
    head.plaque = CreateFrame("Frame", nil, head)
    head.plaque:SetPoint("TOPLEFT", LANE_L, 0)
    head.plaque:SetPoint("BOTTOMRIGHT", -LANE_R, 0)
    -- (2026-12-09, the user's pick 1a of /workspace/tiered-head-mockup.png)
    -- one plate standing off the page: the tabs on its upper tier, a step
    -- down (its dark foot, its shadow falling onto the lower) to the
    -- index's timeline; the plate's own shadow on the page under it
    head.lane = I.Cap(head, head.plaque)
    head.upper = UI.Fill(head, "BACKGROUND", { 1, 0.94, 0.82, 0.045 }, -3)
    head.upper:SetPoint("TOPLEFT", head.plaque, "TOPLEFT", 1, -1)
    head.upper:SetPoint("TOPRIGHT", head.plaque, "TOPRIGHT", -1, -1)
    head.upper:SetHeight(TAB_H - 1)
    head.drop = PlateDrop(head)
    head.stepShade = I.CapShadow(head, head.plaque)
    head.stepShade:ClearAllPoints()
    head.stepShade:SetPoint("TOPLEFT", head.plaque, "TOPLEFT", 1, -TAB_H)
    head.stepShade:SetPoint("TOPRIGHT", head.plaque, "TOPRIGHT", -1, -TAB_H)
    head.stepShade:SetHeight(4)
    head.stepShade:Hide()
    -- the timeline: gold to the one in view, faint past it, fading out
    -- after the last; under it a dark line, cut
    local function Line(sub, col)
        local t = UI.Fill(head, "ARTWORK", col, sub)
        t:SetHeight(1)
        t:Hide()
        return t
    end
    head.lineCut = Line(0, { 0, 0, 0, 0.63 })
    head.lineOn = Line(1, { C.gold[1], C.gold[2], C.gold[3], 1 })
    head.lineOff = Line(1, { C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.47 })
    head.lineFade = Line(1, { C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.47 })
    if head.lineFade.SetGradient and CreateColor then
        head.lineFade:SetColorTexture(1, 1, 1, 1)
        head.lineFade:SetGradient("HORIZONTAL", CreateColor(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.47),
            CreateColor(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0))
    end
    local at = place[path]
    head.name = at and ItemName(at.item) or (tab and tab.name or page.name)
    -- the page's own scope, where it is not its category's (under its name in the sidebar)
    local scope = content.scope ~= (at and at.cat.scope) and content.scope or nil
    local more = content.more and content.also and (content.more .. "\n\n" .. content.also)
        or content.more or content.also
    if scope then more = more and (scope .. ".\n\n" .. more) or (scope .. ".") end
    local right = {}   -- the strip's right, from the edge in
    if content.master then
        local m = Control(head, content.master, nil, "switch", Tr["Enabled"])
        f.master = m
        table.insert(f.controls, m)
        table.insert(right, m)
    end
    local function Tab(id, name)
        local b = CreateFrame("Button", nil, head)
        b.sheet, b.name = id, name
        -- inside the upper tier, clear of its step; its name cut in the
        -- plate, gold while held, brighter under the pointer
        b:SetHeight(TAB_H - 9)
        b.sides = {}
        b.text = I.Engrave(UI.Serif(b, 15, C.dim))
        b.text:SetPoint("CENTER", 0, 0)
        b.text:SetText(name)
        b:SetWidth(math.ceil(b.text:GetStringWidth()) + 28)
        -- (pick 1a) the held one in a cartouche on the upper tier: a dark
        -- warm plate, a gold edge, its corners cut (b.foot its plate, the
        -- edge's pieces in b.sides, shown with it)
        b.foot = UI.Fill(b, "BACKGROUND", CART_FILL, 3)
        b.foot:SetPoint("TOPLEFT", 1, -1)
        b.foot:SetPoint("BOTTOMRIGHT", -1, 1)
        local g, k = C.gold, 3
        local function Edge(...)
            local t = UI.Fill(b, "BORDER", { g[1], g[2], g[3], 1 }, 1)
            local pts = { ... }
            for i = 1, #pts, 3 do t:SetPoint(pts[i], pts[i + 1], pts[i + 2]) end
            table.insert(b.sides, t)
            return t
        end
        Edge("TOPLEFT", k, 0, "TOPRIGHT", -k, 0):SetHeight(1)
        Edge("BOTTOMLEFT", k, 0, "BOTTOMRIGHT", -k, 0):SetHeight(1)
        Edge("TOPLEFT", 0, -k, "BOTTOMLEFT", 0, k):SetWidth(1)
        Edge("TOPRIGHT", 0, -k, "BOTTOMRIGHT", 0, k):SetWidth(1)
        -- each corner's cut: a step of two pixels across it
        for _, c in ipairs({ { "TOPLEFT", 1, -1 }, { "TOPRIGHT", -1, -1 }, { "BOTTOMLEFT", 1, 1 },
            { "BOTTOMRIGHT", -1, 1 } }) do
            local sx, sy = c[2], c[3]
            Edge(c[1], sx, sy * 2):SetSize(1, 1)
            Edge(c[1], sx * 2, sy):SetSize(1, 1)
        end
        for _, t in ipairs(b.sides) do t:Hide() end
        return b
    end
    if not f.sheets then
        -- the page's one tab, its name: lit, nothing to switch to
        head.only = Tab(nil, head.name)
    end
    if f.sheets then
        f.tabs = {}
        for _, id in ipairs(f.sheets) do
            local b = Tab(id, SheetName(content, id))
            b:SetScript("OnClick", function(self) ShowSheet(f, self.sheet) end)
            b:SetScript("OnEnter", function(self)
                if f.sheet ~= self.sheet then
                    self.text:SetTextColor(C.text[1], C.text[2], C.text[3])
                end
            end)
            b:SetScript("OnLeave", function()
                Strip(f)
            end)
            table.insert(f.tabs, b)
        end
        -- at the tabs' right: which variant the rows edit (Party: the
        -- console's or the group frame's), or the page's aside (Simulate)
        local aside
        if content.variants then
            local spec = { kind = "choice", label = Tr["Editing"], choices = content.variants, line = false,
                tip = Tr["Which party frames the options below set."],
                get = function() return f.variant end,
                set = function(v) SetVariant(f, v) end }
            aside = UI.Segment(head, spec, UI.TextWidth(spec.label) + 12 + UI.SegmentTotal(spec))
            aside.always = true
            f.variantSeg = aside
            table.insert(f.controls, aside)
        elseif content.aside then
            aside = Control(head, content.aside, nil, "switch", Tr["Simulate"])
            table.insert(f.controls, aside)
            table.insert(index, { label = content.aside.label, path = path, control = aside, where = Where(path) })
        end
        if aside then table.insert(right, aside) end
        f.aside = aside
    end
    if more then
        local q = CreateFrame("Button", nil, head)
        q:SetSize(22, 16)
        q.text = I.Engrave(UI.Plain(q, 12, C.gold))
        q.text:SetPoint("CENTER", 0, 0)
        q.text:SetText("(?)")
        q.tip = more
        q:SetScript("OnEnter", function(self)
            self.text:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3])
            UI.Tip(self, head.name, self.tip)
        end)
        q:SetScript("OnLeave", function(self)
            self.text:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
            if GameTooltip then GameTooltip:Hide() end
        end)
        head.more = q
        table.insert(right, q)
    end
    -- the rail's right: each left of the one before, in line with the tabs
    local last
    for _, c in ipairs(right) do
        c:ClearAllPoints()
        if last then
            c:SetPoint("RIGHT", last, "LEFT", -10, 0)
        else
            c:SetPoint("RIGHT", head, "TOPRIGHT", -(LANE_R + 8), -(TAB_H / 2 + 2))
        end
        last = c
    end
    -- between the plate's tiers, under the tabs: the upper tier's dark
    -- foot (shown with the index)
    local rule = Cut(head)
    rule:SetPoint("TOPLEFT", LANE_L + 1, -(TAB_H - 1))
    rule:SetPoint("TOPRIGHT", -(LANE_R + 1), -(TAB_H - 1))
    rule:Hide()
    head.rule = rule
    head:Hide()
    f.head = head
end

-- A frame's own choice over a shared option (settings.lua's SHARED): a
-- small "Own" left of its control, while it has one; a click puts it back
-- on the shared value, which it then follows.
local function Own(row, spec)
    local shared = ns.SharedOf(spec.key)
    local b = UI.Button(row, Tr["Own"], 38, 16, function()
        ns.SetOption(spec.key, ns.db[shared])
    end, Tr["This one's own choice, over Shared's. Click to follow Shared again."])
    b.text:SetFont(b.text:GetFont(), 10)
    -- left of the control: a dropdown's box, a segment's answers, a pill
    local box = not row.stacked and (row.button or row.box or row.track)
    local room = box and box:GetWidth() or spec.kind == "choice" and UI.CHOICE_W or 16
    b:SetPoint("RIGHT", row, "RIGHT", -(room + 8), 0)
    local refresh = b.Refresh
    function b:Refresh(enabled)
        refresh(self, enabled)
        self:SetShown(ns.OptionOwn(spec.key))
    end
    b.always = true
    return b
end

-- ------------------------------------------------------------ folding
-- (2026-11-25, the user's pick C of the "Settings" mockups) a section
-- folds to its heading: a click on the heading (its caret at the left)
-- folds or opens it. (2026-12-08, the user: "have sections collapsed by
-- default, remember which are open") each starts folded; the window keeps
-- which are open (optionsOpen, by page and title), across reloads. A link,
-- a chip or a search opens one for that look only (peek), never saving it.
local function Shut(s) return s.folded and not s.peek end

local function Refold(s)
    local f = s:GetParent()
    if f == finds then
        Found(true)
    else
        Layout(s.home or f)
    end
    Thumb()
end

local function FoldSection(s, on)
    s.folded, s.peek = on and true or false, nil
    local saved = type(ns.db.optionsOpen) == "table" and ns.db.optionsOpen or {}
    saved[s.foldKey] = not on and true or nil
    ns.db.optionsOpen = next(saved) and saved or false
    -- (2026-12-09, the user's: "the index node doesn't always track to the
    -- corresponding section") the one opened is the index's while it is in
    -- view (ns.LightChips); shut, the scroll's again
    local f = s:GetParent()
    if f then
        if not on then f.focus = s elseif f.focus == s then f.focus = nil end
    end
    Refold(s)
    ns.LightChips()
end
ns.OptionsFold = FoldSection

-- the heading's fold: its caret, and a button across it (short of
-- whatever sits at its right, room wide)
local TITLE_OVER = { 0.98, 0.91, 0.72 }   -- a section's title under the pointer: its gold, warmed toward white
local function Folds(s, key, room)
    s.foldKey = key
    local saved = ns.db.optionsOpen
    s.folded = not (type(saved) == "table" and saved[key])
    s.caret = s:CreateTexture(nil, "OVERLAY")
    s.caret:SetTexture(ns.media .. "strips\\chevron-down")
    UI.Crop(s.caret)
    s.caret:SetSize(12, 12)
    s.caret:SetPoint("CENTER", s, "TOPLEFT", CARD_PAD + 4, -BAND_H / 2)
    s.caret:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    local b = CreateFrame("Button", nil, s)
    b:SetPoint("TOPLEFT", 0, 0)
    b:SetPoint("TOPRIGHT", -(room or 0), 0)
    b:SetHeight(BAND_H)
    -- (2026-12-09, the user's: "remove the mouseover fade on the title
    -- plates, instead softly highlight the text") under the pointer the
    -- title warms toward white and the caret lights; the plate stays as it is
    b:SetScript("OnClick", function() FoldSection(s, not Shut(s)) end)
    b:SetScript("OnEnter", function()
        s.over = true
        if s.title then s.title:SetTextColor(TITLE_OVER[1], TITLE_OVER[2], TITLE_OVER[3]) end
        s.caret:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3], 1)
    end)
    b:SetScript("OnLeave", function()
        s.over = nil
        if s.title then s.title:SetTextColor(GOLD_L[1], GOLD_L[2], GOLD_L[3]) end
        local c = Shut(s) and C.dim or C.gold
        s.caret:SetVertexColor(c[1], c[2], c[3], 1)
    end)
    s.foldButton = b
end

-- the caret's turn: down while open, right while folded
local function Caret(s)
    if not s.caret then return end
    local shut = Shut(s)
    s.caret:SetRotation(shut and math.pi / 2 or 0)
    local c = s.over and GOLD_L or shut and C.dim or C.gold
    s.caret:SetVertexColor(c[1], c[2], c[3], 1)
end

-- a choice's answer as the list shows it
local function Answer(spec)
    local v = UI.Get(spec)
    for _, ch in ipairs(spec.list and spec.list() or spec.choices or {}) do
        if ch[1] == v then return ch[2] end
    end
end

-- A group as a card, a step lighter than the page: its heading holding
-- its caret, its title, its chip (where a variant's options are kept)
-- and, on the right, what is in it (folded: its first choice's answer and
-- how many options) and the switch its rows need; open, a hairline under
-- it, its tip, then an option a row, a hairline between them. A gold bar
-- runs down its left while its switch is on; a row lifts under the
-- pointer. A group of one choice or button and nothing else is one line,
-- its control in its heading, with nothing to fold. sheet: its sheet's
-- name, for search's crumb.
-- (2026-12-08, the user's pick B of /workspace/section-tabs-sheet.png: "some
-- option wells, such as long resource bar, are too full of options. Maybe
-- it could be improved with indexed tabs under the sections title?") a
-- section's items may be split by { kind = "tab", title, tip } marks: the
-- items before the first always shown, then a row of seated keys, one a
-- tab, and only the held tab's rows (its tip over them). The held one is
-- kept by section (optionsTabs); a search or a link to an option in
-- another tab holds that one for the look.
local TAB_KEY_H = 22
local function HoldTab(s, i, keep)
    s.held = i
    if keep and s.foldKey then
        local saved = type(ns.db.optionsTabs) == "table" and ns.db.optionsTabs or {}
        saved[s.foldKey] = i > 1 and i or nil
        ns.db.optionsTabs = next(saved) and saved or false
    end
    for n, b in ipairs(s.tabbar.keys) do b.Lit(n == i) end
end
-- (2026-12-13, the user's: "improve the tab row. It looks a little
-- janky") the row runs the card's width, its keys sharing it evenly in one
-- recess, a rule under it; the held key seated iron with a line of the
-- theme's colour along its foot, no box round it
local TAB_LINE = 2
local function TabBar(s, tabs, width)
    local bar = CreateFrame("Frame", nil, s)
    bar:SetSize(width, TAB_KEY_H + 4)
    bar.keys = {}
    local need = 0
    for _, t in ipairs(tabs) do
        local probe = UI.Serif(bar, 12, C.dim)
        probe:SetText(t.title)
        need = math.max(need, math.ceil(probe:GetStringWidth() or 0) + 30)
        probe:Hide()
    end
    local keyW = math.max(need, math.floor((width - 4) / #tabs))
    for i, t in ipairs(tabs) do
        local b = CreateFrame("Button", nil, bar)
        b.text = I.Engrave(UI.Serif(b, 12, C.dim))
        b.text:SetPoint("CENTER", 0, 1)
        b.text:SetText(t.title)
        b:SetSize(i == #tabs and (width - 4 - keyW * (#tabs - 1)) or keyW, TAB_KEY_H)
        b:SetPoint("LEFT", bar, "LEFT", 2 + keyW * (i - 1), 0)
        b.key = I.Key(b, b, "BORDER")
        b.line = UI.Fill(b, "OVERLAY", GOLD_L)
        b.line:SetHeight(TAB_LINE)
        b.line:SetPoint("BOTTOMLEFT", 8, 1)
        b.line:SetPoint("BOTTOMRIGHT", -8, 1)
        -- a hair between keys, not before the first
        if i > 1 then
            b.sep = UI.Fill(b, "ARTWORK", C.line)
            b.sep:SetWidth(1)
            b.sep:SetPoint("TOPLEFT", 0, -5)
            b.sep:SetPoint("BOTTOMLEFT", 0, 5)
        end
        function b.Lit(on)
            b.on = on
            for _, tx in ipairs(b.key) do tx:SetShown(on) end
            b.line:SetShown(on)
            local c = on and GOLD_L or C.dim
            b.text:SetTextColor(c[1], c[2], c[3])
        end
        b:SetScript("OnClick", function()
            if s.held == i then return end
            HoldTab(s, i, true)
            Refold(s)
        end)
        b:SetScript("OnEnter", function(self)
            if not self.on then self.text:SetTextColor(C.text[1], C.text[2], C.text[3]) end
        end)
        b:SetScript("OnLeave", function(self) self.Lit(self.on) end)
        bar.keys[i] = b
    end
    -- the keys sit in one recess cut across the card
    bar.recess = I.Recess(bar, bar, 22, "BACKGROUND", 1, 2, 2)
    -- a hairline from the card's edge to edge under the row
    bar.rule = UI.Fill(bar, "BACKGROUND", C.line)
    bar.rule:SetHeight(1)
    bar.rule:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -4)
    bar.rule:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -4)
    return bar
end

local function Section(f, group, width, path, sheet)
    local s = CreateFrame("Frame", nil, f)
    s:SetWidth(width)
    s.group = group
    s.path = path
    s.chipName = tostring(group.title or ""):match("^(.-):") or group.title
    local inset = CARD_PAD
    width = width - 2 * inset
    -- (iron, pick B) its heading a lane cut in the plate, its rows sunk in
    -- ink of their own straight under it (s.rule, shown while it is open)
    local band = CreateFrame("Frame", nil, s)
    band:SetPoint("TOPLEFT", 2, 0)
    band:SetPoint("TOPRIGHT", -2, 0)
    band:SetHeight(BAND_H)
    band.lane = I.Cap(s, band)
    s.band = band
    s.accent = UI.Fill(s, "OVERLAY", C.goldBright)
    s.accent:SetWidth(2)
    s.accent:SetPoint("TOPLEFT", 9, -(BAND_H + 3))
    s.accent:SetPoint("BOTTOMLEFT", 9, 5)
    s.accent:Hide()
    -- (2026-12-08, the user: "I want every header to have its options
    -- underneath in a well") no section is one line, its control in its
    -- heading: a single choice or button is a row in the well too
    s.title = I.Engrave(UI.Serif(s, 13, GOLD_L))
    s.title:SetWordWrap(false)
    s.title:SetJustifyH("LEFT")
    s.title:SetPoint("LEFT", s, "TOPLEFT", inset + 14, -BAND_H / 2)
    s.title:SetText(group.title)
    s.titleW = math.ceil(s.title:GetStringWidth() or 0)
    if group.chip then
        local shared = group.chip == Tr["Shared"]
        local chip = CreateFrame("Frame", nil, s)
        chip:SetHeight(14)
        chip:SetPoint("LEFT", s.title, "RIGHT", 8, 0)
        UI.Outline(chip, "BORDER", shared and C.lineStrong or { C.gold[1], C.gold[2], C.gold[3], 0.45 }, 0)
        chip.text = I.Engrave(UI.Plain(chip, 10, shared and C.dim or C.gold))
        chip.text:SetPoint("CENTER", 0, 0)
        chip.text:SetText(group.chip)
        chip:SetWidth(math.ceil(chip.text:GetStringWidth()) + 10)
        s.chip = chip
    end
    s.rule = Sunk(s)
    local where = Where(path, group.title, sheet)
    local right = inset     -- the heading's room taken at the right
    if group.switch then
        -- a part's title names it; another's switch says what it is
        local w = Control(s, group.switch, nil, "switch", not group.id and group.switch.label or nil)
        w:SetPoint("TOPRIGHT", -inset, -(BAND_H - w:GetHeight()) / 2)
        table.insert(f.controls, w)
        s.switch = w
        right = right + w:GetWidth() + 10
        local refresh = w.Refresh
        function w:Refresh(enabled)
            refresh(self, enabled)
            s.accent:SetShown(UI.Get(group.switch) and true or false)
        end
        table.insert(index, { label = group.switch.label, path = path, section = s, control = w, where = where })
    end
    s.right = right
    s.sum = I.Engrave(UI.Plain(s, 11, C.faint))
    s.sum:SetWordWrap(false)
    s.sum:SetPoint("RIGHT", s, "TOPRIGHT", -right, -BAND_H / 2)
    table.insert(index, { label = group.title, path = path, section = s, where = Where(path, nil, sheet) })
    s.rows = {}
    -- (its sheet and variant too, where it has them: a title can be on two)
    local where_ = (group.sheet and ("|" .. tostring(group.sheet)) or "")
        .. (group.variant and ("/" .. tostring(group.variant)) or "")
    Folds(s, path .. "|" .. tostring(group.title) .. where_, right)
    local y = -BAND_H - 10
    if group.tip then
        local tip = UI.Notice(s, width)
        tip:SetPoint("TOPLEFT", inset, y)
        tip:SetText(group.tip)
        s.tip = tip
        y = y - math.ceil(tip:GetStringHeight()) - 8
    end
    local top = y
    local tab                                   -- the tab the items are in (none before the first mark)
    for i, spec in ipairs(group.items) do
      if spec.kind == "tab" then
        s.tabs = s.tabs or {}
        tab = #s.tabs + 1
        local t = { title = spec.title }
        if spec.tip then
            t.tip = UI.Notice(s, width)
            t.tip:SetText(spec.tip)
            t.tip:Hide()
        end
        s.tabs[tab] = t
        table.insert(index, { label = spec.title, path = path, section = s, tab = tab, where = where })
      else
        local c = Control(s, spec, width, true)
        c.tabIndex = tab
        table.insert(f.controls, c)
        local r = { control = c }
        -- a swatch on the same row, left of the box (a dispel type's colour)
        if spec.beside then
            local w = Control(s, spec.beside, 40, true)
            -- the row's label says what it is: the swatch's own is its tip
            w.label:SetText("")
            w:SetHeight(UI.CHECK_H)
            w:SetPoint("RIGHT", c, "RIGHT", -(UI.SWITCH_W + 14), 0)
            table.insert(f.controls, w)
            r.beside = w
        end
        if spec.key and ns.SharedOf(spec.key) then
            c.own = Own(c, spec)
            table.insert(f.controls, c.own)
        end
        -- its lift under the pointer, across the card (Hover; not a
        -- subsection's heading)
        if spec.kind ~= "sub" then
            c.lift = c:CreateTexture(nil, "BACKGROUND")
            UI.Paint(c.lift, C.lift)
            c.lift:SetPoint("TOPLEFT", c, "TOPLEFT", -(inset - 1), ROW_GAP / 2)
            c.lift:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", inset - 1, -ROW_GAP / 2)
            c.lift:Hide()
        end
        if i > 1 then
            -- a line cut in the ink between rows
            local hair = Cut(c, "BACKGROUND")
            hair:SetPoint("BOTTOMLEFT", c, "TOPLEFT", -(inset - 6), ROW_GAP / 2 - 1)
            hair:SetPoint("BOTTOMRIGHT", c, "TOPRIGHT", inset - 6, ROW_GAP / 2 - 1)
        end
        table.insert(s.rows, r)
        -- a grid's rows are found by their names
        for _, gr in ipairs(spec.kind == "grid" and spec.rows or {}) do
            table.insert(index, { label = gr.label, path = path, section = s, control = c, where = where })
        end
        if spec.label or spec.kind == "sub" then
            table.insert(index, { label = spec.label or spec.title, path = path, section = s, control = c,
                where = where })
        end
        r.tab = tab
      end
    end
    if s.tabs then
        s.tabbar = TabBar(s, s.tabs, width + 4)
        local saved = type(ns.db.optionsTabs) == "table" and ns.db.optionsTabs[s.foldKey]
        HoldTab(s, (saved and s.tabs[saved]) and saved or 1)
    end
    -- what the heading says at its right: folded, the first choice's answer
    -- and how many options; open, how many (none beside a switch). The
    -- title gives way to it, ending in "...".
    function s:Summary()
        local room = s:GetWidth() - (inset + 14) - self.right - 8
        local text = ""
        do
            local n, first = 0, nil
            for _, r in ipairs(self.rows) do
                local c = r.control
                if not (c.spec.hide and c.can and not c.can()) and c.spec.kind ~= "sub" then
                    n = n + 1
                    if not first and c.spec.kind == "choice" then first = c.spec end
                end
            end
            local count = ns.Plural(n, format(Tr["%d |4option:options;"], n))
            if Shut(self) then
                local answer = first and Answer(first)
                text = answer and (answer .. "   \194\183   " .. count) or count
                self.sum:SetText(text)
                if answer and self.titleW + math.ceil(self.sum:GetStringWidth() or 0) + 12 > room then
                    text = count
                end
            elseif not self.switch and n > 0 then
                text = tostring(n)
            end
        end
        self.sum:SetText(text)
        local used = text ~= "" and math.ceil(self.sum:GetStringWidth() or 0) + 12 or 0
        self.title:SetWidth(math.max(20, math.min(self.titleW, room - used)))
    end
    -- its rows, one under another; a row its page's layout does not use
    -- (spec.hide, while its test says no) off, and the card as tall as the
    -- rest; folded, its heading alone
    function s:Rows()
        local shut = Shut(self)
        local ry = top
        local barred = false
        if self.tabbar then
            self.tabbar:Hide()
            for _, t in ipairs(self.tabs) do if t.tip then t.tip:Hide() end end
        end
        for _, r in ipairs(self.rows) do
            local c = r.control
            local on = not (c.spec.hide and c.can and not c.can())
            if r.tab and not barred and not shut then
                -- the keys, then the held tab's tip
                barred = true
                self.tabbar:ClearAllPoints()
                self.tabbar:SetPoint("TOPLEFT", inset - 2, ry - 2)
                self.tabbar:Show()
                ry = ry - self.tabbar:GetHeight() - ROW_GAP - 4
                -- (2026-12-13, the user's) the lit edge runs beside the
                -- rows, not the tab row: from under its rule
                self.accent:ClearAllPoints()
                self.accent:SetPoint("TOPLEFT", 9, ry + ROW_GAP / 2 - 1)
                self.accent:SetPoint("BOTTOMLEFT", 9, 5)
                local tip = self.tabs[self.held].tip
                if tip then
                    tip:ClearAllPoints()
                    tip:SetPoint("TOPLEFT", inset, ry)
                    tip:Show()
                    ry = ry - math.ceil(tip:GetStringHeight()) - ROW_GAP - 4
                end
            end
            if r.tab and r.tab ~= self.held then on = false end
            c:SetShown(on and not shut)
            if r.beside then r.beside:SetShown(on and not shut) end
            if on and not shut then
                c:ClearAllPoints()
                c:SetPoint("TOPLEFT", inset, ry)
                ry = ry - c:GetHeight() - ROW_GAP
            end
        end
        if self.tip then self.tip:SetShown(not shut) end
        self.rule:SetShown(not shut)
        Caret(self)
        if shut then
            self:SetHeight(BAND_H)
        else
            self:SetHeight(-ry + 6)
        end
        self:Summary()
    end
    s:Rows()
    s.sheetName = sheet
    return s
end

-- The page's sections, one under another across the page: on a page with
-- sheets, those on the sheet shown (and of the variant shown). Each's rows
-- as they stand. A section a search has lent is left where it is.
function Layout(f)
    local top = f.y0
    for _, sec in ipairs(f.sections) do
        if sec:GetParent() == f then
            local on = (not f.sheet or sec.sheet == f.sheet) and (not sec.variant or sec.variant == f.variant)
                and Present(sec)
            sec:SetShown(on)
            if on then
                sec:Rows()
                sec:ClearAllPoints()
                sec.x, sec.top, sec.col = 0, -top, 1
                sec:SetPoint("TOPLEFT", 0, top)
                top = top - sec:GetHeight() - SEC_GAP
            end
        end
    end
    f:SetHeight(-top + 4)
end

-- The page: its header (with its sheets' tabs, when its groups are on two
-- or more), its intro, its cards (Layout).
local function Build(content, path, page, tab, width)
    local f = CreateFrame("Frame", nil, scroll)
    f:SetWidth(width)
    f.path = path
    f.controls = {}
    f.sections = {}
    f.enabled = content.enabled
    -- its sheets, in the vocabulary's order; a group with none on the first
    local has = {}
    for _, g in ipairs(content.groups) do
        if g.sheet then has[g.sheet] = true end
    end
    local sheets = {}
    for _, sh in ipairs(ns.OPTION_SHEETS) do
        if has[sh[1]] then table.insert(sheets, sh[1]) end
    end
    if #sheets >= 2 then f.sheets, f.sheet = sheets, sheets[1] end
    -- its variants: first the one its key shows
    if content.variants then
        f.variant = content.variants[1][1]
        local now = content.variantKey and ns.db[content.variantKey]
        for _, v in ipairs(content.variants) do
            if v[1] == now then f.variant = now end
        end
    end
    Header(f, content, path, page, tab)
    local y = -4
    if content.intro then
        local intro = UI.Plain(f, 12, C.dim)
        intro:SetPoint("TOPLEFT", 0, y)
        intro:SetWidth(width)
        intro:SetJustifyH("LEFT")
        intro:SetText(content.intro)
        f.intro = intro
        y = y - math.ceil(intro:GetStringHeight()) - 16
    end
    f.y0 = y
    local names = {}
    for _, v in ipairs(content.variants or {}) do names[v[1]] = v[2] end
    for i, group in ipairs(content.groups) do
        local sheet = f.sheets and (group.sheet or f.sheets[1]) or nil
        -- search's crumb: the sheet, and the variant ("Auras (Widget)")
        local crumb = sheet and SheetName(content, sheet)
        if crumb and group.variant then crumb = crumb .. " (" .. names[group.variant] .. ")" end
        local s = Section(f, group, width, path, crumb)
        s.home, s.sheet, s.variant, s.wide = f, sheet, group.variant, true
        s.when = group.when
        if group.when then f.whenful = true end
        f.sections[i] = s
    end
    Strip(f)
    Layout(f)
    f:Hide()
    return f
end

-- ------------------------------------------------------------ modules
local Select, Reveal

-- A part's card on Modules: its medallion, name, tag and line, its master's
-- switch (not the header's: the header's is the option's control); a click
-- off the switch opens its page. An addon's card has no switch, only
-- whether the addon is loaded.
local function CardName(content)
    local name = (content.master.label:gsub(" window$", ""))
    return #name > 22 and content.name or name
end

local function Card(parent, content, path, width, names)
    local m = content.master
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, CARD_H)
    b.path, b.needs, b.content = path, m and m.needs, content
    -- (iron) a well of its own in the ink, a step lighter inside
    b.well = I.Well(b, b, "BACKGROUND", 0)
    b.well[5]:Hide()
    local face = UI.Fill(b, "BACKGROUND", C.raised, 1)
    face:SetPoint("TOPLEFT", 3, -3)
    face:SetPoint("BOTTOMRIGHT", -3, 3)
    b.lift = UI.Fill(b, "BACKGROUND", C.lift, 2)
    b.lift:SetPoint("TOPLEFT", 3, -3)
    b.lift:SetPoint("BOTTOMRIGHT", -3, 3)
    b.lift:Hide()
    -- a gold bar down its left while it is on
    b.bar = UI.Fill(b, "ARTWORK", C.goldBright, 4)
    b.bar:SetWidth(2)
    b.bar:SetPoint("TOPLEFT", 3, -3)
    b.bar:SetPoint("BOTTOMLEFT", 3, 3)
    b.ring, _, b.glyph = UI.Medallion(b, content.glyph, 24, 0)
    b.name = I.Engrave(UI.Serif(b, 13, C.gold))
    b.name:SetPoint("TOPLEFT", 50, -7)
    b.name:SetText(m and CardName(content) or content.name)
    -- the tag: Forever, what it needs, or the addon's state
    local tag = CreateFrame("Frame", nil, b)
    tag:SetHeight(14)
    tag:SetPoint("LEFT", b.name, "RIGHT", 8, 0)
    UI.Outline(tag, "BORDER", C.lineStrong, 0)
    tag.text = UI.Plain(tag, 10, C.gold)
    tag.text:SetPoint("CENTER", 0, 0)
    b.tag = tag
    local function Tag(text)
        tag.text:SetText(text or "")
        tag:SetWidth(math.ceil(tag.text:GetStringWidth()) + 10)
        tag:SetShown(text ~= nil)
    end
    Tag(content.forever and Tr["Forever"] or b.needs and format(Tr["Needs %s"], names[b.needs] or b.needs) or nil)
    b.blurb = I.Engrave(UI.Plain(b, 11, C.dim))
    b.blurb:SetPoint("BOTTOMLEFT", 50, 7)
    b.blurb:SetPoint("RIGHT", b, "RIGHT", -(UI.SWITCH_W + 18), 0)
    b.blurb:SetJustifyH("LEFT")
    b.blurb:SetWordWrap(false)
    b.blurb:SetText(content.blurb or "")
    if m then
        b.switch = UI.Switch(b, m)
        b.switch:SetPoint("RIGHT", -10, 0)
    end
    b:SetScript("OnClick", function(self)
        if content.group then Reveal(self.path, content.group) else Select(self.path) end
    end)
    b:SetScript("OnEnter", function(self)
        self.lift:Show()
        local why = self.off and format(Tr["Turn on %s first."], names[self.needs] or self.needs)
        UI.Tip(self, self.name:GetText(), why or (m and m.tip) or content.intro)
    end)
    b:SetScript("OnLeave", function(self)
        self.lift:Hide()
        if GameTooltip then GameTooltip:Hide() end
    end)
    function b:Refresh(enabled)
        local on
        if m then
            self.switch:Refresh(enabled)
            on = enabled and UI.Get(m) and true or false
        else
            on = content.enabled and content.enabled() and true or false
            Tag(on and Tr["Loaded"] or Tr["Addon off"])
        end
        self.off = m and not enabled
        local n = enabled and (on and C.text or C.dim) or C.faint
        self.name:SetTextColor(n[1], n[2], n[3])
        local g = on and C.goldBright or C.dim
        self.glyph:SetVertexColor(g[1], g[2], g[3], 1)
        local r = on and C.gold or C.goldDark
        self.ring:SetVertexColor(r[1], r[2], r[3], 1)
        self.ring:SetAlpha(on and 1 or 0.6)
        self.bar:SetShown(on)
    end
    return b
end

-- Every part with a master, a card each under the sidebar's categories.
local function Modules(content, path, page, width)
    local f = CreateFrame("Frame", nil, scroll)
    f:SetWidth(width)
    f.path = path
    f.controls = {}
    f.sections = {}
    f.cards, f.cardLayout = {}, true
    -- the parts, and the names of those another needs
    local names = {}
    local function Parts(cat)
        local out = {}
        local function Add(c, p)
            if c.master and c.master.kind == "check" then
                table.insert(out, { c, p })
                names[c.master.key] = CardName(c)
            elseif c.addon then
                table.insert(out, { c, p })
            end
        end
        for _, item in ipairs(cat.items) do
            local pg, tab = Find(item)
            if pg then
                local c = tab or pg
                Add(c, item)
                -- a part on that page (a window, a side panel tab): a card
                -- of its own, opening the page at it
                for _, g in ipairs(c.groups or {}) do
                    if g.id and g.switch then
                        Add({ master = g.switch, name = g.title, forever = g.forever, glyph = g.glyph,
                            blurb = g.blurb, group = g }, item)
                    end
                end
            end
        end
        return out
    end
    -- (2026-11-25, the user's pick C) every category with a part, one under
    -- another, each folding to its heading: its scope or note at the right
    local lists = {}
    for i, cat in ipairs(categories) do lists[i] = Parts(cat) end
    Header(f, content, path, page, nil)
    local intro = UI.Plain(f, 12, C.dim)
    intro:SetPoint("TOPLEFT", 0, -4)
    intro:SetWidth(width)
    intro:SetJustifyH("LEFT")
    intro:SetText(content.intro)
    f.intro = intro
    f.y0 = -4 - math.ceil(intro:GetStringHeight()) - 16
    local cardW = math.floor((width - CARD_GAP) / 2)
    for i, cat in ipairs(categories) do
        local list = lists[i]
        if #list > 0 then
            local s = CreateFrame("Frame", nil, f)
            s:SetWidth(width)
            s.home, s.path, s.chipName, s.cat = f, path, cat.name, cat.name
            -- (iron, pick B) its heading cut in the plate, its cards in a
            -- well of ink under it
            s.band = CreateFrame("Frame", nil, s)
            s.band:SetPoint("TOPLEFT", 2, 0)
            s.band:SetPoint("TOPRIGHT", -2, 0)
            s.band:SetHeight(BAND_H)
            s.band.lane = I.Cap(s, s.band)
            s.well = Sunk(s)
            s.title = I.Engrave(UI.Serif(s, 13, GOLD_L))
            s.title:SetPoint("LEFT", s, "TOPLEFT", CARD_PAD + 14, -BAND_H / 2)
            s.title:SetText(cat.name)
            s.note = I.Engrave(UI.Plain(s, 11, C.faint))
            s.note:SetPoint("RIGHT", s, "TOPRIGHT", -CARD_PAD, -BAND_H / 2)
            s.note:SetText(cat.note or cat.scope or "")
            Folds(s, path .. "|" .. cat.name, 0)
            s.cards = {}
            local sy = -BAND_H - CARD_GAP - 2
            for n, part in ipairs(list) do
                local card = Card(s, part[1], part[2], cardW - CARD_GAP - 2, names)
                local col = (n - 1) % 2
                card:SetPoint("TOPLEFT", CARD_GAP + 2 + col * cardW, sy)
                if col == 1 or n == #list then sy = sy - CARD_H - CARD_GAP end
                table.insert(f.controls, card)
                table.insert(f.cards, card)
                table.insert(s.cards, card)
            end
            s.open = -sy + 4
            function s:Rows()
                local shut = Shut(self)
                for _, card in ipairs(self.cards) do card:SetShown(not shut) end
                self.well:SetShown(not shut)
                Caret(self)
                self:SetHeight(shut and BAND_H or self.open)
            end
            table.insert(f.sections, s)
        end
    end
    Strip(f)
    Layout(f)
    f:Hide()
    return f
end

-- (2026-12-02) Overview > Tutorials: its view (options/tutorials.lua) in
-- one section, laid out again as it goes from the guides' cards to a
-- guide and back, at its top.
local function Tutorials(content, path, page, width)
    local f = CreateFrame("Frame", nil, scroll)
    f:SetWidth(width)
    f.path, f.controls, f.sections, f.cardLayout = path, {}, {}, true
    Header(f, content, path, page, nil)
    f.y0 = -4
    local s = CreateFrame("Frame", nil, f)
    s:SetWidth(width)
    s.home, s.path, s.tall = f, path, 1
    function s:Rows() self:SetHeight(self.tall) end
    f.sections[1] = s
    ns.Tutorials.Build(s, width, function()
        Layout(f)
        if current == path then
            scroll:SetVerticalScroll(0)
            Thumb()
        end
    end)
    Strip(f)
    Layout(f)
    f:Hide()
    return f
end

-- (2026-12-09, the user's pick A of /workspace/dashboard-mockup-a.png)
-- Overview > Dashboard: its view (options/dashboard.lua) in one section,
-- laid out again as its trays change.
local function Dashboard(content, path, page, width)
    local f = CreateFrame("Frame", nil, scroll)
    f:SetWidth(width)
    f.path, f.controls, f.sections, f.cardLayout = path, {}, {}, true
    Header(f, content, path, page, nil)
    f.y0 = -4
    local s = CreateFrame("Frame", nil, f)
    s:SetWidth(width)
    s.home, s.path, s.tall = f, path, 1
    function s:Rows() self:SetHeight(self.tall) end
    f.sections[1] = s
    local ready
    ns.Dashboard.Build(s, width, function()
        if not ready then return end
        Layout(f)
        if current == path then Thumb() end
    end)
    ready = true
    Strip(f)
    Layout(f)
    f:Hide()
    return f
end

-- (2026-12-13, the user's pick B of /workspace/general-mockup.png)
-- Overview > General as cards (options/general.lua): its three sections
-- made there, each control filed here (refreshed with the others, found by
-- search, and by its key)
local function General(content, path, page, width)
    local f = CreateFrame("Frame", nil, scroll)
    f:SetWidth(width)
    f.path, f.controls, f.sections, f.cardLayout = path, {}, {}, true
    -- (2026-12-14, the user's) its groups on a sheet of their own (Blizzard
    -- tweaks): a tab beside the cards', the cards' the first, those drawn
    -- as ordinary sections
    local extra = {}
    for _, g in ipairs(content.groups) do
        if g.sheet then extra[#extra + 1] = g end
    end
    if #extra > 0 then
        f.sheets, f.sheet = { "general" }, "general"
        for _, sh in ipairs(ns.OPTION_SHEETS) do
            for _, g in ipairs(extra) do
                if g.sheet == sh[1] and f.sheets[#f.sheets] ~= sh[1] then table.insert(f.sheets, sh[1]) end
            end
        end
    end
    Header(f, content, path, page, nil)
    f.y0 = -4
    ns.GeneralPage.Build(f, width, function(s, label, c, key)
        table.insert(f.controls, c)
        if key then controls[key] = c end
        if label then
            table.insert(index, { label = label, path = path, section = s, control = c, where = Where(path) })
        end
    end)
    for _, s in ipairs(f.sections) do
        if f.sheets then s.sheet = "general" end
        table.insert(index, { label = s.chipName, path = path, section = s, where = Where(path) })
    end
    for _, g in ipairs(extra) do
        local s = Section(f, g, width, path, SheetName(content, g.sheet))
        s.home, s.sheet, s.wide = f, g.sheet, true
        s.when = g.when
        table.insert(f.sections, s)
    end
    Strip(f)
    Layout(f)
    f:Hide()
    return f
end

-- ------------------------------------------------------------ scrolling
function Thumb()
    ns.LightChips()
    local range = scroll:GetVerticalScrollRange() or 0
    for _, t in ipairs(thumb.channel) do t:SetShown(range > 0) end
    if range <= 0 then
        thumb:Hide()
        return
    end
    local view = scroll:GetHeight()
    local size = math.max(24, view * view / (view + range))
    thumb:SetHeight(size)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOPRIGHT", body, "TOPRIGHT", 0, -(view - size) * scroll:GetVerticalScroll() / range)
    thumb:Show()
end

-- The body under the shown page's header, as tall as the header is.
local function PlaceBody(f)
    local top = HEAD_TOP + f.head:GetHeight() + 10
    body:ClearAllPoints()
    body:SetPoint("TOPLEFT", window, "TOPLEFT", X, -top)
    body:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -RIGHT, EDGE + FOOT + 6)
end

-- A sheet shown: its tab lit, its cards laid out, at their top.
function ShowSheet(f, sheet)
    f.sheet = sheet
    Strip(f)
    PlaceBody(f)
    Layout(f)
    scroll:SetVerticalScroll(0)
    flash:Hide()
    UI.CloseMenu()
    Thumb()
end

-- A variant shown (Party's console or group frame): its cards, on the sheet
-- shown, or the first that has some.
function SetVariant(f, v)
    f.variant = v
    if f.variantSeg then f.variantSeg:Refresh(true) end
    Strip(f)
    if f.path == current then PlaceBody(f) end
    local here
    for _, b in ipairs(f.tabs or {}) do
        if b.sheet == f.sheet then here = b.any end
    end
    if f.tabs and not here then
        for _, b in ipairs(f.tabs) do
            if b.any then
                f.sheet = b.sheet
                break
            end
        end
        Strip(f)
        if f.path == current then PlaceBody(f) end
    end
    Layout(f)
    Thumb()
end

local function Scroll(delta)
    local range = scroll:GetVerticalScrollRange() or 0
    local to = math.max(0, math.min(range, scroll:GetVerticalScroll() - delta * 40))
    scroll:SetVerticalScroll(to)
    Thumb()
end

-- ------------------------------------------------------------ the sidebar
-- The rows down the sidebar: a heading for each category, a row for each
-- item; only the shown page's category open, the others folded to their
-- heading and how many items they hold. While a search shows what it
-- found, no item is lit (the last page's category stays open).
local function Nav()
    local y = -2
    for _, h in ipairs(side.heads) do h:Hide() end
    for _, r in ipairs(side.rows) do r:Hide() end
    local shown = current and place[current] and place[current].item
    local item = not query and shown
    -- the open category's pages run down a gold rail under its glyph
    side.rail = side.rail or UI.Fill(navChild, "ARTWORK", C.gold, 3)
    side.rail:SetWidth(2)
    local railed = false
    for _, h in ipairs(side.heads) do
        local here = false
        for _, r in ipairs(h.rows) do here = here or r.path == shown end
        h.open = here
        h.sign:SetText(h.open and "" or (#h.rows .. "  \226\128\186"))
        h.pill:SetWidth(math.max(18, math.ceil(h.sign:GetStringWidth()) + 2))
        h.pill:SetShown(not h.open and not h.single)
        h.rule:SetShown(h ~= side.heads[1])
        h:Paint(false)
        h:SetPoint("TOPLEFT", 0, y)
        h:SetPoint("TOPRIGHT", 0, y)
        h:Show()
        y = y - CAT_H
        local first, last
        for _, r in ipairs(h.rows) do
            if h.open and not h.single then
                r:SetPoint("TOPLEFT", 0, y)
                r:SetPoint("TOPRIGHT", 0, y)
                r:Show()
                y = y - ITEM_H
                first, last = first or r, r
            end
            local on = r.path == item
            r.Lit(on)
            r.lift:Hide()
            local c = on and C.goldBright or C.dim
            r.text:SetTextColor(c[1], c[2], c[3])
        end
        if first then
            side.rail:ClearAllPoints()
            side.rail:SetPoint("TOPLEFT", first, "TOPLEFT", 14, 0)
            side.rail:SetPoint("BOTTOMLEFT", last, "BOTTOMLEFT", 14, 0)
            railed = true
            y = y - 6
        end
        y = y - 2
    end
    side.rail:SetShown(railed)
    navChild:SetHeight(-y + 4)
    local range = math.max(0, navChild:GetHeight() - nav:GetHeight())
    if nav:GetVerticalScroll() > range then nav:SetVerticalScroll(range) end
end

-- A category's heading, a ledger line: its glyph in gold, its name in the
-- serif with what it keeps under it ("Kept per profile"), a fading gold
-- hair above it parting it from the one before; folded, its pages' count
-- and an arrow at the right. Under the pointer, it brightens.
local HOVER = { 1, 0.97, 0.88 }
local function Head(cat)
    local h = CreateFrame("Button", nil, navChild)
    h:SetHeight(CAT_H)
    h.cat = cat
    h.rule = Cut(h)
    h.rule:SetPoint("TOPLEFT", 8, 0)
    h.rule:SetPoint("TOPRIGHT", -8, 0)
    -- under the pointer, the line lifts (a folded one; the open one is lit)
    h.lift = UI.Fill(h, "BACKGROUND", C.lift2, 1)
    h.lift:SetPoint("TOPLEFT", 0, -1)
    h.lift:SetPoint("BOTTOMRIGHT", 0, 0)
    h.lift:Hide()
    h.glyph = h:CreateTexture(nil, "ARTWORK")
    h.glyph:SetTexture(ns.media .. "strips\\" .. (cat.glyph or "help"))
    UI.Crop(h.glyph)
    h.glyph:SetSize(18, 18)
    h.glyph:SetPoint("LEFT", 6, 0)
    h.text = I.Engrave(UI.Serif(h, 15, C.text))
    h.text:SetText(cat.name)
    local scope = cat.scope or cat.note
    if scope then
        h.text:SetPoint("BOTTOMLEFT", h, "LEFT", 34, -1)
        h.sub = I.Engrave(UI.Plain(h, 9, C.faint))
        h.sub:SetPoint("TOPLEFT", h, "LEFT", 34, -3)
        h.sub:SetText(scope)
    else
        h.text:SetPoint("LEFT", 34, 0)
    end
    h.pill = CreateFrame("Frame", nil, h)
    h.pill:SetHeight(15)
    h.sign = I.Engrave(UI.Plain(h.pill, 11, C.faint))
    h.sign:SetPoint("RIGHT", 0, 0)
    -- (2026-12-13, the user's: larger text clipped "Shared by every
    -- profile" under the count) with a note under the name, the count
    -- stands on the name's line and the note has the row's width; each
    -- line ends in "..." rather than running under the other
    if h.sub then
        h.pill:SetPoint("BOTTOMRIGHT", h, "RIGHT", -12, -1)
        h.sub:SetPoint("RIGHT", h, "RIGHT", -12, 0)
        h.sub:SetJustifyH("LEFT")
        h.sub:SetWordWrap(false)
    else
        h.pill:SetPoint("RIGHT", -12, 0)
    end
    h.text:SetPoint("RIGHT", h.pill, "LEFT", -6, 0)
    h.text:SetJustifyH("LEFT")
    h.text:SetWordWrap(false)
    -- open, bright gold; under the pointer, lighter; else the text's colour
    function h:Paint(over)
        self.over = over
        local t = self.open and C.goldBright or over and HOVER or C.text
        self.text:SetTextColor(t[1], t[2], t[3])
        local g = (self.open or over) and C.goldBright or C.gold
        self.glyph:SetVertexColor(g[1], g[2], g[3], 1)
        self.lift:SetShown(over and not self.open or false)
        if self.sign then
            local s = over and C.dim or C.faint
            self.sign:SetTextColor(s[1], s[2], s[3])
        end
    end
    h:SetScript("OnEnter", function(self) self:Paint(true) end)
    h:SetScript("OnLeave", function(self) self:Paint(false) end)
    -- a folded category opens on the item last shown in it, or its first
    h:SetScript("OnClick", function(self)
        local to = lastIn[self.cat.name] or (self.rows[1] and self.rows[1].path)
        if to and not self.open then Select(to) end
    end)
    h.rows = {}
    return h
end

-- A page's row: its name under its category's; the page shown lit (a
-- faint gold fill from the category's rail, gold text); another lifts
-- under the pointer. A page under another (Paging) hangs off it on an elbow.
local function Item(path)
    local r = CreateFrame("Button", nil, navChild)
    r:SetHeight(ITEM_H)
    r.path = path
    r.lift = UI.Fill(r, "BACKGROUND", C.lift2, 1)
    r.lift:SetPoint("TOPLEFT", 16, 0)
    r.lift:SetPoint("BOTTOMRIGHT", 0, 0)
    r.lift:Hide()
    -- the page shown: a raised key, the held glow under its name (r.lit
    -- says which; its art r.key and r.held)
    r.lit = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.lit:SetColorTexture(0, 0, 0, 0)
    r.lit:SetPoint("TOPLEFT", 20, -2)
    r.lit:SetPoint("BOTTOMRIGHT", -6, 2)
    r.lit:Hide()
    r.key = I.Key(r, r.lit, "BACKGROUND", 2)
    -- (its ends half its height: the key's own measure, not yet laid out)
    r.key[1]:SetWidth((ITEM_H - 4) / 2)
    r.key[3]:SetWidth((ITEM_H - 4) / 2)
    for _, t in ipairs(r.key) do t:Hide() end
    r.held = Glow(r, r.lit)
    function r.Lit(on)
        if r.elbow then r.elbow.Lit(on) end
        r.lit:SetShown(on)
        for _, t in ipairs(r.key) do t:SetShown(on) end
        r.held:SetShown(on)
    end
    r.text = I.Engrave(UI.Serif(r, 13, C.dim))
    -- a tab under another, indented below it
    r.sub = Parent(path) and true or nil
    r.text:SetPoint("LEFT", r.sub and SUB_X + KEY_IN or 34, 0)
    r.text:SetText(ItemName(path))
    if r.sub then
        -- (2026-12-09, the user's: "fit into the new metallic redesign")
        -- the elbow a groove cut in the ink, as the grip's pits are: down
        -- from under its parent's name, across to its own key, a pit where
        -- it ends; its lip gold while the page is the one shown. Its key and
        -- lift start past the pit, so the key no longer covers the groove.
        r.lit:SetPoint("TOPLEFT", SUB_X, -2)
        r.lift:SetPoint("TOPLEFT", SUB_X - 4, 0)
        local function Groove(w, h)
            local lip = r:CreateTexture(nil, "ARTWORK", nil, 0)
            local cut = r:CreateTexture(nil, "ARTWORK", nil, 1)
            cut:SetColorTexture(0.02, 0.02, 0.02, 0.9)
            if w then cut:SetSize(w, 2) else cut:SetWidth(2) end
            lip:SetPoint("TOPLEFT", cut, "TOPLEFT", 1, -1)
            lip:SetPoint("BOTTOMRIGHT", cut, "BOTTOMRIGHT", 1, -1)
            return { cut = cut, lip = lip }
        end
        local down, across = Groove(), Groove(SUB_X - ELBOW_X - 4)
        down.cut:SetPoint("TOPLEFT", ELBOW_X, 0)
        down.cut:SetPoint("BOTTOMLEFT", r, "LEFT", ELBOW_X, -1)
        across.cut:SetPoint("LEFT", ELBOW_X, 0)
        local pit = r:CreateTexture(nil, "ARTWORK", nil, 2)
        pit:SetTexture(ROUND)
        pit:SetSize(6, 6)
        pit:SetPoint("CENTER", r, "LEFT", SUB_X - 3, 0)
        pit:SetVertexColor(0.02, 0.02, 0.02, 0.95)
        local stud = r:CreateTexture(nil, "ARTWORK", nil, 3)
        stud:SetTexture(ROUND)
        stud:SetSize(3, 3)
        stud:SetPoint("CENTER", pit, "CENTER", 0.5, -0.5)
        r.elbow = { down, across, pit = pit, stud = stud }
        function r.elbow.Lit(on)
            local g = on and GOLD_L or nil
            for _, p in ipairs(r.elbow) do
                if g then p.lip:SetColorTexture(g[1], g[2], g[3], 0.7)
                else p.lip:SetColorTexture(1, 0.94, 0.82, 0.12) end
            end
            if g then stud:SetVertexColor(g[1], g[2], g[3], 1)
            else stud:SetVertexColor(CUT[1], CUT[2], CUT[3], 0.35) end
        end
        r.elbow.Lit(false)
    end
    local content = select(2, Find(path)) or Find(path)
    r.master = content.master and content.master.kind == "check" and content.master or nil
    r.addon = content.addon and content or nil
    if r.master or r.addon then
        r.dot = r:CreateTexture(nil, "ARTWORK")
        r.dot:SetTexture(ROUND)
        r.dot:SetSize(7, 7)
        r.dot:SetPoint("RIGHT", -8, 0)
        -- (2026-12-12, the user's) the dot says what it means: the part on
        -- or off (the page's top switch), or its companion addon enabled
        r.dotHit = CreateFrame("Frame", nil, r)
        r.dotHit:SetSize(16, 16)
        r.dotHit:SetPoint("CENTER", r.dot, "CENTER")
        r.dotHit:EnableMouse(true)
        r.dotHit:SetScript("OnEnter", function(self)
            local on, addon = r.dot.on, r.addon ~= nil
            local title = addon and (on and Tr["Addon enabled"] or Tr["Addon disabled"])
                or (on and Tr["Switched on"] or Tr["Switched off"])
            local body = addon and (on and Tr["Its companion addon is enabled."]
                    or Tr["Its companion addon is disabled."])
                or (on and Tr["This part of MedalUI is on. Its switch heads the page."]
                    or Tr["This part of MedalUI is off. Its switch heads the page."])
            UI.Tip(self, title, body)
        end)
        r.dotHit:SetScript("OnLeave", GameTooltip_Hide)
        -- a click on the dot is a click on the row
        r.dotHit:SetScript("OnMouseUp", function(_, button)
            if button == "RightButton" and ns.Dashboard then return ns.Dashboard.PageMenu(r, r.path) end
            Select(r.path)
        end)
    end
    r:SetScript("OnEnter", function(self)
        if self.lit:IsShown() then return end
        self.lift:Show()
        self.text:SetTextColor(C.text[1], C.text[2], C.text[3])
    end)
    r:SetScript("OnLeave", function(self)
        self.lift:Hide()
        if not self.lit:IsShown() then self.text:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end
    end)
    -- (2026-12-09) a right-click: the page put in a dashboard tray (options/dashboard.lua)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, button)
        if button == "RightButton" and ns.Dashboard then return ns.Dashboard.PageMenu(self, self.path) end
        Select(self.path)
    end)
    return r
end

-- ------------------------------------------------------------ search
local function Flash(c)
    flash:ClearAllPoints()
    flash:SetPoint("TOPLEFT", c, "TOPLEFT", -4, 3)
    flash:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", 4, -3)
    flash.left = 1.2
    flash.control = c
    flash:SetAlpha(1)
    flash:Show()
end

-- The sections a search lent its page, back on their own pages, each laid
-- out again.
local function Home()
    local homes = {}
    for _, s in ipairs(finds.lent) do
        s:SetParent(s.home)
        s:ClearAllPoints()
        s.peek = nil
        homes[s.home] = true
    end
    finds.lent = {}
    for f in pairs(homes) do Layout(f) end
end

-- The search over: its page gone, the sections home; the box emptied too
-- when something else ends it (a page chosen).
local function EndSearch(clear)
    if not finds.on then return end
    query, results = nil, {}
    finds.on = false
    Home()
    finds:Hide()
    finds.head:Hide()
    if clear and search:GetText() ~= "" then search:SetText("") end
end

-- A match chosen: its page, on its sheet and variant, scrolled to its
-- section, the match outlined.
function Choose(e)
    local s = e.section
    Select(e.path, s and s.sheet)
    local f = built[current]
    if s and f then
        if s.variant and f.variant ~= s.variant then SetVariant(f, s.variant) end
        local tab = e.tab or (e.control and e.control.tabIndex)
        if tab and s.tabs and s.held ~= tab then
            HoldTab(s, tab, e.tab ~= nil)
            Layout(f)
        end
        if s.folded and not s.peek then
            s.peek = true
            Layout(f)
        end
        f.focus = s
        local range = math.max(0, f:GetHeight() - scroll:GetHeight())
        scroll:SetVerticalScroll(math.min(range, s.top or 0))
        Thumb()
    end
    if e.control then Flash(e.control) end
end

-- A part's card on Modules: its page, scrolled to its section, outlined.
function Reveal(path, group)
    Select(path)
    local f = built[current]
    for _, s in ipairs(f and f.sections or {}) do
        if s.group == group then return Choose({ path = current, section = s, control = s }) end
    end
end

-- A line over a match: where it is, a click opening it there.
local function Link(n)
    local b = finds.links[n]
    if b then return b end
    b = CreateFrame("Button", nil, finds)
    b:SetHeight(LINK_H)
    b.text = UI.Plain(b, 11, C.dim)
    b.text:SetPoint("LEFT", 0, 0)
    b.text:SetPoint("RIGHT", 0, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)
    b:SetScript("OnEnter", function(self) self.text:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3]) end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(C.dim[1], C.dim[2], C.dim[3]) end)
    b:SetScript("OnClick", function(self) Choose(self.entry) end)
    finds.links[n] = b
    return b
end

-- What a search found, on the right: the pages whose names match, then each
-- section with a match (its own, lent: its options work there) under a
-- line saying where it is, in two columns. keep: the same finds laid again
-- (an option changed, a section folded), the lent sections left lent.
-- (2026-12-04, the user's: a slider dragged among the finds stuck, then
-- would not move) sent home and lent again, each was hidden and shown,
-- and the game dropped the press of the slider held.
function Found(keep)
    if keep then
        finds.lent = {}
    else
        Home()
    end
    local seen, sections, named = {}, {}, {}
    for _, e in ipairs(results) do
        if not e.section then
            table.insert(named, e)
        elseif not seen[e.section] then
            seen[e.section] = true
            table.insert(sections, e)
        end
    end
    for _, b in ipairs(finds.links) do b:Hide() end
    local n = 0
    local function Line(e, text, x, y, w)
        n = n + 1
        local b = Link(n)
        b.entry = e
        b.text:SetText(text)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", x, y)
        b:SetWidth(w)
        b:Show()
    end
    local width = finds:GetWidth()
    local y = -4
    for _, e in ipairs(named) do
        Line(e, format(Tr["Open %s   (%s)"], e.label, e.where), 0, y, width)
        y = y - LINK_H
    end
    if #named > 0 then y = y - 10 end
    for _, e in ipairs(sections) do
        local s = e.section
        Line(e, Where(e.path, nil, s.sheetName) .. "  >", 0, y, width)
        -- one off its page's sheet, or a row its layout leaves off, as it
        -- is; a folded one open while it is lent
        s.peek = true
        local tab = e.tab or (e.control and e.control.tabIndex)
        if tab and s.tabs then HoldTab(s, tab) end
        s:Show()
        s:Rows()
        if s:GetParent() ~= finds then s:SetParent(finds) end
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", finds, "TOPLEFT", 0, y - LINK_H - 2)
        table.insert(finds.lent, s)
        y = y - LINK_H - 2 - s:GetHeight() - SEC_GAP
    end
    finds.none:SetShown(#results == 0)
    finds.head.crumb:SetText(#results == 0 and format(Tr["Nothing matches \"%s\"."], query)
        or format(Tr["%s and %s match \"%s\""], ns.Plural(#sections, format(Tr["%d |4section:sections;"], #sections)),
            ns.Plural(#named, format(Tr["%d |4page:pages;"], #named)), query))
    finds:SetHeight(-y + 4)
end

-- lower case for matching: string.lower is ASCII only, so Cyrillic capitals
-- (U+0410-042F, and U+0401) are folded by their UTF-8 bytes
local function Fold(s)
    s = s:lower():gsub("\208([\144-\175])", function(c)
        local b = c:byte() + 32
        return b < 192 and ("\208" .. string.char(b)) or ("\209" .. string.char(b - 64))
    end)
    return (s:gsub("\208\129", "\209\145"))
end

local function Search(text)
    text = Fold(tostring(text or "")):match("^%s*(.-)%s*$")
    -- letters, not bytes: a Cyrillic letter is two
    if select(2, text:gsub("[^\128-\191]", "")) < 2 then
        -- back to the page it was on
        if finds.on then
            EndSearch()
            Select(current)
        end
        return
    end
    query = text
    results = {}
    for _, e in ipairs(index) do
        if Fold(e.label):find(query, 1, true) then table.insert(results, e) end
    end
    if not finds.on then
        finds.on = true
        for _, f in pairs(built) do
            f:Hide()
            f.head:Hide()
        end
        body:ClearAllPoints()
        body:SetPoint("TOPLEFT", window, "TOPLEFT", X, -(HEAD_TOP + HEAD_H + 12))
        body:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -RIGHT, EDGE + FOOT + 6)
        finds:Show()
        finds.head:Show()
        scroll:SetScrollChild(finds)
        flash:Hide()
        UI.CloseMenu()
    end
    Found()
    scroll:SetVerticalScroll(0)
    Thumb()
    Nav()
end

local function SearchBox()
    local box = CreateFrame("EditBox", nil, side)
    box:SetHeight(SEARCH_H)
    box:SetPoint("TOPLEFT", 10, -10)
    box:SetPoint("TOPRIGHT", -10, -10)
    box:SetAutoFocus(false)
    box:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 12, "")
    box:SetTextColor(C.text[1], C.text[2], C.text[3])
    box:SetTextInsets(8, 8, 0, 0)
    box:SetMaxLetters(40)
    -- cut in the plate: a recess, its floor dark; gold along its foot
    -- while it has the keys
    box.recess = I.Recess(box, box, 22, "BACKGROUND", 1, 2, 2)
    box.edge = UI.Fill(box, "BORDER", C.gold)
    box.edge:SetHeight(1)
    box.edge:SetPoint("BOTTOMLEFT", 6, 2)
    box.edge:SetPoint("BOTTOMRIGHT", -6, 2)
    box.edge:Hide()
    box.hint = I.Engrave(UI.Plain(box, 12, C.faint))
    box.hint:SetPoint("LEFT", 8, 0)
    box.hint:SetText(Tr["Search options"])
    box:SetScript("OnTextChanged", function(self)
        self.hint:SetShown((self:GetText() or "") == "")
        Search(self:GetText())
    end)
    box:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        self:SetText("")
        Search("")
    end)
    box:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local first = finds.links[1]
        if first and first:IsShown() then Choose(first.entry) end
    end)
    box:SetScript("OnEditFocusGained", function(self) self.edge:Show() end)
    box:SetScript("OnEditFocusLost", function(self) self.edge:Hide() end)
    return box
end

-- ------------------------------------------------------------ redraw
-- a page with sections that come and go (their when): laid out again when
-- one has come or gone, its sheet the first still there if its own went
function Whens(f)
    local key = ""
    for _, sec in ipairs(f.sections) do
        if sec.when then key = key .. (Present(sec) and "1" or "0") end
    end
    if key == f.whenKey then return end
    local first = f.whenKey == nil
    f.whenKey = key
    if first then return end
    Strip(f)
    if f.tabs then
        local here
        for _, b in ipairs(f.tabs) do
            if b.sheet == f.sheet then here = b.any end
        end
        if not here then
            for _, b in ipairs(f.tabs) do
                if b.any then f.sheet = b.sheet break end
            end
            Strip(f)
        end
    end
    if f.path == current then PlaceBody(f) end
    Layout(f)
end

local function Refresh()
    if not window then return end
    -- a master greys only with what it needs; all else with it too
    -- (and with its own test: c.can, a dispel type the player has not)
    -- what it needs, and what that needs in turn (a gossip card's rows
    -- need its switch, which needs the chat box)
    local function Has(c)
        local key, n = c.needs, 0
        while key and n < 8 do
            if not ns.db[key] then return false end
            local by = controls[key]
            key, n = by and by.needs, n + 1
        end
        return not c.can or c.can() and true or false
    end
    for _, f in pairs(built) do
        local on = (not f.master or ns.db[f.master.spec.key] and Has(f.master))
            and (not f.enabled or f.enabled()) and true or false
        for _, c in ipairs(f.controls) do
            c:Refresh((c == f.master or c.always or on) and Has(c))
        end
        if f.whenful then Whens(f) end
    end
    -- the sidebar's dots: a part on, or off
    for _, r in ipairs(side.rows) do
        if r.dot then
            local on
            if r.master then
                on = ns.db[r.master.key] and Has(r.master)
            else
                on = r.addon.enabled and r.addon.enabled()
            end
            local c = on and GREEN or C.dim
            r.dot:SetVertexColor(c[1], c[2], c[3], 1)
            r.dot.on = on and true or false
        end
    end
    local name = ns.db.consoleProfile
    for _, p in ipairs(ns.PROFILE_NAMES) do
        if p[1] == name then name = p[2] end
    end
    footProfile:SetText("Profile \194\183 " .. ns.GoldHex(ns.gold.mid) .. name .. "|r")
    footChip:SetWidth(9 + 12 + 6 + math.ceil(footProfile:GetStringWidth()) + 10)
    local reload = NeedsReload()
    footReload:SetShown(reload)
    footReload.pill:SetShown(reload)
    footDot:SetShown(reload)
    footButton:SetStyle(reload and "primary" or "secondary")
    -- a row its layout no longer uses goes, one it does comes back
    if finds and finds.on then
        Found(true)
    elseif current and built[current] then
        Layout(built[current])
        Thumb()
    end
end
ns.RefreshOptions = Refresh

-- A page shown: on sheet (one of its sheets' ids), or the one it was
-- last on, or its first.
function Select(path, sheet)
    local page, tab = Find(path)
    if not page then return end
    EndSearch(true)
    if tab then lastTab[page.id] = tab.id end
    current = tab and (page.id .. "/" .. tab.id) or page.id
    local at = place[current]
    if at then lastIn[at.cat.name] = at.item end
    local f = built[current]
    if f.sheets then
        local ok = false
        for _, id in ipairs(f.sheets) do ok = ok or id == sheet end
        if ok then f.sheet = sheet end
    end
    -- a section a link or chip opened for a look is folded again
    for _, s in ipairs(f.sections) do s.peek = nil end
    Strip(f)
    Layout(f)
    PlaceBody(f)
    for p, pf in pairs(built) do
        pf:SetShown(p == current)
        pf.head:SetShown(p == current)
    end
    scroll:SetScrollChild(f)
    scroll:SetVerticalScroll(0)
    flash:Hide()
    UI.CloseMenu()
    Nav()
    Refresh()
    Thumb()
end

-- ------------------------------------------------------------ the window
local function Remember()
    local point, _, relative, x, y = window:GetPoint()
    ns.db.optionsPoint = { point, relative, math.floor(x + 0.5), math.floor(y + 0.5) }
end

-- the window's scale as kept: within its bounds, and the screen's (at
-- its usual height: a taller one is made shorter to fit, below)
local function Most()
    local w, h = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
    if w <= 0 or h <= 0 then return SCALE_MAX end
    return math.max(SCALE_MIN, math.min(SCALE_MAX, w / W, h / H))
end
-- its height as kept: H_MIN up to the screen's, at its scale
local function Tall(v)
    local k = window and window:GetScale() or 1
    local most = math.max(H, ((UIParent:GetHeight() or 0) - 16) / k)
    return math.floor(math.max(H_MIN, math.min(most, tonumber(v) or H)) + 0.5)
end
-- its top left kept on the screen, from where it is anchored now
local function PinTopLeft()
    local left, top = window:GetLeft(), window:GetTop()
    if not (left and top) then return end
    local k = window:GetScale() or 1
    local pl, pb = UIParent:GetLeft() or 0, UIParent:GetBottom() or 0
    window:ClearAllPoints()
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left - pl / k, top - pb / k)
end
-- the height kept, its top still; the page and the sidebar scroll to fit
local function Retall(v)
    v = Tall(v)
    if math.abs((window:GetHeight() or 0) - v) < 0.5 then return end
    PinTopLeft()
    window:SetHeight(v)
end
local function Scale(v)
    return math.max(SCALE_MIN, math.min(Most(), tonumber(v) or 1))
end

-- scaled, its top left where it was on the screen
local function Rescale(v)
    local k = window:GetScale() or 1
    local left, top = window:GetLeft(), window:GetTop()
    v = math.floor(Scale(v) * 100 + 0.5) / 100
    if math.abs(v - k) < 0.005 then return end
    window:SetScale(v)
    if left and top then
        window:ClearAllPoints()
        local pl, pb = UIParent:GetLeft() or 0, UIParent:GetBottom() or 0
        window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (left * k - pl) / v, (top * k - pb) / v)
    end
    -- scaled up, a tall window kept within the screen
    Retall(window:GetHeight())
end

-- the grip in the bottom right corner: six pits in the foot plate's end.
-- Dragged, the bottom follows the pointer (its top still, its width kept:
-- the pages are laid out to it); a right-click, the usual height
local function Corner()
    local g = CreateFrame("Button", nil, window)
    g:SetSize(GRIP + 4, GRIP + 4)
    g:SetPoint("BOTTOMRIGHT", -15, 11)
    g:SetFrameLevel(window:GetFrameLevel() + 30)
    g:RegisterForClicks("RightButtonUp")
    -- (iron) six pits cut in the foot plate's end, gold under the pointer
    I.Pits(g)
    g.Lit = g.PitsLit
    local function Cursor()
        local x, y = GetCursorPosition()
        local e = UIParent:GetEffectiveScale() or 1
        return x / e, y / e
    end
    g:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        local k = window:GetScale() or 1
        local top = window:GetTop()
        if not top then return end
        top = top * k
        self.drag = true
        self:SetScript("OnUpdate", function()
            local _, y = Cursor()
            Retall((top - y) / k)
        end)
    end)
    g:SetScript("OnMouseUp", function(self)
        if not self.drag then return end
        self.drag = false
        self:SetScript("OnUpdate", nil)
        local h = math.floor((window:GetHeight() or H) + 0.5)
        ns.db.optionsHeight = h ~= H and h or false
        Remember()
        if not self:IsMouseOver() then self.Lit(false) end
    end)
    g:SetScript("OnClick", function()
        Retall(H)
        ns.db.optionsHeight = false
        Remember()
    end)
    g:SetScript("OnEnter", function(self)
        self.Lit(true)
        UI.Tip(self, Tr["The window's height"], Tr["Drag: taller or shorter, to see more of a page.  Right-click: "
            .. "the usual height.  Its scale is under Overview > General."])
    end)
    g:SetScript("OnLeave", function(self)
        if not self.drag then self.Lit(false) end
        GameTooltip:Hide()
    end)
    window.corner = g
end

local function Grip(frame)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function() window:StartMoving() end)
    frame:SetScript("OnDragStop", function()
        window:StopMovingOrSizing()
        if window.SetUserPlaced then window:SetUserPlaced(false) end
        Remember()
    end)
end

local function Sidebar()
    side = CreateFrame("Frame", nil, window)
    -- docked: flush to the window's left edge, between its head and footer
    side:SetPoint("TOPLEFT", EDGE, -(EDGE + BAR_H))
    side:SetPoint("BOTTOMLEFT", EDGE, EDGE + FOOT)
    side:SetWidth(SIDE_W)
    -- (2026-12-08, the user: "put the nav bar in a well like option A
    -- has it") sunk in ink of its own, the search box with it
    side.sunk = I.Sunk(side, side)
    window.side = side
    search = SearchBox()
    nav = CreateFrame("ScrollFrame", nil, side)
    nav:SetPoint("TOPLEFT", 0, -(10 + SEARCH_H + 4))
    nav:SetPoint("BOTTOMRIGHT", -3, 4)
    navChild = CreateFrame("Frame", nil, nav)
    navChild:SetWidth(SIDE_W - 3)
    navChild:SetHeight(1)
    nav:SetScrollChild(navChild)
    nav:EnableMouseWheel(true)
    nav:SetScript("OnMouseWheel", function(self, delta)
        local range = math.max(0, navChild:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.max(0, math.min(range, self:GetVerticalScroll() - delta * 40)))
    end)
    side.heads, side.rows = {}, {}
    for _, cat in ipairs(categories) do
        local h = Head(cat)
        for _, item in ipairs(cat.items) do
            if Find(item) then
                local r = Item(item)
                table.insert(h.rows, r)
                table.insert(side.rows, r)
            end
        end
        -- one page of its own name: the heading is its row, lit (gold) while
        -- it shows, its dot beside the name where the count would be
        h.single = Single(cat)
        if h.single and h.rows[1].dot then
            local dot = h.rows[1].dot
            dot:SetParent(h)
            dot:ClearAllPoints()
            dot:SetPoint("RIGHT", -14, 0)
            h.rows[1].dotHit:SetParent(h)
        end
        table.insert(side.heads, h)
    end
    -- the pages' names are found too
    for _, cat in ipairs(categories) do
        for _, item in ipairs(cat.items) do
            if Find(item) then table.insert(index, { label = ItemName(item), path = item, where = cat.name }) end
        end
    end
end

-- The window's footer, the head's match: the profile being edited in a
-- chip; while a reload waits, a pill saying so; Reload UI (gold, the main
-- action, while one waits) and Close.
-- (iron) the foot: a slim plate across the window's foot (the iron
-- windows'), the profile in a recess cut in it, Reload UI and Close seated
-- keys, the pit grip at its right end
local FOOT_PLATE = { side = 9, up = 8, h = 22 }
local function Footer()
    local bar = I.Plate(window)
    bar:SetPoint("BOTTOMLEFT", FOOT_PLATE.side, FOOT_PLATE.up)
    bar:SetPoint("BOTTOMRIGHT", -FOOT_PLATE.side, FOOT_PLATE.up)
    bar:SetHeight(FOOT_PLATE.h)
    footChip = CreateFrame("Frame", nil, bar)
    footChip:SetHeight(16)
    footChip:SetPoint("LEFT", 12, 0)
    footChip.recess = I.Recess(footChip, footChip, 16, "BACKGROUND", 1)
    local who = footChip:CreateTexture(nil, "ARTWORK")
    who:SetTexture(ns.media .. "strips\\character")
    who:SetSize(12, 12)
    who:SetPoint("LEFT", 9, 0)
    who:SetVertexColor(C.faint[1], C.faint[2], C.faint[3], 1)
    footProfile = I.Engrave(UI.Plain(footChip, 11, C.dim))
    footProfile:SetPoint("LEFT", who, "RIGHT", 6, 0)
    local close = IronKey(UI.Button(bar, Tr["Close"], 64, 16, function() window:Hide() end, nil, "secondary"))
    close:SetPoint("RIGHT", -30, 0)       -- clear of the grip in the corner
    footButton = IronKey(UI.Button(bar, Tr["Reload UI"], 96, 16, ReloadUI,
        Tr["Reload the interface so a changed option takes effect."]))
    footButton:SetPoint("RIGHT", close, "LEFT", -10, 0)
    -- the pill: "Reload to apply", a dot before it, until the reload
    local pill = CreateFrame("Frame", nil, bar)
    pill:SetHeight(16)
    pill:SetPoint("RIGHT", footButton, "LEFT", -12, 0)
    pill.recess = I.Recess(pill, pill, 16, "BACKGROUND", 1)
    footDot = pill:CreateTexture(nil, "ARTWORK")
    footDot:SetTexture(ROUND)
    footDot:SetSize(7, 7)
    footDot:SetPoint("LEFT", 10, 0)
    footDot:SetVertexColor(C.goldBright[1], C.goldBright[2], C.goldBright[3], 1)
    footReload = I.Engrave(UI.Plain(pill, 11, GOLD_L))
    footReload:SetPoint("LEFT", footDot, "RIGHT", 7, 0)
    footReload:SetText(Tr["Reload to apply"])
    pill:SetWidth(10 + 7 + 7 + math.ceil(footReload:GetStringWidth()) + 10)
    footReload.pill = pill
    pill:Hide()
    footReload:Hide()
    footDot:Hide()
    window.foot, window.footChip, window.footButton = bar, footChip, footButton
end

-- A card's row under the pointer lifts: the rows aren't the mouse's (their
-- controls are), so the body asks each frame which shown row the pointer
-- is over, on the page shown or the sections a search lent.
local hovered
local function Hover(c)
    if hovered == c then return end
    if hovered then hovered.lift:Hide() end
    hovered = c
    if c then c.lift:Show() end
end
local function UnderPointer()
    local sections = finds and finds.on and finds.lent or (built[current] or {}).sections or {}
    for _, s in ipairs(sections) do
        if s.rows and s:IsVisible() and s:IsMouseOver() then
            for _, r in ipairs(s.rows) do
                local c = r.control
                if c.lift and c:IsVisible() and c:IsMouseOver() then return c end
            end
        end
    end
end

-- The window's head, across its top: its name, the version;
-- a close button at the right, red under the pointer. All of it drags
-- the window.
local function WindowHead()
    -- the band across the top (I.Head: its step under the medallion, the
    -- gold hair along its foot); the bar over it is the grip
    window.band = I.Head(window)
    local bar = CreateFrame("Frame", nil, window)
    bar:SetPoint("TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", 0, 0)
    bar:SetHeight(I.HEAD_H)
    bar:SetFrameLevel(window:GetFrameLevel() + 5)
    -- the medallion, up and out over the corner, its glyph the Overview's
    local medal = CreateFrame("Frame", nil, window)
    medal:SetSize(MEDAL, MEDAL)
    medal:SetPoint("CENTER", window, "TOPLEFT", MEDAL / 2 - NUDGE, -(MEDAL / 2 - NUDGE))
    medal:SetFrameLevel(window:GetFrameLevel() + 10)
    medal.art = I.Medallion(medal, MEDAL, "menu")
    medal.art.Place("CENTER", medal, "CENTER")
    window.medal = medal
    local text = I.Engrave(UI.Serif(bar, 15, GOLD_L))
    text:SetPoint("LEFT", bar, "TOPLEFT", MEDAL + 4, -I.HEAD_MID)
    text:SetText("MedalUI")
    local get = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    local version = get and get("MedalUI", "Version")
    local sub = I.Engrave(UI.Plain(bar, 11, C.dim))
    sub:SetPoint("LEFT", text, "RIGHT", 10, -1)
    sub:SetText(Tr["Settings"] .. (version and ("  \194\183  " .. version) or ""))
    Grip(bar)
    window.title, window.titleBox, window.version = text, bar, sub

    -- the cross: a seated key on the band, in from the rim (the shell's)
    local x = CreateFrame("Button", nil, bar)
    x:SetSize(24, 18)
    x:SetPoint("TOPRIGHT", -11, -(I.HEAD_MID - 9))
    I.Keyed(x)
    x.lit = x.ironLit
    x.glyph = x:CreateTexture(nil, "ARTWORK")
    x.glyph:SetTexture(ns.media .. "strips\\close")
    x.glyph:SetSize(13, 13)
    x.glyph:SetPoint("CENTER", 0, 0)
    x.glyph:SetVertexColor(CUT[1], CUT[2], CUT[3], 1)
    x:SetScript("OnClick", function() window:Hide() end)
    x:SetScript("OnEnter", function(self) self.glyph:SetVertexColor(1, 0.94, 0.82, 1) end)
    x:SetScript("OnLeave", function(self) self.glyph:SetVertexColor(CUT[1], CUT[2], CUT[3], 1) end)
    window.closeX = x
end

local function Window()
    if window then return end
    window = CreateFrame("Frame", "MedalUIOptions", UIParent)
    window:SetSize(W, H)
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    Grip(window)
    window:SetScale(Scale(ns.db.optionsScale))
    window:SetHeight(Tall(ns.db.optionsHeight))
    local at = ns.db.optionsPoint
    if at then
        window:SetPoint(at[1], UIParent, at[2], at[3], at[4])
    else
        window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    end
    -- the plate: bar 1's rim round the brushed face
    window.plate = I.Box(window)
    window:Hide()
    -- Esc closes it, as it closes the game's own windows
    if UISpecialFrames then table.insert(UISpecialFrames, "MedalUIOptions") end
    -- a row's lift follows the pointer only while the window is open
    local function Track() Hover(UnderPointer()) end
    window:SetScript("OnHide", function()
        UI.CloseMenu()
        if body then body:SetScript("OnUpdate", nil) end
        Hover(nil)
        for _, fn in ipairs(openHeard) do fn(false) end
    end)
    window:SetScript("OnShow", function()
        if body then body:SetScript("OnUpdate", Track) end
        Refresh()
        for _, fn in ipairs(openHeard) do fn(true) end
    end)

    WindowHead()

    Places()
    Sidebar()

    body = CreateFrame("Frame", nil, window)
    window.Hover = function() Hover(UnderPointer()) return hovered end
    scroll = CreateFrame("ScrollFrame", nil, body)
    scroll:SetPoint("TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", -12, 0)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(_, delta) Scroll(delta) end)
    -- (the iron windows' scroll bar: a slim dark channel, its near side
    -- dark and its far side faintly lit; the thumb a brushed-steel pill)
    thumb = CreateFrame("Frame", nil, body)
    thumb:SetWidth(5)
    thumb.channel = {}
    for i, c in ipairs({ { 0, 5, { 0.035, 0.035, 0.035, 0.85 } }, { 0, 1, { 0, 0, 0, 0.9 } },
        { 4, 1, { 1, 0.95, 0.85, 0.08 } } }) do
        local t = body:CreateTexture(nil, "BACKGROUND", nil, i)
        t:SetPoint("TOPRIGHT", body, "TOPRIGHT", -(5 - c[1] - c[2]), 0)
        t:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT", -(5 - c[1] - c[2]), 0)
        t:SetWidth(c[2])
        t:SetColorTexture(c[3][1], c[3][2], c[3][3], c[3][4])
        t:Hide()
        thumb.channel[i] = t
    end
    local parts = {}
    for i, part in ipairs({ { 0, 0.25 }, { 0.25, 0.75 }, { 0.75, 1 } }) do
        local t = thumb:CreateTexture(nil, "ARTWORK")
        t:SetTexture(ns.media .. "window\\scroll-pill")
        t:SetTexCoord(0, 1, part[1], part[2])
        t:SetPoint("LEFT")
        t:SetPoint("RIGHT")
        parts[i] = t
    end
    parts[1]:SetPoint("TOP")
    parts[1]:SetHeight(5)
    parts[3]:SetPoint("BOTTOM")
    parts[3]:SetHeight(5)
    parts[2]:SetPoint("TOP", parts[1], "BOTTOM")
    parts[2]:SetPoint("BOTTOM", parts[3], "TOP")
    thumb.pill = parts
    thumb:Hide()
    -- a search's match, outlined a moment
    flash = CreateFrame("Frame", nil, body)
    flash:SetFrameLevel(body:GetFrameLevel() + 20)
    UI.Outline(flash, "OVERLAY", C.goldBright, 0)
    flash:Hide()
    flash:SetScript("OnUpdate", function(self, elapsed)
        self.left = self.left - elapsed
        if self.left <= 0 then self:Hide() else self:SetAlpha(self.left / 1.2) end
    end)
    Footer()
    Corner()
    -- taller or shorter (the grip, the screen's room): the page's and the
    -- sidebar's scrolling fitted to it
    window:SetScript("OnSizeChanged", function()
        if not scroll then return end
        local range = scroll:GetVerticalScrollRange() or 0
        if scroll:GetVerticalScroll() > range then scroll:SetVerticalScroll(range) end
        Nav()
        Thumb()
    end)
    -- the scale, by its slider (Overview > General)
    ns.OnSetting("optionsScale", function(v)
        Rescale(v)
        -- kept as it came out: within its bounds and the screen's
        local k = math.floor((window:GetScale() or 1) * 100 + 0.5) / 100
        if tonumber(v) ~= k then ns.db.optionsScale = k end
        Remember()
    end)
    -- its parts, by name (the harness reads them)
    window.tree, window.scroll, window.thumb = side, scroll, thumb
    window.search, window.nav, window.flash = search, nav, flash
    window.footProfile, window.footReload, window.footDot = footProfile, footReload, footDot

    local width = W - X - RIGHT - 12
    -- a search's page, its header saying what it found
    finds = CreateFrame("Frame", nil, scroll)
    finds:SetWidth(width)
    finds:SetHeight(1)
    finds.lent, finds.links = {}, {}
    finds.head = CreateFrame("Frame", nil, window)
    finds.head:SetPoint("TOPLEFT", window, "TOPLEFT", HEAD_X, -HEAD_TOP)
    finds.head:SetPoint("TOPRIGHT", window, "TOPRIGHT", -EDGE, -HEAD_TOP)
    finds.head:SetHeight(HEAD_H)
    -- what matched, cut in the plate (no title: the search box says it)
    finds.head.crumb = I.Engrave(UI.Plain(finds.head, 13, C.dim))
    finds.head.crumb:SetPoint("LEFT", finds.head, "TOPLEFT", PAD + 12, -TAB_H / 2)
    finds.head.plaque = CreateFrame("Frame", nil, finds.head)
    finds.head.plaque:SetPoint("TOPLEFT", LANE_L, 0)
    finds.head.plaque:SetPoint("BOTTOMRIGHT", -LANE_R, 0)
    finds.head.lane = I.Cap(finds.head, finds.head.plaque)
    finds.head.drop = PlateDrop(finds.head)
    finds.none = UI.Plain(finds, 12, C.dim)
    finds.none:SetPoint("TOPLEFT", 0, -4)
    finds.none:SetText(Tr["No option, section or page has those letters in its name."])
    finds:Hide()
    finds.head:Hide()
    window.finds = finds
    Each(function(content, path, page, tab)
        built[path] = content.modules and Modules(content, path, page, width)
            or content.tutorials and Tutorials(content, path, page, width)
            or content.dashboard and Dashboard(content, path, page, width)
            or content.general and ns.GeneralPage and General(content, path, page, width)
            or Build(content, path, page, tab, width)
    end)
    Select(current or "dashboard")
end

-- ------------------------------------------------------------ open
-- ns.OpenOptions(path): the window, on that page ("console/unit"), at a
-- part's card on it ("windows#bags"), on one of its sheets
-- ("console/bar#elements"), or on the page it was last on.
function ns.OpenOptions(path)
    if not pages then return end
    Window()
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then HideUIPanel(SettingsPanel) end
    local at, part = tostring(path or ""):match("^([^#]+)#(.+)$")
    if at then
        local page, tab = Find(at)
        local found = false
        for _, g in ipairs((tab or page) and (tab or page).groups or {}) do
            if g.id == part then
                Reveal(at, g)
                found = true
            end
        end
        if not found then Select(at, part) end
    elseif path then
        Select(path)
    end
    window:Show()
    window:Raise()
end

function ns.CloseOptions()
    if window then window:Hide() end
end

-- ns.OnOptionsOpen(fn): fn(true) as the window opens, fn(false) as it
-- closes (the consoles' movers, under it while it is open)
function ns.OnOptionsOpen(fn) openHeard[#openHeard + 1] = fn end

-- The page shown, while the window is.
function ns.OptionsShown()
    return window and window:IsShown() and current or nil
end

-- (2026-12-12, the user's) the quick windows' way in (options/quick.lua): a
-- page's spec by its key, or a button's by its label (one with no key), the
-- very table the page draws, never a copy
function ns.OptionSpec(key, label)
    if not pages then return nil end
    local found
    local function Look(spec)
        if found or type(spec) ~= "table" then return end
        if key and spec.key == key or label and not spec.key and spec.label == label then found = spec end
    end
    Each(function(content)
        if found then return end
        Look(content.master)
        for _, g in ipairs(content.groups or {}) do
            Look(g.switch)
            for _, spec in ipairs(g.items or {}) do
                Look(spec)
                Look(spec.beside)
            end
        end
    end)
    return found
end

-- A control for a spec, as a page draws it, but not filed as the page's
-- (the window's own control for its key stays the one found by it).
function ns.OptionControl(parent, spec, width, row)
    local id = spec.key or spec.command
    local keep = id and controls[id]
    local c = Control(parent, spec, width, row)
    if id then controls[id] = keep end
    return c
end

-- The window's frames, made without showing it (the harness's way in).
function ns.BuildOptions()
    Window()
end

-- What a search finds, and choosing its nth line on the right (the
-- harness's way in).
function ns.SearchOptions(text, choose)
    Window()
    search:SetText(text or "")
    Search(text)
    local found = results
    local link = choose and finds.links[choose]
    if link and link:IsShown() then Choose(link.entry) end
    return found
end

ns.OnAnySetting(function() Refresh() end)

ns.On("PLAYER_LOGIN", function()
    pages = ns.OptionPages()
    categories = ns.OptionCategories()
    reloadAt = {}
    ReloadKeys(function(key) reloadAt[key] = ns.db[key] end)
end)
