-- The Overview's head (professions/window.lua puts it over the cards): the
-- character's banner, its Alts button at its left (the realm's other
-- characters, counted; none: no button).
--
--   (the head)
--                      Level 60 Human Warrior
--                             <Guild>
--   (in the panel joined under the head, as the character window's name;
--   a profession's tab has its skill there: professions/crafting.lua)
--
-- The alts are what each character recorded of itself when it last
-- played (MedalUIDB.roster[realm][name]: class, level, primaries), so a
-- character appears once it has logged in with MedalUI. The Alts button
-- opens the characters' window on its Characters tab, the banner on the
-- playing character's Professions (detached: MedalUIDB.altPlace).
--
-- The window, a page a tab, the character in each page's band ("Level 60
-- Priest · last played 3 days ago"), what it recorded of itself
-- (professions/altdata.lua):
--   Characters   every character on the realm, the playing one first, then
--                the most recently played: its class, level, primaries,
--                when last played and its soonest cooldown; the one shown
--                marked; a click shows it, on its Professions
--   Professions  a bar a profession, then every recipe it knows, searched
--                by name (its output's quality colour; its tooltip)
--   Items        its bank and bags: a filter (the bags window's groups,
--                ns.ItemGroup; altItemsFilter), a search, and a list (a
--                line an item: Bank, Bags, All) or a grid (the bank's and
--                the bags' slots) (altItemsView); its money
--   Notes        a pad, saved as it is typed; any character's to write
local _, ns = ...
local Tr = ns.L

local W = ns.professions
local GOLD = ns.gold.light
local GOLD_D = ns.gold.dark
local CIRCLES = ns.CLASS_CIRCLES
local I = ns.iron           -- (2026-12-04, the user's pick B of /workspace/alts-iron-sheet.png) the window's iron

local function Realm() return GetRealmName and GetRealmName() or "?" end

local function Roster()
    MedalUIDB.roster = type(MedalUIDB.roster) == "table" and MedalUIDB.roster or {}
    local realm = Realm()
    MedalUIDB.roster[realm] = MedalUIDB.roster[realm] or {}
    return MedalUIDB.roster[realm]
end

-- this character, as its alts will read it
local function Record()
    if not MedalUIDB then return end
    local name = UnitName("player")
    if not name or ns.IsSecret(name) then return end
    local className, class = UnitClass("player")
    local primaries = {}
    -- (its callers' guard, here too: the bags' Characters opens it)
    local a, b
    if GetProfessions then a, b = GetProfessions() end
    for _, index in ipairs({ a or false, b or false }) do
        if index and GetProfessionInfo then
            local pname, icon, rank, max = GetProfessionInfo(index)
            table.insert(primaries, { name = pname, icon = icon, rank = rank, max = max })
        end
    end
    Roster()[name] = { class = class, className = className, level = UnitLevel("player"),
        primaries = primaries, seen = time and time() or 0 }
end
W.RecordAlt = Record

for _, e in ipairs({ "PLAYER_LOGIN", "SKILL_LINES_CHANGED", "PLAYER_LEVEL_UP" }) do
    ns.On(e, function() if GetProfessions then Record() end end)
end

-- the realm's other characters, most recently played first
function W.Alts()
    local out = {}
    local me = UnitName("player")
    for name, e in pairs(Roster()) do
        if name ~= me and type(e) == "table" then table.insert(out, { name = name, e = e }) end
    end
    table.sort(out, function(x, y)
        if (x.e.seen or 0) ~= (y.e.seen or 0) then return (x.e.seen or 0) > (y.e.seen or 0) end
        return x.name < y.name
    end)
    return out
end

local function Color(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    return c and { c.r, c.g, c.b } or ns.colors.text
end

local function ClassIcon(t, class)
    local coords = class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[class]
    t:SetTexture(CIRCLES)
    if coords then t:SetTexCoord(unpack(coords)) else t:SetTexCoord(0, 1, 0, 1) end
end

-- ----------------------------------------------------------- the window
-- A character's own window: detached, three pages, each with the
-- character in its band (name, level and class, when last played) and the
-- page's own line on the right. What it shows is what the character
-- recorded of itself (professions/altdata.lua, ns.alts); the playing
-- character's is read fresh as it opens.
local AW, shown, dirty
local roster                -- (below: the Characters page)
local Crafts                -- (below: the playing character's crafts)
local pages = {}
local SEARCH, SLOT, FOLD = 20, 37, 24
local TOOLBAR, SKILLS_TOP, COLUMN_GAP = 28, 8, 18 -- a page's strip; over the skills; between their columns

local function Ago(t)
    local d = (time and time() or 0) - (t or 0)
    if not t or t <= 0 then return nil end
    if d < 120 then return Tr["just now"] end
    if d < 7200 then return format(Tr["%d minutes ago"], d / 60) end
    if d < 172800 then return format(Tr["%d hours ago"], d / 3600) end
    return format(Tr["%d days ago"], d / 86400)
end

local function Data()
    if not shown then return {} end
    if shown.me then return ns.alts.Me() or {} end
    return ns.alts.Data(shown.name)
end

local function Quality(q)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    return c and { c.r, c.g, c.b } or ns.colors.text
end

-- an item's name, icon and quality; an item the client has not loaded yet
-- is asked for, and the page drawn again once it comes
local function Item(id)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if not name and GetItemInfo then name = GetItemInfo(id) end
    if not name and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    return name or format(Tr["Item %d"], id), icon, quality
end

-- A page's band: the character on the left, the page's line on the right.
-- On the foot plate: the words cut into it, the page's line in a recess.
local NOTE_RIGHT = 42                           -- its recess clear of the size grip on the plate's end
local function Band(page, band)
    page.who = I.Engrave(ns.Text(band, 13))
    page.who:SetPoint("LEFT", 14, 0)            -- in from the plate's end, as the note is from its other
    page.what = I.Engrave(ns.Text(band, 11))
    page.what:SetTextColor(unpack(ns.colors.dim))
    page.note = ns.Text(band, 11)
    page.note:SetPoint("RIGHT", -NOTE_RIGHT, 0)
    -- the line cut short (with an ellipsis) before the note's recess, not under it
    page.what:SetPoint("LEFT", page.who, "RIGHT", 10, 0)
    page.what:SetPoint("RIGHT", page.note, "LEFT", -18, 0)
    page.what:SetJustifyH("LEFT")
    page.what:SetWordWrap(false)
    page.note:SetTextColor(unpack(ns.colors.text))
    page.noteRecess = I.Recess(band, page.note, 16, "BACKGROUND", 1, 10, 3)
end

local function Who(page)
    local e = shown and shown.e or {}
    -- (2026-12-04, the user's) the head says whose page it is, but on
    -- the Characters page (everyone's): "Professions · Ahry"
    -- (every such page's at once: the head right as soon as one is picked)
    local name = shown and shown.name and shown.name:gsub("%-.*$", "")
    local changed
    for _, p in ipairs(pages) do
        if p ~= roster then
            local heading = name and (p.label .. "  \194\183  " .. name) or nil
            if p.heading ~= heading then p.heading, changed = heading, true end
        end
    end
    if changed then AW.Head() end
    page.who:SetText(shown and shown.name or "")
    page.who:SetTextColor(unpack(Color(e.class)))
    local when = shown and shown.me and Tr["playing now"] or Ago(e.seen)
    page.what:SetText(format(Tr["Level %d %s"], e.level or 0, e.className or "")
        .. (when and ("  \194\183  " .. (shown.me and when or format(Tr["last played %s"], when))) or ""))
end

-- A search box at a page's top.
local function Search(page, body, name, hint)
    local s = CreateFrame("EditBox", name, body, "SearchBoxTemplate")
    s:SetHeight(SEARCH)
    s:SetAutoFocus(false)
    if s.Instructions then s.Instructions:SetText(hint) end
    s:HookScript("OnTextChanged", function() page.Refresh() end)
    for _, k in ipairs({ "Left", "Right", "Middle" }) do
        if s[k] then s[k]:Hide() end
    end
    page.search = s
    return s
end

local function Words(page)
    local t = page.search and page.search:GetText() or ""
    return (t:lower():gsub("^%s+", ""):gsub("%s+$", ""))
end

-- pieces made as needed and kept, a pool a kind
local function Pool(page, kind, make)
    page.used[kind] = (page.used[kind] or 0) + 1
    page.parts[kind] = page.parts[kind] or {}
    local p = page.parts[kind][page.used[kind]]
    if not p then
        p = make()
        page.parts[kind][page.used[kind]] = p
    end
    p:Show()
    return p
end

local function Spare(page)
    for kind, list in pairs(page.parts) do
        for i = (page.used[kind] or 0) + 1, #list do list[i]:Hide() end
    end
end

-- an icon in its quality's edge
local function Icon(parent, size)
    local edge = parent:CreateTexture(nil, "BORDER")
    edge:SetSize(size, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", edge, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", edge, "BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return edge, icon
end

-- A heading across the list: its name in gold, a dim count after, and an
-- underline across (the Items' Bank and Bags, and the recipes'
-- professions, which fold)
local function Banded(r, sign)
    r:SetHeight(FOLD)
    r.line = r:CreateTexture(nil, "BORDER")
    r.line:SetPoint("BOTTOMLEFT", 8, 2)
    r.line:SetPoint("BOTTOMRIGHT", -8, 2)
    r.line:SetHeight(1)
    r.line:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.9)
    local x = 10
    if sign then
        r.sign = ns.Text(r, 14)
        r.sign:SetPoint("LEFT", x, 0)
        r.sign:SetTextColor(unpack(GOLD))
        x = x + 14
    end
    r.name = ns.Text(r, 13)
    r.name:SetPoint("LEFT", x, 0)
    r.name:SetTextColor(unpack(GOLD))
    r.count = ns.Text(r, 11)
    r.count:SetPoint("LEFT", r.name, "RIGHT", 6, 0)
    r.count:SetTextColor(unpack(ns.colors.dim))
    return r
end

local function Heading(page, text, count, y, width)
    local h = Pool(page, "heading", function() return Banded(CreateFrame("Frame", nil, page.child)) end)
    h.name:SetText(text)
    h.count:SetText(count or "")
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", 0, -y)
    h:SetWidth(width)
    return y + FOLD + 4
end

-- the list as wide as its scroll frame, before it is laid out
local function Width(page)
    local width = math.max(1, page.scroller.scroll:GetWidth() or 1)
    page.child:SetWidth(width)
    return width
end

local function Fit(page, y)
    page.child:SetSize(math.max(1, page.scroller.scroll:GetWidth() or 1), math.max(1, y))
    page.scroller.To(page.scroller.target, true)
end

-- ------------------------------------------------------ professions page
local prof = { key = "professions", label = Tr["Professions"], glyph = "profession", order = 1, flex = true,
    bandUsed = true, height = 120, used = {}, parts = {} }

local SKILL_ROW = 116          -- a medallion's cell: its dial, name, skill and recipes under it
-- (2026-12-04, the user's pick A of /workspace/alt-medals-sheet.png: "one
-- row of medallions with radial level progress, similar to the professions
-- window") a profession a medallion, shared across the row: its icon in a
-- ring, its skill in ticks round it lit clockwise from the top (the
-- professions window's secondaries, professions/window.lua), its name,
-- skill and recipes under it; its tooltip the same
local MEDAL_R, MEDAL_TOP = 44, 8
local DIAL_BOX, DIAL_STEPS = 64, 32     -- the ring's art: its box; the atlas's frames
local function SkillRow(page)
    return Pool(page, "skill", function()
        local r = CreateFrame("Frame", nil, page.skills)
        r:SetHeight(SKILL_ROW)
        r.icon = ns.window.Ring(r, MEDAL_R)
        r.icon:SetPoint("CENTER", r, "TOP", 0, -(MEDAL_TOP + 7 + MEDAL_R / 2))
        -- (2026-12-04, the user's pick B of /workspace/alt-rings-sheet.png: "a
        -- more modern/clean look") a dark channel round it, notched each
        -- tenth, a lit bar in it: art/window/gen_dial.py
        r.track = r:CreateTexture(nil, "ARTWORK", nil, 5)
        r.track:SetTexture(ns.media .. "window\\dial-track")
        r.track:SetSize(DIAL_BOX, DIAL_BOX)
        r.track:SetPoint("CENTER", r.icon)
        r.track:SetVertexColor(GOLD_D[1], GOLD_D[2], GOLD_D[3], 1)
        r.arc = r:CreateTexture(nil, "ARTWORK", nil, 6)
        r.arc:SetTexture(ns.media .. "window\\dial-arc")
        r.arc:SetSize(DIAL_BOX, DIAL_BOX)
        r.arc:SetPoint("CENTER", r.icon)
        r.arc:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
        r.name = ns.Text(r, 13)
        r.name:SetPoint("TOP", r.icon, "BOTTOM", 0, -12)
        r.value = ns.Text(r, 11)
        r.value:SetPoint("TOP", r.name, "BOTTOM", 0, -3)
        r.count = ns.Text(r, 10)
        r.count:SetPoint("TOP", r.value, "BOTTOM", 0, -2)
        r.count:SetTextColor(unpack(ns.colors.dim))
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(self)
            ns.window.Outside(self)
            GameTooltip:SetText(self.name:GetText() or "", GOLD[1], GOLD[2], GOLD[3])
            GameTooltip:AddLine(self.value:GetText() or "", 1, 1, 1)
            GameTooltip:AddLine(self.count:GetText() or "", unpack(ns.colors.dim))
            if self.cast then
                GameTooltip:AddLine(InCombatLockdown() and Tr["Not in combat."] or Tr["Click to open it."],
                    unpack(ns.colors.dim))
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- its frame of the atlas: k of DIAL_STEPS, 8 a row
        function r.Set(frac)
            local k = frac > 0 and math.max(1, math.floor(frac * DIAL_STEPS + 0.5)) or 0
            r.lit = k
            r.arc:SetShown(k > 0)
            if k > 0 then
                local l, t = ((k - 1) % 8) / 8, math.floor((k - 1) / 8) / (DIAL_STEPS / 8)
                r.arc:SetTexCoord(l, l + 1 / 8, t, t + 8 / DIAL_STEPS)
            end
        end
        return r
    end)
end

local RECIPE_ROW = 25
local function RecipeRow(page)
    return Pool(page, "recipe", function()
        -- (2026-12-04, the user's: its words larger)
        local r = CreateFrame("Button", nil, page.child)
        r:SetHeight(RECIPE_ROW - 1)
        r.edge, r.icon = Icon(r, 20)
        r.edge:SetPoint("LEFT", 8, 0)
        r.name = ns.Text(r, 14)
        r.name:SetPoint("LEFT", r.edge, "RIGHT", 9, 0)
        r.name:SetPoint("RIGHT", -4, 0)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r:SetScript("OnEnter", function(self)
            local rec = self.recipe
            if not rec then return end
            ns.window.Outside(self)
            if rec.item then GameTooltip:SetItemByID(rec.item) else GameTooltip:SetText(rec.name) end
            GameTooltip:AddLine(self.prof or "", unpack(ns.colors.dim))
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        -- (2026-11-22) the item it makes: Shift links it, Ctrl tries it on
        r:SetScript("OnClick", function(self) ns.ItemClick(self.recipe and self.recipe.item) end)
        return r
    end)
end

-- The professions folded on the Professions page (remembered by name,
-- altRecipesFolded)
local function Folded()
    local f = type(ns.db.altRecipesFolded) == "table" and ns.db.altRecipesFolded or {}
    ns.db.altRecipesFolded = f
    return f
end

local function FoldRow(page)
    return Pool(page, "fold", function()
        local r = Banded(CreateFrame("Button", nil, page.child), true)
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r:SetScript("OnClick", function(self)
            local f = Folded()
            f[self.prof] = not f[self.prof] or nil
            page.Refresh()
        end)
        return r
    end)
end

-- the recipes' orders: the list is kept by name
local SORTS = {
    { key = "name", label = Tr["Name"], tip = Tr["By name."] },
    { key = "quality", label = Tr["Quality"], tip = Tr["What they make, the best first."] },
    { key = "newest", label = Tr["Newest"], tip = Tr["The latest the game added, first."] },
}

-- (2026-12-04, the user's) what its Hide menu can hide: a recipe grey when
-- its professions were last read (no skill-up), and one whose item needs a
-- higher level than the character has (the item's level, once loaded)
local TRIVIAL = 3                       -- Enum.TradeskillRelativeDifficulty.Trivial
local HIDES = {
    { key = "grey", label = Tr["Grey recipes"],
        tip = Tr["Recipes that no longer give a skill-up, as when its professions were last opened."] },
    { key = "level", label = Tr["Above its level"],
        tip = Tr["Recipes whose item needs a higher level than it has."] },
}
local function Hidden()
    local h = type(ns.db.altRecipesHide) == "table" and ns.db.altRecipesHide or {}
    ns.db.altRecipesHide = h
    return h
end
local function ItemLevel(id)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local level = get and select(5, get(id))
    return type(level) == "number" and not ns.IsSecret(level) and level or nil
end
local function Hides(rec, hide, level)
    if hide.grey and rec.difficulty == TRIVIAL then return true end
    if hide.level and rec.item and level then
        local need = ItemLevel(rec.item)
        if need and need > level then return true end
    end
    return false
end

local function Sorted(list, how)
    local out = {}
    for i, rec in ipairs(list) do out[i] = rec end
    if how == "quality" then
        local q = {}
        for _, rec in ipairs(out) do q[rec] = rec.item and select(3, Item(rec.item)) or -1 end
        table.sort(out, function(x, y)
            if q[x] ~= q[y] then return q[x] > q[y] end
            return x.name < y.name
        end)
    elseif how == "newest" then
        table.sort(out, function(x, y) return (x.id or 0) > (y.id or 0) end)
    end
    return out
end

-- the skills, two a row, primaries first (as recorded); the block's height
-- (2026-12-04, the user's: "make the medallions clickable to shortcut to
-- their windows", the playing character's) its professions that craft, by
-- name: the spell that opens each (professions/window.lua's W.Learned)
function Crafts()
    local out = {}
    if not W.Learned then return out end
    local ok, learned = pcall(W.Learned)
    for _, p in ipairs(ok and learned or {}) do
        if p.name and p.crafts and p.spell then out[p.name] = p end
    end
    return out
end

-- The medallions' casts: a secure button each over the playing character's
-- that craft, on the window's layer (never anchored to the window: placed
-- over it by numbers, ns.window.Over), out of combat and while the page
-- shows; a click casts the profession, which opens it (in the professions
-- window). Gone while the window is dragged, back where it stops.
local layer
local function Casts()
    if not layer or InCombatLockdown() then return end
    local n = 0
    local on = AW and AW.window:IsShown() and AW.Current() == prof and shown and shown.me
    if on then
        for _, r in ipairs(prof.parts.skill or {}) do
            if r:IsShown() and r.cast then
                n = n + 1
                local b = layer.buttons[n]
                if not b then
                    b = CreateFrame("Button", nil, layer, "SecureActionButtonTemplate")
                    b:RegisterForClicks("AnyUp", "AnyDown")
                    b:SetAttribute("type", "spell")
                    b.lit = b:CreateTexture(nil, "HIGHLIGHT")
                    b.lit:SetTexture(ns.media .. "strips\\round")
                    b.lit:SetBlendMode("ADD")
                    b.lit:SetAllPoints()
                    b.lit:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.18)
                    b:SetScript("OnEnter", function(self)
                        if self.cell then self.cell:GetScript("OnEnter")(self.cell) end
                    end)
                    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
                    layer.buttons[n] = b
                end
                b.cell = r
                b:SetAttribute("spell", r.cast)
                b:SetShown(AW.Over(b, r.icon))
            end
        end
    end
    for i = n + 1, #layer.buttons do
        local b = layer.buttons[i]
        b.cell = nil
        b:SetAttribute("spell", nil)
        b:Hide()
    end
    if n > 0 then
        RegisterStateDriver(layer, "visibility", "[combat] hide; show")
    else
        UnregisterStateDriver(layer, "visibility")
        layer:Hide()
    end
end
function prof.Showing() Casts() end

local function Skills(page, skills, recipes)
    -- (before the block is laid out, the window's width less its insets)
    local across = page.skills:GetWidth() or 0
    if across < 2 then across = (AW.window:GetWidth() or 0) - 2 * ns.window.pad end
    local cell = across / math.max(1, #skills)
    for i, s in ipairs(skills) do
        local r = SkillRow(page)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", (i - 1) * cell, 0)
        r:SetWidth(math.max(1, cell))
        r.icon:SetTexture(s.icon)
        r.name:SetText(s.name or "")
        r.name:SetTextColor(unpack(GOLD))
        r.Set(math.min(1, (s.rank or 0) / math.max(1, s.max or 1)))
        r.value:SetText(format("%d / %d", s.rank or 0, s.max or 0))
        local known = recipes[s.name]
        r.count:SetText(known and ns.Plural(#known, format(Tr["%d |4recipe:recipes;"], #known)) or Tr["No recipes"])
        local mine = shown and shown.me and Crafts()[s.name]
        r.cast = mine and mine.spell or nil
    end
    local none = Pool(page, "none", function()
        local t = ns.Text(page.skills, 11)
        t:SetPoint("TOPLEFT", 2, -SKILLS_TOP)
        t:SetTextColor(unpack(ns.colors.dim))
        t:SetText(Tr["No professions recorded."])
        return t
    end)
    none:SetShown(#skills == 0)
    local tall = SKILL_ROW
    if #skills == 0 then tall = SKILLS_TOP + 24 end
    page.skills:SetHeight(tall)
    page.strip.At(tall)
end

function prof.Draw()
    local page, d = prof, Data()
    page.used = {}
    local skills = d.skills or {}
    local recipes = type(d.recipes) == "table" and d.recipes or {}
    Skills(page, skills, recipes)
    local width = Width(page)
    local y = 4
    -- the recipes under their professions' headings, the search's words in
    -- their names: a search opens every heading it finds recipes under
    local words, any, names = Words(page), false, {}
    local folded, how = Folded(), ns.db.altRecipesSort or "name"
    local hide, level = Hidden(), shown and shown.e and shown.e.level
    page.sort.Draw()
    page.hide.Draw()
    Casts()
    for name in pairs(recipes) do table.insert(names, name) end
    table.sort(names)
    for _, name in ipairs(names) do
        local found = {}
        for _, rec in ipairs(recipes[name]) do
            if (words == "" or rec.name:lower():find(words, 1, true)) and not Hides(rec, hide, level) then
                table.insert(found, rec)
            end
        end
        if #found > 0 then
            local shut = folded[name] and words == ""
            local h = FoldRow(page)
            h.prof = name
            h:ClearAllPoints()
            h:SetPoint("TOPLEFT", 0, -y)
            h:SetWidth(width)
            h.sign:SetText(shut and "+" or "-")
            h.name:SetText(name)
            h.count:SetText(#found == #recipes[name] and format("(%d)", #found)
                or format(Tr["(%d of %d)"], #found, #recipes[name]))
            -- hiding the grey, but none of this one's recorded yet (its window
            -- not opened since they were): it says so
            if hide.grey then
                local known = false
                for _, rec in ipairs(recipes[name]) do if rec.difficulty then known = true end end
                if not known then
                    h.count:SetText(h.count:GetText() .. "  |cff8a8478\194\183  " .. Tr["open it once to hide its grey"] .. "|r")
                end
            end
            y = y + FOLD + 2
            if not shut then
                for _, rec in ipairs(Sorted(found, how)) do
                    local r = RecipeRow(page)
                    r.recipe, r.prof = rec, name
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", 0, -y)
                    r:SetWidth(width)
                    r.icon:SetTexture(rec.icon)
                    local quality
                    if rec.item then quality = select(3, Item(rec.item)) end
                    local c = Quality(quality)
                    r.edge:SetColorTexture(c[1], c[2], c[3], 1)
                    r.name:SetText(rec.name)
                    r.name:SetTextColor(c[1], c[2], c[3])
                    y = y + RECIPE_ROW
                end
                y = y + 4
            end
            any = true
        end
    end
    if not any then
        local t = Pool(page, "empty", function()
            local e = ns.Text(page.child, 11)
            e:SetTextColor(unpack(ns.colors.dim))
            return e
        end)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", 8, -y)
        t:SetText(#names == 0 and format(Tr["Open the professions on %s to record its recipes."], shown.name)
            or Tr["No recipe has those words."])
        y = y + 20
    end
    Spare(page)
    Fit(page, y + 4)
    -- (2026-12-04, the user's: when its recipes were recorded, removed)
    page.note:SetText("")
end

-- ----------------------------------------------------------- items page
local items = { key = "items", label = Tr["Items"], glyph = "view-groups", order = 2, flex = true,
    bandUsed = true, height = 120, used = {}, parts = {} }
local FILTERS = {
    { key = "all", label = Tr["All"] }, { key = "equipment", label = Tr["Equipment"] },
    { key = "consumable", label = Tr["Consumables"] }, { key = "trade", label = Tr["Trade goods"] },
    { key = "quest", label = Tr["Quest"] }, { key = "other", label = Tr["Other"] }, { key = "junk",
        label = Tr["Junk"] },
}

-- the items kept, with their counts in the bank and the bags, that the
-- filter and the search let through, by name
local function Kept(d)
    local filter, words = ns.db.altItemsFilter or "all", Words(items)
    local all = {}
    for _, where in ipairs({ "bank", "bags" }) do
        for id, n in pairs(type(d[where]) == "table" and d[where] or {}) do
            all[id] = all[id] or { id = id, bank = 0, bags = 0 }
            all[id][where] = n
        end
    end
    local out = {}
    for id, it in pairs(all) do
        it.name, it.icon, it.quality = Item(id)
        if (filter == "all" or ns.ItemGroup(id, it.quality) == filter)
            and (words == "" or it.name:lower():find(words, 1, true)) then
            table.insert(out, it)
        end
    end
    table.sort(out, function(x, y)
        if x.name ~= y.name then return x.name < y.name end
        return x.id < y.id
    end)
    return out
end

local function ItemTip(self)
    local it = self.it
    if not it then return end
    ns.window.Outside(self)
    GameTooltip:SetItemByID(it.id)
    GameTooltip:AddLine(format(Tr["Bank %d  \194\183  Bags %d"], it.bank, it.bags), unpack(GOLD))
    GameTooltip:Show()
end

local function ListRow(page)
    return Pool(page, "row", function()
        local r = CreateFrame("Button", nil, page.child)
        r:SetHeight(22)
        r.edge, r.icon = Icon(r, 20)
        r.edge:SetPoint("LEFT", 4, 0)
        r.name = ns.Text(r, 12)
        r.name:SetPoint("LEFT", r.edge, "RIGHT", 8, 0)
        r.name:SetPoint("RIGHT", -160, 0)
        r.name:SetJustifyH("LEFT")
        r.name:SetWordWrap(false)
        r.cols = {}
        for i, x in ipairs({ -110, -58, -4 }) do
            local t = ns.Text(r, 11)
            t:SetPoint("RIGHT", x, 0)
            r.cols[i] = t
        end
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r:SetScript("OnEnter", ItemTip)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(self) ns.ItemClick(self.it and self.it.id) end)
        return r
    end)
end

local function Slot(page)
    return Pool(page, "slot", function()
        local b = CreateFrame("Button", nil, page.child)
        b:SetSize(SLOT, SLOT)
        b.edge, b.icon = Icon(b, SLOT)
        b.edge:SetPoint("TOPLEFT")
        b.count = ns.Text(b, 11)
        b.count:SetPoint("BOTTOMRIGHT", -2, 2)
        local glow = b:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.12)
        b:SetScript("OnEnter", ItemTip)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("OnClick", function(self) ns.ItemClick(self.it and self.it.id) end)
        return b
    end)
end

local function Dash(n) return n > 0 and tostring(n) or "\226\128\148" end

function items.Draw()
    local page, d = items, Data()
    page.used = {}
    local width = Width(page)
    local list = Kept(d)
    local y = 4
    local grid = ns.db.altItemsView == "grid"
    if grid then
        local across = math.max(1, math.floor((width - 8 + 4) / (SLOT + 4)))
        for _, where in ipairs({ { "bank", Tr["Bank"] }, { "bags", Tr["Bags"] } }) do
            local here = {}
            for _, it in ipairs(list) do if it[where[1]] > 0 then table.insert(here, it) end end
            y = Heading(page, where[2], format("(%d)", #here), y, width)
            for i, it in ipairs(here) do
                local b = Slot(page)
                b.it = it
                local c = Quality(it.quality)
                b.edge:SetColorTexture(c[1], c[2], c[3], 1)
                b.icon:SetTexture(it.icon)
                local n = it[where[1]]
                b.count:SetText(n > 1 and n or "")
                b:ClearAllPoints()
                local col, row = (i - 1) % across, math.floor((i - 1) / across)
                b:SetPoint("TOPLEFT", 6 + col * (SLOT + 4), -(y + row * (SLOT + 4)))
            end
            y = y + math.ceil(#here / across) * (SLOT + 4) + 8
        end
    else
        local head = Pool(page, "cols", function()
            local f = CreateFrame("Frame", nil, page.child)
            f:SetHeight(18)
            f.cols = {}
            for i, x in ipairs({ { -110, Tr["Bank"] }, { -58, Tr["Bags"] }, { -4, Tr["All"] } }) do
                local t = ns.Text(f, 10)
                t:SetPoint("RIGHT", x[1], 0)
                t:SetText(x[2])
                t:SetTextColor(unpack(ns.colors.dim))
                f.cols[i] = t
            end
            return f
        end)
        head:ClearAllPoints()
        head:SetPoint("TOPLEFT", 0, -y)
        head:SetWidth(width)
        y = y + 20
        for _, it in ipairs(list) do
            local r = ListRow(page)
            r.it = it
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", 0, -y)
            r:SetWidth(width)
            local c = Quality(it.quality)
            r.edge:SetColorTexture(c[1], c[2], c[3], 1)
            r.icon:SetTexture(it.icon)
            r.name:SetText(it.name)
            r.name:SetTextColor(c[1], c[2], c[3])
            r.cols[1]:SetText(Dash(it.bank))
            r.cols[2]:SetText(Dash(it.bags))
            r.cols[3]:SetText(it.bank + it.bags)
            r.cols[3]:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
            y = y + 24
        end
    end
    if #list == 0 then
        local t = Pool(page, "empty", function()
            local e = ns.Text(page.child, 11)
            e:SetTextColor(unpack(ns.colors.dim))
            return e
        end)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", 8, -y)
        t:SetText((d.bags or d.bank) and Tr["Nothing here."] or format(Tr["Log in on %s to record its items."],
            shown.name))
        y = y + 20
    end
    Spare(page)
    Fit(page, y + 4)
    -- its money (2026-12-04, the user's: when its bank was seen, removed)
    local money = d.money and GetCoinTextureString and GetCoinTextureString(d.money) or nil
    page.note:SetText(money or "")
    page.filters:Fill(page.FilterItems())
    page.view:Set("list", { selected = not grid })
    page.view:Set("grid", { selected = grid })
end

function items.FilterItems()
    local out = {}
    for _, f in ipairs(FILTERS) do
        local on = (ns.db.altItemsFilter or "all") == f.key
        table.insert(out, { key = f.key, label = f.label, group = "f", selected = on,
            click = function()
                ns.db.altItemsFilter = f.key
                items.Refresh()
            end })
    end
    return out
end

-- ----------------------------------------------------------- notes page
local notes = { key = "notes", label = Tr["Notes"], glyph = "edit", order = 3, flex = true,
    bandUsed = true, height = 120, used = {}, parts = {} }

local function NotesFit()
    local box, s = notes.box, notes.scroller
    local width = math.max(1, s.scroll:GetWidth() or 1)
    notes.measure:SetWidth(math.max(1, width - 12))
    notes.measure:SetText(box:GetText() or "")
    local tall = math.max(s.scroll:GetHeight() or 0, (notes.measure:GetStringHeight() or 0) + 16, 1)
    s.child:SetSize(width, tall)
    box:SetSize(width, tall)
    s.To(s.target, true)
end

-- (2026-12-04, the user's pick A of /workspace/notes-tabs-sheet.png: "its
-- own tabs, similar to Windows' notepad") its notes, a tab each over the
-- pad: the open one a lighter panel joined to the pad under it, a line in
-- the theme's colour along its top, the others' words dim with a hairline
-- between them; each tab's words its note's first line (NOTE_TITLE
-- characters, then an ellipsis), a cross that deletes it (asked first: the
-- last one deleted leaves an empty one), and + for a new note. Too many for
-- the row, they share it. Saved as d.notes = { text, ... } (a character's
-- one note of before kept as its first) and d.notesAt, the open one.
local NOTE_TAB, NOTE_TAB_W, NOTE_TAB_LEAST, NOTE_TITLE, NOTE_PLUS = 26, 150, 64, 20, 26
local PAD_INK = { 0.173, 0.157, 0.149, 0.92 }
local HAIR_NOTE = { 0.31, 0.29, 0.27, 1 }
local function Clip(text, n)
    local out, count = {}, 0
    for ch in text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        count = count + 1
        if count > n then return table.concat(out) .. "\226\128\166" end
        out[count] = ch
    end
    return table.concat(out)
end
local function Notes(d)
    if type(d.notes) ~= "table" then d.notes = { type(d.notes) == "string" and d.notes or "" } end
    if #d.notes == 0 then d.notes[1] = "" end
    d.notesAt = math.max(1, math.min(#d.notes, tonumber(d.notesAt) or 1))
    return d.notes, d.notesAt
end
local function NoteTitle(text)
    local first = ((text or ""):match("^%s*([^\n]*)") or ""):gsub("%s+$", "")
    return first ~= "" and Clip(first, NOTE_TITLE) or Tr["New note"]
end

local NoteTabs, OpenNote
local function NoteTab(i)
    local page = notes
    local t = page.noteTabs[i]
    if t then return t end
    t = CreateFrame("Button", nil, page.tabRow)
    t:SetHeight(NOTE_TAB)
    t.panel = t:CreateTexture(nil, "BACKGROUND")
    t.panel:SetAllPoints()
    t.panel:SetColorTexture(unpack(PAD_INK))
    t.line = t:CreateTexture(nil, "BORDER")
    t.line:SetPoint("TOPLEFT", 4, 0)
    t.line:SetPoint("TOPRIGHT", -4, 0)
    t.line:SetHeight(2)
    t.line:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
    t.sep = t:CreateTexture(nil, "BORDER")
    t.sep:SetSize(1, 14)
    t.sep:SetPoint("RIGHT", 0, 0)
    t.sep:SetColorTexture(unpack(HAIR_NOTE))
    local glow = t:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetColorTexture(1, 1, 1, 0.05)
    t.word = ns.Text(t, 12)
    t.word:SetPoint("LEFT", 10, 0)
    t.word:SetPoint("RIGHT", -24, 0)
    t.word:SetJustifyH("LEFT")
    t.word:SetWordWrap(false)
    t.close = CreateFrame("Button", nil, t)
    t.close:SetSize(16, 16)
    t.close:SetPoint("RIGHT", -5, 0)
    t.close.icon = t.close:CreateTexture(nil, "ARTWORK")
    t.close.icon:SetSize(9, 9)
    t.close.icon:SetPoint("CENTER")
    t.close.icon:SetTexture(ns.media .. "strips\\close")
    t.close:SetScript("OnEnter", function(self)
        self.icon:SetVertexColor(1, 1, 1, 1)
        ns.Tip(self, ns.window.OutsideTop, { title = Tr["Delete this note."] })
    end)
    t.close:SetScript("OnLeave", function(self)
        local c = self:GetParent().on and ns.colors.text or ns.colors.dim
        self.icon:SetVertexColor(c[1], c[2], c[3], 1)
        GameTooltip:Hide()
    end)
    t.close:SetScript("OnClick", function(self)
        local tab, d = self:GetParent(), Data()
        local list = Notes(d)
        local i = tab.index
        page.confirm.Open(tab, format(Tr["Delete \226\128\156%s\226\128\157?"], NoteTitle(list[i])),
            Tr["Its text goes with it."], function()
                local at = d.notesAt
                table.remove(list, i)
                if #list == 0 then list[1] = "" end
                if i < at then at = at - 1 end
                d.notesAt = math.max(1, math.min(#list, at))
                page.box:ClearFocus()
                page.box:SetText(list[d.notesAt])
                NotesFit()
                NoteTabs()
            end)
    end)
    t:SetScript("OnClick", function(self) OpenNote(self.index) end)
    page.noteTabs[i] = t
    return t
end

function NoteTabs()
    local page = notes
    local list, at = Notes(Data())
    local width = page.tabRow:GetWidth() or 0
    local each, total = {}, 0
    for i, text in ipairs(list) do
        local t = NoteTab(i)
        t.index = i
        t.word:SetText(NoteTitle(text))
        each[i] = math.min(NOTE_TAB_W, math.ceil(t.word:GetStringWidth() or 0) + 40)
        total = total + each[i]
    end
    local room = width - NOTE_PLUS - 6
    if total > room and room > 0 then
        local share = math.max(NOTE_TAB_LEAST, math.floor(room / #list))
        for i in ipairs(each) do each[i] = math.min(each[i], share) end
    end
    local x = 0
    for i = 1, #list do
        local t, on = page.noteTabs[i], i == at
        t.on = on
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", x, 0)
        t:SetWidth(each[i])
        t.panel:SetShown(on)
        t.line:SetShown(on)
        t.sep:SetShown(not on and i + 1 ~= at and i < #list)
        local c = on and ns.colors.text or ns.colors.dim
        t.word:SetTextColor(c[1], c[2], c[3])
        t.close.icon:SetVertexColor(c[1], c[2], c[3], 1)
        t:Show()
        x = x + each[i]
    end
    for i = #list + 1, #page.noteTabs do page.noteTabs[i]:Hide() end
    page.plus:ClearAllPoints()
    page.plus:SetPoint("LEFT", page.tabRow, "LEFT", x + 4, 0)
end

-- a note's tab: its text in the pad, the pad at its top
function OpenNote(i)
    local d = Data()
    local list = Notes(d)
    d.notesAt = math.max(1, math.min(#list, i))
    notes.box:ClearFocus()
    notes.box:SetText(list[d.notesAt])
    notes.scroller.To(0, true)
    NotesFit()
    NoteTabs()
end

function notes.Draw()
    local list, at = Notes(Data())
    -- (while it is being typed in, what is shown is what is saved)
    if not notes.box:HasFocus() then notes.box:SetText(list[at]) end
    NotesFit()
    NoteTabs()
    notes.note:SetText(Tr["Saved as you type"])
end

-- the Characters page (drawn below)
roster = { key = "roster", label = Tr["Characters"], glyph = "social", order = 0, flex = true,
    bandUsed = true, height = 120, used = {}, parts = {} }

local function Build(page)
    return function(body, _, band)
        Band(page, band)
        if page == notes then
            -- its tabs over the pad (NoteTabs), in from the ink's edge as the strips are
            local inn = ns.window.ironIn - ns.window.pad
            page.noteTabs = {}
            page.tabRow = CreateFrame("Frame", nil, body)
            page.tabRow:SetPoint("TOPLEFT", inn, 0)
            page.tabRow:SetPoint("TOPRIGHT", -inn, 0)
            page.tabRow:SetHeight(NOTE_TAB)
            page.tabRow:SetScript("OnSizeChanged", function() if shown then NoteTabs() end end)
            page.plus = CreateFrame("Button", nil, page.tabRow)
            page.plus:SetSize(NOTE_PLUS, NOTE_TAB)
            page.plus.word = ns.Text(page.plus, 17)
            page.plus.word:SetPoint("CENTER", 0, 1)
            page.plus.word:SetText("+")
            page.plus.word:SetTextColor(unpack(ns.colors.dim))
            local lit = page.plus:CreateTexture(nil, "HIGHLIGHT")
            lit:SetAllPoints()
            lit:SetColorTexture(1, 1, 1, 0.05)
            page.plus:SetScript("OnClick", function()
                local d = Data()
                local list = Notes(d)
                table.insert(list, "")
                OpenNote(#list)
                page.box:SetFocus()
            end)
            page.plus:SetScript("OnEnter", function(self)
                ns.Tip(self, ns.window.OutsideTop, { title = Tr["A new note."] })
            end)
            page.plus:SetScript("OnLeave", function() GameTooltip:Hide() end)
            page.confirm = I.Confirm{ name = "MedalUIAltNoteDelete", yes = DELETE or Tr["Delete"],
                no = CANCEL or Tr["Cancel"] }
            -- the pad: the open tab's panel going on under it
            local pad = CreateFrame("Frame", nil, body)
            pad:SetPoint("TOPLEFT", page.tabRow, "BOTTOMLEFT")
            pad:SetPoint("BOTTOMRIGHT", -inn, 0)
            pad.ink = pad:CreateTexture(nil, "BACKGROUND")
            pad.ink:SetAllPoints()
            pad.ink:SetColorTexture(unpack(PAD_INK))
            page.pad = pad
            body = pad
            page.scroller = ns.window.Scroller(pad, 10)
            local box = CreateFrame("EditBox", nil, page.scroller.child)
            box:SetMultiLine(true)
            box:SetAutoFocus(false)
            box:SetMaxLetters(0)
            box:SetFontObject(ChatFontNormal)
            box:SetTextColor(1, 1, 1)
            box:SetTextInsets(6, 6, 6, 6)
            box:SetPoint("TOPLEFT")
            box:SetScript("OnEscapePressed", box.ClearFocus)
            box:SetScript("OnTextChanged", function(self, user)
                if user and shown then
                    local d = shown.me and ns.alts.Me() or ns.alts.Data(shown.name)
                    if d then
                        local list, at = Notes(d)
                        local was = NoteTitle(list[at])
                        list[at] = self:GetText()
                        if NoteTitle(list[at]) ~= was then NoteTabs() end
                    end
                end
                NotesFit()
            end)
            -- the caret: drawn here, as the game shows none in the pad; it
            -- blinks while the pad has focus, steady for a moment after a move.
            -- The game gives the cursor from the text's corner, inside the
            -- insets, and the line's height (the font's size is the letters')
            local INSET = 6
            local caret = box:CreateTexture(nil, "OVERLAY")
            caret:SetColorTexture(1, 1, 1, 0.9)
            caret:SetSize(1, ChatFontNormal and select(2, ChatFontNormal:GetFont()) or 14)
            caret:SetPoint("TOPLEFT", INSET, -INSET)
            caret:Hide()
            local blink = 0
            local function Blink(_, elapsed)
                blink = blink + elapsed
                caret:SetShown(blink % 1 < 0.5)
            end
            box:SetScript("OnEditFocusGained", function()
                blink = 0
                caret:Show()
                box:SetScript("OnUpdate", Blink)
            end)
            box:SetScript("OnEditFocusLost", function()
                box:SetScript("OnUpdate", nil)
                caret:Hide()
            end)
            local atX, atY
            box:SetScript("OnCursorChanged", function(_, x, y, _, h)
                -- (it fires as the pad resizes too: only a move restarts the blink)
                if x ~= atX or y ~= atY then
                    atX, atY = x, y
                    caret:SetPoint("TOPLEFT", INSET + x, y - INSET)
                    blink = 0
                    if box:HasFocus() then caret:Show() end
                end
                local s, view = page.scroller, page.scroller.scroll:GetHeight() or 0
                if -y < s.target then s.To(-y, true) elseif -y + h > s.target + view then s.To(-y + h - view, true) end
            end)
            -- a click anywhere on the pad starts typing
            body:EnableMouse(true)
            body:SetScript("OnMouseDown", function() box:SetFocus() end)
            page.box, page.caret = box, caret
            page.measure = page.scroller.child:CreateFontString(nil, "ARTWORK")
            page.measure:SetFontObject(ChatFontNormal)
            page.measure:SetJustifyH("LEFT")
            page.measure:SetWordWrap(true)
            page.measure:SetNonSpaceWrap(true)
            page.measure:Hide()
            return
        end
        local strip
        if page == roster then
            strip = ns.window.Strip(body, TOOLBAR, 0)
            local title = ns.Text(strip, 13)
            title:SetPoint("LEFT", 12, 0)
            title:SetTextColor(unpack(GOLD))
            title:SetText(Tr["Characters"])
            page.realm = ns.Text(strip, 10)
            page.realm:SetPoint("RIGHT", -12, 0)
            page.realm:SetTextColor(unpack(ns.colors.dim))
            page.realm:SetText(format(Tr["Realm: %s"], Realm()))
        elseif page == items then
            -- the filters across the first strip; the search and the view
            -- in the second
            local first = ns.window.Strip(body, TOOLBAR, 0)
            -- (each word's room tighter: the seven across the ink, narrower than the window)
            page.filters = ns.window.Segments(first, { height = TOOLBAR - 2, fit = true, size = 11, soft = "open",
                room = 12, items = page.FilterItems() })
            page.filters:SetPoint("LEFT", 0, 0)
            strip = ns.window.Strip(body, TOOLBAR, TOOLBAR - 1)
            page.view = ns.window.Segments(strip, { height = TOOLBAR - 2, fit = true, soft = "open", items = {
                { key = "list", label = Tr["List"], icon = "view-groups", group = "v",
                    tip = function() return Tr["A line an item."] end, click = function()
                        ns.db.altItemsView = "list"
                        page.Refresh()
                    end },
                { key = "grid", label = Tr["Grid"], icon = "view-grid", group = "v",
                    tip = function() return Tr["Slots, bank and bags."] end, click = function()
                        ns.db.altItemsView = "grid"
                        page.Refresh()
                    end },
            } })
            page.view:SetPoint("RIGHT", 0, 0)
            local s = Search(page, strip, "MedalUIAltItemsSearch", Tr["Search its items"])
            s:SetPoint("LEFT", 12, 0)
            s:SetPoint("RIGHT", page.view, "LEFT", -10, 0)
        else
            -- the skills over the recipes' strip: its name, its search and
            -- its sorts, over the professions' headings
            page.skills = CreateFrame("Frame", nil, body)
            page.skills:SetPoint("TOPLEFT", 0, 0)
            page.skills:SetPoint("TOPRIGHT", 0, 0)
            page.skills:SetHeight(1)
            strip = ns.window.Strip(body, TOOLBAR, 0)
            page.strip = strip
            local title = ns.Text(strip, 13)
            title:SetPoint("LEFT", 12, 0)
            title:SetTextColor(unpack(GOLD))
            title:SetText(Tr["Recipes"])
            local bar = strip:CreateTexture(nil, "BORDER")
            bar:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.6)
            bar:SetSize(1, TOOLBAR - 12)
            bar:SetPoint("LEFT", title, "RIGHT", 10, 0)
            -- (2026-12-04, the user's pick B of /workspace/recipe-drops-sheet.png)
            -- its sorts in one dropdown, and what it hides in another beside it
            page.hide = I.Drop(strip, { width = 92, title = Tr["Hide recipes"], name = "MedalUIAltRecipesHide",
                Text = function()
                    local n = 0
                    for _, o in ipairs(HIDES) do if Hidden()[o.key] then n = n + 1 end end
                    return n > 0 and format("%s  (%d)", Tr["Hide"], n) or Tr["Hide"]
                end,
                Items = function()
                    -- (grey: nothing recorded of it until its professions are next opened)
                    local known = false
                    for _, list in pairs(type(Data().recipes) == "table" and Data().recipes or {}) do
                        for _, rec in ipairs(list) do if rec.difficulty then known = true end end
                    end
                    local out = {}
                    for _, o in ipairs(HIDES) do
                        local label, tip = o.label, o.tip
                        if o.key == "grey" and not known then
                            label = label .. "  |cff8a8478" .. Tr["(not recorded)"] .. "|r"
                            tip = tip .. " " .. Tr["Open its professions once to record which they are."]
                        end
                        table.insert(out, { label = label, tip = tip, on = Hidden()[o.key], Click = function()
                            Hidden()[o.key] = not Hidden()[o.key] or nil
                            page.Refresh()
                        end })
                    end
                    return out
                end })
            page.hide:SetPoint("RIGHT", -3, 0)
            page.sort = I.Drop(strip, { width = 124, lead = Tr["Sort:"], title = Tr["Sort recipes"],
                name = "MedalUIAltRecipesSort",
                Text = function()
                    local how = ns.db.altRecipesSort or "name"
                    for _, o in ipairs(SORTS) do if o.key == how then return o.label end end
                    return SORTS[1].label
                end,
                Items = function()
                    local out, how = {}, ns.db.altRecipesSort or "name"
                    for _, o in ipairs(SORTS) do
                        table.insert(out, { label = o.label, tip = o.tip, on = how == o.key, shut = true,
                            Click = function()
                                ns.db.altRecipesSort = o.key
                                page.Refresh()
                            end })
                    end
                    return out
                end })
            page.sort:SetPoint("RIGHT", page.hide, "LEFT", -6, 0)
            local s = Search(page, strip, "MedalUIAltRecipesSearch", Tr["Search its recipes"])
            s:SetPoint("LEFT", bar, "RIGHT", 10, 0)
            s:SetPoint("RIGHT", page.sort, "LEFT", -10, 0)
        end
        -- the list under the strip, edge to edge as it is
        local holder = CreateFrame("Frame", nil, body)
        holder:SetPoint("TOPLEFT", strip, "BOTTOMLEFT", 0, 0)
        -- (to the ink's edge: the window is iron, its page in from its sides)
        holder:SetPoint("BOTTOMRIGHT", ns.window.pad - ns.window.ironIn, 0)
        page.scroller = ns.window.Scroller(holder, 10)
        page.child = page.scroller.child
        holder:EnableMouseWheel(true)
        holder:SetScript("OnMouseWheel", function(_, delta) page.scroller.To(page.scroller.target - delta * 60) end)
    end
end

-- ------------------------------------------------------- characters page
local CHAR_ROW, RING = 42, 24

local function CharRow(page)
    return Pool(page, "char", function()
        local r = CreateFrame("Button", nil, page.child)
        r:SetHeight(CHAR_ROW - 2)
        r.mark = r:CreateTexture(nil, "BACKGROUND")
        r.mark:SetAllPoints()
        r.mark:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.3)
        r.edge = r:CreateTexture(nil, "BORDER")
        r.edge:SetPoint("TOPLEFT")
        r.edge:SetPoint("BOTTOMLEFT")
        r.edge:SetWidth(3)
        r.edge:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 1)
        r.line = r:CreateTexture(nil, "BORDER")
        r.line:SetPoint("BOTTOMLEFT", 10, -1)
        r.line:SetPoint("BOTTOMRIGHT", -10, -1)
        r.line:SetHeight(1)
        r.line:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.35)
        local glow = r:CreateTexture(nil, "HIGHLIGHT")
        glow:SetAllPoints()
        glow:SetColorTexture(1, 1, 1, 0.06)
        r.class = r:CreateTexture(nil, "ARTWORK")
        r.class:SetSize(RING, RING)
        r.class:SetPoint("LEFT", 12, 0)
        r.name = ns.Text(r, 13)
        r.name:SetPoint("TOPLEFT", 12 + RING + 10, -5)
        r.what = ns.Text(r, 10)
        r.what:SetPoint("BOTTOMLEFT", 12 + RING + 10, 5)
        r.what:SetTextColor(unpack(ns.colors.dim))
        r.profs = ns.Text(r, 11)
        r.profs:SetPoint("TOPLEFT", 170, -5)
        r.seen = ns.Text(r, 10)
        r.seen:SetPoint("BOTTOMLEFT", 170, 5)
        r.seen:SetTextColor(unpack(ns.colors.dim))
        r.cd = ns.Text(r, 10)
        r.cd:SetPoint("RIGHT", -12, 0)
        r.cd:SetTextColor(unpack(GOLD))
        r:SetScript("OnClick", function(self) if self.alt then W.ShowAlt(self.alt, prof) end end)
        r:SetScript("OnEnter", function(self)
            local alt = self.alt
            if not alt then return end
            ns.window.Outside(self)
            GameTooltip:SetText(alt.name, unpack(Color(alt.e.class)))
            for _, p in ipairs(alt.e.primaries or {}) do
                GameTooltip:AddDoubleLine(p.name or "?", format("%d / %d", p.rank or 0, p.max or 0), 1, 1, 1, 1, 1, 1)
            end
            for _, c in ipairs(self.cooldowns or {}) do
                local left, ready = ns.alts.Left(c.ready)
                GameTooltip:AddDoubleLine(c.name or "?", left, 1, 1, 1, unpack(ready and { 0.25, 0.85, 0.35 } or GOLD))
            end
            GameTooltip:AddLine(Tr["Click: its professions, items and notes."], unpack(ns.colors.dim))
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return r
    end)
end

-- the playing character first, then the others, most recently played first
local function Characters()
    local list = {}
    local me = UnitName("player")
    if me and not ns.IsSecret(me) then
        Record()
        table.insert(list, { name = me, e = Roster()[me] or {}, me = true })
    end
    for _, a in ipairs(W.Alts()) do table.insert(list, a) end
    return list
end

function roster.Draw()
    local page = roster
    page.used = {}
    local width = Width(page)
    local list = Characters()
    local cooldowns = {}
    for _, c in ipairs(ns.alts.Cooldowns()) do
        cooldowns[c.who] = cooldowns[c.who] or {}
        table.insert(cooldowns[c.who], c)
    end
    local y = 2
    for _, alt in ipairs(list) do
        local r = CharRow(page)
        r.alt, r.cooldowns = alt, cooldowns[alt.name]
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", 0, -y)
        r:SetWidth(width)
        ClassIcon(r.class, alt.e.class)
        r.name:SetText(alt.name)
        r.name:SetTextColor(unpack(Color(alt.e.class)))
        r.what:SetText(format(Tr["Level %d %s"], alt.e.level or 0, alt.e.className or ""))
        local names = {}
        for _, p in ipairs(alt.e.primaries or {}) do table.insert(names, p.name or "?") end
        r.profs:SetText(#names > 0 and table.concat(names, "  ") or Tr["No professions"])
        r.profs:SetTextColor(unpack(#names > 0 and ns.colors.text or ns.colors.dim))
        r.seen:SetText(alt.me and Tr["playing now"] or Ago(alt.e.seen) or "")
        local c = r.cooldowns and r.cooldowns[1]
        r.cd:SetText(c and ((c.name or "?") .. "  " .. ns.alts.Left(c.ready)) or "")
        local on = shown and shown.name == alt.name
        r.mark:SetShown(on)
        r.edge:SetShown(on)
        y = y + CHAR_ROW
    end
    Spare(page)
    Fit(page, y + 4)
    page.note:SetText(ns.Plural(#list, format(Tr["%d |4character:characters;"], #list)))
end

for _, page in ipairs({ roster, prof, items, notes }) do
    page.Available = function() return true end
    page.Build = Build(page)
    page.Refresh = function()
        if not (shown and page.who and AW and AW.window:IsShown()) then return end
        Who(page)
        page.Draw()
        page.noteRecess.SetShown((page.note:GetText() or "") ~= "")
    end
    table.insert(pages, page)
end

local function Window()
    if AW then return AW end
    AW = ns.Window{
        name = "MedalUIAlt", named = Tr["Alt"], side = 1, place = "altPlace", detachedOnly = true, iron = true,
        closeTip = Tr["Close."],
        Close = function() AW.SetShown(false) end,
        Lifted = function() return {} end,
    }
    for _, page in ipairs(pages) do AW.Page(page) end
    AW.Build()
    AW.window:HookScript("OnSizeChanged", function()
        local p = AW.Current()
        if p and p.Refresh then p.Refresh() end
    end)
    -- an item's data come in: the page drawn again at the next frame
    ns.On("GET_ITEM_INFO_RECEIVED", function() dirty = true end)
    AW.window:HookScript("OnUpdate", function()
        if not dirty then return end
        dirty = false
        local p = AW.Current()
        if p and p ~= notes and p.Refresh then p.Refresh() end
    end)
    -- the medallions' casts (Casts): their layer, gone while the window moves
    layer = AW.Layer("MedalUIAltCasts")
    AW.window:HookScript("OnDragStart", function()
        if not InCombatLockdown() then
            UnregisterStateDriver(layer, "visibility")
            layer:Hide()
        end
    end)
    AW.window:HookScript("OnDragStop", Casts)
    AW.window:HookScript("OnMouseWheel", function() if IsControlKeyDown() then Casts() end end)
    AW.window:HookScript("OnHide", Casts)
    ns.On("PLAYER_REGEN_ENABLED", Casts)
    ns.professions.altWindow, ns.professions.altPages = AW, pages     -- (the harness reads them)
    return AW
end

-- A character's window, open on it; the same one again closes it. alt:
-- { name, e (its roster entry), me (the playing character) }.
function W.OpenAlt(alt)
    local w = Window()
    local same = shown and shown.name == alt.name and w.window:IsShown()
    shown = alt
    if not w.Current() then w.Select(prof) end
    w.SetShown(not same)
    local p = w.Current()
    if p and p.Refresh then p.Refresh() end
end

-- A character's window, open on it (never closed by it), on page (or the
-- page it is on): the Characters tab's click.
function W.ShowAlt(alt, page)
    local w = Window()
    shown = alt
    w.Select(page or w.Current() or prof)
    w.SetShown(true)
    local p = w.Current()
    if p and p.Refresh then p.Refresh() end
end

-- the Characters tab, the playing character shown (the banner's Alts)
function W.OpenRoster()
    local name = UnitName("player")
    if not name or ns.IsSecret(name) then return end
    Record()
    W.ShowAlt({ name = name, e = Roster()[name] or {}, me = true }, roster)
end

-- the playing character's own window (the banner's click)
function W.OpenMine()
    local name = UnitName("player")
    if not name or ns.IsSecret(name) then return end
    Record()
    W.OpenAlt({ name = name, e = Roster()[name] or {}, me = true })
end

-- ---------------------------------------------------------- the banner
-- In the panel joined under the head (the shell's, W.UNDER tall), as the
-- character window's name: the level, race and class (in its colour) and
-- under them the guild, centred; one line without a guild.
function W.Banner(panel)
    local b = CreateFrame("Frame", nil, panel)
    b:SetAllPoints()
    b.what = ns.Text(b, 15)
    b.guild = ns.Text(b, 12)
    b.guild:SetPoint("TOP", b.what, "BOTTOM", 0, -4)
    b.guild:SetTextColor(unpack(ns.colors.dim))
    -- a click opens the playing character's own window (its notes, items)
    b:EnableMouse(true)
    b:SetScript("OnMouseUp", function(_, mouse) if mouse == "LeftButton" then W.OpenMine() end end)
    b:SetScript("OnEnter", function(self)
        W.Beside(self)
        GameTooltip:SetText(UnitName("player") or "", unpack(Color(select(2, UnitClass("player")))))
        GameTooltip:AddLine(Tr["Click: your window (professions, items, notes)."], unpack(ns.colors.dim))
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    function b.Refresh()
        local className, class = UnitClass("player")
        local race = UnitRace and UnitRace("player")
        local guild = GetGuildInfo and GetGuildInfo("player")
        local c = Color(class)
        local who = format("|cff%02x%02x%02x%s|r", c[1] * 255, c[2] * 255, c[3] * 255,
            (race and (race .. " ") or "") .. (className or ""))
        b.what:SetText(format(Tr["Level %d %s"], UnitLevel("player") or 0, who))
        local has = guild and guild ~= ""
        b.guild:SetShown(has and true or false)
        b.guild:SetText(has and format("<%s>", guild) or "")
        b.what:ClearAllPoints()
        b.what:SetPoint("TOP", 0, has and -6 or -14)
    end
    return b
end

-- -------------------------------------------------- the Alts, in the band
-- In the Overview's margin beside the medallion, across all of it: the
-- button, counted, the alts named in its tooltip; a click, the Characters
-- tab. No alts: no button, the margin empty.
function W.AltsButton(band)
    local f = CreateFrame("Frame", nil, band)
    f:SetAllPoints()
    f.button = ns.window.Button(f, 92, function() W.OpenRoster() end, function()
        local names = {}
        for _, a in ipairs(W.Alts()) do table.insert(names, a.name) end
        return format(Tr["Your alts: %s."], table.concat(names, ", ")) .. "\n"
            .. Tr["Click: every character, its professions, items and notes."]
    end, nil, "engraved")
    -- (2026-11-25) an engraved slot in the band's sunk tray
    ns.reskin.Recess(f)
    local a = f.button
    a:SetPoint("TOPLEFT", 3, -3)
    a:SetPoint("BOTTOMRIGHT", -3, 3)
    -- the glyph and the count centred together
    a.label:ClearAllPoints()
    a.label:SetPoint("CENTER", 10, 0)
    a.label:SetTextColor(unpack(GOLD))
    a.glyph = a:CreateTexture(nil, "ARTWORK")
    a.glyph:SetSize(14, 14)
    a.glyph:SetPoint("RIGHT", a.label, "LEFT", -6, 0)
    a.glyph:SetTexture(ns.media .. "strips\\social")
    function f.Refresh()
        local n = #W.Alts()
        a:SetShown(n > 0)
        a.label:SetText(format(Tr["Alts  %d"], n))
    end
    return f
end
