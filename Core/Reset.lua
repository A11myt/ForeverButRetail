local addonName, ns = ...

-- Reset to defaults (release plan item 11): settings only. A module's db also holds collected data
-- (gathering spots, flight times, journal finds, dumps, CVar/layout backups); only keys that are named
-- in module.options are reset, plus the module's on/off switch. Rows with noReset = true are skipped
-- (Setup: layout and comfort settings are the wizard's choice and change the game; /fbr setup for those).

local L = ns.L

local RESETTABLE = { toggle = true, slider = true, select = true }
local CONFIRM_SECONDS = 5
local pendingConfirm

local function ResetOptions(module)
    for _, option in ipairs(module.options or {}) do
        if RESETTABLE[ns:GetOptionType(option)] and not option.noReset and (option.key or option.set) then
            local default = ns:GetOptionDefault(module, option)
            if default ~= nil and ns:GetOptionValue(module, option) ~= default then
                ns:SetOptionValue(module, option, default)
            end
        end
    end
end

-- Returns false for unknown modules. announce: refresh the settings page and say so in chat.
function ns:ResetModuleSettings(name, announce)
    local module = self.modules[name]
    if not module then
        return false
    end
    -- In combat several queued module updates share one RunOutOfCombat key and only the first survives
    -- (e.g. Merchant's loot icons would keep the old value): run the whole reset after the fight.
    if InCombatLockdown() then
        self:RunOutOfCombat(function() ns:ResetModuleSettings(name, announce) end, "Reset:" .. name)
        if announce then
            self:Print(L["Reset_AfterCombat"])
        end
        return true
    end
    local enabled = module.defaultEnabled ~= false
    -- Also retries a module whose OnEnable failed earlier (db on, module off).
    if (module.db.enabled and true or false) ~= enabled or (enabled and not module.enabled) then
        self:SetModuleEnabled(name, enabled)
    end
    ResetOptions(module)
    if module.OnReset then
        self:SafeCall(module.OnReset, module)
    end
    if announce then
        self:RefreshOptions()
        self:Print(L["Reset_ModuleDone"], self:GetModuleTitle(name))
    end
    return true
end

function ns:ResetAllSettings()
    if InCombatLockdown() then
        self:RunOutOfCombat(function() ns:ResetAllSettings() end, "Reset:all")
        self:Print(L["Reset_AfterCombat"])
        return
    end
    for _, name in ipairs(self.moduleOrder) do
        self:ResetModuleSettings(name)
    end
    self:ResetUISettings()
    self:RefreshOptions()
    self:Print(L["Reset_AllDone"])
end

-- /fbr reset <module|all>: the same command twice within a few seconds (like the options buttons).
local function Confirmed(target)
    local now = GetTime()
    if pendingConfirm and pendingConfirm.target == target and now <= pendingConfirm.untilTime then
        pendingConfirm = nil
        return true
    end
    pendingConfirm = { target = target, untilTime = now + CONFIRM_SECONDS }
    return false
end

local function FindModule(input)
    for _, name in ipairs(ns.moduleOrder) do
        if name:lower() == input then
            return name
        end
    end
end

local function HandleReset(args)
    local input = (args or ""):lower()
    if input == "" then
        ns:Print(L["Reset_Usage"])
        return
    end
    local target = input == "all" and "all" or FindModule(input)
    if not target then
        ns:Print(L["ModuleUnknown"], args)
        return
    end
    if not Confirmed(target) then
        local what = target == "all" and L["Reset_AllName"] or ns:GetModuleTitle(target)
        ns:Print(L["Reset_Confirm"], what, "/fbr reset " .. input)
        return
    end
    if target == "all" then
        ns:ResetAllSettings()
    else
        ns:ResetModuleSettings(target, true)
    end
end

ns:RegisterSlashCommand("reset", HandleReset, "Help_Reset")
