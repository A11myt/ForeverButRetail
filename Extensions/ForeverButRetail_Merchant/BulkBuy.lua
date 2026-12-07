local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Buy more than one stack at once. Blizzard's shift-click dialog stops at one stack
-- (GetMerchantItemMaxStack, MerchantItemButton_BuyMultipleStacks in Mainline/MerchantFrame.lua). Ours
-- replaces it for gold-priced items (any amount up to bag space and gold) and buys stack by stack with
-- BuyMerchantItem, the same call Blizzard's dialog makes. Gold prices only (no tokens or refund prompts).

local L = ns.L
local Merchant = ns:GetModule("Merchant")

local BUY_STEP = 0.2
local LAST_BAG = 5 -- backpack + 4 bags + reagent bag

local dialog
local run -- running purchase { index, itemID, left, chunk }

local function Money(copper)
    return GetMoneyString and GetMoneyString(copper, true) or tostring(copper)
end

-- Items that still fit: free slots of bags that take this item, plus the rest of unfinished stacks.
local function BagRoom(itemID, stackSize)
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then
        return 0
    end
    local family = C_Item.GetItemFamily and C_Item.GetItemFamily(itemID) or 0
    local room = 0
    for bag = 0, LAST_BAG do
        local free, bagFamily = C_Container.GetContainerNumFreeSlots(bag)
        if free and free > 0 and (not bagFamily or bagFamily == 0 or bit.band(family or 0, bagFamily) > 0) then
            room = room + free * stackSize
        end
        for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemID == itemID and (info.stackCount or 0) < stackSize then
                room = room + stackSize - info.stackCount
            end
        end
    end
    return room
end

-- What one purchase may contain, or nil when this item is not for the bulk dialog.
local function Offer(button)
    local index = button:GetID()
    if not (C_MerchantFrame and C_MerchantFrame.GetItemInfo and GetMerchantItemID) then
        return nil
    end
    local info = C_MerchantFrame.GetItemInfo(index)
    local itemID = GetMerchantItemID(index)
    if not (info and itemID and info.isPurchasable and info.price and info.price > 0) then
        return nil
    end
    if info.hasExtendedCost or button.extendedCost or button.showNonrefundablePrompt then
        return nil
    end
    local bundle = math.max(info.stackCount or 1, 1)
    local chunk = math.max(GetMerchantItemMaxStack(index) or 1, 1)
    local stackSize = (C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(itemID)) or chunk
    local perItem = info.price / bundle
    local max = math.min(BagRoom(itemID, math.max(stackSize, 1)), math.floor(GetMoney() / perItem))
    if info.numAvailable and info.numAvailable >= 0 then
        max = math.min(max, info.numAvailable * bundle)
    end
    max = math.floor(max / bundle) * bundle
    return { index = index, itemID = itemID, name = info.name, texture = info.texture, bundle = bundle,
        chunk = math.max(math.floor(chunk / bundle) * bundle, bundle), perItem = perItem, max = max }
end

local function BuyNext()
    if not (run and MerchantFrame and MerchantFrame:IsShown()) then
        run = nil
        return
    end
    -- The list may have changed (page, buyback tab): only buy while the slot still sells this item.
    if GetMerchantItemID(run.index) ~= run.itemID or run.left <= 0 then
        run = nil
        return
    end
    local count = math.min(run.left, run.chunk)
    BuyMerchantItem(run.index, count)
    run.left = run.left - count
    if run.left > 0 then
        C_Timer.After(BUY_STEP, BuyNext)
    else
        run = nil
    end
end

local function Amount()
    local offer = dialog.offer
    local n = tonumber(dialog.edit:GetText()) or 0
    n = math.floor(math.min(n, offer.max) / offer.bundle) * offer.bundle
    return math.max(n, 0)
end

local function UpdatePrice()
    local n = Amount()
    dialog.price:SetText(L["Merchant_BulkPrice"]:format(n, Money(math.floor(n * dialog.offer.perItem + 0.5))))
    dialog.buy:SetEnabled(n > 0 and not run)
end

local function Confirm()
    local n = Amount()
    if n > 0 and not run then
        local offer = dialog.offer
        run = { index = offer.index, itemID = offer.itemID, left = n, chunk = offer.chunk }
        BuyNext()
    end
    dialog:Hide()
end

local function CreateDialog()
    local frame = ns:CreateWindow({ title = L["Merchant_BulkTitle"], width = 320, height = 150 })
    frame:SetFrameStrata("DIALOG")
    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(28, 28)
    frame.icon:SetPoint("TOPLEFT", 16, -34)
    frame.name = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.name:SetPoint("LEFT", frame.icon, "RIGHT", 8, 0)
    frame.name:SetPoint("RIGHT", -16, 0)
    frame.name:SetJustifyH("LEFT")
    frame.name:SetWordWrap(false)

    local edit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    edit:SetSize(70, 20)
    edit:SetPoint("TOPLEFT", 24, -72)
    edit:SetAutoFocus(true)
    edit:SetNumeric(true)
    edit:SetMaxLetters(5)
    edit:SetScript("OnTextChanged", UpdatePrice)
    edit:SetScript("OnEnterPressed", Confirm)
    edit:SetScript("OnEscapePressed", function() frame:Hide() end)
    frame.edit = edit

    frame.maxText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.maxText:SetPoint("LEFT", edit, "RIGHT", 8, 0)

    local maxButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    maxButton:SetSize(60, 22)
    maxButton:SetPoint("TOPRIGHT", -16, -71)
    maxButton:SetText(L["Merchant_BulkMax"])
    maxButton:SetScript("OnClick", function()
        edit:SetText(tostring(frame.offer.max))
    end)

    frame.price = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.price:SetPoint("TOPLEFT", 16, -100)
    frame.price:SetPoint("RIGHT", -16, 0)
    frame.price:SetJustifyH("LEFT")

    local buy = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    buy:SetSize(100, 22)
    buy:SetPoint("BOTTOM", 0, 12)
    buy:SetText(L["Merchant_BulkBuy"])
    buy:SetScript("OnClick", Confirm)
    frame.buy = buy
    return frame
end

local function Open(button, offer)
    dialog = dialog or CreateDialog()
    dialog.offer = offer
    dialog.icon:SetTexture(offer.texture)
    dialog.name:SetText(offer.name or ("#" .. offer.itemID))
    dialog.maxText:SetText(L["Merchant_BulkMaxText"]:format(offer.max))
    dialog:ClearAllPoints()
    dialog:SetPoint("BOTTOMLEFT", button, "TOPLEFT", 0, 4)
    dialog:Show()
    dialog.edit:SetText(tostring(math.min(offer.chunk, offer.max)))
    dialog.edit:HighlightText()
    UpdatePrice()
end

local function IsMerchantButton(owner)
    local name = owner and owner.GetName and owner:GetName()
    return name and name:match("^MerchantItem%d+ItemButton$") and MerchantFrame and MerchantFrame:IsShown()
        and MerchantFrame.selectedTab == 1
end

-- Runs after Blizzard opened its stack dialog (whoever opened it: Blizzard's shift-click or another
-- add-on's). For a merchant item with a gold price ours replaces it, so any amount can be typed.
local function OnStackSplitOpened(owner)
    if not (Merchant.enabled and Merchant.db.bulkBuy) or InCombatLockdown() then
        return
    end
    if not (IsMerchantButton(owner) and StackSplitFrame:IsShown()) then
        return
    end
    local offer = Offer(owner)
    if offer and offer.max > 0 then
        StackSplitFrame:Hide()
        Open(owner, offer)
    end
end

local hooked = false

local function Hook()
    if hooked or not (StackSplitFrame and StackSplitFrame.OpenStackSplitFrame) then
        return
    end
    hooked = true
    hooksecurefunc(StackSplitFrame, "OpenStackSplitFrame", function(_, _, owner)
        ns:SafeCall(OnStackSplitOpened, owner)
    end)
end

-- Own owner table: the Merchant module already uses MERCHANT_SHOW/CLOSED with itself as owner.
local events = {}
Hook()
ns:RegisterEvent("MERCHANT_SHOW", events, Hook)
ns:RegisterEvent("MERCHANT_CLOSED", events, function()
    run = nil
    if dialog then
        dialog:Hide()
    end
end)
