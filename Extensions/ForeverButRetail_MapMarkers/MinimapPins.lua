local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Markers on the minimap (same math as RareScan/Gather MinimapPins, rebuilt here). The active marker
-- sticks to the rim with an arrow when it is out of range; the others only show when in range.

local L = ns.L
local Markers = ns:GetModule("MapMarkers")

local MinimapPins = { active = false }
Markers.Minimap = MinimapPins

local PIN_SIZE = 14
local ARROW_SIZE = 18
local UPDATE_INTERVAL = 0.1
local RING = "Interface\\AddOns\\ForeverButRetail\\Media\\Pins\\Ring"
local ARROW = "Interface\\AddOns\\ForeverButRetail\\Media\\Waypoint\\Arrow"
local ACTIVE_COLOR = { 1, 0.82, 0 }
local OTHER_COLOR = { 0.35, 0.75, 1 }

local pins = {}
local updater = CreateFrame("Frame")
updater:Hide()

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

local function GetPin(index)
    local pin = pins[index]
    if not pin then
        pin = CreateFrame("Frame", nil, Minimap)
        pin:SetSize(PIN_SIZE, PIN_SIZE)
        pin:SetFrameLevel(Minimap:GetFrameLevel() + 6)
        pin.ring = pin:CreateTexture(nil, "ARTWORK")
        pin.ring:SetAllPoints()
        pin.ring:SetTexture(RING)
        pin.arrow = pin:CreateTexture(nil, "OVERLAY")
        pin.arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
        pin.arrow:SetPoint("CENTER")
        pin.arrow:SetTexture(ARROW)
        pin.arrow:SetVertexColor(unpack(ACTIVE_COLOR))
        pin:EnableMouse(true)
        pin:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.marker.name, 1, 0.82, 0)
            local d = Markers:Distance(self.marker)
            if d then
                GameTooltip:AddLine(L["MapMarkers_DistanceLine"]:format(d), 1, 1, 1)
            end
            GameTooltip:Show()
        end)
        pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
        pins[index] = pin
    end
    return pin
end

local function HidePinsFrom(index)
    for i = index, #pins do
        pins[i]:Hide()
        pins[i].marker = nil
    end
end

local function GetMinimapRotation()
    if not GetCVarBool("rotateMinimap") then
        return 0
    end
    if C_Minimap.IsRotateMinimapIgnored and C_Minimap.IsRotateMinimapIgnored() then
        return 0
    end
    return GetPlayerFacing() or 0
end

local function ShowPin(index, marker, x, y, atRim)
    local pin = GetPin(index)
    pin.marker = marker
    local active = marker.id == Markers.db.activeID
    pin.ring:SetVertexColor(unpack(active and ACTIVE_COLOR or OTHER_COLOR))
    pin.ring:SetShown(not atRim)
    pin.arrow:SetShown(atRim)
    if atRim then
        -- The arrow art points up; SetRotation turns counter-clockwise.
        pin.arrow:SetRotation(math.atan2(-x, y))
    end
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", Minimap, "CENTER", x, y)
    pin:Show()
end

local function UpdatePins()
    if not Minimap:IsVisible() then
        return
    end
    local mapID, playerX, playerY = Markers:PlayerPosition()
    local width, height = MapSize(mapID or 0)
    local radius = C_Minimap.GetViewRadius()
    if not (mapID and width and radius and radius > 0) then
        HidePinsFrom(1)
        return
    end
    local halfSize = Minimap:GetWidth() / 2
    local pixelsPerYard = halfSize / radius
    local maxPixels = halfSize - PIN_SIZE / 2
    local rotation = GetMinimapRotation()
    local cosR, sinR = math.cos(rotation), math.sin(rotation)
    local used = 0
    for _, marker in ipairs(Markers.db.markers) do
        local mx, my = Markers:PositionOnMap(marker, mapID)
        if mx and my then
            local east = (mx - playerX) * width
            local north = (playerY - my) * height
            local x = (east * cosR + north * sinR) * pixelsPerYard
            local y = (north * cosR - east * sinR) * pixelsPerYard
            local inRange = x * x + y * y <= maxPixels * maxPixels
            local isActive = marker.id == Markers.db.activeID
            -- Blizzard draws its own minimap pin for the followed marker; ours only adds the rim arrow.
            if inRange and not isActive then
                used = used + 1
                ShowPin(used, marker, x, y, false)
            elseif not inRange and isActive then
                local scale = (halfSize - ARROW_SIZE / 2) / math.sqrt(x * x + y * y)
                used = used + 1
                ShowPin(used, marker, x * scale, y * scale, true)
            end
        end
    end
    HidePinsFrom(used + 1)
end

local elapsedSinceUpdate = 0
ns:SetScript(updater, "OnUpdate", function(_, elapsed)
    elapsedSinceUpdate = elapsedSinceUpdate + elapsed
    if elapsedSinceUpdate >= UPDATE_INTERVAL then
        elapsedSinceUpdate = 0
        ns:SafeCall(UpdatePins)
    end
end)

function MinimapPins:Refresh()
    HidePinsFrom(1)
    if self.active and Markers.db.showMinimapPins and #Markers.db.markers > 0 then
        elapsedSinceUpdate = UPDATE_INTERVAL
        updater:Show()
    else
        updater:Hide()
    end
end

function MinimapPins:Enable()
    self.active = true
    self:Refresh()
end

function MinimapPins:Disable()
    self.active = false
    self:Refresh()
end
