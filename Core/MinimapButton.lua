local addonName, ns = ...

-- Round button at the minimap edge, draggable around it (Retail addon-button look). Shared by the
-- base (options) and extensions (e.g. Journal) through the public API:
--
--   ns:SetMinimapButtonShown(spec, shown)  -- creates the button on first use, places and shows/hides it
--
-- spec = {
--     title = "Text", lines = { "tooltip line", ... },
--     onClick = function() end,
--     setIcon = function(texture) end,       -- sets the 20x20 icon
--     iconBackground = true,                  -- dark square behind icons with transparent parts
--     getAngle = function() return degrees end, setAngle = function(degrees) end,
-- }
-- The created button is kept in spec.button.

local RADIUS_OFFSET = 10
local BORDER = "Interface\\Minimap\\MiniMap-TrackingBorder"
local HIGHLIGHT = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"

local function Place(button)
    local angle = math.rad(button.spec.getAngle())
    local radius = Minimap:GetWidth() / 2 + RADIUS_OFFSET
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

local function FollowCursor(button)
    local centerX, centerY = Minimap:GetCenter()
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    button.spec.setAngle(math.deg(math.atan2(cursorY / scale - centerY, cursorX / scale - centerX)) % 360)
    Place(button)
end

local function ShowTooltip(button)
    local spec = button.spec
    GameTooltip:SetOwner(button, "ANCHOR_LEFT")
    GameTooltip:SetText(spec.title, 1, 0.82, 0)
    for _, line in ipairs(spec.lines or {}) do
        GameTooltip:AddLine(line, 1, 1, 1)
    end
    GameTooltip:Show()
end

local function CreateButton(spec)
    local button = CreateFrame("Button", nil, Minimap)
    button.spec = spec
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")

    if spec.iconBackground then
        local background = button:CreateTexture(nil, "BACKGROUND")
        background:SetSize(20, 20)
        background:SetPoint("TOPLEFT", 6, -5)
        background:SetColorTexture(0, 0, 0, 0.6)
    end
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("TOPLEFT", 6, -5)
    spec.setIcon(icon)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture(BORDER)
    button:SetHighlightTexture(HIGHLIGHT, "ADD")

    button:SetScript("OnClick", function() spec.onClick() end)
    button:SetScript("OnDragStart", function(self) ns:SetScript(self, "OnUpdate", FollowCursor) end)
    button:SetScript("OnDragStop", function(self) ns:SetScript(self, "OnUpdate", nil) end)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

-- Optional collector: one hub button that gathers every suite minimap button into a popup menu, so the
-- minimap edge stays tidy. Toggled from the general options (ns:GetUISettings().collectMinimap).
local shownSpecs = {}
local collector
local COLLECTOR_ICON = "GM-icon-settings"

local function CollectOn()
    local ui = ns.GetUISettings and ns:GetUISettings()
    return ui and ui.collectMinimap and true or false
end

local function OpenCollectorMenu()
    if not (MenuUtil and MenuUtil.CreateContextMenu) then
        return
    end
    MenuUtil.CreateContextMenu(collector, function(_, root)
        root:CreateTitle(ns.L["MinimapCollect_Title"])
        local any = false
        for spec in pairs(shownSpecs) do
            any = true
            local onClick = spec.onClick
            root:CreateButton(spec.title or "?", function()
                if onClick then onClick() end
            end)
        end
        if not any then
            root:CreateButton(ns.L["MinimapCollect_Empty"], function() end)
        end
    end)
end

local COLLECTOR_SPEC = {
    lines = { ns.L["MinimapCollect_Click"] },
    iconBackground = true,
    onClick = OpenCollectorMenu,
    setIcon = function(icon)
        if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(COLLECTOR_ICON) then
            icon:SetAtlas(COLLECTOR_ICON)
        else
            icon:SetTexture("Interface\\Icons\\INV_Misc_Wrench_01")
        end
    end,
    getAngle = function()
        local ui = ns.GetUISettings and ns:GetUISettings()
        return (ui and ui.collectAngle) or 210
    end,
    setAngle = function(angle)
        local ui = ns.GetUISettings and ns:GetUISettings()
        if ui then ui.collectAngle = angle end
    end,
}
COLLECTOR_SPEC.title = ns.L["MinimapCollect_Title"]

local function UpdateCollector()
    if CollectOn() then
        if not collector and Minimap then
            collector = CreateButton(COLLECTOR_SPEC)
            COLLECTOR_SPEC.button = collector
        end
        if collector then
            Place(collector)
            collector:Show()
        end
        for spec in pairs(shownSpecs) do
            if spec.button then spec.button:Hide() end
        end
    else
        if collector then collector:Hide() end
        for spec in pairs(shownSpecs) do
            if not spec.button and Minimap then
                spec.button = CreateButton(spec)
            end
            if spec.button then
                Place(spec.button)
                spec.button:Show()
            end
        end
    end
end

function ns:SetMinimapButtonShown(spec, shown)
    if shown then
        shownSpecs[spec] = true
    else
        shownSpecs[spec] = nil
    end
    local collect = CollectOn()
    if shown and not spec.button and Minimap and not collect then
        spec.button = CreateButton(spec)
    end
    if spec.button then
        if shown and not collect then
            Place(spec.button)
        end
        spec.button:SetShown(shown and not collect and true or false)
    end
    if collect then
        UpdateCollector()
    end
end

-- Toggle the collector on/off (called from the options setter after writing the saved flag).
function ns:SetMinimapCollect()
    UpdateCollector()
end
