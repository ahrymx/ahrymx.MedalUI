-- The "tooltips" pass: MedalUI's tooltips (tooltips/), loaded after the rest (tools/harness.lua
-- hands over what it keeps local). Every sample the style editor offers is drawn
-- into a preview panel, and the panel's chrome, bars, boxes and text are read
-- back as lines.
local H = ...
local events, Region = H.events, H.region
if not CreateColor then function CreateColor(r, g, b, a) return { r, g, b, a } end end
if not Region.SetGradient then function Region:SetGradient(o, a, b) self.gradient = { o, a, b } end end
-- as in the game: a vertex color replaces a gradient, and a gradient a color
function Region:SetGradient(o, a, b) self.gradient, self.vertex = { o, a, b }, nil end
function Region:SetVertexColor(r, g, b, a) self.vertex, self.gradient = { r, g, b, a }, nil end
-- as in the game: true when the font loaded (the companion falls back otherwise)
function Region:SetFont(face, size, flags)
    self.font = { face, size, flags }
    return true
end
-- a status bar's fill texture, as the game keeps it
function Region:SetStatusBarTexture(t) self.statusBarTexture = t end
function Region:GetStatusBarTexture()
    local bar = self
    return { GetTexture = function() return bar.statusBarTexture end }
end
function Region:SetDrawLayer(layer, sub) self.layer, self.sub = layer, sub end
function Region:GetThumbTexture()
    self.thumb = self.thumb or self:CreateTexture()
    return self.thumb
end
local MEDALUI = "WoW/Interface/AddOns/MedalUI/"
-- a dropdown keeps the function that fills its menu (the window's checks read it)
function Region:SetupMenu(fn) self.menuFn = fn end

-- ------------------------------------------------------------ stubs
Enum = Enum or {}
Enum.TooltipDataType = Enum.TooltipDataType or { Item = 0, Spell = 1, Unit = 2, Object = 5, UnitAura = 7,
    Macro = 25, Quest = 23, Minimap = 21, Totem = 16, PetAction = 17, Toy = 4, Mount = 22, Currency = 6,
    Achievement = 9, EquipmentSet = 10, InstanceLock = 11, MinimapMouseover = 21, Flyout = 13, Corpse = 3 }
TooltipDataProcessor = TooltipDataProcessor or { AddTooltipPostCall = function() end, AllTypes = "ALL" }
GetLocale = GetLocale or function() return "enUS" end
-- the real LibStub is a table, called or asked GetLibrary; the base stub is a function
if type(LibStub) == "function" then
    local call = LibStub
    LibStub = setmetatable({ GetLibrary = function(_, name, silent) return call(name, silent) end },
        { __call = function(_, name, silent) return call(name, silent) end })
end
-- installed: MedalUI (its font names the panels) and the two companions
C_AddOns.GetAddOnInfo = function(name)
    local here = name == "MedalUI" or name == "mdlui_Tooltips" or name == "mdlui_RadialMenu"
    return name, name, "", here, here and "" or "MISSING"
end
tinsert, tremove, wipe = tinsert or table.insert, tremove or table.remove, wipe or function(t)
    for k in pairs(t) do t[k] = nil end
    return t
end
-- The game's nine-slice layouts: the pieces a layout names, as plain textures.
NineSliceUtil = NineSliceUtil or { ApplyLayoutByName = function(frame)
    for _, name in ipairs({ "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
        "TopEdge", "BottomEdge", "LeftEdge", "RightEdge", "Center" }) do
        frame[name] = frame:CreateTexture(nil, "BORDER")
    end
end }
-- The game's global strings the panels read, in English; any other of their
-- families falls back to its own name, so a missing one shows in a line.
local STRINGS = {
    TOOLTIP_ITEM_STAT_FORMAT = "%1$s%2$s %3$s", INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_HEAD = "Head", INVTYPE_CHEST = "Chest", INVTYPE_HAND = "Hands",
    INVTYPE_CLOAK = "Back", INVTYPE_RANGED = "Ranged", INVTYPE_TABARD = "Tabard", INVTYPE_BODY = "Shirt",
    ITEM_BIND_ON_EQUIP = "Binds when equipped", ITEM_BIND_ON_PICKUP = "Binds when picked up",
    ITEM_SOULBOUND = "Soulbound", ITEM_MIN_LEVEL = "Requires Level %d", ITEM_LEVEL = "Item Level %d",
    DAMAGE_PER_SECOND = "damage per second", SPELL_CAST_TIME_INSTANT = "Instant",
    SPELL_CAST_TIME_SEC = "%.3g sec cast", DURABILITY_TEMPLATE = "Durability %d / %d",
    ITEM_SPELL_TRIGGER_ONEQUIP = "Equip:", ITEM_SPELL_TRIGGER_ONUSE = "Use:",
    ITEM_SPELL_TRIGGER_ONPROC = "Chance on hit:", ITEM_SET_NAME = "%s (%d/%d)", ITEM_CREATED_BY = "<Made by %s>",
    ITEM_MOD_STAMINA = "%c%s Stamina", ITEM_MOD_INTELLECT = "%c%s Intellect", ITEM_MOD_SPIRIT = "%c%s Spirit",
    ITEM_MOD_STRENGTH = "%c%s Strength", ITEM_MOD_AGILITY = "%c%s Agility",
    ITEM_MOD_STAMINA_SHORT = "Stamina", ITEM_MOD_INTELLECT_SHORT = "Intellect", ITEM_MOD_SPIRIT_SHORT = "Spirit",
    ITEM_MOD_STRENGTH_SHORT = "Strength", ITEM_MOD_AGILITY_SHORT = "Agility",
    ITEM_MOD_ATTACK_POWER_SHORT = "Attack Power", ITEM_MOD_ATTACK_POWER = "Increases attack power by %s.",
    MANA = "Mana", DAMAGE_SCHOOL2 = "Holy", DAMAGE_SCHOOL3 = "Fire", DAMAGE_SCHOOL4 = "Nature",
    DAMAGE_SCHOOL5 = "Frost", DAMAGE_SCHOOL6 = "Shadow", DAMAGE_SCHOOL7 = "Arcane",
    ARMOR_TEMPLATE = "%s Armor", DAMAGE_TEMPLATE = "%s - %s Damage", ITEM_COOLDOWN_TIME_SEC = "Cooldown remaining: %d sec",
    ITEM_COOLDOWN_TOTAL_MIN = "(%d Min Cooldown)", ITEM_MIN_SKILL = "Requires %s (%d)",
    ITEM_REQ_REPUTATION = "Requires %s - %s", ITEM_SET_BONUS_GRAY = "(%d) Set: %s", LOCKED_WITH_SPELL = "Requires %s",
    SPELL_DURATION_SEC = "%.2f sec", SPELL_EQUIPPED_ITEM = "Requires %s", SPELL_TIME_REMAINING_MIN = "%d min remaining",
    SPELL_TIME_REMAINING_SEC = "%d sec remaining",
    BOSS = "Boss", ELITE = "Elite", DEAD = "Dead", CORPSE = "Corpse", TARGET = "Target", YOU = "You",
    FACTION_ALLIANCE = "Alliance", FACTION_HORDE = "Horde", FACTION_STANDING_LABEL7 = "Revered",
    PVP_ENABLED = "PvP", RAID = "Raid", MELEE = "Melee", LFG_TYPE_DUNGEON = "Dungeon",
    OBJECTIVES_LABEL = "Objectives", ROLL_DISENCHANT = "Disenchant", PROFESSIONS_USED_IN_COOKING = "Cooking",
    DECIMAL_SEPERATOR = ".", LARGE_NUMBER_SEPERATOR = ",",
    PLUS_DAMAGE_TEMPLATE_WITH_SCHOOL = "+%s - %s %s Damage", SLASH_CAST1 = "/cast", SLASH_USE1 = "/use",
    LOCALIZED_CLASS_NAMES_MALE = { SHAMAN = "Shaman", MAGE = "Mage", WARRIOR = "Warrior", PRIEST = "Priest",
        ROGUE = "Rogue", DRUID = "Druid", HUNTER = "Hunter", WARLOCK = "Warlock", PALADIN = "Paladin" },
}
local FAMILIES = { "^INVTYPE_", "^ITEM_", "^SPELL_", "^TOOLTIP_", "_FORMAT$", "^DAMAGE_", "^ARMOR",
    "^DURABILITY", "^SELL_PRICE", "^LEVEL", "^UNIT_", "^QUEST_", "^MINIMAP_", "^ERR_", "^RESIST", "^STAT_",
    "^SHIELD_", "_TEMPLATE$", "^LOCKED", "^EMPTY", "^COOLDOWN", "^MANA", "^RAGE", "^ENERGY", "^FOCUS", "^HEALTH" }
local missing = {}
setmetatable(_G, { __index = function(_, key)
    if type(key) ~= "string" or key:find("%l") then return nil end
    if STRINGS[key] then return STRINGS[key] end
    for _, pattern in ipairs(FAMILIES) do
        if key:find(pattern) then return key end
    end
    missing[key] = true
end })

-- ------------------------------------------------------------ load + login
-- (2026-11-22) the processor's post-calls kept, by data type, so a test can
-- fill a tooltip as the game does
local postCalls = {}
do
    local processorStub = TooltipDataProcessor
    local add = processorStub.AddTooltipPostCall
    processorStub.AddTooltipPostCall = function(kind, fn)
        postCalls[kind] = fn
        if add then return add(kind, fn) end
    end
end
-- values the tests hand over as secrets (the unit's health): the companion
-- keeps the game's issecretvalue as it loads, so it is wrapped before
local HIDDEN = {}
do
    local was = issecretvalue
    issecretvalue = function(v) return getmetatable(v) == HIDDEN or (was ~= nil and was(v)) or false end
end
local function hidden() return setmetatable({}, HIDDEN) end
-- (2026-11-25) built into MedalUI: its .toc's tooltips\ lines, which the main
-- pass leaves out, loaded into MedalUI's table; their own keys under ns.tips
local M = H.medalui
local ns = M.tips
for line in io.lines(MEDALUI .. "MedalUI.toc") do
    local file = line:match("^(tooltips\\[^%[]-%.lua)")
    -- a translation loads only on its own client
    local only = line:match("%[AllowLoadTextLocale (.-)%]")
    if only and not only:find(GetLocale(), 1, true) then file = nil end
    if file then
        local chunk = assert(loadfile(MEDALUI .. file:gsub("\\", "/")))
        local ok, err = xpcall(chunk, debug.traceback, "MedalUI", M)
        if not ok then print("tooltips load error", file, err) end
    end
end
-- start-up (tooltips/PrettyTooltip.lua): the old companion still enabled
-- stands it aside and turns that one off; the switch off keeps it out; else it starts
do
    local A = C_AddOns
    local state, disable, said = A.GetAddOnEnableState, A.DisableAddOn, {}
    local disabled
    A.GetAddOnEnableState = function(name) return name == "mdlui_Tooltips" and 2 or 0 end
    A.DisableAddOn = function(name) disabled = name end
    local was = print
    print = function(...) said[#said + 1] = table.concat({ ... }, " ") end
    local old = ns.boot()
    print = was
    print("tooltips boot old", "booted=" .. tostring(old), "disabled=" .. tostring(disabled),
        "said=" .. tostring(#said), "hooked=" .. tostring(ns.Commands and SlashCmdList.MDLUI_TOOLTIPS ~= nil))
    A.GetAddOnEnableState = function() return 0 end
    M.db.tooltips = false
    print("tooltips boot off", "booted=" .. tostring(ns.boot()),
        "hooked=" .. tostring(SlashCmdList.MDLUI_TOOLTIPS ~= nil))
    M.db.tooltips = nil
    print("tooltips boot on", "booted=" .. tostring(ns.boot()),
        "hooked=" .. tostring(SlashCmdList.MDLUI_TOOLTIPS ~= nil))
    A.GetAddOnEnableState, A.DisableAddOn = state, disable
end
print("tooltips loaded", "ui=" .. tostring(ns.ui ~= nil), "samples=" .. tostring(ns.editorSampleTypes ~= nil))


-- ------------------------------------------------------------ samples
local ui = ns.ui
local types = ns.editorSampleTypes()
local names, byKey = {}, {}
for _, t in ipairs(types) do
    names[#names + 1] = t.key .. "=" .. #t.samples
    byKey[t.key] = t
end
print("tooltips samples", table.concat(names, " "))
local anchor = CreateFrame("Frame", nil, UIParent)
local function render(key, label)
    for _, sample in ipairs(byKey[key].samples) do
        if sample.label == label then return ui.renderPreview(anchor, sample.build(), byKey[key].dataType) end
    end
    error("no sample " .. key .. "/" .. label)
end
local errors = 0
for _, t in ipairs(types) do
    for _, sample in ipairs(t.samples) do
        local ok, err = xpcall(function() return ui.renderPreview(anchor, sample.build(), t.dataType) end,
            debug.traceback)
        if not ok then
            errors = errors + 1
            print("tooltips render error", t.key, sample.label, err)
        end
    end
end
print("tooltips rendered", "errors=" .. errors)

-- ------------------------------------------------------------ reading a panel
local function n(v) return string.format("%.3g", v) end
local function rgba(c)
    if not c then return "-" end
    return n(c[1]) .. "," .. n(c[2]) .. "," .. n(c[3]) .. (c[4] and "," .. n(c[4]) or "")
end
local function paint(t)
    if t.gradient then
        return t.gradient[1]:sub(1, 1) .. "(" .. rgba(t.gradient[2]) .. ">" .. rgba(t.gradient[3]) .. ")"
    end
    return rgba(t.vertex or t.color)
end
local function tex(t)
    if not t then return "nil" end
    if not t.shown then return "off" end
    local path = type(t.texture) == "string" and (t.texture:match("([^\\]+)$")) or "-"
    return path .. ":" .. paint(t)
end
local function lines(list)
    local out = {}
    for i, t in ipairs(list) do out[i] = tex(t) end
    return table.concat(out, " ")
end
local function point(t, name)
    local q = t.points[name]
    return q and (name .. " " .. n(q[3]) .. "," .. n(q[4])) or "-"
end
-- the pool's textures shown, from first
local function pooled(panel)
    local out = {}
    for i = 1, panel.texturesUsed do out[i] = panel.texturePool[i] end
    return out
end
local function texts(panel)
    local out = {}
    for i = 1, panel.used do
        local f = panel.pool[i]
        local p = f.points.TOPLEFT
        out[i] = { text = f.text, x = p and p[3], y = p and -p[4], w = f.w, align = f.prettyTooltipAlign, f = f }
    end
    return out
end
local function trimmed(t) return (tostring(t or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
local function plain(text) return (tostring(text):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "<m>")) end

-- ------------------------------------------------------------ Questie's map icons
-- (2026-11-22) Questie's map icon tooltip, its lines as Questie lays them
-- out (indents are blank textures of a width), drawn as a quest panel
do
    local QM = ns.QuestieMap
    local function indent(w) return "|TInterface\\Minimap\\UI-bonusobjectiveblob-inside.blp:1:" .. w .. "|t" end
    local holder = CreateFrame("Frame", nil, UIParent)
    local function tip(list, flagged)
        local t = { lefts = {}, rights = {} }
        for i, l in ipairs(list) do
            local left, right = holder:CreateFontString(), holder:CreateFontString()
            left:SetText(l[1]); left:SetTextColor(unpack(l[2] or { 1, 1, 1 }))
            right:SetText(l[3] or ""); right:SetTextColor(unpack(l[4] or { 1, 1, 1 }))
            if not l[3] then right:Hide() end
            -- (as the game answers: a tooltip's lines are not forbidden)
            left.IsForbidden = function() return false end
            right.IsForbidden = left.IsForbidden
            t.lefts[i], t.rights[i] = left, right
        end
        function t:NumLines() return #self.lefts end
        function t:GetLeftLine(i) return self.lefts[i] end
        function t:GetRightLine(i) return self.rights[i] end
        function t:GetName() return nil end
        local owner = {}
        function t:GetOwner() return owner end
        if flagged ~= false then t.ShownAsMapIcon, t._owner, t._Rebuild = true, owner, function() end end
        return t
    end
    local function show(tag, t)
        local model = QM.read(t)
        if not model then print("tooltips questie map " .. tag, "none") return end
        local panel = ui.renderPreview(anchor, model, "questieMap")
        local out = {}
        for _, x in ipairs(texts(panel)) do
            out[#out + 1] = plain(x.text) .. "@" .. tostring(x.x and math.floor(x.x + 0.5))
        end
        print("tooltips questie map " .. tag, "hint=" .. tostring(model.hint), table.concat(out, " | "))
    end
    local yellow, grey, green = { 1, 1, 0 }, { .43, .43, .43 }, { .2, 1, .2 }
    -- one quest: its title, Questie's hint on the right, one objective
    show("one quest", tip({
        { "|cFFFFFF00[42] It Takes Guts|r", green, "(Hold Shift)", grey },
        { indent(13.5) .. "|cFFEFEFEF0/15 Beast Entrails" },
    }))
    -- an older Questie's bullets: "- " under the title, read without them
    show("bullets", tip({
        { "|cFFFFFF00[42] It Takes Guts|r", green },
        { indent(13.5) .. "|cFFEFEFEF- 0/15 Beast Entrails" },
        { indent(13.5) .. "|cFFEFEFEF- 0/8 Rotflesh Mushroom" },
    }))
    -- with Shift: two quests, a mob a step in, its objective two
    show("shift", tip({
        { "|cFFFFFF00[42] It Takes Guts|r", green, "(4,200xp)", yellow },
        { indent(13.5) .. "|cFFDDDDDDRotting Worg (40-41)" },
        { indent(20.25) .. "|cFFEFEFEF0/15 Beast Entrails" },
        { " " },
        { "|cFFFFFF00[40] Rotflesh|r", green, "(Active)", yellow },
        { indent(13.5) .. "|cFFEFEFEF0/8 Rotflesh Mushroom" },
    }))
    -- not one of Questie's icons (no mark): left to the game
    show("unmarked", tip({ { "Some tooltip" } }, false))
    -- marked, but shown for another owner since (a stale mark)
    local stale = tip({ { "Some tooltip" } })
    stale._owner = {}
    show("stale owner", stale)
    -- the game's tooltip shown: drawn when it is Questie's icon's, not otherwise
    local drawn = {}
    local renderLines = ns.Hooks.renderLines
    ns.Hooks.renderLines = function(tooltip, kind) drawn[#drawn + 1] = kind end
    GameTooltip.IsForbidden = function() return false end
    local owner = {}
    GameTooltip.GetOwner = function() return owner end
    GameTooltip.ShownAsMapIcon, GameTooltip._owner, GameTooltip._Rebuild = true, owner, function() end
    GameTooltip:Show()
    GameTooltip.ShownAsMapIcon = false
    GameTooltip:Show()
    print("tooltips questie map hook", "drawn=" .. table.concat(drawn, ","), "times=" .. #drawn)
    GameTooltip.ShownAsMapIcon, GameTooltip._owner, GameTooltip._Rebuild = nil, nil, nil
    GameTooltip.GetOwner, GameTooltip.IsForbidden = nil, nil
    ns.Hooks.renderLines = renderLines
end


local function chrome(label, panel)
    print("tooltips chrome " .. label, "mode=" .. tostring(panel.backdropMode), "inset=" .. tostring(panel.inset),
        "body=" .. paint(panel.background), "wash=" .. tex(panel.wash))
    print("tooltips chrome " .. label .. " frame", "edges=" .. lines(panel.edges), "outer ink=" .. lines(panel.outerInk),
        "outer tint=" .. lines(panel.outerTint), "inner=" .. lines(panel.innerLines), "highlight=" .. tex(panel.innerTop),
        "shades=" .. lines(panel.shades))
    print("tooltips chrome " .. label .. " halo", tex(panel.halo), "blend=" .. tostring(panel.halo.blend),
        point(panel.halo, "TOPLEFT"), point(panel.halo, "BOTTOMRIGHT"))
    print("tooltips chrome " .. label .. " header", "band=" .. tex(panel.header), "h=" .. n(panel.header.h),
        "rule=" .. tex(panel.headerRule), "shadow=" .. tex(panel.headerShadow))
    local band = panel.footerBand
    print("tooltips chrome " .. label .. " footer", "band=" .. tex(band), band.shown and point(band, "TOPLEFT") or "",
        "line=" .. tex(panel.footerLine), "shadow=" .. tex(panel.footerShadow), "height=" .. n(panel.h))
end

-- ------------------------------------------------------------ the styles
local function style(value)
    mdlui_TooltipsDB = mdlui_TooltipsDB or {}
    mdlui_TooltipsDB.backdropStyle = value
end
style(nil)
local weapon = render("item", "Weapon")
chrome("default weapon", weapon)
style("slate")
chrome("slate weapon", render("item", "Weapon"))
style("dialogue")   -- DialogueUI is not installed here
chrome("dialogue missing weapon", render("item", "Weapon"))
style("flat")
chrome("flat weapon", render("item", "Weapon"))
style(nil)
-- untinted: the tint switch off
mdlui_TooltipsDB.qualityTint = false
chrome("untinted weapon", render("item", "Weapon"))
mdlui_TooltipsDB.qualityTint = nil

-- ------------------------------------------------------------ boxes
weapon = render("item", "Weapon")
print("tooltips icon", "icon=" .. n(weapon.icon.w), "border=" .. n(weapon.iconBorder.w) .. ":" .. tex(weapon.iconBorder),
    "gap=" .. n(weapon.iconGap.w) .. ":" .. tex(weapon.iconGap), "ring=" .. n(weapon.iconRing.w) .. ":" .. tex(weapon.iconRing),
    "layers=" .. tostring(weapon.iconRing.sub) .. "<" .. tostring(weapon.iconGap.sub) .. "<" .. tostring(weapon.iconBorder.sub)
        .. "<" .. tostring(weapon.icon.sub))
print("tooltips plate", "edge=" .. tex(weapon.badge), "fill=" .. tex(weapon.badgeFill), "text=" .. tostring(weapon.badgeText.text))

local function chips(label, panel)
    local out, all = {}, pooled(panel)
    local words = {}
    for _, t in ipairs(texts(panel)) do words[t.f] = t end
    for i, t in ipairs(all) do
        local inside = all[i + 1]
        local fill = all[i + 2]
        if t.shown and t.sub == 0 and inside and inside.sub == 1 and inside.points.TOPLEFT
            and inside.points.TOPLEFT[1] == t and inside.points.BOTTOMRIGHT and not (fill and fill.sub == 2) then
            local p = t.points.TOPLEFT
            out[#out + 1] = n(p[3]) .. "," .. n(-p[4]) .. " " .. n(t.w) .. "x" .. n(t.h) .. " " .. paint(t) .. "/" .. paint(inside)
        end
    end
    local caps = {}
    for _, t in ipairs(texts(panel)) do
        if t.align == "CENTER" and t.text and t.text == t.text:upper() and t.text:find("%u") then caps[#caps + 1] = t.text end
    end
    print("tooltips chips " .. label, #out .. " boxes", table.concat(out, " | "), "words=" .. table.concat(caps, ","))
end
chips("spell", render("spell", byKey.spell.samples[1].label))
chips("aura", render("aura", byKey.aura.samples[1].label))
chips("unit", render("unit", byKey.unit.samples[1].label))

-- ------------------------------------------------------------ bars
local function bars(label, panel)
    local out, all = {}, pooled(panel)
    for i, t in ipairs(all) do
        local inside, fill = all[i + 1], all[i + 2]
        if t.shown and t.sub == 0 and inside and inside.sub == 1 and fill and fill.sub == 2 then
            local gloss, tip = all[i + 3], all[i + 4]
            out[#out + 1] = string.format("well %s %sx%s %s ink=%s fill=%s:%s w=%s gloss=%s tip=%s",
                point(t, "TOPLEFT"), n(t.w), n(t.h), paint(t), inside.shown and paint(inside) or "off", fill.shown and "on" or "off", paint(fill), n(fill.w),
                gloss.shown and paint(gloss) or "off", tip.shown and paint(tip) or "off")
        end
    end
    print("tooltips bars " .. label, #out, table.concat(out, " | "))
end
bars("weapon durability", render("item", "Weapon"))
local aura
for _, sample in ipairs(byKey.aura.samples) do
    local panel = render("aura", sample.label)
    bars("aura " .. sample.label, panel)
    aura = aura or panel
end
for _, sample in ipairs(byKey.unit.samples) do
    local panel = render("unit", sample.label)
    bars("unit " .. sample.label, panel)
    if panel.sampleHealth and panel.sampleHealth.shown then
        local bar = panel.sampleHealth
        print("tooltips health " .. sample.label, "top=" .. n(panel.healthTop), point(bar, "TOPLEFT"), point(bar, "TOPRIGHT"),
            "h=" .. n(bar.h))
        local left, right = panel.healthLeft, panel.healthRight
        print("tooltips health text " .. sample.label, "[" .. tostring(left.text) .. "]", point(left, "TOPLEFT"),
            "[" .. tostring(right.text) .. "]", point(right, "TOPRIGHT"), "shown=" .. tostring(left.shown and right.shown))
    end
end

-- (2026-11-28) a unit's quest lines in a party (the user's screenshot):
-- each objective once, the members under it, furthest on first; the
-- player's own lines alone stay a quest and its objectives
do
    local function rows(label, list)
        local out = {}
        for _, r in ipairs(ns.unitQuestRows(list)) do
            local c = r.color or {}
            out[#out + 1] = string.format("%s%s%s@%d(%.2f)", r.left, (r.right or "") ~= "" and "=" or "", r.right or "",
                r.indent or 0, c[1] or -1)
        end
        print("tooltips unit quests " .. label, table.concat(out, " | "))
    end
    local function P(name) return { left = name, right = "", player = true } end
    local function O(text, done) return { left = text, right = "", completed = done } end
    local party = { { left = "Shadowshard Fragments", right = "", title = true },
        P("Ahry Medalluin"), O("0/10 Shadowshard Fragment", false),
        P("Doctor Shiv"), O("2/10 Shadowshard Fragment", false),
        P("|cffffffffMakkara Chudston|r"), O("Shadowshard Fragment: 10/10", true),
        P("Bobbi Albright"), O("1/10 Shadowshard Fragment", false), O("Slay the Smasher", true),
        P("Badie Rockandstone"), O("1/10 Shadowshard Fragment", false),
        { left = "Another Quest", right = "", title = true }, O("3/8 Other Thing", false) }
    rows("party", party)
    -- a member's name in their class's colour
    local pmWas, classWas = ns.Game.partyMembers, UnitClass
    ns.Game.partyMembers = function() return { { unit = "party1", name = "Doctor Shiv", short = "Doctor Shiv" } } end
    UnitClass = function(u) if u == "party1" then return "Mage", "MAGE" end return classWas(u) end
    local colorsWas = RAID_CLASS_COLORS
    RAID_CLASS_COLORS = { MAGE = { r = .25, g = .78, b = .92 } }
    rows("class", party)
    ns.Game.partyMembers, UnitClass, RAID_CLASS_COLORS = pmWas, classWas, colorsWas
    rows("solo", { { left = "Shadowshard Fragments", right = "", title = true }, O("0/10 Shadowshard Fragment", false),
        O("Find it", true) })
    -- (2026-11-30, the user's) the creature's drop rate at an objective's
    -- right, dim, asked by the quest's title, the line's words and its id;
    -- none on one done, on one already with words at its right, or with
    -- no id; a party's at the objective, not at its members
    do
        local medal = H.medalui
        local was, asked = medal.questDrops, {}
        medal.questDrops = { Pct = function(v) return v .. "%" end, ForUnit = function(title, text, npc)
            asked[#asked + 1] = tostring(title) .. "/" .. tostring(text) .. "/" .. tostring(npc)
            if npc == 2003 and text:find("Shadowshard", 1, true) then return 33 end
        end }
        local function dropRows(label, list, npc)
            local out = {}
            for _, r in ipairs(ns.unitQuestRows(list, npc)) do
                local c = r.rightColor
                out[#out + 1] = r.left .. ((r.right or "") ~= "" and ("=" .. r.right) or "")
                    .. (c and string.format("(%.2f)", c[1]) or "")
            end
            print("tooltips unit drops " .. label, table.concat(out, " | "))
        end
        local solo = { { left = "Shadowshard Fragments", right = "", title = true }, O("0/10 Shadowshard Fragment", false),
            O("2/10 Shadowshard Fragment", true), { left = "Another Quest", right = "", title = true },
            O("3/8 Other Thing", false), { left = "Third", right = "", title = true },
            { left = "1/4 Shadowshard Fragment", right = "kept" } }
        dropRows("solo", solo, 2003)
        dropRows("another creature", solo, 2004)
        dropRows("no id", solo, nil)
        dropRows("party", party, 2003)
        print("tooltips unit drops asked", table.concat(asked, " ; "))
        -- through the panel: the id from the unit's guid
        asked = {}
        local sample
        for _, sm in ipairs(byKey.unit.samples) do if sm.label == "Enemy" then sample = sm end end
        local model = sample.build()
        model.guid = "Creature-0-1-2-3-2003-0000000001"
        model.quests = { { left = "Shadowshard Fragments", right = "", title = true },
            { left = "0/10 Shadowshard Fragment", right = "" } }
        local panel = ui.renderPreview(anchor, model, byKey.unit.dataType)
        local found = {}
        for _, t in ipairs(texts(panel)) do
            local word = plain(t.text or "")
            if word:find("drop", 1, true) or word:find("Shadowshard Fragment", 1, true) then
                found[#found + 1] = word .. "@" .. n(t.x or 0) .. "," .. n(t.y or 0)
            end
        end
        print("tooltips unit drops panel", table.concat(found, " | "), "asked=" .. table.concat(asked, " ; "))
        medal.questDrops = was
    end
    -- read from the game's lines: a member's name line is marked as one
    do
        local read = ns.TooltipTypes[byKey.unit.dataType].read
        -- (the line types are read once at load, before the harness has them)
        local function find(fn, depth)
            for k = 1, 80 do
                local nm, v = debug.getupvalue(fn, k)
                if not nm then return end
                if nm == "LINE" then return v end
                if type(v) == "function" and depth > 0 then
                    local got = find(v, depth - 1)
                    if got then return got end
                end
            end
        end
        local LINE = assert(find(read, 2), "LINE")
        local was = { LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer }
        LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer = 17, 8, 18
        local tip = { GetName = function() end, NumLines = function() return 0 end, GetUnit = function() end }
        local data = { lines = {
            { lineIndex = 1, type = 0, leftText = "Shadowshard Smasher", rightText = "" },
            { lineIndex = 2, type = 17, leftText = "Shadowshard Fragments", rightText = "" },
            { lineIndex = 3, type = 18, leftText = "Doctor Shiv", rightText = "" },
            { lineIndex = 4, type = 8, leftText = "2/10 Shadowshard Fragment", rightText = "", completed = false },
            { lineIndex = 5, type = 18, leftText = "Bobbi Albright", rightText = "" },
            { lineIndex = 6, type = 8, leftText = "4/10 Shadowshard Fragment", rightText = "", completed = false } } }
        local ok, m = pcall(read, tip, data, ns.Game)
        rows("read", ok and m and m.quests or { { left = "failed: " .. tostring(m), title = true } })
        LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer = was[1], was[2], was[3]
    end
    local panel = ui.getPanel(GameTooltip)
    local model = ui.unitModel({ name = "Shadowshard Smasher", level = 41, reaction = 2, quests = party })
    ns.TooltipTypes[byKey.unit.dataType].render(panel, GameTooltip, model)
    local seen = {}
    for _, t in ipairs(texts(panel)) do
        if t.text and (t.text:find("Shadowshard") or t.text:find("/10")) then seen[#seen + 1] = plain(t.text) .. "@" .. (t.x or -1) end
    end
    print("tooltips unit quests drawn", table.concat(seen, " | "))
end

-- (2026-12-06, the user's screenshot of a quest object: "the progress and
-- names are split into two seperate sections") a party's progress on a
-- quest object: each member's name a quest line, not an extra; drawn as a
-- unit's, the objective once and the members under it
do
    local obj = byKey.object
    local read = obj and ns.TooltipTypes[obj.dataType].read
    if read then
        -- (the line types are read once at load, before the harness has them)
        local function find(fn, depth)
            for k = 1, 80 do
                local nm, v = debug.getupvalue(fn, k)
                if not nm then return end
                if nm == "LINE" then return v end
                if type(v) == "function" and depth > 0 then
                    local got = find(v, depth - 1)
                    if got then return got end
                end
            end
        end
        local LINE = assert(find(read, 2), "LINE")
        local was = { LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer }
        LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer = 17, 8, 18
        local tip = { GetName = function() end, NumLines = function() return 0 end, GetUnit = function() end }
        local data = { lines = {
            { lineIndex = 1, type = 0, leftText = "Large Termite Mound", rightText = "" },
            { lineIndex = 2, type = 17, leftText = "A Plague Upon Thee", rightText = "" },
            { lineIndex = 3, type = 18, leftText = "Ahry Medalluin", rightText = "" },
            { lineIndex = 4, type = 8, leftText = " 98/100 Plagueland Termites", rightText = "", completed = false },
            { lineIndex = 5, type = 18, leftText = "Donny Dayman", rightText = "" },
            { lineIndex = 6, type = 8, leftText = " 0/100 Plagueland Termites", rightText = "", completed = false } } }
        local ok, m = pcall(read, tip, data, ns.Game)
        local q, x = {}, {}
        for _, r in ipairs(ok and m and m.quests or {}) do q[#q + 1] = (r.player and "@" or "") .. trimmed(r.left) end
        for _, r in ipairs(ok and m and m.extras or {}) do x[#x + 1] = trimmed(r.left) end
        print("tooltips object party read", ok and "ok" or tostring(m), "quests=" .. table.concat(q, " | "),
            "extras=" .. table.concat(x, " | "))
        if ok and m then
            local panel = ui.getPanel(GameTooltip)
            ns.TooltipTypes[obj.dataType].render(panel, GameTooltip, m)
            local seen = {}
            for _, t in ipairs(texts(panel)) do
                local w = plain(t.text or "")
                if w:find("Termite") or w:find("Plague") or w:find("Ahry") or w:find("Donny") or w:find("/100") then
                    seen[#seen + 1] = w .. "@" .. (t.x or -1)
                end
            end
            print("tooltips object party drawn", table.concat(seen, " | "))
        end
        LINE.QuestTitle, LINE.QuestObjective, LINE.QuestPlayer = was[1], was[2], was[3]
    else
        print("tooltips object party", "no object type")
    end
end

-- the editor's preview going from a unit to a quest: the sample's words go
do
    local unit = render("unit", "Enemy")
    local before = unit.healthLeft.shown
    local quest = render("quest", byKey.quest.samples[1].label)
    print("tooltips health preview then a quest", "same=" .. tostring(unit == quest), "before=" .. tostring(before),
        "after=" .. tostring(quest.healthLeft and quest.healthLeft.shown))
end

-- (2026-11-22) a unit's health in numbers over the game's bar, lent to the
-- panel: the unit's own, again as the bar moves, hidden values passed on
-- unread, and the word Dead
do
    local was = { UnitHealth, UnitHealthMax, AbbreviateLargeNumbers, GameTooltipStatusBar }
    local now, most = 2400, 6800
    UnitHealth = function() return now end
    UnitHealthMax = function() return most end
    AbbreviateLargeNumbers = function(v)
        if getmetatable(v) == HIDDEN then return "(hidden)" end
        return v >= 1000 and string.format("%.1fK", v / 1000) or tostring(v)
    end
    local bar = CreateFrame("StatusBar", nil, GameTooltip)
    bar:SetPoint("BOTTOMLEFT", GameTooltip, "BOTTOMLEFT", 2, 2)
    bar:SetHeight(8)
    bar:Show()
    GameTooltipStatusBar = bar
    -- as in the game: plain answers (the stub's are not booleans)
    local function no() return false end
    local forbidden = { GameTooltip.IsForbidden, GameTooltip.IsProtected }
    bar.IsForbidden, bar.IsProtected = no, no
    GameTooltip.IsForbidden, GameTooltip.IsProtected = no, no
    local panel = ui.getPanel(GameTooltip)
    local model = ui.unitModel({ name = "Kurzen Medicine Man", unit = "mouseover", level = 38, reaction = 2 })
    local function draw(label, dead)
        model.dead = dead
        ns.TooltipTypes[byKey.unit.dataType].render(panel, GameTooltip, model)
    end
    local function show(label)
        local left, right = panel.healthLeft, panel.healthRight
        print("tooltips health live " .. label, "[" .. tostring(left and left.text) .. "]",
            "[" .. tostring(right and right.text) .. "]", "shown=" .. tostring(left and left.shown),
            left and point(left, "TOPLEFT") or "", "bar=" .. (bar:GetParent() == panel and "lent" or "home"))
    end
    draw("hurt")
    show("hurt")
    now = 6800
    bar.scripts.OnValueChanged(bar, 6800)
    show("healed, bar moved")
    now, most = hidden(), hidden()
    bar.scripts.OnValueChanged(bar, now)
    show("hidden")
    now, most = 0, 6800
    draw("dead", true)
    show("dead")
    -- drawn as something else: the words go with the bar
    render("item", "Weapon")
    ns.TooltipTypes[byKey.item.dataType].render(panel, GameTooltip, byKey.item.samples[1].build())
    show("then an item")
    -- the panel hidden with the unit's bar, then a quest drawn: the hiding
    -- gave the bar back, and the words stayed over the quest's rows
    now, most = 2164, 2164
    draw("again")
    show("again")
    panel:Hide()
    show("hidden with the panel")
    panel:Show()
    ns.TooltipTypes[byKey.quest.dataType].render(panel, GameTooltip, byKey.quest.samples[1].build())
    show("then a quest")
    UnitHealth, UnitHealthMax, AbbreviateLargeNumbers, GameTooltipStatusBar = was[1], was[2], was[3], was[4]
    GameTooltip.IsForbidden, GameTooltip.IsProtected = forbidden[1], forbidden[2]
end

-- the shared bar options: style, height, texture
local function healthBar(label)
    local panel = render("unit", "Player")
    local bar = panel.sampleHealth
    print("tooltips health bar " .. label, "top=" .. n(panel.healthTop), point(bar, "TOPLEFT"), "h=" .. n(bar.h),
        "texture=" .. tostring(bar.statusBarTexture):match("([^\\]+)$"))
    return panel
end
local function options(label, style, height, texture)
    mdlui_TooltipsDB.barStyle, mdlui_TooltipsDB.barHeight, mdlui_TooltipsDB.barTexture = style, height, texture
    local buff = render("aura", "Buff")
    bars("options " .. label .. " aura", buff)
    print("tooltips options " .. label .. " aura height", n(buff.h))
    bars("options " .. label .. " medalui", ui.renderPreview(anchor,
        { title = "Experience", { "bar", 30, 120, "30 / 120", { .85, .72, .42 } } }, "mdlui"))
    bars("options " .. label .. " durability", render("item", "Weapon"))
    bars("options " .. label .. " health", healthBar(label))
    local all, fills = pooled(render("aura", "Buff")), {}
    for _, t in ipairs(all) do
        if t.sub == 2 then fills[#fills + 1] = tostring(t.texture):match("([^\\]+)$") end
    end
    print("tooltips bar texture " .. label, table.concat(fills, " "))
end
options("default")
options("plain", "plain")
options("tall", nil, 14)
options("short plain", "plain", 4)
options("raid", nil, nil, "Raid")
options("gone", nil, nil, "No Such Bar")

-- (2026-11-26) MedalUI's own tips (ns.Tip's specs): where each line sits,
-- the header's height, the panel's; the title and the body on one margin
local function specLayout(label, spec)
    local panel = ui.renderPreview(anchor, spec, "mdlui")
    local o = {}
    for _, t in ipairs(texts(panel)) do
        if t.f.shown ~= false then o[#o + 1] = plain(t.text):sub(1, 14) .. "@" .. n(t.x) .. "," .. n(t.y) end
    end
    print("tooltips spec " .. label, "panel=" .. n(panel.w) .. "x" .. n(panel.h), "header=" .. n(panel.header.h),
        "inset=" .. n(panel.inset), "rule=" .. tostring(panel.headerRule.shown ~= false), table.concat(o, " | "))
end
specLayout("title body", { title = "General", { "body", "That is everything under Console but the Overhead." },
    { "body", "Also on Shared > Visibility & fading." } })
specLayout("title count", { title = "General", { "body", "10 spells" } })
specLayout("title only", { title = "Restoration" })
-- the window's tabs: the count as a hint (the footer), or none
specLayout("tab hint", { title = "General", { "hint", "10 spells" } })
specLayout("tab no hint", { title = "Restoration", { "hint", nil } })
specLayout("sentence", { title = "Character. Click for the window's pages.", wrap = true })
-- a headed one after it: its rule back
specLayout("title again", { title = "General", { "body", "10 spells" } })
mdlui_TooltipsDB.barStyle, mdlui_TooltipsDB.barHeight, mdlui_TooltipsDB.barTexture = nil, nil, nil
print("tooltips bar textures", table.concat(ns.barTextureNames(), ","))
-- with LibSharedMedia: its status bars are the list, and a name it lacks is flat
do
    local media = {
        List = function(_, kind) return kind == "statusbar" and { "Blizzard", "Smooth" } or {} end,
        IsValid = function(_, kind, name) return kind == "statusbar" and (name == "Blizzard" or name == "Smooth") end,
        Fetch = function(_, _, name) return "Interface\\AddOns\\SharedMedia\\" .. name end,
    }
    local before = LibStub.GetLibrary
    LibStub.GetLibrary = function(_, name) if name == "LibSharedMedia-3.0" then return media end end
    mdlui_TooltipsDB.barTexture = "Smooth"
    local smooth = ns.barTexturePath(ns.option("barTexture"))
    mdlui_TooltipsDB.barTexture = "Raid"   -- the game's, but not one LibSharedMedia has
    print("tooltips bar textures shared", table.concat(ns.barTextureNames(), ","), "Smooth=" .. tostring(smooth),
        "Raid=" .. tostring(ns.barTexturePath(ns.option("barTexture"))))
    mdlui_TooltipsDB.barTexture = nil
    LibStub.GetLibrary = before
end

-- MedalUI's own tooltips (mdlui/MedalUI.lua): a bar part, value of max
local medalui = ui.renderPreview(anchor, { title = "Experience", { "bar", 30, 120, "30 / 120", { .85, .72, .42 } } },
    "mdlui")
bars("medalui xp", medalui)

-- (2026-11-29, the user's: "mouse over a quest giver should have the
-- quests they have in the tooltip") an NPC's quests to take, under its
-- details: the rows quests/available.lua writes for its id (from the
-- guid); none for a player, none for an NPC without
do
    local medal = H.medalui
    local was = medal.mapQuests
    local asked = {}
    medal.mapQuests = { Rows = function(npc)
        asked[#asked + 1] = tostring(npc)
        if npc ~= 3006 then return {} end
        return { { left = "Quests to take", right = "", color = { .64, .61, .53 } },
            { left = "[30+] Ogre Mound", right = "2,400 XP", color = { 1, .82, 0 }, rightColor = { .85, .76, .49 } },
            { left = "Chain · step 2 of 3", right = "", color = { .64, .61, .53 }, indent = 8 } }
    end }
    local function giver(label, sampleLabel, guid)
        local sample
        for _, s in ipairs(byKey.unit.samples) do if s.label == sampleLabel then sample = s end end
        local model = sample.build()
        model.guid = guid
        local panel = ui.renderPreview(anchor, model, byKey.unit.dataType)
        local out = {}
        for _, t in ipairs(texts(panel)) do
            local word = plain(t.text or "")
            if word:find("Ogre", 1, true) or word:find("Quests to take", 1, true) or word:find("XP", 1, true)
                or word:find("Chain", 1, true) then
                out[#out + 1] = word .. "@" .. n(t.x or 0) .. "," .. n(t.y or 0)
            end
        end
        print("tooltips unit giver " .. label, #out, table.concat(out, " | "))
    end
    giver("gives", "Enemy", "Creature-0-1-2-3-3006-0000000001")
    giver("gives none", "Enemy", "Creature-0-1-2-3-3007-0000000001")
    giver("a player", "Player", "Player-1-00000001")
    print("tooltips unit giver asked", table.concat(asked, ","))
    medal.mapQuests = was
end

-- chips wrap where the panel ends: four in a panel room for two a row
do
    local panel = render("unit", byKey.unit.samples[1].label)
    ui.clearPool(panel)
    panel.width = 150
    local style = ui.styleOf("unitBadges")
    local bottom = ui.drawBadges(panel, { { "Elite", { 1, .8, .2 } }, { "Rare", { .8, .8, .9 } },
        { "Boss", { 1, .3, .2 } }, { "PvP", { 1, .3, .3 } } }, 19, 10, style)
    local at = {}
    for i = 1, panel.texturesUsed do
        local t = panel.texturePool[i]
        if t.sub == 0 then at[#at + 1] = point(t, "TOPLEFT") .. " " .. n(t.w) end
    end
    print("tooltips chips wrap", "width=150", table.concat(at, " | "), "bottom=" .. n(bottom))
end

-- a stat list with a row not led by its value (Korean prints the name
-- first) is left as printed; so is one with a right column
do
    local function rows(list)
        local out = {}
        for i, left in ipairs(list) do out[i] = { left = left, right = "" } end
        return out
    end
    local good = rows({ "|cffE9DDC4+5|r |cffEEE7DAStamina|r", "|cffE9DDC4+12|r |cffEEE7DASpirit|r" })
    local mixed = rows({ "|cffE9DDC4+5|r |cffEEE7DAStamina|r", "|cffEEE7DA체력|r |cffE9DDC4+12|r" })
    local right = rows({ "|cffE9DDC4+5|r |cffEEE7DAStamina|r" })
    right[1].right = "Equipped"
    local style = ui.styleOf("stats")
    for _, case in ipairs({ { "value first", good }, { "name first", mixed }, { "right column", right } }) do
        ui.valueGrid(weapon, case[2], style)
        local out = {}
        for i, row in ipairs(case[2]) do out[i] = row.statColumn and (plain(row.statColumn[2]) .. "|" .. n(row.statColumn[5])) or "plain" end
        print("tooltips stats " .. case[1], table.concat(out, " "))
    end
    -- a list gridded once, then given a right column, loses its old marks
    good[2].right = "Equipped"
    ui.valueGrid(weapon, good, style)
    print("tooltips stats regridded", tostring(good[1].statColumn ~= nil), tostring(good[2].statColumn ~= nil))
end

-- ------------------------------------------------------------ text
local function statRows(label, panel)
    local out = {}
    for _, t in ipairs(texts(panel)) do
        local s = plain(t.text)
        if s:match("^[%+%-]%d") or s == "<m>" or s:match("^ %a") then
            out[#out + 1] = s .. "@" .. n(t.x) .. "+" .. n(t.w) .. (t.align == "RIGHT" and "R" or "")
        end
    end
    print("tooltips stats " .. label, table.concat(out, " "))
end
weapon = render("item", "Weapon")
statRows("weapon", weapon)
statRows("set piece", render("item", "Set piece"))
mdlui_TooltipsDB.statMarkers = false
statRows("set piece unmarked", render("item", "Set piece"))
mdlui_TooltipsDB.statMarkers = nil
local font = function(path) return tostring(path):match("([^\\]+)$") end
weapon = render("item", "Weapon")
for _, t in ipairs(texts(weapon)) do
    if plain(t.text):find("damage per second") then
        print("tooltips dps", plain(t.text), "font=" .. font(t.f.font[1]), "size=" .. n(t.f.font[2]))
    end
end

-- ------------------------------------------------------------ strip and divider
local spell = render("spell", byKey.spell.samples[1].label)
-- (2026-11-27) the spellbook's key rows (a mouse glyph a cell) leave the
-- extras for the footer band, a grid as the quest tooltips'; its status
-- lines stay; a spell with none has no footer
do
    local glyph = "|TInterface\\AddOns\\MedalUI\\media\\strips\\mouse-left:16:16:0:0:32:32:5:27:5:27|t"
    local function view(extras)
        return ui.spellView(spell, ui.spellModel({ name = "Healing Wave", extras = extras }))
    end
    local v = view({ { left = "Not on your action bars.", right = "" }, { left = glyph .. " Ranks", right = "" },
        { left = "Shift + " .. glyph .. " Link",
            right = H.medalui.KeyCell({ "key", "right", "Shift", "Top rank", off = true }) } })
    local body, foot = {}, {}
    for _, s in ipairs(v.sections) do
        for _, r in ipairs(s.kind == "rows" and s.rows or {}) do body[#body + 1] = plain(r.left) end
    end
    for _, r in ipairs(v.footer and v.footer.rows or {}) do
        foot[#foot + 1] = plain(r.left) .. "|" .. plain(r.right) .. (r.grid and "#" or "")
    end
    print("tooltips spell keys", "body=" .. table.concat(body, ","), "footer=" .. table.concat(foot, ","),
        "none=" .. tostring(view({ { left = "Not on your action bars.", right = "" } }).footer))
    -- drawn: the footer's cells by their x, glyphs of a column in one line
    local okDraw, why = pcall(ui.renderView, spell, anchor, v)
    if not okDraw then print("tooltips spell keys draw error", why) end
    local at = {}
    for _, t in ipairs(texts(spell)) do
        local s = plain(t.text)
        if s:find("Ranks") or s:find("Link") or s:find("Top rank") or s:find("Shift") then
            at[#at + 1] = s .. "@" .. n(t.x or 0)
        end
    end
    print("tooltips spell keys drawn", table.concat(at, " "), "grid=" .. tostring(v.footer.rows[1].grid ~= nil))
    spell = render("spell", byKey.spell.samples[1].label)     -- (the sample again, for the checks below)
end
do
    local all, out = pooled(spell), {}
    for _, t in ipairs(all) do
        if t.sub and t.sub < 0 and t.shown then
            out[#out + 1] = n(t.w) .. "x" .. n(t.h) .. ":" .. paint(t) .. "@" .. tostring(t.sub)
        end
    end
    local seps = {}
    for _, t in ipairs(all) do
        if t.shown and t.sub == 0 and t.vertex and n(t.vertex[1]) == "0.169" then seps[#seps + 1] = n(t.w) .. "x" .. n(t.h) end
    end
    local captions = {}
    for _, t in ipairs(texts(spell)) do
        if t.align == "CENTER" and t.f.font then captions[#captions + 1] = plain(t.text) .. ":" .. font(t.f.font[1]) end
    end
    print("tooltips strip", table.concat(out, " "), "separators=" .. table.concat(seps, ","), table.concat(captions, " "))
end
do
    weapon = render("item", "Weapon")
    local all, out = pooled(weapon), {}
    for i, t in ipairs(all) do
        local after = all[i + 1]
        if t.shown and t.gradient and t.gradient[1] == "HORIZONTAL" and t.h and t.h <= 1 then
            out[#out + 1] = n(t.w) .. ":" .. paint(t)
            -- the line between the two ramps
            local middle = all[i + 2]
            if after and after.gradient and middle and middle.points.TOPLEFT and middle.points.TOPLEFT[1] == t then
                out[#out + 1] = "middle " .. point(middle, "TOPLEFT") .. ">" .. tostring(middle.points.TOPRIGHT[1] == after)
                    .. ":" .. paint(middle) .. " h=" .. n(middle.h)
            end
        end
    end
    print("tooltips divider", table.concat(out, " "))
end

local miss = {}
for k in pairs(missing) do miss[#miss + 1] = k end
table.sort(miss)
print("tooltips missing globals", table.concat(miss, " "))
for _, sample in ipairs(byKey.item.samples) do
    local m = sample.build()
    for _, list in ipairs({ "primary", "secondary" }) do
        for _, r in ipairs(m[list] or {}) do print("DEBUG", sample.label, list, (r.left:gsub("|", "!"))) end
    end
end

-- ------------------------------------------------------------ quests from Questie
-- A quest link's lines say little; Questie's database, when it is loaded, gives
-- what they leave out (the zone, the level it needs, who starts and ends it,
-- the quests either side, what it asks, the reputation), under WHERE and CHAIN.
-- Never over what the lines said; without Questie, or with it failing, the card
-- is the lines' alone.
do
    local function card(label, model)
        local panel = ui.renderPreview(anchor, model, byKey.quest.dataType)
        local out = {}
        for _, t in ipairs(texts(panel)) do
            if t.text and t.text ~= "" then out[#out + 1] = plain(t.text) end
        end
        -- (2026-11-22) the chips' glyphs, left to right, each with its tint
        local glyphs = {}
        for i = 1, panel.texturesUsed do
            local tex = panel.texturePool[i]
            local name = tostring(tex.texture):match("glyph%-(%a+)$")
            if name then
                local at = tex.points and tex.points.TOPLEFT
                glyphs[#glyphs + 1] = name .. string.format("(%.2f,%.2f,%.2f %dx%d @%d)", tex.vertex[1], tex.vertex[2],
                    tex.vertex[3], tex.w, tex.h, at and at[3] or -1)
            end
        end
        print("tooltips questie " .. label, table.concat(out, " | "), "glyphs=" .. table.concat(glyphs, " "))
    end
    -- the screenshot's link: a title, completed, and the date
    local function link()
        return { name = "Bride of the Embalmer", completed = true,
            extras = { { left = "Completed on", right = "Thursday, November 12, 2026 at 20:20" } } }
    end
    card("none", ui.questModel(link(), 253))
    local quests = {
        [253] = { name = "Bride of the Embalmer", level = 30, requiredLevel = 25, zoneOrSort = 10,
            objectivesText = { "Find Eliza's grave. Retrieve the Embalmer's Heart from her." },
            ObjectiveData = { { Type = "item", Id = 2 } }, Starts = { NPC = { 264 } }, Finisher = { NPC = { 264 } },
            preQuestSingle = { 252 }, nextQuestInChain = 0, reputationReward = { { 72, 250 } } },
        [66] = { name = "The Legend of Stalvan", level = 26, requiredLevel = 20, zoneOrSort = 10, specialFlags = 1,
            IsRepeatable = true, ObjectiveData = { { Type = "monster", Id = 313, Text = nil } },
            Starts = { NPC = { 265 } }, Finisher = { GameObject = { 61 } }, preQuestSingle = {}, nextQuestInChain = 67 },
    }
    local npcs = { [264] = { name = "Ello Ebonlocke", zoneID = 42 }, [265] = { name = "Madame Eva", zoneID = 10 },
        [313] = { name = "Theocritus" } }
    local db = {
        GetQuest = function(id) return quests[id] end,
        QueryQuestSingle = function(id, field)
            if field == "name" then return ({ [252] = "The Embalmer's Revenge", [67] = "The Legend of Stalvan (part 3)" })[id] end
        end,
        QueryNPCSingle = function(id, field) return npcs[id] and npcs[id][field] end,
        QueryObjectSingle = function(id, field) if id == 61 and field == "name" then return "A Weathered Grave" end end,
        QueryItemSingle = function(id, field) if id == 2 and field == "name" then return "Embalmer's Heart" end end,
    }
    QuestieLoader = { _modules = { QuestieDB = db } }
    C_Map = C_Map or {}
    C_Reputation = C_Reputation or {}
    local area, faction = C_Map.GetAreaInfo, C_Reputation.GetFactionDataByID
    C_Map.GetAreaInfo = function(id) return ({ [10] = "Duskwood", [42] = "Darkshire" })[id] end
    C_Reputation.GetFactionDataByID = function(id) return id == 72 and { name = "Stormwind" } or nil end
    card("completed", ui.questModel(link(), 253))
    card("not taken", ui.questModel({ name = "The Legend of Stalvan" }, 66))
    -- what the lines said stays: their zone, their objectives, their Started by
    card("lines said more", ui.questModel({ name = "Bride of the Embalmer", zone = "The Stockade", active = true,
        objectives = { { left = "Embalmer's Heart", right = "0/1", completed = false } },
        extras = { { left = "Started by", right = "Someone Else" }, { left = "Found in", right = "Raven Hill" } } }, 253))
    -- a quest Questie does not have, and a database that fails
    card("unknown quest", ui.questModel(link(), 999))
    db.GetQuest = function() error("broken") end
    card("failing", ui.questModel(link(), 253))
    -- the editor's sample: its Started by and Found in under WHERE
    for _, sample in ipairs(byKey.quest.samples) do
        if sample.label == "New" then card("sample New", sample.build()) end
    end
    -- (2026-11-22) a quest's marker on the world map (the game's quest pin):
    -- the game's lines (the title, what is left to do), every objective from
    -- the quest log ticked as it stands, Questie's WHERE and CHAIN under them
    db.GetQuest = function(id) return quests[id] end
    do
        local QP = ns.QuestPin
        local holder = CreateFrame("Frame", nil, UIParent)
        local map = WorldMapFrame or CreateFrame("Frame", nil, UIParent)
        local mapWas = WorldMapFrame
        WorldMapFrame = map
        local pin = { GetQuestID = function() return 253 end, GetMap = function() return map end,
            IsForbidden = function() return false end, GetWidth = function() return 20 end }
        local function tip(owner, list)
            local tt = { lefts = {}, rights = {} }
            for i, text in ipairs(list) do
                local left, right = holder:CreateFontString(), holder:CreateFontString()
                left:SetText(text); left:SetTextColor(1, 1, 1); right:SetText(""); right:Hide()
                left.IsForbidden = function() return false end
                right.IsForbidden = left.IsForbidden
                tt.lefts[i], tt.rights[i] = left, right
            end
            function tt:NumLines() return #self.lefts end
            function tt:GetLeftLine(i) return self.lefts[i] end
            function tt:GetRightLine(i) return self.rights[i] end
            function tt:GetName() return nil end
            function tt:GetOwner() return owner end
            return tt
        end
        local log = { on = true, ready = false, objectives = {
            { text = "6/15 Beast Entrails", finished = false }, { text = "8/8 Rotflesh Mushroom", finished = true } } }
        local CQ = C_QuestLog
        C_QuestLog = setmetatable({
            IsOnQuest = function() return log.on end,
            ReadyForTurnIn = function() return log.ready end,
            GetQuestObjectives = function() return log.objectives end,
            IsQuestFlaggedCompleted = function() return false end,
        }, { __index = CQ })
        local function pinCard(label, owner, list)
            local model = QP.read(tip(owner, list), 253)
            if not model then print("tooltips questie pin " .. label, "none") return end
            local ticks = {}
            for _, o in ipairs(model.objectives) do ticks[#ticks + 1] = o.left .. "=" .. tostring(o.completed) end
            print("tooltips questie pin " .. label, "ticks=" .. table.concat(ticks, ","), "ready=" .. tostring(model.ready),
                "active=" .. tostring(model.active))
            card("pin " .. label, model)
        end
        -- in progress: the game lists only the one left; the log gives both
        pinCard("in progress", pin, { "[30+] Bride of the Embalmer", "- 6/15 Beast Entrails" })
        -- the log's word for done, where no count says it: "Ghostmaw slain"
        table.insert(log.objectives, { text = "Ghostmaw slain", finished = true })
        pinCard("done without a count", pin, { "[30+] Bride of the Embalmer", "- 6/15 Beast Entrails" })
        table.remove(log.objectives)
        -- the log names none (not yet loaded): the game's lines stay
        local kept = log.objectives
        log.objectives = {}
        pinCard("log names none", pin, { "[30+] Bride of the Embalmer", "- 6/15 Beast Entrails" })
        log.objectives = kept
        -- not in the log (no longer): the game's lines alone, not ready
        log.on, log.ready = false, true
        pinCard("not in the log", pin, { "[30+] Bride of the Embalmer", "- 6/15 Beast Entrails" })
        log.on, log.ready = true, false
        -- ready to turn in: the game lists none; the log's, all ticked
        log.ready, log.objectives[1] = true, { text = "15/15 Beast Entrails", finished = true }
        pinCard("ready", pin, { "[30+] Bride of the Embalmer" })
        -- ready, with no objectives in the log: Questie's, ticked
        log.objectives = {}
        pinCard("ready, none in the log", pin, { "[30+] Bride of the Embalmer" })
        -- the same lines with another owner (not on the map): as a quest link's
        local other = { GetQuestID = pin.GetQuestID, GetMap = function() return nil end,
            IsForbidden = pin.IsForbidden, GetWidth = pin.GetWidth }
        pinCard("not a map pin", other, { "[30+] Bride of the Embalmer" })
        -- (2026-12-04, the user's: "objective fractions, am I on it?") a
        -- quest link names only how many each asks ("15 x ..."); on the
        -- quest, the log's counts and ticks go on its names
        do
            local was = { log.on, log.ready, log.objectives }
            log.on, log.ready = true, false
            log.objectives = { { text = "6/15 Beast Entrails", finished = false },
                { text = "8/8 Rotflesh Mushroom", finished = true } }
            pinCard("link in progress", other, { "[30+] Bride of the Embalmer", "- 15 x Beast Entrails",
                "- 8 x Rotflesh Mushroom" })
            log.on, log.ready, log.objectives = unpack(was)
        end
        print("tooltips questie pin owner", "pin=" .. tostring((QP.quest(pin))), "other=" .. tostring((QP.quest(other))),
            "no id=" .. tostring((QP.quest({ GetQuestID = function() return 0 end, GetMap = pin.GetMap,
                IsForbidden = pin.IsForbidden, GetWidth = pin.GetWidth }))))
        -- the game's tooltip shown over the marker: drawn as that quest
        local drawn = {}
        local renderLines = ns.Hooks.renderLines
        ns.Hooks.renderLines = function(_, kind, id) drawn[#drawn + 1] = tostring(kind) .. ":" .. tostring(id) end
        GameTooltip.IsForbidden = function() return false end
        GameTooltip.NumLines = function() return 1 end
        GameTooltip.GetOwner = function() return pin end
        GameTooltip.shown = true
        GameTooltip:Show()
        GameTooltip.GetOwner = function() return other end
        GameTooltip:Show()
        -- (2026-12-05, the user's) OpenMap's own quest marker: a button of
        -- its pin sets, its quest in data.id under a state mark
        local openPin = { data = { id = 255, complete = false, map = 1426 }, questMark = {},
            IsForbidden = pin.IsForbidden, GetWidth = pin.GetWidth }
        GameTooltip.GetOwner = function() return openPin end
        GameTooltip:Show()
        print("tooltips questie pin hook", "drawn=" .. table.concat(drawn, ","))
        print("tooltips openmap pin owner", "pin=" .. tostring((QP.quest(openPin))),
            "another set's pin=" .. tostring((QP.quest({ data = { id = 255 }, IsForbidden = pin.IsForbidden,
                GetWidth = pin.GetWidth }))),
            "no id=" .. tostring((QP.quest({ data = { id = 0 }, questMark = {}, IsForbidden = pin.IsForbidden,
                GetWidth = pin.GetWidth }))))
        GameTooltip.IsForbidden, GameTooltip.NumLines, GameTooltip.GetOwner = nil, nil, nil
        ns.Hooks.renderLines = renderLines
        -- (2026-11-25) Shift over the marker, with QuestieDB but not Questie
        -- (nothing redraws the game's tooltip): the panel shows the rest
        do
            local lined = tip(pin, { "[30+] Bride of the Embalmer", "- 6/15 Beast Entrails" })
            local was = {}
            for _, k in ipairs({ "NumLines", "GetLeftLine", "GetRightLine", "GetOwner", "IsForbidden", "GetName" }) do
                was[k] = rawget(GameTooltip, k)
                GameTooltip[k] = function(_, ...) return lined[k](lined, ...) end
            end
            GameTooltip.IsForbidden = function() return false end
            GameTooltip.shown = true
            local timers = {}
            local timer = C_Timer
            C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
            local function settle()
                while #timers > 0 do table.remove(timers, 1)() end
            end
            local shift = IsShiftKeyDown
            IsShiftKeyDown = function() return false end
            ns.Hooks.renderLines(GameTooltip, Enum.TooltipDataType.Quest, 253)
            settle()
            local function words(label)
                local list = {}
                for _, t in ipairs(texts(ui.getPanel(GameTooltip))) do
                    if t.text and t.text ~= "" and t.shown ~= false then list[#list + 1] = plain(t.text) end
                end
                print("tooltips questie pin shift " .. label, table.concat(list, " | "))
            end
            words("up")
            IsShiftKeyDown = function() return true end
            for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 1)
            end
            settle()
            words("pressed")
            IsShiftKeyDown = function() return false end
            for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 0)
            end
            settle()
            words("let go")
            -- the same, as the game draws it: its quest data (the marker's
            -- title), then its lines, the data processor's path
            local post = postCalls[Enum.TooltipDataType.Quest]
            print("tooltips questie pin data path", "post=" .. tostring(post ~= nil))
            if post then
                GameTooltip.IsTooltipType = function(_, t) return t == Enum.TooltipDataType.Quest end
                GameTooltip:Hide()
                GameTooltip.shown = true
                ui.getPanel(GameTooltip):Hide()
                post(GameTooltip, { type = Enum.TooltipDataType.Quest, id = 253,
                    lines = { { lineIndex = 1, leftText = "Bride of the Embalmer", rightText = "" } } })
                settle()
                words("data, up")
                IsShiftKeyDown = function() return true end
                for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                    f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 1)
                end
                settle()
                words("data, pressed")
                -- the marker's tooltip refilled every 0.2 s while hovered
                -- (QuestDataProvider's UpdateTooltip): cleared, its data,
                -- its lines, shown
                local function refresh()
                    if GameTooltip.scripts.OnTooltipCleared then GameTooltip.scripts.OnTooltipCleared(GameTooltip) end
                    post(GameTooltip, { type = Enum.TooltipDataType.Quest, id = 253,
                        lines = { { lineIndex = 1, leftText = "Bride of the Embalmer", rightText = "" } } })
                    GameTooltip:Show()
                    settle()
                end
                refresh()
                words("data, pressed, refreshed")
                IsShiftKeyDown = function() return false end
                for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                    f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 0)
                end
                settle()
                refresh()
                words("data, let go, refreshed")
                IsShiftKeyDown = function() return true end
                for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                    f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 1)
                end
                settle()
                words("data, pressed again")
                refresh()
                words("data, pressed again, refreshed")
                IsShiftKeyDown = function() return false end
                GameTooltip.IsTooltipType = nil
            end
            IsShiftKeyDown, C_Timer = shift, timer
            for k, v in pairs(was) do GameTooltip[k] = v end
            GameTooltip.shown = false
        end
        C_QuestLog, WorldMapFrame = CQ, mapWas
    end
    -- (2026-11-22) the chain's chip: the quests still to come after this
    -- one, along Questie's next in chain; none after it, the glyph alone; a
    -- loop in the data counted once round
    do
        local function chainLeft(label, id)
            local model = ui.questModel({ name = quests[id].name }, id)
            print("tooltips quest chain " .. label, "left=" .. tostring(model.chain and model.chain.left))
            card("chain " .. label, model)
        end
        quests[67] = { name = "The Legend of Stalvan II", level = 26, preQuestSingle = { 66 }, nextQuestInChain = 68 }
        quests[68] = { name = "The Legend of Stalvan III", level = 27, preQuestSingle = { 67 }, nextQuestInChain = 0 }
        quests[69] = { name = "Round One", level = 10, preQuestSingle = {}, nextQuestInChain = 70 }
        quests[70] = { name = "Round Two", level = 10, preQuestSingle = { 69 }, nextQuestInChain = 69 }
        chainLeft("two to come", 66)
        -- "LvL" as written, with capitals turned on for the badges too
        local styles = mdlui_TooltipsDB.styles
        local own = ns.elementSetting("questBadges", "caps")
        ns.setElementSetting("questBadges", "caps", true)
        chainLeft("in capitals", 66)
        ns.setElementSetting("questBadges", "caps", own)
        if styles == nil then mdlui_TooltipsDB.styles = nil end
        chainLeft("the last", 68)
        chainLeft("a loop", 69)
        for _, id in ipairs({ 67, 68, 69, 70 }) do quests[id] = nil end
    end
    -- (2026-11-22) the sections told apart: each heading on a band of its
    -- colour, the reputation under a heading of its own (faction, then what
    -- it gives), MedalUI's clicks in the key band at the foot
    do
        local holder = CreateFrame("Frame", nil, UIParent)
        local MOUSE = "|TInterface\\AddOns\\MedalUI\\media\\strips\\mouse-left:16:16:0:0:32:32:5:27:5:27|t "
        local owner = { IsForbidden = function() return false end, GetWidth = function() return 20 end }
        local function lines(list)
            local tt = { lefts = {}, rights = {} }
            for i, pair in ipairs(list) do
                local left, right = holder:CreateFontString(), holder:CreateFontString()
                left:SetText(pair[1]); left:SetTextColor(.6, .6, .6); right:SetText(pair[2] or "")
                if (pair[2] or "") == "" then right:Hide() else right:Show() end
                left.IsForbidden = function() return false end
                right.IsForbidden = left.IsForbidden
                -- (the stub has no GetTextColor)
                left.GetTextColor = function() return .6, .6, .6, 1 end
                right.GetTextColor = left.GetTextColor
                tt.lefts[i], tt.rights[i] = left, right
            end
            function tt:NumLines() return #self.lefts end
            function tt:GetLeftLine(i) return self.lefts[i] end
            function tt:GetRightLine(i) return self.rights[i] end
            function tt:GetName() return nil end
            function tt:GetOwner() return owner end
            return tt
        end
        local function r2(c) return string.format("%.2f,%.2f,%.2f", c[1], c[2], c[3]) end
        -- the bands drawn: each fill's colour and whether it spans the panel,
        -- and the bars at their left edges
        local function bands(label, panel)
            local fills, bars = {}, 0
            local left = math.max(2, ui.pad() - 8)
            for i = 1, panel.texturesUsed do
                local tex = panel.texturePool[i]
                local g = tex.gradient
                if g and g[1] == "HORIZONTAL" and g[2][4] == .22 and g[3][4] == .04 then
                    fills[#fills + 1] = r2(g[2]) .. (math.abs(tex.w - (panel.width - 2 * left)) < 1 and " full" or " short")
                -- (a pooled texture keeps an old width: a bar is on its own layer too)
                elseif tex.w == 3 and tex.layer == "ARTWORK" and tex.sub == 7 then
                    bars = bars + 1
                end
            end
            print("tooltips quest bands " .. label, "fills=" .. table.concat(fills, " | "), "bars=" .. bars)
        end
        local game = {
            { "[30+] Bride of the Embalmer" }, { "- 0/1 Embalmer's Heart" },
            { "Some addon's line", "its value" },
            { MOUSE .. "Page", "Shift + " .. MOUSE .. "Link" }, { "Ctrl + " .. MOUSE .. "Waypoint", "" },
        }
        local model = ns.QuestPin.read(lines(game), 253)
        local extras, keys = {}, {}
        for _, row in ipairs(model.extras) do extras[#extras + 1] = row.left .. "=" .. tostring(row.right) end
        for _, row in ipairs(model.keys or {}) do keys[#keys + 1] = plain(row.left) .. "/" .. plain(row.right) end
        print("tooltips quest sections read", "extras=" .. table.concat(extras, ","), "keys=" .. table.concat(keys, ","))
        local panel = ui.renderPreview(anchor, model, byKey.quest.dataType)
        local out = {}
        for _, t in ipairs(texts(panel)) do
            if t.text and t.text ~= "" then out[#out + 1] = plain(t.text) end
        end
        print("tooltips quest sections", table.concat(out, " | "))
        bands("default", panel)
        -- two reputations, neither row the word "Reputation"
        quests[254] = { name = "A Taste of the Sea", level = 40, requiredLevel = 36, zoneOrSort = 10,
            Starts = { NPC = { 264 } }, Finisher = { NPC = { 264 } }, reputationReward = { { 72, 50 }, { 72, -25 } } }
        local sea = ui.questModel({ name = "A Taste of the Sea" }, 254)
        local reps = {}
        for _, row in ipairs(sea.extras) do
            reps[#reps + 1] = row.left .. "=" .. plain(row.right) .. (row.rep and "(rep)" or "")
        end
        print("tooltips quest reputation", table.concat(reps, ","))
        panel = ui.renderPreview(anchor, sea, byKey.quest.dataType)
        bands("reputation", panel)
        quests[254] = nil
        -- the player's own colour for the captions: every band in it
        local styles = mdlui_TooltipsDB.styles
        local own = ns.elementSetting("questCaption", "color")
        ns.setElementSetting("questCaption", "color", { .2, .4, .6 })
        panel = ui.renderPreview(anchor, model, byKey.quest.dataType)
        bands("own colour", panel)
        ns.setElementSetting("questCaption", "color", own)
        if styles == nil then mdlui_TooltipsDB.styles = nil end
        -- (2026-11-22) where, the chain and the reputation only with Shift
        -- held, as Questie's tooltips; "Hold Shift" at the foot in their
        -- place. (The editor's sample has them all.)
        local function game(label, m)
            local preview = anchor.prettyTooltipPreview
            preview.isPreview = false
            local p = ui.renderPreview(anchor, m or model, byKey.quest.dataType)
            preview.isPreview = true
            local words = {}
            for _, t in ipairs(texts(p)) do
                if t.text and t.text ~= "" then words[#words + 1] = plain(t.text) end
            end
            print("tooltips quest held " .. label, table.concat(words, " | "))
        end
        local shift = IsShiftKeyDown
        IsShiftKeyDown = function() return false end
        game("up")
        IsShiftKeyDown = function() return true end
        game("down")
        IsShiftKeyDown = function() return false end
        local key = mdlui_TooltipsDB.detailsKey
        mdlui_TooltipsDB.detailsKey = "ALWAYS"
        game("always")
        mdlui_TooltipsDB.detailsKey = key
        local modules = QuestieLoader._modules
        modules.l10n = function(phrase) return phrase == "Hold Shift" and "Shift halten" or phrase end
        game("questie's words")
        modules.l10n = nil
        -- (2026-12-01, the user's) the chain as the map's quests to take
        -- list it: every step numbered, its level, its XP short at the
        -- right; done dim, this one gold (MedalUI's questChains)
        do
            local M = H.medalui
            local qc, kept = M.questChains, {}
            for _, k in ipairs({ "Of", "Title", "Level", "XP" }) do kept[k] = qc[k] end
            local steps = { [66] = { "The Legend of Stalvan", 26, 850 }, [67] = { "Stalvan II", 27, 1450 },
                [68] = { "Stalvan III", 28 } }
            qc.Of = function(id) if steps[id] then return { ids = { 66, 67, 68 }, at = id - 65 } end end
            qc.Title = function(id) return steps[id] and steps[id][1] end
            qc.Level = function(id) return steps[id] and steps[id][2] end
            qc.XP = function(id) return steps[id] and steps[id][3] end
            local CQ = C_QuestLog
            C_QuestLog = setmetatable({ IsQuestFlaggedCompleted = function(id) return id == 66 end },
                { __index = CQ })
            quests[67] = { name = "Stalvan II", level = 27, preQuestSingle = { 66 }, nextQuestInChain = 68 }
            local m = ui.questModel({ name = "Stalvan II" }, 67)
            local o = {}
            for _, st in ipairs(m.chain and m.chain.steps or {}) do
                o[#o + 1] = st.name .. "=" .. tostring(st.xp) .. (st.here and " here" or "") .. (st.done and " done" or "")
            end
            print("tooltips quest chain steps", "left=" .. tostring(m.chain and m.chain.left), table.concat(o, "; "))
            IsShiftKeyDown = function() return true end
            game("chain xp", m)
            IsShiftKeyDown = function() return false end
            quests[67], C_QuestLog = nil, CQ
            for k, v in pairs(kept) do qc[k] = v end
        end
        -- nothing to hide: no hint
        game("nothing held", ui.questModel({ name = "Plain Quest", objectives = { { left = "A thing", right = "0/1" } } }))
        -- (2026-11-22) the reward's experience as a chip after the level
        -- ("ExP 2.4k"): Questie's figure, else the game's; none once done
        do
            local xps, gameXP = {}, {}
            local QX = { GetQuestLogRewardXP = function(_, id) return xps[id] or 0 end }
            local gq = GetQuestLogRewardXP
            GetQuestLogRewardXP = function(id) return gameXP[id] or 0 end
            modules.QuestXP = QX
            local function chip(label, xp, from, fields)
                xps[253], gameXP[253] = nil, nil
                if from == "game" then gameXP[253] = xp else xps[253] = xp end
                local m = ui.questModel(fields or { name = "Bride of the Embalmer" }, 253)
                local p = ui.renderPreview(anchor, m, byKey.quest.dataType)
                local found = "none"
                for _, t in ipairs(texts(p)) do
                    if t.text and plain(t.text):find("ExP", 1, true) then found = plain(t.text) end
                end
                print("tooltips quest xp " .. label, "model=" .. tostring(m.xp), "chip=" .. found)
            end
            chip("small", 850)
            chip("thousands", 2400)
            chip("round thousands", 2000)
            chip("tens of thousands", 12345)
            chip("game's figure", 300, "game")
            chip("none", 0)
            chip("completed", 2400, nil, { name = "Done Quest", completed = true })
            modules.QuestXP = nil
            chip("no questie", 300, "game")
            GetQuestLogRewardXP = gq
        end
        -- (2026-11-22) over a quest's marker on the world map, MedalUI's
        -- right click (its page) at the foot, opposite the hint
        do
            local map = WorldMapFrame or CreateFrame("Frame", nil, UIParent)
            local mapWas, getOwner, pageWas = WorldMapFrame, anchor.GetOwner, MedalUI_MapQuestPage
            WorldMapFrame = map
            local pin = { GetQuestID = function() return 253 end, GetMap = function() return map end,
                IsForbidden = function() return false end, GetWidth = function() return 20 end }
            local asked = {}
            MedalUI_MapQuestPage = function(id) asked[#asked + 1] = id return id == 253 end
            local function foot(label, owner, m)
                anchor.GetOwner = function() return owner end
                asked = {}
                game(label, m)
                -- (the right button's glyph: the page key, not MedalUI's own left-click Page)
                local p, right, at = anchor.prettyTooltipPreview, 0, ""
                for _, t in ipairs(texts(p)) do
                    if t.text and t.text:find("mouse-right", 1, true) then
                        right = right + 1
                        at = at .. " page@" .. math.floor(t.x + .5) .. "+" .. math.floor((t.w or 0) + .5)
                    elseif t.text and plain(t.text) == "Hold Shift" then
                        at = at .. " hint@" .. math.floor(t.x + .5)
                    elseif t.text and t.text:find("mouse-left", 1, true) and t.text:find("Link", 1, true) then
                        -- (2026-12-07) the Shift-click that links it
                        at = at .. " link@" .. math.floor(t.x + .5) .. "+" .. math.floor((t.w or 0) + .5)
                    elseif t.text and t.text:find("mouse-left", 1, true) and t.text:find("Tip", 1, true) then
                        -- (2026-12-13) the Alt-click that opens F1's page
                        at = at .. " tip@" .. math.floor(t.x + .5) .. "," .. math.floor(t.y + .5)
                    end
                end
                print("tooltips quest page asked " .. label, table.concat(asked, ","), "right=" .. right,
                    "width=" .. math.floor(p.width + .5) .. at)
            end
            foot("pin", pin)
            -- as a marker's tooltip is: no MedalUI clicks under it
            local bare = ui.questModel({ name = "Bride of the Embalmer", zone = "Duskwood",
                objectives = { { left = "Embalmer's Heart", right = "0/1" } } }, 253)
            foot("pin, no clicks", pin, bare)
            -- (2026-12-13, the user's) with F1 there: the Alt-click's key too
            local tipOn = H.medalui.QuestTipOn
            H.medalui.QuestTipOn = function() return true end
            foot("pin, F1", pin, bare)
            H.medalui.QuestTipOn = tipOn
            -- (2026-12-07, the user's) "Hold Shift" by the title at the top
            -- right; a title too long for it beside: back in the footer
            do
                local function corner(label, m)
                    anchor.GetOwner = function() return pin end
                    game(label, m)
                    local p, title, hint = anchor.prettyTooltipPreview, nil, nil
                    for _, t in ipairs(texts(p)) do
                        if t.text and plain(t.text) == "Hold Shift" then hint = t end
                        if t.text and not title and plain(t.text):upper() == plain(t.text) and #plain(t.text) > 8 then title = t end
                    end
                    print("tooltips quest corner " .. label, "hint=" .. (hint and string.format("x%d y%d w%d %s",
                        hint.x, hint.y, hint.w or 0, tostring(hint.align or hint.justify)) or "none"),
                        "title=" .. (title and string.format("y%d w%d", title.y, title.w or 0) or "?"),
                        "width=" .. math.floor(p.width + .5))
                end
                corner("short title", ui.questModel({ name = "Bride of the Embalmer", zone = "Duskwood",
                    objectives = { { left = "Embalmer's Heart", right = "0/1" } } }, 253))
                corner("long title", ui.questModel({ name = "The Very Long Quest Name That Fills The Whole Width Here",
                    zone = "Duskwood", objectives = { { left = "Embalmer's Heart", right = "0/1" } } }, 253))
            end
            foot("pin, nothing held", pin, ui.questModel({ name = "Plain Quest", objectives = { { left = "A thing", right = "0/1" } } }))
            IsShiftKeyDown = function() return true end
            foot("pin, shift", pin)
            IsShiftKeyDown = function() return false end
            foot("pin, other quest", { GetQuestID = function() return 254 end, GetMap = pin.GetMap,
                IsForbidden = pin.IsForbidden, GetWidth = pin.GetWidth })
            foot("not on the map", { GetQuestID = pin.GetQuestID, GetMap = function() return nil end,
                IsForbidden = pin.IsForbidden, GetWidth = pin.GetWidth })
            foot("openmap pin", { data = { id = 253 }, questMark = {}, IsForbidden = pin.IsForbidden,
                GetWidth = pin.GetWidth })
            -- the style editor's preview names no click, whatever its anchor's owner
            anchor.GetOwner = function() return pin end
            local p, right = ui.renderPreview(anchor, bare, byKey.quest.dataType), 0
            for _, t in ipairs(texts(p)) do
                if t.text and t.text:find("mouse-right", 1, true) then right = right + 1 end
            end
            print("tooltips quest page preview", "right=" .. right)
            MedalUI_MapQuestPage = nil
            foot("no medalui", pin)
            anchor.GetOwner, WorldMapFrame, MedalUI_MapQuestPage = getOwner, mapWas, pageWas
        end
        IsShiftKeyDown = shift
        -- separators off: the names alone
        local seps = mdlui_TooltipsDB.separators
        mdlui_TooltipsDB.separators = false
        panel = ui.renderPreview(anchor, model, byKey.quest.dataType)
        bands("no separators", panel)
        out = {}
        for _, t in ipairs(texts(panel)) do
            if t.text and t.text ~= "" then out[#out + 1] = plain(t.text) end
        end
        print("tooltips quest sections no separators", table.concat(out, " | "))
        mdlui_TooltipsDB.separators = seps
    end
    -- (2026-11-22) the party's progress: the game's own account (Thalric,
    -- two objectives, one done), Questie's sharing (Brannoc, both done:
    -- Ready), and only that one has the quest (Mira); Osk is not on it.
    -- The quest log's own party lines are not read as the quest's.
    do
        local was = { IsInGroup = IsInGroup, UnitName = UnitName, UnitClass = UnitClass, CQ = C_QuestLog,
            CT = C_TooltipInfo, types = Enum.TooltipDataLineType, on = PARTY_QUEST_STATUS_ON }
        local P = { grouped = true, names = { party1 = { "Thalric" }, party2 = { "Brannoc", "Argent Dawn" },
            party3 = { "Mira" }, party4 = { "Osk" } },
            classes = { party1 = "PRIEST", party2 = "WARRIOR", party3 = "MAGE", party4 = "ROGUE" },
            on = { party3 = true }, native = true, shared = true }
        function IsInGroup() return P.grouped end
        function UnitName(u)
            local n = P.names[u]
            if n then return n[1], n[2] end
            return was.UnitName(u)
        end
        function UnitClass(u)
            if P.classes[u] then return P.classes[u], P.classes[u] end
            return was.UnitClass(u)
        end
        RAID_CLASS_COLORS = setmetatable({ PRIEST = { r = 1, g = 1, b = 1 }, WARRIOR = { r = .78, g = .61, b = .43 },
            MAGE = { r = .25, g = .78, b = .92 } }, getmetatable(RAID_CLASS_COLORS))
        Enum.TooltipDataLineType = setmetatable({ QuestObjective = 8, QuestPlayer = 18 }, { __index = was.types })
        C_QuestLog = setmetatable({ IsUnitOnQuest = function(u) return P.on[u] == true end }, { __index = was.CQ })
        C_TooltipInfo = setmetatable({ GetQuestPartyProgress = function(id, omit, ignore)
            if not P.native then return end
            P.asked = tostring(id) .. "," .. tostring(omit) .. "," .. tostring(ignore)
            return { lines = { { type = 18, leftText = "|cffffffffThalric|r" },
                { type = 8, leftText = "Embalmer's Heart: 1/1", completed = true },
                { type = 8, leftText = "0/3 Grave Moss", completed = false },
                -- one from another realm, by name alone; a done objective with no count
                { type = 18, leftText = "Brannoc" }, { type = 8, leftText = "Find the grave", completed = true },
                -- someone not in the party: left out
                { type = 18, leftText = "Stranger" }, { type = 8, leftText = "0/1 Something", completed = false } } }
        end }, { __index = was.CT })
        local modules = QuestieLoader._modules
        modules.QuestieComms = { remoteQuestLogs = { [253] = {
            ["Brannoc-Argent Dawn"] = { { fulfilled = 1, required = 1, finished = true },
                { fulfilled = 3, required = 3, finished = true } },
            -- one count, and one only finished (no counts)
            Thalric = { { fulfilled = 0, required = 1, finished = false }, { finished = true } } } } }
        local function party(label, model)
            local list = {}
            for _, m in ipairs(model.party or {}) do
                local objs = {}
                for _, o in ipairs(m.objectives) do objs[#objs + 1] = o.left .. "=" .. o.right .. (o.completed and "+" or "") end
                list[#list + 1] = m.name .. "(" .. tostring(m.classFile) .. ") " .. m.done .. "/" .. m.total
                    .. (m.ready and " ready" or "") .. " [" .. table.concat(objs, ",") .. "]"
            end
            print("tooltips quest party " .. label, model.party == false and "none" or table.concat(list, " | "))
            card("party " .. label, model)
            -- the party's rows: where each starts, and its colour (a member's
            -- name in the class's; the objectives under it a step in)
            local panel, after, rows = anchor.prettyTooltipPreview, false, {}
            for _, t in ipairs(texts(panel)) do
                if t.text == (PARTY or "Party") or t.text == "PARTY" then after = true
                elseif after and (t.text == "WHERE" or t.text == "Where") then break
                elseif after and t.text and t.text ~= "" then
                    local c = t.f.color or t.f.textColor or {}
                    rows[#rows + 1] = string.format("%s@%d(%.2f,%.2f,%.2f)", plain(t.text), t.x or -1, c[1] or -1, c[2] or -1,
                        c[3] or -1)
                end
            end
            print("tooltips quest party rows " .. label, table.concat(rows, " "))
        end
        local function lines()
            return { name = "Bride of the Embalmer", active = true,
                objectives = { { left = "Embalmer's Heart", right = "0/1", completed = false },
                    { left = "Grave Moss", right = "1/3", completed = false } } }
        end
        party("all three", ui.questModel(lines(), 253))
        -- (2026-11-28) a panel as the game draws it: the members' objectives
        -- only with Shift held, the hint to hold it in their place
        do
            local shiftWas = IsShiftKeyDown
            local function held(label, id)
                local preview = anchor.prettyTooltipPreview
                preview.isPreview = false
                local p = ui.renderPreview(anchor, ui.questModel(lines(), id or 253), byKey.quest.dataType)
                preview.isPreview = true
                local words, after = {}, false
                for _, t in ipairs(texts(p)) do
                    local w = t.text and plain(t.text) or ""
                    if w == "PARTY" or w == (PARTY or "Party") then after = true
                    elseif w == "WHERE" or w == "Where" then after = false end
                    if (after or w == "Hold Shift") and w ~= "" then words[#words + 1] = w end
                end
                print("tooltips quest party held " .. label, table.concat(words, " | "))
            end
            IsShiftKeyDown = function() return false end
            held("up")
            -- a quest Questie knows nothing of: only the party is held back
            held("up, nothing else held", 999)
            IsShiftKeyDown = function() return true end
            held("down")
            -- MedalUI's own quest tooltips (quests/party.lua): a row a member,
            -- their objectives with Shift, written again when it changes
            local QP = M.questParty
            -- (earlier passes leave GameTooltip without its own GetOwner)
            local getOwnerWas = rawget(GameTooltip, "GetOwner")
            GameTooltip.GetOwner = function(self) return self.owner end
            -- (the panel drawn on Show asks for a timer)
            local timerWas = C_Timer
            C_Timer = C_Timer or { After = function() end, NewTimer = function() return { Cancel = function() end } end }
            local owner = CreateFrame("Button", nil, UIParent)
            local drawn = 0
            owner:SetScript("OnEnter", function(self)
                drawn = drawn + 1
                M.Tip(self, "ANCHOR_RIGHT", QP.Add({ title = "Bride of the Embalmer" }, 253,
                    { { text = "Embalmer's Heart: 0/1" }, { text = "Grave Moss: 1/3" } }))
            end)
            local function spec(label)
                local sp = MedalUI_TooltipSpec(GameTooltip) or {}
                local out = {}
                for _, part in ipairs(sp) do
                    if part then out[#out + 1] = part[1] .. ":" .. plain(tostring(part[2])) .. (part[3] and type(part[3]) == "string"
                        and ("=" .. plain(part[3])) or "") end
                end
                print("tooltips medalui party " .. label, "drawn=" .. drawn, "redraw=" .. tostring(sp.redraw),
                    table.concat(out, " / "))
            end
            IsShiftKeyDown = function() return false end
            owner.scripts.OnEnter(owner)
            spec("up")
            IsShiftKeyDown = function() return true end
            for _, f in ipairs(events.MODIFIER_STATE_CHANGED or {}) do
                f.scripts.OnEvent(f, "MODIFIER_STATE_CHANGED", "LSHIFT", 1)
            end
            spec("down, redrawn")
            IsShiftKeyDown = function() return false end
            print("tooltips medalui party brief", plain(tostring(QP.Brief(253))))
            P.grouped = false
            print("tooltips medalui party solo", tostring(QP.Of(253)), tostring(QP.Brief(253)))
            P.grouped = true
            GameTooltip:Hide()
            GameTooltip.GetOwner, C_Timer = getOwnerWas, timerWas
            IsShiftKeyDown = shiftWas
        end
        for _, sample in ipairs(byKey.quest.samples) do
            if sample.label == "Active" then party("sample Active", sample.build()) end
        end
        print("tooltips quest party asked", tostring(P.asked))
        -- the game says nothing: Questie's for Thalric too, named by our objectives
        P.native = false
        party("questie only", ui.questModel(lines(), 253))
        -- no Questie either: only who has it
        modules.QuestieComms = nil
        party("on only", ui.questModel(lines(), 253))
        -- no one on it, and out of a party
        P.on = {}
        local retailWas = ns.Game.isRetail
        ns.Game.isRetail = true
        party("no one", ui.questModel(lines(), 253))
        -- (2026-11-28) Forever: its "no" is wrong (the user's probe), so no
        -- one is marked off it; its "yes" still counts
        ns.Game.isRetail = false
        party("classic, game says no", ui.questModel(lines(), 253))
        P.on = { party3 = true }
        party("classic, on only", ui.questModel(lines(), 253))
        P.on = {}
        -- (2026-11-28) MedalUI's own sharing (quests/share.lua): what a
        -- member sent is their progress, and a list without the quest is
        -- "not on it", on every client
        do
            local S = M.questShare
            local function fire(e, ...)
                for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
            end
            fire("CHAT_MSG_ADDON", "MedalUI", "1\nL\t7,253\nQ\t253\t0\t2\nO\t253\t1\t1\tEmbalmer's Heart: 1/1"
                .. "\nO\t253\t2\t0\tGrave Moss: 2/3", "PARTY", "Mira-Realm")
            fire("CHAT_MSG_ADDON", "MedalUI", "1\nL\t7", "PARTY", "Osk")
            fire("CHAT_MSG_ADDON", "MedalUI", "1\nL\t253\nQ\t253\t1\t0", "PARTY", "Thalric")
            -- not ours: another prefix, another version, our own echo
            fire("CHAT_MSG_ADDON", "questie", "1\nL\t7", "PARTY", "Brannoc")
            fire("CHAT_MSG_ADDON", "MedalUI", "2\nL\t7", "PARTY", "Brannoc")
            fire("CHAT_MSG_ADDON", "MedalUI", "1\nL\t7", "PARTY", "Ahrymx-Realm")
            print("tooltips share heard", tostring(S.heard.Brannoc), tostring(S.heard.Ahrymx))
            party("shared", ui.questModel(lines(), 253))
            -- the next list drops the quest: Mira is then off it
            fire("CHAT_MSG_ADDON", "MedalUI", "1\nL\t7", "PARTY", "Mira-Realm")
            print("tooltips share dropped", tostring(S.Of("Mira", "Mira", 253)), tostring(S.heard.Mira.quests[253]))
            -- what is sent: the log as records, a change only its quest
            local QS, logWas = M.questSource, M.questSource.Log
            local log = { { id = 253, state = 0, objectives = { { text = "Embalmer's Heart: 0/1", done = false },
                { text = "Grave\tMoss: 1/3", done = false } } }, { id = 7, state = 1, objectives = {} } }
            QS.Log = function() return log end
            local sentMsgs, timerWas = {}, C_Timer
            C_Timer = { After = function(_, fn) fn() end }
            local CC = C_ChatInfo
            C_ChatInfo = setmetatable({ SendAddonMessage = function(prefix, msg, channel)
                sentMsgs[#sentMsgs + 1] = prefix .. "@" .. channel .. ":" .. msg:gsub("\n", " / "):gsub("\t", "|")
            end }, { __index = CC })
            S.Soon(true)
            print("tooltips share sent all", table.concat(sentMsgs, " || "))
            wipe(sentMsgs)
            log[1].objectives[1] = { text = "Embalmer's Heart: 1/1", done = true }
            S.Soon(false)
            print("tooltips share sent change", table.concat(sentMsgs, " || "))
            wipe(sentMsgs)
            S.Soon(false)
            print("tooltips share sent nothing", #sentMsgs)
            table.remove(log, 2)
            S.Soon(false)
            print("tooltips share sent drop", table.concat(sentMsgs, " || "))
            -- many quests: each message fits the game's 255
            local recs = {}
            for i = 1, 40 do recs[i] = "O\t" .. i .. "\t1\t0\t" .. string.rep("x", 60) end
            local sizes, most = S.Pack(recs), 0
            for _, m in ipairs(sizes) do most = math.max(most, #m) end
            print("tooltips share packed", #sizes, most <= 255, sizes[2] and sizes[2]:sub(1, 2) == "1\n")
            -- out of a group: nothing sent, everyone forgotten
            wipe(sentMsgs)
            P.grouped = false
            S.Soon(true)
            fire("GROUP_ROSTER_UPDATE")
            print("tooltips share solo", #sentMsgs, tostring(next(S.heard)))
            P.grouped = true
            QS.Log, C_Timer, C_ChatInfo = logWas, timerWas, CC
        end
        ns.Game.isRetail = retailWas
        P.on, P.grouped = { party3 = true }, false
        party("solo", ui.questModel(lines(), 253))
        P.grouped = true
        -- the quest log's lines with its party lines under them: they are
        -- not the quest's objectives
        PARTY_QUEST_STATUS_ON = "Party members on this quest:"
        local CL = C_QuestLog
        C_QuestLog = setmetatable({ IsOnQuest = function() return false end }, { __index = CL })
        local holder = CreateFrame("Frame", nil, UIParent)
        local tt = { lefts = {}, rights = {} }
        for i, text in ipairs({ "Bride of the Embalmer", "- Embalmer's Heart: 0/1", "Party members on this quest:",
            "Thalric", "1/1 Embalmer's Heart" }) do
            local left, right = holder:CreateFontString(), holder:CreateFontString()
            left:SetText(text); left:SetTextColor(1, 1, 1); right:SetText(""); right:Hide()
            left.IsForbidden = function() return false end
            right.IsForbidden = left.IsForbidden
            tt.lefts[i], tt.rights[i] = left, right
        end
        function tt:NumLines() return #self.lefts end
        function tt:GetLeftLine(i) return self.lefts[i] end
        function tt:GetRightLine(i) return self.rights[i] end
        function tt:GetName() return nil end
        function tt:GetOwner() return holder end
        local read = ns.QuestPin.read(tt, 253)
        local objs = {}
        for _, o in ipairs(read and read.objectives or {}) do objs[#objs + 1] = o.left .. "=" .. o.right end
        local extras = {}
        for _, e in ipairs(read and read.extras or {}) do extras[#extras + 1] = e.left end
        print("tooltips quest party log lines", "objectives=" .. table.concat(objs, ","), "extras=" .. table.concat(extras, ","))
        C_QuestLog = CL
        IsInGroup, UnitName, UnitClass, C_QuestLog, C_TooltipInfo = was.IsInGroup, was.UnitName, was.UnitClass, was.CQ, was.CT
        Enum.TooltipDataLineType, PARTY_QUEST_STATUS_ON = was.types, was.on
    end
    -- (2026-11-25) the standalone QuestieDB without Questie: its raw fields,
    -- read into the same quest (WHERE, CHAIN, REPUTATION)
    QuestieLoader = nil
    local raw = {
        Quest = { [253] = { name = "Bride of the Embalmer", questLevel = 30, zoneOrSort = 10,
            objectivesText = { "Find Eliza's grave. Retrieve the Embalmer's Heart from her." },
            objectives = { nil, nil, { { 2 } } }, startedBy = { { 264 } }, finishedBy = { { 264 } },
            preQuestSingle = { 252 }, nextQuestInChain = 0, reputationReward = { { 72, 250 } }, specialFlags = 0 },
            [252] = { name = "The Embalmer's Revenge" } },
        Npc = { [264] = { name = "Ello Ebonlocke", zoneID = 42 } },
        Object = {}, Item = { [2] = { name = "Embalmer's Heart" } },
    }
    local function entity(rows)
        return { Get = function(id, field) return rows[id] and rows[id][field] end,
            Exists = function(id) return rows[id] ~= nil end }
    end
    LibQuestieDB = { RequireContract = function(v) return v == 4 end }
    QuestDB, NpcDB, ObjectDB, ItemDB = entity(raw.Quest), entity(raw.Npc), entity(raw.Object), entity(raw.Item)
    card("standalone db", ui.questModel(link(), 253))
    card("standalone db unknown quest", ui.questModel(link(), 999))
    LibQuestieDB = { RequireContract = function() return false end }
    card("standalone db wrong contract", ui.questModel(link(), 253))
    LibQuestieDB, QuestDB, NpcDB, ObjectDB, ItemDB = nil, nil, nil, nil, nil
    QuestieLoader, C_Map.GetAreaInfo, C_Reputation.GetFactionDataByID = nil, area, faction
end

-- ------------------------------------------------------------ the window (UI/Editor.lua)
-- What its controls read of the client, stubbed only from here on, so the lines above stay
-- as they were: a dropdown's menu, a button's font string, an edit box's focus.
if not Region.GenerateMenu then function Region:GenerateMenu() end end
if not Region.SetChecked then function Region:SetChecked(on) self.checked = on and true or false end end
if not Region.GetChecked then function Region:GetChecked() return self.checked end end
if not Region.HasFocus then function Region:HasFocus() return false end end
-- a slider as the game's: its value 0 until set, kept in its range, OnValueChanged told
local setValue = Region.SetValue
function Region:SetValue(v)
    if self.kind ~= "Slider" then return setValue(self, v) end
    v = math.max(self.min or v, math.min(self.max or v, v))
    local was = self.value
    setValue(self, v)
    if was ~= v and self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, v) end
end
function Region:GetValue() return self.value or (self.kind == "Slider" and 0 or nil) end
local function menuOf(drop)
    local out, root = {}, {}
    function root:CreateRadio(text, isSelected, pick)
        out[#out + 1] = { text = text, on = isSelected(), pick = pick }
    end
    function root:SetScrollMode() end
    drop.menuFn(drop, root)
    return out
end
local E = ns.editorWindow
if not E then
    print("tooltips window missing")
    return
end
local DB = function() return mdlui_TooltipsDB or {} end
local function shown(r) return r:IsShown() and "on" or "off" end
-- as the game: a check button turns itself over before its OnClick
local function click(b, mouse)
    if b.kind == "CheckButton" then b:SetChecked(not b:GetChecked()) end
    if b.scripts.OnClick then b.scripts.OnClick(b, mouse or "LeftButton") end
end
-- the card rows of a frame, by label
local function rowsOf(frame, out)
    out = out or {}
    for _, child in ipairs({ frame:GetChildren() }) do
        if child.label and child.label.GetText and (child.label:GetText() or "") ~= "" then
            out[(child.label:GetText() or ""):gsub("  \194\183$", "")] = child
        end
        rowsOf(child, out)
    end
    return out
end
SlashCmdList.MDLUI_TOOLTIPS("")
print("tooltips window", "shown=" .. shown(E.frame), "page=" .. E.state.page, "sheet=" .. E.state.sheet,
    "nav=" .. (function() local n = 0 for _ in pairs(E.nav) do n = n + 1 end return n end)())
-- every kind's two sheets, All tooltips and Options
for _, key in ipairs(ns.editorSamples.order) do
    if E.nav[key] then
        E.show(key, "style")
        local seg = E.examples[key]
        local panel = E.kindPanels[key]
        E.show(key, "panel")
        panel = E.kindPanels[key]
        local labels = {}
        for label in pairs(rowsOf(panel)) do labels[#labels + 1] = label end
        table.sort(labels)
        print("tooltips window kind", key, "examples=" .. #seg.buttons, "rows=" .. table.concat(labels, ","))
    end
end
E.show("item", "style")
print("tooltips window style", "part=" .. tostring(E.state.selected), "card=" .. tostring(E.partCard.title:GetText()),
    "picker=" .. #menuOf(E.partPicker), "lookup=" .. shown(E.lookupCard))
-- a part picked from the card's list
local entries = menuOf(E.partPicker)
for _, e in ipairs(entries) do if e.text == "Stats" then e.pick() end end
print("tooltips window picked", "part=" .. tostring(E.state.selected), "card=" .. tostring(E.partCard.title:GetText()))
-- the part card writes its part's settings
local part = rowsOf(E.partCard)
click(part["All caps"].switch)
part.Size.slider.plus.scripts.OnClick(part.Size.slider.plus)
click(part.Outline.segment.buttons[3])
local fonts = menuOf(part.Font.choice)
fonts[2].pick()
local style = DB().styles and DB().styles[E.state.selected] or {}
print("tooltips window part wrote", "caps=" .. tostring(style.caps), "size=" .. tostring(style.size),
    "outline=" .. tostring(style.outline), "font=" .. tostring(style.font),
    "gold=" .. table.concat(part.Size.label.textColor, ",", 1, 2))
-- a kind's Panel sheet: Restyle, a band, its details
E.show("item", "panel")
local itemRows = rowsOf(E.kindPanels.item)
click(itemRows.Restyle.switch)
click(itemRows["Item counts"].switch)
itemRows["Band top"].slider.minus.scripts.OnClick(itemRows["Band top"].slider.minus)
print("tooltips window panel wrote", "itemPanels=" .. tostring(DB().itemPanels), "itemCounts=" .. tostring(DB().itemCounts),
    "bandTop=" .. tostring(DB().headerTopAlphaItems), "dimmed=" .. tostring(E.nav.item.note:GetText()))
-- a colour: the picker, then right-click to its default
local stat = itemRows["Stat colors"]
local first
for key, sw in pairs(stat.swatches) do first = first or key click(sw) break end
ColorPickerFrame.rgb = { .1, .2, .3 }
ColorPickerFrame.info.swatchFunc()
local picked = DB()["statColor" .. first]
click(stat.swatches[first], "RightButton")
print("tooltips window swatch", "picked=" .. (picked and table.concat(picked, ",") or "nil"),
    "after right click=" .. tostring(DB()["statColor" .. first]))
-- DialogueUI missing: Quest parchment off, with its reason
local parchment = itemRows["Quest parchment"]
print("tooltips window parchment", "enabled=" .. tostring(parchment.switch:IsEnabled()),
    "alpha=" .. tostring(parchment:GetAlpha()))
-- All tooltips and Options
E.show("all")
local all = rowsOf(E.allPage)
click(all.Separators.switch)
menuOf(all["Panel style"].choice)[2].pick()
print("tooltips window all", "shown=" .. shown(E.allPage), "separators=" .. tostring(DB().separators),
    "backdrop=" .. tostring(DB().backdropStyle))
SlashCmdList.MDLUI_TOOLTIPS("options")
local opts = rowsOf(E.optionsPage)
click(opts.Tooltips.segment.buttons[2])
click(opts["The game's tooltip"].segment.buttons[1])
print("tooltips window options", "page=" .. E.state.page, "shown=" .. shown(E.optionsPage), "layout=" .. tostring(DB().layout),
    "originalKey=" .. tostring(DB().originalKey), "kinds=" .. #E.kindRows,
    "nav item=" .. tostring(E.nav.item.note:GetText()))
-- Undo: as it was opened (the place kept)
DB().editorPoint = { "CENTER", "CENTER", 10, 20 }
print("tooltips window changed", "pill=" .. shown(E.changed))
click(E.undo)
local left = {}
for k in pairs(DB()) do left[#left + 1] = k end
table.sort(left)
print("tooltips window undo", "saved=" .. table.concat(left, ","), "pill=" .. shown(E.changed))
-- the AddOns page's button, and the close
E.frame:Hide()
ns.openSettings()
print("tooltips window settings", "shown=" .. shown(E.frame), "page=" .. E.state.page)

-- (2026-11-22) Follow cursor across a redraw. An action button redraws its
-- tooltip every 0.2 s: the clear hands the tooltip back to its own anchor
-- before the game sets it again, and the cursor takes it back once filled.
-- An equipped item's comparison holds the panel's placement meanwhile, so the
-- panel must stay where it stands through the clear, or it is drawn a frame
-- in the default corner (the trace: frame 257 at 2531,461, then back).
do
    local placement, ui = ns.Placement, ns.ui
    mdlui_TooltipsDB.cursorCurrencies, mdlui_TooltipsDB.cursorDisableInCombat = true, false
    ns.Cursor.register()
    local fill = postCalls[Enum.TooltipDataType.Currency]
    -- Hooks' own SetPoint hook, as installed once a panel has drawn
    local held = {}
    hooksecurefunc(GameTooltip, "SetPoint", function(moved)
        held[#held + 1] = tostring(ns.Cursor.restoring())
        if placement.owns(moved) then placement.moved(moved) end
    end)
    local refreshes = 0
    local realRefresh = placement.refresh
    placement.refresh = function(...)
        refreshes = refreshes + 1
        return realRefresh(...)
    end
    local function anchorOf(frame)
        local point = frame.points and (frame.points.TOPLEFT or frame.points.BOTTOMRIGHT)
        if not point then return "-" end
        local to = point[1] == UIParent and "UIParent" or point[1] == GameTooltip and "GameTooltip" or "other"
        return (frame.points.TOPLEFT and "TOPLEFT>" or "BOTTOMRIGHT>") .. to
    end
    local button = CreateFrame("Button", nil, UIParent)          -- an action button
    -- as in the game: a frame says plainly it is not forbidden
    local forbidden = rawget(GameTooltip, "IsForbidden")
    GameTooltip.IsForbidden = function() return false end
    local function redraw(label)
        GameTooltip_SetDefaultAnchor(GameTooltip, button)
        GameTooltip:Show()
        if fill then fill(GameTooltip, { lines = {} }) end
        local panel = ui.getPanel(GameTooltip)
        panel:Show()
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", GameTooltip, "TOPLEFT", 0, 0)
        local before = anchorOf(GameTooltip)
        refreshes, held = 0, {}
        GameTooltip:ClearLines()        -- the redraw's clear
        print("tooltips cursor redraw " .. label, "followed=" .. before, "tooltip=" .. anchorOf(GameTooltip),
            "panel=" .. anchorOf(panel), "refreshes=" .. refreshes,
            "held=" .. table.concat(held, ","), "after=" .. tostring(ns.Cursor.restoring()))
        panel:Hide()
        GameTooltip:Hide()
    end
    redraw("item on a bar")
    placement.refresh = realRefresh
    GameTooltip.IsForbidden = forbidden
    mdlui_TooltipsDB.cursorCurrencies, mdlui_TooltipsDB.cursorDisableInCombat = nil, nil
end

-- (2026-12-04, the user's) the item tooltip's footer: no price, how many of
-- the item this character has, where (Bags, Bank, Mail; none held, no row).
-- The mail is the inbox's attachments as it last showed them; the bank, while
-- closed, as last seen
do
    local function plain(t) return t and (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) or "nil" end
    print("tooltips counts text", plain(ns.itemCountsText({ bags = 2, bank = 30, mail = 5 })),
        "| " .. plain(ns.itemCountsText({ bags = 0, bank = 3, mail = 0 })),
        "| none=" .. plain(ns.itemCountsText({ bags = 0, bank = 0, mail = 0 })))
    local was = { GetInboxNumItems, GetInboxItem, GetItemCount }
    local inbox = { { { "Ore", 2771, 1, 5 } }, { { "Ore", 2771, 1, 3 }, { "Herb", 765, 1, 2 } } }
    GetInboxNumItems = function() return #inbox end
    GetInboxItem = function(i, a)
        local it = inbox[i] and inbox[i][a]
        if it then return it[1], it[2], it[3], it[4] end
    end
    GetItemCount = function(id, bank) if id == 2771 then return bank and 14 or 2 end return 0 end
    for _, f in ipairs(H.events.MAIL_INBOX_UPDATE or {}) do f.scripts.OnEvent(f, "MAIL_INBOX_UPDATE") end
    local me = M.alts.Data(UnitName("player"))
    me.bank = { [2771] = 30 }
    local c = ns.Game.itemCounts(2771)
    print("tooltips counts held", "mail record=" .. tostring(me.mail and me.mail[2771]) .. "," .. tostring(me.mail and me.mail[765]),
        string.format("bags=%d bank=%d mail=%d", c.bags, c.bank, c.mail), "footer=" .. plain(ns.itemCountsText(c)),
        "not held=" .. plain(ns.itemCountsText(ns.Game.itemCounts(1234))))
    GetInboxNumItems, GetInboxItem, GetItemCount = was[1], was[2], was[3]
    me.bank, me.mail = nil, nil
end

-- (2026-12-13, the user's pick A of /workspace/bag-tips-mockup.png, with B as
-- an option) the item hovered says what it changes against what is worn,
-- read off its comparison; other addons' rows in a darker band; each stat's
-- value flush against its name; the option draws both in one card
do
    local ui = ns.ui
    local item = ns.TooltipTypes[byKey.item.dataType]
    -- as the game colours them: the value in its own colour, then the name
    local function stat(key, amount, sign)
        local text = ns.Stats.text({ key = key, sign = sign or "+", amount = tostring(amount),
            percent = key == "CRIT_CHANCE" })
        local value, name = text:match("^(%S+)%s(.+)$")
        return { left = "|cffffffff" .. value .. "|r " .. name, right = "" }
    end
    local function model(name, quality, primary, secondary, deltas, extras)
        return ui.itemModel({ name = name, quality = quality, equippable = true, slot = "Cloth",
            primary = primary, secondary = secondary, deltas = deltas or {}, extras = extras or {} })
    end
    local hovered = model("Robe of the Archmage", 4, { stat("INTELLECT", 26), stat("STAMINA", 120) },
        { stat("CRIT_CHANCE", 1), stat("HEALING_POWER", 68) }, nil,
        { { left = "F1-Forever Inventory: 2", right = "" }, { left = "WH BiS: Phase 2", right = "" } })
    local worn = model("Robe of Power", 3, { stat("INTELLECT", 16), stat("STAMINA", 15) }, {}, {
        { sign = "+", amount = "10", name = "Intellect" }, { sign = "-", amount = "3", name = "Stamina" },
        { sign = "+", amount = "1%", name = "Critical Strike" }, { sign = "+", amount = "68", name = "Healing" } })
    local shopping = _G.ShoppingTooltip1 or CreateFrame("GameTooltip", "ShoppingTooltip1", UIParent)
    local wornPanel = ui.getPanel(shopping)
    local hadList = rawget(GameTooltip, "shoppingTooltips")
    GameTooltip.shoppingTooltips = { shopping }
    local panel = ui.getPanel(GameTooltip)
    local function words()
        local out = {}
        for _, t in ipairs(texts(panel)) do out[#out + 1] = { text = plain(t.text or ""), x = t.x, y = t.y, w = t.w,
            align = t.align } end
        return out
    end
    local function find(list, word, below)
        for _, t in ipairs(list) do
            if trimmed(t.text) == word and (not below or t.y > below) then return t end
        end
    end

    -- A: no comparison shown, nothing said of one
    shopping:Hide()
    item.render(panel, GameTooltip, hovered)
    print("tooltips compare none", "caption=" .. tostring(find(words(), "AGAINST EQUIPPED") ~= nil))
    -- shown: the caption, then the changes two to a row, the gains green
    wornPanel.model = worn
    shopping:Show()
    item.render(panel, GameTooltip, hovered)
    local list = words()
    local caption = find(list, "AGAINST EQUIPPED")
    local under = caption and caption.y or 1e9
    local int, intV = find(list, "Intellect", under), find(list, "+10", under)
    local sta, staV, crit = find(list, "Stamina", under), find(list, "-3", under), find(list, "Critical Strike", under)
    print("tooltips compare grid", "caption=" .. tostring(caption ~= nil),
        "under it=" .. tostring(caption and int and int.y > caption.y),
        "row 1=" .. tostring(int and sta and int.y == sta.y and sta.x > int.x),
        "row 2=" .. tostring(crit and int and crit.y > int.y and crit.x == int.x),
        "values right=" .. tostring(intV and intV.align == "RIGHT" and staV and staV.align == "RIGHT"))
    -- the stats above keep each value flush against its name
    local widths = {}
    for _, row in ipairs(hovered.primary) do widths[#widths + 1] = row.statColumn and row.statColumn[5] or -1 end
    for _, row in ipairs(hovered.secondary) do widths[#widths + 1] = row.statColumn and row.statColumn[5] or -1 end
    local own = {}
    for _, row in ipairs(hovered.primary) do own[#own + 1] = row.statColumn and math.ceil(ui.measureStyled(panel,
        row.statColumn[2], ui.styleOf("stats"))) or -2 end
    print("tooltips compare stat column", "widths=" .. table.concat(widths, ","),
        "primary own=" .. tostring(widths[1] == own[1] and widths[2] == own[2]))
    -- other addons' rows on a dark band as tall as they are
    local band
    for i = 1, panel.texturesUsed do
        local t = panel.texturePool[i]
        if t.shown and t.layer == "ARTWORK" and t.vertex and t.vertex[1] == 0 and t.vertex[4] == .32 then band = t end
    end
    local f1 = find(list, "F1-Forever Inventory: 2")
    local bis = find(list, "WH BiS: Phase 2")
    local top = band and -band.points.TOPLEFT[4]
    print("tooltips compare extras band", "band=" .. tostring(band ~= nil),
        "holds=" .. tostring(band and f1 and bis and f1.y > top and bis.y < top + band.h),
        "under grid=" .. tostring(band and int and top > int.y))
    print("tooltips compare kept", "worn panel=" .. tostring(wornPanel.merged) .. "/" .. tostring(wornPanel:GetAlpha()))

    -- B: one card; the worn panel kept unseen
    mdlui_TooltipsDB.itemCompareCard = true
    item.render(wornPanel, shopping, worn)
    item.render(panel, GameTooltip, hovered)
    list = words()
    local this, equipped = find(list, "THIS ITEM"), find(list, "EQUIPPED")
    local nameRow = find(list, "Intellect", this and this.y)
    local function onRow(word)
        for _, t in ipairs(list) do if trimmed(t.text) == word and nameRow and t.y == nameRow.y then return t end end
    end
    local mine, change, theirs = onRow("26"), onRow("+10"), onRow("16")
    print("tooltips compare card", "heads=" .. tostring(this ~= nil and equipped ~= nil),
        "row=" .. tostring(mine and change and theirs and mine.x < change.x and change.x < theirs.x),
        "worn named=" .. tostring(find(list, "Equipped: Robe of Power") ~= nil),
        "no grid=" .. tostring(find(list, "AGAINST EQUIPPED") == nil),
        "worn panel=" .. tostring(wornPanel.merged) .. "/" .. tostring(wornPanel:GetAlpha()))
    -- only on the item: a stat the worn one lacks, its value a dash
    local healing = find(list, "Healing Power")
    local dash
    for _, t in ipairs(list) do if healing and t.y == healing.y and t.text == "\226\128\148" then dash = t end end
    print("tooltips compare card dash", "healing=" .. tostring(healing ~= nil), "dash=" .. tostring(dash ~= nil))
    mdlui_TooltipsDB.itemCompareCard = nil
    item.render(wornPanel, shopping, worn)
    print("tooltips compare card off", "worn panel=" .. tostring(wornPanel.merged) .. "/" .. tostring(wornPanel:GetAlpha()))

    -- (2026-12-13) the pair: a shield hovered with a two-hander worn, the
    -- game's changes counted with a one-hander from the bags; its heading
    -- "(With ... in your main-hand)", a decimal and a grouped number
    local holder = CreateFrame("Frame", nil, UIParent)
    local function fontLine(text)
        local f = holder:CreateFontString()
        f:SetText(text)
        f:SetTextColor(1, 1, 1)
        f.IsForbidden = function() return false end
        return f
    end
    local appended = { "(With |cffffffffMining Pick|r equipped in your main-hand)", "|cffff2020-36.7|r damage per second",
        "|cff20ff20+1,776|r Armor", "|cffff2020-10|r Intellect", "|cff20ff20+3|r Spell Damage" }
    local lefts = { fontLine("Hand of the Zealous") }
    for _, text in ipairs(appended) do lefts[#lefts + 1] = fontLine(text) end
    local methods = { "NumLines", "GetLeftLine", "GetRightLine", "GetItem" }
    local kept = {}
    for _, name in ipairs(methods) do kept[name] = rawget(shopping, name) end
    shopping.NumLines = function() return #lefts end
    shopping.GetLeftLine = function(_, i) return lefts[i] end
    shopping.GetRightLine = function() return nil end
    shopping.GetItem = function() return "Hand of the Zealous", "|cffa335ee|Hitem:1:::|h[Hand of the Zealous]|h|r" end
    -- the client's line types, as the game has them (the stub has none)
    local lineTypes
    local function seek(fn, depth)
        for i = 1, 200 do
            local name, value = debug.getupvalue(fn, i)
            if not name then return end
            if name == "LINE" then return fn, i, value end
            if type(value) == "function" and depth > 0 then
                local f, at, v = seek(value, depth - 1)
                if f then return f, at, v end
            end
        end
    end
    local owner, at, value = seek(item.read, 3)
    if owner and value == nil then
        debug.setupvalue(owner, at, { ItemName = 0 })
        lineTypes = { owner, at }
    end
    local ok, read = pcall(item.read, shopping, { lines = { { lineIndex = 1, type = 0,
        leftText = "Hand of the Zealous", rightText = "" } } }, ns.Game)
    local got, rest = {}, {}
    for _, d in ipairs(ok and read and read.deltas or {}) do got[#got + 1] = d.sign .. d.amount .. " " .. d.name end
    for _, r in ipairs(ok and read and read.extras or {}) do rest[#rest + 1] = plain(r.left) end
    print("tooltips compare pair read", ok and (read and "ok" or "no model") or tostring(read), "note=" .. plain(read and read.deltaNote or "-"),
        "deltas=" .. table.concat(got, " | "), "extras=" .. table.concat(rest, " | "))
    -- (2026-12-13, the user's: stats gone from every weapon) a weapon's own
    -- "(23.7 damage per second)" in brackets is not the pair's heading: its
    -- stats after it stay its own, no change read
    lefts = { fontLine("Hand of the Zealous") }
    local own = { "113 - 170 Damage", "(23.7 damage per second)", "+12 Stamina", "+10 Intellect" }
    local lines = {}
    for i, text in ipairs(own) do
        lines[i] = { lineIndex = i, type = i == 1 and 0 or 99, leftText = text, rightText = "" }
    end
    table.insert(lines, 1, { lineIndex = 0, type = 0, leftText = "Hand of the Zealous", rightText = "" })
    local ok2, weapon = pcall(item.read, shopping, { lines = lines }, ns.Game)
    local seen = {}
    local function walk(t, depth)
        if depth > 3 or type(t) ~= "table" then return end
        for _, v in pairs(t) do
            if type(v) == "string" then
                local p = plain(v)
                if p:find("Stamina") or p:find("Intellect") or p:find("per second") then seen[p] = true end
            else
                walk(v, depth + 1)
            end
        end
    end
    if ok2 and weapon then
        local d = weapon.deltas
        weapon.deltas = nil
        walk(weapon, 0)
        weapon.deltas = d
    end
    local names = {}
    for k in pairs(seen) do names[#names + 1] = k end
    table.sort(names)
    print("tooltips compare own bracket", ok2 and (weapon and "ok" or "no model") or tostring(weapon),
        "deltas=" .. #(ok2 and weapon and weapon.deltas or {}), "kept=" .. table.concat(names, " | "))
    for _, name in ipairs(methods) do shopping[name] = kept[name] end
    if lineTypes then debug.setupvalue(lineTypes[1], lineTypes[2], nil) end
    -- the one from the bags says so, not "Equipped With"
    local pick = model("Mining Pick", 1, {}, {})
    pick.comparison, pick.equippedWith = true, true
    item.render(wornPanel, shopping, pick)
    local tag = wornPanel.equipped
    print("tooltips compare pair tag", tag and tag:IsShown() and tostring(tag.text.text) or "none")
    -- (2026-12-13, the user's) compared only with what is worn: the pick
    -- from the bags is kept unseen, and the change worked out from the
    -- worn two-hander alone, the game's count (with the pick) left aside
    local shopping2 = _G.ShoppingTooltip2 or CreateFrame("GameTooltip", "ShoppingTooltip2", UIParent)
    local pickPanel = ui.getPanel(shopping2)
    GameTooltip.shoppingTooltips = { shopping, shopping2 }
    local shield = model("Templar Shield", 3, { stat("STAMINA", 10), stat("INTELLECT", 6) }, {})
    shield.equipLoc = "INVTYPE_SHIELD"
    if ok and read then
        read.comparison, read.equipLoc = true, "INVTYPE_2HWEAPON"
        read.primary = { stat("STAMINA", 22), stat("INTELLECT", 16) }
        panel.model = shield
        wornPanel.model, pickPanel.model = read, pick
        shopping:Show()
        shopping2:Show()
        item.render(wornPanel, shopping, read)
        item.render(pickPanel, shopping2, pick)
        item.render(panel, GameTooltip, shield)
        local list2 = words()
        local under = (find(list2, "AGAINST EQUIPPED") or {}).y or 1e9
        local got = {}
        for _, t in ipairs(list2) do if t.y > under then got[#got + 1] = trimmed(t.text) end end
        print("tooltips compare worn only", "pick panel=" .. tostring(pickPanel.merged) .. "/" .. tostring(pickPanel:GetAlpha()),
            "worn panel=" .. tostring(wornPanel.merged) .. "/" .. tostring(wornPanel:GetAlpha()),
            "grid=" .. table.concat(got, " "))
        -- a two-hander hovered: the main hand only, not the off-hand beside it
        local reaper = model("Arcanite Reaper", 4, { stat("STAMINA", 13) }, {})
        reaper.equipLoc = "INVTYPE_2HWEAPON"
        local mace = model("Hand of Justice", 3, { stat("STAMINA", 8) }, {}, {
            { sign = "+", amount = "99", name = "Stamina" } })   -- the game counts the off-hand too
        mace.comparison, mace.equipLoc = true, "INVTYPE_WEAPON"
        local buckler = model("Buckler", 2, { stat("STAMINA", 3) }, {})
        buckler.comparison, buckler.equipLoc = true, "INVTYPE_SHIELD"
        panel.model = reaper
        wornPanel.model, pickPanel.model = mace, buckler
        item.render(wornPanel, shopping, mace)
        item.render(pickPanel, shopping2, buckler)
        item.render(panel, GameTooltip, reaper)
        list2 = words()
        under = (find(list2, "AGAINST EQUIPPED") or {}).y or 1e9
        got = {}
        for _, t in ipairs(list2) do if t.y > under then got[#got + 1] = trimmed(t.text) end end
        print("tooltips compare two-hander", "off-hand panel=" .. tostring(pickPanel.merged) .. "/"
            .. tostring(pickPanel:GetAlpha()), "main panel=" .. tostring(wornPanel.merged), "grid=" .. table.concat(got, " "))
        shopping2:Hide()
        pickPanel:Hide()
    end
    shopping:Hide()
    wornPanel:Hide()
    panel:Hide()
    GameTooltip.shoppingTooltips = hadList
end

-- (2026-12-13, pick A) the side a tooltip beside a marked window stands on,
-- where its comparisons go on out: away from the middle, by the window's place
do
    local medal = H.medalui
    local screen = { UIParent.w, UIParent.h }
    UIParent:SetSize(1920, 1080)
    local window = CreateFrame("Frame", nil, UIParent)
    window:SetSize(400, 300)
    medal.window.Mark(window, 1)
    local slot = CreateFrame("Button", nil, window)
    local function facing(x)
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", x, -200)
        return tostring((MedalUI_TooltipFacing(slot)))
    end
    print("tooltips facing", "window left=" .. facing(40), "window right=" .. facing(UIParent:GetWidth() - 440),
        "elsewhere=" .. tostring((MedalUI_TooltipFacing(UIParent))))
    medal.window.Unmark(window)
    window:Hide()
    UIParent.w, UIParent.h = screen[1], screen[2]
end
