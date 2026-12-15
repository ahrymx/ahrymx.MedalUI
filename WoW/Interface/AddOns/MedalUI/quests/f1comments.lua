-- F1 Comments (and F1 Forever, its full edition) show a quest's tip when
-- their key is pressed over the quest: they walk up from the frame under
-- the mouse and know the game's quest frames, among them the tracker's
-- blocks, a frame whose parentBlock's parentModule is QuestObjectiveTracker
-- with the quest's ID in parentBlock.id. Our quest rows, the quest page and
-- the zone panel's quests say so too, so the key works over MedalUI's
-- frames as over the game's. Alt-click on a quest does the same
-- ("make the binding for /f1comments alt+leftclick"; it was Questie's focus,
-- which Ctrl-click's waypoint now covers).
--
-- F1 Forever's key finds items and creatures by the game's tooltip and the
-- mouseover, which MedalUI's bags and frames use, so only quests need this.
-- Its item names (F1Forever_ItemNames) are its own search's, loaded on
-- demand: nothing of ours to do.
--
-- The block is a table of ours (none of our frames' fields is borrowed),
-- set only while one of the two is loaded, and taken away when the frame
-- stops showing a quest.
local _, ns = ...
local Tr = ns.L

local function On()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and (loaded("F1Comments") or loaded("F1Forever")) and QuestObjectiveTracker ~= nil
end

-- The quest under the mouse looked up (Alt-click, Q.Click), as the F1
-- addon's own key does it, so it finds the quest by the block above:
--   F1 Forever      its lookup key's button (ForeverDBHelpButton): the
--                   quest's page in its window, tips and chain with it.
--                   With it loaded, F1 Comments stands aside (and makes no
--                   slash command), so it comes first
--   F1 Comments     its slash command: the tip, or, the same quest again,
--                   closed
-- False when neither is loaded.
-- ("always show the tip glyphs, but if the player is missing the addon...
-- print a message in chat") without either, the
-- Alt-click says so in the chat, once a second at most, and counts as
-- answered (it does nothing else)
local said = 0
function ns.QuestTipMissing()
    local now = GetTime and GetTime() or 0
    if now - said < 1 and said > 0 then return end
    said = now
    print("|cffe0b84aMedalUI|r: " .. Tr["Quest tips need the F1 Forever addon (or F1 Comments)."])
end
function ns.QuestTip()
    -- (Extensions > F1 Forever: Alt+click on quests off) not answered: the
    -- click goes on as a plain one
    if ns.db and ns.db.f1AltQuests == false then return false end
    if not On() then
        ns.QuestTipMissing()
        return true
    end
    local help = _G.ForeverDBHelpButton
    if help and help.Click then
        pcall(help.Click, help, "LeftButton")
        return true
    end
    local run = SlashCmdList and SlashCmdList.F1COMMENTS
    if not run then return false end
    pcall(run, "")
    return true
end
ns.QuestTipOn = On

-- F1 Forever's lookup of what is under the mouse (Alt+click on an item in
-- the bags or the bank, inventory/slots.lua, or anywhere an item's tooltip
-- shows, below; on an NPC's unit frame, by the unit "mouseover" the frame
-- makes): its key's button, which reads the item or the creature from the
-- game's tooltip and the mouseover. False without it, or with that kind's
-- lookups off ("units": f1AltUnits, else f1AltItems). One press looks up
-- once: the bags' own click comes after the press below, and is answered
-- without a second lookup.
local looked = 0
function ns.F1Lookup(kind)
    local key = kind == "units" and "f1AltUnits" or "f1AltItems"
    if ns.db and ns.db[key] == false then return false end
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    local help = _G.ForeverDBHelpButton
    if not (loaded and loaded("F1Forever") and help and help.Click) then return false end
    local now = GetTime and GetTime() or 0
    if now - looked < 0.4 then return true end
    looked = now
    pcall(help.Click, help, "LeftButton")
    return true
end

-- an item's tooltip showing for a frame under the pointer (a tooltip left
-- over from before is not)
local function ItemUnder()
    local tip = GameTooltip
    if not (tip and tip:IsShown() and tip.GetItem) then return false end
    local _, link = tip:GetItem()
    if not link then return false end
    local owner = tip.GetOwner and tip:GetOwner()
    return not (owner and owner.IsMouseOver and not owner:IsMouseOver())
end

-- a creature, not a player, under the pointer: in the world (the pointer on
-- the world, over the unit "mouseover"), or on a unit frame, ours or any
-- addon's, by its "unit" attribute (or .unit), on the frame pressed or a
-- few parents up. A secret answer counts as no.
local function Plain(v) return not (issecretvalue and issecretvalue(v)) and v end
local function Npc(unit) return Plain(UnitExists(unit)) and Plain(UnitIsPlayer(unit)) == false end
local function NpcUnder()
    local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
    for _, f in ipairs(foci) do
        if f == WorldFrame then return Npc("mouseover") end
        local walk, depth = f, 0
        while walk and walk ~= UIParent and depth < 4 do
            local unit = walk.GetAttribute and walk:GetAttribute("unit") or walk.unit
            if type(unit) == "string" then return Npc(unit) end
            walk, depth = walk.GetParent and walk:GetParent(), depth + 1
        end
    end
    return false
end

-- the modifiers the NPC lookup's click may take (f1UnitMods): which
-- of Alt, Ctrl and Shift are held, exactly; always one at least, so a plain
-- click (a right one opens the unit's menu) is never taken
local MODS = {
    alt = { true, false, false }, ctrl = { false, true, false }, shift = { false, false, true },
    altctrl = { true, true, false }, altshift = { true, false, true }, ctrlshift = { false, true, true },
}
ns.F1_UNIT_MODS = { "alt", "ctrl", "shift", "altctrl", "altshift", "ctrlshift" }
-- (a key's answer is true or nil on some clients: held or not is compared)
local function Down(down) return down and true or false end
local function Held(mods)
    local m = MODS[mods] or MODS.alt
    return Down(IsAltKeyDown()) == m[1] and Down(IsControlKeyDown()) == m[2] and Down(IsShiftKeyDown()) == m[3]
end

-- Alt+left press over anything showing an item's tooltip (another addon's
-- list, the character window, a link's tooltip): the item looked up; the
-- NPC lookup's click (Alt+Shift+left unless changed) over an NPC in the
-- world or on its unit frame (target, focus, a boss, a pet's): the creature. Nothing else of the
-- press is touched: the frame pressed still gets its click (a unit frame's
-- Alt+click still targets, or casts its binding).
ns.On("GLOBAL_MOUSE_DOWN", function(_, button)
    local db = ns.db
    if not db or (CursorHasItem and CursorHasItem()) then return end
    if button == "LeftButton" and db.f1AltItems ~= false and Held("alt") and ItemUnder() then
        ns.F1Lookup()
    elseif db.f1AltUnits ~= false and button == (db.f1UnitButton or "LeftButton") and Held(db.f1UnitMods)
        and NpcUnder() then
        ns.F1Lookup("units")
    end
end)

-- id: the quest the frame shows, or nil for none
function ns.QuestHover(f, id)
    if not f then return end
    if type(id) ~= "number" or id <= 0 or not On() then
        if f.parentBlock and f.parentBlock.medalui then f.parentBlock = nil end
        return
    end
    local b = f.parentBlock
    if not (b and b.medalui) then
        b = { medalui = true }
        f.parentBlock = b
    end
    b.parentModule, b.id = QuestObjectiveTracker, id
end
