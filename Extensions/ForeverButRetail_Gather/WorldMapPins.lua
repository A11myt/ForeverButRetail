local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local Gather = ns:GetModule("Gather")

-- Own pins on the map canvas instead of AcquirePin: that needs an XML template (a global name).
local WorldMapPins = { active = false }
Gather.WorldMap = WorldMapPins

local PIN_SIZE = 14
local MAP_ADDON = "Blizzard_WorldMap"

local provider
local attached = false
local pool, shown = {}, {}

local function ReleaseAll()
    for i = #shown, 1, -1 do
        local pin = shown[i]
        pin:Hide()
        pin:ClearAllPoints()
        pin.node = nil
        pool[#pool + 1] = pin
        shown[i] = nil
    end
end

-- Same placement as MapCanvasMixin:ApplyPinPosition, with the scale undone so pins keep their size.
local function PlacePin(map, pin)
    local canvas = map:GetCanvas()
    local scale = 1 / math.max(map:GetCanvasScale() or 1, 0.01)
    pin:SetScale(scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT",
        canvas:GetWidth() * pin.node.x / scale, -canvas:GetHeight() * pin.node.y / scale)
end

local function AcquirePin(map)
    local canvas = map:GetCanvas()
    local pin = table.remove(pool) or Gather:CreatePin(canvas, PIN_SIZE)
    pin:SetParent(canvas)
    pin:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI"))
    shown[#shown + 1] = pin
    return pin
end

-- Nodes recorded on a direct child map (cave, micro map) also show on the zone map, translated via
-- world coordinates. Not on continents: far too many pins there.
local function TranslateNode(node, fromMapID, toMapID)
    if not (C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then
        return nil
    end
    local continentID, worldPos = C_Map.GetWorldPosFromMapPos(fromMapID, CreateVector2D(node.x, node.y))
    if not (continentID and worldPos) then
        return nil
    end
    local _, mapPos = C_Map.GetMapPosFromWorldPos(continentID, worldPos, toMapID)
    if not mapPos then
        return nil
    end
    -- Not "mapPos and mapPos:GetXY()": an and-expression keeps only the first return value (y = nil).
    local x, y = mapPos:GetXY()
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then
        return nil
    end
    -- Proxy: own position, everything else (name, kind, count …) from the recorded node.
    return setmetatable({ x = x, y = y }, { __index = node })
end

local function GetChildMapNodes(mapID)
    local result = {}
    local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    if not (info and Enum.UIMapType and info.mapType == Enum.UIMapType.Zone) then
        return result
    end
    for childID in pairs(Gather.db.nodes or {}) do
        local childInfo = childID ~= mapID and C_Map.GetMapInfo(childID)
        if childInfo and childInfo.parentMapID == mapID then
            for _, node in ipairs(Gather:GetVisibleNodes(childID)) do
                result[#result + 1] = TranslateNode(node, childID, mapID)
            end
        end
    end
    return result
end

local ProviderMethods = {}

function ProviderMethods:RemoveAllData()
    ReleaseAll()
end

function ProviderMethods:RefreshAllData()
    ReleaseAll()
    local map = self:GetMap()
    -- Zone resources box: also when the pins themselves are switched off.
    if Gather.ZoneInfo then
        ns:SafeCall(Gather.ZoneInfo.Update, Gather.ZoneInfo, WorldMapPins.active and map or nil)
    end
    if not (map and WorldMapPins.active and Gather.db.worldMap) then
        return
    end
    local mapID = map:GetMapID()
    local nodes = Gather:GetVisibleNodes(mapID)
    for _, node in ipairs(GetChildMapNodes(mapID)) do
        nodes[#nodes + 1] = node
    end
    for _, node in ipairs(nodes) do
        local pin = AcquirePin(map)
        Gather:SetPinNode(pin, node)
        PlacePin(map, pin)
        pin:Show()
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
    if Gather.ZoneInfo then
        Gather.ZoneInfo:Hide()
    end
end

function WorldMapPins:Refresh()
    if attached and WorldMapFrame:IsShown() then
        provider:RefreshAllData()
    end
end
