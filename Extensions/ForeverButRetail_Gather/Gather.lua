local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

local Gather = ns:RegisterModule("Gather", {
    defaults = {
        record = true,
        worldMap = true,
        minimap = true,
        minimapStyle = "ring",
        herbs = true,
        ores = true,
        ownProfessions = true,
        zoneInfo = true,
        nodes = {}, -- [uiMapID] = { { name, kind, x, y, count, last }, ... }
    },
    options = {
        { type = "header", label = "Gather_HeaderRecord" },
        { key = "record", label = "Gather_OptRecord", tooltip = "Gather_OptRecordTip" },
        { type = "header", label = "Gather_HeaderShow" },
        { key = "worldMap", label = "Gather_OptWorldMap", tooltip = "Gather_OptWorldMapTip" },
        { key = "zoneInfo", label = "Gather_OptZoneInfo", tooltip = "Gather_OptZoneInfoTip" },
        { key = "minimap", label = "Gather_OptMinimap", tooltip = "Gather_OptMinimapTip" },
        { type = "select", key = "minimapStyle", label = "Gather_OptMinimapStyle", tooltip = "Gather_OptMinimapStyleTip",
            values = { { "ring", "Gather_StyleRing" }, { "tint", "Gather_StyleTint" }, { "icon", "Gather_StyleIcon" } } },
        { key = "herbs", label = "Gather_OptHerbs", tooltip = "Gather_OptHerbsTip" },
        { key = "ores", label = "Gather_OptOres", tooltip = "Gather_OptOresTip" },
        { key = "ownProfessions", label = "Gather_OptOwnProfessions", tooltip = "Gather_OptOwnProfessionsTip" },
        { type = "header", label = "Gather_HeaderData" },
        { type = "button", label = "Gather_BtnSummary", tooltip = "Gather_BtnSummaryTip",
            func = function() ns:RunSlashCommand("gather", "") end },
        { type = "button", label = "Gather_BtnClear", tooltip = "Gather_BtnClearTip", confirm = true,
            func = function() ns:RunSlashCommand("gather", "clear") end },
    },
})

-- Classic ranks of Herb Gathering and Mining.
-- TODO(verify): spell IDs in Forever (not referenced in blizzard-ui); the name match below is the fallback.
local GATHER_SPELLS = {
    [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb",
    [2575] = "ore", [2576] = "ore", [3564] = "ore", [10248] = "ore",
}
local HERB_SPELL, ORE_SPELL = 2366, 2575

local ICON_ATLAS = { herb = "professions_tracking_herb", ore = "professions_tracking_ore" }
local ICON_SPELL = { herb = 2383, ore = 2580 } -- Find Herbs / Find Minerals
local KIND_OPTION = { herb = "herbs", ore = "ores" }

-- Spots closer than this (same name) count as one node.
local MERGE_YARDS = 12
local MERGE_MAP_UNITS = 0.004 -- fallback for maps without a world size

local function GetSpellName(spellID)
    local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellID)
    return info and info.name
end

local kindBySpellName
local function GetGatherKind(spellID)
    if GATHER_SPELLS[spellID] then
        return GATHER_SPELLS[spellID]
    end
    if not kindBySpellName then
        local herb, ore = GetSpellName(HERB_SPELL), GetSpellName(ORE_SPELL)
        if not (herb and ore) then
            return nil
        end
        kindBySpellName = { [herb] = "herb", [ore] = "ore" }
    end
    local name = GetSpellName(spellID)
    return name and kindBySpellName[name]
end

-- ---------------------------------------------------------------------------
-- Positions

local mapSizes = {}

-- World size in yards, or nil if the map has none (e.g. some instance maps).
function Gather:GetMapSize(mapID)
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
function Gather:GetPlayerPosition(mapID)
    mapID = mapID or C_Map.GetBestMapForUnit("player")
    if not mapID then
        return nil
    end
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then
        return nil
    end
    local x, y = position:GetXY()
    if not x or (x == 0 and y == 0) then
        return nil
    end
    return mapID, x, y
end

function Gather:IsNear(mapID, node, x, y)
    local width, height = self:GetMapSize(mapID)
    local dx, dy = node.x - x, node.y - y
    if width then
        dx, dy = dx * width, dy * height
        return dx * dx + dy * dy <= MERGE_YARDS * MERGE_YARDS
    end
    return dx * dx + dy * dy <= MERGE_MAP_UNITS * MERGE_MAP_UNITS
end

-- ---------------------------------------------------------------------------
-- Node storage

function Gather:GetNodes(mapID, create)
    local nodes = self.db.nodes[mapID]
    if not nodes and create then
        nodes = {}
        self.db.nodes[mapID] = nodes
    end
    return nodes
end

-- Profession skill lines of the gathering professions (Herbalism, Mining).
local KIND_SKILL_LINE = { herb = 182, ore = 186 }

-- Does this character have the profession for a kind? Nodes are account-wide, so without this
-- every character would see every node.
-- TODO(verify): GetProfessionInfo returns (7th = skillLine) – used in blizzard-ui, not documented there.
-- Skill rank of a profession by skill line, or nil. GetProfessions returns up to five indices with
-- nil gaps (prof1, prof2, archaeology, fishing, cooking), so ipairs would stop at the first gap.
function Gather:GetProfessionRank(skillLine)
    if not (GetProfessions and GetProfessionInfo) then
        return nil
    end
    local indices = { GetProfessions() }
    for slot = 1, 5 do
        local index = indices[slot]
        if index then
            local _, _, rank, _, _, _, line = GetProfessionInfo(index)
            if line == skillLine then
                return rank
            end
        end
    end
    return nil
end

function Gather:HasProfession(kind)
    if not (GetProfessions and GetProfessionInfo) then
        return true
    end
    return self:GetProfessionRank(KIND_SKILL_LINE[kind]) ~= nil
end

function Gather:IsKindShown(kind)
    if self.db[KIND_OPTION[kind]] == false then
        return false
    end
    return not self.db.ownProfessions or self:HasProfession(kind)
end

-- Nodes on mapID that pass the herb/ore filter.
function Gather:GetVisibleNodes(mapID)
    local visible = {}
    for _, node in ipairs(mapID and self:GetNodes(mapID) or {}) do
        if self:IsKindShown(node.kind) then
            visible[#visible + 1] = node
        end
    end
    return visible
end

function Gather:RecordNode(name, kind)
    local mapID, x, y = self:GetPlayerPosition()
    if not mapID then
        return
    end
    local nodes = self:GetNodes(mapID, true)
    for _, node in ipairs(nodes) do
        if node.name == name and self:IsNear(mapID, node, x, y) then
            node.count = (node.count or 1) + 1
            node.last = GetServerTime()
            self:NotifyChanged()
            return
        end
    end
    nodes[#nodes + 1] = { name = name, kind = kind, x = x, y = y, count = 1, last = GetServerTime() }
    self:NotifyChanged()
end

function Gather:ClearMap(mapID)
    local nodes = self:GetNodes(mapID)
    self.db.nodes[mapID] = nil
    self:NotifyChanged()
    return nodes and #nodes or 0
end

-- The pin files (WorldMapPins.lua, MinimapPins.lua) attach themselves as Gather.WorldMap / Gather.Minimap.
function Gather:NotifyChanged()
    if not self.enabled then
        return
    end
    for _, display in ipairs({ self.WorldMap, self.Minimap }) do
        ns:SafeCall(display.Refresh, display)
    end
end

-- ---------------------------------------------------------------------------
-- Shared pin helpers

local iconFallback = {}
function Gather:ApplyIcon(texture, kind)
    local atlas = ICON_ATLAS[kind]
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        texture:SetAtlas(atlas)
        return
    end
    if iconFallback[kind] == nil then
        local info = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(ICON_SPELL[kind])
        iconFallback[kind] = info and info.iconID or false
    end
    texture:SetTexCoord(0, 1, 0, 1)
    if iconFallback[kind] then
        texture:SetTexture(iconFallback[kind])
    elseif kind == "herb" then
        texture:SetColorTexture(0.3, 0.9, 0.3)
    else
        texture:SetColorTexture(0.9, 0.7, 0.3)
    end
end

function Gather.ShowNodeTooltip(pin)
    local node = pin.node
    if not node then
        return
    end
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:SetText(node.name)
    GameTooltip:AddLine(L["Gather_Type_" .. node.kind], 1, 1, 1)
    GameTooltip:AddLine(L["Gather_TooltipCount"]:format(node.count or 1), 1, 1, 1)
    if node.last then
        GameTooltip:AddLine(L["Gather_TooltipLast"]:format(date(L["Gather_DateFormat"], node.last)), 0.7, 0.7, 0.7)
    end
    GameTooltip:Show()
end

-- Ring from the base addon's media (tools/make-textures.ps1), tinted per kind.
local RING_TEXTURE = "Interface\\AddOns\\ForeverButRetail\\Media\\Pins\\Ring"
-- Subtle on purpose (user feedback): a thin, half-transparent ring just around Blizzard's icon.
local RING_SCALE = 1.35
local RING_ALPHA = 0.55
local KIND_COLOR = { herb = { 0.5, 0.9, 0.5 }, ore = { 0.95, 0.7, 0.4 } }

-- Creates a mouse-over-only pin (clicks pass through to the map/minimap).
function Gather:CreatePin(parent, size)
    local pin = CreateFrame("Frame", nil, parent)
    pin:SetSize(size, size)
    pin.icon = pin:CreateTexture(nil, "OVERLAY")
    pin.icon:SetAllPoints()
    pin:SetMouseMotionEnabled(true)
    pin:SetMouseClickEnabled(false)
    pin:SetScript("OnEnter", Gather.ShowNodeTooltip)
    pin:SetScript("OnLeave", GameTooltip_Hide)
    return pin
end

local function GetRing(pin)
    if pin.ring == nil then
        local ring = pin:CreateTexture(nil, "OVERLAY")
        ring:SetSize(pin:GetWidth() * RING_SCALE, pin:GetHeight() * RING_SCALE)
        ring:SetPoint("CENTER")
        pin.ring = ring:SetTexture(RING_TEXTURE) and ring or false
    end
    return pin.ring or nil
end

-- style: "icon" (default), "tint" (icon in the kind's colour) or "ring" (only a coloured ring, so
-- Blizzard's own tracking icon shows inside it while the node is up; an empty ring = was here).
function Gather:SetPinNode(pin, node, style)
    pin.node = node
    local color = KIND_COLOR[node.kind] or KIND_COLOR.herb
    local ring = style == "ring" and GetRing(pin)
    if ring then
        ring:SetVertexColor(color[1], color[2], color[3], RING_ALPHA)
        ring:Show()
        pin.icon:Hide()
        return
    end
    if pin.ring then
        pin.ring:Hide()
    end
    self:ApplyIcon(pin.icon, node.kind)
    if style == "tint" or style == "ring" then
        pin.icon:SetVertexColor(color[1], color[2], color[3])
    else
        pin.icon:SetVertexColor(1, 1, 1)
    end
    pin.icon:Show()
end

-- ---------------------------------------------------------------------------
-- Gathering detection: SENT carries the node name, SUCCEEDED confirms the cast.

local pendingCast

local function GetSoftInteractName()
    -- TODO(verify): UnitName on the "softinteract" token for game objects
    local name = UnitName("softinteract")
    if name and not ns:IsSecret(name) then
        return name
    end
end

local function OnSpellcastSent(self, _, unit, target, castGUID, spellID)
    if ns:IsSecret(unit) or ns:IsSecret(spellID) or ns:IsSecret(castGUID) or unit ~= "player" then
        return
    end
    local kind = GetGatherKind(spellID)
    if not kind or not self.db.record then
        return
    end
    local name = (not ns:IsSecret(target)) and target or nil
    if not name or name == "" then
        name = GetSoftInteractName()
    end
    pendingCast = name and name ~= "" and { guid = castGUID, name = name, kind = kind } or nil
end

local function OnSpellcastSucceeded(self, _, unit, castGUID)
    if not pendingCast or ns:IsSecret(unit) or ns:IsSecret(castGUID) or unit ~= "player" then
        return
    end
    if castGUID == pendingCast.guid then
        local cast = pendingCast
        pendingCast = nil
        self:RecordNode(cast.name, cast.kind)
    end
end

-- ---------------------------------------------------------------------------
-- Slash command

local function GetZoneName(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and info.name or tostring(mapID)
end

function Gather:PrintSummary(mapID)
    local byName, names = {}, {}
    local spots = { herb = 0, ore = 0 }
    for _, node in ipairs(self:GetNodes(mapID) or {}) do
        local entry = byName[node.name]
        if not entry then
            entry = { kind = node.kind, spots = 0, total = 0 }
            byName[node.name] = entry
            names[#names + 1] = node.name
        end
        entry.spots = entry.spots + 1
        entry.total = entry.total + (node.count or 1)
        spots[node.kind] = (spots[node.kind] or 0) + 1
    end
    ns:Print(L["Gather_Summary"], GetZoneName(mapID), spots.herb, spots.ore)
    table.sort(names)
    for _, name in ipairs(names) do
        local entry = byName[name]
        print(L["Gather_SummaryLine"]:format(name, L["Gather_Type_" .. entry.kind], entry.spots, entry.total))
    end
end

local function HandleSlash(args)
    args = (args or ""):lower()
    local mapID = C_Map.GetBestMapForUnit("player")
    if args ~= "" and args ~= "clear" then
        ns:Print(L["Gather_Help"])
    elseif not mapID then
        ns:Print(L["Gather_NoZone"])
    elseif args == "clear" then
        ns:Print(L["Gather_Cleared"], Gather:ClearMap(mapID), GetZoneName(mapID))
    else
        Gather:PrintSummary(mapID)
    end
end

-- ---------------------------------------------------------------------------
-- Lifecycle

function Gather:OnInitialize()
    ns:RegisterSlashCommand("gather", HandleSlash, "Gather_Help")
end

function Gather:OnEnable()
    ns:RegisterUnitEvent("UNIT_SPELLCAST_SENT", "player", self, OnSpellcastSent)
    ns:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player", self, OnSpellcastSucceeded)
    -- Profession learned or dropped: show/hide its nodes ("only my professions").
    ns:RegisterEvent("SKILL_LINES_CHANGED", self, self.NotifyChanged)
    self.WorldMap:Enable()
    self.Minimap:Enable()
end

function Gather:OnDisable()
    pendingCast = nil
    self.WorldMap:Disable()
    self.Minimap:Disable()
end

function Gather:OnOptionChanged()
    self:NotifyChanged()
end
