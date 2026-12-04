local addonName, ns = ...

-- Self-test: collects the addon's state and stores it in ForeverButRetailDB.selftest,
-- so it can be read from the SavedVariables file after /reload (no screenshots needed).
-- Runs automatically a few seconds after login and on /fbr selftest.
local L = ns.L

local LOGIN_DELAY = 3
local FRAMES_TO_LOCATE = {
    "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft",
    "MicroMenuContainer", "BagsBar", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer",
    "PlayerFrame", "TargetFrame", "Minimap", "MinimapCluster", "GameTimeFrame", "AddonCompartmentFrame",
    "ContainerFrameCombinedBags", "ChatFrame1", "ObjectiveTrackerFrame",
    "StanceBar", "PetActionBar", "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer",
}

local function Round(value)
    return value and math.floor(value * 10 + 0.5) / 10
end

local function DescribeTexture(texture)
    if not texture then
        return "nil"
    end
    return ("atlas=%s tex=%s retail=%s shown=%s alpha=%s"):format(tostring(texture:GetAtlas()),
        tostring(texture:GetTexture()), tostring(texture.comfyRetailAtlas), tostring(texture:IsShown()),
        tostring(Round(texture:GetAlpha())))
end

local function DescribeFrame(name)
    local frame = _G[name]
    if not frame then
        return "missing"
    end
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(1)
    local relativeName = relativeTo and relativeTo.GetName and relativeTo:GetName() or tostring(relativeTo)
    local cx, cy = frame:GetCenter()
    return ("%s %s %s %s,%s | center=%s,%s size=%sx%s shown=%s"):format(tostring(point), tostring(relativeName),
        tostring(relativePoint), tostring(Round(x)), tostring(Round(y)), tostring(Round(cx)), tostring(Round(cy)),
        tostring(Round(frame:GetWidth())), tostring(Round(frame:GetHeight())), tostring(frame:IsShown()))
end

local function CountKeys(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count
end

local function CountRetailButtons(prefix, count)
    local retail = 0
    for i = 1, count do
        local button = _G[prefix .. i]
        local normal = button and button:GetNormalTexture()
        if normal and normal.comfyRetailAtlas then
            retail = retail + 1
        end
    end
    return retail
end

-- Not relevant for the look: Edit Mode selection frames and cast bar effects.
local IGNORED_ATLAS_PATTERNS = { "^[_!]?editmode%-", "^cast", "^channel" }
local MAX_LISTED_ATLASES = 20

local function IsIgnoredAtlas(name)
    local lower = name:lower()
    for _, pattern in ipairs(IGNORED_ATLAS_PATTERNS) do
        if lower:find(pattern) then
            return true
        end
    end
    return false
end

-- "retail/total" textures with an atlas in a frame tree, plus the (unique) atlases still on
-- Forever art: "nodata" = missing in Data/RetailAtlas.lua, "kept" = intentionally skipped/other.
local function CountRetailTextures(frame)
    local retail, total, nodata, kept, seen = 0, 0, {}, {}, {}
    local function remember(list, name)
        if not seen[name] and #list < MAX_LISTED_ATLASES then
            seen[name] = true
            table.insert(list, name)
        end
    end
    local function visit(f)
        for _, region in ipairs({ f:GetRegions() }) do
            if region.GetObjectType and region:GetObjectType() == "Texture" then
                local atlas = ns:GetAtlasName(region)
                if region.comfyRetailAtlas then
                    retail, total = retail + 1, total + 1
                elseif atlas and not IsIgnoredAtlas(atlas) then
                    total = total + 1
                    remember(ns:GetRetailAtlas(atlas) and kept or nodata, atlas)
                end
            end
        end
        for _, child in ipairs({ f:GetChildren() }) do
            visit(child)
        end
    end
    if not frame then
        return "missing"
    end
    visit(frame)
    return ("%d/%d nodata=[%s] kept=[%s]"):format(retail, total, table.concat(nodata, ", "), table.concat(kept, ", "))
end

-- Which Retail atlases a window currently shows (to find ones whose file Forever lacks = green).
local function ListRetailAtlases(frame)
    if not frame then
        return "not loaded"
    end
    local names = {}
    local function Collect(f)
        for _, region in ipairs({ f:GetRegions() }) do
            if region.comfyRetailAtlas then
                names[region.comfyRetailAtlas] = true
            end
        end
        for _, child in ipairs({ f:GetChildren() }) do
            Collect(child)
        end
    end
    Collect(frame)
    local list = {}
    for name in pairs(names) do
        list[#list + 1] = name
    end
    table.sort(list)
    return #list > 0 and table.concat(list, ", ") or "none"
end

-- Status bar fill: atlas, the file behind it in this client vs. the Retail file, and colors.
local function DescribeBarFill(bar)
    local fill = bar and bar.GetStatusBarTexture and bar:GetStatusBarTexture()
    if not fill then
        return "missing"
    end
    local atlas = ns:GetAtlasName(fill)
    local info = atlas and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(atlas)
    local retail = atlas and ns:GetRetailAtlas(atlas)
    local r, g, b = bar:GetStatusBarColor()
    local vr, vg, vb = fill:GetVertexColor()
    return ("atlas=%s file=%s retailFile=%s tex=%s barColor=%s,%s,%s vertex=%s,%s,%s"):format(tostring(atlas),
        tostring(info and info.file), tostring(retail and retail[1]), tostring(fill:GetTexture()),
        tostring(Round(r)), tostring(Round(g)), tostring(Round(b)), tostring(Round(vr)), tostring(Round(vg)),
        tostring(Round(vb)))
end

-- EJ_GetNumTiers() is 0 in Forever, but instances might still be listed when tier 1 is selected
-- anyway (another Forever add-on reads them that way). Read-only check, nothing is stored.
local EJ_PROBE_MAX = 60

local function ListInstances(isRaid)
    local names = {}
    for index = 1, EJ_PROBE_MAX do
        local ok, instanceID, name = pcall(EJ_GetInstanceByIndex, index, isRaid)
        if not ok or not instanceID then
            break
        end
        names[#names + 1] = ("%s=%s"):format(tostring(instanceID), tostring(name))
    end
    return names
end

local function DescribeEncounterJournal()
    -- Like the other Forever journal add-on: load Blizzard's journal module first, it may fill the data.
    local loadResult = "already"
    if C_AddOns and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded("Blizzard_EncounterJournal")
        and C_AddOns.LoadAddOn then
        local ok, loaded, reason = pcall(C_AddOns.LoadAddOn, "Blizzard_EncounterJournal")
        loadResult = ("%s/%s"):format(tostring(ok and loaded), tostring(reason))
    end
    if type(EJ_GetInstanceByIndex) ~= "function" then
        return "no EJ API, load=" .. loadResult
    end
    local tiers = type(EJ_GetNumTiers) == "function" and EJ_GetNumTiers() or "?"
    local current = type(EJ_GetCurrentTier) == "function" and EJ_GetCurrentTier() or nil
    if type(EJ_SelectTier) == "function" then
        pcall(EJ_SelectTier, 1)
    end
    local dungeons, raids = ListInstances(false), ListInstances(true)
    if current and type(EJ_SelectTier) == "function" then
        pcall(EJ_SelectTier, current)
    end
    return ("load=%s tiers=%s dungeons=%d raids=%d | %s | %s"):format(loadResult, tostring(tiers), #dungeons, #raids,
        table.concat(dungeons, ", "), table.concat(raids, ", "))
end

-- Hidden client settings that could show loot on corpses/objects (Retail has a loot sparkle).
local LOOT_CVAR_PATTERNS = { "loot", "sparkle", "glow", "corpse", "softtargeticon", "outline", "threat" }

-- CPU per add-on from Blizzard's profiler (same numbers as the add-on list): session average in ms per
-- frame, peak, ticks over 5 ms, share of the frame time. Ours plus the top add-ons for comparison.
-- Most useful at logout (/reload), after a play session.
local function ProfilerLine(name, metric)
    local function Metric(id)
        return C_AddOnProfiler.GetAddOnMetric(name, id) or 0
    end
    local average = Metric(metric.SessionAverageTime)
    local app = C_AddOnProfiler.GetApplicationMetric(metric.SessionAverageTime) or 0
    local overall = C_AddOnProfiler.GetOverallMetric(metric.SessionAverageTime) or 0
    local total = app - overall + average
    return ("avg=%.3fms peak=%.1fms over5ms=%d share=%.2f%%"):format(average, Metric(metric.PeakTime),
        Metric(metric.CountTimeOver5Ms), total > 0 and average / total * 100 or 0)
end

local function DescribeCPU()
    local metric = Enum.AddOnProfilerMetric
    if not (C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric and metric) then
        return { profiler = "missing" }
    end
    local cpu = { enabled = tostring(C_AddOnProfiler.IsEnabled and C_AddOnProfiler.IsEnabled()) }
    for index = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(index)
        if name and (name == addonName or name:find("^ForeverButRetail_")) and C_AddOns.IsAddOnLoaded(name) then
            cpu[name] = ProfilerLine(name, metric)
        end
    end
    if C_AddOnProfiler.GetTopKAddOnsForMetric then
        local top = {}
        for _, entry in ipairs(C_AddOnProfiler.GetTopKAddOnsForMetric(metric.SessionAverageTime, 8) or {}) do
            top[#top + 1] = ("%s %.3fms"):format(entry.addOnName, entry.metricValue)
        end
        cpu.top = table.concat(top, ", ")
    end
    return cpu
end

local function DescribeLootCVars()
    if type(ConsoleGetAllCommands) ~= "function" then
        return "no ConsoleGetAllCommands"
    end
    local found = {}
    for _, info in ipairs(ConsoleGetAllCommands() or {}) do
        local name = type(info.command) == "string" and info.command or ""
        local lower = name:lower()
        for _, pattern in ipairs(LOOT_CVAR_PATTERNS) do
            if lower:find(pattern, 1, true) then
                local value = C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name)
                found[#found + 1] = ("%s=%s"):format(name, tostring(value))
                break
            end
        end
    end
    table.sort(found)
    return table.concat(found, ", ")
end

function ns:RunSelfTest(trigger)
    local result = {
        trigger = trigger,
        time = GetServerTime and GetServerTime() or 0,
        version = self.version,
        client = table.concat({ GetBuildInfo() }, " "),
        modules = {},
        checks = {},
        frames = {},
        errors = self.errorLog,
    }
    for _, name in ipairs(self.moduleOrder) do
        result.modules[name] = self.modules[name].enabled and "on" or "off"
    end

    local checks = result.checks
    checks.retailData = self.retailAtlas and tostring(CountKeys(self.retailAtlas)) or "none"
    checks.retailArtActive = tostring(self.retailArtActive)
    checks.retailMainBar = ("%d/12"):format(CountRetailButtons("ActionButton", 12))
    checks.retailBar2 = ("%d/12"):format(CountRetailButtons("MultiBarBottomLeftButton", 12))
    local hud = self.modules.Bars and self.modules.Bars.Hud
    local gryphons = hud and hud.gryphons
    checks.gryphons = gryphons and ("shown=%s faction=%s left=%s"):format(tostring(gryphons:IsVisible()),
        tostring(UnitFactionGroup("player")), DescribeTexture(gryphons.left)) or "none"
    checks.artPlayerFrame = CountRetailTextures(PlayerFrame)
    checks.artTargetFrame = CountRetailTextures(TargetFrame)
    checks.artCastBar = CountRetailTextures(PlayerCastingBarFrame)
    checks.playerHealthFill = DescribeBarFill(PlayerFrame_GetHealthBar and PlayerFrame_GetHealthBar())
    local xpParts = {}
    for _, container in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
        for index, bar in pairs(container and container.bars or {}) do
            if bar.isExpBar then
                local fill = bar.StatusBar and bar.StatusBar:GetStatusBarTexture()
                xpParts[#xpParts + 1] = ("bar%s shown=%s hooked=%s layer=%s alpha=%s %s"):format(tostring(index),
                    tostring(bar:IsShown()), tostring(bar.StatusBar and bar.StatusBar.comfyXPHooked),
                    tostring(fill and fill:GetDrawLayer()), tostring(fill and Round(fill:GetAlpha())),
                    DescribeBarFill(bar.StatusBar))
            end
        end
    end
    checks.xpFill = #xpParts > 0 and table.concat(xpParts, " || ") or "no exp bar found"
    checks.playerManaFill = DescribeBarFill(PlayerFrame_GetManaBar and PlayerFrame_GetManaBar())
    local targetMain = TargetFrame and TargetFrame.TargetFrameContent and TargetFrame.TargetFrameContent.TargetFrameContentMain
    checks.targetHealthFill = DescribeBarFill(targetMain and targetMain.HealthBarsContainer
        and targetMain.HealthBarsContainer.HealthBar)
    checks.artMinimap = CountRetailTextures(MinimapCluster)
    -- Windows are retailized on show, so these counts mean something in the logout run.
    checks.artCharacter = CountRetailTextures(CharacterFrame)
    checks.artFriends = CountRetailTextures(FriendsFrame)
    checks.artProfessionsAtlases = ListRetailAtlases(ProfessionsFrame)
    -- Leave-vehicle / early-landing button: does Forever offer it (taxi, vehicles)?
    local leave = MainMenuBarVehicleLeaveButton
    checks.vehicleLeave = ("exists=%s shown=%s visible=%s onTaxi=%s canExit=%s inVehicle=%s earlyLanding=%s"):format(
        tostring(leave ~= nil), tostring(leave and leave:IsShown()), tostring(leave and leave:IsVisible()),
        tostring(UnitOnTaxi("player")), tostring(CanExitVehicle and CanExitVehicle()),
        tostring(UnitInVehicle and UnitInVehicle("player")), tostring(TaxiRequestEarlyLanding ~= nil))
    local frames = self.modules.Frames
    checks.artMinimapDetail = frames and frames.MinimapArt and frames.MinimapArt.Describe() or "Frames missing"
    checks.artBags = CountRetailTextures(ContainerFrameCombinedBags)
    checks.artBag1 = CountRetailTextures(ContainerFrame1)
    result.extensions = {}
    if C_AddOns and C_AddOns.GetNumAddOns then
        for index = 1, C_AddOns.GetNumAddOns() do
            local name = C_AddOns.GetAddOnName(index)
            if name and name:find("^ForeverButRetail_") then
                result.extensions[name] = C_AddOns.IsAddOnLoaded(index) and "loaded" or "off"
            end
        end
    end

    result.cpu = DescribeCPU()
    checks.encounterJournal = DescribeEncounterJournal()
    checks.lootCVars = DescribeLootCVars()

    for _, name in ipairs(FRAMES_TO_LOCATE) do
        result.frames[name] = DescribeFrame(name)
    end

    self.db.selftest = result
    if trigger ~= "logout" then
        self:Print(L["SelfTestDone"], #self.errorLog)
    end
    return result
end

-- SavedVariables are written right after PLAYER_LOGOUT (also on /reload), so a test run here
-- captures the current state with a single /reload.
local logoutOwner = {}
ns:RegisterEvent("PLAYER_LOGOUT", logoutOwner, function()
    if ns.db and ns:IsDevMode() then
        ns:SafeCall(ns.RunSelfTest, ns, "logout")
    end
end)

ns:RegisterSlashCommand("selftest", function()
    ns:RunSelfTest("manual")
end, "Help_SelfTest", true)

local selfTestOwner = {}
ns:RegisterEvent("PLAYER_LOGIN", selfTestOwner, function()
    ns:UnregisterEvent("PLAYER_LOGIN", selfTestOwner)
    C_Timer.After(LOGIN_DELAY, function()
        if ns:IsDevMode() then
            ns:SafeCall(ns.RunSelfTest, ns, "login")
        end
    end)
end)

-- "ForeverButRetail was blocked" popups name no function; the event does. Logged for the self-test,
-- with the frame under the mouse as a hint where it happened.
local function OnActionBlocked(_, event, blockedAddon, func)
    -- Extensions are add-ons of their own and are named instead of the base.
    if type(blockedAddon) ~= "string" or not (blockedAddon == addonName or blockedAddon:find("^ForeverButRetail_")) then
        return
    end
    local focus = GetMouseFoci and GetMouseFoci()[1]
    local focusName = focus and focus.GetDebugName and focus:GetDebugName() or "?"
    ns:LogError(("%s: %s (mouse: %s, combat: %s)"):format(event, tostring(func), tostring(focusName),
        tostring(InCombatLockdown())))
end

local blockedOwner = {}
ns:RegisterEvent("ADDON_ACTION_FORBIDDEN", blockedOwner, OnActionBlocked)
ns:RegisterEvent("ADDON_ACTION_BLOCKED", blockedOwner, OnActionBlocked)
