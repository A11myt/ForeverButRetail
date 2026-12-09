local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local Gather = ns:GetModule("Gather")

local MinimapPins = { active = false }
Gather.Minimap = MinimapPins

local PIN_SIZE = 12
local UPDATE_INTERVAL = 0.2
local ZONE_EVENTS = { "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }

local pins = {}
local currentMapID
local currentNodes = {}
local updater = CreateFrame("Frame")
updater:Hide()

local function GetPin(index)
    local pin = pins[index]
    if not pin then
        pin = Gather:CreatePin(Minimap, PIN_SIZE)
        pin:SetFrameLevel(Minimap:GetFrameLevel() + 5)
        pins[index] = pin
    end
    return pin
end

local function HidePinsFrom(index)
    for i = index, #pins do
        pins[i]:Hide()
        pins[i].node = nil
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

local function ShowPin(index, node, offsetX, offsetY)
    local pin = GetPin(index)
    if pin.node ~= node then
        Gather:SetPinNode(pin, node, Gather.db.minimapStyle)
    end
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
    local _, playerX, playerY = Gather:GetPlayerPosition(currentMapID)
    local width, height = Gather:GetMapSize(currentMapID)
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
    for _, node in ipairs(currentNodes) do
        -- Map y grows southwards, screen y upwards.
        local east = (node.x - playerX) * width
        local north = (playerY - node.y) * height
        local x = (east * cosR + north * sinR) * pixelsPerYard
        local y = (north * cosR - east * sinR) * pixelsPerYard
        if x * x + y * y <= maxPixels * maxPixels then
            used = used + 1
            ShowPin(used, node, x, y)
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
    currentNodes = (self.active and Gather.db.minimap) and Gather:GetVisibleNodes(currentMapID) or {}
    lastX = nil
    HidePinsFrom(1)
    if #currentNodes > 0 then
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
