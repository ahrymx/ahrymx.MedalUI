-- Item slots laid out in a frame, for the bags window (inventory/bags.lua)
-- and the bank's (inventory/bank.lua): each container's slots Blizzard's own
-- buttons (ContainerFrameItemButtonTemplate) in a holder frame whose ID is
-- the container, as Blizzard's bags hold them, so using, moving, splitting,
-- tooltips and the new-item glow are the client's.
--
--   local set = ns.Slots{ prefix (the frames' names), body, Bags() -> the
--                         containers in order, Columns() -> slots across,
--                         View() -> "grid" | "bags" | "groups",
--                         Apart(bag) -> true: a container on rows of its
--                         own in the grid, and free slots of its own kind in
--                         the groups (the reagent bag; a string names the
--                         kind, so two such containers count apart), Name(bag),
--                         and two, optional: Size(bag) -> the slots shown
--                         (the container's, when left out), All() -> every
--                         container whose slots are made, shown or not
--                         (Bags(), when left out) }
--   set.Refresh() -> width, height (the body sized to them)
--   set.Make()    every container's slots made, out of combat only
--
-- A slot is never made in combat: a ContainerFrameItemButtonTemplate button
-- created in combat runs its clicks tainted until /reload, and using an
-- item (UseContainerItem) is then forbidden. So the slots are made ahead
-- (Make, at login and as the bags change), and one still missing in combat
-- is left out until it ends.
--
-- A locked item (inventory/locks.lua) wears a padlock in the bottom left;
-- Alt+right-click locks or unlocks it, and Alt+click (left) looks it up in
-- F1 Forever, when it is loaded (2026-12-06, the user's: "make alt-
-- rightclick the keybind to lock inventory items ... alt-leftclick should
-- work on items for f1-forever"). The click is hooked, never replaced: the
-- template's own OnClick runs first and does nothing with Alt.
--
-- At a vendor the template's right click sells, and it cannot be stopped
-- without tainting it. So while a vendor is open a guard of our own covers
-- each locked slot and takes its clicks: a left click or a drag picks the
-- item up or puts the held one down (PickupContainerItem, as the template
-- would), Shift+click links it, Alt+right-click unlocks it, Alt+click looks
-- it up in F1 Forever, and a right click only says why nothing happened.
--
-- The views:
--   grid    every slot in order, a container Apart on rows of its own
--   bags    each container on rows of its own, under its name
--   groups  the items in fixed groups: New, Equipment, Consumables, Quest
--           items, Trade goods, Other, Junk, and one slot per kind for the
--           free ones, with how many there are
local _, ns = ...
local Tr = ns.L

local Container = C_Container
-- (2026-12-04, the user's pick "C2b", inventory/iron.lua) each slot in bar
-- 1's socket, GAP clear between them. (Then their pick "D2" of
-- /workspace/bags-axis-sheet.png: "more compact... the categories moved onto
-- the left side like a y-axis label on a graph") no heading rows: each group
-- (or bag) named down an axis AXIS wide at the left of its rows, its glyph
-- (a bag's own icon) in a socket, its count under it, its colour's line down
-- its rows; SEP more between two groups, an engraved rule in it.
-- (Polished, 2026-12-04) each mark's socket in line with the slots' at the
-- top and the body's edge, as the last slot's is at the other edge; its
-- colour's line GAP short of the slots.
-- (2026-12-04, the user's pick "C, improved. Larger glyphs" of
-- /workspace/bags-marks-sheet.png: "numbers should be under the glyphs and
-- seated in the same slot") a mark is one cutout a row tall, WELL wide,
-- split by a groove FLOOR down: the glyph above on a floor washed in the
-- group's colour, the count below on the dark; the colour's line beside it.
local SLOT, GAP, AXIS, SEP = 37, 5, 38, 6
local WELL, FLOOR, MARK = 28, 21, 19            -- the cutout's width, the groove's depth, the glyph
local GOLD = ns.gold.light
local I = ns.iron
-- each group's colour, on its plate's stripe and in its name
local HUES = {
    new = { 0.95, 0.85, 0.45 }, equipment = { 0.43, 0.63, 0.86 }, consumable = { 0.84, 0.37, 0.31 },
    quest = { 0.88, 0.71, 0.31 }, trade = { 0.47, 0.75, 0.43 }, other = { 0.69, 0.57, 0.88 },
    junk = { 0.59, 0.55, 0.49 }, free = { 0.55, 0.51, 0.45 }, bag = { 0.77, 0.65, 0.34 },
}
local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
-- each group's glyph (media/strips) on its axis
local GLYPHS = { new = "plus", equipment = "character", consumable = "misc", quest = "quests",
    trade = "profession", other = "collections", junk = "store", free = "view-grid" }

-- The groups, in order, and what goes in each (the first that fits).
local GROUPS = {
    { key = "new", name = Tr["New"] },
    { key = "equipment", name = Tr["Equipment"] },
    { key = "consumable", name = Tr["Consumables"] },
    { key = "quest", name = Tr["Quest items"] },
    { key = "trade", name = Tr["Trade goods"] },
    { key = "other", name = Tr["Other"] },
    { key = "junk", name = Tr["Junk"] },
    { key = "free", name = Tr["Free slots"] },
}
local CLASS = { [2] = "equipment", [4] = "equipment", [0] = "consumable", [12] = "quest",
    [3] = "trade", [5] = "trade", [7] = "trade", [8] = "trade", [9] = "trade", [19] = "trade" }

-- An item's group by itself, where no bag says more (an alt's items,
-- professions/alts.lua): junk by its quality, the rest by its class.
function ns.ItemGroup(itemID, quality)
    if quality == 0 then return "junk" end
    local class = C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(itemID))
    return CLASS[class] or "other"
end

-- (2026-11-24, the user's) the items in New stay there until the bags close
-- (bags.lua's Seen): the game's own slot clears an item's new mark as the
-- pointer passes over it (ContainerFrameItemButtonMixin:OnEnter), and the
-- next drawing sent it to its group. Kept by bag and slot, with the item.
local held = {}
function ns.NewItemsSeen()
    for key in pairs(held) do held[key] = nil end
end

-- What group an item goes in.
local function Group(info, bag, slot)
    local key = bag .. ":" .. slot
    if C_NewItems and C_NewItems.IsNewItem(bag, slot) then
        held[key] = info.itemID
        return "new"
    end
    if held[key] == info.itemID then return "new" end
    local quest = Container.GetContainerItemQuestInfo and Container.GetContainerItemQuestInfo(bag, slot)
    if info.quality ~= 0 and quest and quest.isQuestItem then return "quest" end
    return ns.ItemGroup(info.itemID, info.quality)
end

local function Level(b, info, bag, slot)
    local class = info and C_Item and C_Item.GetItemInfoInstant and select(6, C_Item.GetItemInfoInstant(info.itemID))
    if not ns.db.bagsItemLevel or (class ~= 2 and class ~= 4) or not C_Item.GetCurrentItemLevel then
        b.itemLevel:SetText("")
        return
    end
    b.itemLevel:SetText(C_Item.GetCurrentItemLevel(ItemLocation:CreateFromBagAndSlot(bag, slot)) or "")
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality or 1]
    if c then b.itemLevel:SetTextColor(c.r, c.g, c.b) end
end

-- A slot's padlock, and its guard while a vendor is open
local function Locked(b)
    local locked = ns.locks.Is(b.itemID)
    b.lock:SetShown(locked)
    b.guard:SetShown(locked and ns.locks.vendor or false)
end

-- A slot as Blizzard's bags draw it (ContainerFrameMixin:UpdateItems), each
-- step only where the client has it.
local function Fill(b, bag, slot, info)
    local texture = info and info.iconFileID
    if ClearItemButtonOverlay then ClearItemButtonOverlay(b) end
    if b.SetHasItem then b:SetHasItem(texture) end
    if b.SetItemButtonTexture then b:SetItemButtonTexture(texture) end
    -- (2026-12-04) empty, the template draws its empty slot's picture into
    -- the icon (emptyBackgroundAtlas: Classic's winged backpack); the socket
    -- is the empty slot here, so the icon goes (its keys left alone: a
    -- template's field written by an addon is tainted)
    local icon = b.icon or _G[b:GetName() .. "IconTexture"]
    if icon and not texture then icon:Hide() end
    if SetItemButtonQuality then SetItemButtonQuality(b, info and info.quality, info and info.hyperlink, false,
        info and info.isBound) end
    -- uncommon and better glow in their quality's colour, under the icon
    local c = info and (info.quality or 0) >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[info.quality]
    if c then b.glow:SetVertexColor(c.r, c.g, c.b, 0.55) end
    b.glow:SetShown(c and true or false)
    if SetItemButtonCount then SetItemButtonCount(b, info and info.stackCount) end
    if SetItemButtonDesaturated then SetItemButtonDesaturated(b, info and info.isLocked) end
    local quest = Container.GetContainerItemQuestInfo and Container.GetContainerItemQuestInfo(bag, slot)
    if b.UpdateQuestItem and quest then b:UpdateQuestItem(quest.isQuestItem, quest.questID, quest.isActive) end
    if b.UpdateNewItem then b:UpdateNewItem(info and info.quality) end
    if b.UpdateJunkItem then b:UpdateJunkItem(info and info.quality, info and info.hasNoValue) end
    if b.UpdateItemContextMatching then b:UpdateItemContextMatching() end
    if b.UpdateCooldown then b:UpdateCooldown(texture) end
    if b.SetReadable then b:SetReadable(info and info.isReadable) end
    if b.SetMatchesSearch then b:SetMatchesSearch(not (info and info.isFiltered)) end
    if b.CheckUpdateTooltip then b:CheckUpdateTooltip(GameTooltip:GetOwner()) end
    Level(b, info, bag, slot)
    b.spare:SetText("")
    b.itemID = info and info.itemID
    Locked(b)
end

-- every slot made, of every set, for the padlocks to follow a lock
local all = {}
ns.locks.Watch(function()
    for _, b in ipairs(all) do Locked(b) end
end)

-- Alt alone, nothing held: a right click turns the item's lock over, a
-- left one looks it up in F1 Forever (its own key's lookup, which reads
-- the item from the tooltip the slot shows: quests/f1comments.lua)
local function Lock(b, button)
    if not IsAltKeyDown() or IsShiftKeyDown() or IsControlKeyDown() or CursorHasItem() then return end
    if button == "RightButton" then
        if b.itemID then ns.locks.Toggle(b.itemID) end
        return true
    end
    if button == "LeftButton" and b.itemID and ns.F1Lookup then
        return ns.F1Lookup() or nil
    end
end

local function Where(b) return b:GetParent():GetID(), b:GetID() end

-- Shift-click on a slot with no chat box open: the game's template drops the
-- link, and splits a stack instead. A single item has nothing to split, so
-- the chat opens with its link; a stack keeps its split.
local function LinkOne(b, button)
    if not ns.Linking(button) or ns.ChatOpen() or CursorHasItem() then return end
    local bag, slot = Where(b)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or (info.stackCount or 1) > 1 then return end
    ns.LinkInChat(info.hyperlink or C_Container.GetContainerItemLink(bag, slot))
end

local function Guard(b)
    local g = CreateFrame("Button", nil, b)
    g:SetAllPoints()
    g:SetFrameLevel(b:GetFrameLevel() + 6)
    g:RegisterForClicks("AnyUp")
    g:RegisterForDrag("LeftButton")
    g:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    g:SetScript("OnClick", function(_, button)
        if Lock(b, button) then return end
        local bag, slot = Where(b)
        if button == "RightButton" then
            local info = C_Container.GetContainerItemInfo(bag, slot)
            ns.locks.Say(format(Tr["%s is locked and is not sold. Alt+right-click it to unlock it."],
                info and info.itemName or Tr["That item"]))
        elseif ns.ItemClick(C_Container.GetContainerItemLink(bag, slot)) then
            return
        else
            C_Container.PickupContainerItem(bag, slot)
        end
    end)
    local function Pick() C_Container.PickupContainerItem(Where(b)) end
    g:SetScript("OnDragStart", Pick)
    g:SetScript("OnReceiveDrag", Pick)
    g:SetScript("OnEnter", function(self)
        ns.window.Outside(self)
        GameTooltip:SetBagItem(Where(b))
        GameTooltip:Show()
    end)
    g:SetScript("OnLeave", function() GameTooltip:Hide() end)
    g:Hide()
    return g
end

-- The game's own padlock (quest sharing's), greyed and tinted blue; a copy
-- added over it lifts it, since a tint only ever darkens. In a frame of its
-- own, above the slot's border and cooldown, shown and hidden as one.
local BLUE = { 0.45, 0.75, 1 }
-- (also the quest items' rows and slots that cannot be used until combat
-- ends, strips/zone.lua and strips/zonecontrols.lua: ns.Padlock(b, size))
local function Padlock(b, size)
    local f = CreateFrame("Frame", nil, b)
    f:SetSize(size or 28, size or 28)
    f:SetPoint("BOTTOMLEFT", 0, 0)
    f:SetFrameLevel(b:GetFrameLevel() + 5)
    for _, blend in ipairs({ "BLEND", "ADD" }) do
        local t = f:CreateTexture(nil, "OVERLAY")
        t:SetAllPoints()
        t:SetAtlas("QuestSharing-Padlock")
        t:SetDesaturated(true)
        t:SetVertexColor(BLUE[1], BLUE[2], BLUE[3])
        t:SetBlendMode(blend)
        f[blend] = t
    end
    f:Hide()
    return f
end
ns.Padlock = Padlock

function ns.Slots(spec)
    local set = { holders = {}, slots = {}, headings = {} }
    local body, holders, slots, headings = spec.body, set.holders, set.slots, set.headings

    local function Holder(bag)
        if not holders[bag] then
            local h = CreateFrame("Frame", spec.prefix .. "Bag" .. bag, body)
            h:SetID(bag)
            h:SetAllPoints(body)
            holders[bag] = h
            slots[bag] = {}
        end
        return holders[bag]
    end

    local function Slot(bag, slot)
        Holder(bag)
        local b = slots[bag][slot]
        if b then return b end
        b = CreateFrame("ItemButton", spec.prefix .. "Item" .. bag .. "_" .. slot, holders[bag],
            "ContainerFrameItemButtonTemplate")
        b:SetID(slot)
        b:SetSize(SLOT, SLOT)
        -- the template's own slot art put away (its border, its empty
        -- slot's picture): the socket is the slot now
        local normal = b.GetNormalTexture and b:GetNormalTexture()
        if normal then normal:SetAlpha(0) end
        for _, t in ipairs({ b:GetRegions() }) do
            if t.GetDrawLayer and t:GetObjectType() == "Texture" and t:GetDrawLayer() == "BACKGROUND" then
                t:SetAlpha(0)
            end
        end
        if b.ItemSlotBackground then b.ItemSlotBackground:SetAlpha(0) end
        b.socket = I.Socket(b, b)
        b.glow = b:CreateTexture(nil, "BACKGROUND", nil, -6)
        b.glow:SetTexture(GLOW)
        b.glow:SetBlendMode("ADD")
        b.glow:SetSize(SLOT * 1.75, SLOT * 1.75)
        b.glow:SetPoint("CENTER")
        b.glow:Hide()
        b.itemLevel = ns.PlainText(b, 10)
        b.itemLevel:SetPoint("TOPLEFT", 2, -2)
        b.spare = ns.PlainText(b, 12)       -- on the free slot: how many there are
        b.spare:SetPoint("CENTER")
        b.spare:SetTextColor(unpack(ns.colors.dim))
        b.lock = Padlock(b)
        b.guard = Guard(b)
        b:HookScript("OnClick", Lock)
        b:HookScript("OnClick", LinkOne)
        table.insert(all, b)
        slots[bag][slot] = b
        return b
    end

    -- -------------------------------------------------------- the layout
    local columns, left = nil, 0        -- left: the axis's room, in the views with one
    local function Place(b, i, top)
        local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", body, "TOPLEFT", left + col * (SLOT + GAP), -(top + row * (SLOT + GAP)))
        b:Show()
    end

    local function Rows(n) return math.ceil(n / columns) end

    -- the engraved rules between two groups
    local rules = {}
    local function Rule(i, top)
        local t = rules[i]
        if not t then
            t = I.Rule(body)
            rules[i] = t
        end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", body, "TOPLEFT", 4, -(top - (GAP + SEP) / 2 - 1))
        t:SetPoint("TOPRIGHT", body, "TOPRIGHT", -4, -(top - (GAP + SEP) / 2 - 1))
        t:Show()
    end

    -- a group's (or a bag's) mark on the axis, its rows tall: its glyph in a
    -- socket (a bag's own icon in colour), its count under it, its colour's
    -- line down its rows; its name in its tooltip (and .label, unshown)
    local function Heading(i, text, top, rows, hue, count, glyph, icon)
        local h = headings[i]
        if not h then
            h = CreateFrame("Frame", nil, body)
            h:SetWidth(AXIS - GAP)
            h.well = CreateFrame("Frame", nil, h)
            h.well:SetSize(WELL, SLOT)
            h.well:SetPoint("TOPLEFT", 0, 0)
            h.socket = I.Well(h.well, h.well)
            -- the upper floor washed in the colour, strongest at its top
            h.wash = h.well:CreateTexture(nil, "BACKGROUND", nil, 2)
            h.wash:SetPoint("TOPLEFT", 1, -1)
            h.wash:SetPoint("BOTTOMRIGHT", h.well, "TOPRIGHT", -1, -FLOOR)
            -- the groove: a dark line, a faint lit one under it
            for j, c in ipairs({ { 0.02, 0.02, 0.02, 0.9 }, { 0.9, 0.86, 0.78, 0.14 } }) do
                local t = h.well:CreateTexture(nil, "BORDER")
                t:SetHeight(1)
                t:SetPoint("TOPLEFT", 2, -(FLOOR + j - 1))
                t:SetPoint("TOPRIGHT", -2, -(FLOOR + j - 1))
                t:SetColorTexture(c[1], c[2], c[3], c[4])
            end
            h.glyph = h.well:CreateTexture(nil, "ARTWORK")
            h.glyph:SetPoint("CENTER", h.well, "TOP", 0, -(FLOOR + 1) / 2)
            h.box = CreateFrame("Frame", nil, h.well)
            h.box:SetPoint("TOPLEFT", 0, -(FLOOR + 1))
            h.box:SetPoint("BOTTOMRIGHT")
            h.count = I.Engrave(ns.PlainText(h.box, 11))
            h.count:SetPoint("CENTER", 0, 0.5)
            h.count:SetTextColor(0.8, 0.77, 0.67)
            h.stripe = h:CreateTexture(nil, "ARTWORK")
            h.stripe:SetWidth(2)
            h.stripe:SetPoint("TOPRIGHT", 0, -1)
            h.stripe:SetPoint("BOTTOMRIGHT", 0, 1)
            h.label = ns.Text(h, 11)
            h.label:Hide()
            h:EnableMouse(true)
            h:SetScript("OnEnter", function(self)
                ns.Tip(self, ns.window.OutsideTop, { title = self.label:GetText(),
                    self.count:GetText() ~= "" and { "body", self.count:GetText() } or nil })
            end)
            h:SetScript("OnLeave", function() GameTooltip:Hide() end)
            headings[i] = h
        end
        hue = hue or HUES.bag
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -top)
        h:SetHeight(rows * (SLOT + GAP) - GAP)
        h.stripe:SetColorTexture(hue[1], hue[2], hue[3], 0.8)
        if h.wash.SetGradient and CreateColor then
            h.wash:SetColorTexture(1, 1, 1, 1)
            h.wash:SetGradient("VERTICAL", CreateColor(hue[1], hue[2], hue[3], 0.12),
                CreateColor(hue[1], hue[2], hue[3], 0.32))
        else
            h.wash:SetColorTexture(hue[1], hue[2], hue[3], 0.2)
        end
        if icon then
            h.glyph:SetTexture(icon)
            h.glyph:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            h.glyph:SetVertexColor(1, 1, 1, 1)
            h.glyph:SetSize(FLOOR - 4, FLOOR - 4)
        else
            h.glyph:SetTexture(ns.media .. "strips\\" .. (glyph or "view-bags"))
            h.glyph:SetTexCoord(0, 1, 0, 1)
            -- the hue lifted toward cream, to stand off its wash
            h.glyph:SetVertexColor(hue[1] * 0.65 + 0.35, hue[2] * 0.65 + 0.33, hue[3] * 0.65 + 0.3, 1)
            h.glyph:SetSize(MARK, MARK)
        end
        h.label:SetText(text)
        h.count:SetText(count and tostring(count) or "")
        h.box:SetShown(count ~= nil)
        h:Show()
    end

    local function Apart(bag) return spec.Apart and spec.Apart(bag) or false end
    local function Size(bag) return spec.Size and spec.Size(bag) or Container.GetContainerNumSlots(bag) end

    -- Every slot of every container in order, one Apart on rows of its own.
    local function Grid(list)
        local top, i = 0, 0
        for _, bag in ipairs(spec.Bags()) do
            if Apart(bag) and i > 0 then
                top = top + Rows(i) * (SLOT + GAP) + GAP * 2
                i = 0
            end
            for _, s in ipairs(list[bag]) do
                i = i + 1
                Place(s.button, i, top)
            end
        end
        return top + Rows(i) * (SLOT + GAP) - GAP
    end

    -- Each container on rows of its own, its name over it.
    local function ByBag(list)
        local top, n = 0, 0
        for _, bag in ipairs(spec.Bags()) do
            local items = list[bag]
            if #items > 0 then
                n = n + 1
                if n > 1 then Rule(n - 1, top) end
                local used = 0
                for _, s in ipairs(items) do if s.info then used = used + 1 end end
                Heading(n, spec.Name(bag), top, Rows(#items), HUES.bag, used .. "/" .. #items, nil,
                    spec.Icon and spec.Icon(bag))
                for i, s in ipairs(items) do Place(s.button, i, top) end
                top = top + Rows(#items) * (SLOT + GAP) + SEP
            end
        end
        return top - GAP - SEP, n
    end

    -- The items in their groups, a heading over each; the free slots as one
    -- slot per kind of container (the rest, one Apart) with how many are free.
    local function Groups(list)
        local into = {}
        for _, g in ipairs(GROUPS) do into[g.key] = {} end
        local firstFree, spare = {}, {}
        for _, bag in ipairs(spec.Bags()) do
            local apart = Apart(bag)
            local kind = apart and (apart == true and "apart" or apart) or "bags"
            for _, s in ipairs(list[bag]) do
                if s.info then
                    table.insert(into[Group(s.info, bag, s.slot)], s.button)
                else
                    spare[kind] = (spare[kind] or 0) + 1
                    if not firstFree[kind] then      -- the rest stay hidden, as Refresh left them
                        firstFree[kind] = s.button
                        table.insert(into.free, s.button)
                    end
                end
            end
        end
        local allFree = 0
        for kind, b in pairs(firstFree) do
            b.spare:SetText(spare[kind])
            allFree = allFree + spare[kind]
        end
        local top, n = 0, 0
        for _, g in ipairs(GROUPS) do
            local items = into[g.key]
            if #items > 0 then
                n = n + 1
                if n > 1 then Rule(n - 1, top) end
                Heading(n, g.name, top, Rows(#items), HUES[g.key], g.key == "free" and allFree or #items,
                    GLYPHS[g.key])
                for i, b in ipairs(items) do Place(b, i, top) end
                top = top + Rows(#items) * (SLOT + GAP) + SEP
            end
        end
        return top - GAP - SEP, n
    end

    function set.Refresh()
        columns = spec.Columns()
        -- every slot read, those past a container's size hidden (a smaller bag swapped in)
        local list = {}
        for bag, row in pairs(slots) do
            for _, b in pairs(row) do b:Hide() end
            list[bag] = {}
        end
        local fight = InCombatLockdown()
        for _, bag in ipairs(spec.Bags()) do
            list[bag] = list[bag] or {}
            for slot = 1, Size(bag) do
                local b = slots[bag] and slots[bag][slot] or not fight and Slot(bag, slot)
                if b then
                    local info = Container.GetContainerItemInfo(bag, slot)
                    Fill(b, bag, slot, info)
                    table.insert(list[bag], { slot = slot, button = b, info = info })
                end
            end
        end
        for _, h in ipairs(headings) do h:Hide() end
        for _, t in ipairs(rules) do t:Hide() end
        local height
        local view = spec.View()
        left = set.Axis()
        if view == "groups" then
            height = Groups(list)
        elseif view == "bags" then
            height = ByBag(list)
        else
            height = Grid(list)
        end
        local width = left + columns * (SLOT + GAP) - GAP
        height = math.max(height, SLOT)
        body:SetSize(width, height)
        return width, height
    end

    function set.Make()
        if InCombatLockdown() then return end
        for _, bag in ipairs((spec.All or spec.Bags)()) do
            for slot = 1, Container.GetContainerNumSlots(bag) do Slot(bag, slot) end
        end
    end

    -- the axis's room at the left, in the views with one
    function set.Axis() return spec.View() == "grid" and 0 or AXIS end

    -- how many slots go across a width (the axis's room taken out)
    function set.Fit(width) return math.max(1, math.floor((width - set.Axis() + GAP) / (SLOT + GAP))) end

    return set
end

ns.slotSize = { slot = SLOT, gap = GAP, axis = AXIS }
