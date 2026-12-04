local addonName, ns = ...

-- First-run setup (release plan item 1): instead of changing Edit Mode layout and CVars on the
-- first login, ask once. Both choices can be changed later in the options and undone there.
-- Reopen with /fbr setup or the button in the Setup options.

local L = ns.L
local Setup = ns:GetModule("Setup")

local WIDTH, HEIGHT = 460, 330
local wizard

local function CreateCheck(parent, label, tooltip)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(26, 26)
    check.label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    check.label:SetPoint("LEFT", check, "RIGHT", 4, 0)
    check.label:SetText(label)
    check.help = parent:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    check.help:SetPoint("TOPLEFT", check.label, "BOTTOMLEFT", 0, -2)
    check.help:SetWidth(WIDTH - 90)
    check.help:SetJustifyH("LEFT")
    check.help:SetText(tooltip)
    return check
end

-- Run again later: only what is newly switched on is applied with force (a forced layout is rebuilt
-- from the preset and would drop the player's own Edit Mode changes); switching comfort settings off
-- restores the backed-up CVars like the option does.
local function Finish(apply)
    local layout = apply and wizard.layout:GetChecked() and true or false
    local cvars = apply and wizard.cvars:GetChecked() and true or false
    local firstRun = not Setup.db.setupDone
    local hadLayout, hadCVars = Setup.db.autoLayout ~= false, Setup.db.comfortCVars ~= false
    Setup.db.setupDone = true
    Setup.db.autoLayout = layout
    Setup.db.comfortCVars = cvars
    wizard:Hide()
    if layout then
        ns:SafeCall(Setup.ApplyRetailLayout, Setup, firstRun or not hadLayout)
    end
    if cvars then
        ns:SafeCall(Setup.ApplyComfortCVars, Setup, firstRun or not hadCVars)
    elseif hadCVars and not firstRun then
        ns:SafeCall(Setup.RestoreComfortCVars, Setup)
    end
    ns:Print(L["Setup_WizardDone"])
end

local function CreateWizard()
    wizard = CreateFrame("Frame", nil, UIParent, "BasicFrameTemplateWithInset")
    wizard:SetSize(WIDTH, HEIGHT)
    wizard:SetPoint("CENTER", 0, 80)
    wizard:SetFrameStrata("DIALOG")
    wizard:SetToplevel(true)
    wizard:EnableMouse(true)
    wizard:SetMovable(true)
    wizard:RegisterForDrag("LeftButton")
    wizard:SetScript("OnDragStart", wizard.StartMoving)
    wizard:SetScript("OnDragStop", wizard.StopMovingOrSizing)
    if wizard.TitleText then
        wizard.TitleText:SetText(L["Setup_WizardTitle"])
    end
    -- Closing with X = decide later; the wizard comes back on the next login.
    if wizard.CloseButton then
        wizard.CloseButton:SetScript("OnClick", function() wizard:Hide() end)
    end

    local intro = wizard:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    intro:SetPoint("TOPLEFT", 20, -36)
    intro:SetWidth(WIDTH - 40)
    intro:SetJustifyH("LEFT")
    intro:SetSpacing(2)
    intro:SetText(L["Setup_WizardIntro"])

    wizard.layout = CreateCheck(wizard, L["Setup_WizardLayout"], L["Setup_WizardLayoutTip"])
    wizard.layout:SetPoint("TOPLEFT", intro, "BOTTOMLEFT", -4, -16)
    wizard.cvars = CreateCheck(wizard, L["Setup_WizardCVars"], L["Setup_WizardCVarsTip"])
    wizard.cvars:SetPoint("TOPLEFT", wizard.layout, "BOTTOMLEFT", 0, -30)

    local outro = wizard:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    outro:SetPoint("TOPLEFT", wizard.cvars, "BOTTOMLEFT", 4, -34)
    outro:SetWidth(WIDTH - 40)
    outro:SetJustifyH("LEFT")
    outro:SetText(L["Setup_WizardOutro"])

    local apply = CreateFrame("Button", nil, wizard, "UIPanelButtonTemplate")
    apply:SetSize(150, 24)
    apply:SetPoint("BOTTOMRIGHT", -16, 14)
    apply:SetText(L["Setup_WizardApply"])
    apply:SetScript("OnClick", function() Finish(true) end)

    local skip = CreateFrame("Button", nil, wizard, "UIPanelButtonTemplate")
    skip:SetSize(150, 24)
    skip:SetPoint("RIGHT", apply, "LEFT", -8, 0)
    skip:SetText(L["Setup_WizardSkip"])
    skip:SetScript("OnClick", function() Finish(false) end)
    wizard.applyButton, wizard.skipButton = apply, skip
    -- Reachable for the simulator scenario (tools/sim/scenarios/02_setup.lua).
    Setup.wizard = wizard
end

function Setup:ShowWizard()
    if not wizard then
        CreateWizard()
    end
    -- Pre-selected: what is on now (both on for a fresh install). With ElvUI & co. the layout is theirs.
    local layoutOwner = ns:GetConflict("layout")
    wizard.layout:SetEnabled(not layoutOwner)
    wizard.layout:SetChecked(not layoutOwner and self.db.autoLayout ~= false)
    wizard.layout.help:SetText(layoutOwner and L["Setup_WizardLayoutBlocked"]:format(layoutOwner)
        or L["Setup_WizardLayoutTip"])
    wizard.cvars:SetChecked(self.db.comfortCVars ~= false)
    wizard:Show()
end

function Setup:HideWizard()
    if wizard then
        wizard:Hide()
    end
end
