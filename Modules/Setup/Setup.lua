local addonName, ns = ...

-- First-login setup. Part 1: Retail HUD layout, applied automatically via the Edit Mode C API
-- (decision 2026-11-07: automatic instead of manual import, see docs/questions.md).

local Setup = ns:RegisterModule("Setup", {
    defaults = {
        autoLayout = true,
        comfortCVars = true,
        -- First-run wizard answered (Wizard.lua); before that nothing is changed automatically.
        setupDone = false,
        avoidBars = true,
    },
    options = {
        { type = "button", label = "Setup_BtnWizard", tooltip = "Setup_BtnWizardTip",
            func = function(m) m:ShowWizard() end },
        { type = "header", label = "Setup_HeaderLayout" },
        -- noReset: the wizard's choices change the game; "reset settings" leaves them (Core/Reset.lua).
        { key = "autoLayout", label = "Setup_OptAutoLayout", tooltip = "Setup_OptAutoLayoutTip", noReset = true },
        { type = "button", label = "Setup_BtnApplyLayout", tooltip = "Setup_BtnApplyLayoutTip",
            func = function(m) m:ApplyRetailLayout(true) end },
        { key = "avoidBars", label = "Setup_OptAvoidBars", tooltip = "Setup_OptAvoidBarsTip" },
        { type = "button", label = "Setup_BtnRestoreLayout", tooltip = "Setup_BtnRestoreLayoutTip",
            func = function(m) m:RestorePreviousLayout() end,
            disabled = function(m) return not (m.charDB and m.charDB.previousLayout) end },
        { type = "button", label = "Setup_BtnLayoutString", tooltip = "Setup_BtnLayoutStringTip",
            func = function(m) m:ShowLayoutWindow() end },
        { type = "header", label = "Setup_HeaderComfort" },
        { key = "comfortCVars", label = "Setup_OptCVars", tooltip = "Setup_OptCVarsTip", noReset = true },
        { type = "button", label = "Setup_BtnApplyCVars", tooltip = "Setup_BtnApplyCVarsTip",
            func = function(m) m:ApplyComfortCVars(true) end,
            parent = "comfortCVars", disabled = function(m) return not m.db.comfortCVars end },
        -- Same as switching the option off: restores the backed-up values.
        { type = "button", label = "Setup_BtnRestoreCVars", tooltip = "Setup_BtnRestoreCVarsTip", confirm = true,
            func = function(m)
                m.db.comfortCVars = false
                m:RestoreComfortCVars()
            end,
            parent = "comfortCVars", disabled = function(m)
                return type(m.db.cvarBackup) ~= "table" or next(m.db.cvarBackup) == nil
            end },
    },
})

-- Edit Mode reads its saved layouts during login; wait a moment before touching them.
local APPLY_DELAY = 2

function Setup:OnInitialize()
    -- Installs from before the wizard already chose (layout applied, CVars backed up, welcome shown).
    if not self.db.setupDone and (self.db.welcomeShown or self.db.layoutVersion
        or (type(self.db.cvarBackup) == "table" and next(self.db.cvarBackup))) then
        self.db.setupDone = true
    end
    self.db.welcomeShown = nil
    ns:RegisterSlashCommand("setup", function() Setup:ShowWizard() end, "Help_Setup")
    -- /fbr layout = apply now, /fbr layout string = show the import string (sharing).
    ns:RegisterSlashCommand("layout", function(args)
        if args == "string" then
            Setup:ShowLayoutWindow()
        else
            Setup:ApplyRetailLayout(true)
        end
    end, "Help_Layout")
end

function Setup:OnEnable()
    self:EnableTrackerAvoid()
    C_Timer.After(APPLY_DELAY, function()
        if not Setup.enabled then
            return
        end
        if not Setup.db.setupDone then
            Setup:ShowWizard()
            return
        end
        if Setup.db.autoLayout then
            ns:SafeCall(Setup.ApplyRetailLayout, Setup, false)
        end
        if Setup.db.comfortCVars then
            ns:SafeCall(Setup.ApplyComfortCVars, Setup, false)
        end
    end)
end

function Setup:OnOptionChanged(key, value)
    if key == "avoidBars" then
        self:AdjustTrackers()
    elseif key == "autoLayout" and value then
        self:ApplyRetailLayout(true)
    elseif key == "comfortCVars" then
        if value then
            self:ApplyComfortCVars(true)
        else
            self:RestoreComfortCVars()
        end
    end
end

function Setup:OnDisable()
    self:HideWizard()
    self:AdjustTrackers()
    if self.layoutWindow then
        self.layoutWindow:Hide()
    end
end
