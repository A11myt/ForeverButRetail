local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Dungeon quests (Data/Quests.lua): localized titles and progress come from the client, the hand
-- data only says which quests belong to a dungeon.

local L = ns.L
local Journal = ns:GetModule("Journal")
local Data = ns.JournalData

local MAX_DEPTH = 3
local REFRESH_DELAY = 0.3
-- Quests the server could not load (wrong ID or not in Forever): not requested again.
local requested, failed = {}, {}
local refreshPending = false

local function QuestLog()
    return C_QuestLog
end

local function ScheduleRefresh()
    if refreshPending then
        return
    end
    refreshPending = true
    C_Timer.After(REFRESH_DELAY, function()
        refreshPending = false
        Journal:RefreshWindow()
    end)
end

-- Client title (localized) or the English title from the data until the server has answered.
function Journal:GetQuestTitle(quest)
    if not quest.id then
        return quest.title
    end
    local log = QuestLog()
    local title = log and log.GetTitleForQuestID and log.GetTitleForQuestID(quest.id)
    if type(title) == "string" and title ~= "" and not ns:IsSecret(title) then
        return title
    end
    if not requested[quest.id] and log and log.RequestLoadQuestByID then
        requested[quest.id] = true
        log.RequestLoadQuestByID(quest.id)
    end
    return quest.title
end

-- "done", "active" or nil.
function Journal:GetQuestState(questID)
    local log = QuestLog()
    if not (log and questID) then
        return nil
    end
    if log.IsQuestFlaggedCompleted and log.IsQuestFlaggedCompleted(questID) then
        return "done"
    end
    if log.IsOnQuest and log.IsOnQuest(questID) then
        return "active"
    end
    return nil
end

local function IsForPlayer(quest, faction)
    return not quest.faction or quest.faction == faction
end

-- Rows for the Quests tab: { header = text } or { quest = quest, depth = n }. Access quests (keys,
-- attunements) first; a quest whose "after" is listed above sits indented below it.
function Journal:GetQuestRows(dungeonKey)
    local faction = UnitFactionGroup("player")
    local sections = { { header = L["Journal_QuestsAccess"], rows = {} }, { header = L["Journal_QuestsDungeon"], rows = {} } }
    local depthOf = {}
    for _, quest in ipairs(Data:GetQuests(dungeonKey)) do
        -- Quests the server does not know (wrong ID or not in Forever) are left out.
        if IsForPlayer(quest, faction) and not failed[quest.id or false] then
            local parent = quest.after and depthOf[quest.after]
            local depth = parent and math.min(parent + 1, MAX_DEPTH) or 0
            -- Quests without an ID yet (new Forever dungeons) chain by title.
            depthOf[quest.id or quest.title] = depth
            local section = quest.access and sections[1] or sections[2]
            table.insert(section.rows, { quest = quest, depth = depth })
        end
    end
    local rows = {}
    for _, section in ipairs(sections) do
        if #section.rows > 0 then
            rows[#rows + 1] = { header = section.header }
            for _, row in ipairs(section.rows) do
                rows[#rows + 1] = row
            end
        end
    end
    return rows
end

-- done, total for the player's faction.
function Journal:CountQuests(dungeonKey)
    local faction = UnitFactionGroup("player")
    local done, total = 0, 0
    for _, quest in ipairs(Data:GetQuests(dungeonKey)) do
        -- Without an ID the client cannot say whether it is done: not counted.
        if IsForPlayer(quest, faction) and quest.id and not failed[quest.id] then
            total = total + 1
            if self:GetQuestState(quest.id) == "done" then
                done = done + 1
            end
        end
    end
    return done, total
end

-- Developer mode: the client title for every quest ID, so wrong IDs in Data/Quests.lua show up.
-- questCheck[questID] = title | "MISSING" (server has no such quest) | "?" (no answer yet).
local function RecordCheck(questID, success)
    local check = Journal.db.questCheck
    if type(check) ~= "table" or check[questID] == nil then
        return
    end
    if not success then
        check[questID] = "MISSING"
        return
    end
    local title = C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    check[questID] = type(title) == "string" and not ns:IsSecret(title) and title or "?"
end

-- Other add-ons (Questie & co.) load many quests: only our own requests matter.
local function OnQuestDataLoaded(_, _, questID, success)
    if not requested[questID] then
        return
    end
    if not success then
        failed[questID] = true
    end
    RecordCheck(questID, success)
    ScheduleRefresh()
end

local function StartQuestCheck()
    local log = QuestLog()
    if not (log and log.RequestLoadQuestByID) then
        return
    end
    local check = {}
    for _, questID in ipairs(Data:GetAllQuestIDs()) do
        local title = log.GetTitleForQuestID and log.GetTitleForQuestID(questID)
        check[questID] = type(title) == "string" and title ~= "" and not ns:IsSecret(title) and title or "?"
    end
    Journal.db.questCheck = check
    for questID, value in pairs(check) do
        if value == "?" then
            requested[questID] = true
            log.RequestLoadQuestByID(questID)
        end
    end
end

function Journal:IsQuestMissing(questID)
    return failed[questID] == true
end

function Journal:EnableQuests()
    ns:RegisterEvent("QUEST_DATA_LOAD_RESULT", self, OnQuestDataLoaded)
    ns:RegisterEvent("QUEST_TURNED_IN", self, ScheduleRefresh)
    ns:RegisterEvent("QUEST_ACCEPTED", self, ScheduleRefresh)
    ns:RegisterEvent("QUEST_REMOVED", self, ScheduleRefresh)
    if ns:IsDevMode() then
        ns:SafeCall(StartQuestCheck)
    end
end

-- Tooltip: the client's quest tooltip (objectives, rewards) when it knows the quest.
function Journal:ShowQuestTooltip(owner, quest)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    -- TODO(verify): "quest:<id>" hyperlinks in Forever's GameTooltip.
    local ok = quest.id and pcall(GameTooltip.SetHyperlink, GameTooltip, ("quest:%d"):format(quest.id))
    if not ok or GameTooltip:NumLines() == 0 then
        GameTooltip:SetText(self:GetQuestTitle(quest), 1, 0.82, 0)
    end
    if quest.giver then
        GameTooltip:AddLine(L["Journal_QuestGiverTip"]:format(quest.giver), 1, 1, 1, true)
    end
    if quest.pre then
        GameTooltip:AddLine(L["Journal_QuestPreTip"], 0.8, 0.8, 0.8, true)
    end
    if quest.id then
        GameTooltip:AddLine(L["Journal_QuestIdTip"]:format(quest.id), 0.5, 0.5, 0.5)
    else
        GameTooltip:AddLine(L["Journal_QuestNoIdTip"], 0.5, 0.5, 0.5, true)
    end
    GameTooltip:Show()
end
