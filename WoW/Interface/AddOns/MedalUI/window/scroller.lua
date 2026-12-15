-- A list that scrolls (ns.window.Scroller), split out of window/shell.lua:
-- loaded after it, which says whether the page being built is iron.
local _, ns = ...

local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local IRON_BAR = { x = 0.5, w = 5 }     -- its scroll bars: the channel's and the pill's place and width in the bar

-- ------------------------------------------------------------- scrolling
-- A list that scrolls, in a scroll frame filling the body but for a gutter
-- at the left, where its bar stands: a track and a gold thumb, which a
-- press or a drag places. To(y) eases the list there (the wheel), or sends
-- it at once (now: the bar dragged). Lay the list out in s.child, and call
-- To(s.target) as it changes, to keep it in range. s.Moved, if set, is
-- called as the list moves.
--
-- outside (2026-11-19): the list fills the body and the bar stands out of
-- it, beside its outer edge (the screen's side), in the window's margin:
-- the shell places it (Edge, from Under) as the window docks or floats.
local scrollers = {}

local function Scroller(body, gutter, outside)
    local s = { target = 0, offset = 0, body = body, outside = outside }
    local scroll = CreateFrame("ScrollFrame", nil, body)
    scroll:SetPoint("TOPLEFT", outside and 0 or gutter, 0)
    scroll:SetPoint("BOTTOMRIGHT")
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(1, 1)
    scroll:SetScrollChild(child)
    local bar = CreateFrame("Frame", nil, body)
    if outside then
        bar:SetWidth(6)
        table.insert(scrollers, s)
    else
        bar:SetPoint("TOPLEFT")
        bar:SetPoint("BOTTOMLEFT")
        bar:SetWidth(gutter - 4)
    end
    -- beside the body's outer edge (side 1: its right), its middle offset out
    function s.Edge(side, offset)
        local at = side > 0 and "RIGHT" or "LEFT"
        local x = side > 0 and offset - 3 or -(offset + 3)
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", body, "TOP" .. at, x, 0)
        bar:SetPoint("BOTTOMLEFT", body, "BOTTOM" .. at, x, 0)
    end
    if ns.window.Ironing() then
        -- (2026-12-04, the user's pick B of /workspace/scroll-sheet.png) in
        -- iron: a slim dark channel, a dark line down its near side and a
        -- faint lit one down its far side; the thumb a brushed-steel pill
        -- (art/window/gen_scroll.py: its ends round, its middle stretched),
        -- brighter under the pointer
        local function Line(x, w, c)
            local t = bar:CreateTexture(nil, "BACKGROUND", nil, c[5] or 0)
            t:SetPoint("TOPLEFT", x, 0)
            t:SetPoint("BOTTOMLEFT", x, 0)
            t:SetWidth(w)
            t:SetColorTexture(c[1], c[2], c[3], c[4])
            return t
        end
        bar.channel = Line(IRON_BAR.x, IRON_BAR.w, { 0.035, 0.035, 0.035, 0.85 })
        bar.channelDark = Line(IRON_BAR.x, 1, { 0, 0, 0, 0.9, 1 })
        bar.channelLit = Line(IRON_BAR.x + IRON_BAR.w - 1, 1, { 1, 0.95, 0.85, 0.08, 1 })
        bar.thumb = CreateFrame("Frame", nil, bar)
        bar.thumb:SetWidth(IRON_BAR.w)
        local cap = IRON_BAR.w                  -- the art's 16 end rows for its 16 columns
        local parts = {}
        for i, part in ipairs({ { 0, 0.25 }, { 0.25, 0.75 }, { 0.75, 1 } }) do
            local t = bar.thumb:CreateTexture(nil, "ARTWORK")
            t:SetTexture(ns.media .. "window\\scroll-pill")
            t:SetTexCoord(0, 1, part[1], part[2])
            t:SetPoint("LEFT")
            t:SetPoint("RIGHT")
            parts[i] = t
        end
        parts[1]:SetPoint("TOP")
        parts[1]:SetHeight(cap)
        parts[3]:SetPoint("BOTTOM")
        parts[3]:SetHeight(cap)
        parts[2]:SetPoint("TOP", parts[1], "BOTTOM")
        parts[2]:SetPoint("BOTTOM", parts[3], "TOP")
        bar.pill = parts
        local function Lit(on)
            local k = on and 1.25 or 1
            for _, t in ipairs(parts) do t:SetVertexColor(k, k, k, 1) end
        end
        bar:SetScript("OnEnter", function() Lit(true) end)
        bar:SetScript("OnLeave", function() Lit(false) end)
    else
        local track = bar:CreateTexture(nil, "BACKGROUND")
        track:SetPoint("TOP")
        track:SetPoint("BOTTOM")
        track:SetWidth(1)
        track:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.6)
        bar.thumb = bar:CreateTexture(nil, "ARTWORK")
        bar.thumb:SetWidth(3)
        bar.thumb:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    end
    s.scroll, s.child, s.bar = scroll, child, bar

    -- the bar: shown while there is more than fits, its thumb as long as
    -- the share that shows, as far down as the list is
    function s.Thumb()
        local range = scroll:GetVerticalScrollRange() or 0
        bar:SetShown(range > 0)
        if range <= 0 then return end
        local h = scroll:GetHeight()
        local size = math.max(16, h * h / (h + range))
        bar.thumb:SetHeight(size)
        bar.thumb:ClearAllPoints()
        bar.thumb:SetPoint("TOP", bar, "TOP", 0, -(h - size) * s.offset / range)
        bar.size = size
    end

    local function Ease(_, elapsed)
        s.offset = s.offset + (s.target - s.offset) * math.min(1, elapsed * 12)
        if math.abs(s.target - s.offset) < 0.5 then
            s.offset = s.target
            scroll:SetScript("OnUpdate", nil)
        end
        scroll:SetVerticalScroll(s.offset)
        s.Thumb()
        if s.Moved then s.Moved() end
    end
    function s.To(to, now)
        local range = scroll:GetVerticalScrollRange() or 0
        s.target = math.max(0, math.min(range, to or 0))
        s.offset = math.max(0, math.min(range, s.offset))
        if now then s.offset = s.target end
        scroll:SetVerticalScroll(s.offset)
        s.Thumb()
        scroll:SetScript("OnUpdate", s.offset ~= s.target and Ease or nil)
        if s.Moved then s.Moved() end
    end

    -- pressed: the thumb's middle goes to the cursor, and follows it
    local function Drag()
        local range = scroll:GetVerticalScrollRange() or 0
        local h, size = scroll:GetHeight(), bar.size or 16
        if range <= 0 or h <= size then return end
        local _, y = GetCursorPosition()
        y = y / bar:GetEffectiveScale()
        s.To((bar:GetTop() - y - size / 2) / (h - size) * range, true)
    end
    bar:EnableMouse(true)
    bar:SetScript("OnMouseDown", function()
        Drag()
        bar:SetScript("OnUpdate", Drag)
    end)
    bar:SetScript("OnMouseUp", function() bar:SetScript("OnUpdate", nil) end)
    bar:SetScript("OnHide", function() bar:SetScript("OnUpdate", nil) end)
    bar:Hide()
    return s
end
ns.window.Scroller = Scroller
ns.window.scrollers = scrollers
