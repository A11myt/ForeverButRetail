-- Generates tools/sim/data/api.lua from Blizzard_APIDocumentationGenerated (blizzard-ui, branch forever).
-- Usage: lua5.1 tools/sim/gen/api_docs.lua <build> <doc files...> > tools/sim/data/api.lua
-- Each documentation file is a Lua table passed to APIDocumentation:AddDocumentationTable; it is run in
-- a sandbox where unknown globals (Enum.X.Y inside the docs) resolve to harmless placeholders.

local build = arg[1]
local systems = {}

local function Placeholder(path)
    return setmetatable({}, {
        __index = function(_, key)
            return Placeholder(path .. "." .. tostring(key))
        end,
        __tostring = function()
            return path
        end,
        -- Some docs compute values from other constants (MAX + 1); the result is not used here.
        __add = function() return 0 end,
        __sub = function() return 0 end,
        __mul = function() return 0 end,
        __div = function() return 0 end,
        __unm = function() return 0 end,
    })
end

local sandbox = setmetatable({
    APIDocumentation = {
        AddDocumentationTable = function(_, tbl)
            systems[#systems + 1] = tbl
        end,
    },
}, {
    __index = function(_, key)
        return Placeholder(key)
    end,
})

for i = 2, #arg do
    local chunk, err = loadfile(arg[i])
    if not chunk then
        io.stderr:write("skip " .. arg[i] .. ": " .. tostring(err) .. "\n")
    else
        setfenv(chunk, sandbox)
        local ok, runErr = pcall(chunk)
        if not ok then
            io.stderr:write("error " .. arg[i] .. ": " .. tostring(runErr) .. "\n")
        end
    end
end

-- "type", "type?" (nilable), "[]inner" (array of inner), "[]inner?" (nilable array).
local function TypeSpec(field)
    local spec = tostring(field.Type)
    if field.InnerType then
        spec = "[]" .. tostring(field.InnerType)
    elseif field.Mixin then
        spec = spec .. "@" .. tostring(field.Mixin)
    end
    if field.Nilable then
        spec = spec .. "?"
    end
    return spec
end

local function Returns(func)
    local list = {}
    for _, ret in ipairs(func.Returns or {}) do
        list[#list + 1] = TypeSpec(ret)
    end
    return list
end

local out = { build = build, functions = {}, namespaces = {}, events = {}, enums = {}, constants = {},
    structures = {}, widgets = {} }

local function IsPrimitive(value)
    local kind = type(value)
    return kind == "number" or kind == "string" or kind == "boolean"
end

for _, system in ipairs(systems) do
    if system.Type == "ScriptObject" then
        local methods = {}
        for _, func in ipairs(system.Functions or {}) do
            methods[func.Name] = Returns(func)
        end
        out.widgets[system.Name] = methods
    else
        local namespace = system.Namespace
        if namespace then
            out.namespaces[namespace] = true
        end
        for _, func in ipairs(system.Functions or {}) do
            local key = namespace and (namespace .. "." .. func.Name) or func.Name
            out.functions[key] = Returns(func)
        end
        for _, event in ipairs(system.Events or {}) do
            local payload = {}
            for _, field in ipairs(event.Payload or {}) do
                payload[#payload + 1] = TypeSpec(field)
            end
            out.events[event.LiteralName] = payload
        end
    end
    for _, tbl in ipairs(system.Tables or {}) do
        if tbl.Type == "Enumeration" then
            local values = {}
            for _, value in ipairs(tbl.Fields or {}) do
                if IsPrimitive(value.EnumValue) then
                    values[value.Name] = value.EnumValue
                end
            end
            out.enums[tbl.Name] = values
        elseif tbl.Type == "Constants" then
            local values = {}
            for _, value in ipairs(tbl.Values or {}) do
                if IsPrimitive(value.Value) then
                    values[value.Name] = value.Value
                end
            end
            out.constants[tbl.Name] = values
        elseif tbl.Type == "Structure" then
            local fields = {}
            for _, field in ipairs(tbl.Fields or {}) do
                fields[#fields + 1] = { field.Name, TypeSpec(field) }
            end
            out.structures[tbl.Name] = fields
        end
    end
end

-- Deterministic serializer (sorted keys), so regenerating gives a clean diff.
local function SortedKeys(tbl)
    local keys = {}
    for key in pairs(tbl) do
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        if type(a) == type(b) then
            return a < b
        end
        return type(a) == "number"
    end)
    return keys
end

local function IsArray(tbl)
    local count = 0
    for _ in pairs(tbl) do
        count = count + 1
    end
    return count == #tbl
end

local function Key(key)
    if type(key) == "string" and key:match("^[%a_][%w_]*$") then
        return key
    end
    return "[" .. string.format("%q", key) .. "]"
end

local function Serialize(value, indent, inline)
    if type(value) == "string" then
        return string.format("%q", value)
    elseif type(value) ~= "table" then
        return tostring(value)
    end
    if IsArray(value) then
        local parts = {}
        for _, item in ipairs(value) do
            parts[#parts + 1] = Serialize(item, indent, true)
        end
        return "{ " .. table.concat(parts, ", ") .. (#parts > 0 and " }" or "}")
    end
    local parts = {}
    local inner = indent .. "    "
    for _, key in ipairs(SortedKeys(value)) do
        local item = value[key]
        if inline then
            parts[#parts + 1] = Key(key) .. " = " .. Serialize(item, inner, true)
        else
            parts[#parts + 1] = inner .. Key(key) .. " = " .. Serialize(item, inner, type(item) ~= "table" or indent ~= "") .. ","
        end
    end
    if inline then
        return "{ " .. table.concat(parts, ", ") .. " }"
    end
    return "{\n" .. table.concat(parts, "\n") .. "\n" .. indent .. "}"
end

io.write("-- GENERATED by tools/sim/gen/api_docs.lua from Blizzard_APIDocumentationGenerated (wow-ui-source, branch forever).\n")
io.write("-- Do not edit; regenerate with tools/sim/gen/generate.sh.\n")
io.write("return " .. Serialize(out, "", false) .. "\n")
