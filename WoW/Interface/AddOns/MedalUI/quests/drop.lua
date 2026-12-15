-- Drop: the quest log's window for abandoning quests (quests/log.lua's
-- Drop). A box of its own (window/shell.lua, detached only: dragged, sized,
-- scaled; questDropPlace), every quest in the log by zone, each with a tick.
--
--   [quests]                                                   [x]
--   ---------------------------------------------------------------
--   Tick the quests to abandon.
--   [ All | None ]  [ Grey | Failed ]
--   [-] Westfall                                            2 / 4
--       [ ] [18] The Defias Brotherhood
--       [v] [16] Patrolling Westfall                    (washed red)
--   ---------------------------------------------------------------
--   [ Cancel ]  [ Abandon 2 quests ]
--
-- A zone's tick picks all its quests, or none when all are picked; it shows
-- all, some or none. Grey picks the quests too low to give experience,
-- Failed the failed ones. Abandon asks once more on its own face (Confirm:
-- abandon 2), for four seconds or until the picks change; the second click
-- abandons them all, one after the other, and the window closes.
--
-- (2026-11-28, the user's: "Add a Share button which re-uses the drop
-- window") Share: the same window in its other mode (drop.Open("share")),
-- its head "Share quests", its picks All and None, its ticks washed green;
-- a quest that cannot be shared is dimmed and takes no tick. Share pushes
-- the ticked ones to your group, one each SPACING seconds (a member gets
-- one offer at a time), and closes; out of a group it is greyed.
--
-- (2026-12-06, the user's pick B of /workspace/questdrop-iron-sheet.png:
-- "Give these windows the new metallic look") the iron window (the
-- shell's spec.iron): the intro and the picks (iron keys) on the bare
-- plate over the ink (ironShelf); each zone a raised iron key across the
-- ink, its tick, name and count cut in it, lit while any of its quests is
-- ticked; every tick sunk in a socket; Cancel and Abandon (or Share) iron
-- keys on the foot plate.
local _, ns = ...
local Tr = ns.L

local Q = ns.questSource
local GOLD = ns.gold.light
local DIM = { 0.55, 0.52, 0.45 }
local RED = { 0.86, 0.27, 0.22 }
local GREEN = { 0.42, 0.78, 0.36 }
local ROW, ZONE, TICK, PICKS = 20, 24, 14, 24
local SHELF = 16 + PICKS + 10           -- the bare plate over the ink: the intro, the picks
local INSET = 4                         -- the list in from the ink's edges
local GRIP_ROOM = 28                    -- the foot's keys clear of the size grip (the quest page's)
local ZONE_TEXT = { 0.84, 0.78, 0.63 }  -- a zone's name on its key, none ticked
local CONFIRM = 4                       -- seconds the confirm stands
local SPACING = 0.5                     -- seconds between two shares
local mode = "drop"                     -- or "share"
local MODES = {
    drop = { heading = Tr["Drop quests"], intro = Tr["Tick the quests to abandon."],
        wash = { 0.6, 0.16, 0.12, 0.28 } },
    share = { heading = Tr["Share quests"], intro = Tr["Tick the quests to share with your group."],
        wash = { 0.2, 0.5, 0.16, 0.28 } },
}

local drop = {}
ns.questDrop = drop

local W, page
local picked = {}                       -- [id] = true
local quests, lines = {}, {}
local first, shown = 0, 0
local armed                             -- the confirm's token, while it stands
local body, intro, picks, list, rows, empty, band

-- ------------------------------------------------------------------ picks
-- whether a quest takes a tick in this mode: in Share, only a shareable one
local function Tickable(q)
    return mode ~= "share" or Q.Pushable(q)
end

local function Count()
    local n = 0
    for _, q in ipairs(quests) do if picked[q.id] then n = n + 1 end end
    return n
end

local function Grey(q)
    if q.rewards and q.rewards.xp == 0 then return true end
    local level = UnitLevel and UnitLevel("player") or 0
    return GetQuestGreenRange and q.level > 0 and level - q.level > GetQuestGreenRange() or false
end

local function Disarm() armed = nil end

local function Changed()
    Disarm()
    drop.Refresh()
end

local function Pick(fn)
    wipe(picked)
    for _, q in ipairs(quests) do
        if fn(q) and Tickable(q) then picked[q.id] = true end
    end
    Changed()
end

-- --------------------------------------------------------------- the rows
local function Tick(parent)
    local t = CreateFrame("Frame", nil, parent)
    t:SetSize(TICK, TICK)
    -- sunk in a socket, its floor dark
    t.floor = t:CreateTexture(nil, "BACKGROUND", nil, -7)
    t.floor:SetPoint("TOPLEFT", 1, -1)
    t.floor:SetPoint("BOTTOMRIGHT", -1, 1)
    t.floor:SetColorTexture(0, 0, 0, 0.75)
    t.socket = ns.iron.Socket(t, t, "BACKGROUND", -6)
    t.check = ns.PlainText(t, 11)
    t.check:SetPoint("CENTER", 0, 0)
    t.check:SetTextColor(unpack(GOLD))
    t.check:SetText(ns.Tick(GOLD))
    t.part = t:CreateTexture(nil, "ARTWORK")
    t.part:SetPoint("LEFT", 3, 0)
    t.part:SetPoint("RIGHT", -3, 0)
    t.part:SetHeight(2)
    t.part:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    function t.Set(state)
        t.check:SetShown(state == "all")
        t.part:SetShown(state == "some")
        t.state = state
    end
    return t
end

local function Wheel(delta) drop.Scroll(-delta * 3) end

local function Row()
    local r = CreateFrame("Button", nil, list)
    r:EnableMouseWheel(true)
    r:SetScript("OnMouseWheel", function(_, delta) Wheel(delta) end)
    local glow = r:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.06)
    r.wash = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.wash:SetAllPoints()
    r.wash:SetColorTexture(unpack(MODES.drop.wash))
    -- a zone's: a raised iron key across the ink (laid at a zone's height),
    -- a second over it, added, while any of its quests is ticked
    r:SetHeight(ZONE)
    r.key = ns.iron.Key(r, r, "BACKGROUND", 0)
    r.lit = ns.iron.Key(r, r, "BACKGROUND", 1)
    r.lit.SetBlendMode("ADD")
    r.lit.SetAlpha(0.22)
    function r.Key(on, lit)
        for _, t in ipairs(r.key) do t:SetShown(on) end
        for _, t in ipairs(r.lit) do t:SetShown(on and lit) end
    end
    r.tick = Tick(r)
    r.label = ns.iron.Engrave(ns.PlainText(r, 11))
    r.label:SetJustifyH("LEFT")
    r.label:SetWordWrap(false)
    r.label:SetPoint("RIGHT", -60, 0)
    r.zone = ns.iron.Cut(ns.Text(r, 13))
    r.zone:SetPoint("LEFT", 6 + TICK + 8, 0)
    r.zone:SetTextColor(unpack(GOLD))
    r.count = ns.iron.Cut(ns.Text(r, 11))
    r.count:SetPoint("RIGHT", -10, 0)
    r.count:SetTextColor(unpack(DIM))
    r:SetScript("OnClick", function(self)
        local d = self.data
        if d.zone then
            local all = self.tick.state == "all"
            for _, q in ipairs(d.zone.quests) do picked[q.id] = not all and Tickable(q) or nil end
        else
            if not Tickable(d.quest) then return end
            picked[d.quest.id] = not picked[d.quest.id] or nil
        end
        Changed()
    end)
    return r
end

local function Fill(r, l)
    if l.zone then
        r:SetHeight(ZONE)
        r.wash:Hide()
        r.zone:Show()
        r.count:Show()
        r.label:Hide()
        local n, can = 0, 0
        for _, q in ipairs(l.zone.quests) do
            if picked[q.id] then n = n + 1 end
            if Tickable(q) then can = can + 1 end
        end
        r.tick:ClearAllPoints()
        r.tick:SetPoint("LEFT", 6, 0)
        r.tick:SetAlpha(can > 0 and 1 or 0.35)
        r.tick.Set(n > 0 and n == can and "all" or n > 0 and "some" or "none")
        r.Key(true, n > 0)
        r.zone:SetTextColor(unpack(n > 0 and GOLD or ZONE_TEXT))
        r.zone:SetText(l.zone.name)
        r.count:SetText(n .. " / " .. can)
    else
        local q = l.quest
        r:SetHeight(ROW)
        r.Key(false)
        r.zone:Hide()
        r.count:Hide()
        r.label:Show()
        local on = picked[q.id] and true or false
        local can = Tickable(q)
        r.wash:SetColorTexture(unpack(MODES[mode].wash))
        r.wash:SetShown(on)
        r.tick:SetAlpha(can and 1 or 0.35)
        r.tick:ClearAllPoints()
        r.tick:SetPoint("LEFT", 18, 0)
        r.tick.Set(on and "all" or "none")
        local c = ns.QuestColour and ns.QuestColour(q) or ns.colors.text
        local hex = string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
        r.label:ClearAllPoints()
        r.label:SetPoint("LEFT", 18 + TICK + 8, 0)
        r.label:SetPoint("RIGHT", -6, 0)
        r.label:SetText(hex .. "[" .. q.level .. "]|r  " .. q.title .. (q.state == -1 and "  " .. Tr["(failed)"] or "")
            .. (can and "" or "  " .. Tr["(can't be shared)"]))
        r.label:SetTextColor(unpack(not can and ns.colors.dim or on and ns.colors.text or c))
    end
    r:Show()
end

-- ---------------------------------------------------------------- drawing
function drop.Refresh()
    if not page or not body or not W.window:IsShown() then return end
    quests = Q.All()
    local present = {}
    for _, q in ipairs(quests) do present[q.id] = true end
    for id in pairs(picked) do if not present[id] then picked[id] = nil end end
    lines = {}
    for _, z in ipairs(ns.questLog.Zones(quests)) do
        table.insert(lines, { zone = z })
        for _, q in ipairs(z.quests) do table.insert(lines, { quest = q }) end
    end
    if first > 0 and first >= #lines then first = math.max(0, #lines - 1) end
    local height = list:GetHeight()
    local y, used = 0, 0
    shown = 0
    for i = first + 1, #lines do
        local l = lines[i]
        local h = l.zone and ZONE or ROW
        if y + h > height then break end
        used = used + 1
        local r = rows[used] or Row()
        rows[used] = r
        r.data = l
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetPoint("TOPRIGHT", 0, -y)
        Fill(r, l)
        y = y + h + 2
        shown = shown + 1
    end
    for i = used + 1, #rows do rows[i]:Hide() end
    empty:SetShown(#lines == 0)
    local n = Count()
    local sharing = mode == "share"
    intro:SetText(MODES[mode].intro)
    picks:Set("grey", { shown = not sharing })
    picks:Set("failed", { shown = not sharing })
    -- (2026-12-06, the user's: "Fix share quest text") the words first, then
    -- the keys laid out again: fitted to the words they now say, not to
    -- the ones they were made with (Share's ran off its key, and the key
    -- fitted to "Share" was lost under them)
    local abandon = armed and format(Tr["Confirm: abandon %d"], n)
        or ns.Plural(n, format(Tr["Abandon %d |4quest:quests;"], n))
    local share = ns.Plural(n, format(Tr["Share %d |4quest:quests;"], n))
    local relaid = band.byKey.abandon.label:GetText() ~= abandon or band.byKey.share.label:GetText() ~= share
    band.byKey.abandon.label:SetText(abandon)
    band.byKey.share.label:SetText(share)
    band:Set("abandon", { shown = not sharing, enabled = n > 0, color = RED, selected = armed ~= nil })
    band:Set("share", { shown = sharing, enabled = n > 0 and IsInGroup ~= nil and IsInGroup() or false, color = GREEN })
    if relaid then band:Layout() end
end

function drop.Scroll(by)
    first = math.max(0, math.min(first + by, #lines - shown))
    drop.Refresh()
end

local function Abandon()
    local n = Count()
    if n == 0 then return end
    if not armed then
        local token = {}
        armed = token
        if C_Timer and C_Timer.After then
            C_Timer.After(CONFIRM, function()
                if armed == token then
                    Disarm()
                    drop.Refresh()
                end
            end)
        end
        drop.Refresh()
        return
    end
    local ids = {}
    for _, q in ipairs(quests) do if picked[q.id] then table.insert(ids, q.id) end end
    Disarm()
    Q.Abandon(ids)
    wipe(picked)
    drop.Close()
    if ns.questLog then ns.questLog.Refresh() end
end
drop.Abandon = Abandon

-- the ticked quests offered to the group, one after the other
local function Share()
    local offers = {}
    for _, q in ipairs(quests) do if picked[q.id] and Q.CanShare(q) then table.insert(offers, q) end end
    if #offers == 0 then return end
    for i, q in ipairs(offers) do
        if i == 1 or not (C_Timer and C_Timer.After) then
            Q.Share(q)
        else
            C_Timer.After((i - 1) * SPACING, function() Q.Share(q) end)
        end
    end
    wipe(picked)
    drop.Close()
end
drop.Share = Share

-- ------------------------------------------------------------- the window
local function Window()
    if W then return W end
    W = ns.Window{
        name = "MedalUIQuestDrop", named = Tr["Quest Drop"], side = 1, place = "questDropPlace", detachedOnly = true,
        closeTip = Tr["Close."], iron = true, ironShelf = SHELF,
        Close = function() drop.Close() end,
        Lifted = function() return {} end,
    }
    page = { key = "drop", label = Tr["Drop quests"], heading = Tr["Drop quests"], glyph = "quests", order = 1,
        flex = true, bandUsed = true,
        height = 160,
        Available = function() return true end,
        Build = function(b, _, margin)
            body = b
            -- on the bare plate over the ink (the shelf): the intro, the picks
            intro = ns.iron.Engrave(ns.Text(b, 11))
            intro:SetPoint("TOPLEFT", b, "TOPLEFT", 6, SHELF - 1)
            intro:SetTextColor(unpack(DIM))
            intro:SetText(MODES[mode].intro)
            picks = ns.window.Segments(b, { height = PICKS, iron = true, size = 12, room = 22, items = {
                { key = "all", label = Tr["All"], group = "set",
                    click = function() Pick(function() return true end) end,
                    tip = function() return Tr["Every quest."] end },
                { key = "none", label = Tr["None"], group = "set",
                    click = function() Pick(function() return false end) end,
                    tip = function() return Tr["No quest."] end },
                { key = "grey", label = Tr["Grey"], group = "kind", click = function() Pick(Grey) end,
                    tip = function() return Tr["The quests too low to give experience."] end },
                { key = "failed", label = Tr["Failed"], group = "kind",
                    click = function() Pick(function(q) return q.state == -1 end) end,
                    tip = function() return Tr["The quests you have failed."] end },
            } })
            picks:SetPoint("TOPLEFT", b, "TOPLEFT", 0, SHELF - 16)
            picks:SetPoint("TOPRIGHT", b, "TOPRIGHT", 0, SHELF - 16)
            list = CreateFrame("Frame", nil, b)
            list:SetPoint("TOPLEFT", INSET, -INSET)
            list:SetPoint("BOTTOMRIGHT", -INSET, INSET)
            list:EnableMouseWheel(true)
            list:SetScript("OnMouseWheel", function(_, delta) Wheel(delta) end)
            list:SetScript("OnSizeChanged", function() drop.Refresh() end)
            empty = ns.Text(list, 11)
            empty:SetPoint("TOPLEFT", 4, -4)
            empty:SetTextColor(unpack(DIM))
            empty:SetText(Tr["Your quest log is empty."])
            rows = {}
            band = ns.window.Segments(margin, { height = 24, iron = true, size = 12, room = 22, items = {
                    { key = "cancel", label = Tr["Cancel"], group = "cancel", click = function() drop.Close() end,
                        tip = function() return mode == "share" and Tr["Close, sharing nothing."]
                            or Tr["Close, abandoning nothing."] end },
                    { key = "abandon", label = Tr["Abandon"], group = "abandon", color = RED, click = Abandon,
                        tip = function()
                            return armed and Tr["Click again to abandon them. Their items stay in your bags."]
                                or Tr["Abandon the ticked quests. It asks once more first."]
                        end },
                    { key = "share", label = Tr["Share"], group = "abandon", color = GREEN, click = Share,
                        tip = function()
                            return IsInGroup and IsInGroup() and Tr["Offer the ticked quests to your group."]
                                or Tr["Join a group to share quests."]
                        end },
                } })
            band:SetPoint("LEFT", 4, 0)
            band:SetPoint("RIGHT", -GRIP_ROOM, 0)
            drop.picks, drop.band, drop.list, drop.rows = picks, band, list, rows
        end,
        Refresh = function() drop.Refresh() end,
    }
    W.Page(page)
    W.Build()
    drop.window = W
    return W
end

-- open in a mode: "drop" (the default) or "share"; a change of mode
-- clears the ticks
function drop.Open(as)
    as = as == "share" and "share" or "drop"
    local w = Window()
    if as ~= mode then
        Disarm()
        wipe(picked)
        mode = as
    end
    -- (selected again: the head's words painted for the mode)
    page.heading = MODES[mode].heading
    w.Select(page)
    w.SetShown(true)
    drop.Refresh()
end

function drop.Mode() return mode end

function drop.Close()
    Disarm()
    if W then W.SetShown(false) end
end

-- open in a mode, or close when open in it already
function drop.Toggle(as)
    as = as == "share" and "share" or "drop"
    if W and W.window:IsShown() and mode == as then drop.Close() else drop.Open(as) end
end

drop.picked = picked
