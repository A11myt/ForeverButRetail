local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Skill range of a zone, as outlined text at the top of the world map under Blizzard's area label:
-- one line per shown profession ("Ores: 175–275"), coloured for the player's own skill. Zone map: that
-- zone; continent map: the zone under the cursor. Data: Data/Resources.lua + what was really gathered.

local L = ns.L
local Gather = ns:GetModule("Gather")
local Resources = ns.GatherResources

local ZoneInfo = {}
Gather.ZoneInfo = ZoneInfo

-- Below Blizzard's area label (frame at -10, scale 0.695, name at -20 inside it).
local OFFSET_Y = -48
local HOVER_INTERVAL = 0.1
local SKILL_LINE = { herb = 182, ore = 186, fish = 356 } -- TODO(verify): fishing skill line 356 in Forever
local KIND_LABEL = { ore = "Gather_ZoneOres", herb = "Gather_ZoneHerbs", fish = "Gather_ZoneFishing" }
local GOLD = "|cffffd100"

-- Retail gathering colours for the lowest skill of the zone: red = cannot yet, orange/yellow =
-- skill-ups, green = rare, grey = none.
local COLORS = {
    red = "ff2020", orange = "ff8040", yellow = "ffff00", green = "40c040", grey = "808080", none = "ffffff",
}

local box, hover
local currentMap, hoveredZone

local function GetSkill(kind)
    return Gather:GetProfessionRank(SKILL_LINE[kind])
end

local function IsFishingShown()
    return not Gather.db.ownProfessions or GetSkill("fish") ~= nil
end

local function Difficulty(required, skill)
    if not skill then
        return "none"
    elseif skill < required then
        return "red"
    elseif skill < required + 25 then
        return "orange"
    elseif skill < required + 50 then
        return "yellow"
    elseif skill < required + 100 then
        return "green"
    end
    return "grey"
end

-- Longest names first, so "Echtsilberader" does not also count as silver.
local matchOrder
-- Cached result per node name (false = no match): the continent hover polls this every 0.1 s for every
-- recorded node, and a node's name never changes its type.
local matchCache = {}
local function MatchRecorded(nodeName)
    local cached = matchCache[nodeName]
    if cached ~= nil then
        return cached or nil
    end
    if not matchOrder then
        matchOrder = {}
        for key, info in pairs(Resources.TYPES) do
            matchOrder[#matchOrder + 1] = { key = key, en = info[4]:lower(), de = info[5]:lower() }
        end
        table.sort(matchOrder, function(a, b) return #a.de + #a.en > #b.de + #b.en end)
    end
    local lower = nodeName:lower()
    for _, entry in ipairs(matchOrder) do
        if lower:find(entry.de, 1, true) or lower:find(entry.en, 1, true) then
            matchCache[nodeName] = entry.key
            return entry.key
        end
    end
    matchCache[nodeName] = false
    return nil
end

-- Lowest and highest skill of one kind in a zone: data plus nodes really gathered there (fills in
-- Forever's new zones).
local function SkillRange(mapID, kind)
    local low, high
    local function Add(key)
        local info = Resources.TYPES[key]
        if info and info[1] == kind then
            low = math.min(low or info[2], info[2])
            high = math.max(high or info[2], info[2])
        end
    end
    for _, key in ipairs(Resources:GetZone(mapID) or {}) do
        Add(key)
    end
    for _, node in ipairs(Gather:GetNodes(mapID) or {}) do
        if node.kind == kind and type(node.name) == "string" then
            Add(MatchRecorded(node.name))
        end
    end
    return low, high
end

local function RangeLine(kind, low, high)
    local range = low == high and tostring(low) or ("%d–%d"):format(low, high)
    return ("%s%s:|r |cff%s%s|r"):format(GOLD, L[KIND_LABEL[kind]], COLORS[Difficulty(low, GetSkill(kind))], range)
end

local function ZoneLines(mapID)
    local lines = {}
    for _, kind in ipairs({ "ore", "herb" }) do
        if Gather:IsKindShown(kind) then
            local low, high = SkillRange(mapID, kind)
            if low then
                lines[#lines + 1] = RangeLine(kind, low, high)
            end
        end
    end
    local fishing = Resources.FISHING[mapID]
    if fishing and IsFishingShown() then
        lines[#lines + 1] = RangeLine("fish", fishing, fishing)
    end
    return lines
end

-- No box: outlined text centred under Blizzard's area label, like the label itself.
local function CreateBox(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(1, 1)
    frame:SetPoint("TOP", 0, OFFSET_Y)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame.text = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    local font, size = GameFontHighlightLarge:GetFont()
    if font then
        frame.text:SetFont(font, size, "OUTLINE")
    end
    frame.text:SetShadowOffset(1, -1)
    frame.text:SetPoint("TOP")
    frame.text:SetJustifyH("CENTER")
    frame.text:SetSpacing(4)
    return frame
end

local function ShowLines(parent, lines)
    if not (lines and #lines > 0) then
        if box then
            box:Hide()
        end
        return
    end
    box = box or CreateBox(parent)
    box.text:SetText(table.concat(lines, "\n"))
    box:Show()
end

-- Continent map: the zone under the cursor (polled only while a continent map is open).
local function HoveredZone(map)
    local container = map.ScrollContainer or map
    if not container:IsMouseOver() then
        return nil
    end
    local x, y = map:GetNormalizedCursorPosition()
    local info = x and C_Map.GetMapInfoAtPosition(map:GetMapID(), x, y)
    if info and info.mapType == Enum.UIMapType.Zone then
        return info.mapID
    end
    return nil
end

local function OnHoverUpdate(self, elapsed)
    self.elapsed = self.elapsed + elapsed
    if self.elapsed < HOVER_INTERVAL or not currentMap then
        return
    end
    self.elapsed = 0
    local zoneID = HoveredZone(currentMap)
    if zoneID ~= hoveredZone then
        hoveredZone = zoneID
        ShowLines(currentMap.ScrollContainer or currentMap, zoneID and ZoneLines(zoneID))
    end
end

local function SetHoverWatch(map, active)
    hoveredZone = nil
    if not active then
        if hover then
            hover:Hide()
        end
        return
    end
    if not hover then
        hover = CreateFrame("Frame", nil, map.ScrollContainer or map)
        hover.elapsed = 0
        ns:SetScript(hover, "OnUpdate", function(self, elapsed)
            ns:SafeCall(OnHoverUpdate, self, elapsed)
        end)
    end
    hover:Show()
end

function ZoneInfo:Update(map)
    currentMap = map
    local mapID = map and map:GetMapID()
    local info = mapID and C_Map.GetMapInfo(mapID)
    local lines
    local continent = false
    if Gather.enabled and Gather.db.zoneInfo and info and Enum.UIMapType then
        if info.mapType == Enum.UIMapType.Zone then
            lines = ZoneLines(mapID)
        elseif info.mapType == Enum.UIMapType.Continent then
            continent = map.GetNormalizedCursorPosition ~= nil and C_Map.GetMapInfoAtPosition ~= nil
        end
    end
    SetHoverWatch(map, continent)
    ShowLines(map and (map.ScrollContainer or map), lines)
end

function ZoneInfo:Hide()
    currentMap = nil
    SetHoverWatch(nil, false)
    if box then
        box:Hide()
    end
end
