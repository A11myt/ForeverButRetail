local addonName, ns = ...

-- Shared fix for Blizzard's metal window frame (nine-slice layouts "PortraitFrameTemplate",
-- "HeldBagLayout", "ButtonFrameTemplateNoPortrait…") once its pieces show Retail art: used by bags
-- (Bags.lua) and windows (Windows.lua). Retailized pieces keep Forever's size and offsets, the Retail
-- art needs its own.
local Frames = ns:GetModule("Frames")
local NineSlice = {}
Frames.NineSlice = NineSlice

local WIDTH, HEIGHT = 2, 3

-- Forever shifts the metal corners for its differently sized art
-- (Blizzard_SharedXML/Camelot/NineSliceLayoutOverrides.lua): right corners x - 2, bottom corners
-- y = -8. That is undone relative to the layout's own anchor, so every layout keeps its Retail
-- offsets (Mainline/NineSliceLayouts.lua: bottom y = -3, or 0 for the "LessPadding" layouts).
local METAL_CORNERS = {
    TopRightCorner = { x = 2, atlases = { ["ui-frame-metal-cornertopright"] = true,
        ["ui-frame-metal-cornertoprightdouble"] = true } },
    BottomLeftCorner = { x = 0, bottom = true, atlases = { ["ui-frame-metal-cornerbottomleft"] = true } },
    BottomRightCorner = { x = 2, bottom = true, atlases = { ["ui-frame-metal-cornerbottomright"] = true } },
}
NineSlice.RETAIL_TOP_OFFSET, NineSlice.RETAIL_BOTTOM_OFFSET = 16, 3
local PIECES = { "TopLeftCorner", "TopRightCorner", "BottomLeftCorner", "BottomRightCorner",
    "TopEdge", "BottomEdge", "LeftEdge", "RightEdge" }

function NineSlice.GetRetailData(piece)
    return piece and piece.comfyRetailAtlas and ns:GetRetailAtlas(piece.comfyRetailAtlas)
end

-- Tiling would repeat the whole Retail sheet, so the pieces are stretched instead.
local function ResizePiece(piece)
    local data = NineSlice.GetRetailData(piece)
    if data then
        piece:SetSize(data[WIDTH], data[HEIGHT])
        piece:SetHorizTile(false)
        piece:SetVertTile(false)
        piece.comfyNineResized = true
    elseif piece.comfyNineResized then
        piece.comfyNineResized = nil
        local pieceAtlas = ns:GetAtlasName(piece)
        local info = pieceAtlas and C_Texture.GetAtlasInfo(pieceAtlas)
        if info then
            piece:SetSize(info.width, info.height)
            piece:SetHorizTile(info.tilesHorizontally or false)
            piece:SetVertTile(info.tilesVertically or false)
        end
    end
end

local function RetailBottomY(nineSlice)
    local layoutType = nineSlice.GetFrameLayoutType and nineSlice:GetFrameLayoutType() or nineSlice.layoutType
    if type(layoutType) == "string" and layoutType:find("LessPadding", 1, true) then
        return 0
    end
    return -NineSlice.RETAIL_BOTTOM_OFFSET
end

-- Still where we put it? Otherwise Blizzard has laid the frame out again (new layout).
local function IsOurPoint(piece)
    local applied = piece.comfyNineApplied
    if not applied then
        return false
    end
    local _, _, _, x, y = piece:GetPoint(1)
    return x == applied[1] and y == applied[2]
end

local function AnchorCorner(nineSlice, pieceName, active)
    local piece = nineSlice[pieceName]
    local corner = METAL_CORNERS[pieceName]
    if not piece then
        return
    end
    local retail = piece.comfyRetailAtlas
    local ours = IsOurPoint(piece)
    if not ours then
        -- Forever's anchor (first time, or after Blizzard re-applied a layout).
        piece.comfyNinePoint = nil
        piece.comfyNineApplied = nil
    end
    if active and retail and corner.atlases[retail:lower()] then
        if not piece.comfyNinePoint then
            piece.comfyNinePoint = { piece:GetPoint(1) }
        end
        local point, relativeTo, relativePoint, x, y = unpack(piece.comfyNinePoint)
        x = (x or 0) + corner.x
        y = corner.bottom and RetailBottomY(nineSlice) or (y or 0)
        piece:ClearAllPoints()
        piece:SetPoint(point, relativeTo, relativePoint, x, y)
        piece.comfyNineApplied = { x, y }
    elseif piece.comfyNinePoint then
        piece:ClearAllPoints()
        piece:SetPoint(unpack(piece.comfyNinePoint))
        piece.comfyNinePoint = nil
        piece.comfyNineApplied = nil
    end
end

-- Sizes and corner offsets of frame.NineSlice for the art it shows now (call after Retailize/Restore).
-- after(frame, nineSlice) runs at the end, also when Blizzard re-applies the layout later.
function NineSlice.Update(frame, active, after)
    local nineSlice = frame and frame.NineSlice
    if not nineSlice then
        return nil
    end
    nineSlice.comfyNineFrame, nineSlice.comfyNineActive, nineSlice.comfyNineAfter = frame, active, after
    for _, pieceName in ipairs(PIECES) do
        local piece = nineSlice[pieceName]
        if piece then
            ResizePiece(piece)
        end
    end
    for pieceName in pairs(METAL_CORNERS) do
        AnchorCorner(nineSlice, pieceName, active)
    end
    if after then
        after(frame, nineSlice)
    end
    return nineSlice
end

-- Frame and all nested frames that have a nine-slice border (e.g. FriendsFrame.IgnoreListWindow).
function NineSlice.UpdateTree(frame, active)
    if frame.IsForbidden and frame:IsForbidden() then
        return
    end
    if frame.NineSlice then
        NineSlice.Update(frame, active)
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= frame.NineSlice then
            NineSlice.UpdateTree(child, active)
        end
    end
end

-- Blizzard lays a frame out again (e.g. ButtonFrameTemplate_HidePortrait → new layout): sizes and
-- anchors are Forever's again while the Retail art stays (RetailArt's SetAtlas hook). Redo the fix.
if NineSliceUtil and NineSliceUtil.ApplyLayout then
    hooksecurefunc(NineSliceUtil, "ApplyLayout", function(container)
        if container and container.comfyNineActive and container.comfyNineFrame then
            ns:SafeCall(NineSlice.Update, container.comfyNineFrame, true, container.comfyNineAfter)
        end
    end)
end
