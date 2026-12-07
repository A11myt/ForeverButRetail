local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Marks the best quest-reward choice. When the quest frame shows its player-choice rewards, each choice
-- button that scores higher than the gear you have in that slot gets a small green up-arrow (top right)
-- plus the score delta, so at hand-in you see at a glance which reward is the upgrade for your character.
--
-- Hook point: QuestInfo_ShowRewards (global, verified in blizzard-ui Vanilla+Mainline QuestInfo.lua) lays
-- out the reward buttons and sets, for each choice, button.type == "choice" and button:SetID(choiceIndex).
-- We read the live link with GetQuestItemLink(button.type, button:GetID()) and score it via GearAdvisor.
-- Only an additive overlay is drawn; nothing of Blizzard's is overwritten. Quest frames are not protected,
-- but everything is nil-guarded so a missing frame/API just means no marker.

local L = ns.L
local GearAdvisor = ns:GetModule("GearAdvisor")

local FALLBACK_ARROW = "Interface\\Buttons\\UI-MicroStream-Green"

-- Builds (once per button, cached on the button) the arrow + delta text overlay.
local function GetOverlay(button)
    if button.gearAdvisorQuestOverlay then
        return button.gearAdvisorQuestOverlay
    end
    local arrow = button:CreateTexture(nil, "OVERLAY")
    arrow:SetSize(14, 14)
    arrow:SetPoint("TOPRIGHT", -1, -1)
    if not ns:SetRetailAtlas(arrow, "bags-greenarrow") then
        arrow:SetTexture(FALLBACK_ARROW)
        arrow:SetVertexColor(0.1, 1, 0.1)
    end
    local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    text:SetPoint("BOTTOMRIGHT", -1, 1)
    text:SetTextColor(0.1, 1, 0.1)
    button.gearAdvisorQuestOverlay = { arrow = arrow, text = text }
    return button.gearAdvisorQuestOverlay
end

local function HideOverlay(button)
    local o = button and button.gearAdvisorQuestOverlay
    if o then
        o.arrow:Hide()
        o.text:Hide()
    end
end

-- Evaluates one choice button and shows/hides its overlay.
local function UpdateButton(button)
    if not (button and button.type == "choice" and button:IsShown()) then
        HideOverlay(button)
        return
    end
    if not (GetQuestItemLink and button.GetID) then
        return
    end
    -- The same layout also runs for the quest log, where only GetQuestLogItemLink knows the rewards.
    local inQuestLog = QuestInfoFrame and QuestInfoFrame.questLog and GetQuestLogItemLink
    local link = inQuestLog and GetQuestLogItemLink("choice", button:GetID())
        or GetQuestItemLink("choice", button:GetID())
    if not link or ns:IsSecret(link) then
        HideOverlay(button)
        return
    end
    local delta, isEmpty = GearAdvisor:CompareToEquipped(link)
    if delta == nil then
        HideOverlay(button) -- not equippable gear (quest item, consumable, …) or no stat weights
        return
    end
    local minUpgrade = GearAdvisor.db.minUpgrade or 1
    if isEmpty or delta >= minUpgrade then
        local o = GetOverlay(button)
        o.arrow:Show()
        if isEmpty then
            o.text:SetText(L["GearAdvisor_QuestEmpty"])
        else
            o.text:SetText(("+%d%%"):format(math.floor(delta + 0.5)))
        end
        o.text:Show()
    else
        HideOverlay(button)
    end
end

-- Walks the reward buttons after the quest frame has laid them out and (re)marks the choices.
local function UpdateRewards()
    if not (GearAdvisor.enabled and GearAdvisor.db.questRewards and GearAdvisor:EvalIsPlayer()) then
        -- Feature off, or the window is judging for an alt: clear any leftover overlays and stop.
        local frame = QuestInfoRewardsFrame
        if frame and frame.RewardButtons then
            for _, button in ipairs(frame.RewardButtons) do
                HideOverlay(button)
            end
        end
        return
    end
    local frame = QuestInfoRewardsFrame
    if not (frame and frame.RewardButtons) then
        return
    end
    for _, button in ipairs(frame.RewardButtons) do
        ns:SafeCall(UpdateButton, button)
    end
end

local hooked = false

function GearAdvisor:InstallQuestRewards()
    if hooked then
        return
    end
    -- QuestInfo_ShowRewards is the global that positions the reward buttons and tags the choices
    -- (button.type/ID). Hooking it means we run right after the layout, with valid links available.
    if not (type(QuestInfo_ShowRewards) == "function" and hooksecurefunc) then
        return -- Forever without the quest-info layout: silently no feature (nil-safe).
    end
    hooked = true
    hooksecurefunc("QuestInfo_ShowRewards", function()
        ns:SafeCall(UpdateRewards)
    end)
end

-- Re-mark on gear/option changes while the quest frame is open (e.g. you equip something, or toggle the
-- option). Harmless when no quest frame is shown (the button walk just finds nothing shown).
function GearAdvisor:RefreshQuestRewards()
    ns:SafeCall(UpdateRewards)
end
