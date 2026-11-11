local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- One list for the window and the map: the hand-written dungeons from Data/Dungeons.lua plus the
-- instances the addon discovered while playing (db.discovered). Texts are already localized here.
--
-- entry = { key, name, kind = "dungeon"|"raid", minLevel, maxLevel, zone, faction, art, instanceID,
--           discovered = true|nil, bosses = { { key, name, index, npcID }, ... } }

local L = ns.L
local Data = ns.JournalData
local Journal = ns:GetModule("Journal")

local function FromDungeon(dungeon)
    local bosses = {}
    for index, boss in ipairs(dungeon.bosses) do
        bosses[index] = { key = boss.key, name = Data:Localize(boss.name), index = index, npcID = boss.npcID }
    end
    return {
        key = dungeon.key,
        name = Data:Localize(dungeon.name),
        kind = dungeon.kind == "raid" and "raid" or "dungeon",
        minLevel = dungeon.minLevel,
        maxLevel = dungeon.maxLevel,
        zone = Data:Localize(dungeon.zone),
        faction = dungeon.faction,
        art = dungeon.art,
        instanceID = dungeon.instanceID,
        bosses = bosses,
    }
end

local function DiscoveredBosses(found)
    local ids = {}
    for encounterID in pairs(found.encounters or {}) do
        if type(encounterID) == "number" then
            ids[#ids + 1] = encounterID
        end
    end
    table.sort(ids)
    -- bossNpcs = { [npcID] = encounterID } from ENCOUNTER_END: gives the boss model in the window.
    local npcByEncounter = {}
    for npcID, encounterID in pairs(found.bossNpcs or {}) do
        if type(npcID) == "number" and not npcByEncounter[encounterID] then
            npcByEncounter[encounterID] = npcID
        end
    end
    local bosses = {}
    for index, encounterID in ipairs(ids) do
        local name = found.encounters[encounterID]
        bosses[index] = { key = "e" .. encounterID, name = type(name) == "string" and name or "?", index = index,
            npcID = npcByEncounter[encounterID] }
    end
    return bosses
end

local function FromDiscovered(instanceID, found)
    local level = (found.level or 0) > 0 and found.level or nil
    return {
        key = "i" .. instanceID,
        name = type(found.name) == "string" and found.name or L["Journal_UnknownInstance"]:format(instanceID),
        kind = found.type == "raid" and "raid" or "dungeon",
        minLevel = level,
        maxLevel = level,
        instanceID = instanceID,
        discovered = true,
        bosses = DiscoveredBosses(found),
    }
end

local function SortEntries(a, b)
    if (a.discovered or false) ~= (b.discovered or false) then
        return not a.discovered
    end
    local levelA, levelB = a.minLevel or 999, b.minLevel or 999
    if levelA ~= levelB then
        return levelA < levelB
    end
    return a.order < b.order
end

-- Rebuilt on demand (cheap: some 30 entries); the discovered part grows while playing.
function Journal:GetEntries()
    local list = {}
    for index, dungeon in ipairs(Data.dungeons) do
        local entry = FromDungeon(dungeon)
        entry.order = index
        list[#list + 1] = entry
    end
    for instanceID, found in pairs(self.db.discovered) do
        -- Discovered before it was added to Data/: the data entry replaces it.
        if type(instanceID) == "number" and type(found) == "table"
            and not Data:GetDungeonsForInstance(instanceID, found.name) then
            local entry = FromDiscovered(instanceID, found)
            entry.order = 1000 + instanceID
            list[#list + 1] = entry
        end
    end
    table.sort(list, SortEntries)
    return list
end

function Journal:GetEntry(key)
    local dungeon = Data:GetDungeon(key)
    if dungeon then
        return FromDungeon(dungeon)
    end
    local instanceID = type(key) == "string" and tonumber(key:match("^i(%d+)$"))
    local found = instanceID and self.db.discovered[instanceID]
    return found and FromDiscovered(instanceID, found) or nil
end

-- Entry of the instance the player is in (first wing for multi-wing instances), or nil.
function Journal:GetCurrentEntry()
    local dungeons, _, instanceID = self:GetCurrentInstance()
    if dungeons then
        return self:GetEntry(dungeons[1].key)
    end
    return type(instanceID) == "number" and self:GetEntry("i" .. instanceID) or nil
end

function Journal:CountKilledBosses(entry)
    local killed = 0
    for _, boss in ipairs(entry.bosses) do
        if self:IsBossKilled(entry.key, boss.key) then
            killed = killed + 1
        end
    end
    return killed
end

function Journal:GetBossByKey(entry, bossKey)
    for _, boss in ipairs(entry.bosses) do
        if boss.key == bossKey then
            return boss
        end
    end
end

-- r, g, b and the locale key for the player's level relative to the entry.
function Journal:GetLevelColor(entry)
    local level = UnitLevel("player") or 1
    if not entry.minLevel then
        return 1, 0.82, 0, nil
    elseif level > entry.maxLevel then
        return 0.6, 0.6, 0.6, "Journal_TooLow"
    elseif level >= entry.minLevel then
        return 0.25, 1, 0.25, "Journal_Suitable"
    elseif entry.minLevel - level <= 3 then
        return 1, 0.5, 0.25, "Journal_TooHigh"
    end
    return 1, 0.15, 0.15, "Journal_TooHigh"
end

function Journal:FormatLevelRange(entry)
    if not entry.minLevel then
        return L["Journal_LevelUnknown"]
    elseif entry.discovered then
        return L["Journal_LevelSeen"]:format(entry.minLevel)
    end
    return L["Journal_LevelRange"]:format(entry.minLevel, entry.maxLevel)
end

function Journal:FormatFaction(entry)
    if entry.faction == "Alliance" then
        return L["Journal_Faction_Alliance"]
    elseif entry.faction == "Horde" then
        return L["Journal_Faction_Horde"]
    end
    return L["Journal_Faction_Both"]
end
