local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- The statistics window: one row per stat with two columns, this character and the whole account.
-- Built from a Blizzard frame template so it matches the other suite windows without extra art.

local L = ns.L
local Statistics = ns:GetModule("Statistics")

local WIDTH = 340
local ROW_HEIGHT = 18
local LEFT_PAD, CHAR_X, ACCOUNT_X = 16, -120, -16

local window

local function FormatValue(stat, value)
    if stat.duration then
        return Statistics:FormatDuration(value)
    end
    if stat.kind == "money" or stat.money then
        -- Forever has no global GetCoinTextureString; GetMoneyString (SharedXML) draws the same coins.
        if GetMoneyString then
            return GetMoneyString(value or 0, true)
        end
        return tostring(math.floor((value or 0) / 10000)) .. "g"
    end
    return BreakUpLargeNumbers(value or 0)
end

local STAT_ICON = "Interface\\Icons\\Achievement_General"

local function CreateWindow()
    -- Height is set at the end once the rows are laid out.
    local frame = ns:CreateWindow({ title = L["Statistics_Title"], width = WIDTH, height = 200, icon = STAT_ICON })

    -- Column headers.
    local function Header(text, point, x)
        local fs = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        fs:SetPoint(point, frame, point == "TOPLEFT" and "TOPLEFT" or "TOPRIGHT", x, -30)
        fs:SetText(text)
        return fs
    end
    Header(L["Statistics_ColStat"], "TOPLEFT", LEFT_PAD)
    frame.colChar = Header(L["Statistics_ColChar"], "TOPRIGHT", CHAR_X)
    frame.colAccount = Header(L["Statistics_ColAccount"], "TOPRIGHT", ACCOUNT_X)

    frame.valueRows = {}
    local y = -46
    for _, category in ipairs(Statistics.CATEGORIES) do
        local head = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        head:SetPoint("TOPLEFT", LEFT_PAD, y)
        head:SetText(L[category.title])
        head:SetTextColor(1, 0.82, 0)
        y = y - ROW_HEIGHT
        for _, stat in ipairs(category.stats) do
            local label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            label:SetPoint("TOPLEFT", LEFT_PAD + 8, y)
            label:SetText(L[stat.label])
            local charFS = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            charFS:SetPoint("TOPRIGHT", CHAR_X, y)
            charFS:SetJustifyH("RIGHT")
            local accFS = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            accFS:SetPoint("TOPRIGHT", ACCOUNT_X, y)
            accFS:SetJustifyH("RIGHT")
            frame.valueRows[stat.key] = { char = charFS, account = accFS, stat = stat }
            y = y - ROW_HEIGHT
        end
        y = y - 4
    end

    -- Played time per character (rows created on demand in RefreshPlayedList).
    local head = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    head:SetPoint("TOPLEFT", LEFT_PAD, y)
    head:SetText(L["Statistics_CatPlayedChars"])
    head:SetTextColor(1, 0.82, 0)
    frame.playedTop = y - ROW_HEIGHT
    frame.playedRows = {}
    frame:SetSize(WIDTH, 40 - frame.playedTop)
    frame:Hide()
    return frame
end

local function PlayedRow(i)
    local row = window.playedRows[i]
    if row then
        return row
    end
    local y = window.playedTop - (i - 1) * ROW_HEIGHT
    row = {
        name = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"),
        level = window:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall"),
        total = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall"),
    }
    row.name:SetPoint("TOPLEFT", LEFT_PAD + 8, y)
    row.level:SetPoint("TOPRIGHT", CHAR_X, y)
    row.level:SetJustifyH("RIGHT")
    row.total:SetPoint("TOPRIGHT", ACCOUNT_X, y)
    row.total:SetJustifyH("RIGHT")
    window.playedRows[i] = row
    return row
end

local function RefreshPlayedList()
    local rows = Statistics:GetPlayedRows()
    local count = math.max(#rows, 1)
    for i = 1, math.max(count, #window.playedRows) do
        local data = rows[i]
        local row = (i <= count) and PlayedRow(i) or window.playedRows[i]
        if data then
            local name = Statistics.ClassColoredName(data)
            row.name:SetText(data.current and (name .. " |cff808080*|r") or name)
            row.level:SetText(L["Statistics_PlayedLevelShort"]:format(data.level or 0))
            row.total:SetText(Statistics:FormatDuration(data.total))
        elseif i == 1 then
            row.name:SetText("|cff808080" .. L["Statistics_PlayedWaiting"] .. "|r")
            row.level:SetText("")
            row.total:SetText("")
        else
            row.name:SetText("")
            row.level:SetText("")
            row.total:SetText("")
        end
    end
    window:SetHeight(40 - window.playedTop + count * ROW_HEIGHT)
end

function Statistics:RefreshWindow()
    if not (window and window:IsShown()) then
        return
    end
    for _, row in pairs(window.valueRows) do
        local charValue, accountValue = self:GetValues(row.stat)
        row.char:SetText(FormatValue(row.stat, charValue))
        -- A per-character "live" value (honorable kills, level time) has no separate account sum.
        local noAccount = row.stat.kind == "live" and not row.stat.hasAccount
        row.account:SetText(noAccount and "-" or FormatValue(row.stat, accountValue))
    end
    RefreshPlayedList()
end

function Statistics:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        self:RefreshWindow()
    end
end

function Statistics:HideWindow()
    if window then
        window:Hide()
    end
end
