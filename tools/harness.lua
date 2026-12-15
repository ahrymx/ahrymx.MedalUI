-- Load MedalUI outside the game against a stubbed WoW API and print every
-- named region's resolved rectangle, in art pixels from the console's
-- top-left. tools/preview.py draws them over the art.
--
--   lua5.1 tools/harness.lua [solo|group] [strips [nochat] | side [noside] | bar [nobar|rows2|rows3|bare|beamcast]
--                            | bags [nobags]]
--                            [modern] [CLASS]
--
-- "bar" prints the action bar instead, as 1080p screen pixels to compare
-- with assets/layer2.png: the settings page, the bar, its plate and pager,
-- the class resource in the lower row (CLASS, PALADIN by default), a cast
-- over it and its interruption, the adopted buttons, then the live options
-- played through the page (art colour, each visibility mode) and a page
-- change. "nobar" plays a saved
-- Action bar option that is off; "rows2" and "rows3" a saved Rows option;
-- "bare" a saved Bare icons option; "beamcast" saved Experience and
-- Reputation cast options.
--
-- "strips" prints the corner strips, the chat panel with Blizzard's chat in
-- it (and Blizzard's passes over it: its saved layout, a fade, focus, a tab
-- change, windows docking and leaving), and, with "modern", the timeless
-- buffs through a combat. "strips nochat" plays a saved Chat panel option
-- that is off.
--
-- "side" prints the side panel on the right strip, the chat panel's
-- mirror: its tabs, column buttons and scroll bar, then the Loot tab through
-- the chat's loot lines, money and currency (and, with "modern", the loot
-- history's boss drops and the rolls the chat tells twice), its column
-- buttons and options; then, with "modern", the Meter tab over a stubbed
-- C_DamageMeter, out of combat and in it (every number and name secret),
-- through its column buttons, headings, scroll and reset; then the Auras
-- tab over stubbed buffs and debuffs, sorted, through combat (every time,
-- name and stack secret), its column buttons, scroll, ticks and right
-- clicks; then the tab options. "side noside" plays a saved Side panel
-- option that is off.
--
-- "bags" (with "modern") prints the bags window over a stubbed C_Container
-- and Blizzard's bag frames: hidden under ns.hidden, their opening and
-- closing followed, every slot in the grid, then the groups, the search, the
-- sort, the item levels, a bag swapped for a smaller one, events while shown
-- and while closed, dragging and the options. Without "modern" there are no
-- combined bags and no window. "bags nobags" plays a saved Bags window
-- option that is off.
--
-- "modern" swaps the Classic-era world for an Edit Mode one shaped like
-- Forever 1.60 and retail 12.x: secret values (health, power, combo points,
-- cooldowns, a secret cast), C_ActionBar with no globals, MainActionBar and
-- MultiBarBottomLeft, a MicroMenu in Forever's order, BagsBar, the reagent
-- bag, and Blizzard's re-skinning methods. Lua's own arithmetic, comparison
-- and concatenation on a secret raise, as in the game; a truth test cannot
-- be trapped here.
local ADDON = "WoW/Interface/AddOns/MedalUI/"
local args, modern, pass = {}, false, {}   -- pass: each mode's flag (pass.bags, ...)
local argClass
-- "ruRU" (any four-letter locale, ab + CD): the client's language; its
-- translation loads and the face follows it (core.lua). Unasked, enUS
-- (a global: the main chunk is at its local limit)
argLocale = nil
for _, a in ipairs(arg) do
    if a == "modern" then modern = true
    -- "theme": the Class theme saved (General > Theme); at the end, every
    -- region still wearing gold is listed by where it was painted
    elseif a == "theme" then pass.theme = true
    -- "theme:MAGE": the pass under one class's theme, whoever plays (2026-11-26)
    elseif a:match("^theme:%u+$") then pass.theme, themeWant = true, "class:" .. a:sub(7)
    elseif a:match("^%l%l%u%u$") then argLocale = a
    elseif a:match("^%u+$") then argClass = a
    else table.insert(args, a) end
end
local grouped = args[1] == "group"
pass.strips = args[2] == "strips"
pass.bar = args[2] == "bar"
pass.side = args[2] == "side" or args[2] == "zone" or args[3] == "zone"
-- "zone" (alone: the Medallion; after "light": the Central Console, whose
-- map moves) plays the side panel's Zone tab (strips/zone.lua): the minimap
-- lent into its well and given back, its place left empty, this zone's
-- quests, and the column.
pass.zone = args[2] == "zone" or args[3] == "zone"
-- "dispel" (console/auras.lua): what a Forever shaman dispels, read from
-- the spells known (Cure Poison, Cure Disease), each type's option and
-- colour, the Highlights group's note and greyed types, and the aggro glow.
pass.dispel = args[2] == "dispel" or args[3] == "dispel"
-- "toasts" (2026-12-06): Blizzard's toasts in the iron (window/toasts.lua):
-- stub toasts of each kind dressed, their place and its stacking down
pass.toast = args[2] == "toasts"
local savedNoSide = args[3] == "noside"
pass.bags = args[2] == "bags"
local savedNoBags = args[3] == "nobags"
-- "bank" (with "modern") plays the bank (inventory/bank.lua) over a stubbed
-- C_Bank: Blizzard's BankFrame parked and followed, the views, the search,
-- Sort, the bag slots and Purchase, the window detached and docked, the
-- character window standing over it, the tracker and the NPC box under it,
-- and the Warband page. "bank nobank" plays the option off.
pass.bank = args[2] == "bank"
-- "character" (with "modern": Forever's six pages; "modern retail": retail's
-- three) plays the character window (character/): Blizzard's window kept
-- under ns.hidden and followed, its page switches, the tabs and the cross
-- in their row, and each page over stubbed data. "character nochar" plays a
-- saved Character window option that is off.
pass.character = args[2] == "character"
local characterRetail = pass.character and args[3] == "retail"
local savedNoCharacter = pass.character and args[3] == "nochar"
-- "spellbook" (with "modern": Forever's book; "modern retail": retail, where
-- it is not built) plays the spellbook window (spells/): Blizzard's
-- player-spells frame loaded on demand and followed, a tab per skill line and
-- the pet's coming and going, the pages, and the secure layer through combat.
pass.spell = args[2] == "spellbook"
local spellRetail = pass.spell and args[3] == "retail"
-- "talents" (with "modern": Forever's; "modern retail": not built) plays the
-- talents window (spells/talents.lua) over a stubbed tree of three groups:
-- staging, Apply and Reset, the Primary and Secondary talents, combat, and
-- the frame it shares with the spellbook.
pass.talent = args[2] == "talents"
-- "inspect" (with "modern": Forever's; "modern retail": retail's) plays the
-- inspect window (inspect/): Blizzard_InspectUI loaded by the first
-- InspectUnit, its frame parked on the veil and followed, the target's gear
-- on the character page's doll, the summary under it, and the window
-- closing with Blizzard's. "inspect noinspect" plays the option off.
-- (kept on args, not a local: the main chunk is at Lua's 200)
args.inspect = args[2] == "inspect" and { retail = args[3] == "retail", off = args[3] == "noinspect" } or nil
local talentRetail = pass.talent and args[3] == "retail"
-- "professions" (with "modern": Forever's; "modern retail": not built) plays
-- the professions window (professions/) over stubbed professions: the
-- overview's cards and their spells, a tab per profession that crafts, the
-- recipes, Create, the filters, a profession learned, combat, and one window
-- on the right strip.
pass.prof = args[2] == "professions"
local profRetail = pass.prof and args[3] == "retail"
-- "quests" (with "modern") plays the quest tracker (quests/) over a stubbed
-- quest log of three zones: the anchor, the sorts, a fold, the minimise, the
-- clicks, the item buttons, combat holding the rows still, and the character
-- window standing over it. "quests questie" adds a stub of Questie that
-- becomes ready after login (its tracked set, its items, its untrack);
-- "quests broken" one whose every call raises.
pass.quest = args[2] == "quests" or args[2] == "questlog"
-- "questlog" (with "modern") plays the quest log (quests/log.lua, drop.lua,
-- page.lua) over the same quest log, with rewards: the window on the right
-- strip (solid, its margin's row, exclusive with another docked there), its
-- rows, folds, zone eyes, search and margin, the watch limit, the
-- Drop window's picks, confirm and abandon, a quest's page, and the game's
-- log taken over (the key, retail's map and ToggleQuestLog). "questlog
-- classic" plays Classic's QuestLogFrame and its global abandon calls.
pass.questLog = args[2] == "questlog"        
questLogClassic = pass.questLog and args[3] == "classic"
-- "lfg" (with "modern") plays the LFG / Who window (social/) over a stubbed
-- Forever group finder (C_LFGList: four categories, three groups, your
-- listing) and Who: the box on the chat box, Browse's rows, filters and an
-- open group, List me's roles, picks, note and listing, Who's picks,
-- answers and buttons, Blizzard's LFG frame parked and followed, the
-- Friends window's Who tab taken, the covers and Escape. "lfg retail" has
-- retail's Group Finder: Who alone.
pass.lfg = args[2] == "lfg"
-- "gamemenu" (with "modern") plays the game menu (window/gamemenu.lua):
-- Blizzard's GameMenuFrame stubbed with its pool of buttons, taken docked
-- and as the Medallion ring. "gamemenu game" leaves the game's.
pass.gamemenu = args[2] == "gamemenu"
-- "cdm" (with "modern") plays the Cooldown Manager (cooldowns/): the game's
-- CooldownViewerSettings stubbed with its parts and categories, its three
-- icon viewers with their spells; the window dressed on the LFG window's
-- place, the viewers' spells as medallions over the console. The LFG
-- window's stubs come with it. "cdm off" plays both options off.
pass.cdm = args[2] == "cdm"
-- "cc" (with "modern") plays Click Casting (spells/clickcast.lua): the
-- game's ClickBindingFrame stubbed with its rows, its list of bindings and
-- its foot; dressed in the LFG window's place, sharing it with the LFG
-- window and the Cooldown Manager (their stubs come with it). "cc off"
-- plays the option off.
pass.cc = args[2] == "cc"
lfgRetail = pass.lfg and args[3] == "retail"
local questieStub = pass.quest and args[3] == "questie"
local questieBroken = pass.quest and args[3] == "broken"
-- "npc" (with "modern") plays the NPC box (npc/): gossip, the four quest
-- pages and the vendor over stubbed APIs, Blizzard's three frames parked and
-- followed, the tracker covered, the chat box held. "npc nochat" plays the
-- chat box off: nothing built, nothing parked; "npc nonpc" the option off.
pass.npc = args[2] == "npc"
-- "mail" (with "modern") plays the mailbox's page of the NPC box
-- (npc/mail.lua): six letters, Open all step by step (the bags filling, the
-- mailbox closing, Stop), the send form and its wells, and the names it keeps.
pass.mail = args[2] == "mail"
-- "radial" loads the mdlui_RadialMenu companion after MedalUI and plays it
-- (tools/harness/radial.lua).
pass.radial = args[2] == "radial"
-- "tooltips" loads MedalUI's tooltips (tooltips/) after the rest and draws its
-- style editor's samples (tools/harness/tooltips.lua).
pass.tooltips = args[2] == "tooltips"
local barOff = args[3] == "nobar"
local savedRows = tonumber((args[3] or ""):match("^rows(%d)$"))
local savedBare = args[3] == "bare"
local savedNoChat = args[3] == "nochat"
local savedBeam = args[3] == "beamcast"
local savedSimParty = args[2] == "simparty" or args[3] == "simparty" or args[4] == "simparty"
pass.light = args[2] == "light"
-- "unbound" (2026-11-27): the profile with nothing docked (console/unbound.lua,
-- bars/free.lua): each piece on its holder, the bars' shapes, the movers, the
-- minimap in its corner
pass.unbound = args[2] == "unbound"
pass.available = args[2] == "available"
-- "profiles" loads a saved table from before profiles (flat, every option at
-- the top, the light profile's forced rows) and plays the layers: a choice
-- per profile (the console's) and global (the rest) through profile switches,
-- each profile's own choices coming back with it, and Reset profile.
-- "profiles saved" loads one already layered, as every later login does.
pass.profiles = args[2] == "profiles"
pass.move = args[2] == "move"      -- moving and scaling the consoles (movers.lua)
pass.look = args[2] == "look"      -- the Action Bar page's Text and Cooldowns options
-- "keybind" (alone, or after "light") plays the hover binding mode
-- (keybind.lua): /mdlui kb and the page's button, binding through the
-- binder, the chords, the keys it skips, a key moved off another button,
-- Esc, the fade it lifts, and combat ending it.
pass.keybind = args[2] == "keybind" or args[3] == "keybind"
-- "paging" (alone, with rows at 3, or after "light" for the centre grid)
-- plays the Paging page (bars/paging.lua): each bar's state driver by its
-- option, the secure snippet run as the game would run it, Custom's editor,
-- combat holding a change back, and the options kept per profile.
pass.paging = args[2] == "paging" or args[3] == "paging"
-- "row" (after "light") plays the horizontal party row (console/party_row.lua):
-- "minimap" (alone: the Medallion; after "light": the Central Console) plays
-- the minimap: in the corner always (2026-12-01), its size and place, Shared > Minimap.
pass.minimap = args[2] == "minimap" or args[3] == "minimap"
pass.fade = args[2] == "fade" or args[3] == "fade"      -- the console's and the overhead's fading
-- "predict": heal prediction on the health bars (console/predict.lua); a global
pass.predict = args[2] == "predict" or args[3] == "predict"
local actionPage = 1
local class = argClass or "PALADIN"

-- ------------------------------------------------------------ secrets
local Secret = {}
local function refuse() error("secret value used in Lua arithmetic or comparison", 2) end
for _, m in ipairs({ "__add", "__sub", "__mul", "__div", "__mod", "__pow", "__unm", "__concat",
    "__lt", "__le", "__eq", "__len", "__index", "__newindex", "__call" }) do Secret[m] = refuse end
Secret.__tostring = function() return "<secret>" end
local function secret() return setmetatable({}, Secret) end
local function isSecret(v) return getmetatable(v) == Secret end
-- the talents' console (spells/talents.lua): its medallion, title, lines
function TalentConsole(c)
    if c.shown == false then return "(hidden)" end
    local first
    if c.tabs then
        -- a tree's panel: its tabs (the held one starred), then its row
        local t = {}
        for _, cell in ipairs(c.cells) do
            if cell:IsShown() then
                table.insert(t, (cell.line:IsShown() and "*" or "") .. tostring(cell.name.text) .. " "
                    .. tostring(cell.count.text))
            end
        end
        first = table.concat(t, ", ")
    else
        first = tostring(c.title.text) .. " / " .. tostring(c.line.text)
    end
    local row = string.format("%s | %s %s", first, tostring(c.number.text),
        (tostring(c.caption.text):gsub("\n", " ")))
    -- (a tree's panel has no status: the foot's line says what comes next)
    if c.tabs then return row .. (c.state and " | status!" or "") end
    return row .. string.format(" | %s / %s", tostring(c.state.text), tostring(c.status.text))
end
local secretsUsed = 0

-- ------------------------------------------------------------ regions
local Region = {}
local noTimer = false   -- a client whose status bars have no timer (the auras' fallback)
Region.__index = function(self, k)
    if noTimer and k == "SetTimerDuration" then return nil end
    local m = rawget(Region, k)
    if m then return m end
    -- unstubbed widget methods (verbs) are no-ops; anything else, a part a
    -- button may lack (SlotArt) or a mixin method a client lacks
    -- (UpdateButtonArt), stays nil as in WoW
    if type(k) == "string" and k:match("^[SG]et%u") or k:match("^Is%u") or k:match("^Enable")
        or k:match("^Disable") or k:match("^Register") or k:match("^Unregister") or k:match("^Hook")
        or k:match("^Add%u") or k:match("^Remove%u") or k:match("^Clear%u") then
        if not modern and (k == "GetCountdownFontString" or k == "SetTimerDuration"
            or k == "SetMinimumCountdownDuration") then return nil end
        return function() end
    end
end
-- a cooldown's Clear (the game's; not a verb the stub knows)
function Region:Clear() self.start, self.duration = nil, nil end
local all = {}
local function new(kind, parent, name)
    local r = setmetatable({ kind = kind, parent = parent, points = {}, w = 0, h = 0,
        shown = true, scripts = {}, attrs = {}, name = name, level = 0 }, Region)
    if parent then
        r.level = parent.level + 1
        parent.all_ = parent.all_ or {}
        table.insert(parent.all_, r)
    end
    table.insert(all, r)
    if name then _G[name] = r end
    return r
end
-- resolved rectangles are cached; any move or resize after one has been
-- read drops them all, so a region placed again is measured again (a
-- generation count: a rectangle kept from an older one is stale; walking
-- every region on each move took most of a long mode's time)
all.gen = 0
local function moved()
    all.gen = all.gen + 1
end
function Region:SetPoint(p, rel, rp, x, y)
    moved()
    -- the game's own check: a point by name, offsets as plain numbers
    if type(p) ~= "string" or isSecret(rp) or isSecret(x) or isSecret(y) then
        error(self.kind .. ':SetPoint(): Usage: ("point" [, region or nil] [, "relativePoint"] [, offsetX, offsetY]', 2)
    end
    if type(rel) ~= "table" then rel, rp, x, y = self.parent, p, rel, rp end
    if type(rp) ~= "string" then rp, x, y = p, rp, x end
    -- the game's own refusal (checked in the cdm pass): an anchor to a region
    -- that hangs on this one, through its anchors or a scroll frame it is in
    if anchorCycles and rel then
        local seen = {}
        local function on(r)
            if r == self then return true end
            if not r or seen[r] then return false end
            seen[r] = true
            for _, q in pairs(r.points or {}) do if on(q[1]) then return true end end
            return r.parent and r.parent.kind == "ScrollFrame" and on(r.parent) or false
        end
        if on(rel) then
            error("Action[SetPoint] failed because[Cannot anchor to a region dependent on it]", 2)
        end
    end
    if not self.points[p] then
        self.order = self.order or {}
        table.insert(self.order, p)
    end
    self.points[p] = { rel or self.parent, rp or p, x or 0, y or 0 }
end
function Region:ClearAllPoints() moved(); self.points, self.all, self.order = {}, nil, nil end
-- the points in the order they were set, as the game numbers them
-- (SetAllPoints is two: the corners, as the game reports it)
function Region:GetNumPoints()
    if self.all then return 2 end
    return self.order and #self.order or 0
end
-- a font: the face, the size, the flags (the editor reads and sets it)
function Region:SetFont(face, size, flags)
    -- (as the game: a height of 0 or less is refused)
    if type(size) == "number" and size <= 0 then
        error(string.format("FontString:SetFont(): Invalid font height (%f): height must be > 0", size), 2)
    end
    self.font = { face, size, flags }
end
function Region:SetSpacing(n) self.spacing = n end
function Region:GetFont()
    if self.font then return self.font[1], self.font[2], self.font[3] end
end
function Region:SetAllPoints(rel) moved(); self.all = rel or self.parent end
function Region:SetSize(w, h) moved(); self.w, self.h = w, h end
function Region:SetHitRectInsets(l, r, t, b) self.hitInsets = { l, r, t, b } end
function Region:SetMaskTexture(path) self.mask = path end
function Region:SetIgnoreParentAlpha(on) self.ignoreParentAlpha = on end
function Region:IsIgnoringParentAlpha() return self.ignoreParentAlpha == true end
function Region:SetScale(s) moved(); self.scale = s end
function Region:GetScale() return self.scale or 1 end
-- against the screen: every scale up the parents (UIParent's counts as 1)
function Region:GetEffectiveScale()
    local s, f = 1, self
    while f do s, f = s * (f.scale or 1), f.parent end
    return s
end
function Region:GetRegions()
    local out = {}
    for _, f in ipairs(self.all_ or {}) do
        if f.kind == "Texture" or f.kind == "FontString" then table.insert(out, f) end
    end
    return unpack(out)
end
function Region:SetWidth(w) moved(); self.w = w end
function Region:SetHeight(h) moved(); self.h = h end
function Region:GetFrameLevel() return self.level end
function Region:SetFrameLevel(l) self.level = l end
function Region:SetID(id) self.idOf = id end
function Region:GetID() return self.idOf end
function Region:GetFrameStrata() return self.strata or "LOW" end
function Region:SetFrameStrata(s) self.strata = s end
-- a frame's children are frames, as the game's GetChildren gives them:
-- those made under it and those moved in, while it is still their parent
HARNESS_REGION_KINDS = { Texture = true, FontString = true, MaskTexture = true, Line = true }
function Region:SetParent(p)
    if p and p ~= self.parent and not HARNESS_REGION_KINDS[self.kind] then
        p.moved_ = p.moved_ or {}
        table.insert(p.moved_, self)
    end
    self.parent = p
end
function Region:SetClipsChildren(on) self.clipsChildren = on end
-- Animation groups, in the dispel pass only (the fill's swell and sweep,
-- console/auras.lua DispelWaves): what was asked of them, kept to be read.
-- And in the unbound pass (the long resource bar's empty sweep, 2026-12-10).
-- Elsewhere the client's are absent, as the code that guards them expects.
if pass.dispel or pass.unbound then
    function Region:CreateAnimationGroup()
        local g = { anims = {}, playing = false, target = self }
        function g:SetLooping(l) self.looping = l end
        function g:Play() self.playing = true end
        function g:Stop() self.playing = false end
        -- (2026-12-10) its scripts (OnLoop: a pass ended, the next begun)
        g.scripts = {}
        function g:SetScript(k, f) self.scripts[k] = f end
        function g:GetScript(k) return self.scripts[k] end
        function g:CreateAnimation(kind)
            local a = { kind = kind }
            function a:SetDuration(d) self.duration = d end
            function a:SetOffset(x, y) self.offset = { x, y } end
            -- (2026-12-12) an Alpha's (dead.lua, the rez's breath)
            function a:SetFromAlpha(v) self.from = v end
            function a:SetToAlpha(v) self.to = v end
            function a:SetSmoothing(v) self.smoothing = v end
            self.anims[#self.anims + 1] = a
            return a
        end
        return g
    end
end
function Region:Show()
    self.shown = true
    if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Region:Hide()
    self.shown = false
    if self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Region:SetShown(s)
    if s then self:Show() else self:Hide() end
end
function Region:SetScript(k, f) self.scripts[k] = f end
function Region:GetScript(k) return self.scripts[k] end
function Region:SetAttribute(k, v) self.attrs[k] = v end
function Region:RegisterForClicks(...) self.clicks = { ... } end
function Region:RegisterForDrag(...) self.drag = { ... } end
function Region:SetAltArrowKeyMode(on) self.altArrows = on end
function Region:GetAttribute(k) return self.attrs[k] end
function Region:SetFrameRef(k, f) self.refs = self.refs or {}; self.refs[k] = f end
function Region:GetFrameRef(k) return self.refs and self.refs[k] end
function Region:SetTexture(t, h, v) self.texture, self.atlas, self.wrapH, self.wrapV = t, nil, h, v end
function Region:GetTexture() return self.texture end
function Region:SetColorTexture(r, g, b, a) self.color, self.atlas = { r, g, b, a }, nil end
function Region:SetAtlas(a) self.atlas = a end
function Region:GetAtlas() return self.atlas end
function Region:SetVertexColor(r, g, b, a) self.vertex = { r, g, b, a } end
-- a horizontal gradient's way: ">" brighter at the left, "<" at the right
function fadeDir(t)
    local g = t and t.gradient
    if not g then return "flat" end
    local function A(c)
        if type(c) ~= "table" then return 0 end
        if c.GetRGBA then return select(4, c:GetRGBA()) or 0 end
        return c.a or c[4] or 0
    end
    local l, r = A(g[2]), A(g[3])
    return l > r and ">" or l < r and "<" or "="
end
-- (2026-11-26) a button's bronze (window/shell.lua Metal): its halves' light,
-- "^" brighter at the top, "v" at the foot; its lit lines; whether its well
-- shows instead; its glyph's tint; or "none"
function harnessMetal(b)
    local m = b and b.metal
    if not m then return "none" end
    local function way(t)
        local g = t.gradient
        if not g then return "flat" end
        local function L(c)
            if type(c) ~= "table" then return 0 end
            local r, gg, bb = c.r or c[1] or 0, c.g or c[2] or 0, c.b or c[3] or 0
            if c.GetRGBA then r, gg, bb = c:GetRGBA() end
            return r + gg + bb
        end
        return L(g[3]) > L(g[2]) and "^" or "v"
    end
    local v = b.icon and b.icon.vertex
    return string.format("%s%s/%s%s lines=%s,%s well=%s glyph=%s", m.upper.shown == false and "-" or "",
        way(m.upper), m.lower.shown == false and "-" or "", way(m.lower), tostring(m.shine.shown ~= false),
        tostring(m.under.shown ~= false), tostring(b.well and b.well.shown ~= false),
        v and string.format("%.2f", v[1]) or "-")
end
function Region:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
function Region:SetShadowOffset(x, y) self.shadowOffset = { x, y } end
function Region:SetShadowColor(r, g, b, a) self.shadowColor = { r, g, b, a } end
function Region:SetBlendMode(m) self.blend = m end
function Region:GetBlendMode() return self.blend or "BLEND" end
function Region:SetText(t)
    if isSecret(t) then secretsUsed = secretsUsed + 1 end
    self.text = t
end
-- a secret alpha marks the frame's alpha secret for good (Blizzard's
-- SecretAspect.Alpha: nothing clears it short of SetToDefaults), and every
-- frame under it reads its own alpha back as a secret too
function Region:SetAlpha(a)
    if isSecret(a) then
        self.alphaAspect = true
        a = rawget(a, "v") or 1
    end
    self.alpha = a
end
-- the modern client's: a boolean (a secret's, from its hidden v) picks the alpha
function Region:SetAlphaFromBoolean(v, yes, no)
    local secretOne = isSecret(v)
    if secretOne then v = rawget(v, "v") end
    self.alpha, self.alphaSecret = v and (yes or 1) or (no or 0), secretOne
end
function Region:SetFormattedText(f, ...)
    for i = 1, select("#", ...) do
        if isSecret(select(i, ...)) then
            secretsUsed = secretsUsed + 1
            -- the game's text is secret too: GetText hands back a secret
            self.text = secret()
            return
        end
    end
    self.text = string.format(f, ...)
end
-- a button's state textures, and the atlases Blizzard puts on them
for _, state in ipairs({ "Normal", "Pushed", "Highlight", "Checked", "Disabled" }) do
    -- a path makes a texture of it, as in WoW
    Region["Set" .. state .. "Texture"] = function(self, t)
        if type(t) == "string" then
            local path = t
            t = new("Texture", self)
            t:SetTexture(path)
        end
        self[state:lower() .. "Tex"] = t
    end
    Region["Get" .. state .. "Texture"] = function(self) return rawget(self, state:lower() .. "Tex") end
    -- the worst case: the atlas arrives on a fresh texture, so nothing set on
    -- the old one (a mute, a colour) carries over
    Region["Set" .. state .. "Atlas"] = function(self, a)
        local t = new("Texture", self)
        t:SetAtlas(a)
        self[state:lower() .. "Tex"] = t
    end
end
function Region:GetChildren()
    local out, seen = {}, {}
    for _, list in ipairs({ self.all_ or {}, self.moved_ or {} }) do
        for _, f in ipairs(list) do
            if not seen[f] and not HARNESS_REGION_KINDS[f.kind] and f.parent == self then
                seen[f] = true
                table.insert(out, f)
            end
        end
    end
    return unpack(out)
end
function Region:GetButtonState() return self.state or "NORMAL" end
function Region:IsEnabled() return not self.disabled end
function Region:SetEnabled(on) self.disabled = not on end
function Region:Enable() self.disabled = false end
function Region:Raise() self.raised = (self.raised or 0) + 1 end
function Region:Disable() self.disabled = true end
function Region:SetReverseFill(v) self.reverse = v end
function Region:GetReverseFill() return self.reverse end
function Region:SetMinMaxValues(a, b) self.min, self.max = a, b end
function Region:SetStatusBarColor(r, g, b) self.barColor = { r, g, b } end
function Region:SetValue(v)
    if isSecret(v) then secretsUsed = secretsUsed + 1 end
    self.value = v
end
function Region:GetZoom() return 0 end
function Region:GetZoomLevels() return 5 end
function Region:CreateTexture(_, layer, _, sub)
    local t = new("Texture", self)
    t.layer, t.sub = layer, sub
    return t
end
function Region:CreateFontString() return new("FontString", self) end
-- a line: its two ends, each a point on a region
function Region:CreateLine(_, layer)
    local l = new("Line", self)
    l.layer = layer
    function l:SetStartPoint(point, rel, x, y) self.from = { point, rel, x or 0, y or 0 } end
    function l:SetEndPoint(point, rel, x, y) self.to = { point, rel, x or 0, y or 0 } end
    function l:SetThickness(t) self.thickness = t end
    return l
end
local events = {}
-- registering one already registered changes nothing, as in WoW
local function listening(f, e)
    for _, g in ipairs(events[e] or {}) do
        if g == f then return true end
    end
end
function Region:RegisterUnitEvent(e, unit)
    if e == "UNIT_HEALTH_FREQUENT" then error("unknown event " .. e) end
    events[e] = events[e] or {}
    if not listening(self, e) then table.insert(events[e], self) end
    self.unitOf = self.unitOf or {}
    self.unitOf[e] = unit
end
function Region:GetStatusBarTexture()
    self.fill = self.fill or new("Texture", self)
    self.fill.fillOf = self     -- (2026-11-29) measured by its bar's value (resolve)
    return self.fill
end
function Region:SetHideCountdownNumbers(h) self.hideNumbers = h end
-- a cooldown's sweep, its edge and its end flash (the Action Bar's Cooldowns options)
function Region:SetDrawSwipe(on) self.drawSwipe = on end
function Region:SetSwipeTexture(t) self.swipeTexture = t end
function Region:SetUseCircularEdge(on) self.circular = on end
function Region:SetDrawEdge(on) self.drawEdge = on end
function Region:SetDrawBling(on) self.drawBling = on end
-- (2026-11-30) an aura's shade: its darkness, and its side (Shared > Auras, Look)
function Region:SetSwipeColor(r, g, b, a) self.swipeColor = { r, g, b, a } end
function Region:SetReverse(on) self.reverse = on end
function Region:GetCountdownFontString()
    if not modern then return end
    self.countdown = self.countdown or new("FontString", self)
    return self.countdown
end
function Region:SetTimerDuration(d, _, direction) self.timer = { d, direction } end

-- Resolve a region to { left, top, right, bottom } in the console's units,
-- y growing downward. Points are relative to the console unless anchored on
-- UIParent; that is enough for this addon.
local function anchor(r, p)
    local x = p:find("LEFT") and r[1] or p:find("RIGHT") and r[3] or (r[1] + r[3]) / 2
    local y = p:find("TOP") and r[2] or p:find("BOTTOM") and r[4] or (r[2] + r[4]) / 2
    return x, y
end
-- A region's offsets and size are in its own scale: its own SetScale times
-- every parent's (the console's own counts as 1, the units printed).
local scaleRoot
local function scaleOf(f)
    local s = 1
    while f and f ~= scaleRoot do
        s = s * (f.scale or 1)
        f = f.parent
    end
    return s
end
local resolve
resolve = function(f)
    if f.fixed then return f.fixed end     -- the console, and the screen, as the passes pin them
    if f.rect and f.rectGen == all.gen then return f.rect end
    if f.isScreen then return { 0, 0, 1e6, 1e6 } end
    if f.all then f.rect = resolve(f.all); f.rectGen = all.gen; return f.rect end
    -- (2026-11-29) a status bar's fill: its share of the bar, from the end
    -- it fills from (a secret's value as the harness holds it); never kept,
    -- as a value moves it without a move
    if f.fillOf and not next(f.points) then
        local bar = f.fillOf
        local r = resolve(bar)
        if not (r[1] and r[3]) then return r end
        local function plain(v) if isSecret(v) then return rawget(v, "v") end return v end
        local lo, hi, v = plain(bar.min) or 0, plain(bar.max) or 1, plain(bar.value) or 0
        local share = hi > lo and math.max(0, math.min(1, (v - lo) / (hi - lo))) or 0
        local w = (r[3] - r[1]) * share
        if bar.reverse then return { r[3] - w, r[2], r[3], r[4] } end
        return { r[1], r[2], r[1] + w, r[4] }
    end
    local L, T, R, B
    local k = scaleOf(f)
    local w, h = (f.w or 0) * k, (f.h or 0) * k   -- a frame sized by its anchors alone has no size of its own
    for p, a in pairs(f.points) do
        local ax, ay = anchor(resolve(a[1]), a[2])
        ax, ay = ax + a[3] * k, ay - a[4] * k
        if p:find("LEFT") then L = ax elseif p:find("RIGHT") then R = ax end
        if p:find("TOP") then T = ay elseif p:find("BOTTOM") then B = ay end
        if not p:find("LEFT") and not p:find("RIGHT") then f.cx = ax end
        if not p:find("TOP") and not p:find("BOTTOM") then f.cy = ay end
    end
    L = L or (R and R - w) or (f.cx and f.cx - w / 2)
    R = R or (L and L + w)
    T = T or (B and B - h) or (f.cy and f.cy - h / 2)
    B = B or (T and T + h)
    f.rect = { L, T, R, B }
    f.rectGen = all.gen
    return f.rect
end
-- a text sized by secret words has a secret size, as in the game
local function secretText(r) return r.kind == "FontString" and isSecret(r.text) end
local function heldAcross(r)
    local left, right = false, false
    for q in pairs(r.points or {}) do
        if q:match("LEFT$") then left = true elseif q:match("RIGHT$") then right = true end
    end
    return r.all or (left and right)
end
function Region:GetHeight() if secretText(self) then return secret() end return self.h end
function Region:GetWidth()
    if secretText(self) and not heldAcross(self) then return secret() end
    -- (2026-11-29) a health bar with prediction layers (console/predict.lua)
    -- is sized by its anchors: its width as the game would give it
    if (self.w or 0) == 0 and self.predict then
        local ok, r = pcall(resolve, self)      -- (a frame not placed yet: no width)
        moved()     -- measured now, it must not keep what it measured before the console is pinned
        return ok and r[1] and r[3] and r[3] - r[1] or 0
    end
    return self.w
end
function Region:GetName() return self.name end
function Region:GetParent() return self.parent end
function Region:GetText() return self.text end
-- shown, and every parent up the chain shown too, as in WoW
function Region:IsVisible()
    local f = self
    while f do
        if not f.shown then return false end
        f = f.parent
    end
    return true
end
function Region:IsShown() return self.shown end
-- as in WoW: the frame hears none of them after, until registered again
function Region:UnregisterAllEvents()
    self.unregistered = true
    for _, list in pairs(events) do
        for i = #list, 1, -1 do
            if list[i] == self then table.remove(list, i) end
        end
    end
end
-- ~Marcellus SC 15px; an inline icon (|T...|t) two letters wide, colour codes none
function Region:GetStringWidth()
    local t = (self.text or ""):gsub("|T.-|t", "..")
    return #t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * 7
end
-- wrapped at its width, 6 a character, 14 a line; each line of a text
-- with line breaks wrapped on its own
function Region:GetStringHeight()
    if self.wrap == false then return 14 end
    local w = self.w > 0 and self.w or 1e9
    local rows = 0
    for l in ((self.text or "") .. "\n"):gmatch("(.-)\n") do
        rows = rows + math.max(1, math.ceil(#l * 6 / w))
    end
    return rows * 14
end
-- a scroll frame: its child, scrolled by as much as the child is taller (a
-- new child keeps the offset, as the game's does)
function Region:SetScrollChild(c)
    self.scrollChild = c
    c:ClearAllPoints()
    c:SetPoint("TOPLEFT", self, "TOPLEFT", 0, 0)
end
function Region:GetVerticalScroll() return self.scroll or 0 end
function Region:SetVerticalScroll(v) self.scroll = v end
function Region:GetVerticalScrollRange()
    local c = self.scrollChild
    if not c then return 0 end
    local r = resolve(self)
    return math.max(0, c.h - (r[4] - r[2]))
end
-- the game's rule: a texture rounded by SetMask takes no tex coords (a
-- mask texture, AddMaskTexture, does)
function Region:SetMask(path) self.setMask = path ~= "" and path or nil end
-- (2026-12-07, in game: a recipe toast's icon) a mask texture added blocks
-- them too where a stub says so (maskBlocks): the client's own rule there
function Region:AddMaskTexture(m) self.masks = self.masks or {}; table.insert(self.masks, m) end
function Region:RemoveMaskTexture(m)
    for i, x in ipairs(self.masks or {}) do if x == m then table.remove(self.masks, i) return end end
end
function Region:GetNumMaskTextures() return #(self.masks or {}) end
function Region:GetMaskTexture(i) return (self.masks or {})[i] end
function Region:SetTexCoord(...)
    if self.setMask or (self.maskBlocks and self.masks and #self.masks > 0) then
        error("Texture:SetTexCoord(): Cannot set tex coords when texture has mask.", 2)
    end
    self.coords = { ... }
end
-- the game's eight corners (UL, LL, UR, LR), from the four-number form
function Region:GetTexCoord()
    local c = self.coords or { 0, 1, 0, 1 }
    if #c == 8 then return unpack(c) end
    return c[1], c[3], c[1], c[4], c[2], c[3], c[2], c[4]
end
function Region:SetDesaturated(d) self.desaturated = d end
function Region:CreateMaskTexture() return new("MaskTexture", self) end
local mouseOver = false
-- true: the pointer is over everything; a region: over that one only
-- { beside = f }: the pointer pushed against the screen's left edge, just
-- outside f, flush with it: over it only for a check reaching past its left
function Region:IsMouseOver(_, _, left)
    if type(mouseOver) == "table" and mouseOver.beside then
        return mouseOver.beside == self and (left or 0) < 0
    end
    return mouseOver == true or mouseOver == self
end
-- (2026-11-30) every frame type is a "Frame", as the game's: never a
-- texture, a font string or a line
harnessNotFrames = { Texture = true, FontString = true, Line = true, MaskTexture = true }
function Region:IsObjectType(t)
    if t == "Frame" then return not harnessNotFrames[self.kind] end
    return self.kind == t or t == "Button" and self.kind == "CheckButton"
end
function Region:IsProtected() return false end
function Region:LockHighlight() self.highlightLocked = true end
function Region:UnlockHighlight() self.highlightLocked = false end
function Region:HookScript(k, f)
    self.hooked = self.hooked or {}
    self.hooked[k] = true
    local old = self.scripts[k]
    self.scripts[k] = function(...)
        if old then old(...) end
        f(...)
    end
end
function Region:GetAlpha()
    local f = self
    while f do
        if f.alphaAspect then return secret() end
        f = f.parent
    end
    return self.alpha or 1
end
-- an edit box's focus: one at a time, with its two scripts
local focused
function Region:HasFocus() return focused == self end
function Region:HighlightText() self.highlighted = true end
function Region:SetRotation(r) self.rotation = r end
function Region:SetFocus()
    if focused == self then return end
    local old = focused
    focused = self
    if old and old.scripts.OnEditFocusLost then old.scripts.OnEditFocusLost(old) end
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function Region:SetCursorPosition(n) self.cursor = n end
function Region:GetCursorPosition() return self.cursor or 0 end
function Region:ClearFocus()
    if focused ~= self then return end
    focused = nil
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
-- a restricted snippet's self:GetParent():CallMethod(name, ...) (groups/raid.lua)
function Region:CallMethod(name, ...) return self[name](self, ...) end
-- the first of a region's points, as GetPoint() gives it; GetPoint(i) the
-- i-th, in the order they were set
function Region:GetPoint(i)
    if i then
        -- a point on a text of secret size has secret offsets
        local function out(p, a)
            local rel = a[1]
            if type(rel) == "table" and secretText(rel) and not heldAcross(rel) then
                return p, rel, a[2], secret(), secret()
            end
            return p, a[1], a[2], a[3], a[4]
        end
        if self.all then
            local p = i == 1 and "TOPLEFT" or i == 2 and "BOTTOMRIGHT"
            if p then return p, self.all, p, 0, 0 end
            return
        end
        local p = self.order and self.order[i]
        local a = p and self.points[p]
        if a then return out(p, a) end
        return
    end
    -- (the first set, as in the game: not whichever pairs() meets first)
    local p = self.order and self.order[1]
    if p and self.points[p] then return self:GetPoint(1) end
    for q, a in pairs(self.points) do return q, a[1], a[2], a[3], a[4] end
end
-- the edges, in the region's own scale, as the game gives them (so that
-- times its effective scale is the cursor's units); the harness's own units
-- otherwise (only compared, never shown)
function Region:Edge(i, up)
    local ok, r = pcall(resolve, self)
    -- a rect that rests on a secret size is secret
    if not ok and tostring(r):find("secret") then return secret() end
    if not (ok and r and r[i]) then return nil end    -- unplaced: nil, as in the game
    local v = up and 1080 - r[i] or r[i]
    return v / scaleOf(self)
end
function Region:GetLeft() return self:Edge(1) end
function Region:GetRight() return self:Edge(3) end
-- the top and bottom edges, up from the screen's foot (1080 high)
function Region:GetTop() return self:Edge(2, true) end
function Region:GetBottom() return self:Edge(4, true) end
-- Every tooltip a side window shows stands outside it, beside the edge
-- towards the screen's middle, its top level with what is hovered
-- (ns.window.Outside): each shown frame in root with a hover that takes the
-- tooltip, hovered. Prints how many stood beside it (and on which side) and
-- how many anywhere else. bare: the screen as the harness has it, no width
-- (the side the window declares decides). from: the frames hovered are
-- this one's instead (a cast layer over root). owned: they are Blizzard's,
-- whose own Lua owns the tooltip by SetOwner (the gear slots), or by the
-- default place when the value is "default" (the gear and bag items on
-- clients that do), or owned with no anchor and placed beside the button
-- when it is "button" (the bags' items): that is done, the pointer over it.
function harnessBeside(tag, root, bare, from, owned)
    local left, right, other = 0, 0, {}
    -- the harness's screen is 1920 wide (its UIParent has no width)
    local width = UIParent.GetWidth
    if not bare then function UIParent:GetWidth() return 1920 end end
    local middle = bare and "declared" or (root:GetLeft() + root:GetRight()) / 2 < 1920 / 2 and "right" or "left"
    local function walk(f)
        for _, c in ipairs(f.all_ or {}) do
            if c.shown and (owned and owned[c] or not owned and c.scripts and c.scripts.OnEnter) then
                GameTooltip.owner, GameTooltip.points = nil, {}
                local was = mouseOver
                mouseOver = c
                if owned and owned[c] == "button" then
                    GameTooltip:SetOwner(c, "ANCHOR_NONE")
                    GameTooltip:SetPoint("BOTTOMLEFT", c, "TOPRIGHT")
                elseif owned and owned[c] == "default" then GameTooltip_SetDefaultAnchor(GameTooltip, c)
                elseif owned then GameTooltip:SetOwner(c, "ANCHOR_RIGHT") else c.scripts.OnEnter(c) end
                mouseOver = was
                if GameTooltip.owner == c and owned and GameTooltip.anchor ~= "ANCHOR_NONE" then
                    table.insert(other, tostring(c:GetName()) .. ":anchor " .. tostring(GameTooltip.anchor))
                elseif GameTooltip.owner == c then
                    local p = GameTooltip.points
                    local at = p.TOPRIGHT or p.TOPLEFT
                    local top, edge = c:GetTop(), root:GetTop()
                    local level = at and type(at[4]) == "number" and top and edge and math.abs(at[4] - (top - edge)
                        * root:GetEffectiveScale() / GameTooltip:GetEffectiveScale()) < 0.01
                    if level and p.TOPRIGHT and at[1] == root and at[2] == "TOPLEFT" and at[3] == -4 then
                        left = left + 1
                    elseif level and p.TOPLEFT and at[1] == root and at[2] == "TOPRIGHT" and at[3] == 4 then
                        right = right + 1
                    else
                        local name = c.label and c.label.text or c:GetName() or "?"
                        table.insert(other, tostring(name) .. ":" .. tostring(GameTooltip.anchor))
                    end
                end
                if c.scripts and c.scripts.OnLeave then c.scripts.OnLeave(c) end
            end
            if c.shown then walk(c) end
        end
    end
    if owned then walk({ all_ = (function() local t = {} for c in pairs(owned) do t[#t + 1] = c end return t end)() })
    else walk(from or root) end
    UIParent.GetWidth = width
    print(tag, "facing " .. middle, "at its left=" .. left, "at its right=" .. right,
        "elsewhere: " .. (#other > 0 and table.concat(other, ",") or "none"))
end
-- A secure button over a region by numbers, as the windows' cast layers
-- set them (window/shell.lua, Over): "over" when it covers the region and
-- is anchored to its layer alone; "anchored" when it rests on anything else
-- (which would make that, and the window, protected); "off" when misplaced.
-- A shared list's heading row (character/list.lua) as the prints read it:
-- its sign, "-" open and "+" folded, from the plate's fold triangle where
-- it has one (a plain list's +/- otherwise); and its band's gradient, the
-- plate's wash or the row's own fill.
function harnessSign(r)
    if r.sign.text ~= "" then return r.sign.text end
    local fold = r.plate and r.plate.fold
    if not (fold and fold.shown) then return "" end
    return (fold.rotation or 0) ~= 0 and "+" or "-"
end
function harnessWash(r)
    return r.fill.gradient
end

-- A shared list's look, row by row: a plated heading "H" with its fold
-- (- open, + folded) and "#n" its count's chip when shown, a plain one "h"; an
-- entry its stripe ("s", or "."), "^" under a plate's shadow, ":" with its
-- dots to its value, "=" with its bar under its name, "*" when selected with
-- its band's edge. Its card: "[" where one starts, "]" where one ends, "p"
-- with no glass (a folded heading's, or a plain list's).
function harnessLook(list)
    local out = {}
    for _, r in ipairs(list.rows) do
        if r.shown and r.data then
            local c = r.card
            local open = c.paper.shown and c.first and "[" or ""
            local shut = c.paper.shown and c.last and "]" or ""
            if not c.paper.shown and not list.plain then open = "p" end
            table.insert(out, open)
            if r.data.header then
                local plated = r.plate and r.plate.slices[1].shown
                -- "!" a light laid over the plate (2026-11-28: one read as a
                -- faint white box across every heading)
                local lift = ""
                for _, t in ipairs(r.all_ or {}) do
                    if t.kind == "Texture" and t.shown and t.blend == "ADD" then lift = "!" end
                end
                table.insert(out, plated and ("H" .. harnessSign(r) .. (r.plate.well.shown and "#" .. r.plate.count.text
                    or "") .. lift)
                    or "h")
            else
                local t = r.thread
                table.insert(out, (t.stripe.shown and "s" or ".") .. (c.shadow.shown and "^" or "")
                    .. (r.leader.shown and ":" or "") .. (r.nums.shown and "=" or "")
                    -- the band's edges the list's own: a plated list's its left
                    -- edge alone, a plain one's its hairlines ("*!" the other's)
                    .. (r.mark.shown and (r.markEdges[1].shown and (r.markEdges == (list.plain and r.edgesPlain
                        or r.edgesPlated) and not (list.plain and r.edgesPlated or r.edgesPlain)[1].shown
                        and "*" or "*!") or "*?") or ""))
            end
            out[#out] = out[#out] .. shut
            table.remove(out, #out - 1)
            out[#out] = open .. out[#out]
        end
    end
    return table.concat(out, " ")
end

function harnessOver(b, region)
    if b.all then return "anchored" end
    for _, p in pairs(b.points) do
        if p[1] ~= b.parent then return "anchored" end
    end
    local function near(a, c) return a and c and math.abs(a - c) < 0.01 end
    return (near(b:GetLeft(), region:GetLeft()) and near(b:GetBottom(), region:GetBottom())
        and near(b.w, region:GetWidth()) and near(b.h, region:GetHeight())) and "over" or "off"
end
-- a drag: StartMoving takes the frame, StopMovingOrSizing leaves it where
-- harnessDropAt says, on UIParent, as the game re-anchors a moved frame
function Region:StartMoving() self.isMoving = true end
-- the grip: StartSizing takes the corner, StopMovingOrSizing leaves the
-- size harnessSizeTo says
function Region:StartSizing(point) self.isSizing = point end
function Region:StopMovingOrSizing()
    if self.isSizing then
        self.isSizing = nil
        if harnessSizeTo then self:SetSize(harnessSizeTo[1], harnessSizeTo[2]) end
        return
    end
    if not self.isMoving then return end
    self.isMoving = nil
    local at = harnessDropAt or { "TOPLEFT", "TOPLEFT", 0, 0 }
    self:ClearAllPoints()
    self:SetPoint(at[1], UIParent, at[2], at[3], at[4])
end
function Region:SetPropagateKeyboardInput(v) self.propagate = v end
function Region:EnableKeyboard(on) self.keyboard = on end
-- a text wraps until told not to, as in the game
function Region:SetWordWrap(on) self.wrap = on end
function Region:CanWordWrap() return self.wrap ~= false end
function Region:SetJustifyH(j) self.justifyH = j end
function Region:GetJustifyH() return self.justifyH or "CENTER" end

-- ------------------------------------------------------------ the API
UIParent = new("Frame", nil, "UIParent")
UIParent.isScreen = true
function UIParent:GetHeight() return 768 end
-- the minimap pass measures the corner against the screen's edges: 16:9 to
-- that height there, unless it pins one (UIParent.w; the stub's anchors read
-- .w, which stays 0 for them). Other passes keep the width-less screen they
-- were written on (window/shell.lua's tooltip side falls back on it).
if pass.minimap then
    function UIParent:GetWidth() return (self.w or 0) > 0 and self.w or 768 * 16 / 9 end
end
-- Edit Mode tells addons it opened and closed through EventRegistry (movers.lua)
EventRegistry = { registered = {} }
function EventRegistry:RegisterCallback(event, fn, owner)
    self.registered[event] = self.registered[event] or {}
    table.insert(self.registered[event], { fn, owner })
end
function EventRegistry:TriggerEvent(event, ...)
    for _, r in ipairs(self.registered[event] or {}) do r[1](r[2], ...) end
end
Minimap = new("Frame", UIParent, "Minimap")
-- the quest, bonus-objective and dig-site rings at the round map's edge
Minimap.blobRing = {}
for _, kind in ipairs({ "Quest", "Task", "Arch" }) do
    for _, what in ipairs({ "Scalar", "Alpha" }) do
        Minimap["Set" .. kind .. "BlobRing" .. what] = function(self, v) self.blobRing[kind .. what] = v end
    end
end
local function BlobRing()
    local out = {}
    for _, kind in ipairs({ "Quest", "Task", "Arch" }) do
        for _, what in ipairs({ "Scalar", "Alpha" }) do
            table.insert(out, kind .. what .. "=" .. tostring(Minimap.blobRing[kind .. what]))
        end
    end
    return table.concat(out, " ")
end
-- what addons and Blizzard hang on the minimap: three LibDBIcon buttons (one
-- hidden by its addon), a button of an addon's own, Blizzard's tracking,
-- and two map pins (one unnamed)
local function MinimapButton(name, size, shown)
    local b = new("Button", Minimap, name)
    b:SetSize(size, size)
    b:SetPoint("CENTER", Minimap, "CENTER", 80, 0)
    b.shown = shown ~= false
    return b
end
MinimapButton("LibDBIcon10_Zeta", 31)
MinimapButton("LibDBIcon10_Alpha", 31, false)
MinimapButton("LibDBIcon10_MapPins", 31)              -- an addon whose name looks like a pin's
MinimapButton("BagnonMinimapButton", 33)
MinimapButton("MiniMapTracking", 32)
MinimapButton("HandyNotesPin3", 12)
MinimapButton(nil, 12)
-- HereBeDragons' pins, named like buttons: Questie's quest icons, one shown
-- and one its addon has removed (hidden, still on the minimap), and a pin
-- placed after the drawer is built
do
    local hbd = { minimapPins = {}, redraws = 0 }
    function hbd:SetMinimapObject(m) self.Minimap = m or Minimap; self.redraws = self.redraws + 1 end
    -- the library's own half: where the player is, in yards on an instance
    local core = { x = 0, y = 0, instance = 0 }
    function core:GetPlayerWorldPosition() return self.x, self.y, self.instance end
    function core:GetWorldDistance(instance, ox, oy, dx, dy)
        if instance ~= self.instance then return nil end
        return math.sqrt((dx - ox) ^ 2 + (dy - oy) ^ 2)
    end
    hbdPins, hbdCore = hbd, core
    function hbd:AddMinimapIconMap(_, icon) icon:SetParent(Minimap); self.minimapPins[icon] = {} end
    function hbd:AddMinimapIconWorld(ref, icon) self:AddMinimapIconMap(ref, icon) end
    function hbd:RemoveMinimapIcon(_, icon) self.minimapPins[icon] = nil; icon:Hide() end
    local libs = { ["HereBeDragons-Pins-2.0"] = hbd, ["HereBeDragons-2.0"] = core }
    function LibStub(major) return libs[major] end
    hbd:AddMinimapIconMap("Questie", MinimapButton("QuestieFrame1", 16))
    local gone = MinimapButton("QuestieFrame2", 16)
    hbd:AddMinimapIconMap("Questie", gone)
    hbd:RemoveMinimapIcon("Questie", gone)
    hbd:AddMinimapIconMap("Questie", gone)
    hbd:RemoveMinimapIcon("Questie", gone)
    QuestieLate = function() hbd:AddMinimapIconWorld("Other", MinimapButton("OtherAddonIcon7", 16)) end
end
MinimapCluster = new("Frame", UIParent, "MinimapCluster")
GameTooltip = new("Frame", UIParent, "GameTooltip")
-- an owner, and the clear every SetOwner fires (core.lua's ns.Tip hooks it)
function GameTooltip:SetOwner(owner, anchor)
    self.owner, self.anchor = owner, anchor
    if self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
end
function GameTooltip:GetOwner() return self.owner end
-- the anchor the game applies again as the text fills it, changed alone
function GameTooltip:SetAnchorType(anchor) self.anchor = anchor end
-- the game's default place: owned with no anchor, then the screen's corner
function GameTooltip_SetDefaultAnchor(tooltip, parent)
    tooltip:SetOwner(parent, "ANCHOR_NONE")
    tooltip:ClearAllPoints()
    tooltip:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -13, 64)
end
-- (2026-11-30) where the tooltip stands for owner hovered (console/tips.lua):
-- by the game's default anchor and by an ANCHOR_RIGHT owner, its point, and
-- its edge against the highest top (lowest foot) of what it must clear
function harnessTipFor(owner, label)
    local was = mouseOver
    mouseOver = owner
    local o = {}
    for _, how in ipairs({ "default", "right" }) do
        if how == "default" then GameTooltip_SetDefaultAnchor(GameTooltip, owner)
        else GameTooltip:SetOwner(owner, "ANCHOR_RIGHT") end
        local k = GameTooltip.order and GameTooltip.order[1]
        local q = k and GameTooltip.points[k]
        local rel = q and (q[1] == UIParent and "UIParent" or q[1] and (q[1].name or "frame")) or "-"
        local r = q and resolve(GameTooltip)
        o[#o + 1] = how .. "=" .. (q and string.format("%s>%s.%s(%.1f,%.1f)", k, rel, q[2], q[3], q[4]) or "none")
            .. " anchor=" .. tostring(GameTooltip.anchor)
            .. (r and string.format(" at=%.1f,%.1f", r[1], r[2]) or "")
    end
    o[#o + 1] = "beside=" .. tostring(MedalUI_TooltipBeside(owner))
    mouseOver = was
    print("tip outside " .. label, table.concat(o, " "))
end
function GameTooltip:ClearLines()
    if self.scripts.OnTooltipCleared then self.scripts.OnTooltipCleared(self) end
end
-- the spec ns.Tip handed over, as its parts' roles: what the tooltips draw
function tipSpec()
    local s = MedalUI_TooltipSpec and MedalUI_TooltipSpec(GameTooltip)
    if not s then return "spec=none" end
    local parts = {}
    for _, p in ipairs(s) do
        if p and p[1] == "bar" then table.insert(parts, string.format("bar %s/%s", tostring(p[2]), tostring(p[3])))
        elseif p and p[1] == "item" then table.insert(parts, "item icon=" .. tostring(p[2]) .. " right=" .. p[4])
        elseif p then table.insert(parts, p[1]) end
    end
    return "spec=" .. tostring(s.title) .. " [" .. table.concat(parts, ",") .. "]"
end
PlayerFrame, TargetFrame = new("Frame", UIParent), new("Frame", UIParent)
-- the game's boss frames, retired for the Boss widget's (blizzard.lua)
for i = 1, 5 do _G["Boss" .. i .. "TargetFrame"] = new("Frame", UIParent) end
-- Blizzard's buff and debuff rows, top right (Forever and retail)
BuffFrame, DebuffFrame = new("Frame", UIParent, "BuffFrame"), new("Frame", UIParent, "DebuffFrame")
MainMenuBar = new("Frame", UIParent, "MainMenuBar")

-- what IsActionInRange answers, by action: nil (nothing to check) unless set
local rangeOf = {}
local manaShort = {}        -- actions short of mana: not usable, noMana
-- Blizzard's range mark: the hotkey's colour (ActionButton.lua)
function ActionButton_UpdateRangeIndicator(self, checksRange, inRange)
    if checksRange and not inRange then self.HotKey:SetVertexColor(1, 0.1, 0.1)
    else self.HotKey:SetVertexColor(0.6, 0.6, 0.6) end
end
-- Blizzard's action buttons, with the parts bars/buttons.lua restyles.
local function ActionButton(name, parent, action)
    local b = new("CheckButton", parent, name)
    b.w, b.h, b.action = 36, 36, action
    -- Blizzard's own buttons are tainted the same way as the template's
    -- (harnessSecure, below)
    function b:SetAttribute(k, v)
        Region.SetAttribute(self, k, v)
        if not harnessSecure then self.taintedBy = k end
    end
    b.icon = new("Texture", b, name .. "Icon")
    for _, part in ipairs({ "Count", "HotKey", "Name", "Border", "Flash" }) do
        b[part] = new("FontString", b, name .. part)
    end
    b.cooldown = new("Cooldown", b, name .. "Cooldown")
    b.showgrid = 1
    function b:GetShowGrid() return self.showgrid and self.showgrid > 0 end
    -- Blizzard's usable colours, as ActionBarActionButtonMixin:UpdateUsable
    function b:UpdateUsable()
        local usable, noMana = (C_ActionBar and C_ActionBar.IsUsableAction or IsUsableAction)(self.action)
        if usable then self.icon:SetVertexColor(1, 1, 1)
        elseif noMana then self.icon:SetVertexColor(0.5, 0.5, 1)
        else self.icon:SetVertexColor(0.4, 0.4, 0.4) end
    end
    function b:HasAction() return HasAction and HasAction(self.action) or false end
    return b
end
-- Classic-era micro buttons (no Guild or LFG) and the bag buttons.
for _, n in ipairs({ "CharacterMicroButton", "SpellbookMicroButton", "TalentMicroButton", "QuestLogMicroButton",
    "SocialsMicroButton", "WorldMapMicroButton", "MainMenuMicroButton", "HelpMicroButton" }) do
    local b = new("Button", MainMenuBar, n)
    b.w, b.h = 28, 58
end
MicroButtonPortrait = new("Texture", CharacterMicroButton, "MicroButtonPortrait")
QueueStatusButton = new("Button", UIParent, "QueueStatusButton")
QueueStatusButton.w, QueueStatusButton.h = 32, 32
QueueStatusButton.shown = false
QueueStatusButton.Eye = new("Frame", QueueStatusButton, "QueueStatusButtonEye")
for _, n in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot",
    "CharacterBag3Slot" }) do
    local b = new("CheckButton", MainMenuBar, n)
    b.w, b.h = 37, 37
    b.icon = new("Texture", b, n .. "IconTexture")
end
MainMenuBarBackpackButton.icon:SetTexture("Interface\\Buttons\\Button-Backpack-Up")
KeyRingButton = new("CheckButton", MainMenuBar, "KeyRingButton")
for i = 1, 12 do
    ActionButton("ActionButton" .. i, MainMenuBar, i)
    ActionButton("MultiBarBottomLeftButton" .. i, MainMenuBar, 60 + i)
    ActionButton("MultiBarBottomRightButton" .. i, MainMenuBar, 48 + i)
end
-- bars 4 and 5, for Unbound's (bars 6 to 8 are missing here: skipped)
if pass.unbound then
    MultiBarRight = new("Frame", UIParent, "MultiBarRight")
    MultiBarLeft = new("Frame", UIParent, "MultiBarLeft")
    for i = 1, 12 do
        ActionButton("MultiBarRightButton" .. i, MultiBarRight, 24 + i)
        ActionButton("MultiBarLeftButton" .. i, MultiBarLeft, 36 + i)
    end
end
StanceBar = new("Frame", UIParent, "StanceBar")
PetActionBar = new("Frame", UIParent, "PetActionBar")
for i = 1, 6 do
    ActionButton("StanceButton" .. i, StanceBar, 100 + i)
end
for i = 1, 10 do
    local b = ActionButton("PetActionButton" .. i, PetActionBar, 200 + i)
    -- Blizzard's AutoCastOverlay: the corner brackets and the autocast shine.
    -- The last button's corners have no key, only their atlas, as a template
    -- that names them differently would.
    b = b or _G["PetActionButton" .. i]
    local o = new("Frame", b, nil)
    o.Shine = o:CreateTexture(nil, "OVERLAY")
    o.Shine:SetAtlas("UI-HUD-ActionBar-PetAutoCast-Ants")
    local corners = o:CreateTexture(nil, "OVERLAY")
    corners:SetAtlas("UI-HUD-ActionBar-PetAutoCast-Corners")
    if i < 10 then o.Corners = corners end
    o.cornersTex = corners
    b.AutoCastOverlay = o
end
-- Forever's totem bar (MultiCastActionBarFrame.lua): shown only while the
-- player has a totem element. Three pages of four elements, the summon and
-- recall spells, and the flyout of an element's totems with the arrow that
-- opens it; Blizzard's functions as far as the overhead hooks them.
MultiCastActionBarFrame = new("Frame", UIParent, "MultiCastActionBarFrame")
MultiCastActionBarFrame.shown = false
MultiCastActionBarFrame.currentPage = 1
NUM_MULTI_CAST_PAGES, NUM_MULTI_CAST_BUTTONS_PER_PAGE = 3, 4
for p = 1, 3 do
    local page = new("Frame", MultiCastActionBarFrame, "MultiCastActionPage" .. p)
    page.shown = p == 1
    for i = 1, 4 do
        local n = (p - 1) * 4 + i
        local b = ActionButton("MultiCastActionButton" .. n, page, 132 + n)
        b.overlayTex = new("Texture", b, nil)
    end
end
ActionButton("MultiCastSummonSpellButton", MultiCastActionBarFrame, 150)
ActionButton("MultiCastRecallSpellButton", MultiCastActionBarFrame, 151)
-- MultiCastSpellButton's $parentHighlight: the totem bar's ring, always drawn
for _, n in ipairs({ "MultiCastSummonSpellButton", "MultiCastRecallSpellButton" }) do
    _G[n .. "Highlight"] = new("Texture", _G[n], nil)
end
MultiCastFlyoutFrame = new("Frame", MultiCastActionBarFrame, "MultiCastFlyoutFrame")
MultiCastFlyoutFrame.shown, MultiCastFlyoutFrame.w = false, 32
MultiCastFlyoutFrame.top = new("Texture", MultiCastFlyoutFrame, nil)
MultiCastFlyoutFrame.middle = new("Texture", MultiCastFlyoutFrame, nil)
MultiCastFlyoutFrame.buttons = {}
for i = 1, 3 do
    local b = new("CheckButton", MultiCastFlyoutFrame, "MultiCastFlyoutButton" .. i)
    b.w, b.h = 24, 24
    b.icon = new("Texture", b, nil)
    MultiCastFlyoutFrame.buttons[i] = b
end
MultiCastFlyoutFrameCloseButton = new("Button", MultiCastFlyoutFrame, "MultiCastFlyoutFrameCloseButton")
MultiCastFlyoutFrameCloseButton.normalTexture = new("Texture", MultiCastFlyoutFrameCloseButton, nil)
MultiCastFlyoutFrameOpenButton = new("Button", MultiCastActionBarFrame, "MultiCastFlyoutFrameOpenButton")
MultiCastFlyoutFrameOpenButton.shown = false
MultiCastFlyoutFrameOpenButton.normalTexture = new("Texture", MultiCastFlyoutFrameOpenButton, nil)
function MultiCastFlyoutFrame_ToggleFlyout(self, type, parent)
    if self:IsShown() and self.parent == parent then self:Hide(); return end
    self.type = type
    self.parent = parent
    self:SetPoint("BOTTOM", parent, "TOP", 0, 0)
    self.h = 4 + 3 * 24 + 2 * 2 + 2 + 16
    self:Show()
    self.top:SetTexCoord(0, 1, 0.1, 0.2)
    self.middle:SetTexCoord(0, 1, 0.3, 0.4)
    MultiCastFlyoutFrameCloseButton.normalTexture:SetTexCoord(0, 1, 0.5, 0.6)
    -- an element's: the first clears the slot (a piece of the totem bar), the rest are totems, whole
    -- the calls' list (type "page"): a call per button, its page on it
    for i, b in ipairs(self.buttons) do
        b:Show()
        if type == "page" then
            b.spellId, b.page = 66841 + i, i
            b.icon:SetTexCoord(0, 1, 0, 1)
        else
            b.spellId, b.page = i == 1 and 0 or 8070 + i, nil
            if i == 1 then b.icon:SetTexCoord(0.1, 0.3, 0.5, 0.7) else b.icon:SetTexCoord(0, 1, 0, 1) end
        end
    end
end
function MultiCastFlyoutFrameOpenButton_Show(self, _, parent)
    self.normalTexture:SetTexCoord(0, 1, 0.7, 0.8)
    self.parent = parent
    self:SetParent(parent)
    self:SetPoint("BOTTOM", parent, "TOP", 0, 0)
    self:Show()
end
function ChangeMultiCastActionPage(page)
    MultiCastActionBarFrame.currentPage = page
    for p = 1, 3 do _G["MultiCastActionPage" .. p]:SetShown(p == page) end
end
function MultiCastRecallSpellButton_Update(self) self:SetPoint("LEFT", MultiCastActionBarFrame, "LEFT", 140, 0) end

-- Forever's bar divider (a three-slice of textures) exists only on an Edit
-- Mode client; elsewhere it raises, as an unknown template does in WoW.
-- Events Forever does not have (BugSack, 2026-11-01): registering one raises
missingEvents = modern and { ROLE_POLL_UPDATE = true, QUEUE_STATUS_UPDATE = true } or {}
local DIVIDER = "HorizontalDividerTemplate"
harnessContainers = {}      -- every aura container made (CustomAuraContainerTemplate)
harnessAuraSecure = false   -- the client's own code reading auras: nothing refused
AnchorUtil = { FlowLayoutAxis = { Horizontal = 0, Vertical = 1 },
    FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
-- the auras a row shows: its container's, where it is shown, else its icons'
function harnessRowShows(row)
    local c, out = row and row.live, {}
    if c and c.shown then
        for _, key in ipairs(c.keys) do
            for _, t in ipairs(c.groups[key].shown or {}) do out[#out + 1] = t end
        end
        return out, true
    end
    for _, btn in ipairs(row or {}) do
        if btn.shown then out[#out + 1] = tostring(btn.icon and btn.icon.texture) end
    end
    return out, false
end
harnessBarPage = 1      -- bar 1's page, where a button with no page of its own falls back to
function CreateFrame(kind, name, parent, template)
    if template == DIVIDER and not modern then error("unknown template " .. template) end
    local f = new(kind, parent, name)
    f.template = template
    -- a container item button born in combat runs its clicks tainted
    if template == "ContainerFrameItemButtonTemplate" and InCombatLockdown() then f.bornInCombat = true end
    if template == DIVIDER then
        f.template, f.w = template, 12
        for _ = 1, 3 do new("Texture", f) end
    elseif template == "ActionBarButtonTemplate" then
        f.template, f.w, f.h = template, 36, 36
        -- made by an addon, the template's own OnLoad runs in the addon's
        -- execution, and the fields it writes are tainted from birth
        if not harnessSecure then f.taintedBy = "created" end
        -- the game's CalculateAction (C, and Classic's Lua before it): a
        -- button with an ID takes the page from its own "actionpage", else
        -- its parent's (the template sets useparent-actionpage), else bar
        -- 1's; its "action" attribute counts only at ID 0. UpdateAction runs
        -- on every attribute change.
        f.attrs["useparent-actionpage"] = true
        function f:SetAttribute(k, v)
            Region.SetAttribute(self, k, v)
            if not harnessSecure then self.taintedBy = k end
            local id = self:GetID() or 0
            if id > 0 then
                local page = self.attrs.actionpage or self.parent and self.parent.attrs.actionpage
                    or harnessBarPage
                self.action = (page - 1) * 12 + id
            else
                self.action = self.attrs.action
            end
        end
        f.icon = new("Texture", f, (name or "") .. "Icon")
        for _, part in ipairs({ "Count", "HotKey", "Name", "Border", "Flash" }) do
            f[part] = new("FontString", f, (name or "") .. part)
        end
        f.cooldown = new("Cooldown", f, (name or "") .. "Cooldown")
    elseif template == "CustomAuraContainerTemplate" then
        -- Blizzard's aura container (Blizzard_AuraContainer): the client's
        -- own code reads the unit's auras, refused to addons in combat or
        -- not, and fills the groups' frames; the older clients have none
        if not modern then error("unknown template " .. template) end
        harnessContainers[#harnessContainers + 1] = f
        f.groups, f.keys, f.flow = {}, {}, {}
        local FILTERS = { HELPFUL = true, HARMFUL = true, PLAYER = true, RAID = true, CANCELABLE = true,
            CROWD_CONTROL = true, RAID_PLAYER_DISPELLABLE = true, DISPELLABLE = true, IMPORTANT = true,
            BIG_DEFENSIVE = true, EXTERNAL_DEFENSIVE = true, RAID_IN_COMBAT = true }
        local function valid(filter)
            for part in filter:gmatch("[^| ]+") do
                assert(FILTERS[part:gsub("^!", "")], "Unknown aura filter component: " .. part)
            end
        end
        local function group(key) return assert(f.groups[key], "no aura group " .. tostring(key)) end
        local function timeless(a) return (a.expirationTime or 0) == 0 and (a.duration or 0) == 0 end
        function f:Fill()
            for _, key in ipairs(self.keys) do
                local g = self.groups[key]
                local got = {}
                if g.enabled and self.unit then
                    harnessAuraSecure = true
                    local ok, all = pcall(C_UnitAuras.GetUnitAuras or error, self.unit, g.filter)
                    if not (ok and type(all) == "table") then
                        all = {}
                        for i = 1, 40 do
                            local okI, a = pcall(C_UnitAuras.GetAuraDataByIndex, self.unit, i, g.filter)
                            if not okI or not a or isSecret(a) then break end
                            all[#all + 1] = a
                        end
                    end
                    harnessAuraSecure = false
                    -- the group's sort (ExpirationOnly: the timed by when they
                    -- end, the timeless after them; Reverse swaps the two)
                    if g.sort == AuraContainerSortMethod.ExpirationOnly then
                        local function before(x, y)
                            local ex = timeless(x) and math.huge or x.expirationTime
                            local ey = timeless(y) and math.huge or y.expirationTime
                            if ex ~= ey then return ex < ey end
                            return x.auraInstanceID < y.auraInstanceID
                        end
                        local reverse = g.direction == AuraContainerSortDirection.Reverse
                        table.sort(all, function(x, y) if reverse then return before(y, x) end return before(x, y) end)
                    end
                    for _, a in ipairs(all) do
                        -- (isBossOrRoleAura: the debuffs the game calls a
                        -- boss's or the unit's role's, 2026-12-10)
                        local wantBoss = g.cand and g.cand.isBossOrRoleAura
                        if #got < g.max and not (g.cand and g.cand.maxDuration and timeless(a))
                            and not (wantBoss and not (a.isBossAura or a.isRoleAura)) then
                            got[#got + 1] = a
                        end
                    end
                end
                while #g.frames < #got do
                    local btn = new("AuraButton", self)
                    function btn:SetIcon(t) self.iconEl = t end
                    function btn:SetDurationCooldown(cd) self.cdEl = cd end
                    function btn:SetApplicationCount(fs) self.countEl = fs end
                    -- (2026-12-10) the client shows the bar from min stacks on
                    function btn:SetApplicationBar(bar, o) self.appBar, self.appOpts = bar, o end
                    function btn:ClearApplicationBar() self.appBar, self.appOpts = nil, nil end
                    function btn:GetIcon() return self.iconEl end
                    function btn:SetSpellName(fs) self.nameEl = fs end
                    function btn:SetDurationBar(bar, o) self.barEl, self.barOpts = bar, o end
                    function btn:SetDurationText(fs, o) self.timeEl, self.timeOpts = fs, o end
                    -- (each texture added is painted; the options copied as
                    -- they are when added)
                    btn.dispelEls = {}
                    function btn:AddDispelTypeTexture(tex, o)
                        local copy = {}
                        for k, v in pairs(o or {}) do copy[k] = v end
                        self.dispelEls[#self.dispelEls + 1] = { tex, copy }
                    end
                    function btn:ClearDispelTypeTextures() self.dispelEls = {} end
                    function btn:SetCancelAuraButtons(s) self.cancel = s end
                    function btn:SetTooltipAnchorPoint(p) self.tipAt = p end
                    -- (its every state secret to addons, whether it is
                    -- shown too: measured 2026-11-14, out of combat)
                    function btn:IsShown() return secret() end
                    if g.init then g.init(btn) end
                    g.frames[#g.frames + 1] = btn
                end
                g.shown = {}
                for i, btn in ipairs(g.frames) do
                    local a = got[i]
                    btn.shown = a ~= nil
                    btn.aura = a
                    if a then
                        if btn.iconEl then btn.iconEl.texture = a.icon end
                        if btn.nameEl then btn.nameEl.text = a.name end
                        if btn.countEl then
                            btn.countEl.text = (a.applications or 0) >= 2 and tostring(a.applications) or ""
                        end
                        if btn.appBar then
                            btn.appBar.shown = (a.applications or 0) >= (btn.appOpts.minApplications or 1)
                        end
                        local left = not timeless(a) and math.max(0, a.expirationTime - GetTime()) or nil
                        if btn.barEl then btn.barEl.timer = { left and a.auraInstanceID or "zero" } end
                        if btn.timeEl then
                            btn.timeEl.text = left and string.format("%d s", math.ceil(left)) or ""
                            local tc = btn.timeOpts and btn.timeOpts.textColor
                            local col = tc and left and tc.curve:Evaluate(left)
                            if col then btn.timeEl.textColor = col end
                        end
                        -- (CustomAuraButton's ApplyDispelTypeTexture: shown
                        -- for a harmful aura with a type, painted from the map)
                        for _, el in ipairs(btn.dispelEls) do
                            local tex, o = el[1], el[2]
                            local show = (o.showWhenHarmful or not a.isHarmful)
                                and (a.dispelName ~= nil or o.showWithoutDispelType)
                            tex.shown = show and true or false
                            local col = o.customDispelColorMap and o.customDispelColorMap[a.dispelName or "None"]
                            if show and col then tex.vertex = col.GetRGBA and { col:GetRGBA() } or col end
                        end
                        g.shown[#g.shown + 1] = tostring(a.icon)
                    end
                end
            end
        end
        -- the client's click on a row: a cancel where its buttons allow
        function f:Click(btn, button)
            if btn.cancel == button .. "Up" and btn.aura then
                C_UnitAuras.CancelAuraByInstanceID(self.unit, btn.aura.auraInstanceID)
            end
        end
        f.UpdateAllAuras = f.Fill
        function f:SetUnit(u)
            self.unit = u
            self:RegisterUnitEvent("UNIT_AURA", u)
            self:Fill()
        end
        function f:AddAuraGroup(key, filter, opts)
            valid(filter)
            assert(not self.groups[key], "aura group already exists")
            opts = opts or {}
            self.groups[key] = { filter = filter, max = opts.maxFrameCount or math.huge, enabled = true,
                init = opts.initializeFrame, cand = opts.candidateFilters, layout = opts.layout, frames = {},
                sort = opts.sortMethod, direction = opts.sortDirection }
            self.keys[#self.keys + 1] = key
            self:Fill()
        end
        function f:SetAuraGroupEnabled(key, on) group(key).enabled = on; self:Fill() end
        function f:SetAuraGroupFilterString(key, filter) valid(filter); group(key).filter = filter; self:Fill() end
        function f:SetAuraGroupMaxFrameCount(key, n)
            assert(type(n) == "number" and n >= 0 and (n == math.huge or n == math.floor(n)), "bad max")
            group(key).max = n
            self:Fill()
        end
        function f:SetAuraGroupCandidateFilters(key, cand) group(key).cand = cand; self:Fill() end
        function f:SetAuraGroupLayout(key, layout) group(key).layout = layout end
        -- (the frames the group owns, shown or not; secret in combat)
        function f:GetAuraGroupFrameCount(key)
            if InCombatLockdown() then return secret() end
            return #group(key).frames
        end
        function f:GetAuraGroupFrame(key, i) return group(key).frames[i] end
        function f:SetFlowLayoutAxis(v) self.flow.axis = v end
        function f:SetFlowLayoutAnchorPoint(v) self.flow.point = v end
        function f:SetFlowLayoutGrowthDirection(h, v) self.flow.h, self.flow.v = h, v end
        function f:SetFlowLayoutMaximumLineSize(v) self.flow.line = v end
        f.scripts.OnEvent = function(self) self:Fill() end
    elseif template == "SearchBoxTemplate" then
        -- (2026-11-27) the game's: an InputBoxTemplate's three frame pieces
        -- (keys Left, Middle, Right) and its magnifier (searchIcon)
        for _, k in ipairs({ "Left", "Middle", "Right" }) do f[k] = f:CreateTexture(nil, "BACKGROUND") end
        f.searchIcon = f:CreateTexture(nil, "OVERLAY")
    elseif template == "SecureHandlerClickTemplate" then
        -- (2026-12-04) a click runs the _onclick snippet first, securely,
        -- self a handle: its frame refs' Show, Hide and attributes
        f.scripts.OnClick = function(self, button, down)
            local body = self.attrs._onclick
            if body then
                local was = harnessSecure
                harnessSecure = true
                setfenv(assert(loadstring(body)), { self = harnessHandle(self), button = button, down = down })()
                harnessSecure = was
            end
        end
    elseif template == "SecureHandlerStateTemplate" then
        -- a state-<name> attribute runs the _onstate-<name> snippet
        function f:SetAttribute(k, v)
            Region.SetAttribute(self, k, v)
            local state = type(k) == "string" and k:match("^state%-(.+)$")
            local body = state and self.attrs["_onstate-" .. state]
            if body then setfenv(assert(loadstring(body)), harnessSnippetEnv(self, v))() end
        end
    end
    function f:RegisterEvent(e)
        -- an event the client does not have raises, as in WoW
        if missingEvents[e] then error("Attempt to register unknown event \"" .. e .. "\"", 2) end
        events[e] = events[e] or {}
        if not listening(self, e) then table.insert(events[e], self) end
    end
    return f
end
-- The macro conditional as the game reads it: the first clause whose every
-- [condition] is in harnessHolds, or the bare fallback.
harnessHolds = {}
function harnessPick(conditional, holds)
    holds = holds or harnessHolds
    for clause in (conditional .. ";"):gmatch("%s*(.-)%s*;") do
        local conds, value = clause:match("^(.*%])%s*(%S+)$")
        if not conds then return clause end
        local ok = true
        for c in conds:gmatch("%[(.-)%]") do
            local unit = c:match("^@(%w+),exists$")
            local held = holds[c]
            if held == nil and unit and holds == harnessHolds then held = UnitExists(unit) and true end
            ok = ok and held or false
        end
        if ok then return value end
    end
end
-- Taint: MedalUI's code is insecure; only the game's own update (stateTick)
-- runs secure. An attribute set on an action button outside it runs the
-- button's OnAttributeChanged tainted, and its clicks are blocked after that
-- (UseAction, BugSack 2026-11-01): the button keeps the attribute's name.
harnessSecure = false
-- The restricted environment a state snippet runs in.
harnessWorld = { vehicle = false, override = false, temp = false, bonus = false }
local function SnippetEnv(self, newstate)
    local w = harnessWorld
    return {
        self = self, newstate = newstate, tonumber = tonumber,
        HasVehicleActionBar = function() return w.vehicle end, GetVehicleBarIndex = function() return 16 end,
        HasOverrideActionBar = function() return w.override end, GetOverrideBarIndex = function() return 18 end,
        HasTempShapeshiftActionBar = function() return w.temp end,
        GetTempShapeshiftBarIndex = function() return 17 end,
        HasBonusActionBar = function() return w.bonus end, GetBonusBarIndex = function() return 7 end,
    }
end
harnessSnippetEnv = SnippetEnv
-- SecureStateDriverManager's resolveDriver: the conditional's state, set
-- only when it differs from the frame's ("nil" is no state).
local drivenFrames = {}
local function Resolve(f, attribute, values)
    local v = harnessPick(values)
    if v == "nil" then v = nil else v = tonumber(v) or v end
    -- the "visibility" state shows or hides the frame itself
    if attribute == "state-visibility" then
        if v == "show" then f:Show() elseif v == "hide" then f:Hide() end
    end
    if v ~= f.attrs[attribute] then
        f:SetAttribute(attribute, v)
        if f.scripts.OnAttributeChanged then f.scripts.OnAttributeChanged(f, attribute, v) end
    end
end
-- RegisterStateDriver applies the state at once, in the caller (tainted)
function RegisterStateDriver(f, state, values)
    f.stateDrivers = f.stateDrivers or {}
    f.stateDrivers[state] = values
    drivenFrames[f] = true
    Resolve(f, "state-" .. state, values)
end
-- The manager's OnUpdate (every 0.2 s): secure.
function stateTick()
    harnessSecure = true
    for f in pairs(drivenFrames) do
        for state, values in pairs(f.stateDrivers or {}) do Resolve(f, "state-" .. state, values) end
    end
    harnessSecure = false
end
function UnregisterStateDriver(f, state)
    if f.stateDrivers then f.stateDrivers[state] = nil end
end
local inCombat = false
function InCombatLockdown() return inCombat end
-- a frame's first anchor in a fixed order, not next()'s (which moves with
-- the table's layout: 2026-11-23, a new global reordered a frame's two)
function harnessFirstPoint(points)
    for _, a in ipairs({ "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM",
        "BOTTOMRIGHT" }) do
        if points[a] then return a, points[a] end
    end
    return next(points)
end
-- the game's settings by name: the in-world quest marker's (quests/waypoint.lua),
-- the rest unset (passes put their own in)
-- (the marker's reads nil to an addon, as it did in game on 2026-11-23,
-- while /console sets it: the option must show all the same)
harnessCVars = {}
function GetCVar(k) return harnessCVars[k] end
function SetCVar(k, v) harnessCVars[k] = tostring(v) end
-- an error handed to the handler is raised again: the harness never hides one
function geterrorhandler() return error end
function GetBuildInfo() return "1.0.0", "0", "Nov 13 2026", 16001 end
-- a frame's mouse, and whether it was set during the lockdown (blocked on a
-- protected frame in WoW)
function Region:EnableMouse(on)
    self.mouse = on and true or false
    self.click_, self.motion_ = nil, nil
    if inCombat then self.mouseInCombat = true end
end
-- the clicks and the pointer each, as the game has them: EnableMouse sets both
function Region:IsMouseClickEnabled()
    if self.click_ ~= nil then return self.click_ end
    return self.mouse ~= false
end
function Region:IsMouseMotionEnabled()
    if self.motion_ ~= nil then return self.motion_ end
    return self.mouse ~= false
end
function Region:SetMouseClickEnabled(on)
    self.motion_ = self:IsMouseMotionEnabled()
    self.click_ = on and true or false
    self.mouse = self.click_ or self.motion_
    if inCombat then self.mouseInCombat = true end
end
function Region:SetMouseMotionEnabled(on)
    self.click_ = self:IsMouseClickEnabled()
    self.motion_ = on and true or false
    self.mouse = self.click_ or self.motion_
    if inCombat then self.mouseInCombat = true end
end
function Region:IsMouseEnabled() return self:IsMouseClickEnabled() or self:IsMouseMotionEnabled() end
function Region:EnableMouseWheel(on) self.wheel = on and true or false end
-- takes no alpha from its parents (both clients have it)
function Region:SetIgnoreParentAlpha(on) self.ignoreParentAlpha = on and true or false end
function Region:IsIgnoringParentAlpha() return self.ignoreParentAlpha or false end
-- A secure wrap: the snippet runs before the frame's own script, with the
-- frame as self and the header as owner, in the restricted environment's
-- few functions.
--
-- Frames reach the snippet as handles, and in combat a handle to a frame
-- that is not protected is refused: anchoring a cell to one errors, as the
-- game's did (2026-11-02: the cell was cleared of its points, then refused,
-- and vanished). There is no math library: the snippet has its own.
local function Handle(f)
    if f == nil then return nil end
    local h = { frame = f }
    local protected = type(f.template) == "string" and f.template:match("^Secure") ~= nil
    local function frameOf(rel)
        if type(rel) ~= "table" then return rel end
        if inCombat and not rel.protected then error("Invalid frame handle", 3) end
        return rel.frame
    end
    h.protected = protected
    for _, m in ipairs({ "IsShown", "GetAttribute", "SetWidth", "ClearAllPoints" }) do
        h[m] = function(self, ...) return f[m](f, ...) end
    end
    -- (shown, hidden or set in combat: a protected frame's only)
    for _, m in ipairs({ "Show", "Hide", "SetAttribute" }) do
        h[m] = function(self, ...)
            if inCombat and not protected then error("Invalid frame handle", 2) end
            return f[m](f, ...)
        end
    end
    function h:GetFrameRef(k) return Handle(f:GetFrameRef(k)) end
    function h:SetPoint(p, rel, rp, x, y) return f:SetPoint(p, frameOf(rel), rp, x, y) end
    return h
end
harnessHandle = Handle
function SecureHandlerWrapScript(f, script, header, pre)
    local old = f.scripts[script]
    f.scripts[script] = function(self, ...)
        local env = {
            self = Handle(self), owner = Handle(header),
            PlayerInCombat = function() return inCombat end,
            newtable = function(...) return { ... } end,
        }
        -- an error in the snippet is reported, and the frame's own script still runs
        local ok, err = pcall(setfenv(assert(loadstring(pre)), env))
        if not ok then print("secure snippet error", err) end
        if old then return old(self, ...) end
    end
end
-- the player in combat, and their threat situation: nil off every threat
-- table, 0 to 3 on one (1 is "higher threat than the tank")
local threatOf = nil
function UnitAffectingCombat(u) return u == "player" and inCombat end
function UnitThreatSituation(u) if u == "player" then return threatOf end end
-- The game's unit watch runs every frame, not once: a watched button whose
-- unit does not exist is hidden again however it was shown. watchTick() is
-- that frame; a stub does not make a unit exist.
--
-- The manager walks its list of watched frames and shows or hides each from
-- inside the walk. Registering or letting go of a watch from inside it
-- (a layout run from a cell's OnShow) changes the list mid-walk; in game
-- that froze the client into a disconnect (2026-11-03), so here it raises.
local watchedFrames = {}
local watchWalking = false
harnessWatchCalls = 0      -- RegisterUnitWatch and UnregisterUnitWatch, counted
local function watchListChanged(what)
    harnessWatchCalls = harnessWatchCalls + 1
    if watchWalking then error(what .. " inside the unit watch's walk over its frames", 3) end
end
function harnessWatchWalking() return watchWalking end
function RegisterUnitWatch(f)
    watchListChanged("RegisterUnitWatch")
    f.watched = true
    watchedFrames[f] = true
    if f.unit and not UnitExists(f.unit) and not f.stub then f:Hide() end
end
function UnregisterUnitWatch(f)
    watchListChanged("UnregisterUnitWatch")
    f.watched = false
    watchedFrames[f] = nil
end
-- the player's stances and pet bar: none unless a pass says so
local shapeshiftForms, petBar = 0, false
function GetNumShapeshiftForms() return shapeshiftForms end
function PetHasActionBar() return petBar end
-- a unit the game draws that does not exist (the pet in a vehicle): none
-- unless a pass says so
harnessVisible = {}
function UnitIsVisible(u) return UnitExists(u) or harnessVisible[u] or false end
local function watchTick()
    watchWalking = true
    local ok, err = pcall(function()
        for f in pairs(watchedFrames) do
            -- as the game's: a frame shown or hidden only when that changes;
            -- there if it exists or is drawn (SecureStateDriver.lua)
            local want = (UnitExists(f.unit) or UnitIsVisible(f.unit)) and true or false
            if f.watched and f.unit and (f.shown and true or false) ~= want then f:SetShown(want) end
        end
    end)
    watchWalking = false
    if not ok then print("unit watch error", err) end
end
-- The next frame: the unit watch, then what was asked to run on it (the
-- overhead's layout a cell asked for: console/overhead.lua's soon).
function harnessNextFrame()
    watchTick()
    local soon = harnessNS and harnessNS.overheadSoon
    if soon and soon.shown and soon.scripts.OnUpdate then soon.scripts.OnUpdate(soon, 0) end
end
function IsInGroup() return grouped end
-- the group's leader: the second member, so the player's frame has none
harnessLeader = "party2"
-- (on "modern", a unit the pass names answers with a secret)
function UnitIsGroupLeader(u)
    if modern and u == harnessSecretLeader then return secret() end
    return grouped and u == harnessLeader
end
-- each console button's crown: worn or not, and where
function HarnessCrowns(tag)
    local o = {}
    for _, u in ipairs({ "player", "target", "party1", "party2", "party3", "party4" }) do
        local b = harnessNS.units[u]
        local f = b and b.leaderFrame
        if f then
            local p, rel, rp, x, y = f:GetPoint(1)
            table.insert(o, string.format("%s=%s@%s:%s:%s:%s,%s", u, f.shown and "crown" or "-", tostring(p),
                rel == b and "self" or rel and (rel.name or "?") or "-", tostring(rp), tostring(x), tostring(y)))
        end
    end
    print(tag, table.concat(o, " "))
end
-- a raid: none, unless the widgets pass makes one (groups/raid.lua)
raidRoster = {}
function IsInRaid() return #raidRoster > 0 end
-- the instance the player stands in: "none", "party", "raid", "pvp" (a battleground), "arena"
harnessInstance = "none"
function IsInInstance() return harnessInstance ~= "none", harnessInstance end
function GetNumGroupMembers() return #raidRoster > 0 and #raidRoster or grouped and 3 or 0 end
function GetRaidRosterInfo(i)
    local m = raidRoster[i]
    if m then return m[1], 0, m[2] end
end
local hasTarget = true
local targetHostile = true
function UnitCanAttack(_, u) return u == "target" and hasTarget and targetHostile end
function UnitExists(u) return u == "player" or (u == "target" and hasTarget) or (grouped and u:match("^party[12]$")) end
function UnitName(u) return ({ player = "Ahrymx", target = "Defias Pillager", party1 = "Thalric",
    party2 = "Okun", npc = "Karen Taylor" })[u] end
-- a group's classes, by name: the loot log asks UnitClass for a name
local classOf = { Mira = "PRIEST", Thalen = "MAGE", Aldren = "WARRIOR" }
function UnitClass(u) local c = classOf[u] or class; return c, c end
function UnitIsPlayer(u) return u ~= "target" end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitReaction() return 2 end
function UnitHealth() return 82 end
function UnitHealthMax() return 100 end
function UnitPower() return 60 end
function UnitPowerMax(_, kind) return kind == 4 and 5 or 100 end
function GetComboPoints() return 3 end
local now = 100
function GetTime() return now end
-- the game's bindings, key -> command: the number keys on action bar 1
bindings, bindingSaves = {}, {}
for i = 1, 12 do bindings[tostring(i)] = "ACTIONBUTTON" .. i end
-- a key bound to the centre grid's old buttons, before it took Action bar 7's
bindings.G = "CLICK MedalUIBar7Button3:LeftButton"
function GetBindingKey(action)
    local keys = {}
    for k, c in pairs(bindings) do if c == action then table.insert(keys, k) end end
    table.sort(keys)
    return unpack(keys)
end
function SetBinding(key, command)
    if inCombat then error("SetBinding in combat") end
    bindings[key] = command
    return true
end
function GetBindingAction(key) return bindings[key] or "" end
bindingSet = 2
function GetCurrentBindingSet() return bindingSet end
function SaveBindings(set) table.insert(bindingSaves, set) end
function GetBindingText(key) return key end
-- override bindings: key -> owner's name:button, ! when priority
overrides, overrideSets = {}, 0
function SetOverrideBindingClick(owner, prio, key, name, button)
    if inCombat then error("SetOverrideBindingClick in combat") end
    overrideSets = overrideSets + 1
    overrides[key] = name .. ":" .. tostring(button) .. (prio and "!" or "")
end
-- (clearing is allowed: PLAYER_REGEN_DISABLED's handlers run before the lockdown)
function ClearOverrideBindings(owner)
    for k in pairs(overrides) do overrides[k] = nil end
end
local modsDown = {}
function IsAltKeyDown() return modsDown.ALT end
-- the mouse's buttons held: none unless a pass says so
harnessButtonsDown = {}
function IsMouseButtonDown(b) return harnessButtonsDown[b or "LeftButton"] and true or false end
function IsControlKeyDown() return modsDown.CTRL end
function IsShiftKeyDown() return modsDown.SHIFT end
-- (2026-11-22) An item's modified clicks (core.lua ns.ItemClick), one
-- surface: click(button) is clicked plain, with Shift (CHATLINK) and with Ctrl
-- (DRESSUP); what each linked in chat, tried on, or did of its own (own():
-- a word for the state, said when the click changed it; reset() puts the
-- state back before each) is printed under tag
function harnessItemClicks(tag, click, own, reset)
    local was = { IsModifiedClick, ChatEdit_InsertLink, DressUpLink, ChatEdit_GetActiveWindow }
    local out, mode = {}, nil
    local did
    IsModifiedClick = function(action) return action == mode end
    ChatEdit_InsertLink = function(l) did[#did + 1] = "chat " .. tostring(l) return true end
    ChatEdit_GetActiveWindow = function() return {} end
    DressUpLink = function(l) did[#did + 1] = "dress " .. tostring(l) return true end
    for _, m in ipairs({ { "plain" }, { "shift", "CHATLINK" }, { "ctrl", "DRESSUP" } }) do
        mode, did = nil, {}
        if reset then reset() end
        mode, did = m[2], {}
        local before = own and own()
        click("LeftButton")
        local after = own and own()
        if after ~= before then did[#did + 1] = tostring(after) end
        out[#out + 1] = m[1] .. "=" .. (#did > 0 and table.concat(did, "+") or "-")
    end
    IsModifiedClick, ChatEdit_InsertLink, DressUpLink, ChatEdit_GetActiveWindow = was[1], was[2], was[3], was[4]
    print("item clicks " .. tag, table.concat(out, "  "))
end
function hooksecurefunc(t, k, f)
    if type(t) == "string" then t, k, f = _G, t, k end
    local old = t[k]
    -- the hook runs after, and the original's results are the call's, as in WoW
    t[k] = function(...)
        local results = { old(...) }
        f(...)
        return unpack(results)
    end
end
function GetActionCooldown(a) if a == 63 then return 90, 33, 1 end return 0, 0, 1 end
function HasAction() return true end
function IsUsableAction(a) return not manaShort[a], manaShort[a] or false end
function IsActionInRange(a) return rangeOf[a] end
local casting, castUnit = false, "player"
FAILED, INTERRUPTED = "Failed", "Interrupted"
-- Frostbolt, a second into two (times in ms; GetTime is 100), cast id 7, by
-- castUnit
castOverride = nil      -- (a global) a check's own cast, asked before the Frostbolt
function UnitCastingInfo(u)
    if castOverride then return castOverride(u) end
    if casting and u == castUnit then return "Frostbolt", nil, nil, 99000, 101000, false, 7 end
end
function SetPortraitTexture(t, u) t.portrait = u end
-- the strips' bag ring reads these; its checks set harnessBags (free slots, of
-- the backpack's 16 and four bags of 14; or none at all)
harnessBags = {}
function GetContainerNumSlots(bag)
    if harnessBags.none then return 0 end
    return bag == 0 and 16 or 14
end
function GetContainerNumFreeSlots(bag)
    local free = harnessBags.free
    if free then return bag == 0 and math.min(free, 16) or math.max(0, free - 16) / 4, 0 end
    return bag == 0 and 4 or 8, 0
end
function GetInventoryItemDurability(i)
    if i == 5 then return 30, 100 end
    -- (2026-12-12) two more that wear, above the chest: the cell's tooltip lists all
    if i == 1 then return 45, 60 end
    if i == 7 then return 72, 90 end
end
function GameTime_GetTime() return "11:39" end
function UnitChannelInfo() end
local catForm = false
function UnitPowerType() return catForm and 3 or 0 end
-- Forever's swing timer API (Blizzard_SwingTimer); retail has none
C_SwingTimer = {}
local isDragonriding = false
local vigorCharges = 6
local vigorStart = 0
local vigorDur = 5
local vigorModRate = 1
function IsMounted() return isDragonriding end
function GetSpellCharges(id)
    if not isDragonriding then return nil end
    if id == 372610 or id == 372608 then
        return vigorCharges, 6, vigorStart, vigorDur, vigorModRate
    end
end
C_PlayerInfo = {
    GetGlidingInfo = function()
        return isDragonriding, isDragonriding, isDragonriding and 65 or 0
    end,
}
C_Spell = {
    GetSpellCharges = function(id)
        if not isDragonriding then return nil end
        if id == 372610 or id == 372608 then
            return {
                currentCharges = vigorCharges,
                maxCharges = 6,
                cooldownStartTime = vigorStart,
                cooldownDuration = vigorDur,
                chargeModRate = vigorModRate,
            }
        end
    end,
}
function UnitLevel() return 30 end
-- the realm, a player's full name, and what the chat can learn of a speaker:
-- a line's sender (line ID -> GUID), a GUID's class and level, the guild,
-- friends and /who (strips/chat.lua's names)
function GetNormalizedRealmName() return "MedalUI" end
function UnitFullName(u) return UnitName(u), nil end
chatSenders, guidInfo, harnessGuild, harnessFriends, harnessWho = {}, {}, {}, {}, {}
C_ChatInfo = { GetChatLineSenderGUID = function(line) return chatSenders[assert(line, "chatLine")] end }
function GetPlayerInfoByGUID(guid)
    -- a secret GUID: allowed, and every answer secret
    if isSecret(guid) then return secret(), secret(), secret(), secret(), secret(), secret(), secret(), secret() end
    local i = guidInfo[guid]
    if i then return i[1], i[1], "Human", "Human", 2, "?", "", i[2] end
end
function GetNumGuildMembers() return #harnessGuild end
function GetGuildRosterInfo(i) local m = harnessGuild[i]; return m[1], "Member", 1, m[2] end
C_FriendList = {
    GetNumFriends = function() return #harnessFriends end,
    GetFriendInfoByIndex = function(i) return harnessFriends[i] end,
    GetNumWhoResults = function() return #harnessWho end,
    GetWhoInfo = function(i) return harnessWho[i] end,
}
-- the target an elite, its level coloured by how hard it is
function UnitClassification(u) return u == "target" and "elite" or "normal" end
function GetQuestDifficultyColor() return { r = 1, g = 0.82, b = 0 } end
function UnitXP() return 650 end
function UnitXPMax() return 1000 end
function GetXPExhaustion() return 200 end
function GetMaxPlayerLevel() return 60 end
function GetWatchedFactionInfo() return "Stormwind", 5, 0, 6000, 2200 end
function BreakUpLargeNumbers(n) return tostring(n) end
RAID_CLASS_COLORS = setmetatable({}, { __index = function() return { r = 0.96, g = 0.55, b = 0.73 } end })
FACTION_BAR_COLORS = setmetatable({}, { __index = function() return { r = 0.8, g = 0.3, b = 0.22 } end })
PowerBarColor = setmetatable({}, { __index = function() return { r = 0, g = 0, b = 1 } end })
wipe = function(t) for k in pairs(t) do t[k] = nil end end

-- the loot log's world: the client's chat strings (enUS), a clock, a zone
LOOT_ITEM_SELF, LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %s.", "You receive loot: %sx%d."
LOOT_ITEM, LOOT_ITEM_MULTIPLE = "%s receives loot: %s.", "%s receives loot: %sx%d."
CURRENCY_GAINED, CURRENCY_GAINED_MULTIPLE = "You receive currency: %s.", "You receive currency: %s x%d."
YOU_LOOT_MONEY, YOU_LOOT_MONEY_GUILD = "You loot %s", "You loot %s (%s deposited to guild bank)"
LOOT_MONEY_SPLIT, LOOT_MONEY_SPLIT_GUILD = "Your share of the loot is %s.",
    "Your share of the loot is %s. (%s deposited to guild bank)"
GOLD_AMOUNT, SILVER_AMOUNT, COPPER_AMOUNT = "%d Gold", "%d Silver", "%d Copper"
local clock = "21:02"
function date() return clock end
local zone = "Black Temple"
function GetRealZoneText() return zone end
local subzone = "Illidari Training Grounds"
function GetMinimapZoneText() return subzone end
function Ambiguate(name) return (name:gsub("%-.*$", "")) end
ITEM_QUALITY_COLORS = {}
for q, c in pairs({ [0] = { 0.62, 0.62, 0.62, "9d9d9d" }, { 1, 1, 1, "ffffff" }, { 0.12, 1, 0, "1eff00" },
    { 0, 0.44, 0.87, "0070dd" }, { 0.64, 0.21, 0.93, "a335ee" } }) do
    ITEM_QUALITY_COLORS[q] = { r = c[1], g = c[2], b = c[3], hex = "|cff" .. c[4] }
end
format, unpack = string.format, unpack

-- Blizzard's chat, as FloatingChatFrame.xml builds it: ten windows, the
-- first two docked (General, the combat log) and the rest floating, each
-- with the textures FCF fades, a size grip, a scroll bar, an edit box with
-- its art and its focus art, and a tab with its nine slices.
CHAT_FRAME_TEXTURES = {}
for _, part in ipairs({ "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture",
    "BottomRightTexture", "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }) do
    table.insert(CHAT_FRAME_TEXTURES, part)
    table.insert(CHAT_FRAME_TEXTURES, "ButtonFrame" .. part)
end
NUM_CHAT_WINDOWS, CHAT_FRAMES = 10, {}
local TAB_ART = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight",
    "HighlightLeft", "HighlightMiddle", "HighlightRight" }
local function ChatWindow(i)
    local name = "ChatFrame" .. i
    local f = new("ScrollingMessageFrame", UIParent, name)
    f.w, f.h = 430, 120
    f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 32 + 40 * i, 95)
    for _, part in ipairs(CHAT_FRAME_TEXTURES) do new("Texture", f, name .. part) end
    f.Background = _G[name .. "Background"]
    -- over the frame and its scroll bar (FloatingChatFrame.lua's
    -- UpdateBackgroundAnchors, with a 16 wide bar)
    f.Background:SetPoint("TOPLEFT", f, "TOPLEFT", -2, 3)
    f.Background:SetPoint("TOPRIGHT", f, "TOPRIGHT", 7 + 16, 3)
    -- room for the button column at the left (FloatingChatFrame.xml)
    f.clampInsets = { -35, 35, 38, -50 }
    function f.SetClampRectInsets(self, ...) self.clampInsets = { ... } end
    function f.GetClampRectInsets(self) return unpack(self.clampInsets) end
    f.ResizeButton = new("Button", f, name .. "ResizeButton")
    f.ScrollBar = new("Frame", f)
    f.ScrollBar.w = 8
    f.ScrollBar:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, 0)
    f.ScrollBar:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT", 0, 0)
    local box = new("EditBox", f, name .. "EditBox")
    box.w, box.h = 5, 32
    box.altArrows = true                    -- the template's ignoreArrows
    f.said = {}
    function f:AddMessage(text, ...)
        local r, g, b = ...
        table.insert(self.said, { text = text, n = select("#", ...), r = r, g = g, b = b })
    end
    box:SetPoint("TOPLEFT", f, "BOTTOMLEFT", -5, -2)
    box:SetPoint("RIGHT", f.ScrollBar, "RIGHT", 8, 0)
    for _, k in ipairs({ "Left", "Mid", "Right" }) do new("Texture", box, name .. "EditBox" .. k) end
    for _, k in ipairs({ "focusLeft", "focusMid", "focusRight" }) do
        box[k] = new("Texture", box)
        box[k].shown = false
    end
    f.editBox = box
    -- the shown lines, bottom up in a chain (ScrollingMessageFrame's
    -- RefreshLayout), each its own alpha (RefreshDisplay, the fade)
    f.visibleLines = {}
    f.FontStringContainer = new("Frame", f)                -- (it clips the lines)
    f.FontStringContainer:SetClipsChildren(true)
    for n = 1, 4 do
        local line = new("FontString", f)
        line.h = 14
        line.text = "Message " .. n          -- (words: a line with none has no pill)
        if n == 1 then
            line:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 0, 0)
        else
            line:SetPoint("BOTTOMLEFT", f.visibleLines[n - 1], "TOPLEFT", 0, 0)
        end
        line:SetPoint("RIGHT", f, "RIGHT", 0, 0)
        f.visibleLines[n] = line
    end
    function f:RefreshDisplay() end
    function f:AtBottom() return not self.scrolledUp end
    local tab = new("Button", UIParent, name .. "Tab")
    for _, k in ipairs(TAB_ART) do tab[k] = new("Texture", tab) end
    tab.w, tab.h = 60, 32
    tab.Text = new("FontString", tab)
    tab.Text:SetText(i == 1 and "General" or i == 2 and "Combat Log" or ("Chat " .. i))
    tab.Text:SetPoint("CENTER", tab, "CENTER", 0, -5)     -- under the pill's middle
    table.insert(CHAT_FRAMES, name)
    return f
end
for i = 1, NUM_CHAT_WINDOWS do ChatWindow(i) end
-- a clicked link's tooltip, at the screen's foot (ItemRef.xml), and the
-- click that shows it where it last was (ItemRef.lua: ANCHOR_PRESERVE);
-- a modified click puts the link in the edit box instead
ItemRefTooltip = new("Frame", UIParent, "ItemRefTooltip")
ItemRefTooltip.w, ItemRefTooltip.h = 220, 90
ItemRefTooltip:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 80)
ItemRefTooltip:Hide()
function SetItemRef(link)
    if IsModifiedClick and IsModifiedClick("CHATLINK") then return end
    ItemRefTooltip.link = link
    ItemRefTooltip:Show()
end
GENERAL_CHAT_DOCK = new("Frame", UIParent, "GeneralDockManager")
GENERAL_CHAT_DOCK.h = 26
-- along the top of ChatFrame1's background, which runs past its right
-- edge (FCFDock_SetPrimary: two SetPoints, no ClearAllPoints)
local function dockAnchor()
    GENERAL_CHAT_DOCK:SetPoint("BOTTOMLEFT", ChatFrame1.Background, "TOPLEFT")
    GENERAL_CHAT_DOCK:SetPoint("BOTTOMRIGHT", ChatFrame1.Background, "TOPRIGHT")
end
dockAnchor()
local tabsFitted = 0
-- a tab rests faded until the mouse comes (FloatingChatFrame.lua's values)
CHAT_FRAME_TAB_SELECTED_MOUSEOVER_ALPHA, CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA = 1.0, 0.4
CHAT_FRAME_TAB_ALERTING_MOUSEOVER_ALPHA, CHAT_FRAME_TAB_ALERTING_NOMOUSE_ALPHA = 1.0, 1.0
CHAT_FRAME_TAB_NORMAL_MOUSEOVER_ALPHA, CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA = 0.6, 0.2
function FCFTab_UpdateAlpha(f)
    local selected = not f.isDocked or f == FCFDock_GetSelectedWindow()
    _G[f.name .. "Tab"]:SetAlpha(selected and CHAT_FRAME_TAB_SELECTED_NOMOUSE_ALPHA or CHAT_FRAME_TAB_NORMAL_NOMOUSE_ALPHA)
end
-- the docked tabs in a line on the dock's foot (FCFDock_UpdateTabs)
function FCFDock_UpdateTabs()
    tabsFitted = tabsFitted + 1
    local prev
    for _, name in ipairs(CHAT_FRAMES) do
        if _G[name].isDocked then
            FCFTab_UpdateAlpha(_G[name])
            local t = _G[name .. "Tab"]
            t:ClearAllPoints()
            if prev then
                t:SetPoint("LEFT", prev, "RIGHT", 1, 0)
            else
                t:SetPoint("BOTTOMLEFT", GENERAL_CHAT_DOCK, "BOTTOMLEFT")
            end
            prev = t
        end
    end
end
local selectedChat = ChatFrame1
function FCFDock_GetSelectedWindow() return selectedChat end
function FCFTab_UpdateColors(tab, selected)
    for _, k in ipairs({ "ActiveLeft", "ActiveMiddle", "ActiveRight" }) do tab[k]:SetShown(selected) end
end
function FCF_DockFrame(f)
    f.isDocked = true
    f:ClearAllPoints()
    f:SetAllPoints(ChatFrame1)
end
function FCF_UnDockFrame(f)
    f.isDocked = nil
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end
function FCF_OpenTemporaryWindow()
    local f = ChatWindow(#CHAT_FRAMES + 1)
    FCF_DockFrame(f)
    return f
end
ChatFrame1.isDocked = true
FCF_DockFrame(ChatFrame2)
FCFDock_UpdateTabs()
tabsFitted = 0
-- ChatFrame1's button column, where FCF_SetButtonSide puts it on the left
-- (its background's corners, less 3, are the frame's less 5), and the alert
-- frame the friends toast stacks on, 27 above it
ChatFrame1.buttonFrame = new("Frame", ChatFrame1, "ChatFrame1ButtonFrame")
ChatFrame1.buttonFrame.w = 29
ChatFrame1.buttonFrame:SetPoint("TOPRIGHT", ChatFrame1, "TOPLEFT", -5, 0)
ChatFrame1.buttonFrame:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMLEFT", -5, 0)
local function alertAnchor() ChatAlertFrame:SetPoint("BOTTOMLEFT", ChatFrame1.buttonFrame, "TOPLEFT", -1, 27) end
ChatAlertFrame = new("Frame", UIParent, "ChatAlertFrame")
ChatAlertFrame.w, ChatAlertFrame.h = 10, 10
-- counts its moves: Blizzard re-stacks the friends toast on every one
ChatAlertFrame.moves = 0
function ChatAlertFrame:SetPoint(...)
    self.moves = self.moves + 1
    return Region.SetPoint(self, ...)
end
alertAnchor()
QuickJoinToastButton = new("Button", UIParent, "QuickJoinToastButton")
QuickJoinToastButton.w, QuickJoinToastButton.h = 32, 32
-- stacked on the alert frame: above it, as its subsystems are
local function toastAnchor()
    QuickJoinToastButton:ClearAllPoints()
    -- not flush: the in-game toast stood a little high on it
    QuickJoinToastButton:SetPoint("BOTTOMLEFT", ChatAlertFrame, "TOPLEFT", 0, 2)
end
toastAnchor()
QuickJoinToastButton.FriendsButton = new("Texture", QuickJoinToastButton)
QuickJoinToastButton.QueueButton = new("Texture", QuickJoinToastButton)
QuickJoinToastButton.FriendCount = new("FontString", QuickJoinToastButton)
QuickJoinToastButton.FriendCount:SetPoint("BOTTOM", QuickJoinToastButton, "BOTTOM", 0, -4)
QuickJoinToastButton:SetNormalTexture("friends")
-- Blizzard's buttons in the column: channels and the
-- two voice toggles (shown with voice) down from its top, the menu at its
-- foot; their art as FloatingChatFrame.xml's
for _, n in ipairs({ "ChatFrameChannelButton", "ChatFrameToggleVoiceDeafenButton",
    "ChatFrameToggleVoiceMuteButton", "ChatFrameMenuButton" }) do
    local b = new("Button", ChatFrame1.buttonFrame, n)
    b.w, b.h = 26, 26
    b:SetNormalTexture(n .. "-up")
    b:SetPushedTexture(n .. "-down")
    b:SetHighlightTexture("hilight")
    b.Icon = new("Texture", b)
end
ChatFrameChannelButton:SetPoint("TOP", ChatFrame1.buttonFrame, "TOP")
ChatFrameToggleVoiceDeafenButton:SetPoint("TOP", ChatFrameChannelButton, "BOTTOM")
ChatFrameToggleVoiceMuteButton:SetPoint("TOP", ChatFrameToggleVoiceDeafenButton, "BOTTOM")
ChatFrameToggleVoiceDeafenButton.shown, ChatFrameToggleVoiceMuteButton.shown = false, false
ChatFrameMenuButton:SetPoint("BOTTOM", ChatFrame1.buttonFrame, "BOTTOM")

-- ------------------------------------------------------------ modern
CastingBarFrame = new("Frame", UIParent, "CastingBarFrame")
if modern then
    CastingBarFrame = nil
    PlayerCastingBarFrame = new("Frame", UIParent, "PlayerCastingBarFrame")
    MainMenuBar = nil                                   -- Forever has none
    -- the XP and reputation bars: two containers in their manager, each
    -- finding the manager as its parent, as Edit Mode does on retail
    StatusTrackingBarManager = new("Frame", UIParent, "StatusTrackingBarManager")
    function StatusTrackingBarManager.CheckForLayoutChange() end
    for _, n in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do
        local c = new("Frame", StatusTrackingBarManager, n)
        function c.UpdateShownState(self) self:GetParent():CheckForLayoutChange() end
    end
    -- the action buttons sit in containers on their bars; their art pass
    -- puts atlases on the normal and on whatever the pushed texture is
    MainActionBar = new("Frame", UIParent, "MainActionBar")
    -- the page arrows and number, on the bar's left at an icon-size scale
    local pager = new("Frame", MainActionBar)
    pager.w, pager.h, pager.scale = 17, 34, 0.9
    pager:SetPoint("BOTTOMRIGHT", MainActionBar, "BOTTOMLEFT", -4, 9)
    pager.Text, pager.UpButton, pager.DownButton = new("FontString", pager), new("Button", pager), new("Button", pager)
    pager.Text:SetText("1")
    MainActionBar.ActionBarPageNumber = pager
    -- the leave-vehicle button, on the bar and hidden until a vehicle can be
    -- left: Blizzard's XML crops its normal and pushed art and gives it a
    -- square highlight
    MainMenuBarVehicleLeaveButton = new("Button", MainActionBar, "MainMenuBarVehicleLeaveButton")
    MainMenuBarVehicleLeaveButton.w, MainMenuBarVehicleLeaveButton.h = 32, 32
    MainMenuBarVehicleLeaveButton.shown = false
    MainMenuBarVehicleLeaveButton.level = 70
    MainMenuBarVehicleLeaveButton:SetPoint("BOTTOMLEFT", MainActionBar, "BOTTOMLEFT", 0, 0)
    for state, file in pairs({ Normal = "UI-Vehicles-Button-Exit-Up", Pushed = "UI-Vehicles-Button-Exit-Down" }) do
        MainMenuBarVehicleLeaveButton["Set" .. state .. "Texture"](MainMenuBarVehicleLeaveButton,
            "Interface\\Vehicles\\" .. file)
        MainMenuBarVehicleLeaveButton["Get" .. state .. "Texture"](MainMenuBarVehicleLeaveButton)
            :SetTexCoord(0.140625, 0.859375, 0.140625, 0.859375)
    end
    MainMenuBarVehicleLeaveButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    -- Blizzard's rule: shown only while the main bar is up (a skinned vehicle
    -- bar is the override state)
    harnessCanExit, harnessBarMain = false, true
    function MainMenuBarVehicleLeaveButton:UpdateShownState()
        self:SetShown(self.isInEditMode or (harnessCanExit and harnessBarMain))
    end
    function CanExitVehicle() return harnessCanExit end
    -- a possession (the Steam Tonk's control console): the possess bar,
    -- its cancel
    harnessPossess, harnessPossessCancels = false, 0
    function IsPossessBarVisible() return harnessPossess end
    function CancelPetPossess() harnessPossessCancels = harnessPossessCancels + 1 end
    PossessActionBar = new("Frame", UIParent, "PossessActionBar")
    MultiBarBottomLeft = new("Frame", UIParent, "MultiBarBottomLeft")
    MultiBarBottomRight = new("Frame", UIParent, "MultiBarBottomRight")
    -- Action bar 7, hidden by default: its buttons made by Blizzard's own
    -- OnLoad (secure), on page 14 by their bar
    MultiBar6 = new("Frame", UIParent, "MultiBar6")
    MultiBar6.shown = false
    MultiBar6.attrs.actionpage = 14
    MultiBar6.actionButtons = {}
    harnessSecure = true
    for i = 1, 12 do
        local b = CreateFrame("CheckButton", "MultiBar6Button" .. i, MultiBar6, "ActionBarButtonTemplate")
        b:SetID(i)
        b.bar, b.buttonType = MultiBar6, "MULTIACTIONBAR6BUTTON"
        b:SetAttribute("useparent-actionpage", true)
        MultiBar6.actionButtons[i] = b
    end
    harnessSecure = false
    for _, bar in ipairs({ { MainActionBar, "ActionButton" }, { MultiBarBottomLeft, "MultiBarBottomLeftButton" },
        { MultiBarBottomRight, "MultiBarBottomRightButton" } }) do
        for i = 1, 12 do
            local b = _G[bar[2] .. i]
            b.parent, b.bar = new("Frame", bar[1]), bar[1]
            b.w, b.h, b.scale = 45, 45, 0.9      -- Edit Mode's icon size at 90%
            b.NormalTexture = new("Texture", b)
            b.normalTex, b.pushedTex = b.NormalTexture, new("Texture", b)
            b.SlotArt, b.SlotBackground, b.NewActionTexture = new("Texture", b), new("Texture", b), new("Texture", b)
            b.SpellHighlightTexture = new("Texture", b)
            function b:UpdateButtonArt()
                self:SetNormalAtlas("UI-HUD-ActionBar-IconFrame")
                self:SetPushedAtlas("UI-HUD-ActionBar-IconFrame-Down")
            end
        end
    end
    function ActionButton_UpdateCooldownNumberHidden(btn) btn.cooldown:SetHideCountdownNumbers(true) end

    -- the micro menu in Forever's order; Help is hidden there. Each button's
    -- SetParent calls MicroMenuContainer:Layout -> MicroMenu:Layout ->
    -- UpdateHelpTicketButtonAnchor -> GetEdgeButton (MainMenuBarMicroButtons.lua:494),
    -- which compares nil with a number once the buttons have left MicroMenu.
    MicroMenuContainer = new("Frame", UIParent, "MicroMenuContainer")
    MicroMenu = new("Frame", MicroMenuContainer, "MicroMenu")
    function MicroMenu:UpdateHelpTicketButtonAnchor()
        local edge
        for _, c in ipairs(self.all_ or {}) do
            if c.parent == self and c.layoutIndex and (not edge or c.layoutIndex < edge) then
                edge = c.layoutIndex
            end
        end
        if edge < 1 then return end
    end
    function MicroMenu:Layout() self:UpdateHelpTicketButtonAnchor() end
    function MicroMenuContainer:Layout() MicroMenu:Layout() end
    MicroButtonPortrait = nil
    for i, n in ipairs({ "Character", "Profession", "Spellbook", "Talent", "Legacy", "QuestLog", "Housing",
        "Guild", "LFD", "Collections", "EJ", "Help", "Store", "MainMenu" }) do
        local b = new("Button", MicroMenu, n .. "MicroButton")
        b.w, b.h, b.layoutIndex = 32, 40, i
        b.shown = n ~= "Help"
        for _, k in ipairs({ "Background", "PushedBackground", "FlashBorder", "Shadow", "PushedShadow", "Portrait" }) do
            b[k] = new("Texture", b)
        end
        b.normalTex, b.pushedTex = new("Texture", b), new("Texture", b)
        b.highlightTex, b.disabledTex = new("Texture", b), new("Texture", b)
        -- the blue diamond: something new behind the button
        b.NotificationOverlay = new("Frame", b)
        b.NotificationOverlay.shown = false
        function b:SetHasNotification(on) self.NotificationOverlay:SetShown(on) end
        hooksecurefunc(b, "SetParent", function() MicroMenuContainer:Layout() end)
    end
    new("Frame", MicroMenu)                             -- a child that is no button

    -- the bag bar re-places its buttons and re-sets their atlases
    BagsBar = new("Frame", UIParent, "BagsBar")
    CharacterReagentBag0Slot = new("CheckButton", BagsBar, "CharacterReagentBag0Slot")
    CharacterReagentBag0Slot.icon = new("Texture", CharacterReagentBag0Slot)
    local bagButtons = { MainMenuBarBackpackButton, CharacterReagentBag0Slot, KeyRingButton }
    for i = 0, 3 do table.insert(bagButtons, _G["CharacterBag" .. i .. "Slot"]) end
    -- ItemButtons, which are plain buttons: no checked state, the open mark
    -- hidden until a bag opens; the backpack has no icon, its picture is the
    -- normal texture's atlas
    MainMenuBarBackpackButton.icon:SetTexture(nil)
    for _, b in ipairs(bagButtons) do
        b.parent = BagsBar
        b.SetCheckedTexture = false
        b.normalTex, b.pushedTex, b.highlightTex = new("Texture", b), new("Texture", b), new("Texture", b)
        b.SquareMask, b.SlotHighlightTexture = new("MaskTexture", b), new("Texture", b)
        b.SlotHighlightTexture.shown = false
        function b:UpdateTextures()
            self:GetNormalTexture():SetAtlas("ui-hud-actionbar-iconframe-bags")
            self:GetPushedTexture():SetAtlas("ui-hud-actionbar-iconframe-bags")
            self:GetHighlightTexture():SetAtlas("ui-hud-actionbar-iconframe-bags")
            self.SlotHighlightTexture:SetAtlas("bag-border-highlight")
        end
        function b:SetBarExpanded(expanded) self:SetShown(expanded) end
    end
    MainMenuBarBackpackButton.FreeSlots = new("FontString", MainMenuBarBackpackButton)
    function BagsBar:Layout()
        for _, b in ipairs(bagButtons) do
            b:ClearAllPoints()
            b:SetPoint("RIGHT", BagsBar, "LEFT", -1000, 0)
        end
    end
    -- what Blizzard calls: the function as it was at load (GenerateClosure,
    -- EventRegistry), so a hook on the field never hears it
    BagsBar.layoutAtLoad = BagsBar.Layout

    -- the API: no action globals, secrets where Forever has them
    GetActionCooldown, HasAction, IsUsableAction, IsActionInRange = nil, nil, nil, nil
    C_ActionBar = {
        GetActionBarPage = function() return actionPage end,
        HasAction = function() return true end,
        IsUsableAction = function(a) return not manaShort[a], manaShort[a] or false end,
        IsActionInRange = function(a) return rangeOf[a] end,
        GetActionCooldown = function(a)
            if a == 63 then return { startTime = secret(), duration = secret(), isEnabled = true, modRate = 1 } end
            return { startTime = 0, duration = 0, isEnabled = true, modRate = 1 }
        end,
    }
    issecretvalue = isSecret
    function GetSpecialization() return 2 end           -- a fire mage, a mistweaver: no class resource
    UnitHealth, UnitHealthMax = secret, secret
    UnitHealthPercent = secret
    -- (2026-11-29) heal prediction's calculator (console/predict.lua): the
    -- client's answers, already clamped, as harnessHeal[unit] sets them
    harnessHeal = {}
    function CreateUnitHealPredictionCalculator()
        local c = { modes = {}, read = {} }
        for _, m in ipairs({ "SetIncomingHealClampMode", "SetIncomingHealOverflowPercent",
            "SetDamageAbsorbClampMode", "SetHealAbsorbClampMode", "SetHealAbsorbMode" }) do
            c[m] = function(self, v) self.modes[m:sub(4)] = v end
        end
        function c.GetIncomingHeals(self)
            local h = self.read
            return h.all or 0, h.mine or 0, h.others or 0, h.clamped or false
        end
        function c.GetDamageAbsorbs(self) return self.read.shield or 0, self.read.shieldClamped or false end
        function c.GetHealAbsorbs(self) return self.read.healAbsorb or 0, false end
        return c
    end
    function UnitGetDetailedHealPrediction(unit, healer, calc)
        calc.healer, calc.read = healer, harnessHeal[unit] or {}
        -- no healer named: nothing is "yours", as the client answers
        if healer ~= "player" and calc.read.mine then
            local r = {}
            for k, v in pairs(calc.read) do r[k] = v end
            r.mine, r.others = 0, r.all
            calc.read = r
        end
    end
    function UnitPower() return secret() end
    function UnitPowerMax(_, kind) if kind == 4 then return 5 end return secret() end
    GetComboPoints = secret
    C_CurveUtil = { CreateCurve = function() return { SetType = function() end, AddPoint = function() end } end,
        -- a colour curve: the step type evaluated (the last point at or under x)
        CreateColorCurve = function()
            local c = { points = {} }
            function c.SetType(self, v) self.type = v end
            function c.AddPoint(self, x, y) table.insert(self.points, { x, y }) end
            function c.Evaluate(self, x)
                local got
                for _, p in ipairs(self.points) do if x >= p[1] then got = p[2] end end
                return got
            end
            return c
        end }
    -- Blizzard_AuraContainer's sort (AuraContainerShared.lua)
    AuraContainerSortMethod = { Default = 0, Expiration = 4, ExpirationOnly = 5, Name = 6 }
    AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
    Enum = { LuaCurveType = { Linear = 0, Step = 1 },
        DurationTextBindingProperty = { RemainingDuration = 0, RemainingPercent = 1 },
        CustomAuraButtonDispelTypeTextureStyle = { Border = 0, BorderWithIcon = 1, Icon = 2, PreserveAsset = 3 },
        StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 },
        StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 },
        UnitAuraSortRule = { Unsorted = 0, Default = 1, BigDefensive = 2, Expiration = 3, ExpirationOnly = 4,
            Name = 5, NameOnly = 6 },
        UnitAuraSortDirection = { Normal = 0, Reverse = 1 },
        DamageMeterType = { DamageDone = 0, Dps = 1, HealingDone = 2, Hps = 3, Absorbs = 4, Interrupts = 5,
            Dispels = 6, DamageTaken = 7, AvoidableDamageTaken = 8, Deaths = 9, EnemyDamageTaken = 10 } }
end

-- The client's combat meter (Forever 1.60, retail 12.x): per type, the
-- sources in the order the client sorts them. In combat every amount and
-- name is secret (GetCombatSessionFromType is SecretWhenInCombat); the class
-- and spec icon never are. Overall is three times the current fight.
local meter = { available = true, reason = "", asked = {}, resets = 0, data = {} }
local function meterData()
    local function list(n, top)
        local names = { "Thalen", "Aldren", "Ahrymx", "Kesh", "Varo", "Mira", "Brann", "Ylla", "Dorn", "Esk" }
        local classes = { "MAGE", "WARRIOR", "HUNTER", "ROGUE", "WARLOCK", "PRIEST", "PALADIN", "SHAMAN", "",
            "DRUID" }
        local out = {}
        for i = 1, n do out[i] = { names[i], classes[i], top - (i - 1) * 1000, i == 3 and 0 or 60 + i } end
        return out
    end
    meter.data = { [0] = list(10, 12400), [2] = list(5, 9880), [5] = list(2, 4) }
end
meterData()
if modern then
    C_DamageMeter = {
        IsDamageMeterAvailable = function() return meter.available, meter.reason end,
        GetCombatSessionFromType = function(sessionType, kind)
            table.insert(meter.asked, sessionType .. "/" .. kind)
            -- a rate type reads its total's sources, per second
            local base = (kind == 1 or kind == 3) and kind - 1 or kind
            local function v(x) if inCombat then return secret() end return x end
            local out, top = {}, 0
            for _, src in ipairs(meter.data[base] or {}) do
                local amount = src[3] * (sessionType == 0 and 3 or 1)
                top = math.max(top, amount)
                table.insert(out, { name = inCombat and secret() or src[1], classFilename = src[2],
                    specIconID = v(src[4]), totalAmount = v(amount), amountPerSecond = v(amount / 100),
                    isLocalPlayer = src[1] == "Ahrymx", sourceGUID = v("Player-1-" .. src[1]) })
            end
            return { combatSources = out, maxAmount = v(top), totalAmount = v(0), durationSeconds = v(102) }
        end,
        -- (2026-12-03, as the user's client answered: Forever 1.60) the fights
        -- it keeps, the oldest first here (the window sorts them); one by its
        -- ID (a third of the current fight's amounts per step back); a
        -- source's spells, a totem's among them
        GetAvailableCombatSessions = function()
            local function v(x) if inCombat then return secret() end return x end
            if meter.sessions then return meter.sessions end
            return { { sessionID = 240, name = v("Felpaw Ravager"), durationSeconds = v(24) },
                { sessionID = 241, name = v("Jadefire Felsworn"), durationSeconds = v(31) },
                { sessionID = 242, name = v("Legashi Hellcaller"), durationSeconds = v(18) } }
        end,
        GetCombatSessionFromID = function(id, kind)
            table.insert(meter.asked, "id" .. id .. "/" .. kind)
            local s = C_DamageMeter.GetCombatSessionFromType(1, kind)
            if inCombat or id == 242 then return s end
            local k = (243 - id) * 3
            for _, src in ipairs(s.combatSources) do
                src.totalAmount, src.amountPerSecond = src.totalAmount / k, src.amountPerSecond / k
            end
            s.maxAmount = s.maxAmount / k
            return s
        end,
        GetCombatSessionSourceFromID = function(id, kind, guid)
            table.insert(meter.asked, "src" .. id .. "/" .. kind .. "/" .. tostring(isSecret(guid) and "secret" or guid))
            local function v(x) if inCombat then return secret() end return x end
            if isSecret(guid) or not tostring(guid):find("Ahrymx") then
                return { combatSpells = { { spellID = v(133), totalAmount = v(900), amountPerSecond = v(9),
                    creatureName = v("") } }, maxAmount = v(900), totalAmount = v(900) }
            end
            return { combatSpells = {
                { spellID = v(403), totalAmount = v(1409), amountPerSecond = v(83), creatureName = v(""), overkillAmount = 0 },
                { spellID = v(17364), totalAmount = v(1102), amountPerSecond = v(65), creatureName = v("") },
                { spellID = v(6603), totalAmount = v(873), amountPerSecond = v(51), creatureName = v("") },
                { spellID = v(3606), totalAmount = v(126), amountPerSecond = v(7), creatureName = v("Searing Totem") },
            }, maxAmount = v(1409), totalAmount = v(3510) }
        end,
        GetCombatSessionSourceFromType = function(sessionType, kind, guid)
            table.insert(meter.asked, "srctype" .. sessionType .. "/" .. kind)
            return C_DamageMeter.GetCombatSessionSourceFromID(242, kind, guid)
        end,
        GetSessionDurationSeconds = function(sessionType) return sessionType == 0 and 750 or 102 end,
        ResetAllCombatSessions = function() meter.resets = meter.resets + 1; meter.data = {} end,
    }
    function GetClassAtlas(c) return "classicon-" .. c:lower() end
    -- Blizzard's formatter, which takes a secret and gives one back
    function AbbreviateLargeNumbers(n)
        if isSecret(n) then return secret() end
        if n >= 1000 then return string.format("%.1fK", n / 1000) end
        return tostring(n)
    end
end

-- The loot history (Mainline): a boss from before the reload, with a roll
-- won; later passes add drops. An item's quality comes from C_Item, or not
-- yet (nil), as for an item the client has not cached.
local loot = { encounters = {}, drops = {}, quality = { [30001] = 4, [30002] = 4, [30003] = 3, [30004] = 2,
    [30005] = 0, [30006] = 1 } }
-- Mainline links name their quality; older ones carry its colour
local function itemLink(id, name, q)
    if not modern then return string.format("%s|Hitem:%d::|h[%s]|h|r", ITEM_QUALITY_COLORS[q].hex, id, name) end
    return string.format("|cnIQ%d:|Hitem:%d::|h[%s]|h|r", q, id, name)
end
if modern then
    loot.encounters[1] = { encounterID = 601, encounterName = "High Warlord Naj'entus", startTime = 5 }
    loot.drops[601] = { { lootListKey = 1, itemHyperlink = itemLink(30001, "Naj'entus Spine", 4),
        winner = { playerName = "Aldren-Realm", playerClass = "WARRIOR", isSelf = false, state = 0, roll = 64 },
        allPassed = false, rollInfos = {} } }
    C_LootHistory = {
        GetAllEncounterInfos = function() return loot.encounters end,
        GetInfoForEncounter = function(id)
            for _, e in ipairs(loot.encounters) do if e.encounterID == id then return e end end
        end,
        GetSortedDropsForEncounter = function(id) return loot.drops[id] end,
    }
    -- the rolls owed (START_LOOT_ROLL): id -> { info = GetLootRollItemInfo's
    -- returns, link, left (ms) }; what was rolled, in order; the game's roll
    -- frames' events, as UIParent hears them or not
    loot.rolls, loot.rolled = {}, {}
    function GetLootRollItemInfo(id)
        local r = loot.rolls[id]
        if r then return unpack(r.info, 1, 13) end
    end
    function GetLootRollItemLink(id) return loot.rolls[id] and loot.rolls[id].link end
    function GetLootRollTimeLeft(id) return loot.rolls[id] and loot.rolls[id].left or 0 end
    function RollOnLoot(id, kind) table.insert(loot.rolled, id .. ":" .. kind) end
    function GetActiveLootRollIDs()
        local ids = {}
        for id in pairs(loot.rolls) do table.insert(ids, id) end
        table.sort(ids)
        return ids
    end
    UIParent.gameRolls = { START_LOOT_ROLL = true, CANCEL_LOOT_ROLL = true }
    local register = UIParent.RegisterEvent
    function UIParent:RegisterEvent(e)
        if self.gameRolls[e] ~= nil then self.gameRolls[e] = true end
        return register(self, e)
    end
    function UIParent:UnregisterEvent(e)
        if self.gameRolls[e] ~= nil then self.gameRolls[e] = false end
    end
    -- any frame can stop hearing an event, as in WoW (our own included: the
    -- roll window must not take the roll events from itself)
    if not Region.UnregisterEvent then
        function Region:UnregisterEvent(e)
            local list = events[e] or {}
            for i = #list, 1, -1 do if list[i] == self then table.remove(list, i) end end
        end
    end
    -- the client's own loot container, a listener of its own for the roll
    -- events (retail), and a roll frame of it; who hears an event
    GroupLootContainer = new("Frame", UIParent, "GroupLootContainer")
    GroupLootContainer.rolls = { START_LOOT_ROLL = true, CANCEL_LOOT_ROLL = true }
    function GroupLootContainer:RegisterEvent(e) self.rolls[e] = true end
    function GroupLootContainer:UnregisterEvent(e) self.rolls[e] = false end
    GroupLootFrame1 = new("Frame", GroupLootContainer, "GroupLootFrame1")
    NUM_GROUP_LOOT_FRAMES = 4
    function GetFramesRegisteredForEvent(e)
        local list = {}
        for _, f in ipairs(events[e] or {}) do table.insert(list, f) end
        if UIParent.gameRolls[e] then table.insert(list, UIParent) end
        if GroupLootContainer.rolls[e] then table.insert(list, GroupLootContainer) end
        return unpack(list)
    end
    C_CurrencyInfo = { GetCurrencyInfoFromLink = function(link)
        return { iconFileID = "currency" .. link:match("currency:(%d+)") }
    end }
    C_Item = { GetItemQualityByID = function(link) return loot.quality[tonumber(link:match("item:(%d+)"))] end,
        -- the game's takes an item id or a link
        GetItemIconByID = function(link)
            return "icon" .. (type(link) == "number" and link or tostring(link):match("item:(%d+)"))
        end }
    function UnitCastingInfo(u)
        if casting and u == castUnit then return "Sinister Strike", nil, nil, secret(), secret(), false, secret() end
    end
    function UnitCastingDuration(u)
        if u == castUnit then return { GetRemainingDuration = secret } end
    end
    function UnitChannelDuration() end
end

-- The player's buffs on the modern clients: a mount and a form (timeless,
-- the form with three stacks), Arcane Intellect (timed). In combat whether
-- a buff runs out is secret, as DoesAuraHaveExpirationTime is restricted.
local buffs = {
    { id = 31, icon = "mount", timed = false },
    { id = 12, icon = "intellect", timed = true },
    { id = 17, icon = "form", timed = false, count = 3 },
}
local cancelled = {}
local function Buff(id)
    for _, b in ipairs(buffs) do
        if b.id == id then return b end
    end
end
local function AuraData(b)
    -- (the client's data always carries a duration: 0 for the timeless)
    return b and { auraInstanceID = b.id, icon = b.icon, applications = b.count or 0, name = b.name,
        expirationTime = b.expires or b.timed and 160 or 0, duration = (b.expires or b.timed) and 60 or 0 }
end
-- loss of control: none until a pass hands one over (lossOfControl)
local lossOfControl
C_LossOfControl = {
    GetActiveLossOfControlDataCount = function() return lossOfControl and 1 or 0 end,
    GetActiveLossOfControlData = function() return lossOfControl end,
}
if modern then
    C_UnitAuras = {
        GetAuraDataByIndex = function(_, i) return AuraData(buffs[i]) end,
        GetAuraDataByAuraInstanceID = function(_, id) return AuraData(Buff(id)) end,
        DoesAuraHaveExpirationTime = function(_, id)
            if inCombat then return secret() end
            return Buff(id).timed
        end,
        CancelAuraByInstanceID = function(_, id) table.insert(cancelled, id) end,
    }
end

-- Options > AddOns: MedalUI's page is a canvas (options/info.lua); a proxy
-- setting, if MedalUI ever built one again, is counted. The settings
-- themselves are MedalUI's own window (options/), reached through
-- page.settings[key], which works the window's control for that option the
-- way a click does; page.opened is the window's page while it is shown.
local page = { proxies = 0 }
Settings = {
    RegisterCanvasLayoutCategory = function(frame, name)
        page.name, page.frame = name, frame
        page.root = { name = name, GetID = function() return 7 end }
        return page.root
    end,
    RegisterVerticalLayoutCategory = function() page.proxies = page.proxies + 1 end,
    RegisterProxySetting = function() page.proxies = page.proxies + 1 end,
    RegisterAddOnCategory = function() page.registered = true end,
    OpenToCategory = function(id) page.blizzardOpened = id end,
}
Settings.AUDIO_CATEGORY_ID = 12
UISpecialFrames = {}
C_AddOns = C_AddOns or {}
C_AddOns.GetAddOnMetadata = function(_, field)
    return ({ Version = "0.1.0", Author = "ahrymx", Notes = "The console and its strips." })[field]
end
-- the game's colour picker: shown with its setup, then turned by the test
ColorPickerFrame = new("Frame", UIParent, "ColorPickerFrame")
ColorPickerFrame.shown = false
function ColorPickerFrame:SetupColorPickerAndShow(info)
    self.info, self.rgb, self.shown = info, { info.r, info.g, info.b }, true
end
function ColorPickerFrame:GetColorRGB() return unpack(self.rgb) end
local cursor
function GetCursorInfo() return cursor end
function GetCursorPosition() return 500, 400 end
-- The action slots and what can go in them (bars/skills.lua): a slot holds
-- { type, id }; the cursor holds what a pickup took. Spells known, items in
-- the bags and macros are the "skills" pass's to change.
actionSlots, known, inBags, macros = {}, { [133] = true, [116] = true, [2136] = true, [122] = true }, { [6948] = true },
    { "Heal", "Focus" }
function GetActionInfo(slot)
    local a = actionSlots[slot]
    if a then return a[1], a[1] == "macro" and 7 or a[2] end
end
function GetActionText(slot)
    local a = actionSlots[slot]
    return a and a[1] == "macro" and a[2] or nil
end
function PickupAction(slot) cursor, actionSlots[slot] = actionSlots[slot], nil end
function PlaceAction(slot)
    if type(cursor) ~= "table" then return end
    cursor, actionSlots[slot] = actionSlots[slot], cursor
end
function ClearCursor() cursor = nil end
function CursorHasItem() return cursor ~= nil end
function GetMacroIndexByName(name)
    for i, m in ipairs(macros) do if m == name then return i end end
    return 0
end
function PickupMacro(i) cursor = { "macro", macros[i] } end
C_Item = C_Item or {}
C_Item.PickupItem = function(id) if inBags[id] then cursor = { "item", id } end end
-- a page's rows in order: settings by name, [buttons], # headings
SettingsPanel = new("Frame", UIParent, "SettingsPanel")
SettingsPanel.shown = false
function HideUIPanel(f) f.shown = false end
StaticPopupDialogs = {}
SlashCmdList = {}
function ReloadUI() end
function StaticPopup_Show() end
-- the game's menus: what addons add to a tagged one (Menu.ModifyMenu), kept
-- by tag to be played on a pretend menu (harnessMenu)
HARNESS_MENUS = {}
Menu = { ModifyMenu = function(tag, fn)
    HARNESS_MENUS[tag] = HARNESS_MENUS[tag] or {}
    table.insert(HARNESS_MENUS[tag], fn)
end }
-- The entries addons add to the menu tagged tag, each "kind:text" (a
-- checkbox's "[x]" when ticked); and each checkbox's click, by its text.
function harnessMenu(tag)
    local out, clicks = {}, {}
    local root = {}
    function root:CreateDivider() table.insert(out, "divider") end
    function root:CreateTitle(text) table.insert(out, "title:" .. text) end
    function root:CreateCheckbox(text, ticked, click)
        table.insert(out, "check:" .. text .. (ticked() and "[x]" or "[ ]"))
        clicks[text] = click
    end
    for _, fn in ipairs(HARNESS_MENUS[tag] or {}) do fn(nil, root) end
    return table.concat(out, " | "), clicks
end
-- Arena is set aside (settings.lua) but the passes still play it as it
-- stands; the profiles pass closes it to see it set aside
MedalUI_ArenaOpen = true
-- "face": Forum chosen as MedalUI's font (General > Font), saved: every
-- text takes it, those made before the settings load too
MedalUIDB = args[2] == "face" and { global = { medaluiFace = "forum" } }
    or pass.profiles and args[3] == "saved" and { consoleProfile = "light",
        -- the overhead's options, per profile until 2026-11-15: the profile in
        -- use (light, now reticule) gives the shared ones; arena's are dropped
        profiles = { default = { drawer = 2, topBoss = true, overheadAlpha = 0.3, topFocus = false },
            light = { rows = 2, topBoss = false, partyRange = 30, overheadAlpha = 0.7, detachPet = true,
            bossMine = false, bossFrames = "both",
            -- the minimap's load place chosen: kept as chosen, not "auto"
            minimapStart = "console",
            partyWidgetPoint = { "TOPLEFT", "TOPLEFT", 50, -60 },
            -- the console's party, gone 2026-11-24: its options go
            partyLayout = "console", partyPets = false, editParty = { cell = { w = 170 } } } },
        -- the group frames' old names (groupKeys): each moves to its new
        -- one; a stray new name with no old one to move is not taken for
        -- the party's
        global = { lootMoney = false, bossFrames = "vertical", partyWidgetGlow = false,
            editParty = { cell = { w = 150 } } } }
    or pass.profiles and { consoleProfile = "light", rows = 3, actionBar = true, bareIcons = true,
        artColor = "ffffffff", drawer = 2, sideTab = "loot", bagsPoint = { "TOP", "TOP", 4, -8 },
        bagsColumns = 12, retired = "kept" }
    -- (the light pass tests the minimap's moves: ticked on, as a player
    -- would, since the Reticule ships with them off; the profiles pass
    -- prints that default)
    or pass.unbound and { consoleProfile = "unbound", global = {}, profiles = { unbound = { bar5On = true,
        bar2Slots = 8, bar2Rows = 2, bar3X = 40, bar3Y = -10, playerScale = 1.2,
        -- (2026-12-01) the minimap's load place, a switch no more: let go
        minimapStart = "console" } } }
    or pass.light and { consoleProfile = "light", bareIcons = true, simParty = grouped }
    or barOff and { actionBar = false } or savedRows and { rows = savedRows }
    or pass.paging and { rows = 3 }
    or savedBare and { bareIcons = true } or savedNoChat and { chat = false }
    or savedBeam and { xpCast = true, repCast = true }
    or savedSimParty and { simParty = true } or savedNoSide and { side = false }
    or savedNoBags and { bags = false } or pass.bank and args[3] == "nobank" and { bank = false }
    or savedNoCharacter and { character = false } or args.inspect and args.inspect.off and { inspect = false }
    or pass.npc and args[3] == "nonpc" and { npcWindows = false }
    or pass.mail and { mail = { Nordanaar = { alts = { "Thalassa" }, recent = { "Thalric", "Okun" } } } }
    -- an install from before the Reticule became the default: on Arena
    or { consoleProfile = "arena" }
-- a new install: nothing saved (profiles new)
if pass.profiles and args[3] == "new" then MedalUIDB = nil end
-- (2026-11-21) a dispel shows as Health colour by default: the passes that
-- test the border glow tick it, as a player would (the dispel pass prints
-- the default)
do
    local function passed(w) return args[2] == w or args[3] == w or args[4] == w end
    if MedalUIDB and (passed("dispel") or passed("editor") or passed("simparty") or passed("widgets")) then
        MedalUIDB.dispelStyle = MedalUIDB.dispelStyle or "glow"
    end
end
if modern then
    function CreateColor(r, g, b, a) return { r, g, b, a } end
    function Region:SetGradient(o, a, b) self.gradient = { o, a, b } end
    C_Texture = { GetAtlasInfo = function() return { width = 154, height = 95 } end }
end
-- the theme pass: the Class theme saved, and each paint remembered by the
-- line that laid it (the list at the end)
if pass.theme then
    MedalUIDB = MedalUIDB or { consoleProfile = "arena" }
    MedalUIDB.global = MedalUIDB.global or {}
    MedalUIDB.global.theme = themeWant or "class"
    -- the classes: a gap (Forever's) at 6; the mage blue, not the stub's pink
    local classes = { { "Warrior", "WARRIOR" }, { "Paladin", "PALADIN" }, { "Mage", "MAGE" }, { "Druid", "DRUID" },
        { "Hunter", "HUNTER" }, nil, { "Death Knight", "DEATHKNIGHT" } }
    function GetNumClasses() return 7 end
    function GetClassInfo(i)
        local c = classes[i]
        if c then return c[1], c[2], i end
    end
    rawset(RAID_CLASS_COLORS, "MAGE", { r = 0.25, g = 0.78, b = 0.92 })
    function Region:GetVertexColor()
        local v = self.vertex or {}
        return v[1] or 1, v[2] or 1, v[3] or 1, v[4] or 1
    end
    function Region:IsDesaturated() return self.desaturated == true end
    local function Painted(name, field)
        local was = Region[name]
        Region[name] = function(self, ...)
            -- the first caller past the harness's hooks and the theme's
            local level, at = 2, debug.getinfo(2, "Sl")
            while at and (at.short_src:match("harness") or at.short_src:match("theme%.lua")) do
                level = level + 1
                at = debug.getinfo(level, "Sl")
            end
            at = at or { short_src = "?", currentline = 0 }
            self.paintedAt = self.paintedAt or {}
            self.paintedAt[field] = at.short_src:gsub("^.*AddOns/MedalUI/", "") .. ":" .. at.currentline
            return was(self, ...)
        end
    end
    Painted("SetColorTexture", "color")
    Painted("SetVertexColor", "vertex")
    Painted("SetTextColor", "textColor")
    Painted("SetText", "text")
    if Region.SetGradient then Painted("SetGradient", "gradient") end
end

-- ------------------------------------------------------------ the bags
-- A backpack of 16, bag 1 of 12, no bag in slot 2, bags 3 and 4 of 10, and
-- a reagent bag of 8; items of each group. Only for the bags pass, and only
-- on an Edit Mode client: elsewhere there are no combined bags.
local bagWorld
-- a Classic-era client has C_Container, but not the combined bags
if pass.bags and not modern then
    C_Container = { GetContainerNumSlots = function() return 16 end, GetContainerNumFreeSlots = function() return 16 end,
        GetContainerItemInfo = function() end }
end
if (pass.bags or pass.bank) and modern then
    bagWorld = { sizes = { [0] = 16, [1] = 12, [2] = 0, [3] = 10, [4] = 10, [5] = 8 }, items = {},
        new = {}, removed = {}, sorted = 0, search = nil, reads = 0 }
    Enum.BagIndex = { Backpack = 0, ReagentBag = 5 }
    NUM_BAG_SLOTS, NUM_CONTAINER_FRAMES = 4, 13
    -- itemID -> name, class, quality, item level
    local ITEMS = {
        [101] = { "Glaive of the Fallen", 2, 4, 489 }, [102] = { "Felforged Breastplate", 4, 3, 476 },
        [103] = { "Healing Potion", 0, 1 }, [104] = { "Sealed Orders", 15, 1 }, [111] = { "Ashtongue Cowl Fragment", 12, 1 },
        [105] = { "Fel Iron Ore", 7, 1 }, [106] = { "Broken Fang", 15, 0 }, [107] = { "Hearthstone", 15, 1 },
        [108] = { "Netherweave Cloth", 7, 1 }, [109] = { "Mana Potion", 0, 1 }, [110] = { "Draenic Dust", 7, 2 },
    }
    bagWorld.ITEMS = ITEMS
    local function put(bag, slot, id, count, extra)
        local it = ITEMS[id]
        local info = { iconFileID = 9000 + id, stackCount = count or 1, isLocked = false, quality = it[3],
            itemID = id, itemName = it[1], hyperlink = "item:" .. id, isFiltered = false, hasNoValue = it[3] == 0 }
        for k, v in pairs(extra or {}) do info[k] = v end
        bagWorld.items[bag .. ":" .. slot] = info
    end
    bagWorld.put = put
    put(0, 1, 107); put(0, 2, 103, 12); put(0, 3, 101); put(0, 5, 104); put(0, 6, 106, 3)
    put(0, 9, 102, 1, { isLocked = true }); put(1, 1, 109, 4); put(3, 2, 105, 20); put(4, 10, 108, 7)
    put(5, 1, 110, 40); put(5, 2, 105, 5); put(4, 1, 111)
    bagWorld.new["0:3"] = true                 -- the glaive was just looted
    C_Container = {
        GetContainerNumSlots = function(bag) return bagWorld.sizes[bag] or 0 end,
        GetContainerNumFreeSlots = function(bag)
            local n = 0
            for slot = 1, bagWorld.sizes[bag] or 0 do
                if not bagWorld.items[bag .. ":" .. slot] then n = n + 1 end
            end
            return n
        end,
        GetContainerItemInfo = function(bag, slot)
            bagWorld.reads = bagWorld.reads + 1
            return bagWorld.items[bag .. ":" .. slot]
        end,
        -- the equipped bags' names; the backpack and the reagent bag left to
        -- the window's own
        GetBagName = function(bag)
            return ({ [1] = "Netherweave Bag", [3] = "Mooncloth Bag", [4] = "Frostweave Bag" })[bag]
        end,
        GetContainerItemQuestInfo = function(bag, slot)
            local info = bagWorld.items[bag .. ":" .. slot]
            return { isQuestItem = info ~= nil and info.itemID == 104, questID = 9, isActive = false }
        end,
        -- the client's search: an item whose name lacks the text is filtered
        SetItemSearch = function(text)
            bagWorld.search = text
            for _, info in pairs(bagWorld.items) do
                info.isFiltered = text ~= "" and not info.itemName:lower():find(text:lower(), 1, true)
            end
        end,
        SortBags = function() bagWorld.sorted = bagWorld.sorted + 1 end,
        GetContainerItemLink = function(bag, slot)
            local info = bagWorld.items[bag .. ":" .. slot]
            return info and info.hyperlink
        end,
        PickupContainerItem = function(bag, slot) table.insert(bagWorld.picked, bag .. ":" .. slot) end,
    }
    bagWorld.picked = {}
    -- the key ring's own scripts (KeyRingMixin): its name in the tooltip, and
    -- a click that toggles Blizzard's ring bag
    bagWorld.ringToggles = 0
    KeyRingButton.scripts.OnEnter = function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine("Key Ring")
    end
    KeyRingButton.scripts.OnClick = function() bagWorld.ringToggles = bagWorld.ringToggles + 1 end
    IsModifiedClick = IsModifiedClick or function() return false end
    function GameTooltip:SetBagItem(bag, slot) self.item = "bag" .. bag .. ":" .. slot end
    -- the item tooltips' post-calls (inventory/locks.lua's "Locked")
    bagWorld.posts = {}
    Enum.TooltipDataType = { Item = 0 }
    TooltipDataProcessor = {
        AddTooltipPostCall = function(kind, fn) table.insert(bagWorld.posts, { kind = kind, fn = fn }) end,
    }
    C_NewItems = {
        IsNewItem = function(bag, slot) return bagWorld.new[bag .. ":" .. slot] == true end,
        RemoveNewItem = function(bag, slot)
            bagWorld.new[bag .. ":" .. slot] = nil
            table.insert(bagWorld.removed, bag .. ":" .. slot)
        end,
    }
    C_Item = C_Item or {}
    C_Item.GetItemInfoInstant = function(id)
        local it = ITEMS[id]
        if it then return id, "type", "subtype", "", 9000 + id, it[2] end
    end
    C_Item.GetCurrentItemLevel = function(loc)
        local info = bagWorld.items[loc.bag .. ":" .. loc.slot]
        return info and ITEMS[info.itemID][4]
    end
    ItemLocation = { CreateFromBagAndSlot = function(_, bag, slot) return { bag = bag, slot = slot } end }
    function GetMoney() return 1234567 end
    function GetMoneyString(c) return string.format("%dg %ds %dc", math.floor(c / 10000), math.floor(c / 100) % 100, c % 100) end
    -- Blizzard's slot functions and the template's mixin, recording what they were told
    function ClearItemButtonOverlay(b) b.overlayCleared = true end
    function SetItemButtonQuality(b, q) b.quality = q end
    function SetItemButtonCount(b, n) b.count = n end
    function SetItemButtonDesaturated(b, d) b.desat = d end
    function Region:SetID(id) self.idOf = id end
    function Region:GetID() return self.idOf end
    local plain = CreateFrame
    function CreateFrame(kind, name, parent, template)
        local f = plain(kind, name, parent, template)
        f.template = template
        if template == "ContainerFrameItemButtonTemplate" then
            function f:SetHasItem(t) self.hasItem = t end
            function f:SetItemButtonTexture(t) self.icon = t end
            function f:UpdateNewItem() self.newGlow = C_NewItems.IsNewItem(self:GetParent():GetID(), self:GetID()) end
            function f:UpdateQuestItem(q) self.quest = q end
            function f:UpdateJunkItem(q, noValue) self.junk = q == 0 and noValue end
            function f:SetMatchesSearch(m) self.matches = m end
            function f:UpdateCooldown() end
            function f:SetReadable() end
            function f:UpdateItemContextMatching() end
            function f:CheckUpdateTooltip() end
        end
        return f
    end
    -- Blizzard's bag frames: the combined bags, and one frame per bag
    ContainerFrameCombinedBags = new("Frame", UIParent, "ContainerFrameCombinedBags")
    ContainerFrameCombinedBags.shown = false
    for i = 1, NUM_CONTAINER_FRAMES do
        local f = new("Frame", UIParent, "ContainerFrame" .. i)
        f.shown = false
    end
    function OpenAllBags() ContainerFrameCombinedBags:Show() end
    function CloseAllBags()
        ContainerFrameCombinedBags:Hide()
        for i = 1, NUM_CONTAINER_FRAMES do _G["ContainerFrame" .. i]:Hide() end
    end
    function ToggleAllBags()
        if ContainerFrameCombinedBags:IsShown() then CloseAllBags() else OpenAllBags() end
    end
end

-- ------------------------------------------------------------ the character
-- Blizzard's character window and its pages (Forever's six, or retail's
-- three), its gear slot buttons, a shaman's gear and stats on Forever and a
-- rogue's on retail. Only for the character pass.
local charWorld
if pass.character or pass.quest or pass.npc or pass.bank or args.inspect then
    charWorld = { toggles = {} }
    function Region:SetUnit(u) self.unit, self.unitSets = u, (self.unitSets or 0) + 1 end
    function Region:SetFacing(f) self.facing = f end
    function Region:GetFacing() return self.facing end
    local subs = characterRetail and { "PaperDollFrame", "ReputationFrame", "TokenFrame" }
        or { "PaperDollFrame", "ReputationFrame", "TokenFrame", "PVPRankFrame", "SkillsFrame", "StatisticsFrame" }
    charWorld.subs = subs
    CharacterFrame = new("Frame", UIParent, "CharacterFrame")
    CharacterFrame.shown = false
    for _, n in ipairs(subs) do
        local f = new("Frame", CharacterFrame, n)
        f.shown = n == "PaperDollFrame"
    end
    function CharacterFrame:ShowSubFrame(name)
        for _, n in ipairs(subs) do
            if n ~= name then _G[n]:Hide() end
        end
        _G[name]:Show()
    end
    function ShowUIPanel(f) f:Show() end
    function HideUIPanel(f) f:Hide() end
    -- Blizzard's own, as CharacterFrame.lua has it
    function ToggleCharacter(tab, onlyShow)
        table.insert(charWorld.toggles, tab)
        local sub = _G[tab]
        if CharacterFrame:IsShown() then
            if sub:IsShown() then
                if not onlyShow then HideUIPanel(CharacterFrame) end
            else
                CharacterFrame:ShowSubFrame(tab)
            end
        else
            CharacterFrame:ShowSubFrame(tab)
            ShowUIPanel(CharacterFrame)
        end
    end
    -- the slots by name, their inventory ids, and what is in them:
    -- { quality, item level }
    local SLOTS = { Head = 1, Neck = 2, Shoulder = 3, Shirt = 4, Chest = 5, Waist = 6, Legs = 7, Feet = 8,
        Wrist = 9, Hands = 10, Finger0 = 11, Finger1 = 12, Trinket0 = 13, Trinket1 = 14, Back = 15,
        MainHand = 16, SecondaryHand = 17, Ranged = 18, Tabard = 19, Ammo = 0 }
    charWorld.gear = characterRetail
        and { [1] = { 4, 321 }, [3] = { 4, 321 }, [5] = { 4, 331 }, [16] = { 4, 334 }, [17] = { 4, 321 },
            [4] = { 1, 1 }, [11] = { 3, 315 } }
        or { [1] = { 2, 14 }, [5] = { 1, 10 }, [7] = { 2, 16 }, [16] = { 3, 18 }, [17] = { 2, 15 },
            [4] = { 1, 1 }, [19] = { 1, 1 } }
    local PARENT = new("Frame", PaperDollFrame, "PaperDollItemsFrame")
    -- the equipment flyout's settings, which the slot hover reads off its parent
    PARENT.flyoutSettings = { parent = PaperDollFrame, anchorX = 0, anchorY = -3, hasPopouts = true }
    for slotName, id in pairs(SLOTS) do
        local forever = slotName == "Ranged" or slotName == "Ammo"
        if not (characterRetail and forever) then
            local name = "Character" .. slotName .. "Slot"
            local b = new("Button", PARENT, name)
            b:SetID(id)
            b.icon = new("Texture", b, name .. "IconTexture")
            b.normal = new("Texture", b)
            b.IconBorder = new("Texture", b)
            function b:GetNormalTexture() return self.normal end
            -- a shaman uses no ammo: Blizzard hides the slot at load
            if slotName == "Ammo" then b.shown = false end
        end
    end
    function GetInventoryItemLink(_, slot)
        if charWorld.gear[slot] then return "|Hitem:" .. slot .. "|h" end
    end
    function GetInventoryItemQuality(_, slot) return charWorld.gear[slot] and charWorld.gear[slot][1] end
    ItemLocation = ItemLocation or {}
    function ItemLocation.CreateFromEquipmentSlot(_, slot)
        return { equip = slot, IsValid = function() return true end }
    end
    C_Item = C_Item or {}
    function C_Item.GetCurrentItemLevel(loc) return charWorld.gear[loc.equip][2] end
    -- Blizzard_InspectUI, loaded by the first InspectUnit: its frame (a
    -- panel, closed by the target changing), its paperdoll page and its slot
    -- buttons (no ammo; no ranged on retail), and the target's gear:
    -- { quality, item level }, a two-hander and nothing in the off hand
    if args.inspect then
        charWorld.inspectGear = args.inspect.retail
            and { [1] = { 4, 600 }, [5] = { 4, 610 }, [16] = { 4, 620 }, [4] = { 1, 1 }, [11] = { 3, 590 } }
            or { [1] = { 3, 58 }, [5] = { 4, 63 }, [16] = { 4, 66 }, [4] = { 1, 1 }, [11] = { 2, 55 } }
        charWorld.inspectLoads = 0
        local playerLink, playerQuality = GetInventoryItemLink, GetInventoryItemQuality
        local function gear(unit, slot)
            if unit ~= "player" then return charWorld.inspectGear[slot] end
        end
        function GetInventoryItemLink(unit, slot)
            if unit == "player" then return playerLink(unit, slot) end
            if gear(unit, slot) then return "|Hitem:9" .. slot .. "|h" end
        end
        function GetInventoryItemQuality(unit, slot)
            if unit == "player" then return playerQuality(unit, slot) end
            return gear(unit, slot) and gear(unit, slot)[1]
        end
        function GetDetailedItemLevelInfo(link)
            local slot = tonumber(link:match("item:9(%d+)"))
            local g = slot and charWorld.inspectGear[slot]
            return g and g[2]
        end
        local itemInfo = GetItemInfo
        function GetItemInfo(link)
            if type(link) == "string" and link:match("item:916|") then
                return "Greatsword", link, 4, 66, 60, "Weapon", "Two-Handed Swords", 1, "INVTYPE_2HWEAPON"
            end
            if itemInfo then return itemInfo(link) end
        end
        function GetGuildInfo(u) if u == "target" then return "Silver Hand", "Officer", 1 end end
        -- today's kills and honour, yesterday's, lifetime kills, -, honour level
        function GetInspectHonorData() return 2, 40, 5, 90, 1234, 0, 15 end
        function UnitRace() return "Night Elf" end
        function GetRealmName() return "Pyrewood" end
        if args.inspect.retail then
            C_PaperDollInfo = { GetInspectItemLevel = function(u) return u == "target" and 611.6 or 0 end }
            function GetInspectSpecialization() return 102 end
            function GetSpecializationInfoByID(id) if id == 102 then return 102, "Balance" end end
            function UnitHonorLevel() return 42 end
        else
            function GetNumTalentTabs() return 3 end
            -- Classic Era's: name, icon, points
            function GetTalentTabInfo(i, inspect)
                if inspect then return ({ "Balance", "Feral", "Restoration" })[i], "x", ({ 31, 20, 0 })[i] end
            end
            function UnitPVPRank(u) return u == "target" and 11 or 0 end
            function GetPVPRankInfo(rank) if rank >= 5 then return "Knight", rank - 4 end end
        end
        local SLOTS_INSPECT = {}
        for slotName, id in pairs(SLOTS) do
            if slotName ~= "Ammo" and not (args.inspect.retail and slotName == "Ranged") then SLOTS_INSPECT[slotName] = id end
        end
        function charWorld.LoadInspect()
            charWorld.inspectLoads = charWorld.inspectLoads + 1
            InspectFrame = new("Frame", UIParent, "InspectFrame")
            InspectFrame.shown = false
            local doll = new("Frame", InspectFrame, "InspectPaperDollFrame")
            doll.shown = true
            for slotName, id in pairs(SLOTS_INSPECT) do
                local name = "Inspect" .. slotName .. "Slot"
                local b = new("Button", doll, name)
                b:SetID(id)
                b.icon = new("Texture", b, name .. "IconTexture")
                b.normal = new("Texture", b)
                b.IconBorder = new("Texture", b)
                function b:GetNormalTexture() return self.normal end
            end
            for _, h in ipairs(events.ADDON_LOADED or {}) do h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_InspectUI") end
        end
        -- Blizzard's: load, set the unit, show the panel
        function InspectUnit(unit)
            if not InspectFrame then charWorld.LoadInspect() end
            InspectFrame.unit = unit
            ShowUIPanel(InspectFrame)
        end
    end
    function UnitPVPName(u)
        if args.inspect and u == "target" then return "Knight Lirael" end
        return characterRetail and "Vasheron, Famed Slayer" or "Ahry MedalUI"
    end
    function GetAverageItemLevel()
        if characterRetail then return 322.4, 322.0 end
        return 15.8, 15.1
    end
    function UnitStat(_, i)
        local v = characterRetail and ({ 900, 2505, 38553, 700, 0 })[i] or ({ 32, 20, 40, 29, 31 })[i]
        return v, v
    end
    function UnitArmor() return 300, characterRetail and 1086 or 334 end
    function GetCritChance() return characterRetail and 39 or 5.2 end
    function GetRangedCritChance() return 4 end
    function GetSpellCritChance(school) return school == 4 and 6.5 or 2 end
    function GetDodgeChance() return characterRetail and 15 or 4.5 end
    function GetParryChance() return characterRetail and 3 or 5 end
    function GetCombatRatingBonus(cr) return cr == 29 and 10 or 0 end
    function UnitSpellHaste() return characterRetail and 25 or 2.5 end
    if characterRetail then
        CR_VERSATILITY_DAMAGE_DONE = 29
        function GetHaste() return 25 end
        function GetMasteryEffect() return 14 end
        function GetVersatilityBonus() return 2 end
        function GetLifesteal() return 9 end
        function GetAvoidance() return 2 end
        function GetUnitSpeed() return 0, 8.05 end
        function GetSpecialization() return 2 end
        function GetSpecializationInfo(i) return i, "Outlaw" end
    else
        CR_HIT_MELEE, CR_HIT_SPELL = 6, 8
        function GetHitModifier() return 1 end
        function GetSpellHitModifier() return 3 end
        function GetMeleeHaste() return 0 end
        function GetRangedHaste() return 0 end
        function UnitAttackPower() return 60, 8, 0 end
        function GetSpellBonusDamage(school) return school == 4 and 12 or 5 end
        function GetSpellBonusHealing() return 20 end
        function UnitDefenseSkill() return 60, 0 end
        function GetBlockChance() return 5 end
        function UnitResistance(_, class) return 0, 0, class * 2, 0 end
    end
    function UnitSex() return 2 end
    function UnitFactionGroup() return "Alliance" end
    function GetText(key) return _G[key] end
    FACTION_STANDING_LABEL4, FACTION_STANDING_LABEL5, FACTION_STANDING_LABEL8 = "Neutral", "Friendly", "Exalted"
    charWorld.calls = {}
    local function called(s) table.insert(charWorld.calls, s) end
    charWorld.called = called
    -- a list whose headings fold: the rows the game hands out are the ones
    -- not under a folded heading (a top heading folds to the next top one)
    local function visible(all)
        local out, hidden = {}, false
        for _, e in ipairs(all) do
            if e.isHeader and not e.isChild then
                hidden = false
                table.insert(out, e)
                hidden = e.isCollapsed
            elseif not hidden then
                table.insert(out, e)
            end
        end
        return out
    end
    charWorld.visible = visible
    -- reputations: Darnassus friendly, Ironforge friendly, Stormwind exalted,
    -- the Argent Dawn neutral
    local factions = {
        { name = "Alliance", isHeader = true, factionID = 1 },
        { name = "Darnassus", factionID = 69, reaction = 5, currentStanding = 3100, currentReactionThreshold = 3000,
            nextReactionThreshold = 9000, description = "The Alliance capital of the night elves.",
            canToggleAtWar = false, canSetInactive = true },
        { name = "Ironforge", factionID = 47, reaction = 5, currentStanding = 6000, currentReactionThreshold = 3000,
            nextReactionThreshold = 9000, canSetInactive = true },
        { name = "Stormwind", factionID = 72, reaction = 8, currentStanding = 42000, currentReactionThreshold = 42000,
            nextReactionThreshold = 43000, canSetInactive = true },
        { name = "Other", isHeader = true, factionID = 2 },
        { name = "Argent Dawn", factionID = 529, reaction = 4, currentStanding = 500, currentReactionThreshold = 0,
            nextReactionThreshold = 3000, canToggleAtWar = true, canSetInactive = true },
        { name = "Inactive", isHeader = true, factionID = 3 },
    }
    charWorld.factions = factions
    local function shown() return visible(factions) end
    C_Reputation = {
        GetNumFactions = function() return #shown() end,
        GetFactionDataByIndex = function(i) return shown()[i] end,
        ExpandFactionHeader = function(i) shown()[i].isCollapsed = false; called("rep expand " .. i) end,
        CollapseFactionHeader = function(i) shown()[i].isCollapsed = true; called("rep collapse " .. i) end,
        ToggleFactionAtWar = function(i)
            local f = shown()[i]
            f.atWarWith = not f.atWarWith
            called("rep war " .. f.name)
        end,
        IsFactionActive = function(i) return not shown()[i].inactive end,
        -- inactive: moved under the Inactive heading, at the end
        SetFactionActive = function(i, on)
            local f = shown()[i]
            called("rep active " .. f.name .. " " .. tostring(on))
            f.inactive = not on
            for k, e in ipairs(factions) do
                if e == f then table.remove(factions, k) break end
            end
            if on then table.insert(factions, 2, f) else table.insert(factions, f) end
        end,
        SetWatchedFactionByIndex = function(i)
            for _, e in ipairs(factions) do e.isWatched = nil end
            if i > 0 then shown()[i].isWatched = true end
            called("rep watch " .. i)
        end,
    }
    -- currencies: honor (capped), arena points (weekly)
    local currencies = {
        { name = "Player vs. Player", isHeader = true, isHeaderExpanded = true },
        { name = "Honor Points", currencyID = 1901, quantity = 1250, iconFileID = 101, maxQuantity = 75000 },
        { name = "Arena Points", currencyID = 1900, quantity = 0, iconFileID = 102, canEarnPerWeek = true,
            maxWeeklyQuantity = 1500, quantityEarnedThisWeek = 300 },
    }
    charWorld.currencies = currencies
    local function curShown()
        local out, hidden = {}, false
        for _, c in ipairs(currencies) do
            if c.isHeader then
                hidden = not c.isHeaderExpanded
                table.insert(out, c)
            elseif not hidden then
                table.insert(out, c)
            end
        end
        return out
    end
    C_CurrencyInfo = {
        GetCurrencyListSize = function() return #curShown() end,
        GetCurrencyListInfo = function(i) return curShown()[i] end,
        ExpandCurrencyList = function(i, on) curShown()[i].isHeaderExpanded = on; called("cur expand " .. i .. " "
            .. tostring(on)) end,
        GetCurrencyDescription = function(id) return "Currency " .. id .. "." end,
        SetCurrencyBackpack = function(i, on) curShown()[i].isShowInBackpack = on; called("cur backpack " .. i
            .. " " .. tostring(on)) end,
        SetCurrencyUnused = function(i, on) curShown()[i].isTypeUnused = on; called("cur unused " .. i .. " "
            .. tostring(on)) end,
        GetCurrencyListLink = function(i) return "[currency " .. i .. "]" end,
    }
    function ChatEdit_InsertLink(link) called("link " .. link) end
    charWorld.modified = false
    function IsModifiedClick(action) return action == "CHATLINK" and charWorld.modified end
    if not characterRetail then
        -- skills: the class's own heading and a parented line are left out;
        -- defense takes its bonus from UnitDefenseSkill
        local skills = {
            { name = "Weapon Skills", isHeader = true, skillLineCategoryID = 6 },
            { name = "Defense", skillID = 95, rank = 53, maxRank = 60, modifier = 0, skillLineCategoryID = 6 },
            { name = "Maces", skillID = 54, rank = 52, maxRank = 60, modifier = 0, skillLineCategoryID = 6 },
            { name = "Class Skills", isHeader = true, skillLineCategoryID = 7 },
            { name = "Enhancement", skillID = 373, rank = 1, maxRank = 1, skillLineCategoryID = 7 },
            { name = "Professions", isHeader = true, skillLineCategoryID = 11 },
            { name = "Herbalism", skillID = 182, rank = 45, maxRank = 75, modifier = 0, skillLineCategoryID = 11,
                description = "Higher herbalism skill allows you to harvest more difficult herbs." },
            { name = "Apprentice Herbalism", skillID = 9182, rank = 1, maxRank = 1, parentSkillLineID = 182,
                skillLineCategoryID = 11 },
            { name = "Mining", skillID = 186, rank = 140, maxRank = 150, modifier = 0, skillLineCategoryID = 11 },
        }
        charWorld.skills = skills
        local function skShown()
            local out, hidden = {}, false
            for _, e in ipairs(skills) do
                if e.isHeader then
                    hidden = e.isCollapsed
                    table.insert(out, e)
                elseif not hidden then
                    table.insert(out, e)
                end
            end
            return out
        end
        C_SkillInfo = {
            GetNumSkillLines = function() return #skShown() end,
            GetSkillLineInfo = function(i)
                local e = skShown()[i]
                return e and setmetatable({}, { __index = e })
            end,
            ExpandSkillHeader = function(i) skShown()[i].isCollapsed = false; called("skill expand " .. i) end,
            CollapseSkillHeader = function(i) skShown()[i].isCollapsed = true; called("skill collapse " .. i) end,
        }
        function UnitDefenseSkill() return 60, 5 end
        -- the PvP rank: rank 2, 300 of 750 points; the cap 5 ranks this week, 4 the last
        C_MajorFactions = {
            GetMajorFactionProgressionInfo = function(id)
                if id ~= 2800 then return end
                return { renownLevel = 2, renownReputationEarned = 300, renownLevelThreshold = 750, maxLevel = 14,
                    currentWeekProgressiveMaxLevel = 5, previousWeekProgressiveMaxLevel = 4 }
            end,
            GetTotalReputationForRenownLevel = function(_, level) return level * 750 end,
            GetRenownRewardsForLevel = function(_, r)
                if r == 3 then return { { icon = 123, description = "Faction Tabard" } } end
                if r == 10 then return { { icon = 456, description = "Battle Standard" } } end
                return {}
            end,
        }
        -- kills: 12 today (1 dishonorable), 40 yesterday, 1234 lifetime, the
        -- highest rank ever 4 (the enum's Rank_1 is 5); the season ends in 41
        -- days and 6 hours
        charWorld.pvp = { session = { 12, 1 }, yesterday = { 40, 0 }, life = { 1234, 8 }, ends = 41 * 86400 + 6 * 3600 + 120 }
        function GetPVPSessionStats() return unpack(charWorld.pvp.session) end
        function GetPVPYesterdayStats() return unpack(charWorld.pvp.yesterday) end
        function GetPVPLifetimeStats() return unpack(charWorld.pvp.life) end
        C_SeasonInfo = { GetTimeUntilCurrentPVPSeasonEnd = function() return charWorld.pvp.ends end }
        PVP_RANK_REWARDS_VENDOR_ALLIANCE = "Sold by the Alliance quartermasters."
        PVP_RANK_REWARDS_VENDOR_HORDE = "Sold by the Horde quartermasters."
        PVP_RANK_6_1 = "Corporal"
        Enum = Enum or {}   -- (2026-12-07) not made yet on this pass
        Enum.PvPRanks = { Rank_1 = 5 }
        function GetCurrentArenaSeason() return 1 end
        -- statistics: Character (two, one nought), Kills (one skipped) and
        -- its child Creatures
        local CATS = { [130] = { "Character", -1 }, [131] = { "Kills", -1 }, [132] = { "Creatures", 131 } }
        local STATS = { [130] = { { "309", false, 1001 }, { "0", false, 1002 } },
            [131] = { { "--", false, 1003 }, { "5", true, 1004 } }, [132] = { { "308", false, 1005 } } }
        local STAT_NAMES = { [1001] = "Total kills", [1002] = "Total deaths", [1003] = "Total honorable kills",
            [1004] = "Hidden", [1005] = "Creatures killed" }
        function GetStatisticsCategoryList() return { 130, 131, 132 } end
        function GetCategoryInfo(id) return CATS[id][1], CATS[id][2] end
        function GetCategoryNumAchievements(id) return #STATS[id] end
        function GetStatistic(id, i) return unpack(STATS[id][i]) end
        function GetAchievementInfo(id) return id, STAT_NAMES[id] end
    end
    -- titles: four of five known, one of those not a player's; the
    -- explorer's worn. Blizzard's names come with a space at an end.
    local TITLES = { { "Private ", true }, { " the Explorer", true }, { "Corporal ", true }, { "Unknown ", true },
        { "Guild Master", false } }
    local KNOWN = { true, true, true, false, true }
    charWorld.title = 2
    function GetNumTitles() return #TITLES end
    function IsTitleKnown(i) return KNOWN[i] or false end
    function GetTitleName(i) return TITLES[i][1], TITLES[i][2] end
    function GetCurrentTitle() return charWorld.title end
    function SetCurrentTitle(i) charWorld.title = i; called("title " .. i) end
    PLAYER_TITLE_NONE = "No Title"
    -- equipment sets: one worn (its shirt ignored), one with two items lost;
    -- room for three
    local sets = { { id = 0, name = "Tanking", icon = 111, worn = true, lost = 0, ignored = { [4] = true } },
        { id = 1, name = "Healing", icon = 222, worn = false, lost = 2, ignored = { [4] = false, [19] = true } } }
    charWorld.sets = sets
    local function setBy(id)
        for i, e in ipairs(sets) do
            if e.id == id then return e, i end
        end
    end
    local ignoring = {}
    local function ignored()
        local out = {}
        for slot in pairs(ignoring) do table.insert(out, slot) end
        table.sort(out)
        return table.concat(out, ",")
    end
    C_EquipmentSet = {
        GetEquipmentSetIDs = function()
            local ids = {}
            for _, e in ipairs(sets) do table.insert(ids, e.id) end
            return ids
        end,
        GetEquipmentSetInfo = function(id)
            local e = setBy(id)
            if e then return e.name, e.icon, e.id, e.worn, 5, 5, 0, e.lost, 0 end
        end,
        GetNumEquipmentSets = function() return #sets end,
        GetEquipmentSetID = function(name)
            for _, e in ipairs(sets) do
                if e.name == name then return e.id end
            end
        end,
        GetIgnoredSlots = function(id) return setBy(id).ignored end,
        ClearIgnoredSlotsForSave = function() ignoring = {} end,
        IgnoreSlotForSave = function(slot) ignoring[slot] = true end,
        SaveEquipmentSet = function(id) called("set save " .. id .. " ignoring " .. ignored()) end,
        CreateEquipmentSet = function(name, icon)
            table.insert(sets, { id = 7, name = name, icon = icon, worn = true, lost = 0, ignored = {} })
            called("set new " .. name .. " icon " .. tostring(icon) .. " ignoring " .. ignored())
        end,
        DeleteEquipmentSet = function(id)
            table.remove(sets, select(2, setBy(id)))
            called("set remove " .. id)
        end,
    }
    function EquipmentManager_EquipSet(id)
        for _, e in ipairs(sets) do e.worn = e.id == id end
        called("set equip " .. id)
    end
    function GetInventoryItemTexture(_, slot) if slot == 1 then return 999 end end
    -- the professions' micro button (the harness's world has the rest)
    ProfessionMicroButton = new("Button", MainMenuBar, "ProfessionMicroButton")
    MAX_EQUIPMENT_SETS_PER_PLAYER = 3
    -- a dialog shown is noted; the test answers it
    charWorld.popups = {}
    function StaticPopup_Show(which, a, _, data)
        table.insert(charWorld.popups, which .. ":" .. tostring(a))
        charWorld.popup = { which = which, data = data }
        return {}
    end
end

-- ------------------------------------------------------------- the bank
-- Forever's bank: the bank (container 6, 98 slots: taller than the window) and one bag slot bought
-- of three (container 7, a bag of 12: an item in Characterbanktab's slot 2); the warband's
-- (containers 12 and 13) seen only once bankWorld.account is set.
if pass.bank and modern then
    bankWorld = { calls = {}, account = false, worn = { ["-2:2"] = 4242 }, active = 0 }
    local B = bankWorld
    local function called(s) table.insert(B.calls, s) end
    Enum.BankType = { Character = 0, Account = 2 }
    Enum.BagIndex.Characterbanktab, Enum.BagIndex.Accountbanktab = -2, -3
    B.tabs = { [0] = { { ID = 6, name = "" }, { ID = 7, name = "" } },
        [2] = { { ID = 12, name = "Warband" }, { ID = 13, name = "" } } }
    B.max = { [0] = 4, [2] = 3 }
    B.next = { [0] = 6 + 2, [2] = 14 }                 -- the next container each buys
    bagWorld.sizes[6], bagWorld.sizes[7], bagWorld.sizes[12], bagWorld.sizes[13] = 98, 12, 20, 20
    bagWorld.put(6, 1, 105, 20); bagWorld.put(6, 2, 108, 7); bagWorld.put(6, 4, 103, 5)
    bagWorld.put(7, 1, 109, 2); bagWorld.put(12, 1, 110, 9)
    C_Container.SortBankBags = function() called("SortBankBags") end
    C_Container.PickupContainerItem = function(bag, slot) called("PickupContainerItem " .. bag .. " " .. slot) end
    C_Item.DoesItemExist = function(at) return B.worn[at.bag .. ":" .. at.slot] ~= nil end
    C_Item.GetItemIcon = function(at) return B.worn[at.bag .. ":" .. at.slot] end
    C_Bank = {
        FetchPurchasedBankTabData = function(kind) return B.tabs[kind] end,
        FetchMaxNumBankTabs = function(kind) return B.max[kind] end,
        ShouldUsePlayerBagsInBank = function() return true end,
        FetchNextPurchasableBankTabData = function(kind)
            if #B.tabs[kind] < B.max[kind] then
                return { tabCost = 100000 * #B.tabs[kind], canAfford = B.poor ~= true }
            end
        end,
        PurchaseBankTab = function(kind)
            called("PurchaseBankTab " .. kind)
            table.insert(B.tabs[kind], { ID = B.next[kind], name = "" })
            bagWorld.sizes[B.next[kind]] = 0               -- bought, and empty: no bag in it
            B.next[kind] = B.next[kind] + 1
        end,
        CanViewBank = function(kind) return kind == 0 or B.account end,
        DoesBankTypeSupportAutoDeposit = function(kind) return kind == 2 end,
        AutoDepositItemsIntoBank = function(kind) called("AutoDeposit " .. kind) end,
        CloseBankFrame = function() called("CloseBankFrame"); BankFrame:Hide() end,
    }
    BankFrame = new("Frame", UIParent, "BankFrame")
    BankFrame.shown = false
    function GameTooltip:SetBagItem(bag, slot) self.item = "bag" .. bag .. ":" .. slot end
    -- Blizzard's panel, its bank tab, and its Purchase: a click is its popup,
    -- whose Yes the test gives
    BankFrame.BankPanel = new("Frame", BankFrame, "BankPanel")
    function BankFrame.BankPanel:GetActiveBankType() return B.active end
    local purchase = new("Button", BankFrame.BankPanel, "BankFramePurchaseButton")
    BankFrame.BankPanel.PurchaseButton = purchase
    purchase.scripts.OnClick = function() called("popup CONFIRM_BUY_BANK_TAB " .. B.active) end
    -- the next frame's timers, run by the pass's frame()
    B.timers = {}
    C_Timer = C_Timer or {}
    C_Timer.After = function(_, fn) table.insert(B.timers, fn) end
end

-- ------------------------------------------------------------ the quest log
-- Three zones of quests, Black Temple (the zone you are in) last in the log:
-- six tracked and shown, one tracked but hidden, one not tracked; one with a
-- usable item, one complete, one failed. Questie's stub, for "questie" and
-- "broken", tracks its own set. Only for the quests pass.
local questWorld
if pass.quest then
    questWorld = { calls = {} }
    local W = questWorld
    local function called(s) table.insert(W.calls, s) end
    local function o(text, done) return { text = text, finished = done } end
    W.log = {
        { title = "Elwynn Forest", isHeader = true },
        { title = "The Fargodeep Mine", level = 10, questID = 101, objectives = { o("Kobold Laborer slain: 4/10") } },
        { title = "Princess Must Die!", level = 12, questID = 102, complete = true,
            objectives = { o("Princess slain: 1/1", true) } },
        { title = "A Threat Within", level = 5, questID = 103, frequency = 1, objectives = {} },
        { title = "Westfall", isHeader = true },
        { title = "The Defias Brotherhood", level = 18, questID = 201, suggestedGroup = 5,
            objectives = { o("Defias Messenger: 0/1"),
                o("Report to Gryan Stoutmantle at the Sentinel Hill tower, on the road south of Moonbrook", true) } },
        { title = "Westfall Stew", level = 14, questID = 202, failed = true, objectives = { o("Stringy meat: 2/3") } },
        { title = "Red Leather Bandanas", level = 15, questID = 203, objectives = { o("Bandana: 6/15") } },
        { title = "Black Temple", isHeader = true },
        { title = "Seek Out the Ashtongue", level = 70, questID = 301, objectives = { o("Akama: 0/1") } },
        { title = "A Hidden Errand", level = 70, questID = 302, isHidden = true, objectives = {} },
    }
    W.watched = { [101] = true, [102] = true, [201] = true, [202] = true, [203] = true, [301] = true, [302] = true }
    W.special = { [2] = 5001, [3] = 5002, [10] = 5003 }   -- by log index; 5002 not once complete
    W.tags = { [301] = { tagID = 62 }, [203] = { tagID = 0, isElite = true } }   -- a raid's, an elite
    W.bags = { [5001] = 3, [5003] = 1, [6001] = 0 }
    local function byId(id)
        for _, e in ipairs(W.log) do if e.questID == id then return e end end
    end
    W.byId = byId
    function GetRealZoneText() return "Westfall" end   -- not the first by name
    C_QuestLog = {
        GetNumQuestLogEntries = function() return #W.log end,
        GetInfo = function(i) return W.log[i] end,
        IsComplete = function(id) return byId(id).complete or false end,
        IsFailed = function(id) return byId(id).failed or false end,
        GetQuestObjectives = function(id) return byId(id).objectives end,
        GetQuestWatchType = function(id) return W.watched[id] and 0 or nil end,
        RemoveQuestWatch = function(id) W.watched[id] = nil; called("unwatch " .. id) end,
        GetQuestTagInfo = function(id) return W.tags[id] end,
        SetSelectedQuest = function(id) called("select " .. id) end,
    }
    function GetQuestLogSpecialItemInfo(i)
        local item = W.special[i]
        if item then return "|Hitem:" .. item .. "|h[Thing]|h", 1000 + item, 1, false end
    end
    function GetQuestLink(id) return "[quest " .. id .. "]" end
    function QuestMapFrame_OpenToQuestDetails(id) called("map " .. id) end
    -- the waypoint: the game's one super-tracked quest; the event fired by the test
    W.super, W.far = 0, 142.4
    C_SuperTrack = {
        GetSuperTrackedQuestID = function() return W.super end,
        SetSuperTrackedQuestID = function(id) W.super = id; called("waypoint " .. id) end,
        IsSuperTrackingQuest = function() return W.super ~= 0 end,
    }
    C_Navigation = { GetDistance = function() return W.super ~= 0 and W.far or 0 end }
    -- yards to each quest's nearest marker (W.dist): a number, false (no
    -- marker), "far" (another continent), "secret"; unlisted 250
    C_QuestLog.GetDistanceSqToQuest = function(id)
        local d = W.dist and W.dist[id]
        if d == nil then return 250 * 250, true end
        if d == false then return nil end
        if d == "far" then return 9000 * 9000, false end
        if d == "secret" then return secret(), true end
        return d * d, true
    end
    if pass.questLog then
        -- what each quest gives: xp, copper, items given and to choose from
        W.rewards = {
            [101] = { xp = 850, money = 1500, given = { { "Linen Belt", 2 } }, chosen = {} },
            [102] = { xp = 1250, money = 3500, given = {}, chosen = { { "Murkeye's Fins", 2 }, { "Shore Boots", 3 } } },
            [103] = { xp = 0, money = 0, given = {}, chosen = {} },
            [201] = { xp = 1450, money = 4500, given = {}, chosen = { { "Defias Blade", 3 } } },
            [202] = { xp = 900, money = 0, given = {}, chosen = {} },
            [203] = { xp = 1550, money = 11025, given = {}, chosen = {} },
            [301] = { xp = 12650, money = 0, given = { { "Ashtongue Signet", 4 } }, chosen = {} },
        }
        W.selected, W.limit, W.group = nil, 25, false
        local function sel() return W.selected and W.rewards[W.selected] end
        C_QuestLog.GetSelectedQuest = function() return W.selected end
        C_QuestLog.SetSelectedQuest = function(id) W.selected = id end
        C_QuestLog.AddQuestWatch = function(id) W.watched[id] = true; called("watch " .. id) end
        C_QuestLog.GetMaxNumQuestsCanWatch = function() return W.limit end
        C_QuestLog.GetMaxNumQuestsCanAccept = function() return 25 end
        C_QuestLog.GetNumQuestWatches = function()
            local n = 0
            for _, e in ipairs(W.log) do if e.questID and W.watched[e.questID] then n = n + 1 end end
            return n
        end
        C_QuestLog.IsPushableQuest = function(id) return id ~= 301 end
        local function abandon()
            local id = W.abandoning
            for i, e in ipairs(W.log) do
                if e.questID == id then table.remove(W.log, i) break end
            end
            W.watched[id] = nil
            called("abandon " .. tostring(id))
        end
        if questLogClassic then
            -- Classic's: the selection by index, the globals
            C_QuestLog.SetSelectedQuest, C_QuestLog.GetSelectedQuest = nil, nil
            function GetQuestLogSelection() return W.selectedIndex or 0 end
            function SelectQuestLogEntry(i)
                W.selectedIndex = i
                W.selected = W.log[i] and W.log[i].questID
            end
            function SetAbandonQuest() W.abandoning = W.selected end
            function AbandonQuest() abandon() end
        else
            C_QuestLog.SetAbandonQuest = function() W.abandoning = W.selected end
            C_QuestLog.AbandonQuest = abandon
        end
        function GetQuestLogRewardXP() local r = sel() return r and r.xp or 0 end
        function GetQuestLogRewardMoney() local r = sel() return r and r.money or 0 end
        function GetNumQuestLogRewards() local r = sel() return r and #r.given or 0 end
        function GetNumQuestLogChoices() local r = sel() return r and #r.chosen or 0 end
        function GetQuestLogRewardInfo(i) local r = sel(); local it = r and r.given[i]
            if it then return it[1], "icon-" .. it[1], 1, it[2] end end
        function GetQuestLogChoiceInfo(i) local r = sel(); local it = r and r.chosen[i]
            if it then return it[1], "icon-" .. it[1], 1, it[2] end end
        function GetQuestLogItemLink(kind, i) return "[" .. kind .. " " .. i .. "]" end
        function GetQuestLogQuestText()
            return "About quest " .. tostring(W.selected) .. ".", "Do the thing."
        end
        function IsInGroup() return W.group end
        function QuestLogPushQuest() called("share " .. tostring(W.selected)) end
        function UnitLevel() return 20 end
        function GetQuestGreenRange() return 8 end
        ITEM_QUALITY_COLORS = ITEM_QUALITY_COLORS or { [2] = { r = 0.12, g = 1, b = 0 }, [3] = { r = 0, g = 0.44, b = 0.87 },
            [4] = { r = 0.64, g = 0.21, b = 0.93 } }
        bindings.L = "TOGGLEQUESTLOG"
        function SetOverrideBinding(owner, prio, key, command)
            if inCombat then error("SetOverrideBinding in combat") end
            overrideSets = overrideSets + 1
            overrides[key] = command
            W.bound[key] = command      -- kept: the harness's clear wipes every owner's
        end
        W.bound = {}
        W.timers = {}
        C_Timer = C_Timer or {}
        C_Timer.After = function(_, fn) table.insert(W.timers, fn) end
        if questLogClassic then
            QuestLogFrame = new("Frame", UIParent, "QuestLogFrame")
            QuestLogFrame.shown = false
            function ToggleQuestLog()
                if QuestLogFrame:IsShown() then HideUIPanel(QuestLogFrame) else ShowUIPanel(QuestLogFrame) end
            end
        else
            -- retail's: the log is the map's side panel, and its toggle
            WorldMapFrame = new("Frame", UIParent, "WorldMapFrame")
            WorldMapFrame.shown = false
            QuestMapFrame = new("Frame", WorldMapFrame, "QuestMapFrame")
            WorldMapFrame.SidePanelToggle = new("Button", WorldMapFrame)
            -- the map's click handlers: kept, with their priority
            W.mapClicks = {}
            function WorldMapFrame:AddCanvasClickHandler(fn, priority)
                table.insert(W.mapClicks, { fn = fn, priority = priority })
            end
            function QuestMapFrame_Hide() QuestMapFrame:Hide(); called("map panel folded") end
            W.cvars = {}
            function SetCVar(k, v) W.cvars[k] = v end
            function ToggleQuestLog()
                called("ToggleQuestLog")
                ShowUIPanel(WorldMapFrame)
                QuestMapFrame:Show()
            end
        end
    end
    function GetQuestDifficultyColor(level)
        return level >= 70 and { r = 1, g = 0.1, b = 0.1 } or level >= 15 and { r = 1, g = 1, b = 0 }
            or { r = 0.25, g = 0.75, b = 0.25 }
    end
    C_Item = C_Item or {}
    C_Item.GetItemCount = function(id) return W.bags[id] or 0 end
    C_Item.GetItemIconByID = function(id) return "icon" .. id end
    C_Container = C_Container or {}
    C_Container.GetItemCooldown = function(id) if id == 5003 then return 100, 30, 1 end return 0, 0, 1 end
    function GameTooltip:SetItemByID(id) self.item = id end
    function Region:SetCooldown(start, duration) self.start, self.duration = start, duration end
    function ChatEdit_InsertLink(link) called("link " .. link) end
    -- Blizzard's tracker: protected when the pass says
    ObjectiveTrackerFrame = new("Frame", UIParent, "ObjectiveTrackerFrame")
    function ObjectiveTrackerFrame:IsProtected() return W.protected or false end
    -- Questie's stub: ready when the pass says, tracking its own set
    if questieStub or questieBroken then
        local Z = { ready = {}, updates = {}, broken = questieBroken, tracked = { [101] = true, [103] = true, [201] = true, [301] = true },
            items = { [201] = 6001 } }
        W.questie = Z
        local function call(name, fn)
            return function(...)
                if Z.broken then error("Questie " .. name .. " changed") end
                return fn(...)
            end
        end
        local tracker = { Update = function() end }
        tracker.IsTrackedByQuestie = call("IsTrackedByQuestie", function(id) return Z.tracked[id] or false end)
        tracker.UntrackQuestId = call("UntrackQuestId", function(_, id) Z.tracked[id] = nil; called("questie untrack " .. id) end)
        local utils = {
            GetQuestItemIds = call("GetQuestItemIds", function(q) return { Z.items[q.id] } end),
            ShowQuestLog = call("ShowQuestLog", function(_, q) called("questie log " .. q.id) end),
            FocusQuest = call("FocusQuest", function(_, id) called("questie focus " .. id) end),
            SetQuestTomTomTarget = call("SetQuestTomTomTarget", function(id) called("questie arrow " .. id) end),
        }
        local data = { GetQuest = call("GetQuest", function(id) return { id = id } end) }
        local modules = { QuestieTracker = tracker, TrackerUtils = utils, TrackerData = data }
        QuestieLoader = { ImportModule = function(_, name) return modules[name] end }
        Questie = { db = { profile = { trackerEnabled = true } }, API = { isReady = false,
            RegisterOnReady = function(fn) table.insert(Z.ready, fn) end,
            RegisterForQuestUpdates = function(fn) table.insert(Z.updates, fn) end } }
        function Z.Ready()
            Questie.API.isReady = true
            for _, fn in ipairs(Z.ready) do fn() end
        end
        -- its quest updates, and its own tracker redrawn: each alone
        function Z.Changed()
            for _, fn in ipairs(Z.updates) do fn() end
        end
        function Z.Redrawn() tracker.Update() end
    end
end

-- ------------------------------------------------------------ the spellbook
-- Forever's book: General and three specialisations' skill lines, a pet that
-- comes and goes, Blizzard's player-spells frame loaded on demand. Only for
-- the spellbook pass; on retail the micro menu has no spellbook button.
local bookWorld
-- (the inspect pass on Forever: the talents' stubs, for the inspection's own)
args.inspectTrees = args.inspect and not args.inspect.retail
if pass.spell or pass.talent or pass.prof or args.inspectTrees then
    bookWorld = { calls = {}, pet = 0, loaded = false }
    if spellRetail or talentRetail or profRetail then SpellbookMicroButton = nil end
    Enum = Enum or {}
    Enum.SpellBookSpellBank = { Player = 0, Pet = 1 }
    Enum.SpellBookItemType = { None = 0, Spell = 1, FutureSpell = 2, PetAction = 3, Flyout = 4 }
    local S, P, F, X = 1, 2, 3, 4      -- spell, passive, future spell, flyout
    local lines = {
        { name = "General", iconID = 101, spells = { { "Attack", S }, { "Hearthstone", S }, { "Teleports", X } } },
        { name = "Elemental", iconID = 102, spells = { { "Lightning Bolt", S, "Rank 4" }, { "Earth Shock", S, "Rank 2" },
            { "Searing Totem", S, "Rank 1" }, { "Elemental Focus", P }, { "Chain Lightning", F, 32 },
            { "Earth Shock", F, 30 } } },
        -- a spell's two ranks, the book's order: low to high
        { name = "Enhancement", iconID = 103, spells = { { "Rockbiter Weapon", S, "Rank 2" },
            { "Rockbiter Weapon", S, "Rank 3" }, { "Lightning Shield", S } } },
        -- five ranks, folded under the highest
        { name = "Restoration", iconID = 104, spells = { { "Healing Wave", S, "Rank 1" }, { "Healing Wave", S, "Rank 2" },
            { "Healing Wave", S, "Rank 3" }, { "Healing Wave", S, "Rank 4" }, { "Healing Wave", S, "Rank 5" } } },
    }
    -- a strip's colour fades along it
    if not Region.SetGradient then function Region:SetGradient(o, a, b) self.gradient = { o, a, b } end end
    if not CreateColor then function CreateColor(r, g, b, a) return { r, g, b, a } end end
    -- Restoration's role from the game (by its specID); the others by name
    lines[4].specID = 264
    function GetSpecializationRoleByID(id) return id == 264 and "HEALER" or nil end
    local items, offset = {}, 0
    for i, l in ipairs(lines) do
        l.itemIndexOffset, l.numSpellBookItems, l.shouldHide = offset, #l.spells, false
        for j, sp in ipairs(l.spells) do
            local id = i * 100 + j
            items[offset + j] = { actionID = id, spellID = sp[2] ~= X and id or nil,
                itemType = sp[2] == X and 4 or sp[2] == F and 2 or 1, name = sp[1], subName = sp[2] == S and sp[3] or "",
                iconID = 1000 + id, isPassive = sp[2] == P, isOffSpec = false, skillLineIndex = i, level = sp[2] == F and sp[3] }
        end
        offset = offset + #l.spells
    end
    local pets = { { actionID = 901, spellID = 901, itemType = 3, name = "Bite", subName = "", iconID = 1901,
        isPassive = false }, { actionID = 902, spellID = 902, itemType = 3, name = "Growl", subName = "",
        iconID = 1902, isPassive = false } }
    bookWorld.lines, bookWorld.items = lines, items
    C_SpellBook = {
        GetNumSpellBookSkillLines = function() return #lines end,
        GetSpellBookSkillLineInfo = function(i) return lines[i] end,
        GetSpellBookItemInfo = function(slot, bank)
            if bank == 1 then return slot <= bookWorld.pet and pets[slot] or nil end
            return items[slot]
        end,
        GetSpellBookItemLevelLearned = function(slot) return items[slot] and items[slot].level or 0 end,
        GetSpellBookItemDescription = function(slot, bank)
            local i = bank == 1 and pets[slot] or items[slot]
            return i and ("About " .. i.name .. ".")
        end,
        HasPetSpells = function() if bookWorld.pet > 0 then return bookWorld.pet, "PET" end end,
        PickupSpellBookItem = function(slot, bank) table.insert(bookWorld.calls, "pickup " .. slot .. "/" .. bank) end,
    }
    function GetPetIcon() return 132599 end
    -- click casting: its profile (empty until the pass binds), Click
    -- Casting's window loaded on demand (bookWorld.LoadCC)
    if pass.spell then
        Enum.ClickBindingType = { None = 0, Spell = 1, Macro = 2, Interaction = 3, PetAction = 4 }
        local byID = {}
        for _, it in pairs(items) do byID[it.actionID] = it end
        for _, it in ipairs(pets) do byID[it.actionID] = it end
        bookWorld.cc = { profile = {} }
        C_ClickBindings = {
            GetProfileInfo = function() return bookWorld.cc.profile end,
            GetStringFromModifiers = function(m) return ({ [1] = "SHIFT", [2] = "CTRL" })[m] or "" end,
            CanSpellBeClickBound = function(id) return byID[id] ~= nil and not byID[id].isPassive end,
            SetProfileByInfo = function(prof) bookWorld.cc.profile = prof end,
            ResetCurrentProfile = function() bookWorld.cc.profile = {} end,
        }
        C_Spell.GetSpellName = C_Spell.GetSpellName or function(id) return byID[id] and byID[id].name end
        -- cast times (ms) and costs: Healing Wave's by rank, Lightning
        -- Shield's a share of base mana, Attack and Hearthstone free
        local casts = { ["Lightning Bolt"] = 2500, ["Healing Wave"] = { 1500, 2000, 2500, 3000, 3000 },
            ["Hearthstone"] = 10000 }
        local mana = { ["Lightning Bolt"] = 100, ["Earth Shock"] = 120, ["Searing Totem"] = 25,
            ["Rockbiter Weapon"] = { 50, 65 }, ["Healing Wave"] = { 25, 45, 105, 155, 200 }, Bite = 35, Growl = 15 }
        local function byRank(t, it)
            if type(t) ~= "table" then return t end
            local n = tonumber((it.subName or ""):match("%d+")) or 1
            return t[n] or t[#t]
        end
        C_Spell.GetSpellInfo = function(id)
            local it = byID[id]
            if not it then return nil end
            return { name = it.name, spellID = id, castTime = byRank(casts[it.name], it) or 0 }
        end
        C_Spell.GetSpellPowerCost = function(id)
            local it = byID[id]
            if not it then return nil end
            if it.name == "Lightning Shield" then return { { type = 0, name = "MANA", cost = 0, costPercent = 5 } } end
            local m = byRank(mana[it.name], it)
            if it.name == "Bite" or it.name == "Growl" then return { { type = 2, name = "FOCUS", cost = m } } end
            return m and { { type = 0, name = "MANA", cost = m } } or {}
        end
        function InClickBindingMode() return ClickBindingFrame ~= nil and ClickBindingFrame:IsShown() end
        function bookWorld.LoadCC()
            local f = CreateFrame("Frame", "ClickBindingFrame", UIParent)
            f:Hide()
            -- its list: Healing Wave (rank 1's id) bound, the slot waiting
            local data = { { elementType = 4, bindingInfo = { type = 1, actionID = 401, button = "MiddleButton",
                modifiers = 1 } }, { elementType = 5, unbound = true } }
            bookWorld.ccData = data
            f.dataProvider = { ForEach = function(_, fn) for _, e in ipairs(data) do fn(e) end end }
            function f:GetLastElement() return data[#data] end
            function f:HasNewSlot() return data[#data].elementType == 5 end
            function f:FillNewSlot(t, id) data[#data].bindingInfo = { type = t, actionID = id } end
            function f:AddNewAction(t, id)
                table.insert(bookWorld.calls, "bind " .. t .. " " .. id)
                if self:HasNewSlot() then self:FillNewSlot(t, id) end
            end
            f.AddBindingButton = CreateFrame("Button", nil, f)
            f.AddBindingButton:SetScript("OnClick", function()
                table.insert(bookWorld.calls, "add")
                table.insert(data, { elementType = 5, unbound = true })
            end)
            for _, h in ipairs(events.ADDON_LOADED or {}) do
                h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_ClickBindingUI")
            end
        end
    end
    -- the next frame's timers, run by the pass's frame()
    bookWorld.timers = {}
    C_Timer = { After = function(_, fn) table.insert(bookWorld.timers, fn) end }
    function bookWorld.Tick()
        local now = bookWorld.timers
        bookWorld.timers = {}
        for _, fn in ipairs(now) do fn() end
    end
    C_AddOns.IsAddOnLoaded = function(name) return name == "Blizzard_PlayerSpells" and bookWorld.loaded end
    -- the client's load: the addon's files run, then its ADDON_LOADED
    C_AddOns.LoadAddOn = function(name)
        if name == "Blizzard_PlayerSpells" and not bookWorld.loaded then
            print("book.load at", inCombat and "combat" or "rest")
            bookWorld.Load()
        elseif name == "Blizzard_MacroUI" and bookWorld.LoadMacros and not MacroFrame then
            bookWorld.LoadMacros()
        end
    end
    function ShowUIPanel(f) f:Show() end
    function HideUIPanel(f) f:Hide() end
    -- Blizzard_PlayerSpells, loaded when the book is first asked for: one
    -- frame, a tab each for the book and the talents (Camelot's, without
    -- the tab row); the tab shows its page and hides the other
    PlayerSpellsUtil = { FrameTabs = { ClassSpecializations = 1, ClassTalents = 2, SpellBook = 3 } }
    function bookWorld.Load()
        local f = new("Frame", UIParent, "PlayerSpellsFrame")
        PlayerSpellsFrame = f
        f.shown = false
        f.SpellBookFrame = new("Frame", f)
        f.TalentsFrame = new("Frame", f)
        f.TalentsFrame.shown = false
        f.tab = 3
        -- it holds the book's secure buttons: protected, so in combat it
        -- cannot be moved
        function f:IsProtected() return true end
        function f:GetTab() return self.tab end
        function f:IsFrameTabActive(tab) return self.tab == tab end
        -- bookWorld.stale: a turn that shows the new page and leaves the
        -- other one marked shown, as the in-game N seemed to
        function f:SetTab(tab)
            self.tab = tab
            if bookWorld.stale then
                (tab == 2 and self.TalentsFrame or self.SpellBookFrame):Show()
                return
            end
            self.TalentsFrame:SetShown(tab == 2)
            self.SpellBookFrame:SetShown(tab == 3)
        end
        function f:TrySetTab(tab)
            if self.minimized and tab ~= 3 then
                local shown = self:IsShown()
                if shown then HideUIPanel(self) end
                self:SetTab(tab)
                if shown then ShowUIPanel(self) end
                self.minimized = false
                return true
            end
            self:SetTab(tab)
            return true
        end
        bookWorld.loaded = true
        for _, h in ipairs(events.ADDON_LOADED or {}) do h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_PlayerSpells") end
    end
    -- Forever's own toggle (PlayerSpellsUtil.lua): turn the tab, then show.
    -- With another panel open (bookWorld.others) the panel manager minimises
    -- the frame as it shows, and minimised it can show only the book; a
    -- tab turned on a minimised frame maximises it (ForceMaximize).
    function PlayerSpellsUtil.TogglePlayerSpellsFrame(tab)
        if not bookWorld.loaded then bookWorld.Load() end
        local f = PlayerSpellsFrame
        if f:IsShown() and (not tab or f:IsFrameTabActive(tab)) then HideUIPanel(f) return true end
        if tab then f:TrySetTab(tab) end
        if f:IsShown() then return true end
        bookWorld.Panel(f)
        return true
    end
    function PlayerSpellsUtil.OpenToClassTalentsTab()
        if not bookWorld.loaded then bookWorld.Load() end
        PlayerSpellsFrame:TrySetTab(2)
        bookWorld.Panel(PlayerSpellsFrame)
    end
    -- ShowUIPanel's EvaluateAutoMinimize
    function bookWorld.Panel(f)
        ShowUIPanel(f)
        if bookWorld.others and not f.minimized then
            f.minimized = true
            if f.tab ~= 3 then
                f:Hide()
                f:SetTab(3)
                f:Show()
            end
        end
    end
    -- PlayerSpellsUtil's toggles: open, then turn the tab; again on the
    -- open tab, close
    function bookWorld.Toggle(page)
        if not bookWorld.loaded then bookWorld.Load() end
        local f = PlayerSpellsFrame
        local tab = page == "talents" and 2 or 3
        if f:IsShown() and f.tab == tab then HideUIPanel(f) return end
        if not f:IsShown() then ShowUIPanel(f) end
        f:SetTab(tab)
    end
    function PlayerSpellsUtil.OpenToSpellBookTab()
        if not bookWorld.loaded then bookWorld.Load() end
        table.insert(bookWorld.calls, "open book")
        PlayerSpellsFrame:TrySetTab(3)
        bookWorld.Panel(PlayerSpellsFrame)
    end
end

-- Blizzard_MacroUI, loaded on demand (bookWorld.LoadMacros): three macros
-- of the account's and one of the character's, and the game's macro window
-- (Blizzard_MacroUI.lua, forever) with the parts and methods
-- spells/macros.lua calls, each save, delete, new and pickup noted in
-- bookWorld.macros.calls. In combat the game blocks EditMacro, CreateMacro
-- and DeleteMacro for an addon's code (ADDON_ACTION_BLOCKED): noted as
-- "BLOCKED <call>", the macro left as it was.
if pass.spell then
    local MW = { calls = {},
        account = { { "Heal", 136052, "#showtooltip\n/cast [@mouseover,help] Healing Wave" },
            { "Focus", 136071, "/focus\n/cast [@focus] Purge" },
            { "Totems", 136098, "/cast Searing Totem\n/cast Stoneskin Totem\n/cast Healing Stream Totem\n"
                .. "/cast Windfury Totem" } },
        character = { { "Mount", 132261, "/use Swift Brown Steed" } } }
    bookWorld.macros = MW
    Constants = Constants or {}
    Constants.MacroConsts = { MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 18 }
    IconSelectorPopupFrameModes = { New = "new", Edit = "edit" }
    local function at(i)
        if i > 120 then return MW.character[i - 120] end
        return MW.account[i]
    end
    function GetNumMacros() return #MW.account, #MW.character end
    function GetMacroInfo(i)
        local m = at(i)
        if m then return m[1], m[2], m[3] end
    end
    function GetMacroSpell(i) return i == 1 and 401 or nil end
    function EditMacro(i, name, icon, body)
        if inCombat then table.insert(MW.calls, "BLOCKED edit " .. i) return end
        local m = at(i)
        table.insert(MW.calls, "edit " .. i .. (name and " name=" .. name or "") .. (body and " body" or ""))
        if name then m[1] = name end
        if icon then m[2] = icon end
        if body then m[3] = body end
        return i
    end
    function CreateMacro(name, icon, body, perCharacter)
        if inCombat then table.insert(MW.calls, "BLOCKED create " .. name) return end
        local list = perCharacter and MW.character or MW.account
        table.insert(list, { name, icon, body or "" })
        table.insert(MW.calls, "create " .. name .. (perCharacter and " character" or ""))
        return (perCharacter and 120 or 0) + #list
    end
    function DeleteMacro(i)
        if inCombat then table.insert(MW.calls, "BLOCKED delete " .. i) return end
        table.insert(MW.calls, "delete " .. i)
        if i > 120 then table.remove(MW.character, i - 120) else table.remove(MW.account, i) end
    end
    function PanelTemplates_GetSelectedTab(f) return f.selectedTab end
    function bookWorld.LoadMacros()
        print("book.macros load at", inCombat and "combat" or "rest")
        local pickup = PickupMacro
        function PickupMacro(i)
            table.insert(MW.calls, "pickup " .. i)
            pickup(i)
        end
        local f = CreateFrame("Frame", "MacroFrame", UIParent)
        f:Hide()
        f.selectedTab, f.macroBase, f.macroMax = 1, 0, 120
        for _, key in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer", "Inset" }) do
            f[key] = CreateFrame("Frame", nil, f)
        end
        f.CloseButton = CreateFrame("Button", nil, f)
        f.Bg = f:CreateTexture()
        f:CreateTexture("MacroFramePortrait")
        f:CreateTexture("MacroFrameSelectedMacroBackground")
        f:CreateFontString("MacroFrameSelectedMacroName"):SetText("")
        f:CreateFontString("MacroFrameCharLimitText")
        f.MacroSelector = CreateFrame("Frame", nil, f)
        f.SelectedMacroButton = CreateFrame("CheckButton", "MacroFrameSelectedMacroButton", f)
        for _, name in ipairs({ "MacroEditButton", "MacroSaveButton", "MacroCancelButton", "MacroDeleteButton",
            "MacroNewButton", "MacroExitButton", "MacroFrameTab1", "MacroFrameTab2", "MacroFrameTextButton" }) do
            CreateFrame("Button", name, f)
        end
        CreateFrame("Frame", "MacroFrameTextBackground", f)
        local scroll = CreateFrame("ScrollFrame", "MacroFrameScrollFrame", f)
        local text = CreateFrame("EditBox", "MacroFrameText", scroll)
        text.text = ""
        -- the game's SetText runs OnTextChanged, not by the user's hand
        function text:SetText(t)
            self.text = t
            if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, false) end
        end
        function text:GetText() return self.text end
        function text:GetNumLetters() return #(self.text or "") end
        -- typed into (bookWorld.Type)
        function bookWorld.Type(t)
            text.text = t
            text.scripts.OnTextChanged(text, true)
        end
        text:SetScript("OnTextChanged", function()
            f.textChanged = 1
            if MacroPopupFrame.mode == "new" then MacroPopupFrame:Hide() end
        end)
        MacroFrameTab1:SetID(1)
        MacroFrameTab2:SetID(2)
        local popup = CreateFrame("Frame", "MacroPopupFrame", f)
        popup:Hide()
        popup:SetSize(300, 400)
        popup:SetFrameStrata("HIGH")
        popup:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, 5)
        popup.BorderBox = CreateFrame("Frame", nil, popup)
        popup.BorderBox.OkayButton = CreateFrame("Button", nil, popup.BorderBox)
        popup.BorderBox.CancelButton = CreateFrame("Button", nil, popup.BorderBox)
        popup.BorderBox.IconSelectorEditBox = CreateFrame("EditBox", nil, popup.BorderBox)
        -- its parts as IconSelectorPopupFrameTemplate lays them: the name's
        -- header and box, the chosen icon and its words, the filter, the grid
        local bb = popup.BorderBox
        bb.EditBoxHeaderText = bb:CreateFontString()
        bb.EditBoxHeaderText:SetText("Enter Macro Name (Max 16 Characters):")
        bb.EditBoxHeaderText:SetPoint("TOPLEFT", popup, "TOPLEFT", 24, -21)
        bb.IconSelectionText = bb:CreateFontString()
        bb.IconSelectionText:SetText("Choose an Icon:")
        bb.SelectedIconArea = CreateFrame("Frame", nil, bb)
        bb.SelectedIconArea.SelectedIconButton = CreateFrame("Button", nil, bb.SelectedIconArea)
        bb.SelectedIconArea.SelectedIconButton:SetHighlightTexture("glow")
        bb.SelectedIconArea.SelectedIconText = CreateFrame("Frame", nil, bb.SelectedIconArea)
        bb.IconTypeDropdown = CreateFrame("Button", nil, bb)
        bb.IconTypeDropdown:SetSize(180, 26)
        popup.IconSelector = CreateFrame("Frame", nil, popup)
        popup.IconSelector:SetPoint("TOPLEFT", popup, "TOPLEFT", 21, -90)
        popup.IconSelector:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -21, 40)

        function f:GetSelectedIndex() return self.selected end
        function f:GetMacroDataIndex(i) return self.macroBase + i end
        function f:UpdateButtons()
            local busy = popup:IsShown() or InClickBindingMode and InClickBindingMode()
            MacroNewButton:SetEnabled(self.numMacros < self.macroMax and not (InClickBindingMode
                and InClickBindingMode()))
            MacroEditButton:SetEnabled(not busy)
            MacroDeleteButton:SetEnabled(not busy and self.selected ~= nil)
        end
        function f:Update()
            self.numMacros = select(self.selectedTab, GetNumMacros())
            self:UpdateButtons()
        end
        function f:SelectMacro(index)
            local count = select(self.selectedTab, GetNumMacros())
            if not index or index > count then index = count > 0 and 1 or nil end
            self.selected = index
            if index then
                local _, _, body = GetMacroInfo(self.macroBase + index)
                MacroFrameText:SetText(body)
            end
            self:UpdateButtons()
        end
        function f:SaveMacro()
            if self.textChanged and self.selected then
                EditMacro(self.macroBase + self.selected, nil, nil, MacroFrameText:GetText())
                self:SelectMacro(self.selected)
                self.textChanged = nil
            end
        end
        function f:SetAccountMacros()
            self.macroBase, self.macroMax = 0, 120
            self:Update()
            self:SelectMacro(1, true)
        end
        function f:SetCharacterMacros()
            self.macroBase, self.macroMax = 120, 18
            self:Update()
            self:SelectMacro(1, true)
        end
        function f:ChangeTab(id)
            self.selectedTab = id
            self:SaveMacro()
            if id == 1 then self:SetAccountMacros() else self:SetCharacterMacros() end
        end
        function f:SelectTab(tab) self:ChangeTab(tab:GetID()) end
        function f:DeleteMacro()
            local sel = self.selected
            DeleteMacro(self.macroBase + sel)
            local count = select(self.selectedTab, GetNumMacros())
            local new = math.min(count, sel)
            self:SelectMacro(new > 0 and new or nil, true)
            self:Update()
        end
        f:SetScript("OnShow", function(self)
            table.insert(MW.calls, "show")
            self:SetAccountMacros()
            self:ChangeTab(1)
        end)
        f:SetScript("OnHide", function(self)
            table.insert(MW.calls, "hide")
            popup:Hide()
            self:SaveMacro()
        end)
        local function tab(self) self:GetParent():SelectTab(self) end
        MacroFrameTab1:SetScript("OnClick", tab)
        MacroFrameTab2:SetScript("OnClick", tab)
        MacroNewButton:SetScript("OnClick", function()
            f:SaveMacro()
            popup.mode = "new"
            popup:Show()
        end)
        MacroEditButton:SetScript("OnClick", function()
            f:SaveMacro()
            popup.mode = "edit"
            popup:Show()
        end)
        MacroSaveButton:SetScript("OnClick", function()
            table.insert(MW.calls, "save")
            f:SaveMacro()
            f:Update()
            popup:Hide()
            MacroFrameText:ClearFocus()
        end)
        MacroCancelButton:SetScript("OnClick", function()
            table.insert(MW.calls, "cancel")
            f:Update()
            popup:Hide()
            MacroFrameText:ClearFocus()
        end)
        MacroDeleteButton:SetScript("OnClick", function()
            table.insert(MW.calls, "confirm delete")
            bookWorld.confirm = function() f:DeleteMacro() end
        end)
        -- the picker: the game reads its TOPLEFT back as it shows
        popup:SetScript("OnShow", function(self)
            local point = self.points.TOPLEFT
            table.insert(MW.calls, "popup " .. self.mode .. (point and "" or " NO TOPLEFT"))
            if self.mode == "new" then MacroFrameText:Hide() end
            MacroEditButton:Disable()
            MacroDeleteButton:Disable()
            MacroNewButton:Disable()
            MacroFrameTab1:Disable()
            MacroFrameTab2:Disable()
        end)
        popup:SetScript("OnHide", function(self)
            if self.mode == "new" then MacroFrameText:Show() end
            MacroFrameTab1:Enable()
            MacroFrameTab2:Enable()
            f:UpdateButtons()
        end)
        popup.BorderBox.OkayButton:SetScript("OnClick", function()
            popup:Hide()
            local name = popup.name or "New"
            local index
            if popup.mode == "new" then
                index = CreateMacro(name, 134400, nil, f.macroBase > 0) - f.macroBase
            else
                index = EditMacro(f.macroBase + f.selected, name, 134400) - f.macroBase
            end
            f:SelectMacro(index, true)
            f:Update()
        end)
        popup.BorderBox.CancelButton:SetScript("OnClick", function()
            table.insert(MW.calls, "popup cancel")
            popup:Hide()
            f:UpdateButtons()
        end)
        function MacroFrame_Show() ShowUIPanel(MacroFrame) end
        for _, h in ipairs(events.ADDON_LOADED or {}) do h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_MacroUI") end
    end
    -- the game's own way in (/macro)
    function ShowMacroFrame()
        if not MacroFrame then bookWorld.LoadMacros() end
        MacroFrame_Show()
    end
end

-- ------------------------------------------------------------ the talents
-- One tree of three groups (Forever's old trees side by side), a config per
-- spec group: Primary with Elemental's first talent learned, Secondary
-- empty. Ranks are staged, then committed or rolled back.
local talentWorld
if pass.talent or args.inspectTrees then
    talentWorld = { calls = {}, active = 1, groups = 1 }
    local T = talentWorld
    -- id, group, x, y, ranks, the talents it opens, locked by tier, a group
    -- listed before its tree's (Shamanistic Focus: the tree's deepest, so
    -- Enhancement is the tallest and the trees' scale is the height's)
    local NODES = {
        { 1, 11, 0, 0, 5, { 3 } }, { 2, 11, 600, 0, 3 }, { 3, 11, 0, 600, 1 }, { 4, 11, 1200, 1800, 1, nil, true },
        { 5, 12, 3000, 0, 5, { 6 } }, { 6, 12, 3600, 600, 2 },
        { 7, 13, 6000, 0, 5 }, { 8, 12, 3000, 3600, 1, nil, true, 99 },
    }
    local NAMES = { "Convection", "Concussion", "Call of Flame", "Elemental Mastery", "Ancestral Knowledge",
        "Shield Specialization", "Improved Healing Wave", "Shamanistic Focus" }
    -- each rank's tooltip: Concussion's ranks differ in a number, Convection's
    -- in their words, Ancestral Knowledge has only its first; the rest have
    -- none, and read their spell's description
    local RANKS = {
        [20] = function(r)
            return "Increases the damage of your Shock spells by " .. ({ "33", "66.5", "100" })[r] .. "% for 10 sec. Stacks up to " .. r .. "."
        end,
        [50] = function(r) return r == 1 and "Increases your maximum Mana by 1%." or nil end,
        [10] = function(r) return r == 1 and "Reduces the mana cost of your spells by 2%." or
            ("Reduces the mana cost of your spells by " .. 2 * r .. "% and their threat.") end,
    }
    NEXT_RANK_COLON = "Next rank:"
    C_TooltipInfo = { GetTraitEntry = function(entry, rank)
        local f = RANKS[entry]
        if not (f and f(rank)) then return nil end
        return { lines = { { leftText = NAMES[entry / 10] }, { leftText = "Rank " .. rank }, { leftText = f(rank) },
            { leftText = "Next rank:" },
            { leftText = (f(math.min(rank + 1, 3)) or f(rank)) .. " A longer line than the rank's own." } } }
    end }
    local byID = {}
    for _, n in ipairs(NODES) do byID[n[1]] = n end
    T.nodes = byID      -- (a case's own places: the slipped nought's)
    -- Elemental Mastery's gate is a condition: 8 points in Elemental, where
    -- its tier alone would ask 15
    local CONDS = { [4] = { 904 } }
    T.names = NAMES
    T.committed = { [1] = { [1] = 5 }, [2] = {} }
    T.staged = { [1] = {}, [2] = {} }
    -- an inspection's talents: their own config, -1 (Elemental 8,
    -- Enhancement 7), known once T.inspectValid
    T.committed[-1], T.staged[-1], T.inspectValid = { [1] = 5, [2] = 3, [5] = 5, [6] = 2 }, {}, true
    T.points = 12
    local function rank(config, id) return (T.committed[config][id] or 0) + (T.staged[config][id] or 0) end
    local function spent(config, group)
        local n = 0
        for _, d in ipairs(NODES) do
            if not group or d[2] == group then n = n + rank(config, d[1]) end
        end
        return n
    end
    local function meets(config, id)
        for _, d in ipairs(NODES) do
            for _, to in ipairs(d[6] or {}) do
                if to == id and rank(config, d[1]) < d[5] then return false end
            end
        end
        return true
    end
    C_Traits = {
        GetConfigInfo = function(config) return { ID = config, treeIDs = { 500 } } end,
        GetGroupDisplayInfoByTreeID = function()
            return { { groupID = 12, orderIndex = 2, displayName = "Enhancement", icon = 136051 },
                { groupID = 11, orderIndex = 1, displayName = "Elemental", icon = 136048 },
                { groupID = 13, orderIndex = 3, displayName = "Restoration", icon = 136052 } }
        end,
        GetGroupCurrencyInfo = function(config, ids)
            local out = {}
            for _, g in ipairs(ids) do
                table.insert(out, { traitNodeGroupID = g, currencyInfos = { { spent = spent(config, g) } } })
            end
            return out
        end,
        GetTreeCurrencyInfo = function(config) return { { quantity = T.points - spent(config) } } end,
        GetTreeNodes = function() return { 1, 2, 3, 4, 5, 6, 7, 8 } end,
        GetNodeInfo = function(config, id)
            local d = byID[id]
            local r = rank(config, id)
            local edges = {}
            for _, to in ipairs(d[6] or {}) do
                table.insert(edges, { targetNode = to, type = 0, visualStyle = 1, isActive = r >= d[5] })
            end
            local available = not d[7]
            local ok = meets(config, id)
            return { ID = id, posX = d[3], posY = d[4], groupIDs = d[8] and { d[8], d[2] } or { d[2] },
                entryIDs = { id * 10 },
                activeEntry = r > 0 and { entryID = id * 10, rank = r } or nil, ranksPurchased = r,
                activeRank = T.committed[config][id] or 0,
                maxRanks = d[5], isVisible = true, isAvailable = available, meetsEdgeRequirements = ok,
                canPurchaseRank = available and ok and r < d[5] and T.points - spent(config) > 0,
                canRefundRank = (T.staged[config][id] or 0) > 0, visibleEdges = edges, conditionIDs = CONDS[id] or {} }
        end,
        GetConditionInfo = function(_, cond)
            if cond == 904 then return { condID = 904, isGate = true, type = 0, spentAmountRequired = 8 } end
        end,
        GetEntryInfo = function(_, entry) return { definitionID = entry } end,
        GetDefinitionInfo = function(def) return { spellID = def, overrideName = "", overrideIcon = 0 } end,
        PurchaseRank = function(config, id)
            local info = C_Traits.GetNodeInfo(config, id)
            table.insert(T.calls, "purchase " .. config .. "/" .. id)
            if not info.canPurchaseRank then return false end
            T.staged[config][id] = (T.staged[config][id] or 0) + 1
            return true
        end,
        RefundRank = function(config, id)
            table.insert(T.calls, "refund " .. config .. "/" .. id)
            if (T.staged[config][id] or 0) == 0 then return false end
            T.staged[config][id] = T.staged[config][id] - 1
            return true
        end,
        ConfigHasStagedChanges = function(config)
            for _, n in pairs(T.staged[config]) do
                if n > 0 then return true end
            end
            return false
        end,
        HasValidInspectData = function() return T.inspectValid end,
        RollbackConfig = function(config)
            table.insert(T.calls, "rollback " .. config)
            T.staged[config] = {}
            return true
        end,
    }
    -- the game's talent sounds, each played recorded by its name
    T.sounds = {}
    SOUNDKIT = SOUNDKIT or {}
    for k, v in pairs({ UI_CLASS_TALENT_NODE_SPEND = 101, UI_CLASS_TALENT_NODE_REFUND = 102,
        UI_CLASS_TALENT_APPLY_CHANGES = 103, UI_CLASS_TALENT_APPLY_COMPLETE = 104 }) do SOUNDKIT[k] = v end
    local soundNames = { [101] = "spend", [102] = "refund", [103] = "apply", [104] = "complete" }
    function PlaySound(kit) table.insert(T.sounds, soundNames[kit] or tostring(kit)) end
    C_ClassTalents = {
        CommitConfig = function(saved)
            local config = T.active
            table.insert(T.calls, "commit " .. tostring(saved) .. " (config " .. config .. ")")
            for id, n in pairs(T.staged[config]) do T.committed[config][id] = (T.committed[config][id] or 0) + n end
            T.staged[config] = {}
            return true
        end,
    }
    C_SpecializationInfo = C_SpecializationInfo or {}
    C_SpecializationInfo.GetActiveSpecGroup = function() return T.active end
    C_SpecializationInfo.GetCombatConfigIDForSpecGroup = function(g) return g <= T.groups and g or nil end
    C_SpecializationInfo.SetActiveSpecGroup = function(g) table.insert(T.calls, "activate " .. g) end
    function GetNumSpecGroups() return T.groups end
    C_Spell.GetSpellName = function(id) return NAMES[id / 10] end
    C_Spell.GetSpellTexture = function(id) return 2000 + id end
    C_Spell.GetSpellDescription = function(id) return "About " .. NAMES[id / 10] .. "." end
end

-- -------------------------------------------------------- the professions
-- Blacksmithing and Mining, Fishing and Cooking learned (First Aid comes
-- later); Blizzard's ProfessionsFrame loaded on demand, its book a page.
local profWorld
if pass.prof then
    profWorld = { calls = {}, open = 0, makeable = false, filter = nil, loaded = false }
    local P = profWorld
    -- index -> name, icon, rank, max, spells, offset, skill line, modifier
    P.info = {
        { "Blacksmithing", 136241, 142, 150, 1, 50, 164, 0 },
        { "Mining", 136248, 120, 150, 2, 52, 186, 5 },
        { "First Aid", 135966, 60, 75, 1, 59, 129, 0 },
        { "Fishing", 136245, 60, 75, 1, 55, 356, 0 },
        { "Cooking", 133971, 80, 150, 1, 57, 185, 0 },
    }
    P.learned = { 1, 2, nil, 4, 5 }       -- prof1, prof2, first aid, fishing, cooking
    function GetProfessions() return P.learned[1], P.learned[2], P.learned[3], P.learned[4], P.learned[5] end
    function GetProfessionInfo(i) return unpack(P.info[i]) end
    -- the professions' spells, in the book after the specialisations'
    local spells = { [51] = { 2018, "Blacksmithing" }, [53] = { 2656, "Smelting" }, [54] = { 2580, "Find Minerals" },
        [56] = { 7620, "Fishing" }, [58] = { 2550, "Cooking" }, [60] = { 3273, "First Aid" } }
    local crafts = { [2018] = true, [2656] = true, [2550] = true, [3273] = true }
    local book = C_SpellBook.GetSpellBookItemInfo
    C_SpellBook.GetSpellBookItemInfo = function(slot, bank)
        local s = bank == 0 and spells[slot]
        if s then return { actionID = s[1], spellID = s[1], itemType = 1, name = s[2], iconID = 3000 + slot,
            isPassive = false, subName = "" } end
        return book(slot, bank)
    end
    -- each profession's recipes: id, name, category, difficulty, reagents { item, need }
    P.recipes = {
        [164] = { { 2662, "Copper Chain Pants", 1, 2, { { 2840, 4 } } },
            { 2663, "Copper Bracers", 1, 3, { { 2840, 2 } } },
            { 3115, "Rough Sharpening Stone", 2, 0, { { 2835, 1 } } },
            { 7408, "Heavy Copper Maul", 1, 1, { { 2840, 12 }, { 2880, 1 } } } },
        [186] = { { 2657, "Smelt Copper", 3, 2, { { 2770, 1 } } } },
        [185] = { { 2538, "Charred Wolf Meat", 4, 3, { { 2672, 1 } } },
            { 9001, "Basic Campfire Kit", 6, 2, { { 2589, 1 } } } },
        [129] = { { 3275, "Linen Bandage", 5, 0, { { 2589, 1 } } } },
    }
    -- where a recipe greys, its points a craft, whether it can skill up at all
    P.trivial = { [2662] = { 165, 1 }, [7408] = { 170, 2 }, [3115] = { 95, 1, false }, [2657] = { 70, 1 } }
    local CATS = { "Armor", "Materials", "Smelting", "Meat", "Bandages", "Camping" }
    local ITEMS = { [2840] = "Copper Bar", [2835] = "Rough Stone", [2880] = "Weak Flux", [2770] = "Copper Ore",
        [2672] = "Stringy Wolf Meat", [2589] = "Linen Cloth" }
    P.bags = { [2840] = 10, [2835] = 3, [2770] = 5, [2672] = 0, [2589] = 7 }
    local byID = {}
    for _, list in pairs(P.recipes) do
        for _, r in ipairs(list) do byID[r[1]] = r end
    end
    C_Item = C_Item or {}
    C_Item.GetItemCount = function(id) return P.bags[id] or 0 end
    C_Item.GetItemNameByID = function(id) return ITEMS[id] end
    C_Item.GetItemIconByID = C_Item.GetItemIconByID or function(id) return "icon" .. id end
    local function count(id)
        local n = math.huge
        for _, g in ipairs(byID[id][5]) do n = math.min(n, math.floor((P.bags[g[1]] or 0) / g[2])) end
        return n
    end
    C_TradeSkillUI = {
        CanTradeSkillShowCraftingUI = function(spell) return crafts[spell] or false end,
        GetBaseProfessionInfo = function() return { professionID = P.open } end,
        IsDataSourceChanging = function() return P.changing or false end,
        OpenTradeSkill = function(line)
            table.insert(P.calls, "open " .. line)
            return true
        end,
        GetFilteredRecipeIDs = function()
            local out = {}
            for _, r in ipairs(P.recipes[P.open] or {}) do
                if (not P.makeable or count(r[1]) > 0)
                    and (not P.filter or r[2]:lower():find(P.filter:lower(), 1, true)) then
                    table.insert(out, r[1])
                end
            end
            return out
        end,
        GetRecipeInfo = function(id)
            local r = byID[id]
            local t = P.trivial[id] or {}
            return { recipeID = id, name = r[2], icon = 4000 + id % 100, categoryID = r[3],
                relativeDifficulty = r[4], learned = true, maxTrivialLevel = t[1] or 0, numSkillUps = t[2] or 0,
                canSkillUp = t[3] ~= false }
        end,
        GetCategoryInfo = function(cat) return { categoryID = cat, name = CATS[cat] } end,
        GetCraftableCount = count,
        GetRecipeSchematic = function(id)
            local slots = {}
            for _, g in ipairs(byID[id][5]) do
                table.insert(slots, { reagents = { { itemID = g[1] } }, quantityRequired = g[2], required = true })
            end
            -- smelting names its bar; the others are the item they are named for
            return { recipeID = id, quantityMax = id == 3115 and 2 or 1, reagentSlotSchematics = slots,
                outputItemID = id == 2657 and 2840 or nil }
        end,
        GetRecipeCooldown = function(id) return id == 7408 and 3600 or nil end,
        CraftRecipe = function(id, n) table.insert(P.calls, "craft " .. id .. " x" .. n) end,
        SetOnlyShowMakeableRecipes = function(on) P.makeable = on end,
        GetOnlyShowMakeableRecipes = function() return P.makeable end,
        SetRecipeItemNameFilter = function(text) P.filter = text end,
    }
    local loaded = C_AddOns.IsAddOnLoaded
    C_AddOns.IsAddOnLoaded = function(name)
        if name == "Blizzard_Professions" then return P.loaded end
        return loaded(name)
    end
    function SecondsToTime(s) return format("%d min", s / 60) end
    StaticPopup_Show = function(which, a1, _, data)
        table.insert(P.calls, "popup " .. which .. " " .. tostring(a1) .. " " .. tostring(data))
    end
    -- Blizzard_Professions: the frame, its book and crafting pages
    function P.Load()
        local f = new("Frame", UIParent, "ProfessionsFrame")
        ProfessionsFrame = f
        f.shown = false
        f.BookPage = new("Frame", f)
        f.CraftingPage = new("Frame", f)
        f.CraftingPage.shown = false
        P.loaded = true
        for _, h in ipairs(events.ADDON_LOADED or {}) do h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_Professions") end
    end
    -- ToggleProfessionsBook: the frame, on its book the first time
    function P.Toggle()
        if not P.loaded then
            P.Load()
            ProfessionsFrame.BookPage:Show()
            ProfessionsFrame.CraftingPage:Hide()
            ShowUIPanel(ProfessionsFrame)
            return
        end
        if ProfessionsFrame:IsShown() then HideUIPanel(ProfessionsFrame) else ShowUIPanel(ProfessionsFrame) end
    end
    -- the game's global, which its key and the micro button call (the
    -- window hooks it: reopened on Overview when closed there)
    function ToggleProfessionsBook() P.Toggle() end
    -- a profession's list opened (its spell, OpenTradeSkill): TRADE_SKILL_SHOW,
    -- and Blizzard turns to its crafting page
    function P.Show(line)
        if not P.loaded then P.Load() end
        P.open = line
        local f = ProfessionsFrame
        f.BookPage:Hide()
        f.CraftingPage:Show()
        ShowUIPanel(f)
        for _, h in ipairs(events.TRADE_SKILL_SHOW or {}) do h.scripts.OnEvent(h, "TRADE_SKILL_SHOW") end
        for _, h in ipairs(events.TRADE_SKILL_LIST_UPDATE or {}) do h.scripts.OnEvent(h, "TRADE_SKILL_LIST_UPDATE") end
    end
end

-- ------------------------------------------------------------ the NPC
-- Blizzard's three conversation frames, and the APIs our pages read: a
-- gossip of text, a quest each way and two options; the quest pages; a
-- vendor of three (one an extended cost, one above the high price), two
-- bought back, a repair bill and two grey items in the bags. Every act is
-- logged in npcWorld.calls. Only for the npc pass.
local npcWorld
if pass.npc or pass.bank then
    npcWorld = { calls = {}, combat = false }
    local W = npcWorld
    local function called(...)
        local parts = {}
        for i = 1, select("#", ...) do table.insert(parts, tostring((select(i, ...)))) end
        table.insert(W.calls, table.concat(parts, " "))
    end
    W.called = called
    for _, n in ipairs({ "GossipFrame", "QuestFrame", "MerchantFrame" }) do
        local f = new("Frame", UIParent, n)
        f.shown = false
    end
    MerchantFrame.selectedTab = 1
    -- the shared quest info: a rewards frame of its own, shown by Blizzard on
    -- QUEST_ITEM_UPDATE whether or not QuestInfo_Display took it in
    QuestInfoRewardsFrame = new("Frame", nil, "QuestInfoRewardsFrame")
    QuestInfoRewardsFrame.shown = false
    QuestInfoFrame = new("Frame", nil, "QuestInfoFrame")
    QuestInfoFrame.rewardsFrame = QuestInfoRewardsFrame
    function QuestInfo_ShowRewards() QuestInfoFrame.rewardsFrame:Show() end
    -- its panels, shown by its own handlers (QUEST_DETAIL, QUEST_COMPLETE)
    for _, n in ipairs({ "QuestFrameDetailPanel", "QuestFrameRewardPanel" }) do
        _G[n] = new("Frame", _G.QuestFrame, n)
        _G[n].shown = false
    end
    W.gossip = { text = "Who is this shaman who goes before the Court?",
        active = { { title = "WANTED: Gath'Ilzogg", questID = 201, isComplete = true } },
        available = { { title = "Messenger to Westfall", questID = 202, frequency = 1 } },
        options = { { name = "Let me browse your goods.", icon = 132060, gossipOptionID = 302, orderIndex = 1 },
            { name = "I would like to train.", icon = 132058, gossipOptionID = 301, orderIndex = 0 } } }
    C_GossipInfo = {
        GetText = function() return W.gossip.text end,
        GetActiveQuests = function() return W.gossip.active end,
        GetAvailableQuests = function() return W.gossip.available end,
        GetOptions = function() local o = {} for i, v in ipairs(W.gossip.options) do o[i] = v end return o end,
        SelectOption = function(id) called("SelectOption", id) end,
        SelectActiveQuest = function(id) called("SelectActiveQuest", id) end,
        SelectAvailableQuest = function(id) called("SelectAvailableQuest", id) end,
        CloseGossip = function() called("CloseGossip"); GossipFrame:Hide() end,
    }
    -- the quest pages
    W.quest = { title = "Solomon's Law", text = "Bring me the pendants.", objectives = "Turn in 10 pendants.",
        progress = "Have you the pendants?", reward = "You have done well.", completable = false,
        required = 1, choices = 2, rewards = 1, money = 1550, xp = 450, auto = false }
    local Q = W.quest
    function GetGreetingText() return "Greetings, traveller." end
    function GetNumActiveQuests() return 1 end
    function GetNumAvailableQuests() return 1 end
    function GetActiveTitle() return "Solomon's Law" end
    function GetAvailableTitle() return "Look to the Stars" end
    function GetActiveQuestID() return 203 end
    function GetAvailableQuestInfo() return false, 0 end
    function SelectActiveQuest(i) called("SelectActiveQuest(i)", i) end
    function SelectAvailableQuest(i) called("SelectAvailableQuest(i)", i) end
    -- an empty quest log, so the tracker is built and can be covered
    C_QuestLog = C_QuestLog or {}
    C_QuestLog.IsComplete = C_QuestLog.IsComplete or function() return false end
    C_QuestLog.GetInfo = C_QuestLog.GetInfo or function() end
    C_QuestLog.GetNumQuestLogEntries = C_QuestLog.GetNumQuestLogEntries or function() return 0 end
    C_Timer = C_Timer or { After = function() end }
    C_Timer.NewTicker = C_Timer.NewTicker or function() end
    function GetTitleText() return Q.title end
    function GetQuestText() return Q.text end
    function GetObjectiveText() return Q.objectives end
    function GetProgressText() return Q.progress end
    function GetRewardText() return Q.reward end
    function GetNumQuestItems() return Q.required end
    function GetQuestMoneyToGet() return 0 end
    function GetNumQuestChoices() return Q.choices end
    function GetNumQuestRewards() return Q.rewards end
    function GetRewardMoney() return Q.money end
    function GetRewardXP() return Q.xp end
    function GetQuestItemInfo(kind, i) return kind .. i, "icon-" .. kind .. i, kind == "required" and 10 or 1, 2, true end
    function IsQuestCompletable() return Q.completable end
    function QuestGetAutoAccept() return Q.auto end
    function AcceptQuest() called("AcceptQuest") end
    function AcknowledgeAutoAcceptQuest() called("AcknowledgeAutoAcceptQuest") end
    function DeclineQuest() called("DeclineQuest") end
    function CompleteQuest() called("CompleteQuest") end
    function GetQuestReward(i) called("GetQuestReward", i) end
    function CloseQuest() called("CloseQuest"); QuestFrame:Hide() end
    -- the vendor
    W.items = { { name = "Mining Pick", texture = 1, price = 81, stackCount = 1, numAvailable = -1, isUsable = true },
        { name = "Elemental Flux", texture = 2, price = 1500, stackCount = 5, numAvailable = 3, isUsable = true,
            hasExtendedCost = true },
        -- not cached yet: no name, and no link
        { texture = 4, price = 125, stackCount = 5, numAvailable = -1, isUsable = true },
        { name = "Swift Mount", texture = 3, price = 2000000, stackCount = 1, numAvailable = -1, isUsable = false } }
    W.buyback = { { "Linen Cloth", 4, 13, 20 }, { "Broken Fang", 5, 7, 1 } }
    W.repair, W.canRepair, W.guild, W.money = 104, true, false, 23655
    C_MerchantFrame = { GetItemInfo = function(i) return W.items[i] end }
    function GetMerchantNumItems() return #W.items end
    function GetMerchantItemLink(i) return W.items[i].name and "|Hitem:" .. (900 + i) .. "|h" or nil end
    function GetMerchantItemMaxStack(i) return i == 2 and 20 or 1 end
    function GetMerchantItemCostInfo(i) return i == 2 and 1 or 0 end
    function GetMerchantItemCostItem() return "icon-mark", 2 end
    function BuyMerchantItem(i, n) called("BuyMerchantItem", i, n) end
    function GetNumBuybackItems() return #W.buyback end
    function GetBuybackItemInfo(i) local b = W.buyback[i] return b[1], b[2], b[3], b[4], nil, true end
    function BuybackItem(i) called("BuybackItem", i) end
    function CanMerchantRepair() return W.canRepair end
    function CanGuildBankRepair() return W.guild end
    function GetRepairAllCost() return W.repair, W.repair > 0 end
    function RepairAllItems(guild) called("RepairAllItems", guild) end
    function GetMoney() return W.money end
    function CloseMerchant() called("CloseMerchant"); MerchantFrame:Hide() end
    function IsModifiedClick(action) return W.modified == action end
    function ChatEdit_GetActiveWindow() return W.chatOpen end
    function ChatEdit_InsertLink(l) called("ChatEdit_InsertLink", l) end
    function DressUpItemLink(l) called("DressUpItemLink", l) end
    -- two grey items in the backpack, one that sells for nothing
    W.bag = { [1] = { itemID = 701, quality = 0, stackCount = 3 }, [2] = { itemID = 702, quality = 0, stackCount = 1 },
        [3] = { itemID = 703, quality = 0, hasNoValue = true }, [4] = { itemID = 704, quality = 2 },
        [5] = { itemID = 705, quality = 3, stackCount = 2, itemName = "Star Ruby", iconFileID = 55, hyperlink = "ruby" },
        [6] = { itemID = 706, quality = 1 } }      -- the vendor buys it for nothing
    C_Container = pass.bank and C_Container or {     -- the bank's pass keeps the bags'
        GetContainerNumSlots = function(bag) return bag == 0 and 6 or 0 end,
        GetContainerNumFreeSlots = function() return 0 end,
        GetContainerItemInfo = function(bag, slot) return bag == 0 and W.bag[slot] or nil end,
        UseContainerItem = function(bag, slot) called("UseContainerItem", bag, slot) end,
    }
    C_Item = C_Item or {}
    C_Item.GetItemInfo = function(id)
        if type(id) == "string" then return "x", id, id:match("901") and 1 or 3 end
        return "junk" .. id, nil, 0, nil, nil, nil, nil, nil, nil, nil, id == 701 and 25 or id == 705 and 400 or id == 706 and 0 or 10
    end
    ITEM_QUALITY_COLORS = { [1] = { r = 1, g = 1, b = 1 }, [2] = { r = 0.1, g = 1, b = 0 }, [3] = { r = 0, g = 0.44, b = 0.87 } }
    function GameTooltip:SetMerchantItem(i) self.item = "merchant" .. i end
    function GameTooltip:SetBuybackItem(i) self.item = "buyback" .. i end
    function GameTooltip:SetBagItem(bag, slot) self.item = "bag" .. bag .. ":" .. slot end
    function GameTooltip:SetQuestItem(kind, i) self.item = kind .. i end
    -- the trainer: two to learn (one beyond your money), one not yet (level
    -- 40, a skill and a rank before it), one known, flat as Forever lists
    -- them. The game's filter decides which it lists; training one makes it
    -- known. ClassTrainerFrame comes only with Blizzard_TrainerUI. Each
    -- has its skill line, but Blink, which has none (Other).
    W.services = {
        { name = "Fireball", rank = "Rank 2", category = "available", cost = 100, desc = "Hurls a fiery ball.",
            line = "Fire" },
        { name = "Blink", rank = "", category = "available", cost = 400 },
        { name = "Frost Armor", rank = "Rank 2", category = "available", cost = 150, line = "Frost" },
        { name = "Pyroblast", rank = "Rank 1", category = "available", cost = 50000, line = "Fire" },
        { name = "Fire Ward", rank = "", category = "unavailable", cost = 200, level = 40, line = "Fire",
            skill = { "Fire", 50, false }, abilities = { { "Fireball (Rank 3)", false }, { "Arcane Mind", true } } },
        { name = "Frostbolt", rank = "Rank 1", category = "used", cost = 0, line = "Frost" },
    }
    W.tfilter = { available = true, unavailable = true, used = true }
    local function listed()
        local out = {}
        for _, v in ipairs(W.services) do
            if W.tfilter[v.category] then table.insert(out, v) end
        end
        return out
    end
    function GetNumTrainerServices() return #listed() end
    -- the NPC's tooltip: its name, then its trade or (none) its level
    W.trade = nil
    C_TooltipInfo = C_TooltipInfo or {}
    C_TooltipInfo.GetUnit = function(unit)
        if unit ~= "npc" then return end
        return { lines = { { leftText = UnitName("npc") }, { leftText = W.trade or "Level 30" } } }
    end
    -- Forever's order: name, type, icon, level, rank
    function GetTrainerServiceInfo(i)
        local v = listed()[i]
        if v then return v.name, v.category, "icon-" .. v.name, v.level or 0, v.rank or "" end
    end
    function GetTrainerServiceCost(i) return listed()[i].cost end
    function GetTrainerServiceDescription(i) return listed()[i].desc end
    function GetTrainerServiceSkillLine(i) return listed()[i].line or "" end
    function GetTrainerServiceLevelReq(i) return listed()[i].level or 0 end
    function GetTrainerServiceSkillReq(i) local k = listed()[i].skill if k then return k[1], k[2], k[3] end end
    function GetTrainerServiceNumAbilityReq(i) return #(listed()[i].abilities or {}) end
    function GetTrainerServiceAbilityReq(i, j) local a = listed()[i].abilities[j] return a[1], a[2] end
    function GetTrainerGreetingText() return "Hello, mage." end
    function GetTrainerServiceTypeFilter(t) return W.tfilter[t] end
    -- the game's own check: on/off is a boolean
    function SetTrainerServiceTypeFilter(t, on)
        if type(on) ~= "boolean" then error("Missing on/off parameter in SetTrainerServiceTypeFilter", 2) end
        W.tfilter[t] = on
        called("SetTrainerServiceTypeFilter", t, on)
    end
    function ExpandTrainerSkillLine(i) called("ExpandTrainerSkillLine", i) end
    function BuyTrainerService(i)
        local v = listed()[i]
        called("BuyTrainerService", i, v.name)
        v.category = "used"
    end
    function CloseTrainer() called("CloseTrainer"); ClassTrainerFrame:Hide() end
    function GameTooltip:SetTrainerService(i) self.item = "trainer" .. i end
    -- Blizzard_TrainerUI's own show: the panel, then the trainer closed
    -- at once if the frame is not visible (a frame under a hidden parent)
    function W.ShowTrainer()
        ClassTrainerFrame:Show()
        if not ClassTrainerFrame:IsVisible() then CloseTrainer() end
    end
    function W.LoadTrainer()
        if ClassTrainerFrame then return end
        local f = new("Frame", UIParent, "ClassTrainerFrame")
        f.shown = false
        for _, h in ipairs(events.ADDON_LOADED or {}) do h.scripts.OnEvent(h, "ADDON_LOADED", "Blizzard_TrainerUI") end
    end
    -- the flight map: Forever's TaxiFrame, there from the start. Ironforge
    -- is here; Algaz sits on it (pushed off); Menethil one hop; Sentinel
    -- Hill two, through distant Darkshire, and beyond your money; Aerie
    -- Peak out of reach, on Darkshire (a distant node pushes no near one);
    -- a seventh is no node at all.
    local taxi = new("Frame", UIParent, "TaxiFrame")
    taxi.shown = false
    W.nodes = {
        { name = "Ironforge", kind = "CURRENT", x = 0.5, y = 0.5 },
        { name = "Menethil Harbor", kind = "REACHABLE", x = 0.3, y = 0.6, cost = 5000, legs = { { 1, 2 } } },
        { name = "Sentinel Hill", kind = "REACHABLE", x = 0.2, y = 0.1, cost = 10500, legs = { { 1, 4 }, { 4, 3 } } },
        { name = "Darkshire", kind = "DISTANT", x = 0.6, y = 0.2 },
        { name = "Aerie Peak", kind = "UNREACHABLE", x = 0.605, y = 0.205 },
        { name = "Algaz Station", kind = "REACHABLE", x = 0.505, y = 0.505, cost = 800, legs = { { 1, 6 } } },
        { name = "Nowhere", kind = "NONE", x = 0, y = 0 },
    }
    function NumTaxiNodes() return #W.nodes end
    function TaxiNodeName(i) return W.nodes[i].name end
    function TaxiNodeGetType(i) return W.nodes[i].kind end
    function TaxiNodePosition(i) return W.nodes[i].x, W.nodes[i].y end
    -- Forever (as seen 11-16): a node's cost reads 0 until its route has been worked out, which
    -- asking for its legs does (Blizzard's tooltip does that first)
    W.routed = {}
    function TaxiNodeCost(i) return W.routed[i] and W.nodes[i].cost or 0 end
    function GetNumRoutes(i)
        W.routed[i] = true
        return #(W.nodes[i].legs or {})
    end
    function TaxiGetNodeSlot(i, leg, src) return W.nodes[i].legs[leg][src and 1 or 2] end
    function TaxiIsDirectFlight(i) return #(W.nodes[i].legs or {}) == 1 end
    function TakeTaxiNode(i) called("TakeTaxiNode", i, W.nodes[i].name) end
    function SetTaxiMap(t) t:SetTexture("taxi-map"); called("SetTaxiMap") end
    -- the game: closing fires TAXIMAP_CLOSED, on which Blizzard hides its frame
    function CloseTaxiMap()
        called("CloseTaxiMap")
        if TaxiFrame.shown then TaxiFrame:Hide() end
    end
    ERR_TAXINOPATHS = "You know no flight paths connected to this one."
    UIErrorsFrame = new("Frame", UIParent, "UIErrorsFrame")
    function UIErrorsFrame:AddMessage(m) called("error", m) end
    W.tip = {}
    function GameTooltip:AddLine(t) table.insert(W.tip, tostring(t)) end
end

-- ------------------------------------------------------------ the mailbox
-- Blizzard's MailFrame and the mail API over six letters: cloth from a
-- friend (two items, unread), an auction's money, a COD order, a game
-- master's gift, a letter of words only, and one that came back. A take
-- happens at once but answers (MAIL_INBOX_UPDATE, MAIL_SUCCESS, or
-- MAIL_FAILED with the bags full) only on mailWorld.Answer(); until then a
-- command is pending. mailWorld.busy refuses that many commands outright
-- (MAIL_FAILED, no item named); an item in mailWorld.kept is refused by name.
-- Every act is logged in mailWorld.calls.
local mailWorld
if pass.mail then
    mailWorld = { calls = {}, free = 10, money = 23655, send = {}, tickers = {} }
    local M = mailWorld
    local function called(...)
        local parts = {}
        for i = 1, select("#", ...) do table.insert(parts, tostring((select(i, ...)))) end
        table.insert(M.calls, table.concat(parts, " "))
    end
    MailFrame = new("Frame", UIParent, "MailFrame")
    MailFrame.shown = false
    function M.Fresh()
        M.inbox = {
            { sender = "Thalric", subject = "Spare cloth", money = 0, days = 9.5, reply = true, body = "Here is the cloth.",
                items = { { "Linen Cloth", 2589, "icon-linen", 20 }, { "Wool Cloth", 2592, "icon-wool", 5 } } },
            { sender = "Alliance Auction House", subject = "Auction successful: Linen Cloth", money = 12000, days = 29,
                read = true,
                canDelete = true },
            { sender = "Okun", subject = "Your order", money = 0, cod = 10000, days = 2.4, reply = true,
                items = { { "Heavy Leather", 4234, "icon-leather", 10 } } },
            { sender = "Blizzard", subject = "Welcome", money = 500, days = 1.5, gm = true, read = true, canDelete = true },
            { sender = "Mira", subject = "Hello", money = 0, days = 0.5, read = true, reply = true,
                body = "Just saying hello." },
            { sender = "Thalen", subject = "Back to you", money = 300, days = 20, returned = true },
        }
        M.pending, M.answers, M.busy, M.kept = false, {}, 0, {}
    end
    M.Fresh()
    local function count(l)
        local n = 0
        for a = 1, 16 do if l.items and l.items[a] then n = n + 1 end end
        return n
    end
    -- a letter emptied of all it held, and that the game may delete, goes
    local function emptied(i)
        local l = M.inbox[i]
        if l and l.canDelete and l.money == 0 and count(l) == 0 then table.remove(M.inbox, i) end
    end
    function GetInboxNumItems() return #M.inbox, M.total or #M.inbox end
    function GetInboxHeaderInfo(i)
        local l = M.inbox[i]
        if not l then return end
        local n = count(l)
        return "pkg", "icon-letter" .. i, l.sender, l.subject, l.money, l.cod or 0, l.days, n > 0 and n or nil,
            l.read or false, l.returned or false, false, l.reply or false, l.gm or false
    end
    function GetInboxText(i) M.inbox[i].read = true return M.inbox[i].body end
    function GetInboxItem(i, a)
        local it = M.inbox[i] and M.inbox[i].items and M.inbox[i].items[a]
        if it then return it[1], it[2], it[3], it[4] end
    end
    function InboxItemCanDelete(i) return M.inbox[i].canDelete or false end
    local function command(name, answer)
        called(name)
        M.pending = true
        table.insert(M.answers, answer)
    end
    -- the mailbox busy: the command refused, nothing done
    local function busy(name)
        if M.busy == 0 then return end
        M.busy = M.busy - 1
        command(name .. " (refused)", { "MAIL_FAILED" })
        return true
    end
    function TakeInboxMoney(i)
        local l = M.inbox[i]
        if busy("TakeInboxMoney " .. i) then return end
        command("TakeInboxMoney " .. i .. " " .. l.money, "MAIL_SUCCESS")
        M.money, l.money = M.money + l.money, 0
        emptied(i)
    end
    function TakeInboxItem(i, a)
        local l = M.inbox[i]
        if busy("TakeInboxItem " .. i .. " " .. a) then return end
        if M.free == 0 then return command("TakeInboxItem " .. i .. " " .. a .. " (bags full)", "MAIL_FAILED") end
        if M.kept[l.items[a][2]] then
            return command("TakeInboxItem " .. i .. " " .. a .. " (kept)", { "MAIL_FAILED", l.items[a][2] })
        end
        command("TakeInboxItem " .. i .. " " .. a, "MAIL_SUCCESS")
        l.items[a], M.free = nil, M.free - 1
        if (l.cod or 0) > 0 then M.money, l.cod = M.money - l.cod, 0 end
        emptied(i)
    end
    function AutoLootMailItem(i) called("AutoLootMailItem", i) end
    function ReturnInboxItem(i) called("ReturnInboxItem", i) table.remove(M.inbox, i) end
    function DeleteInboxItem(i) called("DeleteInboxItem", i) table.remove(M.inbox, i) end
    -- the game's answer to the command waiting: the inbox drawn again, then the outcome
    function M.Answer()
        local e = table.remove(M.answers, 1)
        M.pending = #M.answers > 0
        if type(e) ~= "table" then e = { e } end
        for _, f in ipairs(events.MAIL_INBOX_UPDATE or {}) do f.scripts.OnEvent(f, "MAIL_INBOX_UPDATE") end
        for _, f in ipairs(events[e[1]] or {}) do f.scripts.OnEvent(f, e[1], e[2]) end
    end
    C_Mail = { IsCommandPending = function() return M.pending end,
        SetOpeningAll = function(on) called("SetOpeningAll", on) end }
    function CloseMail() called("CloseMail") MailFrame:Hide() end
    function GetSendMailItem(i)
        local v = M.send[i]
        if v then return v[1], v[2], v[3], v[4] end
    end
    function GetSendMailPrice()
        local n = 0
        for i = 1, 12 do if M.send[i] then n = n + 1 end end
        return 30 * math.max(1, n)
    end
    -- an item on the cursor goes in; with clear, or nothing on the cursor, it comes back
    function ClickSendMailItemButton(i, clear)
        called("ClickSendMailItemButton", i, clear)
        local held = GetCursorInfo()
        if not clear and type(held) == "table" and held[1] == "item" then
            M.send[i] = { "Item" .. held[2], held[2], "icon-" .. held[2], 1 }
            ClearCursor()
        elseif clear or not held then
            M.send[i] = nil
        end
    end
    function ClearSendMail() called("ClearSendMail") M.send = {} end
    function SetSendMailMoney(c) called("SetSendMailMoney", c) end
    function SetSendMailCOD(c) called("SetSendMailCOD", c) end
    function SendMail(to, subject, body) called("SendMail", to, subject, body) end
    function SetSendMailShowing(on) called("SetSendMailShowing", on) end
    function GetRealmName() return "Nordanaar" end
    -- at a mailbox the "npc" is the mailbox, by that name
    local unitName = UnitName
    function UnitName(u) if u == "npc" then return "Mailbox" end return unitName(u) end
    -- the game's names for a letter: an alt never played since, a friend
    M.known = { "Ahry", "Aeryn", "Thalric" }
    function GetAutoCompleteResults(text, n)
        local out = {}
        for _, who in ipairs(M.known) do
            if who:lower():sub(1, #text) == text:lower() and #out < n then table.insert(out, { name = who, priority = 1 }) end
        end
        return out
    end
    function GetMoney() return M.money end
    MAIL_REPLY_PREFIX = "RE:"
    C_Container = C_Container or {}
    C_Container.CalculateTotalNumberOfFreeBagSlots = function() return M.free end
    C_Timer = C_Timer or { After = function() end }
    C_Timer.NewTicker = function(_, fn)
        local t = { fn = fn }
        function t.Cancel() t.cancelled = true end
        table.insert(M.tickers, t)
        return t
    end
    -- the ticker's beats, as many as asked, time moving on with them
    function M.Tick(n)
        for _ = 1, n or 1 do
            now = now + 0.15
            for _, t in ipairs(M.tickers) do if not t.cancelled then t.fn() end end
        end
    end
end

-- ------------------------------------------------------------ the group finder
if pass.lfg or pass.cdm or pass.cc then (function()
    -- Forever's group finder, shaped on Blizzard_GroupFinder_VanillaStyle's calls
    lfgWorld = { calls = {}, cvars = {} }
    local W = lfgWorld
    local function called(s) table.insert(W.calls, s) end
    local function ids(list)
        local out = {}
        for _, v in ipairs(list or {}) do table.insert(out, tostring(v)) end
        return table.concat(out, ",")
    end
    W.cats = { { 2, "Dungeons" }, { 116, "Quests & Zones" }, { 118, "Battlegrounds" }, { 120, "Custom" } }
    -- { id, name, min, max, size, activity group }
    W.acts = {
        [2] = { { 798, "Wailing Caverns", 17, 24, 5, 10 }, { 796, "The Deadmines", 15, 25, 5, 10 },
            { 800, "Shadowfang Keep", 22, 30, 5, 10 }, { 802, "Scarlet Monastery", 28, 38, 5, 10 },
            { 850, "Onyxia's Lair", 60, 60, 40, 11 } },
        [116] = { { 900, "Westfall", 10, 20, 5, 0 } }, [118] = {}, [120] = {},
    }
    W.groups = { [10] = { "Dungeons", 1 }, [11] = { "Raids", 2 } }
    local byAct = {}
    for cat, list in pairs(W.acts) do
        for _, a in ipairs(list) do
            byAct[a[1]] = { fullName = a[2], minLevelSuggestion = a[3], maxLevelSuggestion = a[4], maxNumPlayers = a[5],
                groupFinderActivityGroupID = a[6], categoryID = cat }
        end
    end
    local function person(name, level, file, className, role, roles, leader)
        return { name = name, level = level, classFilename = file, className = className, assignedRole = role,
            lfgRoles = roles, isLeader = leader }
    end
    local function counts(t, h, d)
        return { TANK_REMAINING = t, HEALER_REMAINING = h, DAMAGER_REMAINING = d }
    end
    W.results = {
        [11] = { info = { searchResultID = 11, activityIDs = { 796 }, leaderName = "Thalric", numMembers = 3, age = 120,
                comment = "need a healer, then go", generalPlaystyle = 2, voiceMode = 2, newPlayerFriendly = true },
            people = { person("Thalric", 21, "WARRIOR", "Warrior", "TANK", { tank = true }, true),
                -- (2026-11-27) a name too long for the room before the level
                person("Wennabelladonna Starwhisper", 20, "MAGE", "Mage", "DAMAGER", { dps = true }),
                person("Corvo", 22, "ROGUE", "Rogue", "DAMAGER", { dps = true }) }, counts = counts(0, 1, 0) },
        [12] = { info = { searchResultID = 12, activityIDs = { 800 }, leaderName = "Mirae", numMembers = 2, age = 300,
                comment = "LFM tank & dps", generalPlaystyle = 3, voiceMode = 0, newPlayerFriendly = false },
            people = { person("Mirae", 24, "MAGE", "Mage", "DAMAGER", { dps = true }, true),
                person("Osric", 23, "PRIEST", "Priest", "HEALER", { healer = true }) }, counts = counts(1, 0, 2) },
        [13] = { info = { searchResultID = 13, activityIDs = { 798, 796 }, leaderName = "Brakka", numMembers = 1,
                age = 7200, comment = "", generalPlaystyle = 1, voiceMode = 0, newPlayerFriendly = false },
            people = { person("Brakka", 19, "SHAMAN", "Shaman", "NONE", { healer = true, dps = true }, true) },
            counts = counts(1, 0, 3) },
        [14] = { info = { searchResultID = 14, activityIDs = { 800 }, leaderName = "Ilrana", numMembers = 1, age = 60,
                comment = "heals for SFK", generalPlaystyle = 4, voiceMode = 1, newPlayerFriendly = false },
            people = { person("Ilrana", 22, "PRIEST", "Priest", "NONE", { healer = true }, true) },
            counts = counts(1, 0, 3) },
    }
    W.order = { 12, 11, 13, 14 }
    W.roles = { tank = false, healer = true, dps = false }
    if lfgRetail then PVEFrame = CreateFrame("Frame", "PVEFrame", UIParent) end
    Enum = Enum or {}
    Enum.LFGEntryGeneralPlaystyle = { None = 0, Learning = 1, FunRelaxed = 2, FunSerious = 3, Expert = 4 }
    Enum.LFGEntryVoiceMode = { None = 0, Legacy = 1, Discord = 2, Custom = 3 }
    Enum.SocialWhoOrigin = { Unknown = 0, Social = 1, Chat = 2, Item = 3 }
    Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3 }
    function GetCVarBool(k) return W.cvars[k] == "1" end
    function SetCVar(k, v)
        called("cvar " .. k .. "=" .. tostring(v))
        W.cvars[k] = tostring(v)
    end
    C_LFGList = {
        GetAvailableCategories = function()
            local out = {}
            for _, c in ipairs(W.cats) do table.insert(out, c[1]) end
            return out
        end,
        GetLfgCategoryInfo = function(id)
            for _, c in ipairs(W.cats) do if c[1] == id then return { name = c[2] } end end
        end,
        GetAvailableActivities = function(cat)
            local out = {}
            for _, a in ipairs(W.acts[cat] or {}) do table.insert(out, a[1]) end
            return out
        end,
        GetActivityInfoTable = function(id) return byAct[id] end,
        GetActivityGroupInfo = function(g)
            local x = W.groups[g]
            if x then return x[1], x[2] end
        end,
        -- Search(categoryID [, filter, preferredFilters, languageFilter, crossFactionListings, advancedFilter,
        -- activityIDs]): numbers where numbers go, or it raises
        Search = function(cat, filter, preferred, language, cross, advanced, activityIDs)
            if type(cat) ~= "number" or filter ~= nil and type(filter) ~= "number"
                or preferred ~= nil and type(preferred) ~= "number" then
                error("bad argument #2 to '?' (outside of expected range 0 to 4294967295)")
            end
            called("search " .. cat .. " [" .. ids(activityIDs) .. "]")
        end,
        GetSearchResults = function() return #W.order, W.order end,
        GetSearchResultInfo = function(id) return W.results[id] and W.results[id].info end,
        GetSearchResultLeaderInfo = function(id) return W.results[id] and W.results[id].people[1] end,
        GetSearchResultPlayerInfo = function(id, i) return W.results[id] and W.results[id].people[i] end,
        GetSearchResultMemberCounts = function(id) return W.results[id] and W.results[id].counts end,
        HasActiveEntryInfo = function() return W.entry ~= nil end,
        GetActiveEntryInfo = function() return W.entry end,
        GetApplicants = function() return W.applicants or {} end,
        -- the note is not passed: the game reads it from its own box
        CreateListing = function(t)
            if type(t) ~= "table" or not t.generalPlaystyle then error("GROUP_FINDER_PLAYSTYLE_REQUIRED") end
            local note = LFGListingComment and LFGListingComment.EditBox:GetText() or ""
            called(string.format("create [%s] style=%s voice=%s new=%s note=%q", ids(t.activityIDs),
                tostring(t.generalPlaystyle), tostring(t.voiceMode), tostring(t.newPlayerFriendly), note))
            W.entry = { activityIDs = t.activityIDs, duration = 0, generalPlaystyle = t.generalPlaystyle,
                voiceMode = t.voiceMode, newPlayerFriendly = t.newPlayerFriendly, comment = note }
        end,
        UpdateListing = function(t)
            called(string.format("update [%s] style=%s voice=%s new=%s", ids(t.activityIDs),
                tostring(t.generalPlaystyle), tostring(t.voiceMode), tostring(t.newPlayerFriendly)))
            W.entry.activityIDs, W.entry.voiceMode, W.entry.newPlayerFriendly = t.activityIDs, t.voiceMode,
                t.newPlayerFriendly
        end,
        RemoveListing = function()
            called("remove")
            W.entry = nil
        end,
    }
    -- the game answers a SetRoles later (LFG_LIST_ROLE_UPDATE): GetRoles
    -- says the old roles until the test answers (W.asked -> W.roles)
    W.saved = { tank = false, healer = true, dps = false }
    W.roles = W.saved
    C_LFGListRoles = {
        GetSavedRoles = function() return W.saved end,
        GetRoles = function() return W.roles end,
        SetRoles = function(r)
            called(string.format("roles t=%s h=%s d=%s", tostring(r.tank), tostring(r.healer), tostring(r.dps)))
            W.asked = { tank = r.tank, healer = r.healer, dps = r.dps }
            table.insert(W.sent, W.asked)
        end,
    }
    W.sent = {}
    -- this class cannot tank
    C_LFGList.GetAvailableRoles = function() return false, true, true end
    -- the game's timers, run by the test
    W.timers = {}
    C_Timer = C_Timer or {}
    C_Timer.After = function(_, fn) table.insert(W.timers, fn) end
    function GetGeneralPlaystyleString(v)
        return ({ "Learning", "Relaxed", "Competitive", "Carry Offered" })[v]
    end
    function UnitGroupRolesAssigned() return W.groupRole or "NONE" end
    function UnitSetRole(_, role)
        called("set role " .. role)
        W.groupRole = role
    end
    function ShowUIPanel(f) f:Show() end
    function HideUIPanel(f) f:Hide() end
    C_AddOns.IsAddOnLoaded = function() return false end
    C_AddOns.LoadAddOn = function(name) called("load " .. name) end
    if not lfgRetail then
        LFGParentFrame = CreateFrame("Frame", "LFGParentFrame", UIParent)
        LFGParentFrame:Hide()
        function ToggleLFGParentFrame()
            if LFGParentFrame:IsShown() then HideUIPanel(LFGParentFrame) else ShowUIPanel(LFGParentFrame) end
        end
        -- Blizzard's note box (a secure reference) and its own Who tab
        LFGListingComment = CreateFrame("ScrollFrame", "LFGListingComment", LFGParentFrame)
        LFGListingComment.EditBox = CreateFrame("EditBox", nil, LFGListingComment)
        for _, k in ipairs({ "TopLeftTex", "TopRightTex", "TopTex", "BottomLeftTex", "BottomRightTex",
            "BottomTex", "LeftTex", "RightTex", "MiddleTex" }) do
            LFGListingComment[k] = LFGListingComment:CreateTexture(nil, "BACKGROUND")
        end
        LFGWhoListFrame = CreateFrame("Frame", "LFGWhoListFrame", LFGParentFrame)
        LFGWhoListFrame:Hide()
        -- the game's tab choice (SharedXML): what /who's answer calls on theirs
        PanelTemplates_SetTab = PanelTemplates_SetTab or function(f, id) f.selectedTab = id end
        -- Blizzard's filter: the suggested range near your level, or all of them
        function LFGUtil_GetFilteredActivities(cat)
            local out = {}
            for _, a in ipairs(W.acts[cat] or {}) do
                if GetCVarBool("disableSuggestedLevelActivityFilter") or a[3] <= UnitLevel("player") + 5 then
                    table.insert(out, a[1])
                end
            end
            return out
        end
    end
    FriendsFrame = CreateFrame("Frame", "FriendsFrame", UIParent)
    FriendsFrame:Hide()
    WhoFrame = CreateFrame("Frame", "WhoFrame", FriendsFrame)
    WhoFrame:Hide()
    C_FriendList.SendWho = function(q, origin, filters)
        if filters then
            called(string.format("who %q origin=%s classes=[%s] races=[%s] zones=[%s]", q, tostring(origin),
                ids(filters.classIDs), ids(filters.raceIDs), ids(filters.uiMapIDs)))
        else
            called(string.format("who %q", q))
        end
    end
    C_FriendList.SortWho = function(mode, asc) called("sort " .. mode .. " " .. tostring(asc)) end
    C_FriendList.SetWhoToUi = function(v) called("whoToUi " .. tostring(v)) end
    C_FriendList.AddFriend = function(n) called("friend " .. n) end
    C_FriendList.GetWhoRaceFilters = function()
        return { { raceID = 1, name = "Human" }, { raceID = 7, name = "Gnome" }, { raceID = 3, name = "Dwarf" } }
    end
    local classes = { { "Warrior", "WARRIOR" }, { "Paladin", "PALADIN" }, { "Hunter", "HUNTER" }, { "Rogue", "ROGUE" },
        { "Priest", "PRIEST" }, [8] = { "Mage", "MAGE" } }
    function GetNumClasses() return 8 end
    function GetClassInfo(i)
        local c = classes[i]
        if c then return c[1], c[2], i end
    end
    C_Map = {
        GetBestMapForUnit = function() return 1436 end,
        GetMapChildrenInfo = function(top)
            if top ~= 1415 then return {} end
            return { { mapID = 1436, name = "Westfall" }, { mapID = 1429, name = "Elwynn Forest" },
                { mapID = 1433, name = "Redridge Mountains" } }
        end,
    }
    MapUtil = { GetMapParentInfo = function(_, kind) return kind == Enum.UIMapType.Continent and { mapID = 1415 } end }
    function ChatFrame_SendTell(n) called("tell " .. n) end
    C_PartyInfo = C_PartyInfo or {}
    C_PartyInfo.InviteUnit = function(n) called("invite " .. n) end
    function GetZoneText() return "Westfall" end
    function GetGuildInfo() return "Silver Hand" end
end)() end
if pass.gamemenu then (function()
    GAMEMENU_OPTIONS, BLIZZARD_STORE, ADDONS, HUD_EDIT_MODE_MENU = "Options", "Shop", "AddOns", "Edit Mode"
    GAMEMENU_SUPPORT, MACROS, LOG_OUT, EXIT_GAME, RETURN_TO_GAME = "Support", "Macros", "Log Out", "Exit Game",
        "Return to Game"
    MAINMENU_BUTTON = "Game Menu"
    if args[3] == "game" then MedalUIDB = MedalUIDB or {}; MedalUIDB.gameMenu = "game" end
    -- the docked menu's This session section, as an earlier one kept it:
    -- shown again from its chip (false), migrated to the clock's key
    MedalUIDB = MedalUIDB or { consoleProfile = "arena" }
    MedalUIDB.global = MedalUIDB.global or {}
    MedalUIDB.global.gameMenuHidden = { session = false }
    -- the game's sound CVars, as strings (the game menu's sound panel)
    gmSound = { Sound_MasterVolume = "0.65", Sound_MusicVolume = "0.7", Sound_SFXVolume = "0.9",
        Sound_AmbienceVolume = "0.4", Sound_DialogVolume = "1", Sound_EnableAllSound = "1",
        Sound_EnableMusic = "1", Sound_EnableSFX = "1", Sound_EnableAmbience = "1", Sound_EnableDialog = "1" }
    function GetCVar(k) return gmSound[k] end
    function SetCVar(k, v) gmSound[k] = tostring(v) end
    function Region:GetObjectType() return self.kind end
    function Region:IsIgnoringParentAlpha() return self.ignoreParentAlpha end
    -- every frame under UIParent, in turn, as the game's EnumerateFrames
    function EnumerateFrames(after)
        local list = {}
        local function walk(f)
            for _, c in ipairs(f.all_ or {}) do
                if c.kind ~= "Texture" and c.kind ~= "FontString" and c.kind ~= "MaskTexture" then
                    table.insert(list, c)
                    walk(c)
                end
            end
        end
        walk(UIParent)
        if not after then return list[1] end
        for i, f in ipairs(list) do if f == after then return list[i + 1] end end
    end
    gmWorld = { clicked = {}, inits = 0 }
    local W = gmWorld
    local f = CreateFrame("Frame", "GameMenuFrame", UIParent)
    f.Border = CreateFrame("Frame", nil, f)
    f.Header = CreateFrame("Frame", nil, f)
    f.NewOptionsFrame = CreateFrame("Frame", nil, f)
    f.NewOptionsFrame:Show()
    f.pool = {}
    -- Blizzard's: a pool of buttons, given out again in order each time
    function f:InitButtons()
        W.inits = W.inits + 1
        self.buttons, self.used = {}, 0
        local pad
        local function Add(text, disabled)
            self.used = self.used + 1
            local b = self.pool[self.used]
            if not b then
                b = CreateFrame("Button", nil, self)
                b.slices = b:CreateTexture(nil, "BACKGROUND")
                self.pool[self.used] = b
            end
            b:SetParent(self)
            b:SetText(text)
            b.layoutIndex, b.topPadding, pad = self.used, pad, nil
            if disabled then b:Disable() else b:Enable() end
            -- GenerateMenuCallback: the menu hidden (a hidden one is left), then the card's
            b:SetScript("OnClick", function()
                table.insert(W.clicked, text)
                HideUIPanel(self)
                if text == GAMEMENU_OPTIONS then SettingsPanel:Open()
                elseif text == ADDONS then ShowUIPanel(AddonList, nil, "GameMenuFrame") end
            end)
            b:Show()
            table.insert(self.buttons, b)
            return b
        end
        pad = nil
        Add(GAMEMENU_OPTIONS)
        Add(BLIZZARD_STORE, W.noStore)
        pad = 20
        Add(ADDONS)
        Add(HUD_EDIT_MODE_MENU)
        Add(GAMEMENU_SUPPORT)
        Add(MACROS)
        pad = 20
        Add(LOG_OUT)
        Add(EXIT_GAME)
        pad = 10
        self.closeButton = Add(RETURN_TO_GAME)
    end
    f:SetScript("OnShow", function(self) self:InitButtons() end)
    f:Hide()
    -- the panel manager: hiding a hidden panel does nothing; one shown from
    -- the menu (its context key) shows the menu again as it hides
    function ShowUIPanel(p, _, ctx)
        p.ctx = ctx
        if not p.shown then p:Show() end
    end
    function HideUIPanel(p)
        if not p.shown then return end
        p:Hide()
        local ctx = p.ctx
        p.ctx = nil
        if ctx == "GameMenuFrame" then ShowUIPanel(f) end
    end
    -- the game's Settings (HIGH, as its XML) and the AddOns list (no strata of its own)
    SettingsPanel:SetFrameStrata("HIGH")
    SettingsPanel:SetFrameLevel(5)
    function SettingsPanel:Open() ShowUIPanel(self) end
    -- Close: Escape's and its own button's; its way back is ToggleGameMenu, skipped on Close(true)
    function SettingsPanel:Close(skip)
        table.insert(W.clicked, "settings close(" .. tostring(skip) .. ")")
        HideUIPanel(self)
        if not skip then ShowUIPanel(f) end
    end
    AddonList = CreateFrame("Frame", "AddonList", UIParent)
    AddonList:SetFrameStrata("MEDIUM")
    AddonList:SetFrameLevel(3)
    AddonList:Hide()
    StaticPopup1 = CreateFrame("Frame", "StaticPopup1", UIParent)
    W.timers = {}
    C_Timer = C_Timer or {}
    C_Timer.After = function(_, fn) table.insert(W.timers, fn) end
    -- the game's Cooldown Manager answers /cdm; nothing answers /cc here
    SLASH_COOLDOWNVIEWERSETTINGS1 = "/CDM"
    SlashCmdList.COOLDOWNVIEWERSETTINGS = function(msg) table.insert(W.clicked, "ran /cdm(" .. msg .. ")") end
    -- the game's Click Cast Bindings, opened by its function, no command
    function ToggleClickBindingFrame() table.insert(W.clicked, "click bindings") end
    function UnitRace() return "Gnome" end
    C_AddOns = C_AddOns or {}
    C_AddOns.GetNumAddOns = function() return 3 end
    C_AddOns.IsAddOnLoaded = function(i) return i ~= 2 end
    -- the docked menu's people (mockup C2c): friends, a Battle.net one, the guild
    function GetGuildInfo(u) if u == "player" then return "Decimation", "Member", 3 end end
    function IsInGuild() return true end
    -- the message of the day comes by GUILD_MOTD: asking for it is blocked in game
    function GetGuildRosterMOTD() error("GetGuildRosterMOTD: blocked (ADDON_ACTION_BLOCKED)", 2) end
    -- name, level, rank, zone, online, status, class, rank index; the menu
    -- lists only the top ranks (0, 1, or named an officer's)
    harnessGuild = { { "Aldren-Realm", 60, "Officer", "Blackrock Depths", true, 0, "WARRIOR", 1 },
        { "Sorrel-Realm", 44, "Member", "Tanaris", true, 1, "DRUID", 3 },
        { "Gone-Realm", 30, "Officer", "", false, 0, "MAGE", 1 },
        { "Vela-Realm", 52, "Guild Master", "Orgrimmar", true, 2, "HUNTER", 0 },
        { "Brin-Realm", 38, "Raid Officer", "Ironforge", true, 0, "ROGUE", 2 },
        { UnitName("player") .. "-Realm", 24, "Member", "Westfall", true, 0, "MAGE", 3 } }
    function GetGuildRosterInfo(i)
        local m = harnessGuild[i]
        return m[1], m[3], m[8], m[2], m[7], m[4], "", "", m[5], m[6], m[7]
    end
    harnessFriends = { { name = "Thalen", level = 60, className = "Mage", area = "Shattrath", connected = true },
        { name = "Ylla", level = 27, className = "Rogue", area = "Duskwood", connected = true, dnd = true },
        { name = "Old", level = 12, className = "Priest", connected = false } }
    LOCALIZED_CLASS_NAMES_MALE = { MAGE = "Mage", ROGUE = "Rogue", PRIEST = "Priest", WARRIOR = "Warrior",
        DRUID = "Druid", HUNTER = "Hunter" }
    function GetNetStats() return 0, 0, 42, 48 end
    function BNGetNumFriends() return 1 end
    C_BattleNet = { GetFriendAccountInfo = function()
        return { accountName = "Kes#1", isAFK = true, gameAccountInfo = { isOnline = true, clientProgram = "WoW",
            characterName = "Kestrel", characterLevel = 60, className = "Hunter", areaName = "Orgrimmar" } }
    end }
    function ChatFrame_SendTell(n) table.insert(W.clicked, "tell " .. n) end
    function ChatFrame_SendBNetTell(n) table.insert(W.clicked, "bntell " .. n) end
    C_PartyInfo = C_PartyInfo or {}
    C_PartyInfo.InviteUnit = function(n) table.insert(W.clicked, "invite " .. n) end
    C_FriendList.ShowFriends = function() W.asked = (W.asked or "") .. "friends," end
    C_GuildInfo = C_GuildInfo or {}
    C_GuildInfo.GuildRoster = function() W.asked = (W.asked or "") .. "guild," end
end)() end

if pass.cdm or pass.cc then (function()
    if pass.cdm and args[3] == "off" then
        MedalUIDB = MedalUIDB or {}
        MedalUIDB.cdmWindow, MedalUIDB.cdmDisplay = false, false
    end
    -- (2026-12-05) the icons' times: a duration object each, set by the
    -- game's calls and evaluated by its curves at harnessCdmLeft seconds
    -- left; the curves step (the last point at or under x)
    harnessCdmLeft = 10
    C_DurationUtil = { CreateDuration = function()
        local o = {}
        function o.SetTimeFromStart(self, start, dur, rate) self.set = { start, dur, rate } end
        function o.Assign(self, other) self.set = { "object", other } end
        function o.EvaluateRemainingDuration(self, curve)
            if harnessCdmEvalFails then error("secret") end
            return curve:Evaluate(harnessCdmLeft)
        end
        return o
    end }
    local function StepCurve()
        local c = { points = {} }
        function c.SetType(self, v) self.type = v end
        function c.AddPoint(self, x, y) table.insert(self.points, { x, y }) end
        function c.Evaluate(self, x)
            local got
            for _, q in ipairs(self.points) do if x >= q[1] then got = q[2] end end
            return got
        end
        return c
    end
    C_CurveUtil = { CreateCurve = StepCurve, CreateColorCurve = StepCurve }
    -- (as the game's: a ColorMixin, here read as an array too)
    CreateColor = function(r, g, b, a)
        return { r, g, b, a, r = r, g = g, b = b, a = a, GetRGB = function(self) return self.r, self.g, self.b end }
    end
    Enum = Enum or {}
    Enum.LuaCurveType = Enum.LuaCurveType or { Linear = 0, Step = 1 }
    Enum.StatusBarTimerDirection = Enum.StatusBarTimerDirection or { ElapsedTime = 0, RemainingTime = 1 }
    function Region:GetObjectType() return self.kind end
    -- the game's pools: what they gave out, in order
    local function Pool()
        local p = { list = {} }
        function p:EnumerateActive()
            local i = 0
            return function() i = i + 1; return self.list[i] end
        end
        return p
    end
    cdmWorld = { calls = {}, Pool = Pool }
    -- the client's atlases: the alert glyphs, the visual one missing (Forever)
    C_Texture = C_Texture or {}
    local atlasInfo = C_Texture.GetAtlasInfo
    function C_Texture.GetAtlasInfo(a)
        if a == "common-icon-visual" then return nil end
        if a == "common-icon-sound" then return { width = 12, height = 12 } end
        return atlasInfo and atlasInfo(a)
    end
    function Region:SetStatusBarTexture(t) self.statusTexture = t end
    local W = cdmWorld
    -- CooldownViewerSettings: a ButtonFrameTemplate, its side tabs, its lists
    local f = CreateFrame("Frame", "CooldownViewerSettings", UIParent)
    f:SetPoint("TOPLEFT", 16, -116)
    f:SetSize(399, 609)
    for _, k in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer", "Inset" }) do
        f[k] = CreateFrame("Frame", nil, f)
        f[k]:Show()
    end
    for _, k in ipairs({ "Background", "Bg", "TopTileStreaks" }) do f[k] = f:CreateTexture(nil, "BACKGROUND") end
    f.CloseButton = CreateFrame("Button", nil, f)
    f.CloseButton.art = f.CloseButton:CreateTexture()
    f.CloseButton:SetScript("OnClick", function() f:Hide() end)
    f.TabButtons = {}
    for i, m in ipairs({ "spells", "auras", "groupBuffs" }) do
        local t = CreateFrame("Button", nil, f)
        t.displayMode = m
        for _, k in ipairs({ "Background", "Icon", "SelectedTexture", "TabGlow", "HighlightTexture" }) do
            t[k] = t:CreateTexture()
        end
        t:SetPoint("TOPLEFT", f, "TOPRIGHT", 0, -40 * i)
        t:SetScript("OnClick", function() f:SetDisplayMode(m) end)
        f.TabButtons[i] = t
    end
    local search = CreateFrame("EditBox", nil, f)
    search.Left, search.Right, search.Middle = search:CreateTexture(), search:CreateTexture(), search:CreateTexture()
    search.Instructions = search:CreateFontString()
    f.SearchBox = search
    f.SettingsDropdown = CreateFrame("Button", nil, f)
    f.SettingsDropdown.Icon = f.SettingsDropdown:CreateTexture()
    f.LayoutDropdown = CreateFrame("Button", nil, f)
    f.LayoutDropdown.Background = f.LayoutDropdown:CreateTexture()
    f.LayoutDropdown.Arrow = f.LayoutDropdown:CreateTexture()
    f.LayoutDropdown.Text = f.LayoutDropdown:CreateFontString()
    -- its menu: the game's shared one, its art and lines (lent to others after)
    local menu = CreateFrame("Frame", nil, UIParent)
    menu.bg = menu:CreateTexture(nil, "BACKGROUND")
    menu.bg:SetAtlas("common-dropdown-bg")
    menu.bg:SetAlpha(0.925)
    local function Element(kind)
        local e = CreateFrame("Button", nil, menu)
        e.text = e:CreateFontString()
        if kind == "radio" then
            e.ring = e:CreateTexture()
            e.ring:SetAtlas("common-dropdown-tickradial")
            e.tick = e:CreateTexture()
            e.tick:SetAtlas("common-dropdown-icon-radialtick-yellow")
        elseif kind == "divider" then
            e.rule = e:CreateTexture()
            e.rule:SetTexture("Interface\\Common\\UI-TooltipDivider-Transparent")
        else
            e.plus = e:CreateTexture()
            e.plus:SetAtlas("communities-icon-addchannelplus")
        end
        e.glow = e:CreateTexture(nil, "HIGHLIGHT")
        e.glow:SetAtlas("common-dropdown-highlight")
        return e
    end
    menu.radio, menu.divider, menu.new = Element("radio"), Element("divider"), Element("new")
    menu:Hide()
    W.menu = menu
    function f.LayoutDropdown:OnMenuOpened(m) self.menu = m end
    function f.LayoutDropdown:OnMenuClosed() self.menu = nil end
    function f.LayoutDropdown:OpenMenu()
        menu:Show()
        self:OnMenuOpened(menu)
    end
    function f.LayoutDropdown:CloseMenu()
        menu:Hide()
        self:OnMenuClosed(menu)
    end
    anchorCycles = true
    f.CooldownScroll = CreateFrame("ScrollFrame", nil, f)
    f.CooldownScroll.Content = CreateFrame("Frame", nil, f.CooldownScroll)
    f.CooldownScroll.Content:SetPoint("TOPLEFT")
    -- the drop marker: its glow, flat or upright, red where it cannot go
    local marker = CreateFrame("Frame", nil, f.CooldownScroll.Content)
    marker.Texture = marker:CreateTexture(nil, "ARTWORK")
    function marker:SetHorizontal() self.Texture:SetAtlas("cdm-horizontal", true) end
    function marker:SetVertical() self.Texture:SetAtlas("CDM-vertical", true) end
    function marker:SetIsLegalTarget(ok) self.Texture:SetVertexColor(ok and 1 or 1, ok and 1 or 0.1, ok and 1 or 0.1) end
    f.CooldownScroll.Content.ReorderMarker = marker
    f.ReorderMarker = marker
    function f:GetReorderTargetItem() return self.reorderTargetItem end
    -- as the game moves its marker over a target: upright beside an icon
    -- (left: before it), flat under a bar
    function f:Hover(item, before)
        self.reorderTargetItem = item
        marker:ClearAllPoints()
        if item.Bar then
            marker:SetHorizontal()
            marker:SetPoint("CENTER", item, "BOTTOM", 0, -5)
        else
            marker:SetVertical()
            marker:SetPoint("CENTER", item, before and "LEFT" or "RIGHT", before and -4 or 4, 0)
        end
        marker:Show()
    end
    -- the dragged spell: one frame, made on the first drag from its mixin
    CooldownViewerDraggedItemBaseMixin = {}
    function CooldownViewerDraggedItemBaseMixin:SetToCursor(icon)
        self.Icon:SetTexture(icon)
        self:Show()
    end
    function CooldownViewerDraggedItem_Pickup(icon)
        if not W.dragged then
            local d = CreateFrame("Frame", nil, UIParent)
            d:SetSize(38, 38)
            d.Icon = d:CreateTexture(nil, "OVERLAY", nil, 6)
            d.Icon:SetAllPoints()
            for k, v in pairs(CooldownViewerDraggedItemBaseMixin) do d[k] = v end
            W.dragged = d
        end
        W.dragged:SetToCursor(icon)
    end
    function CooldownViewerDraggedItem_SetIsLegalTarget(ok)
        if W.dragged then W.dragged.Icon:SetVertexColor(1, ok and 1 or 0.1, ok and 1 or 0.1) end
    end
    f.GroupBuffFilter = CreateFrame("Frame", nil, f)
    local undo = CreateFrame("Button", nil, f)
    undo.Left = undo:CreateTexture()
    undo.text = undo:CreateFontString()
    function undo:GetFontString() return self.text end
    -- UIButtonMixin: its words set again on hover, leave, enable and disable,
    -- and the button fitted to them
    function undo:RunCustomTextFormatter() self:SetWidth(150) end
    undo:SetScript("OnEnter", function(self) self:RunCustomTextFormatter() end)
    undo:SetScript("OnLeave", function(self) self:RunCustomTextFormatter() end)
    undo:Disable()
    f.UndoButton = undo
    f.categoryPool = Pool()
    -- its categories, built again on each layout: pooled, so a frame given
    -- out again may hold another section
    Enum = Enum or {}
    Enum.CooldownViewerCategory = { Essential = 0, Utility = 1, TrackedBuff = 2, TrackedBar = 3,
        HiddenActive = 4, HiddenPassive = 5 }
    local CAT = Enum.CooldownViewerCategory
    local NAMES = { "Frost Nova", "Blink", "Ice Block", "Arcane Intellect", "Slow Fall" }
    local cats = {}
    local function Category(i, name, n, id, bars)
        local c = cats[i]
        if not c then
            c = CreateFrame("Frame", nil, f.CooldownScroll.Content)
            c.Header = CreateFrame("Button", nil, c)
            for _, k in ipairs({ "Left", "Right", "Middle", "HighlightLeft", "HighlightRight", "HighlightMiddle" }) do
                c.Header[k] = c.Header:CreateTexture()
            end
            c.Header.Name = c.Header:CreateFontString()
            c.Header:SetPoint("TOPLEFT", c, "TOPLEFT")
            c.Header:SetPoint("TOPRIGHT", c, "TOPRIGHT")
            c.Header:SetHeight(22)
            c.Container = CreateFrame("Frame", nil, c)
            c.Container:SetPoint("TOPLEFT", c.Header, "BOTTOMLEFT", 13, -15)
            -- the game's grid: seven a row, by each item's own size
            function c.Container:Layout()
                table.insert(W.calls, "grid " .. tostring(c.Header.Name.text))
                local x, y, j, w, h = 0, 0, 0, 0, 0
                for item in c.itemPool:EnumerateActive() do
                    item:ClearAllPoints()
                    item:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
                    j = j + 1
                    w, h = math.max(w, x + item:GetWidth()), math.max(h, y + item:GetHeight())
                    if j % 7 == 0 then x, y = 0, y + item:GetHeight() + 8 else x = x + item:GetWidth() + 8 end
                end
                self:SetSize(w, h)
            end
            -- a ResizeLayoutFrame: its heading and its grid, 344 wide
            function c:Layout()
                self:SetSize(344, 37 + (self.collapsed and 0 or self.Container:GetHeight()))
            end
            function c:Init(obj)
                self.obj = obj
                self.Header.Name:SetText(obj.name)
            end
            function c:GetCategoryObject() return self.obj end
            c.itemPool = Pool()
            function c:IsCollapsed() return self.collapsed end
            function c:SetCollapsed(on) self.collapsed = on; self:Layout() end
            c.Header:SetScript("OnClick", function() c:SetCollapsed(not c.collapsed) end)
            cats[i] = c
        end
        local obj = { name = name, GetCategory = function() return id end }
        table.insert(f.currentCategories, obj)
        c:Init(obj)
        -- AddCategory: chained under the one before, the first at its parent's top
        if W.prev then
            c:SetPoint("TOPLEFT", W.prev, "BOTTOMLEFT", 0, -18)
        else
            c:SetPoint("TOPLEFT", c:GetParent(), "TOPLEFT", 0, 0)
        end
        W.prev = c
        c:Show()
        c.itemPool.list = {}
        c.items = c.items or {}
        for j = 1, n do
            local item = c.items[j]
            if not item then
                item = CreateFrame("Frame", nil, c.Container)
                item:SetFrameStrata("MEDIUM")       -- the window's, as the game's rows inherit it
                item:SetSize(bars and 317 or 38, 38)
                item.Icon = item:CreateTexture(nil, "ARTWORK")
                if bars then item.Icon:SetPoint("TOPLEFT"); item.Icon:SetSize(38, 38) else item.Icon:SetAllPoints() end
                item.Highlight = item:CreateTexture(nil, "HIGHLIGHT")
                if bars then
                    item.Bar = CreateFrame("StatusBar", nil, item)
                    item.Bar:SetFrameStrata("LOW")
                    item.Bar:SetFrameLevel(511)
                    item.Bar.FillTexture = item.Bar:CreateTexture()
                    item.Bar.Name = item.Bar:CreateFontString()
                    -- the game's bar art, wider and taller than the bar
                    item.Bar.art = item.Bar:CreateTexture(nil, "BACKGROUND")
                    function item.Bar:GetStatusBarTexture() return self.FillTexture end
                    -- as it refreshes the spell: its fill orange, grey when unknown
                    function item:RefreshIconState()
                        self.Icon:SetDesaturated(not self:IsKnown())
                        local c = self:IsKnown() and { 1, 0.5, 0.25 } or { 0.5, 0.5, 0.5 }
                        self.Bar.FillTexture:SetVertexColor(c[1], c[2], c[3])
                        self.Bar.FillTexture:SetAlpha(1)
                    end
                end
                -- the search's verdict: a black square over the icon (or the bar)
                function item:ApplyFilter(passes)
                    local key, over = self.Bar and "BarFilterOverlay" or "FilterOverlay", self.Bar or self.Icon
                    if passes then
                        if self[key] then self[key]:Hide() end
                    else
                        if not self[key] then
                            self[key] = self:CreateTexture(nil, "OVERLAY", nil, 7)
                            self[key]:SetColorTexture(0, 0, 0, 0.8)
                            self[key]:SetAllPoints(over)
                        end
                        self[key]:Show()
                    end
                end
                c.items[j] = item
            end
            -- the alert marker, made when alerts are set on it (Frost Nova here)
            function item:RefreshAlertTypeOverlay()
                if self.spell ~= "Frost Nova" and self.spell ~= "Blink" then
                    if self.AlertTypesOverlay then self.AlertTypesOverlay:Hide() end
                    return
                end
                if not self.AlertTypesOverlay then
                    local o = CreateFrame("Frame", nil, self)
                    o:SetPoint("BOTTOM", self.Icon, "BOTTOM", 0, 2)
                    o:SetSize(34, 14)
                    o.BG = o:CreateTexture(nil, "BACKGROUND")
                    o.BG:SetAllPoints(o)
                    o.BG:SetColorTexture(0, 0, 0, 0.7)
                    o.icons = { o:CreateTexture(nil, "ARTWORK") }
                    self.AlertTypesOverlay = o
                end
                -- Frost Nova's alert a sound (its glyph the client has); Blink's a
                -- visual, whose glyph Forever's client lacks
                local o = self.AlertTypesOverlay
                o.icons[1]:SetAtlas(self.spell == "Frost Nova" and "common-icon-sound" or "common-icon-visual")
                o.visibleIcons = { o.icons[1] }
                o:Show()
            end
            item.layoutIndex = n - j + 1         -- the game's order, not the pool's
            item.spell = NAMES[(j - 1) % #NAMES + 1]
            function item:GetNameText() return self.spell end
            function item:IsKnown() return self.spell ~= "Slow Fall" end
            table.insert(c.itemPool.list, item)
            if item.RefreshIconState then item:RefreshIconState() end
            item:RefreshAlertTypeOverlay()
        end
        c.Container:Layout()
        c:SetCollapsed(c.collapsed)
        table.insert(f.categoryPool.list, c)
    end
    function f:RefreshLayout()
        table.insert(W.calls, "layout " .. tostring(self.displayMode))
        for _, c in ipairs(self.categoryPool.list) do
            c:Hide()
            c:ClearAllPoints()
        end
        self.categoryPool.list, self.currentCategories, W.prev = {}, {}, nil
        if self.displayMode == "groupBuffs" then return end
        if self.displayMode == "auras" then
            Category(3, "Tracked buffs", 2, CAT.TrackedBuff)
            Category(4, "Tracked bars", 2, CAT.TrackedBar, true)
            Category(2, "Not displayed", 2, CAT.HiddenPassive)
        else
            Category(1, "Essential", 4, CAT.Essential)
            Category(2, "Utility", 3, CAT.Utility)
            Category(3, "Not displayed", 5, CAT.HiddenActive)
        end
    end
    function f:SetDisplayMode(m)
        self.displayMode = m
        self:RefreshLayout()
    end
    function f:UpdateSaveButtonStates() end
    function f:ShowUIPanel() self:Show() end
    function f:TogglePanel() if self:IsShown() then self:Hide() else self:ShowUIPanel() end end
    f:SetScript("OnShow", function(self) self:SetDisplayMode(self.displayMode or "spells") end)
    f:Hide()
    SLASH_COOLDOWNVIEWERSETTINGS1 = "/CDM"
    SlashCmdList.COOLDOWNVIEWERSETTINGS = function() f:TogglePanel() end
    function HideUIPanel(p) p:Hide() end
    -- the viewers: each an item pool at its Edit Mode place
    W.viewers = {}
    for _, v in ipairs({ { "EssentialCooldownViewer", 50, 4 }, { "UtilityCooldownViewer", 30, 3 },
        { "BuffIconCooldownViewer", 40, 2 } }) do
        local name, size, n = v[1], v[2], v[3]
        local vf = CreateFrame("Frame", name, UIParent)
        vf:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
        vf:SetSize(size * n, size)
        vf.items = {}
        -- Edit Mode's box for the viewer (EditModeSystemSelectionTemplate)
        vf.Selection = CreateFrame("Frame", nil, vf)
        vf.Selection:SetAllPoints(vf)
        vf.Selection:EnableMouse(true)
        function vf:GetItemFrames() return self.items end
        function vf:OnAcquireItemFrame() end
        function vf:RefreshLayout() end
        function vf:Add()
            local item = CreateFrame("Frame", nil, self)
            item:SetSize(size, size)
            item.Icon = item:CreateTexture(nil, "ARTWORK")
            item.Icon:SetAllPoints()
            item.mask = item:CreateMaskTexture()
            item.Overlay = item:CreateTexture(nil, "OVERLAY")
            item.OutOfRange = item:CreateTexture(nil, "OVERLAY")
            item.Cooldown = CreateFrame("Cooldown", nil, item)
            item.Cooldown.timer = item.Cooldown:CreateFontString()
            item.ChargeCount = CreateFrame("Frame", nil, item)
            item.ChargeCount.Current = item.ChargeCount:CreateFontString()
            item.CooldownFlash = CreateFrame("Frame", nil, item)
            table.insert(self.items, item)
            self:OnAcquireItemFrame(item)
            return item
        end
        for _ = 1, n do vf:Add() end
        W.viewers[name] = vf
    end
    -- the tracked bars (BuffBarCooldownViewer): a bar each, as the game's
    -- CooldownViewerBuffBarItemTemplate: Icon a frame (its Icon, a mask, the
    -- square overlay, Applications), Bar a status bar (BarBG, Pip, Name,
    -- Duration); the game sets each one's width and its parts' places
    local bv = CreateFrame("Frame", "BuffBarCooldownViewer", UIParent)
    bv:SetPoint("CENTER", UIParent, "CENTER", -300, 0)
    bv:SetSize(220, 60)
    bv.items = {}
    bv.Selection = CreateFrame("Frame", nil, bv)
    bv.Selection:SetAllPoints(bv)
    bv.Selection:EnableMouse(true)
    function bv:GetItemFrames() return self.items end
    function bv:OnAcquireItemFrame() end
    function bv:RefreshLayout() end
    function bv:Add(spell)
        local item = CreateFrame("Frame", nil, self)
        item:SetSize(220, 30)
        item.Icon = CreateFrame("Frame", nil, item)
        item.Icon:SetSize(30, 30)
        item.Icon:SetPoint("LEFT")
        item.Icon.Icon = item.Icon:CreateTexture(nil, "ARTWORK")
        item.Icon.Icon:SetAllPoints()
        item.Icon.mask = item.Icon:CreateMaskTexture()
        item.Icon.Icon:AddMaskTexture(item.Icon.mask)
        item.Icon.Overlay = item.Icon:CreateTexture(nil, "OVERLAY")
        item.Icon.Applications = item.Icon:CreateFontString()
        item.Bar = CreateFrame("StatusBar", nil, item)
        item.Bar:SetHeight(19)
        item.Bar:SetPoint("LEFT", item.Icon, "RIGHT", 2, 0)
        item.Bar:SetPoint("RIGHT")
        item.Bar.BarBG = item.Bar:CreateTexture(nil, "BACKGROUND")
        item.Bar.Pip = item.Bar:CreateTexture(nil, "OVERLAY")
        item.Bar.Name = item.Bar:CreateFontString()
        item.Bar.Name:SetText(spell or "Lightning Shield")
        -- the game's places (CooldownViewerBuffBarItemTemplate): the name
        -- between 5 and 25 in from the bar's ends, the time 8 in from its end
        item.Bar.Name:SetPoint("TOPLEFT", 5, 0)
        item.Bar.Name:SetPoint("BOTTOMRIGHT", -25, 0)
        item.Bar.Duration = item.Bar:CreateFontString()
        item.Bar.Duration:SetPoint("RIGHT", -8, 0)
        function item:SetBarWidth(w) self:SetWidth(w) end
        function item:SetBarContent() self.Bar:SetPoint("LEFT", self.Icon, "RIGHT", 2, 0) end
        -- the game writes the name only as the data refreshes (RefreshName)
        function item:RefreshData() end
        function item:GetNameText() return self.nameText end
        function item:GetSpellID() return self.spellID end
        table.insert(self.items, item)
        self:OnAcquireItemFrame(item)
        item:SetBarContent(1)
        item:SetBarWidth(220)
        return item
    end
    bv:Add("Lightning Shield")
    bv:Add("Water Shield")
    W.viewers.BuffBarCooldownViewer = bv
end)() end

-- --------------------------------------------------------- click casting
-- Blizzard_ClickBindingUI's ClickBindingFrame (a PortraitFrameTemplate): its
-- mouseover row, its two portraits, its list of bindings (a ScrollBox of
-- headings and lines, each line filled by its Init as the game's), its foot.
if pass.cc then (function()
    if args[3] == "off" then
        MedalUIDB = MedalUIDB or {}
        MedalUIDB.ccWindow = false
    end
    Enum = Enum or {}
    Enum.ClickBindingType = { None = 0, Spell = 1, Macro = 2, Interaction = 3, PetAction = 4 }
    local MODS = { [1] = "SHIFT", [2] = "CTRL", [3] = "CTRL-SHIFT", [4] = "ALT", [5] = "ALT-SHIFT" }
    local NAMES = { [401] = "Healing Wave", [302] = "Rockbiter Weapon", [101] = "Attack", [403] = "Chain Heal" }
    C_Spell.GetSpellName = C_Spell.GetSpellName or function(id) return NAMES[id] end
    C_Spell.GetSpellTexture = C_Spell.GetSpellTexture or function(id) return 1000 + id end
    C_Spell.GetSpellSubtext = C_Spell.GetSpellSubtext or function(id) return id == 101 and "" or "Rank " .. (id % 10) end
    local W = { calls = {} }
    ccWorld = W
    C_ClickBindings = {
        GetStringFromModifiers = function(m) return MODS[m] or "" end,
        GetProfileInfo = function() return {} end,
        CanSpellBeClickBound = function() return true end,
    }
    function InClickBindingMode() return ClickBindingFrame and ClickBindingFrame:IsShown() end
    local acquired = {}
    ScrollUtil = ScrollUtil or {}
    function ScrollUtil.AddAcquiredFrameCallback(box, cb, owner, existing)
        table.insert(acquired, { cb, owner })
        if existing then box:ForEachFrame(function(fr) cb(owner, fr) end) end
    end
    local f = CreateFrame("Frame", "ClickBindingFrame", UIParent)
    f:SetPoint("TOPLEFT", 100, -84)
    f:SetSize(440, 620)
    for _, k in ipairs({ "NineSlice", "PortraitContainer", "TitleContainer" }) do
        f[k] = CreateFrame("Frame", nil, f)
        f[k]:Show()
    end
    for _, k in ipairs({ "Bg", "TopTileStreaks" }) do f[k] = f:CreateTexture(nil, "BACKGROUND") end
    f.CloseButton = CreateFrame("Button", nil, f)
    f.CloseButton.art = f.CloseButton:CreateTexture()
    f.ScrollBoxBackground = CreateFrame("Frame", nil, f)
    f.ScrollBox = CreateFrame("Frame", nil, f)
    f.ScrollBar = CreateFrame("Frame", nil, f)
    local function Button(text, w)
        local b = CreateFrame("Button", nil, f)
        b:SetSize(w, 23)
        for _, k in ipairs({ "Left", "Right", "Middle" }) do b[k] = b:CreateTexture() end
        b.label = b:CreateFontString()
        b.label:SetText(text)
        function b:GetFontString() return self.label end
        function b:SetText(t) self.label:SetText(t) end
        return b
    end
    f.SaveButton, f.AddBindingButton, f.ResetButton = Button("Save", 90), Button("Add Binding", 130),
        Button("Reset To Default", 165)
    local check = CreateFrame("CheckButton", nil, f)
    check.Label = check:CreateFontString()
    check.Label:SetText("Mouseover Cast")
    f.EnableMouseoverCastCheckbox = check
    local key = CreateFrame("Button", nil, f)
    for _, k in ipairs({ "Background", "Arrow" }) do key[k] = key:CreateTexture() end
    key.Text, key.Label = key:CreateFontString(), key:CreateFontString()
    key.Text:SetText("Shift")
    function key:OnMenuOpened(m) self.menu = m end
    function key:OnMenuClosed() self.menu = nil end
    f.MouseoverCastKeyDropdown = key
    f.FramePortraits = {}
    for _, k in ipairs({ "PlayerSpellsPortrait", "MacrosPortrait" }) do
        local pt = CreateFrame("Button", nil, f)
        for _, r in ipairs({ "Portrait", "Frame", "UnselectedFrame", "Highlight" }) do pt[r] = pt:CreateTexture() end
        function pt:SetSelectedState(on) self.Frame:SetDesaturated(not on) end
        f[k] = pt
        table.insert(f.FramePortraits, pt)
    end
    f.TutorialButton = CreateFrame("Button", nil, f)
    f.UnboundText = f:CreateFontString()
    -- the list: two defaults, three custom (one unbound), the slot waiting
    W.data = {
        { elementType = 1, name = "Default Mouse Bindings" },
        { elementType = 2, name = "Target Unit Frame (Default)", icon = 132212,
            bindingInfo = { type = 3, actionID = 1, button = "LeftButton", modifiers = 0 } },
        { elementType = 2, name = "Open Context Menu (Default)", icon = 134331,
            bindingInfo = { type = 3, actionID = 2, button = "RightButton", modifiers = 0 } },
        { elementType = 3, name = "Custom Mouse Bindings" },
        { elementType = 4, name = "Healing Wave", icon = 1401,
            bindingInfo = { type = 1, actionID = 401, button = "MiddleButton", modifiers = 1 } },
        { elementType = 4, name = "Rockbiter Weapon", icon = 1302,
            bindingInfo = { type = 1, actionID = 302, button = "Button4", modifiers = 3 } },
        { elementType = 4, name = "Attack", icon = 1101, unbound = true, bindingInfo = { type = 1, actionID = 101 } },
        { elementType = 5, unbound = true },
    }
    local frames = {}
    local function Line()
        local l = CreateFrame("Button", nil, f.ScrollBox)
        l:SetSize(450, 46)
        l.Background = l:CreateTexture(nil, "BACKGROUND")
        l.Icon = l:CreateTexture(nil, "ARTWORK")
        l.Icon:SetPoint("LEFT")
        l.Icon:SetSize(35, 35)
        function l.Icon:IsDesaturated() return self.desaturated end
        l.Name, l.BindingText = l:CreateFontString(), l:CreateFontString()
        for _, k in ipairs({ "NewOutline", "IconHighlight", "FrameHighlight", "EmptySlotIconHighlight" }) do
            l[k] = l:CreateTexture()
        end
        l.DeleteButton = CreateFrame("Button", nil, l)
        l.DeleteButton.Icon = l.DeleteButton:CreateTexture()
        -- the game's hover: the delete shown on entering, put away on
        -- leaving (the mouse on a child of the line leaves it)
        l:SetScript("OnEnter", function(self)
            self.over = true
            self.DeleteButton:SetShown(self.data and self.data.elementType == 4 or false)
        end)
        l:SetScript("OnLeave", function(self)
            self.over = false
            self.DeleteButton:Hide()
        end)
        -- ClickBindingLineMixin:Init, as the game's
        function l:Init(e)
            self.data = e
            local b = e.bindingInfo
            if e.elementType == 5 then
                self.BindingText:SetText(b and "|cff19ff19Click a mouse button|r" or "|cff19ff19Click on a spell "
                    .. "or macro to get started|r")
            elseif not b or not b.button then
                self.BindingText:SetText("|cffff2020Unbound|r")
            else
                self.BindingText:SetText(b.button)
            end
            self.Name:SetText(e.elementType == 5 and not b and "Empty" or e.name)
            if e.elementType == 5 and not b then
                self.Icon:SetAtlas("clickcast-icon-add")
                self.Icon.texture = nil
            else
                self.Icon.atlas = nil
                self.Icon:SetTexture(e.icon)
            end
            self.Icon:SetDesaturated(e.unbound and e.elementType ~= 5 or false)
            -- the delete: a custom binding's, under the mouse only (the
            -- game's, 2026-11-27 screenshots); a default binding has none
            self.DeleteButton:SetShown(e.elementType == 4 and self.over or false)
        end
        function l:GetElementData() return self.data end
        return l
    end
    local function Header()
        local h = CreateFrame("Frame", nil, f.ScrollBox)
        h:SetSize(450, 20)
        h.Name = h:CreateFontString()
        function h:Init(e) self.data = e; self.Name:SetText(e.name) end
        function h:GetElementData() return self.data end
        return h
    end
    -- the view: each element a frame, top to bottom, Init then the callbacks
    function W.Render()
        local y = 0
        for i, e in ipairs(W.data) do
            local fr = frames[i]
            local fresh = false
            local header = e.elementType == 1 or e.elementType == 3
            if not fr or (fr.BindingText ~= nil) == header then
                fr = header and Header() or Line()
                frames[i] = fr
                fresh = true
            end
            fr:Init(e)
            -- LineInitializer's click, as the game's: the button and the keys
            -- held set on the binding, the slot a binding now
            if not header then
                fr:SetScript("OnClick", function(btn, button)
                    if not e.bindingInfo then return end
                    local m = (IsShiftKeyDown() and 1 or 0) + (IsControlKeyDown() and 2 or 0)
                        + (IsAltKeyDown() and 4 or 0)
                    if e.bindingInfo.button == button and e.bindingInfo.modifiers == m then return end
                    e.bindingInfo.button, e.bindingInfo.modifiers, e.unbound = button, m, false
                    if e.elementType == 5 then
                        e.elementType = 4
                        f:SetHasNewSlot(false)
                    end
                    btn:Init(e)
                    f:ClearUnboundText()
                    f:CleanDataProvider()
                    f.pendingChanges = true
                end)
            end
            fr:ClearAllPoints()
            fr:SetPoint("TOPLEFT", f.ScrollBox, "TOPLEFT", 0, -y)
            fr:Show()
            y = y + fr:GetHeight() + 4
            if fresh then for _, a in ipairs(acquired) do a[1](a[2], fr) end end
        end
    end
    function f.ScrollBox:ForEachFrame(fn) for _, fr in ipairs(frames) do fn(fr) end end
    function f.ScrollBox:FindFrame(e)
        for _, fr in ipairs(frames) do if fr.data == e then return fr end end
    end
    -- the game's (elementData, alignment, offset, noInterpolation): an
    -- offset not a number fails as its arithmetic does
    function f.ScrollBox:ScrollToElementData(e, _, offset)
        if offset ~= nil and type(offset) ~= "number" then
            error("attempt to perform arithmetic on local 'offset' (a " .. type(offset) .. " value)", 2)
        end
        W.scrolled = e
    end
    f.dataProvider = {
        ForEach = function(_, fn) for _, e in ipairs(W.data) do fn(e) end end,
        Find = function(_, i) return W.data[i] end,
        GetSize = function() return #W.data end,
    }
    function f:GetLastElement() return W.data[#W.data] end
    f.AddBindingButton:SetScript("OnClick", function()
        if f:HasNewSlot() then return end
        table.insert(W.data, { elementType = 5, unbound = true })
        W.Render()
        f:SetHasNewSlot(true)
        f:ClearUnboundText()
    end)
    W.frames = frames
    function f:HasNewSlot() return W.data[#W.data].elementType == 5 end
    function f:HasEmptySlot() return self:HasNewSlot() and not W.data[#W.data].bindingInfo end
    function f:CleanDataProvider() end
    function f:ClearUnboundText() self.UnboundText:SetText("") end
    function f:SetUnboundText(e) self.UnboundText:SetText(e.name .. " is now unbound") end
    function f:SetHasNewSlot(on) self.AddBindingButton:SetEnabled(not on) end
    function f:FillNewSlot(t, id)
        W.data[#W.data].bindingInfo = { type = t, actionID = id }
        W.data[#W.data].name, W.data[#W.data].icon = NAMES[id], 1000 + id
        frames[#W.data]:Init(W.data[#W.data])
        self:ClearUnboundText()
        self.pendingChanges = true
    end
    function f:AddNewAction(t, id)
        table.insert(W.calls, "add " .. t .. " " .. id)
        if self:HasNewSlot() then self:FillNewSlot(t, id) end
        self:CleanDataProvider()
        self:ClearUnboundText()
        self.pendingChanges = true
    end
    function f:Refresh()
        self.pendingChanges = false
        W.Render()
        self:SetHasNewSlot(true)
        self:ClearUnboundText()
    end
    function f:ResetToDefaultProfile() self.pendingChanges = false end
    function f:UpdateMouseoverCastUI()
        self:SetSize(self.w or 440, (self.h or 620) + 25)
    end
    f:SetScript("OnShow", function(self)
        self:Refresh()
        self.FramePortraits[1]:SetSelectedState(true)
        self.FramePortraits[2]:SetSelectedState(false)
        self:UpdateMouseoverCastUI()
    end)
    f.CloseButton:SetScript("OnClick", function() HideUIPanel(f) end)
    f:Hide()
    W.Render()
    function ToggleClickBindingFrame() if f:IsShown() then HideUIPanel(f) else f:Show() end end
end)() end

-- "fixes" plays the known issues (fixes.lua) over a stubbed C_EditMode
-- whose saved layout anchors two systems to MedalUI's frames by name (the
-- Cooldown Manager to the console, as before 0.41.0): the login's chat line
-- and dialog, a later login's line alone, /mui fix-issues (and in combat,
-- until it ends), the Fix button's save and reload, a save that fails, and a
-- client with no Edit Mode.
pass.fixes = args[2] == "fixes"
if pass.fixes then
    fixesWorld = { timers = {}, shown = {}, reloads = 0, saves = 0 }
    local F = fixesWorld
    local function copy(t)
        if type(t) ~= "table" then return t end
        local o = {}
        for k, v in pairs(t) do o[k] = copy(v) end
        return o
    end
    F.copy = copy
    local function at(p, rel, rp, x, y)
        return { point = p, relativeTo = rel, relativePoint = rp, offsetX = x, offsetY = y }
    end
    F.at = at
    function F.Stale()
        return { activeLayout = 3, layouts = {
            { layoutName = "testing", layoutType = 1, systems = {
                { system = 20, systemIndex = 0, anchorInfo = at("BOTTOM", "MedalUIConsole", "TOP", 0, 14),
                    isInDefaultPosition = false },
                { system = 20, systemIndex = 1, anchorInfo = at("CENTER", "UIParent", "CENTER", 0, -200),
                    isInDefaultPosition = false },
                { system = 0, systemIndex = 1, anchorInfo = at("BOTTOM", "UIParent", "BOTTOM", 0, 40),
                    anchorInfo2 = at("LEFT", "MedalUIDrawer", "RIGHT", 4, 0), isInDefaultPosition = false },
            } },
            { layoutName = "alt", layoutType = 2, systems = {
                { system = 20, systemIndex = 0, anchorInfo = at("CENTER", "UIParent", "CENTER", 0, -150),
                    isInDefaultPosition = true },
            } },
        } }
    end
    F.store = F.Stale()
    C_EditMode = {
        GetLayouts = function() return copy(F.store) end,
        SaveLayouts = function(layouts)
            if F.failSave then error("SaveLayouts refused") end
            F.saves = F.saves + 1
            F.store = copy(layouts)
        end,
    }
    EditModePresetLayoutManager = {
        GetDefaultSystemAnchorInfo = function(_, system, index)
            return at("BOTTOM", "UIParent", "BOTTOM", system, 100 + (index or 0))
        end,
    }
    C_Timer = C_Timer or {}
    C_Timer.After = function(delay, fn) table.insert(F.timers, { delay, fn }) end
end

-- ------------------------------------------------------------ the modes
-- Each mode's checks are tools/harness/<name>.lua, run here where they
-- stood: vals are the core's locals it reads (as they are now), live the
-- ones something reassigns ({ get, set }), reached through its globals so
-- the core and the mode share one variable. False when the mode ended the
-- run (a return at its top level).
function HarnessMode(name, vals, live)
    local chunk = assert(loadfile("tools/harness/" .. name .. ".lua"))
    if next(live) then
        setfenv(chunk, setmetatable({}, {
            __index = function(_, k)
                local a = live[k]
                if a then return a[1]() end
                return _G[k]
            end,
            __newindex = function(_, k, v)
                local a = live[k]
                if a then a[2](v) else _G[k] = v end
            end,
        }))
    end
    return chunk(vals) == true
end
-- ------------------------------------------------------------ load + fire
local ns = {}
-- ------------------------------------------------------------ the theme
-- (theme): under the Class theme (the stub's class colour, a paladin's pink),
-- no region MedalUI painted may still wear gold: a colour in gold's hue, a
-- gold |c in its text, or gilt art shown as drawn. Each is listed once, by
-- the line that painted it. The game's own colours (quest yellow, item
-- quality, money) are told apart by value.
local function ThemeSweep()
    local GAME = {}
    -- (and MedalUI's data colours: the XP bar's and rested's, the yellow and
    -- amber of a state, a cooldown's count)
    for _, c in ipairs({ { 1, 0.82, 0 }, { 1, 0.5, 0 }, { 0.902, 0.8, 0.502 }, { 1, 0.843, 0 },
        ns.colors.xp, ns.colors.rested, { 1, 1, 0 }, { 0.94, 0.64, 0.23 }, { 0.851, 0.627, 0.188 },
        { 1, 0.9, 0.2 }, { 0.82, 0.38, 0 } }) do       -- (the threat glow's own, an option)
        GAME[("%.2f %.2f %.2f"):format(c[1], c[2], c[3])] = true
    end
    local function Gold(r, g, b)
        if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return false end
        if GAME[("%.2f %.2f %.2f"):format(r, g, b)] then return false end
        local h, sat = ns.HSV(r, g, b)
        -- an accent: dark warm hairlines and surfaces are the ink's, not gold
        return h >= 0.06 and h <= 0.17 and sat >= 0.3 and math.max(r, g, b) >= 0.3
    end
    -- a colour that tells something (a class, a roll, a status, a colour the
    -- player chose, a tooltip line's own) is painted where its line says so:
    -- file and words on the painting line, so moved lines stay known
    local DATA = {
        { "strips/loot.lua", "r%.who:SetTextColor%(c%.r" }, { "strips/loot.lua", "r%.how:SetTextColor" },
        { "strips/rolls.lua", "r%.who:SetTextColor%(c%.r" },
        { "tooltips/Panel/Layout.lua", "font:SetTextColor%(r, g, b%)" },
        { "tooltips/Panel/Layout.lua", "font:SetText%(content%)" },
        { "tooltips/Panel/Layout.lua", "badgeText:SetTextColor%(textColor" },
        { "options/controls.lua", "self%.swatch:SetColorTexture%(r, g, bl" },
        { "window/gamemenu.lua", "k%.swatch:SetColorTexture%(c%[1%] / top" },
        { "window/gamemenu.lua", "r%.dot:SetVertexColor%(c%[1%]" },
        { "npc/window.lua", "t:SetTextColor%(c%[2%], c%[3%], c%[4%]%)" },     -- gold, silver, copper
        { "social/lfg.lua", "r%.style:SetText%(style%)" },                  -- a playstyle's colour
        { "quests/log.lua", "r%.title:SetTextColor%(c%[1%] %* k" },          -- a quest's difficulty
    }
    local source = {}
    local function Data(at)
        local file, n = at:match("^(.-):(%d+)$")
        if not file then return false end
        if not source[file] then
            source[file] = {}
            local fh = io.open(ADDON .. file)
            if fh then for l in fh:lines() do table.insert(source[file], l) end fh:close() end
        end
        local text = source[file][tonumber(n)] or ""
        for _, d in ipairs(DATA) do
            if d[1] == file and text:find(d[2]) then return true end
        end
        return false
    end
    local seen, lines = {}, {}
    local function Leak(at, what)
        local key = (at or "?") .. " " .. what
        if not seen[key] then seen[key] = true; table.insert(lines, key) end
    end
    local function Colour(t, field, c)
        -- the action bar keeps its painted stone (and its own Art colour);
        -- the game's own frames (painted by the harness's stand-ins) keep theirs
        local at = t.paintedAt and t.paintedAt[field]
        -- (the Radial menu, a companion, keeps its own gold for now)
        if not at or at:match("^bars/") or at:match("^%?") or at:match("mdlui_") then return end
        if Data(at) then return end
        if type(c) == "table" and Gold(c[1] or c.r, c[2] or c.g, c[3] or c.b) then
            Leak(t.paintedAt and t.paintedAt[field],
                field .. (" %.3f %.3f %.3f"):format(c[1] or c.r, c[2] or c.g, c[3] or c.b))
        end
    end
    local gilt, plain, kept, keptGold = 0, 0, 0, 0
    for _, t in ipairs(all) do
      -- kept in gold on purpose (ns.KeepGold: the folding headings): counted,
      -- and each must still be gold
      if t.themeKeep then
        -- (by hue alone: the dark gold is also the rested colour, a data colour)
        local function gold(c)
            if type(c) ~= "table" then return false end
            local h, sat = ns.HSV(c[1] or c.r, c[2] or c.g, c[3] or c.b)
            return h >= 0.06 and h <= 0.17 and sat >= 0.3
        end
        -- (a quest's row reuses the zone's parts hidden; a plain row's
        -- label is no heading's: only what shows a heading counts)
        local heading = t.shown and (t.kind ~= "FontString" or gold(t.textColor))
        if heading then
            kept = kept + 1
            if (t.gradient and gold(t.gradient[3])) or gold(t.textColor) or gold(t.vertex) and not t.desaturated
                or not t.gradient and gold(t.color) or ns.IsGilt(t.texture) and not t.desaturated then
                keptGold = keptGold + 1
            elseif os.getenv("KEPT") then
                local function f(c) return type(c) == "table" and ("%.2f,%.2f,%.2f"):format(c[1] or c.r or 0,
                    c[2] or c.g or 0, c[3] or c.b or 0) or "-" end
                print("kept not gold", t.kind, tostring(t.texture), "color=" .. f(t.color), "text=" .. f(t.textColor),
                    "vertex=" .. f(t.vertex), "grad=" .. f(t.gradient and t.gradient[3]), "desat=" .. tostring(t.desaturated))
            end
        end
      else
        Colour(t, "color", t.color)
        Colour(t, "textColor", t.textColor)
        if not ns.IsGilt(t.texture) then Colour(t, "vertex", t.vertex) end
        if t.gradient then
            Colour(t, "gradient", t.gradient[2])
            Colour(t, "gradient", t.gradient[3])
        end
        if type(t.text) == "string" then
            for hex in t.text:gmatch("|c%x%x(%x%x%x%x%x%x)") do
                local r, g, b = tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255,
                    tonumber(hex:sub(5, 6), 16) / 255
                local at = t.paintedAt and t.paintedAt.text
                if Gold(r, g, b) and at and not at:match("mdlui_") and not Data(at) then Leak(at, "text |c" .. hex) end
            end
        end
        if ns.IsGilt(t.texture) then
            if t.desaturated then gilt = gilt + 1 else plain = plain + 1; Leak(t.texture, "gilt art as drawn") end
        end
      end
    end
    table.sort(lines)
    -- the option, on General beside Font: its choices, and a reload asked
    local spec
    for _, page in ipairs(ns.OptionPages()) do
        for _, g in ipairs(page.id == "general" and page.groups or {}) do
            for _, item in ipairs(g.items or {}) do
                if item.key == "theme" then spec = item end
            end
        end
    end
    local names = {}
    for _, c in ipairs(spec and spec.choices or {}) do table.insert(names, tostring(c[1]) .. "=" .. tostring(c[2])) end
    -- (2026-11-26) a class's theme by its file name; a name no class has,
    -- or no theme at all: none
    local mage = ns.themes["class:MAGE"] and ns.themes["class:MAGE"]()
    print("theme classes", "mage=" .. (mage and ("%.2f %.2f %.2f"):format(unpack(mage)) or "none"),
        "lower=" .. tostring(ns.themes["class:mage"]),
        "bogus=" .. tostring(ns.themes.bogus), "warrior=" .. tostring(ns.themes["class:WARRIOR"]), "tips=" .. tostring(spec and spec.choices[3] and spec.choices[3][3]))
    print("theme option", spec and (spec.label .. " " .. table.concat(names, ",") .. " reload="
        .. tostring(spec.reload) .. " now=" .. tostring(ns.db.theme)) or "none")
    print("theme", ns.themeKey, "light=" .. table.concat({ ("%.3f %.3f %.3f"):format(unpack(ns.gold.light)) }),
        "linen=" .. ("%.2f %.2f %.2f"):format(unpack(ns.gold.linen)),
        "gilt tinted=" .. gilt, "as drawn=" .. plain, "kept gold=" .. keptGold .. "/" .. kept,
        "gold left=" .. #lines)
    for _, l in ipairs(lines) do print("theme gold", l) end
    -- (2026-11-27) the console's own art: the Reticule's plate tinted (its
    -- gold strokes in the theme), the Medallion's painted stone as drawn
    local ct = ns.consoleTex
    local vc = ct and ct.vertex
    print("theme console", tostring(ct and ct.texture), "desaturated=" .. tostring(ct and ct.desaturated),
        "vertex=" .. (vc and ("%.2f %.2f %.2f"):format(vc[1], vc[2], vc[3]) or "-"))
end
-- the passes return where they end: the list is printed as the harness exits
if pass.theme then
    local sentinel = newproxy(true)
    getmetatable(sentinel).__gc = ThemeSweep
    themeSentinel = sentinel
end

harnessNS = ns     -- for the helpers above it (harnessNextFrame)
GetLocale = function() return argLocale or "enUS" end
for line in io.lines(ADDON .. "MedalUI.toc") do
    local file = line:match("^([^#][^%[]-%.lua)")
    -- a translation loads only on its own client
    local only = line:match("%[AllowLoadTextLocale (.-)%]")
    if only and not only:find(GetLocale(), 1, true) then file = nil end
    -- the tooltips (tooltips\\) load in their own pass, over its stubs
    -- (tools/harness/tooltips.lua)
    if file and file:find("^tooltips\\") then file = nil end
    if file then
        local chunk = assert(loadfile(ADDON .. file:gsub("\\", "/")))
        harnessFile = file
        chunk("MedalUI", ns)
        -- each file's own ns.On handlers, to fire one file's alone
        -- (harnessOnBy["quests\\waypoint.lua"].PLAYER_LOGIN, as the .toc spells it)
        if file == "core.lua" then
            local on = ns.On
            harnessOnBy = {}
            ns.On = function(e, fn)
                local by = harnessOnBy[harnessFile] or {}
                harnessOnBy[harnessFile] = by
                by[e] = by[e] or {}
                table.insert(by[e], fn)
                return on(e, fn)
            end
        end
        -- every scroll bar built, kept for the checks (window/scroller.lua's
        -- list holds the outside ones only)
        if file == "window\\scroller.lua" then
            local make = ns.window.Scroller
            ns.window.harnessBars = {}
            ns.window.Scroller = function(...)
                local sc = make(...)
                table.insert(ns.window.harnessBars, sc)
                return sc
            end
        end
    end
end
-- (2026-11-19) the face for the client's letters, when a locale is asked
if argLocale then print("locale", GetLocale(), "font=" .. tostring(ns.font)) end
for _, f in ipairs(events.ADDON_LOADED or {}) do f.scripts.OnEvent(f, "ADDON_LOADED", "MedalUI") end
for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD" }) do
    for _, f in ipairs(events[e] or {}) do
        local h = f.scripts.OnEvent
        if h then h(f, e) end
    end
end
-- the state driver manager's first update after login: the pages land
stateTick()
for _, b in pairs(ns.units) do
    if (UnitExists(b.unit) or b.stub) and b.scripts.OnShow then b.scripts.OnShow(b) end
end
if savedSimParty then HarnessCrowns("crowns, simulated") end

-- The settings window's controls, as page.settings[key]: Set works the
-- control as a player would (a checkbox clicked, a dropdown opened and its
-- row clicked); a value the control already shows, or a colour, goes through
-- ns.SetOption, as the old page's setting reported itself either way. A
-- control that is greyed out (its page's master off) is still set, and says so.
-- What a control shows, in words: a tick, a dropdown's text, a swatch.
function optionShown(c)
    local k = c.spec.kind
    if k == "check" then return tostring(c.tick.shown) end
    if k == "choice" then return c.segment and c:Shown() or c.button.value.text end
    if k == "color" then return table.concat(c.swatch.color, ",", 1, 3) end
    if k == "slider" then return c.value.text end
    if k == "key" then return c.box.text.text end
    return "-"
end
function optionShows(key)
    ns.BuildOptions()
    return optionShown(ns.optionControls[key])
end
-- The options whose control shows something other than the option.
function optionsStale()
    ns.BuildOptions()
    local stale = {}
    for key, c in pairs(ns.optionControls) do
        local k, v = c.spec.kind, ns.db[key]
        local want = k == "check" and tostring(v and true or false) or nil
        if k == "choice" then
            want = tostring(v)
            for _, ch in ipairs(c.spec.choices) do if ch[1] == v then want = ch[2] end end
        elseif k == "color" then
            want = table.concat({ ns.HexColor(v) }, ",")
        elseif k == "slider" then
            want = c.spec.text and c.spec.text(v) or tostring(v)
        elseif k == "key" then
            local keys = ns.BindingKeys(c.spec.command)
            want = c.box.listening and "Press a key" or #keys == 0 and "Not bound" or ns.KeyText(keys[1])
        end
        if want ~= optionShown(c) then table.insert(stale, key) end
    end
    table.sort(stale)
    return table.concat(stale, " ")
end
local function menuRow(value)
    for _, row in ipairs(MedalUIOptionsMenu and MedalUIOptionsMenu.rows or {}) do
        if row.shown and row.value == value then return row end
    end
end
setmetatable(page, {
    __index = function(_, k)
        if k == "opened" then return ns.OptionsShown() end
        if k ~= "settings" then return nil end
        local settings = setmetatable({}, { __index = function(t, key)
            ns.BuildOptions()
            local c = ns.optionControls[key]
            if not c then return nil end
            local s = { key = key, control = c }
            function s:Get() return ns.db[key] end
            function s:Default() return ns.OptionBase(key) end
            function s:Set(v)
                local hit = c.spec.kind == "choice" and c.button or c.less or c.box or c
                if not hit:IsEnabled() then print("settings: " .. key .. " set while greyed out") end
                if c.spec.kind == "check" and ns.db[key] ~= v then
                    c.scripts.OnClick(c)
                elseif c.segment and ns.db[key] ~= v then
                    -- a segmented choice: its answer's button clicked
                    local b
                    for _, x in ipairs(c.buttons) do if x.value == v then b = x end end
                    if b then
                        b.scripts.OnClick(b)
                    else
                        print("settings: " .. key .. " offers no " .. tostring(v))
                        ns.SetOption(key, v)
                    end
                elseif c.spec.kind == "choice" and ns.db[key] ~= v then
                    hit.scripts.OnClick(hit)
                    local row = menuRow(v)
                    if row then
                        row.scripts.OnClick(row)
                    else
                        print("settings: " .. key .. " offers no " .. tostring(v))
                        ns.SetOption(key, v)
                    end
                else
                    ns.SetOption(key, v)
                end
            end
            rawset(t, key, s)
            return s
        end })
        rawset(page, "settings", settings)
        return settings
    end,
    __newindex = function(t, k, v)
        if k == "opened" then
            if v == nil then ns.CloseOptions() end
        else
            rawset(t, k, v)
        end
    end,
})

-- The console's own rectangle defines the origin: its top-left is (0, 0).
local c = ns.console
scaleRoot = c
c.fixed = { 0, 0, ns.art.width, ns.art.height }
local function out(tag, f, extra)
    local r = resolve(f)
    print(string.format("%s\t%.1f\t%.1f\t%.1f\t%.1f\t%s", tag, r[1], r[2], r[3], r[4], extra or ""))
end

-- (2026-11-30, the user's) the console's tooltips outside it
function TipOutsideCases()
    local owners = { { "player", ns.units.player }, { "target", ns.units.target },
        { "player buff", ns.units.player.buffWidgets[1] }, { "button 1", ActionButton1 },
        { "bar 2 button", MultiBarBottomLeftButton1 }, { "bar 5 button", MultiBarLeftButton1 },
        { "bar 7 button", ns.bar7Buttons and ns.bar7Buttons[1] } }
    -- (Reticule) a button in the rows under the windows: this pass has one
    -- row, so one made in their frame, at the player window's left end
    if not ns.unbound and _G.MedalUIExtraBars and ns.units.player then
        harnessRowButton = harnessRowButton or CreateFrame("Button", nil, _G.MedalUIExtraBars)
        harnessRowButton:SetSize(30, 30)
        harnessRowButton:ClearAllPoints()
        harnessRowButton:SetPoint("TOPLEFT", ns.units.player, "BOTTOMLEFT", 0, -4)
        harnessRowButton:Show()
        owners[#owners + 1] = { "row under the player", harnessRowButton }
    end
    -- (console) the row's with the cast bar hidden: over the whole console;
    -- and with the console in the top half: under it, not on the cast bar
    -- (the screen's edges stubbed: the harness clamps the console to its
    -- top, and its UIParent edges are in another scale)
    if harnessRowButton and not ns.unbound and ns.barCast then
        local was = ns.barCast.shown
        ns.barCast:Hide()
        harnessTipFor(harnessRowButton, "row, no cast bar")
        ns.barCast.shown = was
        local gb, gt = UIParent.GetBottom, UIParent.GetTop
        UIParent.GetBottom = function() return -5000 end
        UIParent.GetTop = function() return -4000 end
        harnessTipFor(harnessRowButton, "row, console in the top half")
        UIParent.GetBottom, UIParent.GetTop = gb, gt
    end
    -- a buff shown over the player's window: cleared, its own tooltip over it too
    local buff = ns.units.player.buffWidgets[1]
    local buffWas = buff.shown
    buff:Show()
    for _, pair in ipairs(owners) do
        if pair[2] then harnessTipFor(pair[2], pair[1]) end
    end
    buff.shown = buffWas
    -- what rises over every piece (bar 1's drawer opening upward, in the
    -- game): cleared too, the tooltip over it
    local tray = ns.unbound and ns.unboundHolders.bar1 or ns.actionBar
    if tray then
        harnessRiser = harnessRiser or CreateFrame("Button", nil, tray)
        harnessRiser:SetSize(20, 20)
        harnessRiser:ClearAllPoints()
        harnessRiser:SetPoint("BOTTOM", tray, "TOP", 0, 300)
        harnessRiser:Show()
        harnessTipFor(harnessRiser, "riser over everything")
        harnessRiser:Hide()
    end
    -- (Unbound) the target raised: the player's tooltip keeps to its own column
    if ns.unbound then
        ns.SetOption("targetY", 60)
        harnessTipFor(ns.units.player, "player, the target raised")
        harnessTipFor(ns.units.target, "target raised")
        ns.SetOption("targetY", 0)
        -- (2026-11-30, the user's) left of the hovered bar, at its height:
        -- bar 2 is not bar 1's; a bar in the top half hangs down
        local h2 = ns.unboundHolders.bar2
        local p, rel, rp, x, y = h2:GetPoint(1)
        h2:ClearAllPoints()
        -- (the harness's GetTop is in scaleRoot units, the scale is not: its
        -- half line falls higher than the game's; raised past it)
        h2:SetPoint("TOP", UIParent, "TOP", 0, 200)
        harnessTipFor(MultiBarBottomLeftButton1, "bar 2 in the top half")
        h2:ClearAllPoints()
        h2:SetPoint(p, rel, rp, x, y)
    end
    -- what each clears: the tops it stands over
    local function top(f) local r = f and resolve(f) return r and string.format("%.1f", r[2]) or "-" end
    local H = ns.unboundHolders or {}
    print("tip outside tops", "console=" .. top(ns.console), "tray=" .. top(ns.actionBar),
        "player=" .. top(ns.units.player), "pholder=" .. top(H.player), "bar1=" .. top(H.bar1),
        "bar2=" .. top(H.bar2), "bar3=" .. top(H.bar3), "buff=" .. top(ns.units.player.buffWidgets[1]))
    -- a minimap button, unmarked: as it was
    if Minimap then harnessTipFor(Minimap, "minimap") end
end
if not HarnessMode("bar", { MinimapButton = MinimapButton, classOf = classOf, events = events, manaShort = manaShort, ns = ns, pass = pass, rangeOf = rangeOf }, { actionPage = { function() return actionPage end, function(v) actionPage = v end }, all = { function() return all end, function(v) all = v end }, castUnit = { function() return castUnit end, function(v) castUnit = v end }, casting = { function() return casting end, function(v) casting = v end }, catForm = { function() return catForm end, function(v) catForm = v end }, class = { function() return class end, function(v) class = v end }, cursor = { function() return cursor end, function(v) cursor = v end }, hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, isDragonriding = { function() return isDragonriding end, function(v) isDragonriding = v end }, modern = { function() return modern end, function(v) modern = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, new = { function() return new end, function(v) new = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, targetHostile = { function() return targetHostile end, function(v) targetHostile = v end }, vigorCharges = { function() return vigorCharges end, function(v) vigorCharges = v end }, vigorDur = { function() return vigorDur end, function(v) vigorDur = v end }, vigorStart = { function() return vigorStart end, function(v) vigorStart = v end } }) then return end

if not HarnessMode("side", { Region = Region, cancelled = cancelled, events = events, itemLink = itemLink, loot = loot, meterData = meterData, modsDown = modsDown, ns = ns, pass = pass, secret = secret }, { clock = { function() return clock end, function(v) clock = v end }, grouped = { function() return grouped end, function(v) grouped = v end }, hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, meter = { function() return meter end, function(v) meter = v end }, modern = { function() return modern end, function(v) modern = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, secretsUsed = { function() return secretsUsed end, function(v) secretsUsed = v end } }) then return end

if not HarnessMode("strips", { AuraData = AuraData, TAB_ART = TAB_ART, alertAnchor = alertAnchor, buffs = buffs, cancelled = cancelled, dockAnchor = dockAnchor, events = events, isSecret = isSecret, modsDown = modsDown, ns = ns, pass = pass, secret = secret, toastAnchor = toastAnchor }, { all = { function() return all end, function(v) all = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, selectedChat = { function() return selectedChat end, function(v) selectedChat = v end }, tabsFitted = { function() return tabsFitted end, function(v) tabsFitted = v end } }) then return end

if not HarnessMode("profiles", { args = args, events = events, ns = ns, pass = pass }, { page = { function() return page end, function(v) page = v end } }) then return end
-- ------------------------------------------------------------ skills per profile
-- "skills" plays each profile's own action slots (bars/skills.lua): the first
-- switch keeping the bars, the second bringing the first profile's back, a
-- switch in combat waiting, a skill that cannot come back (an item no longer
-- in the bags, a macro removed) and kept, logout, Reset profile, and a spec
-- of its own.
if not HarnessMode("skills", { args = args, events = events, ns = ns }, { cursor = { function() return cursor end, function(v) cursor = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, page = { function() return page end, function(v) page = v end } }) then return end
-- ------------------------------------------------------------- group frames
-- "widgets" (after "group", alone or after "light") plays the draggable
-- group boxes (groups/): the party box holding the console's party
-- buttons, the tab dragged (and not in combat), the raid's columns by the groups in use (a header filled as the
-- game fills it), the preview, the Boss column (overhead, vertical, both;
-- one boss or more), a boss in combat lengthening the skin, and the arena;
-- then the cells' auras by their tabs (Raid, Battleground, Boss, Arena), in
-- a battleground and out, and with "modern" the client's auras on them.
if not HarnessMode("widgets", { args = args, classOf = classOf, events = events, isSecret = isSecret, ns = ns, secret = secret, watchTick = watchTick }, { all = { function() return all end, function(v) all = v end }, grouped = { function() return grouped end, function(v) grouped = v end }, hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, targetHostile = { function() return targetHostile end, function(v) targetHostile = v end } }) then return end
-- ------------------------------------------------------------ key binding
if not HarnessMode("keybind", { events = events, modsDown = modsDown, ns = ns }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, page = { function() return page end, function(v) page = v end } }) then return end

-- ------------------------------------------------------------ available
-- (2026-11-28) Quests to take on the world map (quests/available.lua): a
-- QuestieDB of givers on two maps; which quests show at level 30 (done, in
-- the log, locked, too high, grey, repeatable, another race's); one marker
-- per giver's place; their places and size at two zooms; the options; a
-- click's waypoint; Questie's own stepping them aside; the options page.
if not HarnessMode("available", { ns = ns }, {  }) then return end

-- ------------------------------------------------------------ unbound
-- (2026-11-27) The Unbound profile (console/unbound.lua, bars/free.lua):
-- every piece on its own holder, in screen units (the screen's top left at
-- 0, 0); the bars' shapes, parked slots and live re-lays; the movers; the
-- minimap in its corner; the bars' paging.
-- (a global: the main chunk is at Lua's 200 locals) bar 1's strips and
-- gryphons, by their rects from its holder's bottom left
if not HarnessMode("unbound_strips", { ns = ns }, { resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

-- (2026-11-30, the user's) the editor's copies' portraits: shown, where
-- against the copy, its size, its picture (a face, a class circle)
function harnessCopyFace(tag)
    -- (drawn as a piece is chosen: the canvas's E.onChoose)
    if ns.editor and ns.editor.onChoose then ns.editor.onChoose() end
    local cv = MedalUIEditor and MedalUIEditor.stage
    local out = {}
    for k, p in ipairs(cv and cv.proxies or {}) do
        if p.shown then
            local f = p.face
            if f and f.shown then
                local pr, fr = resolve(p), resolve(f)
                local t = f.tex
                -- (a class circle's file; else the unit SetPortraitTexture drew)
                local circle = t.texture == ns.CLASS_CIRCLES
                out[#out + 1] = string.format("%d:face %.0fx%.0f at %.0f,%.0f %s%s", k, fr[3] - fr[1], math.abs(fr[2] - fr[4]),
                    fr[1] - pr[1], fr[2] - pr[2], circle and "circle" or ("portrait=" .. tostring(t.portrait)),
                    t.coords and string.format(" u=%.2f-%.2f", t.coords[1], t.coords[2]) or "")
                    -- the bars clear of it (an overhead cell's past its column)
                    .. string.format(" health from %.0f", resolve(p.health)[1] - pr[1])
            else
                out[#out + 1] = k .. ":no face"
            end
        end
    end
    local h = cv and cv.holder
    print("editor copy face " .. tag, table.concat(out, " | "),
        h and string.format("holder=%.0fx%.0f", h:GetWidth(), h:GetHeight()) or "")
end

if not HarnessMode("unbound_units", { ns = ns }, { all = { function() return all end, function(v) all = v end }, castUnit = { function() return castUnit end, function(v) castUnit = v end }, casting = { function() return casting end, function(v) casting = v end } }) then return end

if not HarnessMode("unbound", { events = events, isSecret = isSecret, ns = ns, secret = secret }, { hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, now = { function() return now end, function(v) now = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

-- ------------------------------------------------------------ paging
if not HarnessMode("paging", { events = events, ns = ns }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, page = { function() return page end, function(v) page = v end } }) then return end

pass.editor = args[2] == "editor" or args[3] == "editor" or args[4] == "editor"
-- the unit-frame editor (editor.lua, options/editor.lua): untouched it
-- moves nothing; a place is mirrored across the console's copies; sizes,
-- fonts, Shown and formats reach the buttons; cells resize; Reset gives
-- back what the frame's own code laid; the options are kept per profile or
-- shared as the frame is; edit mode's boxes drag, nudge and leave in a fight
if not HarnessMode("editor", { Region = Region, events = events, isSecret = isSecret, modsDown = modsDown, ns = ns, secret = secret }, { castUnit = { function() return castUnit end, function(v) castUnit = v end }, casting = { function() return casting end, function(v) casting = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, now = { function() return now end, function(v) now = v end } }) then return end

-- Console > Minimap (`minimap`, or `light minimap`): see pass.minimap
if not HarnessMode("minimap", { BlobRing = BlobRing, events = events, ns = ns }, { hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, new = { function() return new end, function(v) new = v end }, page = { function() return page end, function(v) page = v end }, subzone = { function() return subzone end, function(v) subzone = v end } }) then return end

-- Time enough for every fade under way to end (console/fade.lua).
function settleFades()
    for _ = 1, 400 do
        local moving = false
        for _, f in ipairs({ ns.consoleFader, ns.overheadFader, ns.unitsFader }) do
            if f and f:Moving() then
                moving = true
                f.driver.scripts.OnUpdate(f.driver, 0.05)
            end
        end
        if not moving then return end
    end
end

-- (2026-11-29) heal prediction (console/predict.lua) on a console frame
-- each way (the player's fills one way, the target's the other), an
-- overhead cell and a group cell: each layer's value and where it lies.
if not HarnessMode("predict", { events = events, ns = ns, secret = secret }, { moved = { function() return moved end, function(v) moved = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, secretsUsed = { function() return secretsUsed end, function(v) secretsUsed = v end } }) then return end

-- The console's fading (Console > General > Visibility, Opacity) and the
-- overhead's (Console > Overhead > Opacity): console/fade.lua.
if not HarnessMode("fade", { Region = Region, events = events, isSecret = isSecret, ns = ns, secret = secret, watchTick = watchTick }, { castUnit = { function() return castUnit end, function(v) castUnit = v end }, casting = { function() return casting end, function(v) casting = v end }, cursor = { function() return cursor end, function(v) cursor = v end }, grouped = { function() return grouped end, function(v) grouped = v end }, hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, petBar = { function() return petBar end, function(v) petBar = v end }, shapeshiftForms = { function() return shapeshiftForms end, function(v) shapeshiftForms = v end } }) then return end

if not HarnessMode("light", { EditorPass = EditorPass, KeybindPass = KeybindPass, PagingPass = PagingPass, args = args, events = events, ns = ns, pass = pass }, { hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, out = { function() return out end, function(v) out = v end }, threatOf = { function() return threatOf end, function(v) threatOf = v end } }) then return end

for _, unit in ipairs({ "player", "target", "party1", "party2", "party3", "party4" }) do
    local b = ns.units[unit]
    if b and (UnitExists(unit) or b.stub) then
        out(unit .. ".health", b.health, string.format("fill=%s rev=%s text=%s", tostring(b.health.value),
            tostring(b.health.reverse), tostring(b.value and b.value.text)))
        out(unit .. ".power", b.power, string.format("fill=%s shown=%s text=%s", tostring(b.power.value),
            tostring(b.power.shown), tostring(b.powerValue and b.powerValue.text)))
        print(string.format("%s.name\t%s", unit, tostring(b.name.text)))
    end
end
out("minimap", Minimap)
print("secrets handed to widgets", secretsUsed)
if modern then
    -- stunned in combat: the loss of control's times are secret, so the
    -- player's CC mark takes its spiral from the aura's duration object;
    -- out of combat, from its times
    local cc = ns.units.player.ccWidget
    function Region:SetCooldownFromDurationObject(dur) self.start, self.duration = "object", dur.aura end
    local setCooldown = rawget(Region, "SetCooldown")
    function Region:SetCooldown(start, duration) self.start, self.duration = start, duration end
    local function stunned(tag)
        for _, f in ipairs(events.LOSS_OF_CONTROL_ADDED or {}) do f.scripts.OnEvent(f, "LOSS_OF_CONTROL_ADDED") end
        print(tag, "shown=" .. tostring(cc and cc.shown), "icon=" .. tostring(cc and cc.icon.texture),
            "spiral=" .. tostring(cc and cc.cooldown.start) .. "/" .. tostring(cc and cc.cooldown.duration),
            "expires=" .. tostring(cc and cc.expires))
    end
    C_UnitAuras.GetAuraDuration = function(_, id) return { aura = id } end
    lossOfControl = { iconTexture = 132091, startTime = 100, duration = 4, auraInstanceID = 77, priority = 5,
        displayType = 2 }
    stunned("cc stunned")
    lossOfControl = { iconTexture = secret(), startTime = secret(), duration = secret(), auraInstanceID = 77,
        priority = 5, displayType = 2 }
    stunned("cc stunned secret")
    C_UnitAuras.GetAuraDuration = nil
    stunned("cc stunned secret, no duration")
    lossOfControl = nil
    stunned("cc free")
    Region.SetCooldownFromDurationObject, Region.SetCooldown = nil, setCooldown
    local pBuffs = 0
    pBuffs = pBuffs + #harnessRowShows(ns.units.player.buffWidgets)
    print("player.buffs", pBuffs)
end
if not HarnessMode("simparty", { events = events, manaShort = manaShort, ns = ns, savedSimParty = savedSimParty, scaleOf = scaleOf, secret = secret, watchTick = watchTick }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, page = { function() return page end, function(v) page = v end }, petBar = { function() return petBar end, function(v) petBar = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, shapeshiftForms = { function() return shapeshiftForms end, function(v) shapeshiftForms = v end } }) then return end

if not HarnessMode("bags", { events = events, isSecret = isSecret, modsDown = modsDown, ns = ns, pass = pass, secret = secret }, { bagWorld = { function() return bagWorld end, function(v) bagWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, new = { function() return new end, function(v) new = v end }, page = { function() return page end, function(v) page = v end } }) then return end

-- --------------------------------------------------------------- the bank
-- (the bank is Forever's alone: its world is built only with "modern")
if not HarnessMode("bank", { events = events, modsDown = modsDown, ns = ns, pass = pass }, { bagWorld = { function() return bagWorld end, function(v) bagWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, page = { function() return page end, function(v) page = v end } }) then return end

-- ------------------------------------------------------ the inspect window
if not HarnessMode("inspect", { args = args, events = events, ns = ns }, { charWorld = { function() return charWorld end, function(v) charWorld = v end }, moved = { function() return moved end, function(v) moved = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, talentWorld = { function() return talentWorld end, function(v) talentWorld = v end } }) then return end

-- ---------------------------------------------------- the character window
if not HarnessMode("character", { events = events, isSecret = isSecret, ns = ns, pass = pass, secret = secret }, { charWorld = { function() return charWorld end, function(v) charWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

-- the combat tint over the art's grey surface: hidden out of combat,
-- yellow in it, red with any threat, and on the art the group swaps in
local function fire(e, ...)
    for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
end
-- drawn over the art: the same frame and layer, a higher sublevel
local function over(t)
    for _, o in ipairs(t.parent.all_) do
        if o ~= t and o.kind == "Texture" and o.texture and o.texture:match("console%-%a+$")
            and o.layer == t.layer and (o.sub or 0) < (t.sub or 0) then return true end
    end
    return false
end
print("tint over the art", over(ns.tint))
print("tint blend", ns.tint:GetBlendMode())
local function tintState(tag)
    local t, vc = ns.tint, ns.tint.vertex
    print(string.format("tint %s: shown=%s colour=%s texture=%s", tag, tostring(t.shown),
        vc and string.format("%g,%g,%g@%g", vc[1], vc[2], vc[3], vc[4]) or "-",
        tostring(t.texture):match("[^\\]+$")))
end
local function threat(s)
    threatOf = s
    fire("UNIT_THREAT_SITUATION_UPDATE", "player")
end
tintState("out of combat")
inCombat = true
fire("PLAYER_REGEN_DISABLED")
tintState("in combat")
threat(1)
tintState("above the tank")
threat(0)
tintState("below the tank")
threat(3)
tintState("tanking")
if modern then
    threat(secret())
    tintState("secret threat")
end
inCombat = false
fire("PLAYER_REGEN_ENABLED")
tintState("combat over")
threat(2)
tintState("threat out of combat")
-- a reload in combat, with threat
inCombat = true
fire("PLAYER_ENTERING_WORLD")
tintState("reload in combat")
inCombat, threatOf = false, nil

-- (2026-12-06, the user's pick C3 of /workspace/toasts-headed-sheet.png)
-- the toasts: a stub AlertFrame and a toast of each kind as its template
-- makes it (the keys Blizzard's AlertFrameSystems.xml names), dressed as the
-- game shows it; what is parked, what is moved onto the plate, the plate's
-- pieces; the place and the stacking down above the middle
if not HarnessMode("toasts", { Region = Region, modsDown = modsDown, ns = ns }, { resolve = { function() return resolve end, function(v) resolve = v end } }) then return end
if pass.toast then ToastPass() end
if pass.keybind then KeybindPass() end
if pass.paging then PagingPass() end
if pass.unbound then UnboundPass() end
if pass.unbound then TipOutsideCases() end
if pass.available then AvailablePass() end
if pass.editor then EditorPass() end

if not HarnessMode("dispel", { classOf = classOf, fire = fire, isSecret = isSecret, ns = ns, pass = pass, secret = secret }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, modern = { function() return modern end, function(v) modern = v end }, now = { function() return now end, function(v) now = v end }, threatOf = { function() return threatOf end, function(v) threatOf = v end } }) then return end

-- `face [modern]` (and every other pass, for Marcellus): the face each
-- text was drawn in, counted; the option on General; the companions' word
do
    local counts = {}
    for _, r in ipairs(all) do
        local face = r.font and tostring(r.font[1])
        local name = face and (face:find("MarcellusSC") and "marcellus" or face:find("Forum") and "forum")
        if name then counts[name] = (counts[name] or 0) + 1 end
    end
    local spec
    for _, page in ipairs(ns.OptionPages()) do
        if page.id == "general" then
            for _, g in ipairs(page.groups or {}) do
                for _, item in ipairs(g.items or {}) do
                    if item.key == "medaluiFace" then spec = item end
                end
            end
        end
    end
    local fonts = ns.Fonts()
    print("face", "marcellus=" .. (counts.marcellus or 0) .. " forum=" .. (counts.forum or 0) .. " any="
        .. tostring((counts.marcellus or 0) + (counts.forum or 0) > 100),
        "companions=" .. tostring(MedalUIFontFace and MedalUIFontFace:match("[^\\]+$")),
        "reading=" .. fonts[1][2] .. ":" .. tostring(ns.FontPath("marcellus"):match("[^\\]+$")),
        "option=" .. (spec and (spec.label .. " " .. #spec.choices .. " reload=" .. tostring(spec.reload)
            .. " now=" .. tostring(ns.db.medaluiFace)) or "none"))
end

-- `look [bare] [modern]`: the Action Bar page's Text and Cooldowns options
-- on the first and last of the bar's buttons: at login, changed on the page,
-- keybind text hidden, and put back, where every line matches "login" again.
-- The overhead's buttons are not the bar's and keep their own.
if not HarnessMode("look", { ns = ns, pass = pass }, { page = { function() return page end, function(v) page = v end } }) then return end

-- `move [light]`: the consoles' place and scale. The page's sliders, the
-- strips keeping their own size, the profile switch, Edit Mode's movers (a
-- drag, a click and its popup), and a change in combat waiting for it to end.
if not HarnessMode("move", { fire = fire, modsDown = modsDown, ns = ns, pass = pass }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, page = { function() return page end, function(v) page = v end } }) then return end
if pass.minimap then MinimapPass() end
if pass.fade then FadePass() end
if pass.predict then PredictPass() end

-- A refused aura read (console/auras.lua's Read): inside a secure call the
-- client errors on an aura it holds secret rather than return a secret. The
-- frame must not raise, must show what it read, and scans once more after.
if (args[2] == "auraguard" or args[3] == "auraguard") and C_UnitAuras then
    local timers = {}
    C_Timer = { After = function(_, fn) table.insert(timers, fn) end }
    local function runTimers()
        local now = timers
        timers = {}
        for _, fn in ipairs(now) do fn() end
    end
    local refuse = false
    local saved = C_UnitAuras.GetAuraDataByIndex
    C_UnitAuras.GetAuraDataByIndex = function(unit, i, filter)
        if refuse then error("Auras cannot be accessed when secret while tainted by 'MedalUI'") end
        if unit == "player" and filter == "HELPFUL|PLAYER" and i <= 2 then
            return { auraInstanceID = 900 + i, icon = 136000 + i, applications = 0, duration = 30,
                expirationTime = 60 }
        end
        return nil
    end
    local savedTimed = C_UnitAuras.DoesAuraHaveExpirationTime
    C_UnitAuras.DoesAuraHaveExpirationTime = function() return true end
    ns.SetOption("auraBuffs", true)
    local b = ns.units.player
    local function state(tag, ok, err)
        local n = 0
        n = n + #harnessRowShows(b.buffWidgets)
        print("auraguard " .. tag, "raised=" .. tostring(not ok) .. (ok and "" or " " .. tostring(err)),
            "buffs shown=" .. n, "rescans waiting=" .. #timers)
    end
    state("readable", pcall(ns.UpdateUnitAuras, b))
    refuse = true
    state("refused", pcall(ns.UpdateUnitAuras, b))
    refuse = false
    state("the rescan", pcall(runTimers))
    -- refused again on the rescan: no third try
    refuse = true
    pcall(ns.UpdateUnitAuras, b)
    state("refused twice", pcall(runTimers))
    refuse = false
    C_UnitAuras.GetAuraDataByIndex, C_UnitAuras.DoesAuraHaveExpirationTime = saved, savedTimed
end

-- The unit rows in combat (console/overhead.lua's unitRow; the 2026-11-02
-- screenshot): the pet alone over a full pet bar, then the target's target
-- turns up mid-fight, on the upper deck over it (2026-11-23). The layout
-- waits for combat to end, so the rows lay themselves out: no cell over
-- another, each on its own deck, inside its floor.
if not HarnessMode("unitrow", { args = args, events = events, ns = ns, scaleOf = scaleOf }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, page = { function() return page end, function(v) page = v end }, petBar = { function() return petBar end, function(v) petBar = v end }, resolve = { function() return resolve end, function(v) resolve = v end }, shapeshiftForms = { function() return shapeshiftForms end, function(v) shapeshiftForms = v end } }) then return end

-- Detached overhead cells (mockup D3, 2026-11-11): alt+drag a cell off the
-- overhead to stand on its own; the pet takes its bar, docked under it;
-- alt+drag back onto the unit deck to rejoin the row.
if not HarnessMode("detach", { args = args, events = events, modsDown = modsDown, ns = ns }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, page = { function() return page end, function(v) page = v end }, petBar = { function() return petBar end, function(v) petBar = v end } }) then return end

-- ------------------------------------------------------------ the spellbook
if not HarnessMode("spellbook", { events = events, modsDown = modsDown, ns = ns, pass = pass }, { bookWorld = { function() return bookWorld end, function(v) bookWorld = v end }, cursor = { function() return cursor end, function(v) cursor = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end } }) then return end

-- -------------------------------------------------------------- the talents
if not HarnessMode("talents", { classOf = classOf, events = events, ns = ns, pass = pass }, { bookWorld = { function() return bookWorld end, function(v) bookWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, talentWorld = { function() return talentWorld end, function(v) talentWorld = v end } }) then return end

if not HarnessMode("professions", { buffs = buffs, events = events, ns = ns, pass = pass }, { bookWorld = { function() return bookWorld end, function(v) bookWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, new = { function() return new end, function(v) new = v end }, now = { function() return now end, function(v) now = v end }, profWorld = { function() return profWorld end, function(v) profWorld = v end } }) then return end

-- ------------------------------------------------------- the quest tracker
if not HarnessMode("quests", { buffs = buffs, events = events, modsDown = modsDown, ns = ns, pass = pass }, { charWorld = { function() return charWorld end, function(v) charWorld = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, questWorld = { function() return questWorld end, function(v) questWorld = v end } }) then return end

-- ------------------------------------------------------------ the quest log
-- (in a function of its own: the main chunk's locals are near Lua's limit)
if not HarnessMode("questlog", { events = events, modsDown = modsDown, ns = ns, pass = pass, secret = secret }, { charWorld = { function() return charWorld end, function(v) charWorld = v end }, new = { function() return new end, function(v) new = v end }, questWorld = { function() return questWorld end, function(v) questWorld = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

-- ------------------------------------------------------------ the NPC box
if not HarnessMode("npc", { Region = Region, events = events, modsDown = modsDown, ns = ns, pass = pass, secret = secret }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, new = { function() return new end, function(v) new = v end }, now = { function() return now end, function(v) now = v end }, npcWorld = { function() return npcWorld end, function(v) npcWorld = v end } }) then return end

if not HarnessMode("mail", { events = events, modsDown = modsDown, ns = ns, pass = pass }, { mailWorld = { function() return mailWorld end, function(v) mailWorld = v end } }) then return end

-- ------------------------------------------------------------ the LFG / Who window
if not HarnessMode("lfg", { events = events, ns = ns, pass = pass, secret = secret }, { grouped = { function() return grouped end, function(v) grouped = v end }, now = { function() return now end, function(v) now = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

if not HarnessMode("gamemenu", { Region = Region, fire = fire, ns = ns, pass = pass, secret = secret }, { inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

if not HarnessMode("cdm", { Region = Region, events = events, isSecret = isSecret, ns = ns, pass = pass, secret = secret }, { hasTarget = { function() return hasTarget end, function(v) hasTarget = v end }, inCombat = { function() return inCombat end, function(v) inCombat = v end }, mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, now = { function() return now end, function(v) now = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

-- --------------------------------------------------------- click casting
if not HarnessMode("cc", { modsDown = modsDown, ns = ns, pass = pass }, { mouseOver = { function() return mouseOver end, function(v) mouseOver = v end }, resolve = { function() return resolve end, function(v) resolve = v end } }) then return end

if not HarnessMode("fixes", { events = events, ns = ns, pass = pass }, { inCombat = { function() return inCombat end, function(v) inCombat = v end } }) then return end

if pass.radial then
    assert(loadfile("tools/harness/radial.lua"))({ events = events, setCombat = function(on) inCombat = on end,
        medalui = ns, pointAt = function(r) mouseOver = r or false end })
end
if pass.tooltips then
    assert(loadfile("tools/harness/tooltips.lua"))({ events = events, medalui = ns, region = Region })
end
-- (2026-12-13) F1 Forever's window in the iron (window/f1skin.lua)
if args[2] == "f1skin" then
    assert(loadfile("tools/harness/f1skin.lua"))({ medalui = ns, fire = fire })
end
-- (2026-12-14) Overview > General > Blizzard tweaks (tweaks.lua)
if args[2] == "tweaks" then
    assert(loadfile("tools/harness/tweaks.lua"))({ medalui = ns, events = events,
        combat = function(v) inCombat = v end, overrides = function() return overrides end })
end

-- A live row's icons at the row's size (console/auras.lua's Live): the
-- client's frames keep the size they were made at, so a new size (the
-- editor's) makes the row a new container. 2026-11-23: the target's
-- debuffs were 15 px icons a 40 px step apart, the size having come after
-- them in combat.
if (args[2] == "liverow" or args[3] == "liverow") and modern then
    local realExists = UnitExists
    function UnitExists(u) return u == "target" or realExists(u) end
    local t = ns.units.target
    local was = ns.db.editUnit
    local function state(tag)
        ns.UpdateUnitAuras(t)
        for _, id in ipairs({ "buffWidgets", "mineWidgets" }) do
            local row = t[id]
            local c, o = row.live, {}
            local g = c and c.groups.row
            for i, btn in ipairs(g and g.frames or {}) do o[#o + 1] = i .. ":w" .. tostring(btn.w) end
            -- (idle: icons a hidden container still fills; one set aside is emptied)
            local shown, made, idle = 0, 0, 0
            for _, f in ipairs(harnessContainers) do
                if f.parent == t.health and f.groups.row and f.groups.row.filter:find(
                    id == "buffWidgets" and "HELPFUL" or "HARMFUL", 1, true) then
                    made = made + 1
                    if f.shown then shown = shown + 1 end
                    if not f.shown and f ~= c then
                        for _, btn in ipairs(f.groups.row.frames) do if btn.shown then idle = idle + 1 end end
                    end
                end
            end
            print("liverow " .. tag, id, "row=w" .. tostring(row[1]:GetWidth()),
                "laid=w" .. tostring(g and g.layout and g.layout.elementWidth), "icons " .. table.concat(o, " "),
                "containers shown=" .. shown .. " made=" .. made .. " idle icons=" .. idle)
        end
    end
    state("start")
    ns.SetOption("editUnit", { buffs = { size = 30, out = "right" }, mine = { size = 30, out = "right" } })
    state("size 30")
    inCombat = true
    ns.SetOption("editUnit", { buffs = { size = 40, out = "right" }, mine = { size = 40, out = "right" } })
    state("size 40 in combat")
    inCombat = false
    state("after combat")
    ns.SetOption("editUnit", was)
    state("size back")
    -- the size back again, kept: an aura more is drawn at it, by the
    -- container reused (one a size, so no more made)
    ns.SetOption("editUnit", { buffs = { size = 30, out = "right" }, mine = { size = 30, out = "right" } })
    table.insert(buffs, { id = 98, icon = "fresh", timed = true })
    state("size 30 again, an aura more")
    table.remove(buffs)
    ns.SetOption("editUnit", was)
end

