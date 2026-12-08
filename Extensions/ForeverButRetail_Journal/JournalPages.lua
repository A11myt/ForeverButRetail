local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Instance page like Retail's encounter frame: open book (UI-EJ-JournalBG), boss buttons on the
-- left page, on the right page the instance picture (no boss selected), the boss overview or the
-- loot list; side tabs switch between overview and loot.

local L = ns.L
local Journal = ns:GetModule("Journal")
local UI = Journal.UI

local BOSS_ROW, BOSS_GAP = 55, 2
local LOOT_ROW, LOOT_GAP = 45, 4
local QUEST_ROW, QUEST_GAP, QUEST_INDENT = 24, 2, 16
local JOURNAL_BG = UI.EJ_PATH .. "UI-EJ-JournalBG"
local LORE_PATH = UI.EJ_PATH .. "UI-EJ-LOREBG-"
local BOSS_PORTRAIT = UI.EJ_PATH .. "UI-EJ-BOSS-Default"
local OWNED_ICON = "Interface\\RaidFrame\\ReadyCheck-Ready"
local QUEST_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"

local page = {}
UI.pages.encounter = page

local function State()
    return UI.state
end

local function SelectedBoss()
    local state = State()
    return state.entry and state.bossKey and Journal:GetBossByKey(state.entry, state.bossKey)
end

local function FormatTime(timestamp)
    return timestamp and date(L["Journal_DateFormat"], timestamp) or L["Journal_Never"]
end

-- Boss buttons (left page) --------------------------------------------------------------------

local function CreateBossButton(list)
    local button = CreateFrame("Button", nil, list)
    button:SetSize(325, BOSS_ROW)
    button:SetNormalTexture(UI.TEXTURES)
    button:SetPushedTexture(UI.TEXTURES)
    button:SetHighlightTexture(UI.TEXTURES)
    UI.SetPart(button:GetNormalTexture(), "BossButtonUp")
    UI.SetPart(button:GetPushedTexture(), "BossButtonDown")
    UI.SetPart(button:GetHighlightTexture(), "BossButtonHighlight")

    local art = CreateFrame("Frame", nil, button)
    art:SetAllPoints()
    art:SetFrameLevel(button:GetFrameLevel() + 2)
    button.creature = art:CreateTexture(nil, "OVERLAY")
    button.creature:SetSize(128, 64)
    button.creature:SetPoint("TOPLEFT", -4, 13)
    if not UI.SetFile(button.creature, BOSS_PORTRAIT) then
        button.creature:Hide()
    end
    -- Bust of the boss instead of the "?" picture when the NPC ID is known (Retail shows a portrait).
    button.portrait = CreateFrame("PlayerModel", nil, art)
    button.portrait:SetSize(92, 58)
    button.portrait:SetPoint("BOTTOMLEFT", 6, 3)
    button.portrait:EnableMouse(false)
    button.defeated = art:CreateTexture(nil, "OVERLAY", nil, 2)
    button.defeated:SetSize(18, 18)
    button.defeated:SetPoint("BOTTOMLEFT", 4, 2)
    UI.SetDefeatedMark(button.defeated)

    button.text = art:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    button.text:SetSize(170, 40)
    button.text:SetPoint("LEFT", 105, -3)
    button.text:SetJustifyH("LEFT")
    UI.SetTextColor(button.text, UI.BOSS_TEXT)
    button.count = art:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    button.count:SetPoint("RIGHT", -14, -2)
    button.count:SetTextColor(0.7, 0.62, 0.5)

    button:SetScript("OnClick", function(self)
        Journal:SelectBoss(self.boss.key)
    end)
    return button
end

local function UpdateBossButton(button, boss)
    local entry = State().entry
    button.boss = boss
    button.text:SetText(boss.name)
    local hasModel = type(boss.npcID) == "number"
    if hasModel and button.portrait.npcID ~= boss.npcID then
        button.portrait:SetCreature(boss.npcID)
        button.portrait:SetPortraitZoom(0.85)
        button.portrait.npcID = boss.npcID
    end
    button.portrait:SetShown(hasModel)
    button.creature:SetShown(not hasModel and button.creature:GetTexture() ~= nil)
    button.defeated:SetShown(Journal:IsBossKilled(entry.key, boss.key))
    local log = Journal:GetKillLog(entry.key, boss.key)
    local kills = math.max(log and log.count or 0, Journal:GetBossKills(entry.key, boss.key))
    button.count:SetText(kills > 0 and L["Journal_KillCountShort"]:format(kills) or "")
    if boss.key == State().bossKey then
        button:LockHighlight()
    else
        button:UnlockHighlight()
    end
end

-- Loot rows (right page) ----------------------------------------------------------------------

local function CreateLootRow(list)
    local row = CreateFrame("Button", nil, list)
    row:SetSize(321, LOOT_ROW)
    row.icon = row:CreateTexture(nil, "BACKGROUND")
    row.icon:SetSize(42, 42)
    row.icon:SetPoint("TOPLEFT", 2, -2)
    row.frame = UI.CreatePart(row, "BORDER", "LootFrame")
    row.frame:SetPoint("LEFT")
    row.iconBorder = row:CreateTexture(nil, "OVERLAY")
    row.iconBorder:SetAllPoints(row.icon)
    row.iconBorder:SetTexture("Interface\\Common\\WhiteIconFrame")
    row.owned = row:CreateTexture(nil, "OVERLAY", nil, 2)
    row.owned:SetSize(16, 16)
    row.owned:SetPoint("BOTTOMRIGHT", row.icon, "BOTTOMRIGHT", 3, -3)
    row.owned:SetTexture(OWNED_ICON)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    row.name:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 7, -7)
    row.name:SetWidth(205)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.count = row:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    row.count:SetPoint("TOPRIGHT", -8, -8)
    UI.SetTextColor(row.count, UI.INK)
    row.slot = row:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    row.slot:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 7, 5)
    row.slot:SetJustifyH("LEFT")
    UI.SetTextColor(row.slot, UI.INK)
    row.extra = row:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    row.extra:SetPoint("BOTTOMRIGHT", -8, 7)
    row.extra:SetJustifyH("RIGHT")
    row.extra:SetWidth(140)
    row.extra:SetWordWrap(false)
    UI.SetTextColor(row.extra, UI.INK)

    row:SetScript("OnEnter", function(self) UI.ShowItemTooltip(self, self.itemID, self.link) end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    row:SetScript("OnClick", function(self) UI.HandleItemClick(self.link) end)
    return row
end

local function SlotText(equipLoc, subType)
    local slot = equipLoc and equipLoc ~= "" and _G[equipLoc]
    return type(slot) == "string" and slot or "", subType or ""
end

local function UpdateLootRow(row, item)
    local entry = State().entry
    local name, link, quality, icon, equipLoc, subType = Journal:GetItemDisplay(item.itemID)
    row.itemID, row.link = item.itemID, link
    row.icon:SetTexture(icon or UI.ICON_FALLBACK)
    local r, g, b = 1, 1, 1
    if quality then
        r, g, b = C_Item.GetItemQualityColor(quality)
    end
    row.iconBorder:SetVertexColor(r, g, b)
    row.name:SetText(name or L["Journal_ItemLoading"])
    row.name:SetTextColor(r, g, b)
    local slot, armorType = SlotText(equipLoc, subType)
    row.owned:SetShown(Journal:IsItemOwned(item.itemID))
    local kills = Journal:GetBossKills(entry.key, item.bossKey)
    if item.count == 0 then
        row.count:SetText(L["Journal_NotSeenYet"])
    elseif kills >= item.count and kills > 0 then
        row.count:SetText(L["Journal_DropCount"]:format(item.count, kills))
    else
        row.count:SetText(L["Journal_DropCountSimple"]:format(item.count))
    end
    if State().bossKey then
        row.slot:SetText(slot)
        row.extra:SetText(armorType)
    else
        -- Whole instance: the boss name takes the armour type's place.
        local boss = Journal:GetBossByKey(entry, item.bossKey)
        row.slot:SetText(slot ~= "" and armorType ~= "" and (slot .. ", " .. armorType) or (slot .. armorType))
        row.extra:SetText(boss and boss.name or "")
    end
end

-- Quest rows (right page, Quests tab) ---------------------------------------------------------

local function SetQuestIcon(texture, state)
    -- Rows are reused: a file after an atlas needs its full tex coords back.
    local atlas = state ~= "done" and (state == "active" and "QuestTurnin" or "QuestNormal") or nil
    if atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas) then
        texture:SetAtlas(atlas)
    else
        texture:SetTexture(state == "done" and OWNED_ICON or QUEST_ICON)
        texture:SetTexCoord(0, 1, 0, 1)
    end
end

local function CreateQuestRow(list)
    local row = CreateFrame("Button", nil, list)
    row:SetSize(321, QUEST_ROW)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
    row.name:SetPoint("RIGHT", -6, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.header = row:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    row.header:SetPoint("BOTTOMLEFT", 4, 3)
    UI.SetTextColor(row.header, UI.INK)
    row.line = row:CreateTexture(nil, "ARTWORK")
    row.line:SetHeight(1)
    row.line:SetPoint("BOTTOMLEFT", 2, 1)
    row.line:SetPoint("BOTTOMRIGHT", -2, 1)
    row.line:SetColorTexture(UI.INK[1], UI.INK[2], UI.INK[3], 0.35)
    row.highlight = row:CreateTexture(nil, "HIGHLIGHT")
    row.highlight:SetAllPoints()
    row.highlight:SetColorTexture(1, 0.82, 0, 0.12)
    row:SetScript("OnEnter", function(self)
        if self.quest then
            Journal:ShowQuestTooltip(self, self.quest)
        end
    end)
    row:SetScript("OnLeave", GameTooltip_Hide)
    return row
end

local function UpdateQuestRow(row, entry)
    local isHeader = entry.header ~= nil
    row.quest = entry.quest
    row.header:SetShown(isHeader)
    row.line:SetShown(isHeader)
    row.icon:SetShown(not isHeader)
    row.name:SetShown(not isHeader)
    row.highlight:SetAlpha(isHeader and 0 or 1)
    if isHeader then
        row.header:SetText(entry.header)
        return
    end
    local quest = entry.quest
    local state = Journal:GetQuestState(quest.id)
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", 4 + entry.depth * QUEST_INDENT, 0)
    SetQuestIcon(row.icon, state)
    local text = Journal:GetQuestTitle(quest)
    if quest.pre then
        text = text .. " " .. L["Journal_QuestPre"]
    end
    row.name:SetText(text)
    -- Done quests fade out; prequests are a little lighter than the quests inside the dungeon.
    local alpha = state == "done" and 0.5 or (quest.pre and 0.75 or 1)
    row.name:SetTextColor(UI.INK[1], UI.INK[2], UI.INK[3], alpha)
end

-- Page layout ---------------------------------------------------------------------------------

local function CreateTab(parent, iconPart, selectedPart, tooltip, tab)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(63, 57)
    button:SetFrameLevel(parent:GetFrameLevel() + 10)
    button:SetNormalTexture(UI.TEXTURES)
    button:SetHighlightTexture(UI.TEXTURES, "ADD")
    UI.SetPart(button:GetNormalTexture(), "TabUnselected")
    UI.SetPart(button:GetHighlightTexture(), "TabHighlight")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(48, 43)
    button.icon:SetPoint("RIGHT", -6, 0)
    button.iconPart, button.selectedPart, button.tab = iconPart, selectedPart, tab
    if iconPart == nil then
        -- Retail has no quest tab: the quest "!" icon, smaller than the 48x43 tab art.
        button.icon:SetSize(26, 26)
        button.icon:ClearAllPoints()
        button.icon:SetPoint("RIGHT", -17, 0)
        button.icon:SetTexture(QUEST_ICON)
    end
    button:SetScript("OnClick", function(self) Journal:SelectTab(self.tab) end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(tooltip)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function UpdateTab(button, selected)
    UI.SetPart(button:GetNormalTexture(), selected and "TabSelected" or "TabUnselected")
    if button.iconPart then
        UI.SetPart(button.icon, selected and button.selectedPart or button.iconPart)
    else
        button.icon:SetDesaturated(not selected)
    end
end

local function CreateLeftPage(info)
    UI.CreatePart(info, "BACKGROUND", "LeftPageHeader", 3):SetPoint("TOPLEFT", 0, -11)

    local instanceButton = CreateFrame("Button", nil, info)
    instanceButton:SetSize(64, 61)
    instanceButton:SetPoint("TOPLEFT", 0, -3)
    instanceButton:SetNormalTexture(UI.TEXTURES)
    instanceButton:SetHighlightTexture(UI.TEXTURES, "ADD")
    UI.SetPart(instanceButton:GetNormalTexture(), "BossModelButton")
    UI.SetPart(instanceButton:GetHighlightTexture(), "BossModelButton")
    instanceButton.icon = instanceButton:CreateTexture(nil, "BACKGROUND")
    instanceButton.icon:SetSize(40, 40)
    instanceButton.icon:SetPoint("CENTER")
    instanceButton:SetScript("OnClick", function() Journal:SelectBoss(nil) end)
    info.instanceButton = instanceButton

    info.instanceTitle = info:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    info.instanceTitle:SetPoint("TOPLEFT", 60, -16)
    info.instanceTitle:SetWidth(290)
    info.instanceTitle:SetJustifyH("LEFT")
    info.instanceTitle:SetWordWrap(false)
    -- Light text: the line sits on the dark page header shadow, where dark ink was barely readable.
    info.instanceInfo = info:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    info.instanceInfo:SetPoint("TOPLEFT", info.instanceTitle, "BOTTOMLEFT", 0, -4)
    UI.SetTextColor(info.instanceInfo, UI.BOSS_TEXT)

    info.bosses = UI.CreateScrollList(info, { rowHeight = BOSS_ROW, spacing = BOSS_GAP, barOffset = 2 },
        CreateBossButton, UpdateBossButton)
    -- Starts below the title + info line: boss portraits reach 13 px above their button.
    info.bosses:SetSize(338, 364)
    info.bosses:SetPoint("BOTTOMLEFT", 25, 1)
    info.noBosses = info:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    info.noBosses:SetPoint("TOP", info.bosses, "TOP", -10, -30)
    info.noBosses:SetWidth(280)
    UI.SetTextColor(info.noBosses, UI.INK)
end

-- Instance picture with the name banner (Retail's instance lore page).
local function CreateLorePanel(info)
    local lore = CreateFrame("Frame", nil, info)
    lore:SetSize(390, 425)
    lore:SetPoint("BOTTOMRIGHT", -1, 2)
    lore.bg = lore:CreateTexture(nil, "BACKGROUND")
    lore.bg:SetSize(390, 330)
    lore.bg:SetPoint("TOP", 3, -9)
    lore.titleBG = UI.CreatePart(lore, "ARTWORK", "DungeonNameBg")
    lore.titleBG:SetPoint("TOP", lore.bg, "TOP", 0, -38)
    lore.title = lore:CreateFontString(nil, "OVERLAY", "QuestFont_Super_Huge")
    lore.title:SetSize(320, 35)
    lore.title:SetPoint("TOP", 0, -48)
    lore.facts = lore:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    lore.facts:SetPoint("TOPLEFT", 30, -346)
    lore.facts:SetWidth(330)
    lore.facts:SetJustifyH("LEFT")
    lore.facts:SetSpacing(3)
    UI.SetTextColor(lore.facts, UI.INK)

    info.lore = lore
end

local function CreateOverviewPanel(info)
    local overview = CreateFrame("Frame", nil, info)
    overview:SetSize(345, 382)
    overview:SetPoint("BOTTOMRIGHT", -5, 1)
    local header = UI.CreatePart(overview, "ARTWORK", "HeaderOverview")
    header:SetPoint("TOPLEFT", 4, -6)
    local headerText = overview:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    headerText:SetPoint("LEFT", header, "LEFT", 12, 0)
    headerText:SetText(L["Journal_TabOverview"])
    overview.text = overview:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    overview.text:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 8, -12)
    overview.text:SetWidth(310)
    overview.text:SetJustifyH("LEFT")
    overview.text:SetSpacing(4)
    UI.SetTextColor(overview.text, UI.INK)

    -- Second section like Retail's ability headers.
    overview.tipsHeader = UI.CreatePart(overview, "ARTWORK", "HeaderOverview")
    overview.tipsHeader:SetPoint("TOPLEFT", overview.text, "BOTTOMLEFT", -8, -16)
    overview.tipsTitle = overview:CreateFontString(nil, "OVERLAY", "GameFontNormalMed3")
    overview.tipsTitle:SetPoint("LEFT", overview.tipsHeader, "LEFT", 12, 0)
    overview.tipsTitle:SetText(L["Journal_TipsHeader"])
    overview.tips = overview:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    overview.tips:SetPoint("TOPLEFT", overview.tipsHeader, "BOTTOMLEFT", 8, -12)
    overview.tips:SetWidth(310)
    overview.tips:SetJustifyH("LEFT")
    overview.tips:SetSpacing(4)
    UI.SetTextColor(overview.tips, UI.INK)
    info.overview = overview
end

-- Model tab like Retail: dungeon background, paper frame shadow on top, boss name, drag rotates.
local MODEL_BG = "Interface\\EncounterJournal\\UI-EJ-BACKGROUND-Default"
local MODEL_FRAME = "Interface\\EncounterJournal\\UI-EJ-BossModelPaperFrame"

local function CreateModelPanel(info)
    local panel = CreateFrame("Frame", nil, info)
    panel:SetSize(345, 382)
    panel:SetPoint("BOTTOMRIGHT", -5, 1)
    local bg = panel:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    if not UI.SetFile(bg, MODEL_BG, 0.76953125, 0, 0, 0.830078125) then
        bg:SetColorTexture(0.12, 0.1, 0.08, 1)
    end
    local model = CreateFrame("PlayerModel", nil, panel)
    model:SetPoint("TOPLEFT", 6, -36)
    model:SetPoint("BOTTOMRIGHT", -6, 6)
    model:EnableMouse(true)
    -- OnUpdate only while dragging (rotating), not every frame the tab is open.
    local function RotateWithCursor(self)
        local x = GetCursorPosition()
        self.facing = (self.facing or 0) + (x - self.dragX) * 0.01
        self.dragX = x
        self:SetFacing(self.facing)
    end
    model:SetScript("OnMouseDown", function(self)
        self.dragX = GetCursorPosition()
        ns:SetScript(self, "OnUpdate", RotateWithCursor)
    end)
    model:SetScript("OnMouseUp", function(self)
        self.dragX = nil
        ns:SetScript(self, "OnUpdate", nil)
    end)
    local shadowFrame = CreateFrame("Frame", nil, panel)
    shadowFrame:SetAllPoints()
    shadowFrame:SetFrameLevel(model:GetFrameLevel() + 1)
    local shadow = shadowFrame:CreateTexture(nil, "OVERLAY")
    shadow:SetAllPoints()
    if not UI.SetFile(shadow, MODEL_FRAME, 0.767578125, 0, 0, 0.828125) then
        shadow:Hide()
    end
    panel.name = shadowFrame:CreateFontString(nil, "OVERLAY", "QuestTitleFontBlackShadow")
    panel.name:SetPoint("TOP", 0, -14)
    panel.hint = shadowFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    panel.hint:SetPoint("BOTTOM", 0, 12)
    panel.hint:SetText(L["Journal_ModelHint"])
    panel.model = model
    info.model = panel
end

local MODEL_FACING = -0.4

-- Same boss again (window refreshes on item data, loot, kills): keep the model and the rotation.
local function ShowBossModel(model, npcID)
    if type(npcID) ~= "number" then
        model.npcID = nil
        model:Hide()
        return
    end
    if model.npcID ~= npcID then
        model.npcID = npcID
        model:SetCreature(npcID)
        model.facing = MODEL_FACING
        model:SetFacing(MODEL_FACING)
    end
    model:Show()
end

local function CreateLootPanel(info)
    local loot = CreateFrame("Frame", nil, info)
    loot:SetSize(345, 382)
    loot:SetPoint("BOTTOMRIGHT", -5, 1)
    loot.filter = CreateFrame("CheckButton", nil, loot, "UICheckButtonArtTemplate")
    loot.filter:SetSize(24, 24)
    loot.filter:SetPoint("TOPLEFT", 4, -2)
    loot.filter:SetScript("OnClick", function(self)
        State().onlyMissing = self:GetChecked() and true or false
        Journal:RefreshWindow()
    end)
    -- Filter label left, item count right in the small font; both width-limited so the German
    -- texts ("Nur fehlende Gegenstände" / "0 von 0 Gegenständen") cannot run into each other.
    local label = loot:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    label:SetPoint("LEFT", loot.filter, "RIGHT", 2, 0)
    label:SetWidth(175)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(false)
    label:SetText(L["Journal_OnlyMissing"])
    UI.SetTextColor(label, UI.INK)
    loot.summary = loot:CreateFontString(nil, "OVERLAY", "GameFontBlackSmall")
    loot.summary:SetPoint("TOPRIGHT", -22, -9)
    loot.summary:SetWidth(120)
    loot.summary:SetJustifyH("RIGHT")
    loot.summary:SetWordWrap(false)
    UI.SetTextColor(loot.summary, UI.INK)

    loot.list = UI.CreateScrollList(loot, { rowHeight = LOOT_ROW, spacing = LOOT_GAP, barOffset = 4 },
        CreateLootRow, UpdateLootRow)
    loot.list:SetPoint("TOPLEFT", 4, -30)
    loot.list:SetPoint("BOTTOMRIGHT", -16, 2)
    loot.empty = loot:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    loot.empty:SetPoint("TOP", 0, -90)
    loot.empty:SetWidth(290)
    loot.empty:SetSpacing(3)
    UI.SetTextColor(loot.empty, UI.INK)
    info.loot = loot
end

local function CreateQuestPanel(info)
    local quests = CreateFrame("Frame", nil, info)
    quests:SetSize(345, 382)
    quests:SetPoint("BOTTOMRIGHT", -5, 1)
    quests.summary = quests:CreateFontString(nil, "OVERLAY", "GameFontBlackSmall")
    quests.summary:SetPoint("TOPLEFT", 8, -9)
    quests.summary:SetPoint("TOPRIGHT", -22, -9)
    quests.summary:SetJustifyH("LEFT")
    UI.SetTextColor(quests.summary, UI.INK)
    quests.list = UI.CreateScrollList(quests, { rowHeight = QUEST_ROW, spacing = QUEST_GAP, barOffset = 4 },
        CreateQuestRow, UpdateQuestRow)
    quests.list:SetPoint("TOPLEFT", 4, -26)
    quests.list:SetPoint("BOTTOMRIGHT", -16, 2)
    quests.empty = quests:CreateFontString(nil, "OVERLAY", "GameFontBlack")
    quests.empty:SetPoint("TOP", 0, -90)
    quests.empty:SetWidth(290)
    quests.empty:SetSpacing(3)
    UI.SetTextColor(quests.empty, UI.INK)
    info.quests = quests
end

function page.Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", 0, -2)
    frame:SetPoint("BOTTOMRIGHT", -3, 0)

    local info = CreateFrame("Frame", nil, frame)
    info:SetSize(785, 425)
    info:SetPoint("BOTTOMRIGHT", -1, 2)
    info.bg = info:CreateTexture(nil, "BACKGROUND")
    info.bg:SetSize(785, 425)
    info.bg:SetPoint("BOTTOMRIGHT")
    if not UI.SetFile(info.bg, JOURNAL_BG, 0, 0.766601562, 0, 0.830078125) then
        info.bg:SetColorTexture(0.86, 0.78, 0.62, 1)
    end
    info.rightShadow = UI.CreatePart(info, "BACKGROUND", "RightPageHeader", 3)
    info.rightShadow:SetPoint("TOPRIGHT", 0, -11)
    info.encounterTitle = info:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    info.encounterTitle:SetPoint("BOTTOMLEFT", info, "TOPRIGHT", -350, -36)
    info.encounterTitle:SetWidth(320)
    info.encounterTitle:SetJustifyH("LEFT")
    info.encounterTitle:SetWordWrap(false)
    UI.SetTextColor(info.encounterTitle, UI.TITLE_TEXT)

    CreateLeftPage(info)
    CreateLorePanel(info)
    CreateOverviewPanel(info)
    CreateLootPanel(info)
    CreateModelPanel(info)
    CreateQuestPanel(info)

    info.overviewTab = CreateTab(info, "TabBossIcon", "TabBossIconSelected", L["Journal_TabOverview"], "overview")
    info.overviewTab:SetPoint("TOPLEFT", info, "TOPRIGHT", -12, -35)
    info.lootTab = CreateTab(info, "TabLootIcon", "TabLootIconSelected", L["Journal_TabLoot"], "loot")
    info.lootTab:SetPoint("TOP", info.overviewTab, "BOTTOM", 0, 2)
    info.modelTab = CreateTab(info, "TabModelIcon", "TabModelIconSelected", L["Journal_TabModel"], "model")
    info.modelTab:SetPoint("TOP", info.lootTab, "BOTTOM", 0, 2)
    info.questTab = CreateTab(info, nil, nil, L["Journal_TabQuests"], "quests")
    info.questTab:SetPoint("TOP", info.modelTab, "BOTTOM", 0, 2)
    frame.info = info
    return frame
end

-- Refresh -------------------------------------------------------------------------------------

local function RefreshLeftPage(info, entry, keepOffset)
    UI.SetTileArt(info.instanceButton.icon, entry)
    info.instanceTitle:SetText(entry.name)
    info.instanceInfo:SetText(Journal:FormatLevelRange(entry) .. "  ·  "
        .. L["Journal_BossesKilled"]:format(Journal:CountKilledBosses(entry), #entry.bosses))
    info.bosses:SetEntries(entry.bosses, keepOffset)
    info.noBosses:SetText(#entry.bosses == 0 and L["Journal_NoBossesYet"] or "")
end

local function LoreFacts(entry)
    local lines = { Journal:FormatLevelRange(entry) }
    if entry.zone then
        lines[#lines + 1] = entry.zone .. "  ·  " .. Journal:FormatFaction(entry)
    end
    local _, _, _, stateKey = Journal:GetLevelColor(entry)
    if stateKey then
        lines[#lines + 1] = L[stateKey]
    end
    if entry.discovered then
        lines[#lines + 1] = L["Journal_DiscoveredTip"]
    end
    local entrance = Journal:GetEntrance(entry.key)
    lines[#lines + 1] = entrance and L["Journal_EntranceKnown"] or L["Journal_EntranceUnknown"]
    return table.concat(lines, "\n")
end

local function RefreshLore(lore, entry)
    if not (entry.art and UI.SetFile(lore.bg, LORE_PATH .. entry.art, 0, 0.7617187, 0, 0.65625))
        and not UI.SetFile(lore.bg, LORE_PATH .. "Default", 0, 0.7617187, 0, 0.65625) then
        lore.bg:SetColorTexture(0.3, 0.25, 0.18, 1)
    end
    lore.title:SetText(entry.name)
    lore.facts:SetText(LoreFacts(entry))
end

local function RefreshOverview(overview, entry, boss)
    local log = Journal:GetKillLog(entry.key, boss.key)
    local looted = Journal:GetBossKills(entry.key, boss.key)
    local lines = {}
    if not Journal:IsBossKilled(entry.key, boss.key) then
        lines[1] = L["Journal_NotKilled"]
    else
        lines[1] = L["Journal_Killed"]:format(math.max(log and log.count or 0, looted))
        lines[2] = L["Journal_FirstKill"]:format(FormatTime(log and log.first))
        lines[3] = L["Journal_LastKill"]:format(FormatTime(log and log.last))
    end
    lines[#lines + 1] = L["Journal_Kills"]:format(looted)
    local loot, missing = Journal:GetBossLoot(entry.key, boss.key), 0
    for _, item in ipairs(loot) do
        if not Journal:IsItemOwned(item.itemID) then
            missing = missing + 1
        end
    end
    lines[#lines + 1] = L["Journal_LootLearned"]:format(#loot, missing)
    if #loot == 0 then
        lines[#lines + 1] = " "
        lines[#lines + 1] = L["Journal_NoLootHint"]
    end
    overview.text:SetText(table.concat(lines, "\n"))
    local dataBoss = ns.JournalData:GetBoss(entry.key, boss.key)
    local tips = dataBoss and ns.JournalData:Localize(dataBoss.tips)
    overview.tipsHeader:SetShown(tips ~= nil)
    overview.tipsTitle:SetShown(tips ~= nil)
    overview.tips:SetText(tips or "")
end

local function RefreshQuests(panel, entry, keepOffset)
    local rows = Journal:GetQuestRows(entry.key)
    local done, total = Journal:CountQuests(entry.key)
    panel.summary:SetText(total > 0 and L["Journal_QuestCount"]:format(done, total) or "")
    panel.list:SetEntries(rows, keepOffset)
    panel.empty:SetText(#rows == 0 and L["Journal_NoQuests"] or "")
end

local function RefreshModel(panel, boss)
    panel.name:SetText(boss.name)
    ShowBossModel(panel.model, boss.npcID)
    panel.hint:SetText(type(boss.npcID) == "number" and L["Journal_ModelHint"] or L["Journal_NoModel"])
end

local function RefreshLoot(loot, entry, boss, keepOffset)
    local items = boss and Journal:GetBossLoot(entry.key, boss.key) or Journal:GetDungeonLoot(entry.key)
    local shown = items
    if State().onlyMissing then
        shown = {}
        for _, item in ipairs(items) do
            if not Journal:IsItemOwned(item.itemID) then
                shown[#shown + 1] = item
            end
        end
    end
    loot.filter:SetChecked(State().onlyMissing)
    loot.summary:SetText(L["Journal_ItemCount"]:format(#shown, #items))
    loot.list:SetEntries(shown, keepOffset)
    if #items == 0 then
        loot.empty:SetText(L["Journal_NoLoot"] .. "\n\n" .. L["Journal_NoLootHint"])
    else
        loot.empty:SetText(#shown == 0 and L["Journal_NothingMissing"] or "")
    end
end

function page.Refresh(keepOffset)
    local info = page.frame.info
    local entry = State().entry
    local boss = SelectedBoss()
    local tab = State().tab
    -- keepOffset: true = keep all scroll positions, "bosses" = only the boss list (boss or tab changed).
    RefreshLeftPage(info, entry, keepOffset and true)

    -- Without a boss the overview and model tabs show the instance lore page.
    local showLore = (tab == "overview" or tab == "model") and not boss
    local showModel = tab == "model" and boss ~= nil
    info.lore:SetShown(showLore)
    info.overview:SetShown(tab == "overview" and boss ~= nil)
    info.model:SetShown(showModel)
    info.loot:SetShown(tab == "loot")
    info.quests:SetShown(tab == "quests")
    info.rightShadow:SetShown(not showLore and not showModel)
    info.encounterTitle:SetShown(not showLore and not showModel)
    if tab == "quests" then
        info.encounterTitle:SetText(L["Journal_TabQuests"])
    else
        info.encounterTitle:SetText(boss and boss.name or L["Journal_AllLoot"])
    end
    UpdateTab(info.overviewTab, tab == "overview")
    UpdateTab(info.lootTab, tab == "loot")
    UpdateTab(info.modelTab, tab == "model")
    UpdateTab(info.questTab, tab == "quests")

    if showLore then
        RefreshLore(info.lore, entry)
    elseif showModel then
        RefreshModel(info.model, boss)
    elseif tab == "overview" then
        RefreshOverview(info.overview, entry, boss)
    elseif tab == "quests" then
        RefreshQuests(info.quests, entry, keepOffset == true)
    else
        RefreshLoot(info.loot, entry, boss, keepOffset == true)
    end
end
