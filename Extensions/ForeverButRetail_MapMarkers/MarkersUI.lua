local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Marker list: name, zone, distance. Left-click = follow, right-click = delete; the active marker can be
-- renamed in the box at the top.

local L = ns.L
local Markers = ns:GetModule("MapMarkers")

local WIDTH, ROW_H, ROWS = 400, 18, 14
local TOP = -92

local window
local Refresh

local function RowEnter(row)
    if not row.marker then
        return
    end
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(row.marker.name, 1, 0.82, 0)
    GameTooltip:AddLine(L["MapMarkers_RowHint"], 0.5, 0.5, 0.5, true)
    GameTooltip:Show()
end

local function RowClick(row, button)
    if not row.marker then
        return
    end
    if button == "RightButton" then
        Markers:Remove(row.marker)
    else
        Markers:Activate(row.marker)
    end
end

local function CreateRow(frame, i)
    local row = CreateFrame("Button", nil, frame)
    row:SetSize(WIDTH - 32, ROW_H)
    row:SetPoint("TOPLEFT", 16, TOP - (i - 1) * ROW_H)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.name:SetPoint("LEFT", 4, 0)
    row.name:SetPoint("RIGHT", row, "RIGHT", -170, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.where = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    row.where:SetPoint("RIGHT", -60, 0)
    row.where:SetWidth(108)
    row.where:SetJustifyH("RIGHT")
    row.where:SetWordWrap(false)
    row.dist = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.dist:SetPoint("RIGHT", -2, 0)
    row.dist:SetWidth(56)
    row.dist:SetJustifyH("RIGHT")
    row:SetScript("OnClick", RowClick)
    row:SetScript("OnEnter", RowEnter)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

local function Button(frame, text, x, width, onClick)
    local b = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    b:SetSize(width, 22)
    b:SetPoint("TOPLEFT", x, -30)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["MapMarkers_Title"], width = WIDTH,
        height = -TOP + ROWS * ROW_H + 34, icon = Markers.ICON })
    Button(frame, L["MapMarkers_BtnNearest"], 16, 120, function() Markers:ActivateNearest() end)
    Button(frame, L["MapMarkers_BtnStop"], 140, 110, function() Markers:Activate(nil) end)
    -- Deleting everything needs a second click.
    local clear = Button(frame, L["MapMarkers_BtnClear"], 254, 130, nil)
    clear:SetScript("OnClick", function(self)
        if self.armed then
            self.armed = nil
            self:SetText(L["MapMarkers_BtnClear"])
            Markers:RemoveAll()
        else
            self.armed = true
            self:SetText(L["MapMarkers_BtnClearSure"])
        end
    end)
    clear:SetScript("OnHide", function(self)
        self.armed = nil
        self:SetText(L["MapMarkers_BtnClear"])
    end)

    local label = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", 18, -64)
    label:SetText(L["MapMarkers_ActiveName"])
    local edit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    edit:SetSize(WIDTH - 160, 20)
    edit:SetPoint("LEFT", label, "RIGHT", 10, 0)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(60)
    edit:SetScript("OnEnterPressed", function(self)
        local active = Markers:GetActive()
        if active then
            Markers:Rename(active, self:GetText())
        end
        self:ClearFocus()
    end)
    edit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        ns:SafeCall(Refresh)
    end)
    frame.edit = edit

    frame.hint = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.hint:SetPoint("BOTTOMLEFT", 16, 12)
    frame.hint:SetPoint("BOTTOMRIGHT", -16, 12)
    frame.hint:SetJustifyH("LEFT")
    frame.hint:SetText(L["MapMarkers_WindowHint"])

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
    -- Distances change while walking: refresh once a second while open.
    frame.elapsed = 0
    ns:SetScript(frame, "OnUpdate", function(self, elapsed)
        self.elapsed = self.elapsed + elapsed
        if self.elapsed > 1 then
            self.elapsed = 0
            ns:SafeCall(Refresh)
        end
    end)
    return frame
end

Refresh = function()
    if not (window and window:IsShown()) then
        return
    end
    local active = Markers:GetActive()
    if not window.edit:HasFocus() then
        window.edit:SetText(active and active.name or "")
    end
    window.edit:SetEnabled(active and true or false)
    local list = Markers.db.markers
    window.offset = math.max(0, math.min(window.offset or 0, #list - ROWS))
    for i = 1, ROWS do
        local row = window.rows[i]
        local index = i + window.offset
        local marker = list[index]
        row.marker = marker
        if marker then
            local isActive = marker.id == Markers.db.activeID
            row.name:SetText((isActive and "|cffffd100> " or "|cff59bfff" .. index .. ".|r ") .. marker.name
                .. (isActive and "|r" or ""))
            row.where:SetText(Markers:ZoneName(marker.mapID))
            local d = Markers:Distance(marker)
            row.dist:SetText(d and L["MapMarkers_Yards"]:format(d) or "–")
            row:Show()
        else
            row:Hide()
        end
    end
    if #list == 0 then
        local row = window.rows[1]
        row.marker = nil
        row.name:SetText("|cff808080" .. L["MapMarkers_Empty"] .. "|r")
        row.where:SetText("")
        row.dist:SetText("")
        row:Show()
    end
end

function Markers:RefreshWindow()
    ns:SafeCall(Refresh)
end

function Markers:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        Refresh()
    end
end

function Markers:HideWindow()
    if window then
        window:Hide()
    end
end
