-- The class resource in the action bar's lower row: combo points, holy
-- power, chi, soul shards, arcane charges, essence or runes, or vigor
-- charges while on a dragonriding mount, as one segment each across the row.
-- A class or spec without one (or a druid out of cat form) leaves the row
-- empty when unmounted. The cast bar (bars/cast.lua) covers it while the
-- player casts.
--
-- The current value may be secret (Forever, retail), and Lua cannot compare
-- a secret. So every segment is a status bar spanning one point of the
-- resource, i-1 to i, and is handed the whole value: the bar clamps it, so
-- segment i is full exactly when the value reaches i, without a comparison.
-- The count of segments is the resource's maximum, which is read as a plain
-- number where the client gives one and otherwise taken from Blizzard's
-- usual maximum below.
--
-- (2026-12-07, the user's: "track extra class resources such as Maelstrom
-- Weapon") a buff's stacks count as one too: an Enhancement shaman's
-- Maelstrom Weapon, its applications handed to the segments as a power's
-- value is (a secret too). Shown while the character has it (the talent or
-- rune known, or the buff seen this session); its maximum the usual one,
-- raised to MAX_SEGMENTS once more stacks than that are read.
--
-- (2026-12-07, the user's pick D1 of /workspace/castbar-resource-D.png)
-- barCastOver "both": while you cast, the segments stay over the cast, the
-- power's colour first. Where the cast's fill has reached, the segments
-- are tinted toward its colour (a lit one TINT_LIT of the way, an unlit
-- one TINT_SPENT, so the cast still reads across the row; both on Cast
-- Bars > Long Resource Bar > Class Resource: barCastTint, barCastSpent); the cast's
-- words and its edge stay on top, its own fill and ink are put away. The
-- tint follows the fill's edge by an anchor (a clip frame whose right is
-- the fill's), so a cast whose time is secret moves it too. Only with the
-- class resource shown, under the cast (not parted from it in Edit Mode).
--
-- (2026-12-07, the user's: "could the swing timer and class resource both be
-- turned on simultaneously?") barSwingUnder (Forever): the swing timer runs
-- under the segments, unseen (bars/lowrow.lua), and tints them the same way
-- up to its fill's edge, in its own colour; while a cast shows over them
-- the cast's tint takes the row (the swing's fading as the cast's comes).
local _, ns = ...

local P = Enum and Enum.PowerType or {}
-- power type, its usual maximum, its colour, and the spec or form it needs.
-- (2026-12-07, the user's: "washed out in class resource mode"; their pick C
-- of /workspace/resource-palette-sheet.png, "follows class") the colours the
-- game gives each power on its own bars, full, not the pale ones before
local POWERS = {
    ROGUE = { P.ComboPoints or 4, 5, { 1.00, 0.96, 0.41 } },
    DRUID = { P.ComboPoints or 4, 5, { 1.00, 0.96, 0.41 }, cat = true },
    PALADIN = { P.HolyPower or 9, 5, { 0.95, 0.90, 0.60 } },
    MONK = { P.Chi or 12, 5, { 0.71, 1.00, 0.92 }, spec = 3 },
    WARLOCK = { P.SoulShards or 7, 5, { 0.50, 0.32, 0.55 } },
    MAGE = { P.ArcaneCharges or 16, 4, { 0.10, 0.10, 0.98 }, spec = 1 },
    EVOKER = { P.Essence or 19, 5, { 0.40, 0.80, 0.76 } },
    DEATHKNIGHT = { P.Runes or 5, 6, { 0.77, 0.12, 0.23 } },
}
-- an empty point: its colour this dark, in its hue (was 0.22, grey)
local EMPTY = 0.18
-- (2026-12-07, the user's: "Implement the main stackable buffs, and ... a
-- list in long resource bar options the player can choose from. Also add
-- the general option as a field in the list") the buffs whose stacks the
-- row can count, each picked on Cast Bars > Long Resource Bar > Class
-- Resource (barStackBuffs; ns.StackBuffOn): its class, its spells (the
-- buff, by client), the spells that give it (talents, runes), its English
-- name (a last way to find it), its usual maximum, its colour, the spec it
-- needs, and its signal in combat. Each found by its id or its name; the
-- signal learns its own numbers out of combat (Calibrate), so the per
-- stack here is only its first guess.
--   maelstrom    each stack 20% off Lightning Bolt's cost and cast time
--                (ProcDoc reads it so)
--   arcaneBlast  each stack raises Arcane Blast's cost (a debuff on you in
--                some clients: harmful looked at too)
--   serendipity  each stack 20% off Greater Heal's and Prayer of Healing's
--                cast time
--   waterShield  (2026-12-07, the user's: "add water shield ... as a
--                alternative to maelstrom") a Restoration shaman's orbs; no
--                signal (nothing it changes is seen), so in combat only
--                where the game shows your buffs
-- And the player's own (custom: barStackCustom, a name or a spell id;
-- barStackCustomMax): no signal, so in combat only where the game shows it.
local STACKS = {
    { id = "maelstrom", class = "SHAMAN", label = "Maelstrom Weapon",
        buffs = { 344179, 53817, 408505 }, known = { 187880, 51528, 51529, 51530, 51531, 51532, 408498 },
        english = { "Maelstrom Weapon" }, max = 5, color = { 0.00, 0.50, 1.00 }, spec = 2,
        signal = { spells = { 403 }, per = 0.2, cost = true, cast = true } },
    { id = "arcaneBlast", class = "MAGE", label = "Arcane Blast", harmful = true,
        buffs = { 36032, 400573 }, known = { 400574 }, english = { "Arcane Blast" },
        max = 4, color = { 0.78, 0.52, 1.00 },
        signal = { spells = { 400574, 30451 }, per = -1.75, cost = true } },
    { id = "serendipity", class = "PRIEST", label = "Serendipity",
        buffs = { 413247 }, known = { 413248 }, english = { "Serendipity" },
        max = 3, color = { 0.98, 0.92, 0.62 },
        signal = { spells = { 2060, 596 }, per = 0.2, cast = true } },
    { id = "waterShield", class = "SHAMAN", label = "Water Shield",
        buffs = { 52127, 24398, 33736, 52129, 52131, 52134, 52136, 52138, 57960 },
        known = { 52127, 24398, 33736, 52129, 52131, 52134, 52136, 52138, 57960 },
        english = { "Water Shield" }, max = 3, color = { 0.30, 0.80, 0.95 }, spec = 3,
        -- (2026-12-10, the user's: "showing as 3 segments again ... should
        -- grow to four with sustaining totem") gear that adds to its most,
        -- read off what is worn: the Totem of Sustaining, one more
        gear = { [23200] = 1 } },
}
ns.RESOURCE_STACKS = STACKS
local CUSTOM_COLOR = { 0.90, 0.75, 0.35 }


-- the tints' defaults (barCastTint, barCastSpent: percents)
local TINT_LIT, TINT_SPENT = 25, 55
local function Pct(key, default)
    local v = tonumber(ns.db and ns.db[key]) or default
    return math.max(0, math.min(100, v)) / 100
end
local ENERGY = P.Energy or 3
local MAX_SEGMENTS, SEGMENT_GAP = 10, 1
local VIGOR_COLOR = { 0.20, 0.70, 0.95 }
local VIGOR_SPELLS = { 372610, 372608 }   -- Skyward Ascent, Surge Forward

local function Active(p)
    if p.spec and GetSpecialization then
        local spec = GetSpecialization()
        if not ns.IsSecret(spec) and spec ~= p.spec then return false end
    end
    if p.cat then
        local kind = UnitPowerType("player")
        if not ns.IsSecret(kind) and kind ~= ENERGY then return false end
    end
    return true
end

-- The segment count: the client's maximum when it is a plain number, the
-- usual one when it is secret, none when the client has no such resource.
local function Count(p)
    local max = UnitPowerMax("player", p[1])
    if ns.IsSecret(max) then return p[2] end
    return math.min(MAX_SEGMENTS, max or 0)
end

-- the buff's stacks (0 without it; may be secret), and whether it is on.
-- (2026-12-07, in game: Forever's Maelstrom Weapon is none of the ids
-- known here, its five stacks not read) by its id where one is known,
-- else found among your buffs by its name (the names of the buff's and
-- the talent's or rune's spells, as this client has them, and its English
-- one); its id then kept for the next look
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(id) end
    return GetSpellInfo and (GetSpellInfo(id)) or nil
end
local function Names(a)
    if a.names then return a.names end
    local names, any = {}, false
    for _, list in ipairs({ a.buffs, a.known }) do
        for _, id in ipairs(list) do
            local n = SpellName(id)
            if type(n) == "string" and not ns.IsSecret(n) then names[n], any = true, true end
        end
    end
    for _, n in ipairs(a.english or {}) do names[n] = true end
    if any then a.names = names end         -- (none yet: the spells' data not loaded; asked again)
    return names
end
local function Plain(v) return v ~= nil and not ns.IsSecret(v) end

-- ------------------------------------------- which buffs count, and when
-- (2026-12-07, the user's pick B of /workspace/stackbuffs-ledger-B.png:
-- "primary/secondary checkboxes for spells (only per spec per character)")
-- a buff is counted on a talent group (Primary, Secondary) or, on a client
-- whose class has specs to choose (GetNumSpecializations two or more), on
-- a spec: the character's own (MedalUICharDB.stackBuffs[id][slot]). One
-- not set there follows the profile's older picks (barStackBuffs; unset,
-- the built-in ones on, the player's own not).
local function Number(fn, ...)
    if not fn then return end
    local ok, v = pcall(fn, ...)
    if ok and Plain(v) and type(v) == "number" then return v end
end
local function SpecInfo() return C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo
    or GetSpecializationInfo end
-- the slots (each { label }), and the one the character is on now
function ns.StackSlots()
    local n = Number(GetNumSpecializations) or 0
    if n >= 2 and SpecInfo() then
        local out = {}
        for i = 1, n do
            local ok, _, name = pcall(SpecInfo(), i)
            out[i] = { label = ok and Plain(name) and name or tostring(i) }
        end
        local now = Number(C_SpecializationInfo and C_SpecializationInfo.GetSpecialization)
            or Number(GetSpecialization) or 1
        return out, now, "spec"
    end
    local L = ns.L
    local now = Number(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)
        or Number(GetActiveSpecGroup) or Number(GetActiveTalentGroup) or 1
    return { { label = L["Primary"] }, { label = L["Secondary"] } }, now, "group"
end
local function Picked(id)
    local t = ns.db and ns.db.barStackBuffs
    local v
    if type(t) == "table" then v = t[id] end
    if v == nil then return not ns.IsStackOwn(id) end
    return v == true
end
local function Mine()
    local db = type(MedalUICharDB) == "table" and MedalUICharDB.stackBuffs
    return type(db) == "table" and db or nil
end
-- whether a buff's stacks are counted on a slot (the one now, unless named)
function ns.StackBuffOn(id, slot)
    slot = slot or select(2, ns.StackSlots())
    local mine = Mine()
    local c = mine and mine[id]
    if type(c) == "table" and c[slot] ~= nil then return c[slot] == true end
    return Picked(id)
end
local stackHeard = {}
function ns.OnStackBuffs(fn) stackHeard[#stackHeard + 1] = fn end
function ns.SetStackBuffOn(id, slot, on)
    MedalUICharDB = type(MedalUICharDB) == "table" and MedalUICharDB or {}
    local t = type(MedalUICharDB.stackBuffs) == "table" and MedalUICharDB.stackBuffs or {}
    MedalUICharDB.stackBuffs = t
    t[id] = type(t[id]) == "table" and t[id] or {}
    t[id][slot] = on and true or false
    for _, fn in ipairs(stackHeard) do fn(id, slot, on) end
end
-- a buff of one stack may say none
local function OneAtLeast(n)
    if n == nil then return 1 end
    if Plain(n) and n == 0 then return 1 end
    return n
end
local function Stacks(a)
    local U = C_UnitAuras
    if U and U.GetPlayerAuraBySpellID then
        local ids = a.buffs
        if a.found then
            ids = { a.found }
            for _, id in ipairs(a.buffs) do if id ~= a.found then ids[#ids + 1] = id end end
        end
        for _, id in ipairs(ids) do
            local ok, d = pcall(U.GetPlayerAuraBySpellID, id)
            if ok and d then return OneAtLeast(d.applications), true end
        end
    end
    local names = Names(a)
    local function Ours(id, name)
        if Plain(id) then
            if id == a.found then return true end
            for _, b in ipairs(a.buffs) do if b == id then return true end end
        end
        return Plain(name) and names[name] == true
    end
    for _, filter in ipairs(a.harmful and { "HELPFUL", "HARMFUL" } or { "HELPFUL" }) do
        if U and U.GetAuraDataByIndex then
            for i = 1, 40 do
                local ok, d = pcall(U.GetAuraDataByIndex, "player", i, filter)
                if not ok or not d then break end
                if Ours(d.spellId, d.name) then
                    if Plain(d.spellId) then a.found = d.spellId end
                    return OneAtLeast(d.applications), true
                end
            end
        else
            local get = filter == "HELPFUL" and UnitBuff or UnitDebuff
            for i = 1, get and 40 or 0 do
                local name, _, count, _, _, _, _, _, _, id = get("player", i)
                if not name then break end
                if Ours(id, name) then
                    if Plain(id) then a.found = id end
                    return OneAtLeast(count), true
                end
            end
        end
    end
    return 0, false
end

-- ------------------------------------------------- the stacks in combat
-- (2026-12-07, in game: "it seems to be protected by combat") Forever keeps
-- your buffs from addons in combat. Out of it the buff is read as it is,
-- and what its signal's spell costs and takes to cast with none on is
-- worked out from what they are now (base), and, once a base is known,
-- how much one stack moves them (per, each its own); in it, the stacks
-- are how far each has moved, per stack: the fewer of the two, so a
-- Clearcasting (cheaper only) or a haste (faster only) is not taken for
-- stacks.
local MANA_TYPE = P.Mana or 0
local function Restricted()
    local S = C_Secrets
    if S and S.ShouldAurasBeSecret then
        local ok, v = pcall(S.ShouldAurasBeSecret)
        if ok and Plain(v) then return v == true end
    end
    return InCombatLockdown and InCombatLockdown() or false
end
local function ManaCost(id)
    local get = C_Spell and C_Spell.GetSpellPowerCost or GetSpellPowerCost
    if not get then return end
    local ok, costs = pcall(get, id)
    if not ok or type(costs) ~= "table" then return end
    for _, c in ipairs(costs) do
        if type(c) == "table" and (c.type == MANA_TYPE or c.name == "MANA") and Plain(c.cost) then return c.cost end
    end
end
local function CastTime(id)
    local t
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        t = ok and type(info) == "table" and info.castTime or nil
    elseif GetSpellInfo then
        t = select(4, GetSpellInfo(id))
    end
    if Plain(t) and type(t) == "number" then return t end
end
-- the signal's spell: the first of its spells the character has
local function SignalSpell(sg)
    for _, id in ipairs(sg.spells) do
        if (not IsPlayerSpell or IsPlayerSpell(id)) and (sg.cost and ManaCost(id) or sg.cast and CastTime(id)) then
            return id
        end
    end
end
-- each of its readings: { now, its learnt numbers }
local function Readings(sg, spell)
    sg.costL = sg.costL or { per = sg.per }
    sg.castL = sg.castL or { per = sg.per }
    local out = {}
    if sg.cost then out[#out + 1] = { ManaCost(spell), sg.costL } end
    if sg.cast then out[#out + 1] = { CastTime(spell), sg.castL } end
    return out
end
-- n stacks read as they are: none, the base; some, with a base, the per
-- stack (the same way as the guess, and no more than ten times it); some
-- and no base yet, the base from the guess
local function Calibrate(a, n)
    local sg = a.signal
    if not (sg and Plain(n)) then return end
    local spell = SignalSpell(sg)
    if not spell then return end
    if sg.spell ~= spell then sg.spell, sg.costL, sg.castL = spell, nil, nil end
    for _, r in ipairs(Readings(sg, spell)) do
        local now, l = r[1], r[2]
        if now then
            if n == 0 then
                if now > 0 then l.base = now end
            elseif l.base and l.base > 0 then
                local per = (1 - now / l.base) / n
                if per * sg.per > 0 and math.abs(per) <= math.abs(sg.per) * 10 then l.per = per end
            else
                local left = 1 - l.per * n
                if left > 0 and now > 0 then l.base = now / left end
            end
        end
    end
end
-- A buff's most: its usual, what worn gear adds (a.gear: item id = more,
-- the relic and weapon slots), and more where more were seen (a.n)
local GEAR_SLOTS = { 16, 17, 18 }
local function Most(a)
    local most = a.max
    if a.gear and GetInventoryItemID then
        for _, slot in ipairs(GEAR_SLOTS) do
            local id = GetInventoryItemID("player", slot)
            if Plain(id) and a.gear[id] then most = most + a.gear[id] end
        end
    end
    return math.min(MAX_SEGMENTS, math.max(most, a.n or 0))
end
local function FromSignal(a)
    local sg = a.signal
    local spell = sg and sg.spell
    if not spell then return end
    local most = Most(a)
    local best
    for _, r in ipairs(Readings(sg, spell)) do
        local now, l = r[1], r[2]
        if now and l.base and l.base > 0 and l.per ~= 0 then
            local n = math.floor((1 - now / l.base) / l.per + 0.5)
            n = math.max(0, math.min(most, n))
            best = best and math.min(best, n) or n
        end
    end
    return best
end
-- ------------------------------------------- the stacks from the CDM
-- (2026-12-07, the user's: "Wouldn't it be possible to use the CDM as the
-- API for the long resource bar?") Water Shield moves nothing an addon can
-- see in combat, but the game's Cooldown Manager reads your buffs there
-- itself. A buff tracked in its Tracked Buffs (or Tracked Bars) is found
-- among its items by its spells (out of combat, the item kept), and in
-- combat read off it: its icon shown, a stack at least; its aura data's
-- applications (CdmData) the number, else its count's text (empty under
-- two; secret in combat) through tonumber. The first segment lit by the icon alone, the
-- rest by the number (Set's floor), so a secret is never compared.
local CDM_VIEWERS = { "BuffIconCooldownViewer", "BuffBarCooldownViewer" }
local function CdmItems(v)
    if v.GetItemFrames then
        local ok, frames = pcall(v.GetItemFrames, v)
        if ok and type(frames) == "table" then return frames end
    end
    local out = {}
    if v.itemFramePool and v.itemFramePool.EnumerateActive then
        for item in v.itemFramePool:EnumerateActive() do out[#out + 1] = item end
    end
    return out
end
local function CdmMatches(a, item)
    local names = Names(a)
    for _, method in ipairs({ "GetSpellID", "GetBaseSpellID", "GetAuraSpellID" }) do
        local fn = item[method]
        local ok, id = false, nil
        if fn then ok, id = pcall(fn, item) end
        if ok and Plain(id) and type(id) == "number" then
            if id == a.found then return id end
            for _, list in ipairs({ a.buffs, a.known }) do
                for _, b in ipairs(list) do if b == id then return id end end
            end
            local n = SpellName(id)
            if Plain(n) and names[n] then return id end
        end
    end
    return false
end
local function CdmItem(a)
    if a.cdm and Restricted() then return a.cdm end
    a.cdm = nil
    for _, name in ipairs(CDM_VIEWERS) do
        local v = _G[name]
        if v then
            for _, item in ipairs(CdmItems(v)) do
                local hit = CdmMatches(a, item)
                if hit then
                    a.cdm = item
                    a.cdmSpell = type(hit) == "number" and hit or a.cdmSpell
                    return item
                end
            end
        end
    end
end
ns.StackCdmItem = CdmItem       -- (the harness's)

-- (2026-12-07, the user's: "build the assisted version") whether the
-- Cooldown Manager reads a buff for the row in combat: "tracked" (one of
-- its Tracked Buffs or Bars shows it), "untracked" (it could: its spell
-- among those the game offers it), "unavailable" (it cannot), or nil where
-- it does not matter (a client that never hides your buffs) or there is no
-- Cooldown Manager. MedalUI only asks: the player adds it there themselves
-- (ns.OpenCooldownManager), the Cooldown Manager's own data left untouched.
local CDM_CATEGORIES = { "TrackedBuff", "TrackedBar", "SpecAgnosticTracked" }
local function Offered(a)
    local V = C_CooldownViewer
    if not (V and V.GetCooldownViewerCategorySet and V.GetCooldownViewerCooldownInfo) then return nil end
    local E = Enum and Enum.CooldownViewerCategory or {}
    local names = Names(a)
    local function Ours(id)
        if not (Plain(id) and type(id) == "number") then return false end
        if id == a.found then return true end
        for _, list in ipairs({ a.buffs, a.known }) do
            for _, b in ipairs(list) do if b == id then return true end end
        end
        local n = SpellName(id)
        return Plain(n) and names[n] == true
    end
    for i, key in ipairs(CDM_CATEGORIES) do
        local cat = E[key] or (i == 1 and 2 or i == 2 and 3 or 6)
        local ok, ids = pcall(V.GetCooldownViewerCategorySet, cat, true)
        if ok and type(ids) == "table" then
            for _, cid in ipairs(ids) do
                local fine, info = pcall(V.GetCooldownViewerCooldownInfo, cid)
                if fine and type(info) == "table" then
                    if Ours(info.spellID) or Ours(info.overrideSpellID) or Ours(info.overrideTooltipSpellID) then
                        return true
                    end
                    for _, id in ipairs(type(info.linkedSpellIDs) == "table" and info.linkedSpellIDs or {}) do
                        if Ours(id) then return true end
                    end
                end
            end
        end
    end
    return false
end
local function HidesBuffs()
    local S = C_Secrets
    if not (S and S.HasSecretRestrictions) then return false end
    local ok, v = pcall(S.HasSecretRestrictions)
    return ok and v == true
end
function ns.StackCdmState(id)
    if not HidesBuffs() then return nil end
    local V = C_CooldownViewer
    if not V then return nil end
    if V.IsCooldownViewerAvailable then
        local ok, on = pcall(V.IsCooldownViewerAvailable)
        if ok and on == false then return nil end
    end
    local a = ns.StackEntry(id)
    if not a then return nil end
    if CdmItem(a) then return "tracked" end
    local offered = Offered(a)
    if offered == nil then return "untracked" end
    return offered and "untracked" or "unavailable"
end
-- the Cooldown Manager's settings, opened (loaded first where it waits)
function ns.OpenCooldownManager()
    if not _G.CooldownViewerSettings and C_AddOns and C_AddOns.LoadAddOn then
        pcall(C_AddOns.LoadAddOn, "Blizzard_CooldownViewer")
    end
    local f = _G.CooldownViewerSettings
    if not f then return end
    if not f:IsShown() then
        if ShowUIPanel then ShowUIPanel(f) else f:Show() end
    end
    return f
end
local function CountOf(text) return tonumber("0" .. text) end
-- (2026-12-07, in game: one segment lit for Water Shield's two, the text's
-- secret not made a number) the item's own aura data (Blizzard_
-- CooldownViewer's GetAuraDataCached: the AuraData it read itself), its
-- applications a number, secret in combat, handed to the segments as it is
local function CdmData(item)
    local d
    if item.GetAuraDataCached then
        local ok, got = pcall(item.GetAuraDataCached, item)
        if ok then d = got end
    end
    if d == nil then d = rawget(item, "auraDataCached") end
    if type(d) ~= "table" then return end
    local ok, n = pcall(function() return d.applications end)
    if ok then return n end
end
-- n (may be secret) and whether the buff is up; nil where the CDM has none
local function FromCdm(a)
    local item = CdmItem(a)
    if not item then return end
    local ok, up = pcall(item.IsShown, item)
    if not (ok and Plain(up)) then return end
    if not up then return 0, false end
    local n = CdmData(item)
    if ns.IsSecret(n) then return n, true end
    if Plain(n) and type(n) == "number" then return math.max(1, n), true end
    local fs = item.Applications and item.Applications.Applications or item.Icon and item.Icon.Applications
    if not (fs and fs.GetText) then return 1, true end
    local got, text = pcall(fs.GetText, fs)
    if not got then return end
    if Plain(text) then
        if text == "" then return 1, true end
        local shown = tonumber(text)
        return shown and math.max(1, shown) or 1, true
    end
    local fine, count = pcall(CountOf, text)
    if not fine then return end
    return count, true
end

-- the stacks: the buff's own while it can be read; in combat the CDM's
-- where it tracks the buff, else the signal's; and whether its first
-- segment is lit regardless (a secret number from the CDM)
-- (and how it was read: "aura", "cdm" or "signal", for its sounds; and,
-- the CDM's a secret, a plain count for them: the signal's estimate)
-- (2026-12-07, the user's: "the sound effects have stopped working
-- entirely") a secret count cannot be compared, so no gain nor full was
-- heard while the CDM's was shown: the signal still read beside it
local function Read(a)
    if not Restricted() then
        CdmItem(a)                      -- (kept for the fight)
        local n, on = Stacks(a)
        if Plain(n) then Calibrate(a, on and n or 0) end
        return n, on, nil, "aura"
    end
    local cn, con = FromCdm(a)
    if con ~= nil then
        if Plain(cn) then return cn, con, false, "cdm" end
        local guess = FromSignal(a)
        return cn, con, con, "cdm", guess
    end
    local n = FromSignal(a)
    if n then return n, n > 0, nil, "signal" end
    local sn, son = Stacks(a)
    return sn, son, nil, "aura"
end

-- (Forever: one "spec", the class, every tree open) the spec not asked
-- where the class has fewer than two; its spells known then say
local function BySpec()
    if not GetSpecialization then return false end
    local n = GetNumSpecializations and GetNumSpecializations()
    return not (Plain(n) and type(n) == "number" and n < 2)
end
local function AuraActive(a)
    if a.custom or a.seen then return true end
    if a.spec and BySpec() then
        local spec = GetSpecialization()
        if not ns.IsSecret(spec) and spec ~= a.spec then return false end
        if not ns.IsSecret(spec) then return true end
    end
    if IsPlayerSpell then
        for _, id in ipairs(a.known) do if IsPlayerSpell(id) then return true end end
    end
    return false
end

-- (2026-12-09, the user's: "remove the text field, instead make it fully
-- interactive via the /cdm menu (drag and drop), for custom buffs") the
-- player's own buffs: barStackCustom a list, each { id, name, max } (its
-- name or spell id, its segments), added by dropping a buff on the
-- Cooldown Manager's Resource bar tray (cooldowns/stacktray.lua) or a
-- spellbook spell on the ledger. Before, it was one name (a string, its
-- segments barStackCustomMax): read as a list of that one, its id
-- "custom" so the ticks kept under it still count.
local OWN_MOST = 6                      -- the tray's room
ns.STACK_OWN_MOST = OWN_MOST
local function Trim(text) return (text:gsub("^%s+", ""):gsub("%s+$", "")) end
local function Segs(n) return math.max(1, math.min(MAX_SEGMENTS, tonumber(n) or 5)) end
function ns.IsStackOwn(id)
    return id == "custom" or type(id) == "string" and id:sub(1, 4) == "own:"
end
-- the list as kept (a copy: change it, then ns.SetStackOwns)
function ns.StackOwns()
    local v, out = ns.db and ns.db.barStackCustom, {}
    if type(v) == "string" then
        local text = Trim(v)
        if text ~= "" then out[1] = { id = "custom", name = text, max = Segs(ns.db.barStackCustomMax) } end
    elseif type(v) == "table" then
        for _, e in ipairs(v) do
            if type(e) == "table" and type(e.name) == "string" and Trim(e.name) ~= "" then
                out[#out + 1] = { id = e.id or ("own:" .. Trim(e.name)), name = Trim(e.name), max = Segs(e.max) }
            end
        end
    end
    return out
end
function ns.SetStackOwns(list) ns.SetOption("barStackCustom", list) end
-- (2026-12-11, the user's: "the resource sound effect should have a mute
-- tickbox beside its enable tickbox") a buff's sounds muted, by its id
-- (barStackMuted: { [id] = true }), the others' still heard
function ns.StackMuted(id)
    local t = ns.db and ns.db.barStackMuted
    return type(t) == "table" and id ~= nil and t[id] == true or false
end
function ns.SetStackMuted(id, on)
    local t = {}
    local old = ns.db and ns.db.barStackMuted
    if type(old) == "table" then for k, v in pairs(old) do t[k] = v end end
    t[id] = on and true or nil
    ns.SetOption("barStackMuted", next(t) and t or false)
end
local function OwnOf(id)
    for i, e in ipairs(ns.StackOwns()) do if e.id == id then return e, i end end
end
ns.StackOwnOf = function(id) return (OwnOf(id)) end
-- one added by its name: last in the list, ticked where it counts now
-- (unless it was ticked somewhere before); its id, or nil (the list full,
-- no name). One there already keeps its place and its ticks.
function ns.AddStackOwn(name)
    if type(name) ~= "string" or Trim(name) == "" then return nil end
    name = Trim(name)
    local list = ns.StackOwns()
    for _, e in ipairs(list) do
        if e.name:lower() == name:lower() then return e.id end
    end
    if #list >= OWN_MOST then return nil end
    local id = "own:" .. name
    list[#list + 1] = { id = id, name = name, max = 5 }
    ns.SetStackOwns(list)
    local slots, now = ns.StackSlots()
    local any = false
    for i in ipairs(slots) do
        local mine = type(MedalUICharDB) == "table" and type(MedalUICharDB.stackBuffs) == "table"
            and MedalUICharDB.stackBuffs[id]
        if type(mine) == "table" and mine[i] ~= nil then any = true end
    end
    if not any then ns.SetStackBuffOn(id, now, true) end
    return id
end
function ns.RemoveStackOwn(id)
    local list = ns.StackOwns()
    local _, i = OwnOf(id)
    if not i then return false end
    table.remove(list, i)
    ns.SetStackOwns(list)
    return true
end
-- its segments moved by d (1 to MAX_SEGMENTS)
function ns.StepStackOwn(id, d)
    local list = ns.StackOwns()
    local _, i = OwnOf(id)
    if not i then return end
    list[i].max = Segs(list[i].max + d)
    ns.SetStackOwns(list)
    return list[i].max
end

-- an own buff as an entry (kept while its name and segments stay)
local owned = {}
local function Own(e)
    local key = e.name .. "/" .. e.max
    local a = owned[e.id]
    if not (a and a.key == key) then
        local n = tonumber(e.name)
        a = { id = e.id, custom = true, harmful = true, label = e.name, buffs = { n }, known = {},
            english = not n and { e.name } or nil, max = e.max, color = CUSTOM_COLOR, key = key }
        owned[e.id] = a
    end
    return a
end
-- the own ones ticked where the character is now, in the list's order
local function Owns()
    local out = {}
    for _, e in ipairs(ns.StackOwns()) do
        if ns.StackBuffOn(e.id) then out[#out + 1] = Own(e) end
    end
    return out
end

-- (2026-12-07, the user's: "open cdm, drag a buff into the ... field, and
-- it automatically registers") an own buff taken from a spell: by its
-- name (the Cooldown Manager's item often names its talent's id, not the
-- aura's; the name matches both). thing: a spell id, or the Cooldown
-- Manager's item. Its id, or false when it has no name to take (or the
-- list is full).
function ns.TakeStackOwn(thing)
    local name
    if type(thing) == "number" then
        name = SpellName(thing)
    elseif type(thing) == "table" then
        for _, method in ipairs({ "GetAuraSpellID", "GetSpellID", "GetBaseSpellID" }) do
            local fn = thing[method]
            local ok, id = false, nil
            if fn then ok, id = pcall(fn, thing) end
            if ok and Plain(id) and type(id) == "number" and id > 0 then
                local n = SpellName(id)
                if Plain(n) and type(n) == "string" and n ~= "" then name = n break end
            end
        end
    end
    if not (Plain(name) and type(name) == "string" and name ~= "") then return false end
    return ns.AddStackOwn(name) or false
end

-- The Cooldown Manager's settings drag their own icon, nothing on the
-- cursor (CooldownViewerDraggedItem_Pickup), and announce the start
-- (EventRegistry "CooldownViewerSettings.BeginOrderChange": the item, and
-- the button whose next release it ignores, a drag begun by a click). The
-- item is carried until a release as its own: the left drops it, the right
-- cancels. Only heard: nothing of Blizzard's is called or written.
-- ns.OnCdmCarry(fn): fn(item, "carry"), then fn(item, "drop") or
-- fn(item, "cancel") (the drop's listeners each look for the mouse on them).
local carried, carryEat
local carryFns = {}
function ns.OnCdmCarry(fn) carryFns[#carryFns + 1] = fn end
function ns.CdmCarried() return carried end
local function Tell(item, what)
    for _, fn in ipairs(carryFns) do
        local ok, err = pcall(fn, item, what)
        if not ok and geterrorhandler then geterrorhandler()(err) end
    end
end
local function CdmItemOf(...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) == "table" and v.GetCooldownID then return v, select(i + 1, ...) end
    end
end
function ns.CdmCarry(...)
    local item, eat = CdmItemOf(...)
    if not item then return end
    carried, carryEat = item, eat
    Tell(item, "carry")
end
function ns.CdmRelease(button)
    if not carried then return end
    if carryEat and carryEat == button then carryEat = nil return end
    local item = carried
    carried, carryEat = nil, nil
    Tell(item, button == "LeftButton" and "drop" or "cancel")
end
if EventRegistry and EventRegistry.RegisterCallback then
    EventRegistry:RegisterCallback("CooldownViewerSettings.BeginOrderChange", function(...) ns.CdmCarry(...) end, ns)
end
do
    local up = CreateFrame("Frame")
    up:RegisterEvent("GLOBAL_MOUSE_UP")
    up:SetScript("OnEvent", function(_, _, button) ns.CdmRelease(button) end)
end

-- a buff's entry by its id (the player's own: while it is named)
function ns.StackEntry(id)
    if ns.IsStackOwn(id) then
        local e = OwnOf(id)
        return e and Own(e) or nil
    end
    for _, e in ipairs(STACKS) do if e.id == id then return e end end
end

-- (2026-12-07, in game: Water Shield's icon a question mark, none of its
-- ids this client's) a buff's icon: from the spell it was found by (its
-- buff seen, the Cooldown Manager's item for it), else its ids, else its
-- names (a spell the character knows answers by its name too)
local function Texture(spell)
    if spell == nil then return end
    local ok, t
    if C_Spell and C_Spell.GetSpellTexture then
        ok, t = pcall(C_Spell.GetSpellTexture, spell)
    elseif GetSpellTexture then
        ok, t = pcall(GetSpellTexture, spell)
    end
    if ok and Plain(t) and t then return t end
end
function ns.StackIcon(id)
    local a = ns.StackEntry(id)
    if not a then return end
    if not Restricted() then CdmItem(a) end
    local t = Texture(a.found) or Texture(a.cdmSpell)
    if t then return t end
    for _, list in ipairs({ a.buffs, a.known }) do
        for _, s in ipairs(list) do
            t = Texture(s)
            if t then return t end
        end
    end
    for n in pairs(Names(a)) do
        t = Texture(n)
        if t then return t end
    end
end

local function VigorCharges()
    for _, id in ipairs(VIGOR_SPELLS) do
        if C_Spell and C_Spell.GetSpellCharges then
            local info = C_Spell.GetSpellCharges(id)
            if type(info) == "table" and info.currentCharges then
                return info.currentCharges, info.maxCharges or 6,
                    info.cooldownStartTime or info.cooldownStart, info.cooldownDuration,
                    info.chargeModRate or 1
            elseif info ~= nil then
                local cur, max, start, dur, rate = C_Spell.GetSpellCharges(id)
                if cur then return cur, max or 6, start, dur, rate or 1 end
            end
        end
        if GetSpellCharges then
            local cur, max, start, dur, rate = GetSpellCharges(id)
            if cur then return cur, max or 6, start, dur, rate or 1 end
        end
    end
end

local function IsSkyriding()
    if C_PlayerInfo and C_PlayerInfo.GetGlidingInfo then
        local isGliding, canGlide = C_PlayerInfo.GetGlidingInfo()
        if canGlide or isGliding then return true end
    end
    if IsMounted and IsMounted() and VigorCharges() ~= nil then
        return true
    end
    return false
end

local function VigorState()
    if not IsSkyriding() then return nil end
    local cur, max, start, dur, rate = VigorCharges()
    if not cur then return nil end
    return cur, max or 6, start, dur, rate
end

local function VigorValue(cur, max, start, dur, rate)
    if ns.IsSecret(cur) then return cur end
    if start and start > 0 and dur and dur > 0 and cur < max then
        local now = GetTime()
        local progress = (now - start) / dur * (rate or 1)
        if progress < 0 then progress = 0 elseif progress > 1 then progress = 1 end
        return cur + progress
    end
    return cur
end

function ns.BuildPower(tray)
    local w = ns.barLow
    local strip = CreateFrame("Frame", nil, tray)
    strip:SetFrameLevel(ns.levels.barPower)
    local ref, point = ns.BarRef("power")
    strip:SetPoint("TOPLEFT", ref, point, w[1], w[3])
    strip:SetPoint("BOTTOMRIGHT", ref, point, w[2], w[4])
    local ink = strip:CreateTexture(nil, "BACKGROUND")
    ink:SetAllPoints()
    ink:SetColorTexture(unpack(ns.colors.ink))
    ns.barPower = strip
    strip.ink = ink             -- (Unbound's vial: bars/free.lua)

    local _, class = UnitClass("player")
    local p = POWERS[class]
    -- the class's buffs that stack, and the one counted now (Pick)
    local mine = {}
    for _, e in ipairs(STACKS) do if e.class == class then mine[#mine + 1] = e end end
    local a
    -- the player's own first (chosen by hand), else the class's picked
    -- that the character has: of either, (Water Shield the alternative to
    -- Maelstrom Weapon) one whose buff is on now first, while buffs can
    -- be read, else the current one, else the first in the list
    local function Pick(current)
        local has = Owns()
        if #has == 0 then
            for _, e in ipairs(mine) do
                if ns.StackBuffOn(e.id) and AuraActive(e) then has[#has + 1] = e end
            end
        end
        if #has > 1 and not Restricted() then
            if current and select(2, Stacks(current)) then return current end
            for _, e in ipairs(has) do if select(2, Stacks(e)) then return e end end
        end
        for _, e in ipairs(has) do if e == current then return e end end
        return has[1]
    end
    local segments, tinted, swung = {}, {}, {}
    strip.segments, strip.tinted, strip.swung = segments, tinted, swung
    local source                    -- what the segments show: "vigor", "power", "aura" or nil

    -- the cast's tint over the segments: clipped at its fill's edge, over
    -- the segments, under the cast (its words and edge)
    local over = CreateFrame("Frame", nil, strip)
    over:SetClipsChildren(true)
    over:SetAlpha(0)
    strip.over = over
    -- the swing timer's, the same way, under the cast's
    local under = CreateFrame("Frame", nil, strip)
    under:SetClipsChildren(true)
    under:SetAlpha(0)
    strip.under = under

    local c = p and p[3] or mine[1] and mine[1].color or VIGOR_COLOR
    -- (2026-12-11, the user's pick A of /workspace/lowrow-mockup.png) each
    -- point lacquered as the row's fills are (core.lua's ns.Lacquer): lit at
    -- its top, deep at its foot, a 1 px light along its top
    local function Segment(parent)
        local bar = CreateFrame("StatusBar", nil, parent)
        bar:SetStatusBarTexture(ns.media .. "bar-lacquer")
        local sheen = bar:CreateTexture(nil, "ARTWORK", nil, 2)
        sheen:SetColorTexture(1, 1, 1, 0.35)
        sheen:SetHeight(1)
        sheen:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, -1)
        sheen:SetPoint("TOPRIGHT", bar:GetStatusBarTexture(), "TOPRIGHT", 0, -1)
        bar.sheen = sheen
        local back = bar:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        bar.back = back
        return bar
    end
    for i = 1, MAX_SEGMENTS do
        segments[i] = Segment(strip)
        segments[i]:SetFrameLevel(strip:GetFrameLevel())   -- (so the tint fits between them and the cast's words)
        segments[i]:SetMinMaxValues(i - 1, i)
        tinted[i] = Segment(over)
        tinted[i]:SetMinMaxValues(i - 1, i)
        swung[i] = Segment(under)
        swung[i]:SetMinMaxValues(i - 1, i)
    end

    -- (2026-12-10, the user's pick B of /workspace/resource-empty-mockup.gif:
    -- "have the long resource bar have a animation for when the resource is
    -- at 0") while the count is 0, a soft light in the row's colour sweeps
    -- along it, once every SWEEP_TIME: the client's own looping Translation
    -- in a clipped frame over the segments, so nothing runs each frame and
    -- it plays in combat too. Started afresh as the last point goes, so its
    -- first pass meets the empty sound's (resource-empty-sweep). A secret
    -- count leaves it as the last plain one said (barEmptySweep).
    -- (2026-12-10, the user's: "should only play when the resource is
    -- completely empty. Currently it animates even with 50% segments
    -- filled") its room is what an unseen gauge of 0 to 1 leaves: handed the
    -- count as the segments are, a secret one too, the client fills it
    -- whole from the first point, and the sweep's box (from the gauge's
    -- fill to the row's end) closes. So a secret count is shown right
    -- without this addon knowing it.
    local SWEEP_W, SWEEP_TIME, SWEEP_ALPHA = 140, 1.5, 0.55
    local gauge = CreateFrame("StatusBar", nil, strip)
    gauge:SetAllPoints(strip)
    gauge:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    gauge:SetStatusBarColor(0, 0, 0, 0)
    gauge:SetMinMaxValues(0, 1)
    gauge:SetValue(0)
    local sweepBox = CreateFrame("Frame", nil, strip)
    sweepBox:SetClipsChildren(true)
    sweepBox:SetPoint("TOPLEFT", gauge:GetStatusBarTexture(), "TOPRIGHT")
    sweepBox:SetPoint("BOTTOMRIGHT", strip, "BOTTOMRIGHT")
    sweepBox:SetFrameLevel(strip:GetFrameLevel() + 1)
    sweepBox:Hide()
    local sweep = sweepBox:CreateTexture(nil, "OVERLAY")
    sweep:SetTexture(ns.media .. "dispel-sweep")
    sweep:SetBlendMode("ADD")
    sweep:SetAlpha(SWEEP_ALPHA)
    local sweepRun = sweep.CreateAnimationGroup and sweep:CreateAnimationGroup()
    local sweepMove
    if sweepRun then
        sweepRun:SetLooping("REPEAT")
        sweepMove = sweepRun:CreateAnimation("Translation")
        sweepMove:SetDuration(SWEEP_TIME)
    end
    strip.sweepBox, strip.sweep, strip.sweepRun, strip.sweepGauge = sweepBox, sweep, sweepRun, gauge
    local empty = false
    -- (2026-12-10, the user's: "could the sound effect play repeatedly?")
    -- the empty sound with the sweep's next passes (resourceSoundEmptyRepeat):
    -- with each pass till a point comes back, and only while the count
    -- is known to be 0 (a secret one may be lit, the sweep then unseen)
    -- (2026-12-10, the user's: "still just once") timed from the moment it
    -- ran out, as the light starts afresh: the client's OnLoop was not to be
    -- counted on. A run out again, or anything else, puts the waiting ones
    -- out (run).
    -- (2026-12-10, the user's: "keep repeating until the resource gains at
    -- least +1 segment") each repeat sets the next, till the state changes
    local run = 0
    -- (2026-12-10, the user's: "it just doesn't work") /mdlui sweep: each
    -- change of the sweep's state, each sound and each repeat, said in chat
    local function Trace(text)
        if ns.sweepTrace then print(string.format("|cffe0b84aMedalUI sweep|r %.1f %s", GetTime(), text)) end
    end
    strip.Trace = Trace
    -- (2026-12-11, the user's) the sounds only in a fight or an instance
    -- (resourceSoundBusy, on): out of both, the bar stays quiet
    local function Idle()
        if ns.db.resourceSoundBusy == false then return false end
        if (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) then
            return false
        end
        local inside = IsInInstance and IsInInstance()
        return not inside
    end
    strip.Idle = Idle
    -- (2026-12-11, the user's: "a mute tickbox beside its enable tickbox")
    -- the buff on the row muted in the Buff stacks list; (2026-12-12, the
    -- user's) its run-out sweep's sound alone, gained and full still heard
    local function Muted() return source == "aura" and a ~= nil and ns.StackMuted(a.id) end
    local function Sound(kind)
        if Idle() then
            Trace("sound " .. kind .. " held: out of combat and instances")
            return
        end
        if kind == "resourceEmpty" and Muted() then
            Trace("sound " .. kind .. " held: muted")
            return
        end
        ns.PlaySound(kind)
    end
    local function Again(mine)
        if mine ~= run or empty ~= "known" then
            Trace("repeat skipped: " .. (mine ~= run and ("put out (run " .. mine .. ", now " .. run .. ")")
                or ("state " .. tostring(empty))))
            return
        end
        local why = not ns.db.resourceSound and "sounds off" or ns.db.resourceSoundEmpty == false and "empty sound off"
            or not ns.db.resourceSoundEmptyRepeat and "Repeat with the sweep off"
            or not strip:IsShown() and "row hidden" or Idle() and "out of combat and instances"
            or Muted() and "muted" or nil
        Trace("repeat " .. (why and ("skipped: " .. why) or "played"))
        if not why then ns.PlaySound("resourceEmpty") end
        -- the next, unless the repeats are off (ticked again, they start
        -- with the next run out)
        if ns.db.resourceSoundEmptyRepeat then
            C_Timer.After(SWEEP_TIME, function() Again(mine) end)
        end
    end
    local function Repeats()
        run = run + 1
        if not (C_Timer and C_Timer.After) then return end
        local mine = run
        C_Timer.After(SWEEP_TIME, function() Again(mine) end)
    end
    strip.sweepRepeats = function() return run end
    local function SweepFit()
        local width = w[2] - w[1]
        sweep:ClearAllPoints()
        sweep:SetSize(SWEEP_W, w[3] - w[4])
        sweep:SetPoint("LEFT", strip, "LEFT", -SWEEP_W, 0)
        if sweepMove then sweepMove:SetOffset(width + SWEEP_W, 0) end
    end
    SweepFit()
    -- on: the count is 0 (plain); nil: it is secret: running ("unseen"),
    -- the gauge showing it only while that count is 0. (2026-12-10, the
    -- user's: "it just plays once, then never repeats") the two kept apart:
    -- a fight's secret count ran it unseen and counted its passes, so the
    -- buff's 0 after was no change, the passes never counted afresh
    local function Empty(on)
        local want = on == nil and "unseen" or (on and "known" or false)
        if not (ns.db.barEmptySweep ~= false and (strip.Count and strip.Count() or 0) > 0) then want = false end
        if want == empty then return end
        local was = empty
        empty = want
        Trace("state " .. tostring(was) .. " > " .. tostring(want) .. " (count " .. (on == nil and "secret"
            or tostring(on and 0 or "lit")) .. ", combat " .. tostring(InCombatLockdown and InCombatLockdown()) .. ")")
        if want ~= "known" then run = run + 1 end
        sweepBox:SetShown(want and true or false)
        if not sweepRun then return end
        if want == "known" then
            -- run out now: its first pass afresh, to meet the empty sound,
            -- and the next passes' sounds timed from it
            Repeats()
            sweepRun:Stop()
            sweepRun:Play()
        elseif want == "unseen" then
            if not was then sweepRun:Play() end
        else
            sweepRun:Stop()
        end
    end
    strip.Empty = Empty
    function strip.Swept() return empty and true or false end

    local currentColor
    local castColor = (ns.FREE_VIAL and ns.FREE_VIAL.cast) or { 1, 0.7, 0 }
    local function Mix(x, y, t) return x * (1 - t) + y * t end
    local function Paint()
        local col = currentColor or c
        local r, g, b = col[1], col[2], col[3]
        local cr, cg, cb = castColor[1], castColor[2], castColor[3]
        local lit, spent = Pct("barCastTint", TINT_LIT), Pct("barCastSpent", TINT_SPENT)
        local sc = ns.barSwing and ns.barSwing.color or ns.colors.xp
        local function Tint(t, cr, cg, cb)
            t:SetStatusBarColor(Mix(r, cr, lit), Mix(g, cg, lit), Mix(b, cb, lit))
            t.back:SetColorTexture(Mix(r * EMPTY, cr, spent), Mix(g * EMPTY, cg, spent), Mix(b * EMPTY, cb, spent))
        end
        sweep:SetVertexColor(r, g, b)
        for i, bar in ipairs(segments) do
            bar:SetStatusBarColor(r, g, b)
            bar.back:SetColorTexture(r * EMPTY, g * EMPTY, b * EMPTY)
            Tint(tinted[i], cr, cg, cb)
            Tint(swung[i], sc[1], sc[2], sc[3])
        end
    end
    local function ApplyColor(color)
        if currentColor == color or not color then return end
        currentColor = color
        Paint()
    end
    Paint()

    -- (2026-12-07, the user's) a sound as a point is gained, another as it
    -- is full (resourceSound; sounds.lua): from the count's last plain
    -- value, while the row shows it. Not on the first look, nor when what
    -- it counts changes (a form, a spec), nor while the count is secret.
    local last
    -- (2026-12-07, the user's: "full resource sound is playing at the end of
    -- combat when the resource is not full") a count read another way than
    -- the last (the buff itself, the Cooldown Manager's, the signal's
    -- estimate) is no gain: heard afresh, silently; and for a moment as a
    -- fight ends (the reading handed back, an estimate's spell changing)
    -- only kept
    local how, quietUntil = nil, 0
    local QUIET = 1.5
    function strip.Quiet() quietUntil = GetTime() + QUIET end
    -- a buff of the row's cast (its spell plain, one of its own)
    function strip.Cast(e, spell)
        if not (Plain(spell) and type(spell) == "number") then return false end
        if spell == e.found then return true end
        for _, list in ipairs({ e.buffs, e.known }) do
            for _, b in ipairs(list) do if b == spell then return true end end
        end
        local n = SpellName(spell)
        return Plain(n) and Names(e)[n] == true
    end
    -- full, heard (the sounds on, the row shown, not in the quiet)
    function strip.Full()
        if ns.db.resourceSound and strip:IsShown() and GetTime() >= quietUntil then Sound("resourceMax") end
    end
    -- (2026-12-07, the user's: "sound effect plays at full resource, but not
    -- on segment increase") a secret count says nothing either way: the
    -- last plain one kept, and its way, so the estimate's next is heard
    -- against it (a secret between two of them had cleared it: no gain)
    local function Heard(v, way)
        if type(v) ~= "number" or ns.IsSecret(v) then return end
        -- (2026-12-10, the user's: "I do not hear the sweeping sound", and
        -- none "after combat ends") a count read another way as the last
        -- point goes (the buff's 3 before the pull, the Cooldown Manager's
        -- plain 0 as it goes; the estimate's, then the CDM's): the point
        -- spent is heard across the two ways, a gain is not
        if way ~= how then
            local spent = last and last > 0 and v <= 0
            how = way
            if not spent then last = nil end
        end
        v = math.floor(v)
        local n = strip.Count and strip.Count() or 0
        if GetTime() < quietUntil then
            last = v
            return
        end
        if last and v > last and n > 0 and ns.db.resourceSound and strip:IsShown() then
            if v >= n then
                Sound("resourceMax")
            elseif ns.db.resourceSoundGain ~= false then
                Sound("resourceGain")
            end
        -- (2026-12-07, the user's: "add a sound effect for resource deplete
        -- as well") the last point spent, the buff gone
        elseif last and last > 0 and v <= 0 and n > 0 and ns.db.resourceSound and ns.db.resourceSoundEmpty ~= false
            and strip:IsShown() then
            Trace("empty sound (" .. tostring(way) .. ")")
            Sound("resourceEmpty")
        end
        last = v
    end
    strip.Heard = Heard

    local shown
    local function Layout(n)
        shown = n
        SweepFit()
        local width = (w[2] - w[1] - (n - 1) * SEGMENT_GAP) / math.max(n, 1)
        for i, bar in ipairs(segments) do
            for _, b in ipairs({ bar, tinted[i], swung[i] }) do
                b:ClearAllPoints()
                if i <= n then
                    b:SetPoint("TOPLEFT", strip, "TOPLEFT", (i - 1) * (width + SEGMENT_GAP), 0)
                    b:SetSize(width, w[3] - w[4])
                end
                b:SetShown(i <= n)
            end
        end
    end
    -- floor: the first segment full whatever v is (a buff up whose count
    -- is a secret, its text empty under two)
    local function Set(v, floor)
        gauge:SetValue(floor and 1 or v)
        for i = 1, shown or 0 do
            local x = (i == 1 and floor) and 1 or v
            segments[i]:SetValue(x)
            tinted[i]:SetValue(x)
            swung[i]:SetValue(x)
        end
    end

    local function OnUpdate()
        local cur, max, start, dur, rate = VigorState()
        if cur ~= nil and not ns.IsSecret(cur) and start and start > 0 and dur and dur > 0 and cur < max then
            Set(VigorValue(cur, max, start, dur, rate))
        else
            strip:SetScript("OnUpdate", nil)
        end
    end

    -- (2026-12-11, the user's: "can tracked buffs usual cdm icon be hidden
    -- if the spell/buff is on the long resource bar?") the buff on the row:
    -- its Cooldown Manager icon claimed, put out of sight there
    -- (cooldowns/display.lua's Claim), while the row is seen and shows it
    local function Claim()
        local d = ns.cooldownDisplay
        if not (d and d.Claim) then return end
        local item = ns.db.barStackHideCdm ~= false and source == "aura" and a and a.cdm
            and strip:IsVisible() and a.cdm or nil
        d.Claim(item)
    end
    strip.Claim = Claim

    local Valued
    local function Value()
        Valued()
        Claim()
    end
    function Valued()
        if not shown or shown == 0 then
            strip:SetScript("OnUpdate", nil)
            Empty(false)
            return
        end
        local vCur, vMax, vStart, vDur, vRate = VigorState()
        if vCur ~= nil then
            Empty(false)
            Set(VigorValue(vCur, vMax, vStart, vDur, vRate))
            if not ns.IsSecret(vCur) and vStart and vStart > 0 and vDur and vDur > 0 and vCur < vMax then
                strip:SetScript("OnUpdate", OnUpdate)
            else
                strip:SetScript("OnUpdate", nil)
            end
        else
            strip:SetScript("OnUpdate", nil)
            if source == "aura" then
                local v, _, floor, way, guess = Read(a)
                if not ns.IsSecret(v) and v == nil then v = floor and 1 or 0 end
                -- more than the usual maximum: the row grows to hold them,
                -- to as many as are seen (2026-12-09, the user's: Water
                -- Shield's 4 with the Totem of Sustaining grew it to all
                -- ten, the four lit in the first)
                if not ns.IsSecret(v) and v > Most(a) and Most(a) < MAX_SEGMENTS then
                    a.n = math.min(MAX_SEGMENTS, v)
                    return strip.Refresh()
                end
                Set(v, floor)
                if guess ~= nil then Heard(guess, "signal") else Heard(v, way) end
                local seen = guess ~= nil and guess or v
                if ns.IsSecret(seen) or type(seen) ~= "number" then Empty(nil) else Empty(seen <= 0 and not floor) end
            elseif p then
                local v = UnitPower("player", p[1])
                Set(v)
                Heard(v, "power")
                if ns.IsSecret(v) or type(v) ~= "number" then Empty(nil) else Empty(v <= 0) end
            end
        end
    end

    local function Refresh()
        local vCur, vMax = VigorState()
        local n, color
        local was = a                       -- (Pick keeps it while no other buff is on)
        source, a = nil, nil
        if vCur ~= nil then
            n = ns.IsSecret(vMax) and 6 or math.min(MAX_SEGMENTS, vMax or 6)
            color, source = VIGOR_COLOR, "vigor"
        elseif p and Active(p) then
            n = Count(p)
            color, source = p[3], "power"
        elseif Pick(was) then
            a = Pick(was)
            n = Most(a)
            color, source = a.color, "aura"
        else
            n = 0
        end
        ApplyColor(color)
        -- (bars/spare.lua) vigor keeps the row even out of combat
        strip.vigor = vCur ~= nil
        if n ~= shown or source ~= strip.source or a ~= strip.entry then
            last = nil
            strip.source, strip.entry = source, a
        end
        if n ~= shown then Layout(n) end
        Value()
        if strip.Sync then strip.Sync() end
    end
    strip.Refresh = Refresh
    -- (bars/spare.lua) the segments shown: none, the row is free in combat too
    function strip.Count() return shown or 0 end
    -- (2026-11-29) the row's window changed (Unbound's bar 1 reshaped:
    -- bars/free.lua): the segments laid again to its width
    function strip.Relay() if shown then Layout(shown) end end

    -- the cast over the segments, or both (barCastOver)
    local cast, swing
    -- the swing timer under the segments (barSwingUnder; lowrow.lua runs it)
    local function SwingSync()
        local lv = segments[1]:GetFrameLevel() + 1
        if under:GetFrameLevel() ~= lv then
            under:SetFrameLevel(lv)
            for _, t in ipairs(swung) do t:SetFrameLevel(lv) end
        end
        local on = swing ~= nil and swing:IsShown() and swing.under == true and strip:IsShown()
            and (shown or 0) > 0 and strip:GetAlpha() > 0
        -- a cast over them takes the row
        local castA = cast and cast:GetAlpha() or 0
        under:SetAlpha(on and math.max(0, 1 - castA) or 0)
    end
    function strip.BindSwing(bar)
        if swing == bar or not bar then return end
        swing = bar
        under:ClearAllPoints()
        under:SetPoint("TOPLEFT", strip, "TOPLEFT")
        under:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT")
        under:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT")
        Paint()
        SwingSync()
    end
    local function Sync()
        SwingSync()
        if not cast then return end
        -- the tint over the segments and under the cast's words, whatever
        -- the levels they were given
        local lv = math.max(segments[1]:GetFrameLevel() + 1, cast:GetFrameLevel())
        if over:GetFrameLevel() ~= lv then
            over:SetFrameLevel(lv)
            for _, t in ipairs(tinted) do t:SetFrameLevel(lv) end
        end
        if cast.words and cast.words:GetFrameLevel() <= lv then cast.words:SetFrameLevel(lv + 1) end
        local same = ns.BarRef("cast") == ns.BarRef("power")
        local on = ns.db.barCastOver == "both" and same and strip:IsShown() and (shown or 0) > 0
            and strip:GetAlpha() > 0
        over:SetAlpha(on and cast:GetAlpha() or 0)
        local fill = cast:GetStatusBarTexture()
        if fill then fill:SetAlpha(on and 0 or 1) end
        if cast.ink then cast.ink:SetShown(not on) end
    end
    strip.Sync = Sync
    function strip.BindCast(bar)
        if cast == bar or not bar then return end
        cast = bar
        over:ClearAllPoints()
        over:SetPoint("TOPLEFT", strip, "TOPLEFT")
        over:SetPoint("BOTTOMLEFT", strip, "BOTTOMLEFT")
        over:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT")
        hooksecurefunc(bar, "SetAlpha", Sync)
        hooksecurefunc(bar, "SetStatusBarColor", function(_, r, g, b)
            if type(r) ~= "number" or ns.IsSecret(r) then return end
            castColor = { r, g, b }
            Paint()
        end)
        Sync()
    end
    hooksecurefunc(strip, "SetAlpha", Sync)
    strip:HookScript("OnShow", Sync)
    strip:HookScript("OnHide", Sync)
    ns.OnSetting("barCastOver", Sync)
    ns.OnSetting("barCastTint", Paint)
    ns.OnSetting("barCastSpent", Paint)
    ns.OnSetting("barEmptySweep", function() empty = nil; Value() end)
    ns.OnSetting("barStackHideCdm", Claim)
    strip:HookScript("OnShow", Claim)
    strip:HookScript("OnHide", Claim)
    for _, key in ipairs({ "barStackBuffs", "barStackCustom", "barStackCustomMax" }) do
        ns.OnSetting(key, function() Refresh() end)
    end
    ns.OnStackBuffs(function() Refresh() end)

    -- in combat no event says the signal moved: looked at ten times a second
    -- while the stacks come from it
    local poll = CreateFrame("Frame", nil, strip)
    local since = 0
    poll:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < 0.1 then return end
        since = 0
        if source == "aura" and a and (a.signal or a.cdm) and Restricted() then Value() end
    end)
    strip.poll = poll

    strip:SetScript("OnEvent", function(_, event, unit, ...)
        if event == "PLAYER_REGEN_ENABLED" then
            strip.Quiet()
            Value()
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            -- (Water Shield) a buff cast in combat, its count unseen: full
            if unit ~= "player" or source ~= "aura" or not a or a.signal or not Restricted() then return end
            local spell = select(2, ...)       -- (its castGUID, then its spell)
            if strip.Cast(a, spell) then strip.Full() end
        elseif event == "PLAYER_EQUIPMENT_CHANGED" then
            -- gear that raised a buff's most (a totem) may be gone or come:
            -- the rows as what is worn says (Most), grown again by what is
            -- seen
            for _, e in ipairs(STACKS) do e.n = nil end
            if a then a.n = nil end
            if a and source == "aura" and Most(a) ~= (strip.Count and strip.Count() or 0) then Refresh() end
        elseif event == "UNIT_POWER_FREQUENT" or event == "RUNE_POWER_UPDATE" then
            Value()
        elseif event == "UNIT_AURA" then
            if unit ~= "player" then return end
            if source == "aura" then
                -- another picked buff put on while this one is off: it takes the row
                if not Restricted() and Pick(a) ~= a then return Refresh() end
                return Value()
            end
            -- a picked buff seen: the character has it, whatever the spells say
            for _, e in ipairs(mine) do
                if ns.StackBuffOn(e.id) and select(2, Read(e)) then
                    e.seen = true
                    return Refresh()
                end
            end
        else
            Refresh()
        end
    end)
    local unitEvents = { "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
    table.insert(unitEvents, "UNIT_AURA")    -- (the player's own buff: any class)
    table.insert(unitEvents, "UNIT_SPELLCAST_SUCCEEDED")   -- (a buff recast in combat: full)
    for _, e in ipairs(unitEvents) do
        ns.RegisterUnitEvent(strip, e, "player")
    end
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "UPDATE_SHAPESHIFT_FORM",
        "RUNE_POWER_UPDATE", "SPELL_UPDATE_CHARGES", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CAN_GLIDE_CHANGED",
        "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED", "ACTIVE_TALENT_GROUP_CHANGED",
            "PLAYER_REGEN_ENABLED",
        "PLAYER_EQUIPMENT_CHANGED" }) do
        pcall(strip.RegisterEvent, strip, e)
    end
    Refresh()
end
