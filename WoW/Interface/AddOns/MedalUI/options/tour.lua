-- A guide's tour (2026-12-02, the user's mockup 3): the screen dimmed but
-- for the part it is about, a gold outline round that part, and a card
-- beside it saying what it is: its title, "2 / 6", the words, Back, Next
-- (Done at the last) and End. A step that waits for a click goes on when
-- the part itself is clicked (or Next). A part not there now (its module
-- off, the panel closed) is passed by, and the next card says so. Esc, End
-- or a fight ends it; the settings window comes back on the guide.
--
-- Nothing of it touches the parts: the outline and the shade are anchored
-- to them, never the reverse, and a click is heard by HookScript, which a
-- protected frame allows.
--
-- (2026-12-06, the user's: "Ensure elements are either simulated or visible
-- when the try it mode is active") A step may ready its part first (its
-- show, options/tutorials.lua): the side panel opened on its tab, a window
-- opened, the Edge Draw held out, or a sample put out where there is none
-- (a target, the overhead's pet, focus and target of target, the Cooldown
-- Manager's rows). It gives back what puts it as it was, run when the tour
-- ends, the last first; a sample says so on its card. Only a part switched
-- off (its module, its option) or that the client lacks is passed by now. Over everything (FULLSCREEN_DIALOG), its
-- alpha
-- its own (the side panel's fades do not hide it).
local _, ns = ...
local Tr = ns.L

local UI = ns.OptionsUI
local C = UI.colors

local RING_PAD, GAP, CARD_W = 4, 22, 300
local SHADE = 0.55
local ARROW = ns.media .. "strips\\chevron-up"

local T = {}
ns.Tour = T

local shade, ring, card
local guide, steps, at
local target                -- the frame the shown step points at
local passed = 0            -- steps passed by before the shown one
local undo = {}             -- what the steps put out for the tour, put back at its end
local going = false
local hooked = setmetatable({}, { __mode = "k" })

-- the step's frame, when it is there to point at
local function Resolve(step)
    local ok, f = pcall(step.target)
    if not ok or type(f) ~= "table" or not f.IsVisible then return nil end
    local shown = f:IsVisible()
    local w, h = f:GetWidth() or 0, f:GetHeight() or 0
    if not shown or w <= 0 or h <= 0 then return nil end
    return f
end

-- ------------------------------------------------------------ the shade
-- four pieces round the outline, placed each frame (the part may move)
local function Hole()
    local l, b = ring:GetLeft(), ring:GetBottom()
    local w, h = ring:GetWidth(), ring:GetHeight()
    local sw, sh = shade:GetWidth(), shade:GetHeight()
    if not (l and b and sw and sh) then return end
    local key = string.format("%d,%d,%d,%d,%d,%d", l, b, w, h, sw, sh)
    if shade.key == key then return end
    shade.key = key
    local top, bottom, left, right = unpack(shade.parts)
    top:ClearAllPoints()
    top:SetPoint("BOTTOMLEFT", shade, "BOTTOMLEFT", 0, b + h)
    top:SetPoint("TOPRIGHT", shade, "TOPRIGHT", 0, 0)
    bottom:ClearAllPoints()
    bottom:SetPoint("BOTTOMLEFT", shade, "BOTTOMLEFT", 0, 0)
    bottom:SetPoint("TOPRIGHT", shade, "BOTTOMRIGHT", 0, math.max(0, b))
    left:ClearAllPoints()
    left:SetPoint("BOTTOMLEFT", shade, "BOTTOMLEFT", 0, b)
    left:SetPoint("TOPRIGHT", shade, "BOTTOMLEFT", math.max(0, l), b + h)
    right:ClearAllPoints()
    right:SetPoint("BOTTOMLEFT", shade, "BOTTOMLEFT", l + w, b)
    right:SetPoint("TOPRIGHT", shade, "TOPRIGHT", 0, -(sh - b - h))
end

local Next, Back, Show

local function Build()
    shade = CreateFrame("Frame", "MedalUITourShade", UIParent)
    shade:SetAllPoints(UIParent)
    shade:SetFrameStrata("FULLSCREEN_DIALOG")
    shade:SetIgnoreParentAlpha(true)
    shade.parts = {}
    for i = 1, 4 do
        local t = shade:CreateTexture(nil, "BACKGROUND")
        t:SetColorTexture(0, 0, 0, SHADE)
        shade.parts[i] = t
    end
    shade:SetScript("OnUpdate", Hole)
    shade:Hide()

    -- the outline: two gold pixels, a soft glow outside, breathing
    ring = CreateFrame("Frame", nil, shade)
    ring:SetFrameLevel(shade:GetFrameLevel() + 2)
    UI.Outline(ring, "OVERLAY", C.goldBright, 0)
    UI.Outline(ring, "OVERLAY", C.goldBright, 1)
    for i, grow in ipairs({ 2, 4 }) do
        local glow = UI.Outline(ring, "ARTWORK", C.goldBright, -grow)
        for _, e in ipairs(glow) do e:SetAlpha(i == 1 and 0.45 or 0.2) end
    end
    if ring.CreateAnimationGroup then
        local ag = ring:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")
        local a = ag:CreateAnimation("Alpha")
        a:SetFromAlpha(1)
        a:SetToAlpha(0.5)
        a:SetDuration(0.8)
        ring.pulse = ag
    end

    -- the card
    card = CreateFrame("Frame", "MedalUITour", shade)
    card:SetFrameLevel(shade:GetFrameLevel() + 10)
    card:SetWidth(CARD_W)
    card:EnableMouse(true)
    card:SetClampedToScreen(true)
    UI.Fill(card, "BACKGROUND", C.chrome, 1):SetAllPoints()
    UI.Outline(card, "BORDER", C.goldDark, 0)
    local bar = UI.Fill(card, "ARTWORK", C.goldBright)
    bar:SetHeight(2)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("TOPRIGHT", -1, -1)
    card.title = UI.Serif(card, 15, ns.gold.light)
    card.title:SetPoint("TOPLEFT", 14, -14)
    card.title:SetPoint("RIGHT", card, "RIGHT", -60, 0)
    card.title:SetJustifyH("LEFT")
    card.count = UI.Plain(card, 11, C.faint)
    card.count:SetPoint("TOPRIGHT", -14, -16)
    card.text = UI.Plain(card, 12, C.text)
    card.text:SetPoint("TOPLEFT", 14, -40)
    card.text:SetWidth(CARD_W - 28)
    card.text:SetJustifyH("LEFT")
    card.note = UI.Plain(card, 11, C.dim)
    card.note:SetWidth(CARD_W - 28)
    card.note:SetJustifyH("LEFT")
    card.wait = card:CreateTexture(nil, "ARTWORK")
    card.wait:SetTexture(ns.media .. "strips\\mouse-left")
    card.wait:SetTexCoord(5 / 32, 27 / 32, 5 / 32, 27 / 32)
    card.wait:SetSize(16, 16)
    card.wait:SetVertexColor(C.gold[1], C.gold[2], C.gold[3], 1)
    card.waitText = UI.Plain(card, 11, C.gold)
    card.waitText:SetPoint("LEFT", card.wait, "RIGHT", 4, 0)
    card.waitText:SetText(Tr["Waiting for your click…"])
    card.next = UI.Button(card, Tr["Next"], 56, 24, function() Next() end, nil, "primary")
    card.next:SetPoint("BOTTOMRIGHT", -14, 14)
    card.back = UI.Button(card, Tr["Back"], 56, 24, function() Back() end)
    card.back:SetPoint("RIGHT", card.next, "LEFT", -8, 0)
    card.stop = UI.Button(card, Tr["End"], 56, 24, function() T.End() end)
    card.stop:SetPoint("RIGHT", card.back, "LEFT", -8, 0)
    card.arrow = card:CreateTexture(nil, "OVERLAY")
    card.arrow:SetTexture(ARROW)
    card.arrow:SetSize(18, 18)
    card.arrow:SetVertexColor(C.goldBright[1], C.goldBright[2], C.goldBright[3], 1)
    -- Esc closes it (the game hides the special frames), and so ends the tour
    if UISpecialFrames then table.insert(UISpecialFrames, "MedalUITour") end
    card:SetScript("OnHide", function() if going then T.End() end end)
end

-- the card beside the outline, on the side with room; over or under a part
-- as wide as half the screen. Its arrow at its edge, pointing at the part.
local function Place()
    card:ClearAllPoints()
    card.arrow:ClearAllPoints()
    local sw, sh = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
    local x, y = ring:GetCenter()
    x, y = x or sw / 2, y or sh / 2
    local w = ring:GetWidth() or 0
    if w > sw / 2 then
        if y < sh / 2 then
            card:SetPoint("BOTTOM", ring, "TOP", 0, GAP)
            card.arrow:SetPoint("TOP", card, "BOTTOM", 0, 2)
            card.arrow:SetRotation(math.pi)
        else
            card:SetPoint("TOP", ring, "BOTTOM", 0, -GAP)
            card.arrow:SetPoint("BOTTOM", card, "TOP", 0, -2)
            card.arrow:SetRotation(0)
        end
    elseif x > sw / 2 then
        card:SetPoint("RIGHT", ring, "LEFT", -GAP, 0)
        card.arrow:SetPoint("LEFT", card, "RIGHT", -2, 0)
        card.arrow:SetRotation(-math.pi / 2)
    else
        card:SetPoint("LEFT", ring, "RIGHT", GAP, 0)
        card.arrow:SetPoint("RIGHT", card, "LEFT", 2, 0)
        card.arrow:SetRotation(math.pi / 2)
    end
end

-- the card's words and height for step i
local function Fill(i)
    local step = steps[i]
    card.title:SetText(step.title or guide.name)
    card.count:SetText(string.format("%d / %d", i, #steps))
    card.text:SetText(step.text or "")
    local y = 40 + math.ceil(card.text:GetStringHeight() or 0) + 10
    card.note:ClearAllPoints()
    card.note:SetPoint("TOPLEFT", 14, -y)
    local notes = {}
    if step.sample then table.insert(notes, Tr["A sample, for the tour: it goes when the tour ends."]) end
    if passed > 0 then
        -- (the key is one string: the translations look it up whole)
        local words = Tr["%d step(s) passed by: their part is switched off, or not on this client."] -- luacheck: ignore 631
        table.insert(notes, string.format(words, passed))
    end
    if #notes > 0 then
        card.note:SetText(table.concat(notes, "\n"))
        card.note:Show()
        y = y + math.ceil(card.note:GetStringHeight() or 0) + 8
    else
        card.note:Hide()
    end
    local waits = step.wait == "click"
    card.wait:SetShown(waits)
    card.waitText:SetShown(waits)
    if waits then
        card.wait:ClearAllPoints()
        card.wait:SetPoint("TOPLEFT", 14, -y)
        y = y + 24
    end
    card.back.off = i == 1
    card.back:SetEnabled(i > 1)
    card.next.text:SetText(i == #steps and Tr["Done"] or Tr["Next"])
    card:SetHeight(y + 24 + 14 + 6)
end

-- a click on the part a waiting step points at goes on
local function Hook(f)
    if hooked[f] or not f.HookScript then return end
    hooked[f] = true
    f:HookScript("OnMouseUp", function(self)
        if not going or self ~= target then return end
        local step = steps and steps[at]
        if step and step.wait == "click" then
            if C_Timer and C_Timer.After then C_Timer.After(0.05, function() Next() end) else Next() end
        end
    end)
end

-- step i, or the next one there (dir +1) or the one before (-1)
function Show(i, dir)
    dir = dir or 1
    while steps[i] do
        local step = steps[i]
        if (step.open or step.show) and not step.opened then
            step.opened = true
            if step.open then pcall(step.open) end
            -- readied: what puts it back kept, and whether it is a sample
            if step.show then
                local ok, back, sample = pcall(step.show)
                if ok and type(back) == "function" then table.insert(undo, back) end
                step.sample = ok and sample or nil
            end
            -- a window it opens is placed a moment later
            if C_Timer and C_Timer.After then
                C_Timer.After(0.2, function() if going then Show(i, dir) end end)
                return
            end
        end
        local f = Resolve(step)
        -- readied but not laid out yet (a size set the next frame): once more
        if not f and step.show and not step.again and C_Timer and C_Timer.After then
            step.again = true
            C_Timer.After(0.3, function() if going then Show(i, dir) end end)
            return
        end
        if f then
            at, target = i, f
            ring:ClearAllPoints()
            ring:SetPoint("TOPLEFT", f, "TOPLEFT", -RING_PAD, RING_PAD)
            ring:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", RING_PAD, -RING_PAD)
            shade.key = nil
            Fill(i)
            Place()
            if step.wait == "click" then Hook(f) end
            passed = 0
            return
        end
        passed = passed + 1
        i = i + dir
    end
    -- none left that way: back, the first one there; on, the end
    if dir < 0 then return Show(1, 1) end
    T.End()
end

function Next()
    if not going then return end
    if at >= #steps then return T.End() end
    Show(at + 1, 1)
end
function Back()
    if not going or at <= 1 then return end
    Show(at - 1, -1)
end

-- ------------------------------------------------------------ start and end
function T.Start(g)
    if not (g and g.tour and #g.tour > 0) then return end
    if InCombatLockdown and InCombatLockdown() then
        if UIErrorsFrame and UIErrorsFrame.AddMessage then
            UIErrorsFrame:AddMessage(Tr["Not in combat."], 1, 0.3, 0.25)
        end
        return
    end
    if not shade then Build() end
    guide, steps, at, passed = g, g.tour, 0, 0
    for _, step in ipairs(steps) do step.opened, step.sample, step.again = nil, nil, nil end
    undo = {}
    if ns.CloseOptions then ns.CloseOptions() end
    going = true
    shade:Show()
    card:Show()
    if ring.pulse then ring.pulse:Play() end
    Show(1, 1)
end

function T.End()
    if not going then return end
    going = false
    target = nil
    if ring and ring.pulse then ring.pulse:Stop() end
    if shade then shade:Hide() end
    -- what the steps put out, put back: the last first
    for k = #undo, 1, -1 do pcall(undo[k]) end
    undo = {}
    local g = guide
    guide, steps = nil, nil
    -- the window back, on the guide
    if g and ns.Tutorials and ns.Tutorials.Show then ns.Tutorials.Show(g.id) end
end

function T.Going() return going, at, target end

ns.On("PLAYER_REGEN_DISABLED", function() T.End() end)
