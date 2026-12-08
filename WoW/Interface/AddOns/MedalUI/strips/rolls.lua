-- The Rolls window (2026-11-21; the card, the same day): the game's roll
-- frames and the log of the item rolled on, in one small box.
--
--   Supremus                                       [x]   <- the title band: the source, a boxed cross
--   [Bosses 1 v] [Elites v] [Misc v]                     <- the kinds, each with its menu of sources
--   +----+ [Supremus Blade]                              <- the card: the roll owed now
--   |icon| 489 · One-Hand · One-Handed Swords · BoP
--   +----+ ^ +13 over Felsteel Edge                      <- against what you wear there
--   [Need] [Greed] [Mog] [Pass]                          <- unavailable ones greyed, in place
--   ==============---------------             0:24       <- red in the last LATE seconds
--   (icon) [Ashtongue Signet]  You chose Greed   0:18    <- a roll chosen, still running
--   (icon)[Supremus Blade] (icon)(icon)                  <- the rail: the viewed item a pill,
--                                                           your choice on each icon's corner
--     (dice) need · 1 -------------------------          <- the log, grouped by choice
--      Alfa        ==================------  87             (the leader's or winner's bar gold)
--     choosing · 1 ----------------------------
--    |Ahrymx (you) choosing...                           <- your row: a pip in your colour
--   (c) 2 greed   1 choosing                  0:12 [^]   <- the foot: the tally; the clock; the fold
--   ----------                                           <- the linger running out
--
-- It pops up as a roll starts (in place of the game's frames, unless the
-- Roll window option is off). The card holds the first roll owed, or the
-- chip clicked; a choice turns it into a stamp until the game ends the
-- roll. It stays until closed; with "Close when decided" ticked
-- (rollsAutoClose, 2026-11-28: off by default), once every roll is chosen
-- and the item decided, a box that popped up by itself closes after
-- rollsCloseAfter seconds. The Loot tab's die (loot.lua)
-- shows and hides it by hand; shown so, it stays. Dragged anywhere, its
-- place kept in rollsPlace. No secure frame: in combat too.
local _, ns = ...
local Tr = ns.L

local LH = C_LootHistory
-- The game's roll API, read through here so the simulation (rolls_sim.lua)
-- can stand in for it without touching a global: the item of a roll, its
-- link and time left (ms), a choice made, the history's bosses and drops.
local GAME = {
    history = LH and LH.GetSortedDropsForEncounter and LH.GetInfoForEncounter and true or false,
    Info = function(id) if GetLootRollItemInfo then return GetLootRollItemInfo(id) end end,
    Link = function(id) return GetLootRollItemLink and GetLootRollItemLink(id) end,
    Left = function(id) return GetLootRollTimeLeft and GetLootRollTimeLeft(id) or 0 end,
    Roll = function(id, kind) RollOnLoot(id, kind) end,
    Encounters = function() return LH and LH.GetAllEncounterInfos and LH.GetAllEncounterInfos() or {} end,
    Drops = function(encounter) return LH.GetSortedDropsForEncounter(encounter) end,
}
local api = GAME
local WIDTH, PAD = 270, 6
-- (2026-11-28, look C "Scoreboard") a pane under the head that
-- holds the card and the stamps; tile buttons, glyph over word; a thick
-- timer with its clock inside; the log grouped by choice under headings,
-- each roll a bar out of 100 (who leads or won reads off the bars)
local TOP, ICON, BUTTON, BAR = 22, 40, 34, 12   -- the title band, the card's icon, a choice, the time bar
local TAB, XW, CHIP, STAMP = 20, 8, 24, 32                -- an item's tab (its icon), its cross; a chosen roll's stamp
local SEG_H, TITLE_H = 22, 24                   -- the kinds' buttons; the title band over them
local HEAD, ROW, GROUP = 18, 19, 16             -- the log's head, a member's row, a choice's heading
local INDENT, ROLL_W, WHO_W, BAR_H = 12, 22, 88, 7  -- a row: its name's column, its roll bar's height
local CARD = 9 + ICON + 8 + BUTTON + 8 + BAR + 9  -- the card: its item, its buttons, its time row
-- (2026-11-28, rail look B "Named pill") the item rail: rows of tiles that
-- wrap when full (its chevrons removed the same day); the viewed item opens into a pill
-- with its name; each item wears your choice as a disc on its corner
local NAV, PILL_MAX, BADGE = 16, 112, 13       -- the fold's square; a pill's widest; a corner disc
-- (2026-12-05, the user's pick B of /workspace/rolls-rail-sheet.png: "two
-- rows max before a chevron appears ... times underneath") each tile its
-- time under it; two rows, the rest behind a "+N" tile that opens them
local AGE_H, RAIL_ROWS, MORE_W = 11, 2, 36      -- the time's line; rows while folded; the "+N" tile's width
local railOpen = false                          -- the rail opened past its two rows (for the session)
local CROWN = "Interface\\GroupFrame\\UI-Group-LeaderIcon"
-- the pane under the lit boss tab; a tab's and the pane's edges
local PANE, PANE_EDGE = ns.Themed({ 0.137, 0.110, 0.071 }), ns.Themed({ 0.357, 0.290, 0.173 })
local TAB_FILL, TAB_EDGE = { 0.078, 0.067, 0.047 }, { 0.180, 0.150, 0.102 }
local WELL = { 0.051, 0.039, 0.024 }            -- a bar's empty track
local PLAIN_BAR = { 0.420, 0.353, 0.227 }       -- a roll's bar; the leader's is gold
local LIGHT = { 1, 0.95, 0.80 }                 -- the clock inside the timer
local MAX_ROWS = 10                             -- members listed while a card is up; the rest counted
local LATE = 10                                 -- seconds left when the time turns red
-- seconds the box stays once all is decided, when it closes by itself
local function Linger() return math.max(1, tonumber(ns.db.rollsCloseAfter) or 8) end
local WAIT, PASS = 4, 5                         -- Enum.EncounterLootDropRollState: not chosen, passed
local ORDER = { [0] = 1, 2, 3, 4, 5, 6 }        -- need first, pass last
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local GOLD_B = ns.gold.bright
-- a button pressed and pointed at: the settings window's chosen and hover fills
local FILL_DOWN, FILL_HOT = ns.Themed({ 0.204, 0.165, 0.086 }), ns.Themed({ 0.271, 0.220, 0.114 })
local DIM = { 0.70, 0.66, 0.55 }
local OFF = { 0.42, 0.39, 0.33 }
local RED = { 0.784, 0.267, 0.227 }
local GREEN = { 0.420, 0.780, 0.361 }
local DICE = "Interface\\Buttons\\UI-GroupLoot-Dice-Up"
local COIN = "Interface\\Buttons\\UI-GroupLoot-Coin-Up"
local MOG = "Interface\\Minimap\\Tracking\\Transmogrifier"
local NOPE = "Interface\\Buttons\\UI-GroupLoot-Pass-Up"
-- RollOnLoot's types, in the order their buttons stand: GetLootRollItemInfo's
-- index of may-I (can) and of why-not (why); always: a button even when the
-- game refuses it, greyed (transmog and disenchant stand only when offered)
local CHOICES = {
    { type = 1, can = 6, why = 9, always = true, tex = DICE, word = "Need" },
    { type = 4, can = 13, atlas = "lootroll-toast-icon-transmog-up", tex = MOG, word = "Mog" },
    { type = 2, can = 7, why = 10, always = true, tex = COIN, word = "Greed" },
    { type = 3, can = 8, why = 11, tex = "Interface\\Buttons\\UI-GroupLoot-DE-Up", word = "Shard" },
    { type = 0, always = true, tex = NOPE, word = "Pass" },
}
-- the tally's order and glyphs, by roll state; WAIT has none (an ellipsis)
local TALLY = { { 0, DICE }, { 1, DICE }, { 2, MOG }, { 3, COIN }, { WAIT }, { PASS, NOPE } }
-- where an item goes: the inventory slots to compare with, the first worn
-- one; pair: the lower of the two, an empty one passed over (fill: an empty
-- one is an empty slot to fill)
local EQUIP = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 },
    INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_FINGER = { 11, 12, pair = true, fill = true }, INVTYPE_TRINKET = { 13, 14, pair = true, fill = true },
    INVTYPE_WEAPON = { 16, 17, pair = true }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
    INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18, 16 }, INVTYPE_RANGEDRIGHT = { 18, 16 }, INVTYPE_THROWN = { 18 },
    INVTYPE_RELIC = { 18 },
}
local ARMOR, WEAPON = 4, 2                      -- item classes; armour subclasses 1-4: cloth to plate

-- the head's helpers, in one table (the file is near Lua's 200 locals);
-- H.bossSeen: "#id" or name -> true; H.mobKind: name -> "boss"/"elite"/"misc"
local H = { bossSeen = {}, mobKind = {} }
local frame, top, card, logHead, empty, more, foot, linger, pane
local tabs, stamps, rows, sources, heads = {}, {}, {}, {}, {}
local owed = {}                                 -- the rolls not yet chosen (Owe)
local chosen = {}                               -- the rolls chosen, still running: { roll, kind }
local pick                                      -- the roll id a tab brought to the card
local view                                      -- the item a tab brought to the log: { key } or { link }
local source                                    -- the boss a title tab brought up: its encounter id
local cleared = {}                              -- decided bosses cleared from the title, by encounter id;
                                                -- decided drops cleared from the tabs, by Key ("id:key")
local icons = {}                                -- an item's icon by its link, kept from its roll
local latest                                    -- the drop last updated: encounter id, lootListKey
local byHand, decidedAt = false, nil

local function Secret(v) return ns.IsSecret(v) end

-- The window's texts at the Text size option's share of their own size
-- (each one's own kept as it was made), and the window at its Scale: its
-- 100% is BASE of the window as drawn (2026-11-21: 15% larger by default).
local BASE = 1.15
local texts = {}                -- font string -> its size at 100%
local function TextSize() return tonumber(ns.db.rollsTextSize) or 1.15 end
local function Sized(fs, size)
    texts[fs] = size
    local path, _, flags = fs:GetFont()
    fs:SetFont(path, size * TextSize(), flags or "")
    return fs
end
local function Text(parent, size) return Sized(ns.Text(parent, size), size) end
-- names and words read in Forum where the locale has it (character/list.lua's Face)
local function Face() return ns.faceChoosable and ns.FACES and ns.FACES.forum or ns.font end
local function Forum(parent, size)
    local fs = ns.Text(parent, size)
    local _, _, flags = fs:GetFont()
    fs:SetFont(Face(), size, flags or "")
    return Sized(fs, size)
end
local function Plain(parent, size) return Sized(ns.PlainText(parent, size), size) end
local function Resize()
    for fs, size in pairs(texts) do Sized(fs, size) end
end
local function WindowScale() return (tonumber(ns.db.rollsScale) or 1) * BASE end
local function Loot() return ns.loot or {} end

-- a choice in words (loot.lua's HOW names them in English)
local function Word(state)
    if state == 0 then return Tr["need"] elseif state == 1 then return Tr["off-spec"]
    elseif state == 2 then return Tr["transmog"] end
    return Tr["greed"]
end

local function Button(word)
    if word == "Need" then return Tr["Need"] elseif word == "Greed" then return Tr["Greed"]
    elseif word == "Mog" then return Tr["Mog"] elseif word == "Shard" then return Tr["Shard"] end
    return Tr["Pass"]
end

local function KindWord(kind)
    for _, c in ipairs(CHOICES) do if c.type == kind then return Button(c.word) end end
    return ""
end

local function Glyph(tex, size) return string.format("|T%s:%d:%d|t", tex, size, size) end
local function Paint(t, c) t:SetTextColor(c[1], c[2], c[3]) end
local function Fill(t, c, a) t:SetColorTexture(c[1], c[2], c[3], a or 1) end
-- a left-to-right gradient, flat where the client has none
local function Fade(t, a, b)
    if t.SetGradient and CreateColor then
        t:SetColorTexture(1, 1, 1, 1)
        t:SetGradient("HORIZONTAL", CreateColor(a[1], a[2], a[3], 1), CreateColor(b[1], b[2], b[3], 1))
    else
        Fill(t, b)
    end
end

local function Clock(left)
    left = math.max(0, math.ceil(left))
    return string.format("%d:%02d", math.floor(left / 60), left % 60)
end

-- ------------------------------------------------------------- the log
-- The roll timer: the drop's, else its boss's. Its unit is not documented:
-- a value over 600 is milliseconds (no roll lasts ten minutes).
local function Left(d, info)
    local start, length = d.startTime, d.duration
    if start == nil or length == nil then start, length = info and info.startTime, info and info.duration end
    if start == nil or length == nil or Secret(start) or Secret(length) then return nil end
    local now = GetTime()
    if length > 600 then now = now * 1000 end
    local left = start + length - now
    if length > 600 then left = left / 1000 end
    if left < 0 then return nil end
    return left
end

local function Rolling(d)
    if Secret(d.winner) or Secret(d.allPassed) then return false end
    return d.winner == nil and not d.allPassed
end

-- the leader (or winner) first, then by choice (a need beats any greed,
-- whatever the numbers), then the highest roll; nothing secret is
-- compared: a secret roll ranks as no roll, a secret choice after every
-- choice, a secret name or win as not the leader
local function Rank(r, d)
    local lead = 0
    if not Secret(r.isWinner) and r.isWinner then lead = 2 end
    local w = d.winner
    if w == nil then w = d.currentLeader end
    if lead == 0 and w ~= nil and not Secret(w) and not Secret(r.playerName) and not Secret(w.playerName)
        and w.playerName ~= nil and w.playerName == r.playerName then
        lead = 1
    end
    local roll = r.roll
    if roll == nil or Secret(roll) then roll = -1 end
    local order = 9
    if not Secret(r.state) then order = ORDER[r.state] or 7 end
    return lead, roll, order
end

local function Members(d)
    local list = {}
    for i, r in ipairs(d.rollInfos or {}) do
        local lead, roll, order = Rank(r, d)
        table.insert(list, { info = r, lead = lead, roll = roll, order = order, i = i })
    end
    table.sort(list, function(a, b)
        if a.lead ~= b.lead then return a.lead > b.lead end
        if a.order ~= b.order then return a.order < b.order end
        if a.roll ~= b.roll then return a.roll > b.roll end
        return a.i < b.i
    end)
    return list
end

-- the members by choice; a secret choice is counted apart, as unknown
local function Counts(d)
    local n, unknown = {}, 0
    for _, r in ipairs(d.rollInfos or {}) do
        if Secret(r.state) then unknown = unknown + 1
        elseif r.state ~= nil then n[r.state] = (n[r.state] or 0) + 1 end
    end
    return n, unknown
end

-- a choice's name in the tally and over its group: choosing, passed, or the roll
local function GroupWord(state)
    if state == WAIT then return Tr["choosing"] elseif state == PASS then return Tr["pass"] end
    return Word(state)
end

-- the tally spelled out: glyph, count, word (2026-11-28: "…1" read as
-- nothing); short: a glyph's word left out, choosing and hidden still said
local function Tally(d, short)
    local n, unknown = Counts(d)
    local out = {}
    for _, t in ipairs(TALLY) do
        local k = n[t[1]] or 0
        if k > 0 then
            local glyph = t[2] and (Glyph(t[2], 11) .. " ") or ""
            local word = (short and t[2]) and "" or (" " .. GroupWord(t[1]))
            table.insert(out, glyph .. "|cffe6dcc6" .. k .. "|r" .. word)
        end
    end
    if unknown > 0 then table.insert(out, "|cffe6dcc6" .. unknown .. "|r " .. Tr["hidden"]) end
    return table.concat(out, short and "  " or "   ")
end

-- The history's bosses, newest first: every one with a drop still rolling,
-- then decided ones not cleared. The second list marks the decided.
local function Encounters()
    local infos = {}
    for _, info in ipairs(api.Encounters() or {}) do
        table.insert(infos, info)
    end
    table.sort(infos, function(a, b) return (a.startTime or 0) > (b.startTime or 0) end)
    local list, decided, kept = {}, {}, {}
    for _, info in ipairs(infos) do
        local live = false
        for _, d in ipairs(api.Drops(info.encounterID) or {}) do
            if Rolling(d) then live = true; break end
        end
        if live then
            table.insert(list, info)
        elseif not cleared[tostring(info.encounterID)] then
            table.insert(kept, info)
        end
    end
    for _, info in ipairs(kept) do
        table.insert(list, info)
        decided[info] = true
    end
    return list, decided
end

-- the history's drop of an item, still rolling, and its boss
local function DropFor(link)
    if not api.history or not link or Secret(link) then return nil end
    for _, info in ipairs(Encounters()) do
        for _, d in ipairs(api.Drops(info.encounterID) or {}) do
            if d.itemHyperlink == link and Rolling(d) then return d, info end
        end
    end
end

-- a drop's own name: its boss and its place in the boss's loot
local function Key(info, d)
    local k = d.lootListKey
    if k == nil or Secret(k) then k = d.itemHyperlink end
    if k == nil or Secret(k) then return nil end
    return tostring(info.encounterID) .. ":" .. tostring(k)
end

-- The item tabs of one boss (src: its encounter id), in order: the rolls
-- owed (the card's choices), the rolls chosen and still running, then the
-- boss's other drops. A roll's own drop (by its link, while rolling) is its
-- tab, not another; a roll whose boss the history lacks shows under any.
local function Items(src)
    local list, mine = {}, {}
    local function Mine(r, chose)
        local _, inf = DropFor(r.link)
        if inf and inf.encounterID ~= src then return end
        table.insert(list, { roll = r, link = r.link, chosen = chose })
        if r.link and not Secret(r.link) then mine[r.link] = (mine[r.link] or 0) + 1 end
    end
    for _, r in ipairs(owed) do Mine(r) end
    for _, c in ipairs(chosen) do Mine(c.roll, true) end
    if not api.history or src == nil then return list end
    for _, info in ipairs(Encounters()) do
        if info.encounterID == src then
            for _, d in ipairs(api.Drops(info.encounterID) or {}) do
                local link, rolling = d.itemHyperlink, Rolling(d)
                if rolling and link and not Secret(link) and (mine[link] or 0) > 0 then
                    mine[link] = mine[link] - 1
                -- (2026-11-22) not a decided drop right-clicked away
                elseif rolling or not cleared[Key(info, d) or ""] then
                    table.insert(list, { drop = d, info = info, key = Key(info, d), link = link,
                        done = not rolling })
                end
            end
        end
    end
    return list
end

-- the roll on the card: the one a chip brought forward, else the first owed
local function Current()
    if pick then
        for _, r in ipairs(owed) do if r.id == pick then return r end end
        pick = nil
    end
    return owed[1]
end

-- The item the log follows: the card's, as the history has it (else the
-- newest roll chosen); else a drop still rolling (the one last updated
-- first, then the newest boss's); else the drop last updated; else the
-- newest boss's last drop.
local function Logged()
    if not api.history then return nil end
    if view then
        if view.key then
            for _, info in ipairs(Encounters()) do
                for _, d in ipairs(api.Drops(info.encounterID) or {}) do
                    if Key(info, d) == view.key then return d, info end
                end
            end
        else
            local d, info = DropFor(view.link)
            if d then return d, info end
        end
        view = nil
    end
    local want = Current() or (chosen[#chosen] and chosen[#chosen].roll)
    want = want and want.link
    local list = Encounters()
    if source then
        local only
        for _, info in ipairs(list) do if info.encounterID == source then only = info end end
        if only then list = { only } end
    end
    local updated, live, last
    for n, info in ipairs(list) do
        for _, d in ipairs(api.Drops(info.encounterID) or {}) do
            local link, rolling = d.itemHyperlink, Rolling(d)
            if want and link == want and not Secret(link) and rolling then return d, info end
            -- (2026-11-22) a decided drop cleared from the tabs is not followed
            if rolling or not cleared[Key(info, d) or ""] then
                local isLatest = latest and latest[1] == info.encounterID and latest[2] == d.lootListKey
                if isLatest then updated = { d, info } end
                if rolling and (isLatest or not live) then live = { d, info } end
                if n == 1 then last = { d, info } end
            end
        end
    end
    local found = live or updated or last
    if found then return found[1], found[2] end
end

-- ------------------------------------------------------------ the item
local function Instant(link)
    local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
    if f and link and not Secret(link) then return f(link) end
end

local function Level(link)
    local f = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
    local lv = f and link and not Secret(link) and f(link)
    if lv and lv > 0 then return lv end
end

-- "489 · One-Hand · One-Handed Swords · BoP": its level, where it goes,
-- what it is (a weapon's kind, an armour's cloth to plate; for what is not
-- worn, its kind alone, no level) and its bind
local function Meta(r)
    local parts = {}
    local _, kind, sub, equip, _, class, subclass = Instant(r.link)
    local slot = equip and equip ~= "" and _G[equip]
    if slot == "" then slot = nil end
    local lv = slot and Level(r.link)
    if lv then table.insert(parts, tostring(lv)) end
    if slot then table.insert(parts, slot) end
    if slot and sub and sub ~= "" and sub ~= slot
        and (class == WEAPON or (class == ARMOR and subclass and subclass >= 1 and subclass <= 4)) then
        table.insert(parts, sub)
    elseif not slot and (sub or kind) then
        table.insert(parts, (sub and sub ~= "") and sub or kind)
    end
    if r.bop then table.insert(parts, Tr["BoP"]) end
    return table.concat(parts, " · "), lv, equip
end

local function WornName(slot)
    local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
    return link and link:match("%[(.-)%]") or Tr["what you wear"]
end

-- against what you wear there: "up", "same" or "down", and its words;
-- nothing for what is not worn, or whose level is not known yet
local function Upgrade(lv, equip)
    local slots = equip and EQUIP[equip]
    if not slots or not lv or not ns.WornItemLevel then return nil end
    local worn, at
    for _, slot in ipairs(slots) do
        local w = ns.WornItemLevel(slot)
        if w == nil and slots.fill then return "up", Tr["Fills an empty slot"] end
        if w ~= nil and (worn == nil or w < worn) then worn, at = w, slot end
        if worn ~= nil and not slots.pair then break end
    end
    if worn == nil then return "up", Tr["Fills an empty slot"] end
    local diff = lv - worn
    if diff > 0 then return "up", string.format(Tr["+%d over %s"], diff, WornName(at))
    elseif diff < 0 then return "down", string.format(Tr["-%d under %s"], -diff, WornName(at)) end
    return "same", string.format(Tr["Same as %s"], WornName(at))
end

-- why the game refuses a choice: its own sentence, by the reason's number
local function Reason(r, c)
    local n = c.why and r.why[c.type]
    local text = n ~= nil and not Secret(n) and _G["LOOT_ROLL_INELIGIBLE_REASON" .. tostring(n)]
    return text or Tr["The game does not offer this choice on this item."]
end

-- ----------------------------------------------------------------- parts
local function ClassColor(class)
    if class == nil or Secret(class) then return nil end
    return RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
end

local function Short(name)
    if name ~= nil and not Secret(name) and Loot().Short then return Loot().Short(name) end
    return name
end

local function Edge(t, link, quality)
    local L = Loot()
    local q = quality or (link and not Secret(link) and L.Quality and L.Quality(link)) or 1
    if L.QualityColor then t:SetColorTexture(L.QualityColor(q)) end
end

-- (2026-11-28) a tooltip of the window's stands outside it, never over
-- it: beside the window on the side towards the screen's middle, its top
-- level with the owner's (ns.window.Beside places it). On the left it
-- stands past the sources' menu when that is open (the menu hangs off the
-- window's left); the menu's own always stand at the menu's left. Not
-- marked with ns.window.Mark: a mark stands beside one frame only.
local function Outside(owner)
    local m = _G.MedalUIRollsSources
    local inMenu, p = false, owner
    while m and p and not inMenu do inMenu = p == m; p = p:GetParent() end
    local l, r, w = frame:GetLeft(), frame:GetRight(), UIParent:GetWidth()
    local left = inMenu or (l and r and w and w > 0
        and (l + r) / 2 * frame:GetEffectiveScale() > w * UIParent:GetEffectiveScale() / 2)
    local box = left and m and m:IsShown() and m or frame
    ns.window.Beside(box, owner, left and 1 or -1)  -- its side: the half the box is in
end

local function Tip(owner, link)
    if not link or Secret(link) then return end
    Outside(owner)
    GameTooltip:SetHyperlink(link)
    GameTooltip:Show()
    return true
end

-- an item's icon in its quality's edge
local function MakeIcon(parent, size)
    local edge = parent:CreateTexture(nil, "ARTWORK", nil, 1)
    edge:SetSize(size, size)
    local icon = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    icon:SetSize(size - 2, size - 2)
    icon:SetPoint("CENTER", edge)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return edge, icon
end

local function SetIcon(edge, icon, r)
    Edge(edge, r.link, r.quality)
    if r.icon then icon:SetTexture(r.icon) else icon:SetColorTexture(0.071, 0.067, 0.063, 1) end
end

-- a roll's seconds left, and its share of the whole
local function TimeLeft(r)
    local left = api.Left(r.id) or 0
    return left / 1000, r.total and r.total > 0 and math.max(0, math.min(1, left / r.total)) or 0
end

-- a time bar's fill and colour, red in the last LATE seconds; its clock,
-- inside the card's bar: light on the gold, red once late (the bar is short
-- by then, so the clock sits on the dark track)
local function SetBar(bar, width, r, sec)
    local left, share = TimeLeft(r)
    bar:SetWidth(math.max(0.01, width * share))
    -- the card's bar is a gradient, repainted as one even when red: a
    -- flat fill keeps the gradient's tint over it
    if sec then
        if left <= LATE then Fade(bar, RED, RED) else Fade(bar, GOLD_D, GOLD) end
    else
        Fill(bar, left <= LATE and RED or GOLD, 0.9)
    end
    if sec then
        sec:SetText(Clock(left))
        Paint(sec, left <= LATE and RED or LIGHT)
    end
end

-- a choice: its glyph and word, its edge lit on hover; greyed and still
-- in place when the game refuses it, its tooltip saying why. (2026-12-08,
-- the user: "two taps to select a roll type (one tap selects, second
-- confirms)") the one tapped once is armed (card.armed, for card.armedRoll):
-- gold, its word "Confirm" until a second tap rolls it
local function Look(b, hot, down)
    local on = b:IsEnabled()
    local armed = on and card and card.armed == b and card.armedRoll == card.roll
    Fill(b.edge, not on and { 0.15, 0.13, 0.11 } or (hot or armed) and GOLD or PANE_EDGE)
    Fill(b.fill, not on and { 0.071, 0.063, 0.051 } or down and FILL_DOWN
        or (hot or armed) and FILL_HOT or { 0.090, 0.075, 0.051 })
    b.word:SetText(armed and Tr["Confirm"] or Button(b.choice.word))
    Paint(b.word, armed and GOLD or on and ns.colors.text or OFF)
    b.glyph:SetDesaturated(not on)
    b.glyph:SetAlpha(on and 1 or 0.45)
end

local function ChoiceButton(parent, c)
    local b = CreateFrame("Button", nil, parent)
    b:SetHeight(BUTTON)
    b.choice = c
    b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.edge:SetAllPoints()
    b.fill = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    b.fill:SetPoint("TOPLEFT", 1, -1)
    b.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    -- a tile: the glyph over the word
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetSize(16, 16)
    local atlas = c.atlas and b.glyph.SetAtlas and C_Texture and C_Texture.GetAtlasInfo
    if atlas and C_Texture.GetAtlasInfo(c.atlas) then b.glyph:SetAtlas(c.atlas) else b.glyph:SetTexture(c.tex) end
    b.glyph:SetPoint("TOP", 0, -4)
    b.word = Text(b, 10)
    b.word:SetText(Button(c.word))
    b.word:SetPoint("BOTTOM", 0, 4)
    b:SetScript("OnClick", function(self)
        local r = card.roll
        if card.armed == self and card.armedRoll == r then
            card.armed, card.armedRoll = nil, nil
            ns.rolls.Choose(r, self.choice.type)
            return
        end
        local was = card.armed
        card.armed, card.armedRoll = self, r
        if was and was ~= self then Look(was) end
        if self:IsMouseOver() then self:GetScript("OnEnter")(self) else Look(self) end
    end)
    b:SetScript("OnEnter", function(self)
        Look(self, true)
        Outside(self)
        GameTooltip:SetText(Button(self.choice.word))
        if not self:IsEnabled() and card.roll then
            GameTooltip:AddLine(Reason(card.roll, self.choice), RED[1], RED[2], RED[3], true)
        elseif card.armed == self and card.armedRoll == card.roll then
            GameTooltip:AddLine(Tr["Click again to confirm."], GOLD[1], GOLD[2], GOLD[3], true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) Look(self); GameTooltip:Hide() end)
    b:SetScript("OnMouseDown", function(self) if self:IsEnabled() then Look(self, true, true) end end)
    b:SetScript("OnMouseUp", function(self) Look(self, self:IsMouseOver()) end)
    if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
    return b
end

-- the card: the roll owed now, its item at length, its choices, its time
local function MakeCard()
    local c = CreateFrame("Frame", nil, frame)
    c:SetSize(WIDTH - 2, CARD)
    c.edge, c.icon = MakeIcon(c, ICON)
    c.edge:SetPoint("TOPLEFT", PAD + 3, -9)
    c.hit = CreateFrame("Frame", nil, c)
    c.hit:SetAllPoints(c.edge)
    c.hit:EnableMouse(true)
    c.hit:SetScript("OnEnter", function(self) Tip(self, c.roll and c.roll.link) end)
    -- (2026-11-22) Shift links it, Ctrl tries it on
    c.hit:SetScript("OnMouseUp", function(_, button) ns.ItemClick(c.roll and c.roll.link, button) end)
    c.hit:SetScript("OnLeave", function() GameTooltip:Hide() end)
    c.link = Plain(c, 13)
    c.link:SetPoint("TOPLEFT", c.edge, "TOPRIGHT", 9, 0)
    c.link:SetPoint("RIGHT", -PAD - 3, 0)
    c.link:SetJustifyH("LEFT")
    c.link:SetWordWrap(false)
    c.meta = Forum(c, 10)
    c.meta:SetPoint("TOPLEFT", c.link, "BOTTOMLEFT", 0, -3)
    c.meta:SetPoint("RIGHT", -PAD, 0)
    c.meta:SetJustifyH("LEFT")
    c.meta:SetWordWrap(false)
    Paint(c.meta, DIM)
    c.arrow = c:CreateTexture(nil, "ARTWORK")
    c.arrow:SetSize(9, 9)
    c.arrow:SetPoint("TOPLEFT", c.meta, "BOTTOMLEFT", 0, -3)
    c.up = Forum(c, 10)
    c.up:SetJustifyH("LEFT")
    c.up:SetWordWrap(false)
    c.buttons = {}
    for n, choice in ipairs(CHOICES) do c.buttons[n] = ChoiceButton(c, choice) end
    -- the timer: a thick well, the clock inside its right end
    c.track = c:CreateTexture(nil, "ARTWORK")
    c.track:SetPoint("BOTTOMLEFT", PAD + 3, 9)
    c.track:SetPoint("BOTTOMRIGHT", -PAD - 3, 9)
    c.track:SetHeight(BAR)
    Fill(c.track, WELL)
    c.bar = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.bar:SetPoint("BOTTOMLEFT", c.track)
    c.bar:SetHeight(BAR)
    c.sec = Forum(c, 10)
    c.sec:SetPoint("RIGHT", c.track, "RIGHT", -5, 0)
    c.sec:SetJustifyH("RIGHT")
    return c
end

local BAR_W = WIDTH - 2 - 2 * PAD - 6

local function FillCard(r)
    if card.armedRoll ~= r then card.armed, card.armedRoll = nil, nil end
    card.roll = r
    SetIcon(card.edge, card.icon, r)
    card.link:SetText(r.link or r.name or "")
    local meta, lv, equip = Meta(r)
    card.meta:SetText(meta)
    local way, words = Upgrade(lv, equip)
    card.way = way
    card.up:SetText(words or "")
    card.arrow:SetShown(way == "up" or way == "down")
    local tint = way == "up" and GREEN or way == "down" and RED or DIM
    if way == "up" or way == "down" then
        card.arrow:SetTexture(ns.media .. "strips\\chevron-" .. way)
        card.arrow:SetVertexColor(tint[1], tint[2], tint[3])
    end
    Paint(card.up, tint)
    card.up:ClearAllPoints()
    if card.arrow:IsShown() then card.up:SetPoint("LEFT", card.arrow, "RIGHT", 2, 0)
    else card.up:SetPoint("LEFT", card.arrow, "LEFT", 0, 0) end
    card.up:SetPoint("RIGHT", card, "RIGHT", -PAD, 0)
    -- the choices standing share the row evenly
    local stand = {}
    for n, c in ipairs(CHOICES) do
        local can = c.can == nil or r.can[c.type]
        local b = card.buttons[n]
        b:SetShown((can or c.always) and true or false)
        if b:IsShown() then
            b:SetEnabled(can and true or false)
            Look(b)
            table.insert(stand, b)
        end
    end
    local w = (WIDTH - 2 - 2 * PAD - 6 - 4 * (#stand - 1)) / #stand
    for i, b in ipairs(stand) do
        b:ClearAllPoints()
        b:SetWidth(w)
        b:SetPoint("TOPLEFT", PAD + 3 + (i - 1) * (w + 4), -(9 + ICON + 8))
    end
    SetBar(card.bar, BAR_W, r, card.sec)
end

-- A tab: an item, its icon in its quality's edge, lit while its rolls
-- are listed. A roll owed: a click puts it on the card (its rolls listed
-- with it), its time under it. Any other: a click lists its rolls; a
-- decided one has a cross beside it that clears it from the tabs.
local function Tab(i)
    if tabs[i] then return tabs[i] end
    local c = CreateFrame("Button", nil, frame)
    c:SetSize(TAB, TAB + 3)
    c:SetFrameLevel(logHead:GetFrameLevel() + 2)
    -- the pill, while viewed: a gold edge round the icon and the name
    c.pedge = c:CreateTexture(nil, "BACKGROUND", nil, 2)
    c.pedge:SetPoint("TOPLEFT", 0, 3)
    c.pedge:SetPoint("BOTTOMRIGHT")
    Fill(c.pedge, GOLD)
    c.pfill = c:CreateTexture(nil, "BACKGROUND", nil, 3)
    c.pfill:SetPoint("TOPLEFT", c.pedge, 1, -1)
    c.pfill:SetPoint("BOTTOMRIGHT", c.pedge, -1, 1)
    Fill(c.pfill, FILL_DOWN)
    c.edge, c.icon = MakeIcon(c, TAB)
    c.name = Forum(c, 11)
    c.name:SetPoint("LEFT", c.edge, "RIGHT", 5, 0)
    c.name:SetJustifyH("LEFT")
    c.name:SetWordWrap(false)
    c.track = c:CreateTexture(nil, "ARTWORK")
    c.track:SetPoint("TOPLEFT", c.edge, "BOTTOMLEFT", 0, -1)
    c.track:SetWidth(TAB)
    c.track:SetHeight(2)
    c.track:SetColorTexture(0, 0, 0, 1)
    c.bar = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.bar:SetPoint("TOPLEFT", c.track)
    c.bar:SetHeight(2)
    -- its time under it: how long ago it dropped, or a roll's time left
    c.age = Plain(c, 9)
    c.age:SetPoint("TOP", c.edge, "BOTTOM", 0, -4)
    c.age:SetJustifyH("CENTER")
    -- your choice: a glyph in a dark disc on the icon's top-left corner
    -- (a crown on gold once the item is yours)
    c.bring = c:CreateTexture(nil, "OVERLAY", nil, 1)
    c.bring:SetSize(BADGE + 2, BADGE + 2)
    c.bring:SetPoint("CENTER", c.edge, "TOPLEFT", 1, -1)
    c.bring:SetTexture(ns.media .. "strips\\round")
    c.bdisc = c:CreateTexture(nil, "OVERLAY", nil, 2)
    c.bdisc:SetSize(BADGE, BADGE)
    c.bdisc:SetPoint("CENTER", c.bring)
    c.bdisc:SetTexture(ns.media .. "strips\\round")
    c.bglyph = c:CreateTexture(nil, "OVERLAY", nil, 3)
    c.bglyph:SetSize(BADGE - 3, BADGE - 3)
    c.bglyph:SetPoint("CENTER", c.bring)
    c:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    c:SetScript("OnClick", function(self, button)
        local item = self.item
        if not item then return end
        if ns.ItemClick(item.link, button) then return end
        if button == "RightButton" then
            -- (2026-11-22) a decided drop cleared from the tabs; its boss
            -- too once none of its drops is left (one still rolling is
            -- never cleared, so it keeps the boss)
            if item.done and item.key then
                cleared[item.key] = true
                if view and view.key == item.key then view = nil end
                local left = false
                for _, d in ipairs(api.Drops(item.info.encounterID) or {}) do
                    if not cleared[Key(item.info, d) or ""] then left = true; break end
                end
                if not left then cleared[tostring(item.info.encounterID)] = true end
                GameTooltip:Hide()
                ns.rolls.Draw()
            end
            return
        end
        if item.roll and not item.chosen then
            pick, view = item.roll.id, nil
        elseif item.roll then
            view = { link = item.link }
        else
            view = item.key and { key = item.key } or nil
        end
        ns.rolls.Draw()
    end)
    c:SetScript("OnEnter", function(self)
        local item = self.item
        if Tip(self, item and item.link) and item.done and item.key then
            GameTooltip:AddLine(Tr["Right-click to clear it from the list."], DIM[1], DIM[2], DIM[3])
            GameTooltip:Show()
        end
    end)
    c:SetScript("OnLeave", function() GameTooltip:Hide() end)
    tabs[i] = c
    return c
end

-- the glyph of a choice by its roll state (none while choosing)
local function StateGlyph(state)
    if state == PASS then return NOPE end
    local how = Loot().HOW and Loot().HOW[state]
    return how and how[3] or (state == 2 and MOG) or nil
end

-- your choice on an item, and whether it is yours: a roll chosen, by
-- what you chose; else the drop's own record of you
local function KindGlyph(kind)
    if kind == 4 then return MOG end
    for _, ch in ipairs(CHOICES) do if ch.type == kind then return ch.tex end end
end

local function Yours(item)
    if item.chosen then
        for _, ch in ipairs(chosen) do
            if ch.roll == item.roll then return KindGlyph(ch.kind), false end
        end
    end
    local d = item.drop
    if not d and item.roll and item.chosen then d = DropFor(item.link) end
    if not d then return nil end
    for _, r in ipairs(d.rollInfos or {}) do
        if not Secret(r.isSelf) and r.isSelf == true then
            local won = not Secret(r.isWinner) and r.isWinner == true
            if Secret(r.state) or r.state == nil or r.state == WAIT then return nil, won end
            return StateGlyph(r.state), won
        end
    end
end

local function ItemName(item)
    local link = item.link
    local name = link and not Secret(link) and link:match("%[(.-)%]")
    return name or (item.roll and item.roll.name) or ""
end

-- a tab's item drawn: its icon (a roll's own, else the item's), its time,
-- your choice; lit, the pill with its name. Its width.
-- a tile's time: a roll's time left (red once late), else how long ago
-- its drop came; nothing when the game says neither
local function TabAge(c)
    local item, text, late = c.item, nil, false
    if item and item.roll then
        local left = TimeLeft(item.roll)
        if left > 0 then text, late = Clock(left), left <= LATE end
    elseif item and item.drop and not item.done then
        -- a drop still rolling (another's): its time left too (when the
        -- game gives its length; else how long ago, as a decided one's)
        local left = Left(item.drop, item.info)
        if left then text, late = Clock(left), left <= LATE else text = H.Ago(item.drop.startTime) end
    elseif item and item.drop then
        text = H.Ago(item.drop.startTime)
    end
    if text ~= c.ageText then
        c.ageText = text
        c.age:SetText(text or "")
    end
    if late ~= c.ageLate then
        c.ageLate = late
        Paint(c.age, late and RED or DIM)
    end
end

local function FillTab(c, item, lit)
    c.item = item
    if item.roll then
        SetIcon(c.edge, c.icon, item.roll)
    else
        local link = item.link
        local icon = link and not Secret(link) and icons[link]
        local id = not icon and link and not Secret(link) and tonumber(link:match("item:(%d+)"))
        if id and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(id) end
        if not icon then icon = select(5, Instant(link)) end
        SetIcon(c.edge, c.icon, { link = link, icon = icon })
    end
    c.track:SetShown(item.roll ~= nil)
    c.bar:SetShown(item.roll ~= nil)
    if item.roll then SetBar(c.bar, TAB, item.roll) end
    local glyph, won = Yours(item)
    if won then glyph = CROWN end
    c.bring:SetShown(glyph ~= nil)
    c.bdisc:SetShown(glyph ~= nil)
    c.bglyph:SetShown(glyph ~= nil)
    if glyph then
        c.bglyph:SetTexture(glyph)
        c.bring:SetVertexColor(unpack(won and GOLD_B or PANE_EDGE))
        if won then c.bdisc:SetVertexColor(0.23, 0.165, 0.03) else c.bdisc:SetVertexColor(unpack(WELL)) end
    end
    c.won = won
    c.lit = lit and true or false
    c.pedge:SetShown(c.lit)
    c.pfill:SetShown(c.lit)
    c.name:SetShown(c.lit)
    c.edge:ClearAllPoints()
    local w = TAB
    if lit then
        c.edge:SetPoint("TOPLEFT", 3, 0)
        c.name:SetText(ItemName(item))
        local L = Loot()
        local link = item.link
        local q = (item.roll and item.roll.quality)
            or (link and not Secret(link) and L.Quality and L.Quality(link)) or 1
        if L.QualityColor then c.name:SetTextColor(L.QualityColor(q)) end
        local room = PILL_MAX - 3 - TAB - 5 - 7
        local nw = math.min(room, c.name:GetStringWidth())
        c.name:SetWidth(math.max(1, nw))
        w = 3 + TAB + 5 + nw + 7
    else
        c.edge:SetPoint("TOPLEFT")
    end
    c:SetWidth(w)
    c:SetAlpha((item.done and not lit) and 0.75 or 1)
    TabAge(c)
    return w
end

-- the rail's "+N" tile, folded (the rest behind it), or its fold, opened
local railMore
local function More()
    if railMore then return railMore end
    local m = CreateFrame("Button", nil, frame)
    m:SetSize(MORE_W, TAB)
    m:SetFrameLevel(logHead:GetFrameLevel() + 2)
    m.edge = m:CreateTexture(nil, "BACKGROUND", nil, 2)
    m.edge:SetAllPoints()
    Fill(m.edge, GOLD_D)
    m.fill = m:CreateTexture(nil, "BACKGROUND", nil, 3)
    m.fill:SetPoint("TOPLEFT", 1, -1)
    m.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    Fill(m.fill, FILL_DOWN)
    m.count = Forum(m, 11)
    m.count:SetPoint("LEFT", 5, 0)
    Paint(m.count, GOLD)
    m.arrow = m:CreateTexture(nil, "ARTWORK")
    m.arrow:SetSize(9, 9)
    m.arrow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    m:SetScript("OnClick", function()
        railOpen = not railOpen
        ns.rolls.Draw()
    end)
    m:SetScript("OnEnter", function(self)
        self.edge:SetVertexColor(1, 1, 1)
        Fill(self.edge, GOLD)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(railOpen and Tr["Show two rows"] or string.format(Tr["Show all %d items"], self.total or 0))
        GameTooltip:Show()
    end)
    m:SetScript("OnLeave", function(self)
        Fill(self.edge, GOLD_D)
        GameTooltip:Hide()
    end)
    railMore = m
    return m
end
-- folded, "+N" and a chevron down; opened, a chevron up alone
local function FillMore(m, hidden, total)
    m.total = total
    m.count:SetText(hidden > 0 and ("+" .. hidden) or "")
    m.arrow:SetTexture(ns.media .. "strips\\chevron-" .. (hidden > 0 and "down" or "up"))
    m.arrow:ClearAllPoints()
    if hidden > 0 then m.arrow:SetPoint("RIGHT", -5, 0) else m.arrow:SetPoint("CENTER") end
end

-- a stamp: a roll chosen, still running: what you chose, how many are
-- still choosing, its time
local function Stamp(i)
    if stamps[i] then return stamps[i] end
    local s = CreateFrame("Frame", nil, frame)
    s:SetSize(WIDTH - 2, STAMP)
    s.edge, s.icon = MakeIcon(s, CHIP)
    s.edge:SetPoint("LEFT", PAD + 3, 0)
    s.sec = Forum(s, 11)
    s.sec:SetPoint("RIGHT", -PAD - 3, 0)
    s.link = Plain(s, 11)
    s.link:SetPoint("TOPLEFT", s.edge, "TOPRIGHT", 6, 0)
    s.link:SetPoint("RIGHT", s.sec, "LEFT", -6, 0)
    s.link:SetJustifyH("LEFT")
    s.link:SetWordWrap(false)
    s.line = Forum(s, 10)
    s.line:SetPoint("BOTTOMLEFT", s.edge, "BOTTOMRIGHT", 6, 0)
    s.line:SetPoint("RIGHT", s.sec, "LEFT", -6, 0)
    s.line:SetJustifyH("LEFT")
    s.line:SetWordWrap(false)
    Paint(s.line, DIM)
    s:EnableMouse(true)
    s:SetScript("OnEnter", function(self) Tip(self, self.roll and self.roll.link) end)
    s:SetScript("OnLeave", function() GameTooltip:Hide() end)
    stamps[i] = s
    return s
end

local function FillStamp(s, c)
    s.roll = c.roll
    SetIcon(s.edge, s.icon, c.roll)
    s.link:SetText(c.roll.link or c.roll.name or "")
    local line = string.format(Tr["You chose %s"], ns.GoldHex(GOLD_B) .. KindWord(c.kind) .. "|r")
    local d = DropFor(c.roll.link)
    local waiting = d and (Counts(d)[WAIT] or 0) or 0
    if waiting > 0 then line = line .. " · " .. string.format(Tr["waiting on %d"], waiting) end
    s.line:SetText(line)
    local left = TimeLeft(c.roll)
    s.sec:SetText(Clock(left))
    Paint(s.sec, left <= LATE and RED or GOLD)
end

-- (2026-11-28, title A/B) the window's title: a raised band across the
-- top holding the source's name and a boxed cross, a rule under it edge
-- to edge; the kinds' buttons stand under it. The top's foot is the pane's edge.
local function MakeTop()
    local t = CreateFrame("Frame", nil, frame)
    t:SetSize(WIDTH - 2, TITLE_H + 1)
    t.band = t:CreateTexture(nil, "BORDER", nil, 1)
    t.band:SetPoint("TOPLEFT")
    t.band:SetPoint("TOPRIGHT")
    t.band:SetHeight(TITLE_H)
    if t.band.SetGradient and CreateColor then
        t.band:SetColorTexture(1, 1, 1, 1)
        t.band:SetGradient("VERTICAL", CreateColor(0.114, 0.090, 0.059, 1), CreateColor(0.165, 0.133, 0.082, 1))
    else
        Fill(t.band, { 0.137, 0.110, 0.071 })
    end
    t.bandRule = t:CreateTexture(nil, "BORDER", nil, 2)
    t.bandRule:SetPoint("TOPLEFT", 0, -TITLE_H)
    t.bandRule:SetPoint("TOPRIGHT", 0, -TITLE_H)
    t.bandRule:SetHeight(1)
    Fill(t.bandRule, PANE_EDGE)
    local rule = t:CreateTexture(nil, "BORDER")
    rule:SetPoint("BOTTOMLEFT")
    rule:SetPoint("BOTTOMRIGHT")
    rule:SetHeight(1)
    Fill(rule, PANE_EDGE)
    -- the boxed cross: an edge, a dark well, the cross; gold and red under the pointer
    t.close = CreateFrame("Button", nil, t)
    t.close:SetSize(18, 18)
    t.close:SetPoint("RIGHT", t, "TOPRIGHT", -4, -TITLE_H / 2)
    t.close.edge = t.close:CreateTexture(nil, "ARTWORK", nil, 1)
    t.close.edge:SetAllPoints()
    Fill(t.close.edge, PANE_EDGE)
    t.close.well = t.close:CreateTexture(nil, "ARTWORK", nil, 2)
    t.close.well:SetPoint("TOPLEFT", 1, -1)
    t.close.well:SetPoint("BOTTOMRIGHT", -1, 1)
    Fill(t.close.well, { 0.071, 0.059, 0.043 })
    t.close.icon = t.close:CreateTexture(nil, "ARTWORK", nil, 3)
    t.close.icon:SetSize(9, 9)
    t.close.icon:SetPoint("CENTER")
    t.close.icon:SetTexture(ns.media .. "strips\\close")
    t.close.icon:SetVertexColor(DIM[1], DIM[2], DIM[3])
    t.close:SetScript("OnEnter", function(self)
        self.icon:SetVertexColor(0.9, 0.3, 0.25)
        Fill(self.edge, GOLD)
    end)
    t.close:SetScript("OnLeave", function(self)
        self.icon:SetVertexColor(DIM[1], DIM[2], DIM[3])
        Fill(self.edge, PANE_EDGE)
    end)
    t.close:SetScript("OnClick", function() ns.rolls.Close() end)
    t.title = Text(t, 12)
    t.title:SetPoint("LEFT", t, "TOPLEFT", PAD + 4, -TITLE_H / 2)
    t.title:SetPoint("RIGHT", t.close, "LEFT", -8, 0)
    t.title:SetJustifyH("LEFT")
    t.title:SetWordWrap(false)
    Paint(t.title, GOLD)
    t:EnableMouse(true)
    t:RegisterForDrag("LeftButton")
    t:SetScript("OnDragStart", function() ns.rolls.Drag() end)
    t:SetScript("OnDragStop", function() ns.rolls.Dropped() end)
    return t
end

-- (2026-11-28, head B1) the sources in three kinds, each behind a menu: a
-- row of three buttons (glyph, word, your rolls owed there, a caret) under
-- the title band (MakeTop). A button opens its kind's sources in a menu at the
-- window's left, a notch pointing at the button: each with its items, your
-- rolls owed, how long ago, a cross that clears it once decided.
--
-- A source's kind: a boss when the game ran an encounter of that id or name
-- (ENCOUNTER_START/END, BOSS_KILL) or the mob was seen as a world boss; an
-- elite when it was seen as elite (target, mouseover, nameplate); else misc.
local KINDS = {
    { key = "boss", word = Tr["Bosses"], tex = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull", size = 12 },
    { key = "elite", word = Tr["Elites"], tex = ns.media .. "strips\\achievement", size = 20 },
    { key = "misc", word = Tr["Misc"], tex = ns.media .. "strips\\side-loot", size = 20 },
}
-- (the head's helpers, H: declared at the top, the rail's times using them)

-- (2026-11-28) the window's sounds, its own files (art/sounds/gen_sounds.py):
-- an item dropping as a roll pops it up; a clock's tick each second once a
-- roll not chosen has WARN seconds left. (2026-11-29, the user's) on the
-- channel rollsSoundChannel names, Master by default. (2026-11-30, the
-- user's) each the one chosen, of MedalUI's own or another addon's
-- (sounds.lua)
H.WARN = 20
function H.Sound(which)
    ns.PlaySound(which == "drop" and "rollsOpen" or "rollsTick")
end

function H.Kind(info)
    local k = api.Kind and api.Kind(info)
    if k then return k end
    local id, name = info.encounterID, info.encounterName
    if id ~= nil and not Secret(id) and H.bossSeen["#" .. tostring(id)] then return "boss" end
    if name == nil or Secret(name) then return "misc" end
    if H.bossSeen[name] then return "boss" end
    return H.mobKind[name] or "misc"
end

-- what a unit is, kept by its name: a hostile one only; elite never falls back
function H.Note(unit)
    if not (UnitExists and UnitExists(unit)) then return end
    local hostile = UnitCanAttack and UnitCanAttack("player", unit)
    if Secret(hostile) or not hostile then return end
    local name, c = UnitName(unit), UnitClassification and UnitClassification(unit)
    if name == nil or c == nil or Secret(name) or Secret(c) then return end
    if c == "worldboss" then H.mobKind[name] = "boss"
    elseif c == "elite" or c == "rareelite" then
        if H.mobKind[name] ~= "boss" then H.mobKind[name] = "elite" end
    elseif H.mobKind[name] == nil then H.mobKind[name] = "misc" end
end

function H.Boss(_, id, name)
    if id ~= nil and not Secret(id) then H.bossSeen["#" .. tostring(id)] = true end
    if name ~= nil and not Secret(name) then H.bossSeen[name] = true end
end

-- how long ago, short: 40s, 3m, 1h, 2d. The history's start is in a unit
-- of its own: the game's clock in seconds or milliseconds, or the epoch;
-- the nearest past of the three is taken.
function H.Ago(start)
    if start == nil or Secret(start) then return nil end
    local t, best = GetTime(), nil
    for _, s in ipairs({ t - start, (t * 1000 - start) / 1000, time and (time() - start) or -1 }) do
        if s >= 0 and (best == nil or s < best) then best = s end
    end
    if best == nil then return nil end
    if best < 60 then return string.format(Tr["%ds"], math.floor(best)) end
    if best < 3600 then return string.format(Tr["%dm"], math.floor(best / 60)) end
    if best < 86400 then return string.format(Tr["%dh"], math.floor(best / 3600)) end
    return string.format(Tr["%dd"], math.floor(best / 86400))
end

-- a source's start: its newest drop's, else its own (the simulation's
-- bosses keep a start far ahead, to sort above the game's)
function H.Started(info)
    local s
    for _, d in ipairs(api.Drops(info.encounterID) or {}) do
        local t = d.startTime
        if t ~= nil and not Secret(t) and (s == nil or t > s) then s = t end
    end
    if s == nil and info.startTime ~= nil and not Secret(info.startTime) then s = info.startTime end
    return s
end

-- a gold disc with a dark number: your rolls owed
function H.Badge(parent, layer)
    local b = { }
    b.disc = parent:CreateTexture(nil, layer or "ARTWORK", nil, 5)
    b.disc:SetTexture(ns.media .. "strips\\round")
    b.disc:SetVertexColor(GOLD_B[1], GOLD_B[2], GOLD_B[3])
    b.text = ns.PlainText(parent, 9)
    b.text:SetDrawLayer("OVERLAY")
    b.text:SetPoint("CENTER", b.disc, "CENTER", 0, 0)
    b.text:SetTextColor(0.102, 0.071, 0.031)
    function b.Set(n)
        local on = n ~= nil and n > 0
        b.disc:SetShown(on)
        b.text:SetShown(on)
        if not on then b.n = nil; return 0 end
        b.n = n
        b.text:SetText(tostring(n))
        local w = math.max(BADGE + 2, math.ceil(b.text:GetStringWidth() or 0) + 7)
        b.disc:SetSize(w, BADGE + 2)
        return w
    end
    b.Set(0)
    return b
end

local cats, menu = {}, nil                      -- the three buttons; the menu (its rows: sources)
local openKind                                  -- the kind whose menu is open

-- a kind's button: fill and edge, the glyph, word, badge and caret centred
function H.Cat(i)
    if cats[i] then return cats[i] end
    local k = KINDS[i]
    local b = CreateFrame("Button", nil, top)
    b:SetHeight(SEG_H)
    b.kind = k.key
    b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 2)
    b.edge:SetAllPoints()
    Fill(b.edge, PANE_EDGE)
    b.fill = b:CreateTexture(nil, "BACKGROUND", nil, 3)
    b.fill:SetPoint("TOPLEFT", 1, -1)
    b.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    b.under = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.under:SetPoint("BOTTOMLEFT", 1, 1)
    b.under:SetPoint("BOTTOMRIGHT", -1, 1)
    b.under:SetHeight(2)
    Fill(b.under, GOLD_B)
    b.glyph = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.glyph:SetSize(k.size, k.size)
    b.glyph:SetTexture(k.tex)
    b.word = Text(b, 10)
    b.word:SetText(k.word)
    b.badge = H.Badge(b)
    b.caret = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.caret:SetSize(8, 8)
    b.caret:SetTexture(ns.media .. "strips\\chevron-down")
    -- a dark kind's click opens nothing: Sources shuts a menu with no source.
    -- (2026-12-08, the user: "misc tab requires pressing misc, then doing
    -- the same action from the drop down when it should just be one press")
    -- a kind of one source shows it at a press; pressed again (shown), its
    -- menu, to clear it
    b:SetScript("OnClick", function(self)
        if openKind ~= self.kind then
            local only = H.OnlySource(self.kind)
            if only and only ~= H.shownId then
                source, view = only, nil
                ns.rolls.Menu(nil)
                return
            end
        end
        ns.rolls.Menu(openKind ~= self.kind and self.kind or nil)
    end)
    b:SetScript("OnEnter", function(self) self.hot = true; ns.rolls.Redraw() end)
    b:SetScript("OnLeave", function(self) self.hot = nil; ns.rolls.Redraw() end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function() ns.rolls.Drag() end)
    b:SetScript("OnDragStop", function() ns.rolls.Dropped() end)
    cats[i] = b
    return b
end

-- a kind's one source (its encounter id), when it has one alone
function H.OnlySource(kind)
    local only, n = nil, 0
    for _, inf in ipairs((Encounters())) do
        if H.Kind(inf) == kind then only, n = inf.encounterID, n + 1 end
    end
    return n == 1 and only or nil
end

-- (2026-12-08, the user: "easier way to cycle previous/next boss") the
-- sources oldest first; a step of d from the one shown (none shown: the
-- newest), or nil at either end
function H.Ordered()
    local list = {}
    for _, inf in ipairs((Encounters())) do table.insert(list, inf) end
    table.sort(list, function(a, b) return (H.Started(a) or 0) < (H.Started(b) or 0) end)
    return list
end
function H.StepTo(d)
    local list = H.Ordered()
    local at
    for i, inf in ipairs(list) do if inf.encounterID == H.shownId then at = i end end
    local to = list[(at or #list + (d > 0 and 0 or 1)) + d]
    return to and to.encounterID
end
function H.Step(d)
    local id = H.StepTo(d)
    if id == nil then return end
    source, view = id, nil
    ns.rolls.Menu(nil)
end

-- the title band's two chevrons, left of its cross: the source before and
-- after (made at the first history; H.Square is the fold's square)
function H.MakeSteps()
    local function One(d)
        local b = H.Square(top, NAV, d < 0 and -math.pi / 2 or math.pi / 2)
        b:SetScript("OnClick", function() H.Step(d) end)
        b:HookScript("OnEnter", function(self)
            Outside(self)
            GameTooltip:SetText(d < 0 and Tr["Previous source"] or Tr["Next source"])
            GameTooltip:Show()
        end)
        b:HookScript("OnLeave", function() GameTooltip:Hide() end)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart", function() ns.rolls.Drag() end)
        b:SetScript("OnDragStop", function() ns.rolls.Dropped() end)
        return b
    end
    H.next = One(1)
    H.next:SetPoint("RIGHT", top.close, "LEFT", -6, 0)
    H.prev = One(-1)
    H.prev:SetPoint("RIGHT", H.next, "LEFT", -3, 0)
    -- the wheel over the band steps too: down the next, up the one before
    top:EnableMouseWheel(true)
    top:SetScript("OnMouseWheel", function(_, delta)
        if H.prev and H.prev:IsShown() then H.Step(delta < 0 and 1 or -1) end
    end)
end
function H.FillSteps(on)
    if on and not H.prev then H.MakeSteps() end
    if not H.prev then return end
    H.prev:SetShown(on)
    H.next:SetShown(on)
    top.title:SetPoint("RIGHT", on and H.prev or top.close, "LEFT", -8, 0)
    if on then
        H.NavOn(H.prev, H.StepTo(-1) ~= nil)
        H.NavOn(H.next, H.StepTo(1) ~= nil)
    end
end

-- (2026-12-08, the user's pick C of /workspace/rolls-tabs-sheet.png: "tabs
-- on the left side of the window for each boss/elite/misc group. Current
-- tab viewed highlighted", "more stylised. Sloped edges. No numbers") a
-- slim tab down the window's left for each source, its kind's glyph alone
-- (its name in its tooltip), the kinds apart by a gap, in the menus'
-- order; the one shown joined to the window (it covers the window's edge
-- there), gold-edged; the rest set back, darker. As many as the window's
-- height holds; the rest stay in the menus. (art/strips/gen_rolltab.py)
-- (then: "they could be wider and less tall. Could the glow go around
-- them? Maybe they would look better starting a little lower, on the
-- current roll's icon row") from the rail's top down (H.railY, Draw's),
-- the window's glow round each too (rolltab-glow: GLOW past its top, foot
-- and outer side, open at the window's)
-- ("wider as in the y axis length": long down the side, out a little;
-- "increase the scale, theyre just too small")
H.SIDE = { W = 30, H = 46, GAP = 2, KIND_GAP = 8, BACK = 3 }
H.side = {}
function H.SideTab(i)
    if H.side[i] then return H.side[i] end
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(H.SIDE.W, H.SIDE.H)
    b:SetFrameLevel(frame:GetFrameLevel() + 6)
    b.fill = b:CreateTexture(nil, "BACKGROUND", nil, 1)
    b.fill:SetAllPoints()
    b.fill:SetTexture(ns.media .. "strips\\rolltab")
    b.edge = b:CreateTexture(nil, "BORDER")
    b.edge:SetAllPoints()
    b.edge:SetTexture(ns.media .. "strips\\rolltab-edge")
    b.glyph = b:CreateTexture(nil, "ARTWORK")
    b.glyph:SetPoint("CENTER", -1, 6)
    -- ("add times since underneath") how long ago it dropped, under its glyph
    b.ago = Forum(b, 9)
    b.ago:SetPoint("CENTER", -1, -11)
    -- its glow on a frame under every tab, so none lights its neighbours
    if not H.sideGlow then
        H.sideGlow = CreateFrame("Frame", nil, frame)
        H.sideGlow:SetAllPoints()
        H.sideGlow:SetFrameLevel(frame:GetFrameLevel() + 5)
    end
    b.glow = H.sideGlow:CreateTexture(nil, "BACKGROUND", nil, -8)
    b.glow:SetTexture(ns.media .. "strips\\rolltab-glow")
    b.glow:SetPoint("TOPLEFT", b, "TOPLEFT", -H.GLOW, H.GLOW)
    b.glow:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, -H.GLOW)
    b.glow:SetBlendMode("ADD")
    b.glow:Hide()
    b:SetScript("OnClick", function(self)
        if self.id == nil or self.lit then return end
        source, view = self.id, nil
        ns.rolls.Menu(nil)
    end)
    b:SetScript("OnEnter", function(self)
        self.hot = true
        H.LookSide(self)
        Outside(self)
        GameTooltip:SetText(self.name or "")
        if self.count then GameTooltip:AddLine(self.count, DIM[1], DIM[2], DIM[3]) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.hot = nil
        H.LookSide(self)
        GameTooltip:Hide()
    end)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart", function() ns.rolls.Drag() end)
    b:SetScript("OnDragStop", function() ns.rolls.Dropped() end)
    H.side[i] = b
    return b
end
function H.LookSide(b)
    local lit, hot = b.lit, b.hot and not b.lit
    local f = lit and { 0.098, 0.082, 0.059 } or hot and { 0.075, 0.063, 0.045 } or { 0.047, 0.039, 0.028 }
    b.fill:SetVertexColor(f[1], f[2], f[3], lit and 1 or 0.96)
    local e = lit and GOLD or hot and GOLD_D or PANE_EDGE
    b.edge:SetVertexColor(e[1], e[2], e[3], 1)
    local g = lit and GOLD or hot and ns.colors.text or DIM
    b.glyph:SetVertexColor(g[1], g[2], g[3], 1)
    Paint(b.ago, lit and GOLD or hot and ns.colors.text or DIM)
    local c = H.glowOn and H.glowC
    b.glow:SetShown(c and b:IsShown() and true or false)
    if c then b.glow:SetVertexColor(c[1], c[2], c[3], 0.85) end
    b:ClearAllPoints()
    b:SetPoint("TOPRIGHT", frame, "TOPLEFT", lit and 1 or -H.SIDE.BACK, -b.y)
end
function H.FillSide()
    local list = (api.history and Encounters()) or {}
    local by = {}
    for _, inf in ipairs(list) do
        local k = H.Kind(inf)
        by[k] = by[k] or {}
        table.insert(by[k], inf)
    end
    -- the tabs in order, the kinds apart; the shown one always among those
    -- the window's height holds (one before it given up for it)
    local S, all = H.SIDE, {}
    for _, k in ipairs(KINDS) do
        for _, inf in ipairs(#list > 1 and by[k.key] or {}) do table.insert(all, { k = k, inf = inf }) end
    end
    local room = (frame:GetHeight() or 0) - 6
    local function Fit()
        local y, last, n = H.railY or (TITLE_H + 6), nil, 0
        for _, e in ipairs(all) do
            if last and e.k ~= last then y = y + S.KIND_GAP - S.GAP end
            if y + S.H > room then break end
            e.y, last, n = y, e.k, n + 1
            y = y + S.H + S.GAP
        end
        return n
    end
    local n = Fit()
    local at
    for i, e in ipairs(all) do if e.inf.encounterID == H.shownId then at = i end end
    while at and at > n and n > 0 do
        table.remove(all, n)
        at = at - 1
        n = Fit()
    end
    for i = 1, n do
        local e, b = all[i], H.SideTab(i)
        local inf = e.inf
        b.id, b.y, b.lit = inf.encounterID, e.y, inf.encounterID == H.shownId
        b.start = H.Started(inf)
        b.ago:SetText(H.Ago(b.start) or "")
        local name = inf.encounterName
        b.name = (name == nil or Secret(name)) and Tr["Rolls"] or name
        local c = #(api.Drops(inf.encounterID) or {})
        b.count = string.format(c == 1 and Tr["%d item"] or Tr["%d items"], c)
        b.glyph:SetTexture(e.k.tex)
        local gs = e.k.key == "boss" and 16 or 24     -- (the skull's art is full; the others' padded)
        b.glyph:SetSize(gs, gs)
        b:Show()
        H.LookSide(b)
    end
    for i = n + 1, #H.side do H.side[i]:Hide(); H.side[i].glow:Hide(); H.side[i].id = nil end
end
-- their times, kept up (Tick's)
function H.AgeSide()
    for _, b in ipairs(H.side) do
        if b:IsShown() then b.ago:SetText(H.Ago(b.start) or "") end
    end
end
function H.OverSide()
    for _, b in ipairs(H.side) do if b:IsShown() and b:IsMouseOver() then return true end end
end

-- its look: on (it holds the source shown), open (its menu is), any (it
-- has a source at all: else dark, and no menu)
function H.FillCat(b, owes, any, on, open)
    b.any, b.on, b.open = any, on, open
    local c = open and { 0.227, 0.176, 0.090 } or on and { 0.180, 0.141, 0.078 } or TAB_FILL
    if b.hot and any and not open then c = { c[1] + 0.03, c[2] + 0.025, c[3] + 0.015 } end
    Fill(b.fill, c)
    b.under:SetShown(open)
    local ink = not any and OFF or (open or on) and GOLD or DIM
    Paint(b.word, ink)
    b.glyph:SetVertexColor(ink[1], ink[2], ink[3])
    b.caret:SetVertexColor(ink[1], ink[2], ink[3])
    b.caret:SetShown(any)
    if b.caret.SetRotation then b.caret:SetRotation(open and math.pi or 0) end
    -- centred as one: glyph, word, badge, caret
    local gw = b.glyph:GetWidth() > 12 and 12 or b.glyph:GetWidth()
    local ww = math.ceil(b.word:GetStringWidth() or 0)
    local bw = b.badge.Set(owes)
    local total = gw + 4 + ww + (bw > 0 and 4 + bw or 0) + (any and 4 + 8 or 0)
    local x = math.floor((b:GetWidth() - total) / 2)
    b.glyph:ClearAllPoints()
    b.glyph:SetPoint("CENTER", b, "LEFT", x + gw / 2, 0)
    b.word:ClearAllPoints()
    b.word:SetPoint("LEFT", x + gw + 4, 0)
    x = x + gw + 4 + ww
    if bw > 0 then
        b.badge.disc:ClearAllPoints()
        b.badge.disc:SetPoint("LEFT", b, "LEFT", x + 4, 0)
        x = x + 4 + bw
    end
    b.caret:ClearAllPoints()
    b.caret:SetPoint("LEFT", b, "LEFT", x + 4, 0)
end

-- the menu: the window's left, a notch at its right pointing at the button
local M = { W = 232, ROW = 22, HEAD = 26, MAX = 10, NOTCH = 14 }  -- the menu's width, row, heading; rows; notch
function H.Source(i)
    if sources[i] then return sources[i] end
    local r = CreateFrame("Button", nil, menu)
    r:SetSize(M.W - 2, M.ROW)
    r.lit = r:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.lit:SetAllPoints()
    r.bar = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.bar:SetPoint("TOPRIGHT", 0, -3)
    r.bar:SetPoint("BOTTOMRIGHT", 0, 3)
    r.bar:SetWidth(2)
    Fill(r.bar, GOLD_B)
    r.hover = r:CreateTexture(nil, "BACKGROUND", nil, 2)
    r.hover:SetAllPoints()
    r.hover:SetColorTexture(1, 0.9, 0.6, 0.05)
    r.hover:Hide()
    r.close = CreateFrame("Button", nil, r)
    r.close:SetSize(XW + 6, XW + 6)
    r.close:SetPoint("RIGHT", -6, 0)
    r.close.icon = r.close:CreateTexture(nil, "ARTWORK")
    r.close.icon:SetSize(XW, XW)
    r.close.icon:SetPoint("CENTER")
    r.close.icon:SetTexture(ns.media .. "strips\\close")
    r.ago = Forum(r, 10)
    r.ago:SetPoint("RIGHT", r.close, "LEFT", -4, 0)
    r.ago:SetWidth(26)
    r.ago:SetJustifyH("RIGHT")
    Paint(r.ago, DIM)
    r.badge = H.Badge(r)
    r.count = Forum(r, 10)
    Paint(r.count, DIM)
    r.text = Forum(r, 11)
    r.text:SetPoint("LEFT", 12, 0)
    r.text:SetJustifyH("LEFT")
    r.text:SetWordWrap(false)
    r.close:SetScript("OnEnter", function(self)
        local row = self:GetParent()
        if row.decided then self.icon:SetVertexColor(0.9, 0.3, 0.25) end
        Outside(self)
        GameTooltip:SetText(row.decided and Tr["Clear this source's rolls from the list."]
            or Tr["Still rolling: it can be cleared once decided."])
        GameTooltip:Show()
    end)
    r.close:SetScript("OnLeave", function(self)
        local c = self:GetParent().decided and DIM or OFF
        self.icon:SetVertexColor(c[1], c[2], c[3])
        GameTooltip:Hide()
    end)
    r.close:SetScript("OnClick", function(self)
        local row = self:GetParent()
        if row.id == nil or not row.decided then return end
        -- (a source left on a cleared one is passed over: Logged finds it in no list)
        cleared[tostring(row.id)] = true
        view = nil
        GameTooltip:Hide()
        ns.rolls.Draw()
    end)
    r:SetScript("OnClick", function(self)
        if self.id == nil then return end
        source, view = self.id, nil
        ns.rolls.Menu(nil)
    end)
    r:SetScript("OnEnter", function(self)
        self.hover:Show()
        if self.cut then
            Outside(self)
            GameTooltip:SetText(self.name)
            GameTooltip:Show()
        end
    end)
    r:SetScript("OnLeave", function(self) self.hover:Hide(); GameTooltip:Hide() end)
    sources[i] = r
    return r
end

-- a row: the name cut to what the rest leaves it
function H.FillSource(r, info, owes, decided, lit)
    r.id, r.decided = info.encounterID, decided
    local name = info.encounterName
    if name == nil or Secret(name) then name = Tr["Rolls"] end
    r.name = name
    local n = #(api.Drops(info.encounterID) or {})
    r.count:SetText(string.format(n == 1 and Tr["%d item"] or Tr["%d items"], n))
    r.ago:SetText(H.Ago(H.Started(info)) or "")
    local bw = r.badge.Set(owes)
    local x = M.W - 2 - 6 - (XW + 6) - 4 - 26 - 6
    if bw > 0 then
        r.badge.disc:ClearAllPoints()
        r.badge.disc:SetPoint("RIGHT", r, "LEFT", x, 0)
        x = x - bw - 4
    end
    r.count:ClearAllPoints()
    r.count:SetPoint("RIGHT", r, "LEFT", x, 0)
    x = x - math.ceil(r.count:GetStringWidth() or 0) - 8
    r.text:SetText(name)
    r.text:SetWidth(math.max(1, x - 12))
    r.cut = (r.text:GetStringWidth() or 0) > x - 12
    Paint(r.text, lit and GOLD or decided and DIM or ns.colors.text)
    if r.lit.SetGradient and CreateColor then
        r.lit:SetColorTexture(1, 1, 1, 1)
        r.lit:SetGradient("HORIZONTAL", CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.22),
            CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.03))
    else
        Fill(r.lit, GOLD, 0.12)
    end
    r.lit:SetShown(lit)
    r.bar:SetShown(lit)
    r.isLit = lit
    local c = decided and DIM or OFF
    r.close.icon:SetVertexColor(c[1], c[2], c[3])
    r.close.icon:SetAlpha(decided and 1 or 0.5)
end

function H.MakeMenu()
    local f = CreateFrame("Frame", "MedalUIRollsSources", frame)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(frame:GetFrameLevel() + 20)
    f:SetWidth(M.W)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    local shadow = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    shadow:SetPoint("TOPLEFT", 4, -6)
    shadow:SetPoint("BOTTOMRIGHT", 4, -6)
    shadow:SetColorTexture(0, 0, 0, 0.55)
    local edge = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    edge:SetAllPoints()
    Fill(edge, PANE_EDGE)
    local ink = f:CreateTexture(nil, "BACKGROUND", nil, 3)
    ink:SetPoint("TOPLEFT", 1, -1)
    ink:SetPoint("BOTTOMRIGHT", -1, 1)
    Fill(ink, { 0.071, 0.059, 0.043 })
    -- the notch: a diamond on the right edge, its inner half the menu's ink
    f.notch = f:CreateTexture(nil, "BACKGROUND", nil, 2)
    f.notch:SetSize(11, 11)
    f.notch:SetPoint("CENTER", f, "TOPRIGHT", 0, -M.NOTCH)
    Fill(f.notch, PANE_EDGE)
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, 4)
    fill:SetSize(9, 9)
    fill:SetPoint("CENTER", f, "TOPRIGHT", -1, -M.NOTCH)
    Fill(fill, { 0.071, 0.059, 0.043 })
    if f.notch.SetRotation then
        f.notch:SetRotation(math.pi / 4)
        fill:SetRotation(math.pi / 4)
    end
    f.glyph = f:CreateTexture(nil, "ARTWORK")
    f.glyph:SetPoint("CENTER", f, "TOPLEFT", 16, -M.HEAD / 2 - 1)
    f.word = ns.Text(f, 9)
    f.word:SetPoint("LEFT", f, "TOPLEFT", 26, -M.HEAD / 2 - 1)
    f.word:SetTextColor(DIM[1], DIM[2], DIM[3])
    f.note = Forum(f, 10)
    f.note:SetPoint("RIGHT", f, "TOPRIGHT", -12, -M.HEAD / 2 - 1)
    Paint(f.note, OFF)
    f.rule = f:CreateTexture(nil, "ARTWORK")
    f.rule:SetPoint("TOPLEFT", 8, -M.HEAD)
    f.rule:SetPoint("TOPRIGHT", -8, -M.HEAD)
    f.rule:SetHeight(1)
    Fill(f.rule, TAB_EDGE)
    f.more = Forum(f, 10)
    Paint(f.more, OFF)
    f:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "MedalUIRollsSources") end
    f:SetScript("OnHide", function()
        if openKind then openKind = nil; ns.rolls.Redraw() end
    end)
    return f
end

-- the open kind's sources, the one shown lit; placed at the window's
-- left with its notch level with the button's middle
function H.FillMenu(list, decided, owes, shown)
    local k
    for _, kk in ipairs(KINDS) do if kk.key == openKind then k = kk end end
    local mine = {}
    for _, inf in ipairs(list) do if H.Kind(inf) == openKind then table.insert(mine, inf) end end
    if not k or #mine == 0 then
        for _, r in ipairs(sources) do r:Hide(); r.id = nil end
        menu:Hide()
        return
    end
    menu.glyph:SetTexture(k.tex)
    menu.glyph:SetSize(k.size, k.size)
    menu.glyph:SetVertexColor(DIM[1], DIM[2], DIM[3])
    menu.word:SetText(ns.Upper(k.word))
    menu.note:SetText(string.format(#mine == 1 and Tr["%d source"] or Tr["%d sources"], #mine))
    local y = M.HEAD + 3
    for i, inf in ipairs(mine) do
        if i > M.MAX then break end
        local r = H.Source(i)
        H.FillSource(r, inf, owes[inf.encounterID] or 0, decided[inf] == true, inf.encounterID == shown)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 1, -y)
        r:Show()
        y = y + M.ROW
    end
    for i = math.min(#mine, M.MAX) + 1, #sources do sources[i]:Hide(); sources[i].id = nil end
    menu.more:SetShown(#mine > M.MAX)
    if #mine > M.MAX then
        menu.more:SetText(string.format(Tr["+ %d more"], #mine - M.MAX))
        menu.more:ClearAllPoints()
        menu.more:SetPoint("TOPLEFT", 12, -y - 3)
        y = y + M.ROW
    end
    menu:SetHeight(y + 5)
    -- the buttons' middle is 1 + TITLE_H + 1 + 5 + SEG_H / 2 under the window's top
    menu:ClearAllPoints()
    -- (past the source tabs down the window's left, while they stand)
    local tabs_ = H.side[1] and H.side[1]:IsShown() and H.SIDE.W or 0
    menu:SetPoint("TOPRIGHT", frame, "TOPLEFT", -10 - tabs_, -(1 + TITLE_H + 1 + 5 + SEG_H / 2) + M.NOTCH)
    menu:Show()
end

-- The head: the title band; with a history, the three kinds under it.
-- Its height.
local function Sources(info)
    local list, decided = Encounters()
    local history = api.history and #list > 0
    for _, c in ipairs(cats) do c:SetShown(history) end
    H.shownId = info and info.encounterID
    H.FillSteps(history and #list > 1)
    if not history then
        if menu then menu:Hide() end
        openKind = nil
        top:SetHeight(TITLE_H + 1)
        return TITLE_H + 1
    end
    -- your rolls owed, by source
    local owes = {}
    for _, r in ipairs(owed) do
        local _, inf = DropFor(r.link)
        if inf then owes[inf.encounterID] = (owes[inf.encounterID] or 0) + 1 end
    end
    local shown = info and info.encounterID
    local by, any = {}, {}
    for _, inf in ipairs(list) do
        local k = H.Kind(inf)
        any[k] = true
        by[k] = (by[k] or 0) + (owes[inf.encounterID] or 0)
    end
    if openKind and not any[openKind] then openKind = nil end
    local onKind = info and H.Kind(info)
    -- the three, sharing the width, their edges overlapping a pixel
    local x0, x1 = PAD, WIDTH - 2 - PAD
    local w = (x1 - x0 + 2) / 3
    for i, k in ipairs(KINDS) do
        local b = H.Cat(i)
        local l, r = math.floor(x0 + (i - 1) * (w - 1)), math.floor(x0 + i * (w - 1)) + (i == 3 and 1 or 0)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", l, -(TITLE_H + 1 + 5))
        b:SetWidth(math.min(r, x1) - l + (i < 3 and 1 or 0))
        H.FillCat(b, by[k.key] or 0, any[k.key] == true, onKind == k.key, openKind == k.key)
    end
    if openKind then
        menu = menu or H.MakeMenu()
        H.FillMenu(list, decided, owes, shown)
    elseif menu then
        menu:Hide()
    end
    local h = TITLE_H + 1 + 5 + SEG_H + 5
    top:SetHeight(h)
    return h
end

-- the title: the source shown, its name alone (2026-11-28: no state)
local function Title(info)
    local name = info and info.encounterName
    if name == nil or Secret(name) then name = Tr["Rolls"] end
    top.title:SetText(name)
end

-- a square button with a chevron in it (chevron-down turned by turn): an
-- edge, a dark fill, the edge gold under the pointer while it is on
local function Square(parent, size, turn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.edge = b:CreateTexture(nil, "ARTWORK", nil, 1)
    b.edge:SetAllPoints()
    Fill(b.edge, PANE_EDGE)
    b.fill = b:CreateTexture(nil, "ARTWORK", nil, 2)
    b.fill:SetPoint("TOPLEFT", 1, -1)
    b.fill:SetPoint("BOTTOMRIGHT", -1, 1)
    Fill(b.fill, { 0.090, 0.075, 0.051 })
    b.arrow = b:CreateTexture(nil, "ARTWORK", nil, 3)
    b.arrow:SetSize(size - 6, size - 6)
    b.arrow:SetPoint("CENTER")
    b.arrow:SetTexture(ns.media .. "strips\\chevron-down")
    -- chevron-down turned: a quarter counter-clockwise points it right
    if turn and b.arrow.SetRotation then b.arrow:SetRotation(turn) end
    b.on = true
    b:SetScript("OnEnter", function(self) if self.on then Fill(self.edge, GOLD) end end)
    b:SetScript("OnLeave", function(self) Fill(self.edge, PANE_EDGE) end)
    return b
end

H.Square = Square

-- the log's head: the item rail (2026-11-28: its fold moved to the foot)
local function MakeHead()
    local h = CreateFrame("Button", nil, frame)
    h:SetSize(WIDTH - 2, HEAD)
    h:RegisterForClicks("LeftButtonUp")
    h:SetScript("OnClick", function(self)
        local link = self.drop and self.drop.itemHyperlink
        ns.ItemClick(link)
    end)
    h:RegisterForDrag("LeftButton")
    h:SetScript("OnDragStart", function() ns.rolls.Drag() end)
    h:SetScript("OnDragStop", function() ns.rolls.Dropped() end)
    return h
end

-- a square button lit or dark
local function NavOn(b, on)
    b.on = on and true or false
    b.arrow:SetVertexColor(unpack(on and GOLD or { 0.36, 0.31, 0.21 }))
end
H.NavOn = NavOn

-- the foot's right end: the clock while rolling (none while the card above
-- shows the same item's); decided, nothing (2026-11-28: the winner reads
-- off the ledger's gold bar, "all passed" off the tally)
local function State(h, d, info)
    if Rolling(d) then
        local left = Left(d, info)
        h.state:SetText(h.same and "" or (ns.GoldHex(ns.gold.mid) .. (left and Clock(left) or Tr["rolling"]) .. "|r"))
        Paint(h.state, DIM)
        return
    end
    h.state:SetText("")
end

-- A choice's heading over its rows: its glyph, its word and count, a
-- hairline to the edge
local function Group(i)
    if heads[i] then return heads[i] end
    local g = CreateFrame("Frame", nil, frame)
    g:SetSize(WIDTH - 2, GROUP)
    g.glyph = g:CreateTexture(nil, "ARTWORK")
    g.glyph:SetSize(11, 11)
    g.glyph:SetPoint("BOTTOMLEFT", INDENT, 2)
    g.text = Text(g, 9)
    Paint(g.text, DIM)
    g.line = g:CreateTexture(nil, "BORDER")
    g.line:SetHeight(1)
    g.line:SetPoint("LEFT", g.text, "RIGHT", 6, 0)
    g.line:SetPoint("RIGHT", g, "RIGHT", -PAD - 3, 0)
    Fill(g.line, TAB_EDGE)
    heads[i] = g
    return g
end

local function FillGroup(g, state, n)
    local tex = state ~= nil and StateGlyph(state)
    g.glyph:SetShown(tex and true or false)
    if tex then g.glyph:SetTexture(tex) end
    g.text:ClearAllPoints()
    if tex then g.text:SetPoint("LEFT", g.glyph, "RIGHT", 4, 0)
    else g.text:SetPoint("BOTTOMLEFT", INDENT, 3) end
    g.text:SetText((state == nil and Tr["hidden"] or GroupWord(state)) .. " · " .. n)
end

-- A member's row: the name in its class colour, the roll as a bar out of
-- 100 and its number; no roll: what they are doing, in the bar's place
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Frame", nil, frame)
    r:SetSize(WIDTH - 2, ROW)
    -- your row: a pip in your class's colour at its left
    r.me = r:CreateTexture(nil, "ARTWORK")
    r.me:SetPoint("TOPLEFT", PAD - 2, -4)
    r.me:SetPoint("BOTTOMLEFT", PAD - 2, 4)
    r.me:SetWidth(2)
    r.roll = Forum(r, 11)
    r.roll:SetPoint("RIGHT", -PAD - 3, 0)
    r.roll:SetJustifyH("RIGHT")
    r.who = Forum(r, 11)
    r.who:SetPoint("LEFT", INDENT, 0)
    r.who:SetWidth(WHO_W)
    r.who:SetJustifyH("LEFT")
    r.who:SetWordWrap(false)
    r.track = r:CreateTexture(nil, "ARTWORK")
    r.track:SetHeight(BAR_H)
    r.track:SetPoint("LEFT", INDENT + WHO_W + 6, 0)
    r.track:SetPoint("RIGHT", -PAD - 3 - ROLL_W - 6, 0)
    Fill(r.track, WELL)
    r.bar = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.bar:SetHeight(BAR_H)
    r.bar:SetPoint("LEFT", r.track)
    r.how = Forum(r, 10)
    r.how:SetPoint("LEFT", r.track, "LEFT", 0, 0)
    rows[i] = r
    return r
end

local TRACK_W = WIDTH - 2 - (INDENT + WHO_W + 6) - (PAD + 3 + ROLL_W + 6)

local function FillRow(r, m)
    local info = m.info
    local name = Short(info.playerName)
    local me = not Secret(info.isSelf) and info.isSelf == true
    if me then name = (name or "") .. " " .. Tr["(you)"] end
    r.who:SetText(name or "?")
    local c = ClassColor(info.playerClass)
    if c then r.who:SetTextColor(c.r, c.g, c.b) else r.who:SetTextColor(unpack(ns.colors.text)) end
    r.me:SetShown(me)
    if me then
        if c then r.me:SetColorTexture(c.r, c.g, c.b, 1) else Fill(r.me, GOLD) end
    end
    local state = info.state
    local secret = Secret(state)
    local roll = info.roll
    local won = (not Secret(info.isWinner) and info.isWinner) or m.lead == 2
    local first = won or m.lead == 1
    if roll ~= nil and Secret(roll) then
        r.roll:SetText("?")
        roll = nil
    else
        r.roll:SetText(roll and tostring(roll) or "")
    end
    local rolled = type(roll) == "number"
    r.track:SetShown(rolled)
    r.bar:SetShown(rolled)
    r.how:SetShown(not rolled)
    if rolled then
        r.bar:SetWidth(math.max(0.01, TRACK_W * math.max(0, math.min(100, roll)) / 100))
        -- both through Fade: a row is reused, and a flat fill would keep a gold gradient's tint
        if first then Fade(r.bar, GOLD_D, GOLD_B) else Fade(r.bar, PLAIN_BAR, PLAIN_BAR) end
    elseif secret then
        r.how:SetText(Tr["hidden"])
        Paint(r.how, DIM)
    elseif state == PASS then
        r.how:SetText(Tr["pass"])
        Paint(r.how, DIM)
    elseif state == WAIT or state == nil then
        r.how:SetText(Tr["choosing\226\128\166"])
        Paint(r.how, OFF)
    else
        r.how:SetText("")
    end
    r.first = first and true or false
    if first then Paint(r.roll, GOLD_B) else r.roll:SetTextColor(unpack(ns.colors.text)) end
    r:SetAlpha(not secret and state == PASS and 0.6 or 1)
end

-- ------------------------------------------------------------------ draw
local function Draw()
    if not frame then return end
    local y = 1
    local d, info = Logged()
    top:ClearAllPoints()
    top:SetPoint("TOPLEFT", 1, -y)
    Title(info)
    y = y + Sources(info)
    local paneTop = y
    local r = Current()
    if r then
        card:ClearAllPoints()
        card:SetPoint("TOPLEFT", 1, -y)
        FillCard(r)
        card:Show()
        y = y + CARD
    else
        card:Hide()
        card.roll = nil
    end
    local q = r and (r.quality or (r.link and not Secret(r.link) and Loot().Quality and Loot().Quality(r.link)))
    if r and not q then q = 1 end
    if q ~= H.glowQ or (r ~= nil) ~= (H.glowOn == true) then H.SetGlow(r and q or nil) end
    for i, c in ipairs(chosen) do
        local s = Stamp(i)
        s:ClearAllPoints()
        s:SetPoint("TOPLEFT", 1, -y)
        FillStamp(s, c)
        s:Show()
        y = y + STAMP
    end
    for i = #chosen + 1, #stamps do stamps[i]:Hide(); stamps[i].roll = nil end
    -- the pane behind the card and the stamps, under the boss tabs
    pane:SetShown(y > paneTop)
    if y > paneTop then
        pane:ClearAllPoints()
        pane:SetPoint("TOPLEFT", 1, -paneTop)
        pane:SetPoint("TOPRIGHT", -1, -paneTop)
        pane:SetHeight(y - paneTop)
    end
    -- the head: the item rail, the tabs left to right, wrapping onto
    -- another row when full (2026-11-28: its chevrons removed); lit: the
    -- item listed below, a pill. A row stands RAIL_GAP under the last,
    -- room for the corner discs that stand over the icons.
    local items = Items(info and info.encounterID)
    local open = not ns.db.rollsFolded
    logHead.drop, logHead.info = d, info
    logHead:ClearAllPoints()
    logHead:SetPoint("TOPLEFT", 1, -y)
    H.railY = y
    -- (2026-12-05) each tile's time under it; RAIL_ROWS rows, the last
    -- slot then a "+N" tile that opens the rest (and, open, folds them)
    local x0, x1, RAIL_GAP = PAD + 3, WIDTH - 2 - PAD, 7
    local STEP = TAB + AGE_H + RAIL_GAP
    local litI
    local widths = {}
    for i, item in ipairs(items) do
        local lit = (item.drop ~= nil and item.drop == d)
            or (item.roll ~= nil and d ~= nil and item.link ~= nil and item.link == d.itemHyperlink and Rolling(d))
            or (item.roll ~= nil and d == nil and item.roll == r)
        if lit and not litI then litI = i else lit = false end
        widths[i] = FillTab(Tab(i), item, lit)
    end
    -- the rows they take all shown
    local rowsAll = 0
    do
        local x = x0
        for i = 1, #items do
            if i == 1 or (x > x0 and x + widths[i] > x1) then rowsAll, x = rowsAll + 1, x0 end
            x = x + widths[i] + 6
        end
    end
    local folding = rowsAll > RAIL_ROWS
    local x, line, shownN = x0, 0, #items
    for i, item in ipairs(items) do
        local w = widths[i]
        if x > x0 and x + w > x1 then x, line = x0, line + 1 end
        -- folded: on the last row, this one and the tile both must fit
        -- (or it is the last of all); else the tile stands here
        if folding and not railOpen and (line >= RAIL_ROWS
            or (line == RAIL_ROWS - 1 and x + w + 6 + MORE_W > x1)) then
            if line >= RAIL_ROWS then x, line = x0, RAIL_ROWS - 1 end
            shownN = i - 1
            break
        end
        local c = tabs[i]
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", x, -y - 7 - line * STEP)
        c:Show()
        x = x + w + 6
    end
    for i = shownN + 1, #tabs do tabs[i]:Hide(); if i > #items then tabs[i].item = nil end end
    if folding then
        local m = More()
        if x > x0 and x + MORE_W > x1 then x, line = x0, line + 1 end
        FillMore(m, railOpen and 0 or #items - shownN, #items)
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT", x, -y - 7 - line * STEP)
        m:Show()
    elseif railMore then
        railMore:Hide()
    end
    local headH = #items > 0 and (7 + (line + 1) * STEP - RAIL_GAP + 8) or HEAD
    logHead:SetHeight(headH)
    y = y + headH
    local n, hidden, g = 0, 0, 0
    logHead.same = d ~= nil and r ~= nil and d.itemHyperlink ~= nil and not Secret(d.itemHyperlink)
        and d.itemHyperlink == r.link
    foot.same = logHead.same
    empty:SetShown(d == nil and #items == 0)
    if d then
        -- the foot's fold: up to fold the ledger away, down to open it
        if foot.fold.arrow.SetRotation then foot.fold.arrow:SetRotation(open and math.pi or 0) end
        if open then
            -- under a card a long list stops short, the rest counted
            local members = Members(d)
            local cap = (r and #members > MAX_ROWS) and MAX_ROWS - 1 or #members
            -- (2026-11-28) grouped by choice, each group under its heading;
            -- the leader sorts first, and always into the best choice made
            local key = function(m) return Secret(m.info.state) and "?" or (m.info.state or WAIT) end
            local count = {}
            for _, m in ipairs(members) do local k = key(m); count[k] = (count[k] or 0) + 1 end
            local last
            for k, m in ipairs(members) do
                if k > cap then
                    hidden = hidden + 1
                else
                    local kk = key(m)
                    if kk ~= last then
                        last = kk
                        g = g + 1
                        local head = Group(g)
                        head:ClearAllPoints()
                        head:SetPoint("TOPLEFT", 1, -y)
                        FillGroup(head, kk ~= "?" and kk or nil, count[kk])
                        head:Show()
                        y = y + GROUP
                    end
                    n = n + 1
                    local row = Row(n)
                    row:ClearAllPoints()
                    row:SetPoint("TOPLEFT", 1, -y)
                    FillRow(row, m)
                    row:Show()
                    y = y + ROW
                end
            end
        end
    end
    for i = n + 1, #rows do rows[i]:Hide() end
    for i = g + 1, #heads do heads[i]:Hide() end
    more:SetShown(hidden > 0)
    if hidden > 0 then
        more:SetText(string.format(Tr["+ %d more"], hidden))
        more:ClearAllPoints()
        more:SetPoint("TOPLEFT", INDENT + 1, -y - 2)
        y = y + ROW
    end
    -- the foot: the tally of choices; the clock while rolling; the fold
    foot:SetShown(d ~= nil)
    if d then
        State(foot, d, info)
        -- the words while they fit beside the state, else the glyphs alone
        foot.text:SetText(Tally(d))
        local room = WIDTH - 2 - INDENT - PAD - NAV - 6 - 6 - foot.state:GetStringWidth()
        if foot.text:GetStringWidth() > room then foot.text:SetText(Tally(d, true)) end
        foot:ClearAllPoints()
        foot:SetPoint("TOPLEFT", 1, -y - 4)
        y = y + 4 + HEAD
    end
    -- decided: nothing owed and the logged item settled
    if #owed == 0 and not (d and Rolling(d)) then
        decidedAt = decidedAt or GetTime()
    else
        decidedAt = nil
    end
    local lingering = decidedAt ~= nil and not byHand and ns.db.rollsAutoClose == true
    linger:SetShown(lingering)
    if lingering then
        linger:ClearAllPoints()
        linger:SetPoint("TOPLEFT", PAD, -y - 2)
        y = y + 3
    end
    frame:SetHeight(y + 3)
    H.FillSide()
end

-- the time bars and clocks, the stamps of rolls run out, the linger
local function Tick()
    if card:IsShown() and card.roll then SetBar(card.bar, BAR_W, card.roll, card.sec) end
    H.AgeSide()
    for _, c in ipairs(tabs) do
        if c:IsShown() and c.item and c.item.roll then SetBar(c.bar, TAB, c.item.roll) end
        if c:IsShown() and c.item then TabAge(c) end
    end
    local ran = false
    for i = #chosen, 1, -1 do
        if TimeLeft(chosen[i].roll) <= 0 then table.remove(chosen, i); ran = true end
    end
    if ran then Draw() end
    -- a roll not chosen with WARN seconds or less left: the clock ticks once
    -- a second, counted off the soonest such roll, until it is chosen or gone
    local soonest, by
    for _, o in ipairs(owed) do
        local left = TimeLeft(o)
        if left > 0 and left <= H.WARN and (not soonest or left < soonest) then soonest, by = left, o.id end
    end
    -- the second ticked is the roll's too: another roll's same second ticks
    local second = soonest and (by .. ":" .. math.ceil(soonest))
    if second and second ~= H.ticked and ns.db.rollsSoundLate then H.Sound("tick") end
    H.ticked = second
    for i, s in ipairs(stamps) do if s:IsShown() and chosen[i] then FillStamp(s, chosen[i]) end end
    if logHead.drop and Rolling(logHead.drop) then State(foot, logHead.drop, logHead.info) end
    if decidedAt and not byHand and ns.db.rollsAutoClose == true then
        local share = 1 - (GetTime() - decidedAt) / Linger()
        linger:SetWidth(math.max(0.01, (WIDTH - 2 * PAD) * math.max(0, share)))
        if share <= 0 then frame:Hide() end
    end
end

-- ----------------------------------------------------------------- place
-- (2026-12-08, the user: "when the window grows in height, the window
-- nudges up the screen. Make it so the windows head stays in place, the
-- growth extends the window down") its place is its top's middle: grown,
-- it reaches down. A place kept by its middle (before) becomes its top's,
-- once, at the height it has then.
local function Place()
    -- its place is kept in the screen's units; the frame's own are its scale's
    local at, k = ns.db.rollsPlace, WindowScale()
    frame:SetScale(k)
    frame:ClearAllPoints()
    if type(at) == "table" and at.point == "CENTER" then
        at = { point = "TOP", relative = at.relative or "BOTTOMLEFT", x = at.x or 0,
            y = (at.y or 0) + (frame:GetHeight() or 0) * k / 2 }
        ns.SetOption("rollsPlace", at)
    end
    if type(at) == "table" then
        frame:SetPoint(at.point or "TOP", UIParent, at.relative or "BOTTOM", (at.x or 0) / k, (at.y or 640) / k)
    else
        frame:SetPoint("TOP", UIParent, "BOTTOM", 0, 640 / k)
    end
end

-- (2026-12-04, the user's: "sometimes glitches out until reload. dragging
-- it will jump the window to the opposite side of the screen") a drag kept
-- by where the window stands, its middle, not by the anchor the game hands
-- back (in some other frame's terms or corner, now and then); and a drag
-- whose stop never came (the card dragged by redrawn under the pointer, the
-- window hidden mid-drag) ended when the button is up, else the window
-- stayed "moving" and the next drop read that
local dragging = false
local function Drag()
    dragging = true
    frame:StartMoving()
end
local function Dropped()
    if not dragging then return end
    dragging = false
    frame:StopMovingOrSizing()
    if frame.SetUserPlaced then frame:SetUserPlaced(false) end      -- ours to keep, not the layout cache's
    local l, r, t, b = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()
    local k = WindowScale()
    if l and r and t and b then
        ns.SetOption("rollsPlace", { point = "TOP", relative = "BOTTOMLEFT", x = (l + r) / 2 * k, y = t * k })
    end
    Place()
end

local function Lit()
    if ns.side and ns.side.Changed then ns.side.Changed() end
end

-- (2026-12-08, the user: "a flash/glowing visual effect to the window when
-- there is a item being rolled for (colour relates to item's rarity)") a
-- soft light round the window, outside its edge, in the quality's colour
-- of the roll on the card, breathing; added light (H.glow: its textures)
H.GLOW, H.GLOW_BEAT = 14, 1.6           -- its reach past the edge; a breath's seconds
function H.MakeGlow()
    -- (2026-12-08, the user: "edges of glow are blocky") every piece cut
    -- from the one round glow, so the sides fall off as the corners do: a
    -- corner its quarter, a side the thin slice through its middle
    local E, g = H.GLOW, {}
    local function Piece(p1, at1, x1, y1, p2, at2, x2, y2, l, r, t, b)
        local tx = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        tx:SetTexture(ns.media .. "character\\glow")
        tx:SetTexCoord(l, r, t, b)
        tx:SetPoint(p1, frame, at1, x1, y1)
        tx:SetPoint(p2, frame, at2, x2, y2)
        tx:SetBlendMode("ADD")
        tx:Hide()
        table.insert(g, tx)
    end
    local M0, M1 = 0.495, 0.505
    Piece("BOTTOMLEFT", "TOPLEFT", 0, 0, "TOPRIGHT", "TOPRIGHT", 0, E, M0, M1, 0, 0.5)             -- over the top
    Piece("TOPLEFT", "BOTTOMLEFT", 0, 0, "BOTTOMRIGHT", "BOTTOMRIGHT", 0, -E, M0, M1, 0.5, 1)      -- under the foot
    Piece("TOPRIGHT", "TOPLEFT", 0, 0, "BOTTOMLEFT", "BOTTOMLEFT", -E, 0, 0, 0.5, M0, M1)          -- left
    Piece("TOPLEFT", "TOPRIGHT", 0, 0, "BOTTOMRIGHT", "BOTTOMRIGHT", E, 0, 0.5, 1, M0, M1)         -- right
    Piece("BOTTOMRIGHT", "TOPLEFT", 0, 0, "TOPLEFT", "TOPLEFT", -E, E, 0, 0.5, 0, 0.5)             -- the corners
    Piece("BOTTOMLEFT", "TOPRIGHT", 0, 0, "TOPRIGHT", "TOPRIGHT", E, E, 0.5, 1, 0, 0.5)
    Piece("TOPRIGHT", "BOTTOMLEFT", 0, 0, "BOTTOMLEFT", "BOTTOMLEFT", -E, -E, 0, 0.5, 0.5, 1)
    Piece("TOPLEFT", "BOTTOMRIGHT", 0, 0, "BOTTOMRIGHT", "BOTTOMRIGHT", E, -E, 0.5, 1, 0.5, 1)
    H.glow = g
end
-- lit in the colour of quality q (nil: out)
function H.SetGlow(q)
    if not H.glow then H.MakeGlow() end
    local L = Loot()
    local c = q and L.QualityColor and { L.QualityColor(q) }
    H.glowOn = c and true or false
    H.glowC = c
    for _, t in ipairs(H.glow) do
        t:SetShown(H.glowOn)
        if c then t:SetVertexColor(c[1], c[2], c[3], 0.85) end
    end
    for _, b in ipairs(H.side or {}) do H.LookSide(b) end
    H.glowQ = q
end

-- (2026-12-08, the user: "fade window out when no roll is active and the
-- window is set to not timeout. Back to full on mouseover") with Close
-- when decided off, nothing owed and nothing of yours still rolling, the
-- window fades to H.FADE; the pointer over it (or its menu), or a drag,
-- brings it back
H.FADE, H.FADE_RATE = 0.35, 6           -- the faded alpha; how fast it goes there (a share a second)
function H.Idle()
    return ns.db.rollsAutoClose ~= true and #owed == 0 and #chosen == 0
end
function H.Breathe(elapsed)
    local over = frame:IsMouseOver() or (menu and menu:IsShown() and menu:IsMouseOver()) or H.OverSide()
    local want = (H.Idle() and not over and not dragging) and H.FADE or 1
    local a = frame:GetAlpha() or 1
    a = a + (want - a) * math.min(1, elapsed * H.FADE_RATE)
    if math.abs(want - a) < 0.005 then a = want end
    frame:SetAlpha(a)
    if H.glowOn then
        H.beat = ((H.beat or 0) + elapsed) % H.GLOW_BEAT
        local k = 0.55 + 0.45 * math.cos(H.beat / H.GLOW_BEAT * 2 * math.pi)
        for _, t in ipairs(H.glow) do t:SetAlpha(k) end
        for _, b in ipairs(H.side) do b.glow:SetAlpha(k) end
    end
end

local function Show(hand)
    if hand then byHand = true end
    -- popped up by a roll (not the die, not already open): a sound
    local popped = not hand and not frame:IsShown()
    Draw()
    frame:Show()
    if popped and ns.db.rollsSoundOpen then H.Sound("drop") end
end

local function Close()
    if menu then menu:Hide() end
    frame:Hide()
end

-- ----------------------------------------------------------------- rolls
-- The game's roll dialog, kept away while the option is on and given back
-- as it goes off. The roll events are taken from UIParent and from every
-- other frame of the game's that hears them (GetFramesRegisteredForEvent:
-- the client's own loot container, where it listens itself), each one's
-- taken events kept to give back. A dialog shown anyway (a frame that
-- registered after us, or heard the roll before we did) is hidden as it shows.
local ROLL_EVENTS = { "START_LOOT_ROLL", "CANCEL_LOOT_ROLL" }
local taken = {}                                -- frame -> { event = true }
local hiding, hooked = false, {}

local function GameFrames()
    local list = { GroupLootContainer }
    for i = 1, NUM_GROUP_LOOT_FRAMES or 4 do table.insert(list, _G["GroupLootFrame" .. i]) end
    return list
end

local function HideGame()
    for _, f in pairs(GameFrames()) do
        if not hooked[f] and f.HookScript then
            hooked[f] = true
            f:HookScript("OnShow", function(self) if hiding then self:Hide() end end)
        end
        if f:IsShown() then f:Hide() end
    end
end

local function Game(on)
    hiding = not on
    if not UIParent.RegisterEvent then return end
    for _, e in ipairs(ROLL_EVENTS) do
        if on then UIParent:RegisterEvent(e) else UIParent:UnregisterEvent(e) end
    end
    if on then
        for f, es in pairs(taken) do
            for e in pairs(es) do pcall(f.RegisterEvent, f, e) end
        end
        taken = {}
        return
    end
    if GetFramesRegisteredForEvent then
        for _, e in ipairs(ROLL_EVENTS) do
            for _, f in ipairs({ GetFramesRegisteredForEvent(e) }) do
                if f ~= UIParent and f ~= ns.eventFrame and f.UnregisterEvent then
                    f:UnregisterEvent(e)
                    taken[f] = taken[f] or {}
                    taken[f][e] = true
                end
            end
        end
    end
    HideGame()
end

local function Owe(id, total)
    for _, r in ipairs(owed) do if r.id == id then return end end
    local info = { api.Info(id) }
    local texture, name, quality = info[1], info[2], info[4]
    if not texture and not name then return end
    local can, why = {}, {}
    for _, c in ipairs(CHOICES) do
        if c.can then can[c.type] = info[c.can] and true or false end
        if c.why then why[c.type] = info[c.why] end
    end
    local link = api.Link(id)
    if link and texture and not Secret(link) and not Secret(texture) then icons[link] = texture end
    source = nil
    table.insert(owed, { id = id, total = total or api.Left(id) or 0,
        link = link, name = name, icon = texture, quality = quality,
        bop = info[5] and true or false, can = can, why = why })
end

local function Drop(id)
    for i = #owed, 1, -1 do
        if owed[i].id == id then table.remove(owed, i) end
    end
    for i = #chosen, 1, -1 do
        if chosen[i].roll.id == id then table.remove(chosen, i) end
    end
end

-- a choice: the roll leaves the card; a need or greed stays as a stamp
-- until the game ends the roll
local function Choose(r, kind)
    if not r then return end
    api.Roll(r.id, kind)
    Drop(r.id)
    if kind ~= 0 then table.insert(chosen, { roll = r, kind = kind }) end
    Draw()
end

local function Start()
    frame = CreateFrame("Frame", "MedalUIRolls", UIParent)
    frame:SetSize(WIDTH, TOP + HEAD + 4)
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", Drag)
    frame:SetScript("OnDragStop", Dropped)
    -- the ground: a dark brown falling darker; a bronze edge
    local ink = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    ink:SetPoint("TOPLEFT", 1, -1)
    ink:SetPoint("BOTTOMRIGHT", -1, 1)
    if ink.SetGradient and CreateColor then
        ink:SetColorTexture(1, 1, 1, 1)
        ink:SetGradient("VERTICAL", CreateColor(0.071, 0.059, 0.043, 0.96), CreateColor(0.102, 0.086, 0.063, 0.96))
    else
        ink:SetColorTexture(ns.colors.ink[1], ns.colors.ink[2], ns.colors.ink[3], 0.94)
    end
    local edge = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
    edge:SetAllPoints()
    Fill(edge, PANE_EDGE)
    pane = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    Fill(pane, PANE)
    pane:Hide()
    frame:Hide()
    top = MakeTop()
    card = MakeCard()
    card:Hide()
    logHead = MakeHead()
    -- the foot: a rule, the tally
    foot = CreateFrame("Frame", nil, frame)
    foot:SetSize(WIDTH - 2, HEAD)
    local footRule = foot:CreateTexture(nil, "BORDER")
    footRule:SetPoint("TOPLEFT", PAD, 0)
    footRule:SetPoint("TOPRIGHT", -PAD, 0)
    footRule:SetHeight(1)
    Fill(footRule, TAB_EDGE)
    -- (2026-11-28) the ledger's fold, at the foot's right end
    foot.fold = Square(foot, NAV)
    foot.fold:SetPoint("RIGHT", -PAD, -1)
    foot.fold:SetScript("OnClick", function()
        ns.SetOption("rollsFolded", not ns.db.rollsFolded)
        Draw()
    end)
    foot.fold:HookScript("OnEnter", function(self)
        Outside(self)
        GameTooltip:SetText(ns.db.rollsFolded and Tr["Show everyone's rolls."] or Tr["Hide everyone's rolls."])
        GameTooltip:Show()
    end)
    foot.fold:HookScript("OnLeave", function() GameTooltip:Hide() end)
    NavOn(foot.fold, true)
    foot.state = Forum(foot, 10)
    foot.state:SetPoint("RIGHT", foot.fold, "LEFT", -6, 0)
    foot.text = Forum(foot, 10)
    foot.text:SetPoint("LEFT", INDENT, -1)
    foot.text:SetPoint("RIGHT", foot.state, "LEFT", -6, 0)
    foot.text:SetJustifyH("LEFT")
    foot.text:SetWordWrap(false)
    Paint(foot.text, DIM)
    foot:Hide()
    empty = Text(logHead, 10)
    empty:SetPoint("LEFT", INDENT + 4, 0)
    Paint(empty, DIM)
    empty:SetText(Tr["No rolls yet."])
    more = Text(frame, 10)
    Paint(more, DIM)
    more:Hide()
    linger = frame:CreateTexture(nil, "ARTWORK")
    linger:SetHeight(2)
    linger:SetWidth(WIDTH - 2 * PAD)
    if linger.SetGradient and CreateColor then
        linger:SetColorTexture(1, 1, 1, 1)
        linger:SetGradient("HORIZONTAL", CreateColor(GOLD[1], GOLD[2], GOLD[3], 1),
            CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.1))
    else
        Fill(linger, GOLD)
    end
    linger:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "MedalUIRolls") end
    Place()
    frame:SetScript("OnShow", Lit)
    frame:SetScript("OnHide", function()
        Dropped()
        byHand, decidedAt = false, nil
        Lit()
    end)
    local acc = 0
    frame:SetScript("OnUpdate", function(_, elapsed)
        if dragging and IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then Dropped() end
        H.Breathe(elapsed)
        acc = acc + elapsed
        if acc < 0.1 then return end
        acc = 0
        Tick()
    end)

    ns.On("START_LOOT_ROLL", function(_, id, total)
        if not ns.db.rollFrame then return end
        Owe(id, total)
        Show()
    end)
    ns.On("CANCEL_LOOT_ROLL", function(_, id)
        Drop(id)
        if frame:IsShown() then Draw() end
    end)
    ns.On("CANCEL_ALL_LOOT_ROLLS", function()
        owed, chosen, pick, view, source = {}, {}, nil, nil, nil
        if frame:IsShown() then Draw() end
    end)
    -- an item's level arrives late the first time it is seen
    ns.On("GET_ITEM_INFO_RECEIVED", function()
        if frame:IsShown() and card.roll then Draw() end
    end)
    for _, event in ipairs({ "LOOT_HISTORY_UPDATE_ENCOUNTER", "LOOT_HISTORY_UPDATE_DROP" }) do
        ns.On(event, function(_, encounter, key)
            if event == "LOOT_HISTORY_UPDATE_DROP" then latest = { encounter, key } end
            if frame:IsShown() then Draw() end
        end)
    end
    -- what a source is: the game's encounters, and the mobs seen
    for _, e in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END", "BOSS_KILL" }) do ns.On(e, H.Boss) end
    ns.On("PLAYER_TARGET_CHANGED", function() H.Note("target") end)
    ns.On("UPDATE_MOUSEOVER_UNIT", function() H.Note("mouseover") end)
    ns.On("NAME_PLATE_UNIT_ADDED", function(_, unit) if unit then H.Note(unit) end end)
    -- a click anywhere else shuts the menu
    ns.On("GLOBAL_MOUSE_DOWN", function()
        if not (menu and menu:IsShown()) then return end
        if menu:IsMouseOver() then return end
        for _, c in ipairs(cats) do if c:IsShown() and c:IsMouseOver() then return end end
        menu:Hide()
    end)
    -- the close timer, from now: ticked over a decided box, it runs anew
    for _, key in ipairs({ "rollsAutoClose", "rollsCloseAfter" }) do
        ns.OnSetting(key, function()
            decidedAt = nil
            if frame:IsShown() then Draw() end
        end)
    end
    ns.OnSetting("rollsScale", Place)
    ns.OnSetting("rollsTextSize", function()
        Resize()
        if frame:IsShown() then Draw() end
    end)
    ns.OnSetting("rollFrame", function(on)
        Game(not on)
        if not on then
            owed, chosen, pick = {}, {}, nil
            frame:Hide()
        end
    end)
    if ns.db.rollFrame then
        Game(false)
        -- rolls already open before a reload
        if GetActiveLootRollIDs then
            for _, id in ipairs(GetActiveLootRollIDs() or {}) do Owe(id) end
            if #owed > 0 then Show() end
        end
    end
end

-- The simulation's door: Use(source) puts its API in the game's place (it
-- answers the game's rolls through to the game), nil gives the game's back;
-- either way the simulated rolls (ids below 0) are forgotten, the real ones
-- kept. Start and Cancel act out START_LOOT_ROLL and CANCEL_LOOT_ROLL;
-- Redraw after the history moved.
local function Use(feed)
    api = feed or GAME
    for i = #owed, 1, -1 do if owed[i].id < 0 then table.remove(owed, i) end end
    for i = #chosen, 1, -1 do if chosen[i].roll.id < 0 then table.remove(chosen, i) end end
    if pick and pick < 0 then pick = nil end
    if frame and frame:IsShown() then
        if #owed == 0 and #chosen == 0 and not feed then frame:Hide() else Draw() end
    end
end

local function SimStart(id, total)
    Owe(id, total)
    Show()
end

local function SimCancel(id)
    Drop(id)
    if frame and frame:IsShown() then Draw() end
end

local function Redraw()
    if frame and frame:IsShown() then Draw() end
end

-- a kind's menu opened (nil: shut)
local function Menu(kind)
    openKind = kind
    if not kind and menu then menu:Hide() end
    Draw()
end


ns.rolls = { tabs = tabs, stamps = stamps, rows = rows, owed = function() return owed end,
    chosen = function() return chosen end, Draw = Draw, Close = Close, Choose = Choose, Dropped = Dropped, Drag = Drag,
    GAME = GAME, Use = Use, Start = SimStart, Cancel = SimCancel, Redraw = Redraw,
    Menu = Menu, cats = cats, menu = function() return menu end, Kind = function(info) return H.Kind(info) end,
    steps = function() return H.prev, H.next end, shownId = function() return H.shownId end,
    glow = function() return H.glow, H.glowOn, H.glowQ end, side = H.side,
    rail = function() return railMore end }
ns.On("PLAYER_LOGIN", function()
    Start()
    ns.rolls.frame, ns.rolls.top, ns.rolls.card, ns.rolls.head = frame, top, card, logHead
    ns.rolls.empty, ns.rolls.more, ns.rolls.linger = empty, more, linger
    ns.rolls.foot, ns.rolls.cleared, ns.rolls.sources = foot, cleared, sources
    ns.rolls.heads, ns.rolls.pane = heads, pane
end)

function ns.RollsShown() return frame ~= nil and frame:IsShown() end

function ns.ToggleRolls()
    if not frame then return end
    if frame:IsShown() then Close() else Show(true) end
end
