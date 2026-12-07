local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Upgrade line in item tooltips via Blizzard's TooltipDataProcessor (the same entry point the Tooltips
-- extension uses). Compares the item with the equipped gear in its slot. Works anywhere a tooltip
-- shows an item: bags, vendor, quest rewards, chat links. Only adds a line – nothing is overwritten.

local L = ns.L
local GearAdvisor = ns:GetModule("GearAdvisor")

local GREEN = { 0.1, 1, 0.1 }
local GREY = { 0.6, 0.6, 0.6 }
local NUM_EQUIP_SLOTS = 19

-- True if this item (by item ID) is already worn, so we do not advise an upgrade on your own gear.
-- Compared by ID, not by link string: the tooltip's link can differ from the inventory link for the
-- same worn item.
local function IsEquipped(link)
    if not (GetInventoryItemLink and C_Item and C_Item.GetItemInfoInstant) then
        return false
    end
    local candidateID = C_Item.GetItemInfoInstant(link)
    if not candidateID then
        return false
    end
    for slotID = 1, NUM_EQUIP_SLOTS do
        local equippedLink = GetInventoryItemLink("player", slotID)
        if equippedLink and C_Item.GetItemInfoInstant(equippedLink) == candidateID then
            return true
        end
    end
    return false
end

local function OnItemTooltip(tooltip, data)
    if not (tooltip == GameTooltip or tooltip == ItemRefTooltip) then
        return
    end
    if not (GearAdvisor.enabled and GearAdvisor.db.tooltip) then
        return
    end
    local link = data and data.hyperlink
    if not link then
        link = select(2, tooltip:GetItem())
    end
    if not link or ns:IsSecret(link) or IsEquipped(link) then
        return
    end
    local delta, isEmpty = GearAdvisor:CompareToEquipped(link)
    if delta == nil then
        return
    end
    local minUpgrade = GearAdvisor.db.minUpgrade or 1
    if isEmpty then
        tooltip:AddLine(L["GearAdvisor_TipUpgradeEmpty"], GREEN[1], GREEN[2], GREEN[3])
    elseif delta >= minUpgrade then
        tooltip:AddLine(L["GearAdvisor_TipUpgrade"]:format(math.floor(delta + 0.5)), GREEN[1], GREEN[2], GREEN[3])
    elseif delta <= -minUpgrade then
        tooltip:AddLine(L["GearAdvisor_TipWorse"], GREY[1], GREY[2], GREY[3])
    end
end

local installed = false

function GearAdvisor:InstallTooltip()
    if installed or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum and Enum.TooltipDataType) then
        return
    end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        ns:SafeCall(OnItemTooltip, tooltip, data)
    end)
end
