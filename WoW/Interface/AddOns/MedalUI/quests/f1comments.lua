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
-- The block is a table of ours (none of our frames' fields is borrowed),
-- set only while one of the two is loaded, and taken away when the frame
-- stops showing a quest.
local _, ns = ...

local function On()
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
    return loaded and (loaded("F1Comments") or loaded("F1Forever")) and QuestObjectiveTracker ~= nil
end

-- F1 Comments' tip for the quest under the mouse (Alt-click, Q.Click):
-- its own slash command, which finds the quest by the block above, and
-- shows the tip or, the same quest again, closes it. False when neither
-- F1 addon is loaded.
function ns.QuestTip()
    local run = On() and SlashCmdList and SlashCmdList.F1COMMENTS
    if not run then return false end
    pcall(run, "")
    return true
end
ns.QuestTipOn = On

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
