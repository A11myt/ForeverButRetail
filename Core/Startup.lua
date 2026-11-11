local addonName, ns = ...

local L = ns.L
local startup = {}

-- ADDON_LOADED fires for the base addon first (SavedVariables available), then for every
-- extension addon (ForeverButRetail_*) once all of its files have run – so modules are
-- initialized only when they are complete.
ns:RegisterEvent("ADDON_LOADED", startup, function(_, _, loadedName)
    if loadedName == addonName then
        ns:LoadDatabase()
    end
    if not ns.db then
        return
    end
    ns:InitializeModules()
    -- Extension loaded on demand after login: enable it right away.
    if ns.loggedIn then
        ns:EnableModules()
    end
end)

-- PLAYER_LOGIN: the game world and Blizzard frames exist; all extensions have loaded.
ns:RegisterEvent("PLAYER_LOGIN", startup, function()
    ns:UnregisterEvent("PLAYER_LOGIN", startup)
    ns.loggedIn = true
    ns:EnableModules()
    ns:CreateOptions()
    ns:Print(L["Loaded"], ns.version)
end)
