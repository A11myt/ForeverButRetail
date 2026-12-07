local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Retail-style price comfort on item tooltips via Blizzard's TooltipDataProcessor post call
-- (Blizzard_SharedXMLGame): vendor sell value, total value for a full stack, and how many the
-- player carries in their bags. Only extra lines are added – no anchoring or Blizzard overrides.
-- The item id comes from the tooltip data (TooltipUtil.GetItemTooltipData -> data.id); prices and
-- counts from C_Item.* (Forever has no global GetItemInfo). Secret values are skipped.

local L = ns.L

local PriceTip = ns:RegisterModule("PriceTip", {
    defaults = {
        showSell = true,
        showStack = true,
        showBags = true,
    },
    options = {
        { type = "header", label = "PriceTip_Header" },
        { key = "showSell", label = "PriceTip_OptSell", tooltip = "PriceTip_OptSellTip" },
        { key = "showStack", label = "PriceTip_OptStack", tooltip = "PriceTip_OptStackTip" },
        { key = "showBags", label = "PriceTip_OptBags", tooltip = "PriceTip_OptBagsTip" },
    },
})

local VALUE_COLOR = { 1, 0.82, 0 }

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

-- Coin string with the coin icons: Blizzard's GetMoneyString (SharedXML; Forever has no global
-- GetCoinTextureString), else g/s/c text.
local function Money(copper)
    if GetMoneyString then
        return GetMoneyString(copper, true)
    end
    local gold = math.floor(copper / 10000)
    local silver = math.floor((copper % 10000) / 100)
    local bronze = copper % 100
    local parts = {}
    if gold > 0 then
        parts[#parts + 1] = gold .. "g"
    end
    if silver > 0 or gold > 0 then
        parts[#parts + 1] = silver .. "s"
    end
    parts[#parts + 1] = bronze .. "c"
    return table.concat(parts, " ")
end

-- Blizzard prints the sell price itself when the tooltip data carries a SellPrice line
-- (TooltipDataRules.SellPrice) – then our own line would be a duplicate.
local function HasBlizzardSellLine(data)
    local sellType = Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
    if not (sellType and data and type(data.lines) == "table") then
        return false
    end
    for _, line in ipairs(data.lines) do
        if line.type == sellType and Plain(line.price) then
            return true
        end
    end
    return false
end

local function OnItemTooltip(tooltip, data)
    if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then
        return
    end
    if not PriceTip.enabled then
        return
    end
    local itemID = data and Plain(data.id)
    if not itemID or not C_Item or not C_Item.GetItemInfo then
        return
    end

    -- itemStackCount = 8th return, sellPrice = 11th return of C_Item.GetItemInfo.
    local stackCount = select(8, C_Item.GetItemInfo(itemID))
    local sellPrice = select(11, C_Item.GetItemInfo(itemID))
    stackCount = Plain(stackCount)
    sellPrice = Plain(sellPrice)

    if PriceTip.db.showSell and sellPrice and sellPrice > 0 then
        if not HasBlizzardSellLine(data) then
            tooltip:AddDoubleLine(L["PriceTip_Sell"], Money(sellPrice),
                VALUE_COLOR[1], VALUE_COLOR[2], VALUE_COLOR[3], 1, 1, 1)
        end

        if PriceTip.db.showStack and stackCount and stackCount > 1 then
            tooltip:AddDoubleLine(L["PriceTip_Stack"]:format(stackCount), Money(sellPrice * stackCount),
                VALUE_COLOR[1], VALUE_COLOR[2], VALUE_COLOR[3], 1, 1, 1)
        end
    end

    if PriceTip.db.showBags and C_Item.GetItemCount then
        local count = Plain(C_Item.GetItemCount(itemID))
        if count and count > 0 then
            tooltip:AddLine(L["PriceTip_Bags"]:format(count), VALUE_COLOR[1], VALUE_COLOR[2], VALUE_COLOR[3])
        end
    end
end

local installed = false

function PriceTip:OnEnable()
    if installed or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType) then
        return
    end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        ns:SafeCall(OnItemTooltip, tooltip, data)
    end)
end

function PriceTip:OnDisable()
    -- Post calls cannot be removed; they check PriceTip.enabled.
end
