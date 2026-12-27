-- AllInOne: the options window.
--
-- One list of topics on the left, sorted by what you are doing in the game.
-- On the right one line per module: name, one sentence, switch. A click on a
-- line opens its settings right below it: first the few that matter most, the
-- others behind "More settings". Search and filter look through every topic.
--
-- The settings are drawn from each module's `options` list:
--
--   { type = "header", label = "..." }
--   { type = "text",   label = "..." }                        -- a paragraph
--   { type = "toggle", key = "x", label = "...", desc = "..." }
--   { type = "slider", key = "x", label = "...", min = 0, max = 10, step = 1, format = fn }
--   { type = "select", key = "x", label = "...", values = { { value = v, label = "..." }, ... } }
--   { type = "input",  key = "x", label = "...", numeric = true, width = 120 }
--   { type = "button", label = "...", func = function(M) end }
--   { type = "custom", build = function(parent, width, M) return height end }
--
-- Instead of `key`, an entry may carry get = function() and set = function(v)
-- to store its value anywhere. `disabled = function(M) return bool end` greys
-- an entry out. `half = true` puts two entries side by side.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style
local C = Style.color

local panel

if GetLocale() == "deDE" then
    L["Merchants & mail"]   = "Händler & Post"
    L["Maps & gathering"]   = "Karte & Sammeln"
    L["Combat"]             = "Kampf"
    L["Buffs"]              = "Buffs"
    L["Display & chat"]     = "Anzeige & Chat"
    L["My class"]           = "Meine Klasse"
    L["More settings"]      = "Weitere Einstellungen"
    L["Fewer settings"]     = "Weniger Einstellungen"
    L["No further settings."] = "Keine weiteren Einstellungen."
    L["All modules"]        = "Alle Module"
    L["Only active"]        = "Nur aktive"
    L["Only switched off"]  = "Nur ausgeschaltete"
    L["%d of %d active"]    = "%d von %d aktiv"
    L["Search results"]     = "Suchergebnisse"
    L["Setting: %s"]        = "Einstellung: %s"
    L["Paused: %s takes care of this."] = "Pausiert: %s übernimmt das."
    L["New"]                = "Neu"
    L["Move elements"]      = "Elemente verschieben"
    L["Shows everything you can move on the screen at once."] = "Zeigt alles, was du auf dem Bildschirm verschieben kannst, auf einmal."
    L["Transfer settings"]  = "Einstellungen übertragen"
    L["Copies your settings as text to another computer."] = "Bringt deine Einstellungen als Text auf einen anderen Computer."
end

-- ---------------------------------------------------------------------------
-- Value access
-- ---------------------------------------------------------------------------

local function Getter(m, e)
    if e.get then return e.get end
    return function() return m.db[e.key] end
end

local function Setter(m, e)
    return function(v)
        if e.set then e.set(v) else m.db[e.key] = v end
        AIO:SettingChanged(m, e.key, v)
        if panel then panel:RefreshPage() end
    end
end

-- ---------------------------------------------------------------------------
-- One setting
-- ---------------------------------------------------------------------------

local function Paragraph(parent, text, width, color)
    local fs = Style.Text(parent, 12, color or C.muted)
    fs:SetWidth(width)
    fs:SetWordWrap(true)
    fs:SetText(text)
    return fs, math.ceil(fs:GetStringHeight() or 14)
end

local function BuildEntry(parent, m, e, width)
    local kind = e.type
    if kind == "header" then
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(width, 30)
        local t = Style.Text(f, 13, C.accent)
        t:SetPoint("BOTTOMLEFT", 0, 6)
        t:SetText(e.label)
        local line = Style.Line(f)
        line:SetPoint("BOTTOMLEFT")
        line:SetPoint("BOTTOMRIGHT")
        return f, 30
    elseif kind == "text" then
        local f = CreateFrame("Frame", nil, parent)
        local fs, h = Paragraph(f, e.label, width)
        fs:SetPoint("TOPLEFT")
        f:SetSize(width, h + 2)
        return f, h + 2
    elseif kind == "toggle" then
        local f = Style.Check(parent, e.label, Getter(m, e), Setter(m, e), e.desc)
        if e.disabled then f.disabledFn = function() return e.disabled(m) end end
        return f, 22
    elseif kind == "slider" then
        local f = Style.Slider(parent, e.label, e.min, e.max, e.step or 1, Getter(m, e), Setter(m, e), e.format)
        f:SetWidth(math.min(width, 300))
        return f, 40
    elseif kind == "select" then
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(width, 46)
        local t = Style.Text(f, 12)
        t:SetPoint("TOPLEFT")
        t:SetText(e.label)
        local dd = Style.Dropdown(f, e.width or 220, e.values, Getter(m, e), Setter(m, e))
        dd:SetPoint("TOPLEFT", 0, -18)
        f:SetScript("OnShow", function() dd:Update() end)
        return f, 46
    elseif kind == "input" then
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(width, 46)
        local t = Style.Text(f, 12)
        t:SetPoint("TOPLEFT")
        t:SetText(e.label)
        local box = Style.Edit(f, e.width or 220, e.placeholder)
        box:SetPoint("TOPLEFT", 0, -18)
        if e.numeric then box:SetNumeric(true) end
        local get, set = Getter(m, e), Setter(m, e)
        f:SetScript("OnShow", function() box:SetText(tostring(get() or "")) end)
        local function commit(self)
            local v = self:GetText()
            if e.numeric then v = tonumber(v) or 0 end
            set(v)
        end
        box:SetScript("OnEnterPressed", function(self) commit(self); self:ClearFocus() end)
        box:HookScript("OnEditFocusLost", commit)
        return f, 46
    elseif kind == "button" then
        local b = Style.Button(parent, e.label, e.width or 180, 22, function() e.func(m) end)
        b.tip = e.desc
        return b, 26
    elseif kind == "custom" then
        local f = CreateFrame("Frame", nil, parent)
        local h = e.build(f, width, m) or 20
        f:SetSize(width, h)
        return f, h
    end
end

-- ---------------------------------------------------------------------------
-- What goes where
-- ---------------------------------------------------------------------------

local ICONS = "Interface\\Icons\\"
local TOPICS = {
    { key = "bags",     label = L["Bags & Bank"],      icon = ICONS .. "INV_Misc_Bag_08",
      "bags", "bagsInventory", "bagsBank", "bagsGuild" },
    { key = "merchant", label = L["Merchants & mail"], icon = ICONS .. "INV_Misc_Coin_01",
      "junk", "repair", "restock", "mail" },
    { key = "quests",   label = L["Quests"],           icon = ICONS .. "INV_Misc_Book_09",
      "questauto", "gossip", "questtracker", "questdone", "questturnin", "sparkle" },
    { key = "maps",     label = L["Maps & gathering"], icon = ICONS .. "INV_Misc_Map_01",
      "travel", "mapinfo", "mapreveal", "sparkles" },
    { key = "combat",   label = L["Combat"],           icon = ICONS .. "Ability_DualWield",
      "threatplates", "dotplates", "gtfo", "spellranks" },
    { key = "buffs",    label = L["Buffs"],            icon = ICONS .. "Spell_Holy_WordFortitude",
      "buffs", "wellfed", "consumables", "buffminutes" },
    { key = "display",  label = L["Display & chat"],   icon = ICONS .. "INV_Misc_Spyglass_02",
      "infobar", "tooltip", "chat", "buttonbag", "playerborder", "errors", "loot", "automation" },
    { key = "class",    label = L["My class"],         icon = ICONS .. "INV_Misc_Book_11" },
}

-- The settings shown first, for modules with many: option keys, English
-- labels, or "customN" for the Nth hand-built entry. Modules not listed here
-- show everything when they have few settings, else the first ones.
local FEW = 6
local MAIN = {
    bags         = { "Changes here take effect after a /reload.", "Replace the default bags", "Replace the default bank",
                     "Quality borders", "Item counts in tooltips", "Lock window positions" },
    restock      = { "custom1", "report", "ammo" },
    questauto    = { "accept", "turnin", "skipTrivial", "bestReward", "modifier" },
    questtracker = { "hideBlizzard", "follow", "zoneFirst", "items", "height" },
    buffs        = { "locked", "combat", "threshold", "size" },
    consumables  = { "instanceOnly", "locked", "threshold", "scale" },
    wellfed      = { "showWhileFed", "notPvP", "warn", "size" },
    furyreminder = { "showWhileFed", "protOnly", "warn", "size" },
    infobar      = { "locked", "clock", "gold", "durability", "bags", "xp" },
    tooltip      = { "itemID", "sellPrice", "itemLevel", "classNames", "anchorCursor" },
    buttonbag    = { "lock", "columns", "closeOnClick", "closeOnLeave" },
    chat         = { "shortNames", "urls", "whisperSound", "keepHistory", "Search chat history" },
    gtfo         = { "volume", "channel", "s1", "fatigue", "drowning", "afk" },
    mapinfo      = { "levels", "instances", "flights", "arrows", "size" },
    sparkles     = { "custom1", "custom2", "custom3", "custom4", "custom5", "custom6", "ownProfessions" },
}

-- Other words people search for.
local WORDS = {
    threatplates = "aggro threat bedrohung nameplate plakette",
    dotplates    = "dot nameplate plakette",
    mail         = "post mail briefkasten",
    junk         = "grau grey schrott",
    sparkles     = "kräuter erz herb ore funkeln",
    buffminutes  = "timer dauer duration",
    gtfo         = "feuer fire alarm",
}

--- Topics with the modules this character has; anything not listed above
--- lands under its class or under "Display & chat", so nothing gets lost.
local function BuildTopics()
    local shown, classCat = {}, {}
    for _, cat in ipairs(AIO.categories) do shown[cat.key] = true end
    for _, sec in ipairs(AIO.sections) do
        if sec.class then
            classCat[sec.key] = true
            TOPICS[#TOPICS].icon = sec.icon
        end
    end
    local placed, byKey = {}, {}
    for _, t in ipairs(TOPICS) do
        t.modules = {}
        byKey[t.key] = t
        for _, key in ipairs(t) do
            local m = AIO.modules[key]
            if m and shown[m.category] then
                t.modules[#t.modules + 1] = m
                placed[key] = true
            end
        end
    end
    for _, key in ipairs(AIO.moduleOrder) do
        local m = AIO.modules[key]
        if not placed[key] and shown[m.category] then
            local list = byKey[classCat[m.category] and "class" or "display"].modules
            list[#list + 1] = m
        end
    end
    local out = {}
    for _, t in ipairs(TOPICS) do
        if #t.modules > 0 then out[#out + 1] = t end
    end
    return out
end

local function IsDecor(e) return e.type == "header" or e.type == "text" end

--- Splits a module's settings into the main ones and the rest.
local function Split(m)
    local options, main, rest = m.options or {}, {}, {}
    local real = 0
    for _, e in ipairs(options) do if not IsDecor(e) then real = real + 1 end end
    if real <= FEW then return options, rest end
    local want = MAIN[m.key]
    if want then
        local set = {}
        for _, k in ipairs(want) do set[k] = true; set[L[k]] = true end
        local custom = 0
        for _, e in ipairs(options) do
            if e.type == "custom" then custom = custom + 1 end
            local hit = (e.key and set[e.key]) or (e.label and set[e.label] and e.type ~= "header")
                or (e.type == "custom" and set["custom" .. custom])
            local list = hit and main or rest
            list[#list + 1] = e
        end
    else
        local n = 0
        for _, e in ipairs(options) do
            if not IsDecor(e) then n = n + 1 end
            local list = (n <= FEW - 1 and not IsDecor(e)) and main or rest
            list[#list + 1] = e
        end
    end
    -- A heading whose settings all moved up is left out.
    local clean = {}
    for i, e in ipairs(rest) do
        local keep = e.type ~= "header"
        if not keep then
            for j = i + 1, #rest do
                if rest[j].type == "header" then break end
                if rest[j].type ~= "text" then keep = true break end
            end
        end
        if keep then clean[#clean + 1] = e end
    end
    return main, clean
end

-- ---------------------------------------------------------------------------
-- Search
-- ---------------------------------------------------------------------------

local function Fold(s)
    return (s:lower():gsub("Ä", "ä"):gsub("Ö", "ö"):gsub("Ü", "ü"):gsub("%-", " "))
end

local texts = {}
local function SearchText(m)
    local t = texts[m.key]
    if not t then
        local parts = { m.title or m.key, m.pageTitle or "", m.short or "", m.desc or "", WORDS[m.key] or "" }
        for _, e in ipairs(m.options or {}) do
            if type(e.label) == "string" then parts[#parts + 1] = e.label end
            if type(e.desc) == "string" then parts[#parts + 1] = e.desc end
        end
        t = Fold(table.concat(parts, "\n"))
        texts[m.key] = t
    end
    return t
end

local function Matches(text, words)
    for _, w in ipairs(words) do
        if not text:find(w, 1, true) then return false end
    end
    return true
end

--- The setting of a module that matches, if any (named in the result line).
local function MatchingEntry(m, words)
    for _, e in ipairs(m.options or {}) do
        if e.type ~= "text" and type(e.label) == "string" and Matches(Fold(e.label), words) then return e end
    end
end

-- ---------------------------------------------------------------------------
-- The window
-- ---------------------------------------------------------------------------

local W, H, NAV_W = 860, 600, 190
local HEAD_H, PAD = 46, 14

-- Modules that came with an update are marked "New" until they are clicked
-- (Core.lua finds them when the settings are loaded).
local function IsNew(key)
    local list = AIO.settings.newModules
    return list ~= nil and list[key] == true
end

local function Seen(key)
    if not IsNew(key) then return end
    AIO.settings.newModules[key] = nil
    if panel then panel:RefreshNav() end
end

local function IsOn(m) return m.alwaysOn or (m.db and m.db.enabled) or false end

--- Lays entries out below each other (half-width ones in pairs) in a frame.
local function BuildGroup(parent, m, entries, width)
    local g = CreateFrame("Frame", nil, parent)
    g.entries = {}
    local y, col, rowH = 0, 0, 0
    for _, e in ipairs(entries) do
        local w = e.half and math.floor((width - 16) / 2) or width
        local f, h = BuildEntry(g, m, e, w)
        if f then
            if e.half and col == 1 then
                f:SetPoint("TOPLEFT", w + 16, -y)
                y = y + math.max(rowH, h) + 8
                col = 0
            else
                if col == 1 then y = y + rowH + 8; col = 0 end
                f:SetPoint("TOPLEFT", 0, -y)
                if e.half then col, rowH = 1, h else y = y + h + 8 end
            end
            f.entry = e
            g.entries[#g.entries + 1] = f
        end
    end
    if col == 1 then y = y + rowH + 8 end
    g:SetSize(width, math.max(y, 1))
    -- While the module is off its settings take no clicks.
    if not m.alwaysOn then
        local b = CreateFrame("Frame", nil, g)
        b:SetAllPoints()
        b:SetFrameLevel((g:GetFrameLevel() or 1) + 50)
        b:EnableMouse(true)
        b:Hide()
        g.blocker = b
    end
    return g
end

local function RefreshGroup(g, m)
    if not g then return end
    local off = not IsOn(m)
    if g.blocker then g.blocker:SetShown(off) end
    for _, f in ipairs(g.entries) do
        f.pageOff = off
        if f.Update then f:Update() end
        local e = f.entry
        local dim = off or (e.disabled and e.type ~= "toggle" and e.disabled(m))
        f:SetAlpha(dim and 0.4 or 1)
    end
end

--- The settings under a module's line, built the first time it is opened.
local function BuildDetail(row, width)
    local m = row.module
    local d = CreateFrame("Frame", nil, row)
    d:SetPoint("TOPLEFT", 0, -HEAD_H)
    d:SetWidth(width)
    Style.Inset(d, C.panel2, C.line)
    local inner = width - 2 * PAD
    local main, rest = Split(m)
    d.hasRest = #rest > 0
    if #main > 0 then
        d.main = BuildGroup(d, m, main, inner)
        d.main:SetPoint("TOPLEFT", PAD, -PAD)
    else
        d.none = Style.Text(d, 12, C.muted)
        d.none:SetPoint("TOPLEFT", PAD, -PAD)
        d.none:SetText(L["No further settings."])
    end
    if d.hasRest then
        d.restEntries = rest
        d.more = Style.Button(d, L["More settings"], 180, 22, function()
            d.open = not d.open
            panel:Layout()
            panel:RefreshPage()
            panel:Reveal(row)
        end)
    end
    function d:Arrange()
        local y = PAD + (self.main and self.main:GetHeight() or 20)
        if self.more then
            if self.open and not self.rest then
                self.rest = BuildGroup(self, m, self.restEntries, inner)
            end
            self.more:SetLabel(self.open and L["Fewer settings"] or L["More settings"])
            self.more:ClearAllPoints()
            self.more:SetPoint("TOPLEFT", PAD, -(y + 2))
            y = y + 34
            if self.rest then
                self.rest:SetShown(self.open and true or false)
                if self.open then
                    self.rest:ClearAllPoints()
                    self.rest:SetPoint("TOPLEFT", PAD, -y)
                    y = y + self.rest:GetHeight()
                end
            end
        end
        self:SetHeight(y + PAD - 6)
        return y + PAD - 6
    end
    row.detail = d
    return d
end

local function BuildRow(m, parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row.module = m
    row:SetWidth(width)
    local head = CreateFrame("Button", nil, row)
    head:SetPoint("TOPLEFT")
    head:SetSize(width, HEAD_H - 4)
    Style.Inset(head, C.panel, C.line)
    row.head = head

    head.name = Style.Text(head, 13)
    head.name:SetPoint("TOPLEFT", 12, -7)
    head.name:SetPoint("RIGHT", -92, 0)
    head.name:SetWordWrap(false)
    head.name:SetText(m.pageTitle or m.title or m.key)
    head.new = Style.Text(head, 11, C.good)
    head.new:SetPoint("LEFT", head, "TOPLEFT", 12 + math.min((head.name:GetStringWidth() or 0) + 10, width - 150), -14)
    head.new:SetText(L["New"])
    head.sub = Style.Text(head, 11, C.muted)
    head.sub:SetPoint("TOPLEFT", 12, -24)
    head.sub:SetPoint("RIGHT", -92, 0)
    head.sub:SetWordWrap(false)

    head.arrow = head:CreateTexture(nil, "ARTWORK")
    head.arrow:SetSize(12, 12)
    head.arrow:SetPoint("RIGHT", -64, 0)
    head.arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
    head.arrow:SetVertexColor(unpack(C.muted))

    if not m.alwaysOn then
        row.switch = Style.Switch(head, function() return m.db.enabled end, function(v)
            Seen(m.key)
            AIO:SetModuleEnabled(m.key, v)
            panel:RefreshPage()
        end)
        row.switch:SetPoint("RIGHT", -12, 0)
    end

    head:SetScript("OnEnter", function(self)
        Style.SetBorder(self, unpack(C.accent))
        if m.desc then
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
            GameTooltip:SetText(m.pageTitle or m.title or m.key, 1, 0.82, 0)
            GameTooltip:AddLine(m.desc, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    head:SetScript("OnLeave", function(self)
        Style.SetBorder(self, unpack(C.line))
        GameTooltip_Hide()
    end)
    head:SetScript("OnClick", function()
        GameTooltip_Hide()
        Seen(m.key)
        panel.open = panel.open ~= m.key and m.key or nil
        panel:Layout()
        panel:RefreshPage()
        if panel.open then panel:Reveal(row) end
    end)

    --- Texts and switch; `topic` is named only in search results.
    function row:Refresh()
        local on = IsOn(m)
        local sub = m.short or m.desc or ""
        if m.blockedBy then
            sub = "|cffff8040" .. L["Paused: %s takes care of this."]:format(m.blockedBy) .. "|r"
        elseif self.hit then
            sub = self.topic.label .. "  ·  " .. L["Setting: %s"]:format(self.hit.label)
        elseif self.searching then
            sub = self.topic.label .. "  ·  " .. sub
        end
        head.sub:SetText(sub)
        head.name:SetTextColor(unpack(on and C.text or C.muted))
        if self.switch then self.switch:Update() end
        head.new:SetShown(IsNew(m.key))
        local d = self.detail
        if d and d:IsShown() then
            RefreshGroup(d.main, m)
            if d.open then RefreshGroup(d.rest, m) end
        end
    end
    return row
end

local function Build()
    panel = Style.Window("AllInOneOptions", W, H, AIO.title)
    panel:SetFrameStrata("DIALOG")
    panel:SetPoint("CENTER")
    local E = Style.edge
    local TOP = Style.blizzard and -40 or -34
    if Style.blizzard then Style.Portrait(panel, "Interface\\AddOns\\" .. ADDON .. "\\Media\\logo") end
    local ver = Style.Text(panel.titleBar, 11, C.muted)
    ver:SetPoint("LEFT", panel.titleText, "RIGHT", 8, 0)
    ver:SetText("v" .. AIO.version)
    local reload = Style.Button(panel.titleBar, L["Reload UI"], 90, 18, function() ReloadUI() end)
    reload:SetPoint("RIGHT", panel.close, "LEFT", -8, 0)
    reload.tip = L["Reloads the interface (/reload)."]

    panel.topics = BuildTopics()
    panel.topic = panel.topics[1]
    panel.show, panel.words, panel.rows, panel.list = "all", {}, {}, {}

    -- Topics
    local nav = CreateFrame("Frame", nil, panel)
    nav:SetPoint("TOPLEFT", E, TOP)
    nav:SetPoint("BOTTOMLEFT", E, E)
    nav:SetWidth(NAV_W)
    Style.Inset(nav, C.panel, C.line)
    panel.navRows = {}
    for i, t in ipairs(panel.topics) do
        local b = CreateFrame("Button", nil, nav)
        b:SetHeight(34)
        b:SetPoint("TOPLEFT", 2, -10 - (i - 1) * 36)
        b:SetPoint("RIGHT", -2, 0)
        b.hl = b:CreateTexture(nil, "BACKGROUND")
        b.hl:SetTexture(Style.WHITE)
        b.hl:SetAllPoints()
        b.hl:SetVertexColor(unpack(C.hover))
        if Style.blizzard then Style.Gradient(b.hl, { 0.46, 0.35, 0.12, 0.9 }, { 0.24, 0.17, 0.06, 0.9 }) end
        b.hl:Hide()
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(20, 20)
        b.icon:SetPoint("LEFT", 12, 0)
        b.icon:SetTexture(t.icon)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.text = Style.Text(b, 13)
        b.text:SetPoint("LEFT", 42, 0)
        b.text:SetPoint("RIGHT", -6, 0)
        b.text:SetWordWrap(false)
        b.text:SetText(t.label)
        b.new = Style.Text(b, 10, C.good)
        b.new:SetPoint("RIGHT", -8, 0)
        b.new:SetText(L["New"])
        b.topic = t
        b:SetScript("OnEnter", function(self) self.hl:Show() end)
        b:SetScript("OnLeave", function() panel:RefreshNav() end)
        b:SetScript("OnClick", function() panel:SelectTopic(t) end)
        panel.navRows[i] = b
    end

    -- Tools below the topics
    local transfer = Style.Button(nav, L["Transfer settings"], NAV_W - 20, 24, function() AIO:OpenTransfer() end)
    transfer:SetPoint("BOTTOM", 0, 10)
    transfer.tip = L["Copies your settings as text to another computer."]
    local move = Style.Button(nav, L["Move elements"], NAV_W - 20, 24, function() AIO:MoveMode(true, true) end)
    move:SetPoint("BOTTOM", transfer, "TOP", 0, 6)
    move.tip = L["Shows everything you can move on the screen at once."]

    -- Head of the right side: title, how many are on, filter, search
    local area = CreateFrame("Frame", nil, panel)
    area:SetPoint("TOPLEFT", nav, "TOPRIGHT", 8, 0)
    area:SetPoint("BOTTOMRIGHT", -E, E)
    Style.Inset(area, C.panel, C.line)
    local title = Style.Text(area, 18)
    title:SetPoint("TOPLEFT", 14, -12)
    local count = Style.Text(area, 11, C.muted)
    count:SetPoint("TOPLEFT", 14, -34)
    panel.pageTitle, panel.count = title, count

    local search = Style.Edit(area, 200, L["Search all settings"])
    search:SetPoint("TOPRIGHT", -14, -14)
    search:SetScript("OnTextChanged", function(self)
        local words = {}
        for w in Fold(strtrim(self:GetText() or "")):gmatch("%S+") do words[#words + 1] = w end
        panel.words = words
        panel.open = nil
        panel:Fill()
    end)
    search:HookScript("OnTextChanged", function(self)
        self.hint:SetShown(self:GetText() == "" and not self:HasFocus())
    end)
    search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    panel.search = search

    local filter = Style.Dropdown(area, 150, {
        { value = "all", label = L["All modules"] },
        { value = "on",  label = L["Only active"] },
        { value = "off", label = L["Only switched off"] },
    }, function() return panel.show end, function(v)
        panel.show, panel.open = v, nil
        panel:Fill()
    end)
    panel.filter = filter
    filter:SetPoint("RIGHT", search, "LEFT", -8, 0)

    local scroll = Style.Scroll(area)
    scroll:SetPoint("TOPLEFT", 14, -56)
    scroll:SetPoint("BOTTOMRIGHT", -16, 10)
    panel.scroll = scroll
    panel.rowW = W - NAV_W - 2 * E - 8 - 30 - 4
    panel.empty = Style.Text(scroll.child, 13, C.muted)
    panel.empty:SetPoint("TOPLEFT", 2, -8)
    panel.empty:SetText(L["Nothing found."])

    function panel:RefreshNav()
        for _, b in ipairs(self.navRows) do
            local sel = #self.words == 0 and self.show == "all" and b.topic == self.topic
            local new = false
            for _, m in ipairs(b.topic.modules) do if IsNew(m.key) then new = true end end
            b.new:SetShown(new)
            b.hl:SetShown(sel)
            b.text:SetTextColor(unpack(sel and Style.gold or C.text))
        end
    end

    --- Which lines are listed: the topic's, or the hits of the search.
    function panel:Fill()
        -- A search or a filter goes through every topic.
        local searching = #self.words > 0
        local everywhere = searching or self.show ~= "all"
        for _, row in ipairs(self.list) do row:Hide() end
        wipe(self.list)
        for _, t in ipairs(self.topics) do
            if everywhere or t == self.topic then
                for _, m in ipairs(t.modules) do
                    local on = IsOn(m)
                    local fits = self.show == "all" or (self.show == "on") == (on and true or false)
                    if fits and (not searching or Matches(SearchText(m), self.words)) then
                        local row = self.rows[m.key]
                        if not row then
                            row = BuildRow(m, scroll.child, self.rowW)
                            self.rows[m.key] = row
                        end
                        row.topic, row.searching = t, everywhere
                        row.hit = searching and not Matches(Fold(m.pageTitle or m.title or m.key), self.words)
                            and MatchingEntry(m, self.words) or nil
                        self.list[#self.list + 1] = row
                    end
                end
            end
        end
        self.pageTitle:SetText(searching and L["Search results"]
            or self.show == "on" and L["Only active"] or self.show == "off" and L["Only switched off"]
            or self.topic.label)
        self:RefreshNav()
        self:Layout()
        self:RefreshPage()
        scroll:ScrollToTop()
    end

    --- Puts the lines (and the open one's settings) below each other.
    function panel:Layout()
        local y = 0
        for _, row in ipairs(self.list) do
            local open = self.open == row.module.key
            local h = HEAD_H
            if open then
                local d = row.detail or BuildDetail(row, self.rowW)
                -- Found by a setting further down: show those right away.
                if row.hit and d.hasRest and d.shownHit ~= row.hit then
                    d.shownHit = row.hit
                    for _, e in ipairs(d.restEntries) do if e == row.hit then d.open = true end end
                end
                d:Show()
                h = h + d:Arrange() + 6
            elseif row.detail then
                row.detail:Hide()
            end
            row.head.arrow:SetVertexColor(unpack(open and C.accent or C.muted))
            if row.head.arrow.SetRotation then row.head.arrow:SetRotation(open and 0 or math.pi / 2) end
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", 0, -y)
            row:SetHeight(h)
            row.top, row.bottom = y, y + h
            row:Show()
            y = y + h
        end
        self.empty:SetShown(#self.list == 0)
        scroll.child:SetHeight(math.max(y, 30))
        scroll:UpdateRange()
    end

    --- Scrolls just far enough to see an opened line with its settings.
    function panel:Reveal(row)
        local at, view = scroll.bar:GetValue() or 0, scroll:GetHeight() or 0
        local to = at
        if row.bottom > at + view then to = row.bottom - view end
        if row.top < to then to = row.top end
        if to ~= at then scroll.bar:SetValue(to) end
    end

    function panel:RefreshPage()
        local on, all = 0, 0
        for _, row in ipairs(self.list) do
            row:Refresh()
            if row.switch then
                all = all + 1
                if IsOn(row.module) then on = on + 1 end
            end
        end
        self.count:SetText(all > 0 and L["%d of %d active"]:format(on, all) or "")
    end

    function panel:SelectTopic(t)
        self.topic, self.open, self.show = t, nil, "all"
        self.filter:Update()
        if #self.words > 0 then
            self.words = {}
            self.search:SetText("")
            self.search:ClearFocus()
        end
        self:Fill()
    end

    panel:SetScript("OnShow", function(self)
        self:RefreshNav()
        self:RefreshPage()
    end)
    panel:Fill()
end

--- After a setting was changed elsewhere (a key binding, say).
function AIO:RefreshOptions()
    if panel and panel:IsShown() then panel:RefreshPage() end
end

--- Opens the window (or closes it), on a module's settings if one is given.
function AIO:OpenOptions(key)
    if not panel then Build() end
    if panel:IsShown() and not key then panel:Hide() return end
    panel:Show()
    if not key then return end
    for _, t in ipairs(panel.topics) do
        for _, m in ipairs(t.modules) do
            if m.key == key then
                panel:SelectTopic(t)
                panel.open = key
                Seen(key)
                panel:Layout()
                panel:RefreshPage()
                panel:Reveal(panel.rows[key])
                return
            end
        end
    end
end
