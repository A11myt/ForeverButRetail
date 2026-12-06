-- Setup wizard (Modules/Setup/Wizard.lua): on the first login nothing is changed before the player
-- answers; "skip" changes nothing, "apply" builds the Retail layout and sets the comfort CVars; both can
-- be undone (previous layout, CVar backup). After /reload (saved data) the wizard must not come back.
-- Runs right after 01_login; leaves the state of a player who accepted both.
local COMFORT = { "autoLootDefault", "cameraDistanceMaxZoomFactor", "ActionButtonUseKeyDown", "autoQuestWatch",
    "showTutorials", "nameplateShowEnemies", "instantQuestText" }

local function ComfortCVarCalls(t)
    local count = 0
    for _, args in ipairs(t:CallArgs("SetCVar")) do
        for _, name in ipairs(COMFORT) do
            if args[1] == name then
                count = count + 1
            end
        end
    end
    return count
end

local function FirstLogin(t, Setup)
    local wizard = Setup.wizard
    if not t:Check(wizard and wizard:IsShown(), "Assistent beim ersten Login nicht gezeigt") then
        return
    end
    t:Check(t:Calls("C_EditMode.SaveLayouts") == 0, "Layout vor der Antwort im Assistenten geändert")
    t:Check(ComfortCVarCalls(t) == 0, "Komfort-CVars vor der Antwort im Assistenten gesetzt")
    t:Check(wizard.layout:GetChecked() and wizard.cvars:GetChecked(), "frische Installation: beide Haken nicht vorausgewählt")

    -- "Later" (X): nothing decided, nothing changed.
    wizard.CloseButton:Click()
    t:Check(not wizard:IsShown() and not Setup.db.setupDone, "Schließen (X) darf nichts entscheiden")

    -- "Skip": decided, nothing changed.
    t:Slash("/fbr setup")
    t:Check(wizard:IsShown(), "/fbr setup öffnet den Assistenten nicht")
    wizard.skipButton:Click()
    t:Advance(1)
    t:Check(Setup.db.setupDone, "Überspringen speichert die Entscheidung nicht")
    t:Check(Setup.db.autoLayout == false and Setup.db.comfortCVars == false, "Überspringen lässt Automatik an")
    t:Check(t:Calls("C_EditMode.SaveLayouts") == 0 and ComfortCVarCalls(t) == 0, "Überspringen ändert trotzdem etwas")

    -- Reopen and accept both: layout saved and active, comfort CVars set with backup.
    t:Slash("/fbr setup")
    t:Check(not wizard.layout:GetChecked() and not wizard.cvars:GetChecked(), "Assistent zeigt nicht den aktuellen Stand")
    wizard.layout:SetChecked(true)
    wizard.cvars:SetChecked(true)
    wizard.applyButton:Click()
    t:Advance(1)
    t:Check(Setup.db.autoLayout and Setup.db.comfortCVars, "Übernehmen speichert die Auswahl nicht")
    t:Check(t:Calls("C_EditMode.SaveLayouts") == 1, "Übernehmen baut das Retail-Layout nicht")
    t:Check(t.world.editMode.activeLayout > 2, "Retail-Layout nicht aktiv")
    t:Check(t.world.cvars.autoLootDefault == "1", "Komfort-CVar autoLootDefault nicht gesetzt")
    t:Check(Setup.db.cvarBackup and Setup.db.cvarBackup.autoLootDefault == "0", "CVar-Sicherung fehlt")

    -- Undo: comfort CVars back to the backed-up values.
    Setup:RestoreComfortCVars()
    t:Check(t.world.cvars.autoLootDefault == "0", "Komfort-CVars nicht zurückgesetzt")
    t:Check(next(Setup.db.cvarBackup) == nil, "CVar-Sicherung nach dem Zurücksetzen nicht geleert")

    -- Undo: previous layout (Blizzard preset "Modern") active again, automatic layout off.
    t:Check(Setup.charDB.previousLayout == "Modern", "vorheriges Layout nicht gemerkt")
    Setup:RestorePreviousLayout()
    t:Check(t.world.editMode.activeLayout == 1, "vorheriges Layout nicht wiederhergestellt")
    t:Check(Setup.db.autoLayout == false and Setup.charDB.previousLayout == nil, "Wiederherstellen lässt Automatik an")

    -- In combat the layout waits for the end of the fight (C_EditMode errors in combat).
    local saves = t:Calls("C_EditMode.SaveLayouts")
    t:Combat(true)
    t:Slash("/fbr setup")
    wizard.layout:SetChecked(true)
    wizard.cvars:SetChecked(true)
    wizard.applyButton:Click()
    t:Advance(1)
    t:Check(t:Calls("C_EditMode.SaveLayouts") == saves, "Layout im Kampf geändert")
    t:Combat(false)
    t:Advance(1)
    t:Check(t:Calls("C_EditMode.SaveLayouts") > saves, "Layout nach dem Kampf nicht nachgeholt")
    t:Check(t.world.cvars.autoLootDefault == "1", "Komfort-CVars nach dem Kampf nicht nachgeholt")
end

-- ElvUI & co. own the layout (Core/Compat.lua): layout box disabled and unchecked, "apply" never touches
-- C_EditMode, the comfort CVars still work.
local function FirstLoginWithLayoutOwner(t, Setup, owner)
    local wizard = Setup.wizard
    if not t:Check(wizard and wizard:IsShown(), "Assistent beim ersten Login nicht gezeigt") then
        return
    end
    t:Check(not wizard.layout:GetChecked(), "Layout-Haken vorausgewählt, obwohl " .. owner .. " das Layout stellt")
    t:Check(not wizard.layout:IsEnabled(), "Layout-Haken anklickbar, obwohl " .. owner .. " das Layout stellt")
    wizard.cvars:SetChecked(true)
    wizard.applyButton:Click()
    t:Advance(1)
    t:Check(Setup.db.setupDone, "Übernehmen speichert die Entscheidung nicht")
    t:Check(t:Calls("C_EditMode.SaveLayouts") == 0, "Layout geändert, obwohl " .. owner .. " das Layout stellt")
    t:Check(t.world.cvars.autoLootDefault == "1", "Komfort-CVars nicht gesetzt (Layout-Konflikt)")
    Setup:ApplyRetailLayout(true)
    t:Check(t:Calls("C_EditMode.SaveLayouts") == 0, "ApplyRetailLayout(force) übergeht den Layout-Konflikt")
end

return {
    name = "setup",
    run = function(t)
        local Setup = t:Module("Setup")
        if not (Setup and Setup.enabled) then
            t:Check(Setup ~= nil, "Modul Setup fehlt")
            return
        end
        if Setup.db.setupDone then
            -- Existing installation: no wizard, the choice is kept.
            t:Check(not (Setup.wizard and Setup.wizard:IsShown()), "Assistent nach /reload erneut gezeigt")
            -- autoLayout/comfortCVars themselves are not checked: the options scenario clicks "restore previous layout".
            t:Check(Setup.db.cvarVersion ~= nil or not Setup.db.comfortCVars, "Komfort-CVars-Stand nach /reload verloren")
            return
        end
        local layoutOwner = t.ns:GetConflict("layout")
        if layoutOwner then
            FirstLoginWithLayoutOwner(t, Setup, layoutOwner)
        else
            FirstLogin(t, Setup)
        end
        t:Check(not Setup.wizard:IsShown(), "Assistent bleibt nach Übernehmen offen")
    end,
}
