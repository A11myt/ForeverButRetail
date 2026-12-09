local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Adjustable world map: scale, opacity and an optional drag-to-move. All done with SetScale/SetAlpha/
-- SetMovable on WorldMapFrame (no Blizzard function overwritten). If another map add-on is active
-- (Core/Compat.lua "worldmap"), we leave the map untouched. Movable is best effort – Blizzard re-centres
-- the map on open, so size/opacity/position are re-applied on WorldMapOnShow (MapUtilities.lua). Blizzard's
-- default anchor is remembered once, so disabling the module (or turning movable off) puts the map back.

local MapUtilities = ns:GetModule("MapUtilities")

local dragHooked = false

local function SaveAndStop()
    local frame = WorldMapFrame
    frame:StopMovingOrSizing()
    local point, _, relPoint, x, y = frame:GetPoint()
    MapUtilities.db.pos = { point = point, relPoint = relPoint, x = x, y = y }
end

local function RestoreDefault(frame)
    if MapUtilities.defaultPoint then
        frame:ClearAllPoints()
        frame:SetPoint(unpack(MapUtilities.defaultPoint))
    end
end

function MapUtilities:SetMapMovable(on)
    local frame = WorldMapFrame
    if not frame then
        return
    end
    frame:SetMovable(on and true or false)
    -- Only a title handle is safe to drag; never the whole frame (that would eat canvas clicks).
    local handle = frame.TitleContainer or frame.NavBar
    if not handle then
        return
    end
    self.dragHandle = handle
    if not dragHooked then
        dragHooked = true
        ns:HookScript(handle, "OnDragStart", function()
            if MapUtilities.enabled and MapUtilities.db.movable and WorldMapFrame:IsMovable() then
                WorldMapFrame:StartMoving()
            end
        end)
        ns:HookScript(handle, "OnDragStop", function()
            ns:SafeCall(SaveAndStop)
        end)
    end
    if on then
        handle:EnableMouse(true)
        handle:RegisterForDrag("LeftButton")
    else
        handle:RegisterForDrag()
    end
end

-- Custom position when movable + a saved point, otherwise Blizzard's default anchor.
function MapUtilities:RestorePos()
    local frame = WorldMapFrame
    if not frame then
        return
    end
    local pos = self.db.pos
    if self.db.movable and pos and pos.point then
        frame:ClearAllPoints()
        frame:SetPoint(pos.point, UIParent, pos.relPoint or pos.point, pos.x or 0, pos.y or 0)
    else
        RestoreDefault(frame)
    end
end

-- Blizzard's WorldMapMixin:OnShow registers the map with PlayerMovementFrameFader (min .5, max 1.0); its
-- OnUpdate lerps the alpha back to 1.0 whenever you move, wiping our opacity. Re-register the shown map
-- with our value as the "standing" alpha (same predicate as Blizzard: CVar mapFade, not under the mouse).
local function RegisterFader(frame, maxAlpha)
    local fader = PlayerMovementFrameFader
    if not (fader and fader.AddDeferredFrame and frame:IsShown()) then
        return
    end
    fader.AddDeferredFrame(frame, math.min(0.5, maxAlpha), maxAlpha, 0.5, function()
        return GetCVarBool("mapFade") and not frame:IsMouseOver()
    end)
end

-- Taint (BugGrabber 2026-12-02): every SetScale/SetPoint/fader call from add-on code taints the map's own
-- refresh, and quest pins acquired later in combat then hit ADDON_ACTION_BLOCKED (SetPassThroughButtons).
-- So the map is only touched when the player changed something from Blizzard's default, never in combat,
-- and only what was changed is undone.
local applied = { scale = false, alpha = false, moved = false }
local pendingCombat = false

local function AfterCombat(self)
    ns:UnregisterEvent("PLAYER_REGEN_ENABLED", self)
    pendingCombat = false
    if MapUtilities.enabled then
        MapUtilities:ApplyAdjust()
    else
        -- Switched off during combat: undo our changes now instead of leaving the map scaled until /reload.
        MapUtilities:ResetAdjust()
    end
end

function MapUtilities:ApplyAdjust()
    local frame = WorldMapFrame
    if not (self.enabled and frame) then
        return
    end
    -- Another map add-on owns the map: do not fight over it.
    if ns:GetConflict("worldmap") then
        return
    end
    if InCombatLockdown() then
        if not pendingCombat then
            pendingCombat = true
            ns:RegisterEvent("PLAYER_REGEN_ENABLED", applied, AfterCombat)
        end
        return
    end
    local scale = (self.db.scale or 100) / 100
    if scale ~= 1 or applied.scale then
        frame:SetScale(scale)
        applied.scale = scale ~= 1
    end
    local alpha = (self.db.opacity or 100) / 100
    if alpha ~= 1 or applied.alpha then
        frame:SetAlpha(alpha)
        RegisterFader(frame, alpha)
        applied.alpha = alpha ~= 1
    end
    if self.db.movable or applied.moved then
        -- Remember Blizzard's default anchor once, so we can put the map back later.
        if not self.defaultPoint and frame:GetNumPoints() > 0 then
            self.defaultPoint = { frame:GetPoint(1) }
        end
        self:SetMapMovable(self.db.movable)
        self:RestorePos()
        applied.moved = self.db.movable and true or false
    end
end

function MapUtilities:ResetAdjust()
    local frame = WorldMapFrame
    if not frame then
        return
    end
    if InCombatLockdown() then
        if not pendingCombat then
            pendingCombat = true
            ns:RegisterEvent("PLAYER_REGEN_ENABLED", applied, AfterCombat)
        end
        return
    end
    if applied.scale then
        frame:SetScale(1)
    end
    if applied.alpha then
        frame:SetAlpha(1)
        RegisterFader(frame, 1) -- Blizzard's own values (.5 / 1.0)
    end
    if applied.moved then
        frame:SetMovable(false)
        if self.dragHandle then
            self.dragHandle:RegisterForDrag()
        end
        RestoreDefault(frame)
    end
    applied.scale, applied.alpha, applied.moved = false, false, false
end
