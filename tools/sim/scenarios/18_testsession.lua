-- In-game test session (Core/TestSession.lua, /fbr test): developer mode only, Yes/No/note per point
-- saved in ForeverButRetailDB.testSession, second click clears, points of missing modules are skipped,
-- "/fbr test reset" clears everything. The window is driven through its real buttons.
local function FindRow(window, id)
    for _, row in ipairs(window.rows) do
        if row.entry and row.entry.item and row.entry.item.id == id and row:IsShown() then
            return row
        end
    end
end

return {
    name = "testsession",
    run = function(t)
        local ns = t.ns
        local settings = ns:GetUISettings()
        local devMode = settings.devMode
        local saved = ns.db.testSession

        -- Without developer mode: only a hint, no window.
        settings.devMode = false
        t:ClearChat()
        t:Slash("/fbr test")
        t:Check(t:ChatContains("Entwicklermodus") or t:ChatContains("developer mode"),
            "/fbr test ohne Entwicklermodus: kein Hinweis")

        settings.devMode = true
        ns:ResetTestSession()
        t:Slash("/fbr test")
        local window = ns:ShowTestSession()
        t:Check(window and window:IsShown(), "/fbr test öffnet kein Fenster")

        -- Every point has an ID, a known section and a text; IDs are unique.
        local sections, ids = {}, {}
        for _, section in ipairs(ns.TEST_SESSION_SECTIONS) do
            sections[section.key] = true
        end
        for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
            t:Check(item.id and not ids[item.id], "Testpunkt ohne/mit doppelter ID: " .. tostring(item.id))
            t:Check(sections[item.section], "Testpunkt in unbekanntem Abschnitt: " .. tostring(item.id))
            t:Check(type(item.text) == "string" and item.text ~= "", "Testpunkt ohne Text: " .. tostring(item.id))
            ids[item.id or "?"] = true
        end
        -- Every loaded module (base and extension) has at least one point, so new extensions get tested too.
        local covered = {}
        for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
            if item.module then
                covered[item.module] = true
            end
        end
        for _, name in ipairs(ns.moduleOrder) do
            t:Check(covered[name], "Kein Testpunkt für Modul " .. name .. " (Core/TestSessionData.lua)")
        end

        -- Yes on A1 via the real button, second click clears, No on A5 with a note.
        local row = FindRow(window, "A1")
        t:Check(row ~= nil, "Zeile A1 nicht sichtbar")
        if row then
            row.yes:Click()
            local result = ns:GetTestResult("A1")
            t:Check(result and result.s == "yes", "Ja auf A1 nicht gespeichert")
            row.yes:Click()
            t:Check(ns:GetTestResult("A1") == nil, "zweiter Klick hebt Ja nicht auf")
            row.yes:Click()
        end
        row = FindRow(window, "A5")
        if row then
            row.no:Click()
            t:RunScript(row.note, "OnEditFocusGained")
            row.note:SetText("Umlaut kaputt")
            t:RunScript(row.note, "OnEnterPressed")
            local result = ns:GetTestResult("A5")
            t:Check(result and result.s == "no" and result.note == "Umlaut kaputt", "Nein + Notiz auf A5 nicht gespeichert")
        end
        local answered, total, no = ns:GetTestSessionProgress()
        t:Check(answered == 2 and no == 1 and total >= 10, ("Fortschritt falsch: %d/%d, %d Nein"):format(answered, total, no))

        -- Tooltip with the full text on hover.
        local hover = FindRow(window, "B1")
        if hover then
            t:RunScript(hover, "OnEnter")
            t:RunScript(hover, "OnLeave")
        end
        -- The self-test carries the session progress (read-selftest.ps1).
        t:Check((ns:RunSelfTest("manual").checks.testSession or ""):find("1 no", 1, true) ~= nil,
            "Selbsttest ohne Testsession-Stand")

        -- Short answer names the "no" with its note and the open points; the button fills the copy field.
        local summary = ns:GetTestSessionSummary()
        t:Check(summary:find("A5 (Umlaut kaputt)", 1, true) and summary:find("B1", 1, true) ~= nil,
            "Kurzantwort ohne Nein/offene Punkte: " .. summary)
        window.summaryButton:Click()
        t:Check(window.copy:IsShown() and window.copy:GetText() == summary, "Kurzantwort-Feld nicht gefüllt")

        -- Hints: A1 knows the own error log, B1 counts Retail buttons.
        local hint, status = ns:GetTestItemHint(ns.TEST_SESSION_ITEMS[1])
        t:Check(hint ~= nil and status ~= nil, "A1 ohne automatischen Hinweis")

        -- Reminder: opening a merchant names D4 once (Merchant loaded, D4 still open).
        if t:Module("Merchant") and t:Module("Merchant").enabled then
            t:ClearChat()
            t:Fire("MERCHANT_SHOW")
            t:Check(t:ChatContains("D4"), "keine Erinnerung an D4 beim Händler")
            t:ClearChat()
            t:Fire("MERCHANT_SHOW")
            t:Check(not t:ChatContains("D4"), "Erinnerung an D4 doppelt")
            t:Fire("MERCHANT_CLOSED")
        end

        -- A note typed into a row that then shows another point stays with its own point.
        local typing = FindRow(window, "A6")
        if typing then
            typing.note:SetFocus()
            t:RunScript(typing.note, "OnEditFocusGained")
            typing.note:SetText("Icon fehlt")
            t.env.FauxScrollFrame_SetOffset(window.scroll, 3)
            ns.RefreshTestSession()
            local a6 = ns:GetTestResult("A6")
            t:Check(a6 and a6.note == "Icon fehlt", "Notiz beim Scrollen verloren/falscher Punkt")
            t.env.FauxScrollFrame_SetOffset(window.scroll, 0)
            ns:SetTestResult("A6", nil, "")
            ns.RefreshTestSession()
        end

        -- "Open only" hides answered points.
        window.onlyOpen = true
        ns.RefreshTestSession()
        t:Check(FindRow(window, "A1") == nil, "„Nur offene“ zeigt beantwortete Punkte")
        window.onlyOpen = false

        -- Points of a module that is off are skipped, not counted.
        local item = { id = "SIM", section = "D", module = "NoSuchModule", text = "x" }
        t:Check(not ns:IsTestItemAvailable(item), "Punkt eines fehlenden Moduls gilt als testbar")

        -- Survives /reload: stored in the account-wide SavedVariables.
        t:Check(type(t.env.ForeverButRetailDB.testSession) == "table",
            "Antworten nicht in ForeverButRetailDB")

        t:Slash("/fbr test reset")
        t:Check(ns:GetTestResult("A5") == nil, "/fbr test reset leert nicht")
        window:Hide()

        ns.db.testSession = saved
        settings.devMode = devMode
    end,
}
