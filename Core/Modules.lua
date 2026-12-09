local addonName, ns = ...

local L = ns.L

ns.modules = {}
ns.moduleOrder = {}

-- module fields (all optional): defaults, charDefaults, defaultEnabled,
-- OnInitialize(self), OnEnable(self), OnDisable(self).
function ns:RegisterModule(name, module)
    assert(type(name) == "string", "RegisterModule: name must be a string")
    assert(not self.modules[name], "RegisterModule: duplicate module " .. name)
    module = module or {}
    module.name = name
    module.enabled = false
    self.modules[name] = module
    self.moduleOrder[#self.moduleOrder + 1] = name
    return module
end

function ns:GetModule(name)
    return self.modules[name]
end

local function CallHook(module, hook)
    if module[hook] then
        return ns:SafeCall(module[hook], module)
    end
    return true
end

-- Initializes every registered module once. Called on each ADDON_LOADED, because extension
-- addons (ForeverButRetail_*) register their modules after the base addon has loaded.
function ns:InitializeModules()
    for _, name in ipairs(self.moduleOrder) do
        local module = self.modules[name]
        if not module.initialized then
            module.initialized = true
            local defaults = module.defaults or {}
            if defaults.enabled == nil then
                defaults.enabled = module.defaultEnabled ~= false
            end
            module.db, module.charDB = self:GetModuleDB(name, defaults, module.charDefaults)
            CallHook(module, "OnInitialize")
        end
    end
end

function ns:EnableModule(name)
    local module = self.modules[name]
    if not module or module.enabled then
        return
    end
    -- Set before OnEnable so code running inside it already sees the module as enabled.
    module.enabled = true
    if not CallHook(module, "OnEnable") then
        module.enabled = false
        -- Not retried automatically on every later ADDON_LOADED (the error would repeat);
        -- an explicit enable (options, /fbr enable) tries again.
        module.failed = true
    end
end

function ns:DisableModule(name)
    local module = self.modules[name]
    if not module or not module.enabled then
        return
    end
    self:UnregisterAllEvents(module)
    module.enabled = false
    if module.OnDisable then
        CallHook(module, "OnDisable")
    else
        self:Print(L["ModuleNeedsReload"], name)
    end
end

-- Persists the choice and applies it right away.
function ns:SetModuleEnabled(name, enabled)
    local module = self.modules[name]
    if not module then
        return false
    end
    module.db.enabled = enabled and true or false
    module.failed = nil
    -- An explicit choice also lifts the error brake (Core/Report.lua) and starts its count afresh.
    module.braked, module.sessionErrors = nil, 0
    if enabled then
        self:EnableModule(name)
    else
        self:DisableModule(name)
    end
    return true
end

function ns:EnableModules()
    for _, name in ipairs(self.moduleOrder) do
        local module = self.modules[name]
        if module.db.enabled and not module.failed then
            self:EnableModule(name)
        end
    end
end
