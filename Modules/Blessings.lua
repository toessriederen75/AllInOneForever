-- AllInOne: blessing menu for paladins. One button; a click opens a list of
-- every blessing you know, a click on one casts it on your target (on
-- yourself without a friendly target, as the game does). The button shows
-- the blessing used last. Alt + drag moves it.
--
-- All buttons are the game's secure buttons, so the list opens and casts in
-- combat too. The list is rebuilt when you learn a spell (out of combat).
--
-- Cost: nothing for other classes; for paladins a handful of buttons and a
-- cooldown update when spell cooldowns change.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style

if GetLocale() == "deDE" then
    L["Blessing menu"]          = "Segen-Menü"
    L["Paladin: all blessings behind one button."] = "Paladin: alle Segen hinter einem Knopf."
    L["Paladins only. One button opens a list of every blessing you know; a click on one casts it on your target. The button shows the blessing you used last. Hold Alt and drag it to move it."] =
        "Nur für Paladine. Ein Knopf öffnet eine Liste aller Segen, die du kennst; ein Klick darauf wirkt ihn auf dein Ziel. Der Knopf zeigt den zuletzt benutzten Segen. Mit gedrückter Alt-Taste verschiebst du ihn."
    L["Greater blessings"]      = "Grosse Segen"
    L["Close the list after casting"] = "Liste nach dem Wirken schliessen"
    L["List opens"]             = "Liste öffnet sich"
    L["Up"]                     = "Nach oben"
    L["Down"]                   = "Nach unten"
    L["Left"]                   = "Nach links"
    L["Right"]                  = "Nach rechts"
    L["Button size"]            = "Knopfgrösse"
    L["Reset position"]         = "Position zurücksetzen"
    L["Blessings"]              = "Segen"
    L["Click: list of blessings · Alt + drag: move"] = "Klick: Liste der Segen · Alt + Ziehen: verschieben"
    L["Changes take effect after combat."] = "Änderungen gelten nach dem Kampf."
end

-- Rank 1 of each blessing; the name casts the highest rank you know.
local BLESSINGS = {
    20217, -- Kings
    19740, -- Might
    19742, -- Wisdom
    1038,  -- Salvation
    19977, -- Light
    20911, -- Sanctuary
    1022,  -- Protection
    1044,  -- Freedom
    6940,  -- Sacrifice
}
local GREATER = {
    25898, -- Greater Kings
    25782, -- Greater Might
    25894, -- Greater Wisdom
    25895, -- Greater Salvation
    25890, -- Greater Light
    25899, -- Greater Sanctuary
}

local defaults = {
    greater = true, close = true, direction = "UP", size = 40, last = nil,
    point = { "CENTER", "UIParent", "CENTER", -260, -160 },
}

local M = AIO:NewModule("blessings", {
    title    = L["Blessing menu"],
    short    = L["Paladin: all blessings behind one button."],
    desc     = L["Paladins only. One button opens a list of every blessing you know; a click on one casts it on your target. The button shows the blessing you used last. Hold Alt and drag it to move it."],
    category = "buffs",
    default  = true,
    defaults = defaults,
    options  = {
        { type = "toggle", key = "greater", label = L["Greater blessings"], half = true },
        { type = "toggle", key = "close", label = L["Close the list after casting"], half = true },
        { type = "select", key = "direction", label = L["List opens"], width = 140, values = {
            { value = "UP", label = L["Up"] }, { value = "DOWN", label = L["Down"] },
            { value = "LEFT", label = L["Left"] }, { value = "RIGHT", label = L["Right"] } } },
        { type = "slider", key = "size", label = L["Button size"], min = 28, max = 56, step = 2 },
        { type = "button", label = L["Reset position"], func = function(m)
            m.db.point = nil; AIO.CopyDefaults(m.db, defaults); m:Place()
        end },
    },
})

local function IsPaladin()
    local _, class = UnitClass("player")
    return class == "PALADIN"
end

local function SpellName(id)
    if C_Spell and C_Spell.GetSpellInfo then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" then return info.name, info.iconID end
    end
    if GetSpellInfo then
        local name, _, icon = GetSpellInfo(id)
        return name, icon
    end
end

local function Known(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    return false
end

local function SpellCooldown(name)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, name)
        if ok and type(cd) == "table" then return cd.startTime, cd.duration end
    end
    if GetSpellCooldown then return GetSpellCooldown(name) end
end

-- ---------------------------------------------------------------------------
-- Buttons
-- ---------------------------------------------------------------------------

local main, flyout
local buttons = {}

local function SavePosition()
    local point, _, rel, x, y = main:GetPoint(1)
    if point then M.db.point = { point, "UIParent", rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) } end
end

local function Skin(b, size)
    b:SetSize(size, size)
    if not b.aioSkin then
        b.aioSkin = true
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.border = b:CreateTexture(nil, "BACKGROUND")
        b.border:SetTexture(Style.WHITE)
        b.border:SetPoint("TOPLEFT", -1, 1)
        b.border:SetPoint("BOTTOMRIGHT", 1, -1)
        b.border:SetVertexColor(0, 0, 0, 0.9)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.15)
    end
end

local function ShowLast()
    local id = M.db.last
    local _, icon = SpellName(id or BLESSINGS[1])
    main.icon:SetTexture(icon or 135995)
end

local function Build()
    if main then return end
    main = CreateFrame("Button", "AllInOneBlessings", UIParent, "SecureHandlerClickTemplate")
    main:SetFrameStrata("MEDIUM")
    main:SetClampedToScreen(true)
    main:SetMovable(true)
    main:RegisterForClicks("AnyUp")
    Skin(main, M.db.size)

    flyout = CreateFrame("Frame", nil, main, "SecureHandlerStateTemplate")
    flyout:Hide()
    main:SetFrameRef("flyout", flyout)
    -- Opens and closes the list, also in combat.
    main:SetAttribute("_onclick", [[
        local f = self:GetFrameRef("flyout")
        if f:IsShown() then f:Hide() else f:Show() end
    ]])

    main:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["Blessings"], 1, 1, 1)
        GameTooltip:AddLine(L["Click: list of blessings · Alt + drag: move"], 0.6, 0.6, 0.6)
        if InCombatLockdown() then GameTooltip:AddLine(L["Changes take effect after combat."], 0.6, 0.6, 0.6) end
        GameTooltip:Show()
    end)
    main:SetScript("OnLeave", GameTooltip_Hide)
    Style.AltDrag(main, main, SavePosition)
end

local function SpellButton(i)
    local b = buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, flyout, "SecureActionButtonTemplate")
    b:RegisterForClicks("AnyUp", "AnyDown")
    b:SetAttribute("type", "spell")
    b.cd = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
    b.cd:SetAllPoints()
    -- Close the list after the click (secure, so in combat too).
    SecureHandlerWrapScript(b, "OnClick", main, "", [[
        if self:GetAttribute("aioClose") then self:GetParent():Hide() end
    ]])
    b:HookScript("OnClick", function(self)
        M.db.last = self.spellID
        ShowLast()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if self.spellID then GameTooltip:SetSpellByID(self.spellID) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    buttons[i] = b
    return b
end

local function UpdateCooldowns()
    for _, b in ipairs(buttons) do
        if b:IsShown() and b.spellName then
            local start, dur = SpellCooldown(b.spellName)
            if start and dur and dur > 1.5 then b.cd:SetCooldown(start, dur) else b.cd:Clear() end
        end
    end
end

local OFFSET = {
    UP    = { "BOTTOM", "TOP", 0, 1 },
    DOWN  = { "TOP", "BOTTOM", 0, -1 },
    LEFT  = { "RIGHT", "LEFT", -1, 0 },
    RIGHT = { "LEFT", "RIGHT", 1, 0 },
}

function M:Place()
    if not main or InCombatLockdown() then return end
    local p = self.db.point or defaults.point
    main:ClearAllPoints()
    main:SetPoint(p[1], UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
end

function M:Layout()
    if not main then return end
    if InCombatLockdown() then self.pending = true return end
    self.pending = nil
    local db = self.db
    Skin(main, db.size)
    local list = {}
    for _, id in ipairs(BLESSINGS) do if Known(id) then list[#list + 1] = id end end
    if db.greater then
        for _, id in ipairs(GREATER) do if Known(id) then list[#list + 1] = id end end
    end
    local o = OFFSET[db.direction] or OFFSET.UP
    local size, gap = db.size - 4, 3
    local prev = main
    for i, id in ipairs(list) do
        local b = SpellButton(i)
        local name, icon = SpellName(id)
        b.spellID, b.spellName = id, name
        b:SetAttribute("spell", name)
        b:SetAttribute("aioClose", db.close and true or nil)
        Skin(b, size)
        b.icon:SetTexture(icon)
        b:ClearAllPoints()
        b:SetPoint(o[1], prev, o[2], o[3] * gap, o[4] * gap)
        b:Show()
        prev = b
    end
    for i = #list + 1, #buttons do buttons[i]:Hide() end
    flyout:SetAllPoints(main)
    ShowLast()
    UpdateCooldowns()
    main:SetShown(#list > 0)
end

function M:OnEnable()
    if not IsPaladin() then return end
    if InCombatLockdown() then self.pending = true return end
    Build()
    self:Place()
    self:Layout()
end

function M:OnDisable()
    if main and not InCombatLockdown() then main:Hide(); flyout:Hide() end
end

function M:OnSettingChanged()
    if not main then return end
    self:Place()
    self:Layout()
end

local function Relayout() if M.enabled and main then M:Layout() end end
M:On("SPELLS_CHANGED", Relayout)
M:On("LEARNED_SPELL_IN_TAB", Relayout)
M:On("SPELL_UPDATE_COOLDOWN", UpdateCooldowns)
M:On("PLAYER_REGEN_ENABLED", function()
    if M.pending then
        if not main then M:OnEnable() else M:Layout() end
    end
end)
