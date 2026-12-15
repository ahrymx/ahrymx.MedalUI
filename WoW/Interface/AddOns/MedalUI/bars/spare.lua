-- The lower row's spare uses (2026-12-05, the user's: "the hybrid castbar
-- could be used for more things for QoL when it isn't used for its more
-- important things"; the look their pick A of /workspace/lowrow-sheet.png,
-- the cast bar's: words at the left, the time or count at the right, a
-- fill in the thing's colour).
--
-- The row is free when what it holds (bars/power.lua's resource,
-- bars/lowrow.lua's swing timer or mana) has nothing to say: out of combat
-- (but for vigor while skyriding), or in combat for a class without its
-- resource, mana or swing. While it is free, the first of these that has
-- something to show takes it, in this order, each switched on its own
-- (Console > Action Bars > Spare row):
--
--   food     eating or drinking: the buff's time left, the fill the health
--            or mana coming back
--   quest    a timed or escort quest: its name, the time left
--   flight   on a flight path: where to, the time left once the route has
--            been flown (MedalUIDB.flightTimes, by its two ends), else the
--            time so far
--   weapon   a weapon's temporary enchant (a poison, an oil, a stone, an
--            imbue): its time left, amber under WEAPON_LOW seconds and red
--            under the last half minute (2026-12-06, the user's: Windfury
--            Weapon did not show; it did only under two minutes); or gone,
--            out of combat and
--            away from a town, from a hand that had one this session
--   pet      a hunter's pet not happy, or eating (Feed Pet's time left)
--   ammo     a hunter's quiver (an ammo slot: the old world's) against the
--            Ammo gauge's full mark (stripAmmoFull, the corner strips')
--
-- It covers the row as the cast bar does (the row's own fade to nothing
-- under it, still running); the cast bar covers it in turn.
local _, ns = ...
local Tr = ns.L

local ORDER = { "food", "quest", "flight", "weapon", "pet", "ammo" }
local KEYS = { food = "barSpareFood", quest = "barSpareQuest", flight = "barSpareFlight",
    weapon = "barSpareWeapon", pet = "barSparePet", ammo = "barSpareAmmo" }
ns.SPARE_ORDER, ns.SPARE_KEYS = ORDER, KEYS
local HEALTH = { 0.30, 0.62, 0.30 }
local MANA_COLOR = { 0.0, 0.0, 1.0 }
local COLORS = {
    quest = { 0.85, 0.70, 0.36 }, flight = { 0.40, 0.66, 0.86 }, weapon = { 0.62, 0.42, 0.78 },
    ammo = { 0.78, 0.58, 0.26 }, red = { 0.72, 0.20, 0.16 }, amber = { 0.85, 0.62, 0.20 }, green = HEALTH,
}
local WEAPON_LOW, WEAPON_LAST = 120, 30   -- a weapon's enchant amber under two minutes left, red under half of one
local AMMO_LOW = 200                    -- a quiver low (the corner strips' gauge's red)
local AMMO_FULL = 2000                  -- stripAmmoFull's default
local TICK = 0.2                        -- the shown thing's time and fill, this often
local MANA = Enum and Enum.PowerType and Enum.PowerType.Mana or 0

-- ------------------------------------------------------------- the game
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id))
end

-- a unit's buffs: name and expiry, plain numbers only (a secret is no buff
-- the row can time). The read is pcalled, as everywhere else (console/
-- auras.lua, strips/buffs.lua): while the auras are secret (a fight) the
-- client raises rather than answers ("Auras cannot be accessed when secret
-- while tainted", 2026-12-06, 172 of them, one per UNIT_AURA); then there is
-- nothing to time, and the row shows its next thing.
local function Buffs(unit, fn)
    for i = 1, 40 do
        local name, duration, expires
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
            if not (ok and a) then return end
            name, duration, expires = a.name, a.duration, a.expirationTime
        elseif UnitBuff then
            local ok, n, _, _, _, d, e = pcall(UnitBuff, unit, i)
            if not (ok and n) then return end
            name, duration, expires = n, d, e
        else
            return
        end
        if not (ns.IsSecret(name) or ns.IsSecret(duration) or ns.IsSecret(expires)) then
            if fn(name, duration, expires) then return end
        end
    end
end

local function Clock(s)
    s = math.max(0, s)
    if s < 60 then return format("%ds", math.ceil(s)) end
    if s < 3600 then return format("%d:%02d", math.floor(s / 60), math.floor(s % 60)) end
    return format("%dh %02dm", math.floor(s / 3600), math.floor(s % 3600 / 60))
end

local function Fighting()
    return (UnitAffectingCombat and UnitAffectingCombat("player")) or (InCombatLockdown and InCombatLockdown())
        and true or false
end

local function Plain(v) return v ~= nil and not ns.IsSecret(v) end

-- -------------------------------------------------------------- the things
-- Each returns nil (nothing to show) or { label, extra, value (0 to 1),
-- color, right, tick (its time runs: drawn again every TICK) }.
local Things = {}

function Things.food()
    local food, drink, both = SpellName(433), SpellName(430), SpellName(167152)
    local eat, sip, ends, length
    Buffs("player", function(name, duration, expires)
        -- (a name the client does not know, as Refreshment's on the old
        -- world, matches nothing)
        if not name then return end
        local e = (food and name == food) or (both and name == both)
        local d = (drink and name == drink) or (both and name == both)
        if (e or d) and expires and expires > 0 then
            eat, sip = eat or e, sip or d
            if not ends or expires < ends then ends, length = expires, duration end
        end
    end)
    if not (eat or sip) then return end
    local left = ends - GetTime()
    local thing = { label = eat and sip and Tr["Eating and drinking"] or sip and Tr["Drinking"] or Tr["Eating"],
        right = Clock(left), tick = true }
    -- the fill: the mana coming back while drinking (a class with mana),
    -- else the health; the time's share when either is secret
    local maxMana = UnitPowerMax("player", MANA)
    local useMana = sip and Plain(maxMana) and maxMana > 0
    local cur, max
    if useMana then
        cur, max = UnitPower("player", MANA), maxMana
    else
        cur, max = UnitHealth("player"), UnitHealthMax("player")
    end
    if Plain(cur) and Plain(max) and max > 0 then
        local pct = math.floor(cur / max * 100 + 0.5)
        thing.value = cur / max
        thing.extra = format(useMana and Tr["%d%% mana"] or Tr["%d%% health"], pct)
    else
        thing.value = length and length > 0 and 1 - left / length or 0
    end
    local c = useMana and PowerBarColor and PowerBarColor.MANA
    thing.color = useMana and (c and { c.r, c.g, c.b } or MANA_COLOR) or HEALTH
    return thing
end

-- the longest each timed quest was seen to have left: its fill's whole
local questWhole = {}
local function QuestTitle(index)
    if C_QuestLog and C_QuestLog.GetTitleForLogIndex then return C_QuestLog.GetTitleForLogIndex(index) end
    return GetQuestLogTitle and (GetQuestLogTitle(index))
end
function Things.quest()
    if not GetQuestTimers then return end
    local best, title
    for i, secs in ipairs({ GetQuestTimers() }) do
        if Plain(secs) and (not best or secs < best) then
            best = secs
            local index = GetQuestIndexForTimer and GetQuestIndexForTimer(i)
            title = index and QuestTitle(index) or nil
        end
    end
    if not best then return end
    title = title or Tr["Timed quest"]
    questWhole[title] = math.max(questWhole[title] or 0, best)
    return { label = title, right = Clock(best), value = best / math.max(1, questWhole[title]),
        color = best < 60 and COLORS.red or COLORS.quest, tick = true }
end

-- A flight: taken at a flight master (TakeTaxiNode), timed from when the
-- taxi has the player to when it lets them go; a whole flight is kept for
-- its route, a flight left early (the early landing) is not.
local flight = { route = nil, to = nil, started = nil }
local function Times()
    if not MedalUIDB then return {} end
    MedalUIDB.flightTimes = type(MedalUIDB.flightTimes) == "table" and MedalUIDB.flightTimes or {}
    return MedalUIDB.flightTimes
end
local function NodeName(i)
    local n = TaxiNodeName and TaxiNodeName(i)
    if not Plain(n) or n == "" then return nil end
    return n
end
local function Taken(index)
    local to, from = NodeName(index), nil
    for i = 1, (NumTaxiNodes and NumTaxiNodes() or 0) do
        if TaxiNodeGetType and TaxiNodeGetType(i) == "CURRENT" then from = NodeName(i) end
    end
    flight.to = to
    flight.route = from and to and (from .. " > " .. to) or nil
    flight.started, flight.early = nil, nil
end
local function OnTaxi() return UnitOnTaxi and UnitOnTaxi("player") and true or false end
-- the taxi's state, as it changes: the start timed, a whole flight kept
local function Taxi()
    local on = OnTaxi()
    if on and not flight.started then
        flight.started = GetTime()
    elseif not on and flight.started then
        local took = GetTime() - flight.started
        if flight.route and not flight.early and took > 5 then Times()[flight.route] = math.floor(took + 0.5) end
        flight.route, flight.to, flight.started, flight.early = nil, nil, nil, nil
    end
end
ns.spareFlight = flight
function Things.flight()
    if not OnTaxi() then return end
    local so = flight.started and GetTime() - flight.started or 0
    local to = flight.to and (flight.to:match("^([^,]+)") or flight.to)
    local whole = flight.route and Times()[flight.route]
    local thing = { label = to and format(Tr["To %s"], to) or Tr["Flying"], color = COLORS.flight, tick = true }
    if whole and whole > 0 then
        thing.right, thing.value = Clock(whole - so), math.min(1, so / whole)
    else
        thing.right, thing.value = Clock(so), 0
        thing.extra = flight.route and Tr["first time on this route"] or nil
    end
    return thing
end

-- A weapon's temporary enchant: its name from the weapon's tooltip (the
-- line "Name (n min)"), the longest seen for its fill; a hand that had
-- one this session, missed when it is gone.
local scan
local weaponName, weaponWhole, weaponHad = {}, {}, {}
local function Scan(slot)
    if not scan then
        scan = CreateFrame("GameTooltip", "MedalUISpareScan", UIParent, "GameTooltipTemplate")
    end
    scan:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
    scan:ClearLines()
    scan:SetInventoryItem("player", slot)
    local found
    for i = 2, scan:NumLines() or 0 do
        local line = _G["MedalUISpareScanTextLeft" .. i]
        local text = line and line:GetText()
        if Plain(text) then
            local name = text:match("^(.-) %(%d+ [^%)]+%)$")
            if name and name ~= "" then
                found = name
                break
            end
        end
    end
    scan:Hide()
    return found
end
-- (no name when the tooltip cannot be read: the hand's word stands in)
local function EnchantName(slot, id)
    if id and weaponName[id] then return weaponName[id] end
    local ok, found = pcall(Scan, slot)
    found = ok and found or nil
    if found and id then weaponName[id] = found end
    return found
end
function Things.weapon()
    if not GetWeaponEnchantInfo then return end
    local hasMain, mainMs, _, mainId, hasOff, offMs, _, offId = GetWeaponEnchantInfo()
    local best
    for _, hand in ipairs({ { 16, hasMain, mainMs, mainId, Tr["Main hand"] }, { 17, hasOff, offMs, offId,
        Tr["Off hand"] } }) do
        local slot, has, ms, id, word = hand[1], hand[2], hand[3], hand[4], hand[5]
        if has and Plain(ms) then
            weaponHad[slot] = true
            local left = ms / 1000
            local key = id or slot
            weaponWhole[key] = math.max(weaponWhole[key] or 0, left)
            -- the hand with the least left (a gone one's note before any)
            if not best or best.left and left < best.left then
                best = { left = left, label = EnchantName(slot, id) or word, extra = word, right = Clock(left),
                    value = left / math.max(1, weaponWhole[key]), tick = true,
                    color = left < WEAPON_LAST and COLORS.red or left < WEAPON_LOW and COLORS.amber or COLORS.weapon }
                if best.label == word then best.extra = nil end
            end
        elseif not has and weaponHad[slot] and not best and not Fighting() and not (IsResting and IsResting())
            and GetInventoryItemID and GetInventoryItemID("player", slot) then
            best = { label = word, extra = Tr["no weapon buff"], right = "", value = 0, color = COLORS.red }
        end
    end
    return best
end

function Things.pet()
    if not (GetPetHappiness and UnitExists and UnitExists("pet")) then return end
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    local happy = GetPetHappiness()
    if not Plain(happy) then return end
    local feed, ends = SpellName(1539), nil
    if feed then
        Buffs("pet", function(name, _, expires)
            if name == feed and expires and expires > 0 then
                ends = expires
                return true
            end
        end)
    end
    if happy >= 3 and not ends then return end
    local word = _G["PET_HAPPINESS" .. happy] or ({ Tr["Unhappy"], Tr["Content"], Tr["Happy"] })[happy]
        or tostring(happy)
    return { label = format(Tr["Pet: %s"], word), value = happy / 3,
        color = happy <= 1 and COLORS.red or happy == 2 and COLORS.amber or COLORS.green,
        right = ends and format("%s %s", SpellName(6991) or Tr["Feed Pet"], Clock(ends - GetTime())) or "",
        tick = ends and true or nil }
end

function Things.ammo()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" or not _G.CharacterAmmoSlot or not GetInventoryItemCount then return end
    local n = GetInventoryItemCount("player", 0) or 0
    if not Plain(n) then return end
    local full = ns.db and tonumber(ns.db.stripAmmoFull) or AMMO_FULL
    local low = n < AMMO_LOW
    local function Num(v) return BreakUpLargeNumbers and BreakUpLargeNumbers(v) or tostring(v) end
    return { label = Tr["Ammo"], extra = n == 0 and Tr["none"] or low and Tr["low"] or nil,
        right = format("%s / %s", Num(n), Num(full)), value = math.min(1, n / math.max(1, full)),
        color = low and COLORS.red or COLORS.ammo }
end
ns.spareThings = Things

-- ------------------------------------------------------------- the row
-- (2026-12-07, the user's) in a dungeon, raid, battleground, arena or
-- scenario (barKeepInInstance, on unless turned off)
local function Instanced()
    if not IsInInstance or ns.db.barKeepInInstance == false then return false end
    local inside, kind = IsInInstance()
    if not Plain(inside) then return false end
    return inside == true and kind ~= "none"
end
-- whether the row's own has something to say (then it keeps the row): the
-- class resource out of combat too while Instanced. Its second answer: it
-- is kept only by Instanced, so eating and drinking still take the row
-- (2026-12-10, the user's: "make drinking/eating appear even with 'keep it
-- in instances' enabled")
local function Busy()
    local power = ns.barPower
    if power and power.vigor then return true end
    local row = ns.LowRow and ns.LowRow() or "resource"
    local resource = row == "resource" and power ~= nil and power.Count ~= nil and power.Count() > 0
    if not Fighting() then
        local held = resource and Instanced()
        return held, held
    end
    if row == "resource" then return resource end
    if row == "swing" then return true end
    local max = UnitPowerMax("player", MANA)
    return not Plain(max) or max > 0
end
ns.SpareBusy = Busy

-- Built with the action bar (bars/bar.lua), after the row's own.
function ns.BuildSpare(tray)
    local w = ns.barLow
    local bar = CreateFrame("StatusBar", nil, tray)
    bar:SetFrameLevel(ns.levels.barPower)
    local ref, point = ns.BarRef("power")
    bar:SetPoint("TOPLEFT", ref, point, w[1], w[3])
    bar:SetPoint("BOTTOMRIGHT", ref, point, w[2], w[4])
    bar:SetStatusBarTexture(ns.bar)
    bar:SetMinMaxValues(0, 1)
    local ink = bar:CreateTexture(nil, "BACKGROUND")
    ink:SetAllPoints()
    ink:SetColorTexture(unpack(ns.colors.ink))
    bar.ink = ink               -- (Unbound's vial: bars/free.lua)
    ns.Lacquer(bar, true)
    local words = ns.Words(bar)
    bar.name, bar.clock = ns.Outlined(ns.Text(words, ns.LowFont())), ns.Outlined(ns.Text(words, ns.LowFont()))
    bar.name:SetPoint("LEFT", 8, 0)
    bar.clock:SetPoint("RIGHT", -8, 0)
    bar.clock:SetJustifyH("RIGHT")
    bar.name:SetJustifyH("LEFT")
    bar.name:SetWordWrap(false)
    bar.name:SetPoint("RIGHT", bar.clock, "LEFT", -10, 0)
    bar:Hide()
    ns.barSpare = bar

    -- the row's own, faded under it (still running) while it shows
    local function Cover(on)
        for _, key in ipairs({ "barPower", "barSwing", "barMana" }) do
            local f = ns[key]
            if f then f:SetAlpha(on and 0 or 1) end
        end
    end

    local since = 0
    local watcher
    local function Draw()
        local thing, key
        local busy, instanced = Busy()
        if not busy or instanced then
            for _, k in ipairs(ORDER) do
                if ns.db[KEYS[k]] ~= false and (not busy or k == "food") then
                    thing = Things[k]()
                    if thing then
                        key = k
                        break
                    end
                end
            end
        end
        bar.key, bar.thing = key, thing
        -- the watcher runs only while a time runs or a flight is under way
        watcher:SetShown((thing and thing.tick) or OnTaxi() or flight.to ~= nil)
        if not thing then
            bar:Hide()
            Cover(false)
            return
        end
        local c = thing.color
        bar:SetStatusBarColor(c[1] * ns.mute, c[2] * ns.mute, c[3] * ns.mute)
        bar:SetValue(math.max(0, math.min(1, thing.value or 0)))
        local label = thing.label or ""
        if thing.extra then label = label .. "  |cffa09884\194\183 " .. thing.extra .. "|r" end
        bar.name:SetText(label)
        bar.clock:SetText(thing.right or "")
        bar:Show()
        Cover(true)
    end
    bar.Draw = Draw

    -- every TICK while a time runs, or from a flight taken to its landing
    -- (its start and end timed); hidden, and so still, otherwise
    watcher = CreateFrame("Frame", nil, tray)
    watcher:Hide()
    watcher:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < TICK then return end
        since = 0
        Taxi()
        Draw()
    end)
    bar.watcher = watcher

    -- a flight taken: its ends read from the flight master's map
    function bar.Taken(index)
        Taken(index)
        Draw()
    end
    if hooksecurefunc and _G.TakeTaxiNode then hooksecurefunc("TakeTaxiNode", bar.Taken) end
    if hooksecurefunc and _G.TaxiRequestEarlyLanding then
        hooksecurefunc("TaxiRequestEarlyLanding", function() flight.early = true end)
    end

    local function Again()
        Taxi()
        Draw()
    end
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
        "QUEST_LOG_UPDATE", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_UPDATE_RESTING",
        "UNIT_PET", "PET_UI_UPDATE", "UPDATE_SHAPESHIFT_FORM" }) do
        ns.On(e, Again)
    end
    ns.On("UNIT_AURA", function(_, unit) if unit == "player" or unit == "pet" then Draw() end end)
    ns.On("UNIT_INVENTORY_CHANGED", function(_, unit) if unit == "player" then Draw() end end)
    ns.On("UNIT_HAPPINESS", function(_, unit) if unit == "pet" then Draw() end end)
    ns.On("UNIT_POWER_FREQUENT", function(_, unit) if unit == "player" and bar.thing then Draw() end end)
    for _, k in ipairs(ORDER) do ns.OnSetting(KEYS[k], Draw) end
    ns.OnSetting("barLowRow", Draw)
    ns.OnSetting("barKeepInInstance", Draw)
    ns.OnSetting("stripAmmoFull", Draw)
    Draw()
end
