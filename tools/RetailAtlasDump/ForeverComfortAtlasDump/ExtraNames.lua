local addonName, ns = ...

-- Atlases built from strings at runtime (nine-slice texture kits, state suffixes, calendar days),
-- which the generated Names.lua cannot find. Needed by Modules/Frames (minimap header, bags).
local extra = {
    -- Minimap header (NineSliceLayouts.UniqueCornersLayout with kit "ui-hud-minimap-button")
    "ui-hud-minimap-button-NineSlice-CornerTopLeft", "ui-hud-minimap-button-NineSlice-CornerTopRight",
    "ui-hud-minimap-button-NineSlice-CornerBottomLeft", "ui-hud-minimap-button-NineSlice-CornerBottomRight",
    "_ui-hud-minimap-button-NineSlice-EdgeTop", "_ui-hud-minimap-button-NineSlice-EdgeBottom",
    "!ui-hud-minimap-button-NineSlice-EdgeLeft", "!ui-hud-minimap-button-NineSlice-EdgeRight",
    "ui-hud-minimap-button-NineSlice-Center", "ui-hud-minimap-button-down",
    -- Minimap buttons and ring
    "ui-hud-minimap-tracking-down", "ui-hud-minimap-tracking-mouseover",
    "UI-HUD-Minimap-CraftingOrder-Down", "UI-HUD-Minimap-CraftingOrder-Over",
    "UI-HUD-Minimap-Frame-Pointer", "UI-HUD-Minimap-Frame-Circle", "ui-hud-minimap-frame-generic-mask",
    -- Bag frames (NineSliceLayouts.HeldBagLayout, PortraitFrameTemplate)
    "ui-frame-portraitmetal-cornertopleftsmall", "UI-Frame-Metal-CornerTopLeft", "UI-Frame-Metal-CornerTopRight",
    "UI-Frame-Metal-CornerTopRightDouble", "UI-Frame-Metal-CornerBottomLeft", "UI-Frame-Metal-CornerBottomRight",
    "_UI-Frame-Metal-EdgeTop", "_UI-Frame-Metal-EdgeBottom", "!UI-Frame-Metal-EdgeLeft", "!UI-Frame-Metal-EdgeRight",
    -- Bag filter icons (ContainerFrame.lua) and empty slots
    "bags-icon-equipment", "bags-icon-profession-goods", "bags-icon-junk", "bags-icon-questitem",
    "bags-icon-reagents", "bags-icon-multiple", "bags-item-slot-blank",
}
for day = 1, 31 do
    for _, state in ipairs({ "up", "down", "mouseover" }) do
        table.insert(extra, ("ui-hud-calendar-%d-%s"):format(day, state))
    end
end
for _, name in ipairs(extra) do
    table.insert(ns.atlasNames, name)
end
