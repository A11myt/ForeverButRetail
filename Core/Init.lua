local addonName, ns = ...

ns.name = addonName
ns.version = "?"

-- Public API for extension addons (ForeverButRetail_*): they start with
--   local addonName = ...
--   local ns = ForeverButRetail
-- and use the same functions as base modules (RegisterModule, RegisterEvent, L, ...).
-- Only global besides SavedVariables and slash commands (see AGENTS.md).
ForeverButRetail = ns
ns.API_VERSION = 1

if C_AddOns and C_AddOns.GetAddOnMetadata then
    ns.version = C_AddOns.GetAddOnMetadata(addonName, "Version") or ns.version
end

local PREFIX = "|cff66ccffForeverButRetail|r: "

function ns:Print(message, ...)
    if select("#", ...) > 0 then
        message = message:format(...)
    end
    print(PREFIX .. message)
end

-- Last errors from our own code, read by the self-test (Core/SelfTest.lua).
ns.errorLog = {}
local MAX_LOGGED_ERRORS = 20

function ns:IsSecret(value)
    return issecretvalue ~= nil and issecretvalue(value) == true
end

-- Atlas name of a texture, or nil if the client hides it as a secret value (Forever protects some
-- frames like Retail since Midnight; indexing or comparing a secret string throws).
function ns:GetAtlasName(texture)
    local name = texture and texture.GetAtlas and texture:GetAtlas()
    if name == nil or ns:IsSecret(name) then
        return nil
    end
    return name
end

function ns:LogError(message)
    if #self.errorLog < MAX_LOGGED_ERRORS then
        table.insert(self.errorLog, tostring(message))
    end
end

-- Reports an error without breaking the caller (e.g. one bad handler must not stop the others).
function ns:SafeCall(func, ...)
    local ok, err = pcall(func, ...)
    if not ok then
        self:LogError(err)
        geterrorhandler()(err)
    end
    return ok
end
