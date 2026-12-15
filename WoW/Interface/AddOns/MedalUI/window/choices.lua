-- A footer button's choices dialog (ns.window.Choices), split out of
-- window/shell.lua: loaded after it, which gives it its ink and dim.
local _, ns = ...

local GOLD = ns.gold.light

-- A footer button's choices, in a dialog over it (the quest log's Sort,
-- the spellbook's Top rank): the game menu's options' look (window/gamemenu.lua,
-- its joined keys), a notch down to the button, a small heading, and a key
-- for each choice sharing the width. A pick sets it and the dialog stays, its
-- key held; a click anywhere else, the button again, Escape, or Close shuts it.
--
--   local pop = ns.window.Choices{ name (global, for Escape), title, width,
--                   choices = { { value, label, tip } }, Get(), Set(value),
--                   Anchor() -> the button, Opened(open) (the button marked),
--                   side = "left" (beside the button, at its left, the notch
--                   pointing right: the side panel's column, on the right
--                   strip; else over it), or "right" (past the right edge
--                   of Clear() -> a window, level with the button, the
--                   notch pointing left: the NPC box's Sort) }
--   pop.Open(), pop.Close(), pop.Toggle(), pop.IsOpen(), pop.Mark() (after
--   a change elsewhere); pop.frame, pop.catcher, pop.keys (each .word, .held)
--   toggles = { { key, label, tip } } (optional): rows under the choices,
--   each a switch on or off by itself (spec.GetToggle(key),
--   spec.SetToggle(key, on)); pop.toggles (each .key, .held)
local POP_DIM = ns.window.popDim
local POP_SEG = 22
-- (2026-12-13, the user's pick A of /workspace/choices-mockup.png, "Iron
-- strip") the /mui iron: the plate's rim and cut corners (ns.iron.Box), an
-- engraved heading, the choices one joined strip of iron keys in a recess,
-- each as wide as its word (they spilt out of even shares), the one in use
-- edged in gold; the toggles under a rule, each a row with a pill at its
-- right, as /mui's switches.
local POP_PAD, POP_HEAD, POP_KEY_PAD, POP_ROW, POP_PILL_W, POP_PILL_H = 14, 30, 13, 26, 36, 18
local POP_FACE = { 0.16, 0.145, 0.125 }
local function PopEdge(parent, layer)
    local e = {}
    for i, pt in ipairs({ { "TOPLEFT", "TOPRIGHT", 0, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 0, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, 0 }, { "TOPRIGHT", "BOTTOMRIGHT", 1, 0 } }) do
        local t = parent:CreateTexture(nil, layer or "OVERLAY")
        t:SetPoint(pt[1])
        t:SetPoint(pt[2])
        if pt[3] == 1 then t:SetWidth(1) else t:SetHeight(1) end
        t:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        e[i] = t
    end
    function e.SetShown(on) for _, t in ipairs(e) do t:SetShown(on) end end
    return e
end
function ns.window.Choices(spec)
    local pop = {}
    local function Build()
        if pop.frame then return pop.frame end
        local I = ns.iron
        local catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("FULLSCREEN_DIALOG")
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:SetScript("OnClick", function() pop.Close() end)
        catcher:Hide()
        local f = CreateFrame("Frame", spec.name, catcher)
        f:SetFrameLevel(catcher:GetFrameLevel() + 5)
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        local shadow = f:CreateTexture(nil, "BACKGROUND", nil, -8)
        shadow:SetPoint("TOPLEFT", 4, -6)
        shadow:SetPoint("BOTTOMRIGHT", 4, -6)
        shadow:SetColorTexture(0, 0, 0, 0.55)
        f.plate = I.Box(f)
        -- the notch, out to the button: a gold diamond, its inner half the
        -- plate's face
        local notch = f:CreateTexture(nil, "BACKGROUND", nil, -7)
        notch:SetSize(11, 11)
        local left, right = spec.side == "left", spec.side == "right"
        if right then
            notch:SetPoint("CENTER", f, "LEFT", -1, 0)
        else
            notch:SetPoint("CENTER", f, left and "RIGHT" or "BOTTOM", left and 1 or 0, left and 0 or -1)
        end
        notch:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        local fill = f:CreateTexture(nil, "BACKGROUND", nil, -6)
        fill:SetSize(9, 9)
        fill:SetPoint("CENTER", notch, "CENTER", right and 1 or left and -1 or 0, (left or right) and 0 or 1)
        fill:SetColorTexture(POP_FACE[1], POP_FACE[2], POP_FACE[3], 1)
        if notch.SetRotation then
            notch:SetRotation(math.pi / 4)
            fill:SetRotation(math.pi / 4)
        end
        local label = I.Engrave(ns.Text(f, 9))
        label:SetPoint("TOPLEFT", POP_PAD, -12)
        label:SetText(ns.Upper(spec.title))
        label:SetTextColor(0.67, 0.59, 0.43)
        -- the choices: keys as wide as their words, joined, in a recess
        local strip = CreateFrame("Frame", nil, f)
        strip:SetPoint("TOPLEFT", POP_PAD, -POP_HEAD)
        strip:SetHeight(POP_SEG)
        pop.recess = I.Recess(f, strip, POP_SEG, "BACKGROUND", 1, 2, 2)
        pop.keys = {}
        local x = 0
        for i, o in ipairs(spec.choices) do
            local k = CreateFrame("Button", nil, strip)
            k:RegisterForClicks("LeftButtonUp")
            k.word = I.Cut(ns.Text(k, 11))
            k.word:SetPoint("CENTER")
            k.word:SetText(o[2])
            local kw = math.ceil(k.word:GetStringWidth() or 0) + 2 * POP_KEY_PAD
            k:SetSize(kw, POP_SEG)
            k:SetPoint("TOPLEFT", x, 0)
            x = x + kw
            I.Keyed(k)
            k.edge = PopEdge(k)
            k.value = o[1]
            k:SetScript("OnClick", function()
                spec.Set(o[1])
                pop.Mark()
            end)
            k:SetScript("OnEnter", function(self)
                ns.Tip(self, ns.window.Outside, { title = o[2], { "hint", o[3] } })
            end)
            k:SetScript("OnLeave", function() GameTooltip:Hide() end)
            pop.keys[i] = k
        end
        strip:SetWidth(math.max(1, x))
        local width = math.max(x, 150)
        -- the toggles: a row each under a rule, the pill at its right
        pop.toggles = {}
        local y = -(POP_HEAD + POP_SEG + 8)
        if spec.toggles and #spec.toggles > 0 then
            local rule = I.Rule(f)
            rule:SetPoint("TOPLEFT", POP_PAD, y)
            rule:SetPoint("TOPRIGHT", -POP_PAD, y)
            y = y - 4
        end
        for i, o in ipairs(spec.toggles or {}) do
            local k = CreateFrame("Button", nil, f)
            k:RegisterForClicks("LeftButtonUp")
            k:SetPoint("TOPLEFT", POP_PAD, y)
            k:SetPoint("TOPRIGHT", -POP_PAD, y)
            k:SetHeight(POP_ROW)
            local glow = k:CreateTexture(nil, "HIGHLIGHT")
            glow:SetAllPoints()
            glow:SetColorTexture(1, 1, 1, 0.05)
            k.word = I.Engrave(ns.Text(k, 12))
            k.word:SetPoint("LEFT", 0, 0)
            k.word:SetText(o[2])
            local track = CreateFrame("Frame", nil, k)
            track:SetSize(POP_PILL_W, POP_PILL_H)
            track:SetPoint("RIGHT", 0, 0)
            local well = track:CreateTexture(nil, "BACKGROUND")
            well:SetAllPoints()
            well:SetColorTexture(0.055, 0.05, 0.047, 1)
            k.edge = PopEdge(track, "BORDER")
            k.tick = track:CreateTexture(nil, "ARTWORK")
            k.tick:SetPoint("TOPLEFT", 1, -1)
            k.tick:SetPoint("BOTTOMRIGHT", -1, 1)
            k.tick:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.28)
            k.knob = track:CreateTexture(nil, "OVERLAY")
            k.knob:SetTexture(ns.media .. "strips\\round")
            k.knob:SetSize(POP_PILL_H - 6, POP_PILL_H - 6)
            k.track = track
            width = math.max(width, math.ceil(k.word:GetStringWidth() or 0) + 16 + POP_PILL_W)
            k.key = o[1]
            k:SetScript("OnClick", function()
                spec.SetToggle(o[1], not spec.GetToggle(o[1]))
                pop.Mark()
            end)
            k:SetScript("OnEnter", function(self)
                ns.Tip(self, ns.window.Outside, { title = o[2], { "hint", o[3] } })
            end)
            k:SetScript("OnLeave", function() GameTooltip:Hide() end)
            pop.toggles[i] = k
            y = y - POP_ROW
        end
        if #pop.toggles == 0 then y = y + 8 end
        f:SetSize(width + 2 * POP_PAD, -y + 12)
        pop.frame, pop.catcher = f, catcher
        if spec.name and UISpecialFrames then table.insert(UISpecialFrames, spec.name) end
        f:SetScript("OnHide", function() pop.Close() end)
        return f
    end

    -- its keys as the choice now is: the one in use held, its word lit
    function pop.Mark()
        if not pop.keys then return end
        local now = spec.Get()
        local lit = ns.gold.light
        for _, k in ipairs(pop.keys) do
            k.held = k.value == now
            k.edge.SetShown(k.held)
            k.word:SetTextColor(unpack(k.held and lit or POP_DIM))
        end
        for _, k in ipairs(pop.toggles or {}) do
            local on = spec.GetToggle(k.key) and true or false
            k.held = on
            k.tick:SetShown(on)
            k.knob:ClearAllPoints()
            k.knob:SetPoint(on and "RIGHT" or "LEFT", on and -3 or 3, 0)
            local c = on and GOLD or POP_DIM
            k.knob:SetVertexColor(c[1], c[2], c[3], 1)
            for _, t in ipairs(k.edge) do
                t:SetColorTexture(on and GOLD[1] or 0.31, on and GOLD[2] or 0.27, on and GOLD[3] or 0.2, 1)
            end
            k.word:SetTextColor(unpack(on and ns.colors.text or POP_DIM))
        end
    end

    function pop.IsOpen() return pop.catcher ~= nil and pop.catcher:IsShown() end

    function pop.Open()
        local f = Build()
        pop.Mark()
        local b = spec.Anchor and spec.Anchor()
        f:ClearAllPoints()
        if b and spec.side == "left" then f:SetPoint("RIGHT", b, "LEFT", -8, 0)
        elseif b and spec.side == "right" then
            -- (2026-12-14, the user's: "popout menus should appear outside of
            -- the window") past the window's right edge (spec.Clear), level
            -- with the button
            local clear = spec.Clear and spec.Clear()
            local dx = 8
            local edge, at = clear and clear:GetRight(), b:GetRight()
            if edge and at then dx = dx + (edge - at) end
            f:SetPoint("LEFT", b, "RIGHT", dx, 0)
        elseif b then f:SetPoint("BOTTOM", b, "TOP", 0, 8) else f:SetPoint("CENTER") end
        pop.catcher:Show()
        f:Show()
        if spec.Opened then spec.Opened(true) end
    end

    function pop.Close()
        if not pop.IsOpen() then return end
        pop.catcher:Hide()
        if spec.Opened then spec.Opened(false) end
    end

    function pop.Toggle()
        if pop.IsOpen() then pop.Close() else pop.Open() end
    end
    return pop
end
