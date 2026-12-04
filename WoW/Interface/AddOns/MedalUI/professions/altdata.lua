-- What each character keeps of itself for its alts' windows
-- (professions/alts.lua): its bags and bank, its professions and the
-- recipes it knows, and a note. In MedalUIDB.altData[realm][name], beside
-- the roster's slim summary (the Overview's rows):
--
--   { money, bags = { [itemID] = n }, bagsSeen, bank = { [itemID] = n }, bankSeen,
--     mail = { [itemID] = n }, mailSeen,
--     skills = { { name, icon, rank, max, primary } ... },
--     recipes = { [profession] = { { id, name, icon, item, difficulty } ... } },
--       (difficulty: the game's relativeDifficulty as it was read, 3 trivial:
--       grey, no skill-up; 3 too when the game says it gives none)
--     recipesSeen = { [profession] = time },
--     notes = { text, ... }, notesAt (its notes, a tab each on its Notes
--       page, and the open one: professions/alts.lua; once one text),
--     cooldowns = { [recipeID] = { name, icon, ready } } }
--
-- The bags are read at logout and when this character's own window opens
-- (a change only marks them stale: nothing reads the bags while they sit
-- closed); the bank while it is open (as it settles, out of combat); the professions at login and
-- as they change; the recipes when this character's own crafting has its
-- list (never a linked one, nor another's). The mail's attachments as the
-- inbox shows them, each time it does (2026-12-04: the item tooltip's
-- counts). A note is anyone's to write.
-- What the game keeps secret is left out.
--
-- A recipe's cooldown (a Transmute, Mooncloth) is noted the first time its
-- profession's list shows it cooling down (the game says nothing of one
-- ready), when it will be ready; from then on it is kept, and read again
-- from its spell at login and as cooldowns change, so a craft made is seen
-- without the profession open.
--
--   ns.alts.Data(name, realm)   a character's record (made if missing)
--   ns.alts.Me()                the playing character's, read fresh first
--   ns.alts.Cooldowns()         the realm's characters' cooldowns: { who,
--                               class, id, name, icon, ready } ..., the ready
--                               first, then the soonest
--   ns.alts.Left(ready)         "Ready" (and true), or what is left ("1d 6h",
--                               "3h 20m", "42m")
--   ns.alts.BankOpen()          true while the bank is open
--   ns.alts.Held(itemID)        how many of it this character has: { bags,
--                               bank, mail } (the bags now; the bank now while
--                               open, else as last seen; the mail as the inbox
--                               last showed it)
local _, ns = ...
local Tr = ns.L

local Container = C_Container
local A = {}
ns.alts = A

local function Realm() return GetRealmName and GetRealmName() or "?" end
local function Now() return time and time() or 0 end

function A.Data(name, realm)
    if not MedalUIDB then return {} end
    MedalUIDB.altData = type(MedalUIDB.altData) == "table" and MedalUIDB.altData or {}
    realm = realm or Realm()
    local all = MedalUIDB.altData
    all[realm] = type(all[realm]) == "table" and all[realm] or {}
    local d = all[realm][name]
    if type(d) ~= "table" then
        d = {}
        all[realm][name] = d
    end
    return d
end

local function Mine()
    local name = UnitName("player")
    if not name or ns.IsSecret(name) then return nil end
    return A.Data(name)
end

-- -------------------------------------------------------------- items
-- The containers' items, summed by itemID.
local function Count(list)
    local out = {}
    if not Container then return out end
    for _, bag in ipairs(list) do
        for slot = 1, (Container.GetContainerNumSlots and Container.GetContainerNumSlots(bag) or 0) do
            local info = Container.GetContainerItemInfo(bag, slot)
            local id, n = info and info.itemID, info and info.stackCount
            if id and not ns.IsSecret(id) and not ns.IsSecret(n) then out[id] = (out[id] or 0) + (n or 1) end
        end
    end
    return out
end

local function Bags()
    local list = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do list[#list + 1] = bag end
    local reagent = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
    if reagent and reagent > (NUM_BAG_SLOTS or 4) then list[#list + 1] = reagent end
    return list
end

-- the character bank's containers: its tabs (Forever's, inventory/bank.lua)
-- or the bank and its bag slots
local function BankBags()
    local list = {}
    if C_Bank and C_Bank.FetchPurchasedBankTabData and Enum.BankType then
        for _, t in ipairs(C_Bank.FetchPurchasedBankTabData(Enum.BankType.Character) or {}) do
            table.insert(list, t.ID)
        end
        return list
    end
    if BANK_CONTAINER then table.insert(list, BANK_CONTAINER) end
    local first = (NUM_BAG_SLOTS or 4) + 1
    for bag = first, first + (NUM_BANKBAGSLOTS or 0) - 1 do table.insert(list, bag) end
    return list
end

local banking, stale = false, true
local function ReadBags()
    local d = Mine()
    if not d then return end
    stale = false
    d.bags, d.bagsSeen = Count(Bags()), Now()
    if GetMoney then d.money = GetMoney() end
    if banking then d.bank, d.bankSeen = Count(BankBags()), Now() end
end

-- --------------------------------------------------------- professions
local function ReadSkills()
    local d = Mine()
    if not d or not GetProfessions then return end
    local skills = {}
    local list = { GetProfessions() }
    for i = 1, 6 do
        local index = list[i]
        if index then
            local name, icon, rank, max = GetProfessionInfo(index)
            if name and not ns.IsSecret(name) then
                table.insert(skills, { name = name, icon = icon, rank = rank, max = max, primary = i <= 2 })
            end
        end
    end
    d.skills = skills
end

-- this character's own crafting, with its list in
local function Own()
    local T = C_TradeSkillUI
    if not (T and T.GetAllRecipeIDs and T.GetRecipeInfo and T.GetBaseProfessionInfo) then return false end
    if T.IsDataSourceChanging and T.IsDataSourceChanging() then return false end
    if T.IsTradeSkillLinked and T.IsTradeSkillLinked() then return false end
    if T.IsTradeSkillGuild and T.IsTradeSkillGuild() then return false end
    if T.IsNPCCrafting and T.IsNPCCrafting() then return false end
    return true
end

-- a recipe's difficulty as words, as Enum.TradeskillRelativeDifficulty
local WORDS = { optimal = 0, medium = 1, easy = 2, trivial = 3 }

local function ReadRecipes()
    local d = Mine()
    if not d or not Own() then return end
    local T = C_TradeSkillUI
    local base = T.GetBaseProfessionInfo()
    local prof = base and base.professionName
    if not prof or prof == "" or ns.IsSecret(prof) then return end
    local out = {}
    d.cooldowns = type(d.cooldowns) == "table" and d.cooldowns or {}
    for _, id in ipairs(T.GetAllRecipeIDs() or {}) do
        local info = T.GetRecipeInfo(id)
        if info and info.learned and info.name and not ns.IsSecret(info.name) then
            local schematic = T.GetRecipeSchematic and T.GetRecipeSchematic(id, false)
            -- (the game's number; or, as older clients give it, its word)
            local difficulty = info.relativeDifficulty
            if ns.IsSecret(difficulty) then difficulty = nil end
            if type(difficulty) ~= "number" then
                local word = info.difficulty
                difficulty = type(word) == "string" and not ns.IsSecret(word) and WORDS[word] or nil
            end
            -- (no skill-up left in it, whatever its colour: as grey, as the
            -- crafting window has it, professions/crafting.lua)
            if info.canSkillUp == false then difficulty = 3 end
            table.insert(out, { id = id, name = info.name, icon = info.icon,
                item = schematic and schematic.outputItemID or nil, difficulty = difficulty })
            local cd = T.GetRecipeCooldown and T.GetRecipeCooldown(id)
            if type(cd) == "number" and not ns.IsSecret(cd) and cd > 0 then
                d.cooldowns[id] = { name = info.name, icon = info.icon, ready = Now() + cd }
            end
        end
    end
    if #out == 0 then return end              -- (a list not in yet)
    table.sort(out, function(x, y) return x.name < y.name end)
    d.recipes = type(d.recipes) == "table" and d.recipes or {}
    d.recipesSeen = type(d.recipesSeen) == "table" and d.recipesSeen or {}
    d.recipes[prof], d.recipesSeen[prof] = out, Now()
end

-- The cooldowns known, read again from their spells: a cooldown longer
-- than the global one is the recipe's (a spell the game says nothing of
-- is left as it was)
local GCD = 2
local function SpellCooldown(id)
    if C_Spell and C_Spell.GetSpellCooldown then
        local info = C_Spell.GetSpellCooldown(id)
        if info then return info.startTime, info.duration end
        return nil
    end
    if GetSpellCooldown then return GetSpellCooldown(id) end
end

local function ReadCooldowns()
    local d = Mine()
    if not d or type(d.cooldowns) ~= "table" or not GetTime then return end
    for id, c in pairs(d.cooldowns) do
        local start, duration = SpellCooldown(id)
        if start and duration and not ns.IsSecret(start) and not ns.IsSecret(duration) and duration > GCD then
            c.ready = Now() + math.max(0, start + duration - GetTime())
        end
    end
end

function A.Left(ready)
    local left = (ready or 0) - Now()
    if left <= 0 then return Tr["Ready"], true end
    local d, h, m = math.floor(left / 86400), math.floor(left % 86400 / 3600), math.ceil(left % 3600 / 60)
    if m == 60 then h, m = h + 1, 0 end
    if d > 0 then return format(Tr["%dd %dh##left"], d, h) end
    if h > 0 then return format(Tr["%dh %dm##left"], h, m) end
    return format(Tr["%dm##minutes"], math.max(1, m))
end

-- every character's on the realm, with its class (the roster's), the
-- ready first, then the soonest
function A.Cooldowns()
    local out = {}
    if not MedalUIDB then return out end
    local realm = Realm()
    local all = type(MedalUIDB.altData) == "table" and MedalUIDB.altData[realm] or {}
    local roster = type(MedalUIDB.roster) == "table" and MedalUIDB.roster[realm] or {}
    local now = Now()
    for who, d in pairs(type(all) == "table" and all or {}) do
        for id, c in pairs(type(d) == "table" and type(d.cooldowns) == "table" and d.cooldowns or {}) do
            local e = type(roster) == "table" and roster[who] or nil
            table.insert(out, { who = who, class = e and e.class, id = id, name = c.name, icon = c.icon,
                ready = c.ready or 0 })
        end
    end
    table.sort(out, function(x, y)
        local a, b = math.max(x.ready, now), math.max(y.ready, now)
        if a ~= b then return a < b end
        if x.name ~= y.name then return (x.name or "") < (y.name or "") end
        return x.who < y.who
    end)
    return out
end

-- the playing character's record, read now
function A.Me()
    ReadSkills()
    if stale and not InCombatLockdown() then ReadBags() end
    return Mine()
end

-- at the bank, the bags settle a moment after a change: read then, out of
-- combat; elsewhere a change only marks them stale
local waiting
local function Later()
    stale = true
    if not banking or waiting or InCombatLockdown() then return end
    waiting = true
    local function Read()
        waiting = nil
        ReadBags()
    end
    if C_Timer and C_Timer.After then C_Timer.After(1, Read) else Read() end
end

ns.On("PLAYER_LOGIN", function()
    ReadSkills()
    ReadCooldowns()
end)
-- cooldowns change often (every spell cast): read once they settle
local cooling
ns.On("SPELL_UPDATE_COOLDOWN", function()
    if cooling then return end
    cooling = true
    local function Read()
        cooling = nil
        ReadCooldowns()
    end
    if C_Timer and C_Timer.After then C_Timer.After(1, Read) else Read() end
end)
ns.On("PLAYER_LOGOUT", function()
    if stale then ReadBags() end
end)
ns.On("SKILL_LINES_CHANGED", ReadSkills)
ns.On("BAG_UPDATE_DELAYED", Later)
ns.On("PLAYER_MONEY", function()
    local d = Mine()
    if d and GetMoney then d.money = GetMoney() end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    if stale then Later() end
end)
-- ----------------------------------------------------------------- mail
-- The inbox's attachments, summed by itemID: read as it shows, and again as
-- it changes (an item taken, a mail gone)
local function ReadMail()
    local d = Mine()
    if not d or not (GetInboxNumItems and GetInboxItem) then return end
    local out = {}
    local n = GetInboxNumItems() or 0
    for i = 1, (not ns.IsSecret(n) and n or 0) do
        for a = 1, ATTACHMENTS_MAX_RECEIVE or 16 do
            local _, id, _, count = GetInboxItem(i, a)
            if id and not ns.IsSecret(id) and not ns.IsSecret(count) then out[id] = (out[id] or 0) + (count or 1) end
        end
    end
    d.mail, d.mailSeen = out, Now()
end
ns.On("MAIL_SHOW", ReadMail)
ns.On("MAIL_INBOX_UPDATE", ReadMail)

function A.BankOpen() return banking end

-- how many of an item this character has, where
function A.Held(id)
    local d = Mine() or {}
    local bags = GetItemCount and GetItemCount(id) or (d.bags and d.bags[id]) or 0
    local bank
    if banking and GetItemCount then
        bank = GetItemCount(id, true) - GetItemCount(id)
    else
        bank = d.bank and d.bank[id] or 0
    end
    return { bags = bags or 0, bank = math.max(0, bank or 0), mail = d.mail and d.mail[id] or 0 }
end

ns.On("BANKFRAME_OPENED", function()
    banking = true
    ReadBags()
end)
ns.On("BANKFRAME_CLOSED", function()
    if banking then ReadBags() end
    banking = false
end)
ns.On("TRADE_SKILL_LIST_UPDATE", ReadRecipes)
ns.On("TRADE_SKILL_DATA_SOURCE_CHANGED", ReadRecipes)
