local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Instance selection: grid of dungeon tiles like Retail's instanceSelect page.

local L = ns.L
local Journal = ns:GetModule("Journal")
local UI = Journal.UI

local TILE_WIDTH, TILE_HEIGHT = 174, 96
local COLUMNS = 4
local GAP_X, GAP_Y = 15, 14
-- Tile art is a 256x128 texture of which 174x96 is used (Retail EncounterInstanceButtonTemplate).
local TILE_COORDS = { 0, 0.68359375, 0, 0.7421875 }
local LORE_DEFAULT = UI.EJ_PATH .. "UI-EJ-LOREBG-Default"

local page = {}
UI.pages.grid = page

-- Retail dungeon button art per dungeon (Data/Dungeons.lua "art"), else a cut of the default lore picture.
function UI.SetTileArt(texture, entry)
    local c = TILE_COORDS
    if entry.art and UI.SetFile(texture, UI.EJ_PATH .. "UI-EJ-DUNGEONBUTTON-" .. entry.art, c[1], c[2], c[3], c[4]) then
        return true
    end
    if UI.SetFile(texture, LORE_DEFAULT, 0.05, 0.71, 0.12, 0.48) then
        return false
    end
    texture:SetColorTexture(0.2, 0.15, 0.1, 1)
    return false
end

local function ShowTileTooltip(tile)
    local entry = tile.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(tile, "ANCHOR_RIGHT")
    GameTooltip:SetText(entry.name, UI.GOLD[1], UI.GOLD[2], UI.GOLD[3])
    local r, g, b, stateKey = Journal:GetLevelColor(entry)
    GameTooltip:AddLine(Journal:FormatLevelRange(entry), r, g, b)
    if stateKey then
        GameTooltip:AddLine(L[stateKey], r, g, b)
    end
    if entry.zone then
        GameTooltip:AddLine(entry.zone, 1, 1, 1)
    end
    if entry.discovered then
        GameTooltip:AddLine(L["Journal_DiscoveredTip"], 0.5, 0.8, 1, true)
    end
    GameTooltip:AddLine(L["Journal_BossesKilled"]:format(Journal:CountKilledBosses(entry), #entry.bosses), 1, 1, 1)
    local entrance = Journal:GetEntrance(entry.key)
    GameTooltip:AddLine(entrance and L["Journal_EntranceKnown"] or L["Journal_EntranceUnknown"], 0.7, 0.7, 0.7)
    GameTooltip:Show()
end

local function CreateTile(parent)
    local tile = CreateFrame("Button", nil, parent)
    tile:SetSize(TILE_WIDTH, TILE_HEIGHT)
    tile.bgImage = tile:CreateTexture(nil, "BACKGROUND")
    tile.bgImage:SetAllPoints()
    tile:SetNormalTexture(UI.TEXTURES)
    tile:SetPushedTexture(UI.TEXTURES)
    tile:SetHighlightTexture(UI.TEXTURES)
    UI.SetPart(tile:GetNormalTexture(), "DungeonButtonUp")
    UI.SetPart(tile:GetPushedTexture(), "DungeonButtonDown")
    UI.SetPart(tile:GetHighlightTexture(), "DungeonButtonHighlight")

    tile.name = tile:CreateFontString(nil, "OVERLAY", "QuestTitleFontBlackShadow")
    tile.name:SetWidth(150)
    tile.name:SetPoint("TOP", 0, -15)
    tile.range = tile:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    tile.range:SetPoint("BOTTOMLEFT", 7, 7)
    tile.range:SetJustifyH("LEFT")
    tile.kills = tile:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    tile.kills:SetPoint("BOTTOMRIGHT", -8, 8)
    tile.check = tile:CreateTexture(nil, "OVERLAY")
    tile.check:SetSize(16, 16)
    tile.check:SetPoint("RIGHT", tile.kills, "LEFT", -2, 0)
    UI.SetDefeatedMark(tile.check)
    tile.new = tile:CreateFontString(nil, "OVERLAY", "GameFontGreenSmall")
    tile.new:SetPoint("BOTTOMLEFT", tile.range, "TOPLEFT", 0, 2)
    tile.new:SetText(L["Journal_Discovered"])

    tile:SetScript("OnClick", function(self)
        if self.entry then
            Journal:OpenEntry(self.entry.key)
        end
    end)
    tile:SetScript("OnEnter", ShowTileTooltip)
    tile:SetScript("OnLeave", GameTooltip_Hide)
    return tile
end

local function UpdateTile(tile, entry)
    tile.entry = entry
    UI.SetTileArt(tile.bgImage, entry)
    tile.name:SetText(entry.name)
    local r, g, b = Journal:GetLevelColor(entry)
    tile.range:SetText(entry.minLevel and ("%d-%d"):format(entry.minLevel, entry.maxLevel) or "")
    if entry.discovered and entry.minLevel then
        tile.range:SetText(L["Journal_LevelSeen"]:format(entry.minLevel))
    end
    tile.range:SetTextColor(r, g, b)
    local killed, total = Journal:CountKilledBosses(entry), #entry.bosses
    tile.kills:SetText(total > 0 and ("%d/%d"):format(killed, total) or "")
    tile.check:SetShown(total > 0 and killed >= total)
    tile.new:SetShown(entry.discovered == true)
end

-- Grid as rows of tiles in a scroll list (one list row = COLUMNS tiles).
local function CreateTileRow(list)
    local row = CreateFrame("Frame", nil, list)
    row:SetSize(COLUMNS * TILE_WIDTH + (COLUMNS - 1) * GAP_X, TILE_HEIGHT)
    row.tiles = {}
    for column = 1, COLUMNS do
        local tile = CreateTile(row)
        tile:SetPoint("TOPLEFT", (column - 1) * (TILE_WIDTH + GAP_X), 0)
        row.tiles[column] = tile
    end
    return row
end

local function UpdateTileRow(row, entries)
    for column, tile in ipairs(row.tiles) do
        local entry = entries[column]
        tile:SetShown(entry ~= nil)
        if entry then
            UpdateTile(tile, entry)
        end
    end
end

function page.Create(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", 0, -2)
    frame:SetPoint("BOTTOMRIGHT", -3, 0)

    -- Retail tier background "UI-EJ-Classic"; Forever may have repainted or dropped the atlas.
    frame.bg = frame:CreateTexture(nil, "BACKGROUND")
    frame.bg:SetPoint("TOPLEFT", 3, -1)
    frame.bg:SetPoint("BOTTOMRIGHT", 0, 2)
    if not UI.SetAtlas(frame.bg, "UI-EJ-Classic") then
        frame.bg:SetColorTexture(0.1, 0.08, 0.06, 1)
    end

    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.title:SetPoint("TOPLEFT", 20, -15)
    frame.summary = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.summary:SetPoint("TOPRIGHT", -24, -17)

    frame.list = UI.CreateScrollList(frame, { rowHeight = TILE_HEIGHT, spacing = GAP_Y, barOffset = 10 },
        CreateTileRow, UpdateTileRow)
    frame.list:SetPoint("TOPLEFT", 22, -46)
    frame.list:SetPoint("BOTTOMRIGHT", -26, 8)

    frame.empty = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    frame.empty:SetPoint("CENTER", 0, 0)
    frame.empty:SetWidth(500)
    return frame
end

local function BuildRows(entries)
    local rows, row = {}, nil
    for index, entry in ipairs(entries) do
        if (index - 1) % COLUMNS == 0 then
            row = {}
            rows[#rows + 1] = row
        end
        row[#row + 1] = entry
    end
    return rows
end

function page.Refresh(keepOffset)
    local frame = page.frame
    local kind = UI.state.kind
    local entries, killed, total = {}, 0, 0
    for _, entry in ipairs(Journal:GetEntries()) do
        if entry.kind == kind then
            entries[#entries + 1] = entry
            killed = killed + Journal:CountKilledBosses(entry)
            total = total + #entry.bosses
        end
    end
    frame.title:SetText(kind == "raid" and L["Journal_TabRaids"] or L["Journal_TabDungeons"])
    frame.summary:SetText(total > 0 and L["Journal_BossesKilled"]:format(killed, total) or "")
    frame.list:SetEntries(BuildRows(entries), keepOffset)
    frame.empty:SetText(#entries == 0 and L["Journal_NoRaids"] or "")
end
