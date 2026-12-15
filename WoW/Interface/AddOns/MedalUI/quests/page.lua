-- A quest's page: the quest log's (quests/log.lua) and the tracker's click
-- opens it. A box of its own (window/shell.lua, detached only: dragged,
-- sized, scaled; questPagePlace). (2026-11-12, the user's P3.)
--
--   [! The Coastal Menace                                   ]  [x]   <- the head:
--   ===============================================================     its mark, its
--   Level | Zone     | Given by     | Chain  | Status  | Waypoint       title in its
--    17   | Westfall | Gryan Stoutm.| 2 of 4 | Tracked | 142 yd         difficulty's colour
--   ===============================================================  <- the facts' tiles
--   Objectives
--     0/1  Old Murk-Eye slain                                  (b)   <- (b): the line into
--     ===========-------------------------------------------            the chat box
--   Description
--     A murloc of unusual size ...
--   Rewards
--     1,250 xp     35s
--     Choose one:
--     [[icon] Murkeye's Fins     ]  [[icon] Shore Boots       ]    (tiles, two a row,
--   Chain · The Defias                                                 its quality's colour)
--    (✔)  Furlbrow's Deed                               12        <- its chain, when in
--     |                                                                one: a step a row,
--    (2)  The Coastal Menace                            17           this one gold
--     |
--    (3)  Red Linen Goods                               18
--   ---------------------------------------------------------------
--   [ Untrack | Share | (map) | (pin) ]  [ Abandon ]
--
-- (2026-12-06, the user's pick A of /workspace/questpage-iron-sheet.png:
-- "improve the quest info window to the new metallic style") in the iron
-- (the shell's spec.iron, as the Characters window and the chat log): the
-- facts in a well cut in the plate under the head (the shelf it leaves
-- over the page's ink), cut rules between them; a gold hairline under each
-- heading; an objective's bar a groove cut in the ink, gold in it; a
-- chain's steps in sockets, this one's on a raised key; the band's buttons
-- iron keys on the foot plate. The words can still be selected and copied;
-- the line saying so is gone.
--
-- The facts stand in tiles across the window under the head (edge to
-- edge, ns.window.Strip): its level, its zone, who gave it (as recorded,
-- quests/givers.lua; a dash for one accepted before), its step in its
-- chain ("1 of 1" in none; no tile on a client that cannot say; the
-- game's quest line, else QuestieDB's, quests/chains.lua), its
-- state (ready, failed, tracked or not), and the waypoint's distance while
-- it has it. A quest in a chain has the chain under its rewards: its name,
-- then its quests in order on a rail, each with its step (a tick once
-- done), its title and its level, this one gold, one in the log lit; a
-- long one shortened round this one. A click on a step opens it in
-- Questie (its Journey's search) when Questie is there, else the step's
-- own page when it is in the log.
--
-- Shift-click on the head links the quest in chat; a drag on it moves the
-- window, as one on its ink does. The words (the facts,
-- the objectives with their counts, the description) are edit boxes a key cannot change, as
-- the chat log's (strips/chatlog.lua): the game lets text be selected only
-- in one. While a selection stands, the page is not drawn again (that would
-- drop it); it is, once the selection is left. The bubble at an
-- objective's end puts its line ("0/1 Old Murk-Eye slain") in the chat's
-- input box, as a Shift-click puts a link there, opening the box when none
-- is; it is never sent.
--
-- The words scroll with the wheel when they are more than the page holds.
-- The map glyph (the Zone tab's) opens the world map at it (quests/source.lua,
-- Q.ShowOnMap). The pin sets the waypoint to it or clears it
-- (quests/waypoint.lua): lit blue while it has it, and its distance after
-- the facts. Share only in a group, for a quest that can be shared. Abandon
-- asks once more on its own face (Confirm: abandon), for four seconds. The
-- same quest again closes it; the quest gone from the log closes it.
local _, ns = ...
local Tr = ns.L

local Q = ns.questSource
local WP = ns.waypoint
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local DIM = { 0.55, 0.52, 0.45 }
local XP = { 0.63, 0.55, 0.9 }
local RED = { 0.86, 0.27, 0.22 }
local ICON, LINE = 28, 16
local TILE, GAP = 32, 6                 -- a reward's tile, and between tiles
local SEND = 18                         -- an objective's chat button, and its room on the right
local TILES = 40                        -- the facts' well
local SHELF = TILES + 14                -- the plate it is cut in, over the page's ink
local AROUND = 6                        -- a chain's quests spelt out, at most
local STEPH, DOT = 22, 16               -- a chain's step: its row, and its numbered box
local CONFIRM = 4
local STEP = 40                         -- a turn of the wheel
local BAR = 12                          -- the scroll bar's room at the page's right
local GRIP_ROOM = 28                    -- the band's end clear of the size grip on the foot plate's end

local qp = {}
ns.questPage = qp

local W, page, current, armed
local scroll, child, parts, band, measure, facts
local tiles, wayTile = {}, nil
local offset = 0

function qp.Current() return W and W.window:IsShown() and current or nil end

local function Find(id)
    for _, q in ipairs(Q.All()) do
        if q.id == id then return q end
    end
end

-- the page's pieces, made as needed and kept: headings, words (to select),
-- plain texts, objective lines, reward tiles
local used, pending
local function Take(kind)
    used[kind] = (used[kind] or 0) + 1
    local list = parts[kind]
    local p = list[used[kind]]
    if p then return p end
    if kind == "heading" then
        -- its words, a gold hairline under them across the page
        p = CreateFrame("Frame", nil, child)
        p:SetHeight(18)
        p.text = ns.iron.Engrave(ns.Text(p, 13))
        p.text:SetPoint("LEFT", 0, 1)
        p.text:SetTextColor(unpack(GOLD))
        p.rule = p:CreateTexture(nil, "BORDER")
        p.rule:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.55)
        p.rule:SetHeight(1)
        p.rule:SetPoint("BOTTOMLEFT", 0, 0)
        p.rule:SetPoint("BOTTOMRIGHT", 0, 0)
    elseif kind == "plain" then
        p = ns.PlainText(child, 12)
        p:SetJustifyH("LEFT")
    elseif kind == "text" then
        -- read only: whatever a key changes is put back; a refresh waits
        -- while one is selected (has the focus), and comes as it is left
        p = CreateFrame("EditBox", nil, child)
        p:SetMultiLine(true)
        p:SetAutoFocus(false)
        p:SetMaxLetters(0)
        p:SetScript("OnEscapePressed", p.ClearFocus)
        p:SetScript("OnTextChanged", function(self, user)
            if user then self:SetText(self.words or "") end
        end)
        p:SetScript("OnEditFocusLost", function(self)
            self:HighlightText(0, 0)
            if pending then
                pending = nil
                qp.Refresh()
            end
        end)
    elseif kind == "send" then
        -- the line into the chat's input box, as a Shift-click puts a link:
        -- the box open already, or opened with it; never sent
        p = CreateFrame("Button", nil, child)
        p:SetSize(SEND, SEND)
        p.icon = p:CreateTexture(nil, "ARTWORK")
        p.icon:SetAllPoints()
        p.icon:SetTexture(ns.media .. "strips\\chat")
        p.icon:SetAlpha(0.6)
        p:SetScript("OnEnter", function(self)
            self.icon:SetAlpha(1)
            ns.Tip(self, ns.window.Outside, { title = Tr["Put this line in the chat box"], wrap = true,
                { "body", self.line or "" } })
        end)
        p:SetScript("OnLeave", function(self)
            self.icon:SetAlpha(0.6)
            GameTooltip:Hide()
        end)
        p:SetScript("OnClick", function(self)
            local line = self.line
            if not line then return end
            Q.LinkInChat(line)
        end)
    elseif kind == "step" then
        -- a chain's step: its box on the rail, its title, its level
        p = CreateFrame("Button", nil, child)
        p:SetHeight(STEPH)
        -- (iron) the rail a groove, gold in it; the step's box a socket,
        -- this one's a raised key
        p.rail = p:CreateTexture(nil, "BACKGROUND")
        p.rail:SetColorTexture(0, 0, 0, 0.8)
        p.rail:SetWidth(3)
        p.rail:SetHeight(STEPH)
        p.rail:SetPoint("TOP", p, "TOPLEFT", 10 + DOT / 2, -STEPH / 2)
        p.railGold = p:CreateTexture(nil, "BACKGROUND", nil, 1)
        p.railGold:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.9)
        p.railGold:SetWidth(1)
        p.railGold:SetPoint("TOP", p.rail, "TOP")
        p.railGold:SetPoint("BOTTOM", p.rail, "BOTTOM")
        p.edge = CreateFrame("Frame", nil, p)
        p.edge:SetSize(DOT, DOT)
        p.edge:SetPoint("LEFT", 10, 0)
        p.socket = ns.iron.Well(p, p.edge, "BORDER", 0)
        p.key = ns.iron.Key(p, p.edge, "BORDER", 1)
        p.well = p:CreateTexture(nil, "BORDER", nil, -1)
        p.well:SetPoint("TOPLEFT", p.edge, 1, -1)
        p.well:SetPoint("BOTTOMRIGHT", p.edge, -1, 1)
        p.num = ns.iron.Engrave(ns.PlainText(p, 10))
        p.num:SetPoint("CENTER", p.edge, 0, 0)
        p.lvl = ns.PlainText(p, 11)
        p.lvl:SetPoint("RIGHT", -6, 0)
        p.lvl:SetJustifyH("RIGHT")
        p.lvl:SetTextColor(unpack(DIM))
        -- its xp, in the rewards' colour, left of the level
        p.xp = ns.PlainText(p, 11)
        p.xp:SetPoint("RIGHT", -34, 0)
        p.xp:SetJustifyH("RIGHT")
        p.xp:SetTextColor(unpack(XP))
        p.name = ns.PlainText(p, 12)
        p.name:SetPoint("LEFT", p.edge, "RIGHT", 8, 0)
        p.name:SetPoint("RIGHT", -44, 0)
        p.name:SetJustifyH("LEFT")
        p.name:SetWordWrap(false)
        p.glow = p:CreateTexture(nil, "HIGHLIGHT")
        p.glow:SetAllPoints()
        p.glow:SetColorTexture(1, 1, 1, 0.06)
        p:SetScript("OnEnter", function(self)
            if not self.id then return end
            local spec = { title = self.title, wrap = true, { "body", self.where, DIM } }
            -- (2026-11-28) the party's status on it (quests/party.lua)
            if ns.questParty then ns.questParty.Add(spec, self.id) end
            if self.go then table.insert(spec, { "hint", self.go }) end
            ns.Tip(self, ns.window.Outside, spec)
        end)
        p:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p:SetScript("OnClick", function(self)
            local id = self.id
            if not (id and self.go) then return end
            if Q.CanShowInQuestie() and Q.ShowInQuestie(id) then return end
            if Find(id) then qp.Open(id) end
        end)
    elseif kind == "bar" then
        -- a groove cut in the ink: dark, a faint lit lip under it; the
        -- count's share of it gold, lit along its top
        p = CreateFrame("Frame", nil, child)
        p:SetHeight(3)
        p.track = p:CreateTexture(nil, "BACKGROUND")
        p.track:SetAllPoints()
        p.track:SetColorTexture(0, 0, 0, 0.8)
        p.lip = p:CreateTexture(nil, "BACKGROUND", nil, 1)
        p.lip:SetHeight(1)
        p.lip:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, 0)
        p.lip:SetPoint("TOPRIGHT", p, "BOTTOMRIGHT", 0, 0)
        p.lip:SetColorTexture(1, 0.92, 0.75, 0.07)
        p.fill = p:CreateTexture(nil, "ARTWORK")
        p.fill:SetPoint("TOPLEFT", 0, -1)
        p.fill:SetPoint("BOTTOMLEFT", 0, 0)
        p.fill:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        p.shine = p:CreateTexture(nil, "ARTWORK", nil, 1)
        p.shine:SetHeight(1)
        p.shine:SetPoint("TOPLEFT", p.fill, "TOPLEFT")
        p.shine:SetPoint("TOPRIGHT", p.fill, "TOPRIGHT")
        p.shine:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.9)
    else
        p = CreateFrame("Button", nil, child)
        p:SetHeight(TILE)
        p.bg = p:CreateTexture(nil, "BACKGROUND", nil, 1)
        p.bg:SetAllPoints()
        p.bg:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.35)
        p.well = p:CreateTexture(nil, "BACKGROUND", nil, 2)
        p.well:SetPoint("TOPLEFT", 1, -1)
        p.well:SetPoint("BOTTOMRIGHT", -1, 1)
        p.well:SetColorTexture(ns.colors.ink[1], ns.colors.ink[2], ns.colors.ink[3], 0.9)
        p.edge = p:CreateTexture(nil, "BORDER")
        p.edge:SetSize(ICON, ICON)
        p.edge:SetPoint("LEFT", 2, 0)
        p.icon = p:CreateTexture(nil, "ARTWORK")
        p.icon:SetSize(ICON - 2, ICON - 2)
        p.icon:SetPoint("CENTER", p.edge)
        p.name = ns.PlainText(p, 12)
        p.name:SetPoint("LEFT", p.edge, "RIGHT", 8, 0)
        p.name:SetPoint("RIGHT", -4, 0)
        p.name:SetJustifyH("LEFT")
        p.name:SetWordWrap(false)
        p.count = ns.PlainText(p, 10)
        p.count:SetPoint("BOTTOMRIGHT", p.icon, "BOTTOMRIGHT", 0, 1)
        local glow = p:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        p:SetScript("OnEnter", function(self)
            if not self.item then return end
            ns.window.Outside(self)
            local it = self.item
            if GameTooltip.SetQuestLogItem then
                GameTooltip:SetQuestLogItem(it.type, it.index, current)
            elseif it.link then
                GameTooltip:SetHyperlink(it.link)
            end
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p:SetScript("OnClick", function(self)
            local link = self.item and self.item.link
            if not link then return end
            if not ns.ItemClick(link) and HandleModifiedItemClick then HandleModifiedItemClick(link) end
        end)
    end
    list[used[kind]] = p
    return p
end

-- whether one of the words is selected (has the focus)
local function Selecting()
    for _, t in ipairs(parts and parts.text or {}) do
        if t:IsShown() and t:HasFocus() then return true end
    end
    return false
end

local function Quality(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then return { c.r, c.g, c.b } end
    return ns.colors.text
end

-- ------------------------------------------------------------ the facts
-- The quest's chain (C_QuestLine, on its map, or the player's): its name,
-- its quests in order and where this one stands. False when the game
-- knows it is in none (or alone in one), nil when it cannot say (no
-- quest lines, or no map to ask on). When the game has no line for it,
-- QuestieDB's chain if it is installed (quests/chains.lua; no name).
local function GameChain(id)
    local L = C_QuestLine
    if not (L and L.GetQuestLineInfo and L.GetQuestLineQuests) then return nil end
    local map = GetQuestUiMapID and GetQuestUiMapID(id)
    if (not map or map == 0) and C_Map and C_Map.GetBestMapForUnit then map = C_Map.GetBestMapForUnit("player") end
    if not map or map == 0 or ns.IsSecret(map) then return nil end
    local info = L.GetQuestLineInfo(id, map)
    local line = info and info.questLineID
    if not line or ns.IsSecret(line) then return false end
    local ids, at = L.GetQuestLineQuests(line) or {}, nil
    for i, q in ipairs(ids) do
        if q == id then at = i end
    end
    if not at or #ids < 2 then return false end
    return { name = info.questLineName, ids = ids, at = at }
end

function qp.Chain(id)
    local chain = GameChain(id)
    if chain then return chain end
    local other = ns.questChains and ns.questChains.Of(id)
    if other ~= nil then return other end
    return chain
end

-- a tile: its label over its value, a hairline at its left
local function Tile(i)
    local t = tiles[i]
    if t then return t end
    t = CreateFrame("Frame", nil, facts)
    t:SetHeight(TILES - 2)
    t.label = ns.iron.Engrave(ns.PlainText(t, 9))
    t.label:SetPoint("TOP", 0, -6)
    t.label:SetTextColor(unpack(DIM))
    t.value = ns.iron.Engrave(ns.PlainText(t, 12))
    t.value:SetPoint("TOPLEFT", 6, -19)
    t.value:SetPoint("TOPRIGHT", -6, -19)
    t.value:SetWordWrap(false)
    -- the rule at its left cut in the iron: a dark line, a faint lit one by it
    t.rule = t:CreateTexture(nil, "BORDER")
    t.rule:SetColorTexture(0, 0, 0, 0.75)
    t.rule:SetWidth(1)
    t.rule:SetPoint("TOPLEFT", 0, -5)
    t.rule:SetPoint("BOTTOMLEFT", 0, 5)
    t.lit = t:CreateTexture(nil, "BORDER")
    t.lit:SetColorTexture(1, 0.92, 0.75, 0.1)
    t.lit:SetWidth(1)
    t.lit:SetPoint("TOPLEFT", 1, -5)
    t.lit:SetPoint("BOTTOMLEFT", 1, 5)
    t:EnableMouse(true)
    t:SetScript("OnEnter", function(self)
        if self.tip then ns.Tip(self, ns.window.Outside, { title = self.tip, wrap = true }) end
    end)
    t:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tiles[i] = t
    return t
end

-- The tiles across the strip: each as wide as its words, the last to the
-- end; all narrowed alike when they come to more than the strip
local function Facts(q)
    -- the level in the quest's colour (the head's words are the iron's gold)
    local list = { { Tr["Level"], tostring(q.level or ""), ns.QuestColour and ns.QuestColour(q) or nil },
        { Tr["Zone"], q.zone or "" } }
    local giver = ns.questGivers and ns.questGivers.Of(q.id)
    table.insert(list, giver and { Tr["Given by"], giver }
        or { Tr["Given by"], "\226\128\148", DIM, Tr["Accepted before MedalUI recorded who gave it."] })
    local chain = qp.Chain(q.id)
    if chain ~= nil then
        table.insert(list, { Tr["Chain"], chain and format(Tr["%d of %d"], chain.at, #chain.ids) or Tr["1 of 1"] })
    end
    if q.state == 1 then table.insert(list, { Tr["Status"], Tr["Ready to hand in"], GOLD })
    elseif q.state == -1 then table.insert(list, { Tr["Status"], Tr["Failed"], RED })
    else table.insert(list, { Tr["Status"], q.tracked and Tr["Tracked"] or Tr["Not tracked"],
        q.tracked and GOLD or DIM }) end
    if WP.Is(q.id) then table.insert(list, { Tr["Waypoint"], WP.Distance(q.id), WP.COLOR, nil, true }) end
    local room = (facts:GetWidth() or 0) - 2
    if room < 2 then room = (W.window:GetWidth() or 0) - 2 end
    local widths, sum = {}, 0
    wayTile = nil
    for i, f in ipairs(list) do
        local t = Tile(i)
        t.label:SetText(f[1])
        t.value:SetText(f[2])
        t.value:SetTextColor(unpack(f[3] or ns.colors.text))
        t.tip = f[4]
        if f[5] then wayTile = t end
        widths[i] = math.ceil(math.max(t.label:GetStringWidth() or 0, t.value:GetStringWidth() or 0)) + 24
        sum = sum + widths[i]
    end
    local k = sum > room and room / sum or 1
    local x = 1
    for i = 1, #list do
        local t = tiles[i]
        local w = math.floor(widths[i] * k)
        if i == #list then w = math.max(w, room + 1 - x) end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", x, 0)
        t:SetWidth(w)
        t.rule:SetShown(i > 1)
        t.lit:SetShown(i > 1)
        t:Show()
        x = x + w
    end
    for i = #list + 1, #tiles do tiles[i]:Hide() end
end
qp.Facts = Facts

-- ---------------------------------------------------------------- drawing
local function Draw(q)
    used = {}
    local width = math.max(100, child:GetWidth())
    local y = 0
    local function Put(p, x, gap)
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", x, -y)
        p:Show()
        y = y + (gap or 0)
    end
    -- words to select: as tall as a hidden string of the same font and width
    local function Text(s, color, x, size, room)
        local t = Take("text")
        local font = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
        local w = width - x - (room or 0)
        t:SetFont(font, size or 12, "")
        t:SetWidth(w)
        measure:SetFont(font, size or 12, "")
        measure:SetWidth(w)
        measure:SetText(s)
        local h = math.ceil(measure:GetStringHeight() or LINE)
        t:SetHeight(h + 2)
        t.words = s
        t:SetText(s)
        t:SetTextColor(unpack(color or ns.colors.text))
        Put(t, x)
        y = y + h + 6
        return t, h
    end
    local function Plain(s, color, x, size)
        local t = Take("plain")
        t:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size or 12, "")
        t:SetText(s)
        t:SetTextColor(unpack(color or ns.colors.text))
        Put(t, x)
        return t
    end
    local function Heading(s)
        y = y + 6
        local h = Take("heading")
        h.text:SetText(s)
        h:SetWidth(width - 4)
        Put(h, 0, 24)
    end
    local d = Q.Details(q)
    Heading(Tr["Objectives"])
    if #q.objectives == 0 then
        Text(d.goal ~= "" and d.goal or Tr["Nothing more to do: hand it in."], ns.colors.text, 10)
    end
    -- each: its count first, then its words, all of it to select (one
    -- colour: a colour code would be copied too); a thin bar of it under
    for _, o in ipairs(q.objectives) do
        local counted = o.text:match("%d+%s*/%s*%d+")
        local have, need = Q.Count(o)
        local words = counted and (have .. "/" .. need .. "  " .. Q.Words(o)) or o.text
        -- an item still wanted: its drop rate after it (quests/drops.lua),
        -- in the line's own colour, as the rest is
        local drop = not o.done and ns.questDrops and ns.questDrops.For(q.id, o.text, o.kind)
        if drop then words = words .. "   \194\183 " .. format(Tr["%s drop"], ns.questDrops.Range(drop)) end
        local at = y
        local _, h = Text((o.done and ns.Tick(DIM) .. " " or "") .. words, o.done and DIM or ns.colors.text, 10, 12,
            SEND + 4)
        local send = Take("send")
        send.line = counted and (have .. "/" .. need .. " " .. Q.Words(o)) or o.text
        send:ClearAllPoints()
        send:SetPoint("TOPRIGHT", child, "TOPRIGHT", 0, -(at - 1))
        send:Show()
        if counted then
            local bar = Take("bar")
            bar:SetWidth(width - 10)
            bar.fill:SetWidth(math.max(0.01, (width - 10) * math.min(1, have / math.max(1, need))))
            bar.fill:SetShown(have > 0)
            bar.shine:SetShown(have > 0)
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT", child, "TOPLEFT", 10, -(at + h + 3))
            bar:Show()
            y = y + 3
        end
    end
    if d.text and d.text ~= "" then
        Heading(Tr["Description"])
        Text(d.text, ns.colors.text, 10)
    end
    local rw = q.rewards or {}
    local has = (rw.xp or 0) > 0 or (rw.money or 0) > 0 or #d.given > 0 or #d.chosen > 0
    if has then
        Heading(Tr["Rewards"])
        local x, any = 10, false
        if (rw.xp or 0) > 0 then
            local t = Plain(format(Tr["%s xp"], ns.questLog.Number(rw.xp)), XP, x, 12)
            x = x + math.ceil(t:GetStringWidth() or 0) + 20
            any = true
        end
        local coin = ns.questLog.Money(rw.money)
        if coin then
            Plain(coin, GOLD, x, 12)
            any = true
        end
        if any then y = y + LINE + 6 end
        -- each set of items: two columns of tiles
        local half = math.floor((width - 10 - GAP) / 2)
        for _, set in ipairs({ { d.given, #d.chosen > 0 and #d.given > 0 and Tr["You get:"] or nil },
            { d.chosen, #d.chosen > 1 and Tr["Choose one:"] or nil } }) do
            if #set[1] > 0 then
                if set[2] then
                    Plain(set[2], DIM, 10, 11)
                    y = y + LINE + 2
                end
                for i, it in ipairs(set[1]) do
                    local r = Take("item")
                    r.item = it
                    r:SetWidth(half)
                    r.icon:SetTexture(it.icon)
                    local qc = Quality(it.quality)
                    r.edge:SetColorTexture(qc[1], qc[2], qc[3], 1)
                    r.name:SetText(it.name)
                    r.name:SetTextColor(qc[1], qc[2], qc[3])
                    r.count:SetText((it.count or 1) > 1 and it.count or "")
                    local right = i % 2 == 0
                    Put(r, right and (10 + half + GAP) or 10, 0)
                    if right or i == #set[1] then y = y + TILE + GAP end
                end
                y = y + 4
            end
        end
    end
    -- the chain, when it is one: a step a row, round this one when long
    local chain = qp.Chain(q.id)
    if chain then
        local n = #chain.ids
        local from, to = 1, n
        if n > AROUND then
            from = math.max(1, chain.at - 2)
            to = math.min(n, from + AROUND - 1)
            from = math.max(1, to - AROUND + 1)
        end
        local name = chain.name
        Heading((name and name ~= "" and not ns.IsSecret(name)) and format(Tr["Chain \194\183 %s"],
            name) or Tr["Chain"])
        local function More(k, words)
            Plain(format(words, k), DIM, 10 + DOT + 8, 11)
            y = y + LINE
        end
        if from > 1 then More(from - 1, Tr["\226\128\166 %d before"]) end
        local questie = Q.CanShowInQuestie()
        for i = from, to do
            local id = chain.ids[i]
            local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
            if (not title or ns.IsSecret(title)) and ns.questChains then title = ns.questChains.Title(id) end
            if not title or ns.IsSecret(title) then
                if C_QuestLog.RequestLoadQuestByID then C_QuestLog.RequestLoadQuestByID(id) end
                title = "\226\128\166"
            end
            local this = i == chain.at
            local done = not this and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id)
            local held = not this and Find(id) ~= nil
            local level = ns.questChains and ns.questChains.Level(id)
            local r = Take("step")
            r.id, r.title = id, title
            r.where = (level and format(Tr["Step %d of %d, level %d"], i, n, level) or format(Tr["Step %d of %d"], i,
                n))
                .. (this and Tr[": this quest"] or done and Tr[": done"] or held and Tr[": in your quest log"] or "")
            r.go = questie and Tr["Click: open it in Questie."] or (held and Tr["Click: open its page."]) or nil
            r:SetWidth(width)
            r.name:SetText(title)
            r.name:SetTextColor(unpack(this and GOLD or done and DIM or ns.colors.text))
            r.num:SetText(done and ns.Tick(DIM) or tostring(i))
            r.num:SetTextColor(unpack(this and GOLD or done and DIM or (held and GOLD or ns.colors.text)))
            -- this one on a key; the rest sunk in their sockets, one in the log lit
            r.key.SetAlpha(this and 1 or 0)
            for _, t in ipairs(r.socket) do t:SetShown(not this) end
            local ink = ns.colors.ink
            r.well:SetColorTexture(ink[1], ink[2], ink[3], this and 0 or 0.9)
            r.lvl:SetText(level and tostring(level) or "")
            -- this one's from the game (its rewards above), the rest from QuestieDB
            local xp = this and (rw.xp or 0) > 0 and rw.xp or (not this and ns.questChains and ns.questChains.XP(id))
            r.xp:SetText(xp and format(Tr["%s xp"], ns.questLog.Number(xp)) or "")
            r.xp:SetAlpha(done and 0.6 or 1)
            r.name:SetPoint("RIGHT", xp and -(34 + 8 + math.ceil(r.xp:GetStringWidth() or 0)) or -44, 0)
            r.rail:SetShown(i < to)
            r.railGold:SetShown(i < to)
            r.glow:SetAlpha(r.go and 1 or 0)
            Put(r, 0, STEPH)
        end
        if to < n then More(n - to, Tr["\226\128\166 %d more"]) end
        y = y + 4
    end
    for kind, list in pairs(parts) do
        for i = (used[kind] or 0) + 1, #list do
            list[i]:Hide()
            if kind == "item" or kind == "step" then list[i].item, list[i].id = nil, nil end
        end
    end
    child:SetHeight(math.max(1, y))
    return y
end

-- (2026-12-06, the user's: "it needs scroll bar") the shell's scroller
-- (its iron bar: a slim channel, a steel pill) at the page's right; the
-- wheel eases, a refresh keeps the place
local scroller
local function Scroll(to, eased)
    scroller.To(to, not eased)
    offset = scroller.target
end

function qp.Refresh()
    if not page or not W.window:IsShown() or not current then return end
    local q = Find(current)
    if not q then
        qp.Close()
        return
    end
    page.label = q.title
    qp.quest = q
    ns.QuestHover(W.window, q.id)
    W.Head()
    -- (a selection stands: drawn once it is left)
    if Selecting() then pending = true else Draw(q) end
    Facts(q)
    Scroll(offset)
    band:Set("track", { selected = false })
    band.byKey.track.label:SetText(q.tracked and Tr["Untrack"] or Tr["Track"])
    band:Set("share", { enabled = Q.CanShare(q) })
    band:Set("map", { enabled = Q.CanMap(q) })
    band:Set("waypoint", { shown = WP.Has(), lit = WP.Is(q.id) and { wash = WP.WASH, color = WP.COLOR } or nil })
    band:Set("abandon", { color = RED, selected = armed ~= nil })
    band.byKey.abandon.label:SetText(armed and Tr["Confirm: abandon"] or Tr["Abandon"])
    -- the eye as the deed: open to track, struck through to stop
    band.byKey.track.icon:SetTexture(ns.media .. "strips\\" .. (q.tracked and "track-off" or "track"))
    band:Layout()             -- (the keys fitted to their words, which may have changed)
end

local function Abandon()
    if not qp.quest then return end
    if not armed then
        local token = {}
        armed = token
        if C_Timer and C_Timer.After then
            C_Timer.After(CONFIRM, function()
                if armed == token then
                    armed = nil
                    qp.Refresh()
                end
            end)
        end
        qp.Refresh()
        return
    end
    armed = nil
    Q.Abandon({ qp.quest.id })
    qp.Close()
    if ns.questLog then ns.questLog.Refresh() end
end

-- ------------------------------------------------------------- the window
local function Window()
    if W then return W end
    W = ns.Window{
        name = "MedalUIQuestPage", named = Tr["Quest Page"], side = 1, place = "questPagePlace", detachedOnly = true,
        iron = true, ironShelf = SHELF,
        closeTip = Tr["Close the quest's page."],
        Close = function() qp.Close() end,
        Lifted = function() return {} end,
    }
    page = { key = "quest", label = Tr["Quest"], glyph = "questlog", order = 1, flex = true, bandUsed = true,
        height = 160,
        -- the head: its mark and title; Shift links it
        head = {
            Text = function()
                local q = qp.quest
                if not q then return "" end
                return q.title, ns.QuestColour and ns.QuestColour(q) or nil
            end,
            Badge = function()
                local q = qp.quest
                return q and ns.QuestMark and ns.QuestMark(q, 16) or nil
            end,
            Click = function()
                local q = qp.quest
                if q and IsModifiedClick("CHATLINK") and GetQuestLink then
                    Q.LinkInChat(GetQuestLink(q.id))
                end
            end,
            tip = function() return Tr["Shift-click: link it in chat. Drag: move the window."] end,
        },
        Available = function() return true end,
        Build = function(b, _, margin)
            parts = { heading = {}, text = {}, plain = {}, bar = {}, send = {}, item = {}, step = {} }
            -- the facts on the plate over the ink (the shelf the window
            -- leaves), in a well cut in it
            facts = CreateFrame("Frame", nil, b)
            facts:SetPoint("TOPLEFT", b, "TOPLEFT", 4, SHELF - 4)
            facts:SetPoint("TOPRIGHT", b, "TOPRIGHT", -4, SHELF - 4)
            facts:SetHeight(TILES)
            facts.well = ns.iron.Well(b, facts, "BACKGROUND", 1)
            facts.ink = b:CreateTexture(nil, "BACKGROUND", nil, 2)
            facts.ink:SetPoint("TOPLEFT", facts, "TOPLEFT", 2, -2)
            facts.ink:SetPoint("BOTTOMRIGHT", facts, "BOTTOMRIGHT", -2, 2)
            facts.ink:SetColorTexture(0.031, 0.027, 0.027, 0.55)
            scroller = ns.window.Scroller(b, 0)
            scroll, child = scroller.scroll, scroller.child
            scroll:ClearAllPoints()
            scroll:SetPoint("TOPLEFT", 0, -4)
            scroll:SetPoint("BOTTOMRIGHT", -BAR, 0)
            scroller.bar:ClearAllPoints()
            scroller.bar:SetPoint("TOPRIGHT", 0, -4)
            scroller.bar:SetPoint("BOTTOMRIGHT", 0, 0)
            scroller.bar:SetWidth(6)
            child:SetHeight(1)
            -- the words' heights, from a hidden string of the same font and width
            measure = child:CreateFontString(nil, "ARTWORK")
            measure:SetJustifyH("LEFT")
            measure:SetWordWrap(true)
            measure:SetNonSpaceWrap(true)
            measure:Hide()
            scroll:EnableMouseWheel(true)
            scroll:SetScript("OnMouseWheel", function(_, delta) Scroll(scroller.target - delta * STEP, true) end)
            scroll:SetScript("OnSizeChanged", function(self, w)
                if w and w > 0 then child:SetWidth(w) end
                qp.Refresh()
            end)
            -- (2026-12-06, the user's pick D of /workspace/questfoot-sheet.png)
            -- keys fitted to a glyph and a word each, Abandon apart at the end
            band = ns.window.Segments(margin, { height = 24, iron = true, size = 12, room = 22, items = {
                { key = "track", label = Tr["Track"], glyph = "track", group = "do", click = function()
                    local q = qp.quest
                    if not q then return end
                    if q.tracked then Q.Untrack(q) else Q.Track(q) end
                    qp.Refresh()
                    if ns.questLog then ns.questLog.Refresh() end
                end, tip = function()
                    return qp.quest and qp.quest.tracked and Tr["Stop tracking it."] or Tr["Track it."]
                end },
                { key = "share", label = Tr["Share"], glyph = "social", group = "do", click = function()
                    if qp.quest and Q.CanShare(qp.quest) then Q.Share(qp.quest) end
                end, tip = function()
                    return qp.quest and Q.CanShare(qp.quest) and Tr["Offer it to your group."]
                        or Tr["Only in a group, and only a quest that can be shared."]
                end },
                { key = "map", label = Tr["Map"], tipTitle = Tr["View on map"], glyph = "side-zone", group = "do",
                    click = function()
                    if qp.quest then Q.ShowOnMap(qp.quest) end
                end, tip = function()
                    return qp.quest and Q.CanMap(qp.quest) and Tr["Open the world map at it."]
                        or Tr["Neither the game nor Questie knows where it is."]
                end },
                { key = "waypoint", label = Tr["Pin"], tipTitle = Tr["Waypoint"], glyph = "waypoint", group = "do",
                    click = function()
                    if qp.quest then WP.Toggle(qp.quest) end
                end, tip = function()
                    return qp.quest and WP.Is(qp.quest.id) and Tr["Clear the waypoint."]
                        or Tr["Set the waypoint to it."]
                end },
                { key = "abandon", label = Tr["Abandon"], glyph = "close", group = "abandon", color = RED,
                    click = Abandon,
                    tip = function()
                        return armed and Tr["Click again to abandon it."] or Tr["Abandon it. It asks once more first."]
                    end },
            } })
            band:SetPoint("LEFT", 4, 0)
            band:SetPoint("RIGHT", -GRIP_ROOM, 0)
            qp.band, qp.child, qp.scroll, qp.facts = band, child, scroll, facts
            -- the waypoint: the band's pin and the facts' tile; the distance kept up
            WP.OnChange(function() qp.Refresh() end)
            WP.OnTick(function()
                local q = qp.quest
                if wayTile and wayTile:IsShown() and q and W.window:IsShown() then
                    wayTile.value:SetText(WP.Distance(q.id))
                end
            end)
        end,
        Refresh = function() qp.Refresh() end,
    }
    W.Page(page)
    W.Build()
    qp.window = W
    return W
end

-- Over whatever it is opened from (2026-11-22): the quest log and the other
-- windows (MEDIUM), and the world map, whose strata is the game's to set
-- (its border HIGH): DIALOG, or the strata above the map's while it shows.
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local RANK = {}
for i, s in ipairs(STRATA) do RANK[s] = i end
local LEAST, MOST = RANK.DIALOG, RANK.FULLSCREEN_DIALOG
local function Raise(window)
    if not window then return end
    local rank = LEAST
    local map = WorldMapFrame
    if map and map:IsShown() then
        rank = math.max(rank, math.min(MOST, (RANK[map:GetFrameStrata()] or 0) + 1))
    end
    if window:GetFrameStrata() ~= STRATA[rank] then window:SetFrameStrata(STRATA[rank]) end
    window:Raise()
end
qp.Raise = Raise

function qp.Open(id)
    local w = Window()
    if current ~= id then
        offset = 0
        armed = nil
    end
    current = id
    if not w.Current() then w.Select(page) end
    w.SetShown(true)
    Raise(w.window)
    qp.Refresh()
    if ns.questLog then ns.questLog.Refresh() end
end

-- the same quest again closes it
function qp.Toggle(id)
    if qp.Current() == id then qp.Close() else qp.Open(id) end
end

function qp.Close()
    armed = nil
    if W then W.SetShown(false) ns.QuestHover(W.window, nil) end
    current = nil
    if ns.questLog and ns.questLog.IsShown() then ns.questLog.Refresh() end
end

-- a chain's quest's title come in: drawn again
ns.On("QUEST_DATA_LOAD_RESULT", function()
    if qp.Current() then qp.Refresh() end
end)
