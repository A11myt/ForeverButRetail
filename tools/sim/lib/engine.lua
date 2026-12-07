-- Core of the simulator: global environment, API stubs from the documentation, clock and event bus.
local Engine = {}

local NUMBER_TYPES = {
    number = true, luaIndex = true, uiUnit = true, time_t = true, fileID = true, BigUInteger = true,
    BigInteger = true, size = true, WOWMONEY = true, Seconds = true, Milliseconds = true, normalizedValue = true,
    FrameTime = true, SingleColorValue = true, uiFontHeight = true, SoundHandle = true, ClubId = true,
    ClubStreamId = true, VoiceChatID = true, CalendarEventID = true, UnitCastBarID = true,
}
local STRING_TYPES = {
    string = true, cstring = true, WOWGUID = true, textureKit = true, textureAtlas = true, stringView = true,
    FramePoint = true, DrawLayer = true, JustifyHorizontal = true, JustifyVertical = true, FileAsset = true,
    kstringLfgListApplicant = true, kstringLfgListSearch = true, UnitToken = true, FrameStrata = true,
}

function Engine.New(root, options, report)
    local Sim = {
        root = root,
        options = options,
        report = report,
        api = dofile(root .. "/tools/sim/data/api.lua"),
        fx = dofile(options.framexml),
        sources = {},       -- chunk name -> addon name
        calls = {},         -- "Name" -> list of argument lists (stub/mocks protocol, first 200 kept)
        callCounts = {},    -- "Name" -> number of calls (not capped)
        onUpdate = {},       -- strong: the client never frees frames, so OnUpdate handlers keep running
        playingAnimations = setmetatable({}, { __mode = "k" }),
        subscriptions = {}, -- event -> ordered list of { frame, units }
        timers = {},
        now = 1000,
        chat = {},
        tooltipPostCalls = {},
        world = {},
    }
    setmetatable(Sim, { __index = Engine })
    Sim.G = {}
    Sim.env = setmetatable({}, {
        -- No tail call: AddonCaller counts stack levels.
        __index = function(_, key)
            local value = Sim:ResolveGlobal(key)
            return value
        end,
        __newindex = function(_, key, value)
            Sim:SetGlobal(key, value)
        end,
    })
    Sim.G._G = Sim.env
    require("widgets")(Sim)
    return Sim
end

-- Call sites ---------------------------------------------------------------------------------------------

-- Addon name and "file:line" of the add-on code at stack level `level` (relative to the caller), or nil.
-- walk = true: nearest add-on code from there upwards, skipping simulator frames, C frames (pcall) and tail
-- calls – so pcall(frame.Hide, frame) or hooked methods are still attributed to the add-on (combat lock).
-- Without walk only the direct caller counts (global lookups the simulator itself does stay silent).
function Engine:AddonCaller(level, walk)
    local first = (level or 2) + 1
    for depth = first, walk and 40 or first do
        local info = debug.getinfo(depth, "Sl")
        if not info then
            return nil
        end
        if self.sources[info.source] then
            return self.sources[info.source], info.source:sub(2) .. ":" .. tostring(info.currentline)
        end
    end
end

local function Traceback(message)
    return debug.traceback(tostring(message), 2)
end

-- Runs add-on code (script handlers, timers, events) and reports errors instead of aborting.
function Engine:SafeCall(label, func, ...)
    local args, count = { ... }, select("#", ...)
    local ok, result = xpcall(function()
        return func(unpack(args, 1, count))
    end, Traceback)
    if not ok then
        local message = result:match("^[^\n]*")
        self.report:Error("lua", message .. "  [" .. label .. "]", result)
    end
    return ok
end

function Engine:RecordCall(name, ...)
    local list = self.calls[name]
    if not list then
        list = {}
        self.calls[name] = list
    end
    if #list < 200 then
        list[#list + 1] = { ... }
    end
    self.callCounts[name] = (self.callCounts[name] or 0) + 1
end

function Engine:CallCount(name)
    return self.callCounts[name] or 0
end

-- Default return values -----------------------------------------------------------------------------------

function Engine:DefaultFor(spec, depth)
    if spec:sub(-1) == "?" then
        return nil
    end
    if spec:sub(1, 2) == "[]" then
        return {}
    end
    local kind = spec:gsub("@.*", "")
    if kind == "bool" then
        return false
    elseif NUMBER_TYPES[kind] then
        return 0
    elseif STRING_TYPES[kind] then
        return ""
    elseif kind == "table" then
        return {}
    elseif self.api.enums[kind] then
        local lowest
        for _, value in pairs(self.api.enums[kind]) do
            if type(value) == "number" and (not lowest or value < lowest) then
                lowest = value
            end
        end
        return lowest or 0
    elseif self.api.structures[kind] and (depth or 0) < 3 then
        local result = {}
        for _, field in ipairs(self.api.structures[kind]) do
            result[field[1]] = self:DefaultFor(field[2], (depth or 0) + 1)
        end
        return result
    elseif kind == "colorRGB" or kind == "colorRGBA" then
        return self.env.CreateColor(1, 1, 1, 1)
    elseif kind == "vector2" then
        return self.env.CreateVector2D(0, 0)
    end
    return nil
end

function Engine:Defaults(returns)
    local values = {}
    for i, spec in ipairs(returns) do
        values[i] = self:DefaultFor(spec)
    end
    return unpack(values, 1, #returns)
end

function Engine:Stub(fullName, returns)
    return function(...)
        self:RecordCall(fullName, ...)
        return self:Defaults(returns)
    end
end

-- Globals ------------------------------------------------------------------------------------------------

local function IsConstantName(name)
    return name:match("^[A-Z][A-Z0-9_]*$") ~= nil
end

function Engine:Namespace(name)
    local namespace = {}
    local sim = self
    return setmetatable(namespace, {
        __index = function(_, key)
            local returns = sim.api.functions[name .. "." .. key]
            if returns then
                local stub = sim:Stub(name .. "." .. key, returns)
                rawset(namespace, key, stub)
                return stub
            end
            local addon, where = sim:AddonCaller(2)
            if addon then
                sim.report:Warn("api", name .. "." .. tostring(key), ("%s.%s ist nicht dokumentiert (%s, %s) – Aufruf würde fehlschlagen"):format(
                    name, tostring(key), addon, where))
            end
            return nil
        end,
        __newindex = function(_, key, value)
            local addon, where = sim:AddonCaller(2)
            if addon then
                sim.report:Error("taint", ("%s überschreibt %s.%s (%s)"):format(addon, name, tostring(key), where))
            end
            rawset(namespace, key, value)
        end,
    })
end

-- Mixin/table from FrameXML with stub methods (incl. methods of the mixins it was built from).
function Engine:BlizzardTable(name, seen)
    seen = seen or {}
    if seen[name] then
        return {}
    end
    seen[name] = true
    local tbl = {}
    for _, base in ipairs(self.fx.mixins[name] or {}) do
        local baseTable = rawget(self.G, base) or (self.fx.globals[base] == "t" and self:BlizzardTable(base, seen))
        if type(baseTable) == "table" then
            for key, value in pairs(baseTable) do
                tbl[key] = value
            end
        end
    end
    for _, method in ipairs(self.fx.methods[name] or {}) do
        local fullName = name .. "." .. method
        tbl[method] = function(...)
            self:RecordCall(fullName, ...)
        end
    end
    return tbl
end

-- Global lookup like the client: hand mocks, documented API, Blizzard UI globals (FrameXML), else nil.
function Engine:ResolveGlobal(key, silent)
    local value = rawget(self.G, key)
    if value ~= nil then
        return value
    end
    if type(key) ~= "string" then
        return nil
    end
    if self.lazyGlobals and self.lazyGlobals[key] then
        value = self.lazyGlobals[key]()
    elseif self.api.namespaces[key] then
        value = self:Namespace(key)
    elseif self.api.functions[key] then
        value = self:Stub(key, self.api.functions[key])
    elseif self.fx.owner[key] then
        self:ResolveGlobal(self.fx.owner[key], true)
        value = rawget(self.G, key)
        if value == nil then
            return nil
        end
    else
        local kind = self.fx.globals[key]
        if kind == "frame" then
            value = self:InstantiateBlizzardFrame(key) or self:CreateWidget("Frame", key, self.env.UIParent, nil, true)
        elseif kind == "font" then
            value = self:CreateFont(key)
        elseif kind == "f" then
            value = self:Stub(key, {})
        elseif kind == "t" then
            value = self:BlizzardTable(key)
        elseif kind == "s" then
            value = key
        elseif kind == "n" then
            value = self.fx.numbers and self.fx.numbers[key] or 1
        elseif kind == "c" or kind == "cx" then
            if kind == "cx" and not silent then
                local addon, where = self:AddonCaller(3)
                if addon then
                    self.report:Warn("api", key, ("%s wird nur von Blizzard-Code anderer Spielversionen benutzt (%s, %s)"):format(
                        key, addon, where))
                end
            end
            -- Client globals: GlobalStrings (CAPS) or C functions.
            value = IsConstantName(key) and key or self:Stub(key, {})
        elseif (kind == "co" or kind == "cxo") and IsConstantName(key) then
            value = key -- GlobalString (ITEM_LEVEL:format(...)); the text itself is not known here
        elseif kind == "co" or kind == "cxo" then
            -- Objects Blizzard code uses but no Forever UI file creates: absent unless mocked (UIParent ...).
            if not silent then
                local addon, where = self:AddonCaller(3)
                if addon then
                    self.report:Warn("global", key, ("%s wird von keiner Forever-UI-Datei erzeugt, im Simulator nil (%s, %s)"):format(
                        key, addon, where))
                end
            end
            return nil
        elseif kind == "v" then
            -- Set by Blizzard code from an expression the generator cannot evaluate: present ingame, value
            -- unknown here. nil without a misleading "unknown global" warning.
            return nil
        end
    end
    if value == nil then
        if not silent and not (self.allowedGlobals and self.allowedGlobals[key]) then
            local addon, where = self:AddonCaller(3)
            if addon then
                self.report:Warn("global", key, ("unbekanntes Global %s (%s, %s) – fehlt in Forever-API und Blizzard-UI"):format(
                    key, addon, where))
            end
        end
        return nil
    end
    rawset(self.G, key, value)
    return value
end

-- Globals an add-on may create (AGENTS.md: SavedVariables, slash commands, the extension API).
function Engine:IsAllowedGlobal(key)
    return self.allowedGlobals[key] or key:match("^SLASH_[A-Z0-9_]+$") ~= nil or key:match("^BINDING_") ~= nil
end

function Engine:SetGlobal(key, value)
    local addon, where = self:AddonCaller(3)
    if addon and type(key) == "string" and not self:IsAllowedGlobal(key) then
        local known = rawget(self.G, key) ~= nil or self.fx.globals[key] or self.api.functions[key]
            or self.api.namespaces[key]
        if known then
            self.report:Error("taint", ("%s überschreibt Blizzard-Global %s (%s)"):format(addon, key, where))
        else
            self.report:Error("global", ("%s setzt globale Variable %s (%s)"):format(addon, key, where))
        end
    end
    rawset(self.G, key, value)
end

-- Clock and timers -----------------------------------------------------------------------------------------

function Engine:AddTimer(delay, callback, iterations, handle)
    if type(callback) ~= "function" then
        error("C_Timer: callback must be a function", 3)
    end
    handle = handle or {}
    local timer = { at = self.now + math.max(delay or 0, 0), delay = delay or 0, callback = callback,
        iterations = iterations, handle = handle }
    handle.timer = timer
    self.timers[#self.timers + 1] = timer
    return handle
end

local function RunTimers(self)
    -- Timers created while running (C_Timer.After(0, f) inside a timer) run on the next frame, like ingame.
    local tick = {}
    for _, timer in ipairs(self.timers) do
        tick[timer] = true
    end
    while true do
        local due, dueIndex
        for i, timer in ipairs(self.timers) do
            if tick[timer] and timer.at <= self.now and (not due or timer.at < due.at) then
                due, dueIndex = timer, i
            end
        end
        if not due then
            return
        end
        table.remove(self.timers, dueIndex)
        if not due.handle.cancelled then
            self:SafeCall("C_Timer", due.callback, due.handle)
            if due.iterations ~= false and not due.handle.cancelled then
                local left = due.iterations and due.iterations - 1
                if left == nil or left > 0 then
                    due.iterations = left
                    due.at = self.now + math.max(due.delay, 0.01)
                    tick[due] = nil
                    self.timers[#self.timers + 1] = due
                end
            end
        end
    end
end

-- Advances the simulated time in frames of `step` seconds: timers, OnUpdate handlers, animations.
function Engine:AdvanceTime(seconds, step)
    step = step or 0.1
    local target = self.now + seconds
    while self.now < target - 1e-9 do
        local delta = math.min(step, target - self.now)
        self.now = self.now + delta
        RunTimers(self)
        local frames = {}
        for frame in pairs(self.onUpdate) do
            frames[#frames + 1] = frame
        end
        for _, frame in ipairs(frames) do
            if self:IsFrameVisible(frame) then
                self:RunScript(frame, "OnUpdate", delta)
            end
        end
        local groups = {}
        for group in pairs(self.playingAnimations) do
            groups[#groups + 1] = group
        end
        for _, group in ipairs(groups) do
            self:FinishAnimation(group)
        end
    end
end

-- Events -------------------------------------------------------------------------------------------------

function Engine:SubscribeEvent(frame, event, units)
    local list = self.subscriptions[event]
    if not list then
        list = {}
        self.subscriptions[event] = list
    end
    for _, entry in ipairs(list) do
        if entry.frame == frame then
            entry.units = units
            return
        end
    end
    list[#list + 1] = { frame = frame, units = units }
end

function Engine:UnsubscribeEvent(frame, event)
    for name, list in pairs(self.subscriptions) do
        if event == nil or name == event then
            for i = #list, 1, -1 do
                if list[i].frame == frame then
                    table.remove(list, i)
                end
            end
        end
    end
end

function Engine:IsSubscribed(frame, event)
    for _, entry in ipairs(self.subscriptions[event] or {}) do
        if entry.frame == frame then
            return true
        end
    end
    return false
end

function Engine:FireEvent(event, ...)
    if not self.api.events[event] then
        self.report:Error("sim", ("Szenario feuert undokumentiertes Event %s"):format(event))
    end
    local list = self.subscriptions[event]
    if not list then
        return
    end
    local snapshot = {}
    for i, entry in ipairs(list) do
        snapshot[i] = entry
    end
    local firstArg = ...
    for _, entry in ipairs(snapshot) do
        if not entry.units or entry.units[firstArg] then
            local handler = self.widgetState[entry.frame].scripts.OnEvent
            if handler then
                self:SafeCall("OnEvent " .. event, handler, entry.frame, event, ...)
            end
            for _, hook in ipairs(self.widgetState[entry.frame].hooks.OnEvent or {}) do
                self:SafeCall("OnEvent hook " .. event, hook, entry.frame, event, ...)
            end
        end
    end
end

-- Tooltip post calls (TooltipDataProcessor) ------------------------------------------------------------------

function Engine:TooltipPostCall(tooltip, kind, data)
    local typeID = self.env.Enum.TooltipDataType[kind]
    for _, entry in ipairs(self.tooltipPostCalls) do
        if entry.type == typeID or entry.type == "ALL" then
            self:SafeCall("TooltipPostCall " .. kind, entry.func, tooltip, data)
        end
    end
end

function Engine:AtlasFile(atlas)
    return "atlas:" .. atlas
end

return Engine
