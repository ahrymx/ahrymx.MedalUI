-- tools/harness/npc.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, events, modsDown, ns, pass, secret = H.Region, H.events, H.modsDown, H.ns, H.pass, H.secret
if pass.npc then
    local function fire(e, ...)
        for _, f in ipairs(events[e] or {}) do f.scripts.OnEvent(f, e, ...) end
    end
    local W = npcWorld
    local box = ns.npc and ns.npc.box
    local function parked()
        local out = {}
        for _, n in ipairs({ "GossipFrame", "QuestFrame", "MerchantFrame" }) do
            table.insert(out, n .. "=" .. (_G[n].parent == ns.hidden and "hidden" or "kept"))
        end
        return table.concat(out, " ")
    end
    print("npc", "box=" .. tostring(box ~= nil), "setting=" .. tostring(ns.db.npcWindows),
        "chat=" .. tostring(ns.chat ~= nil), parked())
    -- what Blizzard's merchant frame holds, to show nothing of ours wrote there
    local function keys(f)
        local out = {}
        for k, v in pairs(f) do
            if type(v) ~= "table" or k == "selectedTab" then table.insert(out, k .. "=" .. tostring(v)) end
        end
        table.sort(out)
        return table.concat(out, ",")
    end
    local merchantBefore = keys(MerchantFrame)
    local merchantFns = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^MerchantFrame_") then merchantFns[k] = v end
    end
    if not box then return end
    -- the screen in console units, as the bar pass pins it: the cap has a top
    UIParent.fixed = { -612, -916, 1308, 164 }
    box:SetHeight(box.h)
    -- pinned in the console's units, the screen's scale is the console's
    -- (the mock's tops are all in those units)
    function UIParent:GetEffectiveScale() return ns.console:GetEffectiveScale() end
    local tracker = _G.MedalUIQuests
    local reach = ns.chat.reach
    -- the tracker's full view drawn before anyone talks: the reach is up
    ns.chat.Reach(true, 1)
    local head, under, headFrame     -- the title, and the NPC's name under it
    for _, c in ipairs(box.all_) do
        if not headFrame and c.points.TOPRIGHT and c.points.TOPLEFT then
            headFrame = c
            for _, t in ipairs(c.all_ or {}) do
                if t.kind == "FontString" then
                    if not head then head = t elseif not under then under = t end
                end
            end
        end
    end
    -- the head's and foot's ink over the box's fade, the portrait, the body's face
    local function inks()
        local out = {}
        for _, c in ipairs(box.all_) do
            if c.ink and c.ink.color then table.insert(out, string.format("%.3f", c.ink.color[4])) end
        end
        return table.concat(out, ",")
    end
    local portraitOf
    for _, t in ipairs(headFrame.all_ or {}) do if t.portrait then portraitOf = t.portrait end end
    local scrollOf
    for _, c in ipairs(box.all_) do if c.kind == "ScrollFrame" then scrollOf = c end end
    local function state(tag)
        local p = box.points.BOTTOMLEFT
        print(tag, "shown=" .. tostring(box.shown), "h=" .. tostring(box.h),
            "anchor=" .. (p and string.format("%s:%s %d,%d", p[1] == ns.chat.box and "chat" or "?", p[2], p[3], p[4])
                or "-"),
            "tracker=" .. tostring(tracker and tracker.shown), "reach=" .. tostring(reach.shown),
            "name=" .. tostring(head and head.text) .. (under and (under.text or "") ~= "" and "/" .. under.text or ""),
            "pinned=" .. tostring(ns.npc.bar.shown), "scrollTop=" .. tostring(scrollOf.points.TOPLEFT[4]))
    end
    -- what the page shows: each visible row and tile, top down, and the foot
    local function pool(f, out, depth)
        for _, c in ipairs(f.all_ or {}) do
            if c.shown and c.data then
                local d = c.data
                local text = type(d) == "table" and (d[1] == "columns" and "{" .. tostring(d.left) .. "|"
                    .. tostring(d.right) .. "}" or d.label) or "?" .. tostring(d)
                table.insert(out, { y = -(c.points.TOPLEFT and c.points.TOPLEFT[4] or 0), x = c.points.TOPLEFT
                    and c.points.TOPLEFT[3] or 0, s = text .. (d.value and d.value ~= "" and " [" .. d.value .. "]" or "")
                    .. (d.badge and " mark=" .. tostring(d.badge.file or d.badge.atlas or "?"):match("[^\\]+$") or "")
                    .. (c.mark and c.mark.shown and " *" or "")
                    -- an icon cut past its square border
                    .. (c.icon and c.icon.coords and c.icon.coords[1] > 0 and " #" or "")
                    .. (type(d) == "table" and d.color and string.format(" c=%.2f,%.2f,%.2f", d.color[1], d.color[2],
                        d.color[3]) or ""), c = c })
            end
        end
    end
    local function page(tag)
        local child = box.all_ and nil
        local out = {}
        for _, s in ipairs(box.all_) do
            if s.kind == "ScrollFrame" then pool(s.scrollChild, out) end
        end
        table.sort(out, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
        -- a fold says whether it is folded
        for _, r in ipairs(out) do
            if r.c.sign then r.s = "[" .. r.s .. " " .. tostring(r.c.sign.text) .. "]" end
        end
        -- the tabs held under the head come first, marked ^, outside the scroll
        local pinned = {}
        if ns.npc.bar.shown then pool(ns.npc.bar.tabs, pinned) end
        table.sort(pinned, function(a, b) return a.x < b.x end)
        for i = #pinned, 1, -1 do
            pinned[i].s = "^" .. pinned[i].s
            table.insert(out, 1, pinned[i])
        end
        local rows = {}
        for _, r in ipairs(out) do table.insert(rows, r.s) end
        print(tag .. " rows", table.concat(rows, " | "))
        return out
    end
    -- a shop's table: what stays put (the words, the hairline), then each
    -- run's heading (its words' places and rule: H) and each row's shading,
    -- rule and label's reach
    local bar = ns.npc.bar
    local function shop(tag)
        local function x(t, p) return t.shown and t.points[p] and tostring(t.points[p][3]) or "-" end
        print(tag .. " shop", "say=" .. (bar.say.shown and tostring(bar.say.text) or "-"),
            "ornament=" .. (bar.ornament.shown and tostring(-bar.ornament.points.TOPLEFT[4]) or "-"),
            "tabs=" .. (bar.tabs.shown and tostring(-bar.tabs.points.TOPLEFT[4]) .. ":" .. (function()
                -- each tab's left and width: joined, a pixel shared, the row
                -- as wide as the page (the harness resolves no width from
                -- two anchors; the game does, and lays them out again)
                bar.tabs.w = bar.say.w + 6
                bar.tabs:Layout()
                local t = {}
                for _, b in ipairs(bar.tabs.buttons) do
                    if b.shown then table.insert(t, b.points.TOPLEFT[3] .. "+" .. b.w) end
                end
                return table.concat(t, ",")
            end)() or "-"),
            "bar=" .. tostring(bar.h))
        local out = {}
        for _, r in ipairs(page(tag .. " shop")) do
            local c = r.c
            if c.right then
                table.insert(out, "H" .. tostring(c.left.text) .. "@" .. x(c.left, "LEFT") .. "/" .. tostring(c.right.text)
                    .. "@" .. x(c.right, "RIGHT") .. "/" .. x(c.rule, "TOPLEFT") .. ":" .. tostring(c.h))
            elseif c.zebra then
                table.insert(out, (c.icon.shown and "i" or "") .. (c.zebra.shown and "#" or ".") .. (c.rule.shown and x(c.rule, "TOPLEFT") or "-")
                    .. ":" .. tostring(c.label.points.RIGHT and c.label.points.RIGHT[3]))
            end
        end
        print(tag .. " shop rows", table.concat(out, " "))
    end
    local function foot(tag)
        local f
        for _, c in ipairs(box.all_) do
            if c.kind == "Frame" and c.points.BOTTOMLEFT and not c.scrollChild then f = c end
        end
        local out = {}
        for _, b in ipairs(f.all_ or {}) do
            if b.shown and b.data then
                -- where it stands and how wide; * the primary's red
                table.insert(out, b.data.label .. (b.disabled and "(off)" or "") .. "@" .. tostring(b.points.LEFT
                    and b.points.LEFT[3]) .. "/" .. tostring(math.floor(b.w + 0.5)) .. (b.deed.shown and "*" or "")
                    -- ~ the blue of an Alt-click mode on
                    .. (b.auto and b.auto.shown and "~" or ""))
            end
        end
        local left
        for _, t in ipairs(f.all_ or {}) do if t.kind == "FontString" then left = t.text end end
        print(tag .. " foot", "left=" .. tostring(left), table.concat(out, " "))
        local t
        for _, c in ipairs(f.all_ or {}) do if c.kind == "FontString" then t = c end end
        if t and t.points.RIGHT then print(tag .. " foot text", "right=" .. tostring(t.points.RIGHT[3])) end
        return f
    end
    local function button(f, label)
        for _, b in ipairs(f.all_ or {}) do
            if b.shown and b.data and b.data.label == label then return b end
        end
    end
    local function press(tag, label, mouse)
        local f = foot(tag)
        local b = button(f, label)
        if not b then print(tag, "no " .. label) return end
        if b.disabled then print(tag .. " " .. label, "disabled") return end
        b.scripts.OnClick(b, mouse or "LeftButton")
    end
    local function tipOf(label)
        local f = foot("tip")
        local b = button(f, label)
        return b and b.data.tip or "-"
    end
    local function calls(tag)
        print(tag .. " calls", #W.calls > 0 and table.concat(W.calls, "; ") or "none")
        W.calls = {}
    end
    local function click(rows, label, button)
        for _, r in ipairs(rows) do
            if r.c.data.label == label then return r.c.scripts.OnClick(r.c, button or "LeftButton") end
        end
        print("npc", "no row " .. label)
    end

    -- gossip: Blizzard shows its frame, then the event
    state("npc closed")
    GossipFrame:Show()
    fire("GOSSIP_SHOW")
    state("npc gossip")
    for _, t in ipairs(headFrame.all_ or {}) do if t.portrait then portraitOf = t.portrait end end
    print("npc look", "bands=" .. inks(), "portrait=" .. tostring(portraitOf))
    -- the tracker asks for its reach while the box holds the chat: kept for after
    ns.chat.Reach(true, 0.5)
    state("npc gossip reach asked")
    local rows = page("npc gossip")
    shop("npc gossip")                   -- not a shop: no table
    foot("npc gossip")
    for _, r in ipairs(rows) do click(rows, r.c.data.label) end
    calls("npc gossip clicks")
    -- the keys: each clickable row numbered, the twelve keys bound over the bars
    local function bound(tag)
        local out = {}
        for k, v in pairs(overrides) do table.insert(out, k .. "=" .. v) end
        table.sort(out)
        print(tag .. " keys", #out > 0 and table.concat(out, " ") or "none", "sets=" .. overrideSets)
    end
    local function numbers(tag)
        local out = {}
        for _, r in ipairs(page(tag)) do
            local k = r.c.key
            table.insert(out, (k and k.shown ~= false and (k.text or "") ~= "" and k.text
                .. string.format("(%.2f,%.1f)", k.textColor and k.textColor[1] or -1, k.alpha or 1) or "-")
                .. "@" .. tostring(r.c.label.points.LEFT and r.c.label.points.LEFT[3]))
        end
        print(tag .. " numbers", table.concat(out, " "))
    end
    numbers("npc gossip")
    bound("npc gossip")
    -- Space's row washed gold (the first quest to take), the red notice
    -- while the keys cannot be bound
    local function hint(tag)
        local washed = {}
        for _, r in ipairs(page(tag)) do
            if r.c.spaced and r.c.spaced:IsShown() then washed[#washed + 1] = r.c.data.label end
        end
        print(tag .. " hint", "washed=" .. (#washed > 0 and table.concat(washed, ",") or "none"),
            "notice=" .. tostring(ns.npc.notice and ns.npc.notice:IsShown()))
    end
    hint("npc gossip")
    -- the quest offered already in the log: Space falls back to the one ready to hand in
    local logIndex = C_QuestLog.GetLogIndexForQuestID
    C_QuestLog.GetLogIndexForQuestID = function(id) return id == 202 and 3 or nil end
    fire("GOSSIP_SHOW")
    hint("npc gossip taken already")
    C_QuestLog.GetLogIndexForQuestID = logIndex
    fire("GOSSIP_SHOW")
    local keyer = _G.MedalUINPCKeys
    local function key(k) keyer.scripts.OnClick(keyer, k) end
    key("2"); key("4"); key("9"); key("SPACE")
    calls("npc gossip keys pressed")
    -- (2026-12-01, the user's) Space picks option 1, as the key 1 does;
    -- not with the Space option off (Space bound no more)
    key("SPACE")
    calls("npc gossip space")
    ns.SetOption("npcSpace", false)
    bound("npc gossip space off")
    hint("npc gossip space off")
    key("SPACE")
    calls("npc gossip space off")
    ns.SetOption("npcSpace", true)
    bound("npc gossip space on")
    -- combat: the bars have their keys back until it ends
    inCombat = true
    fire("PLAYER_REGEN_DISABLED")
    bound("npc gossip combat")
    hint("npc gossip combat")
    key("2")
    calls("npc gossip combat key")
    fire("GOSSIP_SHOW")
    bound("npc gossip combat redraw")
    inCombat = false
    fire("PLAYER_REGEN_ENABLED")
    bound("npc gossip combat over")
    hint("npc gossip combat over")
    -- /mdlui questtrace: the gossip's events, its quests, each pick and the
    -- game's error printed while on; nothing once off
    ns.npc.Trace()
    fire("GOSSIP_SHOW")
    click(page("npc gossip trace"), "WANTED: Gath'Ilzogg")
    fire("UI_ERROR_MESSAGE", 51, "You don't meet the requirements for that quest.")
    fire("QUEST_COMPLETE")
    GetQuestReward(0)
    ns.npc.Trace()
    click(page("npc gossip trace off"), "WANTED: Gath'Ilzogg")
    calls("npc gossip trace")
    -- more choices than keys: the first twelve are numbered, = picks the twelfth
    local options = W.gossip.options
    W.gossip.options = {}
    for i = 1, 12 do
        table.insert(W.gossip.options, { name = "Choice " .. i, icon = 132060, gossipOptionID = 400 + i, orderIndex = i })
    end
    fire("GOSSIP_SHOW")
    numbers("npc gossip many")
    key("="); key("0")
    calls("npc gossip many keys")
    -- the log changes under the open gossip: nothing left to pick, nothing bound
    local active, available = W.gossip.active, W.gossip.available
    W.gossip.options, W.gossip.active, W.gossip.available = {}, {}, {}
    fire("QUEST_LOG_UPDATE")
    bound("npc gossip emptied")
    W.gossip.options, W.gossip.active, W.gossip.available = options, active, available
    fire("GOSSIP_SHOW")
    -- Escape: Blizzard hides its frame, and ours follows
    harnessBeside("npc gossip tips", MedalUINPC)
    GossipFrame:Hide()
    state("npc gossip escaped")
    fire("GOSSIP_CLOSED")
    bound("npc gossip closed")

    -- the quest pages
    QuestFrame:Show()
    fire("QUEST_GREETING")
    state("npc greeting")
    rows = page("npc greeting")
    numbers("npc greeting")
    bound("npc greeting")
    key("1")
    calls("npc greeting key")
    for _, r in ipairs(rows) do click(rows, r.c.data.label) end
    calls("npc greeting clicks")
    fire("QUEST_DETAIL")
    state("npc detail")
    numbers("npc detail")
    bound("npc detail")
    key("1")
    key("SPACE")
    calls("npc detail space")
    ns.SetOption("npcSpace", false)
    bound("npc detail space off")
    key("SPACE")
    calls("npc detail space off")
    ns.SetOption("npcSpace", true)
    bound("npc detail space on")
    -- a reward's item arrives: Blizzard shows its rewards frame; ours puts it away
    local function rewardsAt(tag)
        local r = QuestInfoRewardsFrame
        print(tag, "rewards shown=" .. tostring(r.shown), "parent=" .. (r.parent == ns.hidden and "hidden"
            or r.parent and (r.parent.name or "?") or "none"))
    end
    QuestInfo_ShowRewards()
    rewardsAt("npc detail item update")
    -- Blizzard's own handler shows its detail panel, parked: kept hidden, so
    -- QUEST_ITEM_UPDATE does not draw rewards with a layout never set
    QuestFrameDetailPanel:Hide()
    QuestFrameDetailPanel:Show()
    QuestFrameRewardPanel:Show()
    print("npc parked panels", "detail=" .. tostring(QuestFrameDetailPanel.shown),
        "reward=" .. tostring(QuestFrameRewardPanel.shown), "quest frame parked="
        .. tostring(QuestFrame.parent == ns.hidden))
    -- the quest log's own rewards are left where the log put them
    local logChild = new("Frame", UIParent, "QuestLogDetailScrollChildFrame")
    QuestInfoRewardsFrame:SetParent(logChild)
    QuestInfoFrame.questLog = true
    QuestInfo_ShowRewards()
    rewardsAt("npc quest log rewards")
    QuestInfoFrame.questLog = nil
    page("npc detail")
    -- the blocks down the page: what each is, where it starts, the text's face
    -- (the dock's, under the list, after it: _)
    local function stack(tag)
        local function blocks(parent)
            local out = {}
            for _, c in ipairs(parent.all_ or {}) do
                if c.shown and c.points.TOPLEFT and c.points.TOPLEFT[3] == 0 then
                    local what = c.kind == "FontString" and ("text:" .. tostring(c.font and c.font[1]):match("[^\\]+$")
                        .. "/" .. tostring(c.font and c.font[2]) .. "+" .. tostring(c.spacing)
                        .. (c.textColor and c.textColor[1] == 1 and c.textColor[2] < 0.5 and "(red)" or ""))
                        or c.mid and ("pill:" .. c.mid.text .. "/" .. c.w) or c.sign and ("fold:" .. c.label.text)
                        or c.data and "item" or c.kind
                    table.insert(out, { -c.points.TOPLEFT[4], what })
                end
            end
            table.sort(out, function(a, b) return a[1] < b[1] end)
            return out
        end
        local parts = {}
        for _, s in ipairs(box.all_) do
            if s.kind == "ScrollFrame" then
                for _, o in ipairs(blocks(s.scrollChild)) do table.insert(parts, o[1] .. "=" .. o[2]) end
            end
        end
        local dock = ns.npc.dock
        if dock.shown then
            for _, o in ipairs(blocks(dock.body)) do table.insert(parts, "_" .. o[1] .. "=" .. o[2]) end
        end
        print(tag .. " stack", table.concat(parts, " "))
    end
    stack("npc detail")
    press("npc detail", "Accept")
    press("npc detail", "Decline")
    calls("npc detail")
    W.quest.auto = true
    fire("QUEST_DETAIL")
    press("npc detail auto", "Okay")
    calls("npc detail auto")
    fire("QUEST_PROGRESS")
    page("npc progress")
    -- Continue is off until the items are in: Space does nothing
    key("SPACE")
    calls("npc progress space")
    press("npc progress", "Continue")
    print("npc progress tip", tipOf("Continue"))
    W.quest.completable = true
    fire("QUEST_ITEM_UPDATE")
    press("npc progress ready", "Continue")
    calls("npc progress")
    fire("QUEST_COMPLETE")
    rows = page("npc reward")
    harnessBeside("npc reward tips", MedalUINPC)
    bound("npc reward")
    -- back to the greeting: its rows again, and no button for Space
    fire("QUEST_GREETING")
    bound("npc greeting again")
    key("SPACE")
    calls("npc greeting space")
    fire("QUEST_COMPLETE")
    rows = page("npc reward")
    press("npc reward", "Complete Quest")
    print("npc reward tip", tipOf("Complete Quest"))
    -- (2026-11-22) a choice's item: Shift links it, Ctrl tries it on, a
    -- plain click picks it
    do
        local function tile(label)
            for _, r in ipairs(rows) do if r.c.data.label == label then return r.c end end
        end
        local was = GetQuestItemLink
        GetQuestItemLink = function(kind, i) return "[" .. kind .. " " .. i .. "]" end
        harnessItemClicks("npc reward choice", function(b) click(rows, "choice1", b) end,
            function() local t = tile("choice1") return t and t.mark.shown and "picked" or nil end,
            function() click(rows, "choice2") end)
        GetQuestItemLink = was
    end
    -- the second choice picked: marked, and Complete hands it over
    click(rows, "choice2")
    page("npc reward picked")
    press("npc reward picked", "Complete Quest")
    calls("npc reward")
    W.quest.choices = 1
    fire("QUEST_COMPLETE")
    press("npc reward one", "Complete Quest")
    calls("npc reward one")
    W.quest.choices = 2
    -- a long text: the box stops at the screen's top, and scrolls
    W.quest.text = string.rep("A long tale of the pendants and the people who lost them. ", 400)
    fire("QUEST_DETAIL")
    state("npc detail long")
    -- on the screen: the box's top against the screen's (the console's units)
    print("npc detail long", "top=" .. tostring(math.floor(Region.GetTop(box) + 0.5)) .. "/"
        .. tostring(math.floor(UIParent:GetTop() + 0.5)),
        "range=" .. tostring(box.all_ and (function()
            for _, s in ipairs(box.all_) do if s.kind == "ScrollFrame" then return s:GetVerticalScrollRange() > 0 end end
        end)()))
    CloseQuest()
    fire("QUEST_FINISHED")
    state("npc quest closed")
    bound("npc quest closed")
    calls("npc quest closed")

    -- the vendor, whose tooltip names its trade
    W.trade = "General Goods"
    MerchantFrame:Show()
    fire("MERCHANT_SHOW")
    state("npc merchant")
    rows = page("npc merchant")
    harnessBeside("npc buy tips", MedalUINPC)
    shop("npc merchant")
    foot("npc merchant")
    -- another currency: the foot's words name it after the money with how many
    -- you have; over them, a tooltip of your money and every currency above none
    local function purse(tag)
        local f, words, hover
        for _, c in ipairs(box.all_) do
            if c.kind == "Frame" and c.points.BOTTOMLEFT and not c.scrollChild then f = c end
        end
        for _, c in ipairs(f.all_ or {}) do
            if c.kind == "FontString" and c.points.LEFT and c.text and c.text ~= "" then words = c.text end
            if c.kind == "Frame" and c.tip ~= nil then hover = c end
        end
        local lines = {}
        if hover and hover.shown and hover.tip then
            for _, p in ipairs(hover.tip()) do lines[#lines + 1] = tostring(p[2]) .. "=" .. tostring(p[3]) end
        end
        print(tag .. " purse", tostring(words), "hover=" .. tostring(hover and hover.shown),
            "tip=" .. table.concat(lines, " | "))
    end
    purse("npc merchant")
    local costWas, countWas, ciWas = GetMerchantItemCostItem, GetItemCount, C_CurrencyInfo
    function GetMerchantItemCostItem() return "icon-mark", 2, "|Hitem:20558|h[Warsong Gulch Mark of Honor]|h",
        "Warsong Gulch Mark of Honor" end
    function GetItemCount(link) return link:find("20558", 1, true) and 14 or 0 end
    C_CurrencyInfo = { GetCurrencyListSize = function() return 4 end, GetCurrencyListInfo = function(i)
        return ({ { name = "Player vs. Player", isHeader = true },
            { name = "Honor Points", quantity = 1250, iconFileID = "honor" },
            { name = "Arena Points", quantity = 0, iconFileID = "arena" },
            { name = "Badge of Justice", quantity = 3, iconFileID = "badge" } })[i]
    end, GetCurrencyInfo = function() return { quantity = 0 } end }
    fire("MERCHANT_UPDATE")
    purse("npc merchant marks")
    -- no link (honor, on some clients): found by its name in the currency list
    function GetMerchantItemCostItem() return "icon-honor", 500, nil, "Honor Points" end
    fire("MERCHANT_UPDATE")
    purse("npc merchant honor")
    -- a vendor whose wares cost only that currency, who does not repair:
    -- the currency alone, no money; repairing again, the money back
    local prices, repairWas = {}, W.canRepair
    for i, it in ipairs(W.items) do prices[i], it.price = it.price, 0 end
    W.canRepair = false
    fire("MERCHANT_UPDATE")
    purse("npc merchant honor only")
    W.canRepair = true
    fire("MERCHANT_UPDATE")
    purse("npc merchant honor only, repairs")
    -- some wares for money again, no repairs: the money shows for them
    for i, it in ipairs(W.items) do it.price = prices[i] end
    W.canRepair = false
    fire("MERCHANT_UPDATE")
    purse("npc merchant honor and money, no repairs")
    W.canRepair = repairWas
    GetMerchantItemCostItem, GetItemCount, C_CurrencyInfo = costWas, countWas, ciWas
    fire("MERCHANT_UPDATE")
    -- the uncached item arrives
    W.items[3].name = "Light Feather"
    fire("GET_ITEM_INFO_RECEIVED", 904)
    rows = page("npc merchant cached")
    print("npc merchant tips", "junk=" .. tipOf("Sell junk"), "repair=" .. tipOf("Repair"))
    -- a plain click buys one bundle; the extended cost and the high price ask
    click(rows, "Mining Pick")
    calls("npc merchant pick")
    click(rows, "Elemental Flux  x5  (3)")
    foot("npc merchant ask flux")
    press("npc merchant ask flux", "+")
    foot("npc merchant ask flux+")
    press("npc merchant ask flux+", "Buy")
    calls("npc merchant flux")
    click(rows, "Swift Mount")
    foot("npc merchant ask mount")
    press("npc merchant ask mount", "Cancel")
    calls("npc merchant mount cancelled")
    -- Shift asks up to a stack; chat-link and dress-up go elsewhere
    modsDown.SHIFT = true
    click(rows, "Elemental Flux  x5  (3)")
    modsDown.SHIFT = nil
    foot("npc merchant shift")
    -- (2026-12-07, the user's) Shift on it again: bought, as Buy would
    modsDown.SHIFT = true
    click(rows, "Elemental Flux  x5  (3)")
    modsDown.SHIFT = nil
    calls("npc merchant shift twice")
    foot("npc merchant shift twice")
    -- asked for one, Shift on another: that one is asked, nothing bought
    modsDown.SHIFT = true
    click(rows, "Elemental Flux  x5  (3)")
    click(rows, "Mining Pick")
    modsDown.SHIFT = nil
    calls("npc merchant shift other")
    foot("npc merchant shift other")
    press("npc merchant shift", "Cancel")
    W.modified, W.chatOpen = "CHATLINK", true
    click(rows, "Mining Pick")
    W.modified = "DRESSUP"
    click(rows, "Mining Pick")
    W.modified, W.chatOpen = nil, nil
    click(rows, "Mining Pick", "RightButton")
    calls("npc merchant modified")
    -- the guild bank's repair, where the guild allows it
    W.guild = true
    fire("UPDATE_INVENTORY_DURABILITY")
    press("npc merchant guild", "Guild")
    press("npc merchant guild", "Repair")
    calls("npc merchant repair")
    W.money = 50
    fire("PLAYER_MONEY")
    foot("npc merchant poor")
    W.money, W.repair = 23655, 0
    fire("UPDATE_INVENTORY_DURABILITY")
    foot("npc merchant repaired")
    print("npc merchant repaired tip", tipOf("Repair"))
    -- Alt+right-click Repair (2026-12-06: was Alt-click): repair on opening
    -- every repair vendor (blue while on), clickable for it with nothing to
    -- repair; a plain click still none, and Alt+left-click or a plain right
    -- click no mode
    press("npc merchant auto plain", "Repair")
    calls("npc merchant auto plain")
    press("npc merchant auto right", "Repair", "RightButton")
    modsDown.ALT = true
    press("npc merchant auto alt-left", "Repair")
    print("npc merchant auto alt-left or right", "auto=" .. tostring(ns.db.merchantAutoRepair))
    press("npc merchant auto on", "Repair", "RightButton")
    modsDown.ALT = nil
    foot("npc merchant auto on")
    print("npc merchant auto tip", "auto=" .. tostring(ns.db.merchantAutoRepair), (tipOf("Repair"):gsub("\n", " / ")))
    W.repair = 104
    fire("MERCHANT_SHOW")
    calls("npc merchant auto opened")
    W.money = 50
    fire("MERCHANT_SHOW")
    calls("npc merchant auto poor")
    W.money = 23655
    modsDown.ALT = true
    press("npc merchant auto off", "Repair", "RightButton")
    -- (and on again, gear to mend: this vendor repairs at once)
    press("npc merchant auto again", "Repair", "RightButton")
    calls("npc merchant auto again")
    press("npc merchant auto off", "Repair", "RightButton")
    modsDown.ALT = nil
    fire("MERCHANT_SHOW")
    calls("npc merchant auto off")
    foot("npc merchant auto off")
    W.repair = 0
    fire("UPDATE_INVENTORY_DURABILITY")
    -- sell junk: the game's own where it has it, else each, out of combat
    press("npc merchant junk", "Sell junk")
    calls("npc merchant junk each")
    inCombat = true
    press("npc merchant junk combat", "Sell junk")
    calls("npc merchant junk combat")
    inCombat = false
    C_MerchantFrame.SellAllJunkItems = function() W.called("SellAllJunkItems") end
    press("npc merchant junk api", "Sell junk")
    calls("npc merchant junk api")
    -- no grey items left: nothing to sell
    local bag = W.bag
    W.bag = { [4] = bag[4] }
    fire("BAG_UPDATE_DELAYED")
    foot("npc merchant no junk")
    print("npc merchant no junk tip", tipOf("Sell junk"))
    W.bag = bag
    -- the sell tab: the bags' items the vendor buys, the most money first;
    -- a purchase being asked about is dropped on the way
    modsDown.SHIFT = true
    click(rows, "Elemental Flux  x5  (3)")
    modsDown.SHIFT = nil
    click(rows, "Sell")
    foot("npc sell")
    rows = page("npc sell")
    W.calls = {}
    click(rows, "junk701  x3")
    calls("npc sell click")
    for _, r in ipairs(rows) do
        if r.c.data.label == "Star Ruby  x2" then r.c.scripts.OnEnter(r.c) end
    end
    print("npc sell tip", tostring(GameTooltip.item))
    harnessBeside("npc vendor beside", MedalUINPC)
    -- never in combat, and never once the vendor has gone
    inCombat = true
    click(rows, "junk701  x3")
    inCombat = false
    MerchantFrame:Hide()
    click(rows, "junk701  x3")
    MerchantFrame:Show()
    click(rows, "junk701  x3", "RightButton")
    calls("npc sell refused")
    -- chat-link and dress-up go elsewhere
    W.modified, W.chatOpen = "CHATLINK", true
    click(rows, "Star Ruby  x2")
    W.modified = "DRESSUP"
    click(rows, "Star Ruby  x2")
    W.modified, W.chatOpen = nil, nil
    calls("npc sell modified")
    -- no chat box open (2026-11-16): the link opens the chat, nothing sold;
    -- on the buy list Shift still asks for a stack, nothing opened
    ;(function()
        local opened, open, util = {}, ChatFrame_OpenChat, ChatFrameUtil
        ChatFrameUtil = nil
        ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
        W.modified = "CHATLINK"
        click(rows, "Star Ruby  x2")
        W.modified = nil
        calls("npc sell link, no chat open")
        print("npc sell link opened", table.concat(opened, ","))
        ChatFrame_OpenChat, ChatFrameUtil = open, util
    end)()
    -- nothing to sell
    W.bag = { [3] = bag[3] }
    fire("BAG_UPDATE_DELAYED")
    page("npc sell empty")
    W.bag = bag
    fire("BAG_UPDATE_DELAYED")
    -- the buyback tab
    click(rows, "Buyback")
    rows = page("npc buyback")
    harnessBeside("npc buyback tips", MedalUINPC)
    click(rows, "Linen Cloth  x20")
    calls("npc buyback")
    -- Shift-click: the link, not bought back (the chat opened with it)
    ;(function()
        local opened, open, util, getLink = {}, ChatFrame_OpenChat, ChatFrameUtil, GetBuybackItemLink
        ChatFrameUtil = nil
        ChatFrame_OpenChat = function(l) table.insert(opened, tostring(l)) end
        GetBuybackItemLink = function(i) return "buyback:" .. i end
        W.modified = "CHATLINK"
        click(rows, "Linen Cloth  x20")
        W.modified = nil
        calls("npc buyback link")
        print("npc buyback link opened", table.concat(opened, ","))
        ChatFrame_OpenChat, ChatFrameUtil, GetBuybackItemLink = open, util, getLink
    end)()
    -- locked items (inventory/locks.lua): on neither Sell nor Sell junk, and
    -- the game's own junk sale, which would take them, not used
    ns.locks.Toggle(705)
    ns.locks.Toggle(701)
    click(rows, "Sell")
    page("npc sell locked")
    foot("npc sell locked")
    print("npc sell locked junk tip", tipOf("Sell junk"))
    W.calls = {}
    press("npc sell locked", "Sell junk")
    calls("npc sell locked junk")
    ns.locks.Toggle(705)
    ns.locks.Toggle(701)
    fire("MERCHANT_SHOW")
    click(page("npc unlocked"), "Buyback")
    -- the character window over the chat: the box hides under it
    local character = ns.character and ns.character.window
    if character then
        character:Show()
        state("npc under character")
        character:Hide()
        state("npc after character")
    end
    -- the close cross goes through the game
    for _, c in ipairs(box.all_) do
        for _, b in ipairs(c.all_ or {}) do
            if b.kind == "Button" and b.scripts.OnClick and not b.data and c.points.TOPLEFT then
                b.scripts.OnClick(b, "LeftButton")
            end
        end
    end
    fire("MERCHANT_CLOSED")
    state("npc merchant closed")
    calls("npc merchant closed")
    local fns = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and k:match("^MerchantFrame_") and merchantFns[k] ~= v then table.insert(fns, k) end
    end
    -- the trainer, from gossip: Blizzard loads its frame, our handler runs
    -- before the game shows it, and gossip is still open then
    print("npc trainer before load", "frame=" .. tostring(ClassTrainerFrame ~= nil))
    GossipFrame:Show()
    fire("GOSSIP_SHOW")
    W.LoadTrainer()
    W.trade = "Mage Trainer"
    local trainerBefore = keys(ClassTrainerFrame)
    W.calls = {}
    fire("TRAINER_SHOW")
    W.ShowTrainer()
    print("npc trainer", "parked=" .. tostring(ClassTrainerFrame.parent == ns.veil and "veil"
        or ClassTrainerFrame.parent == ns.hidden and "hidden"), "veil=" .. tostring(ns.veil.alpha) .. "/"
        .. tostring(ns.veil.scale) .. "/" .. tostring(ns.veil.shown))
    -- taken back by another hand: it returns to the veil, not the hidden parent
    ClassTrainerFrame:SetParent(UIParent)
    print("npc trainer reparked", ClassTrainerFrame.parent == ns.veil and "veil"
        or ClassTrainerFrame.parent == ns.hidden and "hidden" or "other",
        "visible=" .. tostring(ClassTrainerFrame:IsVisible()))
    state("npc trainer")
    calls("npc trainer show")
    rows = page("npc trainer")
    shop("npc trainer")
    -- (2026-12-14, the user's) what it says gone; the search and Sort under the
    -- tabs: the rows kept to the words typed, a fold with none left out;
    -- the Sort's order; the words gone when it is next opened
    do
        local sb = ns.npc.bar.search
        local function typed(text)
            sb:SetText(text)
            local f = sb.GetScript and sb:GetScript("OnTextChanged")
            if f then f(sb, true) end
        end
        print("npc trainer search", "say=" .. tostring(ns.npc.bar.say.shown), "box=" .. tostring(sb.shown),
            "cog=" .. tostring(ns.npc.bar.sort.shown) .. " changed=" .. tostring(ns.npc.bar.sort.changed))
        typed("fire")
        page("npc trainer search fire")
        typed("zzz")
        page("npc trainer search none")
        typed("")
        ns.npc.bar.find.Sort("name")
        ns.npc.Refresh()
        page("npc trainer sorted by name")
        print("npc trainer sort key", "changed=" .. tostring(ns.npc.bar.sort.changed), "kept=" .. tostring(ns.db.trainerSort))
        -- its dialog outside the box, at its right, level with the key
        ns.npc.bar.sort.scripts.OnClick(ns.npc.bar.sort)
        local pop = ns.npc.bar.sortPop and ns.npc.bar.sortPop[ns.npc.bar.find.sorts]
        local pf = pop and pop.frame
        local p1 = pf and pf.points and pf.points.LEFT
        local bx, kx = ns.npc.box:GetRight(), ns.npc.bar.sort:GetRight()
        print("npc trainer sort dialog", "open=" .. tostring(pop and pop.IsOpen()),
            "at=" .. (p1 and ("LEFT>" .. tostring(p1[1] == ns.npc.bar.sort and "sort key" or p1[1]) .. "." .. tostring(p1[2])
                .. string.format(" y=%.0f", p1[4] or 0)) or "-"),
            string.format("past the box by %.0f", (kx or 0) + ((p1 and p1[3]) or 0) - (bx or 0)))
        print("npc trainer sort dialog filters", (function()
            local o = {}
            for _, k in ipairs(pop and pop.toggles or {}) do o[#o + 1] = tostring(k.key) end
            return table.concat(o, ",")
        end)())
        -- each filter on by itself, then the order turned round
        if pop then
            local levelWas = GetTrainerServiceLevelReq
            for _, k in ipairs(pop.toggles) do
                -- (the level filter: every skill above yours but the first)
                if k.key == "trainerLevel" then
                    GetTrainerServiceLevelReq = function(i) return i == 1 and 1 or 99 end
                end
                k.scripts.OnClick(k, "LeftButton")
                page("npc trainer filter " .. tostring(k.key))
                k.scripts.OnClick(k, "LeftButton")
                GetTrainerServiceLevelReq = levelWas
            end
        end
        if pop then pop.Close() end
        ns.npc.bar.find.Sort("trainer")
        typed("fire")
        fire("TRAINER_SHOW")
        print("npc trainer reopened", "words=" .. tostring(sb:GetText()))
        rows = page("npc trainer reopened")
    end
    -- nothing listed: no heading over no prices
    local services = W.services
    W.services = {}
    ns.npc.Update("trainer")
    shop("npc trainer empty")
    W.services = services
    -- a trade the game keeps secret is not written (only where the client
    -- has secrets: the Classic world has none)
    if issecretvalue then
        W.trade = secret()
        ns.npc.Update("trainer")
        state("npc trainer secret trade")
    end
    W.trade = "Mage Trainer"
    ns.npc.Update("trainer")
    foot("npc trainer")
    stack("npc trainer")
    -- gossip closes after; the trainer stays
    GossipFrame:Hide()
    fire("GOSSIP_CLOSED")
    state("npc trainer gossip gone")
    -- the tabs, one at a time: each given to the game with the others off,
    -- and kept; on each, a pick: the one not yet, the known one
    local function pick(label)
        click(rows, label)
        stack("npc trainer pick " .. label)
        foot("npc trainer pick " .. label)
        print("npc trainer pick " .. label .. " tip", tipOf("Train"))
        rows = page("npc trainer pick " .. label)
    end
    click(rows, "Unavailable")
    calls("npc trainer unavailable")
    rows = page("npc trainer unavailable")
    print("npc trainer kept", tostring(ns.db.trainerFilter))
    pick("Fire Ward")
    click(rows, "Known")
    calls("npc trainer known")
    rows = page("npc trainer known")
    print("npc trainer kept", tostring(ns.db.trainerFilter))
    pick("Frostbolt (Rank 1)")
    -- back on Available: the one beyond your money
    click(rows, "Available")
    rows = page("npc trainer available")
    pick("Pyroblast (Rank 1)")
    -- Fireball: Train learns it by its index in the list as shown
    click(rows, "Fireball (Rank 2)")
    W.calls = {}
    press("npc trainer train", "Train")
    calls("npc trainer train")
    fire("TRAINER_UPDATE")
    rows = page("npc trainer trained")
    -- the pick follows its name when the list moves under it: a skill
    -- the game adds above it
    click(rows, "Pyroblast (Rank 1)")
    table.insert(W.services, 2, { name = "Flamestrike", rank = "Rank 1", category = "available", cost = 300 })
    fire("TRAINER_UPDATE")
    rows = page("npc trainer list moved")
    -- the folds: a skill line each in the game's order, those with none
    -- last (Other); the one picked stays docked under the list, the list's
    -- foot raised over it
    local function docked(tag)
        local sb = scrollOf.points.BOTTOMRIGHT
        print(tag .. " dock", "shown=" .. tostring(ns.npc.dock.shown), "h=" .. tostring(ns.npc.dock.h),
            "scrollFoot=" .. tostring(sb and sb[4]), "box=" .. tostring(box.h))
    end
    docked("npc trainer")
    stack("npc trainer folds")
    click(rows, "Fire (1)")
    rows = page("npc trainer Fire folded")
    stack("npc trainer Fire folded")
    foot("npc trainer Fire folded")
    click(rows, "Frost (1)", "RightButton")
    rows = page("npc trainer Frost right-clicked")
    click(rows, "Frost (1)")
    rows = page("npc trainer Frost folded too")
    click(rows, "Fire (1)")
    rows = page("npc trainer Fire unfolded")
    -- kept while the trainer is shown again
    fire("TRAINER_SHOW")
    rows = page("npc trainer folds kept")
    click(rows, "Frost (1)")
    -- the game gives no skill line: flat, as before
    local lines = {}
    for i, v in ipairs(W.services) do lines[i], v.line = v.line, nil end
    ns.npc.Update("trainer")
    rows = page("npc trainer no lines")
    for i, v in ipairs(W.services) do v.line = lines[i] end
    ns.npc.Update("trainer")
    -- nothing picked: no dock, the list down to the foot
    local picks = W.services
    W.services = {}
    ns.npc.Update("trainer")
    docked("npc trainer none")
    W.services = picks
    ns.npc.Update("trainer")
    docked("npc trainer back")
    -- Escape: the game hides its frame, the box follows
    harnessBeside("npc trainer tips", MedalUINPC)
    ClassTrainerFrame:Hide()
    state("npc trainer escaped")
    fire("TRAINER_CLOSED")
    -- a second visit starts on the first you can learn (Flamestrike), not
    -- the last pick (Pyroblast);
    -- a filter kept from when the tabs were toggles reads as Available
    ns.db.trainerFilter = { used = true, unavailable = true }
    fire("TRAINER_SHOW")
    W.ShowTrainer()
    page("npc trainer again")
    CloseTrainer()
    fire("TRAINER_CLOSED")
    state("npc trainer closed")
    print("npc trainer untouched", tostring(keys(ClassTrainerFrame) == trainerBefore))
    -- (2026-11-21) a hunter's Beast Training, the pet trainer: Blizzard
    -- keeps it (its Train is for Blizzard's own button alone); its frame
    -- given back while it is open, the box not over it; parked again after
    ;(function()
        Enum = Enum or {}
        local T, kinds = C_Trainer, Enum.TrainerType
        local kind = 1
        Enum.TrainerType = { Class = 1, Pet = 2 }
        C_Trainer = { GetTrainerType = function() return kind end }
        local function where(tag)
            local parent = ClassTrainerFrame.parent
            print("npc pet trainer " .. tag, "parent=" .. (parent == ns.veil and "veil" or parent == UIParent
                and "UIParent" or parent == ns.hidden and "hidden" or "other"),
                "visible=" .. tostring(ClassTrainerFrame:IsVisible()), "front=" .. tostring(ns.npc.Front()))
            state("npc pet trainer " .. tag)
        end
        kind = 2
        W.calls = {}
        fire("TRAINER_SHOW")
        W.ShowTrainer()
        where("open")
        calls("npc pet trainer open")
        -- Blizzard's own panel code moving it: left where it puts it
        ClassTrainerFrame:SetParent(UIParent)
        where("reparented by Blizzard")
        CloseTrainer()
        fire("TRAINER_CLOSED")
        where("closed")
        -- parked again: taken back by another hand, it returns to the veil
        ClassTrainerFrame:SetParent(UIParent)
        where("closed, reparented")
        -- taken in combat, then the pet trainer opened before it ends:
        -- the move back, waiting for combat, finds it given back and leaves it
        inCombat = true
        ClassTrainerFrame:SetParent(UIParent)
        kind = 2
        fire("TRAINER_SHOW")
        W.ShowTrainer()
        inCombat = false
        for _, h in ipairs(events.PLAYER_REGEN_ENABLED or {}) do h.scripts.OnEvent(h, "PLAYER_REGEN_ENABLED") end
        where("given back in combat")
        CloseTrainer()
        fire("TRAINER_CLOSED")
        -- a class trainer after it: ours again
        kind = 1
        fire("TRAINER_SHOW")
        W.ShowTrainer()
        where("class trainer after")
        CloseTrainer()
        fire("TRAINER_CLOSED")
        -- a client with no trainer kinds (retail): every trainer ours
        C_Trainer = nil
        fire("TRAINER_SHOW")
        W.ShowTrainer()
        where("no C_Trainer")
        CloseTrainer()
        fire("TRAINER_CLOSED")
        C_Trainer, Enum.TrainerType = T, kinds
    end)()
    -- the flight map: Blizzard's TaxiFrame parked, ours in the box's place
    local fl = _G.MedalUIFlight
    print("npc flight", "parked=" .. tostring(TaxiFrame.parent == ns.hidden), "frame=" .. tostring(fl ~= nil),
        "covered=" .. tostring(fl and fl.scripts.OnShow ~= nil))
    local taxiBefore = keys(TaxiFrame)
    local fstrip, fmap, flist = fl.all_[1], fl.all_[2], fl.all_[3]
    local fart, ftitle
    for _, t in ipairs(fmap.all_) do if t.kind == "Texture" and t.layer == "ARTWORK" then fart = t end end
    for _, t in ipairs(fstrip.all_) do if t.kind == "FontString" then ftitle = t end end
    -- the list's ground: as dark as a window's body
    for _, t in ipairs(flist.all_) do
        if t.kind == "Texture" and t.layer == "BACKGROUND" then print("npc flight list ink", "alpha=" .. t.color[4]) end
    end
    local function fstate(tag)
        local p = fl.points.BOTTOMLEFT
        print(tag, "flight=" .. tostring(fl.shown), "box=" .. tostring(box.shown), "h=" .. tostring(fl.h),
            "anchor=" .. (p and string.format("%s:%s %d,%d", p[1] == ns.chat.box and "chat" or "?", p[2], p[3], p[4])
                or "-"),
            "tracker=" .. tostring(tracker and tracker.shown), "title=" .. tostring(ftitle.text),
            "strip=" .. fstrip.h, "map=" .. fmap.w .. "x" .. fmap.h, "art=" .. fart.w .. "x" .. fart.h .. ":"
                .. tostring(fart.texture), "list=" .. tostring(flist.shown) .. "/" .. flist.h)
    end
    local function fnodes(tag)
        local out = {}
        for _, n in ipairs(fmap.all_) do
            if n.kind == "Button" and n.icon then
                local c = n.points.CENTER
                table.insert(out, string.format("%s@%d,%d:%s%s%s", n.shown and "on" or "off", c and c[3] or -1,
                    c and c[4] or -1, tostring(n.icon.texture):match("Icon%-(%a+)$") or "?",
                    n.glow.alpha == 1 and "+glow" or "", n.lit.shown and "+lit" or ""))
            end
        end
        print(tag .. " nodes", table.concat(out, " "))
    end
    local function froutes(tag)
        local out = {}
        for _, l in ipairs(fmap.all_) do
            if l.kind == "Line" and l.shown then
                table.insert(out, string.format("%.1f,%.1f>%.1f,%.1f", l.from[3], l.from[4], l.to[3], l.to[4]))
            end
        end
        print(tag .. " routes", #out > 0 and table.concat(out, " ") or "none")
    end
    local function frows(tag)
        local child
        for _, c in ipairs(flist.all_) do if c.kind == "ScrollFrame" then child = c.scrollChild end end
        local out, list = {}, {}
        for _, r in ipairs(child.all_) do
            if r.shown and r.data then
                local c = r.label.textColor
                table.insert(list, { y = -r.points.TOPLEFT[4], s = r.label.text .. " [" .. tostring(r.value.text) .. "]"
                    .. (c and string.format(" c=%.2f,%.2f,%.2f", c[1], c[2], c[3]) or ""), r = r })
            end
        end
        table.sort(list, function(x, y) return x.y < y.y end)
        for _, r in ipairs(list) do table.insert(out, r.s) end
        print(tag .. " rows", table.concat(out, " | "))
        return list
    end
    local function frow(list, label)
        for _, r in ipairs(list) do if r.r.label.text == label then return r.r end end
    end
    local function fnode(i)
        local k = 0
        for _, n in ipairs(fmap.all_) do
            if n.kind == "Button" and n.icon then
                k = k + 1
                if k == i then return n end
            end
        end
    end
    -- from gossip: the game shows its map while gossip is still open
    W.money = 10000
    GossipFrame:Show()
    fire("GOSSIP_SHOW")
    W.calls = {}
    fire("TAXIMAP_OPENED")
    TaxiFrame:Show()
    fstate("npc flight")
    calls("npc flight show")
    GossipFrame:Hide()
    fire("GOSSIP_CLOSED")
    fstate("npc flight gossip gone")
    bound("npc flight")
    fnodes("npc flight")
    froutes("npc flight")
    local frs = frows("npc flight")
    -- hovering: the two-leg flight through Darkshire, then out of reach, then a row
    W.tip = {}
    fnode(3).scripts.OnEnter(fnode(3))
    fnodes("npc flight hover sentinel")
    froutes("npc flight hover sentinel")
    print("npc flight hover sentinel tip", table.concat(W.tip, " / "))
    fnode(3).scripts.OnLeave(fnode(3))
    fnodes("npc flight left")
    froutes("npc flight left")
    fnode(5).scripts.OnEnter(fnode(5))
    fnodes("npc flight hover aerie")
    froutes("npc flight hover aerie")
    fnode(5).scripts.OnLeave(fnode(5))
    W.tip = {}
    local menethil = frow(frs, "Menethil Harbor")
    menethil.scripts.OnEnter(menethil)
    fnodes("npc flight hover row")
    froutes("npc flight hover row")
    print("npc flight hover row tip", table.concat(W.tip, " / "))
    menethil.scripts.OnLeave(menethil)
    -- a price the game works out only later (after the list): hovering its row shows it
    W.nodes[2].cost = 6200
    menethil.scripts.OnEnter(menethil)
    print("npc flight late price", "row=" .. tostring(menethil.value.text), "tip=" .. table.concat(W.tip, " / "))
    menethil.scripts.OnLeave(menethil)
    W.nodes[2].cost = 5000
    -- flying: a row, a node; never from here or out of reach
    W.calls = {}
    local algaz = frow(frs, "Algaz Station")
    algaz.scripts.OnClick(algaz, "LeftButton")
    fnode(3).scripts.OnClick(fnode(3), "LeftButton")
    fnode(5).scripts.OnClick(fnode(5), "LeftButton")
    local here = frow(frs, "Ironforge")
    here.scripts.OnClick(here, "LeftButton")
    calls("npc flight fly")
    -- richer: Sentinel Hill no longer red
    W.money = 20000
    fire("PLAYER_MONEY")
    frows("npc flight richer")
    harnessBeside("npc flight tips", MedalUIFlight)
    -- Escape: the game hides its frame; ours follows and tells the game
    W.calls = {}
    TaxiFrame:Hide()
    fstate("npc flight escaped")
    calls("npc flight escaped")
    fire("TAXIMAP_CLOSED")
    -- no route from here: the game's words, and closed
    W.nodes[2].kind, W.nodes[3].kind, W.nodes[4].kind, W.nodes[6].kind = "UNREACHABLE", "UNREACHABLE", "NONE", "NONE"
    W.calls = {}
    TaxiFrame:Show()
    fstate("npc flight no paths")
    calls("npc flight no paths")
    print("npc flight untouched", tostring(keys(TaxiFrame) == taxiBefore))
    MerchantFrame.shown = false

    -- (a function of its own: the main chunk is at its locals' limit)
    ;(function()
    -- a quest item got: the box opens on it (npc/questitem.lua). The bags'
    -- quest info by slot; what was carried at login, or in the quiet after
    -- entering the world, does not ask
    TaxiFrame:Hide()
    fire("TAXIMAP_CLOSED")
    local held = { [6] = { id = 900, quest = 50 } }
    local wasID, wasQuest = C_Container.GetContainerItemID, C_Container.GetContainerItemQuestInfo
    C_Container.GetContainerItemID = function(bag, slot) return bag == 0 and held[slot] and held[slot].id or nil end
    C_Container.GetContainerItemQuestInfo = function(bag, slot)
        local it = bag == 0 and held[slot]
        return { isQuestItem = it and true or false, questID = it and it.quest, isActive = it and it.active or false }
    end
    C_Item.GetItemNameByID = function(id) return "Letter " .. id end
    C_Item.GetItemIconByID = function(id) return 1000 + id end
    local use = MedalUIQuestItemUse
    local function qi(tag)
        state("npc questitem " .. tag)
        local rows = {}
        -- (seen: a hidden tab bar keeps its tabs flagged shown)
        for _, r in ipairs(page("npc questitem " .. tag)) do if r.c:IsVisible() then rows[#rows + 1] = r.s end end
        local over = use and use.points.BOTTOMLEFT
        local face = ns.npc.Primary()
        local more = "-"
        for _, b in ipairs(ns.npc.pages.questItem.Blocks()) do
            if b[1] == "text" and not b.pin then more = b[2] end
        end
        print("npc questitem " .. tag, "holder=" .. tostring(MedalUIQuestItem.shown),
            "front=" .. tostring(ns.npc.Front()), "says=" .. tostring(ns.npc.bar.say:IsVisible()
                and ns.npc.bar.say.text), "page=" .. table.concat(rows, " | "),
            "use=" .. tostring(use and use.attrs.type) .. "/" .. tostring(use and use.attrs.item),
            "layer=" .. tostring(MedalUIQuestItemLayer.shown) .. "/" .. tostring(MedalUIQuestItemLayer.stateDrivers
                and MedalUIQuestItemLayer.stateDrivers.visibility),
            "over=" .. (over and string.format("%d,%d %dx%d", over[3], over[4], use.w or 0, use.h or 0) or "-"),
            "fits=" .. tostring(face and use:GetLeft() and math.abs(use:GetLeft() - face:GetLeft()) < 0.5
                and math.abs(use:GetTop() - face:GetTop()) < 0.5 and math.abs(use:GetRight() - face:GetRight()) < 0.5
                or false), "more=" .. tostring(more))
        foot("npc questitem " .. tag)
        bound("npc questitem " .. tag)
    end
    fire("BAG_UPDATE_DELAYED")
    qi("carried in the quiet")
    now = now + 10
    held[6].quest = nil
    held[5] = { id = 901, quest = 51 }
    fire("BAG_UPDATE_DELAYED")
    qi("got one")
    -- (2026-11-22) the item: Shift links it, Ctrl tries it on
    do
        local t
        for _, r in ipairs(page("npc questitem item")) do if r.c.data and r.c.data.link then t = r.c end end
        local was = C_Container.GetContainerItemLink
        C_Container.GetContainerItemLink = function(bag, slot) return "[bag " .. bag .. " " .. slot .. "]" end
        if t then
            harnessItemClicks("npc questitem", function(b) t.scripts.OnClick(t, b) end)
        else
            print("item clicks npc questitem", "no tile")
        end
        C_Container.GetContainerItemLink = was
    end
    harnessBeside("npc questitem tips", box)
    -- a second while the first waits; Later shows it
    held[4] = { id = 902, quest = 52 }
    fire("BAG_UPDATE_DELAYED")
    qi("a second")
    press("npc questitem", "Later")
    qi("later")
    -- in combat: the button waits, Space is the bars' again
    inCombat, harnessHolds.combat = true, true
    fire("PLAYER_REGEN_DISABLED")
    stateTick()
    qi("in combat")
    inCombat, harnessHolds.combat = false, nil
    fire("PLAYER_REGEN_ENABLED")
    stateTick()
    qi("after combat")
    -- used: the secure click's PostClick; the game answers with the quest page
    use.scripts.PostClick(use, "LeftButton")
    qi("used")
    -- one taken already, one done, one gone before it was read: none ask
    held[3] = { id = 903, quest = 53, active = true }
    local wasDone = C_QuestLog.IsQuestFlaggedCompleted
    C_QuestLog.IsQuestFlaggedCompleted = function(q) return q == 54 end
    held[2] = { id = 904, quest = 54 }
    fire("BAG_UPDATE_DELAYED")
    qi("taken or done")
    held[1] = { id = 905, quest = 55 }
    fire("BAG_UPDATE_DELAYED")
    held[1] = nil
    fire("BAG_UPDATE_DELAYED")
    qi("gone")
    -- Escape puts it away; the option off asks nothing
    held[1] = { id = 906, quest = 56 }
    fire("BAG_UPDATE_DELAYED")
    MedalUIQuestItem:Hide()
    qi("escaped")
    ns.SetOption("npcQuestItems", false)
    held[7] = { id = 907, quest = 57 }
    fire("BAG_UPDATE_DELAYED")
    qi("option off")
    ns.SetOption("npcQuestItems", true)
    C_QuestLog.IsQuestFlaggedCompleted = wasDone
    C_Container.GetContainerItemID, C_Container.GetContainerItemQuestInfo = wasID, wasQuest
    end)()
    print("npc merchant untouched", tostring(keys(MerchantFrame) == merchantBefore),
        "fns=" .. (#fns > 0 and table.concat(fns, ",") or "none"))
    -- a cover shown and gone in combat: the tracker (protected, its items'
    -- buttons) waits for the end, nothing blocked
    ;(function()
    local lock, prot, set = InCombatLockdown, tracker.IsProtected, tracker.SetShown
    local calls = 0
    InCombatLockdown = function() return true end
    tracker.IsProtected = function() return true end
    tracker.SetShown = function(self, on)
        calls = calls + 1
        return set(self, on)
    end
    local was = tracker.shown
    box:Show()
    if box.scripts.OnShow then box.scripts.OnShow(box) end
    box:Hide()
    if box.scripts.OnHide then box.scripts.OnHide(box) end
    box:Show()
    if box.scripts.OnShow then box.scripts.OnShow(box) end
    print("npc cover in combat", "tracker=" .. tostring(was) .. ">" .. tostring(tracker.shown), "calls=" .. calls)
    InCombatLockdown = lock
    fire("PLAYER_REGEN_ENABLED")
    print("npc cover after combat", "tracker=" .. tostring(tracker.shown), "calls=" .. calls)
    box:Hide()
    if box.scripts.OnHide then box.scripts.OnHide(box) end
    print("npc cover gone", "tracker=" .. tostring(tracker.shown), "calls=" .. calls)
    tracker.IsProtected, tracker.SetShown = prot, set
    end)()
end
return true
