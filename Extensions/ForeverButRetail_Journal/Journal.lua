local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L
local Data = ns.JournalData

local Journal = ns:RegisterModule("Journal", {
    defaults = {
        recordLoot = true,
        entryHint = true,
        minimapButton = true,
        bossTooltip = true,
        groupQuests = true,
        minimapAngle = 200,
        mapPins = true,
        recordEntrances = true,
        -- loot[dungeonKey][bossKey][itemID] = number of corpses it dropped from.
        -- Discovered instances use "i<instanceID>" / "e<encounterID>" as keys.
        loot = {},
        -- kills[dungeonKey][bossKey] = number of looted corpses (for "x of y")
        kills = {},
        -- killLog[dungeonKey][bossKey] = { first = time(), last = time(), count = kills (encounter or loot) }
        killLog = {},
        -- Client dump for Data/Dungeons.lua (AGENTS.md: client dumps beat hand data), e.g. the new Forever dungeons:
        -- discovered[instanceID] = { name, type, lfgDungeonID, level, encounters = { [id] = name }, bossNpcs = { [npcID] = encounterID } }
        discovered = {},
        -- entrances["i<instanceID>"] = { mapID, x, y, instanceID, name, keys = { entryKey, ... }, time }
        entrances = {},
        -- counted[corpseGUID or "GUID:itemID"] = time(): already counted loot (survives /reload)
        counted = {},
    },
    options = {
        { type = "header", label = "Journal_HeaderLoot" },
        { key = "recordLoot", label = "Journal_OptRecord", tooltip = "Journal_OptRecordTip" },
        { type = "header", label = "Journal_HeaderMap" },
        { key = "recordEntrances", label = "Journal_OptEntrances", tooltip = "Journal_OptEntrancesTip" },
        { key = "mapPins", label = "Journal_OptMapPins", tooltip = "Journal_OptMapPinsTip" },
        { type = "button", label = "Journal_BtnClearEntrances", tooltip = "Journal_BtnClearEntrancesTip", confirm = true,
            func = function(m) m:ClearEntrances() end },
        { type = "header", label = "Journal_HeaderHints" },
        { key = "entryHint", label = "Journal_OptHint", tooltip = "Journal_OptHintTip" },
        { key = "minimapButton", label = "Journal_OptMinimap", tooltip = "Journal_OptMinimapTip" },
        { key = "bossTooltip", label = "Journal_OptBossTooltip", tooltip = "Journal_OptBossTooltipTip" },
        { key = "groupQuests", label = "Journal_OptGroupQuests", tooltip = "Journal_OptGroupQuestsTip" },
        { type = "header", label = "Journal_HeaderWindow" },
        { type = "button", label = "Journal_BtnOpen", tooltip = "Journal_BtnOpenTip",
            func = function(m) m:ShowWindow() end,
            disabled = function(m) return not m.enabled end },
    },
})

local MIN_QUALITY = Enum and Enum.ItemQuality and Enum.ItemQuality.Uncommon or 2
local SLOT_ITEM = Enum and Enum.LootSlotType and Enum.LootSlotType.Item or 1
-- Units that can still point at the corpse when the loot API gives no source; the mouseover is the
-- corpse just clicked, the target may still be a boss lying next to it.
local CORPSE_UNITS = { "mouseover", "target" }
-- An encounter kill and looting the same boss within this time count as one kill.
local KILL_MERGE_SECONDS = 180
-- Discovered instances: a corpse looted this soon after an encounter without a known NPC is its boss.
local RECENT_ENCOUNTER_SECONDS = 90

-- One corpse (and each of its items) counts once, even if the loot window is opened again or the
-- UI was reloaded in between: kept in the SavedVariables (db.counted[key] = time), pruned after an hour.
local COUNTED_KEEP_SECONDS = 3600

local function IsCounted(self, key)
    return self.db.counted[key] ~= nil
end

local function MarkCounted(self, key)
    self.db.counted[key] = time()
end
-- Last successful encounter: { instanceID, encounterID, time, used }
local recentEncounter

-- Usable plain string, or nil (secret values must not be compared or parsed).
local function Plain(value)
    if value == nil or ns:IsSecret(value) or type(value) ~= "string" then
        return nil
    end
    return value
end
Journal.Plain = Plain

local function PlainNumber(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return tonumber(value)
end
Journal.PlainNumber = PlainNumber

-- "Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>"
function Journal:GetNpcID(guid)
    guid = Plain(guid)
    if not guid then
        return nil
    end
    local unitType, _, _, _, _, npcID = strsplit("-", guid)
    if unitType == "Creature" or unitType == "Vehicle" then
        return tonumber(npcID)
    end
end

-- Dungeons of the current instance (list) or nil, plus instance name and ID.
function Journal:GetCurrentInstance()
    local name, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
    if instanceType ~= "party" and instanceType ~= "raid" then
        return nil
    end
    return Data:GetDungeonsForInstance(instanceID, Plain(name)), name, instanceID
end

local function GetBucket(root, ...)
    local node = root
    for i = 1, select("#", ...) do
        local key = select(i, ...)
        node[key] = node[key] or {}
        node = node[key]
    end
    return node
end

-- Kill log (first/last kill) ------------------------------------------------------------------

function Journal:LogKill(dungeonKey, bossKey)
    local bosses = GetBucket(self.db.killLog, dungeonKey)
    local log = bosses[bossKey] or {}
    bosses[bossKey] = log
    local now = time()
    if not log.last or now - log.last > KILL_MERGE_SECONDS then
        log.count = (log.count or 0) + 1
    end
    log.first = log.first or now
    log.last = now
end

function Journal:GetKillLog(dungeonKey, bossKey)
    local bosses = self.db.killLog[dungeonKey]
    return bosses and bosses[bossKey]
end

-- Discovered instances (missing in Data/Dungeons.lua) ---------------------------------------

-- Instances missing in Data/Dungeons.lua are written to db.discovered (with their boss encounters).
function Journal:GetDiscoveredEntry()
    local name, instanceType, _, _, _, _, _, instanceID, _, lfgDungeonID = GetInstanceInfo()
    if (instanceType ~= "party" and instanceType ~= "raid") or type(instanceID) ~= "number" then
        return nil
    end
    if Data:GetDungeonsForInstance(instanceID, Plain(name)) then
        return nil
    end
    local entry = self.db.discovered[instanceID]
    if not entry then
        entry = { encounters = {} }
        self.db.discovered[instanceID] = entry
    end
    entry.name = Plain(name) or entry.name
    entry.type = instanceType
    entry.lfgDungeonID = lfgDungeonID
    entry.level = math.max(entry.level or 0, UnitLevel("player") or 0)
    entry.bossNpcs = entry.bossNpcs or {}
    return entry, instanceID
end

-- creatureIDs of the bosses in ENCOUNTER_END's encounterUnitStatus.
local function GetEncounterCreatures(unitStatus)
    local ids = {}
    if type(unitStatus) ~= "table" or ns:IsSecret(unitStatus) then
        return ids
    end
    for _, status in ipairs(unitStatus) do
        local id = type(status) == "table" and PlainNumber(status.creatureID)
        if id then
            ids[#ids + 1] = id
        end
    end
    return ids
end

local function FindEncounterByName(entry, name)
    if not name then
        return nil
    end
    local lowered = name:lower()
    for id, encounterName in pairs(entry.encounters) do
        if type(encounterName) == "string" and encounterName:lower() == lowered then
            return id
        end
    end
end

-- Encounter ID for a corpse in a discovered instance: NPC ID, then name, then the encounter just won.
function Journal:ResolveDiscoveredBoss(guid, entry, instanceID, corpseName)
    local npcID = self:GetNpcID(guid)
    local encounterID = npcID and entry.bossNpcs[npcID] or FindEncounterByName(entry, corpseName)
    local recent = recentEncounter
    if recent and encounterID == recent.encounterID then
        recent.used = true
    end
    -- Fallback only for encounters without creature IDs, and never stored as an NPC mapping:
    -- a wrong guess (trash looted first) must not turn that trash type into the boss for good.
    if not encounterID and recent and not recent.used and not recent.hasCreatures
        and recent.instanceID == instanceID and GetTime() - recent.time <= RECENT_ENCOUNTER_SECONDS then
        recent.used = true
        return recent.encounterID
    end
    if encounterID and npcID then
        entry.bossNpcs[npcID] = encounterID
    end
    return encounterID
end

-- Loot recording -------------------------------------------------------------------------------

local function GetNameForGUID(guid)
    for _, unit in ipairs(CORPSE_UNITS) do
        if Plain(UnitGUID(unit)) == guid then
            return Plain((UnitName(unit)))
        end
    end
end

local function GetDeadUnitGUID()
    for _, unit in ipairs(CORPSE_UNITS) do
        if UnitExists(unit) and UnitIsDead(unit) then
            local guid = Plain(UnitGUID(unit))
            if guid then
                return guid
            end
        end
    end
end

-- Source GUIDs of one loot slot (several corpses with area loot).
local function GetSlotSources(slot)
    -- TODO(verify): GetLootSourceInfo – Retail API, not referenced anywhere in blizzard-ui.
    if GetLootSourceInfo then
        local info = { GetLootSourceInfo(slot) }
        local guids = {}
        for i = 1, #info, 2 do
            guids[#guids + 1] = Plain(info[i])
        end
        if #guids > 0 then
            return guids
        end
    end
    local guid = GetDeadUnitGUID()
    return guid and { guid } or nil
end

-- { dungeonKey, bossKey } for a corpse, or nil if it is no known boss.
function Journal:ResolveBoss(guid, context)
    if context.dungeons then
        local dungeon, boss = Data:FindBoss(context.dungeons, self:GetNpcID(guid), GetNameForGUID(guid))
        return dungeon and { dungeon.key, boss.key } or nil
    end
    local encounterID = self:ResolveDiscoveredBoss(guid, context.entry, context.instanceID, GetNameForGUID(guid))
    return encounterID and { "i" .. context.instanceID, "e" .. encounterID } or nil
end

function Journal:CountKill(guid, dungeonKey, bossKey)
    if IsCounted(self, guid) then
        return
    end
    MarkCounted(self, guid)
    local kills = GetBucket(self.db.kills, dungeonKey)
    kills[bossKey] = (kills[bossKey] or 0) + 1
    self:LogKill(dungeonKey, bossKey)
end

-- Returns true if the item was new for this corpse.
function Journal:RecordItem(guid, dungeonKey, bossKey, itemID)
    local key = guid .. ":" .. itemID
    if IsCounted(self, key) then
        return false
    end
    MarkCounted(self, key)
    local items = GetBucket(self.db.loot, dungeonKey, bossKey)
    items[itemID] = (items[itemID] or 0) + 1
    return true
end

local function GetRecordableItem(slot)
    if GetLootSlotType(slot) ~= SLOT_ITEM then
        return nil
    end
    local quality = select(5, GetLootSlotInfo(slot))
    local link = GetLootSlotLink(slot)
    if ns:IsSecret(link) or ns:IsSecret(quality) or not link or (quality or 0) < MIN_QUALITY then
        return nil
    end
    return (C_Item.GetItemInfoInstant(link))
end

function Journal:RecordSlot(slot, context, bossCache)
    local itemID = GetRecordableItem(slot)
    local changed = false
    for _, guid in ipairs(GetSlotSources(slot) or {}) do
        if bossCache[guid] == nil then
            bossCache[guid] = self:ResolveBoss(guid, context) or false
        end
        local match = bossCache[guid]
        if match then
            self:CountKill(guid, match[1], match[2])
            if itemID and self:RecordItem(guid, match[1], match[2], itemID) then
                changed = true
            end
        end
    end
    return changed
end

-- Known dungeons of the current instance, or the discovered entry for unknown ones.
function Journal:GetLootContext()
    local dungeons = self:GetCurrentInstance()
    if dungeons then
        return { dungeons = dungeons }
    end
    local entry, instanceID = self:GetDiscoveredEntry()
    return entry and { entry = entry, instanceID = instanceID } or nil
end

local function OnLootOpened(self)
    if not self.db.recordLoot then
        return
    end
    local context = self:GetLootContext()
    if not context then
        return
    end
    local bossCache, changed = {}, false
    for slot = 1, GetNumLootItems() do
        if self:RecordSlot(slot, context, bossCache) then
            changed = true
        end
    end
    if changed and self.RefreshWindow then
        self:RefreshWindow()
    end
end

local function OnEncounterEnd(self, _, encounterID, encounterName, _, _, success, unitStatus)
    local id = PlainNumber(encounterID)
    if not id then
        return
    end
    local won = PlainNumber(success) == 1
    local name = Plain(encounterName)
    local creatures = GetEncounterCreatures(unitStatus)
    local entry, instanceID = self:GetDiscoveredEntry()
    if entry then
        entry.encounters[id] = name or entry.encounters[id] or "?"
        for _, creatureID in ipairs(creatures) do
            entry.bossNpcs[creatureID] = id
        end
        if won then
            recentEncounter = { instanceID = instanceID, encounterID = id, time = GetTime(), hasCreatures = #creatures > 0 }
            self:LogKill("i" .. instanceID, "e" .. id)
        end
    elseif won then
        local dungeons = self:GetCurrentInstance()
        local dungeon, boss = Data:FindBoss(dungeons, creatures[1], name)
        if dungeon then
            self:LogKill(dungeon.key, boss.key)
        end
    end
    if won and self.RefreshWindow then
        self:RefreshWindow()
    end
end

-- Loot queries for the UI and other extensions --------------------------------------------------

local function SortLoot(a, b)
    if a.count ~= b.count then
        return a.count > b.count
    end
    return a.itemID < b.itemID
end

-- { { itemID, count }, ... } sorted by count, then item ID.
-- Loot table from the hand data (count 0 = not seen yet) merged with the recorded drops.
local function AddBossItems(list, dungeonKey, bossKey)
    local recorded = Journal.db.loot[dungeonKey] and Journal.db.loot[dungeonKey][bossKey] or {}
    local boss = Data:GetBoss(dungeonKey, bossKey)
    for _, itemID in ipairs(boss and boss.loot or {}) do
        if not recorded[itemID] then
            list[#list + 1] = { itemID = itemID, count = 0, bossKey = bossKey, expected = true }
        end
    end
    for itemID, count in pairs(recorded) do
        list[#list + 1] = { itemID = itemID, count = count, bossKey = bossKey }
    end
end

function Journal:GetBossLoot(dungeonKey, bossKey)
    local list = {}
    AddBossItems(list, dungeonKey, bossKey)
    table.sort(list, SortLoot)
    return list
end

-- All loot of one dungeon (table + recorded), each item with the boss it drops from.
function Journal:GetDungeonLoot(dungeonKey)
    local bossKeys = {}
    local dungeon = Data:GetDungeon(dungeonKey)
    for _, boss in ipairs(dungeon and dungeon.bosses or {}) do
        bossKeys[boss.key] = true
    end
    for bossKey in pairs(self.db.loot[dungeonKey] or {}) do
        bossKeys[bossKey] = true
    end
    local list = {}
    for bossKey in pairs(bossKeys) do
        AddBossItems(list, dungeonKey, bossKey)
    end
    table.sort(list, SortLoot)
    return list
end

-- Public: every item ID actually recorded as dungeon loot in Forever (db.loot), each once, with the
-- localized dungeon name if known. Other extensions (GearAdvisor) use this to suggest gear from what
-- Forever really drops – "Client-Dumps schlagen Handdaten", no copied/guessed item data.
function Journal:ForEachRecordedLoot(callback)
    local seen = {}
    for dungeonKey, bosses in pairs(self.db.loot or {}) do
        local dungeon = Data:GetDungeon(dungeonKey)
        local name = dungeon and Data:Localize(dungeon.name) or nil
        for _, items in pairs(bosses) do
            for itemID in pairs(items) do
                if type(itemID) == "number" and not seen[itemID] then
                    seen[itemID] = true
                    callback(itemID, name)
                end
            end
        end
    end
end

-- Dungeon an item drops in: own recorded loot first, else the hand loot tables (Data/Dungeons.lua).
-- Returns the localized dungeon name and the dungeon entry (minLevel/maxLevel), or nil. Used by GearAdvisor.
function Journal:GetItemDungeon(itemID)
    if not itemID then
        return nil
    end
    for dungeonKey, bosses in pairs(self.db and self.db.loot or {}) do
        for _, items in pairs(bosses) do
            if items[itemID] then
                local dungeon = Data:GetDungeon(dungeonKey)
                if dungeon then
                    return Data:Localize(dungeon.name), dungeon
                end
            end
        end
    end
    local dungeon = Data.GetItemDungeon and Data:GetItemDungeon(itemID)
    if dungeon then
        return Data:Localize(dungeon.name), dungeon
    end
    return nil
end

function Journal:GetBossKills(dungeonKey, bossKey)
    local kills = self.db.kills[dungeonKey]
    return kills and kills[bossKey] or 0
end

function Journal:IsBossKilled(dungeonKey, bossKey)
    return self:GetBossKills(dungeonKey, bossKey) > 0 or self:GetKillLog(dungeonKey, bossKey) ~= nil
end

-- TODO(verify): whether C_Item.GetItemCount counts equipped items in Forever.
function Journal:IsItemOwned(itemID)
    return C_Item.GetItemCount and C_Item.GetItemCount(itemID, true) > 0 or false
end

-- Item data arrives asynchronously; the UI is refreshed once per burst of GET_ITEM_INFO_RECEIVED.
local pendingItems = {}
-- Items the server could not load (success = false): not requested again this session, otherwise
-- every refresh would request them and trigger the next refresh.
local failedItems = {}
local refreshQueued = false

-- name, link, quality, icon, equipLoc, subType – name is nil until the item data is loaded.
function Journal:GetItemDisplay(itemID)
    local _, _, _, equipLoc, icon = C_Item.GetItemInfoInstant(itemID)
    local name, link, quality, _, _, _, subType, _, fullEquipLoc, fullIcon = C_Item.GetItemInfo(itemID)
    if not name and not failedItems[itemID] and not pendingItems[itemID] then
        pendingItems[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return name, link, quality, fullIcon or icon, fullEquipLoc or equipLoc, subType
end

local function OnItemInfoReceived(self, _, itemID, success)
    if not pendingItems[itemID] then
        return
    end
    pendingItems[itemID] = nil
    if not success then
        failedItems[itemID] = true
        return
    end
    if refreshQueued or not self.RefreshWindow then
        return
    end
    refreshQueued = true
    C_Timer.After(0.2, function()
        refreshQueued = false
        if self.enabled then
            self:RefreshWindow()
        end
    end)
end

-- Entry hint ------------------------------------------------------------------------------------

local lastInstanceID

local function FormatHint(dungeons, instanceName)
    if #dungeons == 1 then
        local dungeon = dungeons[1]
        return L["Journal_Hint"]:format(Data:Localize(dungeon.name), dungeon.minLevel, dungeon.maxLevel,
            #dungeon.bosses)
    end
    local parts = {}
    for _, dungeon in ipairs(dungeons) do
        parts[#parts + 1] = L["Journal_HintWingPart"]:format(Data:Localize(dungeon.wing or dungeon.name),
            dungeon.minLevel, dungeon.maxLevel, #dungeon.bosses)
    end
    local name = Data:Localize(dungeons[1].instance) or Plain(instanceName) or "?"
    return L["Journal_HintWings"]:format(name, table.concat(parts, ", "))
end

local function OnZoneChanged(self)
    self:GetDiscoveredEntry()
    local dungeons, instanceName, instanceID = self:GetCurrentInstance()
    if not dungeons then
        lastInstanceID = nil
        return
    end
    if instanceID == lastInstanceID then
        return
    end
    lastInstanceID = instanceID
    if self.db.entryHint then
        ns:Print(FormatHint(dungeons, instanceName))
    end
    if self.OnInstanceEntered then
        self:OnInstanceEntered()
    end
    if self.AutoReportGroupQuests then
        ns:SafeCall(self.AutoReportGroupQuests, self, dungeons)
    end
end

-- Slash -----------------------------------------------------------------------------------------

function Journal:PrintDebug()
    local name, instanceType, _, _, _, _, _, instanceID = GetInstanceInfo()
    local dungeons = Data:GetDungeonsForInstance(instanceID, Plain(name))
    local known = {}
    for _, dungeon in ipairs(dungeons or {}) do
        known[#known + 1] = dungeon.key
    end
    local targetName = UnitExists("target") and Plain((UnitName("target"))) or L["Journal_DebugNone"]
    local npcID = self:GetNpcID(UnitGUID("target"))
    ns:Print(L["Journal_Debug"], Plain(name) or "?", tostring(instanceType), tostring(instanceID),
        #known > 0 and table.concat(known, ", ") or L["Journal_DebugNone"], targetName, tostring(npcID))
end

-- SavedVariables of removed features (dungeon maps, map/entrance diagnostics, 2026-11-08).
local OBSOLETE_DB_KEYS = { "instanceMaps", "instanceMapSeen", "entranceCheck" }

function Journal:OnInitialize()
    for _, key in ipairs(OBSOLETE_DB_KEYS) do
        self.db[key] = nil
    end
    local now = time()
    for key, countedAt in pairs(self.db.counted) do
        if type(countedAt) ~= "number" or now - countedAt > COUNTED_KEEP_SECONDS then
            self.db.counted[key] = nil
        end
    end
    ns:RegisterSlashCommand("journal", function(args)
        if not Journal.enabled then
            ns:Print(L["ModuleDisabled"], "Journal")
            return
        end
        args = (args or ""):lower()
        if args == "debug" then
            Journal:PrintDebug()
        elseif args == "entrances" then
            Journal:PrintEntrances()
        else
            Journal:ToggleWindow()
        end
    end, "Journal_SlashHelp")
end

-- Client names of the hand-written loot tables (item IDs from memory): lootCheck["DM/smite/7230"] = name.
-- Several passes: the server answers item requests slowly; names resolved in earlier passes or
-- sessions are kept, so "?" only remains for IDs the client has never named (= likely wrong).
local LOOT_CHECK_DELAYS = { 10, 30, 60, 120, 240 }

local function CheckDataLoot(self, pass)
    pass = pass or 0
    local old = type(self.db.lootCheck) == "table" and self.db.lootCheck or {}
    local check = {}
    local isLast = pass >= #LOOT_CHECK_DELAYS
    for _, dungeon in ipairs(Data.dungeons) do
        for _, boss in ipairs(dungeon.bosses) do
            for _, itemID in ipairs(boss.loot or {}) do
                local key = ("%s/%s/%d"):format(dungeon.key, boss.key, itemID)
                local name = C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
                if not name and not isLast and C_Item.RequestLoadItemDataByID then
                    C_Item.RequestLoadItemDataByID(itemID)
                end
                local previous = old[key] ~= "?" and old[key] ~= "MISSING" and old[key] or nil
                -- "MISSING": the client has no such item (wrong ID or not in Forever); "?": not loaded yet.
                local missing = not name and not previous and C_Item.DoesItemExistByID
                    and not C_Item.DoesItemExistByID(itemID)
                check[key] = name or previous or (missing and "MISSING") or "?"
            end
        end
    end
    self.db.lootCheck = check
    if not isLast then
        C_Timer.After(LOOT_CHECK_DELAYS[pass + 1], function()
            ns:SafeCall(CheckDataLoot, self, pass + 1)
        end)
    end
end

function Journal:OnEnable()
    ns:RegisterEvent("LOOT_READY", self, OnLootOpened)
    ns:RegisterEvent("LOOT_OPENED", self, OnLootOpened)
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", self, OnItemInfoReceived)
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnZoneChanged)
    ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", self, OnZoneChanged)
    ns:RegisterEvent("ENCOUNTER_END", self, OnEncounterEnd)
    lastInstanceID = nil
    -- Enabled after login (e.g. via options): PLAYER_ENTERING_WORLD has already fired.
    if ns.loggedIn then
        OnZoneChanged(self)
    end
    self:EnableEntrances()
    self:UpdateMinimapButton()
    self:EnableBossTooltip()
    self:UpdateMapPins()
    self:EnableQuests()
    self:EnableGroupQuests()
    -- Data check last and isolated: an error there must never cost the button or the pins.
    if ns:IsDevMode() then
        ns:SafeCall(CheckDataLoot, self, 0)
    end
end

function Journal:OnDisable()
    self:DisableEntrances()
    self:HideWindow()
    self:UpdateMinimapButton()
    self:UpdateMapPins()
end

function Journal:OnOptionChanged(key)
    if key == "minimapButton" then
        self:UpdateMinimapButton()
    elseif key == "mapPins" then
        self:UpdateMapPins()
    end
end
