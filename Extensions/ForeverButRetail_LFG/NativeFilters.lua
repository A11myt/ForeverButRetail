local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- A polished filter toolbar built straight into Forever's native "eye" group finder (LFGBrowseFrame, the
-- Vanilla-style browse page). Additive and taint-free: role toggles (Retail role icons), a free level
-- range and a text search sit on a small panel under the category/activity dropdowns. Non-matching rows are
-- dimmed (SetAlpha) from hooksecurefunc("LFGBrowseSearchEntry_Update"). Blizzard's result table and frame
-- fields are never written and no Blizzard mixin method is called (earlier in-place trimming of the sorted
-- results ran Blizzard's list build tainted – review 2026-11-28). No Blizzard function is overridden.
-- Shared filter state with the full browser (ns.LFG.db); "More…" opens that window (language, zones).

local L = ns.L
local LFG = ns.LFG

local ROLE_ATLAS = {
    roleTank = "roleicon-tiny-tank",
    roleHeal = "roleicon-tiny-healer",
    roleDps = "roleicon-tiny-dps",
}
local ROLE_LETTER = { roleTank = "T", roleHeal = "H", roleDps = "D" }
local ROLE_COLOR = { roleTank = { 0.4, 0.6, 1 }, roleHeal = { 0.3, 1, 0.4 }, roleDps = { 1, 0.45, 0.45 } }
local ROLE_TIP = { roleTank = "LFG_RoleTank", roleHeal = "LFG_RoleHeal", roleDps = "LFG_RoleDps" }

local NF = { built = false, active = true }

-- ---------------------------------------------------------------------------------------------------
-- Matching
-- ---------------------------------------------------------------------------------------------------
-- True if a result passes every active filter (level range + roles via LFG:MatchesFilterResult, plus our
-- text search over group name / comment / leader / activity).
local function Passes(resultID)
    if not LFG:MatchesFilterResult(resultID) then
        return false
    end
    local text = NF.searchText
    if text and text ~= "" then
        local ok = false
        ns:SafeCall(function()
            local info = C_LFGList.GetSearchResultInfo and C_LFGList.GetSearchResultInfo(resultID)
            local leader = C_LFGList.GetSearchResultLeaderInfo and C_LFGList.GetSearchResultLeaderInfo(resultID)
            local parts = { tostring((info and info.name) or ""), tostring((info and info.comment) or ""),
                tostring((leader and leader.name) or "") }
            local aid = info and info.activityIDs and info.activityIDs[1]
            if aid and C_LFGList.GetActivityFullName then
                parts[#parts + 1] = C_LFGList.GetActivityFullName(aid) or ""
            end
            ok = table.concat(parts, " "):lower():find(text:lower(), 1, true) and true or false
        end)
        if not ok then
            return false
        end
    end
    return true
end

function NF:HasActiveFilter()
    local db = LFG.db
    return db.roleTank or db.roleHeal or db.roleDps or (db.minLevel or 0) > 0 or (db.maxLevel or 0) > 0
        or (self.searchText and self.searchText ~= "")
end

local DIM_ALPHA = 0.3

-- Dim one native result row that fails the filter (cosmetic only).
local function DimEntry(entry)
    if not (entry and entry.resultID and entry.SetAlpha) then
        return
    end
    local pass = true
    if NF.active and LFG.enabled and NF:HasActiveFilter() then
        ns:SafeCall(function() pass = Passes(entry.resultID) end)
    end
    entry:SetAlpha(pass and 1 or DIM_ALPHA)
end

-- Re-dim the visible rows and recount hits after a filter change. No new server query.
function NF:ReApply()
    local f = LFGBrowseFrame
    if not (f and f:IsShown()) then
        return
    end
    if f.ScrollBox and f.ScrollBox.ForEachFrame then
        f.ScrollBox:ForEachFrame(DimEntry)
    end
    local hits = 0
    if C_LFGList and C_LFGList.GetFilteredSearchResults then
        local _, results = C_LFGList.GetFilteredSearchResults()
        for _, resultID in ipairs(results or {}) do
            local ok = true
            ns:SafeCall(function() ok = Passes(resultID) end)
            if ok then hits = hits + 1 end
        end
    end
    self:UpdateCount(hits)
end

function NF:UpdateCount(n)
    if self.count then
        self.count:SetText(self:HasActiveFilter() and L["LFG_FilterHits"]:format(n) or "")
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Controls
-- ---------------------------------------------------------------------------------------------------
function NF:UpdateRole(b)
    local on = LFG.db[b.key] and true or false
    b.selbg:SetShown(on)
    if b.icon then b.icon:SetDesaturated(not on); b.icon:SetAlpha(on and 1 or 0.45) end
    if b.letter then b.letter:SetAlpha(on and 1 or 0.45) end
end

local function RoleToggle(bar, anchor, x, key)
    local b = CreateFrame("Button", nil, bar)
    b:SetSize(24, 24)
    b:SetPoint("LEFT", anchor, "RIGHT", x, 0)
    local selbg = b:CreateTexture(nil, "BACKGROUND")
    selbg:SetPoint("CENTER")
    selbg:SetSize(23, 23)
    selbg:SetColorTexture(1, 0.82, 0, 0.30)
    b.selbg = selbg
    local atlas = ROLE_ATLAS[key]
    if atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        local icon = b:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("CENTER")
        icon:SetSize(18, 18)
        icon:SetAtlas(atlas)
        b.icon = icon
    else
        -- Fallback: a coloured letter if the role atlas is missing in Forever.
        local letter = b:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        letter:SetPoint("CENTER")
        letter:SetText(ROLE_LETTER[key])
        local c = ROLE_COLOR[key]
        letter:SetTextColor(c[1], c[2], c[3])
        b.letter = letter
    end
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.15)
    b.key = key
    b:SetScript("OnClick", function()
        LFG.db[key] = not LFG.db[key]
        NF:UpdateRole(b)
        NF:ReApply()
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L[ROLE_TIP[key]])
        GameTooltip:AddLine(L["LFG_RoleHint"], 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    NF:UpdateRole(b)
    NF.roleButtons[#NF.roleButtons + 1] = b
    return b
end

local function LevelBox(bar, anchor, x, dbKey)
    local eb = CreateFrame("EditBox", nil, bar, "InputBoxTemplate")
    eb:SetSize(30, 18)
    eb:SetPoint("LEFT", anchor, "RIGHT", x, 0)
    eb:SetAutoFocus(false)
    eb:SetNumeric(true)
    eb:SetMaxLetters(3)
    eb:SetJustifyH("CENTER")
    eb:SetFontObject("ChatFontNormal")
    local function apply(self)
        LFG.db[dbKey] = tonumber(self:GetText()) or 0
        self:ClearFocus()
        NF:ReApply()
    end
    eb:SetScript("OnEnterPressed", apply)
    eb:SetScript("OnEditFocusLost", apply)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    return eb
end

local function BuildBar()
    local parent = LFGBrowseFrame
    -- A strip docked UNDER the native frame: inside it the bar covered the first result rows and was
    -- wider than the ~450px frame (user 2026-11-28: "gequetscht und unleserlich"). The native frame
    -- already has a text search, so the bar only carries roles, level range, reset and "More…".
    local bar = CreateFrame("Frame", nil, parent)
    bar:SetHeight(60) -- two rows: filters on top, language search + count + "More…" below
    bar:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 6, 2)
    bar:SetPoint("TOPRIGHT", parent, "BOTTOMRIGHT", -6, 2)

    -- Panel look: dark strip with gold hairlines top and bottom (matches our window style).
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0.03, 0.03, 0.03, 0.88)
    for _, yo in ipairs({ 0, -59 }) do
        local line = bar:CreateTexture(nil, "ARTWORK")
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", 0, yo)
        line:SetPoint("TOPRIGHT", 0, yo)
        line:SetColorTexture(1, 0.82, 0, 0.3)
    end

    NF.roleButtons = {}

    -- Invisible left anchor (no "Filter:" label: the role icons carry tooltips, and the room is needed).
    local start = bar:CreateTexture(nil, "ARTWORK")
    start:SetSize(1, 1)
    start:SetPoint("LEFT", bar, "TOPLEFT", 4, -16)

    local t = RoleToggle(bar, start, 4, "roleTank")
    local h = RoleToggle(bar, t, 4, "roleHeal")
    local d = RoleToggle(bar, h, 4, "roleDps")

    local lvl = bar:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    lvl:SetPoint("LEFT", d, "RIGHT", 16, 0)
    lvl:SetText(L["LFG_Level"])
    lvl:SetTextColor(1, 0.82, 0)
    NF.minBox = LevelBox(bar, lvl, 8, "minLevel")
    local dash = bar:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    dash:SetPoint("LEFT", NF.minBox, "RIGHT", 4, 0)
    dash:SetText("–")
    NF.maxBox = LevelBox(bar, dash, 8, "maxLevel")

    -- Reset.
    local reset = CreateFrame("Button", nil, bar)
    reset:SetSize(18, 18)
    reset:SetPoint("LEFT", NF.maxBox, "RIGHT", 8, 0)
    local rtex = reset:CreateTexture(nil, "ARTWORK")
    rtex:SetAllPoints()
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("common-search-clearbutton") then
        rtex:SetAtlas("common-search-clearbutton")
    else
        local x = reset:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        x:SetPoint("CENTER")
        x:SetText("x")
        rtex:SetColorTexture(0, 0, 0, 0)
    end
    local rhl = reset:CreateTexture(nil, "HIGHLIGHT")
    rhl:SetAllPoints()
    rhl:SetColorTexture(1, 1, 1, 0.2)
    reset:SetScript("OnClick", function()
        LFG.db.roleTank, LFG.db.roleHeal, LFG.db.roleDps = false, false, false
        LFG.db.minLevel, LFG.db.maxLevel = 0, 0
        NF.searchText = ""
        if NF.search then NF.search:SetText("") end
        NF:SyncControls()
        NF:ReApply()
    end)
    reset:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["LFG_FilterReset"])
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", GameTooltip_Hide)

    -- Languages (several at once). The native browser searches with no language = own client language
    -- only. Left-click searches with our set, right-click picks languages. It has to be our own click:
    -- the game allows one Search per hardware event, so repeating Blizzard's search in a hook is blocked
    -- (BugGrabber 2026-11-29, ADDON_ACTION_BLOCKED).
    local lang = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    lang:SetSize(150, 22)
    lang:SetPoint("LEFT", bar, "TOPLEFT", 6, -44)
    lang:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    lang:SetScript("OnClick", function(self, button)
        if button == "RightButton" then
            LFG:OpenLanguageMenu(self, function()
                NF:UpdateLanguageButton()
                NF:SearchWithLanguages()
            end)
        else
            NF:SearchWithLanguages()
        end
    end)
    lang:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["LFG_Language"])
        GameTooltip:AddLine(L["LFG_LangTip"], 0.8, 0.8, 0.8, true)
        if NF.stale then
            GameTooltip:AddLine(L["LFG_LangStaleHint"], 1, 0.6, 0.3, true)
        end
        GameTooltip:AddLine(L["LFG_LangButtonHint"], 0.6, 0.8, 1, true)
        GameTooltip:Show()
    end)
    lang:SetScript("OnLeave", GameTooltip_Hide)
    NF.langButton = lang

    -- Hit count + "More…" (full browser: language, zones) at the right edge.
    local more = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    more:SetSize(70, 22)
    more:SetPoint("RIGHT", bar, "TOPRIGHT", -6, -44)
    more:SetText(L["LFG_More"])
    more:SetScript("OnClick", function() LFG:Toggle() end)
    more:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["LFG_MoreTip"], nil, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    more:SetScript("OnLeave", GameTooltip_Hide)

    NF.count = bar:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    NF.count:SetPoint("RIGHT", more, "LEFT", -8, 0)

    NF.bar = bar
    NF:SyncControls()
end

function NF:UpdateLanguageButton()
    local b = self.langButton
    if not b then return end
    local key = self.stale and "LFG_SearchLangStale" or "LFG_SearchLang"
    b:SetText(L[key]:format(LFG:LanguageSummary()))
    if self.stale then b:LockHighlight() else b:UnlockHighlight() end
end

-- True when our language set reaches beyond the client language, i.e. Blizzard's search (nil = client
-- language only) shows fewer groups than ours.
local function WantsMoreLanguages()
    for code in pairs(LFG:GetLanguageSet()) do
        if code ~= GetLocale() then return true end
    end
    return false
end

-- Blizzard's browser searches again on refresh, category/activity changes or delist – with no language
-- filter, so our multi-language result gets replaced (user 2026-12-08: "kurz mehr Gruppen, dann weg").
-- We cannot repeat the search here (one Search per hardware event), so mark the button instead.
local function OnNativeSearch()
    if LFG.enabled and WantsMoreLanguages() then
        NF.stale = true
        NF:UpdateLanguageButton()
    end
end

-- Repeat the native search with our language set (results land in the native list: it shows whatever
-- LFG_LIST_SEARCH_RESULTS_RECEIVED brings). Only from our own button/menu clicks (Search needs a
-- hardware event of its own). Reads the native dropdowns, writes nothing of Blizzard's.
function NF:SearchWithLanguages()
    local f = LFGBrowseFrame
    if not (LFG.enabled and f and f:IsShown() and f.CategoryDropdown and f.CategoryDropdown.GetValue
        and C_LFGList and C_LFGList.Search) then
        return
    end
    local categoryID = f.CategoryDropdown:GetValue()
    if not categoryID or categoryID <= 0 then
        return
    end
    local ids = f.ActivityDropdown and f.ActivityDropdown.selectedValues
    if not ids or #ids == 0 then
        ids = (type(LFGUtil_GetFilteredActivities) == "function" and LFGUtil_GetFilteredActivities(categoryID)) or {}
    end
    ns:SafeCall(C_LFGList.Search, categoryID, 0, 0, LFG:GetLanguageFilter(), false, nil, ids)
    self.stale = false
    self:UpdateLanguageButton()
end

-- Keep the bar's own widgets in step with the shared filter state (e.g. reset or changes from the window).
function NF:SyncControls()
    if not self.bar then return end
    for _, b in ipairs(self.roleButtons or {}) do self:UpdateRole(b) end
    self:UpdateLanguageButton()
    if self.minBox and not self.minBox:HasFocus() then
        self.minBox:SetText((LFG.db.minLevel or 0) > 0 and LFG.db.minLevel or "")
    end
    if self.maxBox and not self.maxBox:HasFocus() then
        self.maxBox:SetText((LFG.db.maxLevel or 0) > 0 and LFG.db.maxLevel or "")
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Init
-- ---------------------------------------------------------------------------------------------------
local function TryInit()
    if NF.built or not LFG.enabled then
        return
    end
    if not (LFGBrowseFrame and LFGBrowseFrame.ScrollBox) then
        return
    end
    NF.built = true
    BuildBar()
    if type(LFGBrowseSearchEntry_Update) == "function" then
        ns:Hook("LFGBrowseSearchEntry_Update", DimEntry)
    end
    if type(LFGBrowse_DoSearch) == "function" then
        ns:Hook("LFGBrowse_DoSearch", OnNativeSearch)
    end
    if LFGBrowseFrame.HookScript then
        ns:HookScript(LFGBrowseFrame, "OnShow", function() NF:SyncControls(); NF:UpdateLanguageButton(); NF:ReApply() end)
    end
end

-- Exposed so LFG:OnEnable can (re)build the bar when the module is toggled on after the group finder
-- add-on has already loaded (ADDON_LOADED won't fire again in that case).
function NF:TryInit()
    TryInit()
end

ns:RegisterEvent("ADDON_LOADED", LFG, function(_, _, name)
    if name == "Blizzard_GroupFinder_VanillaStyle" then
        TryInit()
    end
end)
TryInit()  -- in case it is already loaded when this file runs

ns.LFGNativeFilters = NF
