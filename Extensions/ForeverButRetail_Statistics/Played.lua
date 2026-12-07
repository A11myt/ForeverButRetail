local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Played time per character, like /played but for all characters at once. The only source is the
-- server's TIME_PLAYED_MSG (answer to RequestTimePlayed, SystemDocumentation), and Blizzard's chat frame
-- always prints that answer (ChatFrameMixin:SystemEventHandler). So the server is asked only once per
-- character (first login with the extension, or every login with the "exact" option); afterwards the time
-- is carried forward with GetTime() and saved on logout. Any /played the player types re-syncs it.
-- Stored account-wide: Statistics.db.played[characterKey].

local L = ns.L
local Statistics = ns:GetModule("Statistics")

local REQUEST_DELAY = 5 -- seconds after login, so the chat line does not drown in the login spam

local Played = {}       -- event owner (Statistics itself already owns PLAYER_LEVEL_UP)
local session           -- { key, entry, total, level, start, levelStart } while logged in

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function Now()
    return GetTime and GetTime() or 0
end

-- Live values of the current character (seconds), or nil before the first server answer.
local function Current()
    if not (session and session.total) then
        return nil
    end
    local now = Now()
    return session.total + (now - session.start), session.level + (now - session.levelStart)
end

local function Save()
    local total, levelTime = Current()
    if not total then
        return
    end
    local entry = session.entry
    entry.total = math.floor(total)
    entry.levelTime = math.floor(levelTime)
    entry.level = Plain(UnitLevel("player")) or entry.level
end

local function Entry()
    local key, name = ns:GetCharacterKey()
    if not key then
        return nil
    end
    local played = Statistics.db.played
    local entry = played[key] or { name = name }
    played[key] = entry
    local _, class = UnitClass("player")
    entry.class = Plain(class) or entry.class
    entry.level = Plain(UnitLevel("player")) or entry.level
    return key, entry
end

local function OnTimePlayed(_, _, total, levelTime)
    total, levelTime = Plain(total), Plain(levelTime)
    if not (session and total) then
        return
    end
    local now = Now()
    session.total, session.level = total, levelTime or 0
    session.start, session.levelStart = now, now
    Save()
    Statistics:RefreshWindow()
end

local function OnLevelUp()
    if session and session.total then
        Save()
        session.level, session.levelStart = 0, Now()
    end
end

local function OnLogout()
    Save()
end

function Statistics:EnablePlayed()
    ns:RegisterEvent("TIME_PLAYED_MSG", Played, OnTimePlayed)
    ns:RegisterEvent("PLAYER_LEVEL_UP", Played, OnLevelUp)
    ns:RegisterEvent("PLAYER_LOGOUT", Played, OnLogout)
    if session then
        return -- re-enabled in the same session: keep counting
    end
    local key, entry = Entry()
    if not key then
        return
    end
    local now = Now()
    session = { key = key, entry = entry, start = now, levelStart = now }
    if entry.total then
        session.total, session.level = entry.total, entry.levelTime or 0
    end
    if (not entry.total or self.db.playedExact) and RequestTimePlayed and C_Timer and C_Timer.After then
        C_Timer.After(REQUEST_DELAY, function()
            if Statistics.enabled then
                RequestTimePlayed()
            end
        end)
    end
end

-- The session keeps running (GetTime keeps going, and you are still playing); only events stop.
function Statistics:DisablePlayed()
    Save()
    ns:UnregisterAllEvents(Played)
end

-- ---------------------------------------------------------------------------------------------------
-- Reading: live value for the current character, saved value for the others
-- ---------------------------------------------------------------------------------------------------
function Statistics:FormatDuration(seconds)
    if not seconds then
        return "-"
    end
    if SecondsToTime then
        return SecondsToTime(math.max(seconds, 60), true, false, 3) -- no seconds, abbreviated, 3 units
    end
    return ("%dh %02dm"):format(math.floor(seconds / 3600), math.floor(seconds % 3600 / 60))
end

-- Sorted rows { key, name, class, level, total, current } (most played first) and the account sum.
function Statistics:GetPlayedRows()
    Save()
    local rows, sum = {}, 0
    for key, entry in pairs(self.db.played) do
        if entry.total then
            rows[#rows + 1] = { key = key, name = entry.name or key, class = entry.class, level = entry.level,
                total = entry.total, current = session and key == session.key }
            sum = sum + entry.total
        end
    end
    table.sort(rows, function(a, b) return a.total > b.total end)
    return rows, sum
end

-- Category for the statistics window (character column = this character, account column = all of them).
table.insert(Statistics.CATEGORIES, 1, { title = "Statistics_CatPlayed", stats = {
    { key = "playedTotal", label = "Statistics_PlayedTotal", kind = "live", duration = true, hasAccount = true,
        fn = function()
            local total = Current()
            local rows, sum = Statistics:GetPlayedRows()
            return total, #rows > 0 and sum or nil
        end },
    { key = "playedLevel", label = "Statistics_PlayedLevel", kind = "live", duration = true,
        fn = function()
            local _, levelTime = Current()
            return levelTime
        end },
} })

local function ClassColored(row)
    local color = row.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.class]
    if color and color.WrapTextInColorCode then
        return color:WrapTextInColorCode(row.name)
    end
    return row.name
end
Statistics.ClassColoredName = ClassColored

local function OnSlash()
    local rows, sum = Statistics:GetPlayedRows()
    if #rows == 0 then
        ns:Print(L["Statistics_PlayedNone"])
        return
    end
    ns:Print(L["Statistics_PlayedHeader"])
    for _, row in ipairs(rows) do
        ns:Print(L["Statistics_PlayedLine"]:format(ClassColored(row), row.level or 0, Statistics:FormatDuration(row.total)))
    end
    ns:Print(L["Statistics_PlayedSum"]:format(Statistics:FormatDuration(sum)))
end

ns:RegisterSlashCommand("played", OnSlash)
