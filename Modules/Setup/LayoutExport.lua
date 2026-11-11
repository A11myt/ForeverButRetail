local addonName, ns = ...

-- Builds a Retail-style Edit Mode layout from Blizzard's own "Modern" preset (the Retail default
-- positions, which Forever still ships) and shows it as an import string.
local L = ns.L
local Setup = ns:GetModule("Setup")

local LAYOUT_NAME = "ForeverButRetail Retail"

local function FindModernPreset()
    if not (EditModePresetLayoutManager and EditModePresetLayoutManager.GetCopyOfPresetLayouts) then
        return nil
    end
    for _, layout in ipairs(EditModePresetLayoutManager:GetCopyOfPresetLayouts()) do
        if layout.layoutIndex == Enum.EditModePresetLayouts.Modern then
            return layout
        end
    end
end

local function SetSystemSetting(systems, system, systemIndex, setting, value)
    for _, info in ipairs(systems) do
        if info.system == system and info.systemIndex == systemIndex then
            for _, entry in ipairs(info.settings) do
                if entry.setting == setting then
                    entry.value = value
                    return
                end
            end
            table.insert(info.settings, { setting = setting, value = value })
            return
        end
    end
end

-- In Forever the "Modern" preset takes these systems' positions from globals that Camelot sets to
-- the classic arrangement (bars hang off the micro menu). Retail values come from
-- Blizzard_EditMode/Standard/EditModePresetLayoutConstants.lua; bars 2/3 are stacked explicitly
-- because Forever's automatic stacking puts bar 3 beside bar 2.
local RETAIL_ANCHORS = {
    { system = "ActionBar", index = "MainBar", point = "BOTTOM", relativeTo = "UIParent", relativePoint = "BOTTOM", x = 0, y = 45 },
    { system = "ActionBar", index = "Bar2", point = "BOTTOM", relativeTo = "MainActionBar", relativePoint = "TOP", x = 0, y = 5 },
    { system = "ActionBar", index = "Bar3", point = "BOTTOM", relativeTo = "MultiBarBottomLeft", relativePoint = "TOP", x = 0, y = 5 },
    { system = "StatusTrackingBar", index = "StatusTrackingBar1", point = "BOTTOM", relativeTo = "UIParent", relativePoint = "BOTTOM", x = 0, y = 2 },
    { system = "StatusTrackingBar", index = "StatusTrackingBar2", point = "BOTTOM", relativeTo = "MainStatusTrackingBarContainer", relativePoint = "TOP", x = 0, y = 3 },
    { system = "MicroMenu", point = "BOTTOMRIGHT", relativeTo = "UIParent", relativePoint = "BOTTOMRIGHT", x = -6, y = 4 },
    { system = "Bags", point = "BOTTOMRIGHT", relativeTo = "MicroMenuContainer", relativePoint = "TOPRIGHT", x = 0, y = 6 },
    -- Small bars sit on top of the bar stack (auras/stance left, pet right), like Retail.
    -- In Forever they are auto-stacked onto the main bar only, which overlaps bars 2/3.
    { system = "ActionBar", index = "StanceBar", point = "BOTTOMLEFT", relativeTo = "MultiBarBottomRight", relativePoint = "TOPLEFT", x = 0, y = 5 },
    { system = "ActionBar", index = "PossessActionBar", point = "BOTTOMLEFT", relativeTo = "MultiBarBottomRight", relativePoint = "TOPLEFT", x = 0, y = 5 },
    { system = "ActionBar", index = "PetActionBar", point = "BOTTOMRIGHT", relativeTo = "MultiBarBottomRight", relativePoint = "TOPRIGHT", x = 0, y = 5 },
    -- Cooldown manager above that row: utility, then essential, then buff icons (Retail order).
    { system = "CooldownViewer", index = "Utility", point = "BOTTOM", relativeTo = "MultiBarBottomRight", relativePoint = "TOP", x = 0, y = 45 },
    { system = "CooldownViewer", index = "Essential", point = "BOTTOM", relativeTo = "UtilityCooldownViewer", relativePoint = "TOP", x = 0, y = 6 },
    { system = "CooldownViewer", index = "BuffIcon", point = "BOTTOM", relativeTo = "EssentialCooldownViewer", relativePoint = "TOP", x = 0, y = 6 },
}

local SYSTEM_INDEX_ENUMS = {
    ActionBar = "EditModeActionBarSystemIndices",
    StatusTrackingBar = "EditModeStatusTrackingBarSystemIndices",
    CooldownViewer = "EditModeCooldownViewerSystemIndices",
}

local function FindSystem(systems, system, systemIndex)
    for _, info in ipairs(systems) do
        if info.system == system and info.systemIndex == systemIndex then
            return info
        end
    end
end

local function ApplyRetailAnchors(systems)
    for _, entry in ipairs(RETAIL_ANCHORS) do
        local system = Enum.EditModeSystem[entry.system]
        local index = entry.index and Enum[SYSTEM_INDEX_ENUMS[entry.system]][entry.index]
        local info = system and FindSystem(systems, system, index)
        if info then
            info.anchorInfo = {
                point = entry.point,
                relativeTo = entry.relativeTo,
                relativePoint = entry.relativePoint,
                offsetX = entry.x,
                offsetY = entry.y,
            }
            -- Not "default": otherwise Forever re-anchors it to its classic positions.
            info.isInDefaultPosition = false
        end
    end
end

-- Our look on top of the Retail positions: no stone bar background, no gryphons.
local function ApplyComfortTweaks(systems)
    ApplyRetailAnchors(systems)
    SetSystemSetting(systems, Enum.EditModeSystem.ActionBar, Enum.EditModeActionBarSystemIndices.MainBar,
        Enum.EditModeActionBarSetting.HideBarArt, 1)
    for _, capIndex in ipairs({ Enum.EditModeMainActionBarEndCapSystemIndices.EndCapLeft,
        Enum.EditModeMainActionBarEndCapSystemIndices.EndCapRight }) do
        SetSystemSetting(systems, Enum.EditModeSystem.MainActionBarEndCap, capIndex,
            Enum.EditModeMainActionBarEndCapSetting.Hidden, 1)
    end
end

function Setup:BuildRetailLayout(layoutType)
    local preset = FindModernPreset()
    if not preset then
        return nil
    end
    ApplyComfortTweaks(preset.systems)
    return {
        layoutName = LAYOUT_NAME,
        layoutType = layoutType or Enum.EditModeLayoutType.Account,
        systems = preset.systems,
    }
end

function Setup:BuildRetailLayoutString()
    local layout = self:BuildRetailLayout()
    if not (layout and C_EditMode and C_EditMode.ConvertLayoutInfoToString) then
        return nil
    end
    return C_EditMode.ConvertLayoutInfoToString(layout)
end

-- Automatic apply ------------------------------------------------------------------
-- Uses only the C API (SaveLayouts/SetActiveLayout) out of combat; the client then fires
-- EDIT_MODE_LAYOUTS_UPDATED and Blizzard's own (secure) handler moves the frames.

-- Bump when RETAIL_ANCHORS or tweaks change: every character gets the new version once.
-- Between versions the player's own Edit Mode changes to the layout are kept.
local LAYOUT_VERSION = 3

local function IsOurLayout(layout)
    return layout.layoutName and layout.layoutName:find("^ForeverButRetail Retail") ~= nil
end

local function CountLayoutsOfType(layouts, layoutType)
    local count = 0
    for _, layout in ipairs(layouts) do
        if layout.layoutType == layoutType then
            count = count + 1
        end
    end
    return count
end

-- Saved layouts without our old copies; returns the list and our existing layout (if any).
local function CollectSavedLayouts()
    local saved = C_EditMode.GetLayouts()
    local kept, ours = {}, nil
    for _, layout in ipairs(saved.layouts or {}) do
        if IsOurLayout(layout) then
            ours = ours or layout
        else
            table.insert(kept, layout)
        end
    end
    return kept, ours
end

local function ChooseLayoutType(kept, ours)
    if ours then
        return ours.layoutType
    end
    local max = Constants.EditModeConsts.EditModeMaxLayoutsPerType
    if CountLayoutsOfType(kept, Enum.EditModeLayoutType.Account) < max then
        return Enum.EditModeLayoutType.Account
    end
    if CountLayoutsOfType(kept, Enum.EditModeLayoutType.Character) < max then
        return Enum.EditModeLayoutType.Character
    end
end

-- Our account-wide layout already exists: a new character only switches to it, so changes the
-- user made in Edit Mode (on any character) are kept. Returns true if it was activated.
local function ActivateExistingAccountLayout(self)
    local saved = C_EditMode.GetLayouts()
    for index, layout in ipairs(saved.layouts or {}) do
        if IsOurLayout(layout) and layout.layoutType == Enum.EditModeLayoutType.Account then
            -- Layouts made before the account marker existed count as current.
            if self.db.layoutVersion == nil then
                self.db.layoutVersion = LAYOUT_VERSION
            end
            if self.db.layoutVersion ~= LAYOUT_VERSION then
                return false
            end
            C_EditMode.SetActiveLayout(#EditModePresetLayoutManager:GetCopyOfPresetLayouts() + index)
            return true
        end
    end
    return false
end

-- All layouts as Edit Mode counts them: presets first, then the saved ones.
local function GetAllLayouts()
    local all = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
    local saved = C_EditMode.GetLayouts()
    for _, layout in ipairs(saved.layouts or {}) do
        all[#all + 1] = layout
    end
    return all, saved.activeLayout
end

-- Name of the layout active before ours (for "restore previous layout"). Names, not indexes:
-- saving our layout can shift the indexes of the others.
local function RememberPreviousLayout(self)
    local all, active = GetAllLayouts()
    local layout = active and all[active]
    if layout and not IsOurLayout(layout) then
        self.charDB.previousLayout = layout.layoutName
    end
end

function Setup:RestorePreviousLayout()
    local name = self.charDB.previousLayout
    if not (name and C_EditMode and C_EditMode.SetActiveLayout) then
        return
    end
    if InCombatLockdown() then
        ns:Print(L["Setup_InCombat"])
        return
    end
    local all = GetAllLayouts()
    for index, layout in ipairs(all) do
        if layout.layoutName == name then
            -- Off as well, otherwise the next login would switch back to ours.
            self.db.autoLayout = false
            self.charDB.previousLayout = nil
            C_EditMode.SetActiveLayout(index)
            ns:Print(L["Setup_LayoutRestored"], name)
            return
        end
    end
    ns:Print(L["Setup_LayoutRestoreMissing"], name)
end

function Setup:ApplyRetailLayout(force)
    -- ElvUI & co. position the interface themselves (Core/Compat.lua).
    if ns:GetConflict("layout") then
        return
    end
    if not force and self.charDB.layoutVersion == LAYOUT_VERSION then
        return
    end
    if not (C_EditMode and C_EditMode.GetLayouts and C_EditMode.SaveLayouts and C_EditMode.SetActiveLayout) then
        return
    end
    if InCombatLockdown() then
        ns:RunOutOfCombat(function() Setup:ApplyRetailLayout(force) end, "Setup:ApplyLayout")
        return
    end
    RememberPreviousLayout(self)
    if not force and ActivateExistingAccountLayout(self) then
        self.charDB.layoutVersion = LAYOUT_VERSION
        return
    end

    local kept, ours = CollectSavedLayouts()
    local layoutType = ChooseLayoutType(kept, ours)
    local layout = layoutType and self:BuildRetailLayout(layoutType)
    if not layout then
        ns:Print(L["Setup_LayoutFull"])
        return
    end

    -- Same shape Blizzard saves: presets first, then the saved layouts; the index counts presets.
    local layouts = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
    for _, saved in ipairs(kept) do
        table.insert(layouts, saved)
    end
    table.insert(layouts, layout)
    local activeIndex = #layouts

    C_EditMode.SaveLayouts({ layouts = layouts, activeLayout = activeIndex })
    C_EditMode.SetActiveLayout(activeIndex)
    self.charDB.layoutVersion = LAYOUT_VERSION
    if layoutType == Enum.EditModeLayoutType.Account then
        self.db.layoutVersion = LAYOUT_VERSION
    end
    ns:Print(L["Setup_LayoutApplied"])
end

-- Window ----------------------------------------------------------------------

local function CreateLayoutWindow()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(520, 230)
    frame:SetPoint("CENTER", 0, 120)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()

    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.05, 0.05, 0.07, 0.92)

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetScript("OnClick", function() frame:Hide() end)

    local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -14)
    title:SetText(L["Setup_LayoutTitle"])

    local steps = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    steps:SetPoint("TOPLEFT", 20, -44)
    steps:SetWidth(480)
    steps:SetJustifyH("LEFT")
    steps:SetSpacing(3)
    steps:SetText(L["Setup_LayoutSteps"])

    local editBox = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    editBox:SetSize(470, 24)
    editBox:SetPoint("BOTTOM", 0, 24)
    editBox:SetAutoFocus(false)
    editBox:SetScript("OnEscapePressed", function() frame:Hide() end)
    -- Read-only: any typing restores the string, so the player can only select and copy.
    editBox:SetScript("OnTextChanged", function(self, userInput)
        if userInput and frame.layoutString then
            self:SetText(frame.layoutString)
            self:HighlightText()
        end
    end)
    editBox:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    frame.editBox = editBox
    return frame
end

function Setup:ShowLayoutWindow()
    local layoutString = self:BuildRetailLayoutString()
    if not layoutString then
        ns:Print(L["Setup_LayoutUnavailable"])
        return
    end
    self.layoutWindow = self.layoutWindow or CreateLayoutWindow()
    local frame = self.layoutWindow
    frame.layoutString = layoutString
    frame.editBox:SetText(layoutString)
    frame:Show()
    frame.editBox:SetFocus()
    frame.editBox:HighlightText()
end
