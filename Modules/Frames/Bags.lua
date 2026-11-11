local addonName, ns = ...

-- Retail art for the bag windows (combined backpack and single bags). Forever uses the Mainline
-- container frames (Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml) with its own frame art.
-- Only textures and the nine-slice corner pieces are touched; the portrait button (bag menu,
-- "assign to") keeps its scripts.
local Frames = ns:GetModule("Frames")
local BagArt = {}
Frames.BagArt = BagArt

local OWNER = Frames.GetArtOwner("bags")
local NineSlice = Frames.NineSlice
local WIDTH, HEIGHT, LEFT, RIGHT, TOP, BOTTOM = 2, 3, 4, 5, 6, 7

local active = false

local function GetBagFrames()
    local frames = {}
    if ContainerFrameCombinedBags then
        table.insert(frames, ContainerFrameCombinedBags)
    end
    for index = 1, NUM_CONTAINER_FRAMES or 0 do
        local frame = _G["ContainerFrame" .. index]
        if frame then
            table.insert(frames, frame)
        end
    end
    return frames
end

-- Forever crops the bottom corners of small bags with its own file (NineSliceUtil.UpdateCornerCropping,
-- Blizzard_SharedXML/NineSlice.lua:263). Redo that with the Retail file and sizes.
local function CropBottomCorners(frame, nineSlice)
    local top = nineSlice.TopLeftCorner
    local topData = NineSlice.GetRetailData(top)
    local topHeight = topData and topData[HEIGHT] or (top and top:GetHeight()) or 0
    for _, pieceName in ipairs({ "BottomLeftCorner", "BottomRightCorner" }) do
        local piece = nineSlice[pieceName]
        local data = NineSlice.GetRetailData(piece)
        if data and ns:SetRetailAtlas(piece, piece.comfyRetailAtlas) then
            local overlap = topHeight + data[HEIGHT] - frame:GetHeight()
                - NineSlice.RETAIL_TOP_OFFSET - NineSlice.RETAIL_BOTTOM_OFFSET
            local crop = math.max(0, math.min(overlap, data[HEIGHT]))
            local cropTop = data[TOP] + (crop / data[HEIGHT]) * (data[BOTTOM] - data[TOP])
            piece:SetTexCoord(data[LEFT], data[RIGHT], cropTop, data[BOTTOM])
            piece:SetSize(data[WIDTH], data[HEIGHT] - crop)
        end
    end
end

local function UpdateNineSlice(frame)
    -- The crop is redone too when Blizzard re-applies the layout (NineSlice.lua hook).
    NineSlice.Update(frame, active, active and CropBottomCorners or nil)
end

local function ApplyFrame(frame)
    if active then
        ns:RetailizeFrame(frame, true, OWNER)
    else
        ns:RestoreFrame(frame, true)
    end
    UpdateNineSlice(frame)
    -- RestoreTexture puts back the full corner atlas; let Blizzard crop it again for small bags.
    if not active and NineSliceUtil and NineSliceUtil.UpdateCornerCropping then
        NineSliceUtil.UpdateCornerCropping(frame, frame:GetHeight())
    end
end

local function OnFrameChanged(frame)
    if active then
        ApplyFrame(frame)
    end
end

local function OnFrameResized(frame)
    if active then
        UpdateNineSlice(frame)
    end
end

-- Item buttons come from a pool when the bag opens or its size changes, so re-apply then.
local function WatchFrame(frame)
    if frame.comfyBagHooked then
        return
    end
    frame.comfyBagHooked = true
    frame:HookScript("OnShow", OnFrameChanged)
    if frame.UpdateItemLayout then
        hooksecurefunc(frame, "UpdateItemLayout", OnFrameChanged)
    end
    if frame.UpdateFrameSize then
        hooksecurefunc(frame, "UpdateFrameSize", OnFrameResized)
    end
end

function BagArt.Apply(enabled)
    active = enabled and true or false
    ns:SetRetailArtOwner(OWNER, active)
    for _, frame in ipairs(GetBagFrames()) do
        if active then
            WatchFrame(frame)
        end
        if active or frame.comfyBagHooked then
            ApplyFrame(frame)
        end
    end
end
