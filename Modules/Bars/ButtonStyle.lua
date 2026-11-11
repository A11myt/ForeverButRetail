local addonName, ns = ...

-- Retail-style button skin. Only regions (textures, font strings) are changed, never the
-- secure button frames themselves, so applying it is combat-safe.
-- Two looks: "textured" (own Retail-like art from Media/Buttons) and "square" (flat, cropped icons).
local Bars = ns:GetModule("Bars")
local Style = {}
Bars.ButtonStyle = Style

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\Buttons\\"
local TEXTURES = {
    frame = MEDIA .. "Frame",
    slot = MEDIA .. "Slot",
    highlight = MEDIA .. "Highlight",
    checked = MEDIA .. "Checked",
    pushed = MEDIA .. "Pushed",
}
-- Our textures are 64 px with a 56 px icon window (see tools/make-textures.ps1).
local FRAME_RATIO = 4 / 56
local DEFAULT_ICON_SIZE = 45
local ICON_CROP = 0.07

local SQUARE_COLORS = {
    ring = { 0.42, 0.42, 0.42, 1 },
    inner = { 0.03, 0.03, 0.03, 1 },
    highlight = { 1, 1, 1, 0.2 },
    checked = { 1, 0.82, 0.1, 0.45 },
    pushed = { 0, 0, 0, 0.45 },
}

local function SetRegionAlpha(region, alpha)
    if region then
        region:SetAlpha(alpha)
    end
end

-- Outset that lines our 56 px texture window up with the icon edges.
local function TexturedOutset(icon)
    local size = icon:GetWidth()
    if not size or size <= 0 then
        size = DEFAULT_ICON_SIZE
    end
    return size * FRAME_RATIO
end

local function AnchorAroundIcon(texture, icon, outset)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", icon, "TOPLEFT", -outset, outset)
    texture:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", outset, -outset)
end

local function GetLayer(button, key, layer, subLevel)
    if not button[key] then
        button[key] = button:CreateTexture(nil, layer, nil, subLevel)
    end
    return button[key]
end

-- Icon shape -----------------------------------------------------------------

local function SetIconShape(button, square)
    local icon, mask = button.icon, button.IconMask
    if not icon then
        return
    end
    if mask and not square and button.comfyMaskRemoved then
        icon:AddMaskTexture(mask)
        button.comfyMaskRemoved = nil
    elseif mask and square and not button.comfyMaskRemoved then
        icon:RemoveMaskTexture(mask)
        button.comfyMaskRemoved = true
    end
    if square then
        icon:SetTexCoord(ICON_CROP, 1 - ICON_CROP, ICON_CROP, 1 - ICON_CROP)
    else
        icon:SetTexCoord(0, 1, 0, 1)
    end
end

-- Frame + slot ---------------------------------------------------------------

-- Square: grey ring (2 px) + dark edge (1 px) behind the icon.
local function ApplySquareFrame(button)
    local icon = button.icon
    local ring = GetLayer(button, "comfyRing", "BACKGROUND", -8)
    local slot = GetLayer(button, "comfySlot", "BACKGROUND", -7)
    ring:SetColorTexture(unpack(SQUARE_COLORS.ring))
    slot:SetColorTexture(unpack(SQUARE_COLORS.inner))
    AnchorAroundIcon(ring, icon, 2)
    AnchorAroundIcon(slot, icon, 1)
    ring:Show()
    slot:Show()
    if button.comfyFrame then
        button.comfyFrame:Hide()
    end
end

-- Textured: dark slot behind the icon, metal frame above it.
local function ApplyTexturedFrame(button)
    local icon = button.icon
    local outset = TexturedOutset(icon)
    local slot = GetLayer(button, "comfySlot", "BACKGROUND", -7)
    local frame = GetLayer(button, "comfyFrame", "ARTWORK", 7)
    slot:SetTexture(TEXTURES.slot)
    frame:SetTexture(TEXTURES.frame)
    AnchorAroundIcon(slot, icon, outset)
    AnchorAroundIcon(frame, icon, outset)
    slot:Show()
    frame:Show()
    if button.comfyRing then
        button.comfyRing:Hide()
    end
end

-- Hover / checked / pushed -----------------------------------------------------

local function GetStates(button)
    return {
        { texture = button:GetHighlightTexture(), file = TEXTURES.highlight, color = SQUARE_COLORS.highlight, blend = "ADD" },
        { texture = button.GetCheckedTexture and button:GetCheckedTexture(), file = TEXTURES.checked, color = SQUARE_COLORS.checked, blend = "ADD" },
        { texture = button:GetPushedTexture(), file = TEXTURES.pushed, color = SQUARE_COLORS.pushed, blend = "BLEND" },
    }
end

local function RememberOriginal(texture)
    if not texture.comfyOriginal then
        local width, height = texture:GetSize()
        texture.comfyOriginal = {
            atlas = ns:GetAtlasName(texture),
            blend = texture:GetBlendMode(),
            width = width,
            height = height,
            points = {},
        }
        -- Blizzard anchors these TOPLEFT (ActionButtonTemplate.xml), not centred: keep its anchors.
        for index = 1, texture:GetNumPoints() do
            texture.comfyOriginal.points[index] = { texture:GetPoint(index) }
        end
    end
end

local function ApplyState(state, icon, square)
    local texture = state.texture
    RememberOriginal(texture)
    texture:SetVertexColor(1, 1, 1, 1)
    if square then
        texture:SetColorTexture(unpack(state.color))
    else
        texture:SetTexture(state.file)
        texture:SetTexCoord(0, 1, 0, 1)
    end
    texture:SetBlendMode(state.blend)
    AnchorAroundIcon(texture, icon, square and 0 or TexturedOutset(icon))
end

local function RestoreState(texture, button)
    local original = texture.comfyOriginal
    if not original then
        return
    end
    texture:SetVertexColor(1, 1, 1, 1)
    if original.atlas then
        texture:SetAtlas(original.atlas)
    end
    texture:SetBlendMode(original.blend or "BLEND")
    texture:ClearAllPoints()
    if #original.points > 0 then
        for _, point in ipairs(original.points) do
            texture:SetPoint(unpack(point))
        end
    else
        texture:SetPoint("CENTER", button)
    end
    texture:SetSize(original.width, original.height)
    texture.comfyOriginal = nil
end

-- Hotkey / count text: thin outline like Retail for readability on any icon.
local function OutlineText(fontString)
    if not fontString or fontString.comfyFont then
        return
    end
    local path, size, flags = fontString:GetFont()
    if path then
        fontString.comfyFont = { path, size, flags }
        fontString:SetFont(path, size, "OUTLINE")
    end
end

local function RestoreText(fontString)
    local font = fontString and fontString.comfyFont
    if font then
        fontString:SetFont(font[1], font[2], font[3] or "")
        fontString.comfyFont = nil
    end
end

-- Public -------------------------------------------------------------------------

local function HideOwnLayers(button)
    for _, key in ipairs({ "comfySlot", "comfyFrame", "comfyRing" }) do
        if button[key] then
            button[key]:Hide()
        end
    end
end

-- Original Retail art: Blizzard's own regions stay in place, only their texture is switched
-- to the Retail file (see Core/RetailArt.lua). Looks exactly like Retail.
local function ApplyRetail(button)
    SetIconShape(button, false)
    HideOwnLayers(button)
    for _, state in ipairs(GetStates(button)) do
        if state.texture then
            RestoreState(state.texture, button)
        end
    end
    SetRegionAlpha(button:GetNormalTexture(), 1)
    SetRegionAlpha(button.SlotArt, 1)
    SetRegionAlpha(button.SlotBackground, 1)
    ns:RetailizeFrame(button, false, "Bars")
    OutlineText(button.HotKey)
    OutlineText(button.Count)
end

-- mode: "retail" (original Retail art), "textured" (own Retail-like art), "square" (flat)
function Style.Apply(button, mode)
    if not button.icon then
        return
    end
    if mode == "retail" then
        ApplyRetail(button)
        return
    end
    local square = mode == "square"
    ns:RestoreFrame(button)
    SetIconShape(button, square)
    SetRegionAlpha(button:GetNormalTexture(), 0)
    SetRegionAlpha(button.SlotArt, 0)
    SetRegionAlpha(button.SlotBackground, 0)
    if square then
        ApplySquareFrame(button)
    else
        ApplyTexturedFrame(button)
    end
    for _, state in ipairs(GetStates(button)) do
        if state.texture then
            ApplyState(state, button.icon, square)
        end
    end
    OutlineText(button.HotKey)
    OutlineText(button.Count)
end

function Style.Restore(button)
    ns:RestoreFrame(button)
    SetIconShape(button, false)
    SetRegionAlpha(button:GetNormalTexture(), 1)
    SetRegionAlpha(button.SlotArt, 1)
    SetRegionAlpha(button.SlotBackground, 1)
    for _, key in ipairs({ "comfySlot", "comfyFrame", "comfyRing" }) do
        if button[key] then
            button[key]:Hide()
        end
    end
    for _, state in ipairs(GetStates(button)) do
        if state.texture then
            RestoreState(state.texture, button)
        end
    end
    RestoreText(button.HotKey)
    RestoreText(button.Count)
end
