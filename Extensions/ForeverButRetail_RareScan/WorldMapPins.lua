local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local RareScan = ns:GetModule("RareScan")

-- Own pins on the map canvas instead of AcquirePin: that needs an XML template (a global name).
-- Same pattern as the Gather module's WorldMapPins, rebuilt here (module-owned, not shared).
local WorldMapPins = { active = false }
RareScan.Map = WorldMapPins

local PIN_SIZE = 16
local MAP_ADDON = "Blizzard_WorldMap"

local provider
local attached = false
local pool, shown = {}, {}

local function ReleaseAll()
    for i = #shown, 1, -1 do
        local pin = shown[i]
        pin:Hide()
        pin:ClearAllPoints()
        pin.entry = nil
        pool[#pool + 1] = pin
        shown[i] = nil
    end
end

-- Same placement as MapCanvasMixin:ApplyPinPosition, with the canvas scale undone so pins keep their
-- pixel size, then multiplied by the per-kind scale (bosses larger).
local function PlacePin(map, pin)
    local canvas = map:GetCanvas()
    local base = 1 / math.max(map:GetCanvasScale() or 1, 0.01)
    local scale = base * RareScan:PinScale(pin.entry and pin.entry.kind)
    pin:SetScale(scale)
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT",
        canvas:GetWidth() * pin.entry.x / scale, -canvas:GetHeight() * pin.entry.y / scale)
end

local function AcquirePin(map)
    local canvas = map:GetCanvas()
    local pin = table.remove(pool) or RareScan:CreatePin(canvas, PIN_SIZE)
    pin:SetParent(canvas)
    pin:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI"))
    shown[#shown + 1] = pin
    return pin
end

local ProviderMethods = {}

function ProviderMethods:RemoveAllData()
    ReleaseAll()
end

function ProviderMethods:RefreshAllData()
    ReleaseAll()
    local map = self:GetMap()
    if not (map and WorldMapPins.active and RareScan.db.showMapPins) then
        return
    end
    local mapID = map:GetMapID()
    for _, entry in ipairs(RareScan:GetSightings(mapID)) do
        local pin = AcquirePin(map)
        RareScan:SetPinEntry(pin, entry)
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
