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

-- Account-wide key for the current character: "Name-Realm", or just "Name" because Forever's
-- GetRealmName() returns "" (SavedVariables 2026-12-01). Returns key, name, realm (realm may be "").
function ns:GetCharacterKey()
    local name = UnitName("player")
    if name == nil or ns:IsSecret(name) then
        return nil
    end
    local realm = GetRealmName and GetRealmName() or ""
    if realm == "" and GetNormalizedRealmName then
        realm = GetNormalizedRealmName() or ""
    end
    if ns:IsSecret(realm) or realm == "" then
        return name, name, ""
    end
    return name .. "-" .. realm, name, realm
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

-- source/module: see ns:RecordError (Core/Diagnostics.lua, kept across /reload for /fbr report).
function ns:LogError(message, source, module)
    if #self.errorLog < MAX_LOGGED_ERRORS then
        table.insert(self.errorLog, tostring(message))
    end
    if self.RecordError then
        pcall(self.RecordError, self, message, source, nil, module)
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

-- hooksecurefunc with the hook run through SafeCall (same arguments: [table,] name, hook). An error in
-- our hook is logged for /fbr report and no longer aborts the Blizzard code that called the hooked
-- function (an error in a plain post-hook propagates to that caller).
function ns:Hook(target, method, hook)
    local function SafeHook(...)
        ns:SafeCall(hook, ...)
    end
    if type(target) == "table" then
        hooksecurefunc(target, method, SafeHook)
    else
        hooksecurefunc(target, function(...) ns:SafeCall(method, ...) end)
    end
end

-- frame:HookScript(script, handler) through SafeCall, like ns:Hook.
function ns:HookScript(frame, script, handler)
    frame:HookScript(script, function(...)
        ns:SafeCall(handler, ...)
    end)
end

-- C_Timer.After / C_Timer.NewTicker with the callback run through SafeCall: errors land in the error
-- log (/fbr report) even without BugGrabber. Same arguments and return value as C_Timer.
function ns:After(seconds, callback)
    return C_Timer.After(seconds, function(...)
        ns:SafeCall(callback, ...)
    end)
end

function ns:NewTicker(seconds, callback, iterations)
    return C_Timer.NewTicker(seconds, function(...)
        ns:SafeCall(callback, ...)
    end, iterations)
end

-- frame:SetScript(script, handler) through SafeCall (handler nil clears the script). An OnUpdate
-- handler that fails is stopped: it would otherwise raise the same error every frame and cost FPS.
function ns:SetScript(frame, script, handler)
    if not handler then
        frame:SetScript(script, nil)
        return
    end
    frame:SetScript(script, function(...)
        if not ns:SafeCall(handler, ...) and script == "OnUpdate" then
            frame:SetScript("OnUpdate", nil)
        end
    end)
end
