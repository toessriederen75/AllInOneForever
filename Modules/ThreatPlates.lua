-- AllInOne: threat on the nameplates. Blizzard's nameplates get a small
-- number with your threat in percent on each enemy you fight, coloured for
-- your role:
--   tank: green = you hold it safely, yellow = someone is close, red = lost
--   damage/healer: green = safe, yellow = getting close, red = you have it
-- Nothing else of the nameplates is changed.
--
-- Cost: an update when the game reports a threat change for a unit, and
-- twice a second for the shown plates while you are in combat.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style

if GetLocale() == "deDE" then
    L["Threat on nameplates"]   = "Bedrohung auf Namensplaketten"
    L["Your threat in percent on every enemy nameplate."] = "Deine Bedrohung in Prozent auf jeder gegnerischen Namensplakette."
    L["Shows on Blizzard's nameplates how much threat you have on each enemy you fight, in percent, coloured for your role. As a tank: green you hold it safely, yellow someone is close, red you lost it. As damage dealer or healer: green safe, yellow getting close, red you have it."] =
        "Zeigt auf Blizzards Namensplaketten, wie viel Bedrohung du bei jedem Gegner hast, gegen den du kämpfst, in Prozent und in der Farbe deiner Rolle. Als Tank: grün hältst du ihn sicher, gelb ist jemand nahe dran, rot hast du ihn verloren. Als Schadensverursacher oder Heiler: grün sicher, gelb wird knapp, rot du hast ihn."
    L["Role"]                   = "Rolle"
    L["Automatic"]              = "Automatisch"
    L["Tank"]                   = "Tank"
    L["Damage / healer"]        = "Schaden / Heiler"
    L["Only in a group"]        = "Nur in einer Gruppe"
    L["Position"]               = "Position"
    L["Left of the bar"]        = "Links vom Balken"
    L["Right of the bar"]       = "Rechts vom Balken"
    L["Above the name"]         = "Über dem Namen"
    L["Text size"]              = "Textgrösse"
end

local defaults = { role = "AUTO", groupOnly = false, pos = "LEFT", size = 12 }

local NAMEPLATE_ADDONS = { "Plater", "Kui_Nameplates", "NeatPlates", "TidyPlates", "TidyPlates_ThreatPlates", "Platynator" }

local M = AIO:NewModule("threatplates", {
    title    = L["Threat on nameplates"],
    short    = L["Your threat in percent on every enemy nameplate."],
    desc     = L["Shows on Blizzard's nameplates how much threat you have on each enemy you fight, in percent, coloured for your role. As a tank: green you hold it safely, yellow someone is close, red you lost it. As damage dealer or healer: green safe, yellow getting close, red you have it."],
    category = "display",
    default  = true,
    -- Nameplate add-ons replace Blizzard's plates: then this stays off.
    conflicts = NAMEPLATE_ADDONS,
    defaults = defaults,
    options  = {
        { type = "select", key = "role", label = L["Role"], width = 160, values = {
            { value = "AUTO", label = L["Automatic"] }, { value = "TANK", label = L["Tank"] },
            { value = "DPS", label = L["Damage / healer"] } } },
        { type = "select", key = "pos", label = L["Position"], width = 160, values = {
            { value = "LEFT", label = L["Left of the bar"] }, { value = "RIGHT", label = L["Right of the bar"] },
            { value = "TOP", label = L["Above the name"] } } },
        { type = "toggle", key = "groupOnly", label = L["Only in a group"] },
        { type = "slider", key = "size", label = L["Text size"], min = 8, max = 18, step = 1 },
    },
})

local IsSecret = _G.issecretvalue or function() return false end
local GREEN, YELLOW, RED, GREY = { 0.3, 1, 0.3 }, { 1, 0.85, 0.2 }, { 1, 0.25, 0.25 }, { 0.8, 0.8, 0.8 }

local texts = {}     -- nameplate unit -> font string holder
local units = {}     -- nameplate units shown right now

local function IsTank()
    local role = M.db.role
    if role == "TANK" then return true elseif role == "DPS" then return false end
    if UnitGroupRolesAssigned and UnitGroupRolesAssigned("player") == "TANK" then return true end
    -- Classic clients: the main tank mark of the raid, or a tanking form.
    if GetPartyAssignment and GetPartyAssignment("MAINTANK", "player") then return true end
    local _, class = UnitClass("player")
    if class == "WARRIOR" and GetShapeshiftForm and GetShapeshiftForm() == 2 then return true end
    if class == "DRUID" and GetShapeshiftForm and GetShapeshiftForm() == 1 then return true end
    if class == "PALADIN" then
        local name = GetSpellInfo and GetSpellInfo(25780)   -- Righteous Fury
        if name and AuraUtil and AuraUtil.FindAuraByName and AuraUtil.FindAuraByName(name, "player", "HELPFUL") then return true end
    end
    return false
end

local function Holder(unit)
    local h = texts[unit]
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end
    if plate.IsForbidden and plate:IsForbidden() then return end
    if not plate.aioThreat then
        local f = CreateFrame("Frame", nil, plate)
        -- Needs a place of its own, else the game draws nothing of it.
        f:SetAllPoints(plate)
        local uf = plate.UnitFrame
        f:SetFrameLevel(((uf and uf.GetFrameLevel and uf:GetFrameLevel()) or plate:GetFrameLevel() or 0) + 10)
        f.text = f:CreateFontString(nil, "OVERLAY")
        plate.aioThreat = f
    end
    h = plate.aioThreat
    texts[unit] = h
    return h, plate
end

local function Anchor(h, plate)
    local uf = plate.UnitFrame
    local bar = uf and (uf.healthBar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar))
    local anchor = bar or plate
    local pos = M.db.pos
    h.text:SetFontObject(Style.Font(M.db.size, "OUTLINE"))
    h.text:ClearAllPoints()
    if pos == "LEFT" then
        h.text:SetPoint("RIGHT", anchor, "LEFT", -3, 0)
    elseif pos == "TOP" then
        local name = plate.UnitFrame and plate.UnitFrame.name
        h.text:SetPoint("BOTTOM", name or anchor, "TOP", 0, 2)
    else
        -- Right of the bar sits the level box: past it.
        h.text:SetPoint("LEFT", anchor, "RIGHT", 30, 0)
    end
end

-- Why the last plate showed no number (kept in the saved variables).
local function Why(reason, unit)
    if M.db.why ~= reason then
        M.db.why = reason
        M.db.whyTime = date("%Y-%m-%d %H:%M:%S")
    end
end

local function Update(unit)
    if M.testing then return end
    local h, plate = Holder(unit)
    if not h then
        local p = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
        Why(p and "plate forbidden" or "no plate", unit)
        return
    end
    -- On the newer client some of these answers may be protected values,
    -- which can't be tested: then we go by your own combat state.
    local okShow, show = pcall(function()
        return M.enabled and UnitCanAttack("player", unit) and UnitAffectingCombat(unit)
            and (not M.db.groupOnly or IsInGroup())
    end)
    if not okShow then show = M.enabled and InCombatLockdown() end
    local tanking, status, pct
    if show then
        local ok, a, b, c = pcall(UnitDetailedThreatSituation, "player", unit)
        if ok then tanking, status, pct = a, b, c end
        if not ok or pct == nil then show = false end
    end
    if not show then
        if okShow and show == false and InCombatLockdown() then Why("not shown: ok=" .. tostring(okShow) .. " pct=" .. tostring(IsSecret(pct) and "secret" or pct), unit) end
        h.text:Hide()
        return
    end
    Anchor(h, plate)
    Why("shown " .. (IsSecret(pct) and "secret" or tostring(pct)), unit)
    if IsSecret(pct) or IsSecret(status) then
        -- Protected values (newer client): the number only, no colour.
        if not pcall(h.text.SetFormattedText, h.text, "%d%%", pct) then h.text:Hide() return end
        h.text:SetTextColor(GREY[1], GREY[2], GREY[3])
        h.text:Show()
        return
    end
    h.text:SetFormattedText("%d%%", math.floor(pct + 0.5))
    local c
    if IsTank() then
        c = (status == 3 and GREEN) or (status == 2 and YELLOW) or RED
    else
        c = (status == 3 or status == 2) and RED or (pct >= 80 and YELLOW) or GREEN
    end
    h.text:SetTextColor(c[1], c[2], c[3])
    h.text:Show()
end

local function UpdateAll()
    for unit in pairs(units) do Update(unit) end
end

local ticker
local function Ticker(on)
    if on and not ticker and C_Timer and C_Timer.NewTicker then
        ticker = C_Timer.NewTicker(0.5, UpdateAll)
    elseif not on and ticker then
        ticker:Cancel(); ticker = nil
    end
end

function M:OnEnable()
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            if unit then units[unit] = true; Update(unit) end
        end
    end
    Ticker(InCombatLockdown())
end

function M:OnDisable()
    Ticker(false)
    for _, h in pairs(texts) do h.text:Hide() end
end

function M:OnSettingChanged() UpdateAll() end

M:On("NAME_PLATE_UNIT_ADDED", function(unit) units[unit] = true; Update(unit) end)
M:On("NAME_PLATE_UNIT_REMOVED", function(unit)
    local h = texts[unit]
    if h then h.text:Hide() end
    texts[unit], units[unit] = nil, nil
end)
-- The game reports threat by unit ("target", "nameplate3" …): every plate
-- showing that unit is updated.
local function ThreatChanged(unit)
    if not unit then return end
    if units[unit] then Update(unit) return end
    for u in pairs(units) do
        local ok, same = pcall(UnitIsUnit, u, unit)
        if ok and same == true then Update(u) end
    end
end
M:On("UNIT_THREAT_LIST_UPDATE", ThreatChanged)
M:On("UNIT_THREAT_SITUATION_UPDATE", ThreatChanged)
M:On("PLAYER_REGEN_DISABLED", function() Ticker(true); UpdateAll() end)
M:On("PLAYER_REGEN_ENABLED", function() Ticker(false); UpdateAll() end)

-- ---------------------------------------------------------------------------
-- /aio threat: what the module sees on your target (to find out why no
-- number shows up).
-- ---------------------------------------------------------------------------

-- /aio threat test: every nameplate on screen shows the six colours one
-- after another (two seconds each), with a line in the chat saying which.
local TEST = {
    { "35%",  GREEN,  "Damage/healer: safe" },
    { "85%",  YELLOW, "Damage/healer: 80 % and above – careful" },
    { "100%", RED,    "Damage/healer: you have aggro" },
    { "100%", GREEN,  "Tank: holding it securely" },
    { "100%", YELLOW, "Tank: someone is catching up" },
    { "70%",  RED,    "Tank: lost it" },
}

function M:Test()
    if self.testing then return end
    local plates = {}
    if C_NamePlate and C_NamePlate.GetNamePlates then
        for _, plate in ipairs(C_NamePlate.GetNamePlates() or {}) do
            local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
            local h = unit and Holder(unit)
            if h then plates[#plates + 1] = { h, plate } end
        end
    end
    if #plates == 0 then self:Print("threat test: no nameplates on screen – stand near some enemies.") return end
    self.testing = true
    for i, t in ipairs(TEST) do
        C_Timer.After((i - 1) * 2, function()
            for _, p in ipairs(plates) do
                Anchor(p[1], p[2])
                p[1].text:SetText(t[1])
                p[1].text:SetTextColor(t[2][1], t[2][2], t[2][3])
                p[1].text:Show()
            end
            M:Print(("threat test %d/%d: %s %s"):format(i, #TEST, t[1], t[3]))
        end)
    end
    C_Timer.After(#TEST * 2, function()
        M.testing = nil
        for _, p in ipairs(plates) do p[1].text:Hide() end
        UpdateAll()
        M:Print("threat test: done.")
    end)
end

M.slash = "threat"
function M:Slash(rest)
    if rest and rest:lower():match("^test") then return self:Test() end
    local unit = "target"
    local function v(x)
        if IsSecret(x) then return "secret" end
        return tostring(x)
    end
    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    local forbidden = plate and plate.IsForbidden and plate:IsForbidden()
    local okA, attack = pcall(UnitCanAttack, "player", unit)
    local okC, combat = pcall(UnitAffectingCombat, unit)
    local ok, a, b, c, d = pcall(UnitDetailedThreatSituation, "player", unit)
    local uf = plate and plate.UnitFrame
    local bar = uf and (uf.healthBar or (uf.HealthBarsContainer and uf.HealthBarsContainer.healthBar))
    self.db.diag = nil
    local line = ("threat: enabled=%s plate=%s forbidden=%s unitframe=%s bar=%s attack=%s combat=%s api=%s ok=%s tanking=%s status=%s pct=%s raw=%s shown=%s"):format(
        tostring(self.enabled), tostring(plate ~= nil), tostring(forbidden), tostring(uf ~= nil), tostring(bar ~= nil),
        okA and v(attack) or "err", okC and v(combat) or "err", tostring(UnitDetailedThreatSituation ~= nil),
        tostring(ok), v(a), v(b), v(c), v(d),
        tostring(plate and plate.aioThreat and plate.aioThreat.text:IsShown() or false))
    self.db.diag = line
    self:Print(line)
end
