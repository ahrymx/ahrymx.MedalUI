-- Overview > General as cards (2026-12-13, the user's pick B of
-- /workspace/general-mockup.png, art/settings/gen_general_mockups.py: "Should
-- the general tab become more customised rather than another ledger menu").
--
--   [ Look ...................................................... ]
--     Theme          [#][#][#][#][#][#][#][#][#][#][#]
--     Font           [ MARCELLUS SC ]  [ Forum ]
--     Window scale   ---------o-------------------------- 100%
--   [ Game menu .............. ]  [ Tools ..................... ]
--     [Docked] [Game's] [WIP]       [ Bind keys ]  ...
--   [ Preview ................................................... ]
--     [ Party frames  (=o) ] [ Cooldowns  (=o) ] [ Rolls  (=o) ]
--
-- Three sections (the index's Look, Behaviour, Preview), each a raised cap
-- over a sunk well, as the pages' sections. Its options stay pages.lua's
-- General groups (the reload list, ns.OptionSpec and search read them):
-- this draws them. Theme, Font and Game menu are pickers that show the
-- choice; the rest are the pages' own controls.
--
-- G.Build(f, width, add): f's sections made (f.sections, each with its
-- chipName, s.home, s.path, s:Rows()); add(section, label, control, key)
-- files each control with the window (its refresh, search, the key's
-- control).
local _, ns = ...
local Tr = ns.L
local UI = ns.OptionsUI
local C = UI.colors
local I = ns.iron

local BAND_H, PAD, GAP, ROW_GAP, LABEL_W = 26, 14, 10, 12, 110
local GOLD_L = ns.gold.light

local G = {}
ns.GeneralPage = G

local function Spec(key, label)
    return ns.OptionSpec(key, label)
end

-- a card: a raised cap with a glyph and its title, a well under it
local function Card(parent, x, y, w, h, title, glyph)
    local c = CreateFrame("Frame", nil, parent)
    c:SetPoint("TOPLEFT", x, y)
    c:SetSize(w, h)
    local band = CreateFrame("Frame", nil, c)
    band:SetPoint("TOPLEFT", 2, 0)
    band:SetPoint("TOPRIGHT", -2, 0)
    band:SetHeight(BAND_H)
    band.lane = I.Cap(c, band)
    c.glyph = c:CreateTexture(nil, "ARTWORK")
    c.glyph:SetTexture(ns.media .. "strips\\" .. glyph)
    UI.Crop(c.glyph)
    c.glyph:SetSize(16, 16)
    c.glyph:SetPoint("LEFT", c, "TOPLEFT", 16, -BAND_H / 2)
    c.glyph:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3])
    c.title = I.Engrave(UI.Serif(c, 13, GOLD_L))
    c.title:SetPoint("LEFT", c.glyph, "RIGHT", 8, 0)
    c.title:SetText(title)
    local well = CreateFrame("Frame", nil, c)
    well:SetPoint("TOPLEFT", 6, -BAND_H)
    well:SetPoint("BOTTOMRIGHT", -6, 2)
    well:SetFrameLevel(c:GetFrameLevel())
    well.sunk = I.Sunk(well, well)
    well.shadow = I.CapShadow(well, well)
    c.well = well
    return c
end

local function Section(f, width, name)
    local s = CreateFrame("Frame", nil, f)
    s:SetWidth(width)
    s.home, s.path, s.chipName, s.tall = f, f.path, name, 1
    function s:Rows() self:SetHeight(self.tall) end
    table.insert(f.sections, s)
    return s
end

local function Label(parent, text, x, y)
    local fs = UI.Plain(parent, 13, C.text)
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local function Tip(owner, title, text)
    owner:HookScript("OnEnter", function(self)
        ns.Tip(self, "ANCHOR_TOP", { title = title, color = C.goldBright, text and { "body", text } or false })
    end)
    owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- a picker's choice: a button, an outline lit while chosen, brighter under
-- the pointer
local function Choice(parent, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b.ring = UI.Outline(b, "OVERLAY", { GOLD_L[1], GOLD_L[2], GOLD_L[3], 1 }, 0)
    b.hover = UI.Fill(b, "HIGHLIGHT", C.lift2)
    b.hover:SetAllPoints()
    return b
end

local function Lit(b, on)
    for _, t in ipairs(b.ring or {}) do t:SetShown(on) end
end

-- a picker answers as a segmented choice does (its buttons by value, the
-- answer shown in words, the first button its hit), so what drives or reads
-- a choice drives and reads these too
local function Answers(p, key)
    p.segment, p.button, p.picker = true, p.buttons[1], true
    function p:Shown()
        local now = ns.db[key]
        for _, b in ipairs(self.buttons) do
            if b.value == now then return b.label end
        end
        return tostring(now)
    end
end

-- ------------------------------------------------------------ the pickers
-- Theme: a swatch each, Golden first; Current class half gold, half the
-- player's class; its name on hover
local function ThemeColour(value)
    if value == "golden" then return ns.gold.mid end
    local fn = ns.themes[value]
    return fn and fn() or ns.gold.mid
end

local function Themes(parent, x, y, w)
    local spec = Spec("theme")
    local p = CreateFrame("Frame", nil, parent)
    p:SetPoint("TOPLEFT", x, y)
    local list = spec and (spec.list and spec.list() or spec.choices) or {}
    local size, gap = 24, 7
    p:SetSize(w, size)
    p.buttons = {}
    for i, choice in ipairs(list) do
        local b = Choice(p, size, size)
        b:SetPoint("TOPLEFT", (i - 1) * (size + gap), 0)
        b.value, b.name, b.label = choice[1], choice[2], choice[2]
        b.cell = UI.Fill(b, "ARTWORK", { 0.05, 0.05, 0.05, 1 })
        b.cell:SetAllPoints()
        local col = ThemeColour(b.value)
        if b.value == "class" then
            local mine = ThemeColour("class")
            local g = ns.gold.mid
            b.left = UI.Fill(b, "ARTWORK", { g[1], g[2], g[3], 1 }, 1)
            b.left:SetPoint("TOPLEFT", 3, -3)
            b.left:SetPoint("BOTTOMRIGHT", b, "BOTTOM", 0, 3)
            b.right = UI.Fill(b, "ARTWORK", { mine[1], mine[2], mine[3], 1 }, 1)
            b.right:SetPoint("TOPLEFT", b, "TOP", 0, -3)
            b.right:SetPoint("BOTTOMRIGHT", -3, 3)
        else
            b.face = UI.Fill(b, "ARTWORK", { col[1], col[2], col[3], 1 }, 1)
            b.face:SetPoint("TOPLEFT", 3, -3)
            b.face:SetPoint("BOTTOMRIGHT", -3, 3)
        end
        b:SetScript("OnClick", function(self) ns.SetOption("theme", self.value) end)
        Tip(b, b.name)
        p.buttons[i] = b
        if (i * (size + gap)) + size > w then break end
    end
    function p:Refresh(on)
        local now = ns.db.theme or "golden"
        for _, b in ipairs(self.buttons) do
            Lit(b, b.value == now)
            b:SetAlpha(on == false and 0.4 or 1)
        end
    end
    p.spec = spec
    Answers(p, "theme")
    return p
end

-- Font: each face's name written in itself, a line of it under
local function Faces(parent, x, y, w)
    local spec = Spec("medaluiFace")
    local p = CreateFrame("Frame", nil, parent)
    p:SetPoint("TOPLEFT", x, y)
    local h = 40
    p:SetSize(w, h)
    p.buttons = {}
    local cw = (w - 8) / 2
    for i, choice in ipairs(spec and spec.choices or {}) do
        local b = Choice(p, cw, h)
        b:SetPoint("TOPLEFT", (i - 1) * (cw + 8), 0)
        b.value, b.label = choice[1], choice[2]
        b.sunk = I.Sunk(b, b)
        local path = choice[4]
        b.text = UI.Plain(b, 15, C.text)
        if path and b.text.SetFont then b.text:SetFont(path, 15, "") end
        b.text:SetPoint("CENTER", 0, 5)
        b.text:SetText(choice[2])
        b.line = UI.Plain(b, 10, C.dim)
        if path and b.line.SetFont then b.line:SetFont(path, 10, "") end
        b.line:SetPoint("CENTER", 0, -10)
        b.line:SetText(Tr["The quick brown fox"])
        b:SetScript("OnClick", function(self) ns.SetOption("medaluiFace", self.value) end)
        Tip(b, choice[2], choice[3])
        p.buttons[i] = b
    end
    function p:Refresh(on)
        local now = ns.db.medaluiFace or "marcellus"
        for _, b in ipairs(self.buttons) do
            local chosen = b.value == now
            Lit(b, chosen)
            local c = chosen and GOLD_L or C.text
            b.text:SetTextColor(c[1], c[2], c[3])
            b:SetAlpha(on == false and 0.4 or 1)
        end
    end
    p.spec = spec
    Answers(p, "medaluiFace")
    return p
end

-- Game menu: a small screen each, Docked a panel down its left, the game's
-- a box in its middle, the medallion menu a ring, dimmed while it is built
-- (picks nothing)
local function Menus(parent, x, y, w, h)
    local spec = Spec("gameMenu")
    local p = CreateFrame("Frame", nil, parent)
    p:SetPoint("TOPLEFT", x, y)
    p:SetSize(w, h)
    p.buttons = {}
    local list = spec and spec.choices or {}
    local cw = (w - 8 * (#list - 1)) / math.max(1, #list)
    for i, choice in ipairs(list) do
        local b = Choice(p, cw, h)
        b:SetPoint("TOPLEFT", (i - 1) * (cw + 8), 0)
        b.value, b.wip, b.label = choice[1], choice.wip, choice[2]
        b.sunk = I.Sunk(b, b)
        local a = b.wip and 0.35 or 1
        local screen = UI.Fill(b, "ARTWORK", { 0.16, 0.2, 0.23, a })
        screen:SetPoint("TOPLEFT", 8, -7)
        screen:SetPoint("BOTTOMRIGHT", -8, 18)
        b.screen = screen
        if b.value == "docked" then
            local panel = UI.Fill(b, "ARTWORK", { 0.12, 0.1, 0.08, 1 }, 1)
            panel:SetPoint("TOPLEFT", screen, "TOPLEFT")
            panel:SetPoint("BOTTOMLEFT", screen, "BOTTOMLEFT")
            panel:SetWidth(math.max(8, (cw - 16) * 0.3))
            for k = 1, 4 do
                local line = UI.Fill(b, "ARTWORK", { C.gold[1], C.gold[2], C.gold[3], 1 }, 2)
                line:SetHeight(1)
                line:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -5 - (k - 1) * 6)
                line:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -3, -5 - (k - 1) * 6)
            end
        elseif b.value == "game" then
            local box = UI.Fill(b, "ARTWORK", { 0.08, 0.07, 0.06, 1 }, 1)
            box:SetSize(22, math.max(12, h - 34))
            box:SetPoint("CENTER", screen, "CENTER")
            for k = 1, 4 do
                local key = UI.Fill(b, "ARTWORK", { 0.59, 0.12, 0.08, 1 }, 2)
                key:SetSize(14, 3)
                key:SetPoint("TOP", box, "TOP", 0, -3 - (k - 1) * 5)
            end
        else
            local ring = b:CreateTexture(nil, "ARTWORK", nil, 1)
            ring:SetTexture(ns.media .. "strips\\round")
            ring:SetSize(20, 20)
            ring:SetPoint("CENTER", screen, "CENTER")
            ring:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 0.35)
        end
        b.text = UI.Plain(b, 11, b.wip and C.dim or C.text)
        b.text:SetPoint("BOTTOM", 0, 4)
        b.text:SetText(b.wip and Tr["Medallion (WIP)"] or choice[2])
        if b.wip then b.text:SetAlpha(0.6) end
        b:SetScript("OnClick", function(self)
            if self.wip then return end
            ns.SetOption("gameMenu", self.value)
        end)
        Tip(b, b.wip and Tr["Medallion (WIP)"] or choice[2], choice[3])
        p.buttons[i] = b
    end
    function p:Refresh(on)
        local now = ns.db.gameMenu
        for _, b in ipairs(self.buttons) do
            local chosen = b.value == now
            Lit(b, chosen)
            if not b.wip then
                local c = chosen and GOLD_L or C.text
                b.text:SetTextColor(c[1], c[2], c[3])
            end
            b:SetAlpha(on == false and 0.4 or 1)
        end
    end
    p.spec = spec
    Answers(p, "gameMenu")
    return p
end

-- a tool: a key with its glyph and name, what it does under it
local CELL = 24
local function Tool(parent, x, y, w, spec, glyph, line)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", x, y)
    b:SetSize(w, 30)
    b.key = I.Key(b, b, "BACKGROUND")
    b.lit = I.Key(b, b, "HIGHLIGHT")
    b.lit.SetBlendMode("ADD")
    b.lit.SetAlpha(0.35)
    -- (2026-12-13, the user's: "a dedicated icon partition") the glyph in a
    -- square cell sunk into the key's left end: dark, its top edge in
    -- shadow and its foot lit, a fine rule closing it off from the name
    local cell = CELL
    b.cell = b:CreateTexture(nil, "BORDER", nil, 1)
    b.cell:SetSize(cell, cell)
    b.cell:SetPoint("LEFT", 6, 0)
    b.cell:SetColorTexture(0.035, 0.03, 0.025, 0.9)
    b.cellTop = b:CreateTexture(nil, "BORDER", nil, 2)
    b.cellTop:SetHeight(1)
    b.cellTop:SetPoint("TOPLEFT", b.cell, "TOPLEFT")
    b.cellTop:SetPoint("TOPRIGHT", b.cell, "TOPRIGHT")
    b.cellTop:SetColorTexture(0, 0, 0, 0.9)
    b.cellFoot = b:CreateTexture(nil, "BORDER", nil, 2)
    b.cellFoot:SetHeight(1)
    b.cellFoot:SetPoint("BOTTOMLEFT", b.cell, "BOTTOMLEFT")
    b.cellFoot:SetPoint("BOTTOMRIGHT", b.cell, "BOTTOMRIGHT")
    b.cellFoot:SetColorTexture(1, 0.94, 0.8, 0.14)
    b.rule = b:CreateTexture(nil, "BORDER", nil, 2)
    b.rule:SetSize(1, cell)
    b.rule:SetPoint("LEFT", b.cell, "RIGHT", 5, 0)
    b.rule:SetColorTexture(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.6)
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetTexture(ns.media .. "strips\\" .. glyph)
    UI.Crop(b.glyph)
    b.glyph:SetSize(cell - 6, cell - 6)
    b.glyph:SetPoint("CENTER", b.cell, "CENTER")
    b.glyph:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3])
    b.text = UI.Plain(b, 13, C.text)
    b.text:SetPoint("LEFT", b.rule, "RIGHT", 10, 0)
    b.text:SetText(spec.label)
    b.line = UI.Plain(parent, 11, C.dim)
    b.line:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 2, -5)
    b.line:SetText(line)
    b.spec = spec
    b:SetScript("OnClick", function() if spec.click then spec.click() end end)
    Tip(b, spec.label, spec.tip)
    function b:Refresh(on)
        self:SetEnabled(on ~= false)
        self:SetAlpha(on == false and 0.4 or 1)
    end
    return b
end

-- a simulation: its glyph and name, a line, its switch
local function Sim(parent, x, y, w, h, spec, name, glyph, add, s)
    local t = CreateFrame("Frame", nil, parent)
    t:SetPoint("TOPLEFT", x, y)
    t:SetSize(w, h)
    t.sunk = I.Sunk(t, t)
    t.glyph = t:CreateTexture(nil, "ARTWORK")
    t.glyph:SetTexture(ns.media .. "strips\\" .. glyph)
    UI.Crop(t.glyph)
    t.glyph:SetSize(17, 17)
    t.glyph:SetPoint("TOPLEFT", 12, -10)
    t.glyph:SetVertexColor(GOLD_L[1], GOLD_L[2], GOLD_L[3])
    t.name = UI.Plain(t, 13, C.text)
    t.name:SetPoint("LEFT", t.glyph, "RIGHT", 8, 0)
    t.name:SetText(name)
    t.line = UI.Plain(t, 10, C.dim)
    t.line:SetPoint("BOTTOMLEFT", 12, 10)
    t.line:SetText(Tr["A small panel sets it"])
    local sw = ns.OptionControl(t, spec, nil, "switch")
    sw:ClearAllPoints()
    sw:SetPoint("BOTTOMRIGHT", -10, 8)
    Tip(t, spec.label, spec.tip)
    t:EnableMouse(true)
    add(s, spec.label, sw, spec.key)
    return t
end

-- ------------------------------------------------------------ the page
function G.Build(f, width, add)
    -- Look: theme, font, the window's scale
    local look = Section(f, width, Tr["Look"])
    local inner = width - 2 * PAD - 12
    local fx = PAD + LABEL_W
    local pw = width - fx - PAD - 6
    local y = -(BAND_H + 12)
    local rows = {}
    local themes = Themes(look, fx, y, pw)
    table.insert(rows, { Tr["Theme"], y + 4, themes, "theme" })
    y = y - 24 - ROW_GAP - 4
    local faces
    if ns.faceChoosable and Spec("medaluiFace") then
        faces = Faces(look, fx, y, pw)
        table.insert(rows, { Tr["Font"], y - 10, faces, "medaluiFace" })
        y = y - 40 - ROW_GAP
    end
    -- the UI scale, then this window's (the pages' own sliders)
    local sliders = {}
    for _, key in ipairs({ "textSize", "optionsScale" }) do
        local spec = Spec(key)
        if spec then
            local c = ns.OptionControl(look, spec, inner, true)
            c:ClearAllPoints()
            c:SetPoint("TOPLEFT", PAD + 2, y)
            y = y - math.ceil(c:GetHeight()) - ROW_GAP
            table.insert(sliders, { spec, c })
        end
    end
    local card = Card(look, 0, 0, width, -y + 6, Tr["Look"], "plans")
    card:SetFrameLevel(look:GetFrameLevel())
    look.card, look.title = card, card.title
    for _, r in ipairs(rows) do
        Label(look, r[1], PAD + 2, r[2])
        add(look, r[1], r[3], r[4])
    end
    for _, sl in ipairs(sliders) do add(look, sl[1].label, sl[2], sl[1].key == "textSize" and "textSize" or nil) end
    look.tall = -y + 6

    -- Behaviour: the game menu beside the tools
    local beh = Section(f, width, Tr["Behaviour"])
    local half = math.floor((width - GAP) / 2)
    local menuH = 70
    local h = BAND_H + 12 + menuH + 46
    local mc = Card(beh, 0, 0, half, h, Tr["Game menu"], "menu")
    mc:SetFrameLevel(beh:GetFrameLevel())
    beh.title = mc.title
    local menus = Menus(beh, PAD, -(BAND_H + 10), half - 2 * PAD, menuH)
    local note = UI.Plain(beh, 11, C.dim)
    note:SetPoint("TOPLEFT", PAD + 2, -(BAND_H + 10 + menuH + 10))
    note:SetWidth(half - 2 * PAD - 4)
    note:SetJustifyH("LEFT")
    note:SetText(Tr["The menu Escape opens; its buttons stay the game's own. Takes a reload."])
    add(beh, Tr["Game menu"], menus, "gameMenu")
    local tc = Card(beh, half + GAP, 0, width - half - GAP, h, Tr["Tools"], "side-rate")
    tc:SetFrameLevel(beh:GetFrameLevel())
    local tw = width - half - GAP - 2 * PAD
    local tx = half + GAP + PAD
    local bind = Spec(nil, Tr["Bind keys"])
    if bind then
        add(beh, bind.label, Tool(beh, tx, -(BAND_H + 10), tw, bind, "side-rate",
            Tr["Point at an action button, press a key."]), nil)
    end
    local edit = Spec(nil, Tr["Edit unit frames"])
    if edit then
        add(beh, edit.label, Tool(beh, tx, -(BAND_H + 10 + 58), tw, edit, "edit",
            Tr["Move, size and shape every unit frame."]), nil)
    end
    beh.tall = h

    -- Preview: the three simulations
    local pre = Section(f, width, Tr["Preview"])
    local sims = {
        { "simParty", Tr["Party frames"], "side-group" },
        { "simCdm", Tr["Cooldowns"], "side-current" },
        { "simRolls", Tr["Rolls"], "side-roll" },
    }
    local tileH = 54
    local pc = Card(pre, 0, 0, width, BAND_H + 10 + tileH + 12, Tr["Preview"], "help")
    pc:SetFrameLevel(pre:GetFrameLevel())
    pre.title = pc.title
    local n = 0
    for _, sm in ipairs(sims) do
        if Spec(sm[1]) then n = n + 1 end
    end
    local sw = (width - 2 * PAD - (n - 1) * 8) / math.max(1, n)
    local i = 0
    for _, sm in ipairs(sims) do
        local spec = Spec(sm[1])
        if spec then
            Sim(pre, PAD + i * (sw + 8), -(BAND_H + 8), sw, tileH, spec, sm[2], sm[3], add, pre)
            i = i + 1
        end
    end
    pre.tall = BAND_H + 10 + tileH + 12
end
