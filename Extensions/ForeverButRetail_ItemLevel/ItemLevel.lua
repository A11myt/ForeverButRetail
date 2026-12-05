local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Item level on equipment buttons like Retail. One hook on Blizzard's SetItemButtonQuality, which the
-- character frame (Camelot/PaperDollFrame.lua), bags (Mainline/ContainerFrame.lua) and bank
-- (Mainline/BankFrameTemplates.lua) all call with the item; other item buttons (loot, mail, tooltip) are skipped.

local L = ns.L

local ItemLevel = ns:RegisterModule("ItemLevel", {
    defaults = {
        character = true,
        average = true,
        bags = true,
        qualityColor = true,
    },
    options = {
        { type = "header", label = "ItemLevel_HeaderShow" },
        { key = "character", label = "ItemLevel_OptCharacter", tooltip = "ItemLevel_OptCharacterTip" },
        { key = "average", label = "ItemLevel_OptAverage", tooltip = "ItemLevel_OptAverageTip" },
        { key = "bags", label = "ItemLevel_OptBags", tooltip = "ItemLevel_OptBagsTip" },
        { key = "qualityColor", label = "ItemLevel_OptQualityColor", tooltip = "ItemLevel_OptQualityColorTip" },
    },
})

-- Equip slots without a meaningful item level.
local SKIPPED_EQUIP_LOCS = {
    INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true,
    INVTYPE_BODY = true, INVTYPE_TABARD = true,
}

-- %w: also CharacterFinger0Slot / CharacterTrinket1Slot (bag slots match too, bags are skipped).
local function IsCharacterSlot(button)
    local name = button:GetName()
    return name ~= nil and name:match("^Character%w+Slot$") ~= nil
end

-- GetBagID exists on every ItemButton (ItemButtonMixin), so compare with the container button's own
-- method; bank buttons (BankPanelItemButtonMixin) have GetBankTabID.
local function IsBagOrBankButton(button)
    if button.GetBankTabID ~= nil then
        return true
    end
    return ContainerFrameItemButtonMixin ~= nil and button.GetBagID ~= nil
        and button.GetBagID == ContainerFrameItemButtonMixin.GetBagID
end

-- A button never changes its kind, so the name/mixin checks run once per button.
local settingCache = setmetatable({}, { __mode = "k" })

local function GetShownSetting(button)
    local setting = settingCache[button]
    if setting == nil then
        if IsCharacterSlot(button) then
            setting = "character"
        elseif IsBagOrBankButton(button) then
            setting = "bags"
        else
            setting = false
        end
        settingCache[button] = setting
    end
    return setting or nil
end

-- Item level of equippable gear, or nil.
local function GetEquipmentLevel(item)
    if not item or not C_Item.GetItemInfoInstant then
        return nil
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(item)
    if not equipLoc or equipLoc == "" or SKIPPED_EQUIP_LOCS[equipLoc] or equipLoc:find("^INVTYPE_NON_EQUIP") then
        return nil
    end
    local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(item)
    return level and level > 1 and level or nil
end

local function GetLabel(button)
    if not button.comfyItemLevel then
        local label = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        label:SetPoint("TOPLEFT", 2, -2)
        label:SetJustifyH("LEFT")
        button.comfyItemLevel = label
    end
    return button.comfyItemLevel
end

local function UpdateButton(button, quality, item)
    local setting = GetShownSetting(button)
    if not setting then
        return
    end
    local level = ItemLevel.enabled and ItemLevel.db[setting] and GetEquipmentLevel(item)
    if not level then
        if button.comfyItemLevel then
            button.comfyItemLevel:Hide()
        end
        return
    end
    local label = GetLabel(button)
    label:SetText(level)
    local r, g, b = 1, 1, 1
    if ItemLevel.db.qualityColor and quality and C_Item.GetItemQualityColor then
        r, g, b = C_Item.GetItemQualityColor(quality)
    end
    label:SetTextColor(r, g, b)
    label:Show()
end

-- Average item level like Retail, under "Level 25 Paladin" at the top of the character frame
-- (Forever only has it in the hidden CharacterStatsPane, Camelot/CharacterFrame.xml).
local average

local function GetAverageDisplay()
    if not GetAverageItemLevel then
        return nil
    end
    local overall, equipped = GetAverageItemLevel()
    local minLevel = C_PaperDollInfo and C_PaperDollInfo.GetMinItemLevel and C_PaperDollInfo.GetMinItemLevel()
    local shown = math.floor(math.max(minLevel or 0, equipped or 0))
    return shown > 0 and shown or nil, overall and math.floor(overall)
end

local function ShowAverageTooltip(frame)
    local shown, overall = GetAverageDisplay()
    GameTooltip:SetOwner(frame, "ANCHOR_RIGHT")
    GameTooltip:SetText(STAT_AVERAGE_ITEM_LEVEL or L["ItemLevel_Average"], 1, 1, 1)
    if overall and overall ~= shown then
        GameTooltip:AddLine(L["ItemLevel_AverageBags"]:format(overall), nil, nil, nil, true)
    end
    GameTooltip:Show()
end

local function CreateAverage()
    local host = PaperDollLevelInfo
    if not host then
        return nil
    end
    local frame = CreateFrame("Frame", nil, host)
    frame:SetSize(162, 29)
    frame:SetPoint("TOP", host, "BOTTOM", 0, -16)
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetAllPoints()
    if not ns:SetRetailAtlas(frame.bg, "UI-Character-Info-ItemLevel-Bounce") then
        frame.bg:SetAtlas("UI-Character-Info-ItemLevel-Bounce")
    end
    frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.label:SetPoint("BOTTOM", frame, "TOP", 0, 1)
    frame.label:SetText(STAT_AVERAGE_ITEM_LEVEL or L["ItemLevel_Average"])
    frame.value = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    frame.value:SetPoint("CENTER", 0, 1)
    frame:SetScript("OnEnter", ShowAverageTooltip)
    frame:SetScript("OnLeave", GameTooltip_Hide)
    return frame
end

local function UpdateAverage()
    local minPlayerLevel = MIN_PLAYER_LEVEL_FOR_ITEM_LEVEL_DISPLAY or 10
    local shown = ItemLevel.enabled and ItemLevel.db.average and UnitLevel("player") >= minPlayerLevel
        and GetAverageDisplay()
    if not shown then
        if average then
            average:Hide()
        end
        return
    end
    average = average or CreateAverage()
    if average then
        average.value:SetText(shown)
        average:Show()
    end
end

local function OnAverageEvent()
    if CharacterFrame and CharacterFrame:IsShown() then
        ns:SafeCall(UpdateAverage)
    end
end

local averageHooked = false
local function WatchCharacterFrame()
    if not CharacterFrame then
        return
    end
    if not averageHooked then
        averageHooked = true
        CharacterFrame:HookScript("OnShow", function()
            ns:SafeCall(UpdateAverage)
        end)
    end
    -- Events again on every enable: disabling the module unregisters all of its events.
    ns:RegisterEvent("PLAYER_AVG_ITEM_LEVEL_UPDATE", ItemLevel, OnAverageEvent)
    ns:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", ItemLevel, OnAverageEvent)
end

local hooked = false
-- Buttons seen by the hook with their last (quality, item), to redraw on option changes without
-- calling Blizzard's update functions (that would taint the bag and character frames).
local seen = setmetatable({}, { __mode = "k" })

function ItemLevel:OnEnable()
    if not hooked and SetItemButtonQuality then
        hooked = true
        hooksecurefunc("SetItemButtonQuality", function(button, quality, item)
            if button and button.GetName then
                local args = seen[button] or {}
                args[1], args[2] = quality, item
                seen[button] = args
                ns:SafeCall(UpdateButton, button, quality, item)
            end
        end)
    end
    WatchCharacterFrame()
    self:RefreshShown()
end

function ItemLevel:OnDisable()
    self:RefreshShown()
end

function ItemLevel:OnOptionChanged()
    self:RefreshShown()
end

-- Redraw our labels from the remembered values (enable, disable, option change).
function ItemLevel:RefreshShown()
    for button, args in pairs(seen) do
        ns:SafeCall(UpdateButton, button, args[1], args[2])
    end
    ns:SafeCall(UpdateAverage)
end
