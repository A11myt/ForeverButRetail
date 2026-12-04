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
    return data.reaction >= MAX_REACTION and data.currentStanding >= data.nextReactionThreshold
end

-- TODO(verify): FACTION_STANDING_CHANGED fires for every gain in Forever (documented payload:
-- factionID, updatedStanding).
local function OnStandingChanged(_, _, factionID)
    local db = Reputation.db
    if not (db.autoWatch and type(factionID) == "number" and factionID > 0) then
        return
    end
    if factionID == GetWatchedID() then
        return
    end
    local data = C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(factionID)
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
    ns:RegisterEvent("FACTION_STANDING_CHANGED", self, OnStandingChanged)
end
