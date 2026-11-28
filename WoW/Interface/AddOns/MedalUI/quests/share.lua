-- The party's quest logs, sent between MedalUI players over the game's
-- addon messages. (2026-11-28, the user's: "Could MedalUI use the same API
-- questie clients use to share the party status info for quests?", then
-- "Implement 2": MedalUI's own channel, not Questie's protocol.) On Forever
-- the game cannot say who in the party has a quest (IsUnitOnQuest answers
-- false for a quest they hold), so without this a member without Questie
-- shows nothing.
--
-- Each player sends, to the group, the quests in their log and each one's
-- state and objectives; again whenever the log changes (only the quests
-- that changed), and all of it when the group gains someone or is asked.
-- Read by the tooltips' party (tooltips/Tooltips/Quest.lua, partyOf through
-- game.sharedQuest): a member heard from shows their progress on a quest,
-- or Not on the quest when their list lacks it, on every client.
--
-- The wire, prefix "MedalUI": a message is "1" (the format's version) and
-- then records, each a line, fields split by tabs:
--   L <ids, comma-split>   every quest held; a quest not in it is dropped
--   Q <id> <state> <count> a quest: 1 ready, -1 failed, 0 under way
--   O <id> <index> <done 0/1> <text>   an objective, as the log words it
--   R                      asks everyone for all of theirs
-- Records are packed into messages of at most 250 bytes, sent a few at once
-- then one a second (the game throttles a prefix).
local _, ns = ...

local S = {}
ns.questShare = S

local PREFIX = "MedalUI"
local VERSION = "1"
local LIMIT = 250

-- ------------------------------------------------------------ the heard
-- heard[name] = { held = { [id] = true }, quests = { [id] = { state,
-- objectives = { { text, done } } } } }; by the sender's full name and
-- their name alone.
local heard = {}
S.heard = heard

local function Short(name) return (name:match("^[^%-]+")) or name end

-- What a member said of a quest: nil when they have said nothing; false
-- when their list lacks it; else { state, objectives } (objectives may be
-- empty while the quest's own record is on its way).
function S.Of(name, short, id)
    local log = (name and heard[name]) or (short and heard[short])
    if not (log and log.held) then return nil end
    if not log.held[id] then return false end
    return log.quests[id] or { state = 0, objectives = {} }
end

local function Fields(line)
    local out = {}
    for f in (line .. "\t"):gmatch("([^\t]*)\t") do out[#out + 1] = f end
    return out
end

local sendAll -- set below: send everything at the next chance

-- One message from a member.
function S.Receive(message, sender)
    if type(message) ~= "string" or type(sender) ~= "string" then return end
    local me = UnitName and UnitName("player")
    if Short(sender) == me then return end
    local lines = {}
    for line in (message .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = line end
    if lines[1] ~= VERSION then return end
    local log = heard[sender] or { quests = {} }
    heard[sender], heard[Short(sender)] = log, log
    for i = 2, #lines do
        local f = Fields(lines[i])
        local kind, id = f[1], tonumber(f[2])
        if kind == "R" then
            sendAll()
        elseif kind == "L" then
            log.held = {}
            for n in (f[2] or ""):gmatch("%d+") do log.held[tonumber(n)] = true end
            for q in pairs(log.quests) do
                if not log.held[q] then log.quests[q] = nil end
            end
        elseif kind == "Q" and id then
            log.quests[id] = { state = tonumber(f[3]) or 0, objectives = {} }
        elseif kind == "O" and id and log.quests[id] then
            local index = tonumber(f[3])
            if index then log.quests[id].objectives[index] = { done = f[4] == "1", text = f[5] or "" } end
        end
    end
end

-- Everyone heard from is forgotten out of a group; one who left, on the
-- roster's change.
local function Prune()
    if not (IsInGroup and IsInGroup()) then
        wipe(heard)
        return
    end
    local here = {}
    for i = 1, 4 do
        local name, realm = UnitName("party" .. i)
        if name then
            here[name] = true
            if realm and realm ~= "" then here[name .. "-" .. realm] = true end
        end
    end
    if IsInRaid and IsInRaid() then return end -- a raid's other parties stay
    for key in pairs(heard) do
        if not here[key] and not here[Short(key)] then heard[key] = nil end
    end
end

-- ------------------------------------------------------------- the sent
local function Channel()
    if not (IsInGroup and IsInGroup()) then return end
    local home = LE_PARTY_CATEGORY_HOME or 1
    if IsInGroup(home) == false and IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) then return "INSTANCE_CHAT" end
    if IsInRaid and IsInRaid() then return "RAID" end
    return "PARTY"
end

local function Clean(text) return ((tostring(text or "")):gsub("[\t\n\r]", " "):sub(1, 180)) end

-- The log as records: the list, and each quest's that differ from sent's.
local sent = {} -- [id] = the quest's records last sent, as one string
local function Records(all)
    local Q = ns.questSource
    local ok, log = pcall(Q and Q.Log or error)
    if not ok or type(log) ~= "table" then return {} end
    local ids, records, now = {}, {}, {}
    for _, q in ipairs(log) do
        ids[#ids + 1] = q.id
        local mine = { table.concat({ "Q", q.id, q.state or 0, #q.objectives }, "\t") }
        for i, o in ipairs(q.objectives) do
            mine[#mine + 1] = table.concat({ "O", q.id, i, o.done and 1 or 0, Clean(o.text) }, "\t")
        end
        now[q.id] = table.concat(mine, "\n")
    end
    local list = table.concat({ "L", table.concat(ids, ",") }, "\t")
    for _, id in ipairs(ids) do
        if all or now[id] ~= sent[id] then
            for line in (now[id] .. "\n"):gmatch("([^\n]*)\n") do records[#records + 1] = line end
        end
    end
    -- the list leads whatever is sent: it says which quests are dropped
    if all or #records > 0 or list ~= sent.list then table.insert(records, 1, list) end
    now.list = list
    wipe(sent)
    for k, v in pairs(now) do sent[k] = v end
    return records
end
S.Records = Records

-- Packed into messages, each the version and as many records as fit.
local function Pack(records)
    local out, cur = {}, VERSION
    for _, r in ipairs(records) do
        if #cur + 1 + #r > LIMIT and cur ~= VERSION then
            out[#out + 1] = cur
            cur = VERSION
        end
        cur = cur .. "\n" .. r
    end
    if cur ~= VERSION then out[#out + 1] = cur end
    return out
end
S.Pack = Pack

-- The queue: a few at once, then one a second.
local queue, tokens, ticking = {}, 4, false
local function Send(msg, channel)
    if C_ChatInfo and C_ChatInfo.SendAddonMessage then
        return pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, channel)
    end
end

local function Drain()
    local channel = Channel()
    if not channel then wipe(queue) end
    while queue[1] and tokens >= 1 do
        tokens = tokens - 1
        Send(table.remove(queue, 1), channel)
    end
    if (queue[1] or tokens < 4) and not ticking and C_Timer and C_Timer.After then
        ticking = true
        C_Timer.After(1, function()
            ticking = false
            tokens = math.min(4, tokens + 1)
            Drain()
        end)
    end
end

-- The log's change, sent after a short wait (a change comes as several
-- events); all of it when asked for.
local pending, pendingAll = false, false
local function Flush()
    pending = false
    local all = pendingAll
    pendingAll = false
    if not Channel() then
        wipe(sent)
        return
    end
    -- what is queued is about to be stale: the new records replace it
    if all then wipe(queue) end
    for _, m in ipairs(Pack(Records(all))) do queue[#queue + 1] = m end
    Drain()
end
S.Flush = Flush

local function Soon(all)
    if all then pendingAll = true end
    if pending then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(all and 2 or 1, Flush) else Flush() end
end
S.Soon = Soon
sendAll = function() Soon(true) end

local function Ask()
    local channel = Channel()
    if channel then Send(VERSION .. "\nR", channel) end
end

-- ---------------------------------------------------------------- events
if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
    pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX)
end

ns.On("CHAT_MSG_ADDON", function(_, prefix, message, _, sender)
    if prefix == PREFIX then S.Receive(message, sender) end
end)

for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN" }) do
    ns.On(e, function() if Channel() then Soon(false) end end)
end

-- the group's members by name: one new to it gets everything
local members = {}
local function Roster()
    Prune()
    local now, fresh = {}, false
    for i = 1, 4 do
        local name = UnitName("party" .. i)
        if name then
            now[name] = true
            if not members[name] then fresh = true end
        end
    end
    members = now
    if fresh then Soon(true) end
end
ns.On("GROUP_ROSTER_UPDATE", Roster)

-- after a login or reload in a group: send all, and ask for theirs
ns.On("PLAYER_ENTERING_WORLD", function(_, login, reload)
    if not (login or reload) or not Channel() then return end
    for i = 1, 4 do
        local name = UnitName("party" .. i)
        if name then members[name] = true end
    end
    Ask()
    Soon(true)
end)
