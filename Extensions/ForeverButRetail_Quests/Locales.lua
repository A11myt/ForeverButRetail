local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept in the module folder so the shared locale files stay conflict-free.
local L = ns.L

L["Module_Quests"] = "Quest helper (What's Next)"
L["Quests_OptLearn"] = "Learn quest chains"
L["Quests_OptLearnTip"] = "Remembers which quest you accepted right after turning in another one at the same NPC and shows these links in the chain timeline."

L["Quests_Title"] = "What's Next"
L["Quests_YourQuests"] = "Your quests"
L["Quests_GroupTurnIn"] = "Turn in"
L["Quests_GroupFit"] = "Fitting"
L["Quests_GroupHard"] = "Hard"
L["Quests_GroupGray"] = "Gray (consider abandoning)"
L["Quests_NoQuests"] = "Your quest log is empty."
L["Quests_RowTip"] = "Left-click: show quest chain\nRight-click: open in quest log"
L["Quests_InCombat"] = "Not available in combat."


L["Quests_Timeline"] = "Quest chain"
L["Quests_SelectQuest"] = "Select a quest on the left to see its chain."
L["Quests_SourceBlizzard"] = "Quest line: %s"
L["Quests_SourceLearned"] = "Learned from your turn-ins"
L["Quests_SourceNone"] = "No chain known yet. Links are learned when you turn in a quest and accept the next one from the same NPC."
L["Quests_Learned"] = "(learned)"
L["Quests_StepDone"] = "done"
L["Quests_StepCurrent"] = "in progress"
L["Quests_StepOpen"] = "not done yet"
L["Quests_UnknownQuest"] = "Quest #%d"
L["Quests_LearnOff"] = "Chain learning is turned off in the settings."

L["Quests_SlashHelp"] = "/fbr quests - toggle window · /fbr quests debug - check C_QuestLine data"
L["Quests_DebugNoAPI"] = "C_QuestLine is not available in this client."
L["Quests_DebugHeader"] = "C_QuestLine check (uiMapID %s):"
L["Quests_DebugLine"] = "  %s (#%d): %s"
L["Quests_DebugNone"] = "no quest line"
L["Quests_DebugQuestLine"] = "line %d \"%s\", %d quests"
L["Quests_DebugSummary"] = "%d of %d quests have quest line data. Available quest lines on this map: %s."
L["Quests_DebugLearned"] = "Learned chain links: %d, known quests: %d."
L["ModuleShort_Quests"] = "Quests"
L["ModuleDesc_Quests"] = "Quest window: your quests by priority and a quest chain timeline with short lore."
L["Quests_HeaderChains"] = "Quest chains"
L["Quests_HeaderWindow"] = "Window"
L["Quests_BtnOpen"] = "Open quests"
L["Quests_BtnOpenTip"] = "Opens or closes the quest window (same as /fbr quests)."

if GetLocale() ~= "deDE" then
    return
end

L["Module_Quests"] = "Quest-Helfer (Wie geht's weiter?)"
L["Quests_OptLearn"] = "Questreihen lernen"
L["Quests_OptLearnTip"] = "Merkt sich, welche Quest du direkt nach dem Abgeben einer anderen beim selben NPC angenommen hast, und zeigt diese Verknüpfungen in der Zeitleiste."

L["Quests_Title"] = "Wie geht's weiter?"
L["Quests_YourQuests"] = "Deine Quests"
L["Quests_GroupTurnIn"] = "Abgeben"
L["Quests_GroupFit"] = "Passend"
L["Quests_GroupHard"] = "Schwer"
L["Quests_GroupGray"] = "Grau (abbrechen erwägen)"
L["Quests_NoQuests"] = "Dein Questlog ist leer."
L["Quests_RowTip"] = "Linksklick: Questreihe anzeigen\nRechtsklick: im Questlog öffnen"
L["Quests_InCombat"] = "Im Kampf nicht verfügbar."


L["Quests_Timeline"] = "Questreihe"
L["Quests_SelectQuest"] = "Wähle links eine Quest, um ihre Questreihe zu sehen."
L["Quests_SourceBlizzard"] = "Questreihe: %s"
L["Quests_SourceLearned"] = "Aus deinen Abgaben gelernt"
L["Quests_SourceNone"] = "Noch keine Questreihe bekannt. Verknüpfungen werden gelernt, wenn du eine Quest abgibst und beim selben NPC die nächste annimmst."
L["Quests_Learned"] = "(gelernt)"
L["Quests_StepDone"] = "erledigt"
L["Quests_StepCurrent"] = "läuft"
L["Quests_StepOpen"] = "noch offen"
L["Quests_UnknownQuest"] = "Quest #%d"
L["Quests_LearnOff"] = "Das Lernen von Questreihen ist in den Einstellungen ausgeschaltet."

L["Quests_SlashHelp"] = "/fbr quests - Fenster ein/aus · /fbr quests debug - C_QuestLine-Daten prüfen"
L["Quests_DebugNoAPI"] = "C_QuestLine gibt es in diesem Client nicht."
L["Quests_DebugHeader"] = "C_QuestLine-Prüfung (uiMapID %s):"
L["Quests_DebugLine"] = "  %s (#%d): %s"
L["Quests_DebugNone"] = "keine Questreihe"
L["Quests_DebugQuestLine"] = "Reihe %d „%s“, %d Quests"
L["Quests_DebugSummary"] = "%d von %d Quests haben Questreihen-Daten. Verfügbare Questreihen auf dieser Karte: %s."
L["Quests_DebugLearned"] = "Gelernte Verknüpfungen: %d, bekannte Quests: %d."
L["ModuleShort_Quests"] = "Quests"
L["ModuleDesc_Quests"] = "Quest-Fenster: deine Quests nach Priorität und eine Questreihen-Zeitleiste mit Kurz-Lore."
L["Quests_HeaderChains"] = "Questreihen"
L["Quests_HeaderWindow"] = "Fenster"
L["Quests_BtnOpen"] = "Quests öffnen"
L["Quests_BtnOpenTip"] = "Öffnet oder schließt das Quest-Fenster (wie /fbr quests)."
