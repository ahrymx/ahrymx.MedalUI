-- The player's cast bar, in the action bar's lower row (a trapezoid; the bar
-- is as wide as its top, so it fits inside), over the class resource (bars/power.lua):
-- spell name left, time left right, its own ink covering the resource
-- while it is up. The casts themselves are casting.lua's.
--
-- Built with the action bar (bars/bar.lua), which retires Blizzard's player
-- cast bar; with the Action bar option off, Blizzard's stays.
local _, ns = ...

function ns.BuildCast(tray)
    local w = ns.barLow
    local bar = CreateFrame("StatusBar", nil, tray)
    bar:SetFrameLevel(ns.levels.barCast)
    local ref, point = ns.BarRef("cast")
    bar:SetPoint("TOPLEFT", ref, point, w[1], w[3])
    bar:SetPoint("BOTTOMRIGHT", ref, point, w[2], w[4])
    bar:SetStatusBarTexture(ns.bar)
    local ink = bar:CreateTexture(nil, "BACKGROUND")
    ink:SetAllPoints()
    ink:SetColorTexture(unpack(ns.colors.ink))
    ns.Lacquer(bar)             -- (its own spark below)
    ns.barCast = bar
    bar.ink = ink               -- (Unbound's vial: bars/free.lua)

    -- (2026-12-07) the words and the edge on a layer of their own, above
    -- the class resource's tint while it shows over the cast (bars/power.lua)
    local words = CreateFrame("Frame", nil, bar)
    words:SetAllPoints()
    words:SetFrameLevel(bar:GetFrameLevel() + 2)
    bar.words = words

    -- the spark rides the fill's leading edge, wherever the value came from
    local spark = words:CreateTexture(nil, "OVERLAY")
    spark:SetColorTexture(1, 1, 1, 0.8)
    spark:SetSize(2, w[3] - w[4])
    spark:SetPoint("CENTER", bar:GetStatusBarTexture(), "RIGHT")
    bar.spark = spark

    local name, clock = ns.Outlined(ns.Text(words, ns.LowFont())), ns.Outlined(ns.Text(words, ns.LowFont()))
    -- clear of the window's gold edge
    name:SetPoint("LEFT", 8, 0)
    clock:SetPoint("RIGHT", -8, 0)
    clock:SetJustifyH("RIGHT")
    bar.name, bar.clock = name, clock
    ns.CastBar(bar, "player", { spark = spark, name = name, clock = clock })
    -- (bars/power.lua) the class resource over the cast, while barCastOver is "both"
    if ns.barPower and ns.barPower.BindCast then ns.barPower.BindCast(bar) end

    -- Blizzard's player cast bar: PlayerCastingBarFrame on the Edit Mode
    -- clients, CastingBarFrame before them
    ns.OutOfCombat(function()
        ns.Kill(PlayerCastingBarFrame)
        ns.Kill(CastingBarFrame)
    end)
end
