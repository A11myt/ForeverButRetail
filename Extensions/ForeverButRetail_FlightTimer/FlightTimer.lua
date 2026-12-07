local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Flight timer. There is no API for flight durations, so they are learned: the route comes from
-- TakeTaxiNode (hooked, called by the classic TaxiFrame and Blizzard_FlightMap alike), the flight
-- from UnitOnTaxi between PLAYER_CONTROL_LOST and PLAYER_CONTROL_GAINED. Durations are account-wide
-- ("from>to" = seconds); the running flight is kept per character so a /reload mid-air resumes.

local L = ns.L

local FlightTimer = ns:RegisterModule("FlightTimer", {
    defaults = {
        showBar = true,
        tooltip = true,
        moveLeaveButton = true, -- relocate the native "leave flight" button out of the action bars
        flights = {}, -- ["Origin>Destination"] = seconds
        routes = {}, -- ["Origin>Destination"] = { length, map } for estimates
    },
    charDefaults = {
        -- current = { from, to, start = GetServerTime() } while flying
    },
    options = {
        { type = "header", label = "FlightTimer_HeaderShow" },
        { key = "showBar", label = "FlightTimer_OptBar", tooltip = "FlightTimer_OptBarTip" },
        { key = "tooltip", label = "FlightTimer_OptTooltip", tooltip = "FlightTimer_OptTooltipTip" },
        { key = "moveLeaveButton", label = "FlightTimer_OptMoveLeave", tooltip = "FlightTimer_OptMoveLeaveTip" },
        { type = "header", label = "FlightTimer_HeaderData" },
        { type = "button", label = "FlightTimer_BtnClear", tooltip = "FlightTimer_BtnClearTip", confirm = true,
            func = function(m)
                wipe(m.db.flights)
                wipe(m.db.routes)
                ns:Print(L["FlightTimer_Cleared"])
            end },
    },
})

local BAR_MEDIA = "Interface\\AddOns\\ForeverButRetail\\Media\\Bars\\Rested"
local BAR_WIDTH, BAR_HEIGHT = 240, 16
local UPDATE_INTERVAL = 0.2
-- Shorter "flights" are aborted takeoffs or zone transfers, not routes worth remembering.
local MIN_DURATION = 5
-- Control is lost a moment before UnitOnTaxi turns true.
local START_CHECK_DELAY = 1

local pending -- { from, to } chosen at the flight master, until the flight starts
local bar

local function FormatTime(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    return ("%d:%02d"):format(math.floor(seconds / 60), seconds % 60)
end

local function RouteKey(from, to)
    return from .. ">" .. to
end

local function GetCurrentNodeName()
    for index = 1, NumTaxiNodes and NumTaxiNodes() or 0 do
        if TaxiNodeGetType(index) == "CURRENT" then
            return TaxiNodeName(index)
        end
    end
end

-- Estimates for unflown routes --------------------------------------------------------------------
-- Route length = sum of the hops on the flight map (normalized map units). Seconds per unit are
-- learned per flight map from the routes already flown there, so new routes count down too.

local function GetRouteLength(slot)
    if not (GetNumRoutes and TaxiGetNodeSlot and TaxiNodePosition) then
        return nil
    end
    local length = 0
    for hop = 1, GetNumRoutes(slot) or 0 do
        local sx, sy = TaxiNodePosition(TaxiGetNodeSlot(slot, hop, true))
        local dx, dy = TaxiNodePosition(TaxiGetNodeSlot(slot, hop, false))
        if not (sx and sy and dx and dy) then
            return nil
        end
        length = length + math.sqrt((dx - sx) ^ 2 + (dy - sy) ^ 2)
    end
    return length > 0 and length or nil
end

local function GetMapID()
    return GetTaxiMapID and GetTaxiMapID() or 0
end

-- Remembers the length of every known route from the current node (the flight map is open).
local function RecordLengths(self)
    local from = GetCurrentNodeName()
    if not from or ns:IsSecret(from) then
        return
    end
    local map = GetMapID()
    for slot = 1, NumTaxiNodes() do
        local to = TaxiNodeName(slot)
        local key = to and not ns:IsSecret(to) and RouteKey(from, to)
        if key and self.db.flights[key] and not self.db.routes[key] then
            local length = GetRouteLength(slot)
            if length then
                self.db.routes[key] = { length = length, map = map }
            end
        end
    end
end

local function GetSecondsPerUnit(self, map)
    local seconds, units = 0, 0
    for key, route in pairs(self.db.routes) do
        local duration = self.db.flights[key]
        if duration and route.map == map then
            seconds, units = seconds + duration, units + route.length
        end
    end
    return units > 0 and seconds / units or nil
end

-- Known time, the reverse route, or an estimate from the length. Second value: true if estimated.
function FlightTimer:GetDuration(from, to, length, map)
    local known = self.db.flights[RouteKey(from, to)]
    if known then
        return known, false
    end
    local reverse = self.db.flights[RouteKey(to, from)]
    if reverse then
        return reverse, true
    end
    local rate = length and GetSecondsPerUnit(self, map)
    if rate then
        return length * rate, true
    end
end

-- Bar ------------------------------------------------------------------------------------------

local function CreateBar()
    bar = CreateFrame("StatusBar", nil, UIParent)
    bar:SetSize(BAR_WIDTH, BAR_HEIGHT)
    -- Top centre, above Blizzard's toasts (EventToastManagerFrame starts at TOP -190).
    bar:SetPoint("TOP", UIParent, "TOP", 0, -110)
    bar:SetFrameStrata("MEDIUM")
    if not bar:SetStatusBarTexture(BAR_MEDIA) then
        bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        bar:SetStatusBarColor(0.25, 0.55, 1)
    end
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("TOPLEFT", -1, 1)
    background:SetPoint("BOTTOMRIGHT", 1, -1)
    background:SetColorTexture(0, 0, 0, 0.7)
    bar.destination = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.destination:SetPoint("LEFT", 6, 0)
    bar.destination:SetPoint("RIGHT", -50, 0)
    bar.destination:SetJustifyH("LEFT")
    bar.destination:SetWordWrap(false)
    bar.time = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.time:SetPoint("RIGHT", -6, 0)
    bar.elapsed = 0
    bar:SetScript("OnUpdate", function(self, elapsed)
        self.elapsed = self.elapsed + elapsed
        if self.elapsed >= UPDATE_INTERVAL then
            self.elapsed = 0
            FlightTimer:UpdateBar()
        end
    end)
    bar:Hide()
end

function FlightTimer:UpdateBar()
    local current = self.charDB.current
    if not (current and bar) then
        return
    end
    local flown = GetServerTime() - current.start
    local total, estimated = self:GetDuration(current.from, current.to, current.length, current.map)
    bar.destination:SetText("→ " .. current.to)
    if total then
        bar:SetMinMaxValues(0, total)
        bar:SetValue(math.min(flown, total))
        bar.time:SetText((estimated and "~" or "") .. FormatTime(total - flown))
    else
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(1)
        bar.time:SetText(FormatTime(flown))
        bar.destination:SetText("→ " .. current.to .. "  |cffaaaaaa(" .. L["FlightTimer_Learning"] .. ")|r")
    end
end

function FlightTimer:RefreshBar()
    local shown = self.enabled and self.db.showBar and self.charDB.current ~= nil
    if shown and not bar then
        CreateBar()
    end
    if bar then
        bar:SetShown(shown)
        if shown then
            self:UpdateBar()
        end
    end
end

-- Flight tracking ------------------------------------------------------------------------------

-- A route chosen at the flight master only counts for a flight that starts right after it – not for
-- a later quest/gossip flight that never goes through TakeTaxiNode.
local PENDING_SECONDS = 10
-- Landing is checked on a ticker too: PLAYER_CONTROL_GAINED can come while UnitOnTaxi is still true.
local LANDING_CHECK_INTERVAL = 1

local function OnTaxiTaken(slot)
    local from, to = GetCurrentNodeName(), TaxiNodeName(slot)
    if from and to and not ns:IsSecret(from) and not ns:IsSecret(to) then
        pending = { from = from, to = to, time = GetTime(), length = GetRouteLength(slot), map = GetMapID() }
    end
end

-- Early landing (vehicle leave button) or a login mid-flight: the measured time is not the route's.
local function MarkPartial()
    local current = FlightTimer.charDB and FlightTimer.charDB.current
    if current then
        current.partial = true
    end
end

local function FinishFlight(self)
    local current = self.charDB.current
    if not current then
        return
    end
    local duration = GetServerTime() - current.start
    local key = RouteKey(current.from, current.to)
    if duration >= MIN_DURATION and not current.partial then
        if not self.db.flights[key] then
            ns:Print(L["FlightTimer_Learned"], current.from, current.to, FormatTime(duration))
        end
        self.db.flights[key] = duration
        if current.length then
            self.db.routes[key] = { length = current.length, map = current.map }
        end
    end
    self.charDB.current = nil
    self:RefreshBar()
end

local landingTicker

local function StopLandingWatch()
    if landingTicker then
        landingTicker:Cancel()
        landingTicker = nil
    end
end

local function WatchLanding(self)
    if landingTicker then
        return
    end
    landingTicker = C_Timer.NewTicker(LANDING_CHECK_INTERVAL, function()
        if not (self.enabled and self.charDB.current) then
            StopLandingWatch()
        elseif not UnitOnTaxi("player") then
            StopLandingWatch()
            ns:SafeCall(FinishFlight, self)
        end
    end)
end

local function OnControlLost(self)
    if not pending then
        return
    end
    C_Timer.After(START_CHECK_DELAY, function()
        local route = pending
        if not (route and self.enabled) or GetTime() - route.time > PENDING_SECONDS then
            pending = nil
            return
        end
        if UnitOnTaxi("player") then
            pending = nil
            self.charDB.current = { from = route.from, to = route.to, start = GetServerTime(),
                length = route.length, map = route.map }
            self:RefreshBar()
            WatchLanding(self)
        end
    end)
end

local function OnControlGained(self)
    if self.charDB.current and not UnitOnTaxi("player") then
        StopLandingWatch()
        FinishFlight(self)
    end
end

-- After a /reload: resume the flight. After a login: still resumed for the bar, but the time is
-- not learned (it would include the time offline). Landed meanwhile: drop it.
local function OnEnteringWorld(self, _, isInitialLogin)
    local current = self.charDB.current
    if current then
        if not UnitOnTaxi("player") then
            self.charDB.current = nil
        else
            if isInitialLogin then
                current.partial = true
            end
            WatchLanding(self)
        end
    end
    self:RefreshBar()
end

-- Flight map tooltips: classic TaxiFrame (node buttons) and Retail's Blizzard_FlightMap (map pins).

local function AddTooltipLine(slot)
    if not (FlightTimer.enabled and FlightTimer.db.tooltip and slot) then
        return
    end
    local from, to = GetCurrentNodeName(), TaxiNodeName(slot)
    if not from or not to or ns:IsSecret(from) or ns:IsSecret(to) or from == to then
        return
    end
    local total, estimated = FlightTimer:GetDuration(from, to, GetRouteLength(slot), GetMapID())
    if total then
        local text = (estimated and "~" or "") .. FormatTime(total)
        GameTooltip:AddLine(L["FlightTimer_Tooltip"]:format(text), 0.4, 0.8, 1)
        GameTooltip:Show()
    end
end

-- Independent "get off early" button: shown whenever the player is on a taxi, regardless of whether a
-- flight is being timed (so it also shows after a mid-flight reload). Polled by a light 1s ticker.
local exitButton
local function EnsureExitButton()
    if exitButton then
        return exitButton
    end
    local b = CreateFrame("Button", nil, UIParent, "UIPanelButtonTemplate")
    b:SetSize(150, 24)
    b:SetFrameStrata("HIGH")
    b:SetPoint("TOP", UIParent, "TOP", 0, -132)
    b:SetText(L["FlightTimer_EarlyLanding"])
    b:SetScript("OnClick", function()
        if TaxiRequestEarlyLanding then
            TaxiRequestEarlyLanding()
        end
    end)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(L["FlightTimer_EarlyLandingTip"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:Hide()
    exitButton = b
    return b
end

-- Move Blizzard's native "leave flight" button (MainMenuBarVehicleLeaveButton) out of the action bars
-- into our flight UI zone (top centre, next to the "get off early" button) – but ONLY while on a taxi.
-- It is an Edit Mode system frame and also shows on real vehicles, so outside a taxi (and while Edit Mode
-- is open) its original anchors are put back (review 2026-11-28: it snapped back during Edit Mode and
-- Edit Mode could save our unnamed anchor). Only outside combat, position only – no override/reparent.
local savedLeavePoints

local function RestoreLeaveButton()
    local b = MainMenuBarVehicleLeaveButton
    if not (b and savedLeavePoints) or (InCombatLockdown and InCombatLockdown()) then
        return
    end
    b:ClearAllPoints()
    for _, p in ipairs(savedLeavePoints) do
        b:SetPoint(unpack(p))
    end
    savedLeavePoints = nil
end

local function RepositionLeaveButton()
    local b = MainMenuBarVehicleLeaveButton
    if not b or (InCombatLockdown and InCombatLockdown()) then
        return
    end
    local editMode = EditModeManagerFrame and EditModeManagerFrame.IsEditModeActive
        and EditModeManagerFrame:IsEditModeActive()
    local onTaxi = UnitOnTaxi and UnitOnTaxi("player")
    if not (FlightTimer.enabled and FlightTimer.db.moveLeaveButton and onTaxi) or editMode then
        RestoreLeaveButton()
        return
    end
    if not savedLeavePoints then
        savedLeavePoints = {}
        for i = 1, b:GetNumPoints() do
            savedLeavePoints[i] = { b:GetPoint(i) }
        end
    end
    local anchor = EnsureExitButton()
    b:ClearAllPoints()
    b:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
end
FlightTimer.RepositionLeaveButton = RepositionLeaveButton

function FlightTimer:RefreshExit()
    local b = EnsureExitButton()
    b:SetShown(self.enabled and TaxiRequestEarlyLanding ~= nil and UnitOnTaxi and UnitOnTaxi("player"))
    RepositionLeaveButton()
end

local function OnTaxiButtonEnter(button)
    if button and button.GetID then
        AddTooltipLine(button:GetID())
    end
end

-- TODO(verify): which zones open Blizzard_FlightMap instead of the TaxiFrame in Forever
-- (TAXIMAP_OPENED with uiMapSystem ~= Enum.UIMapSystem.Taxi).
local REACHABLE = Enum and Enum.FlightPathState and Enum.FlightPathState.Reachable or 1

local function OnFlightPinEnter(pin)
    local data = pin and pin.taxiNodeData
    if data and data.state == REACHABLE and data.slotIndex then
        AddTooltipLine(data.slotIndex)
    end
end

-- The pin template copies the mixin when a pin is created, so the hook must be in place before
-- the first flight map opens: right after Blizzard_FlightMap loads (load-on-demand).
local flightMapHooked = false

local function HookFlightMap()
    local mixin = FlightMap_FlightPointPinMixin
    if flightMapHooked or type(mixin) ~= "table" or type(mixin.OnMouseEnter) ~= "function" then
        return
    end
    flightMapHooked = true
    hooksecurefunc(mixin, "OnMouseEnter", function(pin)
        ns:SafeCall(OnFlightPinEnter, pin)
    end)
end

local hooked = false

function FlightTimer:OnEnable()
    if not hooked then
        hooked = true
        if TakeTaxiNode then
            hooksecurefunc("TakeTaxiNode", function(slot)
                ns:SafeCall(OnTaxiTaken, slot)
            end)
        end
        if TaxiRequestEarlyLanding then
            hooksecurefunc("TaxiRequestEarlyLanding", MarkPartial)
        end
        if TaxiNodeOnButtonEnter then
            hooksecurefunc("TaxiNodeOnButtonEnter", function(button)
                ns:SafeCall(OnTaxiButtonEnter, button)
            end)
        end
        -- Keep the native leave button in our flight UI zone whenever Blizzard shows it.
        if MainMenuBarVehicleLeaveButton and MainMenuBarVehicleLeaveButton.HookScript then
            MainMenuBarVehicleLeaveButton:HookScript("OnShow", function()
                ns:SafeCall(RepositionLeaveButton)
            end)
        end
    end
    HookFlightMap()
    ns:RegisterEvent("ADDON_LOADED", self, function(_, _, loaded)
        if loaded == "Blizzard_FlightMap" then
            HookFlightMap()
        end
    end)
    ns:RegisterEvent("PLAYER_CONTROL_LOST", self, OnControlLost)
    ns:RegisterEvent("PLAYER_CONTROL_GAINED", self, OnControlGained)
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnEnteringWorld)
    ns:RegisterEvent("TAXIMAP_OPENED", self, function(module)
        ns:SafeCall(RecordLengths, module)
    end)
    self:RefreshBar()
    self:RefreshExit()
    if C_Timer and C_Timer.NewTicker and not self.exitTicker then
        self.exitTicker = C_Timer.NewTicker(1, function() ns:SafeCall(self.RefreshExit, self) end)
    end
end

function FlightTimer:OnDisable()
    pending = nil
    StopLandingWatch()
    if self.exitTicker then
        self.exitTicker:Cancel()
        self.exitTicker = nil
    end
    self:RefreshBar()
    self:RefreshExit()
end

function FlightTimer:OnOptionChanged()
    self:RefreshBar()
    self:RefreshExit()
end
