-- Reset (Core/Reset.lua): "reset settings" per module and "reset all" put every option back to its
-- default and the module on/off switch too, but keep collected data in the same tables and the setup
-- wizard's choices (noReset). /fbr reset needs the same command twice.
local DATA_KEY = "simCollectedData"

-- Switches every resettable option of a module away from its default; returns how many.
local function Scramble(t, module)
    local ns, changed = t.ns, 0
    for _, option in ipairs(module.options or {}) do
        local kind = ns:GetOptionType(option)
        local default = ns:GetOptionDefault(module, option)
        if not option.noReset and (option.key or option.set) and default ~= nil then
            local other
            if kind == "toggle" then
                other = not default
            elseif kind == "slider" then
                other = default == option.min and option.max or option.min
            elseif kind == "select" then
                for _, entry in ipairs(ns:GetOptionValues(module, option)) do
                    if entry[1] ~= default then
                        other = entry[1]
                        break
                    end
                end
            end
            if other ~= nil then
                ns:SetOptionValue(module, option, other)
                if ns:GetOptionValue(module, option) == other then
                    changed = changed + 1
                end
            end
        end
    end
    return changed
end

local function CheckDefaults(t, module)
    local ns = t.ns
    for _, option in ipairs(module.options or {}) do
        local kind = ns:GetOptionType(option)
        if (kind == "toggle" or kind == "slider" or kind == "select") and not option.noReset and option.key then
            local default = ns:GetOptionDefault(module, option)
            if default ~= nil then
                t:Check(ns:GetOptionValue(module, option) == default,
                    ("%s.%s nicht auf Standard zurückgesetzt"):format(module.name, option.key))
            end
        end
    end
    t:Check((module.db.enabled and true or false) == (module.defaultEnabled ~= false),
        "An/Aus nicht auf Standard: " .. module.name)
    t:Check(type(module.db[DATA_KEY]) == "table" and module.db[DATA_KEY].kept,
        "Zurücksetzen hat gesammelte Daten gelöscht: " .. module.name)
end

local function FindButton(t, labelKey)
    local label = t.ns.L[labelKey]
    for _, init in ipairs(t.sim.settingButtons or {}) do
        local data = init:GetData()
        if data.name == label then
            return data
        end
    end
end

return {
    name = "reset",
    run = function(t)
        local ns = t.ns
        local Setup = t:Module("Setup")
        local setupBefore = Setup and { Setup.db.autoLayout, Setup.db.comfortCVars, Setup.db.setupDone }
        local scrambled = 0
        for _, name in ipairs(ns.moduleOrder) do
            local module = ns.modules[name]
            module.db[DATA_KEY] = { kept = true }
            scrambled = scrambled + Scramble(t, module)
        end
        t:Check(scrambled > 10, "zu wenige Optionen zum Zurücksetzen geändert: " .. scrambled)
        t:Advance(0.5)

        -- One module by slash command: first call only asks.
        local Bars = t:Module("Bars")
        ns:SetModuleEnabled("Bars", false)
        t:ClearChat()
        t:Slash("/fbr reset bars")
        t:Check(not Bars.enabled, "/fbr reset ohne Bestätigung ausgeführt")
        t:Check(t:ChatContains("/fbr reset bars"), "keine Rückfrage im Chat")
        t:Advance(1)
        t:Slash("/fbr reset bars")
        t:Advance(0.5)
        CheckDefaults(t, Bars)
        t:Check(Bars.enabled, "Bars nach dem Zurücksetzen nicht wieder an")
        t:Slash("/fbr reset nosuchmodule")
        t:Slash("/fbr reset")

        -- Confirmation runs out: a late second call only asks again.
        ns:SetModuleEnabled("Bars", false)
        t:Slash("/fbr reset bars")
        t:Advance(6)
        t:Slash("/fbr reset bars")
        t:Check(not Bars.enabled, "abgelaufene Bestätigung trotzdem ausgeführt")
        ns:SetModuleEnabled("Bars", true)

        -- In combat the reset waits for the end of the fight.
        ns:SetModuleEnabled("Bars", false)
        t:Combat(true)
        ns:ResetModuleSettings("Bars", true)
        t:Check(not Bars.enabled, "Zurücksetzen im Kampf sofort ausgeführt")
        t:Combat(false)
        t:Advance(1)
        t:Check(Bars.enabled, "Zurücksetzen nach dem Kampf nicht nachgeholt")

        -- noReset rows keep a non-default value (comfortCVars defaults to on).
        if Setup then
            Setup.db.comfortCVars = false
            setupBefore[2] = false
        end

        -- Everything via the button on the main settings page (second click within 5 s).
        local button = FindButton(t, "Options_ResetAll")
        if t:Check(button ~= nil, "Button „Alle Einstellungen zurücksetzen“ fehlt") then
            local notifies = t:Calls("Setting.NotifyUpdate")
            ns:GetUISettings().minimapButton = false
            button.OnButtonClick()
            t:Check(ns:GetUISettings().minimapButton == false, "Alles zurücksetzen ohne zweiten Klick")
            t:Advance(1)
            button.OnButtonClick()
            t:Advance(0.5)
            for _, name in ipairs(ns.moduleOrder) do
                CheckDefaults(t, ns.modules[name])
            end
            t:Check(ns:GetUISettings().minimapButton == true, "Minimap-Button nicht zurückgesetzt")
            t:Check(t:Calls("Setting.NotifyUpdate") > notifies, "Einstellungsseite nicht aktualisiert")
        end
        t:Check(FindButton(t, "Options_ResetModule") ~= nil, "Button „Einstellungen zurücksetzen“ je Modul fehlt")
        if Setup then
            t:Check(Setup.db.autoLayout == setupBefore[1] and Setup.db.comfortCVars == setupBefore[2]
                and Setup.db.setupDone == setupBefore[3], "Zurücksetzen ändert die Wahl aus dem Einrichtungs-Assistenten")
        end
        for _, name in ipairs(ns.moduleOrder) do
            ns.modules[name].db[DATA_KEY] = nil
        end
        if Setup then
            Setup.db.comfortCVars = true
        end
    end,
}
