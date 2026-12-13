-- The action buttons: Blizzard's own, moved onto the bar's windows. Keeping
-- Blizzard's buttons keeps their secure clicks, key bindings, drag and drop
-- and bar paging without a library, and by default their art too, so the
-- bar looks as Blizzard's does. The Bare icons option restyles them as
-- WeakAuras-style icons instead.
--
--   row 1   ActionButton1-12               action bar 1 (paged by stance, stealth)
--   row 2   MultiBarBottomLeftButton1-12   action bar 2, with Rows at 2 or 3
--   row 3   MultiBarBottomRightButton1-12  action bar 3, with Rows at 3
--
-- Only when the Action bar option is on (settings.lua); otherwise every bar
-- stays Blizzard's, or whichever action-bar addon the player runs. A bar
-- the Rows option leaves out stays Blizzard's too.
--
-- With Bare icons, what a WeakAuras icon shows that Blizzard's does not is drawn here: the
-- cooldown time centred on the icon, and keybind text at the top-right. With either look an
-- ability out of range of an enemy target turns red (Tint, below).
-- Where the cooldown frame can draw its own countdown (Forever, retail) that text is used,
-- restyled: there a cooldown's numbers may be secret, and Lua cannot subtract them.
local _, ns = ...

local buttons = {}
local extraButtons = {}
ns.actionButtons = buttons
ns.extraButtons = extraButtons

-- Extra bar buttons: empty slots (no action placed, and no grid active)
-- hide completely along with their keybind text. Action Bar 1 and the
-- light console profile center grid (bar7) stay visible when empty.
local gridShown = false

local function ButtonShowsGrid()
    if gridShown or ns.keybinding then return true end
    local GetCursorInfo = _G.GetCursorInfo
    if GetCursorInfo and GetCursorInfo() ~= nil then return true end
    return false
end

local function ButtonHasAction(btn)
    if btn.HasAction then
        local has = btn:HasAction()
        if has ~= nil then return has and true or false end
    end
    local action = btn.action
    if not action then
        if btn.CalculateAction then
            action = btn:CalculateAction()
        elseif _G.ActionButton_CalculateAction then
            action = _G.ActionButton_CalculateAction(btn)
        end
    end
    return (action and ns.HasAction(action)) and true or false
end

local function Part(btn, key, suffix)
    return btn[key] or _G[btn:GetName() .. (suffix or key)]
end

local function Hide(region)
    if region then region:SetAlpha(0) end
end

local function Overlay(btn, r, g, b, a)
    local t = btn:CreateTexture()
    t:SetColorTexture(r, g, b, a)
    t:SetAllPoints(btn.medaluiIcon)
    return t
end

-- Blizzard redraws a button's frame art: Classic with SetNormalTexture,
-- the Edit Mode clients with SetNormalAtlas and UpdateButtonArt (which also
-- puts its atlas on whatever the pushed texture is, here ours).
local function Reskin(btn)
    local normal = btn:GetNormalTexture()
    Hide(normal)
    ns.Mute(normal)
    if btn.medaluiPushed then
        btn.medaluiPushed:SetColorTexture(0, 0, 0, 0.35)
        btn:SetPushedTexture(btn.medaluiPushed)
    end
end

-- The cooldown's own countdown, where it has one; false keeps the ticker's.
local function NativeCountdown(cd)
    if not cd.GetCountdownFontString then return false end
    cd:SetHideCountdownNumbers(false)
    -- the global cooldown (1.5s) gets the swipe but no number
    if cd.SetMinimumCountdownDuration then cd:SetMinimumCountdownDuration(1600) end
    local fs = cd:GetCountdownFontString()
    if fs then
        fs:SetFont(ns.font, 14, "OUTLINE")
        fs:SetTextColor(unpack(ns.colors.text))
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", 0, 0)
    end
    return true
end

-- Format raw keybind names into clean, readable abbreviations
local function FormatHotkey(text)
    if not text or text == "" then return "" end
    local range = _G.RANGE_INDICATOR
    if (range and text == range) or text == "•" or text == "●" or text == " " then
        return ""
    end
    text = text:gsub("KEY_", "")
    text = text:gsub("SHIFT%-", "s-")
    text = text:gsub("CTRL%-", "c-")
    text = text:gsub("ALT%-", "a-")
    text = text:gsub("META%-", "m-")
    text = text:gsub("STRG%-", "c-")
    text = text:gsub("BUTTON(%d+)", "M%1")
    text = text:gsub("MOUSEWHEELUP", "WU")
    text = text:gsub("MOUSEWHEELDOWN", "WD")
    text = text:gsub("NUMPAD(%d+)", "N%1")
    text = text:gsub("PAGEUP", "PU")
    text = text:gsub("PAGEDOWN", "PD")
    text = text:gsub("SPACE", "Spc")
    text = text:gsub("INSERT", "Ins")
    text = text:gsub("DELETE", "Del")
    text = text:gsub("HOME", "Hm")
    text = text:gsub("END", "End")
    return text
end

-- keybind.lua names every button's command; its binder sets them
local function ButtonBindingName(btn)
    return ns.BindingCommand and ns.BindingCommand(btn)
        or btn.buttonType and (btn.buttonType .. (btn:GetID() or ""))
end

-- Keybind text at size 0 is hidden, on the buttons the bar's options look
-- after (ApplyLook); the overhead's, which share Style, keep theirs.
local function HotkeyAlpha(btn)
    return (btn.medaluiLook and (tonumber(ns.db.hotkeySize) or 1) <= 0) and 0 or 1
end

local function UpdateHotkey(btn)
    local hotkey = btn.medaluiHotkey or Part(btn, "HotKey")
    if not hotkey then return end
    if ns.db.hideEmpty and btn.medaluiExtra and not (ButtonHasAction(btn) or ButtonShowsGrid()) then
        hotkey.medaluiSetting = true
        hotkey:SetText("")
        hotkey.medaluiSetting = false
        hotkey:Hide()
        return
    end
    local text = hotkey:GetText()
    local range = _G.RANGE_INDICATOR
    if not text or text == "" or (range and text == range) or text == "•" or text == "●" then
        local GetBindingKey = _G.GetBindingKey
        local GetBindingText = _G.GetBindingText
        if GetBindingKey then
            local bName = ButtonBindingName(btn)
            local key = bName and GetBindingKey(bName)
            if key then
                text = GetBindingText and GetBindingText(key, "KEY_") or key
            end
        end
    end
    local formatted = FormatHotkey(text)
    if formatted and formatted ~= "" then
        hotkey.medaluiSetting = true
        hotkey:SetText(formatted)
        hotkey.medaluiSetting = false
        hotkey:SetTextColor(unpack(ns.colors.text))
        hotkey:SetAlpha(HotkeyAlpha(btn))
        hotkey:Show()
    else
        -- guarded like the set above: the SetText hook would call us again, forever
        hotkey.medaluiSetting = true
        hotkey:SetText("")
        hotkey.medaluiSetting = false
        hotkey:Hide()
    end
end

local function UpdateExtraButton(btn)
    if not btn or not btn.medaluiExtra or btn.medaluiUpdating then return end
    btn.medaluiUpdating = true
    local show = not ns.db.hideEmpty or ButtonHasAction(btn) or ButtonShowsGrid()
    local alpha = show and 1 or 0
    if btn:GetAlpha() ~= alpha then
        btn.medaluiSettingAlpha = true
        btn:SetAlpha(alpha)
        btn.medaluiSettingAlpha = false
    end
    local hotkey = btn.medaluiHotkey or Part(btn, "HotKey")
    if not show then
        if hotkey then
            hotkey.medaluiSetting = true
            hotkey:SetText("")
            hotkey.medaluiSetting = false
            hotkey:Hide()
        end
    else
        if ns.db.bareIcons then
            UpdateHotkey(btn)
        else
            if hotkey and hotkey:GetText() and hotkey:GetText() ~= ""
                and hotkey:GetText() ~= _G.RANGE_INDICATOR then
                hotkey:Show()
            else
                UpdateHotkey(btn)
            end
        end
    end
    btn.medaluiUpdating = false
end

local function UpdateAllExtraButtons(slot)
    for _, btn in ipairs(extraButtons) do
        local a = btn.action or (btn.CalculateAction and btn:CalculateAction())
        if not slot or slot == 0 or a == slot then
            UpdateExtraButton(btn)
        end
    end
end
ns.UpdateAllExtraButtons = UpdateAllExtraButtons

local function Style(btn)
    local icon = Part(btn, "icon", "Icon")
    btn.medaluiIcon = icon
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)       -- past the icon's own border
    if btn.IconMask then icon:RemoveMaskTexture(btn.IconMask) end

    Hide(Part(btn, "Border"))
    Hide(Part(btn, "Name"))
    Hide(_G[btn:GetName() .. "FloatingBG"])
    Hide(btn.SlotBackground)
    Hide(btn.SlotArt)
    ns.Mute(btn.NewActionTexture)              -- the glow on a newly learned spell
    if btn.SpellHighlightTexture then btn.SpellHighlightTexture:SetAllPoints(icon) end
    local flash = Part(btn, "Flash")
    if flash then flash:SetAllPoints(icon) end

    btn:SetHighlightTexture(Overlay(btn, 1, 1, 1, 0.15))
    btn.medaluiPushed = Overlay(btn, 0, 0, 0, 0.35)
    if btn.SetCheckedTexture then
        btn:SetCheckedTexture(Overlay(btn, 0.77, 0.65, 0.34, 0.35))
    end
    Reskin(btn)
    for _, method in ipairs({ "SetNormalTexture", "SetNormalAtlas", "UpdateButtonArt" }) do
        if btn[method] then hooksecurefunc(btn, method, Reskin) end
    end

    local cd = Part(btn, "cooldown", "Cooldown")
    cd:ClearAllPoints()
    cd:SetAllPoints(icon)
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.6) end
    btn.medaluiNative = NativeCountdown(cd)
    if not btn.medaluiNative and cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end

    -- Text rides above the cooldown swipe, which would otherwise dim it.
    local over = CreateFrame("Frame", nil, btn)
    over:SetAllPoints(icon)
    over:SetFrameLevel(cd:GetFrameLevel() + 1)
    btn.medaluiOver = over
    btn.medaluiTimer = ns.Text(over, 16)
    btn.medaluiTimer:SetFont(ns.font, 16, "OUTLINE")
    btn.medaluiTimer:SetPoint("CENTER", 0, 0)
    local count = Part(btn, "Count")
    if count then
        count:SetParent(over)
        count:SetFont(ns.font, 12, "OUTLINE")
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", -1, 1)
    end
    local hotkey = Part(btn, "HotKey")
    if hotkey then
        btn.medaluiHotkey = hotkey
        hotkey:SetParent(over)
        hotkey:SetFont(ns.font, 11, "OUTLINE")
        hotkey:SetTextColor(unpack(ns.colors.text))
        hotkey:ClearAllPoints()
        hotkey:SetPoint("TOPRIGHT", over, "TOPRIGHT", -1, -1)
        hotkey:SetDrawLayer("OVERLAY")
        hotkey:SetAlpha(1)
        hooksecurefunc(hotkey, "SetText", function(self)
            if self.medaluiSetting then return end
            UpdateHotkey(btn)
        end)
        hooksecurefunc(hotkey, "SetVertexColor", function(self)
            if self.medaluiSetting then return end
            self.medaluiSetting = true
            self:SetTextColor(unpack(ns.colors.text))
            self.medaluiSetting = false
        end)
        UpdateHotkey(btn)
    end
end
ns.StyleButton = Style

-- ------------------------------------------------------------ the look
-- The Action Bar page's Text and Cooldowns options, on the bar's buttons
-- (bars 1-3 and the Reticule's grid), bare icons or Blizzard's art.
-- A size scales what the button drew on its own, read off it the first time,
-- so 1 leaves Blizzard's art and Style's sizes as they were.
local function Scale(region, base, scale)
    if base[1] then region:SetFont(base[1], math.max(1, math.floor(base[2] * scale + 0.5)), base[3]) end
end

-- (2026-12-13, the user's: "add the horizontal sweep to action bars (the
-- sweep option that auras use). Make it the default") the line: a vertical
-- bar under the cooldown's frame (its numbers stay over it), filled from
-- the bottom by the time left, its fill's top the line, as the Cooldown
-- Manager's (cooldowns/display.lua). In combat the game's times may be
-- secret: never read here. The button keeps a duration object the game's
-- own calls on the cooldown set (SetTimeFromStart takes secret times), and
-- the bar runs on it (SetTimerDuration).
local WHITE = "Interface\\Buttons\\WHITE8X8"
local REMAINING = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
-- (a client that can't run a bar on a duration object keeps the round one)
local timed
local function Capable()
    if timed == nil then
        local probe = CreateFrame("StatusBar")
        timed = REMAINING ~= nil and probe.SetTimerDuration ~= nil
        probe:Hide()
    end
    return timed and C_DurationUtil ~= nil and C_DurationUtil.CreateDuration ~= nil
end
local function LineOn()
    return ns.db.cooldownSwipe and ns.db.cooldownSweep ~= "radial" and Capable()
end
local function LineRun(btn)
    local bar = btn.medaluiLine
    if not bar then return end
    local src = btn.medaluiSource
    local on = btn.medaluiCooling and LineOn() and src ~= nil and bar.SetTimerDuration ~= nil
        and REMAINING ~= nil
    local err
    if on then on, err = pcall(bar.SetTimerDuration, bar, src, 0, REMAINING) end
    bar:SetShown(on and true or false)
    if ns.cdTrace then
        ns.CdTrace(btn, "run: cooling=" .. tostring(btn.medaluiCooling) .. " lineOn=" .. tostring(LineOn())
            .. " source=" .. (src == nil and "none" or src == btn.medaluiDur and "ours" or "game's")
            .. " shown=" .. tostring(on and true or false) .. (err and (" (" .. tostring(err) .. ")") or ""))
    end
end
-- (2026-12-13, the user's: "only working on global cooldown out of combat,
-- never in combat or for spell cooldowns") /mdlui cdtrace: every call the
-- game makes on a bar button's cooldown, whether its times are secret, and
-- what the line did with it
function ns.CdTrace(btn, text)
    print("|cffe0b84aMedalUI|r cd " .. (btn.GetName and btn:GetName() or "?") .. " " .. text)
end
local function Secret(v)
    if v == nil then return "nil" end
    if ns.IsSecret(v) then return "secret" end
    return type(v) == "number" and ("%.2f"):format(v) or type(v)
end
-- the game's duration object for what the button holds: its action's
-- cooldown, else its spell's; nil and why, without either
local function GameDuration(btn)
    local action = btn.action
    if type(action) ~= "number" then return nil, "unknown: no action" end
    local AB = C_ActionBar
    if AB and AB.GetActionCooldownDuration then
        local ok, d = pcall(AB.GetActionCooldownDuration, action)
        if ok and d then return d, "from the action" end
    end
    local S = C_Spell
    local info = AB and AB.GetActionInfo or GetActionInfo
    if S and S.GetSpellCooldownDuration and info then
        local ok, kind, id = pcall(info, action)
        if ok and kind == "spell" and id then
            local ok2, d = pcall(S.GetSpellCooldownDuration, id)
            if ok2 and d then return d, "from the spell" end
        end
    end
    return nil, ("none (action api %s, spell api %s)"):format(tostring(AB and AB.GetActionCooldownDuration ~= nil),
        tostring(S and S.GetSpellCooldownDuration ~= nil))
end
local function Line(btn, cd)
    if btn.medaluiLine then return btn.medaluiLine end
    local bar = CreateFrame("StatusBar", nil, btn)
    local level = cd:GetFrameLevel()
    bar:SetFrameLevel(level)
    cd:SetFrameLevel(level + 1)
    if btn.medaluiOver then btn.medaluiOver:SetFrameLevel(level + 2) end   -- (the text, over both)
    bar:SetAllPoints(cd)
    bar:SetOrientation("VERTICAL")
    bar:SetStatusBarTexture(WHITE)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(0)
    local fill = bar:GetStatusBarTexture()
    fill:SetVertexColor(0, 0, 0, 0.6)          -- (the round sweep's shade)
    local line = bar:CreateTexture(nil, "OVERLAY")
    line:SetColorTexture(1, 1, 1, 0.9)
    line:SetHeight(1)
    line:SetPoint("LEFT", bar, "LEFT")
    line:SetPoint("RIGHT", bar, "RIGHT")
    line:SetPoint("TOP", fill, "TOP")
    bar.fill, bar.line = fill, line
    bar:Hide()
    btn.medaluiLine = bar
    btn.medaluiDur = C_DurationUtil and C_DurationUtil.CreateDuration and C_DurationUtil.CreateDuration() or nil
    local function Active(on, src)
        btn.medaluiCooling = on and true or false
        btn.medaluiSource = on and src or nil
        LineRun(btn)
    end
    hooksecurefunc(cd, "SetCooldown", function(_, start, dur, modRate)
        if ns.cdTrace then
            ns.CdTrace(btn, ("SetCooldown(%s, %s, %s)"):format(Secret(start), Secret(dur), Secret(modRate)))
        end
        -- (a secret is never compared)
        if not ns.IsSecret(dur) and (tonumber(dur) or 0) <= 0 then return Active(false) end
        -- (2026-12-13, /mdlui cdtrace in combat: "Secret values are only
        -- allowed during untainted execution" for SetTimeFromStart) secret
        -- times, the game's own duration object for the button's action
        -- (or its spell) instead: one it made holds them
        if ns.IsSecret(start) or ns.IsSecret(dur) then
            local d, how = GameDuration(btn)
            if ns.cdTrace then ns.CdTrace(btn, "secret times: the game's duration " .. how) end
            return Active(d ~= nil, d)
        end
        if not btn.medaluiDur then return end
        local ok, err = pcall(btn.medaluiDur.SetTimeFromStart, btn.medaluiDur, start, dur, modRate or 1)
        if ns.cdTrace and not ok then ns.CdTrace(btn, "SetTimeFromStart refused: " .. tostring(err)) end
        Active(ok, btn.medaluiDur)
    end)
    -- (the game's own duration object, run on as it is: no copy of ours)
    if cd.SetCooldownFromDurationObject then
        hooksecurefunc(cd, "SetCooldownFromDurationObject", function(_, obj, clearIfZero)
            if ns.cdTrace then
                ns.CdTrace(btn, ("SetCooldownFromDurationObject(%s, %s)"):format(type(obj), tostring(clearIfZero)))
            end
            -- (an empty one clears: asked where the answer isn't secret)
            local zero = false
            if obj and obj.IsZero then
                local ok, z = pcall(obj.IsZero, obj)
                zero = ok and not ns.IsSecret(z) and z == true
            end
            Active(obj ~= nil and not zero, obj)
        end)
    end
    for _, method in ipairs({ "SetCooldownDuration", "SetCooldownUNIX" }) do
        if cd[method] then
            hooksecurefunc(cd, method, function(_, a, b)
                if ns.cdTrace then
                    ns.CdTrace(btn, ("%s(%s, %s), not followed"):format(method, Secret(a), Secret(b)))
                end
            end)
        end
    end
    if cd.Clear then
        hooksecurefunc(cd, "Clear", function()
            if ns.cdTrace then ns.CdTrace(btn, "Clear()") end
            Active(false)
        end)
    end
    if cd.HasScript and cd:HasScript("OnCooldownDone") then
        cd:HookScript("OnCooldownDone", function()
            if ns.cdTrace then ns.CdTrace(btn, "OnCooldownDone") end
            Active(false)
        end)
    end
    return bar
end

local function ApplyCooldown(btn)
    local cd = Part(btn, "cooldown", "Cooldown")
    if not cd then return end
    local line = LineOn()
    if line or btn.medaluiLine then
        Line(btn, cd)
        LineRun(btn)
    end
    if cd.SetDrawSwipe then cd:SetDrawSwipe(ns.db.cooldownSwipe and not line and true or false) end
    if cd.SetDrawEdge then cd:SetDrawEdge(ns.db.cooldownEdge and not line and true or false) end
    -- on, the flash is left to Blizzard, which turns it off on a faded bar
    if cd.SetDrawBling and not ns.db.cooldownBling then cd:SetDrawBling(false) end
    -- the ticker's buttons draw their own number and keep the cooldown's hidden
    local ticker = btn.medaluiTimer and not btn.medaluiNative
    if cd.SetHideCountdownNumbers and not ticker then
        local mode = ns.db.cooldownText
        if mode == "show" or mode == "hide" then
            cd:SetHideCountdownNumbers(mode == "hide")
            btn.medaluiForcedNumbers = true
        elseif btn.medaluiNative then
            cd:SetHideCountdownNumbers(false)          -- bare icons show them
        elseif btn.medaluiForcedNumbers then
            -- back to the game's Show cooldown numbers option
            btn.medaluiForcedNumbers = nil
            cd:SetHideCountdownNumbers(not (GetCVarBool and GetCVarBool("countdownForCooldowns")))
        end
    end
    local fs = cd.GetCountdownFontString and cd:GetCountdownFontString()
    if fs then
        btn.medaluiCountdownFont = btn.medaluiCountdownFont or { fs:GetFont() }
        Scale(fs, btn.medaluiCountdownFont, tonumber(ns.db.cooldownTextSize) or 1)
    end
end

local function ApplyLook(btn)
    -- a client without the global (below) redraws through the button's own method
    if not btn.medaluiLook and not _G.ActionButton_UpdateCooldown and btn.UpdateCooldown then
        hooksecurefunc(btn, "UpdateCooldown", ApplyCooldown)
    end
    btn.medaluiLook = true
    local hotkey = btn.medaluiHotkey or Part(btn, "HotKey")
    if hotkey then
        btn.medaluiHotkeyFont = btn.medaluiHotkeyFont or { hotkey:GetFont() }
        local size = tonumber(ns.db.hotkeySize) or 1
        if size > 0 then Scale(hotkey, btn.medaluiHotkeyFont, size) end
        hotkey:SetAlpha(HotkeyAlpha(btn))
    end
    ApplyCooldown(btn)
end
ns.ApplyButtonLook = ApplyLook

-- Blizzard redraws a cooldown (and sets its edge and flash) each time one
-- starts: the options go back on after it.
if _G.ActionButton_UpdateCooldown then
    hooksecurefunc("ActionButton_UpdateCooldown", function(btn)
        if btn and btn.medaluiLook then ApplyCooldown(btn) end
    end)
end

for _, key in ipairs({ "hotkeySize", "cooldownText", "cooldownTextSize", "cooldownSwipe", "cooldownSweep",
    "cooldownEdge" }) do
    ns.OnSetting(key, function()
        for _, btn in ipairs(buttons) do ApplyLook(btn) end
    end)
end
ns.OnSetting("cooldownBling", function(on)
    for _, btn in ipairs(buttons) do
        local cd = Part(btn, "cooldown", "Cooldown")
        if cd and cd.SetDrawBling then cd:SetDrawBling(on and true or false) end
    end
end)

-- ------------------------------------------------------------ the range tint
-- An ability out of range of an enemy target turns its icon red, with
-- Blizzard's art or bare icons: Blizzard's own range mark is the hotkey
-- text alone, which an unbound button does not have. A friendly target
-- out of reach (a heal) leaves the icon be. Both looks repaint on the
-- ticker, below: range is polled, since Blizzard's range event does not
-- reach the adopted buttons (2026-11-05: with the art, the tint stuck red
-- as the player walked into range; the bare icons, polled, did not). With
-- Blizzard's art the tint also rides on Blizzard's own updates
-- (UpdateUsable, the range indicator) and, red no longer, puts back the
-- colour Blizzard's UpdateUsable gives; bare icons keep their own colours.
local RED = { 0.85, 0.25, 0.25 }
local BLIZZARD = { usable = { 1, 1, 1 }, mana = { 0.5, 0.5, 1 }, unusable = { 0.4, 0.4, 0.4 } }
local BARE = { usable = { 1, 1, 1 }, mana = { 0.4, 0.45, 0.9 }, unusable = { 0.45, 0.45, 0.45 } }

local function EnemyTarget()
    local exists = UnitExists("target")
    if ns.IsSecret(exists) or not exists then return false end
    local enemy = UnitCanAttack("player", "target")
    return not ns.IsSecret(enemy) and enemy and true or false
end

-- nil from the client is "no range to check" (no target, a self buff)
local function OutOfRange(action)
    local inRange = ns.IsActionInRange(action)
    if ns.IsSecret(inRange) or not (inRange == false or inRange == 0) then return false end
    return EnemyTarget()
end

local function Tint(btn)
    local action, icon = btn.action, btn.medaluiIcon or Part(btn, "icon", "Icon")
    if not (action and icon and ns.HasAction(action)) then return end
    local red = OutOfRange(action)
    local bare = ns.db.bareIcons
    -- Blizzard's art: its own colour stands unless the tint has to change it
    if not (bare or red or btn.medaluiRed) then return end
    btn.medaluiRed = red
    if red then
        icon:SetVertexColor(unpack(RED))
        return
    end
    local colours = bare and BARE or BLIZZARD
    local usable, noMana = ns.IsUsableAction(action)
    if ns.IsSecret(usable) or ns.IsSecret(noMana) or usable then
        icon:SetVertexColor(unpack(colours.usable))
    elseif noMana then
        icon:SetVertexColor(unpack(colours.mana))
    else
        icon:SetVertexColor(unpack(colours.unusable))
    end
end

local adopted = {}
if ActionButton_UpdateRangeIndicator then
    hooksecurefunc("ActionButton_UpdateRangeIndicator", function(btn)
        if adopted[btn] then Tint(btn) end
    end)
end
ns.On("PLAYER_TARGET_CHANGED", function()
    for _, btn in ipairs(buttons) do Tint(btn) end
end)

local function Adopt(btn, slot, parent, isExtra)
    parent = parent or ns.actionBar
    btn:SetParent(parent)
    btn:SetFrameStrata(parent:GetFrameStrata())
    btn:SetFrameLevel(not slot.piece and slot[3] < 0 and (ns.levels.art + 2) or ns.levels.actionButtons)
    ns.PlaceOnBar(btn, slot)
    if ns.db.bareIcons then Style(btn) end
    table.insert(buttons, btn)
    adopted[btn] = true
    if btn.UpdateUsable then hooksecurefunc(btn, "UpdateUsable", Tint) end
    if isExtra then
        table.insert(extraButtons, btn)
        btn.medaluiExtra = true
        for _, method in ipairs({ "Update", "UpdateAction", "SetShowGrid", "SetAlpha" }) do
            if btn[method] then
                if method == "SetAlpha" then
                    hooksecurefunc(btn, "SetAlpha", function(self, a)
                        if self.medaluiExtra and not self.medaluiSettingAlpha then
                            local s = not ns.db.hideEmpty or ButtonHasAction(self) or ButtonShowsGrid()
                            local target = s and 1 or 0
                            if a ~= target then
                                self.medaluiSettingAlpha = true
                                self:SetAlpha(target)
                                self.medaluiSettingAlpha = false
                            end
                        end
                    end)
                else
                    hooksecurefunc(btn, method, UpdateExtraButton)
                end
            end
        end
        local hotkey = Part(btn, "HotKey")
        if hotkey then
            hooksecurefunc(hotkey, "Show", function(self)
                if self.medaluiSetting then return end
                if ns.db.hideEmpty and btn.medaluiExtra and not (ButtonHasAction(btn) or ButtonShowsGrid()) then
                    self.medaluiSetting = true
                    self:Hide()
                    self.medaluiSetting = false
                end
            end)
        end
        UpdateExtraButton(btn)
    end
    ApplyLook(btn)
end

-- Blizzard hides countdown numbers unless the player's interface option
-- asks for them; bare icons always show them, and the Cooldown numbers
-- option can say either way on any of the bar's buttons.
if ActionButton_UpdateCooldownNumberHidden then
    hooksecurefunc("ActionButton_UpdateCooldownNumberHidden", function(btn)
        if btn.medaluiLook then
            ApplyCooldown(btn)
        elseif btn.medaluiNative then
            btn.cooldown:SetHideCountdownNumbers(false)
        end
    end)
end

if _G.ActionButton_Update then
    hooksecurefunc("ActionButton_Update", function(btn)
        if btn and btn.medaluiExtra then UpdateExtraButton(btn) end
    end)
end

if _G.ActionButton_ShowGrid then
    hooksecurefunc("ActionButton_ShowGrid", function(btn)
        if btn and btn.medaluiExtra then UpdateExtraButton(btn) end
    end)
end

if _G.ActionButton_HideGrid then
    hooksecurefunc("ActionButton_HideGrid", function(btn)
        if btn and btn.medaluiExtra then UpdateExtraButton(btn) end
    end)
end

if _G.ActionButton_UpdateHotkeys then
    hooksecurefunc("ActionButton_UpdateHotkeys", function(btn)
        if ns.db.bareIcons and btn and btn.medaluiHotkey then
            UpdateHotkey(btn)
        end
    end)
end

ns.On("ACTIONBAR_SHOWGRID", function()
    gridShown = true
    UpdateAllExtraButtons()
end)

ns.On("ACTIONBAR_HIDEGRID", function()
    gridShown = (_G.GetCursorInfo and _G.GetCursorInfo() ~= nil) or false
    UpdateAllExtraButtons()
end)

ns.On("CURSOR_CHANGED", function()
    local hasCursor = (_G.GetCursorInfo and _G.GetCursorInfo() ~= nil) or false
    if hasCursor ~= gridShown then
        gridShown = hasCursor
        UpdateAllExtraButtons()
    end
end)

ns.On("ACTIONBAR_SLOT_CHANGED", function(slot)
    UpdateAllExtraButtons(slot)
end)

ns.On("ACTIONBAR_PAGE_CHANGED", function()
    UpdateAllExtraButtons()
end)

ns.On("UPDATE_BONUS_ACTIONBAR", function()
    UpdateAllExtraButtons()
end)

ns.On("PLAYER_ENTERING_WORLD", function()
    UpdateAllExtraButtons()
end)

ns.On("UPDATE_BINDINGS", function()
    if ns.db.bareIcons then
        for _, btn in ipairs(buttons) do
            UpdateHotkey(btn)
        end
    end
    UpdateAllExtraButtons()
end)

ns.OnSetting("hideEmpty", function()
    UpdateAllExtraButtons()
end)

local ticker = CreateFrame("Frame")
ticker:Hide()
ns.barTicker = ticker

-- Each row's buttons, and the Blizzard bar they leave. Action bar 1's is
-- MainActionBar on the newest Edit Mode clients, MainMenuBar before them (on
-- Classic Era the bottom bars hang off MainMenuBar too, so they go with it).
local ROWS = {
    { "ActionButton", function() return MainActionBar or MainMenuBar end },
    { "MultiBarBottomLeftButton", function() return MultiBarBottomLeft end },
    { "MultiBarBottomRightButton", function() return MultiBarBottomRight end },
}

-- Secure buttons only move out of combat; a /reload in combat waits. The
-- tray is not secure, so it is drawn at once.
-- Unbound's bars (bars/free.lua) adopt their buttons as these rows do
ns.AdoptButton = Adopt

ns.On("PLAYER_LOGIN", function()
    if not ns.db.actionBar then return end
    if ns.unbound then
        if ns.BuildFreeBars then ns.BuildFreeBars() end
        ticker:Show()
        return
    end
    local rows = math.max(1, math.min(#ROWS, tonumber(ns.db.rows) or 1))
    local tray, slots, extra = ns.BuildBar(rows)
    ns.OutOfCombat(function()
        for r = 1, rows do
            local prefix, bar = ROWS[r][1], ROWS[r][2]()
            local parent = (r == 1) and tray or extra
            for i, slot in ipairs(slots[r]) do Adopt(_G[prefix .. i], slot, parent, r > 1) end
            ns.Kill(bar)
        end
        -- Blizzard's own art keeps its own cooldown display; the ticker
        -- only tints it (range)
        ticker:Show()
    end)
end)

-- --------------------------------------------------------------- the ticker
-- Ten times a second: the tint; and, bare icons only, the cooldown clock
-- where the cooldown frame cannot draw one. The global cooldown (1.5s and
-- under) gets the swipe but no number.
local function Clock(t)
    if t >= 3600 then return format("%dh", math.ceil(t / 3600)) end
    if t >= 60 then return format("%d:%02d", math.floor(t / 60), math.floor(t % 60)) end
    return format("%d", math.ceil(t))
end

local function Remaining(action, now)
    local start, duration, enable = ns.ActionCooldown(action)
    if ns.IsSecret(start) or ns.IsSecret(duration) then return end
    if enable == 0 or enable == false or not start or start == 0 or duration <= 1.5 then return end
    local left = start + duration - now
    if left > 0 then return left end
end

local function Update(btn, now)
    local action, timer = btn.action, btn.medaluiTimer
    if btn.medaluiExtra then UpdateExtraButton(btn) end
    if not action or not ns.HasAction(action) then
        if timer then timer:SetText("") end
        return
    end
    Tint(btn)
    if btn.medaluiNative then return end
    local left = ns.db.cooldownText ~= "hide" and Remaining(action, now)
    local text = left and Clock(left) or ""
    if text ~= timer:GetText() then
        local scale = btn.medaluiLook and tonumber(ns.db.cooldownTextSize) or 1
        timer:SetFont(ns.font, math.floor((#text > 2 and 13 or 16) * scale + 0.5), "OUTLINE")
        timer:SetText(text)
    end
end

local elapsed = 0
ticker:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.1 then return end
    elapsed = 0
    local now, bare = GetTime(), ns.db.bareIcons
    for _, btn in ipairs(buttons) do
        if btn:IsVisible() then
            if bare then Update(btn, now) else Tint(btn) end
        end
    end
end)
