local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- The MasterCraft panel: a recipe list with search + "only craftable" filter, a reagent have/need
-- readout for the selected recipe, and the craft queue. Built from plain frames (no secure
-- templates), so it never taints Blizzard's profession UI. Shares the module table with
-- MasterCraft.lua (same pattern as Statistics/StatisticsUI).

local L = ns.L
local MasterCraft = ns:GetModule("MasterCraft")

local WIDTH, HEIGHT = 360, 624
local INNER = WIDTH - 40
local RECIPE_ROWS, RECIPE_H = 10, 18
local REAGENT_LINES = 6
local QUEUE_ROWS = 5
local QUESTION_MARK = "Interface\\Icons\\INV_Misc_QuestionMark"
local MINIMAP_ICON = "Interface\\Icons\\Trade_BlackSmithing"
local MINIMAP_ANGLE = 185

local window, button

-- Recipe list -----------------------------------------------------------------------------------

local function UpdateRecipeList()
    if not window then
        return
    end
    local list = MasterCraft.filtered or {}
    local offset = FauxScrollFrame_GetOffset(window.recipeScroll)
    for i = 1, RECIPE_ROWS do
        local row = window.recipeRows[i]
        local recipeID = list[i + offset]
        if recipeID then
            local info = MasterCraft:GetRecipeInfo(recipeID)
            local makeable = MasterCraft:GetCraftableCount(recipeID)
            row.recipeID = recipeID
            row.name = info and info.name or tostring(recipeID)
            row.icon:SetTexture((info and info.icon) or QUESTION_MARK)
            row.label:SetText(row.name)
            row.count:SetText(makeable > 0 and tostring(makeable) or "")
            if makeable > 0 then
                row.label:SetTextColor(1, 1, 1)
            else
                row.label:SetTextColor(0.5, 0.5, 0.5)
            end
            if recipeID == MasterCraft.selected then
                row.selected:Show()
            else
                row.selected:Hide()
            end
            row:Show()
        else
            row.recipeID = nil
            row:Hide()
        end
    end
    FauxScrollFrame_Update(window.recipeScroll, #list, RECIPE_ROWS, RECIPE_H)
end

local function OnRecipeRowClick(row)
    MasterCraft.selected = row.recipeID
    UpdateRecipeList()
    MasterCraft:RefreshReagents()
end

-- Reagents of the selected recipe ---------------------------------------------------------------

function MasterCraft:RefreshReagents()
    if not window then
        return
    end
    local recipeID = self.selected
    if not recipeID then
        window.reagentEmpty:SetText(L["MasterCraft_SelectRecipe"])
        window.reagentEmpty:Show()
        window.maxText:SetText("")
        for _, line in ipairs(window.reagentLines) do
            line:Hide()
        end
        window.reagentMore:Hide()
        return
    end
    window.reagentEmpty:Hide()
    local reagents = self:GetReagents(recipeID)
    for i = 1, REAGENT_LINES do
        local line = window.reagentLines[i]
        local r = reagents[i]
        if r then
            line.icon:SetTexture(r.icon or QUESTION_MARK)
            line.label:SetText(r.name or ("item:" .. r.itemID))
            line.count:SetText(L["MasterCraft_HaveNeed"]:format(r.have, r.need))
            if r.have >= r.need then
                line.count:SetTextColor(0.3, 1, 0.3)
            else
                line.count:SetTextColor(1, 0.3, 0.3)
            end
            line:Show()
        else
            line:Hide()
        end
    end
    if #reagents > REAGENT_LINES then
        window.reagentMore:SetText(L["MasterCraft_More"]:format(#reagents - REAGENT_LINES))
        window.reagentMore:Show()
    else
        window.reagentMore:Hide()
    end
    window.maxText:SetText(L["MasterCraft_Max"]:format(self:GetCraftableCount(recipeID)))
end

-- Queue -----------------------------------------------------------------------------------------

function MasterCraft:RefreshQueue()
    if not window then
        return
    end
    local queue = self.queue
    for i = 1, QUEUE_ROWS do
        local row = window.queueRows[i]
        local entry = queue[i]
        if entry then
            row.index = i
            row.label:SetText(L["MasterCraft_QueueEntry"]:format(entry.name, entry.count))
            if self.processing and i == 1 then
                row.label:SetTextColor(1, 0.82, 0)
            else
                row.label:SetTextColor(1, 1, 1)
            end
            row:Show()
        else
            row:Hide()
        end
    end
    if #queue > QUEUE_ROWS then
        window.queueMore:SetText(L["MasterCraft_More"]:format(#queue - QUEUE_ROWS))
        window.queueMore:Show()
    else
        window.queueMore:Hide()
    end

    local short = self:GetQueueShortfall()
    if #short > 0 then
        local parts = {}
        for _, r in ipairs(short) do
            parts[#parts + 1] = ("%s %d"):format(r.name or ("item:" .. r.itemID), r.need - r.have)
        end
        window.missingText:SetText(L["MasterCraft_Missing"] .. " " .. table.concat(parts, ", "))
        window.missingText:Show()
    else
        window.missingText:Hide()
    end

    window.craftButton:SetText(self.processing and L["MasterCraft_CraftNext"] or L["MasterCraft_CraftAll"])
    window.craftButton:SetEnabled(#queue > 0)

    local cur = self.current
    if self.processing and cur and cur.total and cur.total > 0 then
        local done = cur.total - (cur.remaining or cur.total)
        window.progress:SetValue(done / cur.total)
        window.progress.text:SetText(L["MasterCraft_Progress"]:format(done, cur.total))
        window.progress:Show()
    else
        window.progress:Hide()
    end
end

local function OnCraftButtonClick()
    -- First click starts the run; while paused/processing it crafts the current top entry (a fresh
    -- hardware event), so the queue still works if the client will not auto-continue.
    if MasterCraft.processing then
        -- A batch is still casting: ignore the click so its remaining count is not clobbered.
        if MasterCraft.current then
            return
        end
        MasterCraft:CraftTop()
    else
        MasterCraft:StartQueue()
    end
end

-- Window building -------------------------------------------------------------------------------

local function MakeLabel(parent, template, x, y, point)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontNormalSmall")
    fs:SetPoint(point or "TOPLEFT", x, y)
    return fs
end

local function CreateWindow()
    local frame = ns:CreateWindow({
        title = L["MasterCraft_Title"], width = WIDTH, height = HEIGHT, icon = MINIMAP_ICON,
    })

    -- Search box.
    local search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    search:SetAutoFocus(false)
    search:SetSize(190, 20)
    search:SetPoint("TOPLEFT", 24, -30)
    search:SetScript("OnTextChanged", function(self)
        MasterCraft.searchText = self:GetText()
        MasterCraft:RebuildFiltered()
        UpdateRecipeList()
    end)
    search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.search = search

    -- "Only craftable" checkbox.
    local check = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    check:SetPoint("TOPRIGHT", -14, -26)
    check:SetSize(22, 22)
    local checkText = check.Text or check.text
    if checkText then
        checkText:SetText(L["MasterCraft_OnlyMakeable"])
        checkText:SetFontObject("GameFontNormalSmall")
        -- Default label sits to the right of the box; move it left so it stays inside the frame edge.
        checkText:ClearAllPoints()
        checkText:SetPoint("RIGHT", check, "LEFT", -2, 0)
    end
    check:SetScript("OnClick", function(self)
        MasterCraft.db.onlyMakeable = self:GetChecked() and true or false
        MasterCraft:RebuildFiltered()
        UpdateRecipeList()
    end)
    frame.check = check

    -- Recipe list (FauxScrollFrame).
    local scroll = CreateFrame("ScrollFrame", "$parentRecipeScroll", frame, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 24, -56)
    scroll:SetSize(INNER - 20, RECIPE_ROWS * RECIPE_H)
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, RECIPE_H, UpdateRecipeList)
    end)
    frame.recipeScroll = scroll

    frame.recipeRows = {}
    for i = 1, RECIPE_ROWS do
        local row = CreateFrame("Button", nil, frame)
        row:SetSize(INNER - 20, RECIPE_H)
        if i == 1 then
            row:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 0)
        else
            row:SetPoint("TOPLEFT", frame.recipeRows[i - 1], "BOTTOMLEFT", 0, 0)
        end
        local sel = row:CreateTexture(nil, "BACKGROUND")
        sel:SetAllPoints()
        sel:SetColorTexture(1, 0.82, 0, 0.18)
        sel:Hide()
        row.selected = sel
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.1)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(14, 14)
        icon:SetPoint("LEFT", 0, 0)
        row.icon = icon
        local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        label:SetPoint("RIGHT", row, "RIGHT", -30, 0)
        label:SetJustifyH("LEFT")
        row.label = label
        local count = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        count:SetPoint("RIGHT", 0, 0)
        row.count = count
        row:SetScript("OnClick", OnRecipeRowClick)
        frame.recipeRows[i] = row
    end

    -- Reagents section.
    local reagY = -56 - RECIPE_ROWS * RECIPE_H - 10
    local reagHead = MakeLabel(frame, "GameFontNormal", 24, reagY)
    reagHead:SetText(L["MasterCraft_Reagents"])
    reagHead:SetTextColor(1, 0.82, 0)

    frame.reagentEmpty = MakeLabel(frame, "GameFontDisableSmall", 30, reagY - 18)
    frame.reagentLines = {}
    for i = 1, REAGENT_LINES do
        local line = CreateFrame("Frame", nil, frame)
        line:SetSize(INNER, 16)
        line:SetPoint("TOPLEFT", 30, reagY - 18 - (i - 1) * 16)
        local icon = line:CreateTexture(nil, "ARTWORK")
        icon:SetSize(13, 13)
        icon:SetPoint("LEFT", 0, 0)
        line.icon = icon
        local label = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        label:SetJustifyH("LEFT")
        line.label = label
        local count = line:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        count:SetPoint("RIGHT", line, "RIGHT", -6, 0)
        count:SetJustifyH("RIGHT")
        line.count = count
        line:Hide()
        frame.reagentLines[i] = line
    end
    frame.reagentMore = MakeLabel(frame, "GameFontDisableSmall", 30, reagY - 18 - REAGENT_LINES * 16)

    local maxY = reagY - 18 - (REAGENT_LINES + 1) * 16
    frame.maxText = MakeLabel(frame, "GameFontHighlightSmall", 30, maxY)

    -- Count + add-to-queue.
    local addY = maxY - 22
    local countLabel = MakeLabel(frame, "GameFontNormalSmall", 30, addY)
    countLabel:SetText(L["MasterCraft_Count"])
    local countBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    countBox:SetAutoFocus(false)
    countBox:SetNumeric(true)
    countBox:SetSize(40, 20)
    countBox:SetPoint("LEFT", countLabel, "RIGHT", 10, 0)
    countBox:SetText("1")
    countBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    frame.countBox = countBox

    local addButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    addButton:SetSize(130, 22)
    addButton:SetPoint("LEFT", countBox, "RIGHT", 10, 0)
    addButton:SetText(L["MasterCraft_AddToQueue"])
    addButton:SetScript("OnClick", function()
        local recipeID = MasterCraft.selected
        if not recipeID then
            return
        end
        local info = MasterCraft:GetRecipeInfo(recipeID)
        MasterCraft:AddToQueue(recipeID, info and info.name, countBox:GetNumber())
    end)
    frame.addButton = addButton

    -- Queue section.
    local queueY = addY - 28
    local queueHead = MakeLabel(frame, "GameFontNormal", 24, queueY)
    queueHead:SetText(L["MasterCraft_Queue"])
    queueHead:SetTextColor(1, 0.82, 0)

    frame.queueRows = {}
    for i = 1, QUEUE_ROWS do
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(INNER, 16)
        row:SetPoint("TOPLEFT", 30, queueY - 18 - (i - 1) * 16)
        local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        label:SetPoint("LEFT", 0, 0)
        row.label = label
        local remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
        remove:SetSize(20, 20)
        remove:SetPoint("RIGHT", row, "RIGHT", 6, 0)
        remove:SetScript("OnClick", function()
            if row.index then
                MasterCraft:RemoveFromQueue(row.index)
            end
        end)
        row.remove = remove
        row:Hide()
        frame.queueRows[i] = row
    end
    frame.queueMore = MakeLabel(frame, "GameFontDisableSmall", 30, queueY - 18 - QUEUE_ROWS * 16)

    frame.missingText = MakeLabel(frame, "GameFontDisableSmall", 24, queueY - 18 - (QUEUE_ROWS + 1) * 16)
    frame.missingText:SetWidth(INNER)
    frame.missingText:SetJustifyH("LEFT")
    frame.missingText:SetTextColor(1, 0.4, 0.4)

    local clear = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clear:SetSize(90, 22)
    clear:SetPoint("BOTTOMLEFT", 24, 14)
    clear:SetText(L["MasterCraft_Clear"])
    clear:SetScript("OnClick", function() MasterCraft:ClearQueue() end)
    frame.clearButton = clear

    local craft = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    craft:SetSize(130, 22)
    craft:SetPoint("BOTTOMRIGHT", -16, 14)
    craft:SetText(L["MasterCraft_CraftAll"])
    craft:SetScript("OnClick", OnCraftButtonClick)
    frame.craftButton = craft

    -- Craft progress bar (shown while a batch is casting), just above the buttons.
    local progress = CreateFrame("StatusBar", nil, frame)
    progress:SetSize(INNER, 14)
    progress:SetPoint("BOTTOM", 0, 42)
    progress:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    progress:SetStatusBarColor(0.2, 0.7, 0.2)
    progress:SetMinMaxValues(0, 1)
    progress:SetValue(0)
    local progressBg = progress:CreateTexture(nil, "BACKGROUND")
    progressBg:SetAllPoints()
    progressBg:SetColorTexture(0, 0, 0, 0.5)
    progress.text = progress:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    progress.text:SetPoint("CENTER")
    progress:Hide()
    frame.progress = progress

    frame:Hide()
    return frame
end

-- Public window API (called from MasterCraft.lua) -----------------------------------------------

function MasterCraft:RefreshWindow()
    if not (window and window:IsShown()) then
        return
    end
    window.check:SetChecked(self.db.onlyMakeable)
    UpdateRecipeList()
    self:RefreshReagents()
    self:RefreshQueue()
end

function MasterCraft:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
        return
    end
    window:ClearAllPoints()
    if self.isOpen and ProfessionsFrame and ProfessionsFrame:IsShown() then
        window:SetPoint("TOPLEFT", ProfessionsFrame, "TOPRIGHT", 4, 0)
    else
        window:SetPoint("CENTER")
    end
    window:Show()
    self:RebuildFiltered()
    self:RefreshWindow()
end

function MasterCraft:HideWindow()
    if window then
        window:Hide()
    end
end

-- Toggle button on the profession window --------------------------------------------------------

function MasterCraft:EnsureButton()
    if not self.db.autoButton or not ProfessionsFrame then
        return
    end
    if not button then
        button = CreateFrame("Button", nil, ProfessionsFrame, "UIPanelButtonTemplate")
        button:SetSize(110, 22)
        -- A small tab just above the window's top-right corner, clear of the native controls.
        button:SetPoint("BOTTOMRIGHT", ProfessionsFrame, "TOPRIGHT", -4, 2)
        button:SetText(L["MasterCraft_Button"])
        button:SetScript("OnClick", function() MasterCraft:Toggle() end)
    end
    button:Show()
end

function MasterCraft:HideButton()
    if button then
        button:Hide()
    end
end

-- Minimap button (base API ns:SetMinimapButtonShown), opens the panel from anywhere.
local MINIMAP_BUTTON = {
    title = L["MasterCraft_Title"],
    lines = { L["MasterCraft_MinimapClick"] },
    onClick = function() MasterCraft:Toggle() end,
    setIcon = function(icon) icon:SetTexture(MINIMAP_ICON) end,
    iconBackground = true,
    getAngle = function() return MasterCraft.db.minimapAngle or MINIMAP_ANGLE end,
    setAngle = function(angle) MasterCraft.db.minimapAngle = angle end,
}

function MasterCraft:UpdateMinimapButton()
    ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton)
end
