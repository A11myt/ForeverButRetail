local addonName, ns = ...

-- Original Retail art for unit frames, cast bar, minimap, bags and windows (see Core/RetailArt.lua).
-- Textures only; positions come from the Edit Mode layout (Setup module). Exception: the
-- minimap header buttons can be put in the Retail arrangement (Modules/Frames/Minimap.lua).
local function NoRetailArt()
    return not ns:HasRetailArt()
end

local Frames = ns:RegisterModule("Frames", {
    defaults = {
        unitFrames = true,
        castBar = true,
        minimap = true,
        minimapButtons = true,
        bags = true,
        windows = true,
        healthColor = true,
        threatNumbers = true,
        -- threatBackup = the player's own values of THREAT_CVARS while threatNumbers is on.
    },
    options = {
        { type = "header", label = "Frames_HeaderArt" },
        { key = "unitFrames", label = "Frames_OptUnitFrames", tooltip = "Frames_OptUnitFramesTip", disabled = NoRetailArt },
        { key = "healthColor", label = "Frames_OptHealthColor", tooltip = "Frames_OptHealthColorTip" },
        { key = "threatNumbers", label = "Frames_OptThreat", tooltip = "Frames_OptThreatTip" },
        { key = "castBar", label = "Frames_OptCastBar", tooltip = "Frames_OptCastBarTip", disabled = NoRetailArt },
        { type = "description", label = "Frames_Note" },
        { type = "header", label = "Frames_HeaderMinimap" },
        { key = "minimap", label = "Frames_OptMinimap", tooltip = "Frames_OptMinimapTip", disabled = NoRetailArt },
        { key = "minimapButtons", label = "Frames_OptMinimapButtons", tooltip = "Frames_OptMinimapButtonsTip" },
        { type = "description", label = "Frames_MinimapNote" },
        { type = "header", label = "Frames_HeaderBags" },
        { key = "bags", label = "Frames_OptBags", tooltip = "Frames_OptBagsTip", disabled = NoRetailArt },
        { type = "description", label = "Frames_BagsNote" },
        { type = "header", label = "Frames_HeaderWindows" },
        { key = "windows", label = "Frames_OptWindows", tooltip = "Frames_OptWindowsTip", disabled = NoRetailArt },
    },
})

-- One Retail-art owner per group, so switching one group off is not undone by the re-apply hooks
-- of another group that is still on.
function Frames.GetArtOwner(group)
    return "Frames:" .. group
end

-- Target/focus include their target-of-target and cast bar child frames.
local GROUPS = {
    unitFrames = { "PlayerFrame", "TargetFrame", "FocusFrame", "PetFrame", "PartyFrame" },
    castBar = { "PlayerCastingBarFrame" },
    minimap = { "MinimapCluster" },
}

-- Frames whose textures can change later (new target, party join, pet) get re-checked.
local REFRESH_EVENTS = { "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "GROUP_ROSTER_UPDATE", "UNIT_PET" }

function Frames:IsGroupActive(group)
    return self.enabled and self.db[group] and ns:HasRetailArt() and not ns:GetConflict(group)
end

function Frames:ApplyGroup(group)
    local active = self:IsGroupActive(group)
    for _, name in ipairs(GROUPS[group]) do
        local frame = _G[name]
        if frame then
            if active then
                ns:RetailizeFrame(frame, true, self.GetArtOwner(group))
            else
                ns:RestoreFrame(frame, true)
            end
        end
    end
end

-- Health fills ---------------------------------------------------------------------------------
-- Forever's health fill has a classic yellow highlight band. Retail's fill sits on a shared sheet a
-- StatusBar cannot crop, so a flat Retail-like green from Media\Bars is used. Blizzard re-sets the
-- atlas on the fill texture (e.g. Camelot/TargetFrame.lua:76); a hook swaps it back right after.
local HEALTH_FILL = "Interface\\AddOns\\" .. addonName .. "\\Media\\Bars\\Health"
local healthColored, settingFill = false, false

local function GetHealthBars()
    local bars = { PlayerFrame_GetHealthBar and PlayerFrame_GetHealthBar() }
    for _, frame in ipairs({ TargetFrame, FocusFrame }) do
        local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
        bars[#bars + 1] = main and main.HealthBarsContainer and main.HealthBarsContainer.HealthBar
    end
    for index = 1, 4 do
        local member = PartyFrame and PartyFrame["MemberFrame" .. index]
        bars[#bars + 1] = member and member.HealthBarContainer and member.HealthBarContainer.HealthBar
    end
    return bars
end

-- The red "animated loss" bar (Mainline/PlayerFrame.xml PlayerFrameHealthBarAnimatedLoss) shares the
-- health fill's BACKGROUND layer. With Blizzard's atlas both come from one file and keep their order;
-- with our own file the loss bar could end up on top and the whole bar looked dark red after damage.
-- So our fill gets a higher sublevel while it is shown.
local FILL_SUBLEVEL = 2

local function ApplyHealthFill(fill)
    settingFill = true
    if not fill.comfyHealthLayer then
        fill.comfyHealthLayer, fill.comfyHealthSublevel = fill:GetDrawLayer()
    end
    if healthColored then
        fill:SetTexture(HEALTH_FILL)
        fill:SetDrawLayer(fill.comfyHealthLayer, FILL_SUBLEVEL)
    else
        if fill.comfyHealthAtlas then
            fill:SetAtlas(fill.comfyHealthAtlas)
        end
        fill:SetDrawLayer(fill.comfyHealthLayer, fill.comfyHealthSublevel or 0)
    end
    settingFill = false
end

local function WatchHealthFill(fill)
    if fill.comfyHealthHooked then
        return
    end
    fill.comfyHealthHooked = true
    fill.comfyHealthAtlas = ns:GetAtlasName(fill)
    hooksecurefunc(fill, "SetAtlas", function(t, atlas)
        if not settingFill and atlas and not ns:IsSecret(atlas) then
            t.comfyHealthAtlas = atlas
            if healthColored then
                ApplyHealthFill(t)
            end
        end
    end)
end

-- Power fills: Blizzard picks an atlas per power type via SetStatusBarTexture on the bar
-- ("UI-HUD-UnitFrame-<Frame>-<Portrait>-Bar-<Mana|Rage|Energy|Focus>", UnitFrame.lua
-- UnitFrameManaBar_UpdateType) and sets the color to white, so a colored fill per type fits.
-- Other types and the colorable "-Status" variant keep Blizzard's art.
local POWER_FILLS = { Mana = "Mana", Rage = "Rage", Energy = "Energy", Focus = "Focus" }
local BAR_MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\Bars\\"

local function GetManaBars()
    local bars = { PlayerFrame_GetManaBar and PlayerFrame_GetManaBar() }
    for _, frame in ipairs({ TargetFrame, FocusFrame }) do
        local main = frame and frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
        bars[#bars + 1] = main and main.ManaBar
    end
    for index = 1, 4 do
        local member = PartyFrame and PartyFrame["MemberFrame" .. index]
        bars[#bars + 1] = member and member.ManaBar
    end
    return bars
end

local function GetPowerFill(atlas)
    local element = type(atlas) == "string" and atlas:match("%-Bar%-(%a+)$")
    return element and POWER_FILLS[element]
end

local function ApplyPowerFill(bar)
    local fill = GetPowerFill(bar.comfyPowerAtlas)
    if healthColored and fill then
        settingFill = true
        bar:SetStatusBarTexture(BAR_MEDIA .. fill)
        settingFill = false
        bar.comfyPowerSwapped = true
    elseif bar.comfyPowerSwapped and bar.comfyPowerAtlas then
        bar.comfyPowerSwapped = nil
        settingFill = true
        bar:SetStatusBarTexture(bar.comfyPowerAtlas)
        settingFill = false
    end
end

local function WatchPowerBar(bar)
    if bar.comfyPowerHooked then
        return
    end
    bar.comfyPowerHooked = true
    local current = bar:GetStatusBarTexture()
    bar.comfyPowerAtlas = ns:GetAtlasName(current)
    hooksecurefunc(bar, "SetStatusBarTexture", function(b, texture)
        if settingFill or type(texture) ~= "string" then
            return
        end
        b.comfyPowerAtlas = texture
        b.comfyPowerSwapped = nil
        if healthColored then
            ApplyPowerFill(b)
        end
    end)
end

function Frames:ApplyHealthColor()
    local colored = self.enabled and self.db.healthColor and not ns:GetConflict("unitFrames")
    if not colored and not healthColored then
        return
    end
    healthColored = colored
    for _, bar in pairs(GetHealthBars()) do
        local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
        if fill then
            WatchHealthFill(fill)
            ApplyHealthFill(fill)
        end
    end
    for _, bar in pairs(GetManaBars()) do
        if bar.SetStatusBarTexture then
            WatchPowerBar(bar)
            ApplyPowerFill(bar)
        end
    end
end

-- Threat in percent above the target frame, like Retail: Blizzard's own indicator
-- (Mainline/TargetFrame.lua threatNumericIndicator, Mainline/UnitFrame.lua ShowNumericThreat), shown
-- when threatShowNumeric is on and IsThreatWarningEnabled() (C side; TODO(verify): driven by the
-- threatWarning CVar, 3 = always).
local THREAT_CVARS = { threatShowNumeric = "1", threatWarning = "3" }

local function ApplyThreatNumbers(on)
    if not (C_CVar and C_CVar.GetCVar and C_CVar.SetCVar) then
        return
    end
    local db = Frames.db
    if on then
        if not db.threatBackup then
            local backup = {}
            for name in pairs(THREAT_CVARS) do
                backup[name] = C_CVar.GetCVar(name)
            end
            db.threatBackup = backup
        end
        for name, value in pairs(THREAT_CVARS) do
            C_CVar.SetCVar(name, value)
        end
    elseif db.threatBackup then
        for name, value in pairs(db.threatBackup) do
            C_CVar.SetCVar(name, value)
        end
        db.threatBackup = nil
    end
end

function Frames:UpdateThreatNumbers()
    local on = self.enabled and self.db.threatNumbers and not ns:GetConflict("unitFrames")
    ns:RunOutOfCombat(function() ApplyThreatNumbers(on) end, "FramesThreatNumbers")
end

function Frames:Refresh()
    self:UpdateThreatNumbers()
    -- Owners first: restoring must not be undone by the re-apply hooks.
    for group in pairs(GROUPS) do
        ns:SetRetailArtOwner(self.GetArtOwner(group), self:IsGroupActive(group))
    end
    for group in pairs(GROUPS) do
        self:ApplyGroup(group)
    end
    if self.MinimapArt then
        -- The arrangement does not need Retail art, but steps back for minimap add-ons (SexyMap, ElvUI) too.
        self.MinimapArt.Apply(self:IsGroupActive("minimap"),
            self.enabled and self.db.minimapButtons and not ns:GetConflict("minimap"))
    end
    if self.WindowArt then
        self.WindowArt.Apply(self:IsGroupActive("windows"))
    end
    if self.BagArt then
        self.BagArt.Apply(self:IsGroupActive("bags"))
    end
    self:ApplyHealthColor()
end

-- Raids fire GROUP_ROSTER_UPDATE in bursts and UNIT_PET for every unit: one rescan per frame
-- (next frame), and pet changes only for the player's own pet frame.
local rescanPending = false

local function RescanUnitFrames()
    rescanPending = false
    if not Frames.enabled then
        return
    end
    if Frames.db.unitFrames then
        Frames:ApplyGroup("unitFrames")
    end
    Frames:ApplyHealthColor()
end

local function OnFrameContentChanged(_, event, unit)
    if event == "UNIT_PET" and unit ~= "player" then
        return
    end
    if not rescanPending then
        rescanPending = true
        C_Timer.After(0, RescanUnitFrames)
    end
end

function Frames:OnEnable()
    self:Refresh()
    for _, event in ipairs(REFRESH_EVENTS) do
        ns:RegisterEvent(event, self, OnFrameContentChanged)
    end
end

function Frames:OnDisable()
    self:Refresh()
end

function Frames:OnOptionChanged()
    self:Refresh()
end
