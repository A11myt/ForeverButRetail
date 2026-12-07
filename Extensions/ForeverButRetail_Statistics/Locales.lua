local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Statistics"] = "Statistics"
L["ModuleShort_Statistics"] = "Statistics"
L["ModuleDesc_Statistics"] = "A statistics window like Retail: gold from quests, quests done, deaths, kills and more. Counts from the moment it is installed, per character and account-wide."

L["Statistics_Title"] = "Statistics"
L["Statistics_HeaderGeneral"] = "General"
L["Statistics_BtnOpen"] = "Open statistics window"
L["Statistics_BtnOpenTip"] = "Opens the statistics window (also /fbr stats)."
L["Statistics_HeaderData"] = "Data"
L["Statistics_BtnClearChar"] = "Reset this character's statistics"
L["Statistics_BtnClearCharTip"] = "Clears the counts for the current character only. The account totals keep the other characters. Needs a second click."
L["Statistics_ClearedChar"] = "Statistics for this character reset."

L["Statistics_ColStat"] = "Statistic"
L["Statistics_ColChar"] = "Character"
L["Statistics_ColAccount"] = "Account"

L["Statistics_CatGold"] = "Gold & economy"
L["Statistics_QuestGold"] = "Gold earned from quests"
L["Statistics_LootGold"] = "Gold looted"
L["Statistics_VendorSpent"] = "Spent at vendors"
L["Statistics_MaxPurchase"] = "Most expensive purchase"

L["Statistics_CatQuests"] = "Quests & travel"
L["Statistics_QuestsDone"] = "Quests completed"
L["Statistics_ZonesVisited"] = "Zones visited"
L["Statistics_FlightsTaken"] = "Flights taken"
L["Statistics_Deaths"] = "Deaths"

L["Statistics_CatCombat"] = "Combat"
L["Statistics_LevelsGained"] = "Levels gained"
L["Statistics_HonorKills"] = "Honorable kills"

L["Statistics_CatGather"] = "Gathering & professions"
L["Statistics_ItemsLooted"] = "Items looted"

L["Statistics_HeaderPlayed"] = "Played time"
L["Statistics_OptPlayedExact"] = "Ask the server on every login"
L["Statistics_OptPlayedExactTip"] = "Off: the server is asked once per character, then the time is counted along (typing /played re-syncs it). On: exact on every login, but the server's /played line shows in the chat each time."
L["Statistics_BtnPlayed"] = "Played time of all characters"
L["Statistics_BtnPlayedTip"] = "Prints the list in the chat (also /fbr played)."
L["Statistics_CatPlayed"] = "Played time"
L["Statistics_PlayedTotal"] = "Total"
L["Statistics_PlayedLevel"] = "This level"
L["Statistics_CatPlayedChars"] = "Played time per character"
L["Statistics_PlayedLevelShort"] = "Level %d"
L["Statistics_PlayedWaiting"] = "Waiting for the server (a few seconds after login)…"
L["Statistics_PlayedNone"] = "No played time known yet – log in on each character once (or type /played)."
L["Statistics_PlayedHeader"] = "Played time:"
L["Statistics_PlayedLine"] = "  %s (%d): %s"
L["Statistics_PlayedSum"] = "Total across all characters: %s"

if GetLocale() == "deDE" then
    L["Module_Statistics"] = "Statistiken"
    L["ModuleShort_Statistics"] = "Statistiken"
    L["ModuleDesc_Statistics"] = "Ein Statistik-Fenster wie in Retail: Gold aus Quests, erledigte Quests, Tode, Kills und mehr. Zählt ab der Installation, pro Charakter und account-weit."

    L["Statistics_Title"] = "Statistiken"
    L["Statistics_HeaderGeneral"] = "Allgemein"
    L["Statistics_BtnOpen"] = "Statistik-Fenster öffnen"
    L["Statistics_BtnOpenTip"] = "Öffnet das Statistik-Fenster (auch /fbr stats)."
    L["Statistics_HeaderData"] = "Daten"
    L["Statistics_BtnClearChar"] = "Statistiken dieses Charakters zurücksetzen"
    L["Statistics_BtnClearCharTip"] = "Löscht nur die Werte des aktuellen Charakters. Die Account-Summen behalten die anderen Charaktere. Braucht einen zweiten Klick."
    L["Statistics_ClearedChar"] = "Statistiken dieses Charakters zurückgesetzt."

    L["Statistics_ColStat"] = "Statistik"
    L["Statistics_ColChar"] = "Charakter"
    L["Statistics_ColAccount"] = "Account"

    L["Statistics_CatGold"] = "Gold & Wirtschaft"
    L["Statistics_QuestGold"] = "Gold aus Quests"
    L["Statistics_LootGold"] = "Gold geplündert"
    L["Statistics_VendorSpent"] = "Bei Händlern ausgegeben"
    L["Statistics_MaxPurchase"] = "Teuerster Kauf"

    L["Statistics_CatQuests"] = "Quests & Reisen"
    L["Statistics_QuestsDone"] = "Abgeschlossene Quests"
    L["Statistics_ZonesVisited"] = "Besuchte Zonen"
    L["Statistics_FlightsTaken"] = "Flüge genommen"
    L["Statistics_Deaths"] = "Tode"

    L["Statistics_CatCombat"] = "Kampf"
    L["Statistics_LevelsGained"] = "Stufenaufstiege"
    L["Statistics_HonorKills"] = "Ehrenhafte Siege"

    L["Statistics_CatGather"] = "Sammeln & Berufe"
    L["Statistics_ItemsLooted"] = "Gegenstände geplündert"

    L["Statistics_HeaderPlayed"] = "Spielzeit"
    L["Statistics_OptPlayedExact"] = "Bei jedem Login beim Server nachfragen"
    L["Statistics_OptPlayedExactTip"] = "Aus: Der Server wird einmal je Charakter gefragt, danach zählt das Addon selbst weiter (/played gleicht wieder ab). An: bei jedem Login exakt, dafür steht jedes Mal die /played-Zeile im Chat."
    L["Statistics_BtnPlayed"] = "Spielzeit aller Charaktere"
    L["Statistics_BtnPlayedTip"] = "Zeigt die Liste im Chat (auch /fbr played)."
    L["Statistics_CatPlayed"] = "Spielzeit"
    L["Statistics_PlayedTotal"] = "Gesamt"
    L["Statistics_PlayedLevel"] = "Diese Stufe"
    L["Statistics_CatPlayedChars"] = "Spielzeit je Charakter"
    L["Statistics_PlayedLevelShort"] = "Stufe %d"
    L["Statistics_PlayedWaiting"] = "Warte auf den Server (ein paar Sekunden nach dem Login)…"
    L["Statistics_PlayedNone"] = "Noch keine Spielzeit bekannt – mit jedem Charakter einmal einloggen (oder /played eingeben)."
    L["Statistics_PlayedHeader"] = "Spielzeit:"
    L["Statistics_PlayedLine"] = "  %s (%d): %s"
    L["Statistics_PlayedSum"] = "Gesamt über alle Charaktere: %s"
end
