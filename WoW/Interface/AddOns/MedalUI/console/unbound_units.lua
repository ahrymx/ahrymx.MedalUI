-- Unbound's player and target (2026-11-30, the user's): a face at each
-- window's outer end and a cast strip under it, in the window's rim
-- (console/unbound.lua sizes the holder round them). Built at Unbind, so
-- the Reticule never has them.
--
-- The face is the unit's own portrait (SetPortraitTexture), drawn again
-- when the game says the unit's look changed or the target changes. The
-- strip is casting.lua's driver on a bar as wide as the window, wholly clear
-- while nothing is cast; Unit Frames > General > Cast bars turns both
-- frames' strips off, and its height is the editor's (Player · Target >
-- Cast bar). Bar 1's own cast bar is apart from these.
local _, ns = ...

local UNITS = { "player", "target" }

-- The face drawn again, if the unit is there.
local function Draw(b)
    local t = b.portrait
    if not t then return end
    local drawn = false
    if UnitExists(b.unit) and SetPortraitTexture then
        drawn = pcall(SetPortraitTexture, t, b.unit) and true or false
    end
    t:SetShown(drawn)
end
ns.UnboundPortrait = Draw

local function Face(b, side)
    local f = CreateFrame("Frame", nil, b)
    f:SetFrameLevel(ns.levels.bars)
    local t = f:CreateTexture(nil, "ARTWORK")
    t:SetAllPoints()
    t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b.face, b.portrait = f, t
    b.faceSide = side
    -- the face's own events, apart from the window's (units.lua's OnEvent)
    local ev = CreateFrame("Frame", nil, f)
    for _, e in ipairs({ "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED" }) do
        ns.RegisterUnitEvent(ev, e, b.unit)
    end
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    if b.unit == "target" then ev:RegisterEvent("PLAYER_TARGET_CHANGED") end
    ev:SetScript("OnEvent", function() Draw(b) end)
    b:HookScript("OnShow", Draw)
end

local function Strip(b)
    local bar = CreateFrame("StatusBar", nil, b)
    bar:SetStatusBarTexture(ns.bar)
    bar:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -ns.UNBOUND_CAST_GAP)
    bar:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -ns.UNBOUND_CAST_GAP)
    bar:SetHeight(ns.UNBOUND_CAST_H)
    local channel = bar:CreateTexture(nil, "BACKGROUND", nil, 1)
    channel:SetAllPoints()
    channel:SetColorTexture(0.043, 0.035, 0.024, 1)
    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetColorTexture(1, 1, 1, 0.8)
    spark:SetWidth(2)
    spark:SetPoint("TOP", bar:GetStatusBarTexture(), "TOPRIGHT")
    spark:SetPoint("BOTTOM", bar:GetStatusBarTexture(), "BOTTOMRIGHT")
    local name, clock = ns.UnitText(bar, 9), ns.UnitText(bar, 9)
    name:SetPoint("LEFT", 3, 0)
    name:SetPoint("RIGHT", clock, "LEFT", -3, 0)
    name:SetJustifyH("LEFT")
    name:SetWordWrap(false)
    clock:SetPoint("RIGHT", -3, 0)
    clock:SetJustifyH("RIGHT")
    bar.name, bar.clock, bar.spark = name, clock, spark
    b.cast = bar
    b.castDriver = ns.CastBar(bar, b.unit, { spark = spark, name = name, clock = clock })
    b.castDriver:SetEnabled(false)
    b.castOn = false
end

-- The face's place and size, and the strip on or off at its height.
local function Lay(b)
    local side, face = b.faceSide, ns.UnboundFace()
    local outer, inner = side == 1 and "RIGHT" or "LEFT", side == 1 and "LEFT" or "RIGHT"
    b.face:ClearAllPoints()
    b.face:SetPoint("TOP" .. inner, b, "TOP" .. outer, side * ns.UNBOUND_FACE_GAP, 0)
    b.face:SetSize(face, face)
    local room = ns.UnboundCastRoom()
    b.castRoom = room
    local on = room > 0
    b.cast:SetHeight(math.max(room - ns.UNBOUND_CAST_GAP, 0.001))
    if b.castOn ~= on then
        b.castOn = on
        b.castDriver:SetEnabled(on)
    end
end

function ns.LayUnboundUnits()
    for _, unit in ipairs(UNITS) do
        local b = ns.units[unit]
        if b and b.face then Lay(b) end
    end
end

-- The target's holder dressed while its window shows.
function ns.BackingHidden(name, side)
    if not (ns.unbound and name == "unit" and side == ns.slots.target[2]) then return false end
    local t = ns.units and ns.units.target
    return not (t and t:IsShown())
end
function ns.DressUnboundTarget()
    local h = ns.unboundHolders and ns.unboundHolders.target
    local on = not ns.BackingHidden("unit", ns.slots.target[2])
    if h and h.dress then h.dress:SetShown(on) end
    local tex = ns.WindowBacking and ns.WindowBacking("unit", ns.slots.target[2])
    if tex then tex:SetShown(on) end
end

-- The faces and strips made (console/unbound.lua's Unbind), and the editor
-- given the strip as a piece of the Player · Target frame.
function ns.UnboundUnits()
    for _, unit in ipairs(UNITS) do
        local b = ns.units[unit]
        if b and not b.face then
            Face(b, ns.slots[unit][2])
            Strip(b)
            -- the editor's Cast bar height, as it changes (editor.lua's ApplyButton)
            b.LayCast = function(self)
                local room = ns.UnboundCastRoom()
                if self.castRoom ~= room then ns.RelayUnbound() end
            end
        end
    end
    local E = ns.editor
    local frame = E and E.byId and E.byId.unit
    if frame and not frame.shows.cast then
        frame.shows.cast = "unitCast"
        table.insert(frame.pieces, "cast")
    end
    -- (2026-11-30, the user's) no target, nothing of its frame: its rim,
    -- ink and backing go with the window the game shows and hides (its unit
    -- watch, in combat too); the Reticule's stay, as the console's art does
    local t = ns.units.target
    if t and not t.dressHooked then
        t.dressHooked = true
        t:HookScript("OnShow", ns.DressUnboundTarget)
        t:HookScript("OnHide", ns.DressUnboundTarget)
    end
    ns.DressUnboundTarget()
    ns.LayUnboundUnits()
    for _, unit in ipairs(UNITS) do
        local b = ns.units[unit]
        if b then Draw(b) end
    end
end

ns.OnSetting("unitCast", function() ns.RelayUnbound() end)
