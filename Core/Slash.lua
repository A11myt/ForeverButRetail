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
    local errors = ns.GetErrorCounts and ns:GetErrorCounts() or {}
    for _, name in ipairs(ns.moduleOrder) do
        local state = ns.modules[name].enabled and L["ModuleStateOn"] or L["ModuleStateOff"]
        if errors[name] then
            state = state .. " " .. L["ModuleErrors"]:format(errors[name])
        end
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
local commandHelp = {} -- command -> { key = locale key, dev = only listed in developer mode }

-- Lets a module add "/fbr <command> <args>"; handler(args). help: locale key of a one-line description
-- for /fbr help (several forms separated by " · "); devOnly: listed only in developer mode.
function ns:RegisterSlashCommand(command, handler, help, devOnly)
    command = command:lower()
    moduleCommands[command] = handler
    commandHelp[command] = help and { key = help, dev = devOnly } or nil
end

-- /fbr help: the base commands, then every loaded module's command with its description.
local function PrintHelp()
    ns:Print(L["Help_Header"])
    for _, key in ipairs({ "Help_Settings", "Help_List", "Help_Toggle", "Help_Help" }) do
        print("  " .. L[key])
    end
    local commands = {}
    for command in pairs(moduleCommands) do
        local help = commandHelp[command]
        if not (help and help.dev and not ns:IsDevMode()) then
            commands[#commands + 1] = command
        end
    end
    table.sort(commands)
    for _, command in ipairs(commands) do
        local help = commandHelp[command]
        print("  " .. (help and L[help.key] or ("/fbr " .. command)))
    end
end

function ns:PrintSlashHelp()
    PrintHelp()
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
        PrintHelp()
    end
end

SLASH_FOREVERBUTRETAIL1 = "/fbr"
SLASH_FOREVERBUTRETAIL2 = "/foreverbutretail"
SLASH_FOREVERBUTRETAIL3 = "/comfy" -- old name, kept so muscle memory still works
SlashCmdList["FOREVERBUTRETAIL"] = HandleSlash
