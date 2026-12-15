-- Blizzard tweaks: small changes to the game's own behaviour, each its own
-- switch under Overview > General > Blizzard tweaks (2026-12-14, the user's:
-- "auto repair; spacebar to accept/turnin quests; further camera distance;
-- move blizzard windows with left-click drag").
--
--   merchantAutoRepair  a repair vendor opened repairs everything you wear
--   tweakRepairGuild    ... from the guild's bank first, when it may pay
--   tweakSellJunk       a vendor opened sells every grey item
--   tweakQuestSpace     Space accepts a quest, hands one in, takes its only
--                       reward (a choice of several is still yours); while a
--                       quest's page is open, out of combat, never while typing
--   tweakCameraFar      the camera's farthest distance the game allows
--   tweakDragWindows    the game's windows dragged with the left button,
--                       kept on screen; back where the game puts them each
--                       time one opens
--
-- None writes anything of the game's but its own cvar (the camera's), put
-- back to the game's default when the switch goes off. Override bindings are
-- set and cleared only out of combat.
local _, ns = ...

local T = {}
ns.tweaks = T

local function On(key) return ns.db and ns.db[key] == true end

-- ------------------------------------------------------------ merchants
function T.Repair()
    if not (On("merchantAutoRepair") and CanMerchantRepair and CanMerchantRepair()) then return end
    local cost, can = GetRepairAllCost()
    if not (can and cost and cost > 0) then return end
    -- the guild's first, when it may pay the whole of it
    if On("tweakRepairGuild") and IsInGuild and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
        local left = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
        if left == -1 or (left and left >= cost) then
            RepairAllItems(true)
            return
        end
    end
    if GetMoney() >= cost then RepairAllItems() end
end

ns.On("MERCHANT_SHOW", function()
    T.Repair()
    if On("tweakSellJunk") and ns.SellJunk then ns.SellJunk() end
end)

-- -------------------------------------------------------- quests on Space
-- what Space does now: "accept", "progress", "complete", or nil
local mode
local space = CreateFrame("Button", "MedalUIQuestSpace", UIParent)
space:Hide()
space:SetScript("OnClick", function()
    if mode == "accept" then
        AcceptQuest()
    elseif mode == "progress" then
        if IsQuestCompletable and IsQuestCompletable() then CompleteQuest() end
    elseif mode == "complete" then
        -- a choice of rewards is yours to make
        local n = GetNumQuestChoices and GetNumQuestChoices() or 0
        if n <= 1 then GetQuestReward(n) end
    end
end)
T.space = space

local bound, waiting = false, false
local function Bind()
    if InCombatLockdown() then
        waiting = true
        return
    end
    waiting = false
    local want = mode ~= nil and On("tweakQuestSpace")
    if want == bound then return end
    if want then
        SetOverrideBindingClick(space, true, "SPACE", "MedalUIQuestSpace")
    else
        ClearOverrideBindings(space)
    end
    bound = want
end
function T.SpaceMode() return mode, bound end

local function Set(m)
    mode = m
    Bind()
end
ns.On("QUEST_DETAIL", function() Set("accept") end)
ns.On("QUEST_PROGRESS", function() Set("progress") end)
ns.On("QUEST_COMPLETE", function() Set("complete") end)
for _, e in ipairs({ "QUEST_FINISHED", "QUEST_GREETING", "GOSSIP_SHOW", "GOSSIP_CLOSED" }) do
    ns.On(e, function() Set(nil) end)
end
ns.On("PLAYER_REGEN_ENABLED", function()
    if waiting then Bind() end
end)
ns.OnSetting("tweakQuestSpace", Bind)

-- ------------------------------------------------------------- the camera
local ZOOM = "cameraDistanceMaxZoomFactor"
local FAR = 2.6                         -- the most the game takes
local function Camera()
    if not (GetCVar and SetCVar) then return end
    if On("tweakCameraFar") then
        SetCVar(ZOOM, FAR)
    elseif tonumber(GetCVar(ZOOM)) == FAR then
        -- ours undone: the game's default (a distance of the player's own left alone)
        local d = GetCVarDefault and GetCVarDefault(ZOOM)
        if d then SetCVar(ZOOM, d) end
    end
end
ns.On("PLAYER_LOGIN", Camera)
ns.OnSetting("tweakCameraFar", Camera)

-- ------------------------------------------------------- moving windows
-- the game's windows, by name; those loaded later caught as they load
local WINDOWS = {
    "CharacterFrame", "PlayerSpellsFrame", "SpellBookFrame", "PlayerTalentFrame", "ClassTalentFrame",
    "TalentFrame", "QuestLogFrame", "QuestFrame", "GossipFrame", "FriendsFrame", "PVEFrame",
    "CommunitiesFrame", "GuildFrame", "AchievementFrame", "CollectionsJournal", "EncounterJournal",
    "MerchantFrame", "MailFrame", "OpenMailFrame", "TradeFrame", "TaxiFrame", "BankFrame",
    "ProfessionsFrame", "TradeSkillFrame", "CraftFrame", "ClassTrainerFrame", "AuctionHouseFrame",
    "AuctionFrame", "InspectFrame", "DressUpFrame", "MacroFrame", "AddonList", "ItemSocketingFrame",
    "TabardFrame", "PetStableFrame", "GuildBankFrame", "ItemTextFrame", "LootFrame",
    -- Forever's friends window (its own, in FriendsFrame's place: /mdlui dragtrace, 2026-12-15)
    "SocialUIFrame",
}
local held = {}
-- (2026-12-15) why a window was left alone, for /mdlui dragtrace
local skipped = {}
local function Movable(f)
    if not f or held[f] or not f.SetMovable then return end
    -- one that moves already (or a protected one in combat): left as it is
    if f.GetScript and f:GetScript("OnDragStart") then skipped[f] = "it had its own drag"; return end
    if f.IsProtected and f:IsProtected() and InCombatLockdown() then skipped[f] = "protected, in combat"; return end
    held[f] = true
    f:SetMovable(true)
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self)
        if T.trace then print("|cffe0b84aMedalUI|r drag start", self:GetName() or "?") end
        if not On("tweakDragWindows") then return end
        if self.IsProtected and self:IsProtected() and InCombatLockdown() then return end
        self:StartMoving()
    end)
    f:SetScript("OnDragStop", function(self)
        if T.trace then print("|cffe0b84aMedalUI|r drag stop", self:GetName() or "?", self:GetLeft(), self:GetTop()) end
        self:StopMovingOrSizing()
        -- not kept by the game's layout cache: back in its place next time
        if self.SetUserPlaced then self:SetUserPlaced(false) end
    end)
end
local function Catch()
    if not On("tweakDragWindows") or InCombatLockdown() then return end
    for _, name in ipairs(WINDOWS) do Movable(_G[name]) end
end
T.Catch, T.held = Catch, held

-- /mdlui dragtrace: for each of the game's windows shown, whether it was
-- made movable (or why not); then, while on, what is under the pointer at
-- each left press, the drag's start and stop, and who moves a held window
-- back (its SetPoint's caller)
local hooked = {}
function T.Trace()
    T.trace = not T.trace
    local P = "|cffe0b84aMedalUI|r drag"
    print(P .. " trace " .. (T.trace and "on: press and drag the window, then /mdlui dragtrace again" or "off"))
    if not T.trace then return end
    print(P, "option=" .. tostring(On("tweakDragWindows")), "combat=" .. tostring(InCombatLockdown()))
    for _, name in ipairs(WINDOWS) do
        local f = _G[name]
        if f and f.IsShown and f:IsShown() then
            print(P, name, held[f] and "held" or ("not held: " .. (skipped[f] or "never caught")),
                "movable=" .. tostring(f.IsMovable and f:IsMovable()),
                "mouse=" .. tostring(f.IsMouseEnabled and f:IsMouseEnabled()))
        end
        if f and held[f] and not hooked[f] and hooksecurefunc then
            hooked[f] = true
            hooksecurefunc(f, "SetPoint", function(self)
                if not T.trace then return end
                local at = debugstack and debugstack(3, 2, 0) or ""
                print(P, (self:GetName() or "?") .. " placed by", (at:gsub("\n", " | "):gsub("Interface/AddOns/", "")))
            end)
        end
    end
    if not T.watch then
        T.watch = CreateFrame("Frame")
        T.watch:SetScript("OnUpdate", function()
            if not T.trace then return end
            local down = IsMouseButtonDown and IsMouseButtonDown("LeftButton")
            if down and not T.down then
                local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
                local o = {}
                for _, x in ipairs(foci) do
                    local chain, r = {}, x
                    for _ = 1, 4 do
                        if not r then break end
                        chain[#chain + 1] = (r.GetName and r:GetName()) or (r.GetObjectType and r:GetObjectType())
                            or "?"
                        r = r.GetParent and r:GetParent()
                    end
                    o[#o + 1] = table.concat(chain, " < ")
                end
                print(P, "press on", #o > 0 and table.concat(o, " ; ") or "nothing")
            end
            T.down = down
        end)
    end
end
ns.On("PLAYER_LOGIN", Catch)
ns.On("ADDON_LOADED", Catch)
ns.On("PLAYER_REGEN_ENABLED", Catch)
ns.OnSetting("tweakDragWindows", Catch)
