local addonName, ns = ...

-- Removes the classic HUD decoration (stone plates, gryphons, XP frame) via texture alpha only.
-- Positions stay with Edit Mode; nothing here moves or hides a frame.
local Bars = ns:GetModule("Bars")
local Hud = {}
Bars.Hud = Hud

local function SetRegionAlpha(region, hidden)
    if region then
        region:SetAlpha(hidden and 0 or 1)
    end
end

-- HUD frames whose textures are switched to the original Retail files (recursively).
local function GetRetailFrames()
    return {
        MainActionBar,
        MicroMenu,
        BagsBar,
        -- XP/reputation bars are left out: Forever's bar is twice as wide as Retail's (1192 vs 571),
        -- a stretched Retail frame would double its ends. They get a three-slice Retail frame (ApplyXPBar).
    }
end

function Hud.ApplyRetailArt(enabled)
    for _, frame in pairs(GetRetailFrames()) do
        if enabled then
            ns:RetailizeFrame(frame, true, "Bars")
        else
            ns:RestoreFrame(frame, true)
        end
    end
end

function Hud.ApplyBarArt(hidden)
    SetRegionAlpha(MainActionBar and MainActionBar.BorderArt, hidden)
end

function Hud.ApplyEndCaps(hidden)
    local caps = MainActionBar and MainActionBar.EndCaps
    if caps then
        SetRegionAlpha(caps.LeftEndCap and caps.LeftEndCap.Texture, hidden)
        SetRegionAlpha(caps.RightEndCap and caps.RightEndCap.Texture, hidden)
    end
end

-- Retail gryphons (Alliance) / wyverns (Horde) beside the main bar. Forever hides its own end caps
-- whenever "Hide bar art" is on (MainActionBarMixin:UpdateEndCaps), so these are textures on our own
-- frame, placed like Retail's Mainline/MainMenuBarEndCaps.xml. Nothing protected is touched.
local GRYPHON_ATLAS = {
    Alliance = { "ui-hud-actionbar-gryphon-left", "ui-hud-actionbar-gryphon-right" },
    Horde = { "ui-hud-actionbar-wyvern-left", "ui-hud-actionbar-wyvern-right" },
}
local GRYPHON_WIDTH, GRYPHON_HEIGHT, GRYPHON_Y = 104.5, 98, -22

local function CreateGryphon(frame, point, relativePoint, x)
    local texture = frame:CreateTexture(nil, "OVERLAY", nil, 5)
    texture:SetSize(GRYPHON_WIDTH, GRYPHON_HEIGHT)
    texture:SetPoint(point, MainActionBar, relativePoint, x, GRYPHON_Y)
    return texture
end

local function GetGryphonFrame()
    if not Hud.gryphons and MainActionBar then
        local frame = CreateFrame("Frame", nil, MainActionBar)
        frame:SetAllPoints()
        -- Same level as Blizzard's end caps: overlays like the rotation assist sit just above it.
        local caps = MainActionBar.EndCaps
        frame:SetFrameLevel(caps and caps:GetFrameLevel() or MainActionBar:GetFrameLevel() + 5)
        frame.left = CreateGryphon(frame, "BOTTOMRIGHT", "BOTTOMLEFT", 9)
        frame.right = CreateGryphon(frame, "BOTTOMLEFT", "BOTTOMRIGHT", -8)
        Hud.gryphons = frame
    end
    return Hud.gryphons
end

local function SetGryphonArt(texture, name)
    if not ns:SetRetailAtlas(texture, name) then
        texture:SetAtlas(name)
    end
end

function Hud.ApplyGryphons(shown)
    local atlases = GRYPHON_ATLAS[UnitFactionGroup("player") or ""]
    shown = shown and atlases ~= nil
    local frame = shown and GetGryphonFrame() or Hud.gryphons
    if not frame then
        return
    end
    if shown then
        SetGryphonArt(frame.left, atlases[1])
        SetGryphonArt(frame.right, atlases[2])
    end
    frame:SetShown(shown)
end

-- Retail shows micro menu and bags without a backing plate.
function Hud.ApplyMicroMenu(clean)
    if MicroMenu then
        SetRegionAlpha(MicroMenu.BorderArt, clean)
        SetRegionAlpha(MicroMenu.BackgroundArt, clean)
    end
    SetRegionAlpha(BagsBar and BagsBar.BorderArt, clean)
end

-- XP/reputation bar: classic frame off, dark backing plus the Retail frame (three slices, see below).
-- Own frame in the BACKGROUND strata: the bars use frameStrata LOW (StatusTrackingBarTemplate.xml)
-- while the container sits higher, so a texture on the container itself covered the whole fill.
local function GetXPEdge(container)
    if not container.comfyEdge then
        local edge = CreateFrame("Frame", nil, container)
        edge:SetFrameStrata("BACKGROUND")
        edge:SetPoint("TOPLEFT", -1, 1)
        edge:SetPoint("BOTTOMRIGHT", 1, -1)
        local texture = edge:CreateTexture(nil, "BACKGROUND")
        texture:SetAllPoints()
        texture:SetColorTexture(0, 0, 0, 0.85)
        container.comfyEdge = edge
    end
    return container.comfyEdge
end

-- Retail-colored XP fill (violet, blue when rested) from Media\Bars: Forever's fill is almost black,
-- and Retail's own fill sits on a shared sheet a StatusBar cannot crop. Blizzard switches the fill
-- via SetBarTexture → SetStatusBarTexture (ExpBarOverrides.lua UpdateStatusBarTextures); a hook
-- swaps it right after and remembers Blizzard's atlas for restoring.
local BAR_MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\Bars\\"
local DEFAULT_XP_ATLAS = "UI-HUD-ExperienceBar-Fill-Experience"
local xpColored, settingXP = false, false

local function ApplyXPFill(statusBar)
    local atlas = statusBar.comfyXPAtlas or DEFAULT_XP_ATLAS
    settingXP = true
    if xpColored then
        local rested = atlas:lower():find("rested") ~= nil
        statusBar:SetStatusBarTexture(BAR_MEDIA .. (rested and "Rested" or "Experience"))
    else
        statusBar:SetStatusBarTexture(atlas)
    end
    settingXP = false
end

local function WatchXPBar(statusBar)
    if statusBar.comfyXPHooked then
        return
    end
    statusBar.comfyXPHooked = true
    local fill = statusBar:GetStatusBarTexture()
    statusBar.comfyXPAtlas = ns:GetAtlasName(fill) or DEFAULT_XP_ATLAS
    hooksecurefunc(statusBar, "SetStatusBarTexture", function(bar, texture)
        if settingXP or type(texture) ~= "string" then
            return
        end
        bar.comfyXPAtlas = texture
        if xpColored then
            ApplyXPFill(bar)
        end
    end)
end

local function ForEachXPBar(callback)
    for _, container in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
        for _, bar in pairs(container and container.bars or {}) do
            if bar.isExpBar and bar.StatusBar and bar.StatusBar.SetStatusBarTexture then
                callback(bar.StatusBar)
            end
        end
    end
end

-- XP text like "EP: 11.737 / 34.000 (34 %)" instead of Forever's bare "EP: 11737/34000". Hooked on
-- the bar's own UpdateCurrentText (Shared/ExpBar.lua); only the font string's text is set.
local xpTextActive = false

local function XPText(bar)
    local current, maximum = bar.currXP, bar.maxBar
    if type(current) ~= "number" or type(maximum) ~= "number" or maximum <= 0
        or (bar.IsCapped and bar:IsCapped()) then
        return nil
    end
    local percent = math.floor(current / maximum * 100)
    return ns.L["Bars_XPText"]:format(BreakUpLargeNumbers(current), BreakUpLargeNumbers(maximum), percent)
end

local function SetXPText(bar)
    local text = bar.OverlayFrame and bar.OverlayFrame.Text
    if not text then
        return
    end
    local ours = xpTextActive and XPText(bar)
    if ours then
        text:SetText(ours)
    elseif XP_STATUS_BAR_TEXT and type(bar.currXP) == "number" and type(bar.maxBar) == "number" then
        text:SetText(XP_STATUS_BAR_TEXT:format(bar.currXP, bar.maxBar))
    end
end

function Hud.ApplyXPText(enabled)
    if not enabled and not xpTextActive then
        return
    end
    xpTextActive = enabled and true or false
    for _, container in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
        for _, bar in pairs(container and container.bars or {}) do
            if bar.isExpBar and bar.UpdateCurrentText then
                if not bar.comfyXPTextHooked then
                    bar.comfyXPTextHooked = true
                    hooksecurefunc(bar, "UpdateCurrentText", function(b)
                        if xpTextActive then
                            ns:SafeCall(SetXPText, b)
                        end
                    end)
                end
                SetXPText(bar)
            end
        end
    end
end

function Hud.ApplyXPColor(colored)
    if not colored and not xpColored then
        return
    end
    xpColored = colored
    ForEachXPBar(function(statusBar)
        WatchXPBar(statusBar)
        ApplyXPFill(statusBar)
    end)
end

-- Retail frame for the wider Forever bar, as three slices of the original atlas: the rounded ends keep
-- their size, the middle is stretched from a narrow strip (a stretched whole frame had doubled ends).
local FRAME_ATLAS = "UI-HUD-ExperienceBar-Frame"
local CAP_WIDTH = 10       -- atlas pixels per rounded end
local MIDDLE_STRIP = 4     -- atlas pixels sampled right after the left end

local function SetSlice(texture, atlas, fromPixel, toPixel)
    local file, width, left, right, top, bottom = atlas[1], atlas[2], atlas[4], atlas[5], atlas[6], atlas[7]
    local perPixel = (right - left) / width
    if not texture:SetTexture(file) then
        return false
    end
    texture:SetTexCoord(left + fromPixel * perPixel, left + toPixel * perPixel, top, bottom)
    return true
end

local function GetRetailFrame(container)
    if container.comfyFrame ~= nil then
        return container.comfyFrame or nil
    end
    local atlas = ns:GetRetailAtlas(FRAME_ATLAS)
    local frame = false
    if atlas then
        -- OVERLAY of the container like Blizzard's own BarFrameTexture: above the bar fill.
        local leftCap = container:CreateTexture(nil, "OVERLAY", nil, 1)
        local middle = container:CreateTexture(nil, "OVERLAY", nil, 1)
        local rightCap = container:CreateTexture(nil, "OVERLAY", nil, 1)
        local ok = SetSlice(leftCap, atlas, 0, CAP_WIDTH)
            and SetSlice(middle, atlas, CAP_WIDTH, CAP_WIDTH + MIDDLE_STRIP)
            and SetSlice(rightCap, atlas, atlas[2] - CAP_WIDTH, atlas[2])
        if ok then
            leftCap:SetPoint("TOPLEFT")
            leftCap:SetPoint("BOTTOMLEFT")
            leftCap:SetWidth(CAP_WIDTH)
            rightCap:SetPoint("TOPRIGHT")
            rightCap:SetPoint("BOTTOMRIGHT")
            rightCap:SetWidth(CAP_WIDTH)
            middle:SetPoint("TOPLEFT", leftCap, "TOPRIGHT")
            middle:SetPoint("BOTTOMRIGHT", rightCap, "BOTTOMLEFT")
            frame = { leftCap, middle, rightCap }
        else
            leftCap:Hide()
            middle:Hide()
            rightCap:Hide()
        end
    end
    container.comfyFrame = frame
    return frame or nil
end

local function SetRetailFrameShown(container, shown)
    local frame = GetRetailFrame(container)
    if not frame then
        return false
    end
    for _, texture in ipairs(frame) do
        texture:SetShown(shown)
    end
    return true
end

function Hud.ApplyXPBar(modern)
    for _, container in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
        if container then
            SetRegionAlpha(container.BarFrameTexture, modern)
            -- Dark backing behind the bar either way; the Retail frame on top when the art exists.
            GetXPEdge(container):SetShown(modern)
            if container.comfyFrame ~= nil or modern then
                SetRetailFrameShown(container, modern)
            end
        end
    end
end
