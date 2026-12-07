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
}
ns.RESOURCE_STACKS = STACKS
local CUSTOM_COLOR = { 0.90, 0.75, 0.35 }

-- whether a buff's stacks are counted (barStackBuffs: its picks; unset, the
-- built-in ones are, the player's own not)
function ns.StackBuffOn(id)
    local t = ns.db and ns.db.barStackBuffs
    local v
    if type(t) == "table" then v = t[id] end
    if v == nil then return id ~= "custom" end
    return v == true
end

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
local function FromSignal(a)
    local sg = a.signal
    local spell = sg and sg.spell
    if not spell then return end
    local most = a.n or a.max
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
-- the stacks: the buff's own while it can be read, the signal's in combat
local function Read(a)
    if not Restricted() then
        local n, on = Stacks(a)
        if Plain(n) then Calibrate(a, on and n or 0) end
        return n, on
    end
    local n = FromSignal(a)
    if n then return n, n > 0 end
    return Stacks(a)
end

local function AuraActive(a)
    if a.custom or a.seen then return true end
    if a.spec and GetSpecialization then
        local spec = GetSpecialization()
        if not ns.IsSecret(spec) and spec ~= a.spec then return false end
        if not ns.IsSecret(spec) then return true end
    end
    if IsPlayerSpell then
        for _, id in ipairs(a.known) do if IsPlayerSpell(id) then return true end end
    end
    return false
end

-- the player's own buff (barStackCustom: a name or a spell id), as an entry;
-- nil while it is not picked or not named
local custom, customKey
local function Custom()
    if not ns.StackBuffOn("custom") then return nil end
    local text = ns.db.barStackCustom
    if type(text) ~= "string" then return nil end
    text = text:gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    local most = math.max(1, math.min(MAX_SEGMENTS, tonumber(ns.db.barStackCustomMax) or 5))
    local key = text .. "/" .. most
    if customKey ~= key then
        local id = tonumber(text)
        custom = { id = "custom", custom = true, harmful = true, label = text, buffs = { id }, known = {},
            english = not id and { text } or nil, max = most, color = CUSTOM_COLOR }
        customKey = key
    end
    return custom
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
    -- the player's own first (chosen by hand), else the first of the
    -- class's picked that the character has
    local function Pick()
        local own = Custom()
        if own then return own end
        for _, e in ipairs(mine) do
            if ns.StackBuffOn(e.id) and AuraActive(e) then return e end
        end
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
    local function Segment(parent)
        local bar = CreateFrame("StatusBar", nil, parent)
        bar:SetStatusBarTexture(ns.bar)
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
    local function Heard(v)
        if type(v) ~= "number" or ns.IsSecret(v) then
            last = nil
            return
        end
        v = math.floor(v)
        local n = strip.Count and strip.Count() or 0
        if last and v > last and n > 0 and ns.db.resourceSound and strip:IsShown() then
            if v >= n then
                ns.PlaySound("resourceMax")
            elseif ns.db.resourceSoundGain ~= false then
                ns.PlaySound("resourceGain")
            end
        end
        last = v
    end
    strip.Heard = Heard

    local shown
    local function Layout(n)
        shown = n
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
    local function Set(v)
        for i = 1, shown or 0 do
            segments[i]:SetValue(v)
            tinted[i]:SetValue(v)
            swung[i]:SetValue(v)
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

    local function Value()
        if not shown or shown == 0 then
            strip:SetScript("OnUpdate", nil)
            return
        end
        local vCur, vMax, vStart, vDur, vRate = VigorState()
        if vCur ~= nil then
            Set(VigorValue(vCur, vMax, vStart, vDur, vRate))
            if not ns.IsSecret(vCur) and vStart and vStart > 0 and vDur and vDur > 0 and vCur < vMax then
                strip:SetScript("OnUpdate", OnUpdate)
            else
                strip:SetScript("OnUpdate", nil)
            end
        else
            strip:SetScript("OnUpdate", nil)
            if source == "aura" then
                local v = Read(a)
                -- more than the usual maximum: the row grows to hold them
                if not ns.IsSecret(v) and v > (a.n or a.max) and (a.n or a.max) < MAX_SEGMENTS then
                    a.n = MAX_SEGMENTS
                    return strip.Refresh()
                end
                Set(v)
                Heard(v)
            elseif p then
                local v = UnitPower("player", p[1])
                Set(v)
                Heard(v)
            end
        end
    end

    local function Refresh()
        local vCur, vMax = VigorState()
        local n, color
        source, a = nil, nil
        if vCur ~= nil then
            n = ns.IsSecret(vMax) and 6 or math.min(MAX_SEGMENTS, vMax or 6)
            color, source = VIGOR_COLOR, "vigor"
        elseif p and Active(p) then
            n = Count(p)
            color, source = p[3], "power"
        elseif Pick() then
            a = Pick()
            n = a.n or a.max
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
    for _, key in ipairs({ "barStackBuffs", "barStackCustom", "barStackCustomMax" }) do
        ns.OnSetting(key, function() Refresh() end)
    end

    -- in combat no event says the signal moved: looked at ten times a second
    -- while the stacks come from it
    local poll = CreateFrame("Frame", nil, strip)
    local since = 0
    poll:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if since < 0.1 then return end
        since = 0
        if source == "aura" and a and a.signal and Restricted() then Value() end
    end)
    strip.poll = poll

    strip:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_POWER_FREQUENT" or event == "RUNE_POWER_UPDATE" then
            Value()
        elseif event == "UNIT_AURA" then
            if unit ~= "player" then return end
            if source == "aura" then return Value() end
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
    for _, e in ipairs(unitEvents) do
        ns.RegisterUnitEvent(strip, e, "player")
    end
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_SPECIALIZATION_CHANGED", "UPDATE_SHAPESHIFT_FORM",
        "RUNE_POWER_UPDATE", "SPELL_UPDATE_CHARGES", "PLAYER_MOUNT_DISPLAY_CHANGED", "PLAYER_CAN_GLIDE_CHANGED",
        "SPELLS_CHANGED", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED" }) do
        pcall(strip.RegisterEvent, strip, e)
    end
    Refresh()
end
