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
-- power type, its usual maximum, its colour, and the spec or form it needs
local POWERS = {
    ROGUE = { P.ComboPoints or 4, 5, { 0.91, 0.78, 0.38 } },
    DRUID = { P.ComboPoints or 4, 5, { 0.91, 0.78, 0.38 }, cat = true },
    PALADIN = { P.HolyPower or 9, 5, { 0.95, 0.85, 0.45 } },
    MONK = { P.Chi or 12, 5, { 0.42, 0.82, 0.64 }, spec = 3 },
    WARLOCK = { P.SoulShards or 7, 5, { 0.62, 0.40, 0.86 } },
    MAGE = { P.ArcaneCharges or 16, 4, { 0.45, 0.62, 1.00 }, spec = 1 },
    EVOKER = { P.Essence or 19, 5, { 0.40, 0.80, 0.76 } },
    DEATHKNIGHT = { P.Runes or 5, 6, { 0.80, 0.22, 0.26 } },
}
-- a buff's stacks: its spells (the buff, by client), the spells that give
-- it (talents, runes), its usual maximum, its colour, the spec it needs
local AURAS = {
    -- (2026-12-07, in game: Forever hides the buff in combat) its signal: each
    -- stack takes per of Lightning Bolt's mana cost and cast time off, and
    -- those stay readable in combat (as ProcDoc reads it)
    SHAMAN = { buffs = { 344179, 53817, 408505 }, known = { 187880, 51528, 51529, 51530, 51531, 51532, 408498 },
        max = 5, color = { 0.30, 0.62, 1.00 }, spec = 2, signal = { spell = 403, per = 0.2 } },
}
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
-- the talent's or rune's spells, as this client has them); its id then
-- kept for the next look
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
    if U and U.GetAuraDataByIndex then
        for i = 1, 40 do
            local ok, d = pcall(U.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or not d then break end
            if Ours(d.spellId, d.name) then
                if Plain(d.spellId) then a.found = d.spellId end
                return OneAtLeast(d.applications), true
            end
        end
    elseif UnitBuff then
        for i = 1, 40 do
            local name, _, count, _, _, _, _, _, _, id = UnitBuff("player", i)
            if not name then break end
            if Ours(id, name) then
                if Plain(id) then a.found = id end
                return OneAtLeast(count), true
            end
        end
    end
    return 0, false
end

-- ------------------------------------------------- the stacks in combat
-- (2026-12-07, in game: "it seems to be protected by combat") Forever keeps
-- your buffs from addons in combat. Out of it the buff is read as it is,
-- and Lightning Bolt's cost and cast time with no stacks are worked out
-- from what they are now (base); in it, the stacks are how much of each
-- has gone, per stack's worth: the fewer of the two, so a Clearcasting
-- (cheaper only) or a haste (faster only) is not taken for stacks.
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
-- n stacks read as they are: the signal's base worked out from it
local function Calibrate(a, n)
    local sg = a.signal
    if not (sg and Plain(n)) then return end
    local left = 1 - sg.per * n
    if left <= 0 then return end
    local c, t = ManaCost(sg.spell), CastTime(sg.spell)
    if c and c > 0 then sg.cost = c / left end
    if t and t > 0 then sg.cast = t / left end
end
local function FromSignal(a)
    local sg = a.signal
    if not (sg and (sg.cost or sg.cast)) then return end
    local most = a.n or a.max
    local function Steps(now, base)
        if not (now and base and base > 0) then return nil end
        local n = math.floor((1 - now / base) / sg.per + 0.5)
        return math.max(0, math.min(most, n))
    end
    local nc, nt = Steps(ManaCost(sg.spell), sg.cost), Steps(CastTime(sg.spell), sg.cast)
    if nc and nt then return math.min(nc, nt) end
    return nc or nt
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
    if a.seen then return true end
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
    local a = AURAS[class]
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

    local c = p and p[3] or a and a.color or VIGOR_COLOR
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
            t.back:SetColorTexture(Mix(r * 0.22, cr, spent), Mix(g * 0.22, cg, spent), Mix(b * 0.22, cb, spent))
        end
        for i, bar in ipairs(segments) do
            bar:SetStatusBarColor(r, g, b)
            bar.back:SetColorTexture(r * 0.22, g * 0.22, b * 0.22)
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
        source = nil
        if vCur ~= nil then
            n = ns.IsSecret(vMax) and 6 or math.min(MAX_SEGMENTS, vMax or 6)
            color, source = VIGOR_COLOR, "vigor"
        elseif p and Active(p) then
            n = Count(p)
            color, source = p[3], "power"
        elseif a and ns.db.barPowerStacks ~= false and AuraActive(a) then
            n = a.n or a.max
            color, source = a.color, "aura"
        else
            n = 0
        end
        ApplyColor(color)
        -- (bars/spare.lua) vigor keeps the row even out of combat
        strip.vigor = vCur ~= nil
        if n ~= shown or source ~= strip.source then
            last = nil
            strip.source = source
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
    ns.OnSetting("barPowerStacks", function() Refresh() end)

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
            if not a or unit ~= "player" then return end
            if source == "aura" then return Value() end
            -- the buff seen: the character has it, whatever the spells say
            if select(2, Read(a)) then
                a.seen = true
                Refresh()
            end
        else
            Refresh()
        end
    end)
    local unitEvents = { "UNIT_POWER_FREQUENT", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER" }
    if a then table.insert(unitEvents, "UNIT_AURA") end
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
