-- options/pages/units.lua: the Cooldowns and Unit frames pages, from options/pages.lua's
-- ns.OptionPages (which calls this in its place in the list); its
-- helpers come from there, in ns.optionKit.
local _, ns = ...

local K = ns.optionKit
local BarsTab, BossDebuffs, Buffs, CC = K.BarsTab, K.BossDebuffs, K.Buffs, K.CC
local Check, Color, CooldownTab, Debuffs = K.Check, K.Color, K.CooldownTab, K.Debuffs
local Editor, Glow, Glows, Group = K.Editor, K.Glow, K.Glows, K.Group
local GroupMinimal, Kept, Mine, Movers = K.GroupMinimal, K.Kept, K.Mine, K.Movers
local Needs, On, Range, RoleOrder = K.Needs, K.On, K.Range, K.RoleOrder
local Slider, StackAt, SweepChoice, Threat = K.Slider, K.StackAt, K.SweepChoice, K.Threat
local Tr = K.Tr

ns.optionPageParts = ns.optionPageParts or {}
function ns.optionPageParts.units(v)
    return {
        {
            id = "cooldowns", name = Tr["Cooldowns"],
            tabs = { CooldownTab(ns.CDM_VIEWERS[1]), CooldownTab(ns.CDM_VIEWERS[2]), CooldownTab(ns.CDM_VIEWERS[3]),
                BarsTab(ns.CDM_BARS) },
        },
        {
            id = "units", name = Tr["Unit Frames"],
            tabs = {
                {
                    id = "general", name = Tr["General"],
                    intro = Tr["Shared by every profile."],
                    groups = {
                        Group(Tr["Editor"], Editor(nil, Tr["Edit unit frames"])),
                        Group(Tr["Group order"], RoleOrder()),
                        -- (2026-12-10, the user's pick from DandersFrames)
                        Group(Tr["Health fade"],
                            Check("groupHealthFade", Tr["Fade the healthy"],
                                Tr["Party and raid members at or above the health below are veiled, "
                                .. "so the hurt stand out. In a fight too."]),
                            Needs("groupHealthFade", Slider("groupHealthFadeAt", Tr["From health"], 50, 100, 5,
                                Tr["At 100%, only those at full health are veiled."],
                                function(v) return string.format("%d%%", v) end))),
                        -- (2026-12-11, the user's: mana standing out)
                        Group(Tr["Mana"],
                            { kind = "choice", key = "groupPowerShow", label = Tr["Power bars on"], menu = true,
                                choices = {
                                    { "mana", Tr["Mana users"], Tr["Only members who use mana: rage, energy and focus "
                                        .. "bars go, and their health takes the room."] },
                                    { "healers", Tr["Healers"], Tr["Only members in the healer role (with no role "
                                        .. "chosen, those who use mana)."] },
                                    { "all", Tr["Everyone"], Tr["Every member's power, as before."] },
                                }, tip = Tr["Whose power shows under the party and raid frames."] },
                            Check("groupManaBright", Tr["Mana in full colour"],
                                Tr["Mana bars in a clear blue, not dimmed with the frame; other power stays muted."]),
                            Slider("groupManaLow", Tr["Red below"], 0, 50, 5,
                                Tr["A mana bar turns red under this much mana, in a fight too. 0: never."],
                                function(v) return v == 0 and Tr["Never"] or string.format("%d%%", v) end)),
                        Group(Tr["Dead and offline"],
                            Color("deadColor", Tr["Dead frame colour"],
                                Tr["A dead or offline friend's frame: the player's, the party's and the raid's. "
                                    .. "It shows the status icon, time or disconnection, and their name."])),
                        Group(Tr["Heal prediction"],
                            Check("healPrediction", Tr["Incoming heals"],
                                Tr["Heals on their way fill the missing health: yours lighter, everyone else's "
                                    .. "darker. A glow at the bar's full end says they would heal past full."]),
                            Check("absorbPrediction", Tr["Shields and heal absorbs"],
                                Tr["A damage shield shows as a striped tint laid back from the bar's full end, as "
                                    .. "long as the shield. A heal absorb darkens the end of the health it would "
                                    .. "take heals from."])),
                        Glows(),
                        Group(Tr["Blizzard's auras (shared by every profile)"],
                            Check("blizzardAuras", Tr["Blizzard's buff and debuff rows"],
                                Tr["Show Blizzard's own rows of buffs and debuffs at the top right of the screen. Off, "
                                .. "MedalUI's auras stand in for them: the column over the portrait and the side "
                                .. "panel's Auras tab."])),
                    },
                },
                {
                    id = "party", name = Tr["Party"],
                    intro = Tr["Shared by every profile. The party frames, under their Party tab; in a raid they "
                        .. "give way to the raid frames."],
                    sheetNames = { position = Tr["Position & look"] },
                    groups = {
                        On("position", Group(Tr["Editor"], Editor("party", Tr["Edit the party frames"]))),
                        On("position", Kept(Tr["Shared"], Group(Tr["Party frames"],
                            Movers("partyMoverHover", "Party")))),
                        On("visibility", Kept(Tr["Shared"], Group(Tr["Range"],
                            Range("partyRange", "party")))),
                        On("visibility", Kept(Tr["Per profile"], GroupMinimal())),
                        On("elements", Kept(Tr["Shared"], Group(Tr["Frames"],
                            Check("partyPlayer", Tr["Include yourself"],
                                Tr["Show your own unit frame as the first row of the party frames."])))),
                        On("auras", Kept(Tr["Shared"], Group(Tr["Glows and icons"],
                            Glow("partyGlow"), Threat("partyThreat"), CC("partyCC", "the")))),
                        On("auras", Kept(Tr["Shared"], Group(Tr["Aura rows"],
                            Buffs("partyBuffs"), Debuffs("partyDebuffs"),
                            BossDebuffs("partyBoss"), SweepChoice("partySweep"), StackAt("partyStackAt")))),
                    },
                },
                {
                    id = "raid", name = Tr["Raid"],
                    intro = Tr["Shared by every profile. The raid frames, out of battlegrounds; in one, the "
                        .. "Battleground tab's options take over."],
                    groups = {
                        Group(Tr["Raid"], Range("raidRange", "raid"), Movers("raidMoverHover", "Raid")),
                        GroupMinimal(),
                        Group(Tr["Auras"], Glow("raidGlow"), Threat("raidThreat"), CC("raidCC", "a member's"),
                            BossDebuffs("raidBoss"), Buffs("raidBuffs"),
                            Debuffs("raidDebuffs", true), SweepChoice("raidSweep"), StackAt("raidStackAt")),
                        Group(Tr["Editor"], Editor("raid")),
                    },
                },
                {
                    id = "battleground", name = Tr["Battleground"],
                    intro = Tr["Shared by every profile. The raid frames while you are in a battleground."],
                    groups = {
                        Group(Tr["Battleground"], Range("bgRange", "battleground team"),
                            Movers("bgMoverHover", "Raid")),
                        Group(Tr["Auras"], Glow("bgGlow"), Threat("bgThreat"), CC("bgCC", "a member's"),
                            Buffs("bgBuffs"), Debuffs("bgDebuffs", true), SweepChoice("bgSweep"),
                            StackAt("bgStackAt")),
                        Group(Tr["Editor"], Editor("raid", Tr["Edit the raid frames"])),
                    },
                },
                {
                    id = "boss", name = Tr["Boss"],
                    intro = Tr["Shared by every profile. The boss frames, one for each of the encounter's bosses."],
                    groups = {
                        Group(Tr["Boss frames"], Mine("bossMine", "a boss"),
                            Movers("bossMoverHover", "Boss")),
                        Group(Tr["Auras"], SweepChoice("bossSweep")),
                        Group(Tr["Editor"], Editor("boss", Tr["Edit the boss frames"])),
                    },
                },
                {
                    id = "arena", name = Tr["Arena"],
                    intro = Tr["Shared by every profile. The arena's enemy frames."],
                    groups = {
                        Group(Tr["Arena"], Movers("arenaMoverHover", "Arena")),
                        Group(Tr["Auras"], CC("arenaCC", "an enemy's"), Mine("arenaMine", "an enemy"),
                            SweepChoice("arenaSweep")),
                        Group(Tr["Editor"], Editor("arena")),
                    },
                },
            },
        },
    }
end
