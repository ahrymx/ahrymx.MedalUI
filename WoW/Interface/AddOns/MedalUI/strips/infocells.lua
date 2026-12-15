-- The drawers' information cells (2026-11-23, the user's; mockup A of the
-- "MedalUI strip drawers" canvas): what each strip's row shows while its
-- menu keys are rolled away (strips/drawer.lua), from the medallion
-- inward. The cells share the whole row; each is an icon with its number
-- beside it (a profession's "/max" after, dimmed, where it fits). A
-- secondary profession has no number: a gauge of pips along its foot
-- (2026-11-23, the user's pick C of the "Plates: gauges" board, "text for
-- primary professions, durability, and ammo"). Ammo became one too, the
-- same day ("2000 as 100%, with a configurable value in settings":
-- stripAmmoFull).
--
-- (2026-12-05, the user's: "make the elements modular", on their own page,
-- Interface > Corner strips) what each drawer shows is a list of elements
-- in order (stripCells, ELEMENTS below), each in either drawer or off: by
-- default the left's ammo, durability and reagents, the right's secondary
-- then primary professions. Food, water, bandages, healing potions, bag
-- space, gold and the hearthstone may join them. Cells past what the
-- channel holds (MIN_CELL each) are left off its far end.
--
-- A reagent shows while a spell that spends it is known, or some is
-- carried. One at none is greyed, not hidden, so the gap shows. Ammo and
-- reagents are only where the character has an ammo slot (Forever, not
-- retail, where these reagents are gone).
--
-- The cells are secure buttons. In combat only their numbers change; a
-- cell come or gone waits for the fight's end.
local _, ns = ...
local Tr = ns.L

local ICON = 16
local PAD, SPACE = 3, 2                 -- a cell's edge to its contents; icon to number
local SUB_ALPHA = 0.55
-- a readout's look (2026-11-23, the user's pick 1 of the "Plates" board):
-- no well, its contents on the channel itself; a cell that opens a window
-- (a crafting profession) has a short gold tab under it, lit under the
-- mouse. Not a menu key's look: a reagent's click casts, but it is still a
-- readout. Its edge (the user's pick D of the "Plates: engraved tabs"
-- board, in place of a groove between cells): a chamfered frame engraved
-- round it, media/strips/cell-tab (64x32, the frame 24 tall in its middle,
-- 2 past the cell's top and bottom), in three pieces: its ends FRAME_END
-- wide, the middle stretched; FRAME_IN from the cell's ends. The window's
-- tab lies on the frame's bottom edge.
local FRAME_TEX, FRAME_END, FRAME_IN = 64, 8, 1
local INK = { 0.020, 0.016, 0.012 }      -- an unlit pip, cut as the frame is
local GOLD_D = ns.gold.dark
local GOLD = ns.gold.light
local TAB, TAB_MAX, TAB_DROP = 2, 30, -3      -- the tab's height, longest, below the cell's bottom
local SIZE = 10
-- the pips: inset from the cell's ends, one per PIP_STEP of its width (at
-- least PIP_MIN, at most PIP_MAX), PIP_GAP between, PIP_H tall at the
-- cell's foot, inside the frame; the icon above them lifted PIP_LIFT
local PIP_INSET, PIP_STEP, PIP_MIN, PIP_MAX, PIP_GAP, PIP_H, PIP_LIFT = 7, 6, 4, 20, 2, 2, 1
local PIP_LIT = ns.Themed({ 0.847, 0.698, 0.290 })
local WHITE = { 1, 1, 1 }
local GREEN = { 0.65, 0.85, 0.56 }      -- a profession at its rank's cap
local AMBER = { 0.94, 0.64, 0.23 }
local RED = { 1, 0.35, 0.29 }
local AMMO_LOW = 200
local MIN_CELL = 38                     -- a cell's least width: an icon and three digits
local AMMO_FULL = 2000                  -- stripAmmoFull's default
local DURABILITY_ICON = "Interface\\Icons\\Trade_BlackSmithing"
local AMMO_ICON = "Interface\\Icons\\INV_Ammo_Arrow_02"

-- Each class's reagents, by cell: the items (the best rank's first; the
-- cell shows the first one carried), the spells spending them, and
-- whether a click casts the first (the rest are its other ranks, or other
-- spells one click could not choose between).
local REAGENTS = {
    MAGE = {
        -- Arcane Powder: Arcane Brilliance
        { items = { 17020 }, spells = { 23028 }, cast = true },
        -- Rune of Teleportation: the teleports
        { items = { 17031 }, spells = { 3561, 3562, 3563, 3565, 3566, 3567, 32271, 32272, 33690, 35715,
            49358, 49359 } },
        -- Rune of Portals: the portals
        { items = { 17032 }, spells = { 10059, 11416, 11417, 11418, 11419, 11420, 32266, 32267, 33691, 35717,
            49360, 49361 } },
        -- Light Feather: Slow Fall
        { items = { 17056 }, spells = { 130 }, cast = true },
    },
    PRIEST = {
        -- Sacred and Holy Candles: Prayer of Fortitude (and of Spirit, of Shadow Protection)
        { items = { 17029, 17028 }, spells = { 21562, 21564, 27681, 27683 }, cast = true },
        -- Light Feather: Levitate
        { items = { 17056 }, spells = { 1706 }, cast = true },
    },
    DRUID = {
        -- Wild Thornroot, Wild Berries: Gift of the Wild
        { items = { 17026, 17021 }, spells = { 21849, 21850 }, cast = true },
        -- the seeds, Flintweed to Maple: Rebirth
        { items = { 22147, 17038, 17037, 17036, 17035, 17034 },
            spells = { 20484, 20739, 20742, 20747, 20748, 26994 }, cast = true },
    },
    PALADIN = {
        -- Symbol of Kings: the greater blessings
        { items = { 21177 }, spells = { 25898, 25782, 25894, 25895, 25890, 25899 } },
        -- Symbol of Divinity: Divine Intervention
        { items = { 17033 }, spells = { 19752 }, cast = true },
    },
    SHAMAN = {
        -- Ankh: Reincarnation
        { items = { 17030 }, spells = { 20608 } },
    },
    WARLOCK = {
        -- Soul Shard: always
        { items = { 6265 } },
        -- Infernal Stone: Inferno
        { items = { 5565 }, spells = { 1122 }, cast = true },
        -- Demonic Figurine: Ritual of Doom
        { items = { 16583 }, spells = { 18540 }, cast = true },
    },
    ROGUE = {
        -- Flash Powder: Vanish
        { items = { 5140 }, spells = { 1856, 1857, 26889 }, cast = true },
        -- Blinding Powder: Blind
        { items = { 5530 }, spells = { 2094 }, cast = true },
    },
}
ns.stripReagents = REAGENTS

-- ------------------------------------------------------------- the game
local function Count(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
    local old = _G.GetItemCount
    return old and old(id) or 0
end
local function ItemIcon(id)
    if C_Item and C_Item.GetItemIconByID then return C_Item.GetItemIconByID(id) end
    return GetItemIcon and GetItemIcon(id)
end
local function ItemName(id)
    if C_Item and C_Item.GetItemNameByID then return C_Item.GetItemNameByID(id) end
    return GetItemInfo and (GetItemInfo(id))
end
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id))
end
local function SpellIcon(id)
    if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
    local old = _G.GetSpellTexture
    return old and old(id)
end
local function Known(id)
    return (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) or false
end

-- ammo and these reagents: a client with an ammo slot
local function OldWorld() return _G.CharacterAmmoSlot ~= nil end

-- tooltips beside the side panel, as the strips' others (strips/status.lua)
local function Outside(owner) ns.window.Outside(owner, "ANCHOR_TOP") end

-- ------------------------------------------------------------ the cells
-- A cell's spec: id (what it is, and what its click does: a cell whose id
-- changes is laid out again), icon, text, sub (dimmed after it), color,
-- grey, share (of the row, as ns.StripCells), cast (a spell name), window
-- (its click opens a window: marked with a tab), Tip(owner).

-- a gauge: how much of a full quiver (stripAmmoFull) is carried; red
-- when low, green when full
local function Ammo()
    local count = _G.GetInventoryItemCount
    local n = count and count("player", 0) or 0
    local full = ns.db and tonumber(ns.db.stripAmmoFull) or AMMO_FULL
    local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", 0)
    local function Num(v) return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v) end
    return { id = "ammo", icon = icon or AMMO_ICON, text = "", pips = n / full,
        color = n < AMMO_LOW and RED or n >= full and GREEN or WHITE, share = 1.4,
        Tip = function(owner)
            if icon then
                Outside(owner)
                GameTooltip:SetInventoryItem("player", 0)
                GameTooltip:AddLine(format(Tr["%s of %s"], Num(n), Num(full)), 1, 1, 1)
                GameTooltip:Show()
            else
                ns.Tip(owner, Outside, { title = Tr["Ammo"], { "body", Tr["None equipped."] } })
            end
        end }
end

local function Durability()
    local low, slot = ns.stripDurability()
    local pct = math.floor(low * 100)
    local icon = slot and GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
    return { id = "durability", icon = icon or DURABILITY_ICON, text = pct .. "%", share = 1.2,
        color = low < 0.2 and RED or low < 0.5 and AMBER or WHITE,
        -- (2026-12-12, the user's) every worn item that wears, lowest first,
        -- its percentage coloured as the cell's
        Tip = function(owner)
            local worn = {}
            for i = 1, 18 do
                local cur, max = GetInventoryItemDurability(i)
                if cur and max and max > 0 then worn[#worn + 1] = { slot = i, frac = cur / max } end
            end
            table.sort(worn, function(x, y)
                if x.frac ~= y.frac then return x.frac < y.frac end
                return x.slot < y.slot
            end)
            local spec = { title = DURABILITY or "Durability", { "row", Tr["Lowest"], format("%d%%", pct) } }
            for _, w in ipairs(worn) do
                local c = w.frac < 0.2 and RED or w.frac < 0.5 and AMBER or WHITE
                spec[#spec + 1] = { "item", GetInventoryItemTexture and GetInventoryItemTexture("player", w.slot),
                    GetInventoryItemLink("player", w.slot) or "",
                    format("|cff%02x%02x%02x%d%%|r", c[1] * 255, c[2] * 255, c[3] * 255, math.floor(w.frac * 100)) }
            end
            ns.Tip(owner, Outside, spec)
        end }
end

local function Reagent(r)
    local item, n = r.items[1], 0
    for _, id in ipairs(r.items) do
        local c = Count(id)
        if c > 0 then item, n = id, c break end
    end
    local known
    for _, s in ipairs(r.spells or {}) do
        if Known(s) then known = s break end
    end
    if r.spells and not known and n == 0 then return nil end
    local spell = r.cast and known and SpellName(known) or nil
    local icon = r.cast and known and SpellIcon(known) or ItemIcon(item)
    return { id = "item:" .. table.concat(r.items, ",") .. ":" .. tostring(spell), icon = icon,
        text = tostring(n), color = WHITE, grey = n == 0, cast = spell,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = ItemName(item) or "",
                { "row", Tr["Carried"], tostring(n) },
                known and { "row", Tr["For"], SpellName(known) or "" } or false,
                spell and { "hint", format(Tr["Click: cast %s."], spell) } or false })
        end }
end

local function Profession(index, primary)
    local name, icon, rank, max, _, offset = GetProfessionInfo(index)
    if not name then return nil end
    -- its crafting spell, which opens its window (professions/window.lua's W.Learned)
    local spell
    local book = C_SpellBook and C_SpellBook.GetSpellBookItemInfo
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local item = book and bank and offset and book(offset + 1, bank)
    if item and item.spellID and C_TradeSkillUI and C_TradeSkillUI.CanTradeSkillShowCraftingUI
        and C_TradeSkillUI.CanTradeSkillShowCraftingUI(item.spellID) then
        spell = SpellName(item.spellID) or item.name
    end
    rank, max = rank or 0, max or 0
    -- a secondary one: pips, how far to its rank's cap; no number
    local pips = not primary and max > 0 and rank / max or nil
    return { id = "profession:" .. name .. ":" .. tostring(spell), icon = icon, text = pips and "" or tostring(rank),
        sub = not pips and max > 0 and "/" .. max or nil, share = primary and 1.3 or 1, pips = pips,
        color = max > 0 and rank >= max and GREEN or WHITE, cast = spell, window = spell ~= nil,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = name,
                { "bar", rank, max, format("%d / %d", rank, max) },
                spell and { "hint", Tr["Click: open it."] } or false })
        end }
end

-- the professions, secondary (cooking, first aid, fishing, archaeology) or primary
local function Professions(primary)
    local out = {}
    if not (GetProfessions and GetProfessionInfo) then return out end
    -- prof1, prof2, archaeology, fishing, cooking, first aid (the last on Forever's)
    local p1, p2, arch, fish, cook, aid = GetProfessions()
    local list = primary and { p1 or false, p2 or false } or { cook or false, aid or false, fish or false, arch
        or false }
    for _, index in ipairs(list) do
        local s = index and Profession(index, primary)
        if s then table.insert(out, s) end
    end
    return out
end

-- ------------------------------------------------- the bags' consumables
-- (2026-12-05, the user's: "add food, water as options"; bandages, potions,
-- bag space, gold and the hearthstone with them) each a total of what is
-- carried, a click using the best one

local CONSUMABLE = 0
local FOOD_DRINK = Enum and Enum.ItemConsumableSubclass and Enum.ItemConsumableSubclass.Fooddrink or 5
local BANDAGE = Enum and Enum.ItemConsumableSubclass and Enum.ItemConsumableSubclass.Bandage or 7
local HEARTHSTONE = 6948
local FOOD_ICON = "Interface\\Icons\\INV_Misc_Food_15"
local WATER_ICON = "Interface\\Icons\\INV_Drink_07"
local BANDAGE_ICON = "Interface\\Icons\\INV_Misc_Bandage_15"
local POTION_ICON = "Interface\\Icons\\INV_Potion_54"
local BAGS_ICON = "Interface\\Icons\\INV_Misc_Bag_08"
local GOLD_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local HEARTH_ICON = "Interface\\Icons\\INV_Misc_Rune_01"

-- healing potions and healthstones, the best first (each client's; the
-- first carried is the one a click drinks)
local POTIONS = {
    -- healthstones: Wrath's fel and demonic, Burning Crusade's master, then the old world's
    36894, 36893, 36892, 36891, 36890, 36889, 22105, 22104, 22103,
    19013, 19012, 9421, 19011, 19010, 5510, 19009, 19008, 5509, 19007, 19006, 5511, 19005, 19004, 5512,
    -- the War Within's Algari (by quality)
    211880, 211879, 211878,
    -- Wrath's runic and resurgent, Burning Crusade's super, then the old world's
    33447, 39671, 22829, 13446, 3928, 1710, 929, 858, 118,
}

local function ItemInstant(id)
    local f = C_Item and C_Item.GetItemInfoInstant or _G.GetItemInfoInstant
    if not f then return nil end
    local _, _, _, _, _, class, sub = f(id)
    return class, sub
end
local function ItemSpell(id)
    local f = C_Item and C_Item.GetItemSpell or _G.GetItemSpell
    return f and (f(id)) or nil
end
-- its level needed, and whether it sells (a conjured one does not)
local function ItemLevels(id)
    local f = C_Item and C_Item.GetItemInfo or _G.GetItemInfo
    if not f then return 0, true end
    local _, _, _, _, min, _, _, _, _, _, price = f(id)
    return min or 0, (price or 0) > 0
end

-- each stack in the bags: fn(itemID, count)
local function EachItem(fn)
    local C = C_Container
    local slots = C and C.GetContainerNumSlots or _G.GetContainerNumSlots
    if not slots then return end
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, slots(bag) or 0 do
            local id, n
            if C and C.GetContainerItemInfo then
                local i = C.GetContainerItemInfo(bag, slot)
                if i then id, n = i.itemID, i.stackCount end
            elseif _G.GetContainerItemInfo then
                local _, c, _, _, _, _, _, _, _, iid = _G.GetContainerItemInfo(bag, slot)
                id, n = iid, c
            end
            if id then fn(id, n or 1) end
        end
    end
end

-- what an item of food and drink restores: "food", "drink" or "both" (the
-- spell it casts, by the names of Food, Drink and Refreshment)
local function Kind(id)
    local spell = ItemSpell(id)
    if not spell then return nil end
    if spell == SpellName(433) then return "food" end
    if spell == SpellName(430) then return "drink" end
    if spell == SpellName(167152) then return "both" end
    return nil
end

-- the bags' food (or drink, or bandages): its total, and the best one: the
-- most level needed at or under the player's, a conjured one before one
-- that sells
local function Stock(want)
    local total, best, bestMin, bestSells = 0, nil, -1, true
    local level = UnitLevel and UnitLevel("player") or 1
    local seen = {}
    EachItem(function(id, n)
        local class, sub = ItemInstant(id)
        if class ~= CONSUMABLE then return end
        local hit
        if want == "bandage" then
            hit = sub == BANDAGE
        elseif sub == FOOD_DRINK then
            local k = Kind(id)
            hit = k == want or k == "both"
        end
        if not hit then return end
        total = total + n
        if seen[id] then return end
        seen[id] = true
        local min, sells = ItemLevels(id)
        if min > level then return end
        if min > bestMin or (min == bestMin and bestSells and not sells) then
            best, bestMin, bestSells = id, min, sells
        end
    end)
    return total, best
end

-- a total and a click on the best: food, drink, bandages
local function Supply(id, want, label, icon)
    local total, best = Stock(want)
    local name = best and ItemName(best)
    return { id = id .. ":" .. tostring(best), icon = best and ItemIcon(best) or icon, text = tostring(total),
        color = WHITE, grey = total == 0, use = best and ("item:" .. best) or nil,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = label,
                { "row", Tr["Carried"], tostring(total) },
                name and { "row", Tr["Best"], name } or false,
                name and { "hint", format(Tr["Click: use %s."], name) } or false })
        end }
end

local function Potions()
    local total, best = 0, nil
    for _, id in ipairs(POTIONS) do
        local n = Count(id)
        if n > 0 then
            total = total + n
            best = best or id
        end
    end
    local name = best and ItemName(best)
    return { id = "potions:" .. tostring(best), icon = best and ItemIcon(best) or POTION_ICON,
        text = tostring(total), color = WHITE, grey = total == 0, use = best and ("item:" .. best) or nil,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = Tr["Healing potions"],
                { "row", Tr["Carried"], tostring(total) },
                name and { "row", Tr["Best"], name } or false,
                name and { "hint", format(Tr["Click: use %s."], name) } or false })
        end }
end

-- the bags' free slots, of all there are (quivers and soul bags left out:
-- strips/status.lua's count); a click opens them
local function Bags()
    local used, total = 0, 0
    if ns.stripBagCount then used, total = ns.stripBagCount() end
    local free = total - used
    return { id = "bags", icon = BAGS_ICON, text = tostring(free), sub = "/" .. total, share = 1.2,
        color = free <= 2 and RED or free < total * 0.1 and AMBER or WHITE,
        click = function()
            if ToggleAllBags then ToggleAllBags() elseif OpenAllBags then OpenAllBags() end
        end,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = Tr["Bag space"],
                { "bar", used, total, format(Tr["%d / %d slots used (%d%%)"], used, total,
                    total > 0 and math.floor(used / total * 100 + 0.5) or 0) },
                { "hint", Tr["Click: open the bags."] } })
        end }
end

-- the money, short: whole gold where there is any, else silver, else copper
local startMoney
local function Short(c)
    local function Num(v) return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v) end
    if c >= 10000 then return Num(math.floor(c / 10000)) .. "g" end
    if c >= 100 then return math.floor(c / 100) .. "s" end
    return c .. "c"
end
local function Exact(c)
    if GetMoneyString then return GetMoneyString(c, true) end
    return format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100)
end
local function Gold()
    local money = GetMoney and GetMoney() or 0
    startMoney = startMoney or money
    return { id = "gold", icon = GOLD_ICON, text = Short(money), color = GOLD, share = 1.3,
        Tip = function(owner)
            local change = money - startMoney
            ns.Tip(owner, Outside, { title = Tr["Gold"],
                { "row", Tr["Carried"], Exact(money) },
                { "row", Tr["This session"], change == 0 and "0" or ((change > 0 and "+" or "-")
                    .. Exact(math.abs(change))) } })
        end }
end

-- the hearthstone: its cooldown left, or Ready; a click uses it
local function Cooldown(id)
    local f = C_Container and C_Container.GetItemCooldown or _G.GetItemCooldown
    if not f then return 0 end
    local start, dur = f(id)
    if not (start and dur) or start == 0 or dur <= 1.5 then return 0 end
    return math.max(0, start + dur - GetTime())
end
local function Hearth()
    if Count(HEARTHSTONE) == 0 then return nil end
    local left = Cooldown(HEARTHSTONE)
    local text = left <= 0 and Tr["Ready"] or left >= 60 and format("%dm", math.ceil(left / 60))
        or format("%ds", math.ceil(left))
    local bind = GetBindLocation and GetBindLocation() or nil
    return { id = "hearth", icon = ItemIcon(HEARTHSTONE) or HEARTH_ICON, text = text, share = 1.3,
        color = left <= 0 and GREEN or WHITE, use = "item:" .. HEARTHSTONE, cooling = left > 0,
        Tip = function(owner)
            ns.Tip(owner, Outside, { title = ItemName(HEARTHSTONE) or Tr["Hearthstone"],
                bind and { "row", Tr["Home"], bind } or false,
                { "row", Tr["Cooldown"], left <= 0 and Tr["Ready"] or text },
                { "hint", Tr["Click: use it."] } })
        end }
end

-- -------------------------------------------------------- the elements
-- What a drawer can rest on, each with its page's name, tip and icon
-- (options/pages.lua's Corner strips), whether it is there for this
-- character, and its cells now (none, one or several). Each drawer's are
-- an ordered list of these ids (stripCells; false: STRIP_DEFAULT).
local function Class() local _, c = UnitClass("player") return c end
local ELEMENTS = {
    { id = "ammo", label = Tr["Ammo"], icon = AMMO_ICON,
        tip = Tr["A hunter's arrows or bullets, a gauge of a full quiver (Ammo gauge, below)."],
        Applies = function() return OldWorld() and Class() == "HUNTER" end,
        Cells = function() return { Ammo() } end },
    { id = "durability", label = Tr["Durability"], icon = DURABILITY_ICON,
        tip = Tr["Your most worn piece of gear."],
        Cells = function() return { Durability() } end },
    { id = "reagents", label = Tr["Reagents"], icon = "Interface\\Icons\\INV_Misc_Dust_02",
        tip = Tr["Your class's reagents, each with the spell that spends it: a click casts it. Grey is none "
            .. "carried."],
        Applies = OldWorld,
        Cells = function()
            local out = {}
            for _, r in ipairs(REAGENTS[Class()] or {}) do
                local s = Reagent(r)
                if s then table.insert(out, s) end
            end
            return out
        end },
    { id = "food", label = Tr["Food"], icon = FOOD_ICON,
        tip = Tr["All the food you carry; a click eats the best of it."],
        Cells = function() return { Supply("food", "food", Tr["Food"], FOOD_ICON) } end },
    { id = "water", label = Tr["Water"], icon = WATER_ICON,
        tip = Tr["All the drink you carry; a click drinks the best of it."],
        Cells = function() return { Supply("water", "drink", Tr["Water"], WATER_ICON) } end },
    { id = "bandages", label = Tr["Bandages"], icon = BANDAGE_ICON,
        tip = Tr["All the bandages you carry; a click uses the best of them."],
        Cells = function() return { Supply("bandages", "bandage", Tr["Bandages"], BANDAGE_ICON) } end },
    { id = "potions", label = Tr["Healing potions"], icon = POTION_ICON,
        tip = Tr["Healing potions and healthstones; a click drinks the best."],
        Cells = function() return { Potions() } end },
    { id = "bags", label = Tr["Bag space"], icon = BAGS_ICON,
        tip = Tr["Your bags' free slots; a click opens them."],
        Cells = function() return { Bags() } end },
    { id = "gold", label = Tr["Gold"], icon = GOLD_ICON,
        tip = Tr["Your money; its tooltip gives what this session has made or spent."],
        Cells = function() return { Gold() } end },
    { id = "hearth", label = Tr["Hearthstone"], icon = HEARTH_ICON,
        tip = Tr["Its cooldown, or Ready; a click uses it. Only while you carry one."],
        Cells = function() return { Hearth() } end },
    { id = "secondary", label = Tr["Secondary professions"], icon = "Interface\\Icons\\Trade_Fishing",
        tip = Tr["Cooking, first aid, fishing and archaeology, each a gauge to its rank's cap."],
        Cells = function() return Professions(false) end },
    { id = "primary", label = Tr["Primary professions"], icon = "Interface\\Icons\\Trade_Alchemy",
        tip = Tr["Your two professions and their skill: a click opens a crafting one."],
        Cells = function() return Professions(true) end },
}
local BY_ID = {}
for _, e in ipairs(ELEMENTS) do BY_ID[e.id] = e end
local STRIP_DEFAULT = { left = { "ammo", "durability", "reagents" }, right = { "secondary", "primary" } }

-- each drawer's ids as set: none unknown, none twice (the left's first)
local function Lists()
    local set = ns.db and type(ns.db.stripCells) == "table" and ns.db.stripCells or STRIP_DEFAULT
    local seen, out = {}, {}
    for _, k in ipairs({ "left", "right" }) do
        out[k] = {}
        for _, id in ipairs(type(set[k]) == "table" and set[k] or {}) do
            if BY_ID[id] and not seen[id] then
                seen[id] = true
                table.insert(out[k], id)
            end
        end
    end
    return out.left, out.right
end

-- the cells a drawer's elements make now, in its order
local function Specs(side)
    local left, right = Lists()
    local out = {}
    for _, id in ipairs(side < 0 and left or right) do
        local e = BY_ID[id]
        if not e.Applies or e.Applies() then
            for _, s in ipairs(e.Cells()) do
                if s then table.insert(out, s) end
            end
        end
    end
    return out
end

ns.stripElements = ELEMENTS
ns.StripCellLists = Lists
function ns.SetStripCells(left, right) ns.SetOption("stripCells", { left = left, right = right }) end

-- ----------------------------------------------------------- the buttons
local Fit, Lit

-- a window's tab: gold under the mouse, dark gold else; a readout, nothing
function Lit(b)
    local window = b.spec and b.spec.window or false
    local on = window and b.hover or false
    local c = on and GOLD or GOLD_D
    b.tab:SetColorTexture(c[1], c[2], c[3], 1)
    b.tab:SetShown(window)
    b.tabGlow:SetShown(on)
end
local pool = { [-1] = {}, [1] = {} }
local laid = { [-1] = {}, [1] = {} }    -- the specs laid out, in order

local function Cell(side, i)
    local b = pool[side][i]
    if b then return b end
    b = CreateFrame("Button", "MedalUIStripCell" .. (side < 0 and "L" or "R") .. i, ns.stripDrawers[side].info,
        "SecureActionButtonTemplate")
    b:SetFrameLevel(ns.levels.stripTop)
    b:RegisterForClicks("AnyUp", "AnyDown")
    -- the engraved frame: its two ends, and the middle between them
    b.frame = {}
    local cut = FRAME_TEX - FRAME_END
    for k, u in ipairs({ { 0, FRAME_END }, { FRAME_END, cut }, { cut, FRAME_TEX } }) do
        local t = b:CreateTexture(nil, "BACKGROUND", nil, 1)
        t:SetTexture(ns.media .. "strips\\cell-tab")
        t:SetTexCoord(u[1] / FRAME_TEX, u[2] / FRAME_TEX, 0, 1)
        t:SetHeight(FRAME_TEX / 2)
        b.frame[k] = t
    end
    b.frame[1]:SetWidth(FRAME_END)
    b.frame[3]:SetWidth(FRAME_END)
    b.frame[1]:SetPoint("LEFT", b, "LEFT", FRAME_IN, 0)
    b.frame[3]:SetPoint("RIGHT", b, "RIGHT", -FRAME_IN, 0)
    b.frame[2]:SetPoint("LEFT", b.frame[1], "RIGHT")
    b.frame[2]:SetPoint("RIGHT", b.frame[3], "LEFT")
    -- a window's tab, on the frame's bottom edge, and its glow under the mouse
    b.tab = b:CreateTexture(nil, "ARTWORK")
    b.tab:SetPoint("BOTTOM", b, "BOTTOM", 0, TAB_DROP)
    b.tab:SetHeight(TAB)
    b.tabGlow = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.tabGlow:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.35)
    b.tabGlow:SetBlendMode("ADD")
    b.tabGlow:SetPoint("TOPLEFT", b.tab, "TOPLEFT", -2, 1)
    b.tabGlow:SetPoint("BOTTOMRIGHT", b.tab, "BOTTOMRIGHT", 2, -1)
    b.icon = b:CreateTexture(nil, "OVERLAY", nil, 5)
    b.icon:SetSize(ICON, ICON)
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- the pips' row, made as a cell first needs them (Fit)
    b.side, b.pips = side, {}
    b.count = ns.Text(b, SIZE)
    b.count:SetPoint("LEFT", b.icon, "RIGHT", SPACE, 0)
    b.sub = ns.Text(b, SIZE - 1)
    b.sub:SetPoint("LEFT", b.count, "RIGHT", 0, 0)
    b.Fitted = function(self, w)
        self.fit = w
        Fit(self)
    end
    b:SetScript("OnEnter", function(self)
        self.hover = true
        Lit(self)
        if self.spec then self.spec.Tip(self) end
    end)
    -- a cell's own click, not the game's (the bags'): on the button's release
    b:HookScript("OnClick", function(self, _, down)
        if not down and self.spec and self.spec.click then self.spec.click() end
    end)
    b:SetScript("OnLeave", function(self)
        self.hover = nil
        Lit(self)
        GameTooltip:Hide()
    end)
    pool[side][i] = b
    return b
end

-- a gauge's pips along the cell's foot, lit from the medallion side: one at
-- the least, where there is any at all; all of them past full
local function Pips(b, w)
    local frac = b.spec and b.spec.pips
    local n, lit, step = 0, 0, 0
    if frac then
        local span = w - 2 * PIP_INSET
        n = math.max(PIP_MIN, math.min(PIP_MAX, math.floor(span / PIP_STEP)))
        step = span / n
        lit = math.floor(frac * n + 0.5)
        if frac > 0 and lit < 1 then lit = 1 end
    end
    local c = b.spec and (b.spec.color == GREEN or b.spec.color == RED) and b.spec.color or PIP_LIT
    local a = b.side < 0 and "LEFT" or "RIGHT"
    for k = 1, math.max(n, #b.pips) do
        local t = b.pips[k]
        if k <= n then
            if not t then
                t = b:CreateTexture(nil, "ARTWORK")
                t:SetHeight(PIP_H)
                b.pips[k] = t
            end
            local x = PIP_INSET + (k - 1) * step + PIP_GAP / 2
            t:ClearAllPoints()
            t:SetPoint("BOTTOM" .. a, b, "BOTTOM" .. a, b.side < 0 and x or -x, 0)
            t:SetWidth(math.max(step - PIP_GAP, 1))
            if k <= lit then
                t:SetColorTexture(c[1], c[2], c[3], 1)
            else
                t:SetColorTexture(INK[1], INK[2], INK[3], 1)
            end
            t:Show()
        elseif t then
            t:Hide()
        end
    end
    return n > 0
end

-- the icon, number and "/max" centred in the cell; the "/max" only where
-- all of it fits; a gauge's icon alone, over its pips
function Fit(b)
    local w = b.fit or 0
    local pips = Pips(b, w)
    local inner = pips and ICON or ICON + SPACE + b.count:GetStringWidth()
    local sub = b.spec and b.spec.sub and inner + b.sub:GetStringWidth() <= w - 2 * PAD
    b.count:SetShown(not pips)
    b.sub:SetShown(sub and true or false)
    if sub then inner = inner + b.sub:GetStringWidth() end
    b.icon:ClearAllPoints()
    b.icon:SetPoint("LEFT", b, "LEFT", math.max(PAD, math.floor((w - inner) / 2)), pips and PIP_LIFT or 0)
    b.tab:SetWidth(math.max(math.min(w - 10, TAB_MAX), 1))
end

-- a cell's face: what may change in combat
local function Face(b, s)
    b.spec = s
    b.icon:SetTexture(s.icon)
    b.icon:SetDesaturated(s.grey or false)
    b.icon:SetAlpha(s.grey and 0.45 or 1)
    b.count:SetText(s.text)
    b.sub:SetText(s.sub or "")
    local c = s.color or WHITE
    b.count:SetTextColor(c[1], c[2], c[3], s.grey and 0.6 or 1)
    b.sub:SetTextColor(c[1], c[2], c[3], SUB_ALPHA)
    Lit(b)
    Fit(b)
end

local function Same(a, b)
    if #a ~= #b then return false end
    for i = 1, #a do
        if a[i].id ~= b[i].id then return false end
    end
    return true
end

local Refresh
local waiting = { [-1] = false, [1] = false }

-- the most cells a drawer's channel holds, each at least MIN_CELL wide; the
-- rest are left off its far end
local function Room(side)
    local room = ns.stripDrawers[side].room
    return room and math.max(1, math.floor(room / MIN_CELL)) or math.huge
end

function Refresh(side)
    local specs = Specs(side)
    for i = #specs, Room(side) + 1, -1 do specs[i] = nil end
    local was = laid[side]
    if Same(specs, was) or InCombatLockdown() then
        -- the faces of the cells still standing; the rest after the fight
        for i, b in ipairs(pool[side]) do
            local s = was[i]
            if s and b:IsShown() then
                for _, now in ipairs(specs) do
                    if now.id == s.id then Face(b, now) end
                end
            end
        end
        if not Same(specs, was) and not waiting[side] then
            waiting[side] = true
            ns.OutOfCombat(function()
                waiting[side] = false
                Refresh(side)
            end)
        end
        return
    end
    local list = {}
    for i, s in ipairs(specs) do
        local b = Cell(side, i)
        Face(b, s)
        b.share = s.share
        b:SetAttribute("type", s.cast and "spell" or s.use and "item" or nil)
        b:SetAttribute("spell", s.cast)
        b:SetAttribute("item", s.use)
        b:Show()
        list[i] = b
    end
    for i = #specs + 1, #pool[side] do
        local b = pool[side][i]
        b.spec = nil
        b:SetAttribute("type", nil)
        b:SetAttribute("spell", nil)
        b:SetAttribute("item", nil)
        b:Hide()
    end
    laid[side] = specs
    ns.stripDrawers[side].Info(list)
end

-- the hearthstone's countdown: its face once a second while it cools
local clock = CreateFrame("Frame")
clock:Hide()
local function Cooling(side)
    for _, s in ipairs(laid[side]) do
        if s.cooling then return true end
    end
    return false
end
local since = 0
clock:SetScript("OnUpdate", function(self, dt)
    since = since + dt
    if since < 1 then return end
    since = 0
    local any = false
    for _, side in ipairs({ -1, 1 }) do
        if Cooling(side) then
            Refresh(side)
            any = any or Cooling(side)
        end
    end
    if not any then self:Hide() end
end)
local Refreshed = Refresh
function Refresh(side)
    Refreshed(side)
    if Cooling(side) then clock:Show() end
end

local function Both()
    Refresh(-1)
    Refresh(1)
end
-- the drawers holding any of these elements
local function Holding(ids)
    return function()
        local left, right = Lists()
        for side, list in pairs({ [-1] = left, [1] = right }) do
            for _, id in ipairs(list) do
                if ids[id] then
                    Refresh(side)
                    break
                end
            end
        end
    end
end
local GEAR = Holding({ ammo = true, durability = true })
local BAGS = Holding({ ammo = true, reagents = true, food = true, water = true, bandages = true, potions = true,
    bags = true, hearth = true })
local PROFESSIONS = Holding({ secondary = true, primary = true })

ns.stripInfo = { Refresh = Refresh, pool = pool }

ns.On("PLAYER_LOGIN", Both)
ns.On("PLAYER_ENTERING_WORLD", Both)
ns.On("SPELLS_CHANGED", Both)
for _, e in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_EQUIPMENT_CHANGED" }) do ns.On(e, GEAR) end
for _, e in ipairs({ "BAG_UPDATE", "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN" }) do ns.On(e, BAGS) end
-- (an item's spell and level come once the game has it: food told from drink)
ns.On("GET_ITEM_INFO_RECEIVED", Holding({ food = true, water = true, bandages = true, potions = true }))
ns.On("PLAYER_LEVEL_UP", Holding({ food = true, water = true, bandages = true }))
ns.On("PLAYER_MONEY", Holding({ gold = true }))
local events = CreateFrame("Frame")
ns.RegisterUnitEvent(events, "UNIT_INVENTORY_CHANGED", "player")
events:SetScript("OnEvent", Holding({ ammo = true }))
ns.OnSetting("stripAmmoFull", Holding({ ammo = true }))
ns.OnSetting("stripCells", Both)
ns.On("SKILL_LINES_CHANGED", PROFESSIONS)
ns.On("TRADE_SKILL_LIST_UPDATE", PROFESSIONS)
