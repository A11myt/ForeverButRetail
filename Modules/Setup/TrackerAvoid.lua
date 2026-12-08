local addonName, ns = ...

-- Keeps other addons' quest trackers clear of the vertical action bars on the right (user request
-- 2026-11-08: Questie's tracker covered MultiBarRight/MultiBarLeft). Questie's code is not touched:
-- after Questie places its frame (SetPoint, also after the user dragged it) or the frame resizes,
-- it is shifted left just enough when it overlaps a shown bar. A spot the user dragged it to that
-- does not overlap stays as it is. Never while it is being dragged or resized.

local Setup = ns:GetModule("Setup")

-- Frame names of supported trackers (Questie: TrackerBaseFrame.lua, "Questie_BaseFrame").
local TRACKERS = { "Questie_BaseFrame" }
local GAP = 8
-- Trackers are created after login and sometimes only when the first quest is tracked.
local FIND_DELAYS = { 2, 5, 10, 30 }

local function IsActive()
    return Setup.enabled and Setup.db.avoidBars
end

-- Left edge (screen pixels) of the shown right-side bars that vertically overlap top..bottom.
local function GetBarsLeft(top, bottom)
    local left
    for _, bar in ipairs({ MultiBarRight, MultiBarLeft }) do
        if bar and bar:IsVisible() and bar:GetLeft() then
            local scale = bar:GetEffectiveScale()
            local barTop, barBottom = bar:GetTop() * scale, bar:GetBottom() * scale
            if barTop > bottom and barBottom < top then
                local barLeft = bar:GetLeft() * scale
                left = left and math.min(left, barLeft) or barLeft
            end
        end
    end
    return left
end

-- Re-applies the tracker's own anchor (frame.comfyAnchor, captured from its SetPoint) shifted by
-- the overlap with the bars.
local function Adjust(frame)
    local anchor = frame.comfyAnchor
    -- Never while the user drags or resizes it (Questie sets isMoving/isSizing on the frame).
    if not anchor or frame.comfyAdjusting or frame.isMoving or frame.isSizing
        or (frame.IsDragging and frame:IsDragging()) then
        return
    end
    -- Questie's tracker holds secure quest-item buttons, so it is protected in combat
    -- (BugGrabber 2026-11-28: ClearAllPoints blocked). Retry once combat ends.
    if InCombatLockdown() and frame.IsProtected and frame:IsProtected() then
        ns:RunOutOfCombat(function() Adjust(frame) end, "trackerAvoid:" .. (frame:GetName() or "?"))
        return
    end
    frame.comfyAdjusting = true
    frame:ClearAllPoints()
    frame:SetPoint(unpack(anchor))
    if IsActive() and frame:IsShown() and frame:GetRight() then
        local scale = frame:GetEffectiveScale()
        local barsLeft = GetBarsLeft(frame:GetTop() * scale, frame:GetBottom() * scale)
        local overlap = barsLeft and (frame:GetRight() * scale + GAP - barsLeft)
        if overlap and overlap > 0 then
            local point, relativeTo, relativePoint, x, y = unpack(anchor)
            frame:ClearAllPoints()
            frame:SetPoint(point, relativeTo, relativePoint, (x or 0) - overlap / scale, y or 0)
        end
    end
    frame.comfyAdjusting = false
end

local function Watch(frame)
    if frame.comfyAvoidHooked then
        return
    end
    frame.comfyAvoidHooked = true
    frame.comfyAnchor = { frame:GetPoint(1) }
    ns:Hook(frame, "SetPoint", function(self, ...)
        if not self.comfyAdjusting then
            self.comfyAnchor = { ... }
            Adjust(self)
        end
    end)
    ns:HookScript(frame, "OnSizeChanged", Adjust)
    ns:HookScript(frame, "OnShow", Adjust)
    Adjust(frame)
end

local function FindTrackers()
    for _, name in ipairs(TRACKERS) do
        local frame = _G[name]
        if frame and frame.GetPoint and frame:GetPoint(1) then
            Watch(frame)
        end
    end
end

function Setup:AdjustTrackers()
    for _, name in ipairs(TRACKERS) do
        local frame = _G[name]
        if frame and frame.comfyAvoidHooked then
            Adjust(frame)
        end
    end
end

-- Called from Setup:OnEnable.
function Setup:EnableTrackerAvoid()
    for _, delay in ipairs(FIND_DELAYS) do
        C_Timer.After(delay, function()
            if Setup.enabled then
                FindTrackers()
            end
        end)
    end
    -- Bars shown/hidden (Edit Mode, settings): re-check.
    for _, bar in ipairs({ MultiBarRight, MultiBarLeft }) do
        if bar and not bar.comfyAvoidHooked then
            bar.comfyAvoidHooked = true
            ns:HookScript(bar, "OnShow", function() Setup:AdjustTrackers() end)
            ns:HookScript(bar, "OnHide", function() Setup:AdjustTrackers() end)
        end
    end
end
