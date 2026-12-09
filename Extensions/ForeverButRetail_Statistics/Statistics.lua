local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Statistics like Retail's achievement statistics tab. Forever's achievement UI does not load for
-- camelot (like the Encounter Journal), so there is no GetStatistic data – we count ourselves from
-- the moment the extension is installed. Every value is kept per character and account-wide; the
-- window shows both columns. Honorable kills are the one value the client still knows in full
-- (GetPVPLifetimeStats), so that one is read live instead of counted.

local L = ns.L

local function CountKeys(tbl)
    local n = 0
    for _ in pairs(tbl) do
        n = n + 1
    end
    return n
end

local Statistics = ns:RegisterModule("Statistics", {
    defaults = {
        -- account-wide totals
        values = {}, -- [statKey] = number
        maxima = {}, -- [statKey] = number (largest single value, e.g. biggest purchase/hit)
        zones = {},  -- [zoneName] = true
        played = {}, -- [characterKey] = { name, class, level, total, levelTime } (Played.lua)
        playedExact = false,
    },
    charDefaults = {
        values = {},
        maxima = {},
        zones = {},
    },
    options = {
        { type = "header", label = "Statistics_HeaderGeneral" },
        { type = "button", label = "Statistics_BtnOpen", tooltip = "Statistics_BtnOpenTip", func = function(m) m:Toggle() end },
        { type = "header", label = "Statistics_HeaderPlayed" },
        { key = "playedExact", label = "Statistics_OptPlayedExact", tooltip = "Statistics_OptPlayedExactTip" },
        { type = "button", label = "Statistics_BtnPlayed", tooltip = "Statistics_BtnPlayedTip",
            func = function() ns:RunSlashCommand("played", "") end },
        { type = "header", label = "Statistics_HeaderData" },
        { type = "button", label = "Statistics_BtnClearChar", tooltip = "Statistics_BtnClearCharTip", confirm = true,
            func = function(m) m:ClearChar() end },
    },
})

-- Stat definitions: order and grouping of the window. kind: "money" shows a coin string, "number" a
-- plain count, "max" the largest single value (from maxima), "live" is read by fn() on the spot.
-- Every counted stat lands in both the character and the account table under its key.
Statistics.CATEGORIES = {
    { title = "Statistics_CatGold", stats = {
        { key = "questGold", label = "Statistics_QuestGold", kind = "money" },
        { key = "lootGold", label = "Statistics_LootGold", kind = "money" },
        { key = "vendorSpent", label = "Statistics_VendorSpent", kind = "money" },
        { key = "maxPurchase", label = "Statistics_MaxPurchase", kind = "max", money = true },
    } },
    { title = "Statistics_CatQuests", stats = {
        { key = "questsDone", label = "Statistics_QuestsDone", kind = "number" },
        { key = "zonesVisited", label = "Statistics_ZonesVisited", kind = "zones" },
        { key = "flightsTaken", label = "Statistics_FlightsTaken", kind = "number" },
        { key = "deaths", label = "Statistics_Deaths", kind = "number" },
    } },
    { title = "Statistics_CatCombat", stats = {
        { key = "levelsGained", label = "Statistics_LevelsGained", kind = "number" },
        { key = "honorKills", label = "Statistics_HonorKills", kind = "live",
            fn = function() return (GetPVPLifetimeStats and GetPVPLifetimeStats()) or 0 end },
    } },
    { title = "Statistics_CatGather", stats = {
        { key = "itemsLooted", label = "Statistics_ItemsLooted", kind = "number" },
    } },
}

-- Add amount to both the character and account total for a stat key.
function Statistics:Add(key, amount)
    if not (self.enabled and amount and amount > 0) then
        return
    end
    self.charDB.values[key] = (self.charDB.values[key] or 0) + amount
    self.db.values[key] = (self.db.values[key] or 0) + amount
    self:RefreshWindow()
end

-- Remember the largest single value for a stat (per character and account).
function Statistics:Max(key, amount)
    if not (self.enabled and amount and amount > 0) then
        return
    end
    if amount > (self.charDB.maxima[key] or 0) then
        self.charDB.maxima[key] = amount
    end
    if amount > (self.db.maxima[key] or 0) then
        self.db.maxima[key] = amount
    end
    self:RefreshWindow()
end

function Statistics:AddZone(name)
    if not (self.enabled and name and name ~= "") or ns:IsSecret(name) then
        return
    end
    self.charDB.zones[name] = true
    self.db.zones[name] = true
    self:RefreshWindow()
end

-- Reads: char value, account value for one stat (for the two columns).
function Statistics:GetValues(stat)
    if stat.kind == "live" then
        -- fn returns the character value and, for stats with hasAccount, the account value.
        local c, a = 0, nil
        if stat.fn then
            c, a = stat.fn()
        end
        if stat.duration then
            return c, a -- nil = not known yet, shown as "-"
        end
        return c or 0, a or c or 0
    elseif stat.kind == "zones" then
        return CountKeys(self.charDB.zones), CountKeys(self.db.zones)
    elseif stat.kind == "max" then
        return self.charDB.maxima[stat.key] or 0, self.db.maxima[stat.key] or 0
    end
    return self.charDB.values[stat.key] or 0, self.db.values[stat.key] or 0
end

function Statistics:ClearChar()
    wipe(self.charDB.values)
    wipe(self.charDB.maxima)
    wipe(self.charDB.zones)
    ns:Print(L["Statistics_ClearedChar"])
    self:RefreshWindow()
end

-- Event tracking ------------------------------------------------------------------------------

local function OnQuestTurnedIn(_, _, _, _, moneyReward)
    Statistics:Add("questsDone", 1)
    Statistics:Add("questGold", moneyReward)
end

-- Pulls a copper amount out of a money chat line in both locales (gold/silver/copper, Gold/Silber/Kupfer).
local function MoneyPart(text, a, b)
    return tonumber(text:match("(%d+)%s*" .. a) or (b and text:match("(%d+)%s*" .. b)) or 0) or 0
end
local function ParseMoney(text)
    if not text then
        return nil
    end
    local total = MoneyPart(text, "[Gg]old") * 10000
        + MoneyPart(text, "[Ss]ilver", "[Ss]ilber") * 100
        + MoneyPart(text, "[Cc]opper", "[Kk]upfer")
    return total > 0 and total or nil
end

local function OnMoneyLooted(_, _, text)
    -- CHAT_MSG_MONEY only fires for looted money; GetMoney deltas would also catch vendor sells.
    if type(text) ~= "string" or ns:IsSecret(text) then
        return
    end
    local copper = ParseMoney(text)
    if copper then
        Statistics:Add("lootGold", copper)
    end
end

-- Vendor spending: watch the money drop while a merchant window is open; the drop is a purchase or
-- repair. The largest single drop is the biggest purchase.
local merchantMoney
local function OnMerchantShow()
    merchantMoney = GetMoney and GetMoney()
end
local function OnMerchantClosed()
    merchantMoney = nil
end
local function OnPlayerMoney()
    if not merchantMoney then
        return
    end
    local now = GetMoney and GetMoney() or merchantMoney
    local spent = merchantMoney - now
    if spent > 0 then
        Statistics:Add("vendorSpent", spent)
        Statistics:Max("maxPurchase", spent)
    end
    merchantMoney = now
end

local function OnPlayerDead()
    Statistics:Add("deaths", 1)
end

local function OnLevelUp()
    Statistics:Add("levelsGained", 1)
end

local function OnZoneChanged()
    Statistics:AddZone(GetRealZoneText and GetRealZoneText() or nil)
end

-- CHAT_MSG_LOOT fires once per received item (quest items, gathering, drops). Only "you" lines.
-- Patterns come from the client's own (localized) global strings, so roll lines like "Ihr habt 'Gier'
-- ausgewählt" never count. Falls back to the plain English/German prefixes if the globals are missing.
local lootPatterns

local function FormatToPattern(fmt)
    local p = fmt:gsub("%%%d%$([sd])", "%%%1") -- positional "%1$s" -> "%s"
    p = p:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0") -- escape magic characters (not "%")
    p = p:gsub("%%s", ".+"):gsub("%%d", "%%d+")
    return "^" .. p .. "$"
end

local function LootPatterns()
    if lootPatterns then
        return lootPatterns
    end
    lootPatterns = {}
    for _, key in ipairs({ "LOOT_ITEM_SELF", "LOOT_ITEM_SELF_MULTIPLE", "LOOT_ITEM_PUSHED_SELF",
        "LOOT_ITEM_PUSHED_SELF_MULTIPLE", "LOOT_ITEM_CREATED_SELF", "LOOT_ITEM_CREATED_SELF_MULTIPLE" }) do
        local fmt = _G[key]
        if type(fmt) == "string" and fmt ~= "" then
            lootPatterns[#lootPatterns + 1] = FormatToPattern(fmt)
        end
    end
    if #lootPatterns == 0 then
        lootPatterns = { "^You receive", "^Ihr erhaltet" }
    end
    return lootPatterns
end

local function OnLoot(_, _, text)
    if type(text) ~= "string" or ns:IsSecret(text) then
        return
    end
    for _, pattern in ipairs(LootPatterns()) do
        if text:find(pattern) then
            Statistics:Add("itemsLooted", 1)
            return
        end
    end
end

-- Note: killing blows / biggest hit are deliberately NOT tracked – Forever restricts the combat log
-- (COMBAT_LOG_EVENT_UNFILTERED registration is forbidden/taints, see AGENTS.md), so no feature here
-- relies on it.

function Statistics:OnEnable()
    ns:RegisterEvent("QUEST_TURNED_IN", self, OnQuestTurnedIn)
    ns:RegisterEvent("CHAT_MSG_MONEY", self, OnMoneyLooted)
    ns:RegisterEvent("MERCHANT_SHOW", self, OnMerchantShow)
    ns:RegisterEvent("MERCHANT_CLOSED", self, OnMerchantClosed)
    ns:RegisterEvent("PLAYER_MONEY", self, OnPlayerMoney)
    ns:RegisterEvent("PLAYER_DEAD", self, OnPlayerDead)
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, OnLevelUp)
    ns:RegisterEvent("ZONE_CHANGED_NEW_AREA", self, OnZoneChanged)
    ns:RegisterEvent("CHAT_MSG_LOOT", self, OnLoot)
    -- Flights: count takeoffs (same hook the FlightTimer uses, kept independent).
    if not self.taxiHooked and type(TakeTaxiNode) == "function" then
        self.taxiHooked = true
        ns:Hook("TakeTaxiNode", function()
            Statistics:Add("flightsTaken", 1)
        end)
    end
    OnZoneChanged()
    self:EnablePlayed()
end

function Statistics:OnDisable()
    self:HideWindow()
    self:DisablePlayed()
end

ns:RegisterSlashCommand("stats", function()
    Statistics:Toggle()
end)
