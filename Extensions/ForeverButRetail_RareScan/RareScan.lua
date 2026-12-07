local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- A rare-creature scanner (clean-room, not based on any other addon). Detects rare / rare-elite / world
-- boss units from nameplates, mouseover and target, plus map/minimap vignettes via C_VignetteInfo, and
-- alerts once per creature (sound + chat). /fbr rares and a minimap button open a recent-sightings list.

local L = ns.L

local RareScan = ns:RegisterModule("RareScan", {
    defaults = {
        alert = true,
        sound = true,
        minimapButton = true,
        minimapAngle = 160,
        showMapPins = true,
        showMinimapPins = true,
        sightings = {},
    },
    options = {
        { type = "header", label = "RareScan_HeaderGeneral" },
        { key = "alert", label = "RareScan_OptAlert", tooltip = "RareScan_OptAlertTip" },
        { key = "sound", label = "RareScan_OptSound", tooltip = "RareScan_OptSoundTip" },
        { key = "minimapButton", label = "RareScan_OptMinimap", tooltip = "RareScan_OptMinimapTip" },
        { key = "showMapPins", label = "RareScan_OptMapPins", tooltip = "RareScan_OptMapPinsTip" },
        { key = "showMinimapPins", label = "RareScan_OptMinimapPins", tooltip = "RareScan_OptMinimapPinsTip" },
    },
})

local MINIMAP_ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
local ALERT_COOLDOWN = 300 -- don't re-alert the same creature within 5 minutes
local MAX_RECENT = 25
local MAX_SIGHTINGS_PER_MAP = 60 -- cap stored map markers per zone

-- Classifications worth alerting (UnitClassification), mapped to a short kind label.
local CLASSIFY = { rare = "rare", rareelite = "rare", worldboss = "boss" }

local window

-- Record a sighting and fire the alert, deduped per key (GUID / vignette) within the cooldown.
function RareScan:Alert(key, name, kind)
    if not (key and name and name ~= "") then
        return
    end
    local now = (GetTime and GetTime()) or 0
    self.alerted = self.alerted or {}
    if self.alerted[key] and (now - self.alerted[key]) < ALERT_COOLDOWN then
        return
    end
    self.alerted[key] = now
    self.recent = self.recent or {}
    table.insert(self.recent, 1, { name = name, kind = kind, zone = (GetRealZoneText and GetRealZoneText()) or "",
        -- Wall-clock time: the list shows "x min ago" against GetServerTime (GetTime is client uptime).
        t = (GetServerTime and GetServerTime()) or now })
    for i = #self.recent, MAX_RECENT + 1, -1 do
        self.recent[i] = nil
    end
    if self.db.sound and PlaySound then
        ns:SafeCall(PlaySound, (SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960, "Master")
    end
    if self.db.alert then
        ns:Print(L["RareScan_Found"]:format(name))
    end
    if window and window:IsShown() then
        ns:SafeCall(self.RefreshWindow, self)
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Sightings storage (account-wide: db.sightings[mapID][key] = { name, kind, x, y, t }).
-- Only our own observations; no external data. Used by the world-map and minimap pins.
-- ---------------------------------------------------------------------------------------------------

-- Current player map + position, or nil if the client hides it (instance/PvP) or it is secret.
local function PlayerMapPosition()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then
        return nil
    end
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID or ns:IsSecret(mapID) then
        return nil
    end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos or ns:IsSecret(pos) then
        return nil
    end
    local x, y = pos:GetXY()
    if not x or ns:IsSecret(x) or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then
        return nil
    end
    return mapID, x, y
end

-- Store (or refresh) a sighting. Updates the existing entry for the same key instead of duplicating.
function RareScan:RecordSighting(key, name, kind, mapID, x, y)
    if not (key and name and name ~= "" and mapID and x) then
        return
    end
    local all = self.db.sightings
    local map = all[mapID]
    if not map then
        map = {}
        all[mapID] = map
    end
    local now = (GetServerTime and GetServerTime()) or (GetTime and GetTime()) or 0
    local entry = map[key]
    if entry then
        entry.name, entry.kind, entry.x, entry.y, entry.t = name, kind, x, y, now
    else
        -- Cap per map: drop the oldest when full.
        local count = 0
        local oldestKey, oldestT
        for k, e in pairs(map) do
            count = count + 1
            if not oldestT or (e.t or 0) < oldestT then
                oldestKey, oldestT = k, e.t or 0
            end
        end
        if count >= MAX_SIGHTINGS_PER_MAP and oldestKey then
            map[oldestKey] = nil
        end
        map[key] = { name = name, kind = kind, x = x, y = y, t = now }
    end
    if self.Map then
        ns:SafeCall(self.Map.Refresh, self.Map)
    end
    if self.Minimap then
        ns:SafeCall(self.Minimap.Refresh, self.Minimap)
    end
end

-- Check a unit token (nameplate/mouseover/target) and alert if it is a rare.
function RareScan:CheckUnit(unit)
    if not (unit and UnitExists and UnitExists(unit)) then
        return
    end
    if (UnitIsPlayer and UnitIsPlayer(unit)) or (UnitIsDead and UnitIsDead(unit)) then
        return
    end
    -- Names/GUIDs can be secret values (identity restrictions): never compare or use them as keys then.
    local classification = UnitClassification and UnitClassification(unit)
    if not classification or ns:IsSecret(classification) then
        return
    end
    local kind = CLASSIFY[classification]
    if kind then
        local name = UnitName and UnitName(unit)
        local guid = UnitGUID and UnitGUID(unit)
        if not name or ns:IsSecret(name) then
            return
        end
        -- A secret GUID must not silence the alert: fall back to the name as the dedupe key.
        if not guid or ns:IsSecret(guid) then
            guid = "name:" .. name
        end
        self:Alert(guid, name, kind)
        -- Record the position at sighting time (player stands right by the creature).
        local mapID, x, y = PlayerMapPosition()
        if mapID and name and not ns:IsSecret(name) then
            self:RecordSighting(name, name, kind, mapID, x, y)
        end
    end
end

-- Map/minimap vignettes (rares, treasures, events) via the documented C_VignetteInfo API.
function RareScan:ScanVignettes()
    if not (C_VignetteInfo and C_VignetteInfo.GetVignettes and C_VignetteInfo.GetVignetteInfo) then
        return
    end
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    for _, vignetteGUID in ipairs(C_VignetteInfo.GetVignettes() or {}) do
        local info = C_VignetteInfo.GetVignetteInfo(vignetteGUID)
        if info and info.name and not info.isDead then
            local key = info.objectGUID or info.vignetteGUID or vignetteGUID
            -- Vignettes (treasures/events too) stay on the map for a long time: alert once per session.
            self.vignetteAlerted = self.vignetteAlerted or {}
            if not self.vignetteAlerted[key] then
                self.vignetteAlerted[key] = true
                self:Alert(key, info.name, "vignette")
            end
            -- The vignette carries its own position (GetVignettePosition(guid, uiMapID) -> Vector2D).
            if mapID and not ns:IsSecret(mapID) and C_VignetteInfo.GetVignettePosition then
                local pos = C_VignetteInfo.GetVignettePosition(vignetteGUID, mapID)
                if pos and not ns:IsSecret(pos) then
                    local x, y = pos:GetXY()
                    if x and not ns:IsSecret(x) and x >= 0 and x <= 1 and y >= 0 and y <= 1
                        and not (x == 0 and y == 0) then
                        self:RecordSighting(key, info.name, "vignette", mapID, x, y)
                    end
                end
            end
        end
    end
end

function RareScan:OnEnable()
    ns:RegisterEvent("NAME_PLATE_UNIT_ADDED", self, function(self, _, unit) self:CheckUnit(unit) end)
    ns:RegisterEvent("UPDATE_MOUSEOVER_UNIT", self, function(self) self:CheckUnit("mouseover") end)
    ns:RegisterEvent("PLAYER_TARGET_CHANGED", self, function(self) self:CheckUnit("target") end)
    if C_VignetteInfo and C_VignetteInfo.GetVignettes then
        ns:RegisterEvent("VIGNETTES_UPDATED", self, function(self) self:ScanVignettes() end)
    end
    self:UpdateMinimapButton()
    self:UpdateMapPins()
end

function RareScan:OnDisable()
    if window then
        window:Hide()
    end
    self:UpdateMinimapButton()
    if self.Map then
        self.Map:Disable()
    end
    if self.Minimap then
        self.Minimap:Disable()
    end
end

function RareScan:OnOptionChanged()
    self:UpdateMinimapButton()
    self:UpdateMapPins()
end

-- Turn the world-map and minimap pin providers on/off from the options.
function RareScan:UpdateMapPins()
    if self.Map then
        if self.enabled and self.db.showMapPins then
            self.Map:Enable()
        else
            self.Map:Disable()
        end
    end
    if self.Minimap then
        if self.enabled and self.db.showMinimapPins then
            self.Minimap:Enable()
        else
            self.Minimap:Disable()
        end
    end
end

-- Sightings on a map, newest first, as a flat list for the pin providers.
function RareScan:GetSightings(mapID)
    local list = {}
    local map = mapID and self.db.sightings[mapID]
    if map then
        for _, e in pairs(map) do
            list[#list + 1] = e
        end
    end
    return list
end

-- ---------------------------------------------------------------------------------------------------
-- Shared pin helpers (used by WorldMapPins.lua and MinimapPins.lua). Boss = red/larger, rare = silver,
-- vignette = gold; clicks pass through to the map underneath.
-- ---------------------------------------------------------------------------------------------------
local BOSS_ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
local RARE_ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01"
local KIND_COLOR = {
    boss = { 1.0, 0.25, 0.25 },
    rare = { 0.85, 0.85, 0.9 },
    vignette = { 1.0, 0.82, 0.2 },
}
-- Relative pin scale per kind (bosses stand out).
local KIND_SCALE = { boss = 1.4, rare = 1.0, vignette = 1.0 }

function RareScan:PinScale(kind)
    return KIND_SCALE[kind] or 1.0
end

function RareScan:CreatePin(parent, size)
    local pin = CreateFrame("Frame", nil, parent)
    pin:SetSize(size, size)
    pin.icon = pin:CreateTexture(nil, "OVERLAY")
    pin.icon:SetAllPoints()
    pin:SetMouseMotionEnabled(true)
    pin:SetMouseClickEnabled(false)
    pin:SetScript("OnEnter", RareScan.ShowSightingTooltip)
    pin:SetScript("OnLeave", GameTooltip_Hide)
    return pin
end

function RareScan:SetPinEntry(pin, entry)
    pin.entry = entry
    local color = KIND_COLOR[entry.kind] or KIND_COLOR.rare
    pin.icon:SetTexture(entry.kind == "boss" and BOSS_ICON or RARE_ICON)
    pin.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    pin.icon:SetVertexColor(color[1], color[2], color[3])
end

local function AgoText(t)
    local now = (GetServerTime and GetServerTime()) or (GetTime and GetTime()) or 0
    local secs = now - (t or now)
    if secs < 60 then
        return L["RareScan_Now"]
    end
    if secs < 3600 then
        return L["RareScan_AgoMin"]:format(math.floor(secs / 60))
    end
    if secs < 86400 then
        return L["RareScan_AgoHour"]:format(math.floor(secs / 3600))
    end
    return L["RareScan_AgoDay"]:format(math.floor(secs / 86400))
end
RareScan.AgoText = AgoText

function RareScan.ShowSightingTooltip(pin)
    local e = pin.entry
    if not e then
        return
    end
    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:SetText(e.name)
    GameTooltip:AddLine(L["RareScan_Kind_" .. (e.kind or "rare")] or L["RareScan_Kind_rare"], 1, 1, 1)
    GameTooltip:AddLine(L["RareScan_SeenAgo"]:format(AgoText(e.t)), 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

-- ---------------------------------------------------------------------------------------------------
-- Window (recent sightings)
-- ---------------------------------------------------------------------------------------------------
local ROWS = 16
local ROW_H = 20

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["RareScan_Title"], width = 320, height = ROWS * ROW_H + 50, icon = MINIMAP_ICON })
    frame.empty = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.empty:SetPoint("TOPLEFT", 16, -34)
    frame.empty:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    frame.empty:SetJustifyH("LEFT")
    frame.empty:SetTextColor(0.8, 0.8, 0.8)
    frame.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(288, ROW_H)
        row:SetPoint("TOPLEFT", 16, -34 - (i - 1) * ROW_H)
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        name:SetPoint("LEFT", 0, 0)
        name:SetWidth(180)
        name:SetJustifyH("LEFT")
        row.name = name
        local ago = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        ago:SetPoint("RIGHT", 0, 0)
        ago:SetJustifyH("RIGHT")
        row.ago = ago
        frame.rows[i] = row
    end
    frame:Hide()
    return frame
end

function RareScan:RefreshWindow()
    if not (window and window:IsShown()) then
        return
    end
    local recent = self.recent or {}
    window.empty:SetText((#recent == 0) and L["RareScan_Empty"] or "")
    for i = 1, ROWS do
        local row = window.rows[i]
        local e = recent[i]
        if e then
            local zone = (e.zone and e.zone ~= "") and ("  |cff808080" .. e.zone .. "|r") or ""
            row.name:SetText(e.name .. zone)
            row.name:SetTextColor(1, e.kind == "boss" and 0.5 or 0.82, 0)
            row.ago:SetText(AgoText(e.t))
        else
            row.name:SetText("")
            row.ago:SetText("")
        end
    end
end

function RareScan:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        self:RefreshWindow()
    end
end

-- "/fbr rares check": what the client reports for the current target (is it really classified rare?).
local function CheckTarget()
    if not (UnitExists and UnitExists("target")) then
        ns:Print(L["RareScan_CheckNoTarget"])
        return
    end
    local function Show(v)
        if v == nil then
            return "nil"
        end
        return ns:IsSecret(v) and "<secret>" or tostring(v)
    end
    local classification = UnitClassification and UnitClassification("target")
    ns:Print(L["RareScan_CheckResult"]:format(Show(UnitName and UnitName("target")), Show(classification),
        Show(UnitGUID and UnitGUID("target"))))
end

ns:RegisterSlashCommand("rares", function(args)
    if (args or ""):lower():match("^%s*check") then
        CheckTarget()
        return
    end
    RareScan:Toggle()
end)

-- Minimap button (base API ns:SetMinimapButtonShown).
local MINIMAP_BUTTON = {
    title = L["RareScan_Title"],
    lines = { L["RareScan_MinimapClick"] },
    onClick = function() RareScan:Toggle() end,
    setIcon = function(icon) icon:SetTexture(MINIMAP_ICON) end,
    iconBackground = true,
    getAngle = function() return RareScan.db.minimapAngle or 160 end,
    setAngle = function(angle) RareScan.db.minimapAngle = angle end,
}

function RareScan:UpdateMinimapButton()
    ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton)
end
