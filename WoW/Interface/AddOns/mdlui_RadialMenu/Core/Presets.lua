local _, ns = ...
local L = ns.L

--------------------------------------------------
-- PRESETS
-- Ready-made radials, read-only. A player adds a copy (RM:AddPreset), changes it however they like,
-- and can put it back as it comes (RM:ResetToPreset): the copy keeps the preset's key in
-- radial.preset. The emote presets are rings of categories, grouped by feeling; each category opens
-- a ring of its emotes (ACTIONS.category in Radial/Radial.lua). Camping: a slice for each camp kit
-- you carry (ACTIONS.campkits), the Cozy Sleeping Bag while you carry it, and Sit
-- (by the fire a minute: the camp's full buff). Consumables:
-- the best health and mana potions or stones, food, drink and bandages in your bags (ACTIONS.consumable).
-- A preset with a class (class = "SHAMAN") is shown to that class only, and its copy is for every
-- character of it. Totem Bars: a category for each of the shaman's Calls, standing for its spell
-- (gone until it is learned), its ring the Call and the four totems on its page of the totem bar,
-- read live (ACTIONS.totem). Pet Utility (a hunter's): four rings, three standing for Call Pet,
-- Mend Pet and Tame Beast (gone until learned), the fourth the pet's commands and stances; Feed in
-- Mend's ring feeds the best food your pet eats (ACTIONS.petfood).
-- Mage Utility: teleports and portals (your faction's, as learned), conjuring, the
-- intellect and the other buffs, the armours. Warlock Utility: the demons, the stones (each the
-- best you know), the rituals, the armours, the rest. Priest Utility: the buffs, the dispels,
-- Resurrection and the mind's spells. Rogue Utility: the poisons (each the best you carry) and
-- the thief's spells. Spells of a later expansion stay gone where they are not.
--------------------------------------------------

local function Emotes(...)
    local t = {}
    for i, token in ipairs({ ... }) do t[i] = { kind = "emote", emote = token } end
    return t
end

local function Category(name, glyph, buttons)
    return { kind = "category", name = name, glyph = glyph, buttons = buttons }
end

-- a page of the totem bar: its Call (all four at once), then its earth, fire, water and air totems
local function TotemBar(page, call)
    local t = { { kind = "spell", id = call } }
    for slot = 1, 4 do t[#t + 1] = { kind = "totem", page = page, slot = slot } end
    return { kind = "category", spell = call, buttons = t }
end
-- Call of the Elements' own icon (the preset's), a stone totem's where the client can't say
local CALLS_ICON = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(66842))
    or "Interface\\Icons\\Spell_Nature_StoneSkinTotem"

-- a ring standing for its first spell, holding it and the rest; more buttons after them
local function PetRing(ids, extra)
    local t = {}
    for i, id in ipairs(ids) do t[i] = { kind = "spell", id = id } end
    for _, b in ipairs(extra or {}) do t[#t + 1] = b end
    return { kind = "category", spell = ids[1], buttons = t }
end
local function PetCommands()
    local t = {}
    for i, command in ipairs({ "attack", "follow", "stay", "aggressive", "defensive", "passive" }) do
        t[i] = { kind = "petcommand", command = command }
    end
    return { kind = "category", name = L["Pet Commands"],
        icon = { texture = PET_ATTACK_TEXTURE or "Interface\\Icons\\Ability_GhoulFrenzy" }, buttons = t }
end
local CALL_PET_ICON = (C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(883))
    or "Interface\\Icons\\Ability_Hunter_BeastCall"

-- the class utilities' rings: one named, with its own icon (none of its spells known
-- by everyone: a faction's teleports), its buttons the spells; and one of tiers (Tiered, Radial.lua)
local function Named(name, texture, ids, extra)
    local t = {}
    for i, id in ipairs(ids) do t[i] = { kind = "spell", id = id } end
    for _, b in ipairs(extra or {}) do t[#t + 1] = b end
    return { kind = "category", name = name, icon = { texture = texture }, buttons = t }
end
local function Tiers(kind, ids) return { kind = kind, id = ids[1], tiers = ids, rankChecked = true } end
local HORDE = UnitFactionGroup and UnitFactionGroup("player") == "Horde"
local I = "Interface\\Icons\\"

local function Markers()
    local t = {}
    for i = 1, 8 do t[i] = { kind = "targetmarker", marker = i } end
    t[9] = { kind = "targetmarker", marker = -1 }
    return t
end

ns.PRESETS = {
    markers = { name = L["Markers"], icon = { texture = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8" },
        buttons = Markers() },
    -- the chat menu's emotes (22)
    emotes = { name = L["Emotes"], icon = { texture = "Interface\\Icons\\Spell_Misc_EmotionHappy" }, buttons = {
        Category(L["Greetings"], "greetings", Emotes("WAVE", "BOW", "SALUTE", "KNEEL")),
        Category(L["Joy"], "joy", Emotes("APPLAUD", "DANCE", "LAUGH", "KISS")),
        Category(L["Sorrow"], "sorrow", Emotes("CRY", "BEG", "SHY")),
        Category(L["Taunts"], "taunts", Emotes("FLEX", "ROAR", "RUDE", "CHICKEN")),
        Category(L["At Ease"], "atease", Emotes("SIT", "STAND", "SLEEP", "LEAN", "EAT", "TALK", "POINT")),
    } },
    -- the chat menu's voice emotes (23); FACTION is For the Alliance or For the Horde, as you are
    voice = { name = L["Voice Emotes"], icon = { texture = "Interface\\Icons\\INV_Misc_GroupNeedMore" }, buttons = {
        Category(L["Greetings"], "greetings", Emotes("HELLO", "BYE", "WELCOME", "THANK", "CONGRATULATE")),
        Category(L["Playful"], "playful", Emotes("CHEER", "FLIRT", "SILLY", "TRAIN", "RASP")),
        Category(L["Battle"], "battle", Emotes("ATTACKMYTARGET", "CHARGE", "OPENFIRE", "INCOMING", "FACTION")),
        Category(L["Distress"], "distress", Emotes("HELPME", "HEALME", "OOM", "FLEE")),
        Category(L["Signals"], "signals", Emotes("FOLLOW", "WAIT", "NOD", "NO")),
    } },
    camping = { name = L["Camping"], icon = { texture = "Interface\\Icons\\Spell_Fire_Fire" }, buttons = {
        { kind = "campkits" },
        { kind = "item", id = 211527 },   -- Cozy Sleeping Bag (Unroll Bag)
        { kind = "emote", emote = "SIT" },
    } },
    -- the best potion or stone for health and for mana, the best food, drink and bandage, from your bags
    -- (ACTIONS.consumable); each one's ring the rest of its kind you carry
    consumables = { name = L["Consumables"], icon = { texture = "Interface\\Icons\\INV_Potion_54" }, buttons = {
        { kind = "consumable", want = "health" }, { kind = "consumable", want = "mana" },
        { kind = "consumable", want = "food" }, { kind = "consumable", want = "drink" },
        { kind = "consumable", want = "bandage" },
    } },
    -- the shaman's: Call of the Elements, of the Ancestors, of the Spirits
    totems = { name = L["Totem Bars"], class = "SHAMAN", icon = { texture = CALLS_ICON }, buttons = {
        TotemBar(1, 66842), TotemBar(2, 66843), TotemBar(3, 66844),
    } },
    -- the hunter's: Call / Dismiss / Revive Pet; Mend and Feed; Tame Beast, Beast Lore, Eyes of the
    -- Beast, Beast Training; the pet's commands and stances
    pets = { name = L["Pet Utility"], class = "HUNTER", icon = { texture = CALL_PET_ICON }, buttons = {
        PetRing({ 883, 2641, 982 }), PetRing({ 136 }, { { kind = "petfood" } }),
        PetRing({ 1515, 1462, 1002, 5149 }), PetCommands(),
    } },
    -- the mage's: teleports, portals (Stormwind, Ironforge, Darnassus, the Exodar, Theramore,
    -- Shattrath; Orgrimmar, the Undercity, Thunder Bluff, Silvermoon, Stonard, Shattrath; Dalaran);
    -- Conjure Water, Food, Refreshment and its Ritual, the mana gems; Arcane Intellect, Brilliance,
    -- Dalaran's, Dampen and Amplify Magic, Slow Fall, Remove Curse; the armours
    mage = { name = L["Mage Utility"], class = "MAGE", icon = { texture = I .. "Spell_Holy_MagicalSentry" },
        buttons = {
            Named(L["Teleports"], I .. (HORDE and "Spell_Arcane_TeleportOrgrimmar" or "Spell_Arcane_TeleportStormWind"),
                { 3561, 3562, 3565, 32271, 49359, 33690, 3567, 3563, 3566, 32272, 49358, 35715, 53140 }),
            Named(L["Portals"], I .. (HORDE and "Spell_Arcane_PortalOrgrimmar" or "Spell_Arcane_PortalStormWind"),
                { 10059, 11416, 11419, 32266, 49360, 33691, 11417, 11418, 11420, 32267, 49361, 35717, 53142 }),
            PetRing({ 5504, 587, 42955, 43987, 759, 3552, 10053, 10054, 27101, 42985 }),
            PetRing({ 1459, 23028, 61024, 61316, 604, 1008, 130, 475 }),
            PetRing({ 168, 7302, 6117, 30482 }),
        } },
    -- the warlock's: the demons, Fel Domination, Eye of Kilrogg, Enslave Demon; the healthstone,
    -- soulstone, spellstone and firestone (each the best known), the Ritual of Souls; the Ritual of
    -- Summoning and of Doom; Demon Skin, Demon Armor, Fel Armor; Unending Breath, Detect
    -- Invisibility, Sense Demons, the Felsteed and Dreadsteed
    warlock = { name = L["Warlock Utility"], class = "WARLOCK", icon = { texture = I .. "Spell_Shadow_SummonImp" },
        buttons = {
            PetRing({ 688, 697, 712, 691, 30146, 18708, 126, 1098 }),
            Named(L["Stones"], I .. "INV_Stone_04", {}, {
                Tiers("spell", { 6201, 6202, 5699, 11729, 11730, 27230, 47871, 47878 }),
                Tiers("spell", { 693, 20752, 20755, 20756, 20757, 27238, 47884 }),
                Tiers("spell", { 2362, 17727, 17728, 28172, 47886, 47888 }),
                Tiers("spell", { 6366, 17951, 17952, 17953, 27250, 60219, 60220 }),
                { kind = "spell", id = 29893 },
            }),
            PetRing({ 698, 18540 }),
            Named(L["Armors"], I .. "Spell_Shadow_RagingScream", { 687, 706, 28176 }),
            PetRing({ 5697, 132, 5500, 5784, 23161 }),
        } },
    -- the priest's: Fortitude, Spirit, Shadow Protection (each and its Prayer), Inner Fire, Fear
    -- Ward; Dispel Magic, Cure and Abolish Disease, Mass Dispel; Resurrection, Levitate, Mind
    -- Vision, Mind Soothe, Shackle Undead, Mind Control
    priest = { name = L["Priest Utility"], class = "PRIEST", icon = { texture = I .. "Spell_Holy_WordFortitude" },
        buttons = {
            PetRing({ 1243, 21562, 14752, 27681, 976, 27683, 588, 6346 }),
            PetRing({ 527, 528, 552, 32375 }),
            PetRing({ 2006, 1706, 2096, 453, 9484, 605 }),
        } },
    -- the rogue's: Instant, Deadly, Wound, Crippling, Mind-numbing and Anesthetic Poison (each the
    -- best carried: used, it asks for the weapon), Poisons to make them; Pick Pocket, Pick Lock,
    -- Disarm Trap, Detect Traps, Distract
    rogue = { name = L["Rogue Utility"], class = "ROGUE", icon = { texture = I .. "Ability_Poisons" },
        buttons = {
            Named(L["Poisons"], I .. "Ability_Poisons", {}, {
                Tiers("item", { 6947, 6949, 6950, 8926, 8927, 8928, 21927, 43230, 43231 }),
                Tiers("item", { 2892, 2893, 8984, 8985, 20844, 22053, 22054, 43232, 43233 }),
                Tiers("item", { 10918, 10920, 10921, 10922, 22055, 43234, 43235 }),
                Tiers("item", { 3775, 3776 }),
                Tiers("item", { 5237, 6951, 9186 }),
                Tiers("item", { 21835, 43237 }),
                { kind = "spell", id = 2842 },
            }),
            PetRing({ 921, 1804, 1842, 2836, 1725 }),
        } },
}
-- the sidebar's order
ns.PRESET_ORDER = { "markers", "emotes", "voice", "camping", "consumables", "totems", "pets", "mage", "warlock",
    "priest", "rogue" }
-- the built-in category each is listed under in the sidebar (RM.CATEGORIES); only
-- the list's sub-headings: a copy is put in no category
for key, category in pairs({ markers = "group", emotes = "social", voice = "social", camping = "items",
    consumables = "items", totems = "combat", pets = "combat", mage = "travel", warlock = "combat",
    priest = "healing", rogue = "items" }) do
    ns.PRESETS[key].category = category
end
