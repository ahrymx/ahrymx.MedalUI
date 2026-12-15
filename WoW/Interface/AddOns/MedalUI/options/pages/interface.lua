-- options/pages/interface.lua: the Interface pages (chat, side panel,
-- windows, quests, toasts, strips, tray, tooltips), from options/pages.lua's
-- ns.OptionPages (which calls this in its place in the list); its
-- helpers come from there, in ns.optionKit.
local _, ns = ...

local K = ns.optionKit
local Button, Channel, Check, Choice = K.Button, K.Channel, K.Check, K.Choice
local Concat, FontChoice, Group, Needs = K.Concat, K.FontChoice, K.Group, K.Needs
local On, Opacity, Part, Placed = K.On, K.Opacity, K.Part, K.Placed
local Points, SOUND_TIP, Seconds, SideExclude = K.Points, K.SOUND_TIP, K.Seconds, K.SideExclude
local Slider, SoundChoice, StripOrder, Switched = K.Slider, K.SoundChoice, K.StripOrder, K.Switched
local Tip, Tr, ZoneTab = K.Tip, K.Tr, K.ZoneTab

ns.optionPageParts = ns.optionPageParts or {}
function ns.optionPageParts.interface(v)
    local metrics, qualities, M = v.metrics, v.qualities, v.M
    return {
        {
            id = "chat", name = Tr["Chat"], intro = Tr["Shared by every profile."],
            master = Check("chat", Tr["Chat box"],
                Tr["Blizzard's chat in a box on top of the micro menu, with the chat buttons beside its tabs, "
                .. "the timeless buffs and the edit box under it, and the quest tracker's full view above it. "
                .. "Untick it to keep the chat where Edit Mode puts it, or to use a chat addon."], true),
            groups = {
                Group(Tr["Names"],
                    Check("chatClassColors", Tr["Class colours"],
                        Tr["A speaker's name in their class's colour, whatever the game's own chat settings say."]),
                    Check("chatLevels", Tr["Levels"],
                        Tr["A speaker's level before their name, \"[60:Name]\", when it is known: from the game for "
                        .. "the line, else from your group, target, nameplates, guild, friends or a /who. It is "
                        .. "coloured by how it compares with yours, grey to red."])),
                Group(Tr["History"],
                    Choice("chatHistory", Tr["Lines kept"], {
                        { 0, Tr["Off"], Tr["Every session starts with empty chat windows."] },
                        { 100, "100", Tr["The last 100 lines of each window."] },
                        { 250, "250", Tr["The last 250 lines of each window."] },
                        { 500, "500", Tr["The last 500 lines of each window."] },
                        { 1000, "1000", Tr["The last 1000 lines of each window."] },
                    }, Tr["How many of each chat window's lines come back at your next login, dimmed under a "
                        .. "divider, and in the chat log. Kept for each character; not the combat log."]),
                    Button(Tr["Clear saved history"], function() if ns.chatLog then ns.chatLog.Clear() end end,
                        Tr["Forget the saved lines, and this session's so far: the next login starts empty."])),
                -- (2026-12-06, the user's) copying from the chat itself
                Group(Tr["Copying"],
                    Check("chatCopy", Tr["Alt+drag to copy"],
                        Tr["Hold Alt over a chat window: its messages turn to plain text you can drag across to "
                        .. "select, and Ctrl+C copies it. Let go of Alt, press Escape or click elsewhere to go back. "
                        .. "The chat log has every line too."])),
                Switched(Check("chatImmersion", Tr["Bare when idle"],
                        Tr["Left alone, the chat drops its box, tabs and buttons, each message on a faint band of "
                        .. "its own over the world. The box comes back while you type, point at it or scroll up."]),
                    Tr["Immersion"],
                    Check("chatBareCombat", Tr["Box in combat"], Tr["Keep the whole box while you are in combat."]),
                    { kind = "slider", key = "chatBareDelay", label = Tr["Bare again after"],
                        min = 0, max = 10, step = 0.5, tip = Tr["How long the box stays once you are done with it."],
                        text = function(v) return v < 0.25 and Tr["At once"] or string.format("%.1fs", v) end },
                    Opacity("chatBands", Tr["Band opacity"], Tr["How dark the band behind each message is."])),
            },
        },
        {
            id = "side", name = Tr["Side panel"], intro = Tr["Shared by every profile."],
            -- the panel itself, then a card for each of its tabs; those grey
            -- while the panel is off, through their switches
            master = Check("side", Tr["Side panel"],
                Tr["The chat panel's mirror on the right strip, over the stats, with a Zone tab, an Auras "
                .. "tab, a Meter tab and a Loot tab. Untick it to keep the right corner clear, or to use "
                .. "a meter addon."], true),
            groups = {
                ZoneTab(true),
                Part("side/auras", Tr["Auras tab"], false,
                    Needs("side", Check("sideAuras", Tr["Auras tab"],
                        Tr["Your buffs and debuffs, each with the time it has left, the longest first."])),
                    {
                        Group(Tr["Lists"],
                            Check("aurasTimeless", Tr["Auras that never run out"],
                                Tr["List forms, aspects, mounts and the like too, at the top. They are over the "
                                    .. "portrait "
                                .. "already. The infinity button switches this too."])),
                    }),
                Part("side/meter", Tr["Meter tab"], false,
                    Needs("side", Check("sideMeter", Tr["Meter tab"],
                        Tr["Damage, healing and more for each member of your group, from the game's own combat "
                            .. "meter."])),
                    {
                        Group(Tr["Lists"],
                            -- (2026-12-01, the user's)
                            Choice("meterStyle", Tr["Look"], {
                                { "gilded", Tr["Bars"], Tr["Full bars in each class's colour, shaded, the icon "
                                    .. "beside them."] },
                                { "steps", Tr["Steps"], Tr["Two lines a row: the name, tinted by its class, and the "
                                    .. "amount over a thin bar."] },
                            }, Tr["Out of combat each row shows its share of the whole too."]),
                            -- (2026-12-01, the user's)
                            Check("meterFit", Tr["Fit the rows to the panel"],
                                Tr["The rows grow to fill the panel when the list is short, up to the most height; "
                                .. "a long list shrinks them to the least, then scrolls. Off: always the least."]),
                            Slider("meterRowMin", Tr["Least row height"], 12, 40, 1,
                                Tr["A row's least height, in pixels. Steps rows stay at least 22, for their two "
                                .. "lines."]),
                            Needs("meterFit", Slider("meterRowMax", Tr["Most row height"], 12, 48, 1,
                                Tr["How tall a row may grow when the list is short, in pixels."])),
                            Check("meterAutoReset", Tr["Reset on entering an instance"],
                                Tr["Clear every fight from the meter when you enter a dungeon, raid or "
                                .. "battleground, or log in inside one. Not on a reload, nor when you walk back in "
                                .. "as a ghost."]),
                            Choice("meterColumns", Tr["Meter lists"], {
                                { 1, Tr["One"], Tr["One list across the panel."] },
                                { 2, Tr["Two"], Tr["Two lists side by side, each showing its own thing: damage and "
                                    .. "healing, say."] },
                            }, Tr["The column button with the bars on it switches this too."]),
                            Choice("meterLeft", Tr["First list shows"], metrics,
                                Tr["Clicking a list's heading steps through these too; a right click steps back."]),
                            Choice("meterRight", Tr["Second list shows"], metrics,
                                Tr["Shown when the meter has two lists."]),
                            Choice("meterSession", Tr["Fight"], {
                                { M.CURRENT, Tr["Current"], Tr["The fight you are in, or the last one."] },
                                { M.OVERALL, Tr["Overall"], Tr["Every fight since the meter was last reset."] },
                            }, Tr["The clock button switches this too."]),
                            Check("meterRate", Tr["Per second"],
                                Tr["Damage and healing as amounts per second instead of totals. The /s button switches "
                                .. "this too."])),
                    }),
                Part("side/loot", Tr["Loot tab"], false,
                    Needs("side", Check("sideLoot", Tr["Loot tab"],
                        Tr["What your group looted, boss by boss, with who won each roll. Not the chat's loot lines: "
                        .. "the chat keeps those."])),
                    {
                        Group(Tr["Lists"],
                            Choice("lootWho", Tr["Whose loot"], {
                                { ns.LOOT_WHO.GROUP, Tr["The group's"],
                                    Tr["Everything the group looted, yours included."] },
                                { ns.LOOT_WHO.MINE, Tr["Mine"], Tr["Only what you looted or won."] },
                            }, Tr["The funnel button switches this too."]),
                            Choice("lootQuality", Tr["Least quality"], qualities,
                                Tr["Items below this quality are left out. The diamond button steps through these "
                                    .. "too."]),
                            Check("lootMoney", Tr["Money and currencies"],
                                Tr["Your share of looted money on each heading, and the currencies you loot as "
                                    .. "lines."])),
                        Group(Tr["Rolls"],
                            Check("rollFrame", Tr["Roll cards"],
                                Tr["A small card of MedalUI's own pops up for each item to roll on: the item, its "
                                    .. "level against what you wear, need, greed or pass. Everyone's rolls stand in "
                                    .. "this tab: the die button shows them. Untick it to keep the game's roll "
                                    .. "frames."]),
                            { kind = "slider", key = "rollsScale", label = Tr["Cards' scale"], min = 0.6, max = 1.6,
                                step = 0.05, tip = Tr["The roll cards' size, all of them."],
                                text = function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end },
                            Choice("rollsTextSize", Tr["Text size"], {
                                { 1, Tr["Small"] }, { 1.15, Tr["Normal"] }, { 1.3, Tr["Large"] },
                                { 1.45, Tr["Larger"] } }, Tr["The roll cards' text, the cards kept as they are."]),
                            Check("rollsSoundOpen", Tr["Sound when it pops up"],
                                Tr["A sound as an item to roll on pops the roll cards up. Not while cards are up "
                                    .. "already."]),
                            Needs("rollsSoundOpen", SoundChoice("rollsOpen", Tr["Pop-up sound"], SOUND_TIP)),
                            Check("rollsSoundLate", Tr["Tick when time runs short"],
                                Tr["A tick each second once an item you have not chosen on has twenty seconds left, "
                                    .. "until you choose or its time is up."]),
                            Needs("rollsSoundLate", SoundChoice("rollsTick", Tr["Tick sound"], SOUND_TIP)),
                            Channel("rollsSoundChannel",
                                Tr["Which of the game's volume sliders the roll cards' sounds follow. Master: "
                                    .. "only the master volume, however low the others are."]),
                            Check("simRolls", Tr["Simulate rolls"], Tr["Drop simulated items to roll on: their cards "
                                .. "pop up as for a real roll, their choices work, and a simulated group rolls too. A "
                                .. "small panel on the right sets what drops. Nothing is sent to the game."])),
                    }),
                -- (2026-12-02, the user's) what keeps it whole, and the
                -- speeds, for the background's dim and the global fade alike
                Tip(Tr["What keeps the panel whole, for the background's dim and the global fade alike."],
                    Group(Tr["General"],
                    Check("sideShowCombat", Tr["In combat"], Tr["Whole while you are in combat."]),
                    Check("sideShowTarget", Tr["With a target"], Tr["Whole while you have a target."]),
                    Check("sideShowHurt", Tr["Health not full"], Tr["Whole while your health is below its most."]),
                    Check("sideShowGroup", Tr["In a group"], Tr["Whole while you are in a party or a raid."]),
                    Check("sideShowMouse", Tr["On mouseover"], Tr["Whole while the pointer is over the panel."]),
                    Seconds("sideFadeIn", Tr["Fade in"], Tr["How long it takes to come back."]),
                    Seconds("sideFadeOut", Tr["Fade out"], Tr["How long it takes to fade."]))),
                Switched(Check("sideImmersion", Tr["Dim when idle"],
                        Tr["Left alone, the panel's background dims to its dimmed opacity, whole again on what "
                            .. "is ticked under General. Its text, buttons and tabs stay as they are."]),
                    Tr["Background"],
                    Opacity("sideFadedAlpha", Tr["Dimmed opacity"],
                        Tr["How much of the panel's background shows while it is dimmed."])),
                -- (2026-12-01, the user's)
                Switched(Check("sideAutoHide", Tr["Fade when idle"],
                        Tr["Left alone, all of the panel fades to its faded opacity but the glyph of the tab it "
                            .. "shows, lit. What is ticked under General brings it back, and so does a click on a "
                            .. "tab; it never fades on a tab left out under Exclude."]),
                    Tr["Global fade"],
                    { kind = "slider", key = "sideHideAfter", label = Tr["After inactivity"], min = 2, max = 120,
                        step = 1, tip = Tr["How long the panel is left alone, nothing under General ticked so, "
                            .. "before it fades."],
                        text = function(v) return string.format(Tr["%ds"], math.floor(v + 0.5)) end },
                    Opacity("sideHideAlpha", Tr["Faded opacity"],
                        Tr["How much of the panel shows while it is faded: at 0% only the tab's glyph, the "
                            .. "minimap hidden."]),
                    SideExclude()),
            },
        },
        {
            id = "windows", name = Tr["Windows"],
            intro = Tr["Shared by every profile. Blizzard's windows, reskinned."],
            groups = {
                Part("bags", Tr["Bags"], false,
                    Check("bags", Tr["Bags window"],
                        Tr["Your backpack, bags and reagent bag in one window, with a search, the game's sort and the "
                        .. "items in groups if you like. Untick it to keep the game's bags, or to use a bag "
                        .. "addon."], true),
                    {
                        Group(Tr["Window"],
                            Choice("bagsView", Tr["Show"], {
                                { "bags", Tr["Bags"], Tr["Each bag on rows of its own, under its name."] },
                                { "grid", Tr["Grid"],
                                    Tr["Every slot, bag by bag, the reagent bag on rows of its own."] },
                                { "groups", Tr["Groups"], Tr["The items in groups: new, equipment, consumables, quest "
                                    .. "items, trade goods, other and junk, with one slot for the free ones."] },
                            }, Tr["The window's Bags, Grid and Groups buttons switch this too. Kept across reloads."]),
                            Check("bagsItemLevel", Tr["Item levels"],
                                Tr["The item level in the corner of each weapon and piece of armour, in its quality's "
                                .. "colour."]),
                            -- (2026-12-04, the user's: "give bags fading slider in the options")
                            Opacity("bagsFadedAlpha", Tr["Faded opacity"],
                                Tr["While the pointer is off the open bags, the window fades to this. Pointing at it, "
                                .. "holding an item or typing in its search brings it back. 100% never fades."])),
                    }),
                Part("bank", Tr["Bank"], true,
                    Check("bank", Tr["Bank window"],
                        Tr["The bank in a window of MedalUI's own, standing on the chat panel or, detached, wherever "
                        .. "you drag it: the same views and search as the bags window, the game's sort, and the bank's "
                        .. "bag slots and their purchase below. Untick it to keep the game's bank."], true),
                    {
                        Group(Tr["Window"],
                            Choice("bankView", Tr["Show"], {
                                { "bags", Tr["Bags"], Tr["Each bank bag on rows of its own, under its name."] },
                                { "grid", Tr["Grid"], Tr["Every slot, bag by bag."] },
                                { "groups", Tr["Groups"], Tr["The items in groups: new, equipment, consumables, quest "
                                    .. "items, trade goods, other and junk, with one slot for the free ones."] },
                            }, Tr["The window's Bags, Grid and Groups buttons switch this too. Kept across reloads."])),
                    }),
                Part("character", Tr["Character"], false,
                    Check("character", Tr["Character window"],
                        Tr["Your character, reputations and currencies (and on Forever your skills, PvP rank and "
                        .. "statistics) in one window standing on the chat panel, with the gear down both sides of "
                        .. "your model and the stats under it. Untick it to keep the game's window."], true),
                    nil),
                Part("inspect", Tr["Inspect"], false,
                    Check("inspect", Tr["Inspect window"],
                        Tr["The player you inspect in one window standing on the side panel, opposite your own "
                        .. "character window: their gear down both sides of their model, and under it their item "
                        .. "level, talents, PvP rank, guild and realm. Untick it to keep the game's window."], true),
                    nil),
                Part("spellbook", Tr["Spellbook"], true,
                    Check("spellbook", Tr["Spellbook window"],
                        Tr["Your spells in one list, a section for General and each specialisation (and your "
                            .. "pet's), its "
                        .. "ranks folded under each spell, in one window standing on the side panel. Cast and drag "
                        .. "them out of combat; in combat it reads. Untick it to keep the game's spellbook."], true),
                    {
                        Group(Tr["Spells"],
                            Check("spellbookMissing", Tr["Mark spells not on a bar"],
                                Tr["A red edge on a spell that is on none of your action bars, nor in a macro on "
                                    .. "one. Its "
                                .. "tooltip says so, or names the lower rank that is."]),
                            Choice("spellbookUpRank", Tr["Top rank"], {
                                { "all", Tr["Every spell"], Tr["Every spell on your bars rises to its highest rank."] },
                                { "marked", Tr["Only those marked"],
                                    Tr["Only the spells you mark: Shift+Right-click one in "
                                    .. "the spellbook."] },
                                { "none", Tr["None"], Tr["Your bars keep the ranks you put on them."] },
                            }, Tr["As you learn a rank, a lower rank of it on your action bars is swapped for it, out "
                                .. "of combat. Also the spellbook's Top rank button."]),
                            Check("spellbookClickCast", Tr["Mark click-cast bindings"],
                                Tr["A spell bound in Click Casting (/cc) wears a small mouse on its icon, and its "
                                    .. "click "
                                .. "follows its rank (Racial · Shift+Middle). While Click Casting is open, the spells "
                                .. "it can bind glow, the rest grey out, and a click binds a spell instead of casting "
                                .. "it."])),
                    }),
                Part("talents", Tr["Talents"], true,
                    Check("talents", Tr["Talents window"],
                        Tr["Your talents, a tab for each tree, in one window standing on the side panel. Spend points, "
                        .. "then Apply; switch between your Primary and Secondary talents in its margin. Plans, there, "
                        .. "draws and keeps the orders to learn them in, or brings one from Wowhead's talent "
                        .. "calculator. In combat it reads. Untick it to keep the game's talents."], true),
                    nil),
                Part("professions", Tr["Professions"], true,
                    Check("professions", Tr["Professions window"],
                        Tr["Your professions in one window standing on the side panel: an overview, and a tab for each "
                        .. "profession that crafts, with its recipes and Create. Crafting and the overview's spells "
                        .. "work out of combat. Untick it to keep the game's professions."], true),
                    {
                        Group(Tr["Overview"],
                            Choice("professionsArt", Tr["Overview art"], {
                                { "engraved", Tr["Engraved"], Tr["Gold etching on dark: calm behind the words."] },
                                { "painted", Tr["Painted"], Tr["Full colour, with painted light and haze."] },
                                { "poster", Tr["Poster"], Tr["A few flat tones for each scene, crisp."] },
                            }, Tr["The pictures behind the Overview's primary professions and its night sky."])),
                    }),
                Part("lfg", Tr["Group finder"], false,
                    Check("lfgWindow", Tr["Looking for group and Who"],
                        Tr["The groups listed, your own listing and Who in one box standing on the chat box, where the "
                        .. "quest tracker stands (it steps aside while the box is open): Browse shows each group's "
                        .. "activity, leader, note, the roles it needs, its size and age, and a click opens its "
                        .. "members with Whisper and Ask to join; List me lists you as the roles you pick, for the "
                        .. "activities you tick, with a note; Who asks who is online, with your zone, your level and "
                        .. "your guild a click away. It opens on the game's LFG button and key, and on the Friends "
                        .. "window's Who tab. Forever's group finder only: on retail the game's stays, and the box has "
                        .. "Who alone. Untick it to keep the game's."], true),
                    nil),
                Part("cdm", Tr["Cooldown Manager"], false,
                    Check("cdmWindow", Tr["Cooldown Manager window"],
                        Tr["The game's Cooldown Manager (/cdm, Edit Mode's Cooldown Settings) in MedalUI's dress, "
                        .. "standing on the chat box where the LFG window stands: its tabs across the top, its spells "
                        .. "as round medallions. Everything in it is still the game's own: dragging spells between "
                        .. "Essential, Utility and Not displayed, their order, the alerts on a right-click, the "
                        .. "layouts per spec, import and export. It and the LFG window close each other. Untick it to "
                        .. "keep the game's look."],
                        true),
                    {
                        Group(Tr["Display"], Check("cdmDisplay", Tr["Cooldowns in MedalUI's dress"],
                            Tr["The game's cooldown and buff icons and its tracked bars in MedalUI's dress, each "
                            .. "viewer placed, laid out and shaped on its own: Essential, Utility, Tracked buffs and "
                            .. "Tracked bars, under Cooldowns. Edit Mode moving them is undone out of combat; their "
                            .. "movers move them. Untick it for the game's own in their Edit Mode places."],
                            true)),
                    }),
                Part("cc", Tr["Click Casting"], false,
                    Check("ccWindow", Tr["Click Casting window"],
                        Tr["The game's Click Casting (/cc) in MedalUI's dress, standing on the chat box where "
                            .. "the LFG "
                        .. "window stands, the spellbook open beside it: each binding a round icon with its click as "
                        .. "keycaps under its name. Everything in it is still the game's own: binding a spell or a "
                        .. "macro, mouseover cast and its key, reset and save. It, the Cooldown Manager and the LFG "
                        .. "window close each other. Untick it to keep the game's look."], true),
                    nil),
                Part("npc", Tr["Gossip and vendors"], false,
                    Needs("chat", Check("npcWindows", Tr["Gossip, quest, vendor, trainer, flight and mailbox windows"],
                        Tr["What an NPC says, its quest pages, its wares and what it teaches in one box standing "
                            .. "on the "
                        .. "chat box, where the quest tracker stands (it steps aside while the box is open). A "
                        .. "vendor's tabs show its wares and what you sold it, with buttons to repair and to sell your "
                        .. "grey items; a trainer's tabs show what you can learn now, what you cannot yet, or what you "
                        .. "know; the flight map stands there bare, with the places you can fly to under it (Forever's "
                        .. "map: retail's other one stays the game's); the mailbox's tabs show your letters, with Open "
                        .. "all, and a letter to send, the names you write to offered as you type. Needs the chat box. "
                        .. "Untick it to keep the game's windows, or to use an addon for them."], true)),
                    {
                        Group(Tr["Keys"], Check("npcSpace", Tr["Spacebar for quests and gossip"],
                            Tr["Space presses a quest's Accept, Continue or Complete Quest while its page is open, "
                            .. "and picks a gossip window's first choice, instead of jumping. A gossip window's "
                            .. "choices are numbered either way: the keys 1 to "
                            .. "0, - and = pick them, and the action bar buttons on those keys wait until it "
                                .. "closes."])),
                        Group(Tr["Quests"], Check("npcQuestItems", Tr["Open quest items"],
                            Tr["When you get an item that begins a quest, the box opens on it: Read the quest (or "
                                .. "Space, "
                            .. "with the Spacebar option) shows the quest, Later puts it away. Items you carry already "
                            .. "when you log in do not ask."])),
                    }),
            },
        },
        {
            -- (2026-12-13, the user's: "tabs at the top instead of Look,
            -- Visibility, Behaviour. A tab for each quests element (General
            -- (if needed), Tracker, Log, and Zonetab (if enabled, copies its
            -- settings over for congruency). It should borrow from the long
            -- resource bars section tab system for look, visibility, and
            -- behaviour.") a sheet for each part, its own switch in its
            -- head, its options in tabs within its card
            id = "quests", name = Tr["Quests"], intro = Tr["Shared by every profile."],
            groups = {
                -- (not the tracker's: live while it is off; left out where the
                -- game has no such marker, and with it the General sheet)
                ns.waypoint.Navigation() and On("general", Group(Tr["Navigation"],
                    (function()
                        -- greyed, with why, while the game's is broken (Forever's
                        -- update of 21 November 2026); live again once it reads back
                        local works = ns.waypoint.NavigationWorks()
                        local c = Check("questsNavigation", Tr["Marker in the world"], works
                            and Tr["The game's own marker at your tracked quest's objective, or your waypoint: a "
                            .. "diamond in the world with its distance. MedalUI turns it on at each login; "
                            .. "switched off here, it is turned off once."]
                            or Tr["Off for now: the game's own marker has not worked since WoW Forever's update "
                            .. "of 21 November, even turned on by hand. It comes back here once the game has it "
                            .. "again."])
                        c.always = true
                        c.can = ns.waypoint.NavigationWorks
                        return c
                    end)())) or nil,
                On("tracker", Part("quests", Tr["Quest tracker"], false,
                    Check("quests", Tr["Quest tracker"],
                        Tr["Your tracked quests on the left of the screen: by zone, each zone folding, with a button "
                        .. "for a quest's item. Reads Questie's tracked quests when Questie is loaded; "
                        .. "Questie's own tracker is left to Questie's options."], true),
                    { Group(Tr["Tracker"],
                        { kind = "tab", title = Tr["Look"] },
                        Choice("questsTree", Tr["Objectives"], {
                            { false, Tr["Bullets"],
                                Tr["Each objective under its quest, bulleted, in the quest log's order."] },
                            { true, Tr["Tree"], Tr["On the branches of a tree, the finished ones risen to the top "
                                .. "and dimmed, what is left at the foot."] },
                        }, Tr["How a quest's objectives are drawn under it."]),
                        FontChoice("questsTitleFont", Tr["Title font"], Tr["The quests' titles. Fonts other addons "
                            .. "share (LibSharedMedia) are listed too."]),
                        Points("questsTitleSize", Tr["Title size"],
                            Tr["The quests' titles, and their marks with them."]),
                        FontChoice("questsObjectiveFont", Tr["Objective font"], Tr["The objectives under each quest."]),
                        Points("questsObjectiveSize", Tr["Objective size"], Tr["The objectives under each quest. Every "
                            .. "row is as tall as the larger of the two sizes needs."]),
                        { kind = "tab", title = Tr["Visibility"] },
                        { kind = "sub", title = Tr["Full view"] },
                        Check("questsFullMouseover", Tr["Only on mouseover"],
                            Tr["Hidden until the pointer is over the tracker's column."]),
                        Check("questsFullCombat", Tr["Hidden in combat"],
                            Tr["Gone in combat, items too, and clicks go through to what is behind it."]),
                        { kind = "sub", title = Tr["Minimal view"] },
                        Check("questsMinimalMouseover", Tr["Only on mouseover"],
                            Tr["Hidden until the pointer is over the box."]),
                        Check("questsMinimalCombat", Tr["Hidden in combat"],
                            Tr["Gone in combat, items too, and clicks go through to what is behind it."]),
                        { kind = "tab", title = Tr["Behaviour"] },
                        Choice("questsView", Tr["View"], {
                            { "full", Tr["Full"], Tr["The character window's place, on the strip up to the screen's "
                                .. "top, fading to a tenth at the right, over the chat."] },
                            { "minimal", Tr["Minimal"], Tr["A box of its own: drag its heading, size it by its "
                                .. "corner, Ctrl-wheel over its heading to scale it."] },
                        }, Tr["How the tracker stands. Its own button changes it too."]),
                        Choice("questsSort", Tr["Sort"], {
                            { "level", Tr["Level"],
                                Tr["The lowest quests first, and the zones by their lowest quest."] },
                            { "zone", Tr["Zone"], Tr["The zone you are in first, then the rest by name."] },
                            { "distance", Tr["Distance"], Tr["The nearest quests first, by the game's objective "
                                .. "markers on the map; the zones by their nearest quest."] },
                        }, Tr["How the quests are ordered. The tracker's own button changes it too."]),
                        Button(Tr["Reset the minimal view"], function() ns.SetOption("questsPlace", false) end,
                            Tr["The minimal view back to the top left, at its first size and scale."])) })),
                On("log", Part("questlog", Tr["Quest log"], false,
                    Check("questLog", Tr["Quest log"],
                        Tr["Every quest in your log in a window on the right strip, as the spellbook's: by zone, each "
                        .. "with its level, experience, coin and whether it gives an item; a zone's eye tracks or "
                        .. "stops tracking all its quests, Drop abandons the quests you tick, and a quest opens its "
                        .. "own page. It opens on the quest log key and the Quests button, and the map no longer shows "
                        .. "the game's quest log. Untick it to keep the game's."], true),
                    nil)),
                -- the Side panel's Zone tab card, as it is there, while the tab is on
                On("zone", ZoneTab(false)),
            },
        },
        {
            -- (2026-12-06, the user's: Blizzard's toasts in the iron, movable
            -- in Edit Mode; window/toasts.lua) their look, their place, a test
            id = "toasts", name = Tr["Toasts"], intro = Tr["Shared by every profile."],
            groups = Concat({
                Group(Tr["Look"],
                    Check("toastSkin", Tr["Iron toasts"],
                        Tr["Blizzard's toasts (loot, money, recipes, achievements, pets, mounts, toys, dungeons and "
                        .. "the rest) on an iron plate: the icon in a socket, the label on a band, the name under "
                        .. "it. Untick it for the game's own art."], true)),
            }, Placed("toasts", Tr["Place"],
                Tr["Or Alt + drag a toast, or drag the Toasts mover in Edit Mode. Above the "
                .. "screen's middle they stack down from it, below it up."]), {
                Group(Tr["Test"],
                    Button(Tr["Show test toasts"], function() if ns.toasts then ns.toasts.Test() end end,
                        Tr["An item, money, a recipe and, where the game has achievements, an achievement, a Feat of "
                        .. "Strength and a guild's: to see their look and place."])),
            }),
        },
        {
            -- (2026-12-05, the user's: "move it into its own menu in /mui > Interface") the
            -- drawers and what each rests on (strips/drawer.lua, strips/infocells.lua)
            id = "strips", name = Tr["Corner strips"], intro = Tr["Shared by every profile."],
            groups = {
                Group(Tr["Drawers"],
                    Check("stripDrawerLeft", Tr["Left drawer"],
                        Tr["The micro menu rolls away behind the chevron beside your portrait. The strip shows "
                        .. "the Left drawer's elements instead."]),
                    Check("stripDrawerRight", Tr["Right drawer"],
                        Tr["The shortcut keys and the clock roll away behind the chevron beside the backpack. "
                        .. "The strip shows the Right drawer's elements instead."])),
                Tip(Tr["From the medallion inward. An element there is nothing of (reagents a class has none "
                    .. "of, ammo off a hunter) shows nothing; more cells than the strip holds leave the last "
                    .. "off."], Group(Tr["Left drawer"], StripOrder("left"))),
                Group(Tr["Right drawer"], StripOrder("right")),
                Group(Tr["Gauges"],
                    Slider("stripAmmoFull", Tr["Ammo gauge"], 200, 5000, 100,
                        Tr["How many arrows or bullets fill the gauge a hunter's ammo shows. Red is under 200, "
                        .. "green is full; its tooltip gives the count."])),
            },
        },
        {
            id = "tray", name = Tr["Edge Draw"], intro = Tr["Shared by every profile."],
            master = Check("tray", Tr["Edge Draw"],
                Tr["Rails of tabs that slide out from the screen's edges when the pointer rests there: the left "
                .. "edge's for the windows on the left, the top edge's for quick settings. A click opens a "
                .. "window, or closes it when it is open (its tab lit gold). A rail goes a moment after the "
                .. "pointer leaves it; not while the game menu is open."], true),
            groups = {
                Group(Tr["Appearing"],
                    Seconds("trayDelay", Tr["Time to appear"],
                        Tr["How long the pointer rests at an edge before its rail comes out: a pass along the edge "
                        .. "on the way somewhere else does not bring it."])),
                -- (2026-12-12, the user's) each edge its own switch and tabs
                Switched(Check("trayLeft", Tr["Left edge"],
                        Tr["Touch the screen's left edge, near its middle: a rail of tabs slides out there, a tab "
                        .. "for each window on the left."]),
                    Tr["Left edge"],
                    Check("trayCharacter", Tr["Character"], Tr["The character window."]),
                    Check("trayQuests", Tr["Quest tracker"],
                        Tr["Hides or shows the quest tracker, until its tab shows it again; the chat box comes "
                        .. "down to the chat while it is hidden."]),
                    Check("trayLFG", Tr["Group finder"], Tr["The LFG / Who window, while its option is on."]),
                    Check("trayChatLog", Tr["Chat log"], Tr["The chat's log, while the chat panel is on."]),
                    Check("trayCdm", Tr["Cooldown Manager"],
                        Tr["The game's Cooldown Manager, where the client has one."]),
                    Check("trayCc", Tr["Click Casting"], Tr["The game's Click Casting, where the client has it."])),
                Switched(Check("trayTop", Tr["Top edge"],
                        Tr["Touch the screen's top edge: a rail of tabs slides down there, a tab for each quick "
                        .. "settings window. The top-left corner is the left edge's."]),
                    Tr["Top edge"],
                    Check("trayTopGroups", Tr["Group frames"],
                        Tr["Quick settings for the party and raid frames: power bars, mana, the health fade, "
                        .. "the editor."]),
                    Check("trayTopOverhead", Tr["Overhead"],
                        Tr["Quick settings for the overhead: its screen edge, frames and bars, its opacity."]),
                    Check("trayTopResource", Tr["Resource bar"],
                        Tr["Quick settings for the long resource bar: what it shows, its sweep and sounds."])),
            },
        },
        {
            id = "tooltips", name = Tr["Tooltips"],
            intro = Tr["Every tooltip in MedalUI's ornament: items, spells, units, auras, quests, mail and world "
                .. "objects."],
            -- (2026-12-12, the user's) the reskin is the page's switch: built
            -- in since mdlui_Tooltips merged, no longer an addon page
            master = Check("tooltips", Tr["Reskin tooltips"],
                Tr["Draws every tooltip as a MedalUI panel. Untick it to keep the game's tooltips, or to use "
                .. "a tooltip addon."], true),
            groups = {
                Group(Tr["Styles"],
                    Button(Tr["Open tooltip styles"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_TOOLTIPS then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_TOOLTIPS("")
                        end
                    end, Tr["Closes this window and opens the tooltips' own: each kind of tooltip's look, with a "
                        .. "live sample (/mdltip)."]),
                    Button(Tr["Tooltip options"], function()
                        if SlashCmdList and SlashCmdList.MDLUI_TOOLTIPS then
                            if ns.CloseOptions then ns.CloseOptions() end
                            SlashCmdList.MDLUI_TOOLTIPS("options")
                        end
                    end, Tr["Closes this window and opens the tooltips' own on its Options page "
                        .. "(/mdltip options)."])),
            },
        },
    }
end
