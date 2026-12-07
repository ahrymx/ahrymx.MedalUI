-- Options > AddOns > MedalUI: a page about MedalUI, with the button that
-- opens its settings window (window.lua) and the slash commands. Nothing on
-- it is a setting: MedalUI builds none in the game's settings machinery.
local addonName, ns = ...
local Tr = ns.L

local UI = ns.OptionsUI
local C = UI.colors

local COMMANDS = {
    { "/mdlui", Tr["Open the settings window."] },
    { "/mdlui party, raid, boss, arena, bar, side...", Tr["Open it on that page."] },
    { "/mdlui kb", Tr["Bind keys: point at an action button and press a key."] },
    { "/mdlui edit", Tr["Edit the unit frames: move, size, show or hide their pieces."] },
    { "/mdlui setup", Tr["Run the setup again: the console, Immersion Mode and the party frames."] },
    { "/mdlui taint", Tr["Say what blocked a click, if one was blocked."] },
    { "/mui, /medalui", Tr["The same as /mdlui, with the same words after it."] },
    { "/way [zone] x y [name]", Tr["A map pin there, and the route to it (when no other addon has /way)."] },
    { "/way clear", Tr["The /way pin away."] },
}
ns.SLASH_COMMANDS = COMMANDS   -- (the Tutorials' Slash commands guide too)

local function Metadata(field)
    local get = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
    return get and get(addonName, field)
end

local function Page()
    local f = CreateFrame("Frame")
    local title = UI.Serif(f, 26, C.goldBright)
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("MedalUI")
    local by = UI.Plain(f, 12, C.dim)
    by:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    by:SetText((Tr["Version %s  ·  by %s"]):format(Metadata("Version") or "?", Metadata("Author") or "?"))
    local rule = UI.Fill(f, "ARTWORK", C.goldDark)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", by, "BOTTOMLEFT", 0, -10)
    rule:SetPoint("RIGHT", -16, 0)

    local about = UI.Plain(f, 13)
    about:SetPoint("TOPLEFT", rule, "BOTTOMLEFT", 0, -14)
    about:SetPoint("RIGHT", -16, 0)
    about:SetJustifyH("LEFT")
    about:SetText((Metadata("Notes") or "") .. "\n\n" .. Tr["Its options have a window of their own."])

    local open = UI.Button(f, Tr["Open MedalUI settings"], 220, 30, function() ns.OpenOptions() end,
        Tr["Closes this panel and opens MedalUI's own settings window."], "primary")
    open:SetPoint("TOPLEFT", about, "BOTTOMLEFT", 0, -16)

    local head = UI.Serif(f, 14, C.goldBright)
    head:SetPoint("TOPLEFT", open, "BOTTOMLEFT", 0, -26)
    head:SetText(Tr["Slash commands"])
    local prev = head
    for _, cmd in ipairs(COMMANDS) do
        local c = UI.Plain(f, 12, C.gold)
        c:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", prev == head and 10 or 0, prev == head and -10 or -8)
        c:SetText(cmd[1])
        local d = UI.Plain(f, 12)
        d:SetPoint("LEFT", c, "LEFT", 330, 0)
        d:SetText(cmd[2])
        prev = c
    end
    return f
end

ns.On("ADDON_LOADED", function(_, name)
    if name ~= addonName or not (Settings and Settings.RegisterCanvasLayoutCategory) then return end
    local category = Settings.RegisterCanvasLayoutCategory(Page(), "MedalUI")
    Settings.RegisterAddOnCategory(category)
    ns.settingsCategory = category
end)
