-- tools/harness/look.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local ns, pass = H.ns, H.pass
if pass.look then
    local function show(tag)
        local function one(b)
            local hk = b.medaluiHotkey or b.HotKey or _G[b:GetName() .. "HotKey"]
            local cd = b.cooldown or _G[b:GetName() .. "Cooldown"]
            local fs = cd.GetCountdownFontString and cd:GetCountdownFontString()
            return string.format("%s keys=%s/alpha %s sweep=%s edge=%s flash=%s hideNumbers=%s numberSize=%s",
                b:GetName(), tostring((select(2, hk:GetFont()))), tostring(hk:GetAlpha()), tostring(cd.drawSwipe),
                tostring(cd.drawEdge), tostring(cd.drawBling), tostring(cd.hideNumbers),
                tostring(fs and (select(2, fs:GetFont()))))
        end
        print("look " .. tag, one(ns.actionButtons[1]))
        print("look " .. tag, one(ns.actionButtons[#ns.actionButtons]))
    end
    local function set(values)
        for _, kv in ipairs(values) do page.settings[kv[1]]:Set(kv[2]) end
    end
    show("login")
    set({ { "hotkeySize", 1.5 }, { "cooldownTextSize", 1.25 }, { "cooldownEdge", true },
        { "cooldownSwipe", false }, { "cooldownBling", false }, { "cooldownText", "hide" } })
    show("changed")
    set({ { "hotkeySize", 0 } })
    show("hidden keys")
    local other = ns.db.consoleProfile == "reticule" and "arena" or "reticule"
    print("look saved", "here=" .. tostring(MedalUIDB.profiles[ns.db.consoleProfile].hotkeySize),
        other .. "=" .. tostring(MedalUIDB.profiles[other].hotkeySize))
    set({ { "hotkeySize", 1 }, { "cooldownTextSize", 1 }, { "cooldownSwipe", true },
        { "cooldownEdge", false }, { "cooldownBling", true }, { "cooldownText", "auto" } })
    show("back")
    -- (2026-12-13, the user's) the line sweep, the default: a cooldown
    -- started runs the line on the button's own duration object, the round
    -- swipe off; Radial gives the round one back and puts the line away;
    -- a cleared cooldown takes the line away; a secret time is never compared
    ;(function()
        local b = ns.actionButtons[1]
        local cd = b.cooldown or _G[b:GetName() .. "Cooldown"]
        local function line(tag)
            local bar = b.medaluiLine
            local t = bar and bar.timer and bar.timer[1]
            print("look line " .. tag, "sweep=" .. tostring(ns.db.cooldownSweep), "swipe=" .. tostring(cd.drawSwipe),
                "edge=" .. tostring(cd.drawEdge), "line=" .. tostring(bar and bar:IsShown()),
                "timer=" .. (t == nil and "nil" or t == b.medaluiDur and "ours" or t == b.gameDur and "game's" or "other"),
                "levels=" .. tostring(bar and (cd:GetFrameLevel() - bar:GetFrameLevel())))
        end
        line("login")
        -- (the client's duration objects, where this run has none: the line
        -- made with the next option change)
        local du = C_DurationUtil
        C_DurationUtil = du or { CreateDuration = function()
            return { SetTimeFromStart = function(self, st, d) self.st, self.d = st, d end, Assign = function() end }
        end }
        set({ { "cooldownSweep", "radial" } })
        set({ { "cooldownSweep", "line" } })
        line("duration objects")
        cd:SetCooldown(GetTime(), 12)
        line("cooling")
        set({ { "cooldownSweep", "radial" } })
        line("radial")
        set({ { "cooldownSweep", "line" } })
        line("line again")
        cd:Clear()
        line("cleared")
        -- (2026-12-13, the user's: spells' cooldowns and combat's never ran)
        -- the game's own duration object, one without our copy's methods:
        -- the line run on it as it is; an empty one (not secret) clears
        if cd.SetCooldownFromDurationObject then
            b.gameDur = { IsZero = function() return false end }
            cd:SetCooldownFromDurationObject(b.gameDur)
            line("game's duration")
            b.gameDur.IsZero = function() return true end
            cd:SetCooldownFromDurationObject(b.gameDur, true)
            line("game's empty duration")
            cd:Clear()
        else
            print("look line game's duration", "no SetCooldownFromDurationObject in this run")
        end
        local secret = ns.IsSecret
        -- (2026-12-13, /mdlui cdtrace in combat: the client refuses secret
        -- times to our own duration object) the game's for the action
        local AB = C_ActionBar
        local abd = AB and AB.GetActionCooldownDuration
        if AB then
            AB.GetActionCooldownDuration = function(action) return action == b.action and b.gameDur or nil end
        end
        if b.medaluiDur then
            b.medaluiDur.SetTimeFromStart = function() error("Secret values are only allowed during untainted execution") end
        end
        ns.IsSecret = function() return true end
        -- (a secret stand-in: a number it is not, compared it would fail)
        local hidden = setmetatable({}, { __lt = function() error("compared a secret") end,
            __le = function() error("compared a secret") end })
        local ok, err = pcall(cd.SetCooldown, cd, GetTime(), hidden)
        ns.IsSecret = secret
        line("secret " .. tostring(ok) .. (ok and "" or (" " .. tostring(err))))
        -- no such call in the client: no line, and no error
        if AB then AB.GetActionCooldownDuration = nil end
        ns.IsSecret = function() return true end
        local ok2 = pcall(cd.SetCooldown, cd, GetTime(), hidden)
        ns.IsSecret = secret
        line("secret, no game duration " .. tostring(ok2))
        if AB then AB.GetActionCooldownDuration = abd end
        cd:Clear()
        C_DurationUtil = du
    end)()
    print("look window stale=" .. optionsStale())
end
return true
