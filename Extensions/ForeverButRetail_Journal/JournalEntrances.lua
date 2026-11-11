local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Dungeon entrances learned while playing (C_EncounterJournal.GetDungeonEntrancesForMap is empty
-- in Forever): the outdoor position right before the loading screen into a dungeon is its entrance.

local L = ns.L
local Data = ns.JournalData
local Journal = ns:GetModule("Journal")
local Plain, PlainNumber = Journal.Plain, Journal.PlainNumber

-- The loading screen into the instance must follow the last outdoor position within this time.
local MAX_LOADING_SECONDS = 120

local tracker = {}
local lastOutdoor

local function IsInDungeon()
    local _, instanceType = GetInstanceInfo()
    return instanceType == "party" or instanceType == "raid"
end

local function GetOutdoorPosition()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then
        return nil
    end
    local mapID = PlainNumber(C_Map.GetBestMapForUnit("player"))
    local position = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if not position then
        return nil
    end
    local x, y = position:GetXY()
    x, y = PlainNumber(x), PlainNumber(y)
    if not x or not y or (x == 0 and y == 0) then
        return nil
    end
    return { mapID = mapID, x = x, y = y, time = GetTime() }
end

-- Time of the last summon offer (CONFIRM_SUMMON); after accepting, the confirm time is already 0.
local summonOfferedAt

-- Teleports into a dungeon (dungeon finder, summons) start far from its entrance.
local function IsTeleport()
    if IsPartyLFG and IsPartyLFG() then
        return true
    end
    if summonOfferedAt and GetTime() - summonOfferedAt <= MAX_LOADING_SECONDS then
        return true
    end
    local summon = C_SummonInfo and C_SummonInfo.GetSummonConfirmTimeLeft and C_SummonInfo.GetSummonConfirmTimeLeft()
    return (PlainNumber(summon) or 0) > 0
end

local function OnLeavingWorld()
    if IsInDungeon() then
        lastOutdoor = nil
        return
    end
    local position = GetOutdoorPosition()
    if position then
        position.teleport = IsTeleport()
    end
    lastOutdoor = position
end

local function GetEntryKeys(instanceID, name)
    local dungeons = Data:GetDungeonsForInstance(instanceID, name)
    local keys = {}
    for _, dungeon in ipairs(dungeons or {}) do
        keys[#keys + 1] = dungeon.key
    end
    if #keys == 0 then
        keys[1] = "i" .. instanceID
    end
    return keys
end

local function OnEnteringWorld()
    local position = lastOutdoor
    lastOutdoor = nil
    summonOfferedAt = nil
    if not (Journal.db.recordEntrances and position and IsInDungeon()) or position.teleport
        or GetTime() - position.time > MAX_LOADING_SECONDS then
        return
    end
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    instanceID = PlainNumber(instanceID)
    if not instanceID then
        return
    end
    name = Plain(name)
    Journal.db.entrances["i" .. instanceID] = {
        mapID = position.mapID, x = position.x, y = position.y, instanceID = instanceID, name = name,
        keys = GetEntryKeys(instanceID, name), time = time(),
    }
    Journal:UpdateMapPins()
end

function Journal:EnableEntrances()
    ns:RegisterEvent("PLAYER_LEAVING_WORLD", tracker, OnLeavingWorld)
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", tracker, OnEnteringWorld)
    ns:RegisterEvent("CONFIRM_SUMMON", tracker, function() summonOfferedAt = GetTime() end)
    ns:RegisterEvent("CANCEL_SUMMON", tracker, function() summonOfferedAt = nil end)
end

function Journal:DisableEntrances()
    ns:UnregisterAllEvents(tracker)
    lastOutdoor = nil
end

-- Entrance record for an entry key (several wings can share one entrance), or nil.
function Journal:GetEntrance(entryKey)
    for _, entrance in pairs(self.db.entrances) do
        for _, key in ipairs(entrance.keys or {}) do
            if key == entryKey then
                return entrance
            end
        end
    end
end

function Journal:ClearEntrances()
    wipe(self.db.entrances)
    self:UpdateMapPins()
    ns:Print(L["Journal_EntrancesCleared"])
end

function Journal:PrintEntrances()
    local count = 0
    for _, entrance in pairs(self.db.entrances) do
        count = count + 1
        local info = C_Map.GetMapInfo and C_Map.GetMapInfo(entrance.mapID)
        ns:Print(L["Journal_EntranceLine"], entrance.name or "?", info and info.name or tostring(entrance.mapID),
            entrance.x * 100, entrance.y * 100)
    end
    if count == 0 then
        ns:Print(L["Journal_NoEntrances"])
    end
end
