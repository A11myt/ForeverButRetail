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
    button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", FollowCursor) end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnEnter", ShowTooltip)
    button:SetScript("OnLeave", GameTooltip_Hide)
    return button
end

function ns:SetMinimapButtonShown(spec, shown)
    if shown and not spec.button and Minimap then
        spec.button = CreateButton(spec)
    end
    if spec.button then
        if shown then
            Place(spec.button)
        end
        spec.button:SetShown(shown and true or false)
    end
end
