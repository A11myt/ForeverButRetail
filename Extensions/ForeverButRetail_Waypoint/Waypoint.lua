local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Retail-like on-screen arrow that points to whatever the player is super-tracking (a map pin, a
-- user waypoint, a corpse ...). Two ways to find the direction, both verified against blizzard-ui:
--
--  1) Preferred: Blizzard spawns a navigation frame at the target's screen position
--     (C_Navigation.GetFrame(), fired by NAVIGATION_FRAME_CREATED). The arrow then points from the
--     screen center toward that frame – exactly like Blizzard's own SuperTrackedFrame
--     (Blizzard_QuestNavigation/SuperTrackedFrame.lua:143 UpdateArrow). Distance comes straight from
--     C_Navigation.GetDistance(). This needs no player-facing math.
--
--  2) Fallback: if the engine never makes a nav frame (some tracking types in Forever), and the
--     target is a user map waypoint, the direction is built from the map-position delta
--     (C_Map.GetUserWaypointPositionForMap vs. C_Map.GetPlayerMapPosition) turned by the player's
--     facing (GetPlayerFacing). Arbitrary map pins expose no position, so only the waypoint case is
--     covered by the fallback – documented in the report.
--
-- The frame is our own, unprotected region: moving/showing it in combat is allowed.

local L = ns.L

local Waypoint = ns:RegisterModule("Waypoint", {
    -- Opt-in: guide addons (RestedXP) and Blizzard's own nav arrow already point the way; a second
    -- arrow on screen is clutter (user 2026-11-29: "der Pfeil ist unnötig").
    defaultEnabled = false,
    defaults = {
        showArrow = true,
        showDistance = true,
        locked = true,
        point = "TOP",       -- stored anchor of the arrow frame
        relPoint = "TOP",
        x = 0,
        y = -140,
    },
    options = {
        { type = "header", label = "Waypoint_HeaderArrow" },
        { key = "showArrow", label = "Waypoint_OptShow", tooltip = "Waypoint_OptShowTip" },
        { key = "showDistance", label = "Waypoint_OptDistance", tooltip = "Waypoint_OptDistanceTip", parent = "showArrow" },
        { type = "header", label = "Waypoint_HeaderPosition" },
        { key = "locked", label = "Waypoint_OptLocked", tooltip = "Waypoint_OptLockedTip", parent = "showArrow" },
        { type = "button", label = "Waypoint_OptReset", tooltip = "Waypoint_OptResetTip",
            func = function() ns:RunSlashCommand("waypoint", "reset") end },
    },
})

-- Installs from before the opt-in switch still have enabled = true saved: turn it off once. Turning it
-- back on in the options afterwards sticks (the flag stays set).
function Waypoint:OnInitialize()
    if not self.db.optInMigrated then
        self.db.optInMigrated = true
        self.db.enabled = false
    end
end

-- Throttle for the direction/distance lookup; the drawn rotation eases toward it every frame, so the
-- arrow turns smoothly instead of stepping.
local UPDATE_INTERVAL = 0.05
local TURN_SPEED = 12 -- easing factor per second (higher = snappier)

-- Arrow art. First choice: our own 128px arrow + glow (tools/make-textures.ps1 → base Media\Waypoint).
-- The nav-arrow atlas is only 22x18 and went blurry/stretched (user 2026-11-29: "mehr HD"); the Retail
-- tutorial arrow npe_arrowup is missing in the Forever client (drew invisible, 2026-11-30). Then the
-- client atlas, then the old Vanilla file as last resort.
local HD_ARROW = "Interface\\AddOns\\ForeverButRetail\\Media\\Waypoint\\Arrow"
local HD_GLOW = "Interface\\AddOns\\ForeverButRetail\\Media\\Waypoint\\Glow"
local ARROW_ATLAS = "Navigation-Tracked-Arrow"
local ARROW_FILE = "Interface\\Minimap\\Minimap-DeadArrow" -- TODO(verify): ships in Forever client
local ARROW_SIZE = 56

-- GetPlayerFacing() returns radians, 0 = north, increasing counter-clockwise.
local PI2 = math.pi * 2

local frame            -- our arrow frame (created lazily, out of combat is not required)
-- OnUpdate runs on a separate, always-shown driver: a hidden frame gets no OnUpdate, so the arrow
-- frame could never show itself again once hidden.
local driver
local accumulated = 0

-- IN_GAME_NAVIGATION_RANGE is a Blizzard global format string ("%s yd"); fall back if missing.
local function FormatDistance(distance)
    local rounded = (Round and Round(distance)) or math.floor(distance + 0.5)
    local text
    if rounded < 1000 then
        text = tostring(rounded)
    elseif AbbreviateNumbers then
        text = AbbreviateNumbers(rounded)
    else
        text = tostring(rounded)
    end
    if IN_GAME_NAVIGATION_RANGE then
        return IN_GAME_NAVIGATION_RANGE:format(text)
    end
    return text .. " yd"
end

-- Angle (radians) of the vector (x,y) measured from the UP vector (0,1), clockwise-positive to match
-- SetRotation, which rotates clockwise for positive values. Mirrors Blizzard's UpdateArrow:
-- SetRotation(-angleFromUp).
local function RotationFromScreenVector(x, y)
    if x == 0 and y == 0 then
        return 0
    end
    -- Verified helper: Blizzard_SharedXML/Vector2D.lua:43.
    local angle = Vector2D_CalculateAngleBetween(x, y, 0, 1)
    return -angle
end

-- Direction to the destination using the native navigation frame (preferred path).
-- Returns a rotation for the arrow, or nil if no nav frame exists.
local function RotationFromNavFrame()
    if not (C_Navigation and C_Navigation.GetFrame) then
        return nil
    end
    -- Blizzard's SuperTrackedFrame checks this too: otherwise the nav frame keeps a stale position.
    if C_Navigation.HasValidScreenPosition and not C_Navigation.HasValidScreenPosition() then
        return nil
    end
    local navFrame = C_Navigation.GetFrame() -- TODO(verify): returns a frame in Forever
    if not navFrame or not navFrame.GetCenter then
        return nil
    end
    local navX, navY = navFrame:GetCenter()
    if not WorldFrame then
        return nil
    end
    -- Not "WorldFrame and WorldFrame:GetCenter()": an and-expression keeps only the first return value.
    local centerX, centerY = WorldFrame:GetCenter()
    if not (navX and navY and centerX and centerY) then
        return nil
    end
    -- Same space as the nav frame (Blizzard's SuperTrackedFrame divides by the UI scale too).
    local scale = UIParent:GetEffectiveScale()
    centerX, centerY = centerX / scale, centerY / scale
    return RotationFromScreenVector(navX - centerX, navY - centerY)
end

-- Map size in yards (maps aren't square: a raw map-coordinate delta would skew the direction).
local mapSize = {}
local function MapSizeYards(mapID)
    local cached = mapSize[mapID]
    if cached == nil then
        cached = false
        if C_Map.GetWorldPosFromMapPos and CreateVector2D then
            local _, a = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
            local _, b = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 1))
            if a and b then
                local ax, ay = a:GetXY()
                local bx, by = b:GetXY()
                -- World x runs north, world y runs west: map width = world y span, height = world x span.
                local w, h = math.abs(ay - by), math.abs(ax - bx)
                if w > 0 and h > 0 then
                    cached = { w = w, h = h }
                end
            end
        end
        mapSize[mapID] = cached
    end
    return cached or nil
end

-- Fallback: user map waypoint direction from the map-position delta, turned by player facing.
-- Works only for a user waypoint (arbitrary pins expose no position in Forever).
local function RotationFromUserWaypoint()
    if not (C_SuperTrack and C_SuperTrack.IsSuperTrackingUserWaypoint
        and C_SuperTrack.IsSuperTrackingUserWaypoint()) then
        return nil
    end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if not facing then
        return nil -- indoors / restricted
    end
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not mapID then
        return nil
    end
    local playerPos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    local targetPos = C_Map.GetUserWaypointPositionForMap and C_Map.GetUserWaypointPositionForMap(mapID)
    if not (playerPos and targetPos) then
        return nil
    end
    local px, py = playerPos:GetXY()
    local tx, ty = targetPos:GetXY()
    if not (px and tx) then
        return nil
    end
    -- Map coordinates grow down (y) and right (x). World-north is up on the map, so the heading to
    -- the target in world space is atan2(dx, -dy): 0 = north, increasing clockwise (east).
    -- Maps are not square: scale the delta to yards, else the arrow is off on 3:2 zone maps.
    local dx, dy = tx - px, ty - py
    local size = MapSizeYards(mapID)
    if size then
        dx, dy = dx * size.w, dy * size.h
    end
    if dx == 0 and dy == 0 then
        return 0
    end
    local targetHeading = math.atan2(dx, -dy)
    -- facing: 0 = north, grows counter-clockwise. Arrow rotation is clockwise-positive and relative
    -- to where the player looks: rotate the world heading by the player's facing.
    -- SetRotation turns counter-clockwise for positive values, so negate (as SuperTrackedFrame does).
    return -((targetHeading + facing) % PI2)
end

-- Rotation + distance (yards, or nil) from the player to a point on the player's current map.
local function RotationToMapPoint(mapID, tx, ty)
    local facing = GetPlayerFacing and GetPlayerFacing()
    local pos = facing and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos or ns:IsSecret(pos) then
        return nil
    end
    local px, py = pos:GetXY()
    if not px or ns:IsSecret(px) then
        return nil
    end
    local dx, dy = tx - px, ty - py
    local size = MapSizeYards(mapID)
    local distance
    if size then
        dx, dy = dx * size.w, dy * size.h
        distance = math.sqrt(dx * dx + dy * dy)
    end
    if dx == 0 and dy == 0 then
        return 0, distance
    end
    -- Same convention as RotationFromUserWaypoint below.
    return -((math.atan2(dx, -dy) + facing) % PI2), distance
end

-- The engine's next intermediate stop (zone exit, cave/building entrance …) on the way to whatever is
-- super-tracked – what Retail's world map shows as the waypoint pin (SuperTrackWaypointDataProvider).
-- Returns mapID, x, y, description or nil. TODO(verify): whether Forever's server fills these in.
local function NextWaypoint()
    if not (C_Navigation and C_Navigation.GetNextWaypointForMap and C_Map and C_Map.GetBestMapForUnit) then
        return nil
    end
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID or ns:IsSecret(mapID) then
        return nil
    end
    local ok, x, y, text = pcall(C_Navigation.GetNextWaypointForMap, mapID)
    if not ok or type(x) ~= "number" or type(y) ~= "number" or ns:IsSecret(x) or ns:IsSecret(y) then
        return nil
    end
    if text and ns:IsSecret(text) then
        text = nil
    end
    return mapID, x, y, text
end

-- Human-readable name of whatever is super-tracked, so the player knows where the arrow leads.
local function SafeText(v)
    if type(v) == "string" and v ~= "" and not ns:IsSecret(v) then
        return v
    end
    return nil
end

local function QuestTitle(questID)
    if questID and not ns:IsSecret(questID) and C_QuestLog and C_QuestLog.GetTitleForQuestID then
        return SafeText(C_QuestLog.GetTitleForQuestID(questID))
    end
    return nil
end

local function TargetLabel()
    local st = C_SuperTrack
    if st.IsSuperTrackingCorpse and st.IsSuperTrackingCorpse() then
        return L["Waypoint_TargetCorpse"]
    end
    if st.IsSuperTrackingUserWaypoint and st.IsSuperTrackingUserWaypoint() then
        local point = C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
        local info = point and point.uiMapID and C_Map.GetMapInfo and C_Map.GetMapInfo(point.uiMapID)
        local pos = point and point.position
        local zone = info and SafeText(info.name)
        if zone and pos then
            local x, y = pos:GetXY()
            return L["Waypoint_TargetPin"]:format(zone, x * 100, y * 100)
        end
        return L["Waypoint_TargetPinPlain"]
    end
    if st.IsSuperTrackingQuest and st.IsSuperTrackingQuest() then
        local title = QuestTitle(st.GetSuperTrackedQuestID and st.GetSuperTrackedQuestID())
        if title then
            return L["Waypoint_TargetQuest"]:format(title)
        end
    end
    local vignette = st.GetSuperTrackedVignette and st.GetSuperTrackedVignette()
    if vignette and not ns:IsSecret(vignette) and C_VignetteInfo and C_VignetteInfo.GetVignetteInfo then
        local info = C_VignetteInfo.GetVignetteInfo(vignette)
        local name = info and SafeText(info.name)
        if name then
            return name
        end
    end
    if st.IsSuperTrackingMapPin and st.IsSuperTrackingMapPin() and st.GetSuperTrackedMapPin then
        local pinType, id = st.GetSuperTrackedMapPin()
        if pinType == 1 then -- Enum.SuperTrackingMapPinType.QuestOffer: id is the questID
            local title = QuestTitle(id)
            if title then
                return L["Waypoint_TargetQuest"]:format(title)
            end
        elseif pinType == 0 and id and C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIInfo then -- AreaPOI
            local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
            local info = C_AreaPoiInfo.GetAreaPOIInfo(mapID, id)
            local name = info and SafeText(info.name)
            if name then
                return name
            end
        elseif pinType == 2 then -- TaxiNode
            return L["Waypoint_TargetTaxi"]
        end
    end
    if st.GetSuperTrackedItemName then
        local name = SafeText((st.GetSuperTrackedItemName()))
        if name then
            return name
        end
    end
    return nil
end

local function CurrentDistance()
    if C_Navigation and C_Navigation.GetDistance then
        local ok, d = pcall(C_Navigation.GetDistance)
        if ok and type(d) == "number" and d > 0 then
            return d
        end
    end
    return nil
end

local function ApplyPosition()
    local db = Waypoint.db
    frame:ClearAllPoints()
    frame:SetPoint(db.point or "TOP", UIParent, db.relPoint or "TOP", db.x or 0, db.y or -140)
end

local function OnDragStop(self)
    self:StopMovingOrSizing()
    local db = Waypoint.db
    local point, _, relPoint, x, y = self:GetPoint()
    db.point, db.relPoint, db.x, db.y = point, relPoint, x, y
end

local function OnDragStart(self)
    if not Waypoint.db.locked then
        self:StartMoving()
    end
end

local function EnsureFrame()
    if frame then
        return frame
    end
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(ARROW_SIZE, ARROW_SIZE + 16)
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:EnableMouse(false) -- enabled only while unlocked
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", OnDragStart)
    frame:SetScript("OnDragStop", OnDragStop)

    local arrow = frame:CreateTexture(nil, "ARTWORK")
    arrow:SetPoint("TOP")
    arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
    local hd = arrow:SetTexture(HD_ARROW)
    if not hd then
        -- Fallbacks: client nav-arrow atlas, then the Vanilla arrow file. GetAtlasInfo check is defensive.
        local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ARROW_ATLAS)
        if info then
            arrow:SetAtlas(ARROW_ATLAS, false)
        else
            arrow:SetTexture(ARROW_FILE)
        end
    end
    frame.arrow = arrow

    -- Soft pulsing glow behind the HD arrow (same sprite sheet, additive).
    if hd then
        local glow = frame:CreateTexture(nil, "BACKGROUND")
        glow:SetPoint("CENTER", arrow)
        glow:SetSize(ARROW_SIZE, ARROW_SIZE)
        if glow:SetTexture(HD_GLOW) then
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(1, 0.8, 0.25)
            local pulse = glow:CreateAnimationGroup()
            pulse:SetLooping("BOUNCE")
            local fade = pulse:CreateAnimation("Alpha")
            fade:SetFromAlpha(0.35)
            fade:SetToAlpha(0.9)
            fade:SetDuration(0.9)
            fade:SetSmoothing("IN_OUT")
            pulse:Play()
            frame.glow = glow
        else
            glow:Hide()
        end
    end

    local text = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    text:SetPoint("TOP", arrow, "BOTTOM", 0, -2)
    local font, size = text:GetFont()
    if font then
        text:SetFont(font, size or 16, "OUTLINE")
    end
    text:SetShadowOffset(1, -1)
    frame.text = text

    -- Where the arrow leads (quest title, map pin with zone + coords, rare …).
    local target = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    target:SetPoint("TOP", text, "BOTTOM", 0, -2)
    target:SetWidth(260)
    target:SetShadowOffset(1, -1)
    target:Hide()
    frame.target = target

    -- Name of the intermediate stop ("Höhleneingang" …) when the route goes via one.
    local stop = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    stop:SetPoint("TOP", target, "BOTTOM", 0, -2)
    stop:SetTextColor(0.6, 0.85, 1)
    stop:SetWidth(220)
    stop:Hide()
    frame.stop = stop

    ApplyPosition()
    frame:Hide()
    return frame
end

-- The arrow is unlocked only so it can be dragged; mouse stays off while locked so it never blocks
-- the world beneath it.
local function UpdateMouse()
    if frame then
        frame:EnableMouse(not Waypoint.db.locked)
    end
end

local function HideArrow()
    if frame then
        frame:Hide()
    end
end

-- Drawn rotation, eased every frame toward the measured target along the shortest way round.
local shownRotation, targetRotation

local function SetArrowRotation(r)
    frame.arrow:SetRotation(r)
    if frame.glow then
        frame.glow:SetRotation(r)
    end
end

local function EaseRotation(elapsed)
    if not (targetRotation and frame and frame:IsShown()) then
        return
    end
    if not shownRotation then
        shownRotation = targetRotation
    else
        local diff = (targetRotation - shownRotation + math.pi) % PI2 - math.pi
        shownRotation = shownRotation + diff * math.min(1, elapsed * TURN_SPEED)
    end
    SetArrowRotation(shownRotation)
end

local function Tick(_, elapsed)
    EaseRotation(elapsed)
    accumulated = accumulated + elapsed
    if accumulated < UPDATE_INTERVAL then
        return
    end
    accumulated = 0

    local db = Waypoint.db
    if not db.showArrow then
        HideArrow()
        return
    end
    if not (C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything
        and C_SuperTrack.IsSuperTrackingAnything()) then
        HideArrow()
        return
    end

    -- First the next stop on the way (exit/entrance), not the straight line to the final target.
    local rotation, distance, stopText
    local wpMap, wx, wy, wtext = NextWaypoint()
    if wpMap then
        rotation, distance = RotationToMapPoint(wpMap, wx, wy)
        stopText = rotation and wtext
        if rotation and not distance then
            distance = CurrentDistance() -- map without a yard size (city, instance)
        end
    end
    if rotation == nil then
        rotation = RotationFromNavFrame()
        distance = CurrentDistance()
    end
    if rotation == nil then
        rotation = RotationFromUserWaypoint()
    end
    if rotation == nil then
        -- Tracking something, but no direction available (e.g. a pin with no nav frame indoors).
        HideArrow()
        return
    end

    if not frame:IsShown() then
        shownRotation = nil -- reappearing: snap to the new direction instead of sweeping round
    end
    targetRotation = rotation
    if not shownRotation then
        shownRotation = rotation
        SetArrowRotation(rotation)
    end

    local label = TargetLabel()
    if label then
        frame.target:SetText(label)
        frame.target:Show()
    else
        frame.target:SetText("")
        frame.target:Hide()
    end

    if stopText and stopText ~= "" then
        frame.stop:SetText(L["Waypoint_Via"]:format(stopText))
        frame.stop:Show()
    else
        frame.stop:Hide()
    end

    if db.showDistance then
        if distance then
            frame.text:SetText(FormatDistance(distance))
            frame.text:Show()
        else
            frame.text:Hide()
        end
    else
        frame.text:Hide()
    end

    frame:Show()
end

function Waypoint:OnEnable()
    if not (C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything) then
        return -- no super-tracking in this client; nothing to point at
    end
    EnsureFrame()
    UpdateMouse()
    accumulated = UPDATE_INTERVAL -- update on the first tick
    driver = driver or CreateFrame("Frame")
    ns:SetScript(driver, "OnUpdate", Tick)
    driver:Show()

    ns:RegisterSlashCommand("waypoint", function(args)
        if args == "reset" then
            local db = self.db
            db.point, db.relPoint, db.x, db.y = "TOP", "TOP", 0, -140
            if frame then
                ApplyPosition()
            end
            ns:Print(L["Waypoint_Reset"])
        elseif args == "check" then
            -- What the client reports for routing: does Forever deliver intermediate stops at all?
            local mapID, x, y, text = NextWaypoint()
            local tracking = C_SuperTrack and C_SuperTrack.IsSuperTrackingAnything
                and C_SuperTrack.IsSuperTrackingAnything()
            ns:Print(L["Waypoint_Check"]:format(tostring(tracking),
                mapID and ("%d: %.3f, %.3f %s"):format(mapID, x, y, text or "") or "nil",
                tostring(CurrentDistance())))
        else
            local db = self.db
            db.locked = not db.locked
            UpdateMouse()
            if not db.locked then
                ns:Print(L["Waypoint_Dragging"])
            end
        end
    end)
end

function Waypoint:OnDisable()
    if driver then
        ns:SetScript(driver, "OnUpdate", nil)
    end
    if frame then
        frame:Hide()
    end
end

function Waypoint:OnOptionChanged(key)
    if key == "locked" then
        UpdateMouse()
    elseif key == "showArrow" and not self.db.showArrow then
        HideArrow()
    end
end
