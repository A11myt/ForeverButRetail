local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Library books: where the 40 rare books are (Data/Books.lua), which ones this character already has,
-- a waypoint to the nearest missing one, and pins on the world map. Clean-room, own data and code.
--
-- "Found" per character: set automatically when a book's item is in the bags (confirmed or guessed ID),
-- kept after donating (the item is gone then), and toggled by hand in the window (right-click).
-- Item IDs are learned: a new item that shows up in the bags while the player stands at a book spot is
-- taken as that book's ID (db.learned, account-wide). Donations are read from the milestone quests.

local L = ns.L

local Library = ns:RegisterModule("Library", {
    defaults = {
        learned = {},         -- [bookKey] = itemID seen in game at the book's spot
        showMapPins = true,
        onlyMissing = false,  -- map pins and window: hide books this character has
        minimapButton = true,
        minimapAngle = 165,
    },
    charDefaults = {
        found = {},           -- [bookKey] = true
    },
    options = {
        { type = "header", label = "Library_HeaderGeneral" },
        { type = "button", label = "Library_BtnOpen", tooltip = "Library_BtnOpenTip", func = function(m) m:Toggle() end },
        { key = "showMapPins", label = "Library_OptMapPins", tooltip = "Library_OptMapPinsTip" },
        { key = "onlyMissing", label = "Library_OptOnlyMissing", tooltip = "Library_OptOnlyMissingTip" },
        { key = "minimapButton", label = "Library_OptMinimap", tooltip = "Library_OptMinimapTip" },
        { type = "button", label = "Library_BtnNext", tooltip = "Library_BtnNextTip",
            func = function() ns:RunSlashCommand("books", "next") end },
    },
})

local LEARN_RADIUS = 0.04 -- map units around a spot where a new bag item counts as that book
local BOOK_ICON = "Interface\\Icons\\INV_Misc_Book_09"
Library.ICON = BOOK_ICON

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

-- ---------------------------------------------------------------------------------------------------
-- Book data helpers
-- ---------------------------------------------------------------------------------------------------
function Library:GetBook(key)
    if not self.byKey then
        self.byKey = {}
        for _, book in ipairs(self.BOOKS) do
            self.byKey[book.key] = book
        end
    end
    return self.byKey[key]
end

-- Learned ID first (seen in game), else the unconfirmed guess from the data file.
function Library:ItemID(book)
    return self.db.learned[book.key] or book.id
end

-- Localized item name once the client knows the item; the English title until then.
function Library:BookName(book)
    local id = self:ItemID(book)
    if id and C_Item and C_Item.GetItemNameByID then
        local name = Plain(C_Item.GetItemNameByID(id))
        if name and name ~= "" then
            return name
        end
        -- Ask once per ID: a wrong guessed ID never loads and must not loop the refresh.
        self.requested = self.requested or {}
        if C_Item.RequestLoadItemDataByID and not self.requested[id] then
            self.requested[id] = true
            C_Item.RequestLoadItemDataByID(id)
        end
    end
    return book.title
end

function Library:IsFound(book)
    return self.charDB.found[book.key] and true or false
end

-- One of the two alternative books counts for the other as well.
function Library:IsCovered(book)
    if self:IsFound(book) then
        return true
    end
    local alt = self.ALTERNATIVES[book.key]
    return alt and self.charDB.found[alt] and true or false
end

function Library:CountFound()
    local n = 0
    for _, book in ipairs(self.BOOKS) do
        if self:IsFound(book) then
            n = n + 1
        end
    end
    return n
end

function Library:MilestoneDone(milestone)
    if not (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) then
        return false
    end
    return Plain(C_QuestLog.IsQuestFlaggedCompleted(milestone.quest)) and true or false
end

function Library:ZoneName(mapID)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    return (info and Plain(info.name)) or ("#" .. mapID)
end

function Library:SetFound(key, found)
    self.charDB.found[key] = found and true or nil
    self:RefreshAll()
end

-- ---------------------------------------------------------------------------------------------------
-- Bags: detect books and learn item IDs
-- ---------------------------------------------------------------------------------------------------
local lastBag -- [itemID] = count from the previous scan (nil before the first)

local function ScanBags()
    local counts = {}
    if not (C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo) then
        return counts
    end
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    for bag = 0, last do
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

local function PlayerPosition()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then
        return nil
    end
    local mapID = Plain(C_Map.GetBestMapForUnit("player"))
    if not mapID then
        return nil
    end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then
        return nil
    end
    local x, y = pos:GetXY()
    x, y = Plain(x), Plain(y)
    if not (x and y) then
        return nil
    end
    return mapID, x, y
end

-- Player position on a given map (also works for a parent map of the one the player is on).
local function PositionOn(mapID)
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then
        return nil
    end
    local x, y = pos:GetXY()
    return Plain(x), Plain(y)
end

-- The not-yet-learned book whose spot the player is standing at. Spots are checked on the player's map and
-- its parents (caves and Blackrock Mountain have their own maps). Several unlearned books at the same spot
-- (Tower of Azora) = ambiguous, nothing is learned; those need the guessed ID or the hand toggle.
local function BookAtPlayer()
    local mapID = PlayerPosition()
    local match
    for _ = 1, 3 do
        if not mapID then
            break
        end
        local px, py = PositionOn(mapID)
        if px and py then
            for _, book in ipairs(Library.BOOKS) do
                if not Library.db.learned[book.key] then
                    for _, spot in ipairs(book.spots) do
                        local dx, dy = spot[2] - px, spot[3] - py
                        if spot[1] == mapID and dx * dx + dy * dy <= LEARN_RADIUS * LEARN_RADIUS then
                            if match and match ~= book then
                                return nil
                            end
                            match = book
                        end
                    end
                end
            end
        end
        if match then
            return match
        end
        local info = C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
        mapID = info and Plain(info.parentMapID)
    end
    return nil
end

local function IsKnownBookID(itemID)
    for _, book in ipairs(Library.BOOKS) do
        if Library:ItemID(book) == itemID then
            return true
        end
    end
    return false
end

local function OnBagsChanged()
    local counts = ScanBags()
    local changed = false
    -- Learn: exactly one new item ID while standing at a book spot.
    if lastBag then
        local newID, newCount = nil, 0
        for id in pairs(counts) do
            if not lastBag[id] then
                newID, newCount = id, newCount + 1
            end
        end
        if newCount == 1 and not IsKnownBookID(newID) then
            local book = BookAtPlayer()
            if book then
                Library.db.learned[book.key] = newID
                ns:Print(L["Library_Learned"], Library:BookName(book))
                changed = true
            end
        end
    end
    lastBag = counts
    -- Mark books in the bags as found for this character.
    for _, book in ipairs(Library.BOOKS) do
        local id = Library:ItemID(book)
        if id and counts[id] and not Library.charDB.found[book.key] then
            Library.charDB.found[book.key] = true
            ns:Print(L["Library_Found"], Library:BookName(book), Library:CountFound(), #Library.BOOKS)
            changed = true
        end
    end
    if changed then
        Library:RefreshAll()
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Waypoints
-- ---------------------------------------------------------------------------------------------------
local function WorldPos(mapID, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then
        return nil
    end
    local ok, continent, pos = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(x, y))
    if not (ok and continent and pos) then
        return nil
    end
    local wx, wy = pos:GetXY()
    return Plain(continent), Plain(wx), Plain(wy)
end

-- Distance from the player to a spot in world yards, or nil if on another continent / unknown.
local function DistanceTo(spot)
    local mapID, px, py = PlayerPosition()
    if not mapID then
        return nil
    end
    local c1, x1, y1 = WorldPos(mapID, px, py)
    local c2, x2, y2 = WorldPos(spot[1], spot[2], spot[3])
    if not (c1 and c2 and x1 and x2) or c1 ~= c2 then
        return nil
    end
    return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end

-- Nearest spot of a book (books with two spawns).
function Library:NearestSpot(book)
    local best, bestDist = book.spots[1], nil
    for _, spot in ipairs(book.spots) do
        local d = DistanceTo(spot)
        if d and (not bestDist or d < bestDist) then
            best, bestDist = spot, d
        end
    end
    return best, bestDist
end

function Library:SetWaypoint(book, spot)
    spot = spot or self:NearestSpot(book)
    if not (C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then
        ns:Print(L["Library_NoWaypoint"], self:ZoneName(spot[1]))
        return
    end
    if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(spot[1]) then
        ns:Print(L["Library_NoWaypoint"], self:ZoneName(spot[1]))
        return
    end
    C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(spot[1], spot[2], spot[3]))
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
    ns:Print(L["Library_WaypointSet"], self:BookName(book), self:ZoneName(spot[1]), spot[2] * 100, spot[3] * 100)
end

-- Nearest missing book on the player's continent.
function Library:NextMissing()
    local bestBook, bestSpot, bestDist
    for _, book in ipairs(self.BOOKS) do
        if not self:IsCovered(book) then
            local spot, d = self:NearestSpot(book)
            if d and (not bestDist or d < bestDist) then
                bestBook, bestSpot, bestDist = book, spot, d
            end
        end
    end
    return bestBook, bestSpot
end

function Library:WaypointNext()
    local book, spot = self:NextMissing()
    if book then
        self:SetWaypoint(book, spot)
    else
        ns:Print(L["Library_NoneNearby"])
    end
end

function Library:WaypointLibrarian()
    local faction = Plain(UnitFactionGroup("player"))
    local librarian = self.LIBRARIANS[faction or ""] or self.LIBRARIANS.Alliance
    self:SetWaypoint({ title = librarian.name, spots = { librarian.spot } }, librarian.spot)
end

-- ---------------------------------------------------------------------------------------------------
-- Minimap button, refresh, enable/disable
-- ---------------------------------------------------------------------------------------------------
local MINIMAP_BUTTON = {
    title = L["Library_Title"],
    lines = { L["Library_MinimapClick"] },
    onClick = function() Library:Toggle() end,
    setIcon = function(icon) icon:SetTexture(BOOK_ICON) end,
    iconBackground = true,
    getAngle = function() return Library.db.minimapAngle end,
    setAngle = function(angle) Library.db.minimapAngle = angle end,
}

function Library:UpdateMinimapButton()
    if ns.SetMinimapButtonShown then
        ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton and true or false)
    end
end

function Library:RefreshAll()
    if self.RefreshWindow then
        self:RefreshWindow()
    end
    if self.Map then
        self.Map:Refresh()
    end
end

function Library:OnEnable()
    lastBag = nil
    ns:RegisterEvent("BAG_UPDATE_DELAYED", self, OnBagsChanged)
    ns:RegisterEvent("QUEST_TURNED_IN", self, function() Library:RefreshAll() end)
    -- Localized book names arrive asynchronously; only the open window needs them right away.
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", self, function(_, _, itemID, success)
        if success and Plain(itemID) and IsKnownBookID(itemID) then
            Library:RefreshWindow()
        end
    end)
    OnBagsChanged()
    if self.Map then
        self.Map:Enable()
    end
    self:UpdateMinimapButton()
end

function Library:OnDisable()
    if self.Map then
        self.Map:Disable()
    end
    if self.HideWindow then
        self:HideWindow()
    end
    self:UpdateMinimapButton()
end

function Library:OnOptionChanged()
    self:UpdateMinimapButton()
    self:RefreshAll()
end

-- /fbr books [next|librarian|check]
ns:RegisterSlashCommand("books", function(args)
    local cmd = (args or ""):lower():match("^(%S*)")
    if not Library.enabled then
        ns:Print(L["Library_Disabled"])
    elseif cmd == "next" then
        Library:WaypointNext()
    elseif cmd == "librarian" then
        Library:WaypointLibrarian()
    elseif cmd == "check" then
        -- Shows what each item ID resolves to, so the guessed IDs can be confirmed.
        for _, book in ipairs(Library.BOOKS) do
            local id = Library:ItemID(book)
            if id then
                local name = C_Item and C_Item.GetItemNameByID and Plain(C_Item.GetItemNameByID(id))
                ns:Print("%s: %d -> %s%s", book.title, id, name or "?",
                    Library.db.learned[book.key] and " (ok)" or "")
            end
        end
    else
        Library:Toggle()
    end
end)
