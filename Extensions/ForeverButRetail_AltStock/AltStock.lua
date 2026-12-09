local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Alt stock: remembers per character how many of each item sit in bags, bank, mail and on the body, and
-- lists them on item tooltips (TooltipDataProcessor post call, extra lines only). Own clean-room
-- snapshot in the account DB (db.chars["Name-Realm"]); counts are plain {itemID = count} maps.
-- Bank and mail only exist server-side while open, so they are scanned when the bank/mailbox is open and
-- the last snapshot is kept. Camelot bank = purchased tabs (Enum.BagIndex.CharacterBankTab_1..9,
-- Blizzard_UIPanels_Game/Camelot/BankFrame.lua); the warband bank (AccountBankTab_*) is stored once per
-- account.

local L = ns.L

local AltStock = ns:RegisterModule("AltStock", {
    defaults = {
        includeCurrent = true,
        allRealms = false,
        chars = {},
        warband = {},
    },
    options = {
        { type = "header", label = "AltStock_Header" },
        { key = "includeCurrent", label = "AltStock_OptCurrent", tooltip = "AltStock_OptCurrentTip" },
        { key = "allRealms", label = "AltStock_OptRealms", tooltip = "AltStock_OptRealmsTip" },
        { type = "button", label = "AltStock_OptForget", tooltip = "AltStock_OptForgetTip",
            func = function() ns:RunSlashCommand("alts", "") end },
    },
})

local BAG_FIRST, BAG_LAST = 0, 5            -- backpack, Bag_1..4, ReagentBag (0 slots if missing)
local BANK_FIRST, BANK_LAST = 6, 14         -- CharacterBankTab_1..9
local WARBAND_FIRST, WARBAND_LAST = 15, 23  -- AccountBankTab_1..9
local EQUIP_FIRST, EQUIP_LAST = 1, 19
local MAIL_ATTACHMENTS = 16                 -- ATTACHMENTS_MAX_RECEIVE (Blizzard_MailFrame)

local LINE_COLOR = { 0.6, 0.8, 1 }

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function PlayerKey()
    return ns:GetCharacterKey()
end

local function CharEntry()
    local key, name, realm = PlayerKey()
    if not key then
        return nil
    end
    local chars = AltStock.db.chars
    local entry = chars[key]
    if not entry and chars[name .. "-"] then
        entry, chars[name .. "-"] = chars[name .. "-"], nil -- old key from an empty realm name
        chars[key] = entry
    end
    if not entry then
        entry = { name = name, realm = realm }
        chars[key] = entry
    end
    local _, class = UnitClass("player")
    entry.class = Plain(class) or entry.class
    entry.faction = Plain(UnitFactionGroup("player")) or entry.faction
    return entry
end

-- ---------------------------------------------------------------------------------------------------
-- Scans
-- ---------------------------------------------------------------------------------------------------
local function ScanContainers(first, last)
    local counts = {}
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then
        return counts
    end
    for bag = first, last do
        local slots = Plain(C_Container.GetContainerNumSlots(bag)) or 0
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            local id = info and Plain(info.itemID)
            if id then
                counts[id] = (counts[id] or 0) + (Plain(info.stackCount) or 1)
            end
        end
    end
    return counts
end

local function ScanEquipped()
    local counts = {}
    for slot = EQUIP_FIRST, EQUIP_LAST do
        local id = Plain(GetInventoryItemID("player", slot))
        if id then
            counts[id] = (counts[id] or 0) + 1
        end
    end
    return counts
end

local function ScanMail()
    local counts = {}
    if not (GetInboxNumItems and GetInboxItem) then
        return counts
    end
    local numItems = Plain(GetInboxNumItems()) or 0
    for index = 1, numItems do
        for attachment = 1, MAIL_ATTACHMENTS do
            -- 7th return isCurrency: then id is a currency ID, not an item (would show up on a random item).
            local _, id, _, count, _, _, isCurrency = GetInboxItem(index, attachment)
            id = Plain(id)
            if id and not Plain(isCurrency) then
                counts[id] = (counts[id] or 0) + (Plain(count) or 1)
            end
        end
    end
    return counts
end

local bankOpen, mailOpen = false, false

local function ScanBags()
    local entry = CharEntry()
    if entry then
        entry.bags = ScanContainers(BAG_FIRST, BAG_LAST)
        entry.equip = ScanEquipped()
    end
end

local function ScanBank()
    local entry = CharEntry()
    if not (entry and bankOpen) then
        return
    end
    entry.bank = ScanContainers(BANK_FIRST, BANK_LAST)
    local warband = ScanContainers(WARBAND_FIRST, WARBAND_LAST)
    -- Overwrite whenever the warband bank is viewable, also with an empty result (items taken out).
    local canView = C_Bank and C_Bank.CanViewBank and Enum.BankType and Enum.BankType.Account
        and C_Bank.CanViewBank(Enum.BankType.Account)
    if canView or next(warband) then
        AltStock.db.warband = warband
    end
end

local function OnBagUpdate()
    ScanBags()
    if bankOpen then
        ScanBank()
    end
end

local function OnBankOpened()
    bankOpen = true
    ScanBank()
end

-- No scan here: after closing, the bank tabs may already read as empty and would wipe the snapshot.
local function OnBankClosed()
    bankOpen = false
end

local function OnMailShow()
    mailOpen = true
end

local function OnMailUpdate()
    local entry = mailOpen and CharEntry()
    if entry then
        entry.mail = ScanMail()
    end
end

local function OnMailClosed()
    mailOpen = false
end

-- ---------------------------------------------------------------------------------------------------
-- Tooltip
-- ---------------------------------------------------------------------------------------------------
local PARTS = {
    { field = "bags", label = "AltStock_Bags" },
    { field = "bank", label = "AltStock_Bank" },
    { field = "mail", label = "AltStock_Mail" },
    { field = "equip", label = "AltStock_Equipped" },
}

local function CountFor(entry, itemID)
    local total, parts = 0, {}
    for _, part in ipairs(PARTS) do
        local n = entry[part.field] and entry[part.field][itemID]
        if n and n > 0 then
            total = total + n
            parts[#parts + 1] = ("%s %d"):format(L[part.label], n)
        end
    end
    return total, parts
end

local function ClassColor(class)
    local color = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if color then
        return color.r, color.g, color.b
    end
    return 1, 1, 1
end

local function CollectRows(itemID)
    local currentKey, _, currentRealm = PlayerKey()
    local db = AltStock.db
    local rows = {}
    for key, entry in pairs(db.chars) do
        local skip = (key == currentKey and not db.includeCurrent)
            or (not db.allRealms and entry.realm ~= currentRealm)
        if not skip then
            local total, parts = CountFor(entry, itemID)
            if total > 0 then
                local label = entry.name or key
                if db.allRealms and entry.realm ~= currentRealm then
                    label = key
                end
                rows[#rows + 1] = { label = label, class = entry.class, total = total, parts = parts }
            end
        end
    end
    table.sort(rows, function(a, b)
        if a.total ~= b.total then
            return a.total > b.total
        end
        return a.label < b.label
    end)
    return rows
end

local function OnItemTooltip(tooltip, data)
    if not AltStock.enabled or (tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip) then
        return
    end
    local itemID = data and Plain(data.id)
    if not itemID then
        return
    end
    local rows = CollectRows(itemID)
    local warband = AltStock.db.warband and AltStock.db.warband[itemID]
    if #rows == 0 and not warband then
        return
    end
    tooltip:AddLine(" ")
    local sum = 0
    for _, row in ipairs(rows) do
        local r, g, b = ClassColor(row.class)
        tooltip:AddDoubleLine(row.label, ("%d |cffaaaaaa(%s)|r"):format(row.total, table.concat(row.parts, ", ")),
            r, g, b, LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3])
        sum = sum + row.total
    end
    if warband then
        tooltip:AddDoubleLine(L["AltStock_Warband"], tostring(warband),
            LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3], LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3])
        sum = sum + warband
    end
    if #rows + (warband and 1 or 0) > 1 then
        tooltip:AddDoubleLine(L["AltStock_Total"], tostring(sum), 1, 0.82, 0, 1, 0.82, 0)
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Slash: /fbr alts [forget <name>]
-- ---------------------------------------------------------------------------------------------------
local function OnSlash(args)
    local cmd, rest = (args or ""):match("^(%S*)%s*(.-)%s*$")
    local chars = AltStock.db.chars
    if cmd == "forget" and rest ~= "" then
        local wanted = rest:lower()
        for key, entry in pairs(chars) do
            if key:lower() == wanted or (entry.name and entry.name:lower() == wanted) then
                chars[key] = nil
                ns:Print(L["AltStock_Forgot"]:format(key))
                return
            end
        end
        ns:Print(L["AltStock_NotFound"]:format(rest))
        return
    end
    local names = {}
    for key in pairs(chars) do
        names[#names + 1] = key
    end
    table.sort(names)
    ns:Print(L["AltStock_List"]:format(#names > 0 and table.concat(names, ", ") or "-"))
end

local installed = false

function AltStock:OnEnable()
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnBagUpdate)
    ns:RegisterEvent("BAG_UPDATE_DELAYED", self, OnBagUpdate)
    ns:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", self, OnBagUpdate)
    ns:RegisterEvent("BANKFRAME_OPENED", self, OnBankOpened)
    ns:RegisterEvent("BANKFRAME_CLOSED", self, OnBankClosed)
    ns:RegisterEvent("PLAYERBANKSLOTS_CHANGED", self, OnBagUpdate)
    ns:RegisterEvent("MAIL_SHOW", self, OnMailShow)
    ns:RegisterEvent("MAIL_INBOX_UPDATE", self, OnMailUpdate)
    ns:RegisterEvent("MAIL_CLOSED", self, OnMailClosed)
    ns:RegisterSlashCommand("alts", OnSlash)
    if IsLoggedIn and IsLoggedIn() then
        ScanBags()
    end
    if installed or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType) then
        return
    end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        ns:SafeCall(OnItemTooltip, tooltip, data)
    end)
end

function AltStock:OnDisable()
    -- Post calls cannot be removed; OnItemTooltip checks AltStock.enabled.
    bankOpen, mailOpen = false, false
end
