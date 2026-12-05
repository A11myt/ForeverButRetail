local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

local Quests = ns:RegisterModule("Quests", {
    defaults = {
        learnChains = true,
        -- Account-wide, so links learned on one character show up on the others.
        chains = {}, -- [questID] = questID turned in right before at the same NPC
        quests = {}, -- [questID] = { title, zone, startNPC, endNPC, lore }
        window = {}, -- saved window position
    },
    options = {
        { type = "header", label = "Quests_HeaderChains" },
        { key = "learnChains", label = "Quests_OptLearn", tooltip = "Quests_OptLearnTip" },
        { type = "header", label = "Quests_HeaderWindow" },
        { type = "button", label = "Quests_BtnOpen", tooltip = "Quests_BtnOpenTip",
            func = function(m) m:ToggleWindow() end,
            disabled = function(m) return not m.enabled end },
    },
})

local CHAIN_WINDOW = 120 -- seconds between a turn-in and the accept that we still link
local NPC_FRESH = 300 -- seconds an NPC interaction counts as "the current quest giver"
local MAX_CHAIN = 40
local LORE_MAX = 240

Quests.GROUPS = {
    { key = "turnin", label = "Quests_GroupTurnIn", color = { 0.4, 0.8, 1 } },
    { key = "fit", label = "Quests_GroupFit", color = { 0.25, 0.75, 0.25 } },
    { key = "hard", label = "Quests_GroupHard", color = { 1, 0.5, 0.25 } },
    { key = "gray", label = "Quests_GroupGray", color = { 0.5, 0.5, 0.5 } },
}

-- ---------------------------------------------------------------------------
-- Quest log
-- ---------------------------------------------------------------------------

local function IsReadyForTurnIn(questID)
    if C_QuestLog.ReadyForTurnIn and C_QuestLog.ReadyForTurnIn(questID) then
        return true
    end
    return C_QuestLog.IsComplete and C_QuestLog.IsComplete(questID) or false
end

local function GetQuestLevel(info, playerLevel)
    local level = info.difficultyLevel
    if not level or level <= 0 then
        level = info.level
    end
    if (not level or level <= 0) and C_QuestLog.GetQuestDifficultyLevel then
        level = C_QuestLog.GetQuestDifficultyLevel(info.questID)
    end
    if not level or level <= 0 then
        return playerLevel
    end
    return level
end

-- Same thresholds as Blizzard's DifficultyUtil.GetRelativeDifficultyColor:
-- orange/red = hard, green/yellow = fitting, gray = trivial.
local function Classify(level, playerLevel, trivialRange)
    local diff = level - playerLevel
    if diff >= 3 then
        return "hard"
    elseif -diff > trivialRange then
        return "gray"
    end
    return "fit"
end

local function GetLevelColor(level, info)
    if GetQuestDifficultyColor then
        local ok, color = pcall(GetQuestDifficultyColor, level, info.isScaling, info.questID)
        if ok and color then
            return color.r, color.g, color.b
        end
    end
    return 1, 0.82, 0
end

-- Returns the active quests of the log: { questID, title, level, header, group, color, logIndex }.
function Quests:CollectLogQuests()
    local result = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then
        return result
    end
    local playerLevel = UnitLevel("player")
    local trivialRange = UnitQuestTrivialLevelRange and UnitQuestTrivialLevelRange("player") or 5
    local header
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and info.isHeader then
            header = info.title
        elseif info and info.questID and info.questID > 0 and not (info.isHidden or info.isTask or info.isBounty) then
            local level = GetQuestLevel(info, playerLevel)
            local group = IsReadyForTurnIn(info.questID) and "turnin" or Classify(level, playerLevel, trivialRange)
            result[#result + 1] = {
                questID = info.questID,
                title = info.title,
                level = level,
                header = header,
                group = group,
                color = { GetLevelColor(level, info) },
                logIndex = index,
            }
        end
    end
    return result
end

local function SortByLevel(a, b)
    if a.level ~= b.level then
        return a.level < b.level
    end
    return (a.title or "") < (b.title or "")
end

-- Returns Quests.GROUPS entries with .entries filled (empty groups are skipped).
function Quests:GetGroupedQuests()
    local byKey = {}
    for _, entry in ipairs(self:CollectLogQuests()) do
        byKey[entry.group] = byKey[entry.group] or {}
        table.insert(byKey[entry.group], entry)
    end
    local groups = {}
    for _, group in ipairs(self.GROUPS) do
        local entries = byKey[group.key]
        if entries then
            table.sort(entries, SortByLevel)
            groups[#groups + 1] = { key = group.key, label = group.label, color = group.color, entries = entries }
        end
    end
    return groups
end

-- ---------------------------------------------------------------------------
-- Quest text (lore)
-- ---------------------------------------------------------------------------

-- Collapses whitespace and keeps about two sentences.
local function TrimLore(text)
    if type(text) ~= "string" or ns:IsSecret(text) or text == "" then
        return nil
    end
    text = text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if text == "" then
        return nil
    end
    local finish = #text
    local searchFrom = 1
    for sentence = 1, 2 do
        local pos = text:find("[%.!%?] ", searchFrom)
        if not pos then
            break
        end
        searchFrom = pos + 1
        if sentence == 2 then
            finish = pos
        end
    end
    local lore = text:sub(1, finish)
    if #lore > LORE_MAX then
        -- Cut on a byte boundary, then drop a partial UTF-8 character.
        lore = lore:sub(1, LORE_MAX - 3):gsub("[\192-\255][\128-\191]*$", "") .. "..."
    end
    return lore
end

local function GetRecord(questID, create)
    local record = Quests.db.quests[questID]
    if not record and create then
        record = {}
        Quests.db.quests[questID] = record
    end
    return record
end

-- Reads description/objectives of a quest in the log (nil if not in the log).
local function ReadLogLore(questID)
    if InCombatLockdown() or not GetQuestLogQuestText then
        return nil
    end
    local logIndex = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)
    if not logIndex then
        return nil
    end
    -- Blizzard calls it with a log index (Blizzard_UIPanels_Game/Mainline/QuestMapFrame.lua:40).
    local description, objectives = GetQuestLogQuestText(logIndex)
    return TrimLore(description) or TrimLore(objectives)
end

-- Remembers title and lore while the quest is still in the log, so finished steps keep them.
function Quests:CacheQuestText(questID)
    if not self.db.learnChains then
        return
    end
    local lore = ReadLogLore(questID)
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    if not lore and not title then
        return
    end
    local record = GetRecord(questID, true)
    record.title = title or record.title
    record.lore = lore or record.lore
end

-- Fills missing texts for every quest in the log (cheap: only quests without lore yet).
function Quests:CacheLogTexts()
    if not self.db.learnChains or InCombatLockdown() then
        return
    end
    for _, entry in ipairs(self:CollectLogQuests()) do
        local record = self.db.quests[entry.questID]
        if not (record and record.lore) then
            self:CacheQuestText(entry.questID)
        end
    end
end

function Quests:GetLore(questID)
    local lore = ReadLogLore(questID)
    if lore then
        return lore
    end
    local record = self.db.quests[questID]
    return record and record.lore
end

local requestedTitles = {}

function Quests:GetQuestTitle(questID)
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    if title and title ~= "" then
        return title
    end
    local record = self.db.quests[questID]
    if record and record.title then
        return record.title
    end
    -- Answer arrives as QUEST_DATA_LOAD_RESULT, which refreshes the window. Once per session,
    -- so a failed load cannot cause a request/refresh loop.
    if C_QuestLog.RequestLoadQuestByID and not requestedTitles[questID] then
        requestedTitles[questID] = true
        C_QuestLog.RequestLoadQuestByID(questID)
    end
    return L["Quests_UnknownQuest"]:format(questID)
end

-- ---------------------------------------------------------------------------
-- Quest chains
-- ---------------------------------------------------------------------------

local function GetStepState(questID)
    if C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(questID) then
        return "current"
    elseif C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(questID) then
        return "done"
    end
    return "open"
end

local function GetPlayerMapID()
    return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
end

-- Returns questLineInfo or nil. Wrapped in pcall: unknown how Forever answers for Classic quests.
local function GetQuestLineInfo(questID, mapID)
    if not (C_QuestLine and C_QuestLine.GetQuestLineInfo) then
        return nil
    end
    local ok, info = pcall(C_QuestLine.GetQuestLineInfo, questID, mapID)
    if ok and type(info) == "table" and info.questLineID then
        return info
    end
end

local function GetQuestLineQuests(questLineID)
    if not (C_QuestLine and C_QuestLine.GetQuestLineQuests) then
        return nil
    end
    local ok, questIDs = pcall(C_QuestLine.GetQuestLineQuests, questLineID)
    if ok and type(questIDs) == "table" and #questIDs > 0 then
        return questIDs
    end
end

local function GetBlizzardChain(questID)
    local info = GetQuestLineInfo(questID, GetPlayerMapID())
    local questIDs = info and GetQuestLineQuests(info.questLineID)
    if questIDs then
        return questIDs, info.questLineName
    end
end

-- Lowest questID wins when several quests were learned as successors of the same quest.
local function BuildSuccessorMap(chains)
    local successors = {}
    for questID, previous in pairs(chains) do
        if not successors[previous] or questID < successors[previous] then
            successors[previous] = questID
        end
    end
    return successors
end

local function GetLearnedChain(questID)
    local chains = Quests.db.chains
    local questIDs = { questID }
    local seen = { [questID] = true }
    local current = questID
    while chains[current] and #questIDs < MAX_CHAIN and not seen[chains[current]] do
        current = chains[current]
        seen[current] = true
        table.insert(questIDs, 1, current)
    end
    local successors = BuildSuccessorMap(chains)
    current = questID
    while successors[current] and #questIDs < MAX_CHAIN and not seen[successors[current]] do
        current = successors[current]
        seen[current] = true
        questIDs[#questIDs + 1] = current
    end
    if #questIDs > 1 then
        return questIDs
    end
end

-- Returns { source = "blizzard"|"learned"|"none", lineName, steps = { { questID, title, state, learned, lore, selected } } }.
function Quests:GetChain(questID)
    local questIDs, lineName = GetBlizzardChain(questID)
    local source = "blizzard"
    if not questIDs then
        questIDs = GetLearnedChain(questID)
        source = questIDs and "learned" or "none"
    end
    questIDs = questIDs or { questID }
    local steps = {}
    for _, stepID in ipairs(questIDs) do
        steps[#steps + 1] = {
            questID = stepID,
            title = self:GetQuestTitle(stepID),
            state = GetStepState(stepID),
            learned = source == "learned" and stepID ~= questID,
            lore = self:GetLore(stepID),
            selected = stepID == questID,
        }
    end
    return { source = source, lineName = lineName, steps = steps }
end

-- ---------------------------------------------------------------------------
-- Learning (QUEST_TURNED_IN -> QUEST_ACCEPTED at the same NPC)
-- ---------------------------------------------------------------------------

local lastNPC -- { key, time }
local lastTurnIn -- { questID, npcKey, time }

-- GUID "Creature-0-<server>-<instance>-<zone>-<npcID>-<spawn>" -> "Creature:<npcID>".
local function GetNPCKey(unit)
    local guid = UnitGUID(unit)
    if not guid or ns:IsSecret(guid) then
        return nil
    end
    local unitType, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
    if unitType then
        return unitType .. ":" .. id
    end
end

local function GetCurrentNPC()
    local key = GetNPCKey("npc")
    if key then
        return key
    end
    if lastNPC and GetTime() - lastNPC.time <= NPC_FRESH then
        return lastNPC.key
    end
end

function Quests:OnQuestGiverShown()
    local key = GetNPCKey("npc")
    if key then
        lastNPC = { key = key, time = GetTime() }
    end
end

function Quests:OnQuestTurnedIn(_, questID)
    if not (self.db.learnChains and questID) then
        self:RequestRefresh()
        return
    end
    local npcKey = GetCurrentNPC()
    local record = GetRecord(questID, true)
    record.title = record.title or (C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID))
    record.endNPC = npcKey or record.endNPC
    lastTurnIn = { questID = questID, npcKey = npcKey, time = GetTime() }
    self:RequestRefresh()
end

local function ShouldLink(questID, npcKey)
    return lastTurnIn ~= nil and npcKey ~= nil
        and lastTurnIn.npcKey == npcKey
        and lastTurnIn.questID ~= questID
        and GetTime() - lastTurnIn.time <= CHAIN_WINDOW
end

function Quests:OnQuestAccepted(_, questID)
    if not (self.db.learnChains and questID) then
        self:RequestRefresh()
        return
    end
    local npcKey = GetCurrentNPC()
    local record = GetRecord(questID, true)
    record.startNPC = npcKey or record.startNPC
    record.zone = GetRealZoneText and GetRealZoneText() or record.zone
    if ShouldLink(questID, npcKey) and not self.db.chains[questID] then
        self.db.chains[questID] = lastTurnIn.questID
        -- Only the first accept after a turn-in is linked, to avoid false links at quest hubs.
        lastTurnIn = nil
    end
    -- The log entry (and its text) may not be ready in the same frame.
    C_Timer.After(1, function()
        if Quests.enabled then
            Quests:CacheQuestText(questID)
        end
    end)
    self:RequestRefresh()
end

-- ---------------------------------------------------------------------------
-- Debug: does Forever fill C_QuestLine?
-- ---------------------------------------------------------------------------

local function CountKeys(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

local function DescribeQuestLine(questID, mapID)
    local info = GetQuestLineInfo(questID, mapID)
    if not info then
        return false, L["Quests_DebugNone"]
    end
    local questIDs = GetQuestLineQuests(info.questLineID) or {}
    return true, L["Quests_DebugQuestLine"]:format(info.questLineID, tostring(info.questLineName), #questIDs)
end

local function CountAvailableQuestLines(mapID)
    if not (mapID and C_QuestLine.GetAvailableQuestLines) then
        return "?"
    end
    local ok, lines = pcall(C_QuestLine.GetAvailableQuestLines, mapID)
    return ok and type(lines) == "table" and tostring(#lines) or "?"
end

function Quests:RunDebug()
    if not (C_QuestLine and C_QuestLine.GetQuestLineInfo) then
        ns:Print(L["Quests_DebugNoAPI"])
        return
    end
    local mapID = GetPlayerMapID()
    -- Map quest lines are loaded asynchronously; a second "debug" run shows the result.
    if mapID and C_QuestLine.RequestQuestLinesForMap then
        pcall(C_QuestLine.RequestQuestLinesForMap, mapID)
    end
    ns:Print(L["Quests_DebugHeader"], tostring(mapID))
    local withData, total = 0, 0
    for _, entry in ipairs(self:CollectLogQuests()) do
        total = total + 1
        local hasData, text = DescribeQuestLine(entry.questID, mapID)
        if hasData then
            withData = withData + 1
        end
        print(L["Quests_DebugLine"]:format(entry.title or "?", entry.questID, text))
    end
    ns:Print(L["Quests_DebugSummary"], withData, total, CountAvailableQuestLines(mapID))
    ns:Print(L["Quests_DebugLearned"], CountKeys(self.db.chains), CountKeys(self.db.quests))
end

-- ---------------------------------------------------------------------------
-- Module lifecycle
-- ---------------------------------------------------------------------------

local refreshPending = false

-- Coalesces bursts of QUEST_LOG_UPDATE into one redraw.
function Quests:RequestRefresh()
    if refreshPending or not (self.IsWindowShown and self:IsWindowShown()) then
        return
    end
    refreshPending = true
    C_Timer.After(0.2, function()
        refreshPending = false
        if Quests.enabled and Quests:IsWindowShown() then
            Quests:RefreshWindow()
        end
    end)
end

local NPC_EVENTS = { "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_GREETING", "GOSSIP_SHOW" }
local REFRESH_EVENTS = { "QUEST_LOG_UPDATE", "QUEST_REMOVED", "QUEST_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "ZONE_CHANGED_NEW_AREA" }

function Quests:OnEnable()
    for _, event in ipairs(NPC_EVENTS) do
        ns:RegisterEvent(event, self, self.OnQuestGiverShown)
    end
    for _, event in ipairs(REFRESH_EVENTS) do
        ns:RegisterEvent(event, self, self.RequestRefresh)
    end
    ns:RegisterEvent("QUEST_TURNED_IN", self, self.OnQuestTurnedIn)
    ns:RegisterEvent("QUEST_ACCEPTED", self, self.OnQuestAccepted)
    -- The quest log is filled shortly after login.
    C_Timer.After(5, function()
        if Quests.enabled then
            Quests:CacheLogTexts()
        end
    end)
end

function Quests:OnDisable()
    self:HideUI()
end

function Quests:OnOptionChanged()
    self:RequestRefresh()
end

ns:RegisterSlashCommand("quests", function(args)
    args = (args or ""):lower()
    if not Quests.enabled then
        ns:Print(L["ModuleDisabled"], "Quests")
    elseif args == "debug" then
        Quests:RunDebug()
    elseif args == "" then
        Quests:ToggleWindow()
    else
        ns:Print(L["Quests_SlashHelp"])
    end
end, "Quests_SlashHelp")
