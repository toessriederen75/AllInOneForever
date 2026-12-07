-- AllInOne: damage over time on the nameplates. The part of an enemy's
-- health bar that your own damage-over-time spells will still take away is
-- drawn hatched, ending at the current health. When the hatching reaches the
-- left end of the bar, your DoTs alone will kill the enemy and you can move
-- on to the next one.
--
-- How much a DoT still does is read from its tooltip (damage per tick and
-- tick interval, or total damage over its duration) once per application,
-- then counted down with the time left. The bar is drawn by the game from
-- the health values themselves, so it also works where those are protected.
--
-- Cost: one tooltip read when one of your DoTs is put on or refreshed, and
-- a small update of the shown plates twice a second while you are in combat.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L

if GetLocale() == "deDE" then
    L["DoT damage on nameplates"] = "DoT-Schaden auf Namensplaketten"
    L["Shows on the health bar how much your DoTs will still do."] = "Zeigt im Lebensbalken, wie viel Schaden deine DoTs noch machen."
    L["On every enemy nameplate, the damage your own damage-over-time spells will still do is shown on the health bar: as a grey bar from the left (when it reaches the end of the health, your DoTs alone will kill the enemy – move on to the next one) or hatched at the end of the health. The damage is read from your DoTs and your casts."] =
        "Auf jeder gegnerischen Namensplakette wird im Lebensbalken gezeigt, wie viel Schaden deine eigenen Schaden-über-Zeit-Zauber noch machen: als grauer Balken von links (reicht er bis ans Ende des Lebens, stirbt der Gegner allein an deinen DoTs – du kannst zum nächsten) oder schraffiert am Ende des Lebens. Der Schaden wird aus deinen DoTs und deinen Casts gelesen."
    L["Display"]           = "Darstellung"
    L["Grey from the left"] = "Grau von links"
    L["Hatched at the end of the health"] = "Schraffiert am Ende des Lebens"
    L["Grey"]              = "Grau"
    L["Colour"]            = "Farbe"
    L["White"]             = "Weiss"
    L["Yellow"]            = "Gelb"
    L["Purple"]            = "Violett"
    L["Green"]             = "Grün"
    L["Opacity"]           = "Deckkraft"
    L["Red when the DoTs kill"] = "Rot, wenn die DoTs töten"
end

local COLORS = {
    GREY   = { 0.75, 0.75, 0.75 },
    WHITE  = { 1, 1, 1 },
    YELLOW = { 1, 0.85, 0.2 },
    PURPLE = { 0.75, 0.45, 1 },
    GREEN  = { 0.4, 1, 0.4 },
}
local KILL = { 1, 0.2, 0.2 }

local defaults = { style = "LEFT", tint = "GREY", opacity = 30, killRed = true }

local NAMEPLATE_ADDONS = { "Plater", "Kui_Nameplates", "NeatPlates", "TidyPlates", "TidyPlates_ThreatPlates", "Platynator" }

local M = AIO:NewModule("dotplates", {
    title    = L["DoT damage on nameplates"],
    short    = L["Shows on the health bar how much your DoTs will still do."],
    desc     = L["On every enemy nameplate, the damage your own damage-over-time spells will still do is shown on the health bar: as a grey bar from the left (when it reaches the end of the health, your DoTs alone will kill the enemy – move on to the next one) or hatched at the end of the health. The damage is read from your DoTs and your casts."],
    category = "display",
    default  = true,
    -- Nameplate add-ons replace Blizzard's plates: then this stays off.
    conflicts = NAMEPLATE_ADDONS,
    defaults = defaults,
    options  = {
        { type = "select", key = "style", label = L["Display"], width = 220, values = {
            { value = "LEFT", label = L["Grey from the left"] },
            { value = "HATCH", label = L["Hatched at the end of the health"] } } },
        { type = "select", key = "tint", label = L["Colour"], width = 140, values = {
            { value = "GREY", label = L["Grey"] }, { value = "WHITE", label = L["White"] }, { value = "YELLOW", label = L["Yellow"] },
            { value = "PURPLE", label = L["Purple"] }, { value = "GREEN", label = L["Green"] } } },
        { type = "slider", key = "opacity", label = L["Opacity"], min = 10, max = 100, step = 5,
          format = function(v) return v .. " %" end },
        { type = "toggle", key = "killRed", label = L["Red when the DoTs kill"] },
    },
})

local HATCH = "Interface\\AddOns\\" .. ADDON .. "\\Media\\ui\\hatch.tga"
local IsSecret = _G.issecretvalue or function() return false end
local floor, ceil, min, max, tonumber = math.floor, math.ceil, math.min, math.max, tonumber

local units = {}     -- nameplate unit -> true while its plate is shown
local overlays = {}  -- nameplate unit -> overlay of its plate
local dots = {}      -- nameplate unit -> list of { id, amount, interval, total, duration, expires }
local parsed = {}    -- aura instance id -> { amount, interval } or { total, duration } or false

-- ---------------------------------------------------------------------------
-- Reading a DoT's tooltip
-- ---------------------------------------------------------------------------

-- "1,234" / "1.234" -> 1234 (amounts never have decimals)
local function Amount(s) return tonumber((s:gsub("[^%d]", ""))) end
-- "1,5" / "1.5" -> 1.5
local function Seconds(s) return tonumber((s:gsub(",", "."):gsub("%.$", ""))) end

local PER_TICK = {   -- amount, interval
    { "(%d[%d,%.]*)%s+[%a%s]-damage every ([%d%.,]+) sec", 1, 2 },
    { "alle ([%d%.,]+) Sek[%a]*%.?%s+(%d[%d%.]*)%s*[%a%s]-[Ss]chaden", 2, 1 },
    { "(%d[%d%.]*)%s*[%a%s]-[Ss]chaden alle ([%d%.,]+) Sek", 1, 2 },
}
local OVER = {       -- total, duration
    { "(%d[%d,%.]*)%s+[%a%s]-damage over ([%d%.,]+) sec", 1, 2 },
    { "im Verlauf von ([%d%.,]+) Sek[%a]*%.?%s+(%d[%d%.]*)%s*[%a%s]-[Ss]chaden", 2, 1 },
    { "(%d[%d%.]*)%s*[%a%s]-[Ss]chaden im Verlauf von ([%d%.,]+) Sek", 1, 2 },
    { "(%d[%d%.]*)%s*[%a%s]-[Ss]chaden über ([%d%.,]+) Sek", 1, 2 },
}

local function Match(text, list)
    for _, p in ipairs(list) do
        local a, b = text:match(p[1])
        if a then
            local r = { a, b }
            local n, t = r[p[2]], r[p[3]]
            n, t = Amount(n), Seconds(t)
            if n and t and n > 0 and t > 0 then return n, t end
        end
    end
end

local function ParseText(text)
    if type(text) ~= "string" or IsSecret(text) then return end
    local n, t = Match(text, PER_TICK)
    if n then return { amount = n, interval = t } end
    n, t = Match(text, OVER)
    if n then return { total = n, duration = t } end
end
M.ParseText = ParseText   -- for the tests

-- What the module saw last (kept in the saved variables, for /aio dots).
local function Diag(key, value)
    local d = M.db.diag
    if not d then d = {}; M.db.diag = d end
    if d[key] ~= value then d[key] = value; d.time = date("%Y-%m-%d %H:%M:%S") end
end

local scan
local function ScanTooltip(unit, index)
    if not scan then
        scan = CreateFrame("GameTooltip", "AIODotScanTip", nil, "GameTooltipTemplate")
    end
    scan:SetOwner(WorldFrame, "ANCHOR_NONE")
    if not pcall(scan.SetUnitAura, scan, unit, index, "HARMFUL|PLAYER") then return end
    local lines = {}
    for i = 2, scan:NumLines() do
        local fs = _G["AIODotScanTipTextLeft" .. i]
        lines[#lines + 1] = { leftText = fs and fs:GetText() }
    end
    scan:Hide()
    return { lines = lines }
end

local function FromLines(info)
    if not info or not info.lines then return end
    local first
    for _, line in ipairs(info.lines) do
        local text = line.leftText
        if text and not IsSecret(text) then
            local r = ParseText(text)
            if r then return r end
            first = first or text
        end
    end
    return nil, first
end

-- Spell id -> what its description says (cached, the description of a
-- spell rank doesn't change).
local spells = {}
local function FromSpell(spellID)
    if not spellID or IsSecret(spellID) then return end
    local r = spells[spellID]
    if r == nil then
        local text
        if C_Spell and C_Spell.GetSpellDescription then
            local ok, t = pcall(C_Spell.GetSpellDescription, spellID)
            if ok then text = t end
        elseif GetSpellDescription then
            local ok, t = pcall(GetSpellDescription, spellID)
            if ok then text = t end
        end
        if IsSecret(text) then Diag("spell", spellID .. ": description hidden") return end
        if type(text) ~= "string" or text == "" then return end   -- not loaded yet
        r = ParseText(text) or false
        -- A DoT from a cast needs its duration as well.
        if r and r.amount and not r.duration then
            local over = text:match("([%d%.,]+) sec") or text:match("([%d%.,]+) Sek")
            r.duration = over and tonumber((over:gsub(",", ".")))
        end
        spells[spellID] = r
        if not r and (text:find("damage") or text:find("[Ss]chaden")) then
            Diag("spell", spellID .. ": " .. text:sub(1, 120))
        end
    end
    return r or nil
end

local function ReadTooltip(unit, aura, index)
    local id = aura.auraInstanceID
    if C_TooltipInfo and C_TooltipInfo.GetUnitDebuffByAuraInstanceID then
        local ok, info = pcall(C_TooltipInfo.GetUnitDebuffByAuraInstanceID, unit, id, "HARMFUL|PLAYER")
        local r, first = FromLines(ok and info)
        if r then return r end
        if first then Diag("tooltip", first:sub(1, 120)) end
    end
    if C_TooltipInfo and C_TooltipInfo.GetUnitDebuff then
        local ok, info = pcall(C_TooltipInfo.GetUnitDebuff, unit, index, "HARMFUL|PLAYER")
        local r = FromLines(ok and info)
        if r then return r end
    end
    local r, first = FromLines(ScanTooltip(unit, index))
    if r then return r end
    if first then Diag("tooltip", first:sub(1, 120)) end
    return FromSpell(aura.spellId)
end

-- ---------------------------------------------------------------------------
-- Collecting your DoTs on a unit
-- ---------------------------------------------------------------------------

-- Read from the auras on the unit. If the game hides them right now (it does
-- at times in combat), what is known from your casts is kept.
local function Collect(unit)
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
    local fresh = {}
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HARMFUL|PLAYER")
        if not ok then Diag("auras", "hidden: " .. tostring(aura):sub(-80)) return end
        if not aura then break end
        local id, expires = aura.auraInstanceID, aura.expirationTime
        if IsSecret(id) or IsSecret(expires) then Diag("auras", "hidden (protected)") return end
        if id and expires and expires > 0 then
            local p = parsed[id]
            if p == nil then
                p = ReadTooltip(unit, aura, i) or false
                parsed[id] = p
            end
            if p then
                local dur = aura.duration
                fresh[#fresh + 1] = { p = p, expires = expires,
                    duration = (dur and not IsSecret(dur) and dur > 0) and dur or nil,
                    spell = not IsSecret(aura.spellId) and aura.spellId or nil }
            end
        end
    end
    Diag("auras", ("readable, %d DoT(s) understood"):format(#fresh))
    -- Keep what your casts put there, unless the aura of that spell was read.
    local now = GetTime()
    for _, d in ipairs(dots[unit] or {}) do
        if d.cast and d.expires > now then
            local seen
            for _, f in ipairs(fresh) do if f.spell == d.spell then seen = true end end
            if not seen then fresh[#fresh + 1] = d end
        end
    end
    dots[unit] = fresh
end

-- Your casts: a DoT cast on your target goes on the target's nameplate at
-- once, with the duration from the spell's description. Works also while
-- the game hides the auras.
-- The nameplate unit ("nameplate3") of your target.
local function TargetUnit()
    local GetPlate = C_NamePlate and C_NamePlate.GetNamePlateForUnit
    local plate = GetPlate and GetPlate("target")
    if not plate then return nil, "target has no nameplate" end
    for u in pairs(units) do
        if GetPlate(u) == plate then return u end
    end
    return nil, "target plate not in list"
end

local function Cast(spellID)
    if IsSecret(spellID) then Diag("cast", "spell id hidden") return end
    local p = FromSpell(spellID)
    if not p then return end
    if not p.duration then Diag("cast", spellID .. ": no duration") return end
    local unit, why = TargetUnit()
    if not unit then Diag("cast", spellID .. ": " .. why) return end
    local list = dots[unit] or {}
    dots[unit] = list
    for i = #list, 1, -1 do
        if list[i].spell == spellID then table.remove(list, i) end
    end
    list[#list + 1] = { p = p, expires = GetTime() + p.duration, duration = p.duration, spell = spellID,
        cast = GetTime(), hits = {} }
    Diag("cast", spellID .. " on " .. unit .. ": " .. (p.total or p.amount) .. " over " .. p.duration .. " s")
    return unit
end

-- Damage of all DoTs running on the unit, added up. full: what each does
-- over its whole duration (stays the same until it runs out); else what it
-- will still do from now on.
local function Remaining(unit, full)
    local list, now, sum = dots[unit], GetTime(), 0
    if not list then return 0 end
    for _, d in ipairs(list) do
        local left = d.expires - now
        if left > 0 then
            local p = d.p
            local dur = d.duration or p.duration
            -- Damage and time between two ticks. A description only gives
            -- the total: most DoTs tick every 3 seconds, some every 2.
            local per, every = p.amount, p.interval
            if not per and dur and dur > 0 then
                every = (dur % 3 == 0 and 3) or (dur % 2 == 0 and 2) or dur
                per = p.total / (dur / every)
            end
            if per then
                -- The tick due right when the DoT runs out doesn't land:
                -- it is not counted.
                local ticks = full and floor(dur / every + 0.05) or ceil(left / every - 0.05)
                sum = sum + per * max(0, ticks - 1)
            elseif p.total then
                sum = sum + p.total * min(1, left / (p.duration or left))
            end
        end
    end
    return floor(sum + 0.5)
end

-- ---------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------

local function FindBar(frame, depth)
    if not frame or depth > 3 then return end
    for _, c in ipairs({ frame:GetChildren() }) do
        local okW, wide = pcall(function() return c:GetWidth() > 20 end)
        if c.GetObjectType and c:GetObjectType() == "StatusBar" and not c.aioDot
           and (wide or not okW) then
            return c
        end
    end
    for _, c in ipairs({ frame:GetChildren() }) do
        if not c.aioDot then
            local b = FindBar(c, depth + 1)
            if b then return b end
        end
    end
end

local function HealthBar(plate)
    local uf = plate.UnitFrame
    local bar = uf and (uf.healthBar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar))
    if bar then return bar end
    return FindBar(uf or plate, 0)
end

-- Glides the shown damage to the real one (new DoTs grow in, ticks shrink
-- softly instead of jumping).
local function Smooth(o, elapsed)
    local target, cur = o.target or 0, o.shown or 0
    if cur == target then return end
    local step = (target - cur) * min(1, elapsed * 8)
    if math.abs(target - cur) < 1 or math.abs(step) < 0.5 then cur = target else cur = cur + step end
    o.shown = cur
    o.dot:SetValue(cur)
    o.left:SetValue(cur)
end

local function Overlay(unit)
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then Diag("update", "no plate for " .. unit) return end
    if plate.IsForbidden and plate:IsForbidden() then Diag("update", "plate forbidden") return end
    local o = plate.aioDot
    if not o then
        if plate.aioDotNone then return end
        local bar = HealthBar(plate)
        if not bar then
            -- Note what the plate is made of, to find the bar later.
            local t = {}
            local function Walk(f, depth)
                if depth > 3 or #t > 40 then return end
                for _, c in ipairs({ f:GetChildren() }) do
                    local w, h = c:GetWidth(), c:GetHeight()
                    t[#t + 1] = ("%s%s %s %sx%s"):format(("  "):rep(depth), c:GetObjectType(),
                        tostring(c:GetName() or (c.GetDebugName and c:GetDebugName()) or "?"),
                        IsSecret(w) and "?" or floor(w), IsSecret(h) and "?" or floor(h))
                    Walk(c, depth + 1)
                end
            end
            pcall(Walk, plate, 0)
            M.db.plateTree = t
            plate.aioDotNone = true
            Diag("bar", "not found")
            return
        end
        Diag("bar", "found " .. tostring((bar.GetDebugName and bar:GetDebugName()) or bar:GetName()))
        -- Clips the hatching to the health bar.
        o = CreateFrame("Frame", nil, bar)
        o.aioDot = true
        o:SetAllPoints(bar)
        o:SetFrameLevel(bar:GetFrameLevel() + 2)
        if o.SetClipsChildren then o:SetClipsChildren(true) end
        -- Invisible bar with the current health: its end is where the
        -- hatching ends. The game places it, protected values or not.
        local hp = CreateFrame("StatusBar", nil, o)
        hp.aioDot = true
        hp:SetAllPoints(o)
        hp:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        hp:SetStatusBarColor(0, 0, 0, 0)
        -- Bar as wide as the health bar, filled from the right with the DoT
        -- damage, its right end at the end of the health.
        local dot = CreateFrame("StatusBar", nil, o)
        dot.aioDot = true
        dot:SetPoint("TOPRIGHT", hp:GetStatusBarTexture(), "TOPRIGHT")
        dot:SetPoint("BOTTOMRIGHT", hp:GetStatusBarTexture(), "BOTTOMRIGHT")
        dot:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        dot:SetStatusBarColor(0, 0, 0, 0)
        if dot.SetReverseFill then dot:SetReverseFill(true) end
        local tex = dot:CreateTexture(nil, "OVERLAY")
        tex:SetTexture(HATCH, "REPEAT", "REPEAT")
        tex:SetHorizTile(true)
        tex:SetVertTile(true)
        tex:SetAllPoints(dot:GetStatusBarTexture())
        -- Bar from the left end, as long as the DoT damage: when it reaches
        -- the end of the health, the DoTs kill.
        local left = CreateFrame("StatusBar", nil, o)
        left.aioDot = true
        left:SetAllPoints(o)
        left:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        o.hp, o.dot, o.tex, o.left, o.bar = hp, dot, tex, left, bar
        o.shown = 0
        o:SetScript("OnUpdate", Smooth)
        plate.aioDot = o
    end
    overlays[unit] = o
    return o
end

local function Hide(unit)
    local o = overlays[unit]
    if o then o:Hide(); o.shown, o.target = 0, 0 end
end

local function Update(unit)
    if not M.enabled then return end
    local d = Remaining(unit)
    if d <= 0 then Hide(unit) return end
    local o = Overlay(unit)
    if not o then return end
    local okH, h = pcall(UnitHealth, unit)
    local okM, m = pcall(UnitHealthMax, unit)
    if not okH or not okM or h == nil or m == nil then Diag("update", "no health") o:Hide() return end
    o.dot:SetWidth(o.bar:GetWidth())
    -- Protected values may go to the bars, but can't be compared here.
    if not pcall(o.hp.SetMinMaxValues, o.hp, 0, m) or not pcall(o.hp.SetValue, o.hp, h)
       or not pcall(o.dot.SetMinMaxValues, o.dot, 0, m)
       or not pcall(o.left.SetMinMaxValues, o.left, 0, m) then
        Diag("update", "health refused by bar") o:Hide() return
    end
    o.target = d
    local hatch = M.db.style == "HATCH"
    o.dot:SetShown(hatch)
    o.left:SetShown(not hatch)
    local c = COLORS[M.db.tint] or COLORS.GREY
    if M.db.killRed and not IsSecret(h) then
        local ok, kills = pcall(function() return d >= h end)
        if ok and kills then c = KILL end
    end
    local a = (M.db.opacity or 30) / 100
    o.tex:SetVertexColor(c[1], c[2], c[3], hatch and max(a, 0.5) or a)
    o.left:SetStatusBarColor(c[1], c[2], c[3], a)
    o:Show()
    Diag("update", IsSecret(h) and "shown (health protected)" or "shown")
end

local ticker, Ticker
local function UpdateAll()
    local any
    for unit in pairs(units) do
        Update(unit)
        if not any and Remaining(unit) > 0 then any = true end
    end
    -- Out of combat with nothing running down: no more updates needed.
    if ticker and not any and not InCombatLockdown() then Ticker(false) end
end

function Ticker(on)
    if on and not ticker and C_Timer and C_Timer.NewTicker then
        ticker = C_Timer.NewTicker(0.5, UpdateAll)
    elseif not on and ticker then
        ticker:Cancel(); ticker = nil
    end
end

local function AuraChanged(unit)
    if not units[unit] then return end
    Collect(unit)
    Update(unit)
    if not ticker and dots[unit] and #dots[unit] > 0 then Ticker(true) end
end

local function Added(unit)
    units[unit] = true
    AuraChanged(unit)
end

function M:OnEnable()
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            if unit then Added(unit) end
        end
    end
    Ticker(InCombatLockdown())
end

function M:OnDisable()
    Ticker(false)
    for unit in pairs(overlays) do Hide(unit) end
end

function M:OnSettingChanged() UpdateAll() end

M:On("NAME_PLATE_UNIT_ADDED", Added)
M:On("NAME_PLATE_UNIT_REMOVED", function(unit)
    Hide(unit)
    units[unit], overlays[unit], dots[unit] = nil, nil, nil
end)
M:On("UNIT_AURA", AuraChanged)
M:On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" then return end
    local u = Cast(spellID)
    if u then Update(u); Ticker(true) end
end)
M:On("UNIT_HEALTH", function(unit)
    if not units[unit] then return end
    -- Note when the health changes after one of your casts (the ticks).
    for _, d in ipairs(dots[unit] or {}) do
        local hits = d.hits
        if hits and #hits < 12 then
            hits[#hits + 1] = ("%.1f"):format(GetTime() - d.cast)
            Diag("ticks", d.spell .. " (" .. d.duration .. " s): " .. table.concat(hits, " "))
        end
    end
    Update(unit)
end)
M:On("UNIT_MAXHEALTH", function(unit) if units[unit] then Update(unit) end end)
M:On("PLAYER_REGEN_DISABLED", function() Ticker(true) end)
M:On("PLAYER_REGEN_ENABLED", function()
    UpdateAll()
    -- Keep counting down while DoTs are still running out of combat.
    local any
    for unit in pairs(units) do if dots[unit] and #dots[unit] > 0 then any = true end end
    if not any then Ticker(false) end
    -- Forget tooltip reads of auras that are gone.
    for id in pairs(parsed) do parsed[id] = nil end
    for unit in pairs(units) do Collect(unit) end
end)

-- ---------------------------------------------------------------------------
-- /aio dots: what the module sees on your target
-- ---------------------------------------------------------------------------
M.slash = "dots"
function M:Slash()
    local unit, why = TargetUnit()
    for k, v in pairs(M.db.diag or {}) do self:Print(("  %s: %s"):format(k, tostring(v))) end
    if not unit then self:Print("dots: " .. why .. " – target an enemy whose nameplate is shown.") return end
    Collect(unit)
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    self:Print(("dots: %s, health bar %s, %d of your DoTs read, %d damage in total, %d still to come"):format(
        unit, (plate and HealthBar(plate)) and "found" or "NOT found", #(dots[unit] or {}),
        Remaining(unit, true), Remaining(unit)))
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HARMFUL|PLAYER")
        if not ok or not aura then break end
        local p = aura.auraInstanceID and parsed[aura.auraInstanceID]
        if IsSecret(aura.name) or IsSecret(aura.auraInstanceID) then self:Print("  auras hidden right now") break end
        local name = IsSecret(aura.name) and "?" or tostring(aura.name)
        self:Print(("  %s: %s"):format(name, p and (p.amount and (p.amount .. " every " .. p.interval .. " s")
            or (p.total .. " over " .. tostring(p.duration) .. " s")) or "tooltip not understood"))
    end
    Update(unit)
end
