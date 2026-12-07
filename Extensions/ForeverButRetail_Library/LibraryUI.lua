local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Library window: progress, milestones, and every book with zone and coordinates.
-- Left-click a book = waypoint (nearest spawn), right-click = mark found/not found by hand.

local L = ns.L
local Library = ns:GetModule("Library")

local WIDTH, ROW_H, ROWS = 430, 18, 20
local TOP = -78

local window
local Refresh

local CHECK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t"
local MISSING = "|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t"

local function Coords(spot)
    return ("%.1f, %.1f"):format(spot[2] * 100, spot[3] * 100)
end

local function BuildEntries()
    local entries = {}
    local lastCont
    for _, book in ipairs(Library.BOOKS) do
        local covered = Library:IsCovered(book)
        if not (Library.db.onlyMissing and covered) then
            if book.cont ~= lastCont then
                lastCont = book.cont
                entries[#entries + 1] = { header = L[book.cont == "ek" and "Library_ContEK" or "Library_ContKal"] }
            end
            entries[#entries + 1] = { book = book, covered = covered }
        end
    end
    return entries
end

local function RowTooltip(row)
    local book = row.book
    if not book then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(Library:BookName(book), 1, 0.82, 0)
    if Library:BookName(book) ~= book.title then
        GameTooltip:AddLine(book.title, 0.6, 0.6, 0.6)
    end
    for _, spot in ipairs(book.spots) do
        GameTooltip:AddLine(("%s  %s"):format(Library:ZoneName(spot[1]), Coords(spot)), 1, 1, 1)
    end
    if book.note then
        GameTooltip:AddLine(L[book.note], 0.8, 0.8, 0.8, true)
    end
    local alt = Library.ALTERNATIVES[book.key]
    if alt then
        GameTooltip:AddLine(L["Library_AltHint"]:format(Library:BookName(Library:GetBook(alt))), 0.5, 0.8, 1, true)
    end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(L["Library_RowHint"], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

local function RowClick(row, button)
    local book = row.book
    if not book then
        return
    end
    if button == "RightButton" then
        Library:SetFound(book.key, not Library:IsFound(book))
    else
        Library:SetWaypoint(book)
    end
end

local function CreateRow(frame, i)
    local row = CreateFrame("Button", nil, frame)
    row:SetSize(WIDTH - 32, ROW_H)
    row:SetPoint("TOPLEFT", 16, TOP - (i - 1) * ROW_H)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.status = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.status:SetPoint("LEFT", 2, 0)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 22, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -150, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.where = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.where:SetPoint("RIGHT", -2, 0)
    row.where:SetWidth(146)
    row.where:SetJustifyH("RIGHT")
    row.where:SetWordWrap(false)
    row:SetScript("OnClick", RowClick)
    row:SetScript("OnEnter", RowTooltip)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function Button(frame, text, x, onClick)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(130, 22)
    b:SetPoint("TOPLEFT", x, -30)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["Library_Title"], width = WIDTH, height = -TOP + ROWS * ROW_H + 16,
        icon = Library.ICON })
    Button(frame, L["Library_BtnNextShort"], 16, function() Library:WaypointNext() end)
    Button(frame, L["Library_BtnLibrarian"], 150, function() Library:WaypointLibrarian() end)
    local missing = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    missing:SetSize(22, 22)
    missing:SetPoint("TOPLEFT", 288, -30)
    missing:SetScript("OnClick", function(self)
        Library.db.onlyMissing = self:GetChecked() and true or false
        Library:RefreshAll()
    end)
    local missingText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    missingText:SetPoint("LEFT", missing, "RIGHT", 2, 0)
    missingText:SetText(L["Library_OnlyMissingShort"])
    frame.missing = missing

    frame.progress = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.progress:SetPoint("TOPLEFT", 16, -58)
    frame.milestones = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.milestones:SetPoint("TOPRIGHT", -16, -60)

    frame.rows = {}
    for i = 1, ROWS do
        frame.rows[i] = CreateRow(frame, i)
    end
    frame.offset = 0
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta * 3
        ns:SafeCall(Refresh)
    end)
    return frame
end

local function MilestoneText()
    local parts = {}
    for _, m in ipairs(Library.MILESTONES) do
        local done = Library:MilestoneDone(m)
        parts[#parts + 1] = (done and "|cff40ff40" or "|cff808080") .. m.books .. "|r"
    end
    return L["Library_Donated"] .. " " .. table.concat(parts, " / ")
end

Refresh = function()
    if not (window and window:IsShown()) then
        return
    end
    window.missing:SetChecked(Library.db.onlyMissing)
    window.progress:SetText(L["Library_Progress"]:format(Library:CountFound(), #Library.BOOKS))
    window.milestones:SetText(MilestoneText())
    local entries = BuildEntries()
    window.offset = math.max(0, math.min(window.offset or 0, #entries - ROWS))
    for i = 1, ROWS do
        local row = window.rows[i]
        local e = entries[i + window.offset]
        row.book = e and e.book
        if not e then
            row:Hide()
        elseif e.header then
            row.status:SetText("")
            row.name:SetText("|cffffd100" .. e.header .. "|r")
            row.where:SetText("")
            row:Show()
        else
            local spot = e.book.spots[1]
            row.status:SetText(e.covered and CHECK or MISSING)
            local name = Library:BookName(e.book)
            row.name:SetText(e.covered and ("|cff808080" .. name .. "|r") or name)
            local where = Library:ZoneName(spot[1]) .. "  " .. Coords(spot)
            row.where:SetText(#e.book.spots > 1 and (where .. " +") or where)
            row:Show()
        end
    end
end

function Library:RefreshWindow()
    ns:SafeCall(Refresh)
end

function Library:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        Refresh()
    end
end

function Library:HideWindow()
    if window then
        window:Hide()
    end
end
