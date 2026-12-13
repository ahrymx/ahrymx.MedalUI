-- Blizzard's toasts in the iron (2026-12-06, the user's: "reskins of
-- blizzard's item, recipe, achievement/legacy, and similar toasts. Metallic
-- chrome to fit the new style"; every kind, every achievement's variant;
-- their pick C3 "Icon column" of /workspace/toasts-headed-sheet.png).
--
-- Each toast the game shows (AlertFrame's queues: loot, money, honor,
-- recipes, achievements and their criteria, pets, mounts, toys, dungeons,
-- scenarios, world quests, garrisons...) is dressed as it comes, after its
-- set-up has filled it (AlertFrame:AddAlertFrame, hooked): a slim iron
-- plate (ns.iron.Plate); its icon in bar 1's socket the plate's height at
-- the left; over the words a band with its step, the label on it; the name
-- on an ink well under it. An achievement's points on an iron key at the
-- band's end, a guild's with the guild's glyph by it, a Feat of Strength's
-- a star. The game's art is parked (on a hidden frame: never shown, what
-- its set-up or animations do); its icon and words are moved onto ours.
-- What a toast is comes from what it holds, not its template's name, so a
-- toast this does not know is dressed too.
--
-- Its place: a holder of ours (the Edit Mode mover "Toasts", movers.lua,
-- or Alt + drag on a toast),
-- AlertFrame kept on it. Above the screen's middle the toasts stack down
-- from it instead of up. Its scale is the toasts'. One for every profile.
local _, ns = ...
local Tr = ns.L

local T = {}
ns.toasts = T

local I = ns.iron
local BAGS = ns.media .. "bags\\"
local GLYPHS = ns.media .. "strips\\"
local GOLD, GOLD_D = ns.gold.light, ns.gold.dark
local DIM = { 0.67, 0.65, 0.59 }

local PLATE_H = 74                      -- the plate (the toasts' 76 to 96 tall)
local PLATE_W = { 264, 300 }            -- the toast's width, kept to these
local IN = 14                           -- the icon's inset from the plate's edge (its rim)
local GAP = 10                          -- from the icon to the band
local BAND_H = 18                       -- the band (the windows' head, 30, at this height)
local K = BAND_H / 30
local END_W = 15 * K                    -- its ends' cut corners (iron.lua's END_W)
local STEP_W, STEP_H = 110, 18 * K    -- the step under it, stretched
local SLANT = 66 / 72                   -- where its slant meets the band (iron.lua's STEP_X of STEP_W)
local HEAD_UNITS = 120 * K              -- the band's tile across
local WELL_TOP = 4                      -- from the band's foot to the well
local BASE_Y = 128                      -- AlertFrame's own place: up from the screen's foot
T.PLATE_H = PLATE_H

-- ------------------------------------------------------------ the parts
-- The icon, the label and the name: the first of each a toast has.
local ICONS = {
    { "lootItem", "Icon" }, { "Icon", "Texture" }, { "Icon" }, { "dungeonTexture" }, { "QuestTexture" },
    { "EncounterIcon", "Portrait" }, { "Portrait" }, { "EmblemIcon" }, { "DigsiteTypeTexture" },
}
local LABELS = { "Label", "Unlocked", "TitleText", "completionText", "ToastText", "HeaderLabel", "CollectedLabel",
    "CompletedLabel", "DigsiteType", "Type", "Title" }
local NAMES = { "ItemName", "UpgradeQualityItemName", "Name", "Amount", "instanceName", "dungeonName", "QuestName",
    "ZoneName", "GuildName", "DecorName", "TaskName", "Title", "Description" }

local function Get(f, path)
    local v = f
    for _, k in ipairs(path) do
        v = type(v) == "table" and v[k] or nil
    end
    return v
end
local function Is(r, kind)
    return type(r) == "table" and r.GetObjectType and r:GetObjectType() == kind
end
local function First(f, keys, kind, not1)
    for _, k in ipairs(keys) do
        local r = type(k) == "table" and Get(f, k) or f[k]
        if Is(r, kind) and r ~= not1 then return r end
    end
end

-- Every region of a frame and its children, but in buttons (a dungeon's
-- rewards keep their own art and clicks)
local function Regions(f, out)
    out = out or {}
    for _, r in ipairs({ f:GetRegions() }) do out[#out + 1] = r end
    for _, c in ipairs({ f:GetChildren() }) do
        if c:GetObjectType() ~= "Button" then Regions(c, out) end
    end
    return out
end

-- ------------------------------------------------------------ the dress
local deco = {}         -- ours, by the game's toast
T.deco = deco

local function Tex(owner, layer, sub, file)
    local t = owner:CreateTexture(nil, layer, nil, sub)
    if file then t:SetTexture(file) end
    return t
end

-- the band (the windows' head, iron.lua's I.Head, at BAND_H): its ends cut,
-- its middle tiled; the step under its left; a gold line along its foot
local function Band(owner)
    local b = {}
    b.mid = Tex(owner, "BACKGROUND", -1)
    b.mid:SetTexture(BAGS .. "head", "REPEAT", "CLAMP")
    if b.mid.SetHorizTile then b.mid:SetHorizTile(true) end
    b.mid:SetHeight(BAND_H)
    b.endL = Tex(owner, "BACKGROUND", -1, BAGS .. "head-end")
    b.endR = Tex(owner, "BACKGROUND", -1, BAGS .. "head-end")
    b.endR:SetTexCoord(1, 0, 0, 1)
    b.endL:SetSize(END_W, BAND_H)
    b.endR:SetSize(END_W, BAND_H)
    b.step = Tex(owner, "BACKGROUND", -1, BAGS .. "step")
    b.step:SetSize(STEP_W, STEP_H)
    b.hair = Tex(owner, "BORDER", 2)
    b.hair:SetColorTexture(GOLD_D[1], GOLD_D[2], GOLD_D[3], 0.65)
    b.hair:SetHeight(1)
    function b.Place(left, top, right)
        b.endL:ClearAllPoints()
        b.endL:SetPoint("TOPLEFT", left, "TOPRIGHT", GAP, top)
        b.endR:ClearAllPoints()
        b.endR:SetPoint("TOPRIGHT", right, "TOPRIGHT", -IN + 4, top - IN)     -- (left: the icon's top, IN down)
        b.mid:ClearAllPoints()
        b.mid:SetPoint("TOPLEFT", b.endL, "TOPRIGHT")
        b.mid:SetPoint("TOPRIGHT", b.endR, "TOPLEFT")
        b.step:ClearAllPoints()
        b.step:SetPoint("TOPLEFT", b.endL, "TOPLEFT", 0, -(BAND_H - 1))
        b.hair:ClearAllPoints()
        b.hair:SetPoint("TOPLEFT", b.endL, "TOPLEFT", STEP_W * SLANT, -(BAND_H - 1))
        b.hair:SetPoint("TOPRIGHT", b.endR, "TOPRIGHT", 0, -(BAND_H - 1))
    end
    function b.Fit(w)
        if w and w > 2 * END_W then b.mid:SetTexCoord(0, (w - 2 * END_W) / HEAD_UNITS, 0, 1) end
    end
    return b
end

-- the ink well the name sits on: cut into the iron (a dark line along its
-- top and near side, a faint lit lip along its foot)
local function Well(owner)
    local w = {}
    local ink = ns.colors.ink
    w.ink = Tex(owner, "BORDER", -2)
    w.ink:SetColorTexture(ink[1], ink[2], ink[3], 0.82)
    w.top = Tex(owner, "BORDER", -1)
    w.top:SetColorTexture(0, 0, 0, 0.8)
    w.top:SetHeight(1)
    w.left = Tex(owner, "BORDER", -1)
    w.left:SetColorTexture(0, 0, 0, 0.8)
    w.left:SetWidth(1)
    w.foot = Tex(owner, "BORDER", -1)
    w.foot:SetColorTexture(1, 0.95, 0.85, 0.1)
    w.foot:SetHeight(1)
    function w.Place(tl, tlx, tly, br, brx, bry)
        w.ink:ClearAllPoints()
        w.ink:SetPoint("TOPLEFT", tl, "TOPLEFT", tlx, tly)
        w.ink:SetPoint("BOTTOMRIGHT", br, "BOTTOMRIGHT", brx, bry)
        for _, e in ipairs({ { w.top, "TOPLEFT", "TOPRIGHT" }, { w.left, "TOPLEFT", "BOTTOMLEFT" },
            { w.foot, "BOTTOMLEFT", "BOTTOMRIGHT" } }) do
            e[1]:ClearAllPoints()
            e[1]:SetPoint(e[2], w.ink, e[2])
            e[1]:SetPoint(e[3], w.ink, e[3])
        end
    end
    return w
end

-- A word of ours on the iron: our font, shadowed as engraved.
local function Words(fs, size, color)
    if not fs then return end
    fs:SetFont(ns.font, size, "")
    I.Engrave(fs)
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
end

-- The game's default yellow (GameFontNormal), which ours is in gold.
local function Yellow(fs)
    local r, g, b = fs:GetTextColor()
    return r and r > 0.99 and g and g > 0.78 and g < 0.86 and b and b < 0.1
end

-- shrunk till it fits its room, from size down to 10
local function Fit(fs, size, room)
    fs:SetFont(ns.font, size, "")
    while size > 10 and (fs:GetStringWidth() or 0) > room do
        size = size - 1
        fs:SetFont(ns.font, size, "")
    end
end

-- Dress a toast, once: its parts found, the game's art parked, ours made.
local function Build(f)
    local d = { roles = {} }
    deco[f] = d
    -- its regions, before ours are made on it
    local regions = Regions(f)
    d.park = CreateFrame("Frame", nil, f)
    d.park:Hide()
    -- the plate under the toast's buttons; ours over them
    d.plate = I.Plate(f)
    d.plate:SetFrameLevel(f:GetFrameLevel())
    d.over = CreateFrame("Frame", nil, f)
    d.over:SetFrameLevel(f:GetFrameLevel() + 12)
    d.over:SetAllPoints(d.plate)
    -- its parts
    d.icon = nil
    for _, path in ipairs(ICONS) do
        local r = Get(f, path)
        if Is(r, "Texture") then d.icon = r break end
    end
    d.label = First(f, LABELS, "FontString")
    d.name = First(f, NAMES, "FontString", d.label)
    d.points = Get(f, { "Shield", "Points" })
    d.points = Is(d.points, "FontString") and d.points or nil
    d.achievement = f.Shield ~= nil
    -- the rest: its art parked; its words (a roll, a count, a level) kept
    -- aside, the first with something to say at the band's end
    d.extras = {}
    local keep = { [d.icon or 0] = true, [d.label or 0] = true, [d.name or 0] = true }
    for _, r in ipairs(regions) do
        if not keep[r] then
            local kind = r:GetObjectType()
            if kind == "Texture" or kind == "MaskTexture" then
                r:SetParent(d.park)
            elseif kind == "FontString" then
                if r == d.points or (d.achievement and r == f.GuildName) then
                    r:SetParent(d.park)
                elseif not d.label and r:GetText() and r:GetText() ~= "" then
                    d.label = r         -- an unnamed one (a scenario's "Scenario Completed")
                else
                    r:SetParent(d.over)
                    d.extras[#d.extras + 1] = r
                end
            end
        end
    end
    -- ours: the icon's slot and socket (a glyph where the toast has no icon)
    d.slot = CreateFrame("Frame", nil, d.over)
    d.socket = I.Socket(d.plate, d.slot, "BORDER", 1)
    d.glyph = Tex(d.over, "ARTWORK", 1, GLYPHS .. "achievement")
    d.glyph:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
    if d.icon then
        d.icon:SetParent(d.over)
        d.icon:SetDrawLayer("ARTWORK", 0)
        -- its round mask off: square in its square socket
        if d.icon.GetNumMaskTextures and d.icon.GetMaskTexture and d.icon.RemoveMaskTexture then
            for i = (d.icon:GetNumMaskTextures() or 0), 1, -1 do
                local m = d.icon:GetMaskTexture(i)
                if m then d.icon:RemoveMaskTexture(m) end
            end
        end
    end
    d.band = Band(d.plate)
    d.well = Well(d.plate)
    if d.label then d.label:SetParent(d.over) end
    if d.name then d.name:SetParent(d.over) end
    -- the points' key at the band's end; the guild's glyph by it
    d.keyBox = CreateFrame("Frame", nil, d.over)
    d.keyBox:SetSize(36, 14)
    d.key = I.Key(d.over, d.keyBox, "BORDER", 0)
    d.pts = d.over:CreateFontString(nil, "OVERLAY")
    d.pts:SetPoint("CENTER", d.keyBox, "CENTER", 0, 0)
    d.star = Tex(d.over, "OVERLAY", 1, GLYPHS .. "achievement")
    d.star:SetSize(11, 11)
    d.star:SetPoint("CENTER", d.keyBox, "CENTER", 0, 0)
    d.star:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
    d.guild = Tex(d.over, "OVERLAY", 1, GLYPHS .. "guild")
    d.guild:SetSize(11, 11)
    d.guild:SetVertexColor(DIM[1], DIM[2], DIM[3], 1)
    -- a lit sweep across the plate as it comes (the game's shine parked)
    d.shine = Tex(d.over, "OVERLAY", 2)
    d.shine:SetColorTexture(1, 0.94, 0.8, 0.14)
    d.shine:SetBlendMode("ADD")
    d.shine:SetSize(26, PLATE_H - 2 * IN + 6)
    if d.shine.SetGradient and CreateColor then
        d.shine:SetColorTexture(1, 1, 1, 1)
        d.shine:SetGradient("HORIZONTAL", CreateColor(1, 0.94, 0.8, 0), CreateColor(1, 0.94, 0.8, 0.16))
    end
    d.shine:SetAlpha(0)
    if d.over.CreateAnimationGroup then
        local g = d.shine:CreateAnimationGroup()
        local a = g:CreateAnimation("Alpha")
        a:SetFromAlpha(0)
        a:SetToAlpha(1)
        a:SetDuration(0.25)
        a:SetOrder(1)
        local m = g:CreateAnimation("Translation")
        m:SetDuration(0.9)
        m:SetOrder(1)
        d.sweep, d.sweepMove = g, m
        local o = g:CreateAnimation("Alpha")
        o:SetFromAlpha(1)
        o:SetToAlpha(0)
        o:SetStartDelay(0.65)
        o:SetDuration(0.25)
        o:SetOrder(1)
        g:SetScript("OnFinished", function() d.shine:SetAlpha(0) end)
    end
    return d
end

-- Laid out each time it shows: what it says now, its size, its words.
local function Lay(f, d)
    local fw = f:GetWidth() or PLATE_W[1]
    local w = math.max(PLATE_W[1], math.min(PLATE_W[2], fw - 8))
    d.plate:ClearAllPoints()
    d.plate:SetPoint("CENTER", f, "CENTER", 0, 0)
    d.plate:SetSize(w, PLATE_H)
    if d.plate.Lay then d.plate.Lay() end
    -- the icon, the plate's height in its socket
    local s = PLATE_H - 2 * IN
    d.slot:ClearAllPoints()
    d.slot:SetPoint("TOPLEFT", d.plate, "TOPLEFT", IN, -IN)
    d.slot:SetSize(s, s)
    local icon = d.icon and d.icon:GetTexture() and d.icon or nil
    if d.icon then
        d.icon:ClearAllPoints()
        d.icon:SetPoint("TOPLEFT", d.slot, "TOPLEFT", 1, -1)
        d.icon:SetPoint("BOTTOMRIGHT", d.slot, "BOTTOMRIGHT", -1, 1)
        -- (2026-12-07, in game: "Cannot set tex coords when texture has
        -- mask", a recipe's toast) its round mask off each time it shows
        -- (the game's set-up rounds it again: SetMask, or a mask texture):
        -- the socket is square; then its edges trimmed, and never an error
        -- if a mask stays
        if d.icon.SetMask then pcall(d.icon.SetMask, d.icon, "") end
        if d.icon.GetNumMaskTextures and d.icon.RemoveMaskTexture then
            for i = d.icon:GetNumMaskTextures(), 1, -1 do
                local m = d.icon:GetMaskTexture(i)
                if m then d.icon:RemoveMaskTexture(m) end
            end
        end
        pcall(d.icon.SetTexCoord, d.icon, 0.08, 0.92, 0.08, 0.92)
        d.icon:SetShown(icon ~= nil)
    end
    d.glyph:SetShown(not icon)
    d.glyph:ClearAllPoints()
    d.glyph:SetPoint("CENTER", d.slot, "CENTER", 0, 0)
    d.glyph:SetSize(s - 16, s - 16)
    -- the band over the words, the well under it
    d.band.Place(d.slot, IN - 6, d.plate)
    local bw = w - IN - s - GAP - (IN - 4)
    d.band.Fit(bw)
    d.well.Place(d.band.endL, 0, -(BAND_H + WELL_TOP), d.plate, -IN, IN - 1)
    -- the label on the band
    local right = 8                     -- what the band's end holds, from its right
    if d.label then
        Words(d.label, 9, GOLD)
        d.label:ClearAllPoints()
        d.label:SetPoint("LEFT", d.band.endL, "LEFT", 8, 0)
        d.label:SetJustifyH("LEFT")
        d.label:SetWordWrap(false)
        d.label:SetAlpha(1)
    end
    -- the points (or a Feat of Strength's star), the guild's glyph by them
    local pts = d.points and d.points:IsShown() and d.points:GetText()
    pts = pts and pts ~= "" and pts ~= "0" and pts or nil
    local shield = d.achievement and f.Shield and f.Shield:IsShown()
    d.keyBox:ClearAllPoints()
    d.keyBox:SetPoint("RIGHT", d.band.endR, "RIGHT", -6, 0)
    d.key.SetAlpha(shield and 1 or 0)
    Words(d.pts, 10, GOLD)
    d.pts:SetText(pts or "")
    d.pts:SetShown(shield and pts ~= nil)
    d.star:SetShown(shield and not pts)
    local guild = d.achievement and f.GuildBanner and f.GuildBanner:IsShown()
    d.guild:SetShown(guild and true or false)
    d.guild:ClearAllPoints()
    d.guild:SetPoint("RIGHT", d.keyBox, "LEFT", -6, 0)
    if shield then right = 6 + 36 + (guild and 17 or 0) + 6 end
    -- an extra word (a roll, a count): the first with something to say, at
    -- the band's end where no points are; the rest kept out of sight
    local shown
    for _, fs in ipairs(d.extras) do
        local say = not shield and not shown and fs:IsShown() and fs:GetText() and fs:GetText() ~= ""
        if say then
            shown = fs
            Words(fs, 9, DIM)
            fs:ClearAllPoints()
            fs:SetPoint("RIGHT", d.band.endR, "RIGHT", -8, 0)
            fs:SetJustifyH("RIGHT")
            right = 8 + math.ceil(fs:GetStringWidth() or 0) + 6
        end
        fs:SetAlpha(say and 1 or 0)
    end
    if d.label then d.label:SetWidth(math.max(20, bw - 16 - right)) end
    -- the name on the well, in its quality's colour (the game's yellow ours)
    if d.name then
        local yellow = Yellow(d.name)
        d.name:ClearAllPoints()
        d.name:SetPoint("LEFT", d.well.ink, "LEFT", 8, 0)
        d.name:SetJustifyH("LEFT")
        d.name:SetWordWrap(false)
        local room = bw - 16
        d.name:SetWidth(room)
        Fit(d.name, 13, room)
        I.Engrave(d.name)
        if yellow then d.name:SetTextColor(GOLD[1], GOLD[2], GOLD[3]) end
        d.name:SetAlpha(1)
    end
    -- the sweep, across the words
    if d.sweep then
        d.sweep:Stop()
        d.shine:ClearAllPoints()
        d.shine:SetPoint("LEFT", d.band.endL, "LEFT", 0, -(PLATE_H - 2 * IN) / 2 + BAND_H / 2)
        d.sweepMove:SetOffset(bw - 26, 0)
        d.sweep:Play()
    end
end

-- ------------------------------------------------------------ the place
local holder = CreateFrame("Frame", "MedalUIToasts", UIParent)
holder:SetSize(PLATE_W[1], PLATE_H)
holder:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, BASE_Y)
ns.toastHolder = holder
local down = false              -- above the screen's middle: the toasts stack down
local anchoring = false
local hooked = {}               -- the toasts whose anchor we follow

local function Scale() return tonumber(ns.db and ns.db.toastsScale) or 1 end

local function Restack()
    if AlertFrame and AlertFrame.UpdateAnchors then pcall(AlertFrame.UpdateAnchors, AlertFrame) end
end

local function Anchor()
    if not AlertFrame then return end
    anchoring = true
    AlertFrame:ClearAllPoints()
    if down then
        AlertFrame:SetPoint("TOP", holder, "TOP", 0, 0)
    else
        AlertFrame:SetPoint("BOTTOM", holder, "BOTTOM", 0, 0)
    end
    anchoring = false
end

-- From the saved place: offsets in design units (a 1080-high screen), as
-- the console's (movers.lua); its size a toast's at the toasts' scale.
function T.Place()
    local dh = ns.layout and ns.layout.designHeight or 1080
    local uh = UIParent:GetHeight() or dh
    local ds = uh > 0 and uh / dh or 1
    local k = Scale()
    if k <= 0 then k = 1 end
    holder:SetScale(ds)
    holder:SetSize(PLATE_W[1] * k / ds, PLATE_H * k / ds)
    holder:ClearAllPoints()
    holder:SetPoint("BOTTOM", UIParent, "BOTTOM", tonumber(ns.db.toastsX) or 0,
        BASE_Y / ds + (tonumber(ns.db.toastsY) or 0))
    -- down when its middle is above the screen's
    local y = BASE_Y / ds + (tonumber(ns.db.toastsY) or 0) + PLATE_H * k / ds / 2
    local was = down
    down = y > dh / 2
    Anchor()
    for f in pairs(hooked) do
        if f:IsShown() then
            f:SetScale(k)
            -- turned round: its anchor the other way cleared (the game's
            -- stacking sets a point without clearing the one before)
            if was ~= down then f:ClearAllPoints() end
        end
    end
    if was ~= down or down then Restack() end
end
ns.PlaceToasts = T.Place
function T.Down() return down end

-- A toast stacked on the one before: up from its top, or down from its
-- foot while the toasts go down.
local function Follow(f)
    if hooked[f] then return end
    hooked[f] = true
    hooksecurefunc(f, "SetPoint", function(self, point, rel, relPoint, _, y)
        if anchoring or not down then return end
        if point == "BOTTOM" and relPoint == "TOP" then
            anchoring = true
            self:ClearAllPoints()
            self:SetPoint("TOP", rel, "BOTTOM", 0, -(y or 10))
            anchoring = false
        end
    end)
end

-- (2026-12-13, the user's: "let the toasts be moveable without edit mode")
-- Alt + drag on a toast moves them all, kept as the Edit Mode mover keeps
-- it (movers.lua's dragger). The toast stops taking the mouse for the
-- press, so letting go is not a click (a loot toast's opens the bags).
local drag, held
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    if not drag then self:Hide() return end
    if IsMouseButtonDown("LeftButton") then
        drag.Update()
        return
    end
    drag.Stop()
    drag = nil
    self:Hide()
    local f = held
    held = nil
    if f then C_Timer.After(0, function() f:EnableMouse(true) end) end
end)
local grabbed = {}
local function Grab(f)
    if grabbed[f] or not f.HookScript then return end
    grabbed[f] = true
    f:HookScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or not IsAltKeyDown() or drag then return end
        drag = ns.ConsoleDragger and ns.ConsoleDragger("toasts")
        if not drag then return end
        drag.Start()
        held = self
        self:EnableMouse(false)
        driver:Show()
    end)
end
T.Grab, T.dragDriver = Grab, driver       -- (the harness)

-- ------------------------------------------------------------ the hooks
function T.Dress(f)
    if not f then return end
    Follow(f)
    Grab(f)
    f:SetScale(Scale())
    if ns.db.toastSkin == false then return end
    local d = deco[f] or Build(f)
    Lay(f, d)
end

local function Hook()
    if T.hooked or not AlertFrame or not AlertFrame.AddAlertFrame then return end
    T.hooked = true
    hooksecurefunc(AlertFrame, "AddAlertFrame", function(_, f)
        local ok, err = pcall(T.Dress, f)
        if not ok and geterrorhandler then geterrorhandler()(err) end
        -- its first stacking was before its anchor was followed
        if down then Restack() end
    end)
    hooksecurefunc(AlertFrame, "SetPoint", function()
        if not anchoring then Anchor() end
    end)
    T.Place()
end
T.Hook = Hook
ns.On("PLAYER_LOGIN", Hook)
ns.On("UI_SCALE_CHANGED", function() T.Place() end)
ns.On("DISPLAY_SIZE_CHANGED", function() T.Place() end)

-- ------------------------------------------------------------ test toasts
-- One of each kind the client can show: an item, money, a recipe, an
-- achievement (when the client has them), a Feat of Strength and a guild's.
local TEST = {
    item = 6948,                -- Hearthstone
    recipe = 2330,              -- Minor Healing Potion
    achievement = 6,            -- Level 10
    feat = 416,                 -- Scarab Lord
    guild = 4912,               -- Guild Level 10
}
function T.Test()
    local function try(sys, ...)
        if sys and sys.AddAlert then pcall(sys.AddAlert, sys, ...) end
    end
    local link = (GetItemInfo and select(2, GetItemInfo(TEST.item))) or ("item:" .. TEST.item)
    try(LootAlertSystem, link, 1, nil, nil, nil, false, false, nil, false, false, false)
    try(MoneyWonAlertSystem, 123456)
    try(NewRecipeLearnedAlertSystem, TEST.recipe)
    if GetAchievementInfo then
        for _, id in ipairs({ TEST.achievement, TEST.feat, TEST.guild }) do
            if GetAchievementInfo(id) then try(AchievementAlertSystem, id, false) end
        end
    end
end
