-- tools/harness/predict.lua: run from tools/harness.lua where it stood
-- (luajit tools/harness.lua ...); the core's locals it reads come in H
local H = ...
local events, ns, secret = H.events, H.ns, H.secret
function PredictPass()
    if not CreateUnitHealPredictionCalculator then
        print("predict", "no calculator: no layers", tostring(ns.units.player.health.predict))
        return
    end
    local function fire(e, unit)
        for _, f in ipairs(events[e] or {}) do
            if not (f.unitOf and f.unitOf[e]) or f.unitOf[e] == unit then f.scripts.OnEvent(f, e, unit) end
        end
    end
    local realExists, realMax, realHealth = UnitExists, UnitHealthMax, UnitHealth
    local secrets = false
    local function num(v) if secrets then return setmetatable({ v = v }, getmetatable(secret())) end return v end
    UnitExists = function(u) return u == "focus" or u == "party1" or realExists(u) end
    UnitHealthMax = function() return num(100) end
    local hp = 60
    UnitHealth = function() return num(hp) end
    local cell = CreateFrame("Button", nil, UIParent)
    cell.unit = "party1"
    cell:SetSize(120, 40)
    cell:SetPoint("CENTER")
    ns.GroupCell(cell, 120, 40)
    local focus
    for _, b in ipairs(ns.overheadCells) do if b.unit == "focus" then focus = b end end
    local frames = { { "player", ns.units.player }, { "target", ns.units.target }, { "focus", focus },
        { "cell", cell } }
    local function px(v) return v and (string.format("%.0f", v):gsub("^%-0$", "0")) or "-" end
    local function show(tag)
        moved()
        for _, e in ipairs(frames) do
            local b = e[2]
            local p = b and b.health.predict
            local placed = p and pcall(resolve, b.health) and pcall(resolve, p.glow)
            if not p then
                print("predict " .. tag, e[1], "no layers")
            elseif not placed then
                local o = {}
                for _, k in ipairs({ "mine", "others", "shield", "healAbsorb" }) do
                    table.insert(o, k .. "=" .. ((p.holder.shown and p[k].shown) and tostring(p[k].value) or "off"))
                end
                table.insert(o, "glow=" .. ((p.holder.shown and p.reach.shown) and tostring(p.glow.alpha) or "off"))
                print("predict " .. tag, e[1], "(unplaced)", table.concat(o, " "))
            else
                local hr = resolve(b.health)
                local o = {}
                for _, k in ipairs({ "mine", "others", "shield", "healAbsorb" }) do
                    local l = p[k]
                    local fr = resolve(l:GetStatusBarTexture())
                    local lit = p.holder.shown and l.shown
                    table.insert(o, k .. "=" .. (lit and (tostring(l.value) .. "@" .. px(fr[1] and fr[1] - hr[1])
                        .. "-" .. px(fr[3] and fr[3] - hr[1])) or "off"))
                end
                -- the glow as seen: its alpha, and how much of it the heals'
                -- reach (its clip) lets through
                local gr, rr = resolve(p.glow), resolve(p.reach)
                local seen = 0
                if gr[1] and rr[1] and rr[3] then
                    seen = math.max(0, math.min(gr[3], math.max(rr[1], rr[3])) - math.max(gr[1], math.min(rr[1], rr[3])))
                end
                table.insert(o, "glow=" .. ((p.holder.shown and p.reach.shown) and string.format("%.0f", p.glow.alpha or 1)
                    .. "@" .. px(gr[1] and gr[1] - hr[1]) .. " seen=" .. px(seen) or "off"))
                print("predict " .. tag, e[1], string.format("w=%s rev=%s", px(hr[3] - hr[1]),
                    tostring(b.health.reverse or false)), table.concat(o, " "))
            end
        end
    end
    -- (2026-11-29) the art as drawn: each pattern's file, blend, colour and
    -- coordinates (the tile over the bar's size), the span its clip lets
    -- through, the shield's edge and gradient, the flare's file and turn
    local function art(tag)
        moved()
        local function f2(v) return v and (string.format("%.2f", v):gsub("^%-0%.00$", "0.00")) or "-" end
        for _, e in ipairs(frames) do
            local b = e[2]
            local p = b and b.health.predict
            if p and e[1] ~= "focus" then
                local hr = resolve(b.health)
                local o = {}
                for _, k in ipairs({ "mineMotes", "mineMotes2", "othersMotes", "othersMotes2", "stripes", "hatch" }) do
                    local t = p[k]
                    local clip = ({ mineMotes = p.mineClip, mineMotes2 = p.mineClip, othersMotes = p.othersClip,
                        othersMotes2 = p.othersClip, stripes = p.stripesClip, hatch = p.hatchClip })[k]
                    -- (a sheet in its clip: the clip's sheet holds it)
                    if t:GetParent() ~= clip.sheet then o[#o + 1] = k .. " OUTSIDE ITS CLIP" end
                    local cr = resolve(clip)
                    local c, v = t.coords or {}, t.vertex or {}
                    o[#o + 1] = string.format("%s=%s %s %s,%s,%s,%s rgba=%s,%s,%s,%s a=%s clip=%s@%s-%s %s", k,
                        tostring(t.texture):match("[^\\]+$"), tostring(t.blend), f2(c[1]), f2(c[2]), f2(c[3]),
                        f2(c[4]), f2(v[1]), f2(v[2]), f2(v[3]), f2(v[4]), f2(t.alpha or 1),
                        (p.holder.shown and clip.shown) and "on" or "off",
                        px(cr[1] and cr[1] - hr[1]), px(cr[3] and cr[3] - hr[1]),
                        (t.wrapH == "REPEAT" and t.wrapV == "REPEAT") and "repeat" or "clamp")
                end
                -- the shield's edge, and how much of it its clip lets through
                local er, sr = resolve(p.edge), resolve(p.stripesClip)
                local seen = 0
                if er[1] and sr[1] then seen = math.max(0, math.min(er[3], sr[3]) - math.max(er[1], sr[1])) end
                -- (and clipped by it: one of its parents)
                local inClip, f = false, p.edge:GetParent()
                while f do
                    if f == p.stripesClip then inClip = true end
                    f = f:GetParent()
                end
                o[#o + 1] = "edge@" .. px(er[1] and er[1] - hr[1]) .. "-" .. px(er[3] and er[3] - hr[1])
                    .. " seen=" .. px(seen) .. " inClip=" .. tostring(inClip)
                local g = p.shieldFill.gradient
                local function alpha(c) return c and (c.a or c[4]) end
                o[#o + 1] = "shieldFade=" .. (g and (tostring(g[1]) .. " " .. f2(alpha(g[2])) .. ">" .. f2(alpha(g[3])))
                    or "none")
                local gc = p.glow.coords or {}
                o[#o + 1] = "flare=" .. tostring(p.glow.texture):match("[^\\]+$") .. " " .. tostring(p.glow.blend)
                    .. " u=" .. f2(gc[1]) .. "-" .. f2(gc[2]) .. " lamp=" .. f2(p.lamp.alpha or 1)
                print("predict art " .. tag, e[1], table.concat(o, " | "))
            end
        end
    end
    -- each case heard by its own event alone (the first by the health's too)
    local function heal(h, tag, event)
        for _, u in ipairs({ "player", "target", "focus", "party1" }) do
            local t = {}
            for k, v in pairs(h) do t[k] = (type(v) == "number") and num(v) or v end
            if secrets and h.clamped ~= nil then t.clamped = setmetatable({ v = h.clamped }, getmetatable(secret())) end
            harnessHeal[u] = t
        end
        for _, e in ipairs(frames) do
            if e[2] and e[2] ~= cell then fire(event or "UNIT_HEAL_PREDICTION", e[2].unit) end
        end
        ns.UpdateUnitButton(cell)
        show(tag)
    end
    for _, e in ipairs(frames) do if e[2] and e[2] ~= cell then fire("UNIT_HEALTH", e[2].unit) end end
    heal({}, "nothing coming")
    heal({ clamped = true }, "nothing coming, the client says clamped")
    -- at full health, nothing coming: no glow, whatever the flag says
    hp = 100
    for _, e in ipairs(frames) do if e[2] and e[2] ~= cell then fire("UNIT_HEALTH", e[2].unit) end end
    heal({ clamped = true }, "full health, nothing coming, clamped")
    hp = 60
    for _, e in ipairs(frames) do if e[2] and e[2] ~= cell then fire("UNIT_HEALTH", e[2].unit) end end
    heal({ all = 39, mine = 39, others = 0 }, "a heal 1 short of full")
    heal({ all = 20, mine = 20, others = 0 }, "my heal of 20 (at 60/100)")
    heal({ all = 30, mine = 20, others = 10 }, "mine 20, others 10")
    art("heals")
    -- (2026-11-30, the user's pick B) the motes rise: one second on (one
    -- sheet 10 UI px up, the turned one 5: a 32 px tile), twinkling in turn
    -- over 1.6 s, the flare's lamp with them
    local driver = ns.predictDriver
    print("predict drift", "running=" .. tostring(driver.shown))
    driver.scripts.OnUpdate(driver, 1)
    art("drifted 1 s")
    driver.scripts.OnUpdate(driver, 0.6)
    art("drifted 1.6 s: a whole twinkle")
    driver.scripts.OnUpdate(driver, 0.8)
    art("drifted 2.4 s: the other sheet bright")
    driver.scripts.OnUpdate(driver, 29.6)
    art("drifted 32 s: back where it began")
    heal({ all = 40, mine = 25, others = 15, clamped = true }, "past full: clamped at the missing 40")
    heal({ shield = 25 }, "a shield of 25", "UNIT_ABSORB_AMOUNT_CHANGED")
    art("shield")
    heal({ shield = 100, shieldClamped = true }, "a shield past the most health", "UNIT_ABSORB_AMOUNT_CHANGED")
    heal({ healAbsorb = 15 }, "a heal absorb of 15", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED")
    art("heal absorb")
    heal({ all = 10, mine = 10, others = 0 }, "a max-health modifier", "UNIT_MAX_HEALTH_MODIFIERS_CHANGED")
    cell.stub = { name = "Stub", class = "PRIEST", health = 50, maxHealth = 100, power = 10, maxPower = 100,
        powerType = 0 }
    ns.UpdateUnitButton(cell)
    show("the cell simulated")
    cell.stub = nil
    ns.SetOption("healPrediction", false)
    heal({ all = 20, mine = 20, others = 0, shield = 10 }, "heals unticked")
    art("heals unticked")
    ns.SetOption("absorbPrediction", false)
    show("both unticked")
    art("both unticked")
    driver.scripts.OnUpdate(driver, 0.1)
    print("predict drift", "running, nothing to drift=" .. tostring(driver.shown))
    -- shields unticked alone, then heals too: from drifting straight to
    -- nothing shown, the driver let go
    ns.SetOption("healPrediction", true)
    heal({ all = 20, mine = 20, others = 0, shield = 10, healAbsorb = 5 }, "shields unticked")
    art("shields unticked")
    print("predict drift", "running, heals shown=" .. tostring(driver.shown))
    ns.SetOption("healPrediction", false)
    driver.scripts.OnUpdate(driver, 0.1)
    print("predict drift", "running, from heals to nothing=" .. tostring(driver.shown))
    ns.SetOption("healPrediction", true)
    ns.SetOption("absorbPrediction", true)
    local realDead = UnitIsDeadOrGhost
    UnitIsDeadOrGhost = function(u) return u == "target" end
    heal({ all = 20, mine = 20, others = 0 }, "the target dead")
    UnitIsDeadOrGhost = realDead
    secrets = true
    local used = secretsUsed
    heal({ all = 40, mine = 25, others = 15, clamped = true, shield = 10, healAbsorb = 5 }, "in combat, secret")
    print("predict secrets handed to widgets", secretsUsed - used > 0)
    art("in combat, secret")
    secrets = false
    UnitExists, UnitHealthMax, UnitHealth = realExists, realMax, realHealth
end
return true
