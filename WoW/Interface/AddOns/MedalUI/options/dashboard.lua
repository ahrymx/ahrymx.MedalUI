-- Overview > Dashboard (2026-12-09, the user's pick A of
-- /workspace/dashboard-mockup-a.png): the page /mui opens on. Its head the
-- medal, the name, a line and a key to support MedalUI on Ko-fi (a copy box:
-- the game opens no browser); under it the player's own trays of shortcuts,
-- each a sunk well of tiles (a glyph struck into the plate over the name and
-- where it is).
-- A tile opens a settings page or one of MedalUI's windows.
--
-- A page is put in a tray by a right-click on it in the sidebar
-- (window.lua's rows: D.PageMenu); a window by a tray's "+ Add a window".
-- A tile's right-click moves or removes it; a tray's name, right-clicked,
-- renames, moves or removes the tray. "+ New tray" at the foot.
--
-- Saved shared by every profile: ns.db.dashboard, false until first changed
-- (then { trays = { { name, items = { { kind = "page", path } |
-- { kind = "window", id } } } } }). A page no longer found, or a window this
-- client has not, is left in the tray but not drawn.
local _, ns = ...
local Tr = ns.L

local UI = ns.OptionsUI
local C = UI.colors
local I = ns.iron

-- (2026-12-09, the user's: "5 per row would look much better") five a row,
-- each as wide as the well gives it
local PER_ROW, TILE_H, TILE_GAP = 5, 92, 10
local STRUCK = 40                       -- a tile's struck glyph
-- (2026-12-10, the user's: "make the colours on the dashboard's glyphs pop
-- a bit. Maybe a soft glow?") its face a warm brass at rest, a soft gold
-- glow behind it; under the pointer the face gold, the glow brighter
local WORN = { 0.82, 0.67, 0.38 }
local GLOW_REST, GLOW_OVER = 0.22, 0.42
local WELL_PAD, TRAY_GAP, HEAD_H = 8, 18, 24
local HERO_H = 96
local KOFI = "https://ko-fi.com/ahrymx"
local WARM = { 0.9, 0.55, 0.47 }

local D = {}
ns.Dashboard = D

-- ------------------------------------------------------------ the windows
-- MedalUI's windows a tile can open: name, glyph, whether this client has
-- it, and how it opens (the settings window shut first: what it opens is
-- the point of the click)
local function Slash(cmd)
    local H = ns.gameMenu and ns.gameMenu.Handler
    return H and H(cmd)
end
D.WINDOWS = {
    { id = "editor", name = Tr["Unit-frame editor"], glyph = "edit",
        can = function() return ns.OpenEditor ~= nil end, open = function() ns.OpenEditor() end, keep = true },
    { id = "cdm", name = Tr["Cooldown Manager"], glyph = "side-current",
        can = function() return ns.OpenCooldownManager ~= nil and (C_CooldownViewer ~= nil or _G.CooldownViewerSettings ~= nil) end,
        open = function() ns.OpenCooldownManager() end },
    { id = "clickcast", name = Tr["Click Casting"], glyph = "mouse-left",
        can = function() return Slash("/cc") ~= nil or type(_G.ToggleClickBindingFrame) == "function" end,
        open = function()
            local fn = Slash("/cc")
            if fn then fn("") elseif _G.ToggleClickBindingFrame then _G.ToggleClickBindingFrame() end
        end },
    { id = "meter", name = Tr["Meter"], glyph = "side-meter",
        can = function() return ns.meterWindow ~= nil end, open = function() ns.meterWindow.Open() end },
    { id = "chatlog", name = Tr["Chat log"], glyph = "chat-tools",
        can = function() return ns.ToggleChatLog ~= nil end, open = function() ns.ToggleChatLog() end },
    { id = "rolls", name = Tr["Rolls"], glyph = "side-roll",
        can = function() return ns.rolls ~= nil and ns.rolls.Open ~= nil end,
        open = function() ns.rolls.Open() end },
    { id = "keybind", name = Tr["Key bindings"], glyph = "side-rate",
        can = function() return ns.KeybindMode ~= nil end, open = function() ns.KeybindMode() end },
    { id = "movers", name = Tr["Move the console"], glyph = "side-pin",
        can = function() return ns.ShowConsoleMovers ~= nil end, open = function() ns.ShowConsoleMovers(true) end },
    { id = "setup", name = Tr["Setup wizard"], glyph = "plans",
        can = function() return ns.OpenSetup ~= nil end, open = function() ns.OpenSetup() end },
}
-- (2026-12-10, the user's pick B of /workspace/shortcut-glyphs-mockup.png)
-- each page's own glyph, not its category's (Party and Raid alike, Quests
-- and Chat alike); a page not here takes its category's
local GLYPHS = {
    modules = "view-grid", general = "plans", tutorials = "help",
    ["shared/visibility"] = "lfg", ["shared/auras"] = "side-auras", ["shared/minimap"] = "map",
    ["shared/sounds"] = "sound", ["shared/look"] = "side-quality",
    ["console/general"] = "view-minimal", ["console/bar"] = "skills", ["console/paging"] = "journal",
    ["console/cast"] = "spellbook", ["console/overhead"] = "chevron-up",
    ["cooldowns/essential"] = "legacy", ["cooldowns/utility"] = "side-current",
    ["cooldowns/buffs"] = "achievement", ["cooldowns/bars"] = "side-meter",
    ["units/general"] = "character", ["units/party"] = "social", ["units/raid"] = "side-group",
    ["units/battleground"] = "pvp", ["units/boss"] = "quest-dungeon", ["units/arena"] = "role-damage",
    chat = "chat", side = "view-full", strips = "drawer-frame", quests = "quests", tray = "side-route",
    windows = "view-bags", toasts = "reputation", tooltips = "log",
    questiedb = "questlog", radial = "radial",
}
D.GLYPHS = GLYPHS

local function Window(id)
    for _, w in ipairs(D.WINDOWS) do if w.id == id then return w end end
end

-- ------------------------------------------------------------ the trays
-- (2026-12-09, the user's: "Some default trays?") until the first change,
-- two: the pages most opened, and the windows (a fresh copy each time: a
-- change writes it)
local function Page(path) return { kind = "page", path = path } end
local function Win(id) return { kind = "window", id = id } end
local function Defaults()
    return {
        { name = Tr["Favourites"], items = { Page("console/bar"), Page("units/party"), Page("units/raid"),
            Page("quests"), Page("chat") } },
        { name = Tr["Tools"], items = { Win("editor"), Win("movers"), Win("keybind"), Win("cdm"),
            Win("clickcast") } },
    }
end
-- the saved trays (written on first change; until then the defaults)
local function Trays()
    local d = ns.db.dashboard
    if type(d) == "table" and type(d.trays) == "table" then return d.trays end
    return Defaults()
end
local function Keep(trays)
    ns.db.dashboard = { trays = trays }
    if D.Draw then D.Draw() end
end
D.Trays = Trays

local function Same(a, b)
    return a.kind == b.kind and (a.path or a.id) == (b.path or b.id)
end
-- what an item is, to draw: its name, where it is, its glyph; nil where it
-- is not here (a page gone, a window this client has not)
local function Look(it)
    if it.kind == "window" then
        local w = Window(it.id)
        if not (w and w.can()) then return end
        return { name = w.name, crumb = Tr["Window"], glyph = w.glyph }
    end
    local at = ns.OptionsItem and ns.OptionsItem(it.path)
    if not at then return end
    local id = tostring(it.path):match("^([^/#]+)")
    return { name = at.name, crumb = at.cat or "", glyph = GLYPHS[it.path] or GLYPHS[id] or at.glyph or "menu" }
end
D.Look = Look

local function Run(it)
    if it.kind == "window" then
        local w = Window(it.id)
        if not (w and w.can()) then return end
        if not w.keep and ns.CloseOptions then ns.CloseOptions() end
        w.open()
    elseif ns.OpenOptions then
        ns.OpenOptions(it.path)
    end
end
D.Run = Run

-- in tray t: true where it already is
local function Holds(t, it)
    for _, x in ipairs(t.items) do if Same(x, it) then return true end end
    return false
end
-- it put in (or taken out of) tray i
function D.Toggle(i, it)
    local trays = Trays()
    local t = trays[i]
    if not t then return end
    for k, x in ipairs(t.items) do
        if Same(x, it) then
            table.remove(t.items, k)
            return Keep(trays)
        end
    end
    table.insert(t.items, it)
    Keep(trays)
end
function D.NewTray(name, first)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if name == "" then return end
    local trays = Trays()
    table.insert(trays, { name = name, items = first and { first } or {} })
    Keep(trays)
end
function D.Rename(i, name)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    local trays = Trays()
    if name == "" or not trays[i] then return end
    trays[i].name = name
    Keep(trays)
end
function D.MoveTray(i, by)
    local trays = Trays()
    local j = i + by
    if not (trays[i] and trays[j]) then return end
    trays[i], trays[j] = trays[j], trays[i]
    Keep(trays)
end
function D.RemoveTray(i)
    local trays = Trays()
    if not trays[i] then return end
    table.remove(trays, i)
    Keep(trays)
end
-- tray i's item k moved by `by` within it, or to the end of tray `to`
function D.Move(i, k, by, to)
    local trays = Trays()
    local t = trays[i]
    local it = t and t.items[k]
    if not it then return end
    if to then
        if not trays[to] or Holds(trays[to], it) then return end
        table.remove(t.items, k)
        table.insert(trays[to].items, it)
    else
        local j = k + by
        if not t.items[j] then return end
        t.items[k], t.items[j] = t.items[j], t.items[k]
    end
    Keep(trays)
end
function D.Remove(i, k)
    local trays = Trays()
    if not (trays[i] and trays[i].items[k]) then return end
    table.remove(trays[i].items, k)
    Keep(trays)
end

-- ------------------------------------------------------------ asking
-- a name for a tray (new, or renamed), and the Ko-fi link to copy
local function Box(dialog)
    return dialog.editBox or dialog.EditBox or (dialog.GetEditBox and dialog:GetEditBox())
end
StaticPopupDialogs.MEDALUI_TRAY_NAME = {
    text = "%s",
    button1 = OKAY or Tr["Okay"],
    button2 = CANCEL or Tr["Cancel"],
    hasEditBox = true,
    maxLetters = 32,
    OnShow = function(self, data)
        local box = Box(self)
        box:SetText(data and data.text or "")
        box:HighlightText()
    end,
    OnAccept = function(self, data) if data and data.Done then data.Done(Box(self):GetText()) end end,
    EditBoxOnEnterPressed = function(self, data)
        local dialog = self:GetParent()
        if data and data.Done then data.Done(self:GetText()) end
        dialog:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
function D.Ask(title, text, Done)
    local p = StaticPopup_Show("MEDALUI_TRAY_NAME", title, nil, { text = text, Done = Done })
    D.asked = p
    return p
end
StaticPopupDialogs.MEDALUI_KOFI = {
    text = Tr["Thank you for supporting MedalUI. The game cannot open a browser: press Ctrl+C to copy "
        .. "the link, then paste it into yours."],
    button1 = CLOSE or Tr["Close"],
    hasEditBox = true,
    editBoxWidth = 260,
    OnShow = function(self)
        local box = Box(self)
        box:SetText(KOFI)
        box:HighlightText()
        box:SetFocus()
    end,
    -- the link stays the link, however it is typed over
    EditBoxOnTextChanged = function(self)
        if self:GetText() ~= KOFI then
            self:SetText(KOFI)
            self:HighlightText()
        end
    end,
    EditBoxOnEnterPressed = function(self) self:GetParent():Hide() end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}
D.KOFI = KOFI
function D.Support() return StaticPopup_Show("MEDALUI_KOFI") end

-- ------------------------------------------------------------ the menus
local menu
local function Menu()
    menu = menu or I.Menu({ name = "MedalUIDashboardMenu", width = 200 })
    return menu
end
D.Menu = Menu

local function NewTrayFor(it)
    D.Ask(Tr["Name the new tray"], "", function(name) D.NewTray(name, it) end)
end

-- (window.lua's sidebar) a page right-clicked: each tray, ticked where it
-- holds it (picked again it comes out), a new tray, and Open
function D.PageMenu(owner, path)
    local it = { kind = "page", path = path }
    local look = Look(it)
    -- (2026-12-09, the user's) the Dashboard itself: nothing to put in a
    -- tray, only Open
    if path == "dashboard" then
        return Menu().Open(look and look.name or path, { { label = Tr["Open"], Click = function() Run(it) end } })
    end
    local items = {}
    for i, t in ipairs(Trays()) do
        table.insert(items, { label = t.name, on = Holds(t, it), Click = function() D.Toggle(i, it) end,
            tip = Holds(t, it) and Tr["In this tray. Click: take it out."] or Tr["Click: put it in this tray."] })
    end
    table.insert(items, { rule = true })
    table.insert(items, { label = Tr["Add to a new tray…"], Click = function() NewTrayFor(it) end })
    table.insert(items, { label = Tr["Open"], Click = function() Run(it) end })
    Menu().Open(look and look.name or path, items)
end

-- a tile right-clicked: open, move it, take it out
local function TileMenu(i, k)
    local trays = Trays()
    local it = trays[i] and trays[i].items[k]
    if not it then return end
    local look = Look(it)
    local items = { { label = Tr["Open"], Click = function() Run(it) end } }
    for j, t in ipairs(trays) do
        if j ~= i and not Holds(t, it) then
            table.insert(items, { label = format(Tr["Move to %s"], t.name), Click = function() D.Move(i, k, nil, j) end })
        end
    end
    if k > 1 then table.insert(items, { label = Tr["Move left"], Click = function() D.Move(i, k, -1) end }) end
    if k < #trays[i].items then
        table.insert(items, { label = Tr["Move right"], Click = function() D.Move(i, k, 1) end })
    end
    table.insert(items, { rule = true })
    table.insert(items, { label = Tr["Remove"], warm = true, Click = function() D.Remove(i, k) end })
    Menu().Open((look and look.name or "") .. (look and look.crumb ~= "" and ("  ·  " .. look.crumb) or ""), items)
end
D.TileMenu = TileMenu

-- a tray's name right-clicked: rename, move, remove (asked first if it holds any)
local confirm
local function TrayMenu(i, anchor)
    local trays = Trays()
    local t = trays[i]
    if not t then return end
    local items = { { label = Tr["Rename"], Click = function()
        D.Ask(Tr["Rename the tray"], t.name, function(name) D.Rename(i, name) end)
    end } }
    if i > 1 then table.insert(items, { label = Tr["Move up"], Click = function() D.MoveTray(i, -1) end }) end
    if i < #trays then table.insert(items, { label = Tr["Move down"], Click = function() D.MoveTray(i, 1) end }) end
    table.insert(items, { rule = true })
    table.insert(items, { label = Tr["Remove tray"], warm = true, Click = function()
        if #t.items == 0 then return D.RemoveTray(i) end
        confirm = confirm or I.Confirm({ name = "MedalUIDashboardConfirm", yes = Tr["Remove"], width = 260 })
        confirm.Open(anchor, format(Tr["Remove %s?"], t.name),
            format(Tr["Its %d shortcuts go with it."], #t.items), function() D.RemoveTray(i) end)
    end })
    Menu().Open(t.name, items)
end
D.TrayMenu = TrayMenu

-- a window put in tray i: the windows, ticked where it holds them; greyed
-- (and not offered) where this client has not the window
local function WindowMenu(i)
    local t = Trays()[i]
    if not t then return end
    local items = {}
    for _, w in ipairs(D.WINDOWS) do
        if w.can() then
            local it = { kind = "window", id = w.id }
            table.insert(items, { label = w.name, on = Holds(t, it), Click = function() D.Toggle(i, it) end })
        end
    end
    Menu().Open(format(Tr["Add a window to %s"], t.name), items)
end
D.WindowMenu = WindowMenu

-- ------------------------------------------------------------ drawing
local function Text(parent, size, color, serif)
    local fs = (serif and UI.Serif or UI.Plain)(parent, size, color)
    I.Engrave(fs)
    return fs
end

-- a link of words: dim, gold under the pointer
local function Link(parent, words, click, tip)
    local b = CreateFrame("Button", nil, parent)
    b.text = Text(b, 11, C.dim)
    b.text:SetPoint("RIGHT", 0, 0)
    b.text:SetText(words)
    b:SetSize(math.ceil(b.text:GetStringWidth() or 60) + 4, 16)
    b:SetScript("OnClick", click)
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3])
        if tip then UI.Tip(self, words, tip) end
    end)
    b:SetScript("OnLeave", function(self)
        self.text:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        if GameTooltip then GameTooltip:Hide() end
    end)
    return b
end

-- the head: the medal, the name, a line, the version, the Ko-fi key
local function Hero(s, width)
    local h = CreateFrame("Frame", nil, s)
    h:SetSize(width, HERO_H)
    I.Sunk(h, h)
    h.logo = h:CreateTexture(nil, "ARTWORK")
    h.logo:SetTexture(ns.media .. "options\\logo")
    h.logo:SetSize(84, 84)
    h.logo:SetPoint("CENTER", h, "LEFT", 58, 0)
    h.title = Text(h, 26, ns.gold.light, true)
    h.title:SetPoint("TOPLEFT", 112, -14)
    h.title:SetText("MedalUI")
    h.line = Text(h, 12, C.dim)
    h.line:SetPoint("TOPLEFT", 114, -50)
    h.line:SetWidth(width - 114 - 200)
    h.line:SetJustifyH("LEFT")
    h.line:SetText(Tr["Your shortcuts, in trays of your own. Right-click a page in the sidebar to add it."])
    local get = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    h.version = Text(h, 11, C.dim)
    h.version:SetPoint("TOPRIGHT", -14, -12)
    h.version:SetText(get and get("MedalUI", "Version") or "")
    local k = CreateFrame("Button", nil, h)
    k:SetSize(162, 26)
    k:SetPoint("BOTTOMRIGHT", -14, 18)
    k.key = I.Key(k, k, "BACKGROUND")
    local hl = I.Key(k, k, "HIGHLIGHT")
    hl.SetBlendMode("ADD")
    hl.SetAlpha(0.22)
    k.heart = k:CreateTexture(nil, "ARTWORK")
    k.heart:SetTexture(ns.media .. "options\\heart")
    k.heart:SetSize(13, 13)
    k.heart:SetPoint("LEFT", 14, 0)
    k.heart:SetVertexColor(WARM[1], WARM[2], WARM[3], 1)
    k.word = I.Cut(UI.Plain(k, 13, C.text))
    k.word:SetPoint("LEFT", k.heart, "RIGHT", 8, 0)
    k.word:SetText(Tr["Support on Ko-fi"])
    k:SetScript("OnClick", D.Support)
    k:SetScript("OnEnter", function(self)
        UI.Tip(self, Tr["Support on Ko-fi"], KOFI .. "\n" .. Tr["Click: the link, to copy."])
    end)
    k:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    h.kofi = k
    return h
end

-- a tile: its plate, its glyph struck into it over the name and where it
-- is; gold-edged under the pointer
local function Tile(parent, tileW)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(tileW, TILE_H)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.plate = I.Box(b)
    b.edge = UI.Outline(b, "OVERLAY", C.gold, 0)
    for _, t in ipairs(b.edge) do t:Hide() end
    -- (pick B) its glyph struck into the plate: a lit lip under it, the
    -- cut, its worn face; the face gold under the pointer
    local function Struck(sub, dy, col)
        local t = b:CreateTexture(nil, "ARTWORK", nil, sub)
        t:SetSize(STRUCK, STRUCK)
        t:SetPoint("CENTER", b, "TOP", 0, -32 + dy)
        t:SetVertexColor(col[1], col[2], col[3], col[4])
        return t
    end
    b.glow = b:CreateTexture(nil, "BORDER")
    b.glow:SetTexture(ns.media .. "character\\glow")
    b.glow:SetBlendMode("ADD")
    b.glow:SetSize(STRUCK * 1.9, STRUCK * 1.6)
    b.glow:SetPoint("CENTER", b, "TOP", 0, -32)
    b.glow:SetVertexColor(ns.gold.light[1], ns.gold.light[2], ns.gold.light[3], GLOW_REST)
    b.lip = Struck(0, -1, { 1, 0.94, 0.8, 0.22 })
    b.cut = Struck(1, 0.5, { 0, 0, 0, 0.85 })
    b.face = Struck(2, 0, { WORN[1], WORN[2], WORN[3], 1 })
    function b.SetGlyph(g)
        local file = ns.media .. "strips\\" .. g
        for _, t in ipairs({ b.lip, b.cut, b.face }) do t:SetTexture(file) end
    end
    function b.Lit(on)
        local c = on and ns.gold.light or WORN
        b.face:SetVertexColor(c[1], c[2], c[3], 1)
        local g = ns.gold.light
        b.glow:SetVertexColor(g[1], g[2], g[3], on and GLOW_OVER or GLOW_REST)
    end
    b.name = Text(b, 12, C.text)
    b.name:SetPoint("TOP", 0, -58)
    b.name:SetWidth(tileW - 12)
    b.name:SetWordWrap(false)
    b.crumb = Text(b, 10, C.dim)
    b.crumb:SetPoint("TOP", b.name, "BOTTOM", 0, -3)
    b.crumb:SetWidth(tileW - 12)
    b.crumb:SetWordWrap(false)
    b:SetScript("OnClick", function(self, button)
        if button == "RightButton" then return TileMenu(self.tray, self.at) end
        Run(self.item)
    end)
    b:SetScript("OnEnter", function(self)
        for _, t in ipairs(self.edge) do t:Show() end
        self.Lit(true)
        UI.Tip(self, self.look.name, Tr["Click: open it. Right-click: move or remove it."])
    end)
    b:SetScript("OnLeave", function(self)
        for _, t in ipairs(self.edge) do t:Hide() end
        self.Lit(false)
        if GameTooltip then GameTooltip:Hide() end
    end)
    return b
end

-- "+ New tray": a dashed edge round its words, gold under the pointer
local function NewTray(parent, width)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 34)
    b.dashes = {}
    local function Dash(point, x, y, w, h)
        local t = b:CreateTexture(nil, "ARTWORK")
        t:SetPoint(point, x, y)
        t:SetSize(w, h)
        t:SetColorTexture(C.goldDark[1], C.goldDark[2], C.goldDark[3], 0.7)
        table.insert(b.dashes, t)
    end
    for x = 0, width - 4, 10 do
        Dash("TOPLEFT", x, 0, 4, 1)
        Dash("BOTTOMLEFT", x, 0, 4, 1)
    end
    for y = 0, 30, 10 do
        Dash("TOPLEFT", 0, -y, 1, 4)
        Dash("TOPRIGHT", 0, -y, 1, 4)
    end
    b.text = Text(b, 12, C.dim, true)
    b.text:SetPoint("CENTER")
    b.text:SetText("+  " .. Tr["New tray"])
    b:SetScript("OnClick", function() D.Ask(Tr["Name the new tray"], "", function(name) D.NewTray(name) end) end)
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3])
        for _, t in ipairs(self.dashes) do t:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1) end
    end)
    b:SetScript("OnLeave", function(self)
        self.text:SetTextColor(C.dim[1], C.dim[2], C.dim[3])
        for _, t in ipairs(self.dashes) do t:SetVertexColor(1, 1, 1, 1) end
    end)
    return b
end

-- a tray: its head (the name, how many, a rule, "+ Add a window") and its
-- well; the tiles laid in it by Draw
local function Tray(parent, width)
    local t = CreateFrame("Frame", nil, parent)
    t:SetWidth(width)
    t.head = CreateFrame("Button", nil, t)
    t.head:SetPoint("TOPLEFT", 0, 0)
    t.head:SetHeight(18)
    t.head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    t.name = Text(t.head, 14, C.gold, true)
    t.name:SetPoint("LEFT", 4, 0)
    t.count = Text(t.head, 11, C.dim)
    t.count:SetPoint("LEFT", t.name, "RIGHT", 8, -1)
    t.head:SetScript("OnClick", function(self) TrayMenu(t.index, self) end)
    t.head:SetScript("OnEnter", function()
        t.name:SetTextColor(C.goldBright[1], C.goldBright[2], C.goldBright[3])
        UI.Tip(t.head, t.name:GetText(), Tr["Click or right-click: rename, move or remove the tray."])
    end)
    t.head:SetScript("OnLeave", function()
        t.name:SetTextColor(C.gold[1], C.gold[2], C.gold[3])
        if GameTooltip then GameTooltip:Hide() end
    end)
    t.add = Link(t, "+ " .. Tr["Add a window"], function() WindowMenu(t.index) end,
        Tr["One of MedalUI's windows in this tray: the editor, the Cooldown Manager, Click Casting…"])
    t.add:SetPoint("TOPRIGHT", -4, -1)
    t.rule = UI.Fill(t, "ARTWORK", C.goldDark)
    t.rule:SetHeight(1)
    t.rule:SetPoint("LEFT", t.count, "RIGHT", 10, 0)
    t.rule:SetPoint("RIGHT", t.add, "LEFT", -10, 0)
    t.rule:SetAlpha(0.5)
    t.well = CreateFrame("Frame", nil, t)
    t.well:SetPoint("TOPLEFT", 0, -HEAD_H)
    t.well:SetPoint("TOPRIGHT", 0, -HEAD_H)
    I.Sunk(t, t.well)
    t.empty = Text(t.well, 12, C.dim)
    t.empty:SetPoint("CENTER")
    t.empty:SetText(Tr["Right-click a page in the sidebar to add it here."])
    t.tiles = {}
    return t
end

-- The page's section (window.lua's Dashboard): the head, the trays and the
-- new tray's place, drawn again as they change. relayout: the page laid
-- out again.
function D.Build(s, width, relayout)
    s.hero = Hero(s, width)
    s.hero:SetPoint("TOPLEFT", 0, 0)
    s.trays = {}
    s.new = NewTray(s, width)
    local perRow = PER_ROW
    local tileW = math.floor((width - 2 * WELL_PAD - (perRow - 1) * TILE_GAP) / perRow)
    function D.Draw()
        local y = -(HERO_H + TRAY_GAP)
        local trays = Trays()
        for i, tray in ipairs(trays) do
            local t = s.trays[i] or Tray(s, width)
            s.trays[i] = t
            t.index = i
            t.name:SetText(tray.name)
            t.head:SetWidth(math.ceil(t.name:GetStringWidth() or 0) + 40)
            local shown = {}
            for k, it in ipairs(tray.items) do
                local look = Look(it)
                if look then table.insert(shown, { it = it, at = k, look = look }) end
            end
            t.count:SetText(#shown)
            local rows = math.max(1, math.ceil(#shown / perRow))
            local wellH = rows * TILE_H + (rows - 1) * TILE_GAP + 2 * WELL_PAD
            if #shown == 0 then wellH = 44 end
            t.well:SetHeight(wellH)
            t.empty:SetShown(#shown == 0)
            for n, sh in ipairs(shown) do
                local b = t.tiles[n] or Tile(t.well, tileW)
                t.tiles[n] = b
                b.item, b.tray, b.at, b.look = sh.it, i, sh.at, sh.look
                b.SetGlyph(sh.look.glyph)
                b.glyph = sh.look.glyph
                b.name:SetText(sh.look.name)
                b.crumb:SetText(sh.look.crumb)
                local col, row = (n - 1) % perRow, math.floor((n - 1) / perRow)
                b:ClearAllPoints()
                b:SetPoint("TOPLEFT", WELL_PAD + col * (tileW + TILE_GAP), -(WELL_PAD + row * (TILE_H + TILE_GAP)))
                b:Show()
            end
            for n = #shown + 1, #t.tiles do t.tiles[n]:Hide() end
            local tall = HEAD_H + wellH
            t:SetHeight(tall)
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", 0, y)
            t:Show()
            y = y - tall - TRAY_GAP
        end
        for i = #trays + 1, #s.trays do s.trays[i]:Hide() end
        s.new:ClearAllPoints()
        s.new:SetPoint("TOPLEFT", 0, y)
        y = y - 34
        s.tall = -y + 8
        if relayout then relayout() end
    end
    D.section = s
    D.Draw()
end
