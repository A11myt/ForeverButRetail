local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- The LFG browser window: a tidy Retail-style filter panel (category + activity dropdowns, role checks,
-- a free level range, a language filter, an Alle/Gruppen/Spieler toggle, sort) over a scrollable result
-- list with invite/join/whisper. Solo players show their zone (filled in by a background /who).
-- Built on ns:CreateWindow.

local L = ns.L
local LFG = ns.LFG

local MINIMAP_ICON = "Interface\\LFGFrame\\LFGIcon-Dungeon"
local WIDTH = 540
local ROWS = 13
local ROW_H = 22
local LIST_TOP = -152

-- Column layout (x offsets inside the row), kept in one place so header and rows stay aligned.
local COL = { name = 4, level = 112, activity = 142, info = 296, infoW = 116 }

local ROLE_COLOR = {
    TANK = { 0.4, 0.6, 1 },
    HEALER = { 0.3, 1, 0.4 },
    DAMAGER = { 1, 0.45, 0.45 },
}

local function DisplayLabel(mode)
    if mode == "groups" then return L["LFG_DisplayGroups"] end
    if mode == "players" then return L["LFG_DisplayPlayers"] end
    return L["LFG_DisplayAll"]
end

local function SortLabel(mode)
    if mode == "level" then return L["LFG_SortLevel"] end
    if mode == "name" then return L["LFG_SortName"] end
    return L["LFG_SortGroup"]
end

-- ---------------------------------------------------------------------------------------------------
-- A small self-contained dropdown (same look as the other suite panels).
-- optionsFunc() -> { { key = ..., text = ..., r/g/b?, selected? }, ... };  onPick(key).
-- ---------------------------------------------------------------------------------------------------
local openMenu
local function MakeDropdown(parent, width, optionsFunc, onPick)
    local dd = CreateFrame("Button", nil, parent)
    dd:SetSize(width, 20)
    local bg = dd:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.45)
    local hl = dd:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    dd.text = dd:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    dd.text:SetPoint("LEFT", 6, 0)
    dd.text:SetPoint("RIGHT", -14, 0)
    dd.text:SetJustifyH("LEFT")
    local arrow = dd:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    arrow:SetPoint("RIGHT", -4, 0)
    arrow:SetText("|cffffd100v|r")

    local menu = CreateFrame("Frame", nil, dd)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 0, -1)
    menu:SetWidth(width)
    local mbg = menu:CreateTexture(nil, "BACKGROUND")
    mbg:SetAllPoints()
    mbg:SetColorTexture(0, 0, 0, 0.94)
    menu:Hide()
    menu.buttons = {}

    dd:SetScript("OnClick", function()
        if menu:IsShown() then
            menu:Hide()
            return
        end
        if openMenu and openMenu ~= menu then
            openMenu:Hide()
        end
        local opts = optionsFunc() or {}
        local y = -2
        for i, opt in ipairs(opts) do
            local b = menu.buttons[i]
            if not b then
                b = CreateFrame("Button", nil, menu)
                b:SetHeight(18)
                b:SetPoint("RIGHT", menu, "RIGHT", -2, 0)
                local bhl = b:CreateTexture(nil, "HIGHLIGHT")
                bhl:SetAllPoints()
                bhl:SetColorTexture(1, 0.82, 0, 0.25)
                b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                b.text:SetPoint("LEFT", 6, 0)
                b.text:SetPoint("RIGHT", -4, 0)
                b.text:SetJustifyH("LEFT")
                menu.buttons[i] = b
            end
            b:SetPoint("TOPLEFT", 2, y)
            b.text:SetText((opt.selected and "|cffffd100> |r" or "") .. opt.text)
            b.text:SetTextColor(opt.r or 1, opt.g or 1, opt.b or 1)
            b:SetScript("OnClick", function()
                menu:Hide()
                onPick(opt.key)
            end)
            b:Show()
            y = y - 18
        end
        for i = #opts + 1, #menu.buttons do
            menu.buttons[i]:Hide()
        end
        menu:SetHeight(-y + 2)
        menu:Show()
        openMenu = menu
    end)
    return dd
end

-- ---------------------------------------------------------------------------------------------------
-- Controls
-- ---------------------------------------------------------------------------------------------------
local function RoleCheck(frame, x, y, letter, role, key)
    local cb = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", x, y)
    cb:SetChecked(LFG.db[key])
    local label = cb:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    label:SetPoint("LEFT", cb, "RIGHT", -2, 0)
    label:SetText(letter)
    local c = ROLE_COLOR[role]
    label:SetTextColor(c[1], c[2], c[3])
    cb:SetScript("OnClick", function(self)
        LFG.db[key] = self:GetChecked() and true or false
        LFG:RefreshWindow()
    end)
    return cb
end

-- A small numeric level box; applies on Enter / focus loss.
local function LevelBox(frame, x, y, dbKey)
    local eb = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    eb:SetSize(34, 18)
    eb:SetPoint("TOPLEFT", x, y)
    eb:SetAutoFocus(false)
    eb:SetNumeric(true)
    eb:SetMaxLetters(3)
    eb:SetJustifyH("CENTER")
    eb:SetFontObject("ChatFontNormal")
    local function apply(self)
        LFG.db[dbKey] = tonumber(self:GetText()) or 0
        -- The level filter is applied locally (BuildView): no new server search needed. ClearFocus
        -- re-enters through OnEditFocusLost, which is harmless now.
        if self:HasFocus() then
            self:ClearFocus()
        end
        LFG:RefreshWindow()
    end
    eb:SetScript("OnEnterPressed", apply)
    eb:SetScript("OnEditFocusLost", apply)
    eb:SetScript("OnEscapePressed", eb.ClearFocus)
    return eb
end

local function BuildControls(frame)
    -- Row 1: Category + Activity dropdowns.
    frame.catLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.catLabel:SetPoint("TOPLEFT", 14, -32)
    frame.catLabel:SetText(L["LFG_Category"])
    frame.catLabel:SetTextColor(1, 0.82, 0)

    frame.ddCategory = MakeDropdown(frame, 150, function()
        local opts = {}
        for _, c in ipairs(LFG:GetCategories()) do
            opts[#opts + 1] = { key = c.id, text = c.name, selected = (c.id == LFG.categoryID) }
        end
        return opts
    end, function(id)
        LFG:SelectCategory(id)
        LFG:RefreshWindow()
    end)
    frame.ddCategory:SetPoint("LEFT", frame.catLabel, "RIGHT", 6, 0)

    frame.actLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.actLabel:SetPoint("LEFT", frame.ddCategory, "RIGHT", 12, 0)
    frame.actLabel:SetText(L["LFG_Activity"])
    frame.actLabel:SetTextColor(1, 0.82, 0)

    frame.ddActivity = MakeDropdown(frame, 150, function()
        local opts = { { key = false, text = L["LFG_ActivityAll"], selected = (LFG.activityGroupID == nil) } }
        for _, g in ipairs(LFG:GetActivityGroups(LFG.categoryID)) do
            opts[#opts + 1] = { key = g.id, text = g.name, selected = (g.id == LFG.activityGroupID) }
        end
        return opts
    end, function(id)
        LFG:SelectActivityGroup(id or nil)
        LFG:RefreshWindow()
    end)
    frame.ddActivity:SetPoint("LEFT", frame.actLabel, "RIGHT", 6, 0)

    -- Row 2: Role filters + Language.
    frame.roleChecks = {
        roleTank = RoleCheck(frame, 16, -60, "T", "TANK", "roleTank"),
        roleHeal = RoleCheck(frame, 58, -60, "H", "HEALER", "roleHeal"),
        roleDps = RoleCheck(frame, 100, -60, "D", "DAMAGER", "roleDps"),
    }

    frame.langLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.langLabel:SetPoint("TOPLEFT", 160, -62)
    frame.langLabel:SetText(L["LFG_Language"])
    frame.langLabel:SetTextColor(1, 0.82, 0)

    -- Several languages at once (checkbox menu); every toggle re-runs the search from that click.
    frame.ddLanguage = MakeDropdown(frame, 130, function() return {} end, function() end)
    frame.ddLanguage:SetScript("OnClick", function(self)
        LFG:OpenLanguageMenu(self, function() LFG:OnLanguagesChanged() end)
    end)
    frame.ddLanguage:SetPoint("LEFT", frame.langLabel, "RIGHT", 6, 0)

    -- Display toggle (All / Groups / Players) at the far right of row 2.
    local display = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    display:SetSize(120, 22)
    display:SetPoint("TOPRIGHT", -14, -58)
    display:SetText(DisplayLabel(LFG.db.display))
    display:SetScript("OnClick", function(self)
        local order = { all = "groups", groups = "players", players = "all" }
        LFG.db.display = order[LFG.db.display] or "all"
        self:SetText(DisplayLabel(LFG.db.display))
        LFG:RefreshWindow()
    end)
    frame.displayBtn = display

    -- Row 3: Level range.
    frame.lvlLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    frame.lvlLabel:SetPoint("TOPLEFT", 16, -92)
    frame.lvlLabel:SetText(L["LFG_Level"])
    frame.lvlLabel:SetTextColor(1, 0.82, 0)

    frame.minBox = LevelBox(frame, 70, -90, "minLevel")
    local dash = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    dash:SetPoint("LEFT", frame.minBox, "RIGHT", 4, 0)
    dash:SetText("–")
    frame.maxBox = LevelBox(frame, 120, -90, "maxLevel")

    local myLevel = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    myLevel:SetSize(90, 20)
    myLevel:SetPoint("LEFT", frame.maxBox, "RIGHT", 10, 0)
    myLevel:SetText(L["LFG_MyLevel"])
    myLevel:SetScript("OnClick", function()
        local lvl = (UnitLevel and UnitLevel("player")) or 0
        if lvl > 0 then
            LFG.db.minLevel = math.max(1, lvl - 2)
            LFG.db.maxLevel = lvl + 2
            frame.minBox:SetText(LFG.db.minLevel)
            frame.maxBox:SetText(LFG.db.maxLevel)
            LFG.lastSearch = nil
            LFG:DoSearch()
        end
    end)

    -- Row 4: Search box + Sort + Refresh.
    local search = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    search:SetSize(250, 20)
    search:SetPoint("TOPLEFT", 20, -118)
    search:SetAutoFocus(false)
    search:SetFontObject("ChatFontNormal")
    search:SetScript("OnEscapePressed", search.ClearFocus)
    search:SetScript("OnTextChanged", function(self)
        LFG.searchText = self:GetText()
        LFG:RefreshWindow()
    end)
    frame.search = search

    local sort = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    sort:SetSize(130, 22)
    sort:SetPoint("TOPLEFT", 282, -118)
    sort:SetText(SortLabel(LFG.db.sortMode))
    sort:SetScript("OnClick", function(self)
        local order = { group = "level", level = "name", name = "group" }
        LFG.db.sortMode = order[LFG.db.sortMode] or "group"
        self:SetText(SortLabel(LFG.db.sortMode))
        LFG:RefreshWindow()
    end)

    local refresh = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    refresh:SetSize(80, 22)
    refresh:SetPoint("TOPRIGHT", -14, -118)
    refresh:SetText(L["LFG_Refresh"])
    refresh:SetScript("OnClick", function()
        LFG.lastSearch = nil
        LFG:DoSearch()
        LFG:ProcessWhoQueue()   -- one /who per click (hardware event)
    end)

    -- Column header.
    local function Header(x, w, textKey, justify)
        local fs = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        fs:SetPoint("TOPLEFT", 14 + x, LIST_TOP + 16)
        fs:SetWidth(w)
        fs:SetJustifyH(justify or "LEFT")
        fs:SetText(L[textKey])
        return fs
    end
    Header(COL.name, 100, "LFG_ColName")
    Header(COL.level, 28, "LFG_ColLevel")
    Header(COL.activity, 150, "LFG_ColActivity")
    frame.infoHeader = Header(COL.info, COL.infoW, "LFG_ColZone")
end

-- Keep the dropdown labels / boxes in sync with the stored filter state.
local function RefreshControls(frame)
    -- Roles can also change in the native filter bar (NativeFilters.lua): keep the boxes in sync.
    for key, cb in pairs(frame.roleChecks or {}) do
        cb:SetChecked(LFG.db[key] and true or false)
    end
    local cat = LFG:GetCategories()
    local catName
    for _, c in ipairs(cat) do
        if c.id == LFG.categoryID then catName = c.name end
    end
    frame.ddCategory.text:SetText(catName or L["LFG_Category"])

    local actName = L["LFG_ActivityAll"]
    if LFG.activityGroupID then
        for _, g in ipairs(LFG:GetActivityGroups(LFG.categoryID)) do
            if g.id == LFG.activityGroupID then actName = g.name end
        end
    end
    frame.ddActivity.text:SetText(actName)
    frame.ddLanguage.text:SetText(LFG:LanguageSummary())

    if not frame.minBox:HasFocus() then
        frame.minBox:SetText(LFG.db.minLevel > 0 and LFG.db.minLevel or "")
    end
    if not frame.maxBox:HasFocus() then
        frame.maxBox:SetText(LFG.db.maxLevel > 0 and LFG.db.maxLevel or "")
    end

    -- The info column shows a zone for players, role counts otherwise.
    frame.infoHeader:SetText(LFG.db.display == "players" and L["LFG_ColZone"] or L["LFG_ColRoles"])
end

-- ---------------------------------------------------------------------------------------------------
-- Result rows
-- ---------------------------------------------------------------------------------------------------
local function CreateRow(frame, i)
    local row = CreateFrame("Button", nil, frame)
    row:SetSize(WIDTH - 28, ROW_H)
    row:SetPoint("TOPLEFT", 14, LIST_TOP - (i - 1) * ROW_H)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    name:SetPoint("LEFT", COL.name, 0)
    name:SetWidth(106)
    name:SetJustifyH("LEFT")
    row.name = name

    local level = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    level:SetPoint("LEFT", COL.level, 0)
    level:SetWidth(28)
    level:SetJustifyH("LEFT")
    row.level = level

    local activity = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    activity:SetPoint("LEFT", COL.activity, 0)
    activity:SetWidth(150)
    activity:SetJustifyH("LEFT")
    activity:SetTextColor(0.9, 0.85, 0.6)
    row.activity = activity

    local info = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    info:SetPoint("LEFT", COL.info, 0)
    info:SetWidth(COL.infoW)
    info:SetJustifyH("LEFT")
    row.info = info

    local action = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    action:SetSize(70, 20)
    action:SetPoint("RIGHT", 0, 0)
    action:SetScript("OnClick", function()
        if row.entry then LFG:InviteOrRequest(row.entry) end
    end)
    row.action = action

    row:SetScript("OnClick", function(self, button)
        if not self.entry then return end
        if button == "RightButton" then
            LFG:ShowRowMenu(self, self.entry)
        else
            LFG:Whisper(self.entry.name)
        end
    end)
    row:SetScript("OnEnter", function(self)
        if not self.entry then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(self.entry.name, 1, 0.82, 0)
        if self.entry.activity ~= "" then
            GameTooltip:AddLine(self.entry.activity, 0.9, 0.85, 0.6)
        end
        if self.entry.zone then
            GameTooltip:AddLine(L["LFG_ZoneLine"]:format(self.entry.zone), 0.6, 0.8, 1)
        end
        GameTooltip:AddLine(L["LFG_Members"]:format(self.entry.numMembers), 0.8, 0.8, 0.8)
        if self.entry.comment ~= "" then
            GameTooltip:AddLine("\"" .. self.entry.comment .. "\"", 1, 1, 1, true)
        end
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(L["LFG_RowHint"], 0.5, 0.7, 1)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

-- Right-click context menu (whisper / invite-or-join).
function LFG:ShowRowMenu(anchor, entry)
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        self:Whisper(entry.name)
        return
    end
    MenuUtil.CreateContextMenu(anchor, function(_, root)
        root:CreateTitle(entry.name)
        root:CreateButton(L["LFG_Whisper"], function() self:Whisper(entry.name) end)
        root:CreateButton(entry.isGroup and L["LFG_Join"] or L["LFG_Invite"], function()
            self:InviteOrRequest(entry)
        end)
    end)
end

-- ---------------------------------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------------------------------
local function CreateWindow()
    local height = -LIST_TOP + ROWS * ROW_H + 30
    local frame = ns:CreateWindow({ title = L["LFG_Title"], width = WIDTH, height = height, icon = MINIMAP_ICON })
    BuildControls(frame)

    frame.status = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.status:SetPoint("TOPLEFT", 16, LIST_TOP - 2)
    frame.status:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    frame.status:SetJustifyH("LEFT")
    frame.status:SetTextColor(0.8, 0.8, 0.8)

    frame.rows = {}
    for i = 1, ROWS do
        frame.rows[i] = CreateRow(frame, i)
    end

    frame.count = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.count:SetPoint("BOTTOMLEFT", 16, 12)

    -- Mouse-wheel scrolling over the result list.
    frame.scroll = 0
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(self, delta)
        local view = LFG.lastView or {}
        local maxScroll = math.max(0, #view - ROWS)
        self.scroll = math.min(maxScroll, math.max(0, (self.scroll or 0) - delta))
        LFG:RefreshWindow()
    end)

    -- C_LFGList.Search and C_FriendList.SendWho need a hardware event (BugGrabber 2026-11-28:
    -- ADDON_ACTION_BLOCKED from a ticker). So no auto-refresh timer: OnShow runs inside the opening
    -- click/slash command, later searches only through the refresh button and the filter controls.
    frame:SetScript("OnShow", function()
        LFG:DoSearch()
    end)

    frame:Hide()
    return frame
end

function LFG:RefreshWindow()
    local frame = self.window
    if not (frame and frame:IsShown()) then
        return
    end
    RefreshControls(frame)

    local view = self:BuildView()
    self.lastView = view
    local maxScroll = math.max(0, #view - ROWS)
    frame.scroll = math.min(frame.scroll or 0, maxScroll)

    -- Status / empty line.
    if self.categoriesReady then
        frame.status:SetText(L["LFG_ClickRefresh"])
    elseif self.searching then
        frame.status:SetText(L["LFG_Searching"])
    elseif self.searchFailed then
        frame.status:SetText(L["LFG_Failed"])
    elseif #view == 0 then
        frame.status:SetText(L["LFG_Empty"])
    else
        frame.status:SetText("")
    end

    local myLevel = (UnitLevel and UnitLevel("player")) or 0
    for i = 1, ROWS do
        local row = frame.rows[i]
        local e = view[i + (frame.scroll or 0)]
        row.entry = e
        if e then
            row:Show()
            local color = e.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
            row.name:SetText((e.name or ""):match("^[^%-]+") or e.name)
            if color then row.name:SetTextColor(color.r, color.g, color.b) else row.name:SetTextColor(1, 1, 1) end
            if e.level and e.level > 0 then
                local near = myLevel > 0 and math.abs(e.level - myLevel) <= 5
                row.level:SetText(e.level)
                if near then row.level:SetTextColor(0.3, 1, 0.3) else row.level:SetTextColor(0.7, 0.7, 0.7) end
            else
                row.level:SetText("")
            end
            row.activity:SetText(e.activity or "")
            -- Info column: zone for solo players, role counts for groups.
            if e.isGroup then
                if e.counts then
                    row.info:SetText(("|cff6699ff%d|r/|cff44ff66%d|r/|cffff7777%d|r"):format(
                        e.counts.TANK or 0, e.counts.HEALER or 0, e.counts.DAMAGER or 0))
                else
                    row.info:SetText("")
                end
            else
                if e.zone then
                    row.info:SetText("|cff99ccff" .. e.zone .. "|r")
                elseif self.db.showPlayerZone then
                    row.info:SetText("|cff555555…|r")
                else
                    row.info:SetText("")
                end
            end
            row.action:SetText(e.isGroup and L["LFG_Join"] or L["LFG_Invite"])
        else
            row:Hide()
        end
    end

    -- Count line (announce truncation rather than hiding it).
    if #view > ROWS then
        local first = (frame.scroll or 0) + 1
        frame.count:SetText(L["LFG_CountScroll"]:format(#view, first, math.min(#view, first + ROWS - 1)))
    else
        frame.count:SetText(L["LFG_Count"]:format(#view))
    end
end

function LFG:Toggle()
    self.window = self.window or CreateWindow()
    if self.window:IsShown() then
        self.window:Hide()
    else
        self.window:Show()
    end
end
