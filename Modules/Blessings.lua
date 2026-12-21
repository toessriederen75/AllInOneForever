-- AllInOne: paladin spell menus – one for blessings, one for seals. Each is
-- one button; a click opens a list of every spell of that kind you know, a
-- click on one casts it (blessings on your target, on yourself without a
-- friendly target, as the game does; seals on yourself). The button shows
-- the menu's own symbol. Alt + drag moves it.
--
-- Which spells: a list of the known ones, plus every spell in your spell
-- book whose name begins like them ("Seal …", "Siegel …"), so seals or
-- blessings the client adds (WoW Forever) are found too.
--
-- All buttons are the game's secure buttons, so the lists open and cast in
-- combat too. They are rebuilt when you learn a spell (out of combat).
--
-- Cost: nothing for other classes; for paladins a handful of buttons and a
-- cooldown update when spell cooldowns change.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style

-- Cooldown spiral. On the newer client the times can be protected values,
-- which can't be compared: they go to the spiral unchecked (it can show
-- them), and nothing breaks if it can't.
local function ShowCooldown(cd, start, dur, on)
    local secret = _G.issecretvalue
    if secret and (secret(start) or secret(dur) or secret(on)) then
        if not pcall(cd.SetCooldown, cd, start, dur) then cd:Clear() end
        return
    end
    if start and dur and dur > 1.5 and on ~= 0 then cd:SetCooldown(start, dur) else cd:Clear() end
end

if GetLocale() == "deDE" then
    L["Blessing menu"]          = "Segen-Menü"
    L["Paladin: all blessings behind one button."] = "Paladin: alle Segen hinter einem Knopf."
    L["Paladins only. One button opens a list of every blessing you know; a click on one casts it on your target. The button shows the menu's symbol. Hold Alt and drag it to move it."] =
        "Nur für Paladine. Ein Knopf öffnet eine Liste aller Segen, die du kennst; ein Klick darauf wirkt ihn auf dein Ziel. Der Knopf zeigt das Symbol des Menüs. Mit gedrückter Alt-Taste verschiebst du ihn."
    L["Seal menu"]              = "Siegel-Menü"
    L["Paladin: all seals behind one button."] = "Paladin: alle Siegel hinter einem Knopf."
    L["Paladins only. One button opens a list of every seal you know; a click on one casts it. The button shows the menu's symbol. Hold Alt and drag it to move it."] =
        "Nur für Paladine. Ein Knopf öffnet eine Liste aller Siegel, die du kennst; ein Klick darauf wirkt es. Der Knopf zeigt das Symbol des Menüs. Mit gedrückter Alt-Taste verschiebst du ihn."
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
    L["Seals"]                  = "Siegel"
    L["Click: open the list · Alt + drag: move"] = "Klick: Liste öffnen · Alt + Ziehen: verschieben"
    L["Changes take effect after combat."] = "Änderungen gelten nach dem Kampf."
    L["Button shows the spell used last"] = "Knopf zeigt den zuletzt benutzten Zauber"
    L["Teleport menu"]          = "Teleport-Menü"
    L["Portal menu"]            = "Portal-Menü"
    L["Teleports"]              = "Teleports"
    L["Portals"]                = "Portale"
    L["Mage: all teleports behind one button."] = "Magier: alle Teleports hinter einem Knopf."
    L["Mage: all portals behind one button."]   = "Magier: alle Portale hinter einem Knopf."
    L["Mages only. One button opens a list of every teleport you know; a click on one casts it. The button shows the menu's symbol. Hold Alt and drag it to move it."] =
        "Nur für Magier. Ein Knopf öffnet eine Liste aller Teleports, die du kennst; ein Klick darauf wirkt ihn. Der Knopf zeigt das Symbol des Menüs. Mit gedrückter Alt-Taste verschiebst du ihn."
    L["Mages only. One button opens a list of every portal you know; a click on one opens it for your group. The button shows the menu's symbol. Hold Alt and drag it to move it."] =
        "Nur für Magier. Ein Knopf öffnet eine Liste aller Portale, die du kennst; ein Klick darauf öffnet es für deine Gruppe. Der Knopf zeigt das Symbol des Menüs. Mit gedrückter Alt-Taste verschiebst du ihn."
end

local function IsClass(want)
    local _, class = UnitClass("player")
    return class == (want or "PALADIN")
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

--- Every spell in your spell book: list of { name, spellID }, ranks merged.
local function SpellBook()
    local out, seen = {}, {}
    local function add(name, id)
        if not name or not id then return end
        if seen[name] then out[seen[name]][2] = id   -- a higher rank comes later
        else out[#out + 1] = { name, id }; seen[name] = #out end
    end
    local SB = C_SpellBook
    if SB and SB.GetNumSpellBookSkillLines and SB.GetSpellBookSkillLineInfo and SB.GetSpellBookItemInfo then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or 0
        for line = 1, SB.GetNumSpellBookSkillLines() do
            local info = SB.GetSpellBookSkillLineInfo(line)
            if info then
                for i = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    local item = SB.GetSpellBookItemInfo(i, bank)
                    if item and item.spellID and not item.isPassive and not item.isOffSpec then add(item.name, item.spellID) end
                end
            end
        end
    elseif GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        local book = _G.BOOKTYPE_SPELL or "spell"
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, num = GetSpellTabInfo(tab)
            for i = offset + 1, offset + num do
                local name = GetSpellBookItemName(i, book)
                local _, id = GetSpellBookItemInfo(i, book)
                add(name, id)
            end
        end
    end
    return out
end

local OFFSET = {
    UP    = { "BOTTOM", "TOP", 0, 1 },
    DOWN  = { "TOP", "BOTTOM", 0, -1 },
    LEFT  = { "RIGHT", "LEFT", -1, 0 },
    RIGHT = { "LEFT", "RIGHT", 1, 0 },
}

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

-- ---------------------------------------------------------------------------
-- One menu (blessings or seals)
-- ---------------------------------------------------------------------------

local function NewMenu(key, spec)
    local defaults = {
        close = true, direction = "UP", size = 40, last = nil, greater = true, showLast = false,
        point = spec.point,
    }
    local options = {}
    if spec.greater then
        options[#options + 1] = { type = "toggle", key = "greater", label = L["Greater blessings"], half = true }
    end
    options[#options + 1] = { type = "toggle", key = "close", label = L["Close the list after casting"], half = true }
    options[#options + 1] = { type = "toggle", key = "showLast", label = L["Button shows the spell used last"], half = true }
    options[#options + 1] = { type = "select", key = "direction", label = L["List opens"], width = 140, values = {
        { value = "UP", label = L["Up"] }, { value = "DOWN", label = L["Down"] },
        { value = "LEFT", label = L["Left"] }, { value = "RIGHT", label = L["Right"] } } }
    options[#options + 1] = { type = "slider", key = "size", label = L["Button size"], min = 28, max = 56, step = 2 }
    options[#options + 1] = { type = "button", label = L["Reset position"], func = function(m)
        m.db.point = nil; AIO.CopyDefaults(m.db, defaults); m:Place()
    end }

    local M = AIO:NewModule(key, {
        title = spec.title, short = spec.short, desc = spec.desc,
        category = spec.category or "paladin", default = true, defaults = defaults, options = options,
    })

    local main, flyout
    local buttons = {}

    local function SavePosition()
        local point, _, rel, x, y = main:GetPoint(1)
        if point then M.db.point = { point, "UIParent", rel, math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) } end
    end

    -- The button shows one fixed symbol for the menu (or, if chosen, the
    -- spell used last).
    local function ShowLast()
        local icon = spec.icon
        if M.db.showLast then
            local _, last = SpellName(M.db.last or spec.spells[1])
            icon = last or icon
        end
        main.icon:SetTexture(icon)
    end

    --- The spells to list, in order: the known ones of our list, then the
    --- spell book's others that begin the same way.
    local function List()
        local list, have = {}, {}
        local function add(id, name)
            name = name or SpellName(id)
            if name and not have[name] then have[name] = true; list[#list + 1] = id end
        end
        for _, id in ipairs(spec.spells) do if Known(id) then add(id) end end
        if spec.greater and M.db.greater then
            for _, id in ipairs(spec.greater) do if Known(id) then add(id) end end
        end
        -- First word of the spell names ("Seal", "Siegel", "Blessing", "Segen").
        local prefix = SpellName(spec.spells[1])
        prefix = prefix and prefix:match("^(%S+)%s")
        if prefix then
            for _, s in ipairs(SpellBook()) do
                if s[1]:sub(1, #prefix + 1) == prefix .. " " then add(s[2], s[1]) end
            end
        end
        return list
    end

    local function Build()
        if main then return end
        main = CreateFrame("Button", "AllInOne" .. key, UIParent, "SecureHandlerClickTemplate")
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
            GameTooltip:SetText(spec.name, 1, 1, 1)
            GameTooltip:AddLine(L["Click: open the list · Alt + drag: move"], 0.6, 0.6, 0.6)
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
        if spec.self then b:SetAttribute("unit", "player") end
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
                ShowCooldown(b.cd, start, dur)
            end
        end
    end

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
        local list = List()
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
        if not IsClass(spec.class) then return end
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
    return M
end

-- ---------------------------------------------------------------------------
-- The two menus
-- ---------------------------------------------------------------------------

NewMenu("blessings", {
    title = L["Blessing menu"], name = L["Blessings"],
    short = L["Paladin: all blessings behind one button."],
    desc  = L["Paladins only. One button opens a list of every blessing you know; a click on one casts it on your target. The button shows the menu's symbol. Hold Alt and drag it to move it."],
    icon  = "Interface\\Icons\\Spell_Holy_GreaterBlessingofKings",
    point = { "CENTER", "UIParent", "CENTER", -260, -160 },
    -- Rank 1 of each; the name casts the highest rank you know.
    spells = { 20217, 19740, 19742, 1038, 19977, 20911, 1022, 1044, 6940 },
    greater = { 25898, 25782, 25894, 25895, 25890, 25899 },
})

NewMenu("seals", {
    title = L["Seal menu"], name = L["Seals"],
    short = L["Paladin: all seals behind one button."],
    desc  = L["Paladins only. One button opens a list of every seal you know; a click on one casts it. The button shows the menu's symbol. Hold Alt and drag it to move it."],
    icon  = "Interface\\Icons\\Spell_Holy_RighteousnessAura",
    self  = true,
    point = { "CENTER", "UIParent", "CENTER", -210, -160 },
    -- Righteousness, Crusader, Command, Justice, Light, Wisdom, Blood, Vengeance, Martyr
    spells = { 20154, 21082, 20375, 20164, 20165, 20166, 31892, 31801, 348700 },
})

-- Mage: teleports and portals. Stormwind, Ironforge, Darnassus, Exodar,
-- Theramore, Shattrath (Alliance); Orgrimmar, Undercity, Thunder Bluff,
-- Silvermoon, Stonard, Shattrath (Horde). Only the known ones are listed;
-- the spell book adds any others that begin the same way.
NewMenu("teleports", {
    title = L["Teleport menu"], name = L["Teleports"],
    short = L["Mage: all teleports behind one button."],
    desc  = L["Mages only. One button opens a list of every teleport you know; a click on one casts it. The button shows the menu's symbol. Hold Alt and drag it to move it."],
    icon  = "Interface\\Icons\\INV_Misc_Rune_06", class = "MAGE", category = "mage", self = true,
    point = { "CENTER", "UIParent", "CENTER", -260, -160 },
    spells = { 3561, 3562, 3565, 32271, 49359, 33690, 3567, 3563, 3566, 32272, 49358, 35715 },
})

NewMenu("portals", {
    title = L["Portal menu"], name = L["Portals"],
    short = L["Mage: all portals behind one button."],
    desc  = L["Mages only. One button opens a list of every portal you know; a click on one opens it for your group. The button shows the menu's symbol. Hold Alt and drag it to move it."],
    icon  = "Interface\\Icons\\INV_Misc_Rune_08", class = "MAGE", category = "mage", self = true,
    point = { "CENTER", "UIParent", "CENTER", -210, -160 },
    spells = { 10059, 11416, 11419, 32266, 49360, 33691, 11417, 11418, 11420, 32267, 49361, 35717 },
})
