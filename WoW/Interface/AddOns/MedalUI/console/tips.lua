-- Tooltips outside the console (2026-11-30, the user's): the player's and
-- target's windows and the action bars show theirs clear of the console,
-- never over it nor at the cursor (window/shell.lua's marks: a marked
-- frame's tooltips are placed by it; tooltips/Integration/Cursor.lua leaves
-- those alone).
--
-- On a console (the Reticule, the Arena), over the whole of it: its art,
-- bar 1 on top, the bay, the wings, the windows and the auras over them;
-- under it instead, were it moved into the screen's top half.
-- On Unbound (2026-11-30, the user's: over its holders' column was much too
-- high; then "just open to the left of the bar"), to the left of the
-- hovered bar's or window's holder, at that piece's height.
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

-- Unbound: the tooltip to the left of the hovered piece's holder, at its
-- own height: from its foot up in the screen's lower half, from its top
-- down in the upper (in the tooltip's scale, as the shell's gaps are)
local LEFT_GAP = 4
local function Left(frame, _)
    if not (frame and frame.GetLeft) then return nil end
    if Half(frame) == "up" then
        return { "BOTTOMRIGHT", frame, "BOTTOMLEFT", -LEFT_GAP, 0 }
    end
    return { "TOPRIGHT", frame, "TOPLEFT", -LEFT_GAP, 0 }
end
ns.UnboundTipPlace = Left

local function Side(frame)
    if ns.unbound then return "pin" end
    return Half(frame)
end

-- Every piece marked, once its frames are there (Unbound's holders are made
-- at ADDON_LOADED, the bars' at login).
function ns.MarkConsoleTips()
    local W = ns.window
    if not (W and W.Mark) then return end
    if ns.unbound then
        local H = ns.unboundHolders or {}
        for _, h in pairs(H) do W.Mark(h, Side, nil, nil, Left) end
        -- the windows are the console's children, laid on their holders
        for _, unit in ipairs({ "player", "target" }) do
            local b = ns.units and ns.units[unit]
            if b and H[unit] then W.Mark(b, Side, H[unit], nil, Left) end
        end
        if _G.MedalUIExtraBars then W.Mark(_G.MedalUIExtraBars, Side, nil, nil, Left) end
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
