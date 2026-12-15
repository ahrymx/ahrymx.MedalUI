-- options/pages/extensions.lua: the Extensions pages: QuestieDB, F1 Forever, the radial menu, from options/pages.lua's
-- ns.OptionPages (which calls this in its place in the list); its
-- helpers come from there, in ns.optionKit.
local _, ns = ...

local K = ns.optionKit
local Button, Check, Choice, Group = K.Button, K.Check, K.Choice, K.Group
local Needs, Slider, Tr = K.Needs, K.Slider, K.Tr

-- the NPC lookup's modifiers (quests/f1comments.lua), in the game's
-- own words for the keys
local function UnitMods()
    local name = { alt = ALT_KEY_TEXT or "Alt", ctrl = CTRL_KEY_TEXT or "Ctrl", shift = SHIFT_KEY_TEXT or "Shift" }
    local out = {}
    for _, v in ipairs(ns.F1_UNIT_MODS or { "alt" }) do
        local parts = {}
        for _, k in ipairs({ "alt", "ctrl", "shift" }) do
            if v:find(k, 1, true) then parts[#parts + 1] = name[k] end
        end
        out[#out + 1] = { v, table.concat(parts, " + ") }
    end
    return out
end

ns.optionPageParts = ns.optionPageParts or {}
function ns.optionPageParts.extensions(v)
    return {
        {
            -- quests to take on the world map, from QuestieDB
            -- (quests/available.lua)
            id = "questiedb", name = Tr["QuestieDB (ext)"], intro = Tr["Shared by every profile."],
            more = Tr["Enable the QuestieDB addon in your AddOns list: MedalUI reads it for the quests you can "
                .. "take and where they are given."],
            enabled = function() return ns.questGuide and ns.questGuide.Ready() end,
            master = Check("mapQuests", Tr["Quests to take on the map"],
                Tr["A \"!\" on the world map at each place a quest you can take now is given: its quests "
                .. "in its tooltip, a click for a waypoint there. Quests in your log, done, or not yet open "
                .. "to you are left out."]),
            groups = {
                Group(Tr["World map"],
                    Needs("mapQuests", Choice("mapQuestsZones", Tr["Zones"], {
                        { "all", Tr["All zones"], Tr["Every zone's quests: on its own map, and on the maps that "
                            .. "hold it, its continent's too."] },
                        { "here", Tr["Your zone"], Tr["Only the quests of the zone you are in, on the maps that "
                            .. "show it."] },
                    }, Tr["Whose quests the map shows."])),
                    -- the game's colours for a quest's level are
                    -- the ranges; its required level the limit
                    Needs("mapQuests", Choice("mapQuestsLevels", Tr["Levels"], {
                        { "near", Tr["Near your level"], Tr["The quests the game colours green or yellow for you."] },
                        { "all", Tr["Any level"], Tr["The grey ones too."] },
                    }, Tr["Which quests the map shows, by the game's colours for their levels. A quest above "
                        .. "the level it needs is never shown."])),
                    Needs("mapQuests", Check("mapQuestsHigh", Tr["Higher quests"],
                        Tr["The orange and red quests you can take already, to pick up early: a marker of their "
                        .. "colour."])),
                    Needs("mapQuests", Check("mapQuestsRepeatable", Tr["Repeatable quests"],
                        Tr["Quests you can take again and again, with a blue marker."])),
                    Needs("mapQuests", Slider("mapQuestsSize", Tr["Marker size"], 12, 32, 1,
                        Tr["A marker's size on the screen, the same at every zoom."]))),
                Group(Tr["Questie"],
                    Needs("mapQuests", Check("mapQuestsWithQuestie", Tr["Also beside Questie's"],
                        Tr["Questie marks quests to take on the map itself. While it is loaded with them on, "
                        .. "MedalUI's step aside; tick this to show both."]))),
            },
        },
        {
            -- window/f1skin.lua: F1 Forever's window in the iron
            id = "f1forever", name = Tr["F1 Forever (ext)"], intro = Tr["Shared by every profile."],
            more = Tr["Enable the F1 Forever addon in your AddOns list: MedalUI dresses its /f1 window."],
            enabled = function() return ns.f1skin and ns.f1skin.Loaded() end,
            master = Check("f1Skin", Tr["Iron /f1 window"],
                Tr["F1 Forever's window in MedalUI's iron: its frame, a bronze head, its list and entry on "
                .. "raised plates, its blues in gold, the selected row marked by a gold bar. Its layout and "
                .. "pages stay F1's own; nothing in its folder is changed."], true),
            -- ("give f1 a menu in /mui > extensions")
            groups = {
                Group(Tr["F1 Forever"],
                    Button(Tr["Open F1 Forever"], function()
                        local run = SlashCmdList and SlashCmdList.FOREVERDB
                        if run then
                            if ns.CloseOptions then ns.CloseOptions() end
                            run("")
                        end
                    end, Tr["Its window, as /f1 opens it."])
                ),
                Group(Tr["Lookups"],
                    Check("f1AltQuests", Tr["Alt+click on quests"],
                        Tr["Alt+left click on a quest in the tracker, the quest log, the Zone tab or on the map "
                        .. "opens its page in F1 Forever: its tips and chain."]),
                    Check("f1AltItems", Tr["Alt+click on items"],
                        Tr["Alt+left click on an item looks it up in F1 Forever: in your bags, the bank, and "
                            .. "anywhere its tooltip shows, other addons' lists included."]),
                    Check("f1AltUnits", Tr["Click on NPCs"],
                        Tr["The click below (Alt+Shift+left unless changed) on a creature, in the world or on its "
                            .. "unit frame (your target, focus, a boss), looks it up in F1 Forever."]),
                    Needs("f1AltUnits", Choice("f1UnitMods", Tr["NPC keys"], UnitMods(),
                        Tr["The keys held for the NPC lookup. The click still does what it does too: "
                            .. "targeting, or what Click Casting binds to it."])),
                    Needs("f1AltUnits", Choice("f1UnitButton", Tr["NPC button"], {
                        { "LeftButton", Tr["Left click"] },
                        { "RightButton", Tr["Right click"] },
                        { "MiddleButton", Tr["Middle click"] },
                    }, Tr["The mouse button for the NPC lookup. A right click also opens a unit frame's menu, "
                        .. "or talks to the creature."]))
                ),
            },
        },
        {
            id = "radial", name = Tr["Radial menu (ext)"],
            intro = Tr["Provided by the optional mdlui_RadialMenu companion addon."],
            more = Tr["Enable mdlui_RadialMenu in your AddOns list to build radial menus: hold a key, sweep the mouse "
                .. "towards a button and let go."],
            enabled = function() return SlashCmdList and SlashCmdList.MDLUI_RADIAL ~= nil end,
            groups = {
                Group("mdlui_RadialMenu",
                    Button(Tr["Open radial editor"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_RADIAL then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_RADIAL("")
                        end
                    end, Tr["Closes this window and opens mdlui_RadialMenu's editor: its radials, their buttons "
                        .. "and keys (/mdlradial)."]),
                    Button(Tr["Radial options"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_RADIAL then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_RADIAL("options")
                        end
                    end, Tr["Closes this window and opens the editor's Options tab: how a radial opens, its size, "
                        .. "names and fonts (/mdlradial options)."])),
            },
        },
    }
end
