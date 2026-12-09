local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- A filterable Looking-For-Group browser (clean-room; no code from any other add-on). It reads the live
-- group-finder listings via the public C_LFGList API (the same data Blizzard's "eye" shows) and presents
-- them in its own window with Retail-style filters: category + activity/dungeon dropdowns, a free level
-- range, a language filter, exact role-need filtering and quick invite / request / whisper actions.
-- For solo players it runs a throttled /who alongside so their zone ("where are they") is shown.
-- It does not touch Blizzard's own group-finder frame.
-- Open with /fbr lfg, /fbr groupfinder or the minimap button.

local L = ns.L

-- Standard 5-man composition, used to decide whether a group still "needs" a role for the role filter.
local EXPECTED = { TANK = 1, HEALER = 1, DAMAGER = 3 }
local SEARCH_THROTTLE = 3
local WHO_THROTTLE = 3        -- seconds between background /who queries (server rate-limits these)
local WHO_STALE = 120         -- seconds a cached zone stays fresh before we re-query

local LFG = ns:RegisterModule("LFG", {
    defaults = {
        display = "all",         -- all | groups | players
        roleTank = false,
        roleHeal = false,
        roleDps = false,
        minLevel = 0,            -- 0 = no bound
        maxLevel = 0,            -- 0 = no bound
        -- Languages to search, as a set { deDE = true, enUS = true }. Empty = own client language + English.
        languages = {},
        showPlayerZone = true,   -- run a throttled /who to show solo players' zone
        sortMode = "group",      -- group | level | name
        minimapButton = true,
        minimapAngle = 190,
    },
    options = {
        { type = "header", label = "LFG_HeaderGeneral" },
        { key = "minimapButton", label = "LFG_OptMinimap", tooltip = "LFG_OptMinimapTip" },
        { key = "showPlayerZone", label = "LFG_OptPlayerZone", tooltip = "LFG_OptPlayerZoneTip" },
        { type = "button", label = "LFG_OptOpen", tooltip = "LFG_OptOpenTip", func = function(m) m:Toggle() end },
    },
})
ns.LFG = LFG

local MINIMAP_ICON = "Interface\\LFGFrame\\LFGIcon-Dungeon"

-- Friendly names for the language filter; falls back to the raw WowLocale code for anything unlisted.
local LANG_NAMES = {
    enUS = "English", enGB = "English", deDE = "Deutsch", frFR = "Français", esES = "Español",
    esMX = "Español", itIT = "Italiano", ptBR = "Português", ruRU = "Русский", koKR = "한국어",
    zhCN = "中文", zhTW = "中文", esAR = "Español",
}
function LFG:LanguageName(code)
    if not code or code == "" then return L["LFG_LangAll"] end
    return LANG_NAMES[code] or code
end

-- Language set for C_LFGList.Search. Retail passes exactly this shape ({ [WowLocale] = true }, see
-- C_LFGList.GetLanguageSearchFilter in Blizzard_GroupFinder/Mainline/LFGList.lua). With nil – what the
-- Vanilla-style browser sends – the server only returns listings in the client's own language, so a
-- German client never saw English groups (user 2026-11-28). Default: own language + English.
local function DefaultLanguages()
    local set = {}
    set[GetLocale()] = true
    set.enUS = true
    return set
end

function LFG:GetLanguageSet()
    local set = self.db.languages
    if type(set) ~= "table" or next(set) == nil then
        return DefaultLanguages()
    end
    return set
end

-- A fresh copy for Search, so nothing the client does to the table touches our saved settings.
function LFG:GetLanguageFilter()
    local copy = {}
    for code, on in pairs(self:GetLanguageSet()) do
        if on then copy[code] = true end
    end
    return copy
end

function LFG:IsLanguageOn(code)
    return self:GetLanguageSet()[code] and true or false
end

function LFG:ToggleLanguage(code)
    if type(self.db.languages) ~= "table" or next(self.db.languages) == nil then
        self.db.languages = DefaultLanguages()
    end
    local set = self.db.languages
    set[code] = (not set[code]) or nil
    if next(set) == nil then
        set[GetLocale()] = true -- never search with no language at all
    end
end

function LFG:SetAllLanguages()
    local set = {}
    for _, code in ipairs(self:GetLanguages()) do set[code] = true end
    set[GetLocale()] = true
    self.db.languages = set
end

-- Short label, e.g. "DE + EN"; "Any language" when everything offered is on.
function LFG:LanguageSummary()
    local codes, total = {}, #self:GetLanguages()
    for code, on in pairs(self:GetLanguageSet()) do
        if on then codes[#codes + 1] = code:sub(1, 2):upper() end
    end
    table.sort(codes)
    if total > 1 and #codes >= total then
        return L["LFG_LangAll"]
    end
    return table.concat(codes, " + ")
end

-- Checkbox menu (Blizzard's MenuUtil) to pick several languages; onChange runs after every toggle.
function LFG:OpenLanguageMenu(owner, onChange)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end
    MenuUtil.CreateContextMenu(owner, function(_, root)
        root:CreateTitle(L["LFG_Language"])
        local langs = self:GetLanguages()
        if #langs == 0 then
            langs = { GetLocale(), "enUS" }
        end
        for _, code in ipairs(langs) do
            root:CreateCheckbox(self:LanguageName(code), function() return self:IsLanguageOn(code) end,
                function()
                    self:ToggleLanguage(code)
                    if onChange then onChange() end
                end)
        end
        root:CreateButton(L["LFG_LangAll"], function()
            self:SetAllLanguages()
            if onChange then onChange() end
        end)
    end)
end

-- ---------------------------------------------------------------------------------------------------
-- Categories & activities (for the two dropdowns)
-- ---------------------------------------------------------------------------------------------------

-- Categories available on this realm: { { id = n, name = "Dungeons" }, ... }.
function LFG:GetCategories()
    local list = {}
    if not (C_LFGList and C_LFGList.GetAvailableCategories) then
        return list
    end
    for _, id in ipairs(C_LFGList.GetAvailableCategories() or {}) do
        local info = C_LFGList.GetLfgCategoryInfo and C_LFGList.GetLfgCategoryInfo(id)
        list[#list + 1] = { id = id, name = (info and info.name) or tostring(id) }
    end
    return list
end

-- Activity groups inside a category (Retail's second dropdown: specific dungeons/raids). Empty table
-- means the client offers no sub-grouping – we then just search the whole category.
function LFG:GetActivityGroups(categoryID)
    local list = {}
    if not (categoryID and C_LFGList and C_LFGList.GetAvailableActivityGroups) then
        return list
    end
    for _, gid in ipairs(C_LFGList.GetAvailableActivityGroups(categoryID, 0) or {}) do
        local name = C_LFGList.GetActivityGroupInfo and C_LFGList.GetActivityGroupInfo(gid)
        list[#list + 1] = { id = gid, name = name or tostring(gid) }
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- The activity IDs we hand to Search: narrowed to the chosen activity group, else the whole category.
local function ResolveActivityIDs(categoryID, activityGroupID)
    if categoryID and activityGroupID and C_LFGList and C_LFGList.GetAvailableActivities then
        local ids = C_LFGList.GetAvailableActivities(categoryID, activityGroupID, 0)
        if ids and #ids > 0 then
            return ids
        end
    end
    if type(LFGUtil_GetFilteredActivities) == "function" then
        return LFGUtil_GetFilteredActivities(categoryID) or {}
    end
    return {}
end

-- Available languages for the filter: { "enUS", "deDE", ... }. Empty when the client offers none.
function LFG:GetLanguages()
    if C_LFGList and C_LFGList.GetAvailableLanguageSearchFilter then
        return C_LFGList.GetAvailableLanguageSearchFilter() or {}
    end
    return {}
end

-- ---------------------------------------------------------------------------------------------------
-- Search
-- ---------------------------------------------------------------------------------------------------

-- Kick off a search for the selected category/activity (throttled). Results arrive via the search events.
function LFG:DoSearch()
    if not (C_LFGList and C_LFGList.Search) then
        return
    end
    local now = (GetTime and GetTime()) or 0
    if self.lastSearch and (now - self.lastSearch) < SEARCH_THROTTLE then
        return
    end
    local cats = self:GetCategories()
    if #cats == 0 then
        -- Categories are empty until the client has fetched availability from the server. Ask for it and
        -- wait for LFG_LIST_AVAILABILITY_UPDATE, which retries the search – do not hard-fail yet.
        if C_LFGList.RequestAvailableActivities then
            ns:SafeCall(C_LFGList.RequestAvailableActivities)
        end
        self.awaitCategories = true
        self.searching, self.searchFailed = true, false
        self:RefreshWindow()
        return
    end
    self.awaitCategories, self.categoriesReady = false, false
    self.categoryID = self.categoryID or cats[1].id
    self.lastSearch = now
    self.searching, self.searchFailed = true, false
    -- One unknown activity ID makes Blizzard's filter helper throw; without this the window would stay on
    -- "Searching…" until the next click and the error would bypass /fbr report.
    local activityIDs
    if not ns:SafeCall(function()
        activityIDs = ResolveActivityIDs(self.categoryID, self.activityGroupID)
    end) then
        self.searching, self.searchFailed = false, true
        self:RefreshWindow()
        return
    end
    -- Signature verified in blizzard-ui (Blizzard_LFGVanilla_Browse):
    --   Search(categoryID, filter, preferredFilters, languageFilter, crossFaction, advancedFilter, activityIDs)
    -- languageFilter is a set { [WowLocale] = true } like Retail's GetLanguageSearchFilter.
    -- TODO(verify): that Forever's server honours it (English groups show up on a German client).
    local languageFilter = self:GetLanguageFilter()
    ns:SafeCall(C_LFGList.Search, self.categoryID, 0, 0, languageFilter, false, nil, activityIDs)
    self:RefreshWindow()
end

function LFG:SelectCategory(id)
    self.categoryID = id
    self.activityGroupID = nil   -- activity groups belong to a category; reset on category change
    self.lastSearch = nil        -- allow an immediate search on an explicit change
    self:DoSearch()
end

function LFG:SelectActivityGroup(id)
    self.activityGroupID = id
    self.lastSearch = nil
    self:DoSearch()
end

-- After a language change: search again right away (called from the menu click = hardware event).
function LFG:OnLanguagesChanged()
    self.lastSearch = nil
    self:DoSearch()
    self:RefreshWindow()
end

function LFG:OnResults()
    self.searching, self.searchFailed = false, false
    if C_LFGList.GetFilteredSearchResults then
        self.totalResults, self.results = C_LFGList.GetFilteredSearchResults()
    end
    if ns.LFGNativeFilters and ns.LFGNativeFilters.ReApply then
        ns:SafeCall(ns.LFGNativeFilters.ReApply, ns.LFGNativeFilters)
    end
    self:RefreshWindow()
end

-- ---------------------------------------------------------------------------------------------------
-- /who scanner: fills in a solo player's current zone, one throttled query at a time
-- ---------------------------------------------------------------------------------------------------
local function ShortName(name)
    return name and (name:match("^[^%-]+") or name) or name
end

function LFG:QueueWho(name)
    if not (self.db.showPlayerZone and name and name ~= "") then
        return
    end
    if not (C_FriendList and C_FriendList.SendWho) then
        return
    end
    local key = ShortName(name)
    self.whoZone = self.whoZone or {}
    local cached = self.whoZone[key]
    local now = (GetTime and GetTime()) or 0
    if cached and (now - (cached.t or 0)) < WHO_STALE then
        return
    end
    if self.whoAwaiting == key then
        return
    end
    self.whoQueue = self.whoQueue or {}
    for _, q in ipairs(self.whoQueue) do
        if q == key then return end
    end
    self.whoQueue[#self.whoQueue + 1] = key
end

-- Sends ONE queued /who. SendWho needs a hardware event, so this is only called from click handlers
-- (refresh button, row click) – never from timers or events.
function LFG:ProcessWhoQueue()
    if self.whoAwaiting or not self.whoQueue or #self.whoQueue == 0 then
        return
    end
    if not (self.window and self.window:IsShown() and self.db.showPlayerZone) then
        return
    end
    local now = (GetTime and GetTime()) or 0
    if (now - (self.lastWho or 0)) < WHO_THROTTLE then
        return
    end
    local name = table.remove(self.whoQueue, 1)
    self.whoAwaiting = name
    self.lastWho = now
    ns:SafeCall(function()
        if C_FriendList.SetWhoToUi then C_FriendList.SetWhoToUi(false) end
        local filter = (WHO_TAG_EXACT and (WHO_TAG_EXACT .. name)) or name
        local origin = Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social
        C_FriendList.SendWho(filter, origin)
    end)
    -- Safety timeout: if no result comes back, drop the request so the next click can send another.
    if C_Timer and C_Timer.After then
        ns:After(5, function()
            if self.whoAwaiting == name then
                self.whoAwaiting = nil
            end
        end)
    end
end

function LFG:OnWhoResults()
    if not (C_FriendList and C_FriendList.GetNumWhoResults and C_FriendList.GetWhoInfo) then
        return
    end
    self.whoZone = self.whoZone or {}
    local now = (GetTime and GetTime()) or 0
    local num = C_FriendList.GetNumWhoResults() or 0
    for i = 1, num do
        local info = C_FriendList.GetWhoInfo(i)
        if info and info.fullName then
            self.whoZone[ShortName(info.fullName)] = {
                area = info.area, level = info.level, classFile = info.filename, t = now,
            }
        end
    end
    self.whoAwaiting = nil
    self:RefreshWindow()
end

-- ---------------------------------------------------------------------------------------------------
-- Filtering / view building
-- ---------------------------------------------------------------------------------------------------

-- Does a listing match the active role filter? Groups match if they still need a selected role; solo
-- players match if they offer one. No role selected = everything passes.
local function MatchesRoles(db, info, counts, soloRoles)
    if not (db.roleTank or db.roleHeal or db.roleDps) then
        return true
    end
    local isSolo = (info.numMembers or 1) <= 1
    -- EXPECTED is a 5-player group: raids (more members) would always look full, so let them pass.
    if (info.numMembers or 1) > 5 then
        return true
    end
    local function wants(role, soloFlag)
        if isSolo then
            return soloRoles and soloFlag
        end
        return counts and (counts[role] or 0) < (EXPECTED[role] or 0)
    end
    if db.roleTank and wants("TANK", soloRoles and soloRoles.tank) then return true end
    if db.roleHeal and wants("HEALER", soloRoles and soloRoles.healer) then return true end
    if db.roleDps and wants("DAMAGER", soloRoles and soloRoles.dps) then return true end
    return false
end

-- Build the filtered, sorted list of entries for the window.
function LFG:BuildView()
    local out = {}
    local db = self.db
    local text = self.searchText and self.searchText:lower() or ""
    self.whoZone = self.whoZone or {}
    for _, resultID in ipairs(self.results or {}) do
        local info = C_LFGList.GetSearchResultInfo and C_LFGList.GetSearchResultInfo(resultID)
        if info and not info.isDelisted and not info.hasSelf then
            local numMembers = info.numMembers or 1
            local isGroup = numMembers > 1
            local showByDisplay = db.display == "all"
                or (db.display == "groups" and isGroup)
                or (db.display == "players" and not isGroup)
            if showByDisplay then
                local leader = C_LFGList.GetSearchResultLeaderInfo and C_LFGList.GetSearchResultLeaderInfo(resultID)
                local counts = C_LFGList.GetSearchResultMemberCounts and C_LFGList.GetSearchResultMemberCounts(resultID)
                local soloRoles
                if not isGroup and C_LFGList.GetSearchResultPlayerInfo then
                    local m = C_LFGList.GetSearchResultPlayerInfo(resultID, 1)
                    soloRoles = m and m.lfgRoles
                end
                local activityID = info.activityIDs and info.activityIDs[1]
                local activity = activityID and C_LFGList.GetActivityFullName
                    and C_LFGList.GetActivityFullName(activityID) or ""
                local name = (leader and leader.name) or info.leaderName or "?"
                local level = (leader and leader.level) or 0
                local okLevel = true
                if level > 0 then
                    if db.minLevel > 0 and level < db.minLevel then okLevel = false end
                    if db.maxLevel > 0 and level > db.maxLevel then okLevel = false end
                end
                local okText = text == "" or name:lower():find(text, 1, true)
                    or activity:lower():find(text, 1, true)
                    or (info.comment or ""):lower():find(text, 1, true)
                if okLevel and okText and MatchesRoles(db, info, counts, soloRoles) then
                    local who = (not isGroup) and self.whoZone[ShortName(name)] or nil
                    -- The listing already carries the leader's zone; /who is only a fallback.
                    local area = leader and leader.areaName
                    if area and (area == "" or ns:IsSecret(area)) then
                        area = nil
                    end
                    out[#out + 1] = {
                        resultID = resultID, name = name, level = level, isGroup = isGroup,
                        numMembers = numMembers, activity = activity, comment = info.comment or "",
                        class = (leader and leader.classFilename) or (who and who.classFile),
                        counts = counts, zone = area or (who and who.area),
                    }
                    -- For visible solo players, fire a background /who to learn their zone.
                    if not isGroup and not area then
                        self:QueueWho(name)
                    end
                end
            end
        end
    end
    local mode = db.sortMode
    table.sort(out, function(a, b)
        if mode == "level" then
            return (a.level or 0) < (b.level or 0)
        elseif mode == "name" then
            return a.name < b.name
        end
        -- group: groups first (bigger first), then by level
        if a.isGroup ~= b.isGroup then
            return a.isGroup
        end
        if a.numMembers ~= b.numMembers then
            return a.numMembers > b.numMembers
        end
        return (a.level or 0) > (b.level or 0)
    end)
    return out
end

-- Does one live search result pass the level-range and role filters? Used to dim non-matching rows in
-- the native group-finder frame (see NativeFilters.lua); language/activity are handled server-side there.
function LFG:MatchesFilterResult(resultID)
    local db = self.db
    local info = C_LFGList and C_LFGList.GetSearchResultInfo and C_LFGList.GetSearchResultInfo(resultID)
    if not info then
        return true
    end
    local leader = C_LFGList.GetSearchResultLeaderInfo and C_LFGList.GetSearchResultLeaderInfo(resultID)
    local level = (leader and leader.level) or 0
    if level > 0 then
        if db.minLevel > 0 and level < db.minLevel then return false end
        if db.maxLevel > 0 and level > db.maxLevel then return false end
    end
    local counts = C_LFGList.GetSearchResultMemberCounts and C_LFGList.GetSearchResultMemberCounts(resultID)
    local soloRoles
    if (info.numMembers or 1) <= 1 and C_LFGList.GetSearchResultPlayerInfo then
        local m = C_LFGList.GetSearchResultPlayerInfo(resultID, 1)
        soloRoles = m and m.lfgRoles
    end
    return MatchesRoles(db, info, counts, soloRoles)
end

-- ---------------------------------------------------------------------------------------------------
-- Actions
-- ---------------------------------------------------------------------------------------------------
function LFG:Whisper(name)
    if not name or name == "" then
        return
    end
    -- Blizzard's own helper opens the whisper box cleanly (no attributes set on its edit box by us).
    if ChatFrameUtil and ChatFrameUtil.SendTell then
        ns:SafeCall(ChatFrameUtil.SendTell, name)
        return
    end
    ns:SafeCall(function()
        local eb = (ChatEdit_ChooseBoxForSend and ChatEdit_ChooseBoxForSend())
            or (DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox)
        if eb then
            eb:SetAttribute("chatType", "WHISPER")
            eb:SetAttribute("tellTarget", name)
            if ChatEdit_UpdateHeader then
                ChatEdit_UpdateHeader(eb)
            end
            eb:Show()
            eb:SetFocus()
        end
    end)
end

-- Invite a solo player, or (for a group) use Blizzard's invite/request action if available, else whisper.
function LFG:InviteOrRequest(entry)
    if not entry then
        return
    end
    if type(LFGBrowseUtil_GetInviteActionForResult) == "function" then
        local _, inviteFunc = LFGBrowseUtil_GetInviteActionForResult(entry.resultID)
        if inviteFunc then
            ns:SafeCall(inviteFunc)
            return
        end
    end
    if not entry.isGroup and C_PartyInfo and C_PartyInfo.InviteUnit then
        ns:SafeCall(C_PartyInfo.InviteUnit, entry.name)
    else
        self:Whisper(entry.name)
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Lifecycle
-- ---------------------------------------------------------------------------------------------------
function LFG:OnEnable()
    -- Migrate the old single-language setting.
    if type(self.db.language) == "string" then
        if self.db.language ~= "" and type(self.db.languages) == "table" and next(self.db.languages) == nil then
            self.db.languages[self.db.language] = true
        end
        self.db.language = nil
    end
    -- Load Forever's group-finder add-on so its activity helpers (LFGUtil_*) are available; it loads for
    -- camelot (self-test key groupFinder). C_LFGList itself is core and works without it.
    if C_AddOns and C_AddOns.LoadAddOn then
        ns:SafeCall(C_AddOns.LoadAddOn, "Blizzard_GroupFinder_VanillaStyle")
    end
    -- Ask the server for the category/activity list up front; it arrives via LFG_LIST_AVAILABILITY_UPDATE.
    -- Without this, GetAvailableCategories() stays empty until the native finder is opened once (numCats=0).
    if C_LFGList and C_LFGList.RequestAvailableActivities then
        ns:SafeCall(C_LFGList.RequestAvailableActivities)
    end
    ns:RegisterEvent("LFG_LIST_AVAILABILITY_UPDATE", self, function(lfg)
        -- Search needs a hardware event, so do not search from here: ask the user to click refresh.
        if lfg.awaitCategories then
            lfg.awaitCategories, lfg.searching = false, false
            lfg.categoriesReady = true
            lfg.lastSearch = nil
        end
        lfg:RefreshWindow()
    end)
    ns:RegisterEvent("LFG_LIST_SEARCH_RESULTS_RECEIVED", self, function(lfg) lfg:OnResults() end)
    ns:RegisterEvent("LFG_LIST_SEARCH_FAILED", self, function(lfg)
        lfg.searching, lfg.searchFailed = false, true
        lfg:RefreshWindow()
    end)
    ns:RegisterEvent("LFG_LIST_SEARCH_RESULT_UPDATED", self, function(lfg) lfg:RefreshWindow() end)
    ns:RegisterEvent("WHO_LIST_UPDATE", self, function(lfg) lfg:OnWhoResults() end)
    if ns.LFGNativeFilters then
        if ns.LFGNativeFilters.TryInit then ns.LFGNativeFilters:TryInit() end
        if ns.LFGNativeFilters.bar then ns.LFGNativeFilters.bar:Show() end
    end
    self:UpdateMinimapButton()
end

function LFG:OnDisable()
    if self.window then
        self.window:Hide()
    end
    if ns.LFGNativeFilters and ns.LFGNativeFilters.bar then
        ns.LFGNativeFilters.bar:Hide()
    end
    self:UpdateMinimapButton()
end

function LFG:OnOptionChanged()
    self:UpdateMinimapButton()
    self:RefreshWindow()
end

local function OpenBrowser()
    LFG:Toggle()
end
ns:RegisterSlashCommand("lfg", OpenBrowser)
ns:RegisterSlashCommand("groupfinder", OpenBrowser)

local MINIMAP_BUTTON = {
    title = L["LFG_Title"],
    lines = { L["LFG_MinimapClick"] },
    onClick = function() LFG:Toggle() end,
    setIcon = function(icon) icon:SetTexture(MINIMAP_ICON) end,
    iconBackground = true,
    getAngle = function() return LFG.db.minimapAngle or 190 end,
    setAngle = function(angle) LFG.db.minimapAngle = angle end,
}

function LFG:UpdateMinimapButton()
    ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton)
end
