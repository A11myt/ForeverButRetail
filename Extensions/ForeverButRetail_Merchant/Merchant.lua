local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Merchant and loot comfort like common Retail add-ons: repair (guild bank first), sell grey items,
-- loot everything at once. Only Blizzard's own actions are used (RepairAllItems, UseContainerItem
-- at an open merchant, LootSlot), the same a click would do.

local L = ns.L

local Merchant = ns:RegisterModule("Merchant", {
    defaults = {
        autoRepair = true,
        guildRepair = true,
        sellJunk = true,
        summary = true,
        fastLoot = true,
        lootIcons = true,
        restock = false,
        bulkBuy = true,
    },
    charDefaults = {
        restockList = {}, -- [itemID] = amount to keep in the bags (per character: reagents differ by class)
    },
    options = {
        { type = "header", label = "Merchant_HeaderMerchant" },
        { key = "autoRepair", label = "Merchant_OptRepair", tooltip = "Merchant_OptRepairTip" },
        { key = "guildRepair", label = "Merchant_OptGuildRepair", tooltip = "Merchant_OptGuildRepairTip", parent = "autoRepair" },
        { key = "sellJunk", label = "Merchant_OptSellJunk", tooltip = "Merchant_OptSellJunkTip" },
        { key = "summary", label = "Merchant_OptSummary", tooltip = "Merchant_OptSummaryTip" },
        { key = "bulkBuy", label = "Merchant_OptBulkBuy", tooltip = "Merchant_OptBulkBuyTip" },
        { key = "restock", label = "Merchant_OptRestock", tooltip = "Merchant_OptRestockTip" },
        { type = "button", label = "Merchant_OptRestockList", tooltip = "Merchant_OptRestockListTip",
            func = function() ns:RunSlashCommand("restock", "") end },
        { type = "header", label = "Merchant_HeaderLoot" },
        { key = "fastLoot", label = "Merchant_OptFastLoot", tooltip = "Merchant_OptFastLootTip" },
        { key = "lootIcons", label = "Merchant_OptLootIcons", tooltip = "Merchant_OptLootIconsTip" },
    },
})
-- lootIconBackup = previous values of LOOT_ICON_CVARS while the option is on (restored when off).

-- Blizzard's interact key icons (Options → Accessibility → "Interact Key Icons"): a loot/hand icon
-- over the nearest lootable corpse, herb or chest. Add-ons cannot draw effects on world objects, so
-- this client feature is the closest to Retail's loot sparkle.
local LOOT_ICON_CVARS = {
    softTargetInteract = "3",        -- Enum.SoftTargetEnableFlags.Any: also with mouse and keyboard
    SoftTargetIconInteract = "1",
    SoftTargetIconGameObject = "1",
}

local POOR = Enum and Enum.ItemQuality and Enum.ItemQuality.Poor or 0
-- Backpack + 4 bags + reagent bag.
local FIRST_BAG, LAST_BAG = 0, 5
-- The server drops sell requests that come too fast: a few items per step.
local SELL_BATCH, SELL_STEP = 10, 0.25
-- Guild repair is answered by the server; the own-gold fallback waits for it.
local GUILD_REPAIR_WAIT = 0.6

local merchantOpen = false

local function Money(copper)
    return GetMoneyString and GetMoneyString(copper, true) or tostring(copper)
end

local function Report(message, ...)
    if Merchant.db.summary then
        ns:Print(message, ...)
    end
end

-- Repair ---------------------------------------------------------------------------------------

local function RepairCost()
    if not (CanMerchantRepair and CanMerchantRepair()) then
        return 0
    end
    local cost, canRepair = GetRepairAllCost()
    return canRepair and cost or 0
end

local function RepairWithOwnGold()
    local cost = RepairCost()
    if not merchantOpen or cost <= 0 then
        return
    end
    if GetMoney() < cost then
        Report(L["Merchant_NoMoney"], Money(cost))
        return
    end
    RepairAllItems()
    Report(L["Merchant_Repaired"], Money(cost))
end

local function Repair()
    local cost = RepairCost()
    if cost <= 0 then
        return
    end
    local useGuild = Merchant.db.guildRepair and IsInGuild and IsInGuild()
        and CanGuildBankRepair and CanGuildBankRepair()
    if not useGuild then
        RepairWithOwnGold()
        return
    end
    RepairAllItems(true)
    -- Not enough guild funds or daily limit: something is still broken afterwards.
    ns:After(GUILD_REPAIR_WAIT, function()
        if RepairCost() < cost then
            Report(L["Merchant_RepairedGuild"], Money(cost - RepairCost()))
        end
        RepairWithOwnGold()
    end)
end

-- Sell grey items -------------------------------------------------------------------------------

local function FindJunk()
    local junk = {}
    for bag = FIRST_BAG, LAST_BAG do
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == POOR and not info.hasNoValue and not info.isLocked then
                junk[#junk + 1] = { bag = bag, slot = slot, itemID = info.itemID, count = info.stackCount or 1 }
            end
        end
    end
    return junk
end

local function SellPrice(item)
    local price = select(11, C_Item.GetItemInfo(item.itemID))
    return (price or 0) * item.count
end

local function SellBatch(junk, index, sold, earned)
    if not merchantOpen then
        return
    end
    local last = math.min(index + SELL_BATCH - 1, #junk)
    for i = index, last do
        local item = junk[i]
        -- Still the same item in that slot (the player may have moved things meanwhile).
        local info = C_Container.GetContainerItemInfo(item.bag, item.slot)
        if info and info.itemID == item.itemID and info.quality == POOR and not info.isLocked then
            earned = earned + SellPrice(item)
            sold = sold + 1
            C_Container.UseContainerItem(item.bag, item.slot)
        end
    end
    if last < #junk then
        ns:After(SELL_STEP, function()
            SellBatch(junk, last + 1, sold, earned)
        end)
    elseif sold > 0 then
        Report(L["Merchant_Sold"], sold, Money(earned))
    end
end

-- Restock (opt-in) -------------------------------------------------------------------------------
-- Tops the bags up to the amounts in charDB.restockList with BuyMerchantItem(index, quantity), the call
-- Blizzard's own split-stack purchase makes (Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua). Only
-- plain gold prices (no token/currency costs); never more than one max stack per call.

local BUY_STEP = 0.2
-- Running purchase (a plan reads the bag count before earlier purchases arrive: never two at once).
local restockRun = nil

local function MerchantIndexOf(itemID)
    for index = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        if GetMerchantItemID(index) == itemID then
            return index
        end
    end
    return nil
end

local function RestockPlan()
    local plan = {}
    if not (C_MerchantFrame and C_MerchantFrame.GetItemInfo and GetMerchantItemID and BuyMerchantItem) then
        return plan
    end
    local money = GetMoney()
    for itemID, target in pairs(Merchant.charDB.restockList) do
        local need = target - (C_Item.GetItemCount(itemID) or 0)
        local index = need > 0 and MerchantIndexOf(itemID)
        local info = index and C_MerchantFrame.GetItemInfo(index)
        if info and info.isPurchasable and not info.hasExtendedCost and info.price and info.price > 0 then
            -- Some vendors sell bundles (stackCount 5 = one click buys 5): buy whole bundles only, rounding
            -- the need up, then down again to what stock and gold allow (Blizzard's split uses the same steps).
            local bundle = math.max(info.stackCount or 1, 1)
            local perItem = info.price / bundle
            need = math.ceil(need / bundle) * bundle
            if info.numAvailable and info.numAvailable >= 0 then
                need = math.min(need, info.numAvailable * bundle)
            end
            need = math.floor(math.min(need, math.floor(money / perItem)) / bundle) * bundle
            if need > 0 then
                money = money - need * perItem
                plan[#plan + 1] = { index = index, itemID = itemID, count = need, perItem = perItem, bundle = bundle }
            end
        end
    end
    return plan
end

local function BuyStep(plan, step, bought, spent)
    if not merchantOpen or restockRun ~= plan then
        return
    end
    local entry = plan[step]
    if not entry then
        restockRun = nil
        if bought > 0 then
            Report(L["Merchant_Restocked"], bought, Money(math.floor(spent + 0.5)))
        end
        return
    end
    -- Merchant list may have changed (pages, buyback): check the slot still sells this item.
    if GetMerchantItemID(entry.index) == entry.itemID then
        local bundle = entry.bundle or 1
        local maxStack = math.max(math.floor((GetMerchantItemMaxStack(entry.index) or 1) / bundle) * bundle, bundle)
        local count = math.min(entry.count, maxStack)
        BuyMerchantItem(entry.index, count)
        entry.count = entry.count - count
        bought = bought + count
        spent = spent + entry.perItem * count
        if entry.count <= 0 then
            step = step + 1
        end
    else
        step = step + 1
    end
    ns:After(BUY_STEP, function()
        BuyStep(plan, step, bought, spent)
    end)
end

local function Restock()
    if restockRun then
        return
    end
    local plan = RestockPlan()
    if #plan > 0 then
        restockRun = plan
        BuyStep(plan, 1, 0, 0)
    end
end

local function ParseItemID(text)
    local id = text and (text:match("|Hitem:(%d+)") or text:match("item:(%d+)") or text:match("^(%d+)$"))
    return id and tonumber(id)
end

local function ItemLabel(itemID)
    local name = C_Item.GetItemInfo(itemID)
    return name or ("#" .. itemID)
end

-- /fbr restock                 list
-- /fbr restock <item> <amount> set (0 removes); <item> = shift-clicked link or item ID
local function OnRestockSlash(args)
    args = args or ""
    local list = Merchant.charDB.restockList
    local amount = tonumber(args:match("(%d+)%s*$") or "")
    local itemPart = args:match("^%s*(.-)%s+%d+%s*$")
    local itemID = itemPart and ParseItemID(itemPart)
    if itemID and amount then
        list[itemID] = amount > 0 and amount or nil
        ns:Print(L["Merchant_RestockSet"], ItemLabel(itemID), amount)
        if merchantOpen and Merchant.db.restock then
            Restock()
        end
        return
    end
    local parts = {}
    for id, target in pairs(list) do
        parts[#parts + 1] = ("%s ×%d"):format(ItemLabel(id), target)
    end
    table.sort(parts)
    ns:Print(L["Merchant_RestockList"], #parts > 0 and table.concat(parts, ", ") or "-")
    ns:Print(L["Merchant_RestockHelp"])
    if not Merchant.db.restock then
        ns:Print(L["Merchant_RestockOff"])
    end
end

-- Events ------------------------------------------------------------------------------------------

local function OnMerchantShow()
    merchantOpen = true
    if Merchant.db.sellJunk then
        local junk = FindJunk()
        if #junk > 0 then
            SellBatch(junk, 1, 0, 0)
        end
    end
    if Merchant.db.autoRepair then
        Repair()
    end
    if Merchant.db.restock then
        -- After repair so the repair bill is paid first and the money check below sees the rest.
        ns:After(GUILD_REPAIR_WAIT + 0.2, function()
            if merchantOpen then
                Restock()
            end
        end)
    end
end

local function OnMerchantClosed()
    merchantOpen = false
    restockRun = nil
end

-- Fast loot: with auto loot the default UI takes slot after slot; this takes all at once. Slots that
-- are locked (rolls, master loot) are left alone; bind-on-pickup still asks via Blizzard's popup.
local function OnLootReady(_, _, autoLoot)
    if not (Merchant.db.fastLoot and autoLoot) then
        return
    end
    for slot = GetNumLootItems(), 1, -1 do
        local _, _, _, _, _, locked = GetLootSlotInfo(slot)
        if not locked then
            LootSlot(slot)
        end
    end
end

-- Loot icons: on = remember the player's values once, then set ours; off = put theirs back.
local function ApplyLootIcons(on)
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then
        return
    end
    local db = Merchant.db
    if on then
        if not db.lootIconBackup then
            local backup = {}
            for name in pairs(LOOT_ICON_CVARS) do
                backup[name] = C_CVar.GetCVar(name)
            end
            db.lootIconBackup = backup
        end
        for name, value in pairs(LOOT_ICON_CVARS) do
            C_CVar.SetCVar(name, value)
        end
    elseif db.lootIconBackup then
        for name, value in pairs(db.lootIconBackup) do
            C_CVar.SetCVar(name, value)
        end
        db.lootIconBackup = nil
    end
end

local function UpdateLootIcons()
    local on = Merchant.enabled and Merchant.db.lootIcons
    ns:RunOutOfCombat(function() ApplyLootIcons(on) end, "MerchantLootIcons")
end

function Merchant:OnEnable()
    ns:RegisterEvent("MERCHANT_SHOW", self, OnMerchantShow)
    ns:RegisterEvent("MERCHANT_CLOSED", self, OnMerchantClosed)
    ns:RegisterEvent("LOOT_READY", self, OnLootReady)
    ns:RegisterSlashCommand("restock", OnRestockSlash)
    UpdateLootIcons()
end

function Merchant:OnDisable()
    merchantOpen = false
    restockRun = nil
    UpdateLootIcons()
end

function Merchant:OnOptionChanged(key)
    if key == "lootIcons" then
        UpdateLootIcons()
    end
end
