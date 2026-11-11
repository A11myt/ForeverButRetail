local addonName, ns = ...

local DB_VERSION = 1

-- Copies missing keys from defaults into target; existing user values always win.
function ns:MergeDefaults(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            self:MergeDefaults(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
    return target
end

local function PrepareRoot(saved)
    if type(saved) ~= "table" then
        saved = {}
    end
    saved.version = saved.version or DB_VERSION
    saved.modules = saved.modules or {}
    return saved
end

function ns:LoadDatabase()
    ForeverButRetailDB = PrepareRoot(ForeverButRetailDB)
    ForeverButRetailCharDB = PrepareRoot(ForeverButRetailCharDB)
    self.db = ForeverButRetailDB
    self.charDB = ForeverButRetailCharDB
end

-- Returns the account-wide and per-character tables for one module, defaults merged.
function ns:GetModuleDB(name, defaults, charDefaults)
    self.db.modules[name] = self:MergeDefaults(self.db.modules[name] or {}, defaults or {})
    self.charDB.modules[name] = self:MergeDefaults(self.charDB.modules[name] or {}, charDefaults or {})
    return self.db.modules[name], self.charDB.modules[name]
end
