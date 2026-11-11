local addonName, ns = ...

local L = ns.L

local function FindModule(input)
    input = (input or ""):lower()
    for _, name in ipairs(ns.moduleOrder) do
        if name:lower() == input then
            return name
        end
    end
end

local function ListModules()
    if #ns.moduleOrder == 0 then
        ns:Print(L["NoModules"])
        return
    end
    ns:Print(L["ModuleListHeader"])
    for _, name in ipairs(ns.moduleOrder) do
        local state = ns.modules[name].enabled and L["ModuleStateOn"] or L["ModuleStateOff"]
        print(("  %s: %s"):format(name, state))
    end
end

local function ToggleModule(input, enabled)
    local name = FindModule(input)
    if not name then
        ns:Print(L["ModuleUnknown"], input or "")
        return
    end
    ns:SetModuleEnabled(name, enabled)
    if enabled then
        ns:Print(L["ModuleEnabled"], name)
    else
        ns:Print(L["ModuleDisabled"], name)
    end
end

local moduleCommands = {}

-- Lets a module add "/fbr <command> <args>"; handler(args).
function ns:RegisterSlashCommand(command, handler)
    moduleCommands[command:lower()] = handler
end

-- Runs a module's "/fbr <command>" handler, e.g. from an options button. Returns false if unknown.
function ns:RunSlashCommand(command, args)
    local handler = moduleCommands[(command or ""):lower()]
    if not handler then
        return false
    end
    self:SafeCall(handler, args or "")
    return true
end

local function HandleSlash(message)
    local command, rest = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if moduleCommands[command] then
        ns:SafeCall(moduleCommands[command], rest)
    elseif command == "" then
        ns:ToggleOptions()
    elseif command == "list" then
        ListModules()
    elseif command == "enable" then
        ToggleModule(rest, true)
    elseif command == "disable" then
        ToggleModule(rest, false)
    else
        ns:Print(L["SlashHelp"])
    end
end

SLASH_FOREVERBUTRETAIL1 = "/fbr"
SLASH_FOREVERBUTRETAIL2 = "/foreverbutretail"
SLASH_FOREVERBUTRETAIL3 = "/comfy" -- old name, kept so muscle memory still works
SlashCmdList["FOREVERBUTRETAIL"] = HandleSlash
