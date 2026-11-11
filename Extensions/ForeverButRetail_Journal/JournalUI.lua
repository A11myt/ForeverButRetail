local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Window frame of the journal in the look of Retail's Adventure Guide (Blizzard_EncounterJournal
-- is not loaded in Forever, so the layout is rebuilt with Blizzard's own texture files by path).
-- Pages: JournalGrid.lua (instance selection) and JournalPages.lua (bosses, overview, loot).
-- Plain frames + Blizzard templates without "$parent" names, so no globals are created.

local L = ns.L
local Journal = ns:GetModule("Journal")

local UI = { pages = {} }
Journal.UI = UI

local WIDTH, HEIGHT = 800, 496
local EJ = "Interface\\EncounterJournal\\"
UI.EJ_PATH = EJ
UI.TEXTURES = EJ .. "UI-EncounterJournalTextures"
UI.PORTRAIT = EJ .. "UI-EJ-PortraitIcon"
UI.ICON_FALLBACK = "Interface\\Icons\\INV_Misc_QuestionMark"
UI.GOLD = { 1, 0.82, 0 }
-- Parchment text colours of the Retail journal.
UI.INK = { 0.25, 0.1484375, 0.02 }
UI.BOSS_TEXT = { 0.827, 0.659, 0.463 }
UI.TITLE_TEXT = { 0.902, 0.788, 0.671 }

-- Parts of UI-EncounterJournalTextures: { left, right, top, bottom, width, height } (from the Retail XML).
UI.PARTS = {
    BossButtonUp = { 0.00195313, 0.63671875, 0.21386719, 0.26757813, 325, 55 },
    BossButtonDown = { 0.00195313, 0.63671875, 0.10253906, 0.15625000, 325, 55 },
    BossButtonHighlight = { 0.00195313, 0.63671875, 0.15820313, 0.21191406, 325, 55 },
    DungeonButtonUp = { 0.00195313, 0.34179688, 0.42871094, 0.52246094, 174, 96 },
    DungeonButtonDown = { 0.00195313, 0.34179688, 0.33300781, 0.42675781, 174, 96 },
    DungeonButtonHighlight = { 0.34570313, 0.68554688, 0.33300781, 0.42675781, 174, 96 },
    DungeonNameBg = { 0.34570313, 0.84570313, 0.42871094, 0.49121094, 256, 64 },
    LootFrame = { 0.00195313, 0.62890625, 0.61816406, 0.66210938, 321, 45 },
    TabUnselected = { 0.25585938, 0.37890625, 0.90332031, 0.95898438, 63, 57 },
    TabSelected = { 0.12890625, 0.25195313, 0.90332031, 0.95898438, 63, 57 },
    TabHighlight = { 0.00195313, 0.12500000, 0.90332031, 0.95898438, 63, 57 },
    TabBossIcon = { 0.85546875, 0.94921875, 0.52441406, 0.56640625, 48, 43 },
    TabBossIconSelected = { 0.90234375, 0.99609375, 0.26953125, 0.31152344, 48, 43 },
    TabLootIcon = { 0.73046875, 0.82421875, 0.61816406, 0.66015625, 48, 43 },
    TabLootIconSelected = { 0.63281250, 0.72656250, 0.61816406, 0.66015625, 48, 43 },
    TabModelIcon = { 0.90234375, 1, 0.662109375, 0.705078125, 48, 43 },
    TabModelIconSelected = { 0.8046875, 0.900390625, 0.662109375, 0.705078125, 48, 43 },
    LeftPageHeader = { 0, 0.755859375, 0.9599609375, 1, 386, 39 },
    RightPageHeader = { 0.755859375, 0, 0.9599609375, 1, 386, 39 },
    HeaderOverview = { 0.359375, 0.99609375, 0.8525390625, 0.880859375, 327, 30 },
    BossModelButton = { 0.50585938, 0.63085938, 0.02246094, 0.08203125, 64, 61 },
}

-- Texture helpers ---------------------------------------------------------------------------

-- TODO(verify): the Interface\EncounterJournal files exist in the Forever client (the addon that
-- uses them is not loaded). Every call checks SetTexture's result so callers can fall back.
function UI.SetFile(texture, path, left, right, top, bottom)
    if not path or not texture:SetTexture(path) then
        return false
    end
    if left then
        texture:SetTexCoord(left, right, top, bottom)
    else
        texture:SetTexCoord(0, 1, 0, 1)
    end
    return true
end

function UI.SetPart(texture, partName, useSize)
    local part = UI.PARTS[partName]
    if not UI.SetFile(texture, UI.TEXTURES, part[1], part[2], part[3], part[4]) then
        return false
    end
    if useSize then
        texture:SetSize(part[5], part[6])
    end
    return true
end

function UI.CreatePart(parent, layer, partName, subLevel)
    local texture = parent:CreateTexture(nil, layer, nil, subLevel)
    UI.SetPart(texture, partName, true)
    return texture
end

-- Atlas from the Retail dump first (Forever repaints some atlases), then the client's own atlas.
function UI.SetAtlas(texture, atlas)
    if ns:SetRetailAtlas(texture, atlas) then
        return true
    end
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        texture:SetAtlas(atlas)
        return true
    end
    return false
end

-- Map-MarkedDefeated is the Retail journal's "boss defeated" mark.
function UI.SetDefeatedMark(texture)
    if not UI.SetAtlas(texture, "Map-MarkedDefeated") then
        texture:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
        texture:SetTexCoord(0, 1, 0, 1)
    end
end

function UI.SetTextColor(fontString, color)
    fontString:SetTextColor(color[1], color[2], color[3])
end

-- Mouse-wheel list with a row pool and a thin position bar ----------------------------------

local ScrollList = {}

function ScrollList:GetVisibleCount()
    return math.max(1, math.floor((self:GetHeight() + self.spacing) / (self.rowHeight + self.spacing)))
end

function ScrollList:Refresh()
    local visible = self:GetVisibleCount()
    local total = #self.entries
    self.offset = math.max(0, math.min(self.offset, total - visible))
    for i = 1, visible do
        local row = self.rows[i]
        if not row then
            row = self.createRow(self)
            row:SetPoint("TOPLEFT", 0, -(i - 1) * (self.rowHeight + self.spacing))
            self.rows[i] = row
        end
        local entry = self.entries[self.offset + i]
        if entry then
            self.updateRow(row, entry)
            row:Show()
        else
            row:Hide()
        end
    end
    for i = visible + 1, #self.rows do
        self.rows[i]:Hide()
    end
    self:UpdateBar(visible, total)
end

function ScrollList:UpdateBar(visible, total)
    if total <= visible then
        self.thumb:Hide()
        return
    end
    local trackHeight = self:GetHeight()
    local thumbHeight = math.max(16, trackHeight * visible / total)
    local position = (trackHeight - thumbHeight) * self.offset / (total - visible)
    self.thumb:SetHeight(thumbHeight)
    self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", self.barOffset, -position)
    self.thumb:Show()
end

function ScrollList:SetEntries(entries, keepOffset)
    self.entries = entries
    if not keepOffset then
        self.offset = 0
    end
    self:Refresh()
end

-- options: rowHeight, spacing, barOffset (x of the bar relative to the list's right edge).
function UI.CreateScrollList(parent, options, createRow, updateRow)
    local list = CreateFrame("Frame", nil, parent)
    for key, func in pairs(ScrollList) do
        list[key] = func
    end
    list.rowHeight, list.spacing = options.rowHeight, options.spacing or 0
    list.barOffset = options.barOffset or 6
    list.createRow, list.updateRow = createRow, updateRow
    list.rows, list.entries, list.offset = {}, {}, 0
    list:EnableMouseWheel(true)
    list:SetScript("OnSizeChanged", function(self) self:Refresh() end)
    list:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta
        self:Refresh()
    end)
    list.thumb = list:CreateTexture(nil, "OVERLAY")
    list.thumb:SetWidth(4)
    list.thumb:SetColorTexture(UI.GOLD[1], UI.GOLD[2], UI.GOLD[3], 0.55)
    list.thumb:Hide()
    return list
end

-- Item tooltip / chat link, shared by the loot rows -------------------------------------------

function UI.ShowItemTooltip(owner, itemID, link)
    if not itemID then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetHyperlink(link or ("item:" .. itemID))
    GameTooltip:Show()
end

-- Shift-click links the item in chat, like Blizzard item buttons.
function UI.HandleItemClick(link)
    if link and IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick then
        HandleModifiedItemClick(link)
    end
end

-- Window ------------------------------------------------------------------------------------

local window

local function SavePosition(frame)
    local point, _, relativePoint, x, y = frame:GetPoint(1)
    Journal.db.windowPoint = { point, relativePoint, x, y }
end

local function RestorePosition(frame)
    local saved = Journal.db.windowPoint
    frame:ClearAllPoints()
    if type(saved) == "table" and saved[1] then
        frame:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        frame:SetPoint("CENTER", 0, 40)
    end
end

-- ESC closes the window. Keys are always passed on to the game (propagate = true), except the
-- ESC that closes us. SetPropagateKeyboardInput is restricted in combat, so it is only called
-- out of combat; in combat ESC simply reaches the game menu as usual.
local function SetupEscapeKey(frame)
    if not (frame.SetPropagateKeyboardInput and frame.EnableKeyboard) then
        return
    end
    ns:RunOutOfCombat(function()
        frame:SetPropagateKeyboardInput(true)
        frame:EnableKeyboard(true)
    end, "JournalWindow:KeyboardSetup")
    frame:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then
            return
        end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            self:Hide()
            C_Timer.After(0, function()
                ns:RunOutOfCombat(function() self:SetPropagateKeyboardInput(true) end, "JournalWindow:Keyboard")
            end)
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)
end

-- Rock background, metal border with portrait ring (layout "PortraitFrameTemplate"), title.
local function CreateChrome(frame)
    local bg = frame:CreateTexture(nil, "BACKGROUND", nil, -6)
    bg:SetPoint("TOPLEFT", 2, -21)
    bg:SetPoint("BOTTOMRIGHT", -2, 2)
    if bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", "REPEAT", "REPEAT") then
        bg:SetHorizTile(true)
        bg:SetVertTile(true)
    else
        bg:SetColorTexture(0.08, 0.08, 0.1, 0.97)
    end

    -- NineSlicePanelMixin reads the layout from the parent's layoutType in OnLoad.
    frame.layoutType = "PortraitFrameTemplate"
    frame.NineSlice = CreateFrame("Frame", nil, frame, "NineSlicePanelTemplate")

    local portraitHolder = CreateFrame("Frame", nil, frame)
    portraitHolder:SetSize(1, 1)
    portraitHolder:SetPoint("TOPLEFT")
    portraitHolder:SetFrameLevel(frame.NineSlice:GetFrameLevel() + 1)
    local portrait = portraitHolder:CreateTexture(nil, "OVERLAY")
    portrait:SetSize(62, 62)
    portrait:SetPoint("TOPLEFT", -5, 7)
    if not UI.SetFile(portrait, UI.PORTRAIT) then
        portrait:SetTexture(UI.ICON_FALLBACK)
    end
    local mask = portraitHolder:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetPoint("TOPLEFT", portrait, "TOPLEFT", 2, 0)
    mask:SetPoint("BOTTOMRIGHT", portrait, "BOTTOMRIGHT", -2, 4)
    portrait:AddMaskTexture(mask)

    frame.title = portraitHolder:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    frame.title:SetPoint("TOPLEFT", frame, "TOPLEFT", 58, -6)
    frame.title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -24, -6)
    frame.title:SetText(L["Journal_Title"])

    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", 1, 0)
    close:SetScript("OnClick", function() frame:Hide() end)
end

-- Navigation: home button and breadcrumbs (instance > boss), like Retail's NavBar.
local function CreateCrumb(parent, anchor, onClick)
    local crumb = CreateFrame("Button", nil, parent)
    crumb:SetHeight(22)
    crumb:SetPoint("LEFT", anchor, "RIGHT", 6, 0)
    crumb.arrow = crumb:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    crumb.arrow:SetPoint("LEFT")
    crumb.arrow:SetText(">")
    crumb.text = crumb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    crumb.text:SetPoint("LEFT", crumb.arrow, "RIGHT", 6, 0)
    crumb:SetScript("OnClick", onClick)
    crumb:SetScript("OnEnter", function(self) self.text:SetTextColor(1, 1, 1) end)
    crumb:SetScript("OnLeave", function(self) UI.SetTextColor(self.text, UI.GOLD) end)
    return crumb
end

local function SetCrumb(crumb, text)
    crumb:SetShown(text ~= nil)
    if text then
        crumb.text:SetText(text)
        crumb:SetWidth(crumb.arrow:GetStringWidth() + crumb.text:GetStringWidth() + 8)
    end
end

local function CreateNavigation(frame)
    local home = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    home:SetSize(96, 22)
    home:SetPoint("TOPLEFT", 61, -30)
    home:SetText(L["Journal_Home"])
    home:SetScript("OnClick", function() Journal:ShowGrid() end)
    frame.crumbEntry = CreateCrumb(frame, home, function() Journal:SelectBoss(nil) end)
    frame.crumbBoss = CreateCrumb(frame, frame.crumbEntry, function() end)
end

-- Bottom tabs "Dungeons" / "Raids" (PanelTabButtonTemplate, as Retail's tier tabs).
local KINDS = { "dungeon", "raid" }

local function CreateKindTabs(frame)
    frame.kindTabs = {}
    local labels = { L["Journal_TabDungeons"], L["Journal_TabRaids"] }
    for index, kind in ipairs(KINDS) do
        local tab = CreateFrame("Button", nil, frame, "PanelTabButtonTemplate")
        tab.kind = kind
        tab:SetText(labels[index])
        if index == 1 then
            tab:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 11, 2)
        else
            tab:SetPoint("LEFT", frame.kindTabs[index - 1], "RIGHT", 3, 0)
        end
        tab:SetScript("OnClick", function(self)
            UI.state.kind = self.kind
            Journal:ShowGrid()
        end)
        frame.kindTabs[index] = tab
    end
end

local function UpdateKindTabs()
    for _, tab in ipairs(window.kindTabs) do
        if PanelTemplates_TabResize then
            PanelTemplates_TabResize(tab, 0)
        end
        if tab.kind == UI.state.kind and PanelTemplates_SelectTab then
            PanelTemplates_SelectTab(tab)
            -- On an instance page the selected tab leads back to the grid, so it stays clickable.
            tab:SetEnabled(UI.state.entry ~= nil)
        elseif PanelTemplates_DeselectTab then
            PanelTemplates_DeselectTab(tab)
        end
    end
end

local function CreateWindow()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition(self)
    end)
    frame:SetScript("OnHide", function(self) self:SetFrameStrata("HIGH") end)
    frame:Hide()
    CreateChrome(frame)
    CreateNavigation(frame)
    CreateKindTabs(frame)
    SetupEscapeKey(frame)
    RestorePosition(frame)

    frame.inset = CreateFrame("Frame", nil, frame, "InsetFrameTemplate")
    frame.inset:SetPoint("TOPLEFT", 4, -60)
    frame.inset:SetPoint("BOTTOMRIGHT", -4, 5)
    for name, page in pairs(UI.pages) do
        page.frame = page.Create(frame.inset)
        page.frame:SetFrameLevel(frame.inset:GetFrameLevel() + 3)
        page.frame:Hide()
        page.name = name
    end
    return frame
end

-- Page switching and state ------------------------------------------------------------------

-- kind = grid tab; entryKey/bossKey = open instance and boss; tab = "overview" | "loot" | "model".
UI.state = { kind = "dungeon", tab = "overview", onlyMissing = false }

local function ShowPage(name, keepOffsets)
    for pageName, page in pairs(UI.pages) do
        page.frame:SetShown(pageName == name)
    end
    UI.pages[name].Refresh(keepOffsets)
    local entry = UI.state.entry
    local boss = entry and UI.state.bossKey and Journal:GetBossByKey(entry, UI.state.bossKey)
    SetCrumb(window.crumbEntry, name == "encounter" and entry and entry.name or nil)
    SetCrumb(window.crumbBoss, name == "encounter" and boss and boss.name or nil)
    UpdateKindTabs()
end

local function CurrentPageName()
    return UI.state.entry and "encounter" or "grid"
end

function Journal:ShowGrid()
    if not window then
        return
    end
    UI.state.entry, UI.state.bossKey = nil, nil
    ShowPage("grid")
end

-- Opens an instance (and optionally one boss) by entry key.
function Journal:OpenEntry(key, bossKey)
    local entry = self:GetEntry(key)
    if not entry then
        return
    end
    if not (window and window:IsShown()) then
        self:ShowWindow(true)
    end
    UI.state.entry, UI.state.bossKey = entry, bossKey
    UI.state.kind = entry.kind
    ShowPage("encounter")
end

function Journal:SelectBoss(bossKey)
    if not (window and UI.state.entry) then
        return
    end
    UI.state.bossKey = bossKey
    ShowPage("encounter", "bosses")
end

function Journal:SelectTab(tab)
    UI.state.tab = tab
    if window and UI.state.entry then
        ShowPage("encounter", "bosses")
    end
end

-- skipInitial: the caller selects the page itself.
function Journal:ShowWindow(skipInitial)
    window = window or CreateWindow()
    window:Show()
    window:Raise()
    if skipInitial then
        return
    end
    local current = self:GetCurrentEntry()
    if current then
        self:OpenEntry(current.key)
    elseif UI.state.entry then
        -- Rebuilt: kills and discovered bosses may have changed while the window was closed.
        self:OpenEntry(UI.state.entry.key, UI.state.bossKey)
    else
        self:ShowGrid()
    end
end

-- Opened from the world map: the map may use a higher strata than the window.
function Journal:ShowWindowAbove(frame)
    self:ShowWindow(true)
    local strata = frame and frame.GetFrameStrata and frame:GetFrameStrata()
    if strata and strata ~= "HIGH" and strata ~= "BACKGROUND" and strata ~= "LOW" and strata ~= "MEDIUM" then
        window:SetFrameStrata(strata)
    end
    window:Raise()
end

function Journal:HideWindow()
    if window then
        window:Hide()
    end
end

function Journal:ToggleWindow()
    if window and window:IsShown() then
        window:Hide()
    else
        self:ShowWindow()
    end
end

-- Called after new loot, kills or item data; keeps scroll positions.
function Journal:RefreshWindow()
    if not (window and window:IsShown()) then
        return
    end
    if UI.state.entry then
        UI.state.entry = self:GetEntry(UI.state.entry.key) or UI.state.entry
    end
    ShowPage(CurrentPageName(), true)
end

function Journal:OnInstanceEntered()
    local current = self:GetCurrentEntry()
    if current and window and window:IsShown() then
        self:OpenEntry(current.key)
    end
end
