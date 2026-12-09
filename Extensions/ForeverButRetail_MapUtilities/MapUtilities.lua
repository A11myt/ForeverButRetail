local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- MapUtilities: world-map comfort. (1) a coordinate readout (you + cursor) at the bottom of the world
-- map, (2) a level-range label on each zone of a continent map, straight from C_Map.GetMapLevels (no
-- hand data), and (3) an adjustable map (scale/opacity/movable, in MapAdjust.lua). Everything hangs off
-- the map via a MapCanvasDataProvider and plain frames, so no Blizzard function is overwritten.

local L = ns.L

local MapUtilities = ns:RegisterModule("MapUtilities", {
    defaults = {
        coords = true,
        zoneLevels = true,
        scale = 100,
        opacity = 100,
        movable = false,
    },
    options = {
        { type = "header", label = "MapUtilities_HeaderInfo" },
        { key = "coords", label = "MapUtilities_OptCoords", tooltip = "MapUtilities_OptCoordsTip" },
        { key = "zoneLevels", label = "MapUtilities_OptZoneLevels", tooltip = "MapUtilities_OptZoneLevelsTip" },
        { type = "header", label = "MapUtilities_HeaderMap" },
        { type = "slider", key = "scale", label = "MapUtilities_OptScale", tooltip = "MapUtilities_OptScaleTip", min = 60, max = 150, step = 5,
            format = "MapUtilities_Percent" },
        { type = "slider", key = "opacity", label = "MapUtilities_OptOpacity", tooltip = "MapUtilities_OptOpacityTip", min = 30, max = 100, step = 5,
            format = "MapUtilities_Percent" },
        { key = "movable", label = "MapUtilities_OptMovable", tooltip = "MapUtilities_OptMovableTip" },
    },
})

local MAP_ADDON = "Blizzard_WorldMap"
local COORD_INTERVAL = 0.1

-- Level colour helpers --------------------------------------------------------------------------

function MapUtilities:LevelText(minLevel, maxLevel)
    if maxLevel and maxLevel > minLevel then
        return minLevel .. "–" .. maxLevel
    end
    return tostring(minLevel)
end

function MapUtilities:LevelColor(level)
    if GetQuestDifficultyColor then
        local color = GetQuestDifficultyColor(level)
        if color then
            return color.r, color.g, color.b
        end
    end
    return 1, 0.82, 0
end

-- Zone level labels on a continent map ----------------------------------------------------------

local labelPool, labelsShown = {}, {}

local function ReleaseLabels()
    for i = #labelsShown, 1, -1 do
        local label = labelsShown[i]
        label:Hide()
        label:ClearAllPoints()
        labelPool[#labelPool + 1] = label
        labelsShown[i] = nil
    end
end

local function AcquireLabel(canvas)
    local label = table.remove(labelPool)
    if not label then
        label = canvas:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        local font, size = GameFontNormal:GetFont()
        if font then
            label:SetFont(font, size, "OUTLINE")
        end
        label:SetShadowOffset(1, -1)
    end
    label:SetParent(canvas)
    labelsShown[#labelsShown + 1] = label
    return label
end

-- Same placement math as Gather's pins: scale the label back so it stays a constant screen size.
local function PlaceLabel(map, label, cx, cy)
    local canvas = map:GetCanvas()
    local scale = 1 / math.max(map:GetCanvasScale() or 1, 0.01)
    label:SetScale(scale)
    label:ClearAllPoints()
    label:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * cx / scale, -canvas:GetHeight() * cy / scale)
end

local ProviderMethods = {}
local provider

function ProviderMethods:RemoveAllData()
    ReleaseLabels()
end

function ProviderMethods:RefreshAllData()
    ReleaseLabels()
    local map = self:GetMap()
    if not (map and MapUtilities.enabled and MapUtilities.db.zoneLevels and C_Map
        and C_Map.GetMapLevels and C_Map.GetMapRectOnMap and C_Map.GetMapChildrenInfo and Enum.UIMapType) then
        return
    end
    local mapID = map:GetMapID()
    local info = mapID and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    if not (info and info.mapType == Enum.UIMapType.Continent) then
        return
    end
    local canvas = map:GetCanvas()
    for _, child in ipairs(C_Map.GetMapChildrenInfo(mapID, Enum.UIMapType.Zone) or {}) do
        local minLevel, maxLevel = C_Map.GetMapLevels(child.mapID)
        if minLevel and minLevel > 0 then
            local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(child.mapID, mapID)
            if minX then
                local label = AcquireLabel(canvas)
                label:SetText(MapUtilities:LevelText(minLevel, maxLevel))
                label:SetTextColor(MapUtilities:LevelColor(minLevel))
                label.cx, label.cy = (minX + maxX) / 2, (minY + maxY) / 2
                PlaceLabel(map, label, label.cx, label.cy)
                label:Show()
            end
        end
    end
end

-- On zoom/pan only the scale changes, not which zones exist – so just reposition the shown labels
-- (constant normalised coords stored on each) instead of re-querying every zone via C_Map.
local function RepositionLabels(map)
    for _, label in ipairs(labelsShown) do
        PlaceLabel(map, label, label.cx or 0.5, label.cy or 0.5)
    end
end

function ProviderMethods:OnCanvasScaleChanged()
    local map = self:GetMap()
    if map and #labelsShown > 0 then
        RepositionLabels(map)
    else
        self:RefreshAllData()
    end
end
ProviderMethods.OnCanvasSizeChanged = ProviderMethods.OnCanvasScaleChanged

-- Coordinate bar --------------------------------------------------------------------------------

local coordBar

local function UpdateCoords()
    if not (coordBar and MapUtilities.enabled and MapUtilities.db.coords and C_Map and WorldMapFrame) then
        -- Only clear the text: the bar's own OnUpdate drives this function, a hidden bar never comes back.
        if coordBar then
            coordBar.text:SetText("")
        end
        return
    end
    local parts = {}
    local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    local pos = mapID and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    if pos then
        local x, y = pos:GetXY()
        if x then
            parts[#parts + 1] = L["MapUtilities_Player"]:format(x * 100, y * 100)
        end
    end
    local container = WorldMapFrame.ScrollContainer
    if container and container.IsMouseOver and container:IsMouseOver() and container.GetNormalizedCursorPosition then
        local x, y = container:GetNormalizedCursorPosition()
        if x then
            parts[#parts + 1] = L["MapUtilities_Cursor"]:format(x * 100, y * 100)
        end
    end
    coordBar.text:SetText(table.concat(parts, "   "))
end

local function CreateCoordBar()
    local bar = CreateFrame("Frame", nil, WorldMapFrame)
    bar:SetSize(320, 20)
    bar:SetPoint("BOTTOM", WorldMapFrame, "BOTTOM", 0, 6)
    bar:SetFrameStrata("HIGH")
    bar:SetFrameLevel(WorldMapFrame:GetFrameLevel() + 50)
    bar:EnableMouse(false)
    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    local font, size = GameFontHighlight:GetFont()
    if font then
        bar.text:SetFont(font, size, "OUTLINE")
    end
    bar.text:SetPoint("CENTER")
    bar.elapsed = 0
    ns:SetScript(bar, "OnUpdate", function(self, elapsed)
        self.elapsed = self.elapsed + elapsed
        if self.elapsed < COORD_INTERVAL then
            return
        end
        self.elapsed = 0
        ns:SafeCall(UpdateCoords)
    end)
    return bar
end

-- Attach / lifecycle ----------------------------------------------------------------------------

local attached, showHooked = false, false

local function Attach()
    if attached or not WorldMapFrame then
        return
    end
    if WorldMapFrame.AddDataProvider and MapCanvasDataProviderMixin then
        provider = provider or CreateFromMixins(MapCanvasDataProviderMixin, ProviderMethods)
        WorldMapFrame:AddDataProvider(provider)
    end
    coordBar = coordBar or CreateCoordBar()
    coordBar:Show()
    attached = true
    if MapUtilities.ApplyAdjust then
        MapUtilities:ApplyAdjust()
    end
    -- Blizzard re-centres/opens the map: re-apply our size/opacity/position each time it shows.
    if not showHooked and EventRegistry and EventRegistry.RegisterCallback then
        showHooked = true
        EventRegistry:RegisterCallback("WorldMapOnShow", function()
            if MapUtilities.ApplyAdjust then
                ns:SafeCall(MapUtilities.ApplyAdjust, MapUtilities)
            end
        end, MapUtilities)
    end
end

local function OnAddonLoaded(self, _, name)
    if name == MAP_ADDON then
        ns:UnregisterEvent("ADDON_LOADED", self)
        Attach()
    end
end

function MapUtilities:OnEnable()
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(MAP_ADDON) then
        Attach()
    else
        ns:RegisterEvent("ADDON_LOADED", self, OnAddonLoaded)
    end
end

function MapUtilities:OnDisable()
    ns:UnregisterEvent("ADDON_LOADED", self)
    if coordBar then
        coordBar:Hide()
    end
    ReleaseLabels()
    if attached and provider and WorldMapFrame and WorldMapFrame.RemoveDataProvider then
        WorldMapFrame:RemoveDataProvider(provider)
    end
    attached = false
    if self.ResetAdjust then
        self:ResetAdjust()
    end
end

function MapUtilities:OnOptionChanged()
    if self.ApplyAdjust then
        self:ApplyAdjust()
    end
    if provider and WorldMapFrame and WorldMapFrame:IsShown() then
        ns:SafeCall(provider.RefreshAllData, provider)
    end
    ns:SafeCall(UpdateCoords)
end
