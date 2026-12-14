-- F1 Comments (and F1 Forever, its full edition) show a quest's tip when
-- their key is pressed over the quest: they walk up from the frame under
-- the mouse and know the game's quest frames, among them the tracker's
-- blocks, a frame whose parentBlock's parentModule is QuestObjectiveTracker
-- with the quest's ID in parentBlock.id. Our quest rows, the quest page and
-- the zone panel's quests say so too, so the key works over MedalUI's
-- frames as over the game's. Alt-click on a quest does the same
-- (2026-12-06, the user's: "make the binding for /f1comments alt+leftclick";
-- it was Questie's focus, which Ctrl-click's waypoint now covers).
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
-- (2026-12-13, the user's: "always show the tip glyphs, but if the player
-- is missing the addon ... print a message in chat") without either, the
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
-- the bags or the bank, inventory/slots.lua): its key's button, which reads
-- the item from the game's tooltip the slot shows. False without it.
function ns.F1Lookup()
    if ns.db and ns.db.f1AltItems == false then return false end
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    local help = _G.ForeverDBHelpButton
    if not (loaded and loaded("F1Forever") and help and help.Click) then return false end
    pcall(help.Click, help, "LeftButton")
    return true
end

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
