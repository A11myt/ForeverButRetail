local addonName, ns = ...

-- Shared window factory for the suite's own panels (Statistics, MasterCraft, GearAdvisor …): one look
-- and cheap new windows. Centralises title, a portrait-style icon, the close button, ESC-to-close,
-- drag and strata. Built on BasicFrameTemplateWithInset (what the panels used before), so existing
-- content layouts stay valid.
--
--   local frame = ns:CreateWindow({ title = "...", width = 340, height = 400, icon = "texturePath" })
--   ns:AddWindowSection(frame, "Heading", x, y)   -- consistent gold section label, returns the fontstring

local TRACKING_BORDER = "Interface\\Minimap\\MiniMap-TrackingBorder"

function ns:CreateWindow(opts)
    opts = opts or {}
    ns._windowCount = (ns._windowCount or 0) + 1
    local frame = CreateFrame("Frame", "ForeverButRetailWindow" .. ns._windowCount, UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(opts.width or 340, opts.height or 400)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    -- ESC-to-close via UISpecialFrames (standard, taint-free). The old EnableKeyboard +
    -- SetPropagateKeyboardInput approach captured keyboard input and could hit ADDON_ACTION_BLOCKED.
    tinsert(UISpecialFrames, frame:GetName())
    if frame.TitleText then
        frame.TitleText:SetText(opts.title or "")
    end
    -- Wire the template's close button explicitly (its default hide did not fire in Forever).
    local close = frame.CloseButton or (frame:GetName() and _G[frame:GetName() .. "CloseButton"])
    if close then
        close:SetScript("OnClick", function() frame:Hide() end)
    end

    -- A small portrait icon in the title bar, like Retail windows.
    if opts.icon then
        local ring = frame:CreateTexture(nil, "OVERLAY")
        ring:SetSize(30, 30)
        ring:SetPoint("TOPLEFT", 4, 2)
        ring:SetTexture(TRACKING_BORDER)
        local icon = frame:CreateTexture(nil, "ARTWORK")
        icon:SetSize(18, 18)
        icon:SetPoint("CENTER", ring, "CENTER", 0, 1)
        icon:SetTexture(opts.icon)
        frame.Icon = icon
        -- Nudge the centred title so it clears the icon.
        if frame.TitleText then
            frame.TitleText:ClearAllPoints()
            frame.TitleText:SetPoint("TOP", 12, -5)
        end
    end

    -- Thin gold line under the title bar – a safe, additive touch (no layout change) that makes the
    -- plain template look more finished. The real metal frame needs a template switch (deferred).
    local divider = frame:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", 8, -23)
    divider:SetPoint("TOPRIGHT", -8, -23)
    divider:SetColorTexture(1, 0.82, 0, 0.35)

    frame:Hide()
    return frame
end

-- Consistent gold section heading inside a suite window. Returns the fontstring.
function ns:AddWindowSection(frame, text, x, y)
    local fs = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    fs:SetPoint("TOPLEFT", x or 16, y or -34)
    fs:SetText(text)
    fs:SetTextColor(1, 0.82, 0)
    return fs
end
