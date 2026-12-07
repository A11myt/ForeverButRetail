local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Book spots and the librarian on the world map. Own pins on the map canvas via a MapCanvasDataProvider
-- (same pattern as Gather/RareScan, rebuilt here; AcquirePin needs an XML template with a global name).

local L = ns.L
local Library = ns:GetModule("Library")

local WorldMapPins = { active = false }
Library.Map = WorldMapPins

local PIN_SIZE = 18
local MAP_ADDON = "Blizzard_WorldMap"
local LIBRARIAN_ICON = "Interface\\Icons\\INV_Misc_Book_11"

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
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    if pin.book then
        GameTooltip:AddLine(Library:BookName(pin.book), 1, 0.82, 0)
        if pin.book.note then
            GameTooltip:AddLine(L[pin.book.note], 1, 1, 1, true)
        end
        GameTooltip:AddLine(Library:IsCovered(pin.book) and L["Library_PinFound"] or L["Library_PinMissing"], 0.6, 0.6, 0.6)
    else
        GameTooltip:AddLine(pin.librarian, 1, 0.82, 0)
        GameTooltip:AddLine(L["Library_PinLibrarian"], 1, 1, 1, true)
    end
    GameTooltip:AddLine(L["Library_PinHint"], 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function PinClick(pin)
    if pin.book then
        Library:SetWaypoint(pin.book, pin.spot)
    elseif pin.spot then
        Library:SetWaypoint({ title = pin.librarian, spots = { pin.spot } }, pin.spot)
    end
end

local function CreatePin(parent)
    local pin = CreateFrame("Button", nil, parent)
    pin:SetSize(PIN_SIZE, PIN_SIZE)
    pin.icon = pin:CreateTexture(nil, "ARTWORK")
    pin.icon:SetAllPoints()
    pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    pin.border = pin:CreateTexture(nil, "OVERLAY")
    pin.border:SetSize(PIN_SIZE * 1.9, PIN_SIZE * 1.9)
    pin.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    pin.border:SetPoint("CENTER", PIN_SIZE * 0.4, -PIN_SIZE * 0.4)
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
        pin.book, pin.spot, pin.librarian = nil, nil, nil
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
    pin:SetPoint("CENTER", canvas, "TOPLEFT", canvas:GetWidth() * pin.spot[2] / scale, -canvas:GetHeight() * pin.spot[3] / scale)
end

local function AddPin(map, spot, texture, dim)
    local canvas = map:GetCanvas()
    local pin = table.remove(pool) or CreatePin(canvas)
    pin:SetParent(canvas)
    pin:SetFrameLevel(map:GetPinFrameLevelsManager():GetValidFrameLevel("PIN_FRAME_LEVEL_AREA_POI"))
    pin.spot = spot
    pin.icon:SetTexture(texture)
    pin.icon:SetDesaturated(dim)
    pin:SetAlpha(dim and 0.55 or 1)
    shown[#shown + 1] = pin
    PlacePin(map, pin)
    pin:Show()
    return pin
end

local ProviderMethods = {}

function ProviderMethods:RemoveAllData()
    ReleaseAll()
end

function ProviderMethods:RefreshAllData()
    ReleaseAll()
    local map = self:GetMap()
    if not (map and WorldMapPins.active and Library.db.showMapPins) then
        return
    end
    local mapID = Plain(map:GetMapID())
    if not mapID then
        return
    end
    for _, book in ipairs(Library.BOOKS) do
        local covered = Library:IsCovered(book)
        if not (covered and Library.db.onlyMissing) then
            for _, spot in ipairs(book.spots) do
                if spot[1] == mapID then
                    AddPin(map, spot, Library.ICON, covered).book = book
                end
            end
        end
    end
    local librarian = Library.LIBRARIANS[Plain(UnitFactionGroup("player")) or ""]
    if librarian and librarian.spot[1] == mapID then
        AddPin(map, librarian.spot, LIBRARIAN_ICON, false).librarian = librarian.name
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
