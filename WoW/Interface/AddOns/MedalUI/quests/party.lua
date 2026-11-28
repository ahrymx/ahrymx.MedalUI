-- The party's status on a quest, in MedalUI's own quest tooltips (the
-- quest log's rows, the map's quests to take, a quest page's chain).
-- (2026-11-28, the user's: "add party member quest status to all quest
-- tooltips (shift expands the objectives for them)")
--
-- Read by the tooltips' own reader (tooltips/Tooltips/Quest.lua,
-- ns.tips.questParty: the game's synced progress, else Questie's party
-- sharing, else only whether a member has it), so these say what its quest
-- panels say. A member a row, in the class's colour, their status at the
-- right: Ready, the objectives done of all, On the quest, or Not on the
-- quest; their objectives under them while the details key is held (the
-- tooltips' own, Shift by default), else a hint to hold it. The tooltip is
-- written again when the key changes (core.lua, spec.redraw).
local _, ns = ...
local Tr = ns.L

local P = {}
ns.questParty = P

local GREEN = { 0.42, 0.78, 0.36 }
local GOLD = ns.gold.light

local function Hex(c)
    local f = math.floor
    return ("|cff%02x%02x%02x"):format(f(c[1] * 255 + 0.5), f(c[2] * 255 + 0.5), f(c[3] * 255 + 0.5))
end

local function ClassHex(classFile)
    local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    return c and Hex({ c.r, c.g, c.b }) or Hex(ns.colors.text)
end

-- whether the details show: the tooltips' key (Shift, or Always), else Shift
function P.Details()
    local down = ns.tips and ns.tips.detailsKeyDown
    if down then
        local ok, v = pcall(down)
        if ok then return v and true or false end
    end
    return IsShiftKeyDown and IsShiftKeyDown() and true or false
end

-- The party on a quest: the tooltips' members (see Quest.lua's partyOf);
-- nil out of a party or without the reader. objectives: MedalUI's own
-- ({ text, done }), to name Questie's counts by.
function P.Of(id, objectives)
    local read = ns.tips and ns.tips.questParty
    if not (read and id and IsInGroup and IsInGroup()) then return nil end
    local mine = {}
    for i, o in ipairs(objectives or {}) do mine[i] = { left = o.text or "", right = "", completed = o.done } end
    local ok, list = pcall(read, id, mine)
    if ok and type(list) == "table" and #list > 0 then return list end
end

-- a member's status at the right, coloured
local function Status(m)
    if m.absent then return Hex(ns.colors.dim) .. Tr["Not on the quest"] .. "|r" end
    if m.ready then return Hex(GREEN) .. Tr["Ready"] .. "|r" end
    if m.total > 0 then return Hex(GOLD) .. m.done .. "/" .. m.total .. "|r" end
    return Tr["On the quest"]
end

-- An objective's words, its count after them.
local function Words(o)
    local right = o.right or ""
    return (o.left or "") .. (right ~= "" and ("  " .. right) or "")
end

-- The party's lines added to a spec of ns.Tip's: a heading, a row a
-- member, their objectives with the details (else the hint to hold the
-- key). The spec is marked to be written again when the key changes.
function P.Add(spec, id, objectives)
    local list = P.Of(id, objectives)
    if not list then return spec end
    spec.redraw = true
    local details, held = P.Details(), false
    table.insert(spec, { "body", Tr["Party"], GOLD })
    for _, m in ipairs(list) do
        table.insert(spec, { "row", ClassHex(m.classFile) .. m.name .. "|r", Status(m) })
        if not m.ready and not m.absent and #m.objectives > 0 then
            if details then
                for _, o in ipairs(m.objectives) do
                    local c = o.completed and ns.colors.dim or ns.colors.text
                    table.insert(spec, { "body", "    " .. Hex(c) .. Words(o) .. "|r" })
                end
            else
                held = true
            end
        end
    end
    if held then table.insert(spec, { "hint", Tr["Hold Shift: the party's objectives."] }) end
    return spec
end

-- One line for a quest among others (a giver's on the map): who in the
-- party is on it and how far; nil when no one is.
function P.Brief(id)
    local list = P.Of(id)
    if not list then return nil end
    local out = {}
    for _, m in ipairs(list) do
        if not m.absent then out[#out + 1] = ClassHex(m.classFile) .. m.name .. "|r " .. Status(m) end
    end
    if #out > 0 then return table.concat(out, ", ") end
end
