-- The Resource bar tray on the Cooldown Manager's settings (/cdm), its
-- Buffs tab (2026-12-09, the user's: "remove the text field, instead make
-- it fully interactive via the /cdm menu (drag and drop), for custom buffs
-- on the long resource bar"): the player's own buffs whose stacks the long
-- resource bar counts (bars/power.lua's ns.StackOwns), a medallion each.
--
--   Resource bar   (o)5 (o)3 (+) Drop a buff here
--
-- A buff dragged from the Cooldown Manager's lists and let go on the tray
-- is added (ns.TakeStackOwn: ticked where it counts now); over a medallion
-- the mouse wheel sets its segments, a right-click removes it. One not
-- ticked for the spec (or talent group) the character is on shows faded.
--
-- The drag is the game's own: only heard (bars/power.lua's ns.OnCdmCarry),
-- nothing of Blizzard's called or written. The tray is ours, on the
-- window: dressed (cdmWindow) a row of its own over the foot, the list
-- standing on it (cooldowns/window.lua asks tray.Height); else hung under
-- the game's window.
local _, ns = ...
local Tr = ns.L

local R = ns.reskin
local GOLD, GOLD_D, DIM, ROUND = R.GOLD, R.GOLD_D, R.DIM, R.ROUND
local ROW, GAP = R.ROW, R.GAP
local SLOT, STEP = 22, 26                -- a medallion, and from one to the next

local tray = {}
ns.cooldownTray = tray

local function Frame() return _G.CooldownViewerSettings end
-- the Buffs tab is the one in use
local function OnBuffs(f) return f and f.displayMode == "auras" end
local function Dressed() return ns.db and ns.db.cdmWindow and ns.cooldownWindow and ns.cooldownWindow.frame end

local box                               -- the tray
local slots = {}                        -- its medallions, in the list's order
local carrying = false

-- its height on the dressed window, when shown there (the row and the gap)
function tray.Height(f)
    if not (Dressed() and OnBuffs(f or Frame())) then return 0 end
    return ROW + GAP
end

local function Icon(id, name)
    local t = ns.StackIcon and ns.StackIcon(id)
    if t then return t end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, got = pcall(C_Spell.GetSpellTexture, tonumber(name) or name)
        if ok and got then return got end
    end
    return 134400
end

local function Tip(s)
    local e = ns.StackOwnOf(s.id)
    if not e then return end
    local spec = { title = e.name, color = GOLD, { "body", format(Tr["Segments: %d"], e.max) } }
    if not ns.StackBuffOn(s.id) then
        spec[#spec + 1] = { "body", Tr["Not ticked for the spec you are on: Cast Bars > Long Resource Bar."] }
    end
    spec[#spec + 1] = { "body", Tr["Mouse wheel: its segments. Right-click: remove it."] }
    ns.Tip(s, ns.window and ns.window.Outside, spec)
end

local function Slot(i)
    local s = slots[i]
    if s then return s end
    s = CreateFrame("Button", nil, box)
    s:SetSize(SLOT, SLOT)
    s.icon = s:CreateTexture(nil, "ARTWORK")
    s.icon:SetPoint("TOPLEFT", 2, -2)
    s.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    s.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if s.CreateMaskTexture and s.icon.AddMaskTexture then
        s.mask = s:CreateMaskTexture()
        s.mask:SetTexture(ROUND, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        s.mask:SetAllPoints(s.icon)
        s.icon:AddMaskTexture(s.mask)
    end
    s.rim = s:CreateTexture(nil, "OVERLAY")
    s.rim:SetTexture(ROUND)
    s.rim:SetAllPoints()
    s.count = ns.Text(s, 10)
    s.count:SetPoint("BOTTOMRIGHT", 3, -2)
    s:EnableMouseWheel(true)
    s:RegisterForClicks("RightButtonUp")
    s:SetScript("OnMouseWheel", function(self, delta)
        ns.StepStackOwn(self.id, delta > 0 and 1 or -1)
        Tip(self)
    end)
    s:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            if GameTooltip then GameTooltip:Hide() end
            ns.RemoveStackOwn(self.id)
        end
    end)
    s:SetScript("OnEnter", function(self)
        self.rim:SetVertexColor(1, 1, 1, 1)
        Tip(self)
    end)
    s:SetScript("OnLeave", function(self)
        self.rim:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
        if GameTooltip then GameTooltip:Hide() end
    end)
    slots[i] = s
    return s
end

-- the tray as the list is now
local function Fill()
    if not box then return end
    local list = ns.StackOwns()
    local x = box.label:GetStringWidth() and math.ceil(box.label:GetStringWidth()) + 20 or 96
    for i, e in ipairs(list) do
        local s = Slot(i)
        s.id = e.id
        s.icon:SetTexture(Icon(e.id, e.name))
        local on = ns.StackBuffOn(e.id)
        s.icon:SetDesaturated(not on)
        s.icon:SetAlpha(on and 1 or 0.5)
        s.rim:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 1)
        s.count:SetText(e.max)
        s:ClearAllPoints()
        s:SetPoint("LEFT", box, "LEFT", x, 0)
        s:Show()
        x = x + STEP
    end
    for i = #list + 1, #slots do slots[i]:Hide() end
    local full = #list >= (ns.STACK_OWN_MOST or 6)
    box.plus:ClearAllPoints()
    box.plus:SetPoint("LEFT", box, "LEFT", x, 0)
    box.plus:SetShown(not full)
    box.hint:ClearAllPoints()
    box.hint:SetPoint("LEFT", box, "LEFT", x + (full and 0 or STEP), 0)
    box.hint:SetPoint("RIGHT", box, "RIGHT", -8, 0)
    local words = carrying and not full and Tr["Let go here to count its stacks"]
        or full and Tr["Full: right-click one to remove it"]
        or #list == 0 and Tr["Drag a buff here"] or ""
    box.hint:SetText(words)
    local c = carrying and not full and GOLD or DIM
    box.hint:SetTextColor(c[1], c[2], c[3])
    local edge = carrying and not full and GOLD or GOLD_D
    R.Edge(R.deco[box], edge)
    box.plus.ring:SetVertexColor(edge[1], edge[2], edge[3], 1)
end
tray.Fill = Fill

local function Make(f)
    box = CreateFrame("Frame", nil, f)
    box:SetHeight(ROW)
    R.Box(box, 0.4)
    box:EnableMouse(true)
    box.label = ns.Text(box, 12)
    box.label:SetPoint("LEFT", 10, 0)
    box.label:SetText(Tr["Resource bar"])
    box.label:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    -- the empty medallion a buff is let go on
    local plus = CreateFrame("Frame", nil, box)
    plus:SetSize(SLOT, SLOT)
    plus.ring = plus:CreateTexture(nil, "ARTWORK")
    plus.ring:SetTexture(ROUND)
    plus.ring:SetAllPoints()
    plus.ink = plus:CreateTexture(nil, "ARTWORK", nil, 1)
    plus.ink:SetTexture(ROUND)
    plus.ink:SetPoint("TOPLEFT", 1, -1)
    plus.ink:SetPoint("BOTTOMRIGHT", -1, 1)
    local ink = ns.colors.ink
    plus.ink:SetVertexColor(ink[1], ink[2], ink[3], 1)
    plus.sign = ns.Text(plus, 14)
    plus.sign:SetPoint("CENTER", 0, 1)
    plus.sign:SetText("+")
    plus.sign:SetTextColor(GOLD_D[1], GOLD_D[2], GOLD_D[3])
    box.plus = plus
    box.hint = ns.Text(box, 11)
    box.hint:SetJustifyH("LEFT")
    box.hint:SetWordWrap(false)
    box:SetScript("OnEnter", function(self)
        ns.Tip(self, ns.window and ns.window.Outside, { title = Tr["Resource bar"], color = GOLD,
            { "body", Tr["Buffs whose stacks the long resource bar counts as your class resource. Drag one here "
                .. "from the lists above; tick it for each spec in Cast Bars > Long Resource Bar."] } })
    end)
    box:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    tray.box = box
end

-- placed as the window is: dressed, a row of its own over the foot; else
-- hung under the game's window. Shown on the Buffs tab.
function tray.Place(f)
    f = f or Frame()
    if not f then return end
    if not box then Make(f) end
    box:ClearAllPoints()
    if Dressed() then
        box:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1 + ROW + GAP)
        box:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -1, 1 + ROW + GAP)
    else
        box:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -2)
        box:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -2)
    end
    box:SetShown(OnBuffs(f) and true or false)
    if box:IsShown() then Fill() end
end

-- a buff carried from the lists: the tray lit; let go over it, taken
local function Over() return box and box:IsVisible() and MouseIsOver and MouseIsOver(box) end
ns.OnCdmCarry(function(item, what)
    if not box then return end
    carrying = what == "carry"
    if what == "drop" and Over() and ns.TakeStackOwn(item) then
        if PlaySound and SOUNDKIT and SOUNDKIT.IG_ABILITY_ICON_DROP then PlaySound(SOUNDKIT.IG_ABILITY_ICON_DROP) end
    end
    if box:IsShown() then Fill() end
end)

-- the list or its ticks changed (here, or on the settings window)
ns.OnSetting("barStackCustom", function() if box and box:IsShown() then Fill() end end)
ns.OnStackBuffs(function() if box and box:IsShown() then Fill() end end)

-- undressed (cdmWindow off), its own hooks; dressed, cooldowns/window.lua's
-- Dress places it
local hooked = false
local function Hook()
    local f = Frame()
    if hooked or not f then return end
    hooked = true
    f:HookScript("OnShow", function(self) tray.Place(self) end)
    if f.SetDisplayMode then hooksecurefunc(f, "SetDisplayMode", function(self) tray.Place(self) end) end
    if f:IsShown() then tray.Place(f) end
end
tray.Hook = Hook

ns.On("PLAYER_LOGIN", function()
    if not C_CooldownViewer then return end
    if Frame() then return Hook() end
    ns.On("ADDON_LOADED", function(_, name)
        if name == "Blizzard_CooldownViewer" then Hook() end
    end)
end)
