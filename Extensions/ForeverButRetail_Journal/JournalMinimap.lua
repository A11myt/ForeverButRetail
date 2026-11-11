local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Small button at the minimap edge that opens the journal (base API ns:SetMinimapButtonShown).

local L = ns.L
local Journal = ns:GetModule("Journal")
local UI = Journal.UI

local DEFAULT_ANGLE = 200

local MINIMAP_BUTTON = {
    title = L["Journal_MinimapTitle"],
    lines = { L["Journal_MinimapClick"], L["Journal_MinimapDrag"] },
    onClick = function() Journal:ToggleWindow() end,
    setIcon = function(icon)
        if not UI.SetFile(icon, UI.PORTRAIT) then
            icon:SetTexture(UI.ICON_FALLBACK)
        end
    end,
    getAngle = function() return Journal.db.minimapAngle or DEFAULT_ANGLE end,
    setAngle = function(angle) Journal.db.minimapAngle = angle end,
}

function Journal:UpdateMinimapButton()
    ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton)
end
