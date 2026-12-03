local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Learned dungeon entrances on the world map: on their own map and, translated through world
-- coordinates, on its parent maps (zone, continent). Left click opens the journal entry.
-- Own pins on the map canvas instead of AcquirePin: that needs an XML template (a global name).

local L = ns.L
local Journal = ns:GetModule("Journal")
local UI = Journal.UI

local PIN_SIZE = 20
local MAP_ADDON = "Blizzard_WorldMap"
local MAX_PARENT_DEPTH = 8
-- Atlases of Retail's DungeonEntrancePinTemplate (MapLegendFrameData: "Dungeon" / "Raid").
local PIN_ATLAS = { dungeon = "Dungeon", raid = "Raid" }

local provider
local attached = false
local pool, shown = {}, {}
-- positions[mapID][entranceKey] = { x, y } or false (translation failed), cleared on changes.
local positions = {}
local mapPins = {}

local function IsAncestor(ancestorID, mapID)
    local depth = 0
    local info = C_Map.GetMapInfo(mapID)
    while info and info.parentMapID and info.parentMapID ~= 0 and depth < MAX_PARENT_DEPTH do
        if info.parentMapID == ancestorID then
            return true
        end
        info = C_Map.GetMapInfo(info.parentMapID)
        depth = depth + 1
    end
    return false
end

local function TranslatePosition(entrance, mapID)
    if not (C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then
        return nil
    end
    local continentID, worldPos = C_Map.GetWorldPosFromMapPos(entrance.mapID, CreateVector2D(entrance.x, entrance.y))
    if not (continentID and worldPos) then
        return nil
    end
    local _, mapPos = C_Map.GetMapPosFromWorldPos(continentID, worldPos, mapID)
    if not mapPos then
        return nil
    end
    -- Not "mapPos and mapPos:GetXY()": an and-expression keeps only the first return value (y = nil).
    local x, y = mapPos:GetXY()
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then
        return nil
    end
    return { x, y }
end

local function GetPinPosition(key, entrance, mapID)
    if entrance.mapID == mapID then
        return entrance.x, entrance.y
    end
    positions[mapID] = positions[mapID] or {}
    local cached = positions[mapID][key]
    if cached == nil then
        cached = IsAncestor(mapID, entrance.mapID) and TranslatePosition(entrance, mapID) or false
        positions[mapID][key] = cached
    end
    if cached then
        return cached[1], cached[2]
    end
end

-- Pins --------------------------------------------------------------------------------------

local function ShowPinTooltip(pin)
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    for index, entry in ipairs(pin.entries) do
        if index > 1 then
            GameTooltip:AddLine(" ")
        end
        GameTooltip:AddLine(entry.name, UI.GOLD[1], UI.GOLD[2], UI.GOLD[3])
        local r, g, b = Journal:GetLevelColor(entry)
        GameTooltip:AddLine(Journal:FormatLevelRange(entry), r, g, b)
        GameTooltip:AddLine(L["Journal_BossesKilled"]:format(Journal:CountKilledBosses(entry), #entry.bosses), 1, 1, 1)
    end
    if pin.fromData then
        GameTooltip:AddLine(L["Journal_PinUnverified"], 0.6, 0.6, 0.6, true)
    end
    GameTooltip:AddLine(L["Journal_PinClick"], 0.5, 0.8, 1)
    GameTooltip:Show()
end

local function OnPinClick(pin, button)
    if button == "LeftButton" and pin.entries[1] then
        Journal:ShowWindowAbove(WorldMapFrame)
        Journal:OpenEntry(pin.entries[1].key)
    end
end

local function CreatePin(parent)
    local pin = CreateFrame("Button", nil, parent)
    pin:SetSize(PIN_SIZE, PIN_SIZE)
    pin.icon = pin:CreateTexture(nil, "OVERLAY")
    pin.icon:SetAllPoints()
    pin:RegisterForClicks("LeftButtonUp")
    -- Right-click zooms the world map out, like on Blizzard's pins (restricted in combat).
    if pin.SetPassThroughButtons and not InCombatLockdown() then
        pin:SetPassThroughButtons("RightButton")
    end
    pin:SetScript("OnEnter", ShowPinTooltip)
    pin:SetScript("OnLeave", GameTooltip_Hide)
    pin:SetScript("OnClick", OnPinClick)
    return pin
end

local function SetPinIcon(pin, kind)
    if pin.kind == kind then
        return
    end
    pin.kind = kind
    if not UI.SetAtlas(pin.icon, PIN_ATLAS[kind]) and not UI.SetFile(pin.icon, UI.PORTRAIT) then
        pin.icon:SetTexture(UI.ICON_FALLBACK)
    end
end

local function ReleaseAll()
    for i = #shown, 1, -1 do
        local pin = shown[i]
        pin:Hide()
        pin:ClearAllPoints()
        pin.entries = nil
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
    pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * pin.x / scale, -canvas:GetHeight() * pin.y / scale)
end

local function AcquirePin(map)
    local canvas = map:GetCanvas()
    local pin = table.remove(pool) or CreatePin(canvas)
    pin:SetParent(canvas)
    pin:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_DUNGEON_ENTRANCE"))
    shown[#shown + 1] = pin
    return pin
end

local function GetEntranceEntries(entrance)
    local entries = {}
    for _, key in ipairs(entrance.keys or {}) do
        local entry = Journal:GetEntry(key)
        if entry then
            entries[#entries + 1] = entry
        end
    end
    return entries
end

-- Data provider -----------------------------------------------------------------------------

local ProviderMethods = {}

function ProviderMethods:RemoveAllData()
    ReleaseAll()
end

function ProviderMethods:RefreshAllData()
    ReleaseAll()
    local map = self:GetMap()
    local mapID = map and map:GetMapID()
    if not (mapID and mapPins.active and Journal.db.mapPins) then
        return
    end
    local function AddPin(key, entrance, fromData)
        local x, y = GetPinPosition(key, entrance, mapID)
        local entries = x and GetEntranceEntries(entrance)
        if entries and #entries > 0 then
            local pin = AcquirePin(map)
            pin.entries, pin.x, pin.y, pin.fromData = entries, x, y, fromData
            SetPinIcon(pin, entries[1].kind)
            PlacePin(map, pin)
            pin:Show()
        end
    end
    for key, entrance in pairs(Journal.db.entrances) do
        AddPin(key, entrance, false)
    end
    -- Hand data (Data.ENTRANCES) for dungeons not walked into yet; wings with the same spot share a pin.
    local grouped = {}
    for _, entry in ipairs(Journal:GetEntries()) do
        local data = not Journal:GetEntrance(entry.key) and ns.JournalData:GetDataEntrance(entry.key)
        if data then
            local spot = ("d:%d:%.3f:%.3f"):format(data.mapID, data.x, data.y)
            if not grouped[spot] then
                data.keys = {}
                grouped[spot] = data
            end
            table.insert(grouped[spot].keys, entry.key)
        end
    end
    for spot, entrance in pairs(grouped) do
        AddPin(spot, entrance, true)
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

local function Enable()
    mapPins.active = true
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(MAP_ADDON) then
        Attach()
    else
        ns:RegisterEvent("ADDON_LOADED", mapPins, OnAddonLoaded)
    end
end

local function Disable()
    mapPins.active = false
    ns:UnregisterEvent("ADDON_LOADED", mapPins)
    if attached then
        WorldMapFrame:RemoveDataProvider(provider)
        attached = false
    end
    ReleaseAll()
end

-- Called on enable/disable, option changes and new entrances.
function Journal:UpdateMapPins()
    wipe(positions)
    if self.enabled and self.db.mapPins then
        Enable()
    else
        Disable()
    end
    if attached and WorldMapFrame:IsShown() then
        provider:RefreshAllData()
    end
end
