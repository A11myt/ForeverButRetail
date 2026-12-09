local addonName, ns = ...

local L = ns.L

--[[ Option schema (module.options), shown in Blizzard's settings (Esc → Options → AddOns):

    {
        type = "toggle" | "slider" | "select" | "button" | "header" | "description", -- default "toggle"
        key = "dbKey",            -- toggle/slider/select: value in module.db[key], default in module.defaults[key]
        label = "LocaleKey",      -- row text (button: button text; header/description: the text)
        tooltip = "LocaleKey",    -- grey help text under the label (button: next to the button)
        min, max, step = 1, 10, 1,-- slider
        format = "LocaleKey",     -- slider value text, e.g. "%d s"
        values = { { value, "LocaleKey" }, ... } or function(module) return values end, -- select
        func = function(module) end,      -- button
        confirm = true,                   -- button: needs a second click (destructive actions)
        disabled = function(module) return bool end, -- greyed out while true
        parent = "dbKey",         -- row the disabled state depends on (indented under it, re-checked when it
                                  -- changes); default: the module's on/off switch
        -- Optional for values that do not live in module.db (e.g. per-character state):
        get = function(module) return value end,
        set = function(module, value) end,
        default = value,          -- reset value for get/set options
        noReset = true,           -- "reset settings" (Core/Reset.lua) leaves this row alone
    }

    Every module page ends with a "reset settings" button (confirm); the main page has "reset all".

    Changing a db value calls module:OnOptionChanged(key, value) while the module is enabled
    (same behaviour as the old Blizzard settings page). Plain { key, label, tooltip } entries
    keep working as toggles.
]]

-- Modules that come with the base addon; every other registered module is an extension.
ns.BASE_MODULES = { "Bars", "Frames", "Setup" }
local EXTENSION_ORDER = { "LevelUp", "Talents", "Trainer", "Gather", "Quests", "Journal", "Tooltips", "PriceTip", "ItemLevel", "FlightTimer", "Merchant", "Durability", "Reputation", "Statistics", "XPView", "MasterCraft", "GearAdvisor", "MapUtilities", "Waypoint", "AutoQuest", "RareScan", "LFG", "Chat", "Library", "MapMarkers", "LayerSwap" }
-- Extension addons the overview knows about (shown as "not loaded" when installed but off).
ns.KNOWN_EXTENSIONS = EXTENSION_ORDER

local UI_DEFAULTS = {
    minimapButton = true,
    -- Gather every suite minimap button into one hub button (popup menu) to keep the minimap edge tidy.
    collectMinimap = false,
    -- Self-test on login/logout, data dumps and checks for maintaining the addon (tools/read-selftest.ps1).
    devMode = false,
    -- One chat line per session when our code hit an error, pointing at /fbr report (Core/Report.lua).
    errorHint = true,
    -- Error brake: a module with very many errors in one session switches itself off until /reload (opt-in).
    errorBrake = false,
    -- Journal's button sits at 200 degrees; keep ours apart.
    minimapAngle = 245,
}

function ns:GetUISettings()
    if not self.db then
        return nil
    end
    -- Installs from before the developer mode had the self-test always on: keep it for them.
    if self.db.selftest and not (type(self.db.ui) == "table" and self.db.ui.devMode ~= nil) then
        self.db.ui = type(self.db.ui) == "table" and self.db.ui or {}
        self.db.ui.devMode = true
    end
    self.db.ui = self:MergeDefaults(type(self.db.ui) == "table" and self.db.ui or {}, UI_DEFAULTS)
    return self.db.ui
end

-- Schema helpers ---------------------------------------------------------------------------------

function ns:GetOptionType(option)
    return option.type or "toggle"
end

function ns:GetOptionValue(module, option)
    if option.get then
        local ok, value = pcall(option.get, module)
        if ok then
            return value
        end
        return nil
    end
    return module.db[option.key]
end

function ns:SetOptionValue(module, option, value)
    if option.set then
        self:SafeCall(option.set, module, value)
        return
    end
    if module.db[option.key] == value then
        return
    end
    module.db[option.key] = value
    if module.enabled and module.OnOptionChanged then
        self:SafeCall(module.OnOptionChanged, module, option.key, value)
    end
end

function ns:IsOptionDisabled(module, option)
    if not option.disabled then
        return false
    end
    local ok, disabled = pcall(option.disabled, module)
    return ok and disabled and true or false
end

function ns:GetOptionValues(module, option)
    local values = option.values
    if type(values) == "function" then
        local ok, result = pcall(values, module)
        values = ok and result or nil
    end
    return type(values) == "table" and values or {}
end

local function GetOptionDefault(module, option)
    if option.default ~= nil then
        return option.default
    end
    return option.key and module.defaults and module.defaults[option.key]
end

-- Default of a toggle/slider/select row, as the settings page shows it (toggles: nil = off).
function ns:GetOptionDefault(module, option)
    local default = GetOptionDefault(module, option)
    if self:GetOptionType(option) == "toggle" then
        return default and true or false
    end
    return default
end

-- Module lists for navigation and overview ------------------------------------------------------

local function IsBaseModule(name)
    for _, base in ipairs(ns.BASE_MODULES) do
        if base == name then
            return true
        end
    end
    return false
end

-- Returns base module names and extension module names (only registered = loaded modules).
function ns:GetOptionModules()
    local base, extensions, seen = {}, {}, {}
    for _, name in ipairs(self.BASE_MODULES) do
        if self.modules[name] then
            base[#base + 1] = name
        end
    end
    for _, name in ipairs(EXTENSION_ORDER) do
        if self.modules[name] then
            extensions[#extensions + 1] = name
            seen[name] = true
        end
    end
    for _, name in ipairs(self.moduleOrder) do
        if not IsBaseModule(name) and not seen[name] then
            extensions[#extensions + 1] = name
        end
    end
    return base, extensions
end

-- Locale text with a fallback key (L returns the key itself for missing entries).
function ns:LocaleOr(key, fallbackKey)
    local value = rawget(self.L, key)
    if value then
        return value
    end
    return fallbackKey and self.L[fallbackKey] or key
end

function ns:GetModuleTitle(name)
    return self:LocaleOr("ModuleShort_" .. name, "Module_" .. name)
end

-- Blizzard settings (Esc → Options → AddOns) ------------------------------------------------------
-- Every module option becomes a native setting via Settings.RegisterProxySetting (get/set go through
-- GetOptionValue/SetOptionValue, so OnOptionChanged keeps working). Main page: general + module
-- on/off, one subcategory per module. Pattern from Blizzard_Settings_Shared/Blizzard_ImplementationReadme.lua.

local VAR_PREFIX = "FOREVERBUTRETAIL_"
local CONFIRM_SECONDS = 5
local categories = {}
-- Every registered setting, so their controls can re-read values changed from outside (reset).
local registered = {}

local function RegisterProxy(category, variable, varType, name, default, getValue, setValue)
    local setting = Settings.RegisterProxySetting(category, variable, varType, name, default, getValue, setValue)
    registered[#registered + 1] = setting
    return setting
end

-- Shown controls re-read their values (Blizzard_Setting.lua: NotifyUpdate).
function ns:RefreshOptions()
    for _, setting in ipairs(registered) do
        if setting.NotifyUpdate then
            self:SafeCall(setting.NotifyUpdate, setting)
        end
    end
end

-- Locale key, or a function returning the text (tooltips that change, e.g. the error count).
local function Text(key)
    if type(key) == "function" then
        return key
    end
    return key and L[key] or nil
end

local function SettingType(value)
    if type(value) == "boolean" then
        return Settings.VarType.Boolean
    end
    return type(value) == "number" and Settings.VarType.Number or Settings.VarType.String
end

local function GetSelectDefault(module, option)
    local default = GetOptionDefault(module, option)
    if default == nil then
        local first = ns:GetOptionValues(module, option)[1]
        default = first and first[1]
    end
    return default
end

local function RegisterValue(category, variable, module, option, default)
    local function Get()
        local value = ns:GetOptionValue(module, option)
        if value == nil then
            return default
        end
        return value
    end
    local function Set(value)
        ns:SetOptionValue(module, option, value)
    end
    return RegisterProxy(category, variable, SettingType(default), Text(option.label), default, Get, Set)
end

local function AddSelect(category, variable, module, option)
    local default = GetSelectDefault(module, option)
    if default == nil then
        return nil
    end
    local setting = RegisterValue(category, variable, module, option, default)
    local function GetChoices()
        local container = Settings.CreateControlTextContainer()
        for _, entry in ipairs(ns:GetOptionValues(module, option)) do
            container:Add(entry[1], L[entry[2]])
        end
        return container:GetData()
    end
    return Settings.CreateDropdown(category, setting, GetChoices, Text(option.tooltip))
end

local function AddSlider(category, variable, module, option)
    local default = GetOptionDefault(module, option) or option.min or 0
    local setting = RegisterValue(category, variable, module, option, default)
    local sliderOptions = Settings.CreateSliderOptions(option.min or 0, option.max or 1, option.step or 1)
    sliderOptions:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return option.format and L[option.format]:format(value) or tostring(value)
    end)
    return Settings.CreateSlider(category, setting, sliderOptions, Text(option.tooltip))
end

-- Destructive buttons (confirm = true) run on a second click within a few seconds.
local function RunButton(module, option)
    if option.confirm then
        local now = GetTime()
        if not (option.confirmUntil and now <= option.confirmUntil) then
            option.confirmUntil = now + CONFIRM_SECONDS
            ns:Print(L["Options_ConfirmChat"]:format(L[option.label]))
            return
        end
        option.confirmUntil = nil
    end
    if option.func then
        ns:SafeCall(option.func, module)
    end
end

local function AddButton(layout, module, option)
    local initializer = CreateSettingsButtonInitializer(L[option.label], L["Options_RunButton"],
        function() RunButton(module, option) end, Text(option.tooltip), true)
    layout:AddInitializer(initializer)
    return initializer
end

-- Description texts have no native row: they are added to the tooltip of the section header above.
local function AddNote(state, text)
    local target = state.header or state.enabledData
    target.tooltip = target.tooltip and (target.tooltip .. "\n\n" .. text) or text
end

local function AddOption(state, index, option)
    local category, layout, module = state.category, state.layout, state.module
    local kind = ns:GetOptionType(option)
    local variable = state.prefix .. (option.key or tostring(index)):upper()
    local initializer
    if kind == "header" then
        initializer = CreateSettingsListSectionHeaderInitializer(L[option.label])
        layout:AddInitializer(initializer)
        state.header = initializer:GetData()
        return
    elseif kind == "description" then
        AddNote(state, L[option.label])
        return
    elseif kind == "button" then
        initializer = AddButton(layout, module, option)
    elseif kind == "select" then
        initializer = AddSelect(category, variable, module, option)
    elseif kind == "slider" then
        initializer = AddSlider(category, variable, module, option)
    else
        local setting = RegisterValue(category, variable, module, option, GetOptionDefault(module, option) and true or false)
        initializer = Settings.CreateCheckbox(category, setting, Text(option.tooltip))
    end
    if initializer and option.key then
        state.initializers[option.key] = initializer
    end
    -- A modify predicate alone is only checked when the row is built; tying it to the row it depends
    -- on (SetParentInitializer) re-checks it whenever that setting changes (Blizzard_SettingControls.lua).
    if initializer and option.disabled and initializer.SetParentInitializer then
        local parentRow = option.parent and state.initializers[option.parent] or state.enabledInitializer
        initializer:SetParentInitializer(parentRow, function() return not ns:IsOptionDisabled(module, option) end)
    end
end

-- Module tooltips name the stored error count, so a failing module stands out in the settings.
local function WithErrors(name, text)
    local count = ns.GetErrorCounts and ns:GetErrorCounts()[name]
    if not count or count == 0 then
        return text
    end
    return text .. "\n\n|cffff6060" .. L["Options_ModuleErrors"]:format(count) .. "|r"
end

local function RegisterEnabledSetting(category, variable, name)
    local module = ns.modules[name]
    return RegisterProxy(category, variable, Settings.VarType.Boolean, ns:GetModuleTitle(name),
        module.defaultEnabled ~= false,
        function() return module.enabled and true or false end,
        function(value) ns:SetModuleEnabled(name, value) end)
end

local function RegisterModuleCategory(parent, name)
    local module = ns.modules[name]
    local category, layout = Settings.RegisterVerticalLayoutSubcategory(parent, ns:GetModuleTitle(name))
    categories[name] = category
    local prefix = VAR_PREFIX .. name:upper() .. "_"
    local enabledData = { tooltip = ns:LocaleOr("ModuleDesc_" .. name, "Module_" .. name) }
    local enabled = RegisterEnabledSetting(category, prefix .. "MODULE_ENABLED", name)
    local enabledInitializer = Settings.CreateCheckbox(category, enabled,
        function() return WithErrors(name, enabledData.tooltip) end)
    local state = { category = category, layout = layout, module = module, prefix = prefix,
        enabledData = enabledData, enabledInitializer = enabledInitializer, initializers = {} }
    for index, option in ipairs(module.options or {}) do
        ns:SafeCall(AddOption, state, index, option)
    end
    AddButton(layout, module, { label = "Options_BtnReport",
        tooltip = function() return WithErrors(name, L["Options_ModuleReportTip"]) end,
        func = function() ns:RunSlashCommand("report") end })
    AddButton(layout, module, { label = "Options_ResetModule", tooltip = "Options_ResetModuleTip", confirm = true,
        func = function(m) ns:ResetModuleSettings(m.name, true) end })
end

local function NotLoadedText()
    local missing = {}
    for _, name in ipairs(ns.KNOWN_EXTENSIONS) do
        local addon = "ForeverButRetail_" .. name
        if not ns.modules[name] and C_AddOns and C_AddOns.DoesAddOnExist and C_AddOns.DoesAddOnExist(addon)
            and not C_AddOns.IsAddOnLoaded(addon) then
            missing[#missing + 1] = ns:LocaleOr("Module_" .. name)
        end
    end
    return #missing > 0 and L["Options_NotLoaded"]:format(table.concat(missing, ", ")) or nil
end

-- Main page: what ForeverButRetail is, general settings and every module's on/off switch.
local function FillMainCategory(category, layout)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L["Options_General"],
        L["Options_Version"]:format(ns.version) .. "\n\n" .. L["Options_OverviewDesc"] .. "\n\n" .. L["Options_SlashHint"]))
    local minimap = RegisterProxy(category, VAR_PREFIX .. "MINIMAP_BUTTON", Settings.VarType.Boolean,
        L["Options_MinimapButton"], UI_DEFAULTS.minimapButton,
        function() return ns:GetUISettings().minimapButton and true or false end,
        function(value)
            ns:GetUISettings().minimapButton = value
            ns:UpdateMinimapButton()
        end)
    Settings.CreateCheckbox(category, minimap, L["Options_MinimapButtonTip"])
    local collect = RegisterProxy(category, VAR_PREFIX .. "COLLECT_MINIMAP", Settings.VarType.Boolean,
        L["Options_CollectMinimap"], UI_DEFAULTS.collectMinimap,
        function() return ns:GetUISettings().collectMinimap and true or false end,
        function(value)
            ns:GetUISettings().collectMinimap = value
            if ns.SetMinimapCollect then ns:SetMinimapCollect() end
        end)
    Settings.CreateCheckbox(category, collect, L["Options_CollectMinimapTip"])
    local devMode = RegisterProxy(category, VAR_PREFIX .. "DEV_MODE", Settings.VarType.Boolean,
        L["Options_DevMode"], UI_DEFAULTS.devMode,
        function() return ns:IsDevMode() end,
        function(value) ns:GetUISettings().devMode = value end)
    Settings.CreateCheckbox(category, devMode, L["Options_DevModeTip"])
    local respect = RegisterProxy(category, VAR_PREFIX .. "RESPECT_ADDONS", Settings.VarType.Boolean,
        L["Options_RespectAddons"], true,
        function() return ns:GetUISettings().respectOtherAddons ~= false end,
        function(value) ns:GetUISettings().respectOtherAddons = value end)
    Settings.CreateCheckbox(category, respect, L["Options_RespectAddonsTip"])
    local errorHint = RegisterProxy(category, VAR_PREFIX .. "ERROR_HINT", Settings.VarType.Boolean,
        L["Options_ErrorHint"], UI_DEFAULTS.errorHint,
        function() return ns:GetUISettings().errorHint ~= false end,
        function(value) ns:GetUISettings().errorHint = value end)
    Settings.CreateCheckbox(category, errorHint, L["Options_ErrorHintTip"])
    local errorBrake = RegisterProxy(category, VAR_PREFIX .. "ERROR_BRAKE", Settings.VarType.Boolean,
        L["Options_ErrorBrake"], UI_DEFAULTS.errorBrake,
        function() return ns:GetUISettings().errorBrake and true or false end,
        function(value) ns:GetUISettings().errorBrake = value end)
    Settings.CreateCheckbox(category, errorBrake, L["Options_ErrorBrakeTip"]:format(ns.ERROR_BRAKE_LIMIT or 50))

    if ns.modules.Setup then
        AddButton(layout, nil, { label = "Options_BtnWizard", tooltip = "Options_BtnWizardTip",
            func = function() ns:RunSlashCommand("setup") end })
    end
    AddButton(layout, nil, { label = "Options_BtnHelp", tooltip = "Options_BtnHelpTip",
        func = function() ns:PrintSlashHelp() end })
    AddButton(layout, nil, { label = "Options_BtnTestSession", tooltip = "Options_BtnTestSessionTip",
        func = function() ns:RunSlashCommand("test") end })
    AddButton(layout, nil, { label = "Options_BtnReport", tooltip = "Options_BtnReportTip",
        func = function() ns:RunSlashCommand("report") end })
    AddButton(layout, nil, { label = "Options_ResetAll", tooltip = "Options_ResetAllTip", confirm = true,
        func = function() ns:ResetAllSettings() end })

    local base, extensions = ns:GetOptionModules()
    for _, group in ipairs({ { "Options_Base", base }, { "Options_Extensions", extensions } }) do
        local tooltip = group[1] == "Options_Extensions" and NotLoadedText() or nil
        layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(L[group[1]], tooltip))
        for _, name in ipairs(group[2]) do
            local setting = RegisterEnabledSetting(category, VAR_PREFIX .. "MAIN_" .. name:upper(), name)
            local description = ns:LocaleOr("ModuleDesc_" .. name, "Module_" .. name)
            Settings.CreateCheckbox(category, setting, function() return WithErrors(name, description) end)
        end
    end
    return base, extensions
end

local function RegisterBlizzardSettings()
    if not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterProxySetting
        and Settings.RegisterAddOnCategory and CreateSettingsListSectionHeaderInitializer
        and CreateSettingsButtonInitializer) then
        return
    end
    local category, layout = Settings.RegisterVerticalLayoutCategory(L["OptionsTitle"])
    ns.optionsCategory = category
    local base, extensions = FillMainCategory(category, layout)
    for _, list in ipairs({ base, extensions }) do
        for _, name in ipairs(list) do
            RegisterModuleCategory(category, name)
        end
    end
    Settings.RegisterAddOnCategory(category)
end

-- Minimap button (Core/MinimapButton.lua) --------------------------------------------------------

local ICON_ATLAS = "GM-icon-settings"
local ICON_FALLBACK = "Interface\\Icons\\INV_Misc_Wrench_01"

local MINIMAP_BUTTON = {
    title = L["OptionsTitle"],
    lines = { L["Options_MinimapClick"], L["Options_MinimapDrag"] },
    iconBackground = true,
    onClick = function() ns:ToggleOptions() end,
    setIcon = function(icon)
        local hasAtlas = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ICON_ATLAS)
        if hasAtlas then
            icon:SetAtlas(ICON_ATLAS)
        elseif not icon:SetTexture(ICON_FALLBACK) then
            icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
        end
    end,
    getAngle = function() return ns:GetUISettings().minimapAngle or UI_DEFAULTS.minimapAngle end,
    setAngle = function(angle) ns:GetUISettings().minimapAngle = angle end,
}

-- General page (minimap button, developer mode, respect other add-ons, button position).
function ns:ResetUISettings()
    local settings = self:GetUISettings()
    if not settings then
        return
    end
    for key, value in pairs(UI_DEFAULTS) do
        settings[key] = value
    end
    settings.respectOtherAddons = nil
    self:UpdateMinimapButton()
end

function ns:UpdateMinimapButton()
    local settings = self:GetUISettings()
    self:SetMinimapButtonShown(MINIMAP_BUTTON, settings and settings.minimapButton)
end

-- Entry points (Startup: CreateOptions at PLAYER_LOGIN; Slash: /fbr) ---------------------------

function ns:CreateOptions()
    self:GetUISettings()
    RegisterBlizzardSettings()
    self:UpdateMinimapButton()
end

-- page: a module name (its subcategory) or nil (main page). Not in combat: the settings panel is a
-- Blizzard UI panel, opening it from addon code mid-fight risks "action blocked".
function ns:OpenOptions(page)
    if InCombatLockdown() then
        self:Print(L["Options_InCombat"])
        return
    end
    local category = categories[page] or self.optionsCategory
    if category and Settings and Settings.OpenToCategory then
        Settings.OpenToCategory(category:GetID())
    end
end

-- Open only: closing the panel from addon code would run Blizzard's commit/HideUIPanel insecurely
-- (review 2026-11-08); Esc or the panel's close button close it.
function ns:ToggleOptions()
    if SettingsPanel and SettingsPanel:IsShown() then
        return
    end
    self:OpenOptions()
end

-- Developer mode (Options: General): self-test, dumps and data checks for maintaining the addon.
function ns:IsDevMode()
    local settings = self:GetUISettings()
    return settings ~= nil and settings.devMode == true
end
