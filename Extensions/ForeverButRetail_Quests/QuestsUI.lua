local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L
local Quests = ns:GetModule("Quests")

local WIDTH, HEIGHT = 720, 500
local LEFT_WIDTH = 300
local RIGHT_WIDTH = WIDTH - LEFT_WIDTH - 54 -- 16 + 22 gap + 16 right margin
local ROW_HEIGHT = 30
local HEADER_HEIGHT = 20
local CIRCLE_SIZE = 18
local WHEEL_STEP = 40

local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local CHECK_ATLAS = "common-icon-checkmark"
local CHECK_FILE = "Interface\\Buttons\\UI-CheckBox-Check"

local STATE_COLORS = {
    done = { 0.25, 0.75, 0.25 },
    current = { 1, 0.82, 0 },
    open = { 0.35, 0.35, 0.35 },
}
local STATE_TEXT = {
    done = "Quests_StepDone",
    current = "Quests_StepCurrent",
    open = "Quests_StepOpen",
}

local window
local selectedQuestID
local listHeaders, listRows, steps = {}, {}, {}

local function AtlasExists(atlas)
    return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) ~= nil
end

-- ---------------------------------------------------------------------------
-- Window frame
-- ---------------------------------------------------------------------------

local function SavePosition()
    local point, _, relativePoint, x, y = window:GetPoint(1)
    local saved = Quests.db.window
    saved.point, saved.relativePoint, saved.x, saved.y = point, relativePoint, x, y
end

local function RestorePosition()
    local saved = Quests.db.window
    window:ClearAllPoints()
    if saved.point then
        window:SetPoint(saved.point, UIParent, saved.relativePoint or saved.point, saved.x or 0, saved.y or 0)
    else
        window:SetPoint("CENTER")
    end
end

-- Plain scroll frame with mouse-wheel scrolling (no named template children needed).
local function CreateScrollArea(parent, width)
    local scroll = CreateFrame("ScrollFrame", nil, parent)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(width, 1)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange()
        local value = self:GetVerticalScroll() - delta * WHEEL_STEP
        self:SetVerticalScroll(math.max(0, math.min(range, value)))
    end)
    scroll.child = child
    return scroll
end

local function CreateLabel(parent, font, r, g, b)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetJustifyH("LEFT")
    if r then
        label:SetTextColor(r, g, b)
    end
    return label
end

local function CreateQuestPane()
    local title = CreateLabel(window, "GameFontNormal")
    title:SetPoint("TOPLEFT", 16, -34)
    title:SetText(L["Quests_YourQuests"])

    window.list = CreateScrollArea(window, LEFT_WIDTH)
    window.list:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    window.list:SetPoint("BOTTOMLEFT", 16, 14)
    window.list:SetWidth(LEFT_WIDTH)

    window.empty = CreateLabel(window.list.child, "GameFontDisable")
    window.empty:SetPoint("TOPLEFT", 4, -4)
    window.empty:SetText(L["Quests_NoQuests"])

    local separator = window:CreateTexture(nil, "ARTWORK")
    separator:SetColorTexture(1, 0.82, 0, 0.25)
    separator:SetWidth(1)
    separator:SetPoint("TOPLEFT", window.list, "TOPRIGHT", 8, 0)
    separator:SetPoint("BOTTOMLEFT", window.list, "BOTTOMRIGHT", 8, 0)
end

local function CreateTimelinePane()
    local title = CreateLabel(window, "GameFontNormal")
    title:SetPoint("TOPLEFT", window, "TOPLEFT", 16 + LEFT_WIDTH + 22, -34)
    title:SetWidth(RIGHT_WIDTH)
    title:SetWordWrap(false)
    window.timelineTitle = title

    local source = CreateLabel(window, "GameFontDisableSmall")
    source:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    source:SetWidth(RIGHT_WIDTH)
    window.timelineSource = source

    window.timeline = CreateScrollArea(window, RIGHT_WIDTH)
    window.timeline:SetPoint("TOPLEFT", source, "BOTTOMLEFT", 0, -8)
    window.timeline:SetPoint("BOTTOMRIGHT", -16, 14)
end

local function CreateWindow()
    window = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")
    window:SetSize(WIDTH, HEIGHT)
    window:SetFrameStrata("MEDIUM")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    window:Hide()
    if window.TitleText then
        window.TitleText:SetText(L["Quests_Title"])
    end
    -- Own handler instead of the template's HideUIPanel: this is not a managed UI panel.
    if window.CloseButton then
        window.CloseButton:SetScript("OnClick", function()
            window:Hide()
        end)
    end
    RestorePosition()
    CreateQuestPane()
    CreateTimelinePane()
end

-- ---------------------------------------------------------------------------
-- Quest list
-- ---------------------------------------------------------------------------

local function OpenInQuestLog(questID)
    if InCombatLockdown() then
        ns:Print(L["Quests_InCombat"])
        return
    end
    -- Same call as the objective tracker (Blizzard_ObjectiveTracker/Blizzard_QuestObjectiveTracker.lua:68).
    if QuestMapFrame_OpenToQuestDetails then
        QuestMapFrame_OpenToQuestDetails(questID)
    elseif C_QuestLog.SetSelectedQuest then
        C_QuestLog.SetSelectedQuest(questID)
    end
end

local function ShowRowTooltip(row)
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:SetText(row.title:GetText() or "", 1, 1, 1, 1, true)
    GameTooltip:AddLine(L["Quests_RowTip"], 0.8, 0.8, 0.8, true)
    GameTooltip:Show()
end

local function CreateRow(parent)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(LEFT_WIDTH - 8, ROW_HEIGHT)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    row.selected = row:CreateTexture(nil, "BACKGROUND")
    row.selected:SetAllPoints()
    row.selected:SetColorTexture(1, 0.82, 0, 0.15)

    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(1, 1, 1, 0.08)

    row.title = CreateLabel(row, "GameFontNormalSmall")
    row.title:SetPoint("TOPLEFT", 8, -3)
    row.title:SetPoint("RIGHT", -4, 0)
    row.title:SetWordWrap(false)

    row.zone = CreateLabel(row, "GameFontDisableSmall")
    row.zone:SetPoint("TOPLEFT", row.title, "BOTTOMLEFT", 0, -2)
    row.zone:SetPoint("RIGHT", -4, 0)
    row.zone:SetWordWrap(false)

    row:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            OpenInQuestLog(self.questID)
        else
            selectedQuestID = self.questID
            Quests:RefreshWindow()
        end
    end)
    row:SetScript("OnEnter", ShowRowTooltip)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function AcquireRow(index)
    listRows[index] = listRows[index] or CreateRow(window.list.child)
    return listRows[index]
end

local function AcquireHeader(index)
    listHeaders[index] = listHeaders[index] or CreateLabel(window.list.child, "GameFontNormal")
    return listHeaders[index]
end

local function FillRow(row, entry)
    row.questID = entry.questID
    row.title:SetFormattedText("[%d] %s", entry.level, entry.title or "?")
    row.title:SetTextColor(unpack(entry.color))
    row.zone:SetText(entry.header or "")
    row.selected:SetShown(entry.questID == selectedQuestID)
end

local function HideUnused(pool, firstUnused)
    for index = firstUnused, #pool do
        pool[index]:Hide()
    end
end

-- Returns the first quest shown, used as default selection.
local function RefreshQuestList()
    local child = window.list.child
    local y, headerCount, rowCount = 0, 0, 0
    local firstQuestID, selectedFound
    for _, group in ipairs(Quests:GetGroupedQuests()) do
        headerCount = headerCount + 1
        local header = AcquireHeader(headerCount)
        header:ClearAllPoints()
        header:SetPoint("TOPLEFT", child, "TOPLEFT", 2, -y - 4)
        header:SetText(("%s (%d)"):format(L[group.label], #group.entries))
        header:SetTextColor(unpack(group.color))
        header:Show()
        y = y + HEADER_HEIGHT
        for _, entry in ipairs(group.entries) do
            rowCount = rowCount + 1
            local row = AcquireRow(rowCount)
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
            FillRow(row, entry)
            row:Show()
            y = y + ROW_HEIGHT
            firstQuestID = firstQuestID or entry.questID
            selectedFound = selectedFound or entry.questID == selectedQuestID
        end
        y = y + 6
    end
    HideUnused(listHeaders, headerCount + 1)
    HideUnused(listRows, rowCount + 1)
    window.empty:SetShown(rowCount == 0)
    child:SetHeight(math.max(y, 1))
    return firstQuestID, selectedFound
end

-- ---------------------------------------------------------------------------
-- Timeline
-- ---------------------------------------------------------------------------

local function CreateCircle(step, layer, size)
    local circle = step:CreateTexture(nil, layer)
    circle:SetSize(size, size)
    circle:SetColorTexture(1, 1, 1, 1)
    circle:SetMask(CIRCLE_MASK)
    return circle
end

local function CreateStep(parent)
    local step = CreateFrame("Frame", nil, parent)
    step:SetWidth(RIGHT_WIDTH - 8)

    step.highlight = step:CreateTexture(nil, "BACKGROUND")
    step.highlight:SetAllPoints()
    step.highlight:SetColorTexture(1, 0.82, 0, 0.1)

    step.ring = CreateCircle(step, "BORDER", CIRCLE_SIZE + 4)
    step.ring:SetPoint("TOPLEFT", 4, -2)
    step.ring:SetVertexColor(0, 0, 0, 0.9)
    step.circle = CreateCircle(step, "ARTWORK", CIRCLE_SIZE)
    step.circle:SetPoint("CENTER", step.ring)

    step.check = step:CreateTexture(nil, "OVERLAY")
    step.check:SetSize(CIRCLE_SIZE - 2, CIRCLE_SIZE - 2)
    step.check:SetPoint("CENTER", step.circle)
    if AtlasExists(CHECK_ATLAS) then
        step.check:SetAtlas(CHECK_ATLAS)
    else
        step.check:SetTexture(CHECK_FILE)
    end

    step.number = CreateLabel(step, "GameFontHighlightSmall")
    step.number:SetPoint("CENTER", step.circle, "CENTER", 0, 0)
    step.number:SetJustifyH("CENTER")

    -- Connector to the next step; lives on the scroll child so it can span both steps.
    step.line = parent:CreateTexture(nil, "BACKGROUND")
    step.line:SetWidth(2)

    local textWidth = RIGHT_WIDTH - CIRCLE_SIZE - 28
    step.title = CreateLabel(step, "GameFontNormal")
    step.title:SetPoint("TOPLEFT", step.ring, "TOPRIGHT", 8, -2)
    step.title:SetWidth(textWidth)

    step.status = CreateLabel(step, "GameFontDisableSmall")
    step.status:SetPoint("TOPLEFT", step.title, "BOTTOMLEFT", 0, -2)
    step.status:SetWidth(textWidth)

    step.lore = CreateLabel(step, "GameFontHighlightSmall", 0.8, 0.8, 0.75)
    step.lore:SetPoint("TOPLEFT", step.status, "BOTTOMLEFT", 0, -3)
    step.lore:SetWidth(textWidth)
    step.lore:SetSpacing(2)
    return step
end

local function FillStep(step, index, data)
    local color = STATE_COLORS[data.state]
    step.circle:SetVertexColor(color[1], color[2], color[3], 1)
    step.check:SetShown(data.state == "done")
    step.number:SetShown(data.state ~= "done")
    step.number:SetText(index)
    step.highlight:SetShown(data.selected)

    step.title:SetText(data.title)
    if data.state == "open" then
        step.title:SetTextColor(0.7, 0.7, 0.7)
    else
        step.title:SetTextColor(1, 0.82, 0)
    end
    local status = L[STATE_TEXT[data.state]]
    if data.learned then
        status = status .. " " .. L["Quests_Learned"]
    end
    step.status:SetText(status)
    step.lore:SetText(data.lore or "")
    step.lore:SetShown(data.lore ~= nil)

    local height = step.title:GetStringHeight() + step.status:GetStringHeight() + 12
    if data.lore then
        height = height + step.lore:GetStringHeight() + 3
    end
    step:SetHeight(math.max(height, CIRCLE_SIZE + 10))
end

local function ConnectSteps(count)
    for index = 1, #steps do
        local line = steps[index].line
        if index < count then
            local nextStep = steps[index + 1]
            line:ClearAllPoints()
            line:SetPoint("TOP", steps[index].ring, "BOTTOM", 0, 0)
            line:SetPoint("BOTTOM", nextStep.ring, "TOP", 0, 0)
            local color = nextStep.state == "open" and STATE_COLORS.open or STATE_COLORS.done
            line:SetColorTexture(color[1], color[2], color[3], 0.8)
            line:Show()
        else
            line:Hide()
        end
    end
end

local function SourceText(chain)
    if chain.source == "blizzard" then
        return L["Quests_SourceBlizzard"]:format(chain.lineName or "?")
    elseif chain.source == "learned" then
        return L["Quests_SourceLearned"]
    elseif not Quests.db.learnChains then
        return L["Quests_LearnOff"]
    end
    return L["Quests_SourceNone"]
end

local function RefreshTimeline()
    local child = window.timeline.child
    if not selectedQuestID then
        window.timelineTitle:SetText(L["Quests_Timeline"])
        window.timelineSource:SetText(L["Quests_SelectQuest"])
        HideUnused(steps, 1)
        ConnectSteps(0)
        child:SetHeight(1)
        return
    end
    local chain = Quests:GetChain(selectedQuestID)
    window.timelineTitle:SetText(("%s: %s"):format(L["Quests_Timeline"], Quests:GetQuestTitle(selectedQuestID)))
    window.timelineSource:SetText(SourceText(chain))
    local y = 0
    for index, data in ipairs(chain.steps) do
        steps[index] = steps[index] or CreateStep(child)
        local step = steps[index]
        step.state = data.state
        step:ClearAllPoints()
        step:SetPoint("TOPLEFT", child, "TOPLEFT", 0, -y)
        FillStep(step, index, data)
        step:Show()
        y = y + step:GetHeight() + 6
    end
    HideUnused(steps, #chain.steps + 1)
    ConnectSteps(#chain.steps)
    child:SetHeight(math.max(y, 1))
end

-- ---------------------------------------------------------------------------
-- Public (used by Quests.lua)
-- ---------------------------------------------------------------------------

function Quests:IsWindowShown()
    return window ~= nil and window:IsShown()
end

function Quests:RefreshWindow()
    if not window then
        return
    end
    local firstQuestID, selectedFound = RefreshQuestList()
    if not selectedFound then
        selectedQuestID = firstQuestID
        if selectedQuestID then
            RefreshQuestList() -- redraw the selection marker
        end
    end
    RefreshTimeline()
end

function Quests:ToggleWindow()
    if not window then
        CreateWindow()
    end
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        self:CacheLogTexts()
        self:RefreshWindow()
    end
end


function Quests:HideUI()
    if window then
        window:Hide()
    end
end
