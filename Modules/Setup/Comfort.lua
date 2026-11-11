local addonName, ns = ...

-- Retail comfort settings (CVars), applied automatically once per account out of combat.
-- The previous values are backed up and restored when the option is turned off.
local L = ns.L
local Setup = ns:GetModule("Setup")

-- Bump when the list changes so every account gets the new values once.
local CVAR_VERSION = 1

-- Names verified in blizzard-ui (forever branch).
local COMFORT_CVARS = {
    { name = "autoLootDefault", value = "1", label = "Setup_CVarAutoLoot" },
    { name = "cameraDistanceMaxZoomFactor", value = "2", label = "Setup_CVarCamera" }, -- Forever slider max is 2.0
    { name = "ActionButtonUseKeyDown", value = "1", label = "Setup_CVarKeyDown" },
    { name = "autoQuestWatch", value = "1", label = "Setup_CVarQuestWatch" },
    { name = "showTutorials", value = "0", label = "Setup_CVarTutorials" },
    { name = "nameplateShowEnemies", value = "1", label = "Setup_CVarNameplates" },
    { name = "instantQuestText", value = "1", label = "Setup_CVarQuestText" },
}

local function GetCVarValue(name)
    return C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name)
end

local function SetCVarValue(name, value)
    if C_CVar and C_CVar.SetCVar then
        C_CVar.SetCVar(name, value)
    end
end

function Setup:ApplyComfortCVars(force)
    if not force and self.db.cvarVersion == CVAR_VERSION then
        return
    end
    if InCombatLockdown() then
        ns:RunOutOfCombat(function() Setup:ApplyComfortCVars(force) end, "Setup:CVars")
        return
    end
    self.db.cvarBackup = self.db.cvarBackup or {}
    local changed = {}
    for _, cvar in ipairs(COMFORT_CVARS) do
        local current = GetCVarValue(cvar.name)
        if current ~= nil and current ~= cvar.value then
            if self.db.cvarBackup[cvar.name] == nil then
                self.db.cvarBackup[cvar.name] = current
            end
            SetCVarValue(cvar.name, cvar.value)
            table.insert(changed, L[cvar.label])
        end
    end
    self.db.cvarVersion = CVAR_VERSION
    if #changed > 0 then
        ns:Print(L["Setup_CVarsApplied"], table.concat(changed, ", "))
    end
end

function Setup:RestoreComfortCVars()
    if InCombatLockdown() then
        ns:RunOutOfCombat(function() Setup:RestoreComfortCVars() end, "Setup:CVarsRestore")
        return
    end
    for name, value in pairs(self.db.cvarBackup or {}) do
        SetCVarValue(name, value)
    end
    self.db.cvarBackup = {}
    self.db.cvarVersion = nil
    ns:Print(L["Setup_CVarsRestored"])
end
