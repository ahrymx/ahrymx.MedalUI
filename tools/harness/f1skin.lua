-- `luajit tools/harness.lua solo f1skin`: F1 Forever's window in the iron
-- (window/f1skin.lua). A window built as F1's UI.lua builds it (its names,
-- its fields, its Style colours), backdrops faked (the harness has none):
-- the dress found, F1's colours swapped as it sets them, those it gives a
-- meaning kept, frames made later caught, and nothing done while off.
local env = ...
local ns = env.medalui
local f1 = ns.f1skin
local fire = env.fire

local function backdrop(f)
    f.bd, f.fill, f.edge = nil, { 1, 1, 1, 1 }, { 1, 1, 1, 1 }
    function f.SetBackdrop(self, b) self.bd = b end
    function f.GetBackdrop(self) return self.bd end
    function f.SetBackdropColor(self, r, g, b, a) self.fill = { r, g, b, a or 1 } end
    if not f.SetTextInsets then function f.SetTextInsets() end end
    function f.GetBackdropColor(self) return unpack(self.fill) end
    function f.SetBackdropBorderColor(self, r, g, b, a) self.edge = { r, g, b, a or 1 } end
    function f.GetBackdropBorderColor(self) return unpack(self.edge) end
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8" })
    return f
end
local function rgb(h)
    return tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, 1
end
local function show(c)
    return string.format("%.2f,%.2f,%.2f,%.2f", c[1], c[2], c[3], c[4] or 1)
end
-- a texture's colour, as SetColorTexture last set it
local function line(t)
    local set = t.SetColorTexture
    function t.SetColorTexture(self, r, g, b, a)
        self.colour = { r, g, b, a or 1 }
        if set then return set(self, r, g, b, a) end
    end
    return t
end

-- the window, as A.Show makes it
local ui = backdrop(CreateFrame("Frame", "ForeverDBWindow", UIParent))
ui:SetSize(1100, 765)
ui:SetBackdropColor(rgb("0a0a0c"))
ui:SetBackdropBorderColor(rgb("2e2e35"))
local headerBar = backdrop(CreateFrame("Frame", nil, ui))
headerBar:SetPoint("TOPLEFT", 1, -1)
headerBar:SetPoint("TOPRIGHT", -1, -1)
headerBar:SetHeight(44)
headerBar:SetBackdropColor(rgb("050506"))
-- (the game's GetObjectType and GetDrawLayer, which the harness's regions lack)
local function kind(r, k, layer)
    r.GetObjectType = function() return k end
    if layer then r.GetDrawLayer = function() return layer end end
    return r
end
local headerLine = kind(headerBar:CreateTexture(nil, "OVERLAY"), "Texture", "OVERLAY")
headerLine:SetHeight(1)
local close = kind(CreateFrame("Button", nil, ui), "Button")
close:SetPoint("TOPRIGHT", -4, -4)
local closeArt = kind(close:CreateTexture(nil, "ARTWORK"), "Texture", "ARTWORK")
ui.leftPanel = backdrop(CreateFrame("Frame", nil, ui))
ui.leftPanel:SetPoint("TOPLEFT", 20, -223)
ui.leftPanel:SetSize(335, 497)
ui.leftPanel:SetBackdropColor(rgb("0e0e11"))
ui.leftPanel:SetBackdropBorderColor(rgb("202025"))
ui.rightPanel = backdrop(CreateFrame("Frame", nil, ui))
ui.rightPanel:SetPoint("TOPLEFT", 365, -223)
ui.rightPanel:SetSize(715, 497)
local leftHead = backdrop(CreateFrame("Frame", nil, ui.leftPanel))
leftHead:SetPoint("TOPLEFT", 1, -1)
leftHead:SetPoint("TOPRIGHT", -1, -1)
leftHead:SetHeight(26)
leftHead:SetBackdropColor(rgb("131316"))
-- a list row (row()): its accent bar; the selected one, and an Alliance one
local function row(parent)
    local r = backdrop(CreateFrame("Button", nil, parent))
    r.accent = line(r:CreateTexture(nil, "OVERLAY"))
    r.iconBorder = r:CreateTexture(nil, "BACKGROUND")
    return r
end
ui.list = CreateFrame("Frame", nil, ui.leftPanel)
local sel = row(ui.list)
sel:SetBackdropColor(rgb("164c70"))
sel:SetBackdropBorderColor(rgb("4ea8de"))
sel.accent:SetColorTexture(rgb("4ea8de"))
local ally = row(ui.list)
ally:SetBackdropColor(0.07, 0.11, 0.18, 0.98)
-- a button (button()), tab-styled active
local nav = backdrop(CreateFrame("Button", nil, ui))
nav.caption = nav:CreateFontString()
nav:SetBackdropColor(rgb("164c70"))
nav:SetBackdropBorderColor(rgb("2d86c4"))

-- the head's pieces, placed once (A.Show): the search, its button, the red
-- Raid Day Four Discoveries (UIPanelButtonTemplate)
ui.globalSearch = CreateFrame("EditBox", nil, headerBar)
ui.globalSearch:SetSize(270, 27)
ui.globalSearch:SetPoint("LEFT", headerBar, "LEFT", 24, 0)
ui.globalSearchButton = backdrop(CreateFrame("Button", nil, headerBar))
ui.globalSearchButton.caption = ui.globalSearchButton:CreateFontString()
ui.globalSearchButton:SetPoint("TOPLEFT", 304, -8)
ui.raidDiscoveries = CreateFrame("Button", nil, headerBar)
for _, part in ipairs({ "Left", "Middle", "Right" }) do ui.raidDiscoveries[part] = ui.raidDiscoveries:CreateTexture() end
ui.raidDiscoveries:SetPoint("RIGHT", headerBar, "RIGHT", -94, 0)
-- the gear: F1's Settings & Credits nav button (illustrated, its caption hidden)
local gear = backdrop(CreateFrame("Button", nil, ui))
gear.caption = gear:CreateFontString()
gear.navigationImage = gear:CreateTexture()
gear:SetPoint("TOPLEFT", 1010, -6)
gear:SetSize(44, 34)
gear:SetBackdropColor(rgb("0e0e11"))
ui.nav = { ["Settings & Credits"] = gear }

-- off: nothing done
ns.db.f1Skin = false
f1.Try()
print("f1skin off", "window fill=" .. show(ui.fill), "box=" .. tostring(ui.mdluiBox ~= nil))
ns.db.f1Skin = true
f1.Try()
print("f1skin dress", "box=" .. tostring(ui.mdluiBox ~= nil), "head band=" .. tostring(headerBar.mdluiBand ~= nil),
    "head line alpha=" .. tostring(headerLine:GetAlpha()), "close=" .. tostring(ui.mdluiClose == close)
    .. " art alpha=" .. tostring(closeArt:GetAlpha()),
    "plates=" .. tostring(ui.leftPanel.mdluiCap ~= nil) .. "/" .. tostring(ui.rightPanel.mdluiCap ~= nil),
    "list band on its head=" .. tostring(ui.leftPanel.mdluiBand ~= nil), "entry band=" .. tostring(ui.rightPanel.mdluiBand ~= nil))
local function at(f)
    local p, rel, rp, x, y = f:GetPoint(1)
    local name = rel == headerBar.mdluiTitle and "title" or rel == ui.globalSearch and "search" or rel == headerBar
        and "head" or rel == ui and "window" or tostring(rel)
    return string.format("%s>%s.%s(%d,%d)", p or "-", name, rp or "-", x or 0, y or 0)
end
print("f1skin head", "title=" .. tostring(headerBar.mdluiTitle and headerBar.mdluiTitle:GetText()),
    "medal=" .. tostring(headerBar.mdluiMedal ~= nil), "search=" .. at(ui.globalSearch) .. " w="
    .. math.floor(ui.globalSearch:GetWidth()), "button=" .. at(ui.globalSearchButton),
    "close=" .. at(close) .. " cross=" .. tostring(close.mdluiCross ~= nil),
    "raid key=" .. tostring(ui.raidDiscoveries.mdluiKey ~= nil) .. " art=" .. ui.raidDiscoveries.Left:GetAlpha())
local function at2(f)
    local p, rel, rp, x, y = f:GetPoint(1)
    local name = rel == close and "close" or rel == gear and "gear" or rel == ui and "window" or tostring(rel)
    return string.format("%s>%s.%s(%d,%d) %dx%d", p or "-", name, rp or "-", x or 0, y or 0,
        math.floor(f:GetWidth()), math.floor(f:GetHeight()))
end
print("f1skin head right", "close=" .. at2(close), "gear=" .. at2(gear) .. " fill=" .. show(gear.fill)
    .. " key=" .. tostring(gear.mdluiKey ~= nil), "raid=" .. at2(ui.raidDiscoveries),
    "search sunk=" .. tostring(ui.globalSearch.mdluiRecess ~= nil) .. " h=" .. math.floor(ui.globalSearch:GetHeight()),
    "search key=" .. tostring(ui.globalSearchButton.mdluiKey ~= nil) .. " fill=" .. show(ui.globalSearchButton.fill))
print("f1skin swapped now", "window=" .. show(ui.fill) .. "|" .. show(ui.edge), "panel=" .. show(ui.leftPanel.fill)
    .. "|" .. show(ui.leftPanel.edge), "head=" .. show(headerBar.fill), "list head=" .. show(leftHead.fill))
print("f1skin rows", "selected=" .. show(sel.fill) .. "|" .. show(sel.edge), "alliance kept=" .. show(ally.fill),
    "nav active=" .. show(nav.fill) .. "|" .. show(nav.edge))
-- F1 sets them again (a render): still swapped; its accent bar gold
sel.accent:SetColorTexture(rgb("4ea8de"))
sel:SetBackdropBorderColor(rgb("4ea8de"))
nav:SetBackdropBorderColor(rgb("28282e"))
ally.accent:SetColorTexture(0.28, 0.60, 0.98, 1)
print("f1skin render", "selected bar=" .. show(sel.accent.colour), "selected edge=" .. show(sel.edge),
    "nav edge=" .. show(nav.edge), "alliance bar kept=" .. show(ally.accent.colour))
-- a row made later: caught by the next walk
local late = row(ui.list)
late:SetBackdropColor(rgb("101013"))
local before = show(late.fill)
f1.Walk()
late:SetBackdropColor(rgb("101013"))
print("f1skin later", "before walk=" .. before, "after=" .. show(late.fill))

-- (2026-12-14) Extensions > F1 Forever's lookups: each switch off stops its
-- click (not answered, so the click goes on as a plain one)
local said = {}
local realPrint = print
local function quiet(fn)
    said = {}
    print = function(...) said[#said + 1] = table.concat({ tostring((...)) }, " ") end
    local ok, r = pcall(fn)
    print = realPrint
    return ok and r, #said
end
local function lookups(tag)
    local q, qs = quiet(function() return ns.QuestTip() end)
    local i = quiet(function() return ns.F1Lookup() end)
    print("f1skin lookups " .. tag, "quest=" .. tostring(q) .. " said=" .. qs, "item=" .. tostring(i))
end
lookups("on")
-- F1 Forever loaded, its lookup key's button there: the item lookup clicks it
local loadedWas = C_AddOns and C_AddOns.IsAddOnLoaded
C_AddOns = C_AddOns or {}
C_AddOns.IsAddOnLoaded = function(n) return n == "F1Forever" or (loadedWas and loadedWas(n)) end
local clicks = 0
_G.ForeverDBHelpButton = { Click = function() clicks = clicks + 1 end }
lookups("loaded")
-- an Alt+left press over another addon's row showing an item's tooltip: looked
-- up once, the row's own click after it answered without a second; nothing
-- without Alt, with the right button, or once the tooltip's owner is elsewhere
local clock = 100
local timeWas, altWas = GetTime, IsAltKeyDown
GetTime = function() return clock end
local row = CreateFrame("Button", nil, UIParent)
row.IsMouseOver = function() return row.over end
local tipWas = { GameTooltip.IsShown, GameTooltip.GetItem, GameTooltip.GetOwner }
GameTooltip.IsShown = function() return true end
GameTooltip.GetItem = function() return "Pearly Circlet", "|Hitem:4044|h[Pearly Circlet]|h" end
GameTooltip.GetOwner = function() return row end
local function press(tag, alt, button, over)
    clock = clock + 1
    IsAltKeyDown = function() return alt end
    row.over = over
    local before = clicks
    fire("GLOBAL_MOUSE_DOWN", button)
    local after = clicks
    if tag == "then the bags' click" then ns.F1Lookup() end
    print("f1skin press " .. tag, "looked up=" .. (after - before), "then=" .. (clicks - after))
end
press("alt left", true, "LeftButton", true)
press("then the bags' click", true, "LeftButton", true)
press("no alt", false, "LeftButton", true)
press("alt right", true, "RightButton", true)
press("owner elsewhere", true, "LeftButton", false)
-- the NPC lookup (Alt+Shift+left by default), no item tooltip: a creature's
-- unit frame looked up, also pressed on its child (the health bar), a
-- player's not; nor without Shift, nor with the option off, nor over nothing
GameTooltip.GetItem = function() return nil end
local cell = CreateFrame("Button", nil, UIParent)
local bar = CreateFrame("StatusBar", nil, cell)
local focusWas, existsWas, playerWas = GetMouseFoci, UnitExists, UnitIsPlayer
local ctrlWas, shiftWas = IsControlKeyDown, IsShiftKeyDown
local ctrl, shift = false, true
IsControlKeyDown, IsShiftKeyDown = function() return ctrl end, function() return shift end
local under, who, over = cell, "npc", nil
GetMouseFoci = function() return { under } end
UnitExists = function(u)
    if u == "mouseover" then return over ~= nil end
    return u == "target" or existsWas(u)
end
UnitIsPlayer = function(u)
    if u == "mouseover" then return over == "player" end
    return u == "target" and who == "player" or u ~= "target" and playerWas(u)
end
cell:SetAttribute("unit", "target")
press("unit npc", true, "LeftButton", true)
under = bar
press("unit npc child", true, "LeftButton", true)
who = "player"
press("unit player", true, "LeftButton", true)
who = "npc"
shift = false
press("unit npc alt only", true, "LeftButton", true)
shift = true
press("unit npc no alt", false, "LeftButton", true)
ns.db.f1AltUnits = false
press("unit npc off", true, "LeftButton", true)
ns.db.f1AltUnits = true
under = UIParent
press("unit none", true, "LeftButton", true)
-- in the world: the creature under the pointer (mouseover) looked up, a
-- player there not, nor the bare ground
local worldWas = WorldFrame
WorldFrame = WorldFrame or CreateFrame("Frame")
under, over = WorldFrame, "npc"
press("world npc", true, "LeftButton", true)
over = "player"
press("world player", true, "LeftButton", true)
over = nil
press("world ground", true, "LeftButton", true)
WorldFrame = worldWas
-- the click changed to Ctrl+Shift+middle: that one looks up; Alt+Shift+left,
-- or Ctrl+middle without Shift, no longer
under = cell
ns.db.f1UnitMods, ns.db.f1UnitButton = "ctrlshift", "MiddleButton"
ctrl, shift = true, true
press("unit ctrl+shift+middle", false, "MiddleButton", true)
press("unit ctrl+shift+left", false, "LeftButton", true)
shift = false
press("unit ctrl+middle", false, "MiddleButton", true)
ctrl, shift = false, true
press("unit alt+shift+left now", true, "LeftButton", true)
ns.db.f1UnitMods, ns.db.f1UnitButton = "altshift", "LeftButton"
IsControlKeyDown, IsShiftKeyDown = ctrlWas, shiftWas
GetMouseFoci, UnitExists, UnitIsPlayer = focusWas, existsWas, playerWas
print("f1skin unit mods", table.concat(ns.F1_UNIT_MODS, " "))
GetTime, IsAltKeyDown = timeWas, altWas
GameTooltip.IsShown, GameTooltip.GetItem, GameTooltip.GetOwner = tipWas[1], tipWas[2], tipWas[3]
ns.db.f1AltItems = false
lookups("loaded, items off")
print("f1skin help clicks", clicks)
ns.db.f1AltItems = true
C_AddOns.IsAddOnLoaded, _G.ForeverDBHelpButton = loadedWas, nil
ns.db.f1AltQuests, ns.db.f1AltItems = false, false
lookups("clicks off")
ns.db.f1AltQuests, ns.db.f1AltItems = true, true
if ns.OptionSpec then
    local names = {}
    for _, k in ipairs({ "f1AltQuests", "f1AltItems" }) do
        local s = ns.OptionSpec(k)
        names[#names + 1] = k .. "=" .. tostring(s and s.label)
    end
    print("f1skin page", table.concat(names, ", "))
end

-- (2026-12-15) the skin's hardening: its walk lives on the window itself
-- (a hidden frame's OnUpdate never runs), F1's version is remembered and a
-- change noted, and a window missing F1's parts is dressed as far as it
-- goes, each missing part noted, with no error
print("f1skin sweep", "on the window=" .. tostring(ui.hooked and ui.hooked.OnUpdate == true),
    "notes so far=" .. #f1.notes)
local metaWas = C_AddOns.GetAddOnMetadata
C_AddOns.GetAddOnMetadata = function(name, field)
    if name == "F1Forever" and field == "Version" then return "2.0" end
    return metaWas(name, field)
end
ns.db.f1SkinSeen = "1.0"
local bare = CreateFrame("Frame", nil, UIParent)
bare:SetSize(800, 600)
-- a child that breaks the walk (as an F1 frame of a kind the walk never met)
local odd = CreateFrame("Frame", nil, bare)
function odd.GetChildren() error("odd frame") end
local ok = f1.Dress(bare)
bare.scripts.OnShow(bare)
C_AddOns.GetAddOnMetadata = metaWas
print("f1skin bare", "dressed without error=" .. tostring(ok), "seen=" .. tostring(ns.db.f1SkinSeen))
for _, n in ipairs(f1.notes) do print("f1skin note", n) end
local printed = {}
local printWas = print
print = function(...) printed[#printed + 1] = table.concat({ ... }, " ") end
local loadedNow = C_AddOns.IsAddOnLoaded
C_AddOns.IsAddOnLoaded = function(n) return n == "F1Forever" or loadedNow(n) end
f1.Report()
C_AddOns.IsAddOnLoaded = loadedNow
print = printWas
print("f1skin report", #printed .. " lines", printed[1])
