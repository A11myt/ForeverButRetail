local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Group quest check: for a dungeon's quests (Data/Quests.lua), who in the party is on which quest.
-- C_QuestLog.IsUnitOnQuest(unit, questID) is the call Blizzard's own quest map uses for its party
-- count (Blizzard_FrameXMLUtil/Mainline/QuestUtils.lua). Printed to chat when entering a dungeon in a
-- party, and on demand with /fbr groupquests [dungeon name]. Read-only, nothing is shared or accepted.

local L = ns.L
local Journal = ns:GetModule("Journal")
local Data = ns.JournalData

local HAVE_COLOR, MISSING_COLOR, DONE_COLOR = "|cff40ff40", "|cffff8040", "|cff808080"

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function PartyUnits()
    local units = {}
    if IsInRaid and IsInRaid() then
        return units -- raids: quests are not the point, and 40 names do not fit a chat line
    end
    for i = 1, (GetNumSubgroupMembers and GetNumSubgroupMembers() or 0) do
        local unit = "party" .. i
        local name = Plain((UnitName(unit)))
        if name then
            units[#units + 1] = { unit = unit, name = name }
        end
    end
    return units
end

local function IsUnitOnQuest(unit, questID)
    if not (C_QuestLog and C_QuestLog.IsUnitOnQuest) then
        return nil
    end
    local ok, result = pcall(C_QuestLog.IsUnitOnQuest, unit, questID)
    if not ok or Plain(result) == nil then
        return nil -- unknown: neither "has it" nor "lacks it"
    end
    return result == true
end

-- Rows { title, mine = "active"|"done"|nil, have = {names}, lack = {names} } for quests someone has.
function Journal:GetGroupQuestRows(dungeonKey, units)
    local faction = UnitFactionGroup("player")
    local rows = {}
    for _, quest in ipairs(Data:GetQuests(dungeonKey)) do
        local usable = quest.id and not quest.pre and (not quest.faction or quest.faction == faction)
            and not self:IsQuestMissing(quest.id)
        if usable then
            local row = { title = self:GetQuestTitle(quest), mine = self:GetQuestState(quest.id), have = {}, lack = {} }
            for _, member in ipairs(units) do
                local onQuest = IsUnitOnQuest(member.unit, quest.id)
                if onQuest then
                    row.have[#row.have + 1] = member.name
                elseif onQuest == false then
                    row.lack[#row.lack + 1] = member.name
                end
            end
            if row.mine == "active" or #row.have > 0 then
                rows[#rows + 1] = row
            end
        end
    end
    return rows
end

local function FormatRow(row)
    local parts = {}
    if row.mine == "active" then
        parts[#parts + 1] = HAVE_COLOR .. L["Journal_GroupQuestsYou"] .. "|r"
    end
    for _, name in ipairs(row.have) do
        parts[#parts + 1] = HAVE_COLOR .. name .. "|r"
    end
    local line = ("  %s: %s"):format(row.title or "?", table.concat(parts, ", "))
    local lack = {}
    if row.mine == nil then
        lack[#lack + 1] = L["Journal_GroupQuestsYou"]
    elseif row.mine == "done" then
        line = line .. " " .. DONE_COLOR .. L["Journal_GroupQuestsYouDone"] .. "|r"
    end
    for _, name in ipairs(row.lack) do
        lack[#lack + 1] = name
    end
    if #lack > 0 then
        line = line .. " · " .. MISSING_COLOR .. L["Journal_GroupQuestsLack"]:format(table.concat(lack, ", ")) .. "|r"
    end
    return line
end

-- Prints the report; quiet = only when there is something to say (automatic call on entering).
function Journal:ReportGroupQuests(entry, quiet)
    local units = PartyUnits()
    if quiet and #units == 0 then
        return
    end
    local rows = self:GetGroupQuestRows(entry.key, units)
    if #rows == 0 then
        if not quiet then
            ns:Print(L["Journal_GroupQuestsNone"]:format(entry.name or "?"))
        end
        return
    end
    ns:Print(L["Journal_GroupQuestsHeader"]:format(entry.name or "?"))
    for _, row in ipairs(rows) do
        ns:Print(FormatRow(row))
    end
end

-- Called from OnZoneChanged when a new dungeon run starts.
function Journal:AutoReportGroupQuests(dungeons)
    if not (self.db.groupQuests and dungeons and dungeons[1]) then
        return
    end
    local entry = self:GetEntry(dungeons[1].key)
    if entry then
        self:ReportGroupQuests(entry, true)
    end
end

local function FindEntry(text)
    local wanted = text:lower()
    for _, entry in ipairs(Journal:GetEntries()) do
        if type(entry.name) == "string" and entry.name:lower():find(wanted, 1, true) then
            return entry
        end
    end
    return nil
end

local function OnSlash(args)
    args = (args or ""):match("^%s*(.-)%s*$")
    local entry
    if args ~= "" then
        entry = FindEntry(args)
    else
        entry = Journal:GetCurrentEntry()
    end
    if not entry then
        ns:Print(args ~= "" and L["Journal_GroupQuestsUnknown"]:format(args) or L["Journal_GroupQuestsUsage"])
        return
    end
    Journal:ReportGroupQuests(entry, false)
end

function Journal:EnableGroupQuests()
    ns:RegisterSlashCommand("groupquests", OnSlash)
end
