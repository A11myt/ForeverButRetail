-- Headless WoW simulator for ForeverButRetail (see tools/sim/README.md).
-- Usage: lua5.1 tools/sim/sim.lua [options]   (normally via tools/sim/run.sh)
--   --disable <Addon>     load without this add-on (repeatable)
--   --only <Addon>        load the base and only this extension
--   --extra <dir>         load an additional add-on folder (repository-relative), e.g. the test fixture
--   --scenario <name>     run only scenarios whose file name contains <name> (repeatable)
--   --locale <deDE|enUS>  client locale (default enUS)
--   --class <CLASS>       player class (default PALADIN)
--   --sv <file>           SavedVariables fixture (Lua file returning { ForeverButRetailDB = ..., ... })
--   --save-sv <file>      write the SavedVariables after logout (for a second "after /reload" run)
--   --label <text>        name of this run in the summary
--   --warnings            list warnings (unknown globals, undocumented API, ...)
--   --strict              warnings count as errors
--   --verbose             error tracebacks
--   --chat                print chat output
--   --framexml <file>     generated Blizzard UI data (default tools/sim/.cache/framexml.lua)

local scriptDir = arg[0]:match("^(.*)/[^/]*$") or "."
local root = scriptDir .. "/../.."
package.path = scriptDir .. "/lib/?.lua;" .. package.path

local options = { disable = {}, scenarios = {}, extra = {}, locale = "enUS", class = "PALADIN",
    framexml = scriptDir .. "/.cache/framexml.lua" }
local i = 1
while i <= #arg do
    local a = arg[i]
    local function Value()
        i = i + 1
        if not arg[i] then
            error("missing value for " .. a)
        end
        return arg[i]
    end
    if a == "--disable" then options.disable[Value()] = true
    elseif a == "--only" then options.only = Value()
    elseif a == "--extra" then options.extra[#options.extra + 1] = Value()
    elseif a == "--scenario" then options.scenarios[#options.scenarios + 1] = Value()
    elseif a == "--locale" then options.locale = Value()
    elseif a == "--class" then options.class = Value():upper()
    elseif a == "--sv" then options.sv = Value()
    elseif a == "--save-sv" then options.saveSV = Value()
    elseif a == "--label" then options.label = Value()
    elseif a == "--framexml" then options.framexml = Value()
    elseif a == "--warnings" then options.warnings = true
    elseif a == "--strict" then options.strict = true
    elseif a == "--verbose" then options.verbose = true
    elseif a == "--chat" then options.chat = true
    else
        io.stderr:write("unknown option " .. a .. "\n")
        os.exit(2)
    end
    i = i + 1
end

local report = require("report")
report.verbose = options.verbose
report.allow = dofile(scriptDir .. "/allow.lua")
local Engine = require("engine")
local Loader = require("loader")
local BASE = "ForeverButRetail"

local Sim = Engine.New(root, options, report)
Sim.allowedGlobals = { [BASE] = true }
Sim.loadedBlizzard = {}
require("mocks")(Sim)

-- Self-check: hand mocks in C_* namespaces must exist in the Forever API documentation.
for name, value in pairs(Sim.G) do
    if type(name) == "string" and name:match("^C_") and type(value) == "table" then
        for key in pairs(value) do
            if not Sim.api.functions[name .. "." .. key] then
                report:Error("sim", ("Mock %s.%s ist nicht in der API-Doku – Mock entfernen"):format(name, key))
            end
        end
    end
end

-- Self-check: global hand mocks must exist in Forever (API docs or Blizzard UI), otherwise add-on code
-- calling them passes here and fails ingame.
for name, value in pairs(Sim.G) do
    if type(name) == "string" and type(value) == "function" and _G[name] ~= value and not Sim.api.functions[name]
        and not Sim.fx.globals[name] then
        report:Error("sim", ("Mock %s existiert in Forever nicht (weder API-Doku noch Blizzard-UI) – Mock entfernen"):format(name))
    end
end

-- SavedVariables fixture.
local saved
if options.sv then
    local chunk = assert(loadfile(options.sv))
    saved = chunk()
end

-- Add-ons ----------------------------------------------------------------------------------------------
local discovered = Loader.Discover(root, BASE, options.extra)
Sim.addonList = {}
for _, addon in ipairs(discovered) do
    local skip = addon.wip or options.disable[addon.name]
        or (options.only and addon.name ~= BASE and addon.name ~= options.only)
    addon.enabled = not skip
    Sim.addonList[#Sim.addonList + 1] = addon
end
for _, addon in ipairs(Loader.Order(Sim.addonList)) do
    if addon.enabled then
        report.scenario = "load " .. addon.name
        Loader.Load(Sim, addon, saved)
    end
end

-- Scenarios ----------------------------------------------------------------------------------------------
local T = {}
T.__index = T

function T:Fire(event, ...) Sim:FireEvent(event, ...) end
function T:Advance(seconds, step) Sim:AdvanceTime(seconds, step) end
function T:Check(ok, message) return report:Check(ok and true or false, message) end
function T:Loaded(name)
    for _, addon in ipairs(Sim.addonList) do
        if addon.name == name then
            return addon.loaded
        end
    end
    return false
end
function T:Module(name) return self.ns and self.ns.modules and self.ns.modules[name] end
function T:Combat(on)
    if on then
        Sim:FireEvent("PLAYER_REGEN_DISABLED")
        Sim.world.inCombat = true
    else
        Sim.world.inCombat = false
        Sim:FireEvent("PLAYER_REGEN_ENABLED")
    end
end
-- Runs a slash command like the chat box: "/fbr list".
function T:Slash(text)
    local command, rest = text:match("^(/%S+)%s*(.-)$")
    local slashList = rawget(Sim.G, "SlashCmdList")
    for name, handler in pairs(slashList) do
        for n = 1, 10 do
            local alias = rawget(Sim.G, "SLASH_" .. name .. n)
            if alias and alias:lower() == command:lower() then
                Sim:SafeCall("slash " .. text, handler, rest, nil)
                return true
            end
        end
    end
    report:Check(false, "Slash-Befehl unbekannt: " .. command)
    return false
end
function T:Frame(name) return Sim.env[name] end
function T:Show(name)
    local frame = Sim.env[name]
    if self:Check(frame ~= nil, "Frame fehlt: " .. name) then
        Sim.widgetState[frame].shown = false
        frame:Show()
    end
    return frame
end
function T:Hide(name)
    local frame = Sim.env[name]
    if frame then
        frame:Hide()
    end
end
function T:Calls(name) return Sim:CallCount(name) end
function T:CallArgs(name) return Sim.calls[name] or {} end
function T:ChatContains(pattern)
    for _, line in ipairs(Sim.chat) do
        if line:find(pattern) then
            return true
        end
    end
    return false
end
function T:ClearChat() Sim.chat = {} end
function T:ErrorCount() return #report.errors end
-- Calls a (possibly hooked) Blizzard function like Blizzard's own code would.
function T:CallBlizzard(name, ...) return Sim.env[name](...) end
function T:RunScript(frame, script, ...) Sim:RunScript(frame, script, ...) end

local t = setmetatable({ sim = Sim, world = Sim.world, env = Sim.env }, T)

local listing = io.popen('ls -1 "' .. scriptDir .. '/scenarios" 2>/dev/null')
local files = {}
for name in listing:lines() do
    if name:match("%.lua$") then
        files[#files + 1] = name
    end
end
listing:close()
table.sort(files)

local function Selected(file)
    if #options.scenarios == 0 then
        return true
    end
    if file:match("^01_") then
        return true -- login is the base of every other scenario
    end
    for _, pattern in ipairs(options.scenarios) do
        if file:find(pattern, 1, true) then
            return true
        end
    end
    return false
end

for _, file in ipairs(files) do
    if Selected(file) then
        local scenario = dofile(scriptDir .. "/scenarios/" .. file)
        report.scenario = scenario.name or file
        t.ns = rawget(Sim.G, BASE)
        local needs = scenario.needs
        if needs and not t:Loaded(needs) then
            report.checks.skipped = (report.checks.skipped or 0) + 1
        else
            local ok, err = xpcall(function() scenario.run(t) end, debug.traceback)
            if not ok then
                report:Error("scenario", err:match("^[^\n]*"), err)
            end
        end
    end
end

-- SavedVariables output (after the logout scenario).
local function Serialize(value, indent, seen)
    local kind = type(value)
    if kind == "string" then
        return ("%q"):format(value)
    elseif kind == "number" or kind == "boolean" then
        return tostring(value)
    elseif kind ~= "table" then
        report:Error("savedvariables", "nicht speicherbarer Wert vom Typ " .. kind .. " in SavedVariables")
        return "nil"
    end
    if seen[value] then
        report:Error("savedvariables", "Zyklus in SavedVariables")
        return "nil"
    end
    seen[value] = true
    local keys = {}
    for key in pairs(value) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        if type(a) == type(b) and (type(a) == "string" or type(a) == "number") then
            return a < b
        end
        return type(a) < type(b)
    end)
    local parts = {}
    for _, key in ipairs(keys) do
        parts[#parts + 1] = indent .. "  [" .. Serialize(key, "", seen) .. "] = " .. Serialize(value[key], indent .. "  ", seen) .. ","
    end
    seen[value] = nil
    return "{\n" .. table.concat(parts, "\n") .. "\n" .. indent .. "}"
end

if options.saveSV then
    local out = assert(io.open(options.saveSV, "w"))
    out:write("return {\n")
    for _, addon in ipairs(Sim.addonList) do
        if addon.loaded then
            for _, list in ipairs({ addon.savedVariables, addon.savedVariablesPerCharacter }) do
                for _, name in ipairs(list) do
                    local value = rawget(Sim.G, name)
                    if value ~= nil then
                        out:write(("  [%q] = %s,\n"):format(name, Serialize(value, "  ", {})))
                    end
                end
            end
        end
    end
    out:write("}\n")
    out:close()
end

if options.strict then
    for _, w in ipairs(report.warnings) do
        report:Error("strict", w.kind .. ": " .. w.message)
    end
end

report:Print(options.label or "Simulation", options.warnings)
os.exit(report:Failed() and 1 or 0)
