local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Several own map markers on top of Blizzard's Retail map pin. Blizzard can only hold ONE user waypoint
-- (Ctrl+click on the world map, the pin button, the in-world diamond with distance). This module keeps
-- a list: every Ctrl+click adds a marker, the active one is handed to Blizzard (C_Map.SetUserWaypoint +
-- C_SuperTrack), the others are drawn by us on the world map and minimap. Reaching the active marker
-- moves on to the nearest remaining one. Under Blizzard's distance text we add name and arrival time.

local L = ns.L

local Markers = ns:RegisterModule("MapMarkers", {
    defaults = {
        markers = {},      -- { id, mapID, x, y, name }, account-wide
        nextID = 1,
        activeID = nil,
        captureBlizzard = true,
        autoNext = true,
        arriveYards = 10,
        showEta = true,
        showMapPins = true,
        showMinimapPins = true,
        minimapButton = true,
        minimapAngle = 200,
    },
    options = {
        { type = "header", label = "MapMarkers_HeaderGeneral" },
        { type = "button", label = "MapMarkers_BtnOpen", tooltip = "MapMarkers_BtnOpenTip",
            func = function(m) m:Toggle() end },
        { key = "captureBlizzard", label = "MapMarkers_OptCapture", tooltip = "MapMarkers_OptCaptureTip" },
        { key = "autoNext", label = "MapMarkers_OptAutoNext", tooltip = "MapMarkers_OptAutoNextTip" },
        { type = "slider", key = "arriveYards", label = "MapMarkers_OptArrive", tooltip = "MapMarkers_OptArriveTip",
            min = 5, max = 50, step = 5, format = "MapMarkers_YardsFormat", parent = "autoNext" },
        { key = "showEta", label = "MapMarkers_OptEta", tooltip = "MapMarkers_OptEtaTip" },
        { key = "showMapPins", label = "MapMarkers_OptMapPins", tooltip = "MapMarkers_OptMapPinsTip" },
        { key = "showMinimapPins", label = "MapMarkers_OptMinimapPins", tooltip = "MapMarkers_OptMinimapPinsTip" },
        { key = "minimapButton", label = "MapMarkers_OptMinimap", tooltip = "MapMarkers_OptMinimapTip" },
    },
})

Markers.ICON = "Interface\\Icons\\INV_Misc_Map_01"
-- Two map positions closer than this (0..1 map units) count as the same spot.
local SAME_SPOT = 0.002
local TICK = 0.25

-- Last waypoint we handed to Blizzard: USER_WAYPOINT_UPDATED for it is our own echo, not a new click.
local pushed

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

-- ---------------------------------------------------------------------------------------------------
-- Positions and distances
-- ---------------------------------------------------------------------------------------------------

local function WorldPos(mapID, x, y)
    if not (C_Map.GetWorldPosFromMapPos and CreateVector2D) then
        return nil
    end
    local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
    if not (ok and Plain(continent) and pos) then
        return nil
    end
    return continent, pos
end

function Markers:PlayerPosition()
    local mapID = Plain(C_Map.GetBestMapForUnit("player"))
    if not mapID then
        return nil
    end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos or ns:IsSecret(pos) then
        return nil
    end
    local x, y = pos:GetXY()
    if not Plain(x) or (x == 0 and y == 0) then
        return nil
    end
    return mapID, x, y
end

-- Marker position on another map (e.g. the zone the player is in): nil when not on that continent.
-- Cached: markers never move and the minimap asks ten times a second.
local positionCache = {}

-- Returns false when the marker can never be on that map (other continent) – safe to cache – and nil
-- when map data is not available yet (e.g. right after login), so the next call tries again.
local function ConvertPosition(marker, mapID)
    local continent, world = WorldPos(marker.mapID, marker.x, marker.y)
    if not (continent and C_Map.GetMapPosFromWorldPos) then
        return nil
    end
    -- Only project onto maps of the same continent (otherwise pins would land on a wrong spot).
    if WorldPos(mapID, 0.5, 0.5) ~= continent then
        return false
    end
    local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, world, mapID)
    if not (ok and pos) then
        return nil
    end
    local x, y = pos:GetXY()
    x, y = Plain(x), Plain(y)
    return x and y and { x, y } or false
end

function Markers:PositionOnMap(marker, mapID)
    if marker.mapID == mapID then
        return marker.x, marker.y
    end
    local key = marker.id .. ":" .. mapID
    local cached = positionCache[key]
    if cached == nil then
        cached = ConvertPosition(marker, mapID)
        positionCache[key] = cached
    end
    if cached then
        return cached[1], cached[2]
    end
end

-- Yards from the player, nil on another continent or where the position is hidden.
function Markers:Distance(marker)
    local mapID, px, py = self:PlayerPosition()
    if not mapID then
        return nil
    end
    local c1, p1 = WorldPos(mapID, px, py)
    local c2, p2 = WorldPos(marker.mapID, marker.x, marker.y)
    if not (c1 and c2) or c1 ~= c2 then
        return nil
    end
    local dx, dy = p1.x - p2.x, p1.y - p2.y
    return math.sqrt(dx * dx + dy * dy)
end

function Markers:ZoneName(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and Plain(info.name) or ("#" .. mapID)
end

function Markers:DefaultName(mapID, x, y)
    return ("%s %.1f, %.1f"):format(self:ZoneName(mapID), x * 100, y * 100)
end

-- ---------------------------------------------------------------------------------------------------
-- List
-- ---------------------------------------------------------------------------------------------------

function Markers:Get(id)
    for i, marker in ipairs(self.db.markers) do
        if marker.id == id then
            return marker, i
        end
    end
end

function Markers:GetActive()
    return self.db.activeID and self:Get(self.db.activeID)
end

local function SameSpot(marker, mapID, x, y)
    return marker.mapID == mapID and math.abs(marker.x - x) < SAME_SPOT and math.abs(marker.y - y) < SAME_SPOT
end

function Markers:FindAt(mapID, x, y)
    for _, marker in ipairs(self.db.markers) do
        if SameSpot(marker, mapID, x, y) then
            return marker
        end
    end
end

function Markers:Add(mapID, x, y, name)
    local marker = self:FindAt(mapID, x, y)
    if marker then
        return marker
    end
    marker = { id = self.db.nextID, mapID = mapID, x = x, y = y, name = name or self:DefaultName(mapID, x, y) }
    self.db.nextID = self.db.nextID + 1
    table.insert(self.db.markers, marker)
    return marker
end

function Markers:Rename(marker, name)
    name = name and strtrim(name) or ""
    marker.name = name ~= "" and name or self:DefaultName(marker.mapID, marker.x, marker.y)
    self:RefreshAll()
end

-- Hands the marker to Blizzard (pin + in-world diamond). nil clears Blizzard's pin. Returns false when
-- this map takes no pin; then nothing stays pointing at the old marker.
function Markers:Activate(marker)
    if not marker then
        self.db.activeID = nil
        pushed = nil
        if C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() then
            C_Map.ClearUserWaypoint()
        end
        self:RefreshAll()
        return true
    end
    if not (UiMapPoint and C_Map.CanSetUserWaypointOnMap and C_Map.CanSetUserWaypointOnMap(marker.mapID)) then
        ns:Print(L["MapMarkers_NoPin"], self:ZoneName(marker.mapID))
        if not self:GetActive() then
            self:Activate(nil)
        end
        return false
    end
    self.db.activeID = marker.id
    pushed = { mapID = marker.mapID, x = marker.x, y = marker.y }
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(marker.mapID, marker.x, marker.y))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    self:RefreshAll()
    return true
end

function Markers:Remove(marker)
    local _, index = self:Get(marker.id)
    if not index then
        return
    end
    table.remove(self.db.markers, index)
    if self.db.activeID == marker.id then
        self:Activate(nil)
    else
        self:RefreshAll()
    end
end

function Markers:RemoveAll()
    wipe(self.db.markers)
    self:Activate(nil)
end

-- Nearest marker on the player's continent (or the first one when no distance is known).
function Markers:Nearest(except)
    local best, bestDist
    for _, marker in ipairs(self.db.markers) do
        if marker ~= except then
            local d = self:Distance(marker)
            if d and (not bestDist or d < bestDist) then
                best, bestDist = marker, d
            end
        end
    end
    if not best then
        for _, marker in ipairs(self.db.markers) do
            if marker ~= except then
                return marker
            end
        end
    end
    return best
end

function Markers:ActivateNearest()
    local marker = self:Nearest()
    if marker then
        self:Activate(marker)
    else
        ns:Print(L["MapMarkers_None"])
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Blizzard's pin: Ctrl+click adds a marker, removing Blizzard's pin removes the active marker
-- ---------------------------------------------------------------------------------------------------

-- Reached: drop the marker and follow the nearest remaining one.
local function Arrive(marker)
    local _, index = Markers:Get(marker.id)
    if not index then
        return
    end
    ns:Print(L["MapMarkers_Reached"], marker.name)
    local nextMarker = Markers:Nearest(marker)
    table.remove(Markers.db.markers, index)
    if not (nextMarker and Markers:Activate(nextMarker)) then
        Markers:Activate(nil)
    end
end

-- Blizzard clears a followed pin itself on arrival (client side); also within this radius it counts
-- as arrival, not as "the player removed it".
local CLIENT_ARRIVE_YARDS = 30

local function OnUserWaypointUpdated()
    local db = Markers.db
    local point = C_Map.HasUserWaypoint() and C_Map.GetUserWaypoint()
    if not point then
        -- Gone without us clearing it: arrived, or the player removed the pin.
        local active = pushed and Markers:GetActive()
        pushed = nil
        if not active then
            return
        end
        local d = Markers:Distance(active)
        if db.autoNext and d and d <= math.max(db.arriveYards, CLIENT_ARRIVE_YARDS) then
            -- Not inside Blizzard's own clear: set the next pin a frame later.
            ns:After(0, function()
                ns:SafeCall(Arrive, active)
            end)
        else
            Markers:Remove(active)
        end
        return
    end
    local mapID = Plain(point.uiMapID)
    local x, y = point.position:GetXY()
    if not (mapID and Plain(x)) then
        return
    end
    if pushed and pushed.mapID == mapID and math.abs(pushed.x - x) < SAME_SPOT and math.abs(pushed.y - y) < SAME_SPOT then
        return
    end
    if not db.captureBlizzard then
        db.activeID = nil
        pushed = nil
        Markers:RefreshAll()
        return
    end
    local marker = Markers:Add(mapID, x, y)
    db.activeID = marker.id
    pushed = { mapID = mapID, x = x, y = y }
    Markers:RefreshAll()
    -- Blizzard's Ctrl+click turns following off right after setting the pin; the new marker should be
    -- followed (diamond, distance, arrival time).
    ns:After(0, function()
        if Markers.enabled and db.activeID == marker.id and C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
        end
    end)
end

-- ---------------------------------------------------------------------------------------------------
-- Arrival and arrival time (text under Blizzard's distance)
-- ---------------------------------------------------------------------------------------------------

local eta = { speed = 0 }
local etaFrame

local function FormatTime(seconds)
    seconds = math.floor(seconds + 0.5)
    if seconds >= 3600 then
        return ("%d:%02d:%02d"):format(seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    end
    return ("%d:%02d"):format(seconds / 60, seconds % 60)
end

local function EtaFrame()
    if etaFrame or not SuperTrackedFrame then
        return etaFrame
    end
    -- Child of Blizzard's (unprotected) frame: follows its position and its fades.
    etaFrame = CreateFrame("Frame", nil, SuperTrackedFrame)
    etaFrame:SetAllPoints(SuperTrackedFrame)
    local anchor = SuperTrackedFrame.DistanceText or SuperTrackedFrame
    etaFrame.text = etaFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    etaFrame.text:SetPoint("TOP", anchor, "BOTTOM", 0, -2)
    etaFrame.text:SetShadowOffset(1, -1)
    etaFrame:Hide()
    return etaFrame
end

-- Approach speed from how fast the distance shrinks (smoothed), so running past or around the target
-- does not promise a wrong time.
local function UpdateEta(marker, distance)
    local frame = EtaFrame()
    if not frame then
        return
    end
    local tracking = C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint and C_SuperTrack.IsSuperTrackingUserWaypoint()
    -- DistanceText is hidden while the diamond is clamped to the screen edge.
    local distanceShown = not SuperTrackedFrame.DistanceText or SuperTrackedFrame.DistanceText:IsShown()
    if not (Markers.db.showEta and marker and distance and tracking and SuperTrackedFrame:IsShown() and distanceShown) then
        frame:Hide()
        eta.last = nil
        return
    end
    local now = GetTime()
    if eta.last and eta.marker == marker.id and now > eta.lastTime then
        local speed = (eta.last - distance) / (now - eta.lastTime)
        eta.speed = eta.speed * 0.7 + speed * 0.3
    else
        eta.speed = 0
    end
    eta.last, eta.lastTime, eta.marker = distance, now, marker.id
    local text = "|cffffd100" .. marker.name .. "|r"
    if eta.speed > 1 then
        text = text .. "\n" .. L["MapMarkers_Eta"]:format(FormatTime(distance / eta.speed))
    end
    frame.text:SetText(text)
    frame:Show()
end

local function Tick()
    local marker = Markers:GetActive()
    local distance = marker and Markers:Distance(marker)
    if marker and distance and Markers.db.autoNext and distance <= Markers.db.arriveYards then
        Arrive(marker)
        return
    end
    UpdateEta(marker, distance)
end

-- ---------------------------------------------------------------------------------------------------
-- Slash, minimap button, refresh, enable/disable
-- ---------------------------------------------------------------------------------------------------

-- /fbr way                 list window
-- /fbr way <x> <y> [name]  marker in the current zone (0..100)
-- /fbr way next | clear
local function OnSlash(args)
    -- Slash commands stay registered after the module is switched off; do nothing then.
    if not Markers.enabled then
        ns:Print(L["ModuleDisabled"], "MapMarkers")
        return
    end
    args = strtrim(args or "")
    local lower = args:lower()
    if lower == "next" then
        Markers:ActivateNearest()
        return
    elseif lower == "clear" then
        Markers:RemoveAll()
        ns:Print(L["MapMarkers_Cleared"])
        return
    end
    local x, y, name = args:match("^([%d%.]+)[,%s]+([%d%.]+)%s*(.*)$")
    x, y = tonumber(x), tonumber(y)
    if x and y then
        local mapID = Markers:PlayerPosition()
        if not mapID or x < 0 or x > 100 or y < 0 or y > 100 then
            ns:Print(L["MapMarkers_SlashHelp"])
            return
        end
        local marker = Markers:Add(mapID, x / 100, y / 100, name ~= "" and name or nil)
        ns:Print(L["MapMarkers_Added"], marker.name)
        Markers:Activate(marker)
        return
    end
    if args ~= "" then
        ns:Print(L["MapMarkers_SlashHelp"])
        return
    end
    Markers:Toggle()
end

local MINIMAP_BUTTON = {
    title = L["MapMarkers_Title"],
    lines = { L["MapMarkers_MinimapClick"] },
    onClick = function() Markers:Toggle() end,
    setIcon = function(icon) icon:SetTexture(Markers.ICON) end,
    iconBackground = true,
    getAngle = function() return Markers.db.minimapAngle end,
    setAngle = function(angle) Markers.db.minimapAngle = angle end,
}

function Markers:UpdateMinimapButton()
    if ns.SetMinimapButtonShown then
        ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton and true or false)
    end
end

function Markers:RefreshAll()
    if not self.enabled then
        return
    end
    if self.RefreshWindow then
        self:RefreshWindow()
    end
    if self.Map then
        self.Map:Refresh()
    end
    if self.Minimap then
        self.Minimap:Refresh()
    end
end

local ticker

function Markers:OnEnable()
    -- Blizzard's pin from an earlier session (or another add-on) that matches a marker: keep them linked.
    local point = C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() and C_Map.GetUserWaypoint()
    local active = self:GetActive()
    local px, py
    if point then
        px, py = point.position:GetXY()
    end
    if active and px and SameSpot(active, Plain(point.uiMapID), Plain(px) or -1, Plain(py) or -1) then
        pushed = { mapID = active.mapID, x = active.x, y = active.y }
    else
        -- Markers are account-wide: another character's (or no) pin is not ours to follow.
        self.db.activeID = nil
        pushed = nil
    end
    ns:RegisterEvent("USER_WAYPOINT_UPDATED", self, OnUserWaypointUpdated)
    ns:RegisterSlashCommand("way", OnSlash)
    ns:RegisterSlashCommand("marker", OnSlash)
    ticker = ticker or ns:NewTicker(TICK, function()
        if Markers.enabled then
            ns:SafeCall(Tick)
        end
    end)
    if self.Map then
        self.Map:Enable()
    end
    if self.Minimap then
        self.Minimap:Enable()
    end
    self:UpdateMinimapButton()
end

function Markers:OnDisable()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
    if etaFrame then
        etaFrame:Hide()
    end
    if self.Map then
        self.Map:Disable()
    end
    if self.Minimap then
        self.Minimap:Disable()
    end
    if self.HideWindow then
        self:HideWindow()
    end
    self:UpdateMinimapButton()
end

function Markers:OnOptionChanged()
    self:UpdateMinimapButton()
    self:RefreshAll()
end
