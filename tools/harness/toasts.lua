-- tools/harness/toasts.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local Region, modsDown, ns = H.Region, H.modsDown, H.ns
function ToastPass()
    local T = ns.toasts
    function Region:GetObjectType() return self.kind end
    function Region:GetTextColor() local c = self.textColor or { 1, 1, 1 } return c[1], c[2], c[3] end
    local function F(parent, key, text, color)
        local fs = parent:CreateFontString()
        fs:SetText(text)
        if color then fs:SetTextColor(unpack(color)) end
        if key then parent[key] = fs end
        return fs
    end
    local function X(parent, key, file)
        local t = parent:CreateTexture(nil, "ARTWORK")
        t:SetTexture(file)
        if key then parent[key] = t end
        return t
    end
    local YELLOW = { 1, 0.82, 0 }
    local kinds = {}
    -- an item won: the icon on its lootItem; a background, glows, a roll's icon
    kinds.loot = function(f)
        f:SetSize(276, 96)
        X(f, "Background", "bg")
        X(f, "glow", "glow")
        X(f, "shine", "shine")
        X(f, "RollTypeIcon", "dice")
        F(f, "Label", "You Won", YELLOW)
        F(f, "ItemName", "Gutgore Ripper", { 0.64, 0.21, 0.93 })
        F(f, "RollValue", "97")
        f.lootItem = CreateFrame("Frame", nil, f)
        X(f.lootItem, "Icon", "icon-ripper")
        X(f.lootItem, "IconBorder", "border")
    end
    kinds.money = function(f)
        f:SetSize(276, 76)
        X(f, "Background", "bg")
        X(f, "Icon", "coins")
        X(f, "IconBorder", "border")
        F(f, "Label", "You Received", YELLOW)
        F(f, "Amount", "12g 34s 56c")
    end
    kinds.recipe = function(f)
        f:SetSize(276, 96)
        X(f, nil, "bg")
        X(f, "Icon", "icon-potion")
        -- (2026-12-07, in game) its icon round, by a mask texture, and as
        -- the game's set-up rounds it each time it shows (SetMask)
        f.Icon.maskBlocks = true
        f.Icon:AddMaskTexture(f:CreateMaskTexture())
        f.Icon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
        F(f, "Title", "Recipe Learned", YELLOW)
        F(f, "Name", "Elixir of the Mongoose", YELLOW)
    end
    -- an achievement: its icon in a frame (Bling, Overlay), the shield
    -- with its points, the guild's banner and border, the guild's name
    local function achievement(points, guild)
        return function(f)
            f:SetSize(300, 88)
            X(f, "Background", "bg")
            X(f, "GuildBanner", "banner")
            X(f, "GuildBorder", "gborder")
            f.Icon = CreateFrame("Frame", nil, f)
            X(f.Icon, "Bling", "bling")
            X(f.Icon, "Texture", "icon-ach")
            X(f.Icon, "Overlay", "overlay")
            f.Shield = CreateFrame("Frame", nil, f)
            X(f.Shield, "Icon", "shield")
            F(f.Shield, "Points", points)
            F(f, "Unlocked", guild and "Guild Achievement" or "Achievement Earned")
            F(f, "Name", guild and "Guild Level 10" or "Explore Kalimdor")
            F(f, "GuildName", guild and "The Order" or "")
            f.GuildBanner:SetShown(guild)
            f.GuildBorder:SetShown(guild)
            f.Shield.Points:SetShown(points ~= "")
        end
    end
    kinds.achievement = achievement("25", false)
    kinds.feat = achievement("", false)
    kinds.guild = achievement("10", true)
    -- a scenario: no icon, its label unnamed, a reward button keeping its art
    kinds.scenario = function(f)
        f:SetSize(310, 80)
        X(f, nil, "bg")
        X(f, "BonusStar", "star")
        F(f, nil, "Scenario Completed")
        F(f, "dungeonName", "The Battle for Theramore")
        f.RewardFrames = { CreateFrame("Button", nil, f) }
        X(f.RewardFrames[1], "texture", "reward")
    end
    local order = { "loot", "money", "recipe", "achievement", "feat", "guild", "scenario" }
    -- the container: AddAlertFrame shows a toast set up; SetPoint, UpdateAnchors
    local shown = {}
    AlertFrame = CreateFrame("Frame", "AlertFrame", UIParent)
    AlertFrame:SetSize(10, 10)
    AlertFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 128)
    function AlertFrame:UpdateAnchors()
        local rel = self
        for _, f in ipairs(shown) do
            f:SetPoint("BOTTOM", rel, "TOP", 0, 10)
            rel = f
        end
    end
    function AlertFrame:AddAlertFrame(f)
        self:UpdateAnchors()
        f:Show()
    end
    local function Toast(kind)
        local f = CreateFrame("Frame", nil, UIParent)
        kinds[kind](f)
        table.insert(shown, f)
        AlertFrame:AddAlertFrame(f)
        return f
    end
    T.Hook()
    local function file(t) return t and tostring(t.texture) or "-" end
    local function where(r)
        local q = resolve(r)
        return q and string.format("%.0f,%.0f %.0fx%.0f", q[1], q[2], q[3] - q[1], q[4] - q[2]) or "?"
    end
    local function name(r) return r.kind == "FontString" and ("'" .. tostring(r.text) .. "'") or file(r) end
    local made = {}
    for _, kind in ipairs(order) do
        local f = Toast(kind)
        made[kind] = f
        local d = T.deco[f]
        -- (2026-12-07, in game) a round icon's mask off, its edges trimmed
        if kind == "recipe" then
            local function icon(tag)
                print("toast recipe icon " .. tag, "masks=" .. f.Icon:GetNumMaskTextures(),
                    "rounded=" .. tostring(f.Icon.setMask), "coords=" .. table.concat(f.Icon.coords or {}, ","))
            end
            icon("first")
            -- pooled, shown again: the game rounds it again; the error
            -- in the hook is the game's handler's (here: raised)
            f.Icon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
            f.Icon.coords = nil
            local ok, err = pcall(AlertFrame.AddAlertFrame, AlertFrame, f)
            icon("again" .. (ok and "" or (" ERROR " .. tostring(err))))
        end
        local parked = {}
        local function scan(fr)
            for _, r in ipairs({ fr:GetRegions() }) do
                if r.parent == d.park then parked[#parked + 1] = name(r) end
            end
        end
        scan(f)
        for _, k in ipairs({ "lootItem", "Icon", "Shield" }) do
            if type(f[k]) == "table" and f[k].kind == "Frame" then scan(f[k]) end
        end
        local function words(fs)
            if not fs then return "-" end
            local c = fs.textColor or {}
            return string.format("'%s' %s %.2f,%.2f,%.2f a=%s", tostring(fs.text),
                fs.parent == d.over and "over" or "not over", c[1] or -1, c[2] or -1, c[3] or -1, tostring(fs.alpha or 1))
        end
        local extra = {}
        for _, fs in ipairs(d.extras) do extra[#extra + 1] = "'" .. tostring(fs.text) .. "' a=" .. tostring(fs.alpha) end
        print("toast " .. kind, "icon=" .. (d.icon and (file(d.icon) .. (d.icon.parent == d.over and " over" or " not over")
                .. (d.icon.shown and "" or " hidden") .. " " .. where(d.icon)) or "-") .. " glyph=" .. tostring(d.glyph.shown),
            "plate=" .. where(d.plate) .. " slot=" .. where(d.slot) .. " socket=" .. file(d.socket),
            "band=" .. where(d.band.mid) .. " step=" .. where(d.band.step) .. " well=" .. where(d.well.ink))
        print("toast " .. kind .. " words", "label=" .. words(d.label), "name=" .. words(d.name),
            "key=" .. tostring(d.key[1].alpha) .. " pts='" .. tostring(d.pts.text) .. "' " .. tostring(d.pts.shown)
                .. " star=" .. tostring(d.star.shown) .. " guild=" .. tostring(d.guild.shown),
            "extras " .. table.concat(extra, " "), "parked " .. table.concat(parked, ","),
            "reward=" .. (f.RewardFrames and file(f.RewardFrames[1].texture) .. (f.RewardFrames[1].texture.parent
                == f.RewardFrames[1] and " kept" or " moved") or "-"))
    end
    -- the same toast shown again (its pool's): dressed once
    local d1 = T.deco[made.loot]
    AlertFrame:AddAlertFrame(made.loot)
    print("toast again", "same=" .. tostring(T.deco[made.loot] == d1))
    -- the place: as Blizzard's, then moved above the middle (down), then back
    local function place(tag)
        local p = { AlertFrame:GetPoint(1) }
        local a = { made.money:GetPoint(1) }
        print("toast place " .. tag, "holder=" .. where(ns.toastHolder), "down=" .. tostring(T.Down()),
            "alert=" .. tostring(p[1]) .. ">" .. tostring(p[3]), "money=" .. tostring(a[1]) .. ">" .. tostring(a[3])
                .. " " .. tostring(a[5]), "scale=" .. tostring(made.money.scale))
    end
    place("default")
    ns.SetOption("toastsY", 700)
    place("high")
    ns.SetOption("toastsScale", 1.2)
    place("high scaled")
    -- Blizzard re-anchors its container: kept on the holder
    AlertFrame:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 128)
    place("re-anchored")
    ns.SetOption("toastsY", 0)
    ns.SetOption("toastsScale", 1)
    place("back")
    -- (2026-12-13, the user's) Alt + drag on a toast moves them, kept as the
    -- mover keeps it; a press without Alt, or a right press, moves nothing;
    -- the toast takes no click for the press, and the mouse back after
    do
        local cx, cy = 500, 400
        local gcp = GetCursorPosition
        GetCursorPosition = function() return cx, cy end
        local later = {}
        local hadTimer = C_Timer
        C_Timer = { After = function(_, fn) later[#later + 1] = fn end }
        local f, drv = made.money, T.dragDriver
        local function press(alt, button)
            modsDown.ALT = alt
            harnessButtonsDown.LeftButton = button == "LeftButton"
            f.scripts.OnMouseDown(f, button)
        end
        local function move(dx, dy)
            cx, cy = cx + dx, cy + dy
            if drv.shown then drv.scripts.OnUpdate(drv, 0.02) end
        end
        local function release()
            harnessButtonsDown.LeftButton = nil
            if drv.shown then drv.scripts.OnUpdate(drv, 0.02) end
            modsDown.ALT = nil
        end
        local function at(tag)
            print("toast drag " .. tag, "X=" .. tostring(ns.db.toastsX), "Y=" .. tostring(ns.db.toastsY),
                "holder=" .. where(ns.toastHolder), "mouse=" .. tostring(f:IsMouseEnabled()),
                "dragging=" .. tostring(drv.shown))
        end
        f:EnableMouse(true)
        press(false, "LeftButton"); move(60, 30); release()
        at("no alt")
        press(true, "RightButton"); move(60, 30); release()
        at("alt right")
        press(true, "LeftButton")
        at("alt pressed")
        move(40, 20)
        move(40, 20)
        at("alt dragged")
        release()
        at("let go")
        for _, fn in ipairs(later) do fn() end
        at("next frame")
        ns.SetOption("toastsX", 0)
        ns.SetOption("toastsY", 0)
        GetCursorPosition, C_Timer = gcp, hadTimer
    end

    -- the look off: a toast new to it is left as the game made it
    ns.db.toastSkin = false
    local plain = Toast("recipe")
    print("toast off", "dressed=" .. tostring(T.deco[plain] ~= nil), "scale=" .. tostring(plain.scale))
    ns.db.toastSkin = true
    -- the test button: one of each the client has
    local calls = {}
    local function sys(n)
        return { AddAlert = function(_, ...) calls[#calls + 1] = n .. "(" .. tostring((...)) .. ")" end }
    end
    LootAlertSystem, MoneyWonAlertSystem, NewRecipeLearnedAlertSystem, AchievementAlertSystem =
        sys("loot"), sys("money"), sys("recipe"), sys("achievement")
    local hadAch = GetAchievementInfo
    GetAchievementInfo = function(id) if id ~= 4912 then return id end end
    T.Test()
    print("toast test", table.concat(calls, " "))
    GetAchievementInfo = hadAch
end
return true
