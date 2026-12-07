local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L
local Trainer = ns:GetModule("Trainer")

-- Our widgets per Blizzard button, kept outside the Blizzard frame tables.
local tags = setmetatable({}, { __mode = "k" })
local summary
local trainerHooked, tooltipHooked = false, false

local function IsActive()
    return Trainer.enabled and Trainer.db.showTags and Trainer:IsClassTrainer()
end

local function CreateTag(button)
    local tag = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmallOutline")
    tag:SetPoint("BOTTOMLEFT", button.icon, "BOTTOMLEFT", 1, 1)
    tags[button] = tag
    return tag
end

local function UpdateButton(button)
    local rating, _, serviceType
    if IsActive() and button:GetID() > 0 then
        rating, _, _, serviceType = Trainer:GetServiceRating(button:GetID())
    end
    local tag = tags[button]
    if not rating or serviceType == "used" then
        if tag then
            tag:Hide()
        end
        return
    end
    local style = Trainer.RATINGS[rating]
    tag = tag or CreateTag(button)
    tag:SetText(L[style.tag])
    tag:SetTextColor(unpack(style.color))
    tag:Show()
end

local function FormatCost(copper)
    return copper > 0 and GetMoneyString(copper, true) or "0"
end

-- Counts only rows the player can learn right now.
local function CountAvailable()
    local totals = { buy = { 0, 0 }, optional = { 0, 0 } }
    local anyRated = false
    for index = 1, GetNumTrainerServices() do
        local rating, _, _, serviceType = Trainer:GetServiceRating(index)
        anyRated = anyRated or rating ~= nil
        local total = totals[rating]
        if total and serviceType == "available" then
            total[1] = total[1] + 1
            total[2] = total[2] + (GetTrainerServiceCost(index) or 0)
        end
    end
    return anyRated and totals or nil
end

local function GetSummary()
    if not summary then
        summary = ClassTrainerFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        summary:SetPoint("TOPLEFT", ClassTrainerFrame, "TOPLEFT", 64, -30)
        summary:SetWidth(140)
        summary:SetJustifyH("LEFT")
    end
    return summary
end

local function UpdateSummary()
    local totals = IsActive() and CountAvailable()
    if not totals then
        if summary then
            summary:Hide()
        end
        return
    end
    -- Show which spec the ratings are for, so a wrong/unchosen spec is obvious.
    local specName = Trainer:GetSpecName(Trainer:GetSpecIndex()) or L["Trainer_NoSpec"]
    local text = L["Trainer_Summary"]:format(specName, totals.buy[1], FormatCost(totals.buy[2]),
        totals.optional[1], FormatCost(totals.optional[2]))
    GetSummary():SetText(text)
    summary:Show()
end

local function OtherSpecsLine(ratings, currentSpec)
    local parts = {}
    for index, rating in ipairs(ratings) do
        if index ~= currentSpec then
            local name = Trainer:GetSpecName(index) or tostring(index)
            parts[#parts + 1] = ("%s: %s"):format(name, L[Trainer.RATINGS[rating].text])
        end
    end
    return table.concat(parts, "  ")
end

local function AddTooltipLines(tooltip, index)
    if not IsActive() then
        return
    end
    local rating, ratings, spec = Trainer:GetServiceRating(index)
    if not rating then
        return
    end
    local style = Trainer.RATINGS[rating]
    local text = spec and L["Trainer_TooltipSpec"]:format(L[style.text], Trainer:GetSpecName(spec) or "?")
        or L["Trainer_TooltipNoSpec"]:format(L[style.text])
    tooltip:AddLine(" ")
    tooltip:AddLine(text, unpack(style.color))
    tooltip:AddLine(OtherSpecsLine(ratings, spec), 0.7, 0.7, 0.7, true)
    tooltip:Show() -- resize; the Blizzard refresh path calls SetTrainerService without Show
end

function Trainer:InstallTooltipHook()
    if tooltipHooked or not GameTooltip.SetTrainerService then
        return
    end
    tooltipHooked = true
    hooksecurefunc(GameTooltip, "SetTrainerService", function(tooltip, index)
        ns:SafeCall(AddTooltipLines, tooltip, index)
    end)
end

-- Hooks stay installed after disabling; IsActive() makes them no-ops.
function Trainer:InstallTrainerHooks()
    if trainerHooked or not ClassTrainerFrame then
        return
    end
    trainerHooked = true
    hooksecurefunc("ClassTrainerFrame_InitServiceButton", function(button)
        ns:SafeCall(UpdateButton, button)
    end)
    hooksecurefunc("ClassTrainerFrame_Update", function()
        ns:SafeCall(UpdateSummary)
    end)
end

function Trainer:RefreshTrainerUI()
    if not (trainerHooked and ClassTrainerFrame:IsShown()) then
        return
    end
    -- Forever may use an older trainer template without a ScrollBox: guard before iterating.
    if ClassTrainerFrame.ScrollBox and ClassTrainerFrame.ScrollBox.ForEachFrame then
        ClassTrainerFrame.ScrollBox:ForEachFrame(UpdateButton)
    end
    UpdateSummary()
end
