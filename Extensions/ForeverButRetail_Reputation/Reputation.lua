local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Retail-like reputation bar: Forever already has Retail's status tracking bar, but it only shows a
-- faction the player picked by hand. On every reputation change (FACTION_STANDING_CHANGED) the bar
-- switches to that faction via C_Reputation.SetWatchedFactionByID – the same as ticking
-- "Show as experience bar" in the reputation panel.

local L = ns.L

local Reputation = ns:RegisterModule("Reputation", {
    defaults = {
        autoWatch = true,
        skipMax = true,
        chat = false,
    },
    options = {
        { type = "header", label = "Reputation_HeaderBar" },
        { key = "autoWatch", label = "Reputation_OptAutoWatch", tooltip = "Reputation_OptAutoWatchTip" },
        { key = "skipMax", label = "Reputation_OptSkipMax", tooltip = "Reputation_OptSkipMaxTip", parent = "autoWatch" },
        { key = "chat", label = "Reputation_OptChat", tooltip = "Reputation_OptChatTip", parent = "autoWatch" },
    },
})

-- Standing 8 = exalted (reaction is a luaIndex: 1 hated … 8 exalted).
local MAX_REACTION = 8

local function GetWatchedID()
    local watched = C_Reputation.GetWatchedFactionData and C_Reputation.GetWatchedFactionData()
    return watched and watched.factionID
end

local function IsMaxed(data)
    if C_Reputation.IsMajorFaction and C_Reputation.IsMajorFaction(data.factionID) then
        return false
    end
    -- An exalted/capped faction can report nextReactionThreshold as nil; treat that as maxed.
    return data.reaction >= MAX_REACTION and (data.currentStanding or 0) >= (data.nextReactionThreshold or 0)
end

-- TODO(verify): FACTION_STANDING_CHANGED fires for every gain in Forever (documented payload:
-- factionID, updatedStanding).
-- Last known standing per faction, so a LOSS (e.g. killing Bloodsail pirates) does not switch the bar.
-- Primed from the reputation list on enable; unknown factions count as a gain on their first change.
local lastStanding = {}

local function PrimeStandings()
    if not (C_Reputation.GetNumFactions and C_Reputation.GetFactionDataByIndex) then
        return
    end
    for i = 1, C_Reputation.GetNumFactions() or 0 do
        local data = C_Reputation.GetFactionDataByIndex(i)
        if data and data.factionID and data.currentStanding then
            lastStanding[data.factionID] = data.currentStanding
        end
    end
end

local function OnStandingChanged(_, _, factionID)
    local db = Reputation.db
    if not (db.autoWatch and type(factionID) == "number" and factionID > 0) then
        return
    end
    local data = C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(factionID)
    local before = lastStanding[factionID]
    if data and data.currentStanding then
        lastStanding[factionID] = data.currentStanding
        if before and data.currentStanding < before then
            return -- reputation lost: keep the current bar
        end
    end
    if factionID == GetWatchedID() then
        return
    end
    -- Headers (e.g. "Alliance") and hidden factions have no bar of their own.
    if not data or data.name == "" or (data.isHeader and not data.isHeaderWithRep) then
        return
    end
    if db.skipMax and IsMaxed(data) then
        return
    end
    C_Reputation.SetWatchedFactionByID(factionID)
    if db.chat then
        local standing = _G["FACTION_STANDING_LABEL" .. data.reaction] or tostring(data.reaction)
        ns:Print(L["Reputation_Switched"], data.name, standing)
    end
end

function Reputation:OnEnable()
    if not (C_Reputation and C_Reputation.SetWatchedFactionByID) then
        return
    end
    ns:SafeCall(PrimeStandings)
    ns:RegisterEvent("FACTION_STANDING_CHANGED", self, OnStandingChanged)
end
