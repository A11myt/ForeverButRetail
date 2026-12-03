-- Finds the add-ons of the repository (base + Extensions/*), parses their TOCs and loads them like the
-- client: dependencies first, otherwise alphabetical; files in TOC order with (addonName, ns) as varargs;
-- SavedVariables as globals before ADDON_LOADED.
local Loader = {}

local function ReadFile(path)
    local handle = io.open(path, "rb")
    if not handle then
        return nil
    end
    local text = handle:read("*a")
    handle:close()
    return text
end

local function Exists(path)
    local handle = io.open(path, "rb")
    if handle then
        handle:close()
        return true
    end
    return false
end

local function SplitList(value)
    local list = {}
    for item in (value or ""):gmatch("[^,%s]+") do
        list[#list + 1] = item
    end
    return list
end

function Loader.ParseToc(path)
    local text = ReadFile(path)
    if not text then
        return nil
    end
    local toc = { headers = {}, files = {} }
    text = text:gsub("^\239\187\191", "")
    for line in (text .. "\n"):gmatch("([^\r\n]*)\r?\n") do
        local key, value = line:match("^##%s*([^:]+):%s*(.-)%s*$")
        if key then
            toc.headers[key] = value
        elseif not line:match("^%s*#") and line:match("%S") then
            toc.files[#toc.files + 1] = (line:gsub("^%s+", ""):gsub("%s+$", ""):gsub("\\", "/"))
        end
    end
    return toc
end

-- dir = repository-relative folder of the add-on ("" for the base).
local function MakeAddon(root, dir, name)
    local tocPath = root .. "/" .. (dir ~= "" and dir .. "/" or "") .. name .. ".toc"
    local toc = Loader.ParseToc(tocPath)
    if not toc then
        return nil
    end
    local h = toc.headers
    return {
        name = name, dir = dir, headers = h, files = toc.files, enabled = true, loaded = false,
        deps = SplitList(h.Dependencies or h.RequiredDeps or h.Dep),
        optionalDeps = SplitList(h.OptionalDeps or h.OptionalDep),
        savedVariables = SplitList(h.SavedVariables),
        savedVariablesPerCharacter = SplitList(h.SavedVariablesPerCharacter),
        wip = dir ~= "" and Exists(root .. "/" .. dir .. "/.wip"),
    }
end

function Loader.Discover(root, baseName, extraDirs)
    local addons = { MakeAddon(root, "", baseName) }
    for _, dir in ipairs(extraDirs or {}) do
        local addon = MakeAddon(root, dir, dir:match("([^/]+)/*$"))
        if addon then
            addons[#addons + 1] = addon
        end
    end
    local listing = io.popen('ls -1 "' .. root .. '/Extensions" 2>/dev/null')
    for entry in listing:lines() do
        local addon = MakeAddon(root, "Extensions/" .. entry, entry)
        if addon then
            addons[#addons + 1] = addon
        end
    end
    listing:close()
    return addons
end

-- Client order: alphabetical by name, but (optional) dependencies first.
function Loader.Order(addons)
    local byName, ordered, visiting = {}, {}, {}
    for _, addon in ipairs(addons) do
        byName[addon.name] = addon
    end
    local function Visit(addon)
        if addon.ordered or visiting[addon] then
            return
        end
        visiting[addon] = true
        for _, list in ipairs({ addon.deps, addon.optionalDeps }) do
            for _, dep in ipairs(list) do
                if byName[dep] then
                    Visit(byName[dep])
                end
            end
        end
        addon.ordered = true
        ordered[#ordered + 1] = addon
    end
    local sorted = {}
    for _, addon in ipairs(addons) do
        sorted[#sorted + 1] = addon
    end
    table.sort(sorted, function(a, b) return a.name:lower() < b.name:lower() end)
    for _, addon in ipairs(sorted) do
        Visit(addon)
    end
    return ordered
end

-- Loads one add-on. Returns false if it cannot load (missing dependency, file error).
function Loader.Load(Sim, addon, savedVariables)
    for _, dep in ipairs(addon.deps) do
        local depAddon
        for _, other in ipairs(Sim.addonList) do
            if other.name == dep then
                depAddon = other
            end
        end
        if not (depAddon and depAddon.loaded) then
            Sim.report:Warn("load", addon.name, ("%s nicht geladen: Abhängigkeit %s fehlt"):format(addon.name, dep))
            return false
        end
    end
    -- The base is the namespace of its own files; extensions get a fresh table (they use ForeverButRetail).
    local ns = {}
    for _, file in ipairs(addon.files) do
        local relative = (addon.dir ~= "" and addon.dir .. "/" or "") .. file
        if file:lower():match("%.xml$") then
            Sim.report:Warn("load", relative, ("XML-Datei %s wird nicht simuliert"):format(relative))
        else
            local source = ReadFile(Sim.root .. "/" .. relative)
            if not source then
                Sim.report:Error("load", ("%s: Datei aus der TOC fehlt: %s"):format(addon.name, relative))
            else
                source = source:gsub("^\239\187\191", "")
                local chunk, err = loadstring(source, "@" .. relative)
                if not chunk then
                    Sim.report:Error("syntax", err)
                else
                    Sim.sources["@" .. relative] = addon.name
                    setfenv(chunk, Sim.env)
                    Sim:SafeCall("load " .. relative, chunk, addon.name, ns)
                end
            end
        end
    end
    for _, list in ipairs({ addon.savedVariables, addon.savedVariablesPerCharacter }) do
        for _, name in ipairs(list) do
            Sim.allowedGlobals[name] = true
            -- Like the client: saved data replaces what the files set; nothing saved leaves it alone.
            if savedVariables and savedVariables[name] ~= nil then
                rawset(Sim.G, name, savedVariables[name])
            end
        end
    end
    addon.loaded = true
    Sim:FireEvent("ADDON_LOADED", addon.name, false)
    return true
end

return Loader
