-- options/pages/console.lua: the Console page, from options/pages.lua's
-- ns.OptionPages (which calls this in its place in the list); its
-- helpers come from there, in ns.optionKit.
local _, ns = ...

local K = ns.optionKit
local AllOn, Button, Check, Choice = K.AllOn, K.Button, K.Check, K.Choice
local ClassResource, Color, Concat, Editor = K.ClassResource, K.Color, K.Concat, K.Editor
local ForConsole, Group, GroupNeeds, LowRows = K.ForConsole, K.Group, K.GroupNeeds, K.LowRows
local Needs, On, Opacity, Packed = K.Needs, K.On, K.Opacity, K.Packed
local Placed, Seconds, Switched, TextSizes = K.Placed, K.Seconds, K.Switched, K.TextSizes
local Tip, Tr, Visibility = K.Tip, K.Tr, K.Visibility

ns.optionPageParts = ns.optionPageParts or {}
function ns.optionPageParts.console(v)
    local paging, freeBars = v.paging, v.freeBars
    return {
        {
            id = "console", name = Tr["Console"],
            tabs = {
                {
                    id = "general", name = Tr["General"],
                    intro = Tr["Each profile keeps its Console, skills and keys."],
                    more = Tr["That is everything under Console but the Overhead and Cast Bars, its skills on the "
                        .. "bars and their keys. The overhead, Cast Bars (unless a profile keeps its own), the group "
                        .. "frames, Chat, Side panel and Bags are shared. What the frames show is under Unit Frames."],
                    groups = Concat(AllOn("general", {
                        Group(Tr["Profile"],
                            Choice("consoleProfile", Tr["Console profile"], ns.PROFILE_NAMES,
                                Tr["The console the pages under Console start from. Switching brings back the options, "
                                .. "skills and keys you chose on that profile. The skills go back on the bars by "
                                .. "the cursor, the game's only way to place one: you hear each picked up and "
                                .. "put down, and their icons flash on the cursor. Then it asks to reload the "
                                .. "interface, which builds the console (switched in combat, once combat ends)."]),
                            Button(Tr["Reset profile"], function() StaticPopup_Show("MEDALUI_RESET_PROFILE") end,
                                Tr["This profile's options under Console but the Overhead, back to its own. The "
                                    .. "overhead, the group frames, Chat, Side panel and Bags are left as they are."]),
                            Button(Tr["Run setup again"], function()
                                if ns.CloseOptions then ns.CloseOptions() end
                                if ns.OpenSetup then ns.OpenSetup() end
                            end, Tr["Closes this window and opens the setup a new character starts with: the console, "
                                .. "Immersion Mode and where the party frames sit. Also /mdlui setup."])),
                    }), AllOn("position", ns.unbound and { Tip(Tr["Unbound has no console: open Edit Mode and "
                        .. "drag each frame and bar where you want it, and click one for its scale (a bar's also "
                        .. "for its shape). Without Edit Mode, /mdlui move."],
                        Group(Tr["Position"], Button(Tr["Reset every place"], function()
                            for _, c in ipairs(ns.CONSOLE_MOVERS) do
                                if c.shown and c.id ~= "minimap" and not c.look and c.shown() then
                                    ns.ResetConsolePlace(c.id)
                                end
                            end
                        end, Tr["The frames and bars back where Unbound draws them, each at its own size."]))) }
                        or Placed("console", Tr["Position"],
                        Tr["Or open Edit Mode: drag a console anywhere, and click it for its scale. Without Edit "
                        .. "Mode, /mdlui move. The corner strips keep their own size and place."])),
                    AllOn("visibility", Concat({
                        Tip(Tr["A faded console still works: its keys press, and its buttons click unless it is "
                            .. "faded to "
                            .. "0% with On mouseover unticked. Binding keys, "
                            .. "a spell on the pointer, your casts, Edit Mode and Simulate party frames bring it "
                                .. "back."],
                        Switched(Check("consoleFade", Tr["Fade when idle"],
                                    Tr["Fade the console while none of what is ticked here is so."]), Tr["Visibility"],
                                Opacity("consoleFadedAlpha", Tr["Faded opacity"],
                                    Tr["How much of it shows while it is faded."], "consoleFade"),
                                { kind = "check", key = "consoleShowCombat", label = Tr["In combat"],
                                    tip = Tr["While you are in combat."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowTarget", label = Tr["With a target"],
                                    tip = Tr["While you have a target."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowHurt", label = Tr["Health not full"],
                                    tip = Tr["While your health is below its most."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowGroup", label = Tr["In a group"],
                                    tip = Tr["While you are in a party or a raid."], needs = "consoleFade" },
                                { kind = "check", key = "consoleShowMouse", label = Tr["On mouseover"],
                                    tip = Tr["While the pointer is over the console, its bars or its party. "
                                        .. "Unticked, at 0% it takes no clicks or tooltips."],
                                    needs = "consoleFade" })),
                    }, ForConsole("reticule", Tip(Tr["Out of combat, the console fades away but for your player "
                            .. "and target frames. While it is on, it takes over from Fade when idle. The corner "
                            .. "strips and the corner minimap keep their own."],
                        Switched(Check("consoleMinimal", Tr["Minimal OoC Mode"],
                                Tr["Out of combat, fade the console away but for your player and target frames. "
                                .. "Combat always brings it back."]), Tr["Minimal OoC Mode"],
                            Opacity("consoleMinimalUnits", Tr["Player and target opacity"],
                                Tr["How much of your player and target frames shows out of combat."]),
                            Opacity("consoleMinimalRest", Tr["Everything else"],
                                Tr["How much of the rest of the console, its bars and its party row shows out of "
                                .. "combat. The overhead keeps its own."]),
                            Opacity("consoleMinimalRegen", Tr["While regenerating"],
                                Tr["While your health, mana, energy or focus refills out of combat, the faded console "
                                .. "and your player and target frames show at least this much, hurt included. "
                                .. "0%: as faded. Combat and what brings it back below still make it whole, "
                                .. "but for health not full."]),
                            { kind = "check", key = "consoleMinimalTarget", label = Tr["Back with a target"],
                                tip = Tr["Whole again while you have a target."] },
                            { kind = "check", key = "consoleMinimalHurt", label = Tr["Back when health is not full"],
                                tip = Tr["Whole again while your health is below its most, unless While "
                                .. "regenerating is above 0%: then at that."] },
                            { kind = "check", key = "consoleMinimalGroup", label = Tr["Back in a group"],
                                tip = Tr["Whole again while you are in a party or a raid."] },
                            { kind = "check", key = "consoleMinimalMouse", label = Tr["Back on mouseover"],
                                tip = Tr["Whole again while the pointer is over the console, its bars or its party. "
                                    .. "Unticked, what is at 0% takes no clicks or tooltips."] }))),
                    { Group(Tr["Opacity"],
                        Opacity("consoleAlpha", Tr["Opacity"], Tr["How much of the console shows while it is not "
                            .. "faded. The corner strips and the corner minimap keep their own."]),
                        Seconds("consoleFadeIn", Tr["Fade in"], Tr["How long it takes to come back."]),
                        Seconds("consoleFadeOut", Tr["Fade out"], Tr["How long it takes to fade."])) }))),
                },
                {
                    id = "bar", name = Tr["Action Bars"], intro = Tr["Kept per profile."],
                    master = Check("actionBar", Tr["Action bar"],
                        Tr["MedalUI's bar on top of the console, holding action bar 1. Untick it to keep Blizzard's "
                        .. "bars or use another action-bar addon."], true),
                    sheetNames = ns.unbound and { position = Tr["Bars"] } or nil,
                    groups = Concat(freeBars, {
                        ns.unbound and On("look", Group(Tr["Bar"],
                            Check("bareIcons", Tr["Bare icons"],
                                Tr["Square icons with a thin black edge, the cooldown time on the icon and range as a "
                                .. "red tint, instead of Blizzard's button art."], true),
                            Check("hideEmpty", Tr["Hide empty buttons"],
                                Tr["Hides empty buttons and their keybind text on bars 2 to 8."]))) or
                        On("look", Group(Tr["Bar"],
                            Choice("rows", Tr["Rows"], {
                                { 1, Tr["1 row"], Tr["Action bar 1."] },
                                { 2, Tr["2 rows"], Tr["Action bar 2 stacked above action bar 1."] },
                                { 3, Tr["3 rows"], Tr["Action bars 2 and 3 stacked above action bar 1."] },
                            }, Tr["Stack Blizzard's bottom bars (action bars 2 and 3) above MedalUI's bar frame "
                                .. "instead of leaving them where Edit Mode puts them."], true),
                            Color("artColor", Tr["Art colour"],
                                Tr["Tints the bar's stone frame. White leaves it as drawn."]),
                            Check("bareIcons", Tr["Bare icons"],
                                Tr["Square icons with a thin black edge, the cooldown time on the icon and range as a "
                                .. "red tint, instead of Blizzard's button art."], true),
                            Check("hideEmpty", Tr["Hide empty buttons"],
                                Tr["Hides empty buttons and their keybind text on extra bars (action bars 2 and "
                                    .. "3)."]))),
                        On("elements", Group(Tr["Text"],
                            Choice("hotkeySize", Tr["Keybind text size"], TextSizes({ 0, Tr["Hidden"],
                                Tr["No keybind text."] }),
                                Tr["The key bound to each button, at its top right."]))),
                        On("elements", Group(Tr["Cooldowns"],
                            Choice("cooldownText", Tr["Cooldown numbers"], {
                                { "auto", Tr["Default"], Tr["Bare icons show them; Blizzard's art follows the game's "
                                    .. "Show cooldown numbers option (Options > Action Bars)."] },
                                { "show", Tr["Always"], Tr["On every button, bare icons or Blizzard's art."] },
                                { "hide", Tr["Never"], Tr["The sweep alone says how long is left."] },
                            }, Tr["The time left, on the icon. The global cooldown never shows one on bare icons."]),
                            Choice("cooldownTextSize", Tr["Cooldown number size"], TextSizes(),
                                Tr["The time left on a cooling-down button."]),
                            Check("cooldownSwipe", Tr["Sweep"],
                                Tr["The dark sweep over a cooling-down icon."]),
                            -- (2026-12-13, the user's) the auras' Horizontal sweep, the default
                            { kind = "choice", key = "cooldownSweep", label = Tr["Timer sweep"], menu = true,
                                needs = "cooldownSwipe", choices = {
                                    { "line", Tr["Horizontal"],
                                        Tr["A line across the icon, going down from the top as it runs."] },
                                    { "radial", Tr["Radial"], Tr["Round, as a clock's hand."] },
                                }, tip = Tr["How the time left sweeps over a cooling-down button."] },
                            Needs("cooldownSwipe", Check("cooldownEdge", Tr["Sweep edge"],
                                Tr["A bright line along the radial sweep's leading edge."])),
                            Check("cooldownBling", Tr["Flash when ready"],
                                Tr["The flash a button gives as its cooldown ends."]))),
                        On("visibility", Group(Tr["Fading"],
                            Choice("visibility", Tr["Bar 1 visibility"], Visibility(false),
                                Tr["A faded bar still works: its buttons and key bindings stay live."]),
                            -- (2026-12-07, the user's) faded part way, not away
                            Check("barFade", Tr["Fade"],
                                Tr["Fade bar 1 to the opacity below rather than all the way out, whenever its "
                                    .. "visibility above fades it."]),
                            Opacity("barFadeAlpha", Tr["Faded opacity"],
                                Tr["How much of bar 1 shows while it is faded."], "barFade"),
                            Choice("extraVisibility", Tr["Extra bar(s) visibility"], Visibility(true),
                                Tr["Manages the visibility of action bars 2 and 3. Faded bars still work: their "
                                    .. "buttons "
                                .. "and key bindings stay live."]))),
                        On("elements", Group(Tr["Minimap buttons"],
                            Choice("drawer", Tr["Drawer opens"], {
                                { ns.DRAWER.LEFT, Tr["Open left"], Tr["One row, out to the left of the bar."] },
                                { ns.DRAWER.UP, Tr["Open up"], Tr["One column, up from the bar's left end."] },
                            }, Tr["The addons' minimap buttons gather in a drawer behind the box on the bar's left "
                                .. "end. This is the way it opens."]))),
                    }),
                },
                {
                    -- under Action Bars in the sidebar; greyed while the bar is off
                    id = "paging", name = Tr["Paging"], under = "bar",
                    scope = Tr["Kept per profile & class"],
                    intro = Tr["Every character of a class shares it, separately for each profile."],
                    groups = paging,
                },
                {
                    -- (2026-12-06, the user's: the hybrid cast bar's options
                    -- in a menu of their own) bar 1's row (its cast bar, what
                    -- it shows, the spare row) and the cast bars on the
                    -- experience and reputation bars, gathered from General
                    -- and Action Bars; (2026-12-07, the user's) every
                    -- profile's, unless this one keeps its own (castOwn)
                    id = "cast", name = Tr["Cast Bars"],
                    intro = Tr["Shared by every profile, unless this one keeps its own."],
                    more = Tr["The row under bar 1's buttons is your cast bar while you cast; the rest of the "
                        .. "time it shows what you choose here. Its options are greyed while the Action bar is "
                        .. "off (Action Bars)."],
                    groups = Packed(nil,
                        Group(Tr["Profile"],
                            Check("castOwn", Tr["This profile's own"],
                                Tr["Off: these options are every profile's, the same whichever console you use. "
                                .. "On: this profile keeps its own, starting from the shared ones; turned off again, "
                                .. "it follows the shared ones and keeps its own for later."])),
                        GroupNeeds("actionBar", Group(Tr["Long Resource Bar"],
                            Choice("barLowRow", Tr["Shows"], LowRows(),
                                Tr["What the row under the buttons shows. Your cast bar covers it while you cast."]),
                            -- (2026-12-07, the user's) the class resource's own (bars/power.lua)
                            unpack(ClassResource()))),
                        -- (2026-11-29) not on Unbound's bar 1: its cast bar is
                        -- over its buttons, its experience bar one (the last
                        -- of the list: nil ends it)
                        -- (2026-11-30) Unbound's player and target: a strip under each
                        (ns.unbound or not ns.unboundStrips) and Packed(Tr["Other cast bars"],
                            ns.unbound and Check("unitCast", Tr["Cast bars under the player and target"],
                                Tr["A cast bar under each frame, inside its rim, clear while nothing is cast. Bar 1's "
                                .. "own cast bar is apart from these. Its height is the unit frame editor's (Player · "
                                .. "Target > Cast bar)."]) or nil,
                            not (ns.unbound and ns.unboundStrips) and Check("xpCast",
                                Tr["Player casts on the experience bar"],
                                Tr["The experience bar under your portrait becomes your cast bar while you cast, and "
                                .. "goes back to experience when you stop."]) or nil,
                            not (ns.unbound and ns.unboundStrips) and Check("repCast",
                                Tr["Target casts on the reputation bar"],
                                Tr["The reputation bar under your target becomes its cast bar while it casts, and goes "
                                .. "back to reputation when it stops or you change target."]) or nil) or nil
                    ).items,
                },
                {
                    id = "overhead", name = Tr["Overhead"], intro = Tr["Shared by every profile."],
                    master = Check("overhead", Tr["Overhead console"],
                        Tr["Top-of-screen cascading trapezoid structure for pet, focus, target of target, and "
                        .. "action bars."], true),
                    groups = Concat(AllOn("elements", {
                        Group(Tr["Frames"],
                            Check("topPet", Tr["Player pet frame"],
                                Tr["Player pet unit frame, on a tier of its own under the focus and target of "
                                .. "target frames."]),
                            Needs("topPet", Check("topPetMood", Tr["Pet's mood"],
                                Tr["A hunter's pet's mood on its frame: green when happy, yellow when content, red "
                                .. "when unhappy and close to leaving."])),
                            Check("topFocus", Tr["Focus frame"], Tr["Focus target unit frame on the top tier."]),
                            Check("topToT", Tr["Target of target frame"],
                                Tr["Target's target unit frame on the top tier."]),
                            Editor("overhead", Tr["Edit the overhead frames"])),
                        Group(Tr["Detached"],
                            Check("detachPet", Tr["Pet frame"],
                                Tr["Off the overhead, on its own, with the pet bar docked under it. Alt+drag a frame "
                                .. "off the overhead to detach it there, and back onto it to put it back."]),
                            Check("detachFocus", Tr["Focus frame"],
                                Tr["Off the overhead, on its own. Alt+drag it off the overhead, or back onto it."]),
                            Check("detachToT", Tr["Target of target frame"],
                                Tr["Off the overhead, on its own. Alt+drag it off the overhead, or back onto it."]),
                            -- (2026-11-27) what a detached frame shows that a docked one does not
                            Choice("undockedIcon", Tr["Icon"], {
                                { "glyph", Tr["Glyph"], Tr["The same mark as on the overhead."] },
                                { "face", Tr["Face"], Tr["The unit's portrait."] },
                                { "class", Tr["Class"], Tr["A player's class icon; anyone else's portrait."] },
                            }, Tr["What a detached frame shows at its left end."]),
                            Check("undockedCast", Tr["Cast bar"],
                                Tr["A bar under a detached frame while its unit casts. The target of target's is "
                                .. "checked a few times a second, as the game says nothing of its casts."]),
                            Check("undockedBuffs", Tr["Buffs"], Tr["A detached frame's buffs, over its top edge."]),
                            Check("undockedDebuffs", Tr["Debuffs"],
                                Tr["A detached frame's debuffs, over its top edge."]),
                            Editor("undocked", Tr["Edit the detached frames"])),
                        Group(Tr["Bars"],
                            Check("topPetBar", Tr["Pet action bar"],
                                Tr["Pet command and ability buttons on the bottom tier."],
                                true),
                            Check("topStances", Tr["Stance bar"],
                                Tr["Shapeshift forms, stealth, stances, and auras on the bottom tier."], true),
                            Check("topTotems", Tr["Totem bar"],
                                Tr["A shaman's totems on the outer tier: each element's totem, and its choices "
                                .. "opening from it."], true),
                            Choice("overheadFlyoutTips", Tr["Totem choices' tooltips"], {
                                { "right", Tr["Right"], Tr["Beside the totem hovered, on its right."] },
                                { "left", Tr["Left"], Tr["Beside the totem hovered, on its left."] },
                            }, Tr["Where a tooltip stands for the totems opening below the bar. The rest of the "
                                .. "overhead's stand under it, which would cover them."])),
                    }), AllOn("position", (function()
                        -- (2026-12-12, the user's) the edge it stands on, over its place
                        local groups = Placed("overhead", Tr["Position"])
                        table.insert(groups, 1, Group(Tr["Screen edge"],
                            Choice("overheadEdge", Tr["Screen edge"], {
                                { "bottom", Tr["Bottom"], Tr["Standing on the screen's bottom edge, its tiers "
                                    .. "rising from it. The top is left to enemy nameplates."] },
                                { "top", Tr["Top"], Tr["Hanging from the screen's top edge."] },
                            }, Tr["The edge of the screen the overhead stands on. Its position below is "
                                .. "measured from that edge."])))
                        return groups
                    end)()), AllOn("visibility", {
                        Group(Tr["Opacity"],
                            Opacity("overheadAlpha", Tr["Opacity"], Tr["How much of the overhead shows. It shows "
                                .. "whenever it holds a frame or a bar."]),
                            Seconds("overheadFadeIn", Tr["Fade in"], Tr["How long it takes to appear."]),
                            Seconds("overheadFadeOut", Tr["Fade out"],
                                Tr["How long it takes to go once it is empty."])),
                        Group(Tr["Action-bar row"],
                            Choice("overheadRowVis", Tr["Visibility"], Visibility(false),
                                Tr["The stance, pet and totem bars and the tier they sit on. Faded, its keys still "
                                .. "press and its icons still click, unless In combat fades it to 0%. Whole while a "
                                .. "totem's choices are open."]),
                            Opacity("overheadRowFaded", Tr["Faded opacity"], Tr["How see-through it is when faded: 0% "
                                .. "is gone."]),
                            Seconds("overheadRowFadeTime", Tr["Fade time"], Tr["How long a fade in or out takes."])),
                    })),
                },
            },
        },
    }
end
