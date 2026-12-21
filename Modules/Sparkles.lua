-- AllInOne: sparkles on herbs, ore veins, quest objects, footlockers and on
-- corpses with loot or to skin, each kind in its own colour.
--
-- How: the game's soft targeting always picks one thing to interact with
-- near you (the unit "softinteract") and can give it a nameplate. A small
-- cluster of animated glints is hung on that one nameplate. What the thing
-- is comes from its mouse cursor (pickaxe, herb, quest ...), whether you can
-- use it from the interact range and the "unable" cursor (grey).
--
-- Soft targeting can catch spells cast without a target (they could land on
-- a player or NPC it picked next to you). So it is paused in combat and,
-- depending on the setting, while it has picked a living unit, until you
-- have moved a few steps. NPCs that offer a service can be left alone.
--
-- Game settings changed here are noted first and put back once all
-- sparkles are switched off. Nothing is changed in combat or while an NPC
-- window (vendor, mail, auction house ...) is open: every change of a game
-- setting runs the game's own handlers, which add-ons in those windows
-- would trip over.
--
-- Cost: a check of the interaction target ~8 times a second while any
-- sparkle kind is on; the animation only while a sparkle is shown.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style

if GetLocale() == "deDE" then
    L["Herbs, ore and more sparkle"] = "Kräuter, Erz & mehr funkeln"
    L["Sparkles on herbs, ore veins, quest objects, footlockers and corpses, each in its own colour."] =
        "Funkeln an Kräutern, Erzvorkommen, Questobjekten, Schliesskisten und Leichen, jede Art in eigener Farbe."
    L["The object you would use with the interact key sparkles as you come near it: herbs, ore veins, quest objects, footlockers that rogues can open, corpses with loot and, for skinners, corpses to skin. Out of reach the sparkle is dimmer; grey when you can't use it (skill too low, locked)."] =
        "Das Objekt, das du mit der Interaktionstaste benutzen würdest, funkelt, wenn du in seine Nähe kommst: Kräuter, Erzvorkommen, Questobjekte, Schliesskisten, die Schurken öffnen können, Leichen mit Beute und für Kürschner Leichen zum Häuten. Ausser Reichweite ist das Funkeln schwächer, grau, wenn du es nicht benutzen kannst (Fertigkeit zu niedrig, verschlossen)."
    L["What sparkles"]             = "Was funkelt"
    L["Herbs"]                     = "Kräuter"
    L["Ore veins"]                 = "Erzvorkommen"
    L["Quest objects"]             = "Questobjekte"
    L["Corpses with loot"]         = "Leichen mit Beute"
    L["Footlockers (lockpicking)"] = "Schliesskisten (Schlossknacken)"
    L["Corpses to skin"]           = "Leichen zum Kürschnern"
    L["Only your own professions"] = "Nur eigene Berufe"
    L["Herbs, ore veins and corpses to skin only sparkle if this character knows Herbalism, Mining or Skinning."] =
        "Kräuter, Erzvorkommen und Leichen zum Kürschnern funkeln nur, wenn dieser Charakter Kräuterkunde, Bergbau oder Kürschnerei kann."
    L["Colours"]                   = "Farben"
    L["Colour the sparkles"]       = "Funkeln einfärben"
    L["Off: every sparkle is golden."] = "Aus: jedes Funkeln ist golden."
    L["Colour strength"]           = "Farbstärke"
    L["Reset colours"]             = "Farben zurücksetzen"
    L["Click to choose a colour."] = "Klicken, um eine Farbe zu wählen."
    L["Safe self-cast"]            = "Sicheres Selbstzaubern"
    L["Pause soft targeting"]      = "Soft-Targeting pausieren"
    L["Off"]                       = "Aus"
    L["Only in combat"]            = "Nur im Kampf"
    L["In combat and on units"]    = "Im Kampf und bei Einheiten"
    L["NPCs left alone"]           = "Ausgenommene NPCs"
    L["All NPCs"]                  = "Alle NPCs"
    L["Vendors, trainers, flight masters, innkeepers, bankers"] = "Händler, Lehrer, Flugmeister, Gastwirte, Bankiers"
    L["Only vendors and repairers"] = "Nur Händler und Reparatur"
    L["No NPCs"]                   = "Keine NPCs"
    L["Exempt no NPCs in cities and inns"] = "In Städten und Gasthäusern keine NPCs ausnehmen"
    L["Spells cast without a target could land on the player or NPC that soft targeting picked next to you. Only in combat: paused while you fight. In combat and on units: also while it has picked a living unit, until you have moved a few steps. In cities and inns it always pauses on units."] =
        "Zauber ohne Ziel könnten auf dem Spieler oder NPC landen, den das Soft-Targeting neben dir gewählt hat. Nur im Kampf: pausiert, solange du kämpfst. Im Kampf und bei Einheiten: auch, solange es eine lebende Einheit gewählt hat, bis du ein paar Schritte gegangen bist. In Städten und Gasthäusern pausiert es bei Einheiten immer."
    L["Look"]                      = "Aussehen"
    L["Hide the nameplate under the sparkle"] = "Namensplakette unter dem Funkeln ausblenden"
    L["The sparkle hangs on the game's nameplate of the object. With this on, only the sparkle shows (on corpses with their grey name)."] =
        "Das Funkeln hängt an der Namensplakette des Objekts. Ist das an, ist nur das Funkeln zu sehen (bei Leichen mit ihrem grauen Namen)."
    L["Hide interaction icons"]    = "Interaktionssymbole ausblenden"
    L["Hide all"]                  = "Alle ausblenden"
    L["Other objects"]             = "Andere Objekte"
    L["NPCs"]                      = "NPCs"
    L["The game's icon (gear, pickaxe, leaf, hand ...) over the chosen kinds is made invisible. The sparkles stay."] =
        "Das Symbol des Spiels (Zahnrad, Spitzhacke, Blatt, Hand ...) über den gewählten Arten wird unsichtbar. Das Funkeln bleibt."
    L["Paused: %s is installed and takes care of this."] = "Pausiert: %s ist installiert und übernimmt das."
end

-- ---------------------------------------------------------------------------
-- Settings
-- ---------------------------------------------------------------------------

local KINDS = { "herb", "ore", "quest", "corpseLoot", "footlocker", "skinning" }
local KIND_LABEL = {
    herb = L["Herbs"], ore = L["Ore veins"], quest = L["Quest objects"],
    corpseLoot = L["Corpses with loot"], footlocker = L["Footlockers (lockpicking)"],
    skinning = L["Corpses to skin"],
}
local DEFAULT_COLOR = {
    herb       = { 0.35, 1.00, 0.35 },
    ore        = { 1.00, 0.55, 0.20 },
    quest      = { 1.00, 0.88, 0.52 },
    corpseLoot = { 0.75, 0.50, 1.00 },
    footlocker = { 1.00, 0.96, 0.41 },
    skinning   = { 0.40, 0.29, 0.18 },
}
local ICON_KINDS = { "herb", "ore", "quest", "corpseLoot", "other", "npc" }
local GOLD, GREY = { 1, 0.88, 0.52 }, { 0.62, 0.62, 0.62 }

local defaults = {
    show = { herb = true, ore = true, quest = false, corpseLoot = true, footlocker = true, skinning = true },
    ownProfessions = true,
    colorize = true, tint = 30, colors = {},
    safeCast = "units", npcFilter = "services", cityStrict = false,
    hidePlate = true,
    hideAllIcons = false,
    hideIcons = { herb = false, ore = false, quest = false, corpseLoot = false, other = false, npc = false },
}

local M -- the module, made below once the option builders are there

-- ---------------------------------------------------------------------------
-- Small helpers
-- ---------------------------------------------------------------------------

local IsSecret = _G.issecretvalue or function() return false end
local SOFT = "softinteract"
local min, max, sin, cos, sqrt, random, pi = math.min, math.max, math.sin, math.cos, math.sqrt, math.random, math.pi

-- Result of a call to the game, nil when it fails or answers with a hidden value.
local function Ask(fn, ...)
    if not fn then return nil end
    local ok, r = pcall(fn, ...)
    if ok and not IsSecret(r) then return r end
end

-- The lines of a tooltip data table as plain values. Forever can hand out
-- parts of it (a line, its colour) as hidden values: those are left out.
local function Field(t, k)
    if type(t) ~= "table" or IsSecret(t) then return nil end
    local ok, v = pcall(function() return t[k] end)
    if ok and not IsSecret(v) then return v end
end

local function SafeLines(data)
    local lines = Field(data, "lines")
    local out = {}
    if type(lines) ~= "table" then return out end
    for i = 1, 40 do
        local line = Field(lines, i)
        if line == nil then break end
        if type(line) == "table" then
            local c = Field(line, "leftColor")
            local text = Field(line, "leftText")
            out[#out + 1] = { type(text) == "string" and text or nil,
                Field(c, "r"), Field(c, "g"), Field(c, "b"), kind = Field(line, "type") }
        end
    end
    return out
end

local function GetCV(name)
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local ok, v = pcall(get, name)
    if ok and not IsSecret(v) then return v end
end

-- Writes only settings this client knows, and only when the value changes.
local function SetCV(name, value)
    local now = GetCV(name)
    value = tostring(value)
    if now == nil or now == value then return end
    pcall((C_CVar and C_CVar.SetCVar) or SetCVar, name, value)
end

-- ---------------------------------------------------------------------------
-- What is the object? (cursor, quest, corpse, skinning)
-- ---------------------------------------------------------------------------

-- Cursor file -> kind; "Unable..." files mean you can't use it right now.
local CURSOR_FILES = {
    Mine = "ore", GatherHerbs = "herb",
    Quest = "quest", QuestRepeatable = "quest", QuestTurnIn = "quest",
    Interact = "other", PickLock = "other", LootAll = "other", Pickup = "other",
}
local CURSOR_WORDS = { { "gather", "herb" }, { "mine", "ore" }, { "quest", "quest" },
    { "lootall", "other" }, { "pickup", "other" }, { "picklock", "other" }, { "interact", "other" } }
local byFileID = {}
if GetFileIDFromPath then
    for file, kind in pairs(CURSOR_FILES) do
        for _, pre in ipairs({ "", "Unable" }) do
            local path = "Interface\\Cursor\\" .. pre .. file
            local id = Ask(GetFileIDFromPath, path) or Ask(GetFileIDFromPath, path .. ".blp")
            if id then byFileID[id] = { kind, pre ~= "" } end
        end
    end
end

local cursorProbe
--- The unit's mouse cursor: file (id or path) and atlas, hidden values left out.
local function CursorOf(unit)
    if not SetUnitCursorTexture then return end
    cursorProbe = cursorProbe or UIParent:CreateTexture(nil, "BACKGROUND")
    cursorProbe:Hide()
    if not Ask(SetUnitCursorTexture, cursorProbe, unit, nil, true) then return end
    local file, atlas = cursorProbe:GetTexture(), cursorProbe.GetAtlas and cursorProbe:GetAtlas()
    if IsSecret(file) then file = nil end
    if IsSecret(atlas) then atlas = nil end
    return file, atlas
end

local function KindOfWord(s)
    if type(s) ~= "string" then return end
    s = s:lower()
    local unable = s:find("unable", 1, true) ~= nil
    for _, w in ipairs(CURSOR_WORDS) do
        if s:find(w[1], 1, true) then return w[2], unable end
    end
    return nil, unable
end

-- Quest objectives, to recognise objects you still need ("Soaked Saw: 0/1").
local objectiveTexts, objectivesDirty = {}, true
local questOf = {}          -- GUID -> object belongs to a quest
local questOfCount = 0

local function Plain(t)
    t = t:lower():gsub("\194\160", " "):gsub("\226\128\153", "'")
    t = t:gsub("%d+%s*/%s*%d+", ""):gsub("^[%s:%-]+", ""):gsub("[%s:%-]+$", "")
    return t
end

local function ReadObjectives()
    objectivesDirty = false
    wipe(objectiveTexts)
    local CQ = C_QuestLog
    if not (CQ and CQ.GetQuestObjectives) then return end
    local n = Ask(CQ.GetNumQuestLogEntries or GetNumQuestLogEntries) or 0
    for i = 1, n do
        local id
        if CQ.GetQuestIDForLogIndex then
            id = Ask(CQ.GetQuestIDForLogIndex, i)
        elseif GetQuestLogTitle then
            local ok, _, _, _, header, _, _, _, qid = pcall(GetQuestLogTitle, i)
            if ok and not header then id = qid end
        end
        local list = type(id) == "number" and Ask(CQ.GetQuestObjectives, id)
        for _, o in ipairs(type(list) == "table" and list or {}) do
            if not o.finished and type(o.text) == "string" and not IsSecret(o.text) then
                local t = Plain(o.text)
                if #t >= 4 then objectiveTexts[#objectiveTexts + 1] = t end
            end
        end
    end
end

local QUEST_LINE = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective

local function NeededForQuest(unit, name)
    local CQ = C_QuestLog
    if CQ and CQ.UnitIsRelatedToActiveQuest and Ask(CQ.UnitIsRelatedToActiveQuest, unit) == true then return true end
    if QUEST_LINE and C_TooltipInfo and C_TooltipInfo.GetUnit then
        local data = Ask(C_TooltipInfo.GetUnit, unit)
        for _, line in ipairs(SafeLines(data)) do
            if line.kind == QUEST_LINE then return true end
        end
    end
    name = name or Ask(UnitName, unit)
    if type(name) ~= "string" or #name < 4 then return false end
    if objectivesDirty then ReadObjectives() end
    name = Plain(name)
    for _, t in ipairs(objectiveTexts) do
        if t:find(name, 1, true) or (#t >= 5 and name:find(t, 1, true)) then return true end
    end
    return false
end

local function IsQuestObject(unit, name)
    local guid = Ask(UnitGUID, unit)
    if type(guid) ~= "string" then return NeededForQuest(unit, name) end
    local v = questOf[guid]
    if v == nil then
        v = NeededForQuest(unit, name)
        if questOfCount >= 400 then wipe(questOf); questOfCount = 0 end
        questOf[guid], questOfCount = v, questOfCount + 1
    end
    return v
end

--- Kind of a world object ("herb", "ore", "quest", "other" or nil) and
--- whether its cursor says you can't use it now.
local function ObjectKind(unit, name)
    local file, atlas = CursorOf(unit)
    local kind, unable
    local known = type(file) == "number" and byFileID[file]
    if known then
        kind, unable = known[1], known[2]
    else
        kind, unable = KindOfWord(file)
        if not kind then
            local k2, u2 = KindOfWord(atlas)
            kind, unable = k2, unable or u2
        end
    end
    if kind ~= "herb" and kind ~= "ore" and IsQuestObject(unit, name) then kind = "quest" end
    return kind, unable or false
end

-- Footlockers, by game object id (from the GUID), else by name.
local FOOTLOCKERS = { [179486] = true, [179487] = true, [179488] = true, [179490] = true,
    [179496] = true, [179498] = true, [405633] = true, [656157] = true }

local function ObjectID(unit)
    local guid = Ask(UnitGUID, unit)
    if type(guid) ~= "string" then return end
    local kind, _, _, _, _, id = strsplit("-", guid)
    if kind == "GameObject" then return tonumber(id) end
end

local function IsFootlocker(unit, name)
    local id = ObjectID(unit)
    if id and FOOTLOCKERS[id] then return true end
    if type(name) ~= "string" then return false end
    local n = name:lower()
    return n:find("footlocker", 1, true) ~= nil or n:find("schließkiste", 1, true) ~= nil
end

-- Professions, by their rank spells (Apprentice to Artisan).
local PROFESSION = {
    herb = { 2366, 2368, 3570, 11993 },
    ore = { 2575, 2576, 3564, 10248 },
    skinning = { 8613, 8617, 8618, 10768 },
}
local function Knows(kind)
    local list = PROFESSION[kind]
    if not list then return true end
    local known = _G.IsPlayerSpell or _G.IsSpellKnown
    if not known then return true end
    for _, id in ipairs(list) do
        if Ask(known, id) == true then return true end
    end
    return false
end
local function Allowed(kind)
    return not (M and M.db.ownProfessions) or Knows(kind)
end

-- Corpses: loot left? The game still says "loot" for a moment after the
-- loot window closed: those corpses count as empty for a few seconds.
local lootOpenAt, lootClosedAt = {}, {}
local function LootClosed()
    local now = GetTime()
    for g in pairs(lootOpenAt) do lootClosedAt[g] = now; lootOpenAt[g] = nil end
    for g, t in pairs(lootClosedAt) do if now - t >= 3 then lootClosedAt[g] = nil end end
end
local function JustLooted(guid)
    local now = GetTime()
    local o = lootOpenAt[guid]
    if o then
        if now - o < 300 then return true end
        lootOpenAt[guid] = nil
        return false
    end
    local c = lootClosedAt[guid]
    if c and now - c < 3 then return true end
    lootClosedAt[guid] = nil
    return false
end
local function HasLoot(unit)
    if Ask(UnitIsDead, unit) ~= true or not CanLootUnit then return false end
    local guid = Ask(UnitGUID, unit)
    if not guid or JustLooted(guid) then return false end
    local ok, has, can = pcall(CanLootUnit, guid)
    if not ok or IsSecret(has) or IsSecret(can) then return false end
    return has == true and can ~= false
end

-- Skinning: the tooltip line "Skinnable" (red: skill too low), or the cursor.
local SKIN_TEXTS = {}
for _, k in ipairs({ "UNIT_SKINNABLE_LEATHER", "UNIT_SKINNABLE_HERB", "UNIT_SKINNABLE_ROCK", "UNIT_SKINNABLE_BOLTS" }) do
    if type(_G[k]) == "string" and _G[k] ~= "" then SKIN_TEXTS[_G[k]] = true end
end
if not next(SKIN_TEXTS) then SKIN_TEXTS["Skinnable"] = true end

local function Red(r, g, b)
    return type(r) == "number" and not IsSecret(r) and not IsSecret(g) and not IsSecret(b)
        and r > 0.9 and g < 0.3 and b < 0.3
end

local scanTip
local function ScanTip()
    if not scanTip then
        scanTip = CreateFrame("GameTooltip", "AllInOneSparkleScan", nil, "GameTooltipTemplate")
    end
    scanTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    return scanTip
end

local function TooltipLines(unit)
    if C_TooltipInfo and C_TooltipInfo.GetUnit then
        local data = Ask(C_TooltipInfo.GetUnit, unit)
        if type(data) == "table" and not IsSecret(data) then return SafeLines(data) end
    end
    local tip = ScanTip()
    if not pcall(tip.SetUnit, tip, unit) then return {} end
    local out = {}
    for i = 1, tip:NumLines() or 0 do
        local fs = _G["AllInOneSparkleScanTextLeft" .. i]
        if fs then
            local r, g, b = fs:GetTextColor()
            out[i] = { fs:GetText(), r, g, b }
        end
    end
    tip:Hide()
    return out
end

local skinMemo = { guid = nil, at = 0 }
local function Skinnable(unit)
    if Ask(UnitIsDead, unit) ~= true or Ask(UnitIsPlayer, unit) == true or not Allowed("skinning") then
        return false, false
    end
    local guid, now = Ask(UnitGUID, unit), GetTime()
    if guid and guid == skinMemo.guid and now - skinMemo.at < 1 then return skinMemo.yes, skinMemo.low end
    local yes, low = false, false
    local file, atlas = CursorOf(unit)
    for _, s in ipairs({ file, atlas }) do
        if type(s) == "string" and s:lower():find("skin", 1, true) then
            yes, low = true, s:lower():find("unable", 1, true) ~= nil
        end
    end
    for _, line in ipairs(TooltipLines(unit)) do
        local t = line[1]
        if type(t) == "string" and not IsSecret(t) and SKIN_TEXTS[t] then
            yes, low = true, low or Red(line[2], line[3], line[4])
            break
        end
    end
    skinMemo.guid, skinMemo.at, skinMemo.yes, skinMemo.low = guid, now, yes, low
    return yes, low
end

-- "ready" (you can use it), "far", or "locked" (in reach, but refused).
local function StateOf(unit, unable)
    local inRange = UnitIsInInteractRange and Ask(UnitIsInInteractRange, unit)
    if inRange == false then return "far" end
    if unable then return inRange == true and "locked" or "far" end
    return "ready"
end

-- ---------------------------------------------------------------------------
-- NPC windows: no game setting is written while one is open
-- ---------------------------------------------------------------------------

local WINDOWS = { "AuctionFrame", "AuctionHouseFrame", "MerchantFrame", "MailFrame", "BankFrame",
    "GossipFrame", "QuestFrame", "TaxiFrame", "ClassTrainerFrame", "TradeFrame",
    "GuildRegistrarFrame", "PetStableFrame", "TabardFrame" }
local openTypes = {}
local function WindowOpen()
    if next(openTypes) then return true end
    for _, name in ipairs(WINDOWS) do
        local f = _G[name]
        if type(f) == "table" and f.IsShown and Ask(f.IsShown, f) == true then return true end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Game settings: soft targeting on, its nameplate only for sparkling things
-- ---------------------------------------------------------------------------

local MANAGED = { "SoftTargetInteract", "SoftTargetNameplateInteract", "SoftTargetInteractRange",
    "SoftTargetInteractArc", "SoftTargetInteractOnlyInRange", "SoftTargetIconGameObject" }
local RANGE, ARC = 60, 2

local running = false    -- started (a few seconds after login)
local pendingAfterFight  -- "apply" / "restore"
local gate               -- the target nameplate setting as we last set it
local paused             -- nil, "unit" or "combat"
local switchedOffByPlayer = {}

local function AnyKind()
    for _, k in ipairs(KINDS) do
        if M.db.show[k] then return true end
    end
    return false
end

local function SetGate(open)
    if InCombatLockdown() then return end
    gate = open
    SetCV("SoftTargetNameplateInteract", open and 1 or 0)
end

local Evaluate

local function ApplySettings(force)
    if InCombatLockdown() then pendingAfterFight = "apply" return end
    local db = M.db
    db.saved = db.saved or {}
    if db.saved.SoftTargetInteract == nil or db.saved.SoftTargetIconGameObject == nil then force = true end
    for _, name in ipairs(MANAGED) do
        if db.saved[name] == nil then db.saved[name] = GetCV(name) or false end
    end
    if force then
        paused, db.pausedInteract = nil, nil
        SetCV("SoftTargetInteract", 3)
        SetCV("SoftTargetIconGameObject", 1)
    end
    SetCV("SoftTargetInteractRange", RANGE)
    SetCV("SoftTargetInteractArc", ARC)
    SetCV("SoftTargetInteractOnlyInRange", 0)
    gate = nil
    Evaluate()
end

local function RestoreSettings()
    if InCombatLockdown() then pendingAfterFight = "restore" return end
    local db = M.db
    paused, db.pausedInteract = nil, nil
    for name, v in pairs(db.saved or {}) do
        if v ~= false then SetCV(name, v) end
    end
    db.saved, gate = nil, nil
end

-- Nameplates of world objects only reach as far as a game setting allows.
-- While you move out of combat it is raised, standing still it goes back.
local PLATE_CVAR, PLATE_REACH = "nameplateGameObjectMaxDistance", 60
local stillSince

local function LowerPlateReach()
    if M.db.plateReach == nil or InCombatLockdown() then return end
    SetCV(PLATE_CVAR, M.db.plateReach)
    M.db.plateReach = nil
end

local function RaisePlateReach()
    if InCombatLockdown() then return end
    local now = GetCV(PLATE_CVAR)
    if now == nil then return end
    if M.db.plateReach == nil then
        if (tonumber(now) or 0) >= PLATE_REACH then return end
        M.db.plateReach = now
    end
    SetCV(PLATE_CVAR, PLATE_REACH)
end

local function UpdatePlateReach(windowOpen)
    if InCombatLockdown() or windowOpen then stillSince = nil; LowerPlateReach() return end
    local speed = Ask(GetUnitSpeed, "player")
    if type(speed) == "number" and speed > 0 then
        stillSince = nil
        RaisePlateReach()
        return
    end
    stillSince = stillSince or GetTime()
    if GetTime() - stillSince >= 1 then LowerPlateReach() end
end

-- ---------------------------------------------------------------------------
-- Safe self-cast: pausing soft targeting
-- ---------------------------------------------------------------------------

local pausedAt, pausedY, pausedX, pausedGUID, resumedAt, backoff = 0, nil, nil, nil, nil, 0

local function Resting() return Ask(IsResting) == true end

local function Mode()
    local m = M.db.safeCast
    return (m == "off" or m == "combat" or m == "units") and m or "units"
end

local function PausesOnUnits()
    local m = Mode()
    return m == "units" or (m == "combat" and Resting())
end

local function Filter()
    if M.db.cityStrict and Resting() then return "none" end
    local f = M.db.npcFilter
    return (f == "all" or f == "services" or f == "traders" or f == "none") and f or "services"
end

-- NPC kinds by cursor: "trader" (buy, repair, mail, bank, auction),
-- "service" (flight, trainer, innkeeper, NPC with a <Title>), else "npc".
local SERVICE_FILES = { Buy = "trader", Repair = "trader", Mail = "trader",
    Taxi = "service", Trainer = "service", Innkeeper = "service", Transmogrify = "service", Reforge = "service" }
local SERVICE_WORDS = { buy = "trader", repair = "trader", mail = "trader", bank = "trader", auction = "trader",
    taxi = "service", trainer = "service", innkeeper = "service", transmog = "service", reforge = "service" }
local serviceByID, speakIDs = {}, {}
if GetFileIDFromPath then
    for file, kind in pairs(SERVICE_FILES) do
        for _, pre in ipairs({ "", "Unable" }) do
            local p = "Interface\\Cursor\\" .. pre .. file
            local id = Ask(GetFileIDFromPath, p) or Ask(GetFileIDFromPath, p .. ".blp")
            if id then serviceByID[id] = kind end
        end
    end
    local id = Ask(GetFileIDFromPath, "Interface\\Cursor\\Speak") or Ask(GetFileIDFromPath, "Interface\\Cursor\\Speak.blp")
    if id then speakIDs[id] = true end
end

local function ServiceWord(s)
    if type(s) ~= "string" then return end
    s = s:lower()
    local found
    for w, kind in pairs(SERVICE_WORDS) do
        if s:find(w, 1, true) then
            if kind == "trader" then return kind end
            found = kind
        end
    end
    return found
end

local titleMemo = {}
local function HasTitle(unit)
    local guid = Ask(UnitGUID, unit)
    if guid and titleMemo.guid == guid then return titleMemo.yes end
    local line = TooltipLines(unit)[2]
    local t = line and line[1]
    local yes = type(t) == "string" and not IsSecret(t) and t:find("^%s*<.+>%s*$") ~= nil
    titleMemo.guid, titleMemo.yes = guid, yes
    return yes
end

local function NPCKind(unit)
    if Ask(UnitIsPlayer, unit) ~= false or Ask(UnitPlayerControlled, unit) == true
        or Ask(UnitCanAttack, "player", unit) == true then
        return nil
    end
    local file, atlas = CursorOf(unit)
    local kind = (type(file) == "number" and serviceByID[file]) or ServiceWord(file) or ServiceWord(atlas)
    if kind then return kind end
    local speak = (type(file) == "number" and speakIDs[file])
        or (type(file) == "string" and file:lower():find("speak", 1, true))
        or (type(atlas) == "string" and atlas:lower():find("speak", 1, true))
    if speak and HasTitle(unit) then return "service" end
    return "npc"
end

local function LeftAlone(unit)
    local f = Filter()
    if f == "none" then return false end
    local kind = NPCKind(unit)
    if not kind then return false end
    if f == "all" then return true end
    if f == "traders" then return kind == "trader" end
    return kind == "trader" or kind == "service"
end

local function Position()
    if not UnitPosition then return end
    local ok, y, x = pcall(UnitPosition, "player")
    if ok and type(y) == "number" and type(x) == "number" and not IsSecret(y) and not IsSecret(x) then return y, x end
end

local function Pause(reason, guid)
    if paused then
        if reason == "combat" then paused = "combat" end
        return
    end
    if InCombatLockdown() then return end
    local now = GetCV("SoftTargetInteract")
    if now == nil or now == "0" then return end
    local t = GetTime()
    if reason == "unit" then
        -- The same unit right after a resume: wait longer each time.
        if guid and guid == pausedGUID and resumedAt and t - resumedAt < 10 then
            backoff = min(backoff + 1, 4)
        else
            backoff = 0
        end
        pausedGUID = guid
    end
    M.db.pausedInteract = now
    paused, pausedAt = reason, t
    pausedY, pausedX = Position()
    SetCV("SoftTargetInteract", 0)
end

local function Resume()
    if InCombatLockdown() then return end
    if paused == "unit" then resumedAt = GetTime() end
    paused = nil
    if M.db.pausedInteract ~= nil then
        if GetCV("SoftTargetInteract") == "0" then SetCV("SoftTargetInteract", M.db.pausedInteract) end
        M.db.pausedInteract = nil
    end
    gate = nil
end

local function MayResume()
    local waited = GetTime() - pausedAt
    local wait = 3 * (2 ^ backoff)
    if waited < wait - 3 then return false end
    local y, x = Position()
    if y and pausedY then
        local dy, dx = y - pausedY, x - pausedX
        return dy * dy + dx * dx >= 25
    end
    return waited >= wait
end

-- ---------------------------------------------------------------------------
-- The sparkle
-- ---------------------------------------------------------------------------

local FLARE = "Interface\\AddOns\\" .. ADDON .. "\\Media\\ui\\flare.tga"
local GLINTS, GLINT_SIZE, SPREAD, DROP = 7, 34, 46, -45

local spark = {}   -- frame, glints, anchor, kind, state, show, ready, locked, label

local function Place(g, burst)
    local a, r = random() * 2 * pi, sqrt(random())
    g.x, g.y = cos(a) * r * SPREAD, sin(a) * r * SPREAD * 0.75
    g.life = 0.6 + 0.8 * random()
    g.size = 0.5 + 0.7 * random()
    g.rot = random() * 2 * pi
    g.spin = (random() - 0.5) * 2
    g.age = burst and 0 or -0.6 * random()
end

local function Toward(v, goal, step)
    if v < goal then return min(v + step, goal) end
    return max(v - step, goal)
end

local function Animate(self, dt)
    dt = min(dt, 0.1)
    spark.show = Toward(spark.show, 1, dt / 0.35)
    spark.ready = Toward(spark.ready, spark.state == "ready" and 1 or 0, dt / 0.3)
    spark.locked = Toward(spark.locked, spark.state == "locked" and 1 or 0, dt / 0.3)
    local ready, locked = spark.ready, spark.locked
    local alpha = spark.show * (0.55 + 0.45 * ready) * (1 - 0.55 * locked)
    local speed = (0.8 + 0.4 * ready) * (1 - 0.5 * locked)
    local db = M.db
    local base, colored = GOLD, false
    if db.colorize and spark.kind and db.colors[spark.kind] then base, colored = db.colors[spark.kind], true end
    local r = base[1] + (GREY[1] - base[1]) * locked
    local g = base[2] + (GREY[2] - base[2]) * locked
    local b = base[3] + (GREY[3] - base[3]) * locked
    local tint = max(0, min(100, tonumber(db.tint) or 30)) / 100
    for _, gl in ipairs(spark.glints) do
        gl.age = gl.age + dt * speed
        if gl.age >= gl.life then Place(gl) end
        local shine = gl.age > 0 and sin(pi * gl.age / gl.life) or 0
        local size = max(GLINT_SIZE * gl.size * (0.35 + 0.65 * shine), 0.01)
        local rot = gl.rot + gl.spin * max(gl.age, 0)
        local t = gl.glow
        t:SetPoint("CENTER", self, "CENTER", gl.x, gl.y + 10 * max(gl.age, 0))
        t:SetSize(size, size)
        t:SetRotation(rot)
        t:SetVertexColor(r, g, b, min(alpha * shine, 1))
        -- A coloured layer under the glow keeps the colour on bright ground.
        local u = gl.under
        if colored then
            u:SetSize(size * 1.15, size * 1.15)
            u:SetRotation(rot)
            u:SetVertexColor(r, g, b, min(alpha * shine * tint, 1))
        else
            u:SetVertexColor(r, g, b, 0)
        end
    end
end

local function MakeSpark()
    local f = CreateFrame("Frame")
    f:SetSize(1, 1)
    f:Hide()
    spark.glints = {}
    for i = 1, GLINTS do
        local glow = f:CreateTexture(nil, "OVERLAY")
        glow:SetTexture(FLARE)
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 1, 1, 0)
        local under = f:CreateTexture(nil, "ARTWORK")
        under:SetTexture(FLARE)
        under:SetBlendMode("BLEND")
        under:SetVertexColor(1, 1, 1, 0)
        under:SetPoint("CENTER", glow, "CENTER")
        if glow.SetSnapToPixelGrid then
            glow:SetSnapToPixelGrid(false); glow:SetTexelSnappingBias(0)
            under:SetSnapToPixelGrid(false); under:SetTexelSnappingBias(0)
        end
        spark.glints[i] = { glow = glow, under = under }
    end
    -- The grey name the game shows over corpses (its own plate is replaced).
    local label = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    label:SetTextColor(GREY[1], GREY[2], GREY[3])
    label:SetShadowOffset(1, -1)
    label:Hide()
    spark.label = label
    f:SetScript("OnUpdate", Animate)
    spark.frame = f
    return f
end

-- Hiding the nameplate under the sparkle: every part is made see-through and
-- gets its alpha back when the sparkle moves on. Parts other add-ons put on
-- the plate later are found on a look every second.
local veiled, veilPlate, veilAt, ownAlpha = {}, nil, 0, false
local alphaHooked = {}

local function KeepSeeThrough(frame, a)
    if ownAlpha or veiled[frame] == nil then return end
    if type(a) == "number" and not IsSecret(a) then veiled[frame] = a end
    if a ~= 0 then ownAlpha = true; pcall(frame.SetAlpha, frame, 0); ownAlpha = false end
end

local function SeeThrough(frame)
    if type(frame) ~= "table" or veiled[frame] ~= nil or frame == spark.frame or not frame.SetAlpha then return end
    if frame.IsForbidden and frame:IsForbidden() then return end
    local ok, a = pcall(frame.GetAlpha, frame)
    veiled[frame] = (ok and type(a) == "number" and not IsSecret(a)) and a or 1
    if not alphaHooked[frame] then
        alphaHooked[frame] = true
        pcall(hooksecurefunc, frame, "SetAlpha", KeepSeeThrough)
    end
    ownAlpha = true; pcall(frame.SetAlpha, frame, 0); ownAlpha = false
end

local function IconFrame(plate)
    local uf = plate.UnitFrame
    local h = (type(uf) == "table" and uf.SoftTargetFrame) or plate.SoftTargetFrame
    return type(h) == "table" and h or nil
end

local iconShown, iconWasIgnoring
local function VeilParts(plate)
    local uf, icon = plate.UnitFrame, IconFrame(plate)
    SeeThrough(uf)
    for _, c in ipairs({ plate:GetChildren() }) do
        if c ~= icon then SeeThrough(c) end
    end
    if type(uf) == "table" and uf.GetChildren then
        -- Inside the unit frame only parts that ignore its alpha.
        for _, c in ipairs({ uf:GetChildren() }) do
            if c ~= icon and c.IsIgnoringParentAlpha and Ask(c.IsIgnoringParentAlpha, c) == true then SeeThrough(c) end
        end
    end
    -- The game's interaction icon still shows (unless its own option hides it).
    if icon and icon.SetIgnoreParentAlpha and not iconShown then
        iconShown, iconWasIgnoring = icon, Ask(icon.IsIgnoringParentAlpha, icon) == true
        pcall(icon.SetIgnoreParentAlpha, icon, true)
    end
end

local function Unveil()
    veilPlate = nil
    if spark.label then spark.label:Hide() end
    ownAlpha = true
    for f, a in pairs(veiled) do pcall(f.SetAlpha, f, a) end
    ownAlpha = false
    wipe(veiled)
    if iconShown then
        pcall(iconShown.SetIgnoreParentAlpha, iconShown, iconWasIgnoring)
        iconShown, iconWasIgnoring = nil, nil
    end
end

local function Veil(plate)
    Unveil()
    if not M.db.hidePlate then return end
    veilPlate, veilAt = plate, GetTime()
    pcall(VeilParts, plate)
end

local function Detach()
    Unveil()
    if not spark.anchor then return end
    spark.frame:Hide()
    spark.frame:ClearAllPoints()
    spark.frame:SetParent(nil)
    spark.anchor, spark.retarget = nil, nil
end

local function Hang(plate, state, kind)
    local f = spark.frame or MakeSpark()
    spark.kind = kind
    Veil(plate)
    f:SetParent(plate)
    local lvl = Ask(plate.GetFrameLevel, plate)
    if lvl then f:SetFrameLevel(max(lvl - 1, 0)) end
    f:ClearAllPoints()
    f:SetPoint("CENTER", plate, "CENTER", 0, DROP)
    f:SetIgnoreParentAlpha(true)
    spark.anchor = plate
    spark.state, spark.next = state, nil
    spark.ready = state == "ready" and 1 or 0
    spark.locked = state == "locked" and 1 or 0
    spark.show = 0
    for _, g in ipairs(spark.glints) do Place(g) end
    f:Show()
end

-- A new state shows once it has held a moment (no flicker at the range edge).
local function Propose(state)
    if state == spark.state then spark.next = nil return end
    local now = GetTime()
    if spark.next ~= state then
        spark.next, spark.since = state, now
    elseif now - spark.since >= (state == "locked" and 0.6 or 0.15) then
        spark.next, spark.state = nil, state
        if state == "ready" then
            for _, g in ipairs(spark.glints) do Place(g, true) end   -- the "in reach" burst
        end
    end
end

local function CorpseName(plate, unit, kind)
    local label = spark.label
    if not label then return end
    local name = (kind == "corpseLoot" or kind == "skinning") and veilPlate == plate and Ask(UnitName, unit)
    if type(name) ~= "string" or name == "" then label:Hide() return end
    label:SetText(name)
    label:ClearAllPoints()
    local icon = IconFrame(plate)
    if icon then label:SetPoint("TOP", icon, "BOTTOM", 0, -2) else label:SetPoint("CENTER", plate, "CENTER") end
    label:Show()
end

-- ---------------------------------------------------------------------------
-- The interaction target
-- ---------------------------------------------------------------------------

local plateUnits = {}       -- nameplate token -> true while shown
local direct = false        -- the "softinteract" plate has worked for an object

local function PlateOf(unit)
    return C_NamePlate and C_NamePlate.GetNamePlateForUnit and Ask(C_NamePlate.GetNamePlateForUnit, unit)
end

--- Unit token, its nameplate (nil while there is none yet), and - without a
--- target - whether that is only because the game won't say.
local function Target()
    local isUnit, isObject = Ask(UnitExists, SOFT), Ask(UnitIsGameObject, SOFT)
    local exists = (isUnit == true or isObject == true) and true
        or ((isUnit == false and isObject == false) and false or nil)
    if exists == false then return nil end
    local plate = PlateOf(SOFT)
    if plate then
        if not direct and isObject == true then direct = true end
        return SOFT, plate
    end
    for unit in pairs(plateUnits) do
        if Ask(UnitIsUnit, unit, SOFT) == true or (not direct and Ask(UnitIsGameObject, unit) == true) then
            plate = PlateOf(unit)
            if plate then return unit, plate end
        end
    end
    if exists then return SOFT, nil end
    return nil, nil, true
end

function Evaluate()
    if not running then return end
    if InCombatLockdown() then Detach() return end
    if WindowOpen() then return end
    if not AnyKind() then Detach() return end
    local unit, plate, unknown = Target()
    if not unit then
        SetGate(unknown == true)   -- when in doubt, the game shows its target
        Detach()
        return
    end
    local db = M.db
    local kind, unable
    local object = Ask(UnitIsGameObject, unit) == true
    if object then
        local name = Ask(UnitName, unit)
        kind, unable = ObjectKind(unit, name)
        if IsFootlocker(unit, name) then kind = "footlocker" end
    elseif db.show.corpseLoot and HasLoot(unit) then
        kind, unable = "corpseLoot", false
    elseif db.show.skinning then
        local yes, low = Skinnable(unit)
        if yes then kind, unable = "skinning", low end
    end
    if not kind or (not object and kind ~= "corpseLoot" and kind ~= "skinning") then
        SetGate(false)
        Detach()
        -- A living unit picked: pause soft targeting (safe self-cast).
        if not object and PausesOnUnits() and Ask(UnitIsDead, unit) == false and Ask(UnitExists, unit) == true
           and not LeftAlone(unit) then
            Pause("unit", Ask(UnitGUID, unit))
        end
        return
    end
    local wanted = db.show[kind] == true and Allowed(kind)
    SetGate(wanted)
    if not wanted or not plate then Detach() return end
    local state = StateOf(unit, unable)
    if spark.anchor ~= plate or spark.retarget or spark.kind ~= kind then
        Detach()
        Hang(plate, state, kind)
    else
        Propose(state)
        if veilPlate == plate and GetTime() - veilAt >= 1 then
            veilAt = GetTime()
            pcall(VeilParts, plate)
        end
    end
    CorpseName(plate, unit, kind)
end

-- ---------------------------------------------------------------------------
-- Interaction icons
-- ---------------------------------------------------------------------------

local hiddenIcons, iconWanted, iconHooked, ownIconAlpha = {}, {}, {}, false

local function KindOfUnit(unit)
    if Ask(UnitIsGameObject, unit) == true then
        local k = ObjectKind(unit)
        if k == "herb" or k == "ore" or k == "quest" then return k end
        return "other"
    end
    if Ask(UnitIsDead, unit) == true then return "corpseLoot" end
    if Ask(UnitExists, unit) == true then return "npc" end
end

local function AnyIconHidden()
    if M.db.hideAllIcons then return true end
    for _, k in ipairs(ICON_KINDS) do
        if M.db.hideIcons[k] then return true end
    end
    return false
end

local function IconsOf(plate)
    local holder = IconFrame(plate)
    if holder and holder.SetAlpha then
        local icon = holder.Icon or holder.icon
        return { (type(icon) == "table" and icon.SetAlpha) and icon or holder }
    end
    -- Otherwise the textures that show a cursor picture.
    local out = {}
    local function look(f)
        if type(f) ~= "table" or not f.GetRegions then return end
        for _, r in ipairs({ f:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "Texture" then
                local file = Ask(r.GetTexture, r)
                local atlas = r.GetAtlas and Ask(r.GetAtlas, r)
                if (type(file) == "number" and byFileID[file])
                   or (type(file) == "string" and file:lower():find("cursor", 1, true))
                   or (type(atlas) == "string" and atlas:lower():find("cursor", 1, true)) then
                    out[#out + 1] = r
                end
            end
        end
    end
    look(plate)
    for _, c in ipairs({ plate:GetChildren() }) do
        if c ~= plate.UnitFrame then look(c) end
    end
    look(plate.UnitFrame)
    return out
end

local function IconAlpha(icon, a)
    ownIconAlpha = true; pcall(icon.SetAlpha, icon, a); ownIconAlpha = false
end

local function KeepIconHidden(icon, a)
    if ownIconAlpha or not hiddenIcons[icon] then return end
    if type(a) == "number" and not IsSecret(a) then iconWanted[icon] = a end
    if a ~= 0 then IconAlpha(icon, 0) end
end

local function ShowIcon(icon, show)
    if show then
        if hiddenIcons[icon] then
            hiddenIcons[icon] = nil
            local a = iconWanted[icon]
            iconWanted[icon] = nil
            IconAlpha(icon, (a and a > 0) and a or 1)
        end
        return
    end
    if not iconHooked[icon] then
        iconHooked[icon] = true
        pcall(hooksecurefunc, icon, "SetAlpha", KeepIconHidden)
    end
    if not hiddenIcons[icon] then
        local a = Ask(icon.GetAlpha, icon)
        iconWanted[icon] = type(a) == "number" and a or nil
        hiddenIcons[icon] = true
    end
    IconAlpha(icon, 0)
end

local function UpdateIcons(plate, unit)
    if plate.IsForbidden and plate:IsForbidden() then return end
    local db = M.db
    local hide = M.enabled and (db.hideAllIcons or (unit and db.hideIcons[KindOfUnit(unit) or ""] == true))
    for _, icon in ipairs(IconsOf(plate)) do ShowIcon(icon, not hide) end
end

local function UpdateAllIcons()
    if not (AnyIconHidden() or next(hiddenIcons)) then return end
    for unit in pairs(plateUnits) do
        local plate = PlateOf(unit)
        if plate then pcall(UpdateIcons, plate, unit) end
    end
end

-- Over NPCs without a nameplate the game draws the icon itself: for those
-- its own setting is switched off (and put back when the option goes).
local NPC_ICON_CVAR = "SoftTargetIconInteract"
local npcIconPending
local function ApplyNpcIcons()
    if InCombatLockdown() or WindowOpen() then npcIconPending = true return end
    npcIconPending = nil
    local db = M.db
    if M.enabled and (db.hideAllIcons or db.hideIcons.npc) then
        if db.savedNpcIcon == nil then
            local now = GetCV(NPC_ICON_CVAR)
            if type(now) ~= "string" then return end
            db.savedNpcIcon = now
        end
        SetCV(NPC_ICON_CVAR, 0)
    elseif db.savedNpcIcon ~= nil then
        SetCV(NPC_ICON_CVAR, db.savedNpcIcon)
        db.savedNpcIcon = nil
    end
end

-- ---------------------------------------------------------------------------
-- Polling, start and the game's events
-- ---------------------------------------------------------------------------

local poller = CreateFrame("Frame")
poller:Hide()
local since, iconSince = 0, 0
poller:SetScript("OnUpdate", function(_, dt)
    since, iconSince = since + dt, iconSince + dt
    if iconSince >= 1 then iconSince = 0; UpdateAllIcons() end
    if since < 0.12 then return end
    since = 0
    if InCombatLockdown() then
        if spark.anchor then Detach() end
        return
    end
    if not running or not AnyKind() then return end
    local window = WindowOpen()
    if paused == "unit" and not window and MayResume() then Resume() end
    UpdatePlateReach(window)
    Evaluate()
end)

local function UpdatePoller()
    poller:SetShown(M.enabled and ((running and AnyKind()) or AnyIconHidden()))
end

local function Refresh(force)
    if not running then return end
    if M.enabled and AnyKind() then
        ApplySettings(force)
    else
        Detach()
        RestoreSettings()
        LowerPlateReach()
    end
    UpdatePoller()
end

-- Game settings set back to 0 by something else (account sync after
-- login or a loading screen): put back on, unless the player did it in the
-- game's options this session.
local function Recheck()
    if not running or not M.enabled or not AnyKind() then return end
    if paused or InCombatLockdown() or WindowOpen() then return end
    local force = false
    for _, name in ipairs({ "SoftTargetInteract", "SoftTargetIconGameObject" }) do
        if GetCV(name) == "0" and not switchedOffByPlayer[name] then force = true end
    end
    ApplySettings(force)
end

local function Start()
    running = true
    LowerPlateReach()                       -- left raised by a crash
    if M.db.pausedInteract ~= nil and not InCombatLockdown() then Resume() end
    if M.enabled and AnyKind() then ApplySettings(true) end
    for _, s in ipairs({ 5, 15, 30, 60 }) do C_Timer.After(s, Recheck) end
    ApplyNpcIcons()
    UpdatePoller()
end

-- ---------------------------------------------------------------------------
-- Options
-- ---------------------------------------------------------------------------

local function Changed(force)
    if force then wipe(switchedOffByPlayer) end
    skinMemo.guid = nil
    Refresh(force)
end

local painters = {}   -- swatches to repaint after a reset

-- A checkbox with a colour swatch next to it, for one kind.
local function KindRow(kind)
    return { type = "custom", build = function(parent, width, m)
        local db = m.db
        local check = Style.Check(parent, KIND_LABEL[kind],
            function() return db.show[kind] end,
            function(v) db.show[kind] = v and true or false; Changed(v) end)
        check:SetPoint("TOPLEFT")
        local sw = CreateFrame("Button", nil, parent)
        sw:SetSize(18, 18)
        sw:SetPoint("TOPLEFT", 300, -2)
        local border = sw:CreateTexture(nil, "BACKGROUND")
        border:SetAllPoints()
        border:SetColorTexture(0, 0, 0, 1)
        local fill = sw:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", 1, -1)
        fill:SetPoint("BOTTOMRIGHT", -1, 1)
        local function paint()
            local c = db.colors[kind] or DEFAULT_COLOR[kind]
            fill:SetColorTexture(c[1], c[2], c[3], 1)
        end
        sw:SetScript("OnShow", paint)
        painters[#painters + 1] = paint
        paint()
        sw:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(L["Click to choose a colour."], 1, 1, 1)
            GameTooltip:Show()
        end)
        sw:SetScript("OnLeave", GameTooltip_Hide)
        sw:SetScript("OnClick", function()
            local c = db.colors[kind] or DEFAULT_COLOR[kind]
            local old = { c[1], c[2], c[3] }
            local function take(r, g, b)
                db.colors[kind] = { r, g, b }
                paint()
            end
            local function now()
                local r, g, b = ColorPickerFrame:GetColorRGB()
                take(r, g, b)
            end
            if ColorPickerFrame.SetupColorPickerAndShow then
                ColorPickerFrame:SetupColorPickerAndShow({
                    r = old[1], g = old[2], b = old[3], hasOpacity = false,
                    swatchFunc = now,
                    cancelFunc = function() take(old[1], old[2], old[3]) end,
                })
            else
                ColorPickerFrame.func = now
                ColorPickerFrame.hasOpacity = false
                ColorPickerFrame.cancelFunc = function() take(old[1], old[2], old[3]) end
                ColorPickerFrame:SetColorRGB(old[1], old[2], old[3])
                ColorPickerFrame:Hide()
                ColorPickerFrame:Show()
            end
        end)
        local function avail()
            local ok = Allowed(kind)
            if check.SetEnabled then check:SetEnabled(ok) end
            check:SetAlpha(ok and 1 or 0.45)
        end
        parent:SetScript("OnShow", avail)
        avail()
        return 22
    end }
end

local options = {
    { type = "header", label = L["What sparkles"] },
}
for _, k in ipairs(KINDS) do options[#options + 1] = KindRow(k) end
for _, e in ipairs({
    { type = "toggle", key = "ownProfessions", label = L["Only your own professions"],
      desc = L["Herbs, ore veins and corpses to skin only sparkle if this character knows Herbalism, Mining or Skinning."] },
    { type = "header", label = L["Colours"] },
    { type = "toggle", key = "colorize", label = L["Colour the sparkles"], desc = L["Off: every sparkle is golden."] },
    { type = "slider", key = "tint", label = L["Colour strength"], min = 0, max = 100, step = 5,
      format = function(v) return v .. " %" end },
    { type = "button", label = L["Reset colours"], func = function(m)
        for k, c in pairs(DEFAULT_COLOR) do m.db.colors[k] = { c[1], c[2], c[3] } end
        for _, paint in ipairs(painters) do paint() end
    end },
    { type = "header", label = L["Safe self-cast"] },
    { type = "text", label = L["Spells cast without a target could land on the player or NPC that soft targeting picked next to you. Only in combat: paused while you fight. In combat and on units: also while it has picked a living unit, until you have moved a few steps. In cities and inns it always pauses on units."] },
    { type = "select", key = "safeCast", label = L["Pause soft targeting"], width = 240, values = {
        { value = "off", label = L["Off"] }, { value = "combat", label = L["Only in combat"] },
        { value = "units", label = L["In combat and on units"] } } },
    { type = "select", key = "npcFilter", label = L["NPCs left alone"], width = 340, values = {
        { value = "all", label = L["All NPCs"] },
        { value = "services", label = L["Vendors, trainers, flight masters, innkeepers, bankers"] },
        { value = "traders", label = L["Only vendors and repairers"] },
        { value = "none", label = L["No NPCs"] } } },
    { type = "toggle", key = "cityStrict", label = L["Exempt no NPCs in cities and inns"] },
    { type = "header", label = L["Look"] },
    { type = "toggle", key = "hidePlate", label = L["Hide the nameplate under the sparkle"],
      desc = L["The sparkle hangs on the game's nameplate of the object. With this on, only the sparkle shows (on corpses with their grey name)."] },
    { type = "header", label = L["Hide interaction icons"] },
    { type = "text", label = L["The game's icon (gear, pickaxe, leaf, hand ...) over the chosen kinds is made invisible. The sparkles stay."] },
    { type = "toggle", key = "hideAllIcons", label = L["Hide all"] },
}) do options[#options + 1] = e end
local ICON_LABEL = { herb = L["Herbs"], ore = L["Ore veins"], quest = L["Quest objects"],
    corpseLoot = L["Corpses with loot"], other = L["Other objects"], npc = L["NPCs"] }
for _, k in ipairs(ICON_KINDS) do
    options[#options + 1] = { type = "toggle", label = ICON_LABEL[k], half = true,
        get = function() return M.db.hideIcons[k] end,
        set = function(v) M.db.hideIcons[k] = v and true or false; M:OnSettingChanged("hideIcons") end,
        disabled = function(m) return m.db.hideAllIcons end }
end

for k, c in pairs(DEFAULT_COLOR) do defaults.colors[k] = { c[1], c[2], c[3] } end

M = AIO:NewModule("sparkles", {
    title    = L["Herbs, ore and more sparkle"],
    short    = L["Sparkles on herbs, ore veins, quest objects, footlockers and corpses, each in its own colour."],
    desc     = L["The object you would use with the interact key sparkles as you come near it: herbs, ore veins, quest objects, footlockers that rogues can open, corpses with loot and, for skinners, corpses to skin. Out of reach the sparkle is dimmer; grey when you can't use it (skill too low, locked)."],
    category = "sparkles",
    default  = true,
    defaults = defaults,
    options  = options,
    conflicts = { "ForeverLootSparkles_Coloring", "Lueur" },
})

function M:OnEnable()
    if running then Refresh(true) end
    ApplyNpcIcons()
    UpdatePoller()
end

function M:OnDisable()
    Detach()
    if running then
        RestoreSettings()
        LowerPlateReach()
    end
    ApplyNpcIcons()
    for icon in pairs(hiddenIcons) do ShowIcon(icon, true) end
    UpdatePoller()
end

function M:OnSettingChanged(key)
    if key == "hidePlate" then
        if self.db.hidePlate and spark.anchor then Veil(spark.anchor) else Unveil() end
    elseif key == "hideAllIcons" or key == "hideIcons" then
        ApplyNpcIcons()
        for icon in pairs(hiddenIcons) do ShowIcon(icon, true) end
        UpdateAllIcons()
    elseif key == "safeCast" then
        local m = Mode()
        if paused and (m == "off" or (m == "combat" and paused == "unit")) then Resume() end
        backoff = 0
    elseif key == "npcFilter" or key == "cityStrict" then
        if paused == "unit" and not WindowOpen() then Resume() end
        backoff = 0
    elseif key == "ownProfessions" then
        skinMemo.guid = nil
        Evaluate()
    end
    UpdatePoller()
end

-- ---------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------

M:On("PLAYER_LOGIN", function()
    -- A few seconds later: account settings synced after login come first.
    C_Timer.After(6, Start)
end)
AIO:On("PLAYER_LOGIN", function()
    -- (Module events run only while it is on; the start is needed anyway to
    -- put settings back that a last session left changed.)
    if not M.enabled then
        C_Timer.After(6, function()
            running = true
            if M.db.saved or M.db.plateReach or M.db.pausedInteract or M.db.savedNpcIcon then
                RestoreSettings(); LowerPlateReach(); ApplyNpcIcons()
            end
        end)
    end
end)

M:On("PLAYER_ENTERING_WORLD", function()
    wipe(openTypes)
    LootClosed()
    Recheck()
    C_Timer.After(3, Recheck)
    ApplyNpcIcons()
end)

M:On("CVAR_UPDATE", function(name, value)
    if type(name) ~= "string" or IsSecret(name) then return end
    local n = name:lower()
    local cvar = (n == "softtargetinteract" and "SoftTargetInteract") or (n == "softtargeticongameobject" and "SoftTargetIconGameObject")
    if not cvar then return end
    if value == nil or IsSecret(value) then value = GetCV(cvar) end
    if tostring(value) ~= "0" then
        switchedOffByPlayer[cvar] = nil
    elseif not paused then
        -- Switched off in the game's options window: the player's choice.
        for _, f in ipairs({ "SettingsPanel", "InterfaceOptionsFrame", "VideoOptionsFrame" }) do
            if _G[f] and _G[f]:IsShown() then switchedOffByPlayer[cvar] = true end
        end
    end
end)

M:On("PLAYER_REGEN_DISABLED", function()
    LowerPlateReach()
    if running and AnyKind() then
        SetGate(false)
        Detach()
        if Mode() ~= "off" then Pause("combat") end
    end
end)

M:On("PLAYER_REGEN_ENABLED", function()
    if pendingAfterFight == "apply" then ApplySettings(false)
    elseif pendingAfterFight == "restore" then RestoreSettings() end
    pendingAfterFight = nil
    if paused == "combat" then Resume() end
    if npcIconPending then ApplyNpcIcons() end
    Recheck()
    Evaluate()
end)

M:On("PLAYER_LOGOUT", function() LowerPlateReach() end)

M:On("LOOT_OPENED", function()
    LootClosed()
    local now = GetTime()
    local function mark(g) if type(g) == "string" and not IsSecret(g) then lootOpenAt[g] = now; lootClosedAt[g] = nil end end
    if GetLootSourceInfo then
        for slot = 1, Ask(GetNumLootItems) or 0 do mark(Ask(GetLootSourceInfo, slot)) end
    end
    mark(Ask(UnitGUID, SOFT))
    mark(Ask(UnitGUID, "target"))
    if spark.kind == "corpseLoot" then Detach() end
end)
M:On("LOOT_CLOSED", function() LootClosed(); Evaluate() end)

M:On("QUEST_LOG_UPDATE", function() objectivesDirty = true; wipe(questOf); questOfCount = 0 end)
M:On("SKILL_LINES_CHANGED", function() skinMemo.guid = nil end)

M:On("NAME_PLATE_UNIT_ADDED", function(unit)
    plateUnits[unit] = true
    local plate = PlateOf(unit)
    if plate and (AnyIconHidden() or next(hiddenIcons)) then
        pcall(UpdateIcons, plate, unit)
        C_Timer.After(0.05, UpdateAllIcons)   -- the game may set the icon a frame later
    end
    Evaluate()
end)
M:On("NAME_PLATE_UNIT_REMOVED", function(unit)
    plateUnits[unit] = nil
    local plate = PlateOf(unit)
    local a = spark.anchor
    if a and (plate == a or (not plate and a.namePlateUnitToken == unit)) then Detach() end
    if plate and not (plate.IsForbidden and plate:IsForbidden()) then
        for _, icon in ipairs(IconsOf(plate)) do ShowIcon(icon, true) end   -- back to the pool clean
    end
end)

M:On("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(t) openTypes[t or "?"] = true end)
M:On("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", function(t)
    if t ~= nil and openTypes[t] then openTypes[t] = nil else wipe(openTypes) end
    Evaluate()
end)

M:On("PLAYER_SOFT_INTERACT_CHANGED", function(old, new)
    if not IsSecret(old) and not IsSecret(new) and old and new and old ~= new then
        spark.retarget = spark.anchor ~= nil
    end
    Evaluate()
    UpdateAllIcons()
end)

-- ---------------------------------------------------------------------------
-- /aio sparkles: what the module sees on the interaction target
-- ---------------------------------------------------------------------------

M.slash = "sparkles"
function M:Slash()
    local function out(...)
        local t = {}
        for i = 1, select("#", ...) do t[#t + 1] = tostring((select(i, ...))) end
        self:Print("  " .. table.concat(t, " "))
    end
    self:Print("sparkles: interaction target")
    out("running=", running, "paused=", paused, "gate=", gate, "safeCast=", Mode(), "npcFilter=", Filter(),
        "window=", WindowOpen())
    out("Interact=", GetCV("SoftTargetInteract"), "IconGameObject=", GetCV("SoftTargetIconGameObject"),
        "NameplateInteract=", GetCV("SoftTargetNameplateInteract"), "Range=", GetCV("SoftTargetInteractRange"))
    local unit, plate, unknown = Target()
    out("unit=", unit, "plate=", plate ~= nil, "unknown=", unknown)
    local u = unit or SOFT
    local name = Ask(UnitName, u)
    out("name=", name, "objectID=", ObjectID(u), "object=", Ask(UnitIsGameObject, u), "dead=", Ask(UnitIsDead, u))
    local file, atlas = CursorOf(u)
    out("cursor=", file, atlas, "kind=", ObjectKind(u, name), "footlocker=", IsFootlocker(u, name))
    out("sparkle=", spark.frame and spark.frame:IsShown(), spark.kind, spark.state)
end
