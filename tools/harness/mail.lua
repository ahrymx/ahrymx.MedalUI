-- tools/harness/mail.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, modsDown, ns, pass = H.events, H.modsDown, H.ns, H.pass
if pass.mail then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local M = mailWorld
    local box = ns.npc and ns.npc.box
    print("mail", "box=" .. tostring(box ~= nil), "parked=" .. tostring(MailFrame.parent == ns.hidden),
        "page=" .. tostring(ns.npc.pages.mail ~= nil))
    if not box then return end
    UIParent.fixed = { -612, -916, 1308, 164 }
    function UIParent:GetEffectiveScale() return ns.console:GetEffectiveScale() end
    local bar = ns.npc.bar
    local head, under, portrait
    for _, c in ipairs(box.all_) do
        if not head and c.points.TOPRIGHT and c.points.TOPLEFT then
            for _, t in ipairs(c.all_ or {}) do
                if t.kind == "FontString" and head and not under then under = t end
                if t.kind == "FontString" and not head then head = t end
                if t.kind == "Texture" and t.w == 42 then portrait = t end
            end
        end
    end
    local scroll
    for _, c in ipairs(box.all_) do if c.kind == "ScrollFrame" then scroll = c end end
    local function calls(tag)
        print(tag .. " calls", #M.calls > 0 and table.concat(M.calls, "; ") or "none")
        M.calls = {}
    end
    -- what the page shows, top down: a row or tile by its label and value, a
    -- box as label=text with the names it offers, the coins, the wells
    -- an icon cut past its square border: "#"
    local function Cut(t) return t and t.coords and t.coords[1] > 0 and "#" or "" end
    local function shown(tag)
        local out = {}
        for _, c in ipairs(scroll.scrollChild.all_ or {}) do
            -- the words and the pills
            local words = c.shown and (c.kind == "FontString" and c.text or c.mid and c.mid.text)
            if words then
                table.insert(out, { y = -(c.points.TOPLEFT and c.points.TOPLEFT[4] or 0), x = 0,
                    s = (c.mid and "[" .. words .. "]" or '"' .. words .. '"'), c = c })
            end
            if c.shown and c.data then
                local d, s = c.data, nil
                if c.edit then
                    local names = {}
                    for _, t in ipairs(c.names) do
                        if t.shown then table.insert(names, t.name .. (t.mark.shown and "*" or "")) end
                    end
                    s = d.label .. "=" .. tostring(c.edit:GetText()) .. (#names > 0 and " {" .. table.concat(names, ",")
                        .. "}" or "") .. (c.edit:HasFocus() and " _" or "") .. "/" .. (c.well or c.edit).h .. "/" .. c.h
                elseif c.boxes then
                    local t = {}
                    for _, e in ipairs(c.boxes) do table.insert(t, tostring(e:GetText())) end
                    s = d.label .. "=" .. table.concat(t, ".")
                elseif d.receive then
                    s = "well" .. (d.icon and ":" .. d.icon .. Cut(c.icon) or "")
                else
                    s = tostring(d.label) .. (c.icon and c.icon.shown ~= false and d.icon and Cut(c.icon) or "")
                        .. (d.value and d.value ~= "" and " [" .. d.value .. "]" or "")
                        .. (c.mark and c.mark.shown and " *" or "") .. (d.dim and " (dim)" or "")
                end
                table.insert(out, { y = -(c.points.TOPLEFT and c.points.TOPLEFT[4] or 0),
                    x = c.points.TOPLEFT and c.points.TOPLEFT[3] or 0, s = s, c = c })
            end
        end
        table.sort(out, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
        local tabs = {}
        for _, t in ipairs(bar.tabs.all_ or {}) do
            if t.shown and t.data then table.insert(tabs, t.data.label .. (t.mark.shown and "*" or "")) end
        end
        local rows = {}
        for _, r in ipairs(out) do table.insert(rows, r.s) end
        print(tag .. " page", "say=" .. (bar.say.shown and tostring(bar.say.text) or "-"), "tabs=" .. table.concat(tabs, ","))
        print(tag .. " rows", table.concat(rows, " | "))
        return out
    end
    local function footOf()
        for _, c in ipairs(box.all_) do
            if c.kind == "Frame" and c.points.BOTTOMLEFT and not c.scrollChild then return c end
        end
    end
    local function foot(tag)
        local f, out, left = footOf(), {}, nil
        for _, b in ipairs(f.all_ or {}) do
            if b.shown and b.data then
                table.insert(out, b.data.label .. (b.disabled and "(off)" or "") .. (b.deed.shown and "*" or ""))
            end
            if b.kind == "FontString" then left = b.text end
        end
        print(tag .. " foot", "left=" .. tostring(left), table.concat(out, " "))
    end
    local function press(tag, label)
        for _, b in ipairs(footOf().all_ or {}) do
            if b.shown and b.data and b.data.label == ns.L[label] then
                if b.disabled then print(tag .. " " .. label, "disabled: " .. tostring(b.data.tip)) return end
                return b.scripts.OnClick(b, "LeftButton")
            end
        end
        print(tag, "no " .. label)
    end
    local function tip(label)
        for _, b in ipairs(footOf().all_ or {}) do
            if b.shown and b.data and b.data.label == ns.L[label] then return tostring(b.data.tip) end
        end
        return "-"
    end
    local function click(tag, label, button)
        for _, r in ipairs(shown(tag)) do
            if r.s:sub(1, #ns.L[label]) == ns.L[label] then return r.c.scripts.OnClick(r.c, button or "LeftButton") end
        end
        print(tag, "no row " .. label)
    end
    local function tab(label)
        for _, t in ipairs(bar.tabs.all_ or {}) do
            if t.shown and t.data and t.data.label == ns.L[label] then return t.scripts.OnClick(t) end
        end
    end
    local function field(label)
        for _, c in ipairs(scroll.scrollChild.all_ or {}) do
            if c.shown and c.data and (c.edit or c.boxes) and c.data.label == ns.L[label] then return c end
        end
    end
    -- typing: the box takes focus, its text changes as the player's
    local function type_(label, text)
        local f = field(label)
        f.edit:SetFocus()
        f.edit:SetText(text)
        f.edit.scripts.OnTextChanged(f.edit, true)
    end
    local function book()
        local b = MedalUIDB.mail.Nordanaar
        return "alts=" .. table.concat(b.alts, ",") .. " recent=" .. table.concat(b.recent, ",")
    end

    -- ------------------------------------------------ the inbox
    print("mail book at login", book())
    MailFrame:Show()
    fire("MAIL_SHOW")
    print("mail open", "shown=" .. tostring(box.shown), "title=" .. tostring(head and head.text),
        "portrait=" .. tostring(portrait and portrait.texture), "under=" .. tostring(under and under.text))
    shown("mail inbox")
    foot("mail inbox")
    -- the box as tall on every tab and letter: the Send tab's height
    local function size(what) print("mail size " .. what, "h=" .. tostring(box.h)) end
    size("inbox")
    print("mail open all tip", tip("Open all"))
    -- the soonest beyond three days: the days no longer red
    local soon = M.inbox[5].days
    for _, l in ipairs(M.inbox) do l.days = l.days + 3 end
    fire("MAIL_INBOX_UPDATE")
    shown("mail later")
    for _, l in ipairs(M.inbox) do l.days = l.days - 3 end
    M.inbox[5].days = soon
    M.total = 60
    fire("MAIL_INBOX_UPDATE")
    shown("mail overflow")
    for a = 7, 30 do M.inbox[a] = { sender = "Alt" .. a, subject = "Spare", money = 0, days = 20 } end
    fire("MAIL_INBOX_UPDATE")
    size("long inbox")
    for a = 30, 7, -1 do M.inbox[a] = nil end
    fire("MAIL_INBOX_UPDATE")
    M.total = nil

    -- Shift-click on the inbox: Take all, the letter left unread; one that
    -- costs is read instead; one of words only, nothing; the tooltip says so
    local function rowOf(label)
        for _, r in ipairs(shown("mail shift")) do
            if r.s:sub(1, #label) == label then return r.c end
        end
    end
    local function keysOf(label)
        local r, got, two = rowOf(label), {}, GameTooltip.AddDoubleLine
        GameTooltip.AddDoubleLine = function(_, l, rr)
            table.insert(got, (tostring(l):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")) .. " || "
                .. (tostring(rr):gsub("|T[^|]*mouse%-(%a+)[^|]*|t", "[%1]")))
        end
        r.scripts.OnEnter(r)
        GameTooltip.AddDoubleLine = two
        if r.scripts.OnLeave then r.scripts.OnLeave(r) end
        return table.concat(got, " / ")
    end
    print("mail shift tips", "Thalric: " .. keysOf("Thalric"), "Okun: " .. keysOf("Okun"), "Mira: " .. keysOf("Mira"))
    modsDown.SHIFT = true
    for _, who in ipairs({ "Thalric", "Mira", "Okun" }) do
        click("mail shift", who)
        calls("mail shift-click " .. who)
        local read = false
        for _, r in ipairs(shown("mail shift after")) do
            if r.s:sub(1, #ns.L["‹ Inbox"]) == ns.L["‹ Inbox"] then read = true end
        end
        print("mail shift-click " .. who .. " page", read and "read" or "inbox")
        if read then click("mail shift after", "‹ Inbox") end
    end
    modsDown.SHIFT = false

    -- reading: the cloth, an item taken
    click("mail inbox", "Thalric")
    shown("mail read cloth")
    size("read")
    foot("mail read cloth")
    -- (2026-11-22) an attachment's item: Shift links it, Ctrl tries it
    -- on, a plain click takes it (here into full bags: refused, nothing
    -- moves, the calls cleared after)
    do
        local t
        for _, c in ipairs(scroll.scrollChild.all_ or {}) do
            if c.shown and c.data and c.data.label == "Linen Cloth" then t = c end
        end
        local was, free = GetInboxItemLink, M.free
        GetInboxItemLink = function(i, a_) return "[mail " .. i .. " " .. a_ .. "]" end
        M.free = 0
        if t then
            harnessItemClicks("mail attachment", function(b) t.scripts.OnClick(t, b) end,
                function() return #M.calls > 0 and M.calls[#M.calls] or nil end, function() M.calls = {} end)
        else
            print("item clicks mail attachment", "no tile")
        end
        GetInboxItemLink, M.free, M.calls = was, free, {}
    end
    click("mail read cloth", "Linen Cloth")
    calls("mail take linen")
    M.Answer()
    shown("mail read cloth after")
    harnessBeside("mail letter tips", MedalUINPC)
    press("mail read cloth", "Take all")
    calls("mail take all")
    click("mail read cloth", "‹ Inbox")
    shown("mail back")

    -- COD: the foot asks, and Cancel takes nothing; Pay takes it
    click("mail back", "Okun")
    shown("mail read cod")
    foot("mail read cod")
    click("mail read cod", "Heavy Leather")
    foot("mail cod asked")
    shown("mail cod asked")
    press("mail cod asked", "Cancel")
    calls("mail cod cancelled")
    foot("mail cod cancelled")
    click("mail read cod", "Heavy Leather")
    local money = M.money
    M.money = 5000
    fire("PLAYER_MONEY")
    foot("mail cod poor")
    M.money = money
    fire("PLAYER_MONEY")
    press("mail cod asked", "Pay")
    calls("mail cod paid")
    M.Answer()

    -- the auction's money: taken by its row, then the letter can go
    click("mail read cod", "‹ Inbox")
    click("mail back", format(ns.L["AH — %s: %s"], ns.L["Sold"], ""))
    shown("mail read auction")
    foot("mail read auction")
    -- the game deletes an auction letter it emptied: the page goes back
    click("mail read auction", format(ns.L["Take %s"], ""))
    calls("mail auction money")
    M.Answer()
    shown("mail auction emptied")
    -- a letter of words only: Return, not Delete
    click("mail auction emptied", "Mira")
    shown("mail read words")
    foot("mail read words")
    press("mail read words", "Return")
    calls("mail returned")
    shown("mail after return")
    -- one that came back: it cannot go again
    click("mail after return", "Thalen")
    foot("mail read returned")
    print("mail return tip", tip("Return"))
    click("mail read returned", "‹ Inbox")
    -- a letter the game may delete, with money still in it: Take first
    M.inbox[#M.inbox + 1] = { sender = "Alliance Auction House", subject = "Outbid on Copper Ore", money = 700,
        days = 30, canDelete = true }
    fire("MAIL_INBOX_UPDATE")
    click("mail back", format(ns.L["AH — %s: %s"], ns.L["Outbid"], ""))
    foot("mail read outbid")
    print("mail delete tip", tip("Delete"))
    M.inbox[#M.inbox].money = 0
    M.inbox[#M.inbox].items = nil
    M.inbox[#M.inbox].canDelete = true
    fire("MAIL_INBOX_UPDATE")
    foot("mail outbid empty")
    press("mail outbid empty", "Delete")
    calls("mail deleted")
    shown("mail after delete")
    -- the letter read vanishes (the game closed it): back to the inbox
    click("mail after delete", "Thalric")
    fire("CLOSE_INBOX_ITEM", 1)
    shown("mail closed item")

    -- an auction's letter in words with a pattern's characters in them (another language)
    AUCTION_EXPIRED_MAIL_SUBJECT = "Auction expired - %s (100%)"
    M.inbox[#M.inbox + 1] = { sender = "Alliance Auction House", subject = "Auction expired - Copper Bar (100%)",
        money = 0, days = 30, canDelete = true }
    fire("MAIL_INBOX_UPDATE")
    shown("mail auction words")
    table.remove(M.inbox)
    AUCTION_EXPIRED_MAIL_SUBJECT = nil
    -- a letter of your own: no reply; one already a reply keeps its subject
    M.inbox[#M.inbox + 1] = { sender = "Ahrymx", subject = "Note", money = 0, days = 10, reply = true }
    M.inbox[#M.inbox + 1] = { sender = "Okun", subject = "RE: Your order", money = 0, days = 10, reply = true }
    fire("MAIL_INBOX_UPDATE")
    click("mail own", "Ahrymx")
    foot("mail read own")
    click("mail read own", "‹ Inbox")
    click("mail back", "Okun — RE:")
    press("mail read re", "Reply")
    shown("mail reply re")
    tab("Inbox")
    table.remove(M.inbox)
    table.remove(M.inbox)
    fire("MAIL_INBOX_UPDATE")
    M.calls = {}
    -- reply: the Send tab, To and Subject written, the game told
    click("mail closed item", "Thalric")
    press("mail read cloth", "Reply")
    calls("mail reply")
    shown("mail reply")

    -- ------------------------------------------------ open all
    tab("Inbox")
    calls("mail inbox tab")
    M.Fresh()
    M.free, M.money = 10, 23655
    fire("MAIL_INBOX_UPDATE")
    foot("mail fresh")
    press("mail fresh", "Open all")
    calls("mail open all 1")
    foot("mail opening 1")
    -- pending: the ticker's beats take nothing more
    M.Tick(3)
    calls("mail opening waits")
    -- the inbox drawn again while the command still waits: the game is asked
    fire("MAIL_INBOX_UPDATE")
    M.Tick(3)
    calls("mail opening still pending")
    local guard = 0
    while M.pending and guard < 20 do
        guard = guard + 1
        M.Answer()
        M.Tick(1)
        foot("mail opening " .. guard)
    end
    calls("mail opened")
    shown("mail opened")
    foot("mail opened")
    print("mail opening all off", "tickers=" .. #M.tickers, "cancelled=" .. tostring(M.tickers[1].cancelled))

    -- the bags fill: no free slot before an item
    M.Fresh()
    M.free, M.tickers = 1, {}
    fire("MAIL_INBOX_UPDATE")
    press("mail bags", "Open all")
    for _ = 1, 4 do M.Answer() M.Tick(1) end
    calls("mail bags full")
    foot("mail bags full")
    -- the pace: an answer alone sends nothing; the next goes a beat later
    M.Fresh()
    M.free, M.tickers = 10, {}
    fire("MAIL_INBOX_UPDATE")
    press("mail pace", "Open all")
    M.calls = {}
    M.Answer()
    calls("mail pace answered")
    M.Tick(1)
    calls("mail pace beat")
    press("mail pace", "Stop")
    M.calls = {}
    -- an item the game will not give (one of a kind): left, the rest taken
    M.Fresh()
    M.free, M.kept = 5, { [2589] = true }
    fire("MAIL_INBOX_UPDATE")
    press("mail kept", "Open all")
    for _ = 1, 6 do M.Answer() M.Tick(1) end
    calls("mail kept")
    foot("mail kept")
    shown("mail kept")
    -- the mailbox busy: refused, tried again after a pause, the count
    -- starting over on a success; refused twice and twice again, it goes on
    M.Fresh()
    M.free, M.busy = 10, 2
    fire("MAIL_INBOX_UPDATE")
    press("mail busy", "Open all")
    M.Answer()
    M.Tick(3)
    calls("mail busy paused")
    for _ = 1, 4 do M.Answer() M.Tick(7) end
    M.busy = 2
    for _ = 1, 6 do M.Answer() M.Tick(7) end
    calls("mail busy")
    foot("mail busy")
    -- refused three times running: it stops, and says why
    M.Fresh()
    M.free, M.busy = 10, 3
    fire("MAIL_INBOX_UPDATE")
    press("mail refused", "Open all")
    for _ = 1, 4 do M.Answer() M.Tick(7) end
    calls("mail refused")
    foot("mail refused")
    -- Stop
    M.Fresh()
    M.free = 10
    fire("MAIL_INBOX_UPDATE")
    press("mail stop", "Open all")
    foot("mail stop opening")
    press("mail stop opening", "Stop")
    M.Answer()
    M.Tick(2)
    harnessBeside("mail tips", MedalUINPC)
    calls("mail stopped")
    foot("mail stopped")
    -- the mailbox closes mid-way
    M.Fresh()
    fire("MAIL_INBOX_UPDATE")
    press("mail closing", "Open all")
    MailFrame:Hide()
    fire("MAIL_CLOSED")
    M.Answer()
    M.Tick(2)
    calls("mail closed mid-way")
    print("mail closed", "shown=" .. tostring(box.shown))
    -- a command whose answer never comes: the next goes after a while
    MailFrame:Show()
    fire("MAIL_SHOW")
    M.Fresh()
    fire("MAIL_INBOX_UPDATE")
    press("mail lost", "Open all")
    M.pending, M.answers = false, {}
    M.Tick(3)
    calls("mail lost answer early")
    M.Tick(12)
    calls("mail lost answer late")
    press("mail lost", "Stop")
    M.calls = {}

    -- ------------------------------------------------ send
    tab("Send")
    calls("mail send tab")
    size("send")
    shown("mail send")
    foot("mail send")
    print("mail send tip", tip("Send"))
    -- To completes from the names kept
    type_("To", "th")
    shown("mail to th")
    type_("To", "o")
    shown("mail to o")
    type_("To", "a")
    shown("mail to a")
    type_("To", "ahr")
    shown("mail to ahr")
    type_("To", "Thalric")
    shown("mail to full")
    -- the box left: its names go
    type_("To", "Th")
    field("Subject").edit:SetFocus()
    shown("mail to left")
    type_("To", "Th")
    local to = field("To").edit
    to.scripts.OnTabPressed(to)
    shown("mail to tabbed")
    -- Tab with no names offered: on to Subject
    to.scripts.OnTabPressed(to)
    print("mail tab moves", "subject focused=" .. tostring(field("Subject").edit:HasFocus()))
    -- a click anywhere in the letter's well types in it
    local letter = field("Letter")
    letter.well.scripts.OnMouseDown(letter.well)
    print("mail letter well", "focused=" .. tostring(letter.edit:HasFocus()))
    -- a name clicked
    type_("To", "Th")
    for _, t in ipairs(field("To").names) do
        if t.shown and t.name == "Thalassa" then t.scripts.OnClick(t) end
    end
    shown("mail name clicked")
    print("mail send tip", tip("Send"))
    -- the box's text changed, not by typing (the game's SetText): the page is not told
    local toBox = field("To").edit
    toBox:SetText("Zed")
    toBox.scripts.OnTextChanged(toBox, false)
    fire("PLAYER_MONEY")
    print("mail set not typed", "to=" .. tostring(toBox:GetText()))
    -- a redraw while typing leaves the box alone
    type_("Subject", "Cloth")
    local subject, sets = field("Subject").edit, 0
    local set = subject.SetText
    subject.SetText = function(self, t) sets = sets + 1 set(self, t) end
    fire("PLAYER_MONEY")
    print("mail typing kept", "text=" .. tostring(subject:GetText()), "sets=" .. sets)
    subject.SetText = nil
    -- an item dropped in a well; a click with one on the cursor too
    local wells = {}
    for _, c in ipairs(scroll.scrollChild.all_) do if c.shown and c.data and c.data.receive then table.insert(wells, c) end end
    print("mail wells", #wells)
    C_Item.PickupItem(6948)
    wells[1].scripts.OnReceiveDrag(wells[1])
    fire("MAIL_SEND_INFO_UPDATE")
    calls("mail dropped")
    shown("mail attached")
    harnessBeside("mail attached tips", MedalUINPC)
    foot("mail attached")
    inBags[6949] = true
    C_Item.PickupItem(6949)
    wells[2].scripts.OnClick(wells[2], "LeftButton")
    fire("MAIL_SEND_INFO_UPDATE")
    calls("mail clicked in")
    -- COD, only with items
    click("mail attached", "Cash on delivery: they pay the money to take the items")
    local coins = field("COD")
    coins.boxes[1]:SetText("1")
    coins.boxes[1].scripts.OnTextChanged(coins.boxes[1], true)
    coins.boxes[2]:SetText("05")
    coins.boxes[2].scripts.OnTextChanged(coins.boxes[2], true)
    shown("mail cod set")
    foot("mail cod set")
    print("mail cod tip", tip("Send"))
    coins.boxes[3]:SetText("7")
    coins.boxes[3].scripts.OnTextChanged(coins.boxes[3], false)
    fire("PLAYER_MONEY")
    shown("mail coins set not typed")
    -- where the boxes and the wells stand
    local at = {}
    for _, c in ipairs(scroll.scrollChild.all_) do
        if c.shown and c.data and (c.edit or c.boxes or c.data.receive) then
            table.insert(at, c.points.TOPLEFT[3] .. "," .. c.points.TOPLEFT[4])
        end
    end
    print("mail send layout", table.concat(at, " "))
    -- taken back: a right click, and a click with nothing on the cursor
    wells[2].scripts.OnClick(wells[2], "RightButton")
    wells[1].scripts.OnClick(wells[1], "LeftButton")
    fire("MAIL_SEND_INFO_UPDATE")
    calls("mail taken back")
    shown("mail no items")
    -- money beyond the purse
    coins = field("Money")
    coins.boxes[1]:SetText("50")
    coins.boxes[1].scripts.OnTextChanged(coins.boxes[1], true)
    print("mail poor tip", tip("Send"))
    coins.boxes[1]:SetText("")
    coins.boxes[1].scripts.OnTextChanged(coins.boxes[1], true)
    foot("mail money")
    -- sent: money, then cleared on success, the name first in the book
    type_("To", "Mira")
    press("mail send", "Send")
    calls("mail sent")
    foot("mail on its way")
    M.send = {}            -- the game takes the items with the letter
    fire("MAIL_SEND_SUCCESS")
    shown("mail sent")
    print("mail book", book())
    -- cash on delivery sent: the money is COD
    C_Item.PickupItem(6948)
    wells[1].scripts.OnReceiveDrag(wells[1])
    fire("MAIL_SEND_INFO_UPDATE")
    type_("To", "Okun")
    click("mail cod send", "Cash on delivery: they pay the money to take the items")
    coins = field("COD")
    coins.boxes[3]:SetText("50")
    coins.boxes[3].scripts.OnTextChanged(coins.boxes[3], true)
    M.calls = {}
    press("mail cod send", "Send")
    calls("mail cod sent")
    -- a failure lets it go again
    fire("MAIL_FAILED")
    foot("mail send failed")
    -- the book keeps ten
    for i = 1, 12 do
        type_("To", "Name" .. i)
        type_("Subject", "Hello")
        press("mail many", "Send")
        M.send = {}
        fire("MAIL_SEND_SUCCESS")
    end
    print("mail book many", book())
    press("mail clear", "Clear")
    calls("mail clear")
    -- no Close in the foot: the head's cross closes
    press("mail close", "Close")
    for _, c in ipairs(box.all_) do
        for _, b in ipairs(c.all_ or {}) do
            if b.icon and tostring(b.icon.texture):match("strips\\close$") then b.scripts.OnClick(b) end
        end
    end
    calls("mail close")
end
return true
