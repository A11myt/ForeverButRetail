local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L
local Talents = ns:GetModule("Talents")

local GLOW_ATLAS = "talents-node-square-greenglow"
local NEXT_COLOR = { 1, 0.82, 0 }
local LATER_COLOR = { 0.3, 1, 0.3 }
local PLANNED_COLOR = { 0.4, 0.7, 1 }
local CONFIRM_SECONDS = 4

local talentsFrame, bar
local uiOwner = {} -- owner key for Blizzard callback registries
local markers = setmetatable({}, { __mode = "k" }) -- our regions per Blizzard talent button
local nodeSteps = {} -- [nodeID] = { first, last } point indexes of the current path
local pathInfo = { total = 0 }
local installed, refreshPending = false, false

local function IsViewingOwnActiveTree()
    if talentsFrame.IsInspecting and talentsFrame:IsInspecting() then
        return false
    end
    -- Camelot: the second spec-group tab shows a locked, inactive config.
    if talentsFrame.IsActiveTabSelected and not talentsFrame:IsActiveTabSelected() then
        return false
    end
    return true
end

local function IsActive()
    return Talents.enabled and Talents.db.showPresets and Talents:GetClassData() ~= nil
        and talentsFrame ~= nil and talentsFrame:IsVisible() and IsViewingOwnActiveTree()
end

local function ShowButtonTooltip(button, text)
    GameTooltip:SetOwner(button, "ANCHOR_TOP")
    GameTooltip:SetText(text, 1, 1, 1, 1, true)
    GameTooltip:Show()
end

local function CreateBar()
    bar = CreateFrame("Frame", nil, talentsFrame)
    bar:SetSize(480, 22)
    -- Where Retail's loadout dropdown sits; Camelot hides that LoadSystem.
    local anchor = talentsFrame.Background or talentsFrame
    bar:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", 48, 8)
    local levelRef = talentsFrame.TabSystem or talentsFrame
    bar:SetFrameLevel(levelRef:GetFrameLevel() + 5)

    bar.presetButtons = {}
    local previous
    -- Class presets plus the custom plan (index #data + 1).
    for index = 1, #(Talents:GetClassData() or {}) + 1 do
        local button = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
        button:SetSize(80, 22)
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 2, 0)
        else
            button:SetPoint("LEFT", bar, "LEFT", 0, 0)
        end
        button:SetScript("OnClick", function()
            Talents:SetPreset(index)
        end)
        bar.presetButtons[index] = button
        previous = button
    end

    local apply = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    apply:SetSize(130, 22)
    apply:SetPoint("LEFT", previous or bar, previous and "RIGHT" or "LEFT", 8, 0)
    apply:SetText(L["Talents_ApplyButton"])
    apply:SetScript("OnClick", function()
        Talents:ApplyPath()
    end)
    apply:SetScript("OnEnter", function(self)
        ShowButtonTooltip(self, L["Talents_ApplyTip"])
    end)
    apply:SetScript("OnLeave", GameTooltip_Hide)
    bar.applyButton = apply

    -- Planning: right half of the bottom edge, left of the spec button (SpecPage.lua, -48).
    local plan = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    plan:SetSize(110, 22)
    plan:SetPoint("BOTTOMRIGHT", talentsFrame.Background or talentsFrame, "BOTTOMRIGHT", -186, 8)
    plan:SetScript("OnClick", function()
        Talents:SetPlanMode(not Talents.planMode)
    end)
    plan:SetScript("OnEnter", function(self)
        ShowButtonTooltip(self, L["Talents_PlanTip"])
    end)
    plan:SetScript("OnLeave", GameTooltip_Hide)
    bar.planButton = plan

    local clear = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    clear:SetSize(80, 22)
    clear:SetPoint("RIGHT", plan, "LEFT", -4, 0)
    clear:SetText(L["Talents_PlanClear"])
    -- Destructive: second click within a few seconds ("Sure?").
    clear:SetScript("OnClick", function(self)
        if self.confirmUntil and GetTime() <= self.confirmUntil then
            self.confirmUntil = nil
            self:SetText(L["Talents_PlanClear"])
            Talents:ClearPlan()
            return
        end
        self.confirmUntil = GetTime() + CONFIRM_SECONDS
        self:SetText(L["Talents_PlanClearConfirm"])
        C_Timer.After(CONFIRM_SECONDS, function()
            if self.confirmUntil and GetTime() > self.confirmUntil then
                self.confirmUntil = nil
                self:SetText(L["Talents_PlanClear"])
            end
        end)
    end)
    bar.clearButton = clear

    bar.status = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.status:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", 2, 4)
    bar.status:SetJustifyH("LEFT")
end

local function GetMarker(button)
    local marker = markers[button]
    if marker then
        return marker
    end
    marker = {}
    marker.glow = button:CreateTexture(nil, "OVERLAY", nil, 7)
    marker.glow:SetPoint("CENTER")
    marker.glow:SetSize(button:GetWidth() * 1.5, button:GetHeight() * 1.5)
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(GLOW_ATLAS) then
        marker.glow:SetAtlas(GLOW_ATLAS)
        marker.glow:SetBlendMode("ADD")
    else
        marker.glow:SetColorTexture(1, 0.82, 0, 0.3)
    end
    marker.label = button:CreateFontString(nil, "OVERLAY", "GameFontNormalOutline")
    marker.label:SetPoint("BOTTOM", button, "TOP", 0, 2)
    markers[button] = marker
    return marker
end

local function HideMarker(button)
    local marker = markers[button]
    if marker then
        marker.glow:Hide()
        marker.label:Hide()
    end
end

-- Planning: our own click catchers above the talent buttons, so a click in plan mode never
-- reaches Blizzard's button (nothing is learned). Talent buttons are pooled; the node is read
-- at click time.
local overlays = setmetatable({}, { __mode = "k" })
local plannedRanks = {} -- [nodeID] = planned points of the custom plan

local function ShowOverlayTooltip(overlay)
    local nodeID = overlay.talentButton.GetNodeID and overlay.talentButton:GetNodeID()
    local tree = Talents:ScanTree()
    local node = tree and nodeID and tree.static.nodes[nodeID]
    GameTooltip:SetOwner(overlay, "ANCHOR_RIGHT")
    GameTooltip:SetText(node and node.name or "?")
    GameTooltip:AddLine(L["Talents_PlanTooltip"]:format(plannedRanks[nodeID] or 0,
        tree and tree.maxRanks[nodeID] or 0), 1, 1, 1)
    GameTooltip:AddLine(L["Talents_PlanHint"], 0.7, 0.7, 0.7, true)
    GameTooltip:Show()
end

local ScheduleRefresh

local function OnOverlayClick(overlay, mouseButton)
    local nodeID = overlay.talentButton.GetNodeID and overlay.talentButton:GetNodeID()
    local tree = Talents:ScanTree()
    if InCombatLockdown() or not (tree and nodeID) then
        return
    end
    local changed
    if mouseButton == "RightButton" then
        changed = Talents:PlanRemovePoint(tree, nodeID)
    else
        changed = Talents:PlanAddPoint(tree, nodeID)
    end
    if changed then
        plannedRanks[nodeID] = math.max(0, (plannedRanks[nodeID] or 0) + (mouseButton == "RightButton" and -1 or 1))
        ScheduleRefresh()
    end
    ShowOverlayTooltip(overlay)
end

local function GetOverlay(button)
    local overlay = overlays[button]
    if not overlay then
        overlay = CreateFrame("Button", nil, button)
        overlay:SetAllPoints()
        overlay:SetFrameLevel(button:GetFrameLevel() + 20)
        overlay:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        overlay.talentButton = button
        overlay:SetScript("OnClick", OnOverlayClick)
        overlay:SetScript("OnEnter", ShowOverlayTooltip)
        overlay:SetScript("OnLeave", GameTooltip_Hide)
        overlays[button] = overlay
    end
    return overlay
end

local function HideOverlays()
    for _, overlay in pairs(overlays) do
        overlay:Hide()
    end
end

local function HideAll()
    if bar then
        bar:Hide()
    end
    HideOverlays()
    for button in pairs(markers) do
        HideMarker(button)
    end
    wipe(nodeSteps)
    pathInfo.total = 0
end

-- [nodeID] = color for the next max(1, unspent) points; the first gets its step number.
local function CollectHighlights(points, nextIndex, unspent)
    local highlights = {}
    if not nextIndex then
        return highlights
    end
    local last = nextIndex + math.max(unspent, 1) - 1
    for index = nextIndex, math.min(last, #points) do
        local nodeID = points[index].nodeID
        if nodeID and not highlights[nodeID] then
            highlights[nodeID] = index == nextIndex and NEXT_COLOR or LATER_COLOR
        end
    end
    return highlights
end

local function UpdateBar(tree, presetIndex, unspent)
    local chosen = Talents:GetPreset()
    for index, button in ipairs(bar.presetButtons) do
        button:SetText(Talents:GetPresetName(index, tree))
        if index == chosen then
            button:LockHighlight()
        else
            button:UnlockHighlight()
        end
    end
    bar.applyButton:SetEnabled(presetIndex ~= nil and unspent > 0 and not InCombatLockdown()
        and not Talents.planMode)
    bar.planButton:SetText(Talents.planMode and L["Talents_PlanDone"] or L["Talents_PlanButton"])
    bar.planButton:SetEnabled(not InCombatLockdown())
    bar.clearButton:SetShown(Talents.planMode == true)
    bar.status:SetText(presetIndex and Talents:DescribeNextStep(presetIndex, tree) or L["Talents_NoPreset"])
    bar:Show()
end

local function Refresh()
    local tree = IsActive() and Talents:ScanTree()
    if not tree then
        HideAll()
        return
    end
    if not bar then
        CreateBar()
    end
    local presetIndex = Talents:GetPreset() or Talents:GetSpec()
    local unspent = Talents:GetUnspentPoints(tree)
    UpdateBar(tree, presetIndex, unspent)

    wipe(nodeSteps)
    local points = presetIndex and Talents:GetPathPoints(presetIndex, tree) or {}
    for index, point in ipairs(points) do
        if point.nodeID then
            local steps = nodeSteps[point.nodeID] or { first = index }
            steps.last = index
            nodeSteps[point.nodeID] = steps
        end
    end
    pathInfo.total = #points
    pathInfo.name = presetIndex and Talents:GetPresetName(presetIndex, tree)

    local nextIndex = presetIndex and Talents:GetNextPointIndex(points, tree)
    local highlights = CollectHighlights(points, nextIndex, unspent)
    local nextNodeID = nextIndex and points[nextIndex].nodeID
    local planning = Talents.planMode == true
    wipe(plannedRanks)
    if planning then
        for _, point in ipairs(points) do
            if point.nodeID then
                plannedRanks[point.nodeID] = (plannedRanks[point.nodeID] or 0) + 1
            end
        end
    end
    for button in talentsFrame:EnumerateAllTalentButtons() do
        local nodeID = button.GetNodeID and button:GetNodeID()
        local color = nodeID and highlights[nodeID]
        local steps = nodeID and nodeSteps[nodeID]
        if planning then
            -- Every planned node shows its step range; the next point to spend stays gold.
            GetOverlay(button):Show()
            color = steps and (nodeID == nextNodeID and NEXT_COLOR or PLANNED_COLOR)
        end
        if color then
            local marker = GetMarker(button)
            marker.glow:SetVertexColor(unpack(color))
            marker.glow:Show()
            if planning then
                marker.label:SetText(steps.first == steps.last and tostring(steps.first)
                    or (steps.first .. "-" .. steps.last))
            else
                marker.label:SetText(nodeID == nextNodeID and tostring(nextIndex) or "")
            end
            marker.label:SetShown(planning or nodeID == nextNodeID)
        else
            HideMarker(button)
        end
        if not planning and overlays[button] then
            overlays[button]:Hide()
        end
    end
end

-- Plan mode on: the custom plan becomes the chosen path and clicks only plan.
function Talents:SetPlanMode(enabled)
    if enabled and InCombatLockdown() then
        ns:Print(L["Talents_InCombat"])
        return
    end
    self.planMode = enabled and true or nil
    if enabled then
        self:SetPreset(self:GetCustomIndex())
        ns:Print(L["Talents_PlanStarted"])
    end
    ScheduleRefresh()
end

-- Blizzard fires several updates per change; one refresh per frame is enough.
ScheduleRefresh = function()
    if refreshPending then
        return
    end
    refreshPending = true
    C_Timer.After(0, function()
        refreshPending = false
        ns:SafeCall(Refresh)
    end)
end

Talents.RefreshUI = ScheduleRefresh

local function OnTooltipCreated(_, button, tooltip)
    if not (IsActive() and button.GetTalentFrame and button:GetTalentFrame() == talentsFrame) then
        return
    end
    local nodeID = button.GetNodeID and button:GetNodeID()
    local steps = nodeID and nodeSteps[nodeID]
    if not steps then
        return
    end
    local range = steps.first == steps.last and tostring(steps.first) or (steps.first .. "-" .. steps.last)
    tooltip:AddLine(" ")
    tooltip:AddLine(L["Talents_PathStep"]:format(range, pathInfo.total, pathInfo.name or "?"), 0.4, 0.8, 1)
    tooltip:Show()
end

local function InstallHooks()
    if installed then
        return
    end
    talentsFrame = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    if not talentsFrame then
        return
    end
    installed = true
    ns:HookScript(talentsFrame, "OnShow", function()
        Talents:TryAutoDump()
        ScheduleRefresh()
    end)
    -- Closing the window ends plan mode (clicks learn again next time).
    ns:HookScript(talentsFrame, "OnHide", function()
        Talents.planMode = nil
        HideOverlays()
    end)
    -- Callback events of TalentFrameBaseMixin (Blizzard_SharedTalentFrame.lua).
    talentsFrame:RegisterCallback("TreeCurrencyInfoUpdated", ScheduleRefresh, uiOwner)
    talentsFrame:RegisterCallback("TalentButtonAcquired", ScheduleRefresh, uiOwner)
    EventRegistry:RegisterCallback("TalentFrameBase.ButtonsUpdated", ScheduleRefresh, uiOwner)
    EventRegistry:RegisterCallback("TalentDisplay.TooltipCreated", OnTooltipCreated, uiOwner)
    ScheduleRefresh()
end

local function OnAddonLoaded(self, _, loadedName)
    if loadedName == "Blizzard_PlayerSpells" then
        InstallHooks()
        ns:UnregisterEvent("ADDON_LOADED", self)
    end
end

function Talents:EnableUI()
    ns:RegisterEvent("PLAYER_REGEN_ENABLED", self, ScheduleRefresh)
    ns:RegisterEvent("PLAYER_REGEN_DISABLED", self, ScheduleRefresh)
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_PlayerSpells") then
        InstallHooks()
    else
        ns:RegisterEvent("ADDON_LOADED", self, OnAddonLoaded)
    end
    ScheduleRefresh()
end
