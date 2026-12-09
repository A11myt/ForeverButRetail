local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- AutoQuest: Retail-style quest flow for Forever. Accepts quests, optionally turns in finished ones and
-- skips a single gossip option. Uses the modern C_GossipInfo API (loads for camelot) plus the global
-- quest functions (AcceptQuest/CompleteQuest/GetQuestReward); no Blizzard function is overwritten – we
-- only react to the quest/gossip events and call the same functions the Blizzard buttons do.
-- Default is cautious (user choice 2026-11-22): accept on, turn-in and gossip off until opted in.
-- Holding Shift pauses everything so NPCs can be used normally.


local AutoQuest = ns:RegisterModule("AutoQuest", {
    defaults = {
        accept = true,
        turnIn = false,
        gossip = false,
        skipTrivial = false,
        pauseModifier = true,
    },
    options = {
        { type = "header", label = "AutoQuest_HeaderGeneral" },
        { key = "accept", label = "AutoQuest_OptAccept", tooltip = "AutoQuest_OptAcceptTip" },
        { key = "turnIn", label = "AutoQuest_OptTurnIn", tooltip = "AutoQuest_OptTurnInTip" },
        { key = "gossip", label = "AutoQuest_OptGossip", tooltip = "AutoQuest_OptGossipTip" },
        { key = "skipTrivial", label = "AutoQuest_OptSkipTrivial", tooltip = "AutoQuest_OptSkipTrivialTip" },
        { key = "pauseModifier", label = "AutoQuest_OptPause", tooltip = "AutoQuest_OptPauseTip" },
    },
})

-- While the user holds Shift (and the option is on), automate nothing.
local function Paused()
    return AutoQuest.db.pauseModifier and IsShiftKeyDown and IsShiftKeyDown()
end

-- Last auto-selected gossip option (guid:orderIndex); stops a cyclic one-option menu from looping.
local lastGossipKey

-- Gossip window (modern NPCs): one action per GOSSIP_SHOW; selecting a quest re-opens gossip and the
-- event fires again for the next one. Order: hand in a finished quest, then accept, then a lone option.
local function OnGossipShow()
    if Paused() or not C_GossipInfo then
        return
    end
    local db = AutoQuest.db
    if db.turnIn and C_GossipInfo.GetActiveQuests and C_GossipInfo.SelectActiveQuest then
        for _, quest in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
            if quest.isComplete and quest.questID then
                C_GossipInfo.SelectActiveQuest(quest.questID)
                return
            end
        end
    end
    if db.accept and C_GossipInfo.GetAvailableQuests and C_GossipInfo.SelectAvailableQuest then
        for _, quest in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
            if quest.questID and not quest.isIgnored and not (db.skipTrivial and quest.isTrivial) then
                C_GossipInfo.SelectAvailableQuest(quest.questID)
                return
            end
        end
    end
    if db.gossip and C_GossipInfo.GetOptions and C_GossipInfo.SelectOptionByIndex then
        local numAvailable = C_GossipInfo.GetNumAvailableQuests and C_GossipInfo.GetNumAvailableQuests() or 0
        local numActive = C_GossipInfo.GetNumActiveQuests and C_GossipInfo.GetNumActiveQuests() or 0
        -- Only on a pure "one line, no quests" NPC, so quest hubs and vendors are never skipped. Blizzard
        -- already auto-selects options flagged selectOptionWhenOnlyOption (GossipFrameShared HandleShow),
        -- so only the unflagged lone option is ours; ForceGossip NPCs must always show their text.
        local forced = C_GossipInfo.ForceGossip and C_GossipInfo.ForceGossip()
        if numAvailable == 0 and numActive == 0 and not forced then
            local options = C_GossipInfo.GetOptions()
            local only = options and #options == 1 and options[1]
            if only and not only.selectOptionWhenOnlyOption and only.orderIndex then
                -- Never auto-select the same option on the same NPC twice (guards a cyclic menu).
                local key = (UnitGUID and UnitGUID("npc") or "") .. ":" .. only.orderIndex
                if key ~= lastGossipKey then
                    lastGossipKey = key
                    C_GossipInfo.SelectOptionByIndex(only.orderIndex)
                end
            end
        end
    end
end

-- Quest offer dialog (single quest giver).
local function OnQuestDetail()
    if Paused() then
        return
    end
    if not AutoQuest.db.accept then
        return
    end
    -- PvP-flagging quests need Blizzard's confirmation (CONFIRM_ACCEPT_PVP_QUEST): leave them to the player.
    if QuestFlagsPVP and QuestFlagsPVP() then
        return
    end
    -- Auto-accept quests (QuestGetAutoAccept) are already taken; Blizzard's button only acknowledges them
    -- (QuestDetailAcceptButton_OnClick in Mainline/QuestFrame.lua) – AcceptQuest would be wrong there.
    if QuestGetAutoAccept and QuestGetAutoAccept() then
        if AcknowledgeAutoAcceptQuest then
            AcknowledgeAutoAcceptQuest()
        end
    elseif AcceptQuest then
        AcceptQuest()
    end
end

-- "You are not finished / click to complete" dialog.
local function OnQuestProgress()
    if Paused() then
        return
    end
    if AutoQuest.db.turnIn and CompleteQuest and (not IsQuestCompletable or IsQuestCompletable()) then
        CompleteQuest()
    end
end

-- Reward dialog: auto-complete only when there is no reward choice (0 or 1), so a "choose one" quest is
-- always left to the player.
local function OnQuestComplete()
    if Paused() then
        return
    end
    if not (AutoQuest.db.turnIn and GetQuestReward) then
        return
    end
    local choices = GetNumQuestChoices and GetNumQuestChoices() or 0
    if choices <= 1 then
        GetQuestReward(choices)
    end
end

-- Multi-quest greeting frame (older NPCs) uses the index-based globals, guarded in case Forever lacks them.
local function OnQuestGreeting()
    if Paused() then
        return
    end
    local db = AutoQuest.db
    if db.turnIn and GetNumActiveQuests and SelectActiveQuest and GetActiveQuestID
        and C_QuestLog and C_QuestLog.ReadyForTurnIn then
        for i = 1, GetNumActiveQuests() do
            local questID = GetActiveQuestID(i)
            if questID and C_QuestLog.ReadyForTurnIn(questID) then
                SelectActiveQuest(i)
                return
            end
        end
    end
    if db.accept and GetNumAvailableQuests and SelectAvailableQuest then
        for i = 1, GetNumAvailableQuests() do
            -- First return of GetAvailableQuestInfo is isTrivial (Mainline QuestFrame.lua).
            local isTrivial = GetAvailableQuestInfo and GetAvailableQuestInfo(i)
            if not (db.skipTrivial and isTrivial) then
                SelectAvailableQuest(i)
                return
            end
        end
    end
end

-- Clear the loop guard when the conversation ends, so the same option is available again next time.
local function OnGossipClosed()
    lastGossipKey = nil
end

function AutoQuest:OnEnable()
    ns:RegisterEvent("GOSSIP_SHOW", self, OnGossipShow)
    ns:RegisterEvent("GOSSIP_CLOSED", self, OnGossipClosed)
    ns:RegisterEvent("QUEST_GREETING", self, OnQuestGreeting)
    ns:RegisterEvent("QUEST_DETAIL", self, OnQuestDetail)
    ns:RegisterEvent("QUEST_PROGRESS", self, OnQuestProgress)
    ns:RegisterEvent("QUEST_COMPLETE", self, OnQuestComplete)
end

-- Reacts only to events (Core unregisters them on disable), so there is nothing to undo.
function AutoQuest:OnDisable()
end
