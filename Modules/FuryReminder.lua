-- AllInOne: Righteous Fury reminder for Protection paladins, built like the
-- Well Fed reminder. One large icon of its own that glows red while Righteous
-- Fury is missing, and shows the time left while it is on (yellow shortly
-- before it runs out). Only while you play Protection. Alt + drag moves it.
--
-- Cost: an aura look-up when your buffs change; while the icon is shown a
-- countdown once a second, nothing else.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style
local C = Style.color

if GetLocale() == "deDE" then
    L["Righteous Fury reminder"] = "Erinnerung: Zorn der Gerechtigkeit"
    L["Paladin tanks: a large icon so you don't forget Righteous Fury."] = "Paladin-Tanks: ein grosses Symbol, damit du Zorn der Gerechtigkeit nicht vergisst."
    L["Like the Well Fed reminder: a large icon glows red while Righteous Fury is missing and shows the time left while it is on; yellow shortly before it runs out. Only while you play Protection (most talent points in Protection). Hold Alt and drag it to move it."] =
        "Wie die Satt-Erinnerung: Ein grosses Symbol leuchtet rot, solange Zorn der Gerechtigkeit fehlt, und zeigt die Restzeit, solange er aktiv ist; kurz vor Ablauf wird es gelb. Nur, wenn du Schutz spielst (die meisten Talentpunkte in Schutz). Mit gedrückter Alt-Taste verschiebst du es."
    L["Show while active (time left)"] = "Auch zeigen, wenn aktiv (Restzeit)"
    L["Only as Protection"]      = "Nur als Schutz"
    L["Only in dungeons and raids"] = "Nur in Dungeons und Schlachtzügen"
    L["Not in cities and inns"]  = "Nicht in Städten und Gasthäusern"
    L["Not in combat"]           = "Nicht im Kampf"
    L["Not in PvP"]              = "Nicht im PvP"
    L["Not in battlegrounds and arenas."] = "Nicht in Schlachtfeldern und Arenen."
    L["Warn before expiry"]      = "Warnen vor Ablauf"
    L["%d min"]                  = "%d Min."
    L["Size"]                    = "Grösse"
    L["Reset position"]          = "Position zurücksetzen"
    L["Righteous Fury"]          = "Zorn der Gerechtigkeit"
    L["Righteous Fury is missing!"] = "Zorn der Gerechtigkeit fehlt!"
    L["%s left"]                 = "Noch %s"
    L["Alt + drag: move"]        = "Alt + Ziehen: verschieben"
end

local FURY = 25780
local ICON = "Interface\\Icons\\Spell_Holy_SealOfFury"

local defaults = {
    showWhileFed = false, protOnly = true, notPvP = true, instanceOnly = false, notResting = false, hideCombat = false,
    warn = 5, size = 56,
    point = { "CENTER", "UIParent", "CENTER", 70, -120 },
}

local M = AIO:NewModule("furyreminder", {
    title    = L["Righteous Fury reminder"],
    short    = L["Paladin tanks: a large icon so you don't forget Righteous Fury."],
    desc     = L["Like the Well Fed reminder: a large icon glows red while Righteous Fury is missing and shows the time left while it is on; yellow shortly before it runs out. Only while you play Protection (most talent points in Protection). Hold Alt and drag it to move it."],
    category = "paladin",
    default  = true,
    defaults = defaults,
    options  = {
        { type = "toggle", key = "showWhileFed", label = L["Show while active (time left)"], half = true },
        { type = "toggle", key = "protOnly", label = L["Only as Protection"], half = true },
        { type = "toggle", key = "instanceOnly", label = L["Only in dungeons and raids"], half = true },
        { type = "toggle", key = "notResting", label = L["Not in cities and inns"], half = true },
        { type = "toggle", key = "hideCombat", label = L["Not in combat"], half = true },
        { type = "toggle", key = "notPvP", label = L["Not in PvP"], half = true,
          desc = L["Not in battlegrounds and arenas."] },
        { type = "select", key = "warn", label = L["Warn before expiry"], width = 120, values = {
            { value = 0, label = L["Off"] }, { value = 2, label = L["%d min"]:format(2) },
            { value = 5, label = L["%d min"]:format(5) }, { value = 10, label = L["%d min"]:format(10) } } },
        { type = "slider", key = "size", label = L["Size"], min = 32, max = 96, step = 4 },
        { type = "button", label = L["Reset position"], func = function(m)
            m.db.point = nil
            AIO.CopyDefaults(m.db, defaults)
            m:Place()
        end },
    },
})

-- ---------------------------------------------------------------------------
-- Is Righteous Fury on? Returns found, end time (GetTime) or nil.
-- ---------------------------------------------------------------------------

local foodName
local function FoodName()
    if foodName then return foodName end
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, FURY)
        if ok and type(info) == "table" then foodName = info.name end
    elseif GetSpellInfo then
        foodName = GetSpellInfo(FURY)
    end
    return foodName
end

--- found, expires; nil when the buffs can't be read right now.
local function Scan()
    local name = FoodName()
    for i = 1, 40 do
        local n, expires, icon
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            local a, blocked = ns.SafeAura("player", i, "HELPFUL")
            if blocked then return nil end
            if not a then break end
            n, expires, icon = a.name, a.expirationTime, a.icon
        elseif UnitBuff then
            local bn, ic, _, _, _, x = UnitBuff("player", i)
            if not bn then break end
            n, expires, icon = bn, x, ic
        else
            break
        end
        if n and not (_G.issecretvalue and issecretvalue(n)) and name and n == name then
            return true, (expires and expires > 0) and expires or nil, icon
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- The icon
-- ---------------------------------------------------------------------------

local f
local state = { fed = false }

local function SavePosition()
    local point, _, rel, x, y = f:GetPoint(1)
    if point then M.db.point = { point, "UIParent", rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) } end
end

function M:Place()
    if not f then return end
    local p = self.db.point or defaults.point
    f:ClearAllPoints()
    f:SetPoint(p[1], UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
    f:SetSize(self.db.size, self.db.size)
    f.time:SetFont(f.time:GetFont(), math.max(10, math.floor(self.db.size / 4)), "OUTLINE")
end

local function Clock(sec)
    if sec >= 3600 then return ("%d:%02d h"):format(sec / 3600, (sec % 3600) / 60) end
    if sec >= 60 then return ("%d min"):format(math.ceil(sec / 60)) end
    return ("%d s"):format(sec)
end

local function Paint()
    local left = state.expires and (state.expires - GetTime())
    local warn = (M.db.warn or 0) * 60
    if not state.fed then
        f.icon:SetDesaturated(true)
        f.icon:SetAlpha(0.8)
        f.border:SetVertexColor(C.bad[1], C.bad[2], C.bad[3], 1)
        f.time:SetText(L["Righteous Fury"])
        f.time:SetTextColor(C.bad[1], C.bad[2], C.bad[3])
        if not f.pulse:IsPlaying() then f.pulse:Play() end
    else
        local soon = left and warn > 0 and left <= warn
        f.icon:SetDesaturated(false)
        f.icon:SetAlpha(1)
        local c = soon and C.warn or C.good
        f.border:SetVertexColor(c[1], c[2], c[3], soon and 1 or 0.6)
        f.time:SetText(left and Clock(math.max(0, math.floor(left))) or "")
        f.time:SetTextColor(soon and C.warn[1] or 1, soon and C.warn[2] or 1, soon and C.warn[3] or 1)
        if soon then
            if not f.pulse:IsPlaying() then f.pulse:Play() end
        elseif f.pulse:IsPlaying() then
            f.pulse:Stop()
            f.icon:SetAlpha(1)
        end
    end
end

local function Build()
    if f then return end
    f = CreateFrame("Button", "AllInOneFuryReminder", UIParent)
    f:SetFrameStrata("MEDIUM")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:RegisterForClicks()   -- no click action, only the tooltip and Alt + drag

    f.border = f:CreateTexture(nil, "BACKGROUND")
    f.border:SetTexture(Style.WHITE)
    f.border:SetPoint("TOPLEFT", -2, 2)
    f.border:SetPoint("BOTTOMRIGHT", 2, -2)

    f.icon = f:CreateTexture(nil, "ARTWORK")
    f.icon:SetAllPoints()
    f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon:SetTexture(ICON)

    f.time = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    f.time:SetPoint("TOP", f, "BOTTOM", 0, -3)

    -- A soft pulse while missing or running out.
    local ag = f.icon:CreateAnimationGroup()
    ag:SetLooping("BOUNCE")
    local a = ag:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.35)
    a:SetDuration(0.8)
    f.pulse = ag

    f:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if state.fed then
            GameTooltip:SetText(L["Righteous Fury"], 1, 1, 1)
            local left = state.expires and (state.expires - GetTime())
            if left then GameTooltip:AddLine(L["%s left"]:format(Clock(math.max(0, math.floor(left)))), 0.8, 0.8, 0.8) end
        else
            GameTooltip:SetText(L["Righteous Fury is missing!"], C.bad[1], C.bad[2], C.bad[3])
        end
        GameTooltip:AddLine(L["Alt + drag: move"], 0.5, 0.5, 0.5)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip_Hide() end)
    Style.AltDrag(f, f, SavePosition)

    -- Countdown once a second while shown.
    local acc = 0
    f:SetScript("OnUpdate", function(_, dt)
        acc = acc + dt
        if acc < 1 then return end
        acc = 0
        if state.fed and state.expires and state.expires <= GetTime() then
            state.fed, state.expires = false, nil
            M:Update()
        else
            Paint()
        end
    end)
    f:Hide()
    M:Place()
end

-- Protection: the specialisation where the game has one, else most talent
-- points in the Protection tree, else a Protection-only spell you know.
local PROT_SPELLS = { 20925, 31935, 20911, 31785, 20468 }   -- Holy Shield, Avenger's Shield, Sanctuary ...
local function IsProtection()
    if _G.GetSpecialization and _G.GetSpecializationInfo then
        local ok, spec = pcall(GetSpecialization)
        if ok and type(spec) == "number" and spec > 0 then
            local ok2, id, name = pcall(GetSpecializationInfo, spec)
            if ok2 and type(id) == "number" and id > 0 then return id == 66 end
        end
    end
    if _G.GetTalentTabInfo then
        local pts = {}
        for tab = 1, 3 do
            local ok, a, b, c, d, e = pcall(GetTalentTabInfo, tab)
            local n = 0
            if ok then
                -- Older clients: name, icon, points ...; newer: id, name, text, icon, points ...
                if type(c) == "number" then n = c elseif type(e) == "number" then n = e end
            end
            pts[tab] = n
        end
        if pts[1] + pts[2] + pts[3] > 0 then return pts[2] > pts[1] and pts[2] > pts[3] end
    end
    for _, id in ipairs(PROT_SPELLS) do
        if (IsPlayerSpell and IsPlayerSpell(id)) or (IsSpellKnown and IsSpellKnown(id)) then return true end
    end
    return false
end
M.IsProtection = IsProtection

local function KnowsFury()
    return (IsPlayerSpell and IsPlayerSpell(FURY)) or (IsSpellKnown and IsSpellKnown(FURY)) or false
end

local function Wanted()
    local db = M.db
    if select(2, UnitClass("player")) ~= "PALADIN" or not KnowsFury() then return false end
    if db.protOnly and not IsProtection() then return false end
    if UnitIsDeadOrGhost("player") then return false end
    local inside, kind = IsInInstance()
    if db.notPvP and inside and (kind == "pvp" or kind == "arena") then return false end
    if db.instanceOnly then
        if not inside or (kind ~= "party" and kind ~= "raid") then return false end
    end
    if db.notResting and IsResting() then return false end
    if db.hideCombat and InCombatLockdown() then return false end
    if state.fed and not db.showWhileFed then return false end
    return true
end

function M:Update()
    if not self.enabled then if f then f:Hide() end return end
    Build()
    local found, expires = Scan()
    if found ~= nil then state.fed, state.expires = found, expires end
    if Wanted() then
        Paint()
        f:Show()
    else
        f.pulse:Stop()
        f:Hide()
    end
end

local pending = false
local function Later()
    if pending then return end
    pending = true
    C_Timer.After(0.3, function() pending = false; M:Update() end)
end

function M:OnEnable() self:Update() end
function M:OnDisable() if f then f.pulse:Stop(); f:Hide() end end
function M:OnSettingChanged()
    if f then self:Place() end
    self:Update()
end

M:On("UNIT_AURA", function(unit) if unit == "player" then Later() end end)
M:On("PLAYER_ENTERING_WORLD", Later)
M:On("PLAYER_UPDATE_RESTING", Later)
M:On("ZONE_CHANGED_NEW_AREA", Later)
M:On("PLAYER_REGEN_DISABLED", Later)
M:On("PLAYER_REGEN_ENABLED", Later)
M:On("PLAYER_DEAD", Later)
M:On("PLAYER_ALIVE", Later)
M:On("PLAYER_UNGHOST", Later)
M:On("SPELLS_CHANGED", Later)
M:On("CHARACTER_POINTS_CHANGED", Later)
M:On("PLAYER_TALENT_UPDATE", Later)
M:On("ACTIVE_TALENT_GROUP_CHANGED", Later)
M:On("PLAYER_SPECIALIZATION_CHANGED", Later)

--- /aio fury: why the reminder is shown or not.
M.slash = "fury"
function M:Slash()
    local pts = {}
    if _G.GetTalentTabInfo then
        for tab = 1, 3 do
            local ok, a, b, c, d, e = pcall(GetTalentTabInfo, tab)
            pts[#pts + 1] = ok and ("%s/%s"):format(tostring(c), tostring(e)) or "?"
        end
    end
    local found, expires = Scan()
    self:Print(("fury: protection=%s knows=%s on=%s talents=%s spec=%s"):format(tostring(IsProtection()),
        tostring(KnowsFury()), tostring(found), table.concat(pts, " "),
        tostring(_G.GetSpecialization and select(2, pcall(GetSpecialization)))))
end
