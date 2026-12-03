-- Options: every setting registered in Blizzard's settings (Esc → Options → AddOns) is switched to another
-- value and back. Module on/off goes through OnDisable/OnEnable; each module must survive that.
return {
    name = "options",
    run = function(t)
        local settings = t.sim.settings or {}
        t:Check(#settings > 0, "keine Einstellungen registriert (CreateOptions)")
        for _, setting in ipairs(settings) do
            local ok, value = pcall(setting.GetValue, setting)
            if t:Check(ok, "GetValue fehlgeschlagen: " .. tostring(setting.variable)) then
                local other
                if type(value) == "boolean" then
                    other = not value
                elseif type(value) == "number" then
                    other = value + 1
                elseif setting.options then
                    for _, entry in ipairs(setting.options()) do
                        if entry.value ~= value then
                            other = entry.value
                            break
                        end
                    end
                end
                if other ~= nil then
                    t.sim:SafeCall("Setting " .. setting.variable, setting.SetValue, setting, other)
                    t:Advance(0.2)
                    t.sim:SafeCall("Setting " .. setting.variable, setting.SetValue, setting, value)
                    t:Advance(0.2)
                    t:Check(setting:GetValue() == value, "Einstellung lässt sich nicht zurücksetzen: " .. setting.variable)
                end
            end
        end
        -- Buttons (preview, reset ...) without confirmation; destructive ones need a second click.
        for _, init in ipairs(t.sim.settingButtons or {}) do
            local data = init:GetData()
            if data.OnButtonClick then
                t.sim:SafeCall("Button " .. tostring(data.name), data.OnButtonClick)
            end
        end
        t:Advance(10)
        t:Check(not t.env.InCombatLockdown(), "noch im Kampf")
        for _, name in ipairs(t.ns.moduleOrder) do
            local module = t.ns.modules[name]
            t:Check(module.enabled == (module.db.enabled and true or false),
                "Modulzustand passt nicht zur Einstellung: " .. name)
        end
    end,
}
