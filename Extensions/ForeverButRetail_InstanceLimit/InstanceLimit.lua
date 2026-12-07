local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Instance limit: remembers when you entered a new dungeon/raid run (account-wide, the server limit is
-- per account) and warns before the hourly limit. A "new run" = entering an instance other than the
-- last one, or the same one after a reset (system message INSTANCE_RESET_SUCCESS). The server's unique
-- instance ID is not exposed to add-ons, so this is a close estimate, not the server's own count.

local L = ns.L

local WINDOW = 3600

local InstanceLimit = ns:RegisterModule("InstanceLimit", {
    defaults = {
        limit = 5,       -- TODO(verify): Forever's hourly limit (Classic 5, Retail 10)
        warn = true,
        entries = {},    -- { { time = <server time>, name = "Deadmines", id = <instanceID> }, ... }
        runs = {},       -- [instanceID] = last time entered: runs still open (cleared by a reset or leaving the group)
    },
    options = {
        { type = "header", label = "InstanceLimit_Header" },
        { type = "slider", key = "limit", label = "InstanceLimit_OptLimit", tooltip = "InstanceLimit_OptLimitTip",
            min = 1, max = 30, step = 1, format = "InstanceLimit_Slider" },
        { key = "warn", label = "InstanceLimit_OptWarn", tooltip = "InstanceLimit_OptWarnTip" },
        { type = "button", label = "InstanceLimit_OptList", tooltip = "InstanceLimit_OptListTip",
            func = function() ns:RunSlashCommand("instances", "") end },
    },
})

local function Now()
    return (GetServerTime and GetServerTime()) or time()
end

local function Duration(seconds)
    seconds = math.max(0, math.floor(seconds))
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

-- Drops entries older than an hour; returns the remaining list (oldest first).
local function Recent()
    local db = InstanceLimit.db
    local now, kept = Now(), {}
    for _, entry in ipairs(db.entries) do
        if type(entry) == "table" and entry.time and now - entry.time < WINDOW then
            kept[#kept + 1] = entry
        end
    end
    db.entries = kept
    return kept
end

local function NextFree(entries)
    local oldest = entries[1]
    return oldest and (oldest.time + WINDOW - Now()) or 0
end

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function OnEnteringWorld()
    local inInstance, instanceType
    if IsInInstance then
        inInstance, instanceType = IsInInstance()
    end
    if not (inInstance and (instanceType == "party" or instanceType == "raid")) or not GetInstanceInfo then
        return
    end
    local name, _, _, _, _, _, _, instanceID = GetInstanceInfo()
    name, instanceID = Plain(name), Plain(instanceID)
    local db = InstanceLimit.db
    if not instanceID then
        return
    end
    -- An instance entered within the hour and not reset since: the same run (corpse run, A -> B -> A).
    local last = db.runs[instanceID]
    db.runs[instanceID] = Now()
    if last and Now() - last < WINDOW then
        return
    end
    local entries = Recent()
    entries[#entries + 1] = { time = Now(), name = name or ("#" .. instanceID), id = instanceID }
    if not db.warn then
        return
    end
    local count, limit = #entries, db.limit or 5
    if count >= limit then
        ns:Print("|cffff4040" .. L["InstanceLimit_Full"]:format(count, limit, Duration(NextFree(entries))) .. "|r")
        if PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then
            PlaySound(SOUNDKIT.RAID_WARNING)
        end
    else
        local color = count == limit - 1 and "|cffffa040" or "|cff9ad0ff"
        ns:Print(color .. L["InstanceLimit_Entered"]:format(count, limit, name or "?") .. "|r")
    end
end

-- "<name> has been reset." – Blizzard's global format string; the next entry counts as a new run.
local resetPattern
local function OnSystemMessage(_, _, message)
    local resetFormat = INSTANCE_RESET_SUCCESS -- TODO(verify): GlobalStrings text ("%s has been reset.")
    if type(message) ~= "string" or ns:IsSecret(message) or type(resetFormat) ~= "string" then
        return
    end
    -- Split the format at its %s and compare the fixed parts literally (no pattern escaping needed).
    if not resetPattern then
        local before, after = resetFormat:match("^(.-)%%s(.*)$")
        resetPattern = { before = before or "", after = after or "" }
    end
    local before, after = resetPattern.before, resetPattern.after
    local matches = (before ~= "" or after ~= "") and #message > #before + #after
        and message:sub(1, #before) == before
        and (after == "" or message:sub(-#after) == after)
    if matches then
        InstanceLimit.db.runs = {}
        ns:Print(L["InstanceLimit_Reset"])
    end
end

-- Leaving the group drops your instance IDs: the next entry is a new run.
local function OnGroupLeft()
    InstanceLimit.db.runs = {}
end

local function OnSlash()
    local entries = Recent()
    local db = InstanceLimit.db
    if #entries == 0 then
        ns:Print(L["InstanceLimit_ListEmpty"])
        return
    end
    ns:Print(L["InstanceLimit_ListHeader"]:format(#entries, db.limit or 5))
    local now = Now()
    for _, entry in ipairs(entries) do
        ns:Print(L["InstanceLimit_ListLine"]:format(entry.name or "?", Duration(now - entry.time),
            Duration(entry.time + WINDOW - now)))
    end
end

function InstanceLimit:OnEnable()
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnEnteringWorld)
    ns:RegisterEvent("CHAT_MSG_SYSTEM", self, OnSystemMessage)
    ns:RegisterEvent("GROUP_LEFT", self, OnGroupLeft)
    ns:RegisterSlashCommand("instances", OnSlash)
end
