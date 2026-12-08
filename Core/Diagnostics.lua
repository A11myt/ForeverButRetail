local addonName, ns = ...

-- Error log for bug reports (/fbr report, Core/Report.lua). Unlike ns.errorLog (this session only,
-- read by the developer self-test) it survives /reload: every error of our own code is kept once,
-- with a repeat count, the suite version and the module it came from, in ForeverButRetailDB.diagnostics.
--
-- Sources: ns:SafeCall (event handlers, module hooks, slash commands), ADDON_ACTION_BLOCKED/FORBIDDEN
-- for our add-ons (SelfTest.lua) and – if installed – BugGrabber, which also sees errors in plain
-- hooks, timers and scripts. Blizzard's own error-handler list (AddLuaErrorHandler) is secure-only,
-- so without BugGrabber those are not caught.
--
-- Texts are anonymised before they are stored: the character name becomes <player> and local
-- install paths are cut down to the add-on folder (bug reports end up in public issues).

local MAX_ENTRIES = 30
local MAX_TEXT = 500
local MAX_PENDING = 10

local pending = {}      -- errors before the SavedVariables are loaded
local listeners = {}    -- func(entry, isNew) – e.g. the chat hint (Core/Report.lua)
local counted = {}      -- text -> occurrences recorded this session (BugGrabber sees SafeCall errors too)

local function Now()
    return (GetServerTime and GetServerTime()) or time()
end

local function EscapePattern(text)
    return (text:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"))
end

-- Character name and local paths removed; one line per stack frame, cut to MAX_TEXT.
function ns:AnonymizeText(text)
    if text == nil then
        return ""
    end
    if self:IsSecret(text) then
        return "<secret>"
    end
    text = tostring(text):gsub("\\", "/")
    -- "C:/Games/World of Warcraft/_forever_/Interface/AddOns/X/y.lua" -> "X/y.lua"
    -- Drive paths may contain spaces ("World of Warcraft"), so they are cut first, up to the next colon.
    text = text:gsub("%a:/[^\n:]-Interface/AddOns/", "")
    text = text:gsub("%a:/[^\n:]-/_forever_/", "")
    text = text:gsub("[^%s\"'%[]*Interface/AddOns/", "")
    local name = UnitName and UnitName("player")
    -- Whole words only, and never a module/folder name (a character called "Bars" must not turn
    -- "Modules/Bars/Bars.lua" into "Modules/<player>/…").
    if type(name) == "string" and not self:IsSecret(name) and #name > 1 and not (self.modules and self.modules[name])
        and name ~= "Core" and name ~= "Modules" and name ~= "Extensions" then
        text = text:gsub("%f[%w]" .. EscapePattern(name) .. "%f[%W]", "<player>")
    end
    if #text > MAX_TEXT then
        text = text:sub(1, MAX_TEXT) .. "…"
    end
    return text
end

-- Which part of the suite a message or stack points at: extension name ("Gather"), base module
-- ("Bars"), "Core" – or nil if it is not ours.
function ns:GetErrorModule(text)
    if type(text) ~= "string" or self:IsSecret(text) then
        return nil
    end
    text = text:gsub("\\", "/")
    local extension = text:match("ForeverButRetail_([%w]+)/")
    if extension then
        return extension
    end
    local module = text:match("ForeverButRetail/Modules/([%w]+)/")
    if module then
        return module
    end
    if text:find("ForeverButRetail/", 1, true) then
        return "Core"
    end
    return nil
end

local function Store()
    if not ns.db then
        return nil
    end
    if type(ns.db.diagnostics) ~= "table" then
        ns.db.diagnostics = {}
    end
    local diagnostics = ns.db.diagnostics
    if type(diagnostics.errors) ~= "table" then
        diagnostics.errors = {}
    end
    return diagnostics.errors
end

local function DropOldest(list)
    local oldest
    for index, entry in ipairs(list) do
        if not oldest or (entry.last or 0) < (list[oldest].last or 0) then
            oldest = index
        end
    end
    if oldest then
        table.remove(list, oldest)
    end
end

local function Notify(entry, isNew)
    for _, listener in ipairs(listeners) do
        pcall(listener, entry, isNew)
    end
end

local function Add(list, item)
    local text = ns:AnonymizeText(item.message)
    counted[text] = (counted[text] or 0) + (item.count or 1)
    for _, entry in ipairs(list) do
        if entry.text == text then
            entry.count = (entry.count or 1) + (item.count or 1)
            entry.last = item.time
            entry.version = ns.version
            Notify(entry, false)
            return entry
        end
    end
    if #list >= MAX_ENTRIES then
        DropOldest(list)
    end
    local entry = {
        text = text,
        stack = item.stack and ns:AnonymizeText(item.stack) or nil,
        module = item.module or ns:GetErrorModule(item.message) or ns:GetErrorModule(item.stack),
        source = item.source,
        count = item.count or 1,
        first = item.time,
        last = item.time,
        version = ns.version,
    }
    list[#list + 1] = entry
    Notify(entry, true)
    return entry
end

local function FlushPending()
    local list = Store()
    if not list or #pending == 0 then
        return
    end
    for _, item in ipairs(pending) do
        Add(list, item)
    end
    wipe(pending)
end

-- Records one error. source: "lua" (default), "blocked", "BugGrabber"; module: if already known.
-- Returns the stored entry (nil while the SavedVariables are not loaded yet).
function ns:RecordError(message, source, stack, module, count)
    local item = { message = message, source = source or "lua", stack = stack, module = module,
        count = count, time = Now() }
    local list = Store()
    if not list then
        if #pending < MAX_PENDING then
            pending[#pending + 1] = item
        end
        return nil
    end
    FlushPending()
    return Add(list, item)
end

function ns:GetErrors()
    FlushPending()
    return Store() or {}
end

-- Number of stored errors per module, e.g. { Gather = 3 } (sum of repeats).
function ns:GetErrorCounts()
    local counts = {}
    for _, entry in ipairs(self:GetErrors()) do
        local module = entry.module or "?"
        counts[module] = (counts[module] or 0) + (entry.count or 1)
    end
    return counts
end

function ns:ClearErrors()
    local list = Store()
    if list then
        wipe(list)
    end
    wipe(pending)
end

-- func(entry, isNew) after every recorded error (also repeats).
function ns:AddErrorListener(func)
    listeners[#listeners + 1] = func
end

-- BugGrabber (optional, third-party): its database also holds errors from hooks and timers that never
-- pass through SafeCall. Only this session's errors that point at our files are taken over. BugGrabber
-- also gets every SafeCall error (geterrorhandler), so only what its counter has on top of what we
-- already counted this session is added. Returns how many entries changed.
function ns:ImportBugGrabber()
    local grabber = BugGrabber
    if type(grabber) ~= "table" or type(grabber.GetDB) ~= "function" then
        return 0
    end
    FlushPending()
    local ok, db = pcall(grabber.GetDB, grabber)
    if not ok or type(db) ~= "table" then
        return 0
    end
    local session
    if type(grabber.GetSessionId) == "function" then
        local okSession, id = pcall(grabber.GetSessionId, grabber)
        session = okSession and id or nil
    end
    local changed = 0
    for _, err in ipairs(db) do
        if type(err) == "table" and type(err.message) == "string" and (session == nil or err.session == session) then
            local module = self:GetErrorModule(err.message) or self:GetErrorModule(err.stack)
            local extra = (tonumber(err.counter) or 1) - (counted[self:AnonymizeText(err.message)] or 0)
            if module and extra > 0 then
                self:RecordError(err.message, "BugGrabber", type(err.stack) == "string" and err.stack or nil,
                    module, extra)
                changed = changed + 1
            end
        end
    end
    return changed
end

local owner = {}
ns:RegisterEvent("PLAYER_LOGIN", owner, function()
    ns:UnregisterEvent("PLAYER_LOGIN", owner)
    FlushPending()
end)
