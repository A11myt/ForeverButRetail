local addonName, ns = ...

-- Retail look for the minimap. Forever loads the Mainline minimap (Blizzard_Minimap/Mainline/Minimap.xml)
-- but swaps in its own templates for the header, tracking, calendar, mail and addon button
-- (Blizzard_Minimap/Camelot/*.xml) with Forever-only atlases and a different header layout.
-- Here those atlases are switched to the Retail ones and the header pieces are put back in the
-- Retail arrangement. MinimapCluster itself is never moved (Edit Mode owns it).
local Frames = ns:GetModule("Frames")
local MinimapArt = {}
Frames.MinimapArt = MinimapArt

local OWNER = Frames.GetArtOwner("minimap")
local LAYOUT_KEY = "Frames:minimapLayout"

-- Retail sizes/offsets, see Blizzard_Minimap/Mainline: MinimapZoneTextButton.xml (175x12, border 16 high),
-- Minimap.xml (container TOP 10,-30 → header bottom 26 px above the map), GameTimeFrameTemplate.xml,
-- MinimapIndicatorFrameTemplate.xml / Minimap.lua MiniMapIndicatorFrame_UpdatePosition, SetHeaderUnderneath.
local ZONE_WIDTH, ZONE_HEIGHT = 175, 12
local RETAIL_COMPASS_WIDTH, RETAIL_COMPASS_HEIGHT = 215, 226
local RETAIL_FRAME_ATLAS = "ui-hud-minimap-frame"
local HEADER_TEXTURE_KIT = "ui-hud-minimap-button"

local function CalendarAtlas()
    local day = GameTimeFrame and GameTimeFrame.calendarDay or 1
    return ("ui-hud-calendar-%d-up"):format(day)
end

-- Forever atlas (lower case) → Retail atlas for the same element. false = hide (Retail header replaces it).
local ATLAS_SWAPS = {
    ["ui-hud-minimap-tracking-button"] = "ui-hud-minimap-tracking-up",
    ["ui-hud-minimap-mail-icon"] = "ui-hud-minimap-mail-up",
    ["ui-hud-minimap-addon-indicator"] = "ui-hud-minimap-button",
    ["ui-hud-minimap-calendar-button"] = CalendarAtlas,
    ["ui-hud-minimap-header-button"] = false,
}

local artOn, arrangeOn = false, false
local swapping = false
local hooksInstalled = false
-- nil = not known yet (Edit Mode may have applied it before we loaded), see IsHeaderUnderneath.
local headerUnderneath
local swapTextures = {}
local savedLayout = {}
local arranged = false
local header

-- Atlas swaps ------------------------------------------------------------------------------------

local function HasClientAtlas(name)
    return name and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function SetAtlasQuietly(texture, name)
    swapping = true
    texture:SetAtlas(name, true)
    swapping = false
end

-- Prefers the original Retail file (Data/RetailAtlas.lua); otherwise the client's atlas of that name.
local function SetSwappedAtlas(texture, target)
    if target == false then
        texture:SetTexture(nil)
        return true
    end
    if ns:SetRetailAtlas(texture, target, true) then
        return true
    end
    -- TODO(verify): whether Forever keeps Retail art behind these names (only partly in the Retail dump).
    if HasClientAtlas(target) then
        SetAtlasQuietly(texture, target)
        return true
    end
    return false
end

local function SwapTexture(texture)
    local target = ATLAS_SWAPS[texture.comfySwapFrom]
    if type(target) == "function" then
        target = target()
    end
    if SetSwappedAtlas(texture, target) then
        texture.comfySwapped = true
    end
end

local function RestoreSwap(texture)
    if texture.comfySwapped then
        texture.comfySwapped = nil
        SetAtlasQuietly(texture, texture.comfySwapFrom)
    end
end

local function WatchSwap(texture)
    if not texture or texture.comfySwapHooked then
        return
    end
    local name = ns:GetAtlasName(texture)
    if not name or ATLAS_SWAPS[name:lower()] == nil then
        return
    end
    texture.comfySwapFrom = name:lower()
    texture.comfySwapHooked = true
    table.insert(swapTextures, texture)
    -- The Camelot button mixins re-set their atlas on every hover/press (OnButtonStateChanged).
    hooksecurefunc(texture, "SetAtlas", function(t, atlas)
        if artOn and not swapping and atlas and not ns:IsSecret(atlas) and atlas:lower() == t.comfySwapFrom then
            SwapTexture(t)
            -- SetDate only re-sets StateTexture (Mainline/GameTime.lua:154); the hover overlay must
            -- show the same day.
            local addTexture = GameTimeFrame and t == GameTimeFrame.StateTexture and GameTimeFrame.AddTexture
            if addTexture and addTexture.comfySwapFrom then
                SwapTexture(addTexture)
            end
        end
    end)
end

local function AddStateTextures(list, button)
    if button then
        list[#list + 1] = button.StateTexture
        list[#list + 1] = button.AddTexture
    end
end

local function CollectSwapTextures()
    local list = {}
    AddStateTextures(list, MinimapCluster.ZoneTextButton)
    AddStateTextures(list, MinimapCluster.Tracking and MinimapCluster.Tracking.Button)
    AddStateTextures(list, GameTimeFrame)
    AddStateTextures(list, AddonCompartmentFrame)
    local mail = MinimapCluster.IndicatorFrame and MinimapCluster.IndicatorFrame.MailFrame
    if mail then
        table.insert(list, mail.MailIcon)
    end
    return list
end

-- Retail header (nine-slice "ui-hud-minimap-button") ---------------------------------------------

local function HasPieceArt(frame)
    for _, key in ipairs({ "Center", "TopEdge", "TopLeftCorner" }) do
        local piece = frame[key]
        if piece and (ns:GetAtlasName(piece) or piece:GetTexture()) then
            return true
        end
    end
    return false
end

-- Simple dark bar if the client has no Retail header pieces.
local function CreateFallbackHeader(frame)
    local background = frame:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 0.6)
    for _, point in ipairs({ "TOP", "BOTTOM" }) do
        local line = frame:CreateTexture(nil, "BORDER")
        line:SetColorTexture(0.62, 0.52, 0.3, 0.9)
        line:SetHeight(1)
        line:SetPoint(point .. "LEFT")
        line:SetPoint(point .. "RIGHT")
    end
end

local function GetHeader()
    if header then
        return header
    end
    local zone = MinimapCluster.ZoneTextButton
    -- Sibling below the zone button, so the zone text and clock stay on top.
    header = CreateFrame("Frame", nil, MinimapCluster)
    header:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 2)
    header:SetPoint("BOTTOMRIGHT", zone, "BOTTOMRIGHT", 0, -2)
    header:SetFrameLevel(math.max(zone:GetFrameLevel() - 1, 0))
    -- TODO(verify): ui-hud-minimap-button-NineSlice-* atlases exist in Forever (Retail header pieces).
    if NineSliceUtil and NineSliceUtil.ApplyUniqueCornersLayout then
        NineSliceUtil.ApplyUniqueCornersLayout(header, HEADER_TEXTURE_KIT)
    end
    header.usesNineSlice = HasPieceArt(header)
    if not header.usesNineSlice then
        CreateFallbackHeader(header)
    end
    return header
end

-- Ring size: Forever sizes the ring to its own atlas (Camelot UpdateMinimapConfig); Retail draws
-- the frame at 215x226 around the 198x198 map.
local function UpdateCompass()
    local compass = MinimapCompassTexture
    if not compass then
        return
    end
    local retail = compass.comfyRetailAtlas
    if artOn and retail and retail:lower() == RETAIL_FRAME_ATLAS then
        compass:SetSize(RETAIL_COMPASS_WIDTH, RETAIL_COMPASS_HEIGHT)
        compass.comfyResized = true
    elseif compass.comfyResized then
        compass.comfyResized = nil
        local compassAtlas = ns:GetAtlasName(compass)
        local info = compassAtlas and C_Texture.GetAtlasInfo(compassAtlas)
        if info then
            compass:SetSize(info.width, info.height)
        end
    end
end

local function ApplyArt()
    for _, texture in ipairs(CollectSwapTextures()) do
        WatchSwap(texture)
    end
    for _, texture in ipairs(swapTextures) do
        if artOn then
            SwapTexture(texture)
        else
            RestoreSwap(texture)
        end
    end
    if artOn then
        local frame = GetHeader()
        ns:RetailizeFrame(frame, false, OWNER)
        frame:Show()
    elseif header then
        header:Hide()
    end
    UpdateCompass()
end

-- Button arrangement -----------------------------------------------------------------------------

local function SaveLayout(frame)
    if not frame or savedLayout[frame] then
        return
    end
    local points = {}
    for index = 1, frame:GetNumPoints() do
        points[index] = { frame:GetPoint(index) }
    end
    savedLayout[frame] = { points = points, width = frame:GetWidth(), height = frame:GetHeight() }
end

local function RestorePoints(frame)
    local saved = frame and savedLayout[frame]
    if saved then
        frame:ClearAllPoints()
        for _, point in ipairs(saved.points) do
            frame:SetPoint(unpack(point))
        end
    end
end

local function RestoreSize(frame)
    local saved = frame and savedLayout[frame]
    if saved then
        frame:SetSize(saved.width, saved.height)
    end
end

-- Blizzard puts the header at the bottom with the Edit Mode option "header underneath".
local function IsHeaderUnderneath()
    if headerUnderneath ~= nil then
        return headerUnderneath
    end
    local zone = MinimapCluster.ZoneTextButton
    if savedLayout[zone] then
        return false
    end
    local point, relativeTo = zone:GetPoint(1)
    return point == "BOTTOM" and relativeTo == MinimapCluster
end

local function GetLayoutFrames()
    local cluster = MinimapCluster
    return cluster.ZoneTextButton, GameTimeFrame, cluster.IndicatorFrame, cluster.Tracking, AddonCompartmentFrame
end

local function ArrangeLikeRetail()
    local zone, calendar, indicator, tracking, compartment = GetLayoutFrames()
    for _, frame in ipairs({ zone, calendar, indicator, compartment }) do
        SaveLayout(frame)
    end
    -- Header bar above the ring; tracking stays left of it (Blizzard anchor), clock inside it.
    zone:SetSize(ZONE_WIDTH, ZONE_HEIGHT)
    zone:ClearAllPoints()
    zone:SetPoint("BOTTOM", Minimap, "TOP", -10, 26)
    if calendar then
        calendar:ClearAllPoints()
        calendar:SetPoint("LEFT", zone, "RIGHT", 1, -1)
    end
    -- Mail (and other indicators) below the tracking button.
    if indicator and tracking then
        indicator:ClearAllPoints()
        indicator:SetPoint("TOPLEFT", tracking, "BOTTOMLEFT", -1, -1)
    end
    if compartment and calendar then
        compartment:ClearAllPoints()
        compartment:SetPoint("TOP", calendar, "BOTTOM", 0, 1)
    end
    arranged = true
end

-- Puts back what Blizzard does not re-anchor itself. With the header underneath Blizzard has
-- just placed zone/indicator/addon button, only the calendar (anchored to the zone) is ours.
local function RestoreLayout(underneath)
    if not arranged then
        return
    end
    arranged = false
    local zone, calendar, indicator, _, compartment = GetLayoutFrames()
    RestoreSize(zone)
    RestorePoints(calendar)
    if not underneath then
        RestorePoints(zone)
        RestorePoints(indicator)
        RestorePoints(compartment)
    end
end

local function ApplyLayout()
    if not MinimapCluster or not MinimapCluster.ZoneTextButton then
        return
    end
    local underneath = IsHeaderUnderneath()
    if arrangeOn and not underneath then
        ArrangeLikeRetail()
    else
        RestoreLayout(underneath)
    end
end

local function QueueLayout()
    ns:RunOutOfCombat(ApplyLayout, LAYOUT_KEY)
end

-- Hooks ------------------------------------------------------------------------------------------

local function InstallHooks()
    if hooksInstalled then
        return
    end
    hooksInstalled = true
    -- Edit Mode re-lays out the header (Blizzard_Minimap/Camelot/Minimap.lua:68).
    if MinimapCluster.SetHeaderUnderneath then
        hooksecurefunc(MinimapCluster, "SetHeaderUnderneath", function(_, underneath)
            headerUnderneath = underneath and true or false
            QueueLayout()
        end)
    end
    -- Rotate option / login: ring atlas and size are set again (Camelot/Minimap.lua:31).
    if MinimapCluster.UpdateMinimapConfig then
        hooksecurefunc(MinimapCluster, "UpdateMinimapConfig", UpdateCompass)
    end
    -- Adds a TOPRIGHT point to the indicator frame when tracking is shown (Mainline/Minimap.lua:490).
    if MiniMapIndicatorFrame_UpdatePosition then
        hooksecurefunc("MiniMapIndicatorFrame_UpdatePosition", QueueLayout)
    end
end

function MinimapArt.Apply(art, arrange)
    if not MinimapCluster or not Minimap then
        return
    end
    artOn, arrangeOn = art and true or false, arrange and true or false
    InstallHooks()
    ApplyArt()
    QueueLayout()
end

-- For the self-test: what was swapped and where the header pieces ended up.
function MinimapArt.Describe()
    if not MinimapCluster then
        return "missing"
    end
    local swapped = 0
    for _, texture in ipairs(swapTextures) do
        if texture.comfySwapped then
            swapped = swapped + 1
        end
    end
    local function where(frame)
        if not frame then
            return "nil"
        end
        local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
        local name = relativeTo and relativeTo.GetName and relativeTo:GetName() or "?"
        return ("%s>%s.%s(%d,%d) %dx%d"):format(tostring(point), tostring(name), tostring(relativePoint),
            math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5), math.floor(frame:GetWidth() + 0.5),
            math.floor(frame:GetHeight() + 0.5))
    end
    local zone, calendar, indicator = GetLayoutFrames()
    return ("art=%s arrange=%s underneath=%s swapped=%d/%d header=%s compass=%s zone=[%s] calendar=[%s] mail=[%s]"):format(
        tostring(artOn), tostring(arrangeOn), tostring(IsHeaderUnderneath()), swapped, #swapTextures,
        header and (header.usesNineSlice and "nineslice" or "fallback") or "none",
        tostring(MinimapCompassTexture and MinimapCompassTexture.comfyRetailAtlas), where(zone), where(calendar),
        where(indicator))
end
