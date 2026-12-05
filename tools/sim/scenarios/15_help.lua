-- /fbr help: base commands plus every loaded module's command with its own description; developer-only
-- commands only in developer mode; unknown commands show the list too.
local function HelpFor(t, command)
    for _, line in ipairs(t.sim.chat or {}) do
        if line:find("/fbr " .. command, 1, true) then
            return line
        end
    end
end

return {
    name = "help",
    run = function(t)
        local ns = t.ns
        local devMode = ns:GetUISettings().devMode
        ns:GetUISettings().devMode = false
        t:ClearChat()
        t:Slash("/fbr help")
        t:Check(t:ChatContains("/fbr list"), "/fbr help nennt die Grundbefehle nicht")
        t:Check(HelpFor(t, "reset") ~= nil, "/fbr help nennt /fbr reset nicht")
        t:Check(HelpFor(t, "selftest") == nil, "Entwicklerbefehl ohne Entwicklermodus gelistet")
        local expected = { LevelUp = "levelup", Gather = "gather", Journal = "journal", Quests = "quests",
            Talents = "talents", Trainer = "trainer", Setup = "setup" }
        for module, command in pairs(expected) do
            if t:Module(module) then
                local line = HelpFor(t, command)
                -- A bare "/fbr <command>" line means the module registered it without a description.
                t:Check(line ~= nil and line:find(" - ", 1, true) ~= nil, "Befehl ohne Hilfetext: /fbr " .. command)
            end
        end
        ns:GetUISettings().devMode = true
        t:ClearChat()
        t:Slash("/fbr nosuchcommand")
        t:Check(HelpFor(t, "selftest") ~= nil, "unbekannter Befehl zeigt nicht die Liste (mit Entwicklerbefehlen)")
        ns:GetUISettings().devMode = devMode
    end,
}
