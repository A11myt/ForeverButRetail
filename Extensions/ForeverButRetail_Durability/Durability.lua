local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Durability / repair warning (Retail comfort). It only warns and shows – it never repairs
-- (that is the Merchant extension's job). Overall durability is summed over the 18 equipment
-- slots via GetInventoryItemDurability(slotID). The low-durability warning fires once per
-- crossing (hysteresis: it re-arms only after repairing back above threshold + buffer). At a
-- merchant that can repair, a reminder shows the full repair cost. An optional small movable
-- window shows the current percentage.

local L = ns.L

local Durability = ns:RegisterModule("Durability", {
    defaults = {
        warn = true,
        sound = true,
        threshold = 20,
        repairReminder = true,
        showDisplay = false,
        -- Saved position of the optional display window.
        point = "CENTER", x = 0, y = 0,
    },
    options = {
        { type = "header", label = "Durability_HeaderWarn" },
        { key = "warn", label = "Durability_OptWarn", tooltip = "Durability_OptWarnTip" },
        { key = "sound", label = "Durability_OptSound", tooltip = "Durability_OptSoundTip", parent = "warn" },
        { type = "slider", key = "threshold", label = "Durability_OptThreshold", tooltip = "Durability_OptThresholdTip",
            min = 5, max = 50, step = 5, format = "Durability_SliderPercent", parent = "warn" },
        { key = "repairReminder", label = "Durability_OptRepairReminder", tooltip = "Durability_OptRepairReminderTip" },
        { type = "header", label = "Durability_HeaderDisplay" },
        { key = "showDisplay", label = "Durability_OptShow", tooltip = "Durability_OptShowTip" },
    },
})

-- Equipment slots that can hold a repairable item (1 = head … 18 = ranged). Slots without an item
-- or without durability simply return nil and are skipped.
local FIRST_SLOT, LAST_SLOT = 1, 18
-- Urgent second threshold: a more insistent warning below this.
local URGENT_THRESHOLD = 10
-- Hysteresis buffer: the warning re-arms only once durability climbs this far above the threshold
-- again, so repeated small UPDATE_INVENTORY_DURABILITY ticks near the line do not spam.
local REARM_BUFFER = 5
-- Remind to repair at a merchant when worn below this.
local REPAIR_REMINDER_BELOW = 50

-- SOUNDKIT constants verified in Blizzard_SharedXML/Mainline/SoundKitConstants.lua.
local SOUND_WARN = SOUNDKIT and SOUNDKIT.RAID_WARNING
local SOUND_URGENT = SOUNDKIT and (SOUNDKIT.ALARM_CLOCK_WARNING_3 or SOUNDKIT.RAID_WARNING)

-- true once a warning has fired for the current low spell; cleared again after re-arming.
local warned = false
-- Cached overall percentage (0–100) and whether any gear has durability at all.
local currentPercent = 100
local lowestPercent = 100
local hasDurability = false
local display

-- Durability ------------------------------------------------------------------------------------

-- Overall durability in percent (0–100). Returns nil if nothing equipped has durability (fresh
-- character, naked), so callers can skip warnings/display instead of reading "0%".
-- Second return: the most worn single item in percent. One broken weapon among ten intact items still
-- reads ~90% overall, so the warning looks at the worst item too (like Blizzard's armour figure).
local function CalcPercent()
    local current, max = 0, 0
    local lowest = 100
    for slot = FIRST_SLOT, LAST_SLOT do
        local dur, maxDur = GetInventoryItemDurability(slot)
        if dur and maxDur and maxDur > 0 then
            current = current + dur
            max = max + maxDur
            lowest = math.min(lowest, math.floor((dur / maxDur) * 100 + 0.5))
        end
    end
    if max <= 0 then
        return nil
    end
    return math.floor((current / max) * 100 + 0.5), lowest
end

-- Display window ---------------------------------------------------------------------------------

local function PercentColor(percent)
    if percent <= 20 then
        return 0.9, 0.2, 0.2
    elseif percent <= 50 then
        return 0.95, 0.8, 0.2
    end
    return 0.3, 0.9, 0.3
end

local function SavePosition()
    local point, _, _, x, y = display:GetPoint()
    local db = Durability.db
    db.point, db.x, db.y = point, math.floor(x + 0.5), math.floor(y + 0.5)
end

local function EnsureDisplay()
    if display then
        return display
    end
    local db = Durability.db
    display = CreateFrame("Frame", "ForeverButRetailDurabilityDisplay", UIParent, "BackdropTemplate")
    display:SetSize(130, 24)
    display:SetFrameStrata("MEDIUM")
    display:SetClampedToScreen(true)
    display:SetPoint(db.point or "CENTER", UIParent, db.point or "CENTER", db.x or 0, db.y or 0)
    display:SetMovable(true)
    display:EnableMouse(true)
    display:RegisterForDrag("LeftButton")
    display:SetScript("OnDragStart", display.StartMoving)
    display:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing()
        SavePosition()
    end)
    if display.SetBackdrop then
        display:SetBackdrop({
            bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            tile = true, tileSize = 16, edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        display:SetBackdropColor(0, 0, 0, 0.6)
        display:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.8)
    end
    local text = display:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("CENTER")
    display.Text = text
    return display
end

local function UpdateDisplay()
    local db = Durability.db
    if not (db.showDisplay and hasDurability) then
        if display then
            display:Hide()
        end
        return
    end
    local frame = EnsureDisplay()
    frame.Text:SetText(L["Durability_DisplayText"]:format(currentPercent))
    frame.Text:SetTextColor(PercentColor(currentPercent))
    frame:Show()
end

-- Warning ---------------------------------------------------------------------------------------

local function CheckWarning()
    local db = Durability.db
    if not (db.warn and hasDurability) then
        return
    end
    local threshold = db.threshold or 20
    local worst = math.min(currentPercent, lowestPercent)
    if worst <= threshold then
        if not warned then
            warned = true
            local urgent = worst <= URGENT_THRESHOLD
            if lowestPercent < currentPercent then
                ns:Print(urgent and L["Durability_ItemVeryLow"] or L["Durability_ItemLow"], lowestPercent,
                    currentPercent)
            else
                ns:Print(urgent and L["Durability_VeryLow"] or L["Durability_Low"], currentPercent)
            end
            if db.sound and PlaySound then
                PlaySound(urgent and SOUND_URGENT or SOUND_WARN)
            end
        end
    elseif worst >= threshold + REARM_BUFFER then
        -- Repaired well above the line: re-arm for the next time.
        warned = false
    end
end

-- Recalculate, refresh display and (re)check the warning.
local function Refresh()
    local percent, lowest = CalcPercent()
    hasDurability = percent ~= nil
    currentPercent = percent or 100
    lowestPercent = lowest or 100
    CheckWarning()
    UpdateDisplay()
end

-- Events ----------------------------------------------------------------------------------------

local function OnDurabilityUpdate()
    Refresh()
end

local function OnEnteringWorld()
    Refresh()
end

local function OnMerchantShow()
    local db = Durability.db
    if not db.repairReminder then
        return
    end
    if not (CanMerchantRepair and CanMerchantRepair()) then
        return
    end
    -- Merchant repairs automatically at this very event; GetRepairAllCost still shows the old cost then.
    local merchant = ns:GetModule("Merchant")
    if merchant and merchant.enabled and merchant.db and merchant.db.autoRepair then
        return
    end
    Refresh()
    if not hasDurability or math.min(currentPercent, lowestPercent) >= REPAIR_REMINDER_BELOW then
        return
    end
    local cost, canRepair = GetRepairAllCost()
    if not (canRepair and cost and cost > 0) then
        return
    end
    local money = (GetMoneyString and GetMoneyString(cost, true)) or tostring(cost)
    ns:Print(L["Durability_RepairReminder"], money, currentPercent)
end

function Durability:OnEnable()
    ns:RegisterEvent("UPDATE_INVENTORY_DURABILITY", self, OnDurabilityUpdate)
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnEnteringWorld)
    ns:RegisterEvent("MERCHANT_SHOW", self, OnMerchantShow)
    Refresh()
end

function Durability:OnDisable()
    -- Events are unregistered centrally by DisableModule; just hide the optional window.
    if display then
        display:Hide()
    end
end

function Durability:OnOptionChanged(key)
    if key == "showDisplay" then
        UpdateDisplay()
    elseif key == "threshold" then
        -- A new threshold re-arms the warning so a lower setting can fire right away.
        warned = false
        CheckWarning()
    end
end
