local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Retail tooltip comfort via Blizzard's TooltipDataProcessor post calls (Blizzard_SharedXMLGame):
-- class colour for players (name + health bar GameTooltip.StatusBar), the unit's target, and the
-- item level on equipment when the tooltip has none. Only colours and extra lines – no anchoring
-- or Blizzard function changes. Secret values (instances, combat) are skipped.

local L = ns.L

local Tooltips = ns:RegisterModule("Tooltips", {
    defaults = {
        classColor = true,
        target = true,
        itemLevel = true,
    },
    options = {
        { type = "header", label = "Tooltips_HeaderUnits" },
        { key = "classColor", label = "Tooltips_OptClassColor", tooltip = "Tooltips_OptClassColorTip" },
        { key = "target", label = "Tooltips_OptTarget", tooltip = "Tooltips_OptTargetTip" },
        { type = "header", label = "Tooltips_HeaderItems" },
        { key = "itemLevel", label = "Tooltips_OptItemLevel", tooltip = "Tooltips_OptItemLevelTip" },
    },
})

local TARGET_COLOR = { 1, 0.82, 0 }
local SKIPPED_EQUIP_LOCS = {
    INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_AMMO = true,
    INVTYPE_BODY = true, INVTYPE_TABARD = true,
}

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

-- Class colour of the player in GameTooltip right now (re-applied after Blizzard recolours the bar).
local barColor

local function GetClassColor(unit)
    if not UnitIsPlayer(unit) then
        return nil
    end
    local classFile = Plain(select(2, UnitClass(unit)))
    local color = classFile and C_ClassColor and C_ClassColor.GetClassColor(classFile)
    return color
end

local function ColorName(tooltip, unit)
    local color = GetClassColor(unit)
    if not color then
        return
    end
    local nameLine = _G[tooltip:GetName() .. "TextLeft1"]
    if nameLine then
        nameLine:SetTextColor(color.r, color.g, color.b)
    end
    -- HealthBar_OnValueChanged turns the bar green again on every health change; the hook below
    -- re-applies this colour (cleared with the next unit).
    barColor = color
    if tooltip.StatusBar then
        tooltip.StatusBar:SetStatusBarColor(color.r, color.g, color.b)
    end
end

local function AddTarget(tooltip, unit)
    local targetUnit = unit .. "target"
    if not UnitExists(targetUnit) then
        return
    end
    local text
    local isMe = UnitIsUnit(targetUnit, "player")
    -- Secret when unit comparison is restricted (instances, combat): then just show the name.
    if not ns:IsSecret(isMe) and isMe then
        text = "|cffff4040" .. L["Tooltips_TargetYou"] .. "|r"
    else
        local name = Plain(UnitName(targetUnit))
        if not name then
            return
        end
        local color = GetClassColor(targetUnit)
        text = color and color:WrapTextInColorCode(name) or name
    end
    tooltip:AddLine(L["Tooltips_Target"]:format(text), TARGET_COLOR[1], TARGET_COLOR[2], TARGET_COLOR[3])
end

local function OnUnitTooltip(tooltip)
    if tooltip ~= GameTooltip then
        return
    end
    barColor = nil
    -- TipTac, ElvUI & co. style tooltips themselves (Core/Compat.lua).
    if not Tooltips.enabled or ns:GetConflict("tooltips") then
        return
    end
    local _, unit = tooltip:GetUnit()
    unit = Plain(unit)
    if not unit or not UnitExists(unit) then
        return
    end
    if Tooltips.db.classColor then
        ColorName(tooltip, unit)
    end
    if Tooltips.db.target then
        AddTarget(tooltip, unit)
    end
end

-- True if one of the tooltip's lines already shows the item level text.
local function HasItemLevelLine(tooltip, level)
    local wanted = type(ITEM_LEVEL) == "string" and ITEM_LEVEL:format(level) or L["Tooltips_ItemLevel"]:format(level)
    for index = 2, math.min(tooltip:NumLines(), 6) do
        local line = _G[tooltip:GetName() .. "TextLeft" .. index]
        local text = line and Plain(line:GetText())
        if text and text:find(wanted, 1, true) then
            return true
        end
    end
    return false
end

local function OnItemTooltip(tooltip)
    if not (tooltip == GameTooltip or tooltip == ItemRefTooltip) or not (Tooltips.enabled and Tooltips.db.itemLevel) then
        return
    end
    local _, link = tooltip:GetItem()
    link = Plain(link)
    if not link or not C_Item.GetItemInfoInstant then
        return
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    if not equipLoc or equipLoc == "" or SKIPPED_EQUIP_LOCS[equipLoc] or equipLoc:find("^INVTYPE_NON_EQUIP") then
        return
    end
    local level = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
    if level and level > 1 and not HasItemLevelLine(tooltip, level) then
        tooltip:AddLine(L["Tooltips_ItemLevel"]:format(level), TARGET_COLOR[1], TARGET_COLOR[2], TARGET_COLOR[3])
    end
end

local installed = false

function Tooltips:OnEnable()
    if installed or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType) then
        return
    end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        ns:SafeCall(OnUnitTooltip, tooltip)
    end)
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip)
        ns:SafeCall(OnItemTooltip, tooltip)
    end)
    -- Only the colour is set here; the value can be secret and is never read.
    if HealthBar_OnValueChanged then
        hooksecurefunc("HealthBar_OnValueChanged", function(bar)
            if barColor and bar == GameTooltip.StatusBar and Tooltips.enabled and Tooltips.db.classColor then
                bar:SetStatusBarColor(barColor.r, barColor.g, barColor.b)
            end
        end)
    end
    GameTooltip:HookScript("OnTooltipCleared", function()
        barColor = nil
    end)
end

function Tooltips:OnDisable()
    -- Post calls cannot be removed; they check Tooltips.enabled.
end
