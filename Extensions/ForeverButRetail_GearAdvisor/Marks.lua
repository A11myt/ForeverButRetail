local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Green up-arrow on bag items that score higher than the equipped gear. One hook on Blizzard's
-- SetItemButtonQuality (the same entry point ItemLevel uses), which fires for every item button with
-- an item; only bag buttons get an arrow. We read the item link from the button's bag/slot – reliable
-- and never touches Blizzard's own overlays.

local GearAdvisor = ns:GetModule("GearAdvisor")

local FALLBACK_ARROW = "Interface\\Buttons\\UI-MicroStream-Green"

-- GetBagID is the ContainerFrameItemButtonMixin method on bag buttons; bank buttons have GetBankTabID.
local function IsBagButton(button)
    return ContainerFrameItemButtonMixin ~= nil and button.GetBagID ~= nil
        and button.GetBagID == ContainerFrameItemButtonMixin.GetBagID
end

local function GetArrow(button)
    if not button.gearAdvisorArrow then
        local arrow = button:CreateTexture(nil, "OVERLAY")
        arrow:SetSize(13, 13)
        arrow:SetPoint("TOPRIGHT", -2, -2)
        if not ns:SetRetailAtlas(arrow, "bags-greenarrow") then
            arrow:SetTexture(FALLBACK_ARROW)
            arrow:SetVertexColor(0.1, 1, 0.1)
        end
        button.gearAdvisorArrow = arrow
    end
    return button.gearAdvisorArrow
end

-- Buttons seen by the hook, so option/gear changes can redraw without calling Blizzard's updates.
local seen = setmetatable({}, { __mode = "k" })

local function UpdateButton(button)
    if not IsBagButton(button) then
        return
    end
    local show
    -- Suppress arrows while the window judges for another character (EvalIsPlayer false) – an arrow
    -- would then flag gear you can't equip now.
    if GearAdvisor.enabled and GearAdvisor.db.bags and GearAdvisor:EvalIsPlayer()
        and C_Container and C_Container.GetContainerItemLink then
        local bag, slot = button:GetBagID(), button:GetID()
        local link = bag and slot and C_Container.GetContainerItemLink(bag, slot)
        -- Only flag items the player can actually equip (right armour/weapon type, level, class).
        show = link and GearAdvisor:IsUpgrade(link) and GearAdvisor:IsUsable(bag, slot, link)
    end
    if show then
        GetArrow(button):Show()
    elseif button.gearAdvisorArrow then
        button.gearAdvisorArrow:Hide()
    end
end

local hooked = false

function GearAdvisor:InstallMarks()
    if hooked or not SetItemButtonQuality then
        return
    end
    hooked = true
    hooksecurefunc("SetItemButtonQuality", function(button)
        if button and button.GetBagID then
            seen[button] = true
            ns:SafeCall(UpdateButton, button)
        end
    end)
end

function GearAdvisor:RefreshMarks()
    for button in pairs(seen) do
        ns:SafeCall(UpdateButton, button)
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Character-pane flyout (Alt + hover a gear slot): our arrow plus the score gain against THAT slot.
-- Blizzard's own UpgradeIcon there only looks at item level; ours uses the spec's stat weights.
-- Hook on EquipmentFlyout_DisplayButton (Blizzard_FrameXML/Camelot/EquipmentFlyout.lua), read-only.
-- ---------------------------------------------------------------------------------------------------
local function FlyoutLink(button)
    local location = button.location
    if not (location and EquipmentManager_GetLocationData) then
        return nil
    end
    if EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION and location >= EQUIPMENTFLYOUT_FIRST_SPECIAL_LOCATION then
        return nil -- "leave slot empty" / "put in bag" buttons
    end
    local data = EquipmentManager_GetLocationData(location)
    if data and data.isBags and data.bag and data.slot and C_Container and C_Container.GetContainerItemLink then
        return C_Container.GetContainerItemLink(data.bag, data.slot)
    end
    return nil -- equipped items need no arrow
end

local function GetFlyoutGain(button)
    if not button.gearAdvisorGain then
        local text = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        text:SetPoint("BOTTOMRIGHT", -1, 2)
        text:SetTextColor(0.25, 1, 0.25)
        button.gearAdvisorGain = text
    end
    return button.gearAdvisorGain
end

local function UpdateFlyoutButton(button, paperDollItemSlot)
    local delta, isEmpty
    if GearAdvisor.enabled and GearAdvisor.db.bags and GearAdvisor:EvalIsPlayer() and paperDollItemSlot
        and paperDollItemSlot.GetID then
        -- Blizzard's item-level-only arrow (same green art) would contradict ours: hide it (cosmetic).
        if button.UpgradeIcon then
            button.UpgradeIcon:Hide()
        end
        local link = FlyoutLink(button)
        if link then
            delta, isEmpty = GearAdvisor:CompareToSlot(link, paperDollItemSlot:GetID())
        end
    end
    local minUpgrade = GearAdvisor.db.minUpgrade or 1
    if delta and (isEmpty or delta >= minUpgrade) then
        GetArrow(button):Show()
        local gain = GetFlyoutGain(button)
        gain:SetText(isEmpty and "" or ("+%d%%"):format(math.floor(delta + 0.5)))
        gain:Show()
    else
        if button.gearAdvisorArrow then
            button.gearAdvisorArrow:Hide()
        end
        if button.gearAdvisorGain then
            button.gearAdvisorGain:Hide()
        end
    end
end

-- ---------------------------------------------------------------------------------------------------
-- Slot pull-out arrows: Blizzard only shows them while the Equipment Manager sidebar is open
-- (PaperDollEquipmentManagerPane_OnShow → EquipmentFlyoutPopoutButton_ShowAll, OnHide → HideAll). With
-- the slotArrows option they stay visible whenever the character pane is up, so one click opens the
-- list of alternatives. We only Show() Blizzard's own (unprotected) popout buttons, nothing else.
-- ---------------------------------------------------------------------------------------------------
local SLOT_FRAMES = { "Head", "Neck", "Shoulder", "Back", "Chest", "Shirt", "Tabard", "Wrist", "Hands", "Waist",
    "Legs", "Feet", "Finger0", "Finger1", "Trinket0", "Trinket1", "MainHand", "SecondaryHand", "Ranged" }

local function ForEachPopout(func)
    for _, name in ipairs(SLOT_FRAMES) do
        local slot = _G["Character" .. name .. "Slot"]
        if slot and slot.popoutButton then
            func(slot.popoutButton)
        end
    end
end

function GearAdvisor:UpdateSlotArrows()
    if not (PaperDollFrame and PaperDollFrame:IsShown()) then
        return
    end
    if self.enabled and self.db.slotArrows then
        ForEachPopout(function(b) b:Show() end)
    elseif not (PaperDollFrame.EquipmentManagerPane and PaperDollFrame.EquipmentManagerPane:IsShown()) then
        ForEachPopout(function(b)
            if not b.flyoutLocked then
                b:Hide()
            end
        end)
    end
end

local popoutsHooked = false

function GearAdvisor:InstallSlotArrows()
    if popoutsHooked or not PaperDollFrame then
        return
    end
    popoutsHooked = true
    PaperDollFrame:HookScript("OnShow", function()
        ns:SafeCall(GearAdvisor.UpdateSlotArrows, GearAdvisor)
    end)
    -- Closing the Equipment Manager sidebar hides them all again: put ours back right after.
    if type(EquipmentFlyoutPopoutButton_HideAll) == "function" then
        hooksecurefunc("EquipmentFlyoutPopoutButton_HideAll", function()
            ns:SafeCall(GearAdvisor.UpdateSlotArrows, GearAdvisor)
        end)
    end
    self:UpdateSlotArrows()
end

local flyoutHooked = false

function GearAdvisor:InstallFlyoutMarks()
    if flyoutHooked or type(EquipmentFlyout_DisplayButton) ~= "function" then
        return
    end
    flyoutHooked = true
    hooksecurefunc("EquipmentFlyout_DisplayButton", function(button, paperDollItemSlot)
        ns:SafeCall(UpdateFlyoutButton, button, paperDollItemSlot)
    end)
end
