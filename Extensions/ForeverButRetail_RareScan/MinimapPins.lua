local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local RareScan = ns:GetModule("RareScan")

-- Same pattern as the Gather module's MinimapPins, rebuilt here (module-owned, not shared).
local MinimapPins = { active = false }
RareScan.Minimap = MinimapPins

local PIN_SIZE = 14
local UPDATE_INTERVAL = 0.2
local ZONE_EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }

local pins = {}
local currentMapID
local currentEntries = {}
local updater = CreateFrame("Frame")
updater:Hide()

-- Cache of world size in yards per map.
local mapSizes = {}
local function MapSize(mapID)
    local size = mapSizes[mapID]
    if size == nil then
        local width, height = C_Map.GetMapWorldSize(mapID)
        size = (width and width > 0 and height and height > 0) and { width, height } or false
        mapSizes[mapID] = size
    end
    if size then
        return size[1], size[2]
    end
end

-- nil in instances/PvP where the client hides the player position.
local function PlayerPosition(mapID)
    if not mapID then
        return nil
    end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos or ns:IsSecret(pos) then
        return nil
    end
    local x, y = pos:GetXY()
    if not x or ns:IsSecret(x) or (x == 0 and y == 0) then
        return nil
    end
    return x, y
end

local function GetPin(index)
    local pin = pins[index]
    if not pin then
        pin = RareScan:CreatePin(Minimap, PIN_SIZE)
        pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
        pins[index] = pin
    end
    return pin
end

local function HidePinsFrom(index)
    for i = index, #pins do
        pins[i]:Hide()
        pins[i].entry = nil
    end
end

-- Radians the minimap is turned by; 0 when it is fixed north-up.
local function GetMinimapRotation()
    if not GetCVarBool("rotateMinimap") then
        return 0
    end
    if C_Minimap.IsRotateMinimapIgnored and C_Minimap.IsRotateMinimapIgnored() then
        return 0
    end
    return GetPlayerFacing() or 0
end

local function ShowPin(index, entry, offsetX, offsetY)
    local pin = GetPin(index)
    if pin.entry ~= entry then
        RareScan:SetPinEntry(pin, entry)
    end
    pin:SetScale(RareScan:PinScale(entry.kind))
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", Minimap, "CENTER", offsetX, offsetY)
    pin:Show()
end

-- Last inputs of UpdatePins; standing still (most of the time) costs nothing.
local lastX, lastY, lastRotation, lastRadius, lastSize

local function UpdatePins()
    if not Minimap:IsVisible() then
        return
    end
    local playerX, playerY = PlayerPosition(currentMapID)
    local width, height = MapSize(currentMapID)
    local radius = C_Minimap.GetViewRadius()
    if not (playerX and width and radius and radius > 0) then
        lastX = nil
        HidePinsFrom(1)
        return
    end
    local halfSize = Minimap:GetWidth() / 2
    local rotation = GetMinimapRotation()
    if playerX == lastX and playerY == lastY and rotation == lastRotation and radius == lastRadius
        and halfSize == lastSize then
        return
    end
    lastX, lastY, lastRotation, lastRadius, lastSize = playerX, playerY, rotation, radius, halfSize
    local pixelsPerYard = halfSize / radius
    local maxPixels = halfSize - PIN_SIZE / 2
    local cosR, sinR = math.cos(rotation), math.sin(rotation)
    local used = 0
    for _, entry in ipairs(currentEntries) do
        -- Map y grows southwards, screen y upwards.
        local east = (entry.x - playerX) * width
        local north = (playerY - entry.y) * height
        local x = (east * cosR + north * sinR) * pixelsPerYard
        local y = (north * cosR - east * sinR) * pixelsPerYard
        if x * x + y * y <= maxPixels * maxPixels then
            used = used + 1
            ShowPin(used, entry, x, y)
        end
    end
    HidePinsFrom(used + 1)
end

local elapsedSinceUpdate = 0
ns:SetScript(updater, "OnUpdate", function(_, elapsed)
    elapsedSinceUpdate = elapsedSinceUpdate + elapsed
    if elapsedSinceUpdate >= UPDATE_INTERVAL then
        elapsedSinceUpdate = 0
        UpdatePins()
    end
end)

function MinimapPins:Refresh()
    currentMapID = C_Map.GetBestMapForUnit("player")
    currentEntries = (self.active and RareScan.db.showMinimapPins) and RareScan:GetSightings(currentMapID) or {}
    lastX = nil
    HidePinsFrom(1)
    if #currentEntries > 0 then
        elapsedSinceUpdate = UPDATE_INTERVAL
        updater:Show()
    else
        updater:Hide()
    end
end

local function OnZoneChanged(self)
    self:Refresh()
end

function MinimapPins:Enable()
    if self.active then
        return
    end
    self.active = true
    for _, event in ipairs(ZONE_EVENTS) do
        ns:RegisterEvent(event, self, OnZoneChanged)
    end
    self:Refresh()
end

function MinimapPins:Disable()
    self.active = false
    ns:UnregisterAllEvents(self)
    self:Refresh()
end
