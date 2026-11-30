-- Tooltips outside the console (2026-11-30, the user's): the player's and
-- target's windows and the action bars show theirs clear of the console,
-- never over it nor at the cursor (window/shell.lua's marks: a marked
-- frame's tooltips are placed by it; tooltips/Integration/Cursor.lua leaves
-- those alone).
--
-- On a console (the Reticule, the Arena), over the whole of it: its art,
-- bar 1 on top, the bay, the wings, the windows and the auras over them;
-- under it instead, were it moved into the screen's top half.
-- On Unbound, each piece is its own: over (or under) its holder and every
-- holder stacked with it in its column on its half of the screen (bar 1,
-- 2 and 3 one over the other), and an upright bar's beside it, towards the
-- middle.
local _, ns = ...

-- Up in the screen's lower half, below in the top: by frame's middle.
local function Half(frame)
    local b, t = frame:GetBottom(), frame:GetTop()
    local ub, ut = UIParent:GetBottom(), UIParent:GetTop()
    if not (b and t and ub and ut) or ns.IsSecret(b) or ns.IsSecret(t) then return "up" end
    local k = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
    return (b + t) / 2 * k < (ub + ut) / 2 and "up" or "below"
end
ns.TipHalf = Half

-- An upright piece (bars 4 to 8 on the screen's edges): towards the middle.
local function Upright(frame)
    local w, h = frame:GetWidth(), frame:GetHeight()
    if not (w and h) or ns.IsSecret(w) or ns.IsSecret(h) then return false end
    return h > w
end

-- The auras shown over and beside a unit window: the tooltip clears them.
local function Auras(list, b)
    for _, row in ipairs({ b and b.buffWidgets or {}, b and b.mineWidgets or {} }) do
        for _, btn in ipairs(row) do list[#list + 1] = btn end
    end
end

-- The console's pieces, all of them, whichever was hovered.
local function ConsolePieces()
    local list = {}
    for _, f in ipairs({ ns.console or false, ns.actionBar or false, _G.MedalUIHybridBar or false,
        _G.MedalUIExtraBars or false, _G.MedalUIBar7 or false }) do
        if f then list[#list + 1] = f end
    end
    for _, unit in ipairs({ "player", "target" }) do
        local b = ns.units and ns.units[unit]
        if b then
            list[#list + 1] = b
            Auras(list, b)
        end
    end
    return list
end

-- The two spans across overlap (in screen units).
local function Across(a, b)
    local al, ar, bl, br = a:GetLeft(), a:GetRight(), b:GetLeft(), b:GetRight()
    if not (al and ar and bl and br) then return false end
    for _, v in ipairs({ al, ar, bl, br }) do if ns.IsSecret(v) then return false end end
    local ka, kb = a:GetEffectiveScale(), b:GetEffectiveScale()
    return al * ka < br * kb and bl * kb < ar * ka
end

-- Unbound: the holders in frame's column on its half, and the units'
-- auras where their window is in it.
local function UnboundPieces(frame)
    local list, half = {}, Half(frame)
    for id, h in pairs(ns.unboundHolders or {}) do
        if h == frame or (h:IsVisible() and not Upright(h) and Half(h) == half and Across(h, frame)) then
            list[#list + 1] = h
            if id == "player" or id == "target" then Auras(list, ns.units[id]) end
        end
    end
    return list
end
ns.UnboundTipPieces = UnboundPieces

local function Side(frame)
    if ns.unbound and Upright(frame) then return nil end
    return Half(frame)
end

-- Every piece marked, once its frames are there (Unbound's holders are made
-- at ADDON_LOADED, the bars' at login).
function ns.MarkConsoleTips()
    local W = ns.window
    if not (W and W.Mark) then return end
    if ns.unbound then
        local H = ns.unboundHolders or {}
        for _, h in pairs(H) do W.Mark(h, Side, nil, nil, UnboundPieces) end
        -- the windows are the console's children, laid on their holders
        for _, unit in ipairs({ "player", "target" }) do
            local b = ns.units and ns.units[unit]
            if b and H[unit] then W.Mark(b, Side, H[unit], nil, UnboundPieces) end
        end
        if _G.MedalUIExtraBars then W.Mark(_G.MedalUIExtraBars, Side, nil, nil, UnboundPieces) end
        return
    end
    local console = ns.console
    local function At() return console end
    -- (some not built yet: marked again as the bar is, bars/bar.lua)
    local list = { ns.actionBar or false, _G.MedalUIHybridBar or false, _G.MedalUIExtraBars or false,
        _G.MedalUIBar7 or false, ns.units and ns.units.player or false, ns.units and ns.units.target or false }
    for _, f in ipairs(list) do
        if f then W.Mark(f, Side, At, nil, ConsolePieces) end
    end
end
ns.On("PLAYER_LOGIN", function() ns.MarkConsoleTips() end)
