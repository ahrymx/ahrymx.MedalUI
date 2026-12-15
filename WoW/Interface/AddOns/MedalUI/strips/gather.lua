-- Dual gathering (2026-12-06, the user's: "a button ... to switch on dual
-- gathering mode, which automatically switches between find ore and find
-- herbs every x yards"): while it is on, Find Herbs and Find Minerals take
-- turns on the minimap, one switch every gatherYards yards (as the crow
-- flies from where the last switch was made). The Zone tab's column has
-- its button (strips/zone.lua); the distance is on the Zone tab's options.
--
-- The game tracks one of the two at a time on Forever. A switch is
-- C_Minimap.SetTracking, which casts the tracking spell, so it takes the
-- global cooldown: none is made in combat, while casting or channelling,
-- dead, on a flight or stealthed; one held back is made as soon as they
-- end. In a form it is tried, and not again in that form if the game
-- refuses it there. Tried
-- in game (2026-12-06): a switch from a timer, with no key or click, is
-- allowed. A client that tracks both at once has no need of it: while both
-- are on, the mode does nothing.
--
-- On or off is the character's (MedalUICharDB.gatherDual): a character
-- without both spells has the button dim, its tooltip saying why.
local _, ns = ...
local Tr = ns.L

local G = {}
ns.gather = G

local HERBS, MINERALS = 2383, 2580      -- Find Herbs, Find Minerals
local TICK = 0.5                        -- how often the distance is looked at

local ticker, mark                      -- the ticker while on; where the last switch was: { cont, x, y }

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id)) or nil
end

local function Info(i)
    local a, _, c = C_Minimap.GetTrackingInfo(i)
    if type(a) == "table" then return a.name, a.active, a.spellID end
    return a, c, nil
end

-- the two tracking types' indexes, and whether each is on (nil: not known)
function G.Types()
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.SetTracking) then return end
    local herbName, oreName = SpellName(HERBS), SpellName(MINERALS)
    local herb, ore
    for i = 1, C_Minimap.GetNumTrackingTypes() do
        local name, active, spell = Info(i)
        if spell == HERBS or (name ~= nil and name == herbName) then
            herb = { index = i, name = name, active = active and true or false }
        elseif spell == MINERALS or (name ~= nil and name == oreName) then
            ore = { index = i, name = name, active = active and true or false }
        end
    end
    return herb, ore
end

function G.Can()
    local herb, ore = G.Types()
    return herb ~= nil and ore ~= nil
end

function G.On()
    return type(MedalUICharDB) == "table" and MedalUICharDB.gatherDual == true
end

local function Yards()
    local y = tonumber(ns.db.gatherYards) or 100
    return math.max(20, y)
end

-- where you stand: continent, and yards (the Guide's measure)
local function Here()
    local me = ns.questGuide and ns.questGuide.Me
    if not me then return end
    return me()
end

-- A form is not held back by itself (2026-12-06, the user's report: held
-- "form" all the way, in a form; then "it should work in wolf/druid
-- forms"). A switch made shows as on only once its cast is done, later in
-- a form than out of one, so it is waited for (the game's tracking event,
-- or a look each tick) up to WAIT seconds; not on by then, it is tried
-- again AGAIN seconds on. Refused only on the game's own error that the
-- form forbids it, said just after: then not tried again in that form
-- until it changes.
local WAIT, AGAIN = 3, 3
local pending                           -- a switch made, waited for: { index, form, name, at }
local refused                           -- the form a switch was refused in
local rest                              -- no switch tried before this time (GetTime)

local function Form() return GetShapeshiftForm and GetShapeshiftForm() or 0 end

-- /mui gather log: each attempt and its outcome in the chat, this session
local logging, lastHeld
local function Log(...)
    if logging then print("|cffe8c96eMedalUI gather|r", format("%.1f", GetTime()), ...) end
end

-- a state or cast that a tracking spell cannot be cast in, or that one
-- would spoil
local function Held()
    if InCombatLockdown() or UnitAffectingCombat("player") then return "combat" end
    if UnitIsDeadOrGhost("player") then return "dead" end
    if UnitOnTaxi and UnitOnTaxi("player") then return "flight" end
    if UnitCastingInfo and UnitCastingInfo("player") then return "casting" end
    if UnitChannelInfo and UnitChannelInfo("player") then return "channelling" end
    if IsStealthed and IsStealthed() then return "stealth" end
    if refused then
        if Form() == refused then return "form" end
        refused = nil
    end
    if rest and GetTime() < rest then return "waiting" end
    -- the global cooldown: the tracking spell's own cooldown shows it, while
    -- it lasts (a start in the past and a duration of the GCD's length)
    local start, duration
    if C_Spell and C_Spell.GetSpellCooldown then
        local cd = C_Spell.GetSpellCooldown(HERBS)
        if cd then start, duration = cd.startTime, cd.duration end
    elseif GetSpellCooldown then
        start, duration = GetSpellCooldown(HERBS)
    end
    if start and duration and not ns.IsSecret(start) and not ns.IsSecret(duration)
        and start > 0 and duration > 0 and duration <= 2 and start + duration > GetTime() then
        return "cooldown"
    end
    return false
end

local function Active(index) return select(2, Info(index)) and true or false end

-- where the next walk is measured from: here, the switch made
local function Mark()
    local cont, x, y = Here()
    mark = cont and { cont, x, y } or nil
    pending = nil
    if ns.side then ns.side.Changed() end
end

-- the other one turned on (herbs when neither is). On at once, it is
-- marked; else waited for (pending, above)
function G.Switch()
    local herb, ore = G.Types()
    if not (herb and ore) or (herb.active and ore.active) then return false end
    local to = herb.active and ore or herb
    -- waited for before the call: the game's error may come during it
    local p = { index = to.index, form = Form(), name = to.name, at = GetTime() }
    pending = p
    Log("switch to", to.name, "form=" .. p.form)
    local ok, err = pcall(C_Minimap.SetTracking, to.index, true)
    if not ok then
        Log("error: " .. tostring(err))
        pending = nil
        return false
    end
    if pending == p and Active(to.index) then
        Log("on at once")
        Mark()
    end
    return true
end

local function Tick()
    if not G.On() then return end
    if pending then
        local p = pending
        if Active(p.index) then
            Log(p.name, format("on after %.1fs", GetTime() - p.at))
            Mark()
            return
        end
        if GetTime() - p.at < WAIT then return end
        Log(p.name, "not on after " .. WAIT .. "s; again in " .. AGAIN .. "s")
        pending, rest = nil, GetTime() + AGAIN
    end
    local cont, x, y = Here()
    if not cont then return end
    if not mark or mark[1] ~= cont then
        mark = { cont, x, y }
        return
    end
    local dx, dy = x - mark[2], y - mark[3]
    if dx * dx + dy * dy < Yards() * Yards() then return end
    local held = Held()
    if held ~= lastHeld then
        Log("far enough;", held and ("held: " .. held) or "free")
        lastHeld = held
    end
    if held then return end
    G.Switch()
end
G.Tick = Tick

-- how far you have gone since the last switch, in yards (nil: not known)
function G.Gone()
    local cont, x, y = Here()
    if not (cont and mark and mark[1] == cont) then return end
    return math.sqrt((x - mark[2]) ^ 2 + (y - mark[3]) ^ 2)
end

local function Run()
    if G.On() and G.Can() then
        if not ticker then
            mark = nil
            ticker = C_Timer.NewTicker(TICK, Tick)
        end
    elseif ticker then
        ticker:Cancel()
        ticker, mark = nil, nil
    end
end
G.Run = Run

function G.Toggle()
    if not G.Can() then
        if UIErrorsFrame then
            UIErrorsFrame:AddMessage("MedalUI: " .. Tr["dual gathering needs Find Herbs and Find Minerals."], 1, 0.82,
                0)
        end
        return
    end
    MedalUICharDB = MedalUICharDB or {}
    MedalUICharDB.gatherDual = not G.On() or nil
    Run()
    -- on: the first switch at once, so the click shows it took
    pending, refused, rest = nil, nil, nil
    if G.On() and not Held() then G.Switch() end
end

-- the Zone tab's column button
function G.Tip()
    local title = Tr["Dual gathering"]
    if not G.Can() then
        return title, Tr["Needs Find Herbs and Find Minerals (Herbalism and Mining): switches between them as you go."]
    end
    local herb, ore = G.Types()
    local now = herb.active and herb.name or ore.active and ore.name or Tr["neither"]
    if not G.On() then
        return title, format(Tr["Switch between Find Herbs and Find Minerals every %d yards. Now: %s."], Yards(), now)
    end
    local gone = G.Gone()
    return title, format(Tr["On: the other one every %d yards (%s so far). Now: %s. Click: off."], Yards(),
        gone and format("%d", gone) or "-", now)
end

-- /mui gather: what the mode sees, to find why it does not switch;
-- /mui gather log: its attempts in the chat, until said again
function G.Report(word)
    if word == "log" then
        logging = not logging
        lastHeld = nil
        print("|cffe8c96eMedalUI gather|r", "log " .. (logging and "on" or "off"))
        return
    end
    local function say(...) print("|cffe8c96eMedalUI gather|r", ...) end
    local herb, ore = G.Types()
    local n = C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetNumTrackingTypes() or 0
    for i = 1, n do
        local name, active, spell = Info(i)
        say(i, tostring(name), "spell=" .. tostring(spell), "on=" .. tostring(active))
    end
    say("herbs=" .. tostring(herb and herb.index), "minerals=" .. tostring(ore and ore.index),
        "names=" .. tostring(SpellName(HERBS)) .. "/" .. tostring(SpellName(MINERALS)))
    say("on=" .. tostring(G.On()), "can=" .. tostring(G.Can()), "ticking=" .. tostring(ticker ~= nil),
        "every=" .. Yards(), "held=" .. tostring(Held()), "form=" .. Form(),
        "refused=" .. tostring(refused), "pending=" .. tostring(pending and pending.index))
    local cont, x, y = Here()
    say("here=" .. tostring(cont) .. (x and format(" %.0f,%.0f", x, y) or ""),
        "mark=" .. (mark and format("%s %.0f,%.0f", tostring(mark[1]), mark[2], mark[3]) or "none"),
        "gone=" .. tostring(G.Gone() and format("%.0f", G.Gone())))
end

-- the switch waited for: on now (the game's tracking event), or refused
-- by the form (the game's error, just after it)
local FORM_ERRORS = { "SPELL_FAILED_NOT_SHAPESHIFT", "ERR_CANT_DO_THAT_WHILE_SHAPESHIFTED",
    "SPELL_FAILED_ONLY_SHAPESHIFT", "ERR_NOT_WHILE_SHAPESHIFTED" }
local function FormError(text)
    for _, k in ipairs(FORM_ERRORS) do
        if _G[k] == text then return true end
    end
    return false
end
function G.Error(_, a, b)
    local p = pending
    if not (p and GetTime() - p.at < 1.5) then return end
    local text = type(b) == "string" and b or a
    if type(text) ~= "string" or ns.IsSecret(text) or not FormError(text) then return end
    Log(p.name, "refused in form " .. p.form .. ": " .. text)
    pending = nil
    if p.form > 0 then refused = p.form else rest = GetTime() + AGAIN end
end
ns.On("UI_ERROR_MESSAGE", G.Error)

ns.On("PLAYER_LOGIN", Run)
ns.On("SPELLS_CHANGED", Run)
ns.On("MINIMAP_UPDATE_TRACKING", function()
    if pending and Active(pending.index) then
        Log(pending.name, format("on after %.1fs (event)", GetTime() - pending.at))
        Mark()
    end
    if ns.side then ns.side.Changed() end
end)
