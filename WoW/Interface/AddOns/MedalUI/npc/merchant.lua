-- The vendor, in the NPC box (npc/window.lua): what it sells, what you
-- could sell it, and what you sold it, on three tabs of our own, and its
-- repairs and your junk in the foot.
--
--   [Merchant][Sell][Buyback]
--   [icon] Mining Pick                              10c
--   [icon] Elemental Flux                    15s  2 [o]   <- an extended cost
--   2g 36s 55c  14 [o]       [Repair] [Guild] [Sell junk] [Goodbye]
--
-- The foot's money is followed by each other currency the vendor's wares
-- cost (a currency or an item), with how many you have; over it, a
-- tooltip lists your money and every currency you have more than none of.
--
-- A click buys one (one bundle: a stack of five sells as five); Shift
-- asks how many, up to a stack, and Shift on it again buys them (stack after stack, two
-- Shift-clicks each); an item that costs more than money, or
-- more than the game's high price, asks first. Asking happens in the foot:
--
--   Buy 20 Strong Flux for 4s?              [-] [+] [Buy] [Cancel]
--
-- Sell lists what in your bags the vendor would buy, the most money first
-- (a stack at its whole price); a click sells it, as the bag's right click
-- would. A bag item's right click still sells too: Blizzard's MerchantFrame
-- is still shown (only parked), and stays untouched: no tab of its set,
-- nothing of it called (npc/window.lua, Taint).
--
-- A locked item (inventory/locks.lua) is on neither Sell nor Sell junk, and
-- its right click in the bags is guarded (inventory/slots.lua).
local _, ns = ...
local Tr = ns.L

local HIGH = MERCHANT_HIGH_PRICE_COST or 1500000      -- the game's own: 150 gold
local RED = { 1, 0.3, 0.25 }

local tab = "merchant"
local pending                    -- { index, name, count, most, stack, price, extended }

local Money = ns.npc.Money
local SORTS = { { "vendor", Tr["Vendor's order"] }, { "name", Tr["Name"] }, { "price", Tr["Price"] } }
-- the cog's filters, under its sorts
local FILTERS = {
    { "merchantUsable", Tr["Usable only"], Tr["Leaves out what you cannot use (red)."] },
    { "merchantAfford", Tr["Affordable only"], Tr["Leaves out what costs more money than you have."] },
    { "merchantReverse", Tr["Reverse order"], Tr["The list's order turned round: the most expensive or "
        .. "the last first."] },
}
-- a row the filters keep
local function Kept(usable, price)
    if ns.db.merchantUsable and usable == false then return false end
    if ns.db.merchantAfford and (price or 0) > (GetMoney and GetMoney() or 0) then return false end
    return true
end

-- An item the vendor sells, the same from either API. One the client has
-- not cached yet comes without its name (and link): the game's "retrieving"
-- words stand in until GET_ITEM_INFO_RECEIVED draws it again.
local WAIT = RETRIEVING_ITEM_INFO or Tr["Retrieving item information"]
local function Item(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local t = C_MerchantFrame.GetItemInfo(i)
        if t then
            return { name = t.name or WAIT, icon = t.texture, price = t.price or 0, stack = t.stackCount or 1,
                available = t.numAvailable, usable = t.isUsable, extended = t.hasExtendedCost }
        end
    end
    local name, icon, price, stack, available, usable, extended = GetMerchantItemInfo(i)
    if not name then return end
    return { name = name, icon = icon, price = price or 0, stack = stack or 1, available = available,
        usable = usable, extended = extended }
end

-- the item's quality colour, from its link
local function Quality(link)
    local info = link and (C_Item and C_Item.GetItemInfo or GetItemInfo)
    local quality = info and select(3, info(link))
    local c = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    return c and { c.r, c.g, c.b }
end

-- what it costs: money, and each currency or item, with its icon
local function Cost(i, item)
    local parts = {}
    if item.price > 0 then table.insert(parts, Money(item.price)) end
    if item.extended and GetMerchantItemCostInfo then
        for j = 1, GetMerchantItemCostInfo(i) or 0 do
            local icon, value = GetMerchantItemCostItem(i, j)
            if icon and value then table.insert(parts, format("%d |T%s:14:14|t", value, icon)) end
        end
    end
    return table.concat(parts, " ")
end

local function Buy(i, count)
    BuyMerchantItem(i, count)
    pending = nil
    ns.npc.Update("merchant")
end

-- ask first: n of it, from the foot
local function Ask(i, item, count)
    local most = GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or item.stack
    pending = { index = i, name = item.name, count = math.max(1, math.min(count, most)), most = most,
        stack = item.stack, price = item.price, extended = item.extended }
    ns.npc.Update("merchant")
end

local function Click(i, item, link)
    return function(button)
        if button == "RightButton" then return end
        -- Shift buys a stack, so it links only while a chat box is open
        if IsModifiedClick("CHATLINK") and link and ns.ChatOpen() then
            ns.LinkInChat(link)
        elseif IsModifiedClick("DRESSUP") and link and DressUpItemLink then
            DressUpItemLink(link)
        elseif IsShiftKeyDown() then
            -- asked already: this second Shift-click is the Buy
            if pending and pending.index == i then Buy(i, pending.count) return end
            Ask(i, item, GetMerchantItemMaxStack and GetMerchantItemMaxStack(i) or item.stack)
        elseif item.extended or item.price >= HIGH then
            Ask(i, item, item.stack)
        else
            Buy(i, item.stack)
        end
    end
end

local function Merchant(out)
    local n = GetMerchantNumItems() or 0
    for i = 1, n do
        local item = Item(i)
        if item and Kept(item.usable, item.price) then
            local link = GetMerchantItemLink and GetMerchantItemLink(i)
            local label = item.name
            if item.stack > 1 then label = format("%s  x%d", label, item.stack) end
            if item.available and item.available >= 0 then label = format("%s  (%d)", label, item.available) end
            table.insert(out, { "row", label = label, icon = item.icon, value = Cost(i, item), price = item.price,
                color = item.usable == false and RED or Quality(link),
                click = Click(i, item, link),
                enter = function(row)
                    ns.window.Outside(row)
                    GameTooltip:SetMerchantItem(i)
                    GameTooltip:Show()
                end })
        end
    end
    if n == 0 then table.insert(out, { "text", Tr["Nothing for sale."], ns.colors.dim }) end
end

local function Buyback(out)
    local n = GetNumBuybackItems and GetNumBuybackItems() or 0
    for i = 1, n do
        local name, icon, price, quantity, _, usable = GetBuybackItemInfo(i)
        if name and Kept(usable, price) then
            local label = (quantity or 1) > 1 and format("%s  x%d", name, quantity) or name
            table.insert(out, { "row", label = label, icon = icon, value = Money(price or 0), price = price or 0,
                color = usable == false and RED or Quality(GetBuybackItemLink and GetBuybackItemLink(i)),
                click = function(button)
                    if button == "RightButton" then return end
                    if ns.Linking() then
                        ns.LinkInChat(GetBuybackItemLink and GetBuybackItemLink(i))
                    else
                        BuybackItem(i)
                    end
                end,
                enter = function(row)
                    ns.window.Outside(row)
                    GameTooltip:SetBuybackItem(i)
                    GameTooltip:Show()
                end })
        end
    end
    if n == 0 then table.insert(out, { "text", Tr["Nothing sold here yet."], ns.colors.dim }) end
end

-- ------------------------------------------------------------ to sell
-- Everything in your bags the vendor buys and you have not locked: { bag,
-- slot, info, name, value (the whole stack's) }, in the bags' order. With
-- `locked`, the locked ones alone.
local function Sellable(locked)
    local C, out = C_Container, {}
    if not C or not C.GetContainerItemInfo then return out end
    local info = C_Item and C_Item.GetItemInfo or GetItemInfo
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C.GetContainerNumSlots(bag) or 0 do
            local item = C.GetContainerItemInfo(bag, slot)
            if item and not item.hasNoValue and ns.locks.Is(item.itemID) == (locked or false) then
                local name, _, _, _, _, _, _, _, _, _, price = info(item.itemID)
                if price and price > 0 then
                    table.insert(out, { bag = bag, slot = slot, info = item, name = item.itemName or name or WAIT,
                        value = price * (item.stackCount or 1) })
                end
            end
        end
    end
    return out
end

-- one sold, as a right click in the bags would; never in combat, and never
-- once the vendor has gone (the same call would then use the item)
local function Sell(s)
    if InCombatLockdown() or not (MerchantFrame and MerchantFrame:IsShown()) then return end
    C_Container.UseContainerItem(s.bag, s.slot)
end

local function SellList(out)
    local list = Sellable()
    table.sort(list, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.name < b.name
    end)
    for _, s in ipairs(list) do
        local n, link = s.info.stackCount or 1, s.info.hyperlink
        local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[s.info.quality or 1]
        table.insert(out, { "row", label = n > 1 and format("%s  x%d", s.name, n) or s.name, icon = s.info.iconFileID,
            value = Money(s.value), price = s.value, color = c and { c.r, c.g, c.b },
            click = function(button)
                if button == "RightButton" then return end
                if ns.Linking() and link then
                    ns.LinkInChat(link)
                elseif IsModifiedClick("DRESSUP") and link and DressUpItemLink then
                    DressUpItemLink(link)
                else
                    Sell(s)
                end
            end,
            enter = function(row)
                ns.window.Outside(row)
                GameTooltip:SetBagItem(s.bag, s.slot)
                GameTooltip:Show()
            end })
    end
    if #list == 0 then table.insert(out, { "text", Tr["Nothing in your bags to sell."], ns.colors.dim }) end
end

local function Blocks()
    local function To(key)
        return function()
            tab = key
            if key ~= "merchant" then pending = nil end
            ns.npc.Update("merchant")
        end
    end
    local out = { { "tabs",
        { label = Tr["Merchant"], selected = tab == "merchant", click = To("merchant") },
        { label = Tr["Sell"], selected = tab == "sell", click = To("sell") },
        { label = Tr["Buyback"], selected = tab == "buyback", click = To("buyback") } },
        -- ("a search bar is needed") over every tab
        { "search", hint = Tr["Search the items"], sorts = SORTS, sort = ns.db.merchantSort or "vendor",
            Sort = function(v) ns.SetOption("merchantSort", v) end,
            filters = FILTERS, reverse = ns.db.merchantReverse } }
    if tab == "buyback" then Buyback(out) elseif tab == "sell" then SellList(out) else Merchant(out) end
    return out
end

-- -------------------------------------------------------------- junk
-- Your grey items that sell: how many, and for how much.
local function Junk(locked)
    local count, value, slots = 0, 0, {}
    for _, s in ipairs(Sellable(locked)) do
        if s.info.quality == 0 then
            count = count + 1
            value = value + s.value
            table.insert(slots, { s.bag, s.slot })
        end
    end
    return count, value, slots
end

local function SellJunk()
    -- the game's own sells every grey, so not while one is locked
    if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems and Junk(true) == 0 then
        C_MerchantFrame.SellAllJunkItems()
        return
    end
    -- a client without it: each, as a right click would, and never in combat
    if InCombatLockdown() then return end
    local _, _, slots = Junk()
    for _, s in ipairs(slots) do C_Container.UseContainerItem(s[1], s[2]) end
end

local function Update() ns.npc.Update("merchant") end

ns.SellJunk = SellJunk                  -- (Blizzard tweaks' Sell junk, tweaks.lua)

-- Auto repair (Alt+right-click Repair): everything mended as a repair vendor
-- opens, when you can pay for it. tweaks.lua's since 2026-12-14 (with the
-- guild's bank first, a tweak of its own): run there as any vendor opens
local function AutoRepair()
    if ns.tweaks then ns.tweaks.Repair() end
end

-- ------------------------------------------------------------ the foot
-- how many of a cost you have: a currency's quantity, an item's count in
-- the bags, by its link; without one, a currency of that name in the game's
-- list; nil when none of them says
local function Held(link, name)
    if type(link) == "string" then
        local id = link:match("currency:(%d+)")
        local CI = C_CurrencyInfo
        if id and CI and CI.GetCurrencyInfo then
            local info = CI.GetCurrencyInfo(tonumber(id))
            return info and info.quantity
        end
        if link:find("item:", 1, true) and GetItemCount then return GetItemCount(link) end
    end
    local CI = C_CurrencyInfo
    if name and CI and CI.GetCurrencyListSize and CI.GetCurrencyListInfo then
        for i = 1, CI.GetCurrencyListSize() or 0 do
            local c = CI.GetCurrencyListInfo(i)
            if c and not c.isHeader and c.name == name then return c.quantity or 0 end
        end
    end
end

-- each currency or item the vendor's wares cost besides money, once:
-- { icon, name, have }; and whether any ware costs money
local function Costs()
    local out, seen, money = {}, {}, false
    if not (GetMerchantItemCostInfo and GetMerchantItemCostItem and GetMerchantNumItems) then return out, true end
    for i = 1, GetMerchantNumItems() or 0 do
        local ware = Item(i)
        if ware and ware.price > 0 then money = true end
        for j = 1, GetMerchantItemCostInfo(i) or 0 do
            local icon, _, link, name = GetMerchantItemCostItem(i, j)
            local key = link or name or icon
            if icon and key and not seen[key] then
                seen[key] = true
                table.insert(out, { icon = icon, name = name, have = Held(link, name) })
            end
        end
    end
    return out, money
end

local function Count(n)
    return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
end

-- the foot's words: your money, then each other currency this vendor takes
-- (one the game says nothing of how many you have is left out). A vendor
-- whose wares cost only another currency (Merchant's Favor) shows that one
-- alone: the money only where a ware costs it or the vendor repairs.
local function Purse(costs, money)
    local parts = {}
    for _, c in ipairs(costs) do
        if c.have then table.insert(parts, format("%s |T%s:14:14|t", Count(c.have), c.icon)) end
    end
    if money or #parts == 0 or (CanMerchantRepair and CanMerchantRepair()) then
        table.insert(parts, 1, Money(GetMoney and GetMoney() or 0))
    end
    return table.concat(parts, "   ")
end

-- the tooltip over them: your money and every currency you have more than
-- none of (the game's list, under its headings as they stand), then any
-- item the vendor takes as one
local function Purses(costs)
    local spec = { title = Tr["Currencies"], color = ns.gold.light,
        { "row", Tr["Money"], Money(GetMoney and GetMoney() or 0) } }
    local CI, listed = C_CurrencyInfo, {}
    if CI and CI.GetCurrencyListSize and CI.GetCurrencyListInfo then
        for i = 1, CI.GetCurrencyListSize() or 0 do
            local c = CI.GetCurrencyListInfo(i)
            if c and not c.isHeader and c.name and (c.quantity or 0) > 0 then
                listed[c.name] = true
                local icon = c.iconFileID and format("|T%s:14:14|t ", c.iconFileID) or ""
                table.insert(spec, { "row", icon .. c.name, Count(c.quantity) })
            end
        end
    end
    for _, c in ipairs(costs) do
        if c.name and not listed[c.name] and (c.have or 0) > 0 then
            table.insert(spec, { "row", format("|T%s:14:14|t %s", c.icon, c.name), Count(c.have) })
        end
    end
    if #spec == 1 then table.insert(spec, { "hint", Tr["No other currencies."] }) end
    return spec
end

local function Foot()
    local close = { label = Tr["Goodbye"], click = function() CloseMerchant() end }
    if pending then
        local p = pending
        local cost = p.price > 0 and Money(math.ceil(p.price * p.count / p.stack)) or ""
        local ask = cost ~= "" and format(Tr["Buy %d %s for %s?"], p.count, p.name, cost)
            or format(Tr["Buy %d %s?"], p.count, p.name)
        if p.extended then ask = format(Tr["Buy %d %s (it costs more than money)?"], p.count, p.name) end
        local function By(d)
            return function()
                p.count = math.max(1, math.min(p.most, p.count + d))
                ns.npc.Update("merchant")
            end
        end
        return { left = ask,
            { label = "-", click = By(-1), enabled = p.count > 1 },
            { label = "+", click = By(1), enabled = p.count < p.most },
            { label = Tr["Buy"], primary = true, click = function() Buy(p.index, p.count) end,
                tip = Tr["Or Shift-click the item again."] },
            { label = Tr["Cancel"], click = function()
                pending = nil
                ns.npc.Update("merchant")
            end } }
    end
    local costs, money = Costs()
    local foot = { left = Purse(costs, money), leftTip = function() return Purses(Costs()) end }
    if CanMerchantRepair and CanMerchantRepair() then
        local cost, can = GetRepairAllCost()
        local broken = can and cost and cost > 0
        if CanGuildBankRepair and CanGuildBankRepair() then
            table.insert(foot, { label = Tr["Guild"], click = function() RepairAllItems(true) end, enabled = broken,
                tip = broken and format(Tr["Repair everything from the guild bank: %s."], Money(cost))
                    or Tr["Nothing to repair."] })
        end
        -- Alt+right-click: repair on opening every repair vendor from now on, or
        -- no longer; blue while it is on
        local auto = ns.db.merchantAutoRepair and true or false
        table.insert(foot, 1, { label = Tr["Repair"], click = function() RepairAllItems() end,
            enabled = broken and (GetMoney() >= cost), active = auto,
            alt = function()
                ns.SetOption("merchantAutoRepair", not ns.db.merchantAutoRepair)
                AutoRepair()        -- (on: this vendor's repair too)
                Update()
            end,
            tip = (broken and format(Tr["Repair everything: %s."], Money(cost)) or Tr["Nothing to repair."]) .. "\n"
                .. (auto and Tr["Repairing on its own at every repair vendor. Alt+right-click: stop."]
                    or Tr["Alt+right-click: repair on its own at every repair vendor."]) })
    end
    local count, value = Junk()
    table.insert(foot, { label = Tr["Sell junk"], click = SellJunk, enabled = count > 0,
        tip = count > 0 and ns.Plural(count, format(Tr["Sells your %d grey |4item:items; for %s."], count,
            Money(value)))
            or Tr["No grey items to sell."] })
    table.insert(foot, close)
    return foot
end

ns.npc.Page{
    key = "merchant", frame = "MerchantFrame", price = Tr["Price"], column = Tr["Item"],
    Blocks = Blocks, Foot = Foot, Close = function() CloseMerchant() end,
    Start = function()
        ns.On("MERCHANT_SHOW", function()
            tab, pending = "merchant", nil
            ns.npc.Show("merchant")
        end)
        ns.On("MERCHANT_CLOSED", function()
            pending = nil
            ns.npc.Sync()
        end)
        for _, e in ipairs({ "MERCHANT_UPDATE", "MERCHANT_FILTER_ITEM_UPDATE", "UPDATE_INVENTORY_DURABILITY",
            "PLAYER_MONEY", "BAG_UPDATE_DELAYED", "GET_ITEM_INFO_RECEIVED" }) do
            ns.On(e, Update)
        end
        ns.locks.Watch(function() if MerchantFrame and MerchantFrame:IsShown() then Update() end end)
    end,
}
