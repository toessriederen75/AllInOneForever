-- AllInOne: where to turn in finished quests, on the continent and world
-- map. The game shows the turn-in mark of a finished quest only on the zone
-- map; this puts the same mark on the maps above it. Pointing at a mark
-- names the quest and the zone.
--
-- The places come from the game itself (the quest marks of each zone), set
-- onto the open map through the game's own map conversion.
--
-- Cost: nothing while the map is closed. Opening or changing the map reads
-- the quest marks of the zones on it once and places a few textures.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L

if GetLocale() == "deDE" then
    L["Quest turn-ins on the continent map"] = "Quest-Abgaben auf der Kontinentkarte"
    L["Shows where to turn in finished quests on continent and world maps."] =
        "Zeigt auf Kontinent- und Weltkarte, wo du fertige Quests abgeben kannst."
    L["The game shows where to turn in a finished quest only on the zone map. This puts the same mark on the continent and the world map. Point at a mark to see the quest and the zone."] =
        "Das Spiel zeigt, wo du eine fertige Quest abgibst, nur auf der Zonenkarte. Dieses Modul setzt dieselbe Markierung auch auf Kontinent- und Weltkarte. Zeig darauf, um Quest und Zone zu sehen."
    L["Mark size"]                = "Grösse der Markierungen"
    L["Ready to turn in"]         = "Bereit zur Abgabe"
end

local M = AIO:NewModule("questturnin", {
    title    = L["Quest turn-ins on the continent map"],
    short    = L["Shows where to turn in finished quests on continent and world maps."],
    desc     = L["The game shows where to turn in a finished quest only on the zone map. This puts the same mark on the continent and the world map. Point at a mark to see the quest and the zone."],
    category = "maps",
    default  = true,
    defaults = { size = 24 },
    -- Questie puts its own marks on the world map.
    conflicts = { "Questie" },
    options  = {
        { type = "slider", key = "size", label = L["Mark size"], min = 14, max = 40, step = 2 },
    },
})

local CQ = C_QuestLog or {}
local MT = Enum and Enum.UIMapType or {}
local ZONE, CONTINENT = MT.Zone or 3, MT.Continent or 2

-- ---------------------------------------------------------------------------
-- Finished quests and where they go
-- ---------------------------------------------------------------------------

local function IsDone(questID)
    if CQ.ReadyForTurnIn then
        local ok, r = pcall(CQ.ReadyForTurnIn, questID)
        if ok and r then return true end
    end
    if CQ.IsComplete then
        local ok, r = pcall(CQ.IsComplete, questID)
        if ok and r then return true end
    end
    return false
end

local function Title(questID)
    if CQ.GetTitleForQuestID then
        local ok, t = pcall(CQ.GetTitleForQuestID, questID)
        if ok and type(t) == "string" then return t end
    end
    return ("Quest %d"):format(questID)
end

local function NameOf(mapID)
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    return info and info.name or tostring(mapID)
end

--- Where a point of a zone map lies on map `mapID` (0..1 each), or nil.
local function Convert(zone, x, y, mapID)
    if not (C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return end
    local ok, continent, world = pcall(C_Map.GetWorldPosFromMapPos, zone, CreateVector2D(x, y))
    if not (ok and continent and world) then return end
    local ok2, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, world, mapID)
    if not (ok2 and type(pos) == "table" and pos.GetXY) then return end
    local px, py = pos:GetXY()
    if not px or px < 0 or px > 1 or py < 0 or py > 1 then return end
    return px, py
end

--- Every finished quest with a mark in a zone under `mapID`:
--- list of { id, zone, x, y } (x, y on `mapID`).
local function Collect(mapID)
    local out = {}
    if not (CQ.GetQuestsOnMap and C_Map.GetMapChildrenInfo) then return out end
    local ok, zones = pcall(C_Map.GetMapChildrenInfo, mapID, ZONE, true)
    if not ok or type(zones) ~= "table" then return out end
    local seen = {}
    for _, z in ipairs(zones) do
        local ok2, quests = pcall(CQ.GetQuestsOnMap, z.mapID)
        if ok2 and type(quests) == "table" then
            for _, q in ipairs(quests) do
                local id = q.questID
                if id and not seen[id] and q.x and IsDone(id) then
                    local x, y = Convert(z.mapID, q.x, q.y, mapID)
                    if x then
                        seen[id] = true
                        out[#out + 1] = { id = id, zone = z.mapID, x = x, y = y }
                    end
                end
            end
        end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Marks on the map canvas
-- ---------------------------------------------------------------------------

local pins = {}
local layer

local function Canvas()
    local wm = _G.WorldMapFrame
    return wm and wm.ScrollContainer and wm.ScrollContainer.Child
end

local function Scale()
    local wm = _G.WorldMapFrame
    local s = wm and wm.GetCanvasScale and wm:GetCanvasScale() or 1
    return (s and s > 0) and s or 1
end

local function Rescale()
    if not layer then return end
    local size = M.db.size / Scale()
    for _, p in ipairs(pins) do
        if p:IsShown() then p:SetSize(size, size) end
    end
end

local function PinEnter(p)
    GameTooltip:SetOwner(p, "ANCHOR_RIGHT")
    for _, q in ipairs(p.quests) do
        GameTooltip:AddLine(Title(q.id), 1, 0.82, 0)
    end
    GameTooltip:AddLine(L["Ready to turn in"] .. " – " .. NameOf(p.zone), 1, 1, 1)
    GameTooltip:Show()
end

local function SetIcon(tex)
    if tex.SetAtlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestTurnin") then
        tex:SetAtlas("QuestTurnin")
    else
        tex:SetTexture("Interface\\GossipFrame\\ActiveQuestIcon")
    end
end

local function Pin(i)
    local p = pins[i]
    if p then return p end
    p = CreateFrame("Frame", nil, layer)
    p:EnableMouse(true)
    -- Clicks go on to the map (zooming in works as before).
    if p.SetPropagateMouseClicks then p:SetPropagateMouseClicks(true) end
    p.tex = p:CreateTexture(nil, "OVERLAY")
    p.tex:SetAllPoints()
    SetIcon(p.tex)
    p:SetScript("OnEnter", PinEnter)
    p:SetScript("OnLeave", GameTooltip_Hide)
    pins[i] = p
    return p
end

function M:Refresh()
    local canvas = Canvas()
    if not canvas then return end
    if not layer then
        layer = CreateFrame("Frame", nil, canvas)
        layer:SetAllPoints(canvas)
    end
    local top = AIO.MapLayerLevel(canvas)
    if layer:GetFrameLevel() ~= top then layer:SetFrameLevel(top) end
    local wm = _G.WorldMapFrame
    local mapID = self.enabled and wm and wm:IsShown() and wm.GetMapID and wm:GetMapID()
    local n = 0
    local info = mapID and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    -- Zone maps have the game's own marks; only maps above them get ours.
    if info and info.mapType and info.mapType <= CONTINENT then
        local w, h = canvas:GetSize()
        -- Quests whose marks fall on one spot share one mark.
        local bySpot = {}
        for _, q in ipairs(Collect(mapID)) do
            local key = ("%.3f:%.3f"):format(q.x, q.y)
            local p = bySpot[key]
            if not p then
                n = n + 1
                p = Pin(n)
                p.zone, p.quests = q.zone, {}
                p:SetFrameLevel(top + 3)
                p:ClearAllPoints()
                p:SetPoint("CENTER", layer, "TOPLEFT", q.x * w, -q.y * h)
                p:Show()
                bySpot[key] = p
            end
            p.quests[#p.quests + 1] = q
        end
    end
    self.placed = n
    for i = n + 1, #pins do pins[i]:Hide() end
    Rescale()
end

-- ---------------------------------------------------------------------------
-- Hooks
-- ---------------------------------------------------------------------------

local pending
local function Soon(delay)
    if pending then return end
    pending = true
    C_Timer.After(type(delay) == "number" and delay or 0.2, function() pending = false; M:Refresh() end)
end

-- Another map: the marks of the old one go at once (they would stand on the
-- new map for a moment), the new ones come on the next frame.
local function MapChanged()
    for _, p in ipairs(pins) do p:Hide() end
    Soon(0)
end

local hooked = false
local function Hook()
    local wm = _G.WorldMapFrame
    if hooked or not wm then return end
    hooked = true
    wm:HookScript("OnShow", function() Soon(0) end)
    if wm.OnMapChanged then hooksecurefunc(wm, "OnMapChanged", MapChanged) end
    if wm.SetMapID then hooksecurefunc(wm, "SetMapID", MapChanged) end
    if wm.OnCanvasScaleChanged then hooksecurefunc(wm, "OnCanvasScaleChanged", Rescale) end
    if wm.ScrollContainer then wm.ScrollContainer:HookScript("OnSizeChanged", Soon) end
end

function M:OnEnable() Hook(); self:Refresh() end
function M:OnDisable() self:Refresh() end
function M:OnSettingChanged() self:Refresh() end

M:On("QUEST_LOG_UPDATE", function()
    local wm = _G.WorldMapFrame
    if wm and wm:IsShown() then Soon() end
end)
M:On("ADDON_LOADED", function(name) if name == "Blizzard_WorldMap" then Hook() end end)
M:On("PLAYER_ENTERING_WORLD", function() Hook() end)

--- /aio turnin: what the module sees on the open map.
M.slash = "turnin"
function M:Slash()
    local wm = _G.WorldMapFrame
    local id = wm and wm.GetMapID and wm:GetMapID()
    local zones = id and C_Map.GetMapChildrenInfo and select(2, pcall(C_Map.GetMapChildrenInfo, id, ZONE, true))
    self:Print(("turnin: map %s (%s), %d zones, %d marks, GetQuestsOnMap %s"):format(
        tostring(id), id and NameOf(id) or "-", type(zones) == "table" and #zones or 0,
        self.placed or 0, CQ.GetQuestsOnMap and "yes" or "no"))
end
