-- The meter's detail window (2026-12-03, the user's pick B of
-- /workspace/meterwin-B-two.png): every fight one by one, and a member's
-- spells, from the client's meter (C_DamageMeter, as the Meter tab).
--
--   FIGHTS                         30 | AHRY MEDALLUIN   4.3K · 269 per second
--     Overall                   12:30 | [] Lightning Bolt ======   1.4K  33%
--     Current                    0:18 | [] Stormstrike   =====     1.1K  26%
--     -------------------------------  | [] Melee        ====       873  20%
--   | Legashi Hellcaller         0:18 | ...
--     Felpaw Ravager             0:24 |
--   DAMAGE >   Legashi Hellcaller 0:18 |
--   [] Ahry Medalluin  ======  269 32% |
--   [] Thalen          =====   238 28% |
--
-- Fights: Overall, Current, then each the client keeps
-- (GetAvailableCombatSessions), the newest first. Members: the fight's
-- sources for what the heading shows (a click steps it, as the tab's).
-- Spells: the chosen member's (GetCombatSessionSourceFrom...), a pet's or a
-- totem's with its name after the spell's. The rows are the Meter tab's
-- (ns.meter: gilded or steps), the owner's class colour on the spells.
--
-- (2026-12-06, the user's pick B of /workspace/meterwin-iron-sheet.png:
-- "restyle the meter breakdown window into the new metallic style") the
-- iron window (the shell's spec.iron), its plate bare (ironBare): each list
-- a well of ink cut in it (I.Sunk), its heading engraved on the iron over
-- it; the fight chosen a raised key; the members' and spells' rows the
-- meter's iron look (strips/meter.lua): the icon in a socket, the name
-- over a groove its bar fills, in the class's colour.
--
-- (2026-12-06, the user's: "the foot should become a button row. A button
-- for each type of meter, and on the opposite side: Copy Result") the foot
-- plate a row of iron keys (the quest page's, ns.window.Segments' iron): a
-- key for each of the meter's kinds (the one shown lit; the members'
-- heading still steps them), and at the far end Copy Result: the fight,
-- what is shown and every member, then the chosen member's spells, as
-- plain lines on a small iron plate, selected for Ctrl+C. Out of combat
-- only (the numbers and names are secret in it).
--
-- In combat the numbers and names are secret: they go to the bars and the
-- font strings as they come, never compared or added up. The shares and
-- the clocks are out of combat only; a member is lit by their GUID only
-- when it can be read; a spell's name and icon looked up only when its ID
-- can be. Drawn at most four times a second, while the window is open.
local _, ns = ...
local Tr = ns.L

local DM = C_DamageMeter
local M = ns.meter
local S = ns.METER_SESSION
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local DIM = { 0.70, 0.66, 0.55 }
local TEXT = ns.colors.text

local HEAD, FIGHT, GAP, SPLIT = 20, 20, 3, 14
local INSET = 7                 -- a list's rows in from its well's edge
local GRIP_ROOM = 28            -- the foot's keys clear of the size grip (the quest page's)
local KEY_GAP, BREAK = 3, 4     -- the iron keys' gaps (window/shell.lua's Segments)
-- the kinds' words where the foot is narrow
local SHORT = { damage = Tr["Dmg"], healing = Tr["Heal"], absorbs = Tr["Abs"], interrupts = Tr["Kicks"],
    dispels = Tr["Disp"], taken = Tr["Taken"], avoidable = Tr["Avoid"] }
local APART = 14                -- the fights' well to the members' heading
local LEFT = 0.4                -- the left column's share of the width

local W, page, body
local left, right               -- the columns
local fights, members, spells   -- each { frame, head, rows, first }
local chosen = { session = S.CURRENT, id = nil, metric = nil, guid = nil, name = nil, class = nil }
local dirty, since = true, 0

local MW = {}
ns.meterWindow = MW

local function Secret(v) return ns.IsSecret(v) end
local function Plain(v) return v ~= nil and not Secret(v) end

local function Metric()
    return M.METRIC[chosen.metric or ns.db.meterLeft] or M.METRIC.damage
end

-- ------------------------------------------------------------ reading
-- the fights the client keeps, the newest first (by ID, where readable)
local function Fights()
    local list = DM and DM.GetAvailableCombatSessions and DM.GetAvailableCombatSessions() or {}
    local out, plain = {}, true
    for _, f in ipairs(list) do
        table.insert(out, f)
        if not Plain(f.sessionID) then plain = false end
    end
    if plain then table.sort(out, function(a, b) return a.sessionID > b.sessionID end) end
    return out
end

-- the chosen fight's session for a type
local function Session(kind)
    if not DM then return nil end
    if chosen.id ~= nil and DM.GetCombatSessionFromID then return DM.GetCombatSessionFromID(chosen.id, kind) end
    return DM.GetCombatSessionFromType(chosen.session, kind)
end

-- the chosen member's breakdown for a type
local function Breakdown(kind)
    if not (DM and chosen.guid ~= nil) then return nil end
    local ok, b
    if chosen.id ~= nil and DM.GetCombatSessionSourceFromID then
        ok, b = pcall(DM.GetCombatSessionSourceFromID, chosen.id, kind, chosen.guid)
    elseif DM.GetCombatSessionSourceFromType then
        ok, b = pcall(DM.GetCombatSessionSourceFromType, chosen.session, kind, chosen.guid)
    end
    return ok and b or nil
end

-- the fight's words: its name, its length where it can be read
local function FightWords()
    if chosen.id == nil then
        local d = DM and DM.GetSessionDurationSeconds and DM.GetSessionDurationSeconds(chosen.session)
        local label = chosen.session == S.OVERALL and Tr["Overall"] or Tr["Current"]
        return label, Plain(d) and d > 0 and M.Clock(d) or nil
    end
    return chosen.fightName, chosen.fightTime
end

-- ------------------------------------------------------------ drawing
local function Heading(parent, words, click)
    local h = CreateFrame("Button", nil, parent)
    h:SetHeight(HEAD)
    h.title = ns.Text(h, 12)
    h.title:SetPoint("LEFT", 2, 1)
    h.title:SetTextColor(unpack(GOLD))
    h.title:SetText(words or "")
    h.note = ns.PlainText(h, 10)
    h.note:SetPoint("RIGHT", -2, 1)
    h.note:SetTextColor(unpack(DIM))
    h.note:SetJustifyH("RIGHT")
    -- engraved on the iron, over the list's well: no rule under it
    ns.iron.Engrave(h.title)
    ns.iron.Engrave(h.note)
    if click then
        h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        h:SetScript("OnClick", click)
    else
        h:EnableMouse(false)
    end
    return h
end

-- a list under a heading: rows made as needed, scrolled by the wheel
local function List(parent, words, click)
    local l = { rows = {}, first = 0, total = 0, shown = 0 }
    l.frame = CreateFrame("Frame", nil, parent)
    l.head = Heading(l.frame, words, click)
    l.head:SetPoint("TOPLEFT", 4, 0)
    l.head:SetPoint("TOPRIGHT", -4, 0)
    -- its well, under the heading to the list's foot
    l.page = CreateFrame("Frame", nil, l.frame)
    l.page:SetPoint("TOPLEFT", 0, -(HEAD + 2))
    l.page:SetPoint("BOTTOMRIGHT")
    l.sunk = ns.iron.Sunk(l.frame, l.page)
    l.empty = ns.Text(l.frame, 10)
    l.empty:SetPoint("TOPLEFT", INSET + 4, -(HEAD + 2 + INSET + 4))
    l.empty:SetPoint("RIGHT", -(INSET + 4), 0)
    l.empty:SetJustifyH("LEFT")
    l.empty:SetTextColor(unpack(DIM))
    l.frame:EnableMouseWheel(true)
    l.frame:SetScript("OnMouseWheel", function(_, delta)
        l.first = math.max(0, math.min(l.first - delta, l.total - l.shown))
        dirty = true
    end)
    return l
end

-- how many rows of h fit in the well under the heading
local function Room(l, h)
    return math.max(1, math.floor(((l.height or 0) - HEAD - 2 - 2 * INSET + GAP) / (h + GAP)))
end

-- the meter's rows, in the iron's look, h tall
local function RowHeight()
    return 26, "iron"
end
local function MeterRows(l, n)
    local h, look = RowHeight()
    for i = 1, n do
        local r = l.rows[i]
        if not r then
            r = l.Make(l.frame)
            l.rows[i] = r
        end
        if r.look ~= look or r.h ~= h then
            M.Shape(r, look, h)
            r.h = h
        end
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", INSET, -(HEAD + 2 + INSET) - (i - 1) * (h + GAP))
        r:SetPoint("TOPRIGHT", -INSET, -(HEAD + 2 + INSET) - (i - 1) * (h + GAP))
    end
    for i = n + 1, #l.rows do l.rows[i]:Hide() end
end

-- a fight's row: lit when chosen, its name and its length
local function FightRow(i)
    local b = fights.rows[i]
    if b then return b end
    b = CreateFrame("Button", nil, fights.frame)
    b:SetHeight(FIGHT)
    -- the chosen one a raised iron key (the bags' and the heads')
    b.key = ns.iron.Key(b, b, "BACKGROUND", 0)
    function b.Lit(on) for _, t in ipairs(b.key) do t:SetShown(on) end end
    b.hover = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.hover:SetAllPoints()
    b.hover:SetColorTexture(1, 0.92, 0.8, 0.05)
    b.hover:Hide()
    b.name = ns.iron.Engrave(ns.Text(b, 11))
    b.name:SetPoint("LEFT", 10, 0)
    b.name:SetPoint("RIGHT", -44, 0)
    b.name:SetJustifyH("LEFT")
    b.name:SetWordWrap(false)
    b.time = ns.iron.Engrave(ns.PlainText(b, 10))
    b.time:SetPoint("RIGHT", -10, 0)
    b.time:SetTextColor(unpack(DIM))
    b:SetScript("OnClick", function(self) MW.Choose(self.fight) end)
    b:SetScript("OnEnter", function(self) self.hover:Show() end)
    b:SetScript("OnLeave", function(self) self.hover:Hide() end)
    fights.rows[i] = b
    return b
end

-- the fights: Overall, Current, a rule, then the client's
local function DrawFights()
    local list = Fights()
    local all = {
        { session = S.OVERALL, name = Tr["Overall"] },
        { session = S.CURRENT, name = Tr["Current"] },
    }
    for _, f in ipairs(list) do
        table.insert(all, { id = f.sessionID, name = f.name, seconds = f.durationSeconds })
    end
    fights.head.note:SetText(Plain(#list) and tostring(#list) or "")
    fights.total = #all
    local fit = Room(fights, FIGHT - GAP)
    fights.shown = math.min(fit, #all)
    fights.first = math.max(0, math.min(fights.first, #all - fights.shown))
    for i = 1, math.max(#fights.rows, fights.shown) do
        local b = i <= fights.shown and FightRow(i) or fights.rows[i]
        local f = i <= fights.shown and all[fights.first + i]
        if f then
            b.fight = f
            b:ClearAllPoints()
            local y = -(HEAD + 2 + INSET) - (i - 1) * FIGHT - ((fights.first + i) > 2 and 4 or 0)
            b:SetPoint("TOPLEFT", INSET - 1, y)
            b:SetPoint("TOPRIGHT", -(INSET - 1), y)
            b.name:SetText(f.name or "")
            local ticked = f.id ~= nil and Plain(f.seconds) and f.seconds > 0
            local d = f.id == nil and DM and DM.GetSessionDurationSeconds and DM.GetSessionDurationSeconds(f.session)
            b.time:SetText(ticked and M.Clock(f.seconds) or (Plain(d) and d and d > 0 and M.Clock(d)) or "")
            -- the chosen one lit (an ID compared only where it can be read)
            local on
            if f.id == nil then
                on = chosen.id == nil and chosen.session == f.session
            else
                on = chosen.id ~= nil and Plain(f.id) and Plain(chosen.id) and f.id == chosen.id
            end
            b.Lit(on)
            local c = on and GOLD or (f.id == nil and TEXT or DIM)
            b.name:SetTextColor(c[1], c[2], c[3])
            b.time:SetTextColor(unpack(on and GOLD or DIM))
            b:Show()
        elseif b then
            b:Hide()
        end
    end
    -- the rule under Current
    fights.rule:ClearAllPoints()
    fights.rule:SetPoint("TOPLEFT", INSET + 8, -(HEAD + 2 + INSET) - (2 - fights.first) * FIGHT - 1)
    fights.rule:SetPoint("RIGHT", -(INSET + 8), 0)
    fights.rule:SetShown(fights.first < 2 and fights.shown > 2)
end

-- the members, for what the heading shows
local function DrawMembers()
    local m = Metric()
    local kind, rate = M.Asked(m)
    members.head.title:SetText((rate and m.rateName or m.name) .. "  \226\128\186")
    local name, time = FightWords()
    members.head.note:SetText(time and (tostring(name) .. " \194\183 " .. time) or (name or ""))
    local ok, reason = true, nil
    if DM and DM.IsDamageMeterAvailable then ok, reason = DM.IsDamageMeterAvailable() end
    local session = ok and Session(kind) or nil
    local sources = session and session.combatSources or {}
    local h = RowHeight()
    members.total = #sources
    members.shown = math.min(Room(members, h), #sources)
    members.first = math.max(0, math.min(members.first, #sources - members.shown))
    MeterRows(members, members.shown)
    members.empty:SetShown(#sources == 0)
    members.empty:SetText(not ok and (reason ~= "" and reason or Tr["The meter is not available here."])
        or Tr["No one in this fight."])
    local whole = M.Whole(sources)
    -- every member as a plain line, for Copy Result (none while any is secret)
    members.lines = {}
    for i, src in ipairs(sources) do
        local amount = rate and src.amountPerSecond or src.totalAmount
        if not (Plain(src.name) and Plain(amount)) then members.lines = nil break end
        local share = whole and Plain(src.totalAmount) and src.totalAmount / whole
        table.insert(members.lines, string.format("%d. %s  %s%s", i, src.name, M.Short(amount),
            share and string.format(" (%d%%)", math.floor(share * 100 + 0.5)) or ""))
    end
    for i = 1, members.shown do
        local r, src = members.rows[i], sources[members.first + i]
        r.src = src
        r.bar:SetMinMaxValues(0, session.maxAmount)
        M.Fill(r, src, rate, whole and src.totalAmount / whole or nil)
        local on = Plain(src.sourceGUID) and Plain(chosen.guid) and src.sourceGUID == chosen.guid
        r.chosen:SetShown(on)
    end
    return sources
end

-- the chosen member's spells
local function DrawSpells(sources)
    -- nobody chosen yet: you, where the meter says which row is yours
    if chosen.guid == nil then
        for _, src in ipairs(sources) do
            if Plain(src.isLocalPlayer) and src.isLocalPlayer and Plain(src.sourceGUID) then
                chosen.guid, chosen.name, chosen.class = src.sourceGUID, src.name, src.classFilename
            end
        end
    end
    local m = Metric()
    local _, rate = M.Asked(m)
    local b = Breakdown(m.total)
    spells.head.title:SetText(chosen.name or Tr["Spells"])
    local list = b and b.combatSpells or {}
    local note = ""
    if b and Plain(b.totalAmount) then
        local per = nil
        for _, src in ipairs(sources) do
            if Plain(src.sourceGUID) and Plain(chosen.guid) and src.sourceGUID == chosen.guid
                and Plain(src.amountPerSecond) then
                per = src.amountPerSecond
            end
        end
        note = M.Short(b.totalAmount) .. (per and (" \194\183 " .. string.format(Tr["%s per second"], M.Short(per)))
            or "")
    end
    spells.head.note:SetText(note)
    local h = RowHeight()
    spells.total = #list
    spells.shown = math.min(Room(spells, h), #list)
    spells.first = math.max(0, math.min(spells.first, #list - spells.shown))
    MeterRows(spells, spells.shown)
    spells.empty:SetShown(#list == 0)
    spells.empty:SetText(chosen.guid == nil and Tr["Click a member for their spells."]
        or Tr["Nothing for them in this fight."])
    local whole = b and Plain(b.totalAmount) and b.totalAmount > 0 and b.totalAmount or nil
    spells.note = note
    spells.lines = {}
    for _, sp in ipairs(list) do
        local amount = rate and sp.amountPerSecond or sp.totalAmount
        local name = Plain(sp.spellID) and (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sp.spellID)
            or GetSpellInfo and (GetSpellInfo(sp.spellID))) or nil
        if not (name and Plain(amount)) then spells.lines = nil break end
        if Plain(sp.creatureName) and sp.creatureName ~= "" then name = name .. " (" .. sp.creatureName .. ")" end
        local share = whole and Plain(sp.totalAmount) and sp.totalAmount / whole
        table.insert(spells.lines, string.format("  %s  %s%s", name, M.Short(amount),
            share and string.format(" (%d%%)", math.floor(share * 100 + 0.5)) or ""))
    end
    for i = 1, spells.shown do
        local r, sp = spells.rows[i], list[spells.first + i]
        local name, icon
        if Plain(sp.spellID) then
            if C_Spell and C_Spell.GetSpellName then
                name = C_Spell.GetSpellName(sp.spellID)
                icon = C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(sp.spellID)
            elseif GetSpellInfo then
                local n, _, t = GetSpellInfo(sp.spellID)
                name, icon = n, t
            end
        end
        -- a pet's or a totem's: its name after the spell's
        if Plain(sp.creatureName) and sp.creatureName ~= "" then
            name = (name or "?") .. "  (" .. sp.creatureName .. ")"
        end
        r.bar:SetMinMaxValues(0, b.maxAmount)
        local plainTotal = Plain(sp.totalAmount)
        M.Fill(r, { classFilename = chosen.class, totalAmount = sp.totalAmount, amountPerSecond = sp.amountPerSecond,
            name = name or "" }, rate, whole and plainTotal and sp.totalAmount / whole or nil)
        -- the spell's own icon in the square
        r.unknown:SetShown(icon == nil)
        if icon then
            r.icon:SetTexture(icon)
            r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        else
            r.icon:SetColorTexture(0.071, 0.067, 0.063, 1)
        end
        r.chosen:Hide()
    end
end

local laid
-- the columns: the left a share of the width, fights over members; the
-- spells on the right
local function Layout()
    local w, h = body:GetWidth() or 0, body:GetHeight() or 0
    -- (a body not measured yet: the window's width, less its edges)
    if w <= 0 and W and W.window then w = (W.window:GetWidth() or 0) - 16 end
    if w <= 0 or h <= 0 then return end
    if laid and laid[1] == w and laid[2] == h then return end
    laid = { w, h }
    local lw = math.floor(w * LEFT)
    left:SetSize(lw, h)
    right:ClearAllPoints()
    right:SetPoint("TOPLEFT", left, "TOPRIGHT", SPLIT, 0)
    right:SetSize(w - lw - SPLIT, h)
    -- fights: Overall, Current and five more; the members below. Each
    -- list's size set, not left to its anchors (Room reads it)
    local fh = math.min(math.floor(h * 0.45), HEAD + 2 + 2 * INSET + 4 + 7 * FIGHT)
    fights.frame:SetSize(lw, fh)
    members.frame:SetSize(lw, h - fh - APART)
    spells.frame:SetSize(w - lw - SPLIT, h)
    fights.height, members.height, spells.height = fh, h - fh - APART, h
    dirty = true
    if MW.Fit then MW.Fit() end
end

local function Refresh()
    if not body or not body:IsVisible() then return end
    dirty, since = false, 0
    Layout()        -- (again when the window was sized since)
    DrawFights()
    local sources = DrawMembers()
    DrawSpells(sources)
    if MW.band then
        local shown = chosen.metric or ns.db.meterLeft
        for _, m in ipairs(ns.METER_METRICS) do MW.band:Set(m[1], { selected = m[1] == shown }) end
        MW.band:Set("copy", { enabled = not InCombatLockdown() })
    end
    MW.drawn = (MW.drawn or 0) + 1
end
MW.Refresh = Refresh

-- ------------------------------------------------------------ the window
-- ------------------------------------------------------------ copying
-- the result as plain lines: the fight, what is shown, every member; the
-- chosen member's spells under them
local function Result()
    local m = Metric()
    local _, rate = M.Asked(m)
    local name, time = FightWords()
    local out = { string.format("%s — %s%s", rate and m.rateName or m.name, tostring(name or ""),
        time and (" (" .. time .. ")") or "") }
    for _, l in ipairs(members.lines or {}) do table.insert(out, l) end
    if chosen.name and Plain(chosen.name) and spells.lines and #spells.lines > 0 then
        table.insert(out, "")
        table.insert(out, chosen.name .. ((spells.note and spells.note ~= "") and (": " .. spells.note) or ""))
        for _, l in ipairs(spells.lines) do table.insert(out, l) end
    end
    return table.concat(out, "\n")
end
MW.Result = Result

-- a small iron plate over the window: the lines in a well, selected; Ctrl+C
-- copies and closes it, Escape or a click outside closes it
local copy
local function Copy()
    if InCombatLockdown() or not (members.lines or spells.lines) then return end
    local I = ns.iron
    if not copy then
        local catcher = CreateFrame("Button", nil, UIParent)
        catcher:SetAllPoints(UIParent)
        catcher:SetFrameStrata("FULLSCREEN_DIALOG")
        catcher:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        catcher:Hide()
        local f = CreateFrame("Frame", "MedalUIMeterCopy", catcher)
        f:SetFrameLevel(catcher:GetFrameLevel() + 5)
        f:SetSize(380, 300)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        f.plate = I.Box(f)
        f.title = I.Engrave(ns.Text(f, 13))
        f.title:SetPoint("TOPLEFT", 16, -15)
        f.title:SetTextColor(unpack(GOLD))
        f.title:SetText(Tr["Copy Result"])
        f.hint = I.Engrave(ns.PlainText(f, 10))
        f.hint:SetPoint("TOPRIGHT", -16, -17)
        f.hint:SetTextColor(unpack(DIM))
        f.hint:SetText(Tr["Ctrl+C to copy, Escape to close."])
        local page = CreateFrame("Frame", nil, f)
        page:SetPoint("TOPLEFT", 14, -38)
        page:SetPoint("BOTTOMRIGHT", -14, 14)
        f.sunk = I.Sunk(f, page)
        local scroll = CreateFrame("ScrollFrame", nil, page)
        scroll:SetPoint("TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", -8, 8)
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetMaxLetters(0)
        box:SetFont(ns.font, 11, "")
        box:SetTextColor(unpack(TEXT))
        box:SetWidth(380 - 28 - 16)
        scroll:SetScrollChild(box)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local max = self:GetVerticalScrollRange() or 0
            self:SetVerticalScroll(math.max(0, math.min(max, self:GetVerticalScroll() - delta * 28)))
        end)
        copy = { catcher = catcher, frame = f, box = box }
        function copy.Close()
            box:ClearFocus()
            catcher:Hide()
        end
        catcher:SetScript("OnClick", copy.Close)
        -- read only: a key that would change it puts it back
        box:SetScript("OnTextChanged", function(self, user)
            if user then self:SetText(copy.text or ""); self:HighlightText() end
        end)
        box:SetScript("OnEscapePressed", copy.Close)
        box:SetScript("OnKeyDown", function(_, key)
            if key == "C" and IsControlKeyDown() then C_Timer.After(0, copy.Close) end
        end)
        MW.copy = copy
    end
    copy.text = Result()
    local f = copy.frame
    f:ClearAllPoints()
    f:SetPoint("BOTTOMRIGHT", W.window, "BOTTOMRIGHT", -12, 40)
    copy.catcher:Show()
    copy.box:SetText(copy.text)
    copy.box:SetFocus()
    copy.box:HighlightText()
end
MW.Copy = Copy

local function Build(b, _, band)
    body = b
    left = CreateFrame("Frame", nil, b)
    left:SetPoint("TOPLEFT")
    right = CreateFrame("Frame", nil, b)
    -- (the columns parted by the bare iron between their wells)
    fights = List(left, Tr["Fights"])
    fights.frame:SetPoint("TOPLEFT")
    fights.rule = fights.frame:CreateTexture(nil, "ARTWORK")
    fights.rule:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.5)
    fights.rule:SetHeight(1)
    members = List(left, "", function(_, mouse) MW.Step(mouse == "RightButton" and -1 or 1) end)
    members.frame:SetPoint("TOPLEFT", fights.frame, "BOTTOMLEFT", 0, -APART)
    members.head:SetScript("OnEnter", function(self)
        ns.Tip(self, W.Beside, { title = Metric().name,
            { "body", Tr["Click for the next thing to show; right click for the one before."] } })
    end)
    members.head:SetScript("OnLeave", function() GameTooltip:Hide() end)
    spells = List(right, Tr["Spells"])
    spells.frame:SetPoint("TOPLEFT")
    -- a member's row: lit when chosen; a click shows their spells
    local make = M.Row
    local function Member(parent)
        local r = make(parent)
        r.chosen = r:CreateTexture(nil, "OVERLAY")
        r.chosen:SetPoint("TOPLEFT", -2, 2)
        r.chosen:SetPoint("BOTTOMRIGHT", 2, -2)
        r.chosen:SetColorTexture(ns.gold.bright[1], ns.gold.bright[2], ns.gold.bright[3], 0.18)
        r.chosen:Hide()
        r:EnableMouse(true)
        r:SetScript("OnMouseUp", function(self, mouse)
            if mouse == "LeftButton" and self.src then MW.Member(self.src) end
        end)
        return r
    end
    local function Spell(parent)
        local r = make(parent)
        r.chosen = r:CreateTexture(nil, "OVERLAY")
        r.chosen:Hide()
        return r
    end
    -- the lists make their rows with these
    members.Make, spells.Make = Member, Spell
    b:SetScript("OnSizeChanged", Layout)
    b:SetScript("OnUpdate", function(_, elapsed)
        since = since + elapsed
        if dirty and since >= 0.25 then Refresh() end
    end)
    local function Dirty() dirty = true end
    for _, e in ipairs({ "DAMAGE_METER_COMBAT_SESSION_UPDATED", "DAMAGE_METER_CURRENT_SESSION_UPDATED",
        "PLAYER_REGEN_ENABLED" }) do ns.On(e, Dirty) end
    -- a reset: the fight chosen may be gone
    ns.On("DAMAGE_METER_RESET", function()
        chosen.id, chosen.session = nil, S.CURRENT
        dirty = true
    end)
    for _, key in ipairs({ "meterRate", "meterStyle" }) do ns.OnSetting(key, Dirty) end
    -- the foot: a key for each kind, Copy Result at the far end. A narrow
    -- window takes shorter words (WORDS: Copy, then the kinds' short ones)
    if band then
        local function Items(tier)
        local items = {}
        for _, mm in ipairs(ns.METER_METRICS) do
            local key = mm[1]
            local def = M.METRIC[key]
            local label = tier >= 2 and SHORT[key] or def.short or def.name
            table.insert(items, { key = key, label = label, group = "kinds", click = function()
                chosen.metric = key
                members.first = 0
                dirty = true
                Refresh()
            end, tip = function()
                local _, rate = M.Asked(def)
                return format(Tr["Show %s."], rate and def.rateName or def.name)
            end })
        end
        table.insert(items, { key = "copy", label = tier >= 1 and Tr["Copy"] or Tr["Copy Result"], group = "copy",
            click = Copy, tipTitle = Tr["Copy Result"], tip = function()
                return InCombatLockdown() and Tr["After the fight: its numbers are hidden in it."]
                    or Tr["The fight, every member and the chosen one's spells, as text to copy."]
            end })
        return items
        end
        local row = ns.window.Segments(band, { height = 24, iron = true, size = 12, room = 22, items = Items(0) })
        row:SetPoint("LEFT", 4, 0)
        row:SetPoint("RIGHT", -GRIP_ROOM, 0)
        MW.band = row
        -- the keys' widths against the row's: the first tier that fits
        local tier, fitting, fitWidth = 0, false, nil
        local function Need()
            local need, n = 2 * KEY_GAP + BREAK, 0
            for _, k in ipairs(row.buttons) do
                if k:IsShown() then need, n = need + (k:GetWidth() or 0), n + 1 end
            end
            return need + math.max(0, n - 2) * KEY_GAP
        end
        local function Fit()
            if fitting then return end
            fitting = true
            local w = math.floor(row:GetWidth() or 0)
            -- (sized by its anchors, not measured yet: its edges)
            if w <= 0 and row:GetRight() and row:GetLeft() then w = math.floor(row:GetRight() - row:GetLeft()) end
            if w > 0 and w ~= fitWidth then
                fitWidth = w
                local was = tier
                -- from the whole words: a wider window has them back
                for t = 0, 2 do
                    if t ~= tier then tier = t; row:Fill(Items(t)); row:Layout() end
                    if Need() <= w then break end
                end
                if tier ~= was then Refresh() end
            end
            fitting = false
        end
        row:HookScript("OnSizeChanged", Fit)
        MW.Fit = Fit
        MW.Tier = function() return tier end
    end
    Layout()
end

local function Window()
    if W then return W end
    -- the first time: a box of its own in the middle, B's size
    if type(ns.db.meterWindowPlace) ~= "table" then
        ns.db.meterWindowPlace = { detached = true, point = "CENTER", relative = "CENTER", x = 0, y = 40,
            w = 640, h = 480 }
    end
    W = ns.Window{
        name = "MedalUIMeterDetail", named = Tr["Meter"], side = 1, place = "meterWindowPlace",
        detachedOnly = true, closeTip = Tr["Close."], iron = true, ironBare = true,
        Close = function() MW.Close() end,
        Lifted = function() return {} end,
    }
    page = { key = "meter", label = Tr["Meter"], heading = Tr["Meter"], glyph = "side-rate", order = 1,
        flex = true, height = 240, bandUsed = true,
        Available = function() return DM ~= nil and DM.GetCombatSessionFromType ~= nil end,
        Build = function(b, foot, band) Build(b, foot, band) end,
        Refresh = function() dirty = true end,
        Showing = function() dirty = true end,
    }
    W.Page(page)
    W.Build()
    MW.window = W
    return W
end

-- ------------------------------------------------------------ the calls
-- open: on a member (from the Meter tab: its fight and what its list shows)
function MW.Open(at)
    if not (DM and DM.GetCombatSessionFromType) then return end
    local w = Window()
    if at then
        if at.session ~= nil then chosen.session, chosen.id = at.session, nil end
        if at.metric then chosen.metric = at.metric end
        if at.source then
            local s = at.source
            chosen.guid, chosen.name, chosen.class = s.sourceGUID, s.name, s.classFilename
            spells.first = 0
        end
    end
    w.Select(page)
    w.SetShown(true)
    dirty = true
    Refresh()
end

function MW.Close() if W then W.SetShown(false) end end
function MW.Shown() return W ~= nil and W.window ~= nil and W.window:IsShown() or false end
function MW.Toggle() if MW.Shown() then MW.Close() else MW.Open() end end

-- a fight chosen: Overall, Current, or one by its ID
function MW.Choose(f)
    if not f then return end
    if f.id ~= nil then
        chosen.id, chosen.fightName = f.id, f.name
        chosen.fightTime = Plain(f.seconds) and f.seconds > 0 and M.Clock(f.seconds) or nil
    else
        chosen.id, chosen.session = nil, f.session
    end
    members.first, spells.first = 0, 0
    dirty = true
    Refresh()
end

-- a member chosen: their spells
function MW.Member(src)
    chosen.guid, chosen.name, chosen.class = src.sourceGUID, src.name, src.classFilename
    spells.first = 0
    dirty = true
    Refresh()
end

-- what the members show, stepped
function MW.Step(by)
    local list = ns.METER_METRICS
    local i = ((M.ORDER[chosen.metric or ns.db.meterLeft] or 1) - 1 + by) % #list + 1
    chosen.metric = list[i][1]
    members.first = 0
    dirty = true
    Refresh()
end

MW.chosen = chosen
function MW.Lists() return fights, members, spells end
