local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Small window: status, "Swap layer" (the click is the hardware event /who needs), cancel, host switch.

local L = ns.L
local LayerSwap = ns:GetModule("LayerSwap")

local TONES = {
    idle = { 0.8, 0.8, 0.8 },
    busy = { 1, 0.82, 0 },
    ok = { 0.3, 1, 0.3 },
    warn = { 1, 0.45, 0.3 },
}

local window

local function Refresh()
    if not (window and window:IsShown()) then
        return
    end
    local status = LayerSwap.status
    window.status:SetText(status.text)
    window.status:SetTextColor(unpack(TONES[status.tone] or TONES.idle))
    local swapping = LayerSwap:IsSwapping()
    window.swap:SetEnabled(not swapping and not IsInGroup())
    window.cancel:SetEnabled(swapping)
    window.host:SetChecked(LayerSwap.db.host)
    window.count:SetText(L["LayerSwap_Counts"]:format(LayerSwap.db.swaps, LayerSwap.db.hosted))
end

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["LayerSwap_Title"], width = 300, height = 190, icon = LayerSwap.ICON })

    frame.status = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    frame.status:SetPoint("TOPLEFT", 16, -34)
    frame.status:SetPoint("TOPRIGHT", -16, -34)
    frame.status:SetHeight(32)
    frame.status:SetJustifyH("CENTER")
    frame.status:SetWordWrap(true)

    frame.swap = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.swap:SetSize(150, 26)
    frame.swap:SetPoint("TOPLEFT", 16, -72)
    frame.swap:SetText(L["LayerSwap_BtnSwap"])
    frame.swap:SetScript("OnClick", function() LayerSwap:StartSwap() end)

    frame.cancel = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.cancel:SetSize(110, 26)
    frame.cancel:SetPoint("LEFT", frame.swap, "RIGHT", 8, 0)
    frame.cancel:SetText(L["LayerSwap_BtnCancel"])
    frame.cancel:SetScript("OnClick", function() LayerSwap:CancelSwap() end)

    frame.host = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    frame.host:SetSize(26, 26)
    frame.host:SetPoint("TOPLEFT", 14, -106)
    frame.host:SetScript("OnClick", function(self) LayerSwap:SetHosting(self:GetChecked()) end)
    frame.host:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["LayerSwap_OptHost"], 1, 1, 1)
        GameTooltip:AddLine(L["LayerSwap_OptHostTip"], nil, nil, nil, true)
        GameTooltip:Show()
    end)
    frame.host:SetScript("OnLeave", GameTooltip_Hide)
    local hostLabel = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    hostLabel:SetPoint("LEFT", frame.host, "RIGHT", 4, 0)
    hostLabel:SetText(L["LayerSwap_OptHost"])

    frame.count = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.count:SetPoint("TOPLEFT", 18, -138)

    frame.hint = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.hint:SetPoint("BOTTOMLEFT", 16, 12)
    frame.hint:SetPoint("BOTTOMRIGHT", -16, 12)
    frame.hint:SetJustifyH("LEFT")
    frame.hint:SetText(L["LayerSwap_WindowHint"])

    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:SetScript("OnEvent", function() ns:SafeCall(Refresh) end)
    return frame
end

function LayerSwap:RefreshWindow()
    ns:SafeCall(Refresh)
end

function LayerSwap:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        Refresh()
    end
end

function LayerSwap:HideWindow()
    if window then
        window:Hide()
    end
end
