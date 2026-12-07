-- /way (2026-12-07, the user's: "add support for /way command if no other
-- addon provides it. It should set a map pin and route to it (highest
-- priority over guide)"): the game's own map pin at a place typed, pointed
-- to (quests/waypoint.lua's Point), and the Zone tab's route led by it
-- (strips/zoneroute.lua: its stop, ringed as the head, the line from you
-- to it and its time). While it stands the Guide does not move the
-- waypoint (quests/guide.lua's Settle); its own head comes back when the
-- pin goes.
--
--   /way 40 50                  here (the zone you stand in, as its
--                               coordinates show)
--   /way 40.5, 50.2 Goldshire   with a name, for the tooltip and the chat
--   /way Elwynn Forest 40 50    on a zone's map, by its name (any case)
--   /way #1429 40 50            on a map, by its id
--   /way clear                  the pin away (also: reset, off)
--
-- Only when nothing else answers /way at login (TomTom, say): theirs is
-- left alone. It goes when you come within ARRIVE yards of it, when the
-- pin is cleared or another waypoint is set (a quest focused, the Guide's
-- step taken by hand on the map), or with /way clear.
--
--   ns.way.Target()     { map, x, y, title, cont, wx, wy } while it stands
--   ns.way.Entry()      it as a Guide entry, for the route (nil: none)
--   ns.way.Set(map, x, y, title), ns.way.Clear()
--   ns.way.Parse(text)  map, x, y, title; or nil and why
--   ns.way.OnChange(fn)
local _, ns = ...
local Tr = ns.L

local Y = {}
ns.way = Y

local ARRIVE = 10               -- yards from it that count as there
local HEAD = "|cffe8c96eMedalUI|r "

local target, entry
local changed = {}
local pending = false

local function Say(text) print(HEAD .. text) end

local function Try(fn, ...)
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

-- a place on a map (x, y out of 100) in the world: continent, and yards
local function World(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local cont, pos = Try(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not (cont and pos and pos.GetXY) then return end
    local wx, wy = pos:GetXY()
    if not (wx and wy) or ns.IsSecret(wx) then return end
    return cont, wx, wy
end

local function MapName(map)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    return info and info.name or ("#" .. map)
end

local function Here()
    return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end

function Y.Target() return target end
function Y.Entry() return entry end
function Y.OnChange(fn) table.insert(changed, fn) end

local function Changed()
    for _, fn in ipairs(changed) do fn() end
end

-- ------------------------------------------------------------- parse
local function Num(s)
    local n = tonumber(s)
    return n and n >= 0 and n <= 100 and n or nil
end

function Y.Parse(text)
    text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
    local map
    local id, rest = text:match("^#(%d+)%s*(.*)$")
    if id then map, text = tonumber(id), rest end
    -- the first two numbers, apart by spaces or a comma; the words before
    -- them the zone's, after them the name
    local zone, xs, ys, title = text:match("^(.-)%s*([%d%.]+)%s*,?%s+([%d%.]+)%s*(.*)$")
    if not zone then zone, xs, ys, title = text:match("^(.-)%s*([%d%.]+),([%d%.]+)%s*(.*)$") end
    local x, y = Num(xs), Num(ys)
    if not (x and y) then return nil, Tr["Give two numbers for the place: /way 40 50."] end
    if zone ~= "" and not map then
        map = ns.questSource and ns.questSource.MapByName and ns.questSource.MapByName(zone)
        if not map then return nil, format(Tr["No zone named %s."], zone) end
    end
    map = map or Here()
    if not map then return nil, Tr["Where you are is not known here."] end
    return map, x, y, title ~= "" and title or nil
end

-- --------------------------------------------------------------- set
function Y.Set(map, x, y, title)
    local W = ns.waypoint
    local cont, wx, wy = World(map, x, y)
    target = { map = map, x = x, y = y, title = title, cont = cont, wx = wx, wy = wy }
    entry = {
        id = "way", way = true, title = title or MapName(map),
        guide = { kind = "way", where = target },
    }
    -- (named first: its events, looked at a frame later, find it ours)
    if not (W and W.Point(map, x, y)) then
        target, entry = nil, nil
        Say(Tr["The game cannot set a map pin there."])
        Changed()
        return false
    end
    if title then
        Say(format(Tr["Way to %s: %s %.1f, %.1f."], title, MapName(map), x, y))
    else
        Say(format(Tr["Way to %s %.1f, %.1f."], MapName(map), x, y))
    end
    Changed()
    return true
end

-- quiet: gone by itself (reached, or another waypoint set): the pin left as it is
local function Drop(why)
    if not target then return end
    target, entry = nil, nil
    if why then Say(why) end
    Changed()
end

-- the pin away too, and why said
function Y.Clear(why)
    if not target then return end
    local W = ns.waypoint
    local t = target
    Drop(why or Tr["Way cleared."])
    if W and W.IsPoint(t.map, t.x, t.y) then W.ClearPoint() end
end

-- ------------------------------------------------------ while it stands
-- The waypoint changed: still ours, or gone (looked at a frame later: the
-- game's events come part way through a write)
local function Settle()
    pending = false
    local W = ns.waypoint
    if target and W and not W.IsPoint(target.map, target.x, target.y) then Drop() end
end
local function Soon()
    if pending then return end
    pending = true
    if C_Timer and C_Timer.After then C_Timer.After(0, Settle) else Settle() end
end
Y.Settle = Settle

-- how far it is, in yards (nil: not known)
function Y.Yards()
    if not (target and target.cont) then return end
    local G = ns.questGuide
    local cont, wx, wy
    if G and G.Me then cont, wx, wy = G.Me() end
    if not cont or cont ~= target.cont then return end
    return math.sqrt((wx - target.wx) ^ 2 + (wy - target.wy) ^ 2)
end

local function Tick()
    if not target then return end
    local d = Y.Yards()
    if d and d <= ARRIVE then
        Y.Clear(format(Tr["Arrived at %s."], entry and entry.title or "?"))
    end
end
Y.Tick = Tick

if ns.waypoint then
    ns.waypoint.OnChange(Soon)
    ns.waypoint.OnTick(Tick)
end

-- ---------------------------------------------------------- the command
local function Command(msg)
    local word = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if word == "clear" or word == "reset" or word == "off" then
        if target then Y.Clear() else Say(Tr["No way to clear."]) end
        return
    end
    if word == "" then
        Say(Tr["/way [zone] x y [name]: a map pin there, and the route to it. /way clear: away."])
        return
    end
    local map, x, y, title = Y.Parse(msg)
    if not map then
        Say(x)
        return
    end
    Y.Set(map, x, y, title)
end
Y.Command = Command

-- whether something answers /way already (another addon's)
local function Taken()
    local hash = _G.hash_SlashCmdList
    if type(hash) == "table" and hash["/WAY"] then return true end
    if type(SlashCmdList) ~= "table" then return false end
    for key in pairs(SlashCmdList) do
        local i = 1
        while true do
            local name = _G["SLASH_" .. key .. i]
            if type(name) ~= "string" then break end
            if name:lower() == "/way" then return true end
            i = i + 1
        end
    end
    return false
end
Y.Taken = Taken

function Y.Register()
    if Y.ours ~= nil then return Y.ours end
    if Taken() then
        Y.ours = false
        return false
    end
    SLASH_MEDALUI_WAY1 = "/way"
    SlashCmdList.MEDALUI_WAY = Command
    Y.ours = true
    return true
end

-- at login: every addon loaded, their commands named
ns.On("PLAYER_LOGIN", Y.Register)
