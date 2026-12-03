-- Login like the client: ADDON_LOADED per add-on (already fired by the loader), PLAYER_LOGIN,
-- PLAYER_ENTERING_WORLD, then the automatic self-test (3 s after login, developer mode only).
return {
    name = "login",
    run = function(t)
        t.world.loggedIn = true
        t:Fire("PLAYER_LOGIN")
        t:Fire("PLAYER_ENTERING_WORLD", true, false)
        t:Fire("UPDATE_BINDINGS")
        t:Advance(5)

        local ns = t.ns
        if not t:Check(ns ~= nil, "Global ForeverButRetail fehlt nach dem Laden") then
            return
        end
        t:Check(ns.loggedIn, "ns.loggedIn ist nach PLAYER_LOGIN nicht gesetzt")
        t:Check(ns.db ~= nil and ns.db == t.env.ForeverButRetailDB, "ns.db ist nicht ForeverButRetailDB")
        t:Check(t:ChatContains("ForeverButRetail"), "keine Lade-Meldung im Chat")
        for _, name in ipairs(ns.moduleOrder) do
            local module = ns.modules[name]
            t:Check(module.initialized, "Modul nicht initialisiert: " .. name)
            if module.db.enabled then
                t:Check(module.enabled and not module.failed, "Modul nicht aktiviert (OnEnable-Fehler?): " .. name)
            end
        end
        -- Self-test like ingame (/fbr selftest), result must be stored and list no own errors.
        ns:RunSelfTest("sim")
        local result = ns.db.selftest
        if t:Check(result ~= nil, "Selbsttest hat kein Ergebnis gespeichert") then
            t:Check(#result.errors == 0, "Selbsttest meldet eigene Fehler: " .. table.concat(result.errors, " | "))
            for name, state in pairs(result.modules) do
                local module = ns.modules[name]
                t:Check(state == (module.enabled and "on" or "off"), "Selbsttest-Status falsch für " .. name)
            end
        end
        t:Slash("/fbr list")
        t:Slash("/fbr")
    end,
}
