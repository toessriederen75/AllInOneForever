-- AllInOne: takes the settings to another computer as a line of text.
--
-- The text holds what differs from the defaults, for the bag windows and
-- every module, and the saved mail contacts. Characters, gold and items stay
-- out, and so does what a module only notes for itself (the chat history,
-- say). A text is read as data only, never run, and carries a checksum, so a
-- half-copied one is refused.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style
local C = Style.color

if GetLocale() == "deDE" then
    L["Transfer settings"] = "Einstellungen übertragen"
    L["1. On this computer: copy the text (Ctrl+C, on a Mac Cmd+C)."] =
        "1. Auf diesem Computer: Text kopieren (Strg+C, am Mac Cmd+C)."
    L["2. On the other computer: open this window and paste the text here."] =
        "2. Auf dem anderen Computer: dieses Fenster öffnen und den Text hier einfügen."
    L["Holds your settings, positions and mail contacts. Characters, gold and items are not included."] =
        "Enthält deine Einstellungen, Positionen und Post-Kontakte. Charaktere, Gold und Gegenstände sind nicht dabei."
    L["Select text"]       = "Text markieren"
    L["Apply"]             = "Übernehmen"
    L["Replace and reload?"] = "Ersetzen und neu laden?"
    L["This text is not complete or not from this addon."] = "Der Text ist nicht vollständig oder nicht von diesem Addon."
    L["This is the text of these very settings."] = "Das ist der Text der jetzigen Einstellungen."
    L["Settings of version %s with %d mail contacts. Your settings here are replaced; contacts are added to yours."] =
        "Einstellungen von Version %s mit %d Post-Kontakten. Deine Einstellungen hier werden ersetzt, Kontakte kommen zu deinen dazu."
end

local PREFIX = "AIOF1:"

-- Not settings, though kept with them: notes and what belongs to one moment.
local STATE = {
    chat         = { log = true },
    consumables  = { last = true },
    questtracker = { folded = true, hidden = true, collapsed = true },
    mail         = { contactList = true },   -- goes along on its own
}
-- Settings without a default value.
local EXTRA = {
    infobar   = { "x", "y" },
    buttonbag = { "skip", "ownOnce" },
}

-- ---------------------------------------------------------------------------
-- Text <-> values
-- ---------------------------------------------------------------------------

local function Write(v, out)
    local t = type(v)
    if t == "table" then
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            local tk, tx = type(k), type(x)
            if (tk == "string" or tk == "number") and (tx == "table" or tx == "string" or tx == "number" or tx == "boolean") then
                Write(k, out)
                Write(x, out)
            end
        end
        out[#out + 1] = "}"
    elseif t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
    elseif t == "number" then out[#out + 1] = "n" .. ("%.10g"):format(v) .. ";"
    else out[#out + 1] = v and "T" or "F" end
end

--- Reads one value at `at`; returns it and where the next one starts.
local function Read(s, at, depth)
    local c = s:sub(at, at)
    if c == "T" then return true, at + 1
    elseif c == "F" then return false, at + 1
    elseif c == "n" then
        local num, stop = s:match("^n([%d%.eE%+%-]+);()", at)
        num = tonumber(num)
        if not num or num ~= num or num >= math.huge or num <= -math.huge then error("number") end
        return num, stop
    elseif c == "s" then
        local len, from = s:match("^s(%d+):()", at)
        len = tonumber(len)
        if not len or from + len - 1 > #s then error("text") end
        return s:sub(from, from + len - 1), from + len
    elseif c == "{" and depth < 12 then
        local t = {}
        at = at + 1
        while s:sub(at, at) ~= "}" do
            local k, v
            k, at = Read(s, at, depth + 1)
            if type(k) ~= "string" and type(k) ~= "number" then error("key") end
            v, at = Read(s, at, depth + 1)
            t[k] = v
        end
        return t, at + 1
    end
    error("value")
end

local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

local function Encode(s)
    local out = {}
    for i = 1, #s, 3 do
        local a, b, c = s:byte(i, i + 2)
        local n = a * 65536 + (b or 0) * 256 + (c or 0)
        for j = 1, (c and 4) or (b and 3) or 2 do
            local d = math.floor(n / 64 ^ (4 - j)) % 64
            out[#out + 1] = ALPHABET:sub(d + 1, d + 1)
        end
    end
    return table.concat(out)
end

local function Decode(s)
    local value = {}
    for i = 1, 64 do value[ALPHABET:byte(i)] = i - 1 end
    local out = {}
    for i = 1, #s, 4 do
        local a, b, c, d = s:byte(i, i + 3)
        a, b = value[a], value[b or 0]
        local vc, vd = value[c or 0], value[d or 0]
        if not a or not b or (c and not vc) or (d and not vd) then return end
        local n = a * 262144 + b * 4096 + (vc or 0) * 64 + (vd or 0)
        out[#out + 1] = string.char(math.floor(n / 65536) % 256)
        if c then out[#out + 1] = string.char(math.floor(n / 256) % 256) end
        if d then out[#out + 1] = string.char(n % 256) end
    end
    return table.concat(out)
end

local function Checksum(s)
    local a, b = 1, 0
    for i = 1, #s do
        a = (a + s:byte(i)) % 65521
        b = (b + a) % 65521
    end
    return ("%04x%04x"):format(b, a)
end

-- ---------------------------------------------------------------------------
-- Collecting and applying
-- ---------------------------------------------------------------------------

local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

--- What a table of settings has different from its defaults.
local function Differing(db, defaults, skip)
    local out = {}
    for k, def in pairs(defaults) do
        if not (skip and skip[k]) and db[k] ~= nil and not Same(db[k], def) then out[k] = db[k] end
    end
    return out
end

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end

--- A value from a text, fitted to the default: a wrong kind of value (or one
--- missing inside a table) becomes the default again.
local function Fit(v, def)
    if v == nil then return Copy(def) end
    if type(def) == "table" then
        if type(v) ~= "table" then return Copy(def) end
        for k, d in pairs(def) do v[k] = Fit(v[k], d) end
    elseif type(def) == "number" and type(v) ~= "number" then
        return def
    end
    return v
end

function AIO:ExportSettings()
    local s = self.settings
    local data = { version = self.version, general = Differing(s, self.defaults), modules = {} }
    for _, key in ipairs(self.moduleOrder) do
        local m, db = self.modules[key], s.modules[key]
        if db then
            local d = Differing(db, m.defaults, STATE[key])
            for _, k in ipairs(EXTRA[key] or {}) do d[k] = db[k] end
            if (db.enabled and true or false) ~= (m.default and true or false) then d.enabled = db.enabled and true or false end
            data.modules[key] = d
        end
    end
    local mail = s.modules.mail
    data.contacts = mail and mail.contactList or {}
    local out = {}
    Write(data, out)
    local text = table.concat(out)
    return PREFIX .. Checksum(text) .. ":" .. Encode(text)
end

--- Reads an exported text; returns its data, or nil when it is not whole.
function AIO:ReadSettings(text)
    text = (text or ""):gsub("%s+", "")
    if text:sub(1, #PREFIX) ~= PREFIX then return end
    local sum, body = text:match("^(%x+):(.+)$", #PREFIX + 1)
    local raw = body and Decode(body)
    if not raw or Checksum(raw) ~= sum then return end
    local ok, data = pcall(Read, raw, 1, 0)
    if ok and type(data) == "table" and type(data.modules) == "table" then return data end
end

--- Takes the settings over. They count from the /reload that follows.
function AIO:ApplySettings(data)
    local s = self.settings
    local general = type(data.general) == "table" and data.general or {}
    for k, def in pairs(self.defaults) do s[k] = Fit(general[k], def) end
    for key, d in pairs(data.modules) do
        local m, db = self.modules[key], s.modules[key]
        if m and db and type(d) == "table" then
            for k, def in pairs(m.defaults) do
                if not (STATE[key] and STATE[key][k]) then db[k] = Fit(d[k], def) end
            end
            for _, k in ipairs(EXTRA[key] or {}) do db[k] = d[k] end
            if d.enabled == nil then db.enabled = m.default and true or false
            else db.enabled = d.enabled and true or false end
        end
    end
    -- Contacts are added to the ones already here.
    local mail = s.modules.mail
    if mail and type(data.contacts) == "table" then
        mail.contactList = mail.contactList or {}
        local have = {}
        for _, n in ipairs(mail.contactList) do have[n:lower()] = true end
        for _, n in pairs(data.contacts) do
            if type(n) == "string" and n ~= "" and #n < 100 and not have[n:lower()] then
                have[n:lower()] = true
                mail.contactList[#mail.contactList + 1] = n
            end
        end
        table.sort(mail.contactList, function(x, y) return x:lower() < y:lower() end)
    end
end

-- ---------------------------------------------------------------------------
-- The window
-- ---------------------------------------------------------------------------

local win

--- A text field of several lines that scrolls.
local function TextBox(parent, width, height)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(width, height)
    Style.Inset(holder, C.panel2, C.line)
    holder:EnableMouse(true)
    local sf = CreateFrame("ScrollFrame", nil, holder)
    sf:SetPoint("TOPLEFT", 8, -8)
    sf:SetPoint("BOTTOMRIGHT", -8, 8)
    local e = CreateFrame("EditBox", nil, sf)
    e:SetMultiLine(true)
    e:SetAutoFocus(false)
    e:SetMaxLetters(0)
    e:SetFontObject(Style.Font(11))
    e:SetWidth(width - 16)
    e:SetHeight(height - 16)
    sf:SetScrollChild(e)
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local max = self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.min(max, math.max(0, (self:GetVerticalScroll() or 0) - delta * 30)))
    end)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    holder:SetScript("OnMouseDown", function() e:SetFocus() end)
    holder.edit = e
    return holder
end

local function BuildWindow()
    local W, H = 560, 470
    win = Style.Window("AllInOneTransfer", W, H, L["Transfer settings"])
    win:SetFrameStrata("FULLSCREEN")
    win:SetPoint("CENTER")
    local inner = W - 40

    local function Line(y, text, color)
        local t = Style.Text(win, 12, color)
        t:SetPoint("TOPLEFT", 20, y)
        t:SetWidth(inner)
        t:SetJustifyH("LEFT")
        t:SetWordWrap(true)
        t:SetText(text)
        return t
    end

    Line(-46, L["1. On this computer: copy the text (Ctrl+C, on a Mac Cmd+C)."])
    Line(-64, L["Holds your settings, positions and mail contacts. Characters, gold and items are not included."], C.muted)
    local out = TextBox(win, inner, 100)
    out:SetPoint("TOPLEFT", 20, -98)
    local function Mark() out.edit:SetFocus(); out.edit:HighlightText() end
    -- The text is there to be copied: typing into it brings it back.
    out.edit:SetScript("OnTextChanged", function(self, user)
        if user and win.text then self:SetText(win.text); self:HighlightText() end
    end)
    out.edit:SetScript("OnMouseUp", Mark)
    local mark = Style.Button(win, L["Select text"], 140, 22, Mark)
    mark:SetPoint("TOPLEFT", 20, -204)

    Line(-246, L["2. On the other computer: open this window and paste the text here."])
    local input = TextBox(win, inner, 100)
    input:SetPoint("TOPLEFT", 20, -268)
    win.status = Line(-376, "", C.muted)

    local apply
    apply = Style.Button(win, L["Apply"], 200, 24, function()
        if not win.data then return end
        if not win.sure then
            win.sure = true
            apply:SetLabel(L["Replace and reload?"])
            return
        end
        AIO:ApplySettings(win.data)
        ReloadUI()
    end)
    apply:SetPoint("BOTTOMLEFT", 20, 18)

    local function Check()
        local text = strtrim(input.edit:GetText() or "")
        win.data, win.sure = nil, nil
        apply:SetLabel(L["Apply"])
        if text == "" then
            win.status:SetText("")
        elseif text == win.text then
            win.status:SetText(L["This is the text of these very settings."])
        else
            local data = AIO:ReadSettings(text)
            if data then
                win.data = data
                win.status:SetTextColor(unpack(C.good))
                win.status:SetText(L["Settings of version %s with %d mail contacts. Your settings here are replaced; contacts are added to yours."]
                    :format(tostring(data.version or "?"), type(data.contacts) == "table" and #data.contacts or 0))
            else
                win.status:SetText(L["This text is not complete or not from this addon."])
            end
        end
        if not win.data then win.status:SetTextColor(unpack(C.muted)) end
        apply:SetShown(win.data ~= nil)
    end
    -- Pasting can come letter by letter: look at it once it is all there.
    input.edit:SetScript("OnTextChanged", function() AIO:Later("transfer", Check) end)

    win:SetScript("OnShow", function(self)
        self.text = AIO:ExportSettings()
        out.edit:SetText(self.text)
        input.edit:SetText("")
        Check()
        Mark()
    end)
    win.out, win.input, win.apply, win.Check = out.edit, input.edit, apply, Check
end

function AIO:OpenTransfer()
    if not win then BuildWindow() end
    win:SetShown(not win:IsShown())
end
