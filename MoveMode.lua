-- AllInOne: the move mode. Shows a box for everything that can be moved on
-- the screen, also for what is hidden right now (a reminder with nothing to
-- remind of). Drag the boxes, then "Done". /aio move or the options window.
--
-- The boxes are frames of our own; a module's frame itself is only placed
-- anew after a drag, by the module, and never in combat.

local ADDON, ns = ...
if ns.env then setfenv(1, ns.env) end
local AIO, L = ns.AIO, ns.L
local Style = AIO.Style
local C = Style.color

if GetLocale() == "deDE" then
    L["Done"] = "Fertig"
    L["Drag the boxes where you want them. Right-click a box: back to its default position."] =
        "Zieh die Kästen dorthin, wo du sie haben willst. Rechtsklick auf einen Kasten: zurück zur Standardposition."
    L["Not in combat."] = "Nicht im Kampf."
    L["Nothing to move: every module with something on the screen is switched off."] =
        "Nichts zu verschieben: Alle Module, die etwas auf dem Bildschirm zeigen, sind ausgeschaltet."
end

-- Module, name of its frame, and the size of the box while the frame has none.
local ELEMENTS = {
    { key = "infobar",      frame = "AllInOneInfoBar", bar = true },
    { key = "questtracker", frame = "AllInOneQuestTracker", size = function(db) return db.width, 160 end },
    { key = "buffs",        frame = "AllInOneBuffReminder", size = function(db) return db.size, db.size end, scaled = true },
    { key = "consumables",  frame = "AllInOneConsumables",  size = function() return 150, 34 end, scaled = true },
    { key = "wellfed",      frame = "AllInOneWellFed",      size = function(db) return db.size, db.size end },
    { key = "furyreminder", frame = "AllInOneFuryReminder", size = function(db) return db.size, db.size end },
    { key = "blessings",    frame = "AllInOneblessings",    size = function(db) return db.size, db.size end },
    { key = "seals",        frame = "AllInOneseals",        size = function(db) return db.size, db.size end },
    { key = "teleports",    frame = "AllInOneteleports",    size = function(db) return db.size, db.size end },
    { key = "portals",      frame = "AllInOneportals",      size = function(db) return db.size, db.size end },
}

local boxes, banner, reopen = {}, nil, nil

local function Round(v) return math.floor(v + 0.5) end

--- Does this character have the module at all (not one of another class)?
local function Has(m)
    for _, cat in ipairs(AIO.categories) do
        if cat.key == m.category then return true end
    end
    return false
end

--- Puts a box over its element, in that element's own anchor and scale.
local function PlaceBox(box)
    local el, m = box.el, box.module
    local f = _G[el.frame]
    box:ClearAllPoints()
    if el.bar then
        box:SetScale(1)
        box:SetSize(math.max(f:GetWidth() or 0, 60), math.max(f:GetHeight() or 0, 16))
        box:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", f:GetLeft() or 0, f:GetBottom() or 0)
    else
        local p = m.db.point or m.defaults.point
        local w, h = el.size(m.db)
        if f and f:IsShown() and (f:GetWidth() or 0) > 20 then
            w, h = f:GetWidth(), math.max(f:GetHeight() or 0, 20)
        end
        box:SetScale(el.scaled and m.db.scale or 1)
        box:SetSize(w, h)
        box:SetPoint(p[1], UIParent, p[3] or p[1], p[4] or 0, p[5] or 0)
    end
    -- The name inside a wide box, else above it (below at the screen's top).
    box.label:ClearAllPoints()
    if box:GetWidth() >= 140 then
        box.label:SetPoint("CENTER")
    elseif ((box:GetTop() or 0) + 24) * box:GetScale() > (UIParent:GetHeight() or 0) then
        box.label:SetPoint("TOP", box, "BOTTOM", 0, -3)
    else
        box.label:SetPoint("BOTTOM", box, "TOP", 0, 3)
    end
end

--- Saves where a box was dropped: the way it went is added to the saved
--- position, so its anchor stays the same whatever size the box has.
local function Drop(box)
    if not box.fromLeft then return end
    box:StopMovingOrSizing()
    local left, top = box:GetLeft(), box:GetTop()
    local dx, dy = (left or box.fromLeft) - box.fromLeft, (top or box.fromTop) - box.fromTop
    box.fromLeft, box.fromTop = nil, nil
    local m = box.module
    if box.el.bar then
        local f = _G[box.el.frame]
        f:ClearAllPoints()
        f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", box:GetLeft() or 0, box:GetBottom() or 0)
        m:SavePosition()
    else
        local p = m.db.point or m.defaults.point
        m.db.point = { p[1], "UIParent", p[3] or p[1], Round((p[4] or 0) + dx), Round((p[5] or 0) + dy) }
        m:Place()
    end
    PlaceBox(box)
end

local function Reset(box)
    local m = box.module
    if box.el.bar then
        m.db.x, m.db.y = nil, nil
    else
        m.db.point = nil
        AIO.CopyDefaults(m.db, m.defaults)
    end
    m:Place()
    PlaceBox(box)
end

local function Box(el, m)
    local box = boxes[el.key]
    if not box then
        box = CreateFrame("Button", nil, UIParent)
        box:SetFrameStrata("DIALOG")
        box:SetMovable(true)
        box:SetClampedToScreen(true)
        box:EnableMouse(true)
        box:RegisterForDrag("LeftButton")
        box:RegisterForClicks("RightButtonUp")
        Style.Flat(box, { C.accent[1], C.accent[2], C.accent[3], 0.35 }, C.accent)
        box.label = Style.Text(box, 12)
        box.label:SetText(m.title or el.key)
        box:SetScript("OnDragStart", function(self)
            self.fromLeft, self.fromTop = self:GetLeft(), self:GetTop()
            if self.fromLeft and self.fromTop then self:StartMoving() else self.fromLeft = nil end
        end)
        box:SetScript("OnDragStop", Drop)
        box:SetScript("OnClick", Reset)
        box.el, box.module = el, m
        boxes[el.key] = box
    end
    return box
end

local function Banner()
    banner = CreateFrame("Frame", "AllInOneMoveBanner", UIParent)
    banner:SetFrameStrata("FULLSCREEN")
    banner:SetSize(640, 36)
    banner:SetPoint("TOP", 0, -120)
    banner:EnableMouse(true)
    banner:Hide()
    Style.Flat(banner, C.panel, C.accent)
    local t = Style.Text(banner, 12)
    t:SetPoint("LEFT", 12, 0)
    t:SetPoint("RIGHT", -96, 0)
    t:SetJustifyH("LEFT")
    t:SetText(L["Drag the boxes where you want them. Right-click a box: back to its default position."])
    local done = Style.Button(banner, L["Done"], 76, 24, function() banner:Hide() end)
    done:SetPoint("RIGHT", -8, 0)
    banner:SetScript("OnHide", function() AIO:MoveMode(false) end)
    tinsert(UISpecialFrames, "AllInOneMoveBanner")   -- Escape ends it too
end

--- Switches the move mode on or off. `fromOptions`: reopen the options after.
function AIO:MoveMode(on, fromOptions)
    if not on then
        if not self.moving then return end
        self.moving = nil
        for _, box in pairs(boxes) do Drop(box); box:Hide() end
        banner:Hide()
        if reopen then reopen = nil; self:OpenOptions() end
        return
    end
    if self.moving then return end
    if InCombatLockdown() then self:Print(L["Not in combat."]) return end
    local any = false
    for _, el in ipairs(ELEMENTS) do
        local m = self.modules[el.key]
        if m and m.enabled and Has(m) and (not el.bar or _G[el.frame]) then
            local box = Box(el, m)
            PlaceBox(box)
            box:Show()
            any = true
        end
    end
    if not any then
        self:Print(L["Nothing to move: every module with something on the screen is switched off."])
        return
    end
    if not banner then Banner() end
    self.moving = true
    banner:Show()
    local options = _G.AllInOneOptions
    reopen = fromOptions and options and options:IsShown() or nil
    if options then options:Hide() end
end

-- A fight ends it (this comes just before frames are locked).
AIO:On("PLAYER_REGEN_DISABLED", function()
    if AIO.moving then
        reopen = nil
        AIO:MoveMode(false)
    end
end)
