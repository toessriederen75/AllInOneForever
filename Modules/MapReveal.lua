-- AllInOne: reveal the whole map. The parts of a zone map you haven't
-- explored yet are drawn too, tinted so you can tell them from the explored
-- ones. Off by default.
--
-- Data: MapRevealData.lua (map art -> hidden pieces). The pieces you have
-- explored are left to Blizzard; ours fill the rest, on a layer just above
-- the map's own art.
--
-- Cost: textures only while the world map is open, reused between maps.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L

if GetLocale() == "deDE" then
    L["Reveal the whole map"]   = "Ganze Karte aufdecken"
    L["Unexplored parts of the map are shown too."] = "Nicht erkundete Teile der Karte werden auch gezeigt."
    L["The parts of a zone map you haven't explored yet are drawn too, tinted so you can tell them from the explored ones."] =
        "Die Teile einer Zonenkarte, die du noch nicht erkundet hast, werden auch gezeichnet, eingefärbt, damit du sie von den erkundeten unterscheidest."
    L["Tint unexplored parts"]  = "Nicht erkundete Teile einfärben"
    L["Brightness of unexplored parts"] = "Helligkeit nicht erkundeter Teile"
end

local M = AIO:NewModule("mapreveal", {
    title    = L["Reveal the whole map"],
    short    = L["Unexplored parts of the map are shown too."],
    desc     = L["The parts of a zone map you haven't explored yet are drawn too, tinted so you can tell them from the explored ones."],
    category = "maps",
    default  = false,
    defaults = { tint = true, alpha = 100 },
    options  = {
        { type = "toggle", key = "tint", label = L["Tint unexplored parts"] },
        { type = "slider", key = "alpha", label = L["Brightness of unexplored parts"], min = 30, max = 100, step = 5 },
    },
})

local TILE = 256
local TINT = { 0.55, 0.75, 1 }    -- a light blue, like a map seen from afar

local layer
local textures, used = {}, 0

local function Canvas()
    local wm = _G.WorldMapFrame
    return wm and wm.ScrollContainer and wm.ScrollContainer.Child
end

local function Texture()
    used = used + 1
    local t = textures[used]
    if not t then
        t = layer:CreateTexture(nil, "ARTWORK")
        textures[used] = t
    end
    return t
end

--- Size in the map's own pixels (the pieces' offsets are in these).
local function ArtSize(mapID)
    if C_Map and C_Map.GetMapArtLayers then
        local ok, layers = pcall(C_Map.GetMapArtLayers, mapID)
        if ok and layers and layers[1] then return layers[1].layerWidth, layers[1].layerHeight end
    end
    return 1002, 668
end

--- The pieces Blizzard draws already: "width:height:x:y" -> true.
local function Explored(mapID)
    local done = {}
    if C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures then
        local ok, list = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
        if ok and type(list) == "table" then
            for _, e in ipairs(list) do
                done[("%d:%d:%d:%d"):format(e.textureWidth, e.textureHeight, e.offsetX, e.offsetY)] = true
            end
        end
    end
    return done
end

local function PowerOfTwo(n)
    local p = 16
    while p < n do p = p * 2 end
    return p
end

--- One piece: split into tiles of 256 pixels, the last row and column cut.
local function Piece(key, files, scale)
    local w, h, x, y = key:match("^(%d+):(%d+):(%d+):(%d+)$")
    w, h, x, y = tonumber(w), tonumber(h), tonumber(x), tonumber(y)
    if not w then return end
    local ids = {}
    for id in files:gmatch("%d+") do ids[#ids + 1] = tonumber(id) end
    local wide, tall = math.ceil(w / TILE), math.ceil(h / TILE)
    local db = M.db
    local a = (db.alpha or 100) / 100
    for row = 1, tall do
        local ph = (row < tall) and TILE or (h - TILE * (tall - 1))
        local fh = (row < tall) and TILE or PowerOfTwo(ph)
        for col = 1, wide do
            local id = ids[(row - 1) * wide + col]
            if id then
                local pw = (col < wide) and TILE or (w - TILE * (wide - 1))
                local fw = (col < wide) and TILE or PowerOfTwo(pw)
                local t = Texture()
                t:SetTexture(id)
                t:SetTexCoord(0, pw / fw, 0, ph / fh)
                t:SetSize(pw * scale, ph * scale)
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", layer, "TOPLEFT", (x + TILE * (col - 1)) * scale, -(y + TILE * (row - 1)) * scale)
                if db.tint then t:SetVertexColor(TINT[1] * a, TINT[2] * a, TINT[3] * a) else t:SetVertexColor(a, a, a) end
                t:Show()
            end
        end
    end
end

function M:Refresh()
    local canvas = Canvas()
    if not canvas then return end
    if not layer then
        layer = CreateFrame("Frame", nil, canvas)
        layer:SetAllPoints(canvas)
    end
    -- Just above the map's art, below the explored pieces and every pin.
    local wm = _G.WorldMapFrame
    local level = (canvas:GetFrameLevel() or 0) + 1
    local get = wm and wm.GetPinFrameLevelsManager
    if type(get) == "function" then
        local ok, levels = pcall(get, wm)
        if ok and type(levels) == "table" and levels.GetValidFrameLevel then
            local found, l = pcall(levels.GetValidFrameLevel, levels, "PIN_FRAME_LEVEL_MAP_EXPLORATION")
            if found and type(l) == "number" and l > 1 then level = l - 1 end
        end
    end
    if layer:GetFrameLevel() ~= level then layer:SetFrameLevel(level) end

    used = 0
    local mapID = self.enabled and wm and wm:IsShown() and wm.GetMapID and wm:GetMapID()
    local art = mapID and C_Map and C_Map.GetMapArtID and C_Map.GetMapArtID(mapID)
    local pieces = art and ns.MapReveal and ns.MapReveal[art]
    local cw = canvas:GetWidth()
    if pieces and cw and cw > 0 then
        local artW = ArtSize(mapID)
        local scale = cw / (artW or 1002)
        local done = Explored(mapID)
        for key, files in pairs(pieces) do
            if not done[key] then Piece(key, files, scale) end
        end
    end
    for i = used + 1, #textures do textures[i]:Hide() end
end

local hooked = false
local function Hook()
    local wm = _G.WorldMapFrame
    if hooked or not wm then return end
    hooked = true
    local function Soon() M:Refresh(); C_Timer.After(0, function() M:Refresh() end) end
    wm:HookScript("OnShow", Soon)
    if wm.OnMapChanged then hooksecurefunc(wm, "OnMapChanged", Soon) end
    if wm.ScrollContainer then wm.ScrollContainer:HookScript("OnSizeChanged", function() M:Refresh() end) end
end

function M:OnEnable() Hook(); self:Refresh() end
function M:OnDisable() self:Refresh() end
function M:OnSettingChanged() self:Refresh() end

M:On("ADDON_LOADED", function(name) if name == "Blizzard_WorldMap" then Hook() end end)
M:On("PLAYER_ENTERING_WORLD", function() Hook() end)
M:On("MAP_EXPLORATION_UPDATED", function() M:Refresh() end)
