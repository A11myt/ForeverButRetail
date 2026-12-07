local addonName, ns = ...

-- Shared, account-wide item database (base helper). Every module funnels equippable items it sees here
-- via ns:RecordItem; modules read rich data back via ns:GetItemData / ns:ForEachItem. Stored in the
-- account SavedVariables (ForeverButRetailDB.itemDB), loaded once. Only the user's OWN encountered items
-- across all characters are collected – no scraping, no copied data. Entries use short keys to stay small:
--   itemDB[itemID] = { n=name, i=icon, q=quality, il=itemLevel, loc=equipLoc, ml=minLevel, s=source, z=zone }

local GetItemInfo = C_Item and C_Item.GetItemInfo -- the global GetItemInfo is gone in Forever

local db
local pending = {} -- itemIDs whose name/quality/ilvl are not cached yet (resolved on GET_ITEM_INFO_RECEIVED)
-- Bumped on every new item and every late name fill, so consumers can key caches/indexes on it
-- instead of walking the whole database to notice changes.
local version = 0

function ns:GetItemDBVersion()
    return version
end

local function DB()
    if not db and ForeverButRetailDB then
        ForeverButRetailDB.itemDB = ForeverButRetailDB.itemDB or {}
        db = ForeverButRetailDB.itemDB
    end
    return db
end

-- Record/enrich one equippable item (by link or id). Returns true if it was equippable gear.
function ns:RecordItem(itemOrLink, source, zone)
    local store = DB()
    if not (store and itemOrLink and C_Item and C_Item.GetItemInfoInstant) then
        return false
    end
    local itemID, _, _, equipLoc, icon = C_Item.GetItemInfoInstant(itemOrLink)
    if not itemID or not equipLoc or equipLoc == "" then
        return false -- not equippable gear (potions, mats, quest items): keep the DB gear-focused
    end
    local e = store[itemID]
    if e and e.n then
        return true -- already fully recorded; cheap fast-path for repeated tooltips
    end
    if not e then
        e = {}
        store[itemID] = e
        version = version + 1
    end
    e.loc = equipLoc
    e.i = e.i or icon
    e.s = e.s or source
    if zone and zone ~= "" then
        e.z = e.z or zone
    end
    local name, _, quality, ilvl, minLevel = GetItemInfo(itemOrLink)
    if name then
        e.n, e.q, e.il, e.ml = name, quality, ilvl, minLevel
        pending[itemID] = nil
        version = version + 1
    else
        pending[itemID] = true
    end
    return true
end

-- Live sightings (store) win over the static seed (ns.itemSeed, Core/ItemSeed.lua): richer, player-owned.
function ns:GetItemData(itemID)
    if not itemID then
        return nil
    end
    local store = DB()
    if store and store[itemID] then
        return store[itemID]
    end
    return ns.itemSeed and ns.itemSeed[itemID] or nil
end

function ns:ForEachItem(cb)
    local store = DB()
    if store then
        for id, e in pairs(store) do
            cb(id, e)
        end
    end
    if ns.itemSeed then
        for id, e in pairs(ns.itemSeed) do
            if not (store and store[id]) then
                cb(id, e)
            end
        end
    end
end

-- Count of items in the database (for the self-test / status). Seed + live, de-duplicated.
local countCache, countVersion
function ns:GetItemDBCount()
    if countVersion == version and countCache then
        return countCache
    end
    local store, n = DB(), 0
    if store then
        for _ in pairs(store) do n = n + 1 end
    end
    if ns.itemSeed then
        for id in pairs(ns.itemSeed) do
            if not (store and store[id]) then n = n + 1 end
        end
    end
    countCache, countVersion = n, version
    return n
end

-- ---------------------------------------------------------------------------------------------------
-- Capture funnel: the player's own gear across all characters (worn, bags, vendor). More to come as
-- modules funnel their own sightings (loot, quest rewards, journal) through ns:RecordItem too.
-- ---------------------------------------------------------------------------------------------------
local owner = {}

local function ScanEquipped()
    if not GetInventoryItemLink then
        return
    end
    for slotID = 1, 19 do
        local link = GetInventoryItemLink("player", slotID)
        if link then
            ns:RecordItem(link, "worn")
        end
    end
end

local function ScanBags()
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemLink) then
        return
    end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, (C_Container.GetContainerNumSlots(bag) or 0) do
            local link = C_Container.GetContainerItemLink(bag, slot)
            if link then
                ns:RecordItem(link, "bag")
            end
        end
    end
end

local function ScanMerchant()
    if not (GetMerchantNumItems and GetMerchantItemLink) then
        return
    end
    for i = 1, (GetMerchantNumItems() or 0) do
        local link = GetMerchantItemLink(i)
        if link then
            ns:RecordItem(link, "vendor")
        end
    end
end

-- Warm the client's item cache for the static seed so modules (GearAdvisor) can read stats/score the
-- items before you ever loot them. Throttled in small batches; the client caches to disk, so after the
-- first session this is near-instant. GET_ITEM_INFO_RECEIVED then lets consumers refresh themselves.
local function WarmSeed()
    if not (ns.itemSeed and C_Item and C_Item.RequestLoadItemDataByID) then
        return
    end
    local ids = {}
    for id in pairs(ns.itemSeed) do ids[#ids + 1] = id end
    local i = 1
    local function step()
        local stop = math.min(i + 30, #ids)
        while i <= stop do
            ns:SafeCall(C_Item.RequestLoadItemDataByID, ids[i])
            i = i + 1
        end
        if i <= #ids and C_Timer and C_Timer.After then
            C_Timer.After(1, step)
        end
    end
    step()
end

ns:RegisterEvent("PLAYER_LOGIN", owner, function()
    ns:SafeCall(ScanEquipped)
    ns:SafeCall(ScanBags)
    -- Delay the warm so it never competes with the login rush.
    if C_Timer and C_Timer.After then
        C_Timer.After(8, WarmSeed)
    end
end)
ns:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", owner, ScanEquipped)
ns:RegisterEvent("BAG_UPDATE_DELAYED", owner, ScanBags)
ns:RegisterEvent("MERCHANT_SHOW", owner, ScanMerchant)
ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", owner, function(_, _, itemID)
    if not (itemID and pending[itemID]) then
        return
    end
    local store = DB()
    local e = store and store[itemID]
    if e then
        local name, _, quality, ilvl, minLevel = GetItemInfo(itemID)
        if name then
            e.n, e.q, e.il, e.ml = name, quality, ilvl, minLevel
            pending[itemID] = nil
            version = version + 1
        end
    end
end)

-- Every item tooltip you view = an item your client knows → record it. This captures items from chat
-- links, the auction house, inspect, guild bank, quest frames – anywhere a tooltip shows. The fast-path
-- in RecordItem keeps repeated hovering cheap.
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(_, data)
        if data and data.id then
            ns:SafeCall(ns.RecordItem, ns, data.id, "tooltip")
        end
    end)
end

-- Auction house: capture the items from a search/browse, and from a FULL scan (ReplicateItems – what
-- Auctionator & co. run), which dumps thousands of items at once. Full scan is processed in small batches
-- across frames so it never hitches. Registrations are pcall-guarded so an unknown event can't break the
-- rest of the capture.
local function CaptureBrowse()
    if not (C_AuctionHouse and C_AuctionHouse.GetBrowseResults) then
        return
    end
    for _, r in ipairs(C_AuctionHouse.GetBrowseResults() or {}) do
        local id = r.itemKey and r.itemKey.itemID
        if id then
            ns:RecordItem(id, "auction")
        end
    end
end

local replicateIndex, replicateRunning
local function ProcessReplicateBatch()
    if not (C_AuctionHouse and C_AuctionHouse.GetNumReplicateItems and C_AuctionHouse.GetReplicateItemLink) then
        return
    end
    local n = C_AuctionHouse.GetNumReplicateItems() or 0
    local stop = math.min(replicateIndex + 200, n)
    while replicateIndex < stop do
        local link = C_AuctionHouse.GetReplicateItemLink(replicateIndex)
        if link then
            ns:RecordItem(link, "auction")
        end
        replicateIndex = replicateIndex + 1
    end
    if replicateIndex < n and C_Timer and C_Timer.After then
        C_Timer.After(0, function() -- continue next frame
            if not ns:SafeCall(ProcessReplicateBatch) then
                replicateRunning = false
            end
        end)
    else
        replicateRunning = false
    end
end

pcall(function()
    ns:RegisterEvent("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", owner, function()
        ns:SafeCall(CaptureBrowse)
    end)
end)
pcall(function()
    ns:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE", owner, function()
        -- A repeated event during a running batch chain only restarts the index, no second chain.
        replicateIndex = 0
        if not replicateRunning then
            replicateRunning = true
            if not ns:SafeCall(ProcessReplicateBatch) then
                replicateRunning = false
            end
        end
    end)
end)
