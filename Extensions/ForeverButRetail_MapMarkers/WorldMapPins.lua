local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Inactive markers on the world map (the active one is Blizzard's own pin). Own pins on the map canvas
-- via a MapCanvasDataProvider, same pattern as Library/Gather (no AcquirePin, no Blizzard hooks).

local L = ns.L
local Markers = ns:GetModule("MapMarkers")

local WorldMapPins = { active = false }
Markers.Map = WorldMapPins

local PIN_SIZE = 20
local MAP_ADDON = "Blizzard_WorldMap"
local RING = "Interface\\AddOns\\ForeverButRetail\\Media\\Pins\\Ring"

local provider
local attached = false
local pool, shown = {}, {}

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function PinEnter(pin)
    local marker = pin.marker
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:AddLine(marker.name, 1, 0.82, 0)
    GameTooltip:AddLine(("%s  %.1f, %.1f"):format(Markers:ZoneName(marker.mapID), marker.x * 100, marker.y * 100), 1, 1, 1)
    local d = Markers:Distance(marker)
    if d then
        GameTooltip:AddLine(L["MapMarkers_DistanceLine"]:format(d), 0.8, 0.8, 0.8)
    end
    GameTooltip:AddLine(L["MapMarkers_PinHint"], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

local function PinClick(pin, button)
    if button == "RightButton" then
        Markers:Remove(pin.marker)
    else
        Markers:Activate(pin.marker)
    end
end

local function CreatePin(parent)
    local pin = CreateFrame("Button", nil, parent)
    pin:SetSize(PIN_SIZE, PIN_SIZE)
    pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    pin.ring = pin:CreateTexture(nil, "ARTWORK")
    pin.ring:SetAllPoints()
    pin.ring:SetTexture(RING)
    pin.ring:SetVertexColor(0.35, 0.75, 1)
    pin.label = pin:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    pin.label:SetPoint("CENTER", 0, 0)
    pin:SetScript("OnEnter", PinEnter)
    pin:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pin:SetScript("OnClick", PinClick)
    return pin
end

local function ReleaseAll()
    for i = #shown, 1, -1 do
        local pin = shown[i]
        pin:Hide()
        pin:ClearAllPoints()
        pin.marker = nil
        pool[#pool + 1] = pin
        shown[i] = nil
    end
end

-- Same placement as MapCanvasMixin:ApplyPinPosition, with the canvas scale undone so pins keep their size.
local function PlacePin(map, pin)
    local canvas = map:GetCanvas()
    local scale = 1 / math.max(map:GetCanvasScale() or 1, 0.01)
    pin:SetScale(scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * pin.x / scale, -canvas:GetHeight() * pin.y / scale)
end

local ProviderMethods = {}

function ProviderMethods:RemoveAllData()
    ReleaseAll()
end

function ProviderMethods:RefreshAllData()
    ReleaseAll()
    local map = self:GetMap()
    if not (map and WorldMapPins.active and Markers.db.showMapPins) then
        return
    end
    local mapID = Plain(map:GetMapID())
    if not mapID then
        return
    end
    local canvas = map:GetCanvas()
    for index, marker in ipairs(Markers.db.markers) do
        if marker.id ~= Markers.db.activeID then
            local x, y = Markers:PositionOnMap(marker, mapID)
            if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                local pin = table.remove(pool) or CreatePin(canvas)
                pin:SetParent(canvas)
                pin:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI"))
                pin.marker, pin.x, pin.y = marker, x, y
                pin.label:SetText(index)
                shown[#shown + 1] = pin
                PlacePin(map, pin)
                pin:Show()
            end
        end
    end
end

function ProviderMethods:OnCanvasScaleChanged()
    local map = self:GetMap()
    for _, pin in ipairs(shown) do
        PlacePin(map, pin)
    end
end

ProviderMethods.OnCanvasSizeChanged = ProviderMethods.OnCanvasScaleChanged

local function Attach()
    if attached or not (WorldMapFrame and WorldMapFrame.AddDataProvider and MapCanvasDataProviderMixin) then
        return
    end
    provider = provider or CreateFromMixins(MapCanvasDataProviderMixin, ProviderMethods)
    WorldMapFrame:AddDataProvider(provider)
    attached = true
end

local function OnAddonLoaded(self, _, name)
    if name == MAP_ADDON then
        ns:UnregisterEvent("ADDON_LOADED", self)
        Attach()
    end
end

function WorldMapPins:Enable()
    if self.active then
        return
    end
    self.active = true
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(MAP_ADDON) then
        Attach()
    else
        ns:RegisterEvent("ADDON_LOADED", self, OnAddonLoaded)
    end
    self:Refresh()
end

function WorldMapPins:Disable()
    self.active = false
    ns:UnregisterEvent("ADDON_LOADED", self)
    if attached then
        WorldMapFrame:RemoveDataProvider(provider)
        attached = false
    end
    ReleaseAll()
end

function WorldMapPins:Refresh()
    if attached and WorldMapFrame:IsShown() then
        provider:RefreshAllData()
    end
end
