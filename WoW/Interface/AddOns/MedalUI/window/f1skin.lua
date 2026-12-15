-- (2026-12-13, the user's pick C of /workspace/f1-skin-mockup.png: "Can
-- medalUI re-skin f1 forever without touching its addon folders?") F1
-- Forever's /f1 window (ForeverDBWindow) in the iron, its layout its own:
--   the window   the iron box (I.Box) behind it, its flat canvas cleared
--   its head     a bronze band across the header bar, a gold hair under it
--   its panels   the list and the entry raised plates (I.Cap), a bronze band
--                along the list's head (the entry has none: its pages start
--                at its top)
--   its colours  each frame's backdrop colours, as F1 sets them, swapped for
--                the iron's: its near-blacks for warm ink, its blues for gold;
--                the selected row a faint lift and a gold bar at its left
--                (F1's own accent), not a box. Colours F1 gives a meaning (a
--                faction, a quality, learned or not) are left as they are.
-- Nothing of F1's is written but its frames' looks, caught as F1 makes them
-- (a walk of its window while it is shown). Off: F1's own (after a reload,
-- as the swap stays on the frames it has caught).
local _, ns = ...
local I = ns.iron
local CUT = { 0.8, 0.77, 0.67 }         -- engraved words on a key (/mui's)

local f1 = {}
ns.f1skin = f1

-- ------------------------------------------------------------ notes
-- The skin leans on F1's insides (its window's fields, its Style colours),
-- which an update of F1 may change. What it meets that it did not expect
-- (a part missing, a step that failed, F1's version changed since the last
-- dress) is noted once, never shouted: /mdlui debug lists the notes. A
-- missing part is left in F1's own look; the rest is dressed as before.
f1.notes = {}
local noted = {}
local function Note(msg)
    if noted[msg] then return end
    noted[msg] = true
    table.insert(f1.notes, msg)
end
f1.Note = Note
function f1.Version()
    local meta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    local v = meta and meta("F1Forever", "Version")
    return type(v) == "string" and v ~= "" and v or nil
end

local BAGS = ns.media .. "bags\\"
local BAND_UNITS = 120               -- the head band's tile across (gen_bags.py)

-- F1's colours (its Style table, UI.lua), by their hex; to the iron's
local function hex(r, g, b)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil end
    return string.format("%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5),
        math.floor(b * 255 + 0.5))
end
local CLEAR = { 0, 0, 0, 0 }
local function Gold(a) local g = ns.gold.bright return { g[1], g[2], g[3], a or 1 } end
local function GoldL(a) local g = ns.gold.light return { g[1], g[2], g[3], a or 1 } end
-- (fills: SetBackdropColor)
local FILL = {
    ["0a0a0c"] = CLEAR,                          -- Canvas: the iron box shows
    ["050506"] = CLEAR,                          -- HeaderBg: the band shows
    ["0e0e11"] = { 0.055, 0.05, 0.04, 0.55 },    -- PanelBg, RowPassive
    ["131316"] = { 0.10, 0.088, 0.07, 0.72 },    -- RowEven, ButtonBg, PanelHeader
    ["101013"] = { 0.075, 0.068, 0.055, 0.6 },   -- RowOdd, TableHeaderBg
    ["164c70"] = function() return GoldL(0.12) end,   -- RowSelected, TabActiveBg
    ["181d24"] = { 0.20, 0.168, 0.11, 0.92 },    -- ButtonHoverBg
    ["16161a"] = { 0.19, 0.155, 0.09, 0.92 },    -- NavActive
    ["111111"] = { 0.07, 0.062, 0.05, 0.98 },    -- the class menu's
}
-- (edges: SetBackdropBorderColor)
local EDGE = {
    ["2e2e35"] = { 0.42, 0.35, 0.21, 1 },        -- CanvasBorder: bronze
    ["202025"] = { 0.30, 0.25, 0.16, 0.9 },      -- PanelBorder
    ["28282e"] = { 0.25, 0.21, 0.14, 0.85 },     -- RowBorder, ButtonBorder
    ["4ea8de"] = function() return Gold() end,   -- Accent, hovers, RowSelectedBorder
    ["2d86c4"] = function() return Gold() end,   -- TabActiveBorder
    ["2699ff"] = function() return Gold(0.7) end, -- Back / Forward's
}
-- (lines: an accent bar's, a tab's foot: SetColorTexture)
local LINE = {
    ["4ea8de"] = function() return GoldL() end,  -- Accent, Bullet
    ["2d86c4"] = function() return GoldL() end,
    ["ffd100"] = function() return GoldL() end,  -- Gold: the held page's foot
}
local function Swap(map, r, g, b, a)
    local to = map[hex(r, g, b) or ""]
    if type(to) == "function" then to = to() end
    if to then return to[1], to[2], to[3], to[4] end
    return r, g, b, a
end
f1.Swap = function(kind, r, g, b, a)
    return Swap(kind == "fill" and FILL or kind == "edge" and EDGE or LINE, r, g, b, a)
end

-- ------------------------------------------------------------ adopting
local seen = setmetatable({}, { __mode = "k" })
local win

local function AdoptLine(t)
    if not t or seen[t] or not t.SetColorTexture then return end
    seen[t] = true
    local set = t.SetColorTexture
    t.SetColorTexture = function(self, r, g, b, a) return set(self, Swap(LINE, r, g, b, a)) end
end

-- a frame with a backdrop: its colours swapped from now on, and now
local function Adopt(f)
    if seen[f] then return end
    seen[f] = true
    local fill, edge = f.SetBackdropColor, f.SetBackdropBorderColor
    local row = f.accent and f.iconBorder and true or false
    if f == win or f.mdluiClear then
        -- the window's own, and a head's under its band: none
        f.SetBackdropColor = function(self) return fill(self, 0, 0, 0, 0) end
        f.SetBackdropBorderColor = function(self) return edge(self, 0, 0, 0, 0) end
    else
        f.SetBackdropColor = function(self, r, g, b, a) return fill(self, Swap(FILL, r, g, b, a)) end
        f.SetBackdropBorderColor = function(self, r, g, b, a)
            -- a selected row: no box, its gold bar says it
            if row and hex(r, g, b) == "4ea8de" then return edge(self, 0, 0, 0, 0) end
            return edge(self, Swap(EDGE, r, g, b, a))
        end
    end
    if f.GetBackdropColor then
        local r, g, b, a = f:GetBackdropColor()
        if r then f:SetBackdropColor(r, g, b, a) end
    end
    if f.GetBackdropBorderColor then
        local r, g, b, a = f:GetBackdropBorderColor()
        if r then f:SetBackdropBorderColor(r, g, b, a) end
    end
end

local Key                            -- (a red button's iron: further down)
local function Walk(f, depth)
    if depth > 12 then return end
    if f.SetBackdropColor and f.GetBackdrop and f:GetBackdrop() then Adopt(f) end
    if f.accent then AdoptLine(f.accent) end
    if f.activeLine then AdoptLine(f.activeLine) end
    if f.Left and f.Middle and f.Right and not f.caption then Key(f) end
    for _, c in ipairs({ f:GetChildren() }) do Walk(c, depth + 1) end
end
f1.Walk = function() if win then Walk(win, 0) end end

-- ------------------------------------------------------------ the dress
-- a bronze band across region's top, h tall, a gold hair under it
local function Band(owner, h, inset)
    local t = owner:CreateTexture(nil, "BACKGROUND", nil, 2)
    t:SetTexture(BAGS .. "head", "REPEAT", "CLAMP")
    if t.SetHorizTile then t:SetHorizTile(true) end
    t:SetPoint("TOPLEFT", inset or 0, -(inset or 0))
    t:SetPoint("TOPRIGHT", -(inset or 0), -(inset or 0))
    t:SetHeight(h)
    local w = owner:GetWidth() or 0
    if w > 0 then t:SetTexCoord(0, w / BAND_UNITS, 0, 1) end
    local hair = owner:CreateTexture(nil, "BORDER", nil, 2)
    local g = ns.gold.dark
    hair:SetColorTexture(g[1], g[2], g[3], 0.65)
    hair:SetHeight(1)
    hair:SetPoint("TOPLEFT", t, "BOTTOMLEFT")
    hair:SetPoint("TOPRIGHT", t, "BOTTOMRIGHT")
    return t, hair
end

-- F1's close button (UIPanelCloseButton, the window's top right): its art
-- hidden for MedalUI's cross, inside the head's band (2026-12-13, the
-- user's: the game's red cross sat on the rim)
local function Close(ui)
    for _, c in ipairs({ ui:GetChildren() }) do
        local p = c.GetObjectType and c:GetObjectType() == "Button" and not c.caption and not c.navigationImage
            and c.GetNormalTexture and c:GetPoint(1)
        if p == "TOPRIGHT" then
            for _, r in ipairs({ c:GetRegions() }) do
                if r.GetObjectType and r:GetObjectType() == "Texture" then r:SetAlpha(0) end
            end
            for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture",
                "GetDisabledTexture" }) do
                local t = c[get] and c[get](c)
                if t then t:SetAlpha(0) end
            end
            c:ClearAllPoints()
            -- (2026-12-14) a seated key on the band, in from the rim (/mui's)
            c:SetPoint("RIGHT", ui, "TOPRIGHT", -11, -I.HEAD_MID)
            c:SetSize(24, 18)
            c.mdluiKey = I.Key(c, c, "BACKGROUND", 2)
            local dim, gold = CUT, ns.gold.light
            local x = c:CreateTexture(nil, "OVERLAY", nil, 7)
            x:SetSize(12, 12)
            x:SetPoint("CENTER")
            x:SetTexture(ns.media .. "strips\\close")
            x:SetVertexColor(dim[1], dim[2], dim[3])
            c.mdluiCross = x
            c:HookScript("OnEnter", function() x:SetVertexColor(gold[1], gold[2], gold[3]) end)
            c:HookScript("OnLeave", function() x:SetVertexColor(dim[1], dim[2], dim[3]) end)
            return c
        end
    end
end

-- the game's red button (UIPanelButtonTemplate: Raid Day Four Discoveries,
-- and the like inside): its art hidden, an iron key under its words
function Key(b)
    if seen[b] then return end
    seen[b] = true
    for _, part in ipairs({ "Left", "Middle", "Right", "LeftSeparator", "RightSeparator" }) do
        if b[part] and b[part].SetAlpha then b[part]:SetAlpha(0) end
    end
    for _, get in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do
        local t = b[get] and b[get](b)
        if t then t:SetAlpha(0) end
    end
    b.mdluiKey = I.Key(b, b, "BACKGROUND", 2)
    local text = b.GetFontString and b:GetFontString()
    local light, dim = ns.gold.light, CUT
    if text then
        I.Cut(text)
        text:SetTextColor(dim[1], dim[2], dim[3])
    end
    b:HookScript("OnEnter", function() if text then text:SetTextColor(light[1], light[2], light[3]) end end)
    b:HookScript("OnLeave", function() if text then text:SetTextColor(dim[1], dim[2], dim[3]) end end)
end

-- (2026-12-14, the user's: "improve the windows head") one of F1's own
-- buttons (button(): a backdrop and a caption) as an iron key: its box
-- cleared, the key under its words, lit gold under the pointer
local ROW_H = 18                       -- (2026-12-14) every piece on the head: the recess's own height
local function AsKey(b, w, h)
    if not b or b.mdluiKey then return end
    b.mdluiClear = true
    if seen[b] then
        b:SetBackdropColor(0, 0, 0, 0)
        b:SetBackdropBorderColor(0, 0, 0, 0)
    end
    if w then b:SetSize(w, h) end
    b.mdluiKey = I.Key(b, b, "BACKGROUND", 2)
    local text, light = CUT, ns.gold.light
    if b.caption then
        I.Cut(b.caption)
        b.caption:SetTextColor(text[1], text[2], text[3])
    end
    b:HookScript("OnEnter", function(self)
        if self.caption then self.caption:SetTextColor(light[1], light[2], light[3]) end
    end)
    b:HookScript("OnLeave", function(self)
        if self.caption then self.caption:SetTextColor(text[1], text[2], text[3]) end
    end)
end

-- an edit box (F1's styleEditBox: its own box, bgFrame) sunk in the iron:
-- its box hidden, a recess round it
local function Sunk(eb)
    if not eb or eb.mdluiRecess then return end
    if eb.bgFrame then eb.bgFrame:SetAlpha(0) end
    eb.mdluiRecess = I.Recess(eb, eb, ROW_H, "BACKGROUND", 1, 0, 0)
    eb:SetTextInsets(8, 8, 0, 0)
end

-- its header bar: the first child of the window with a backdrop that spans
-- its top (F1 keeps it in a local); the list's head: the left panel's
local function HeadOf(parent, h)
    for _, c in ipairs({ parent:GetChildren() }) do
        if c.GetBackdrop and c:GetBackdrop() and math.abs((c:GetHeight() or 0) - h) < 1 then
            local p, _, _, _, y = c:GetPoint(1)
            if p == "TOPLEFT" and (y or 0) > -4 then return c end
        end
    end
end

local function Dress(ui)
    win = ui
    -- F1 updated since the window was last dressed: worth a look
    local v, db = f1.Version(), ns.db
    if v and db then
        if db.f1SkinSeen and db.f1SkinSeen ~= v then
            Note("F1 Forever went from " .. db.f1SkinSeen .. " to " .. v .. ": look its window over")
        end
        db.f1SkinSeen = v
    end
    for _, part in ipairs({ "globalSearch", "globalSearchButton", "raidDiscoveries", "leftPanel", "rightPanel" }) do
        if not ui[part] then Note("no " .. part .. ": left in F1's own look") end
    end
    if not (ui.nav and ui.nav["Settings & Credits"]) then Note("no Settings & Credits key: left in F1's own look") end
    ui.mdluiBox = I.Box(ui)
    ui.mdluiClose = Close(ui)
    local head = HeadOf(ui, 44)
    if not head then Note("no header bar (44 high): the head left in F1's own look") end
    if head then
        head.mdluiClear = true
        -- (2026-12-14, the user's: "the edges don't look polished", the
        -- /mui window's shown) /mui's own head on the window: the band's
        -- ends cut as the rim's corners, the step under the medallion, the
        -- gold hair; the medallion up and out over the corner
        head.mdluiBand = I.Head(ui)
        local MEDAL, NUDGE = 46, 3
        local medal = CreateFrame("Frame", nil, ui)
        medal:SetSize(MEDAL, MEDAL)
        medal:SetPoint("CENTER", ui, "TOPLEFT", MEDAL / 2 - NUDGE, -(MEDAL / 2 - NUDGE))
        medal:SetFrameLevel(head:GetFrameLevel() + 10)
        -- its name at the left, on a medallion with F1's own icon; the
        -- search after it (F1 sets the head's pieces once, so they move)
        -- (2026-12-14) MedalUI's journal glyph in gold, not F1's teal icon
        local m = I.Medallion(medal, MEDAL, "journal")
        m.Place("CENTER", medal, "CENTER")
        head.mdluiMedal = m
        local GOLD = ns.gold.light
        local title = I.Engrave(ns.Text(head, 15))
        title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        title:SetText("F1 Forever")
        title:SetPoint("LEFT", ui, "TOPLEFT", MEDAL + 4, -I.HEAD_MID)
        head.mdluiTitle = title
        if ui.globalSearch then
            ui.globalSearch:ClearAllPoints()
            ui.globalSearch:SetPoint("LEFT", title, "RIGHT", 18, 0)
            ui.globalSearch:SetWidth(260)
            if ui.globalSearchButton then
                ui.globalSearchButton:ClearAllPoints()
                ui.globalSearchButton:SetPoint("LEFT", ui.globalSearch, "RIGHT", 8, 0)
            end
        end
        -- the search sunk, Search a key beside it
        if ui.globalSearch then
            ui.globalSearch:SetHeight(ROW_H)
            Sunk(ui.globalSearch)
        end
        AsKey(ui.globalSearchButton, 76, ROW_H)
        -- at the right, one row on the band's middle: the cross, the gear
        -- (F1's Settings & Credits) a square key, Raid Day Four
        -- Discoveries a key as tall
        local gear = ui.nav and ui.nav["Settings & Credits"]
        local close = ui.mdluiClose
        local right, gap = close, 6
        if gear then
            AsKey(gear, 24, ROW_H)
            gear:ClearAllPoints()
            if close then
                gear:SetPoint("RIGHT", close, "LEFT", -gap, 0)
            else
                gear:SetPoint("RIGHT", ui, "TOPRIGHT", -11, -I.HEAD_MID)
            end
            if gear.navigationImage then
                gear.navigationImage:ClearAllPoints()
                gear.navigationImage:SetPoint("CENTER")
                gear.navigationImage:SetSize(14, 14)
                local c = CUT
                gear.navigationImage:SetVertexColor(c[1], c[2], c[3])
            end
            right = gear
        end
        if ui.raidDiscoveries then
            Key(ui.raidDiscoveries)
            ui.raidDiscoveries:SetHeight(ROW_H)
            if right then
                ui.raidDiscoveries:ClearAllPoints()
                ui.raidDiscoveries:SetPoint("RIGHT", right, "LEFT", -gap, 0)
            end
        end
        -- F1's line under it: ours instead
        for _, r in ipairs({ head:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" and r.GetDrawLayer and r:GetDrawLayer() == "OVERLAY"
                and (r:GetHeight() or 0) <= 2 then
                r:SetAlpha(0)
            end
        end
    end
    for _, panel in ipairs({ ui.leftPanel, ui.rightPanel }) do
        if panel then
            panel.mdluiCap = I.Cap(panel, panel, "BACKGROUND", 1)
            -- a band only on a head of F1's own (the list's Browse): the
            -- entry panel has none, its pages filled from its top (2026-12-14,
            -- the user's screenshots: the Journal's cards ran over one)
            local lh = HeadOf(panel, 26)
            if lh then
                panel.mdluiBand = Band(lh, 26, 0)
                lh.mdluiClear = true            -- (its own fill off: the band is its ground)
            end
        end
    end
    -- caught as F1 makes them: a walk now and then while it is shown (the
    -- window's own OnUpdate: a hidden frame's never runs). A walk that
    -- fails is noted and not tried again.
    local stopped = false
    local function Sweep()
        if stopped then return end
        local ok, err = pcall(Walk, ui, 0)
        if not ok then
            stopped = true
            Note("the walk over F1's frames stopped: " .. tostring(err))
        end
    end
    Sweep()
    local t = 0
    ui:HookScript("OnUpdate", function(_, elapsed)
        t = t + (elapsed or 0)
        if t < 0.25 then return end
        t = 0
        Sweep()
    end)
    ui:HookScript("OnShow", Sweep)
end
-- the dress, its failures noted: F1's window left as far as it got
function f1.Dress(ui)
    local ok, err = pcall(Dress, ui)
    if not ok then Note("the dress stopped: " .. tostring(err)) end
    return ok
end
function f1.Report()
    local P = "|cffe0b84aMedalUI|r F1 skin"
    if not f1.Loaded() then print(P, "F1 Forever is not loaded") return end
    print(P, "F1 Forever " .. (f1.Version() or "(no version)") .. ", " .. (win and "dressed" or "not dressed yet")
        .. (#f1.notes == 0 and ", nothing unexpected" or ""))
    for _, n in ipairs(f1.notes) do print(P, n) end
end

-- ------------------------------------------------------------ waiting
-- F1 makes its window the first time it opens: looked for until then,
-- while F1 is loaded and the option on
local function On()
    return ns.db and ns.db.f1Skin ~= false
end
function f1.Try()
    if win or not On() then return true end
    local ui = _G.ForeverDBWindow
    if not ui then return false end
    f1.Dress(ui)
    return true
end

function f1.Loaded()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and loaded("F1Forever") and true or false
end

local watch = CreateFrame("Frame")
watch:RegisterEvent("PLAYER_LOGIN")
watch:RegisterEvent("ADDON_LOADED")
watch:SetScript("OnEvent", function(self)
    if not f1.Loaded() or not On() then return end
    self:UnregisterAllEvents()
    local t = 0
    self:SetScript("OnUpdate", function(s, elapsed)
        t = t + (elapsed or 0)
        if t < 0.5 then return end
        t = 0
        if f1.Try() then s:SetScript("OnUpdate", nil) end
    end)
end)
