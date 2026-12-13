-- One unit's casts, driving a status bar: the player's in the action bar's
-- lower row (bars/cast.lua), and, as options, the player's over the beam's
-- experience half and the target's over its reputation half (console/xp.lua).
-- Gold fill (draining for a channel); a failed or interrupted cast turns red
-- and fades. Idle, the bar is fully transparent, so what lies under it shows.
--
-- The player's own cast times are plain numbers on every client, so the bar
-- is driven from them. Forever and retail can flag a cast as secret (and a
-- target's often is); such a cast runs on the status bar's own timer
-- (SetTimerDuration), with no time shown, since Lua cannot do sums on it.
local _, ns = ...

local C = ns.colors
local FILL, FAIL = { 0.85, 0.70, 0.36 }, { 0.72, 0.20, 0.16 }
local FADE = 0.6

-- Classic-era builds have used both spellings; the old one is the player's only.
local Casting = UnitCastingInfo or function(unit) if unit == "player" then return CastingInfo() end end
local Channel = UnitChannelInfo or function(unit) if unit == "player" then return ChannelInfo() end end

local DurationOf = { cast = UnitCastingDuration, channel = UnitChannelDuration }
local Timer = Enum and Enum.StatusBarTimerDirection

-- (2026-12-13, the user's: "long resource bar should show the cast time of
-- crafts for the whole amount being crafted") the player's crafts still to
-- come after the one under way: Forever's (classic's) count still holds the
-- one being made; retail's recasts do not
local function CraftsAfter()
    if GetTradeskillRepeatCount then
        local n = GetTradeskillRepeatCount()
        if type(n) == "number" and not ns.IsSecret(n) then return math.max(0, n - 1) end
    end
    local T = C_TradeSkillUI
    if T and T.GetRemainingRecasts then
        local n = T.GetRemainingRecasts()
        if type(n) == "number" and not ns.IsSecret(n) then return math.max(0, n) end
    end
    return 0
end
-- how long a batch waits between one craft's end and the next one's start
-- before it is given up as stopped
local CRAFT_GAP = 1.0

local function Same(a, b)
    if ns.IsSecret(a) or ns.IsSecret(b) then return true end
    return a == b
end

local EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START",
    "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP" }

-- ns.CastBar(bar, unit, parts): parts.spark, parts.name and parts.clock are
-- optional. Returns a driver with :SetEnabled(on); switched off, the bar is
-- hidden, and switched on, it picks up a cast already under way.
--
-- (2026-11-27, the undocked overhead cells) A focus's and a pet's cast is
-- read again when the unit changes. The target's target is told nothing
-- (no spellcast event names "targettarget"): its cast is asked for every
-- POLL seconds while the bar is on, and again when the target, or what it
-- targets, changes.
local POLL = 0.2
function ns.CastBar(bar, unit, parts)
    local spark, name, clock = parts.spark, parts.name, parts.clock
    local enabled = true
    bar:SetMinMaxValues(0, 1)
    bar:SetAlpha(0)

    -- state: "cast", "channel", "timer" (a secret cast), "gap" (between two
    -- crafts of a batch), "fade" or nil
    local state, castID, start, finish, fadeAt
    -- a batch of crafts (the player's): its start and end over every craft,
    -- the crafts made and in all, and when a gap gives up
    local batch, gapUntil
    local channelling, shown        -- shown: the cast's name, for the poll
    local craft                     -- the cast read last a trade skill's
    local polled = unit == "targettarget"
    local since = 0

    local function Idle()
        state = nil
        bar:SetAlpha(0)
    end

    local function Show(kind, label, s, f, id)
        castID, channelling, shown = id, kind == "channel", label
        if ns.IsSecret(s) or ns.IsSecret(f) then
            local duration = DurationOf[kind] and DurationOf[kind](unit)
            if not (duration and bar.SetTimerDuration and Timer) then return end
            bar:SetTimerDuration(duration, 0, channelling and Timer.RemainingTime or Timer.ElapsedTime)
            state = "timer"
            if clock then clock:SetText("") end
        else
            state, start, finish = kind, s / 1000, f / 1000
            -- a craft with more to come: the bar spans the batch, the clock
            -- the time to its end, the name which one of how many
            local after = craft and unit == "player" and CraftsAfter() or 0
            if craft and unit == "player" and (after > 0 or batch) then
                if batch and batch.waiting then
                    batch.done = batch.done + 1
                else
                    batch = { first = start, done = 0 }
                end
                batch.waiting = nil
                batch.total = batch.done + 1 + after
                batch.finish = finish + (finish - start) * after
                start, finish = batch.first, batch.finish
                if after == 0 and batch.done == 0 then batch = nil end
            else
                batch = nil
            end
        end
        -- (Unbound's bar 1: bars/free.lua's vial) its liquid's own colour
        bar:SetStatusBarColor(unpack(bar.vialFill or FILL))
        if name then
            name:SetText(batch and format("%s  %d/%d", label, batch.done + 1, batch.total) or label)
            name:SetTextColor(unpack(C.text))
        end
        if spark then spark:Show() end
        bar:SetAlpha(1)
    end

    local function Fade(failed)
        if failed then
            bar:SetStatusBarColor(unpack(FAIL))
            bar:SetValue(1)
            if name then name:SetText(failed) end
            if clock then clock:SetText("") end
        end
        if spark then spark:Hide() end
        state, fadeAt, batch = "fade", GetTime(), nil
    end

    local function Begin()
        if not enabled then return end
        -- a cast's name can be secret too: test it for nil, never for truth
        local label, _, _, s, f, tradeSkill, id = Casting(unit)
        if ns.Present(label) then
            craft = tradeSkill == true
            return Show("cast", label, s, f, id)
        end
        craft = false
        label, _, _, s, f = Channel(unit)
        if ns.Present(label) then return Show("channel", label, s, f) end
    end

    -- the poll's: a cast begun, another in its place, or the one shown gone
    local function Poll()
        local label = Casting(unit)
        if not ns.Present(label) then label = Channel(unit) end
        local running = state == "cast" or state == "channel" or state == "timer"
        if ns.Present(label) then
            if not running or not Same(label, shown) then Begin() end
        elseif running then
            Fade()
        end
    end

    bar:SetScript("OnUpdate", function(_, elapsed)
        if polled and enabled then
            since = since + (elapsed or 0)
            if since >= POLL then
                since = 0
                Poll()
            end
        end
        local now = GetTime()
        if state == "fade" then
            local a = 1 - (now - fadeAt) / FADE
            bar:SetAlpha(math.max(0, a))
            if a <= 0 then state = nil end
            return
        elseif not state or state == "timer" then
            return
        elseif state == "gap" and now > gapUntil then
            Fade()
            return
        end
        local span = finish - start
        local v = span > 0 and (now - start) / span or 1
        if state == "channel" then v = 1 - v end
        v = math.min(1, math.max(0, v))
        bar:SetValue(v)
        if clock then clock:SetFormattedText("%.1f", math.max(0, finish - now)) end
    end)

    for _, e in ipairs(EVENTS) do ns.RegisterUnitEvent(bar, e, unit) end
    -- switched off, nothing starts (Begin), so nothing is left to stop
    bar:SetScript("OnEvent", function(_, event, _, id)
        if event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START"
            or event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            Begin()
        elseif event == "UNIT_SPELLCAST_STOP" then
            if (state == "cast" or state == "timer" and not channelling) and Same(id, castID) then
                -- a craft with more of its batch to come: held for the next
                if batch and batch.done + 1 < batch.total then
                    batch.waiting = true
                    state, gapUntil = "gap", GetTime() + CRAFT_GAP
                    return
                end
                bar:SetValue(1)
                Fade()
            end
        elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
            if state == "channel" or state == "timer" and channelling then Fade() end
        elseif Same(id, castID) and (state == "cast" or state == "timer" or state == "fade") then
            -- FAILED or INTERRUPTED, before or after the STOP that ends it
            Fade(event == "UNIT_SPELLCAST_FAILED" and FAILED or INTERRUPTED)
        end
    end)
    ns.On("PLAYER_ENTERING_WORLD", Begin)
    -- a new target: its cast, if it is casting, or nothing; a new focus,
    -- pet, or target's target the same
    local function Again()
        Idle()
        Begin()
    end
    if unit == "target" or polled then ns.On("PLAYER_TARGET_CHANGED", Again) end
    if unit == "focus" then ns.On("PLAYER_FOCUS_CHANGED", Again) end
    if unit == "pet" then ns.On("UNIT_PET", function(_, u) if u == "player" then Again() end end) end
    if polled then ns.On("UNIT_TARGET", function(_, u) if u == "target" then Again() end end) end
    Begin()

    return {
        SetEnabled = function(_, on)
            enabled = on and true or false
            Idle()
            bar:SetShown(enabled)
            Begin()
        end,
        Poll = Poll,                -- (the harness: one tick of it)
    }
end
