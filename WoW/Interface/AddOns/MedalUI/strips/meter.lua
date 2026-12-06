-- The side panel's Meter tab: MedalUI's own view over the client's combat
-- meter, C_DamageMeter, the one Blizzard's Damage Meter reads. The combat
-- log is closed to addons in combat on Forever and retail, so this is the
-- only source; it also means nothing here counts anything itself.
--
-- One list, or two side by side, each showing its own thing (damage,
-- healing, absorbs ...): a heading (what, which fight, how long), then a bar
-- for each member of the group with their spec icon, name and amount, in
-- the order the client gives them, against the fight's top amount.
--
-- In combat the session's numbers and names are secret. Nothing here does
-- arithmetic on them or tests them: the bars take them as they are (the
-- status bar accepts a secret), AbbreviateLargeNumbers formats them as
-- Blizzard's own meter does, and the font strings show them. The class and
-- spec icon are never secret, so the colour and icon are picked in Lua.
--
-- The column: the fight (current, or overall), per second, one list or two;
-- at the foot, reset. Clicking a heading steps its list through what it can
-- show (right click: back). All of it is on the options page too.
local _, ns = ...
local Tr = ns.L

local DM = C_DamageMeter
local T = Enum and Enum.DamageMeterType or {}
local function Type(name, value) return T[name] or value end

-- What each list can show: the client's type for the total, and for the
-- amount per second where there is one. A rate type's amount is shown per
-- second; the bar is the total in both (Blizzard's meter does the same).
local METRIC = {
    damage = { total = Type("DamageDone", 0), rate = Type("Dps", 1), name = Tr["Damage"],
        rateName = Tr["Damage per second"], rateShort = "DPS" },
    healing = { total = Type("HealingDone", 2), rate = Type("Hps", 3), name = Tr["Healing"],
        rateName = Tr["Healing per second"], rateShort = "HPS" },
    absorbs = { total = Type(Tr["Absorbs"], 4), name = Tr["Absorbs"] },
    interrupts = { total = Type(Tr["Interrupts"], 5), name = Tr["Interrupts"] },
    dispels = { total = Type(Tr["Dispels"], 6), name = Tr["Dispels"] },
    taken = { total = Type("DamageTaken", 7), name = Tr["Damage taken"], short = Tr["Taken"] },
    avoidable = { total = Type("AvoidableDamageTaken", 8), name = Tr["Avoidable damage taken"],
        short = Tr["Avoidable"] },
}
local ORDER = {}
for i, m in ipairs(ns.METER_METRICS) do ORDER[m[1]] = i end

local HEAD = 18
local SPLIT = 3                 -- each list stands this far from the panel's middle
local S = ns.METER_SESSION
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local DIM = { 0.70, 0.66, 0.55 }
local TEXT = ns.colors.text
local WHITE8 = "Interface\\Buttons\\WHITE8X8"
local ROUND = ns.media .. "strips\\round"

-- (2026-12-01, the user's pick of the mockups: C, with D as an option)
--   gilded  full bars, the class's colour deepened and shaded, a bright cap
--           where each ends; the icon in its own square beside the bar; the
--           share of the whole at the right
--   steps   two lines a row: the name, tinted by its class, and the amount
--           over a thin bar; the heading's arrows say it steps; the fight
--           in a pill
-- The rows fit the space (the user's, "auto resize to fit the space"): as
-- tall as the body over the sources, from the least height to the most
-- (meterRowMin, meterRowMax; a look's floor under them: the steps' two
-- lines need 22); past the least, the wheel. meterFit off: the least always.
-- The share is the client's numbers added up: only out of combat, when they
-- are not secret (nothing here does arithmetic on a secret).
local LOOKS = {
    gilded = { floor = 12, gap = 3, font = 0.55 },
    steps = { floor = 22, gap = 2, font = 0.42 },
    -- (2026-12-06, the user's pick B of /workspace/meterwin-iron-sheet.png)
    -- the breakdown window's, in the iron: steps' shape, the icon in a
    -- socket, the bar a groove cut in the ink (strips/meterwindow.lua)
    iron = { floor = 24, gap = 3, font = 0.42 },
}
-- the rows' least and most height, for the look
local function Heights(L)
    local lo = math.max(L.floor, math.floor(tonumber(ns.db.meterRowMin) or 16))
    local hi = math.max(lo, math.floor(tonumber(ns.db.meterRowMax) or 28))
    return lo, hi
end
local SHARE = 30                -- the gilded share's column, at the right

local body, lists, rows
local first = 0
local dirty, since, tick = true, 0, 0
local shape = {}                -- the rows' shape as laid: look, height, gap

local function Look()
    return LOOKS[ns.db.meterStyle] and ns.db.meterStyle or "gilded"
end

local function Metric(list)
    return METRIC[ns.db[list.option]] or METRIC.damage
end

local function Session()
    return ns.db.meterSession == S.OVERALL and S.OVERALL or S.CURRENT
end

-- The type asked for, and whether its amount is per second.
local function Asked(m)
    if ns.db.meterRate and m.rate then return m.rate, true end
    return m.total, false
end

-- AbbreviateLargeNumbers takes a secret (Blizzard's meter hands it one in
-- combat); should a client's not, the font string shows the number whole.
local function Short(v)
    if AbbreviateLargeNumbers then
        local ok, s = pcall(AbbreviateLargeNumbers, v)
        if ok then return s end
    end
    return v
end

local function Clock(seconds)
    if SecondsToClock then return SecondsToClock(seconds) end
    return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
end

local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- -------------------------------------------------------------- the rows
-- A row: its bar (a status bar: it takes a secret as it is), the icon in a
-- gold-edged square, and over both the name, the amount and the share.
local function Row(parent)
    local r = CreateFrame("Frame", nil, parent)
    local bar = CreateFrame("StatusBar", nil, r)
    r.bar = bar
    bar:SetStatusBarTexture(WHITE8)
    r.track = bar:CreateTexture(nil, "BACKGROUND")
    r.track:SetAllPoints()
    r.hair = bar:CreateTexture(nil, "BACKGROUND", nil, 1)      -- the track's top, a glint
    r.hair:SetColorTexture(1, 0.9, 0.67, 0.07)
    r.hair:SetPoint("TOPLEFT")
    r.hair:SetPoint("TOPRIGHT")
    r.hair:SetHeight(1)
    local fill = bar:GetStatusBarTexture()
    -- the fill shaded: darker to its foot
    r.shade = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    r.shade:SetAllPoints(fill)
    r.shade:SetColorTexture(1, 1, 1, 1)
    if r.shade.SetGradient and CreateColor then
        r.shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.35), CreateColor(0, 0, 0, 0))
    else
        r.shade:SetColorTexture(0, 0, 0, 0.15)
    end
    r.top = bar:CreateTexture(nil, "ARTWORK", nil, 3)          -- the fill's top edge, bright
    r.top:SetPoint("TOPLEFT", fill, "TOPLEFT")
    r.top:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    r.top:SetHeight(1)
    r.cap = bar:CreateTexture(nil, "ARTWORK", nil, 4)          -- where it ends, in the class's colour
    r.cap:SetPoint("TOPRIGHT", fill, "TOPRIGHT")
    r.cap:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT")
    r.cap:SetWidth(2)
    -- over the bar: the icon and the words
    r.over = CreateFrame("Frame", nil, r)
    r.over:SetAllPoints()
    r.over:SetFrameLevel(bar:GetFrameLevel() + 2)
    r.edge = r.over:CreateTexture(nil, "ARTWORK", nil, 1)
    r.edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    r.icon = r.over:CreateTexture(nil, "ARTWORK", nil, 2)
    r.icon:SetPoint("CENTER", r.edge)
    -- no class (a creature on the list): a "?" on ink
    r.unknown = ns.Text(r.over, 10)
    r.unknown:SetPoint("CENTER", r.edge, "CENTER", 0.5, 0)
    r.unknown:SetText("?")
    r.unknown:SetTextColor(unpack(DIM))
    r.label = ns.Text(r.over, 10)
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(false)
    r.amount = ns.Text(r.over, 10)
    r.share = ns.PlainText(r.over, 9)
    r.share:SetTextColor(unpack(DIM))
    return r
end

-- Lay a row out for the look, h tall.
local function Shape(r, look, h)
    local L = LOOKS[look]
    local size = Clamp(math.floor(h * L.font + 0.5), 10, 16)
    r:SetHeight(h)
    for _, fs in ipairs({ r.label, r.amount }) do fs:SetFont(ns.font, size, "") end
    r.share:SetFont(ns.font, size - 2, "")
    r.unknown:SetFont(ns.font, size, "")
    r.edge:ClearAllPoints()
    r.bar:ClearAllPoints()
    r.label:ClearAllPoints()
    r.amount:ClearAllPoints()
    r.share:ClearAllPoints()
    -- the iron's: what steps lay out, then its socket and its groove
    if r.socket then r.socket:SetShown(look == "iron") end
    if r.lip then r.lip:SetShown(look == "iron") end
    if look == "steps" or look == "iron" then
        local icon = math.min(h - 2, 22)
        r.edge:SetSize(icon, icon)
        r.edge:SetPoint("LEFT", 1, 0)
        r.icon:SetSize(icon - 2, icon - 2)
        local bh = math.max(4, math.floor(h * 0.2))
        r.bar:SetHeight(bh)
        r.bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", icon + 7, 2)
        r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", -2, 2)
        r.label:SetPoint("BOTTOMLEFT", r.bar, "TOPLEFT", 0, 2)
        r.amount:SetPoint("BOTTOMRIGHT", r.bar, "TOPRIGHT", 0, 2)
        r.share:SetPoint("RIGHT", r.amount, "LEFT", -5, 0)
        r.label:SetPoint("RIGHT", r.share, "LEFT", -4, 0)
        r.track:SetColorTexture(0, 0, 0, 0.5)
        r.hair:Hide()
        r.shade:Hide()
        r.cap:Hide()
        if look == "iron" then
            -- the icon sunk in bar 1's socket, not the gold square; the bar a
            -- groove: dark, a faint lit lip under it
            local I = ns.iron
            r.edge:SetColorTexture(0, 0, 0, 0.85)
            r.icon:SetSize(icon - 1, icon - 1)
            if not r.socket then r.socket = I.Socket(r.over, r.edge, "ARTWORK", 0) end
            r.socket:Show()
            r.bar:SetHeight(4)
            r.track:SetColorTexture(0, 0, 0, 0.8)
            if not r.lip then
                r.lip = r.bar:CreateTexture(nil, "BACKGROUND", nil, 1)
                r.lip:SetHeight(1)
                r.lip:SetPoint("TOPLEFT", r.bar, "BOTTOMLEFT")
                r.lip:SetPoint("TOPRIGHT", r.bar, "BOTTOMRIGHT")
                r.lip:SetColorTexture(1, 0.92, 0.75, 0.07)
            end
            r.lip:Show()
            for _, fs in ipairs({ r.label, r.amount, r.share }) do ns.iron.Engrave(fs) end
        else
            r.edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        end
    else
        r.edge:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        r.edge:SetSize(h, h)
        r.edge:SetPoint("LEFT")
        r.icon:SetSize(h - 2, h - 2)
        r.bar:SetPoint("TOPLEFT", r, "TOPLEFT", h + 3, 0)
        r.bar:SetPoint("BOTTOMRIGHT")
        r.label:SetPoint("LEFT", r.bar, "LEFT", 6, 0)
        r.share:SetPoint("RIGHT", r, "RIGHT", -4, 0)
        r.label:SetPoint("RIGHT", r.amount, "LEFT", -4, 0)
        r.track:SetColorTexture(0.04, 0.03, 0.02, 0.6)
        r.hair:Show()
        r.shade:Show()
        r.cap:Show()
    end
    r.look = look
end

-- share: its part of the whole (0-1), or nil (in combat: not known)
local function Fill(r, src, rate, share)
    local c = RAID_CLASS_COLORS and src.classFilename and RAID_CLASS_COLORS[src.classFilename]
    local cr, cg, cb = DIM[1], DIM[2], DIM[3]
    if c then cr, cg, cb = c.r, c.g, c.b end
    local m = ns.mute
    if r.look == "steps" or r.look == "iron" then
        r.bar:SetStatusBarColor(cr * 0.75 * m, cg * 0.75 * m, cb * 0.75 * m, 0.95)
        r.top:SetColorTexture(cr * m, cg * m, cb * m, 0.8)
        -- the name in its class's colour, softened toward the text's
        if c then
            r.label:SetTextColor(cr * 0.35 + 0.65 * TEXT[1], cg * 0.35 + 0.65 * TEXT[2], cb * 0.35 + 0.65 * TEXT[3])
        else
            r.label:SetTextColor(unpack(DIM))
        end
    else
        r.bar:SetStatusBarColor(cr * 0.62 * m, cg * 0.62 * m, cb * 0.62 * m, 0.92)
        r.top:SetColorTexture(cr * m, cg * m, cb * m, 0.55)
        r.cap:SetColorTexture(cr * m, cg * m, cb * m, 1)
        r.label:SetTextColor(unpack(TEXT))
    end
    local spec, class = src.specIconID, src.classFilename
    -- the spec's icon is a secret in combat, not to be tested: the class's then
    if ns.IsSecret(spec) then spec = nil end
    r.unknown:Hide()
    if spec and spec ~= 0 then
        r.icon:SetTexture(spec)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    elseif class and class ~= "" and GetClassAtlas then
        r.icon:SetAtlas(GetClassAtlas(class))
    else
        r.icon:SetColorTexture(0.071, 0.067, 0.063, 1)
        r.unknown:Show()
    end
    r.bar:SetValue(src.totalAmount)
    r.label:SetText(src.name)
    r.amount:SetText(Short(rate and src.amountPerSecond or src.totalAmount))
    if share then
        r.share:SetText(r.look == "steps" and string.format("%.1f%%", share * 100)
            or string.format("%d%%", math.floor(share * 100 + 0.5)))
    else
        r.share:SetText("")
    end
    -- the gilded amount: before the share's column, or at the right without one
    if r.look == "gilded" then
        r.amount:ClearAllPoints()
        r.amount:SetPoint("RIGHT", r, "RIGHT", share and -(SHARE + 4) or -4, 0)
    end
    r:Show()
end

-- ------------------------------------------------------------- the lists
local function Step(list, by)
    local key = ns.db[list.option]
    local i = ((ORDER[key] or 1) - 1 + by) % #ns.METER_METRICS + 1
    ns.SetOption(list.option, ns.METER_METRICS[i][1])
end

-- a pill: two round ends and the stretch between, in one colour
local function Pill(parent, layer, sub)
    local p = {}
    for i, part in ipairs({ "left", "mid", "right" }) do
        local t = parent:CreateTexture(nil, layer, nil, sub)
        if part ~= "mid" then
            t:SetTexture(ROUND)
            t:SetTexCoord(i == 1 and 0 or 0.5, i == 1 and 0.5 or 1, 0, 1)
        else
            t:SetTexture(WHITE8)
        end
        p[part] = t
    end
    function p.Place(x0, x1, cy, h, r, g, b, a)
        local half = h / 2
        p.left:SetSize(half, h)
        p.right:SetSize(half, h)
        p.left:ClearAllPoints()
        p.left:SetPoint("LEFT", parent, "TOPRIGHT", x0, cy)
        p.right:ClearAllPoints()
        p.right:SetPoint("RIGHT", parent, "TOPRIGHT", x1, cy)
        p.mid:ClearAllPoints()
        p.mid:SetPoint("TOPLEFT", p.left, "TOPRIGHT")
        p.mid:SetPoint("BOTTOMRIGHT", p.right, "BOTTOMLEFT")
        for _, t in ipairs({ p.left, p.mid, p.right }) do t:SetVertexColor(r, g, b, a) end
    end
    function p.Show(on) for _, t in ipairs({ p.left, p.mid, p.right }) do t:SetShown(on) end end
    return p
end

local function List(option)
    local list = { option = option, rows = {} }
    local f = CreateFrame("Frame", nil, body)
    list.frame = f
    local head = CreateFrame("Button", nil, f)
    head:SetHeight(HEAD)
    head:SetPoint("TOPLEFT")
    head:SetPoint("TOPRIGHT")
    head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    head:SetScript("OnClick", function(_, mouse) Step(list, mouse == "RightButton" and -1 or 1) end)
    head:SetScript("OnEnter", function(self)
        ns.Tip(self, ns.side.Beside, { title = Metric(list).name,
            { "body", Tr["Click for the next thing to show; right click for the one before."] } })
    end)
    head:SetScript("OnLeave", function() GameTooltip:Hide() end)
    list.head = head
    list.title = ns.Text(head, 11)
    list.title:SetTextColor(unpack(GOLD))
    list.when = ns.PlainText(head, 10)
    list.when:SetTextColor(unpack(DIM))
    -- the steps' look: arrows either side of the title, the fight in a pill
    list.back = ns.Text(head, 14)
    list.back:SetText("\226\128\185")         -- ‹
    list.back:SetTextColor(unpack(GOLD_D))
    list.on = ns.Text(head, 14)
    list.on:SetText("\226\128\186")           -- ›
    list.on:SetTextColor(unpack(GOLD_D))
    list.rim = Pill(head, "BACKGROUND", 1)
    list.pill = Pill(head, "BACKGROUND", 2)
    local line = head:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.8)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 2)
    line:SetPoint("BOTTOMRIGHT", 0, 2)
    list.line = line
    list.empty = ns.Text(f, 10)
    list.empty:SetPoint("TOPLEFT", 4, -(HEAD + 6))
    list.empty:SetPoint("RIGHT", -4, 0)
    list.empty:SetJustifyH("LEFT")
    list.empty:SetTextColor(unpack(DIM))
    return list
end

-- the heading, for the look
local function Heading(list)
    local steps = Look() == "steps"
    list.title:ClearAllPoints()
    list.when:ClearAllPoints()
    list.back:SetShown(steps)
    list.on:SetShown(steps)
    list.rim.Show(steps)
    list.pill.Show(steps)
    if steps then
        list.back:ClearAllPoints()
        list.back:SetPoint("LEFT", 1, 1)
        list.title:SetPoint("LEFT", list.back, "RIGHT", 4, 0)
        list.on:ClearAllPoints()
        list.on:SetPoint("LEFT", list.title, "RIGHT", 4, 0)
        list.when:SetPoint("RIGHT", -8, 1)
        list.line:SetAlpha(0.6)
    else
        list.title:SetPoint("LEFT", 2, 1)
        list.when:SetPoint("RIGHT", -2, 1)
        list.line:SetAlpha(1)
    end
end

-- the pill round the fight, as wide as its words
local function Pilled(list)
    if Look() ~= "steps" then return end
    local w = (list.when:GetStringWidth() or 0) + 14
    local h = 14
    list.rim.Place(-w - 1, 1, -(HEAD / 2) + 1, h + 2, GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
    list.pill.Place(-w, 0, -(HEAD / 2) + 1, h, 0.16, 0.125, 0.08, 0.95)
end

-- rows enough for the body at the smallest look's height
-- (2026-12-03) a row's click: the detail window on that member, this
-- fight and what the list shows (strips/meterwindow.lua)
local function Clickable(r)
    r:EnableMouse(true)
    r:SetScript("OnMouseUp", function(self, mouse)
        if mouse ~= "LeftButton" or not self.src or not ns.meterWindow then return end
        ns.meterWindow.Open({ session = Session(), metric = ns.db[self.list.option], source = self.src })
    end)
    r:SetScript("OnEnter", function(self)
        if not self.src then return end
        ns.Tip(self, ns.side.Beside, { title = Metric(self.list).name,
            { "key", "left", nil, Tr["Their spells"] } })
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Pool(list)
    local L = LOOKS[Look()]
    local least = Heights(L) + L.gap
    local need = math.max(1, math.floor((body:GetHeight() - HEAD - 1 + 2) / least))
    for i = #list.rows + 1, need do
        list.rows[i] = Row(list.frame)
        Clickable(list.rows[i])
    end
end

-- the rows' height for n sources (as tall as the space allows, min to max),
-- and how many show
local function Fit(n)
    local look = Look()
    local L = LOOKS[look]
    local space = body:GetHeight() - HEAD - 1
    local lo, hi = Heights(L)
    local h = lo
    if ns.db.meterFit ~= false then h = Clamp(math.floor((space + L.gap) / math.max(n, 1)) - L.gap, lo, hi) end
    local shown = math.max(1, math.floor((space + L.gap) / (h + L.gap)))
    if shape.look ~= look or shape.h ~= h then
        shape.look, shape.h, shape.gap = look, h, L.gap
        for i = 1, 2 do
            local list = lists[i]
            Pool(list)
            Heading(list)
            for k, r in ipairs(list.rows) do
                Shape(r, look, h)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", 0, -(HEAD + 1) - (k - 1) * (h + L.gap))
                r:SetPoint("TOPRIGHT", 0, -(HEAD + 1) - (k - 1) * (h + L.gap))
            end
        end
    end
    return math.min(shown, #lists[1].rows)
end

-- One list across the body, or two halves with SPLIT either side of the middle.
local function Layout()
    local two = ns.db.meterColumns == 2
    local w = body:GetWidth()
    local a, b = lists[1].frame, lists[2].frame
    a:ClearAllPoints()
    a:SetPoint("TOPLEFT", body, "TOPLEFT")
    a:SetPoint("BOTTOMLEFT", body, "BOTTOMLEFT")
    a:SetWidth(two and (w / 2 - SPLIT) or w)
    b:ClearAllPoints()
    b:SetPoint("TOPRIGHT", body, "TOPRIGHT")
    b:SetPoint("BOTTOMRIGHT", body, "BOTTOMRIGHT")
    b:SetWidth(w / 2 - SPLIT)
    b:SetShown(two)
    lists.count = two and 2 or 1
end

local function When(list)
    local label = Session() == S.OVERALL and Tr["Overall"] or Tr["Current"]
    local d = DM.GetSessionDurationSeconds and DM.GetSessionDurationSeconds(Session())
    if not ns.IsSecret(d) and d ~= nil and d > 0 then label = label .. "  " .. Clock(d) end
    list.when:SetText(label)
    Pilled(list)
end

local function Title(list)
    local m = Metric(list)
    local _, rate = Asked(m)
    if lists.count == 2 then
        list.title:SetText(rate and m.rateShort or m.short or m.name)
    else
        list.title:SetText(rate and m.rateName or m.name)
    end
end

-- The list's sources, or why there are none.
local function Read(list)
    local ok, reason = true, nil
    if DM.IsDamageMeterAvailable then ok, reason = DM.IsDamageMeterAvailable() end
    if not ok then return nil, reason ~= "" and reason or Tr["The meter is not available here."] end
    local kind, rate = Asked(Metric(list))
    local session = DM.GetCombatSessionFromType(Session(), kind)
    local sources = session and session.combatSources or {}
    if #sources == 0 then
        return nil, Session() == S.OVERALL and Tr["Nothing yet."] or Tr["No fight yet."]
    end
    return session, nil, rate
end

-- the whole, added up: nil when any amount is secret (in combat) or none
local function Whole(sources)
    local sum = 0
    for _, src in ipairs(sources) do
        local v = src.totalAmount
        if ns.IsSecret(v) or type(v) ~= "number" then return nil end
        sum = sum + v
    end
    return sum > 0 and sum or nil
end

local total = 0
local function Draw(list, session, why, rate)
    Title(list)
    When(list)
    list.empty:SetText(why or "")
    list.empty:SetShown(why ~= nil)
    local sources = session and session.combatSources or {}
    local whole = Whole(sources)
    for i, r in ipairs(list.rows) do
        local src = i <= rows and sources[first + i]
        r.src, r.list = src or nil, list
        if src then
            r.bar:SetMinMaxValues(0, session.maxAmount)
            Fill(r, src, rate, whole and src.totalAmount / whole or nil)
        else
            r:Hide()
        end
    end
end

local function Refresh()
    if not body then return end
    dirty, since = false, 0
    local read = {}
    total = 0
    for i = 1, lists.count do
        local session, why, rate = Read(lists[i])
        read[i] = { session, why, rate }
        total = math.max(total, session and #session.combatSources or 0)
    end
    rows = Fit(total)
    first = math.max(0, math.min(first, total - rows))
    for i = 1, lists.count do Draw(lists[i], read[i][1], read[i][2], read[i][3]) end
    ns.side.Changed()
end

-- --------------------------------------------------------------- the view
local view = {
    key = "meter", label = Tr["Meter"], option = "sideMeter",
    Available = function() return DM ~= nil and DM.GetCombatSessionFromType ~= nil end,
}

function view.Build(f)
    body = f
    lists = { List("meterLeft"), List("meterRight") }
    Layout()
    rows = Fit(0)
    -- the body resized: the lists, their rows fitted again
    f:SetScript("OnSizeChanged", function()
        shape.h = nil
        Layout()
        Refresh()
    end)
    -- the session's numbers change with every hit: draw at most four times
    -- a second, and only while the tab is shown; the clock once a second
    f:SetScript("OnUpdate", function(_, elapsed)
        since, tick = since + elapsed, tick + elapsed
        if dirty and since >= 0.25 then
            Refresh()
        elseif tick >= 1 then
            for i = 1, lists.count do When(lists[i]) end
        end
        if tick >= 1 then tick = 0 end
    end)
    -- (a reset empties the lists, and the redraw brings the scroll back to the top)
    local function Dirty() dirty = true end
    for _, e in ipairs({ "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
        "DAMAGE_METER_RESET", "PLAYER_REGEN_ENABLED" }) do ns.On(e, Dirty) end
    for _, key in ipairs({ "meterLeft", "meterRight", "meterSession", "meterRate", "meterStyle", "meterFit",
        "meterRowMin", "meterRowMax" }) do
        ns.OnSetting(key, Refresh)
    end
    ns.OnSetting("meterColumns", function()
        Layout()
        Refresh()
    end)
end

view.Refresh = Refresh

-- (2026-12-01) the panel's height dragged: the rows fitted again
function view.Resized() shape.h = nil end

-- (2026-12-01, the user's) the meter emptied on entering an instance:
-- zoning in, or logging in inside one; not on a reload, nor walking back in
-- as a ghost (a corpse run keeps the run's numbers)
ns.On("PLAYER_ENTERING_WORLD", function(_, login, reload)
    if not ns.db.meterAutoReset or reload then return end
    if not (DM and DM.ResetAllCombatSessions and IsInInstance) then return end
    local inside, kind = IsInInstance()
    if not inside or kind == "none" then return end
    if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return end
    DM.ResetAllCombatSessions()
    dirty = true
end)

function view.Scroll(by)
    first = math.max(0, math.min(first + by, total - rows))
    Refresh()
end

function view.Thumb()
    return first, rows, total
end

view.buttons = {
    {
        glyph = function() return Session() == S.OVERALL and "side-overall" or "side-current" end,
        lit = function() return true end,
        click = function() ns.SetOption("meterSession", Session() == S.OVERALL and S.CURRENT or S.OVERALL) end,
        tip = function()
            if Session() == S.OVERALL then
                return Tr["Overall"], Tr["Every fight since the last reset. Click for the current fight."]
            end
            return Tr["Current fight"],
                Tr["The fight you are in, or the last one. Click for every fight since the last reset."]
        end,
    },
    {
        glyph = function() return "side-rate" end,
        lit = function() return ns.db.meterRate end,
        click = function() ns.SetOption("meterRate", not ns.db.meterRate) end,
        tip = function()
            return Tr["Per second"], ns.db.meterRate and Tr["Damage and healing per second. Click for totals."]
                or Tr["Damage and healing as totals. Click for per second."]
        end,
    },
    {
        glyph = function() return ns.db.meterColumns == 2 and "side-two" or "side-one" end,
        lit = function() return ns.db.meterColumns == 2 end,
        click = function() ns.SetOption("meterColumns", ns.db.meterColumns == 2 and 1 or 2) end,
        tip = function()
            return ns.db.meterColumns == 2 and Tr["Two lists"] or Tr["One list"],
                ns.db.meterColumns == 2 and Tr["Click for one list."] or Tr["Click for two lists side by side."]
        end,
    },
    -- (2026-12-03) the detail window: last, so the others keep their places
    {
        glyph = function() return "journal" end,
        lit = function() return ns.meterWindow and ns.meterWindow.Shown() or false end,
        click = function() if ns.meterWindow then ns.meterWindow.Toggle() end end,
        tip = function()
            return Tr["Details"], Tr["Every fight one by one, and each member's spells, in a window of its own. "
                .. "Clicking a member opens it on them too."]
        end,
    },
}
view.foot = {
    glyph = function() return "side-reset" end,
    lit = function() return false end,
    click = function()
        if DM.ResetAllCombatSessions then DM.ResetAllCombatSessions() end
    end,
    tip = function() return Tr["Reset"], Tr["Clear every fight from the meter."] end,
}

ns.SideView(view)

-- (2026-12-03) for the detail window (strips/meterwindow.lua): the rows
-- drawn one way, the tab's and the window's
ns.meter = {
    METRIC = METRIC, LOOKS = LOOKS, ORDER = ORDER,
    Row = Row, Shape = Shape, Fill = Fill, Short = Short, Clock = Clock, Whole = Whole,
    Look = Look, Session = Session,
    Asked = function(m) return Asked(m) end,
}
