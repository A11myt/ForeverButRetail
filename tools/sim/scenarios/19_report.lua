-- Error log + bug report (Core/Diagnostics.lua, Core/Report.lua): errors are stored anonymised and
-- deduplicated with the module they came from, BugGrabber's database is merged without double
-- counting, the log is capped, and /fbr report builds a text without character name or local paths.
local function Find(ns, pattern)
    for _, entry in ipairs(ns:GetErrors()) do
        if entry.text:find(pattern, 1, true) then
            return entry
        end
    end
end

local function L_Braked(ns)
    return (ns.L["Report_Braked"]:gsub("%%s.*$", ""))
end

return {
    name = "report",
    run = function(t)
        local ns = t.ns
        ns:ClearErrors()
        local player = UnitName and UnitName("player") or "Simchar"
        t:Check(type(player) == "string" and #player > 1, "Simulator liefert keinen Spielernamen")

        local gather = "Interface/AddOns/ForeverButRetail_Gather/Gather.lua:10: boom near " .. player
        local hintPending = not ns.errorHinted
        t:ClearChat()
        ns:RecordError(gather)
        ns:RecordError(gather)
        t:Advance(3)
        if hintPending then
            t:Check(t:ChatContains("/fbr report"), "kein Chat-Hinweis beim ersten Fehler")
        end
        t:ClearChat()
        ns:RecordError("Interface/AddOns/ForeverButRetail_Gather/Gather.lua:11: second")
        t:Advance(3)
        t:Check(not t:ChatContains("/fbr report"), "Chat-Hinweis mehr als einmal je Sitzung")
        t:Slash("/fbr list")
        if t:Module("Gather") then
            t:Check(t:ChatContains("Gather: .*%(3"), "/fbr list zeigt die Fehlerzahl nicht")
        end
        local entry = Find(ns, "Gather.lua:10")
        if t:Check(entry ~= nil, "Fehler nicht protokolliert") then
            t:Check(entry.module == "Gather", "Modul nicht erkannt: " .. tostring(entry.module))
            t:Check(entry.count == 2 and #ns:GetErrors() == 2, "gleicher Fehler nicht zusammengefasst")
            t:Check(not entry.text:find(player, 1, true) and entry.text:find("<player>", 1, true),
                "Spielername nicht anonymisiert: " .. entry.text)
            t:Check(not entry.text:find("Interface/AddOns", 1, true), "Pfad nicht gekürzt: " .. entry.text)
            t:Check(entry.version == ns.version, "Version fehlt am Fehler")
        end

        ns:RecordError("C:\\Games\\World of Warcraft\\_forever_\\Interface\\AddOns\\ForeverButRetail\\Modules\\Bars\\Bars.lua:5: x")
        local bars = Find(ns, "Bars.lua:5")
        t:Check(bars and bars.module == "Bars" and not bars.text:find("Games", 1, true),
            "Windows-Pfad nicht gekürzt oder Modul falsch: " .. tostring(bars and bars.text))

        t:Fire("ADDON_ACTION_BLOCKED", "ForeverButRetail_LFG", "C_LFGList.Search()")
        local blocked = Find(ns, "ADDON_ACTION_BLOCKED")
        t:Check(blocked and blocked.module == "LFG" and blocked.source == "blocked",
            "blockierte Aktion nicht mit Modul protokolliert")

        -- BugGrabber: same error as above counted 3x by it (2 already known), a foreign add-on's error
        -- and one from an older session are ignored; importing twice adds nothing.
        t.sim.env.BugGrabber = {
            GetSessionId = function() return 7 end,
            GetDB = function()
                return {
                    { message = gather, counter = 3, session = 7, stack = "[string \"@Interface/AddOns/ForeverButRetail_Gather/Gather.lua\"]:10: in function <x>" },
                    { message = "Interface/AddOns/OtherAddon/x.lua:1: nope", counter = 1, session = 7 },
                    { message = "Interface/AddOns/ForeverButRetail_Journal/Journal.lua:2: old", counter = 1, session = 6 },
                    { message = "Interface/AddOns/ForeverButRetail_Chat/Chat.lua:3: hook error", counter = 2, session = 7 },
                }
            end,
        }
        ns:ImportBugGrabber()
        ns:ImportBugGrabber()
        entry = Find(ns, "Gather.lua:10")
        t:Check(entry and entry.count == 3, "BugGrabber doppelt gezählt: " .. tostring(entry and entry.count))
        t:Check(Find(ns, "nope") == nil, "fremder Addon-Fehler übernommen")
        t:Check(Find(ns, "Journal.lua:2") == nil, "Fehler einer alten Sitzung übernommen")
        local chat = Find(ns, "hook error")
        t:Check(chat and chat.module == "Chat" and chat.count == 2 and chat.source == "BugGrabber",
            "Hook-Fehler aus BugGrabber fehlt")

        local text = ns:BuildReport()
        t:Check(text:find("ForeverButRetail " .. ns.version, 1, true) ~= nil, "Bericht ohne Version")
        t:Check(text:find("Gather.lua:10", 1, true) ~= nil, "Bericht ohne Fehler")
        t:Check(not text:find(player, 1, true), "Bericht enthält den Spielernamen")
        t:Check(text:find("Bars", 1, true) ~= nil, "Bericht ohne Modulliste")
        t.sim.env.BugGrabber = nil

        t:Slash("/fbr report")
        t:Advance(0.5)
        t:Slash("/fbr report")

        -- Capped, oldest dropped.
        for index = 1, 45 do
            ns:RecordError(("Interface/AddOns/ForeverButRetail/Core/X.lua:%d: spam"):format(index))
        end
        t:Check(#ns:GetErrors() <= 30, "Fehlerprotokoll nicht begrenzt: " .. #ns:GetErrors())
        t:Check(ns:GetErrorCounts().Core ~= nil, "Zählung je Modul fehlt")

        -- Timers and OnUpdate through SafeCall: the error is logged, a failing OnUpdate stops.
        ns:ClearErrors()
        local env = t.sim.env
        local oldHandler = env.geterrorhandler()
        local raised = 0
        env.seterrorhandler(function() raised = raised + 1 end)
        local tickerRuns = 0
        ns:After(0.1, function() error("timer boom") end)
        local ticker = ns:NewTicker(0.1, function() tickerRuns = tickerRuns + 1 end, 2)
        local frame = env.CreateFrame("Frame")
        local updates = 0
        ns:SetScript(frame, "OnUpdate", function()
            updates = updates + 1
            error("onupdate boom")
        end)
        t:Advance(1)
        env.seterrorhandler(oldHandler)
        t:Check(Find(ns, "timer boom") ~= nil, "Timer-Fehler nicht protokolliert")
        t:Check(tickerRuns == 2 and ticker and ticker.Cancel, "ns:NewTicker läuft nicht wie C_Timer")
        local onUpdate = Find(ns, "onupdate boom")
        t:Check(onUpdate and onUpdate.count == 1 and updates == 1 and not frame:GetScript("OnUpdate"),
            "fehlerhaftes OnUpdate nicht gestoppt: " .. updates .. "x")
        t:Check(raised == 2, "Fehler nicht an den Fehler-Handler gemeldet: " .. raised)

        -- Error brake (opt-in) and "switch off" buttons in the report window.
        local gatherModule = t:Module("Gather")
        if gatherModule and gatherModule.enabled then
            local settings = ns:GetUISettings()
            local function GatherErrors(count)
                for index = 1, count do
                    ns:RecordError(("Interface/AddOns/ForeverButRetail_Gather/Gather.lua:%d: brake"):format(index % 3))
                end
                t:Advance(0.2)
            end
            settings.errorBrake = false
            GatherErrors(ns.ERROR_BRAKE_LIMIT)
            t:Check(gatherModule.enabled, "Fehlerbremse greift, obwohl sie aus ist")
            settings.errorBrake = true
            GatherErrors(1)
            t:Check(not gatherModule.enabled and gatherModule.braked, "Fehlerbremse schaltet Gather nicht ab")
            t:Check(gatherModule.db.enabled, "Fehlerbremse ändert die gespeicherte Einstellung")
            t:Check(ns:BuildReport():find(L_Braked(ns), 1, true) ~= nil, "Bericht nennt die Fehlerbremse nicht")
            ns:SetModuleEnabled("Gather", true)
            t:Check(gatherModule.enabled and not gatherModule.braked, "Einschalten hebt die Fehlerbremse nicht auf")
            GatherErrors(1)
            t:Check(gatherModule.enabled, "Fehlerbremse greift nach dem Einschalten sofort wieder")
            settings.errorBrake = false

            local failing = ns:GetFailingModules()
            t:Check(failing[1] and failing[1].name == "Gather", "GetFailingModules ohne Gather")
            t:Slash("/fbr report")
            local button = ns.reportWindow and ns.reportWindow.disableButtons[1]
            if t:Check(button and button:IsShown() and button.moduleName == "Gather", "kein Abschalt-Knopf für Gather") then
                button:Click()
                t:Check(not gatherModule.enabled and not gatherModule.db.enabled, "Abschalt-Knopf schaltet Gather nicht ab")
                ns:SetModuleEnabled("Gather", true)
            end
            ns.reportWindow:Hide()
        end

        t:Slash("/fbr report clear")
        t:Check(#ns:GetErrors() == 0, "/fbr report clear leert das Protokoll nicht")
    end,
}
