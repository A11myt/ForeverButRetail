local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Retail-style "Specialization" page: one card per talent tree (trait group of the one Forever
-- spec). "Activate" only chooses the Talents preset – Forever has no real spec switch.
local L = ns.L
local Talents = ns:GetModule("Talents")

local CARD_WIDTH, CARD_HEIGHT, CARD_GAP, PADDING = 264, 470, 12, 16
local THUMB_SIZE, ABILITY_SIZE = 96, 44
local GOLD = { 1, 0.82, 0 }
local DIM = { 0.35, 0.35, 0.35 }
local ICON_FALLBACK = "Interface\\Icons\\INV_Misc_QuestionMark"
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

-- Role per preset key (Data/<Class>.lua). Unknown keys show no role line.
local ROLE_BY_KEY = {
    HOLY = "HEALER", DISCIPLINE = "HEALER", RESTORATION = "HEALER",
    PROTECTION = "TANK",
}
local ROLE_ATLAS_NAME = { HEALER = "Healer", TANK = "Tank", DAMAGER = "DPS" }

-- Hand-picked "Fähigkeitenauswahl" per class and preset key: core talents of the path plus its
-- 31-point talent (spell IDs from Data/Paladin.lua). Other classes derive them from the path.
local KEY_TALENTS = {
    PALADIN = {
        HOLY = { 20216, 1311606, 1310911 },        -- Göttliche Gunst, Heiliger Schock, Lichtwacht
        PROTECTION = { 20925, 1311015, 1328544 },  -- Heiliger Schild, Bollwerk des Templers, Schildgeschworen
        RETRIBUTION = { 20375, 20066, 1310735 },   -- Siegel des Befehls, Buße, Entfesselter Zorn
    },
}

local page = {} -- owner key for the event dispatcher and Blizzard callback registries
local frame, specButton
local refreshPending = false

local function GetPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile
end

local function GetAtlasInfo(atlas)
    return atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
end

-- Retail data first (Data/RetailAtlas.lua), then the client's own atlas. Returns the atlas info
-- (or true for Retail data) when something was set.
local function TrySetAtlas(texture, atlas)
    if ns:SetRetailAtlas(texture, atlas) then
        return true
    end
    local info = GetAtlasInfo(atlas)
    if info then
        texture:SetAtlas(atlas)
        return info
    end
    return nil
end

local function MakeRound(texture, parent)
    if not parent.CreateMaskTexture then
        return
    end
    local mask = parent:CreateMaskTexture()
    mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    mask:SetAllPoints(texture)
    texture:AddMaskTexture(mask)
end

-- Ring around a round icon: the native ring was drawn for an icon of nativeIcon pixels.
local function SetRing(ring, iconSize, candidates)
    for _, candidate in ipairs(candidates) do
        local info = TrySetAtlas(ring, candidate.atlas)
        if info then
            local width = type(info) == "table" and info.width or candidate.nativeIcon
            local height = type(info) == "table" and info.height or candidate.nativeIcon
            local scale = iconSize / candidate.nativeIcon
            ring:SetSize(width * scale, height * scale)
            ring:Show()
            return true
        end
    end
    ring:Hide()
    return false
end

-- Forever's talent window draws one picture per class across all trees
-- (Camelot Blizzard_ClassTalentUtil.lua SpecializationVisuals: "talent-background-<class>");
-- each card shows its tree's part, cropped to the card's aspect ratio.
local function SetTreeSlice(texture, classFile, slot, count)
    local info = GetAtlasInfo(classFile and ("talent-background-" .. classFile:lower()))
    local file = info and (info.file or info.filename)
    if not (file and count and count > 0) then
        return false
    end
    texture:SetTexture(file)
    local left, right = info.leftTexCoord, info.rightTexCoord
    local top, bottom = info.topTexCoord, info.bottomTexCoord
    local sliceWidth = (right - left) / count
    left = left + sliceWidth * (slot - 1)
    right = left + sliceWidth
    local pixelWidth, pixelHeight = (info.width or 1) / count, info.height or 1
    local aspect = CARD_WIDTH / CARD_HEIGHT
    if pixelWidth / pixelHeight > aspect then
        local cut = (right - left) * (1 - aspect * pixelHeight / pixelWidth) / 2
        left, right = left + cut, right - cut
    else
        local cut = (bottom - top) * (1 - (pixelWidth / aspect) / pixelHeight) / 2
        top, bottom = top + cut, bottom - cut
    end
    texture:SetTexCoord(left, right, top, bottom)
    return true
end

local function SetCardBackground(card, classFile, slot, count)
    card.bg:SetTexCoord(0, 1, 0, 1)
    if SetTreeSlice(card.bg, classFile, slot, count) then
        card.bg:SetVertexColor(0.8, 0.8, 0.8)
        return
    end
    card.bg:SetVertexColor(1, 1, 1)
    -- Retail card background (Mainline Blizzard_ClassSpecializationsFrame.xml), else plain dark.
    if not TrySetAtlas(card.bg, "spec-background") then
        card.bg:SetColorTexture(0.07, 0.07, 0.09, 1)
    end
end

-- Path-derived key talents: one-rank talents learned within the first 31 points, last three.
local function DeriveKeyTalents(preset)
    local picks, lastRank, spent = {}, {}, 0
    for _, step in ipairs(preset and preset.path or {}) do
        local spellID, target = step[1], step[2]
        local before = lastRank[spellID] or 0
        if target > before then
            spent = spent + target - before
            lastRank[spellID] = target
            if before == 0 and target == 1 and spent <= 31 then
                picks[#picks + 1] = spellID
            end
        end
    end
    local result = {}
    for index = math.max(1, #picks - 2), #picks do
        result[#result + 1] = picks[index]
    end
    return result
end

local function GetKeyTalents(classFile, preset)
    local byClass = KEY_TALENTS[classFile]
    return byClass and preset and byClass[preset.key] or DeriveKeyTalents(preset)
end

-- Cards in orderIndex order; slot = position of the group in the API list (= art position).
local function BuildEntries(tree, data)
    local entries = {}
    if tree and #tree.groups > 0 then
        for slot, group in ipairs(tree.groups) do
            entries[#entries + 1] = { group = group, slot = slot, order = group.orderIndex or slot }
        end
        table.sort(entries, function(a, b)
            return a.order < b.order
        end)
        for index in ipairs(data or {}) do
            local group = Talents:GetPresetGroup(index, tree)
            for _, entry in ipairs(entries) do
                if group and entry.group.groupID == group.groupID and not entry.presetIndex then
                    entry.presetIndex = index
                    break
                end
            end
        end
    elseif data then
        for index in ipairs(data) do
            entries[#entries + 1] = { presetIndex = index, slot = index }
        end
    end
    return entries
end

local function CreateBorder(card)
    card.border = {}
    local function Edge(point1, point2, horizontal)
        local edge = card:CreateTexture(nil, "OVERLAY", nil, 6)
        edge:SetColorTexture(1, 1, 1, 1)
        edge:SetPoint(point1)
        edge:SetPoint(point2)
        if horizontal then
            edge:SetHeight(2)
        else
            edge:SetWidth(2)
        end
        card.border[#card.border + 1] = edge
    end
    Edge("TOPLEFT", "TOPRIGHT", true)
    Edge("BOTTOMLEFT", "BOTTOMRIGHT", true)
    Edge("TOPLEFT", "BOTTOMLEFT", false)
    Edge("TOPRIGHT", "BOTTOMRIGHT", false)
end

local function ShowAbilityTooltip(button)
    if not button.spellID then
        return
    end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(button.spellID)
    GameTooltip:Show()
end

local function CreateAbilityButton(card)
    local button = CreateFrame("Button", nil, card)
    button:SetSize(ABILITY_SIZE, ABILITY_SIZE)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    MakeRound(button.icon, button)
    button.ring = button:CreateTexture(nil, "OVERLAY")
    button.ring:SetPoint("CENTER")
    -- Retail sample-ability ring is drawn for a 58px icon, Forever's tree-header ring for 36px.
    SetRing(button.ring, ABILITY_SIZE, {
        { atlas = "spec-sampleabilityring", nativeIcon = 58 },
        { atlas = "Talents-Main-Ring-c60", nativeIcon = 36 },
    })
    button:SetScript("OnEnter", ShowAbilityTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

local function CreateThumbnail(card)
    card.thumb = card:CreateTexture(nil, "ARTWORK")
    card.thumb:SetPoint("TOP", 0, -26)
    card.thumb:SetSize(THUMB_SIZE, THUMB_SIZE)
    card.thumbBorder = card:CreateTexture(nil, "OVERLAY")
    card.thumbBorder:SetPoint("CENTER", card.thumb, "CENTER")
    -- Fallback: the tree icon, round, inside Forever's tree-header ring.
    card.icon = card:CreateTexture(nil, "ARTWORK")
    card.icon:SetPoint("CENTER", card.thumb, "CENTER")
    card.icon:SetSize(72, 72)
    MakeRound(card.icon, card)
    card.iconRing = card:CreateTexture(nil, "OVERLAY")
    card.iconRing:SetPoint("CENTER", card.icon, "CENTER")
end

local function CreateCard(parent, index)
    local card = CreateFrame("Frame", nil, parent)
    card:SetSize(CARD_WIDTH, CARD_HEIGHT)
    card:SetPoint("TOPLEFT", PADDING + (index - 1) * (CARD_WIDTH + CARD_GAP), -32)

    card.bg = card:CreateTexture(nil, "BACKGROUND", nil, -6)
    card.bg:SetAllPoints()
    card.shade = card:CreateTexture(nil, "BACKGROUND", nil, -5)
    card.shade:SetAllPoints()
    card.shade:SetColorTexture(1, 1, 1, 1)
    card.shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.92), CreateColor(0, 0, 0, 0.35))
    card.glow = card:CreateTexture(nil, "BORDER")
    card.glow:SetAllPoints()
    card.glow:SetColorTexture(1, 1, 1, 1)
    card.glow:SetBlendMode("ADD")
    card.glow:SetGradient("VERTICAL", CreateColor(1, 0.82, 0, 0.18), CreateColor(1, 0.82, 0, 0.02))
    CreateBorder(card)
    CreateThumbnail(card)

    card.name = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightHuge")
    card.name:SetPoint("TOP", card.thumb, "BOTTOM", 0, -12)
    card.name:SetWidth(CARD_WIDTH - 20)

    card.role = card:CreateFontString(nil, "OVERLAY", "GameFontNormalMed2")
    card.role:SetPoint("TOP", card.name, "BOTTOM", 11, -10)
    card.roleIcon = card:CreateTexture(nil, "OVERLAY")
    card.roleIcon:SetSize(18, 18)
    card.roleIcon:SetPoint("RIGHT", card.role, "LEFT", -4, 0)

    card.points = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    card.points:SetPoint("TOP", card.name, "BOTTOM", 0, -36)

    card.desc = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    card.desc:SetPoint("TOP", card.points, "BOTTOM", 0, -12)
    card.desc:SetWidth(CARD_WIDTH - 36)
    card.desc:SetJustifyH("CENTER")
    card.desc:SetTextColor(0.9, 0.9, 0.9)

    card.abilityLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightMed2")
    card.abilityLabel:SetPoint("BOTTOM", 0, 124)
    card.abilityLabel:SetText(L["TalentsSpec_Abilities"])
    card.noAbilities = card:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    card.noAbilities:SetPoint("BOTTOM", 0, 82)
    card.noAbilities:SetText(L["TalentsSpec_NoAbilities"])
    card.abilities = {}
    for slot = 1, 3 do
        card.abilities[slot] = CreateAbilityButton(card)
    end

    card.activate = CreateFrame("Button", nil, card, "UIPanelButtonTemplate")
    card.activate:SetSize(150, 26)
    card.activate:SetPoint("BOTTOM", 0, 20)
    card.activate:SetText(L["TalentsSpec_Activate"])
    card.activate:SetScript("OnClick", function(self)
        page:Activate(self:GetParent().presetIndex)
    end)
    card.activeText = card:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge2")
    card.activeText:SetPoint("CENTER", card.activate, "CENTER")
    card.activeText:SetText(L["TalentsSpec_Active"])
    card.activeText:SetTextColor(0.25, 1, 0.25)
    return card
end

local function UpdateThumbnail(card, classFile, preset, group)
    local key = preset and preset.key and preset.key:lower()
    -- Retail spec art (SPEC_TEXTURE_FORMAT "spec-thumbnail-%s", e.g. "paladin-holy").
    local thumbAtlas = key and classFile and ("spec-thumbnail-%s-%s"):format(classFile:lower(), key)
    local thumbInfo = TrySetAtlas(card.thumb, thumbAtlas)
    if thumbInfo then
        card.thumb:Show()
        card.icon:Hide()
        card.iconRing:Hide()
        local nativeThumb = type(thumbInfo) == "table" and thumbInfo.width or THUMB_SIZE
        local borderAtlas = card.isActive and "spec-thumbnailborder-on" or "spec-thumbnailborder-off"
        SetRing(card.thumbBorder, THUMB_SIZE, { { atlas = borderAtlas, nativeIcon = nativeThumb } })
        return
    end
    card.thumb:Hide()
    card.thumbBorder:Hide()
    card.icon:SetTexture(group and group.icon or ICON_FALLBACK)
    card.icon:Show()
    SetRing(card.iconRing, 72, { { atlas = "Talents-Main-Ring-c60", nativeIcon = 36 } })
end

local function UpdateRole(card, preset)
    local role = preset and preset.key and (ROLE_BY_KEY[preset.key] or "DAMAGER")
    if not role then
        card.role:Hide()
        card.roleIcon:Hide()
        return
    end
    card.role:SetText(L["TalentsSpec_Role" .. role])
    card.role:Show()
    local base = "UI-LFG-RoleIcon-" .. ROLE_ATLAS_NAME[role]
    -- Small Retail role icon (TextureUtil.GetSmallIconForRole), else the big LFG one.
    card.roleIcon:SetShown(TrySetAtlas(card.roleIcon, base .. "-Micro") ~= nil
        or TrySetAtlas(card.roleIcon, base) ~= nil)
end

local function UpdateAbilities(card, classFile, preset, tree)
    local spells = preset and GetKeyTalents(classFile, preset) or {}
    local count = #spells
    local width = count * ABILITY_SIZE + math.max(count - 1, 0) * 14
    for slot, button in ipairs(card.abilities) do
        local spellID = spells[slot]
        button.spellID = spellID
        if spellID then
            local icon = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spellID)
            button.icon:SetTexture(icon or ICON_FALLBACK)
            local nodeID = tree and tree.static.bySpell[spellID]
            button.icon:SetDesaturated(tree ~= nil and (tree.ranks[nodeID] or 0) == 0)
            button:ClearAllPoints()
            button:SetPoint("BOTTOMLEFT", card, "BOTTOM", -width / 2 + (slot - 1) * (ABILITY_SIZE + 14), 66)
            button:Show()
        else
            button:Hide()
        end
    end
    card.noAbilities:SetShown(count == 0)
end

local function UpdateCard(card, entry, context)
    local preset = entry.presetIndex and context.data and context.data[entry.presetIndex]
    local group = entry.group
    card.presetIndex = entry.presetIndex
    card.isActive = entry.presetIndex ~= nil and entry.presetIndex == context.active

    SetCardBackground(card, context.classFile, entry.slot, context.tree and #context.tree.groups or 3)
    UpdateThumbnail(card, context.classFile, preset, group)

    local name = group and group.displayName
    if not name or name == "" then
        name = entry.presetIndex and Talents:GetPresetName(entry.presetIndex, context.tree) or "?"
    end
    card.name:SetText(name)
    UpdateRole(card, preset)

    local spent = group and context.spent[group.groupID] or 0
    card.points:SetText(L["TalentsSpec_Points"]:format(spent))
    local descKey = preset and ("TalentsSpec_Desc_%s_%s"):format(context.classFile or "", preset.key or "")
    local desc = descKey and rawget(L, descKey)
    card.desc:SetText(desc or L["TalentsSpec_Points"]:format(spent))
    card.points:SetShown(desc ~= nil)

    UpdateAbilities(card, context.classFile, preset, context.tree)

    local color = card.isActive and GOLD or DIM
    for _, edge in ipairs(card.border) do
        edge:SetVertexColor(color[1], color[2], color[3], card.isActive and 1 or 0.8)
    end
    card.glow:SetShown(card.isActive)
    card.activeText:SetShown(card.isActive)
    card.activate:SetShown(not card.isActive and entry.presetIndex ~= nil)
    card:Show()
end

local function UpdateFooter(context)
    local text = ""
    if not context.data then
        text = L["TalentsSpec_NoData"]
    elseif not context.tree then
        text = L["TalentsSpec_NoTree"]
    else
        local specIndex, specName = Talents:GetSpec()
        if context.active and specIndex and specIndex ~= context.active then
            text = L["TalentsSpec_TrainerHint"]:format(specName or Talents:GetPresetName(specIndex, context.tree))
        end
    end
    frame.footer:SetText(text)
end

local function Refresh()
    if not (frame and frame:IsShown()) then
        return
    end
    if not Talents.enabled then
        frame:Hide()
        return
    end
    Talents:InvalidateSpec()
    local data = Talents:GetClassData()
    local tree = Talents:ScanTree()
    local context = {
        classFile = GetPlayerClass(),
        data = data,
        tree = tree,
        spent = tree and Talents:GetSpentPerGroup(tree) or {},
        -- Custom plan: mark the tree it invests most in.
        active = data and (not Talents:IsCustom(Talents:GetPreset()) and Talents:GetPreset() or Talents:GetSpec()),
    }
    local entries = BuildEntries(tree, data)
    for index, entry in ipairs(entries) do
        frame.cards[index] = frame.cards[index] or CreateCard(frame, index)
        UpdateCard(frame.cards[index], entry, context)
    end
    for index = #entries + 1, #frame.cards do
        frame.cards[index]:Hide()
    end
    local columns = math.max(#entries, 3)
    frame:SetWidth(2 * PADDING + columns * CARD_WIDTH + (columns - 1) * CARD_GAP)
    UpdateFooter(context)
end

local function ScheduleRefresh()
    if refreshPending then
        return
    end
    refreshPending = true
    C_Timer.After(0, function()
        refreshPending = false
        ns:SafeCall(Refresh)
    end)
end

function page:Activate(presetIndex)
    if not (presetIndex and Talents.enabled) then
        return
    end
    Talents:SetPreset(presetIndex) -- also refreshes the talent window highlights
    local trainer = ns:GetModule("Trainer")
    if trainer and trainer.enabled and trainer.RefreshTrainerUI then
        trainer:RefreshTrainerUI()
    end
    ns:Print(L["TalentsSpec_Activated"], Talents:GetPresetName(presetIndex, Talents:ScanTree()))
    ScheduleRefresh()
end

local function SavePosition(self)
    if Talents.db then
        local point, _, relativePoint, x, y = self:GetPoint()
        Talents.db.specPagePos = { point, relativePoint, x, y }
    end
end

local function RestorePosition(self)
    local saved = Talents.db and Talents.db.specPagePos
    self:ClearAllPoints()
    if type(saved) == "table" and saved[1] then
        self:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
    else
        self:SetPoint("CENTER", 0, 40)
    end
end

local function CreateChrome(window)
    local bg = window:CreateTexture(nil, "BACKGROUND", nil, -8)
    bg:SetPoint("TOPLEFT", 2, -2)
    bg:SetPoint("BOTTOMRIGHT", -2, 2)
    bg:SetColorTexture(0.04, 0.04, 0.06, 0.97)

    -- Retail metal border; NineSlicePanelMixin reads the layout from the parent's layoutType.
    window.layoutType = "ButtonFrameTemplateNoPortrait"
    window.NineSlice = CreateFrame("Frame", nil, window, "NineSlicePanelTemplate")

    window.title = window:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    window.title:SetPoint("TOP", 0, -5)
    window.title:SetText(L["TalentsSpec_Title"])

    local close = CreateFrame("Button", nil, window, "UIPanelCloseButtonNoScripts")
    close:SetPoint("TOPRIGHT", 1, 0)
    close:SetScript("OnClick", function()
        window:Hide()
    end)
end

local function CreateWindow()
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(2 * PADDING + 3 * CARD_WIDTH + 2 * CARD_GAP, CARD_HEIGHT + 72)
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
    frame:Hide()
    CreateChrome(frame)
    RestorePosition(frame)

    frame.footer = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.footer:SetPoint("BOTTOMLEFT", PADDING, 14)
    frame.footer:SetPoint("BOTTOMRIGHT", -PADDING, 14)
    frame.footer:SetJustifyH("CENTER")
    frame.cards = {}

    frame:SetScript("OnShow", function()
        ns:RegisterEvent("TRAIT_CONFIG_UPDATED", page, ScheduleRefresh)
        ns:RegisterEvent("TRAIT_TREE_CURRENCY_INFO_UPDATED", page, ScheduleRefresh)
        ns:RegisterEvent("PLAYER_LEVEL_UP", page, ScheduleRefresh)
        Refresh()
    end)
    frame:SetScript("OnHide", function()
        ns:UnregisterEvent("TRAIT_CONFIG_UPDATED", page)
        ns:UnregisterEvent("TRAIT_TREE_CURRENCY_INFO_UPDATED", page)
        ns:UnregisterEvent("PLAYER_LEVEL_UP", page)
    end)
end

function Talents:ToggleSpecPage()
    if not self.enabled then
        ns:Print(L["ModuleStateOff"])
        return
    end
    if not frame then
        CreateWindow()
    end
    frame:SetShown(not frame:IsShown())
end

-- The preset bar of TalentsUI.lua is a local frame; it is found by its public fields.
local function FindPresetBar(talentsFrame)
    for _, child in ipairs({ talentsFrame:GetChildren() }) do
        if child.presetButtons and child.applyButton then
            return child
        end
    end
end

local function AttachSpecButton()
    local talentsFrame = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    local bar = not specButton and talentsFrame and FindPresetBar(talentsFrame)
    if not bar then
        return
    end
    -- Parented to the bar, so it hides together with it (other tab, inspecting, option off).
    specButton = CreateFrame("Button", nil, bar, "UIPanelButtonTemplate")
    specButton:SetSize(130, 22)
    -- Bottom right: next to the preset buttons it would cover Blizzard's centred "Apply" button.
    specButton:SetPoint("BOTTOMRIGHT", talentsFrame.Background or talentsFrame, "BOTTOMRIGHT", -48, 8)
    specButton:SetText(L["TalentsSpec_Button"])
    specButton:SetScript("OnClick", function()
        Talents:ToggleSpecPage()
    end)
    specButton:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["TalentsSpec_ButtonTip"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    specButton:SetScript("OnLeave", GameTooltip_Hide)
end

-- TalentsUI creates its bar one frame after the window shows; look a moment later.
local function ScheduleAttach()
    C_Timer.After(0.1, function()
        ns:SafeCall(AttachSpecButton)
    end)
end

local installed = false

local function InstallTalentFrameHook()
    local talentsFrame = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    if installed or not talentsFrame then
        return
    end
    installed = true
    talentsFrame:HookScript("OnShow", ScheduleAttach)
    if talentsFrame:IsVisible() then
        ScheduleAttach()
    end
end

if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_PlayerSpells") then
    InstallTalentFrameHook()
else
    ns:RegisterEvent("ADDON_LOADED", page, function(_, _, loadedName)
        if loadedName == "Blizzard_PlayerSpells" then
            InstallTalentFrameHook()
            ns:UnregisterEvent("ADDON_LOADED", page)
        end
    end)
end

-- Keeps the page in sync when the path is chosen elsewhere (bar in the talent window, slash).
hooksecurefunc(Talents, "SetPreset", ScheduleRefresh)

-- "/fbr talents" has no hook for sub-commands, so the page gets its own command.
ns:RegisterSlashCommand("spec", function()
    Talents:ToggleSpecPage()
end, "Talents_SpecSlashHelp")
