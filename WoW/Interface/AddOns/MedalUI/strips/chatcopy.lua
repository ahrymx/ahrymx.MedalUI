-- Copying from the chat itself (2026-12-06, the user's: "could click drag
-- text to highlight, and ctrl-c, work directly in the chat window without
-- going into the log?"): hold Alt over a chat window and its messages turn
-- to text that can be selected; drag across it, Ctrl+C copies.
--
-- The game lets text be selected only in an edit box, and the chat's
-- messages are no edit box. One laid over the chat all the time would take
-- every click (names, links) and its wheel, so it is there only while Alt
-- is held over a chat window, or while something in it is selected: an
-- edit box in the chat's font, at its width, over its messages, with the
-- lines it shows now (its visibleLines, the lines Blizzard laid out, top
-- to bottom) as plain text, as the log has them (strips/chatlog.lua:
-- links' words, no icons or colours; a line the game keeps secret a note
-- that it was there). The messages themselves are hidden meanwhile (their
-- FontStringContainer, faded out), so only the layer's text shows.
--
-- It goes again when Alt is let go with nothing selected, or the pointer
-- leaves the window; once text is selected (the box has focus), on Escape,
-- a click outside, or Ctrl+C (the copy made, the next frame). Read only, as
-- the log: a key that would change the text puts it back. The wheel over
-- it scrolls the chat, and the lines follow.
--
-- chatCopy (Chat > Copying) switches it off.
local _, ns = ...
local Tr = ns.L

local C = {}
ns.chatCopy = C

local layer, box, measure, watch
local frame                             -- the chat window it lies over
local shown = ""                        -- the text set (read only)

local function On() return ns.db.chatCopy ~= false end

local function Frames()
    local list = {}
    if CHAT_FRAMES then
        for _, name in ipairs(CHAT_FRAMES) do table.insert(list, _G[name]) end
    else
        for i = 1, NUM_CHAT_WINDOWS or 10 do table.insert(list, _G["ChatFrame" .. i]) end
    end
    return list
end

local function Plain(v) return v and not ns.IsSecret(v) and v or nil end

-- the window under the pointer that has messages to copy
local function Under()
    for _, f in ipairs(Frames()) do
        if f and f:IsVisible() and f:IsMouseOver() and f.visibleLines
            and not (ns.chatLog and ns.chatLog.Skipped(f)) then
            return f
        end
    end
end

-- the window's shown lines, top to bottom, as plain text; and the lowest's foot
local function Lines(f)
    local top = Plain(f:GetTop())
    local list = {}
    for _, line in ipairs(f.visibleLines or {}) do
        local text = line:IsShown() and line:GetText()
        local t, b = Plain(line:GetTop()), Plain(line:GetBottom())
        if text and text ~= "" and t and b and (not top or t <= top + 1) then
            local plain
            if ns.IsSecret(text) then
                plain = Tr["(a line the game keeps hidden)"]
            else
                plain = ns.chatLog and ns.chatLog.Plain and ns.chatLog.Plain(text) or text
            end
            table.insert(list, { text = plain, top = t, bottom = b })
        end
    end
    table.sort(list, function(a, b) return a.top > b.top end)
    local out = {}
    for i, l in ipairs(list) do out[i] = l.text end
    return out, list[#list] and list[#list].bottom
end

local function Messages(f, alpha)
    local c = f and f.FontStringContainer
    if c and c.SetAlpha then c:SetAlpha(alpha) end
end

local function Build()
    layer = CreateFrame("Frame", "MedalUIChatCopy", UIParent)
    layer:SetFrameStrata("DIALOG")
    layer:Hide()
    box = CreateFrame("EditBox", "MedalUIChatCopyText", layer)
    box:SetMultiLine(true)
    box:SetAutoFocus(false)
    box:SetMaxLetters(0)
    box:SetTextInsets(0, 0, 0, 0)
    box:SetPoint("BOTTOMLEFT")
    box:SetPoint("BOTTOMRIGHT")
    measure = layer:CreateFontString(nil, "ARTWORK")
    measure:SetJustifyH("LEFT")
    measure:SetWordWrap(true)
    measure:SetNonSpaceWrap(true)
    measure:Hide()
    box:SetScript("OnTextChanged", function(self, user)
        if user then self:SetText(shown) end
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEditFocusLost", function() C.Close() end)
    -- Ctrl+C: the game copies; the layer goes the next frame
    box:SetScript("OnKeyDown", function(_, key)
        if key == "C" and IsControlKeyDown() then C_Timer.After(0, function() C.Close() end) end
    end)
    box:EnableMouseWheel(true)
    box:SetScript("OnMouseWheel", function(_, delta)
        if not frame then return end
        local step = delta > 0 and frame.ScrollUp or frame.ScrollDown
        if step then step(frame) end
        C.Fill()
    end)
    C.box, C.layer = box, layer
end

-- the layer's text, from the window's lines now
function C.Fill()
    if not (frame and box) then return end
    local font, size, flags
    if frame.GetFont then font, size, flags = frame:GetFont() end
    if font then
        box:SetFont(font, size, flags or "")
        measure:SetFont(font, size, flags or "")
    end
    local r, g, b = 1, 1, 1
    box:SetTextColor(r, g, b)
    local spacing = frame.GetSpacing and Plain(frame:GetSpacing()) or 0
    if box.SetSpacing then box:SetSpacing(spacing) end
    if measure.SetSpacing then measure:SetSpacing(spacing) end
    local lines, foot = Lines(frame)
    shown = table.concat(lines, "\n")
    local w = Plain(frame:GetWidth()) or 300
    layer:ClearAllPoints()
    layer:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, foot and Plain(frame:GetBottom())
        and foot - frame:GetBottom() or 0)
    layer:SetWidth(w)
    measure:SetWidth(w)
    measure:SetText(shown)
    local h = math.max(Plain(measure:GetStringHeight()) or 0, 1)
    layer:SetHeight(h)
    box:SetHeight(h)
    box:SetText(shown)
    box:SetCursorPosition(0)
end

function C.Open(f)
    if not On() or not f then return end
    if not layer then Build() end
    if frame and frame ~= f then Messages(frame, 1) end
    frame = f
    C.Fill()
    Messages(f, 0)
    layer:Show()
end

function C.Close()
    if not layer then return end
    if box:HasFocus() then box:ClearFocus() end
    box:HighlightText(0, 0)
    layer:Hide()
    Messages(frame, 1)
    frame = nil
end

function C.Shown() return layer ~= nil and layer:IsShown() end
function C.Frame() return frame end

-- While Alt is down: over a window, the layer on it; off it, or Alt let
-- go, gone, unless text is selected in it
local function Watch()
    if C.Shown() then
        if box:HasFocus() then return end
        if not IsAltKeyDown() or not (frame and frame:IsVisible() and frame:IsMouseOver()) then
            C.Close()
        end
        if not IsAltKeyDown() then watch:Hide() end
        return
    end
    if not IsAltKeyDown() then
        watch:Hide()
        return
    end
    if IsShiftKeyDown() or IsControlKeyDown() then return end
    local f = Under()
    if f then C.Open(f) end
end
C.Watch = Watch

watch = CreateFrame("Frame")
watch:Hide()
watch:SetScript("OnUpdate", Watch)
ns.On("MODIFIER_STATE_CHANGED", function(_, key, down)
    if not On() then return end
    if (key == "LALT" or key == "RALT") then
        if down == 1 then watch:Show() end
        Watch()
    end
end)
-- the option switched off: gone at once
ns.OnSetting("chatCopy", function() if not On() then C.Close() end end)
