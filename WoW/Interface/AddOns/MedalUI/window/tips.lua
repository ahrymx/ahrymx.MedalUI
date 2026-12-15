-- The tooltips outside our windows (ns.window.Beside, Mark, Outside...),
-- split out of window/shell.lua: loaded right after it.
local _, ns = ...

local BESIDE = 4                                -- a tooltip outside the window: its gap

-- GameTooltip for owner, outside frame: beside its inner edge (side 1, a
-- frame on the right strip: its left; -1: its right), its top level with
-- the owner's; the offset is in the tooltip's own scale. Done in place of
-- SetOwner, and an anchor ns.Tip takes. The windows' (w.Beside,
-- ns.window.Outside), the side panel's (ns.side.Beside).
local placing                                  -- PlaceTip's own SetPoint (the hook below)
local function PlaceTip(frame, owner, side, tip, rise, over)
    tip = tip or GameTooltip                   -- or another: the chat's clicked links (ItemRefTooltip)
    placing = true
    tip:ClearAllPoints()
    local k = frame:GetEffectiveScale() / tip:GetEffectiveScale()
    -- (2026-11-30) a mark's own place for it: over(frame, owner) answers
    -- the point (point, region, its point, x, y; the offsets in the
    -- tooltip's scale), else it stands over them as "up"
    if side == "pin" then
        local at = over and over(frame, owner)
        if at then
            tip:SetPoint(unpack(at))
            placing = false
            return
        end
        side, over = "up", nil
    end
    if side == "up" or side == "below" then
        -- (2026-11-30, the user's) clear of a console: over the highest of
        -- the frame, the owner and what the mark clears (its over), or under
        -- the lowest, hung from that piece itself, its middle across moved
        -- over the owner's (in screen units, then the tooltip's)
        local up = side == "up"
        local edge, piece
        local function Take(r)
            local v = r and r.IsVisible and r:IsVisible() and (up and r:GetTop() or not up and r:GetBottom())
            if type(v) ~= "number" or ns.IsSecret(v) then return end
            v = v * r:GetEffectiveScale()
            if not edge or (up and v > edge) or (not up and v < edge) then edge, piece = v, r end
        end
        Take(frame)
        Take(owner)
        for _, r in ipairs(over and over(frame, owner) or {}) do Take(r) end
        piece = piece or frame
        local function Middle(r)
            local l, rr = r:GetLeft(), r:GetRight()
            if not (l and rr) or ns.IsSecret(l) or ns.IsSecret(rr) then return nil end
            return (l + rr) / 2 * r:GetEffectiveScale()
        end
        local mo, mp = Middle(owner), Middle(piece)
        local dx = mo and mp and (mo - mp) / tip:GetEffectiveScale() or 0
        if up then
            tip:SetPoint("BOTTOM", piece, "TOP", dx, BESIDE)
        else
            tip:SetPoint("TOP", piece, "BOTTOM", dx, -BESIDE)
        end
        placing = false
        return
    end
    if side == "down" then
        -- under the frame, below the owner: its centre across, in the tooltip's scale
        local l, r, fl, fr = owner:GetLeft(), owner:GetRight(), frame:GetLeft(), frame:GetRight()
        local dx = l and r and fl and fr and ((l + r) - (fl + fr)) / 2 * k or 0
        tip:SetPoint("TOP", frame, "BOTTOM", dx, -BESIDE)
        placing = false
        return
    end
    -- rise (a corner strip's mark): an owner under the frame (the strip's
    -- row, its medallion, under the side panel it stands for) has the foot
    -- level with its own, rising from the row rather than off the screen
    local foot, base = owner:GetBottom(), frame:GetBottom()
    if rise and owner ~= frame and foot and base and foot < base then
        local dy = (foot - base) * k
        if side > 0 then
            tip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", -BESIDE, dy)
        else
            tip:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", BESIDE, dy)
        end
        placing = false
        return
    end
    local top, edge = owner:GetTop(), frame:GetTop()
    local dy = top and edge and (top - edge) * k or 0
    if side > 0 then
        tip:SetPoint("TOPRIGHT", frame, "TOPLEFT", -BESIDE, dy)
    else
        tip:SetPoint("TOPLEFT", frame, "TOPRIGHT", BESIDE, dy)
    end
    placing = false
end


function ns.window.Beside(frame, owner, side, rise, over)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    PlaceTip(frame, owner, side, nil, rise, over)
end

-- A frame tooltips stand outside: side its default (1: it stands on the
-- right, -1: the left), taken from where it is when it can be (a window
-- dragged across); "down": under it always, below the owner (the
-- overhead); a function: asked each time for either, and kept to (an
-- option's: the overhead's flyouts); at: the frame they stand beside instead (a cast layer
-- marks its window); rise: an owner under the frame it stands beside has
-- the tooltip's foot level with its own (a corner strip, under its panel).
-- ns.window.Outside(owner, fallback) is GameTooltip for
-- an owner inside one, beside the nearest such frame up its parents, on the
-- side towards the screen's middle; outside any, SetOwner by fallback
-- ("ANCHOR_RIGHT" when not given). An anchor ns.Tip takes, as is.
-- The marks are kept here, not on the frame: Blizzard's may be marked too
-- (the Cooldown Manager's window), and nothing is written onto those.
local marks = setmetatable({}, { __mode = "k" })    -- frame: { side, at, rise, over }
-- (2026-11-30) side "up" or "below": over or under the frame, clear of it
-- and of what over(frame, owner) lists (a console's pieces); a side
-- function may answer either, or nil for the side towards the middle; at
-- may be a function of the owner (the frame it stands for)
function ns.window.Mark(frame, side, at, rise, over)
    marks[frame] = { side = side, at = at, rise = rise, over = over }
end

local function Facing(frame, m)
    m = m or marks[frame]                       -- the mark of the frame it stands beside for (at)
    if m and type(m.side) == "function" then
        local s = m.side(frame)
        if s ~= nil then return s end
    elseif m and (m.side == "down" or m.side == "up" or m.side == "below" or m.side == "pin") then
        return m.side
    end
    local fallback = m and type(m.side) == "number" and m.side or 1
    local l, r, w = frame:GetLeft(), frame:GetRight(), UIParent:GetWidth()
    if not (l and r and w and w > 0) then return fallback end
    return (l + r) / 2 * frame:GetEffectiveScale() > w * UIParent:GetEffectiveScale() / 2 and 1 or -1
end

-- the marked frame owner is inside (or the one it marks), and its mark; or nil
local function Marked(owner)
    local f = owner
    while f and not marks[f] do f = f.GetParent and f:GetParent() end
    if not f then return end
    local at = marks[f].at
    if type(at) == "function" then at = at(owner) end
    return at or f, marks[f]
end

-- tip (a tooltip of its own, not GameTooltip: ItemRefTooltip; or a menu)
-- beside the marked frame owner is inside, its top level with the frame's
-- (level: with owner's, as GameTooltip's); false when owner is in none
function ns.window.PlaceOutside(tip, owner, level)
    local f, m = Marked(owner)
    if not f then return false end
    PlaceTip(f, level and owner or f, Facing(f, m), tip, m.rise, m.over)
    return true
end
function ns.window.Unmark(frame) marks[frame] = nil end

function ns.window.Outside(owner, fallback)
    local f, m = Marked(owner)
    if f then return ns.window.Beside(f, owner, Facing(f, m), m.rise, m.over) end
    GameTooltip:SetOwner(owner, type(fallback) == "string" and fallback or "ANCHOR_RIGHT")
end

-- Blizzard's own buttons in a marked frame (the gear slots, the bags' items)
-- own the tooltip by their own Lua, on every refresh too: by an anchor the
-- game applies again as the text fills it (ANCHOR_RIGHT), or by points of
-- their own set after SetOwner (beside the bag item, the default place).
-- So: once owned, no anchor of the game's (SetAnchorType, which keeps the
-- text); and whenever it is placed by anyone else while its owner is under
-- the mouse, placed back beside the frame. The tooltip's C methods alone.
-- Not under the mouse: a tooltip fading out, or parked by the tooltips.
local function Own(owner)
    local f, m = Marked(owner)
    if not f then return end
    if GameTooltip.SetAnchorType then GameTooltip:SetAnchorType("ANCHOR_NONE") end
    PlaceTip(f, owner, Facing(f, m), nil, m.rise, m.over)
end
hooksecurefunc(GameTooltip, "SetOwner", function(_, owner) Own(owner) end)
hooksecurefunc(GameTooltip, "SetPoint", function(self)
    if placing then return end
    local owner = self:GetOwner()
    if owner and owner.IsMouseOver and owner:IsMouseOver() then Own(owner) end
end)
-- for the tooltips (tooltips/): true when the tooltip owner shows stands beside a
-- window of ours, placed here (its cursor-following leaves it alone)
function MedalUI_TooltipBeside(owner) return owner ~= nil and (Marked(owner)) ~= nil end
-- (2026-12-13, the user's pick A of /workspace/bag-tips-mockup.png) the side
-- of the window its tooltip stands on, "left" or "right" (nil: over, under,
-- or no window): its comparisons go on out that way, never back over it
function MedalUI_TooltipFacing(owner)
    if owner == nil then return end
    local f, m = Marked(owner)
    if not f then return end
    local side = Facing(f, m)
    if side == 1 then return "left" elseif side == -1 then return "right" end
end
ns.window.Facing = Facing
