local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Strings of the specialization page (SpecPage.lua), separate from Locales.lua.
local L = ns.L

L["TalentsSpec_Title"] = "Specialization"
L["TalentsSpec_Button"] = "Specialization"
L["TalentsSpec_ButtonTip"] = "Shows the three talent trees side by side and lets you choose the path for highlights and trainer ratings."
L["TalentsSpec_Activate"] = "Activate"
L["TalentsSpec_Active"] = "Active"
L["TalentsSpec_Abilities"] = "Key talents"
L["TalentsSpec_Points"] = "%d points spent"
L["TalentsSpec_NoAbilities"] = "No path data"
L["TalentsSpec_NoData"] = "No talent path data for this class yet – the trees are shown for information only."
L["TalentsSpec_NoTree"] = "Talent tree not available yet. Open the talent window once and try again."
L["TalentsSpec_TrainerHint"] = "Trainer and level-up hints follow the tree with the most points: %s."
L["TalentsSpec_Activated"] = "Specialization: %s"
L["TalentsSpec_RoleHEALER"] = "Healer"
L["TalentsSpec_RoleTANK"] = "Tank"
L["TalentsSpec_RoleDAMAGER"] = "Damage"
L["TalentsSpec_Desc_PALADIN_HOLY"] = "Calls upon the Light to heal allies and keep the group alive. Strong mana regeneration and powerful single-target heals."
L["TalentsSpec_Desc_PALADIN_PROTECTION"] = "Holds the line with shield and plate. Takes hits for the group, holds threat and survives long fights."
L["TalentsSpec_Desc_PALADIN_RETRIBUTION"] = "A righteous crusader with a two-handed weapon. Seals and judgements deal strong melee damage – ideal for levelling."

if GetLocale() ~= "deDE" then
    return
end

L["TalentsSpec_Title"] = "Spezialisierung"
L["TalentsSpec_Button"] = "Spezialisierung"
L["TalentsSpec_ButtonTip"] = "Zeigt die drei Talentbäume nebeneinander und wählt den Pfad für Markierungen und Lehrer-Bewertungen."
L["TalentsSpec_Activate"] = "Aktivieren"
L["TalentsSpec_Active"] = "Aktiv"
L["TalentsSpec_Abilities"] = "Fähigkeitenauswahl"
L["TalentsSpec_Points"] = "%d Punkte verteilt"
L["TalentsSpec_NoAbilities"] = "Keine Pfad-Daten"
L["TalentsSpec_NoData"] = "Für diese Klasse gibt es noch keine Talent-Pfade – die Bäume werden nur angezeigt."
L["TalentsSpec_NoTree"] = "Talentbaum noch nicht verfügbar. Talentfenster einmal öffnen und erneut versuchen."
L["TalentsSpec_TrainerHint"] = "Lehrer- und Level-Up-Hinweise folgen dem Baum mit den meisten Punkten: %s."
L["TalentsSpec_Activated"] = "Spezialisierung: %s"
L["TalentsSpec_RoleHEALER"] = "Heilung"
L["TalentsSpec_RoleTANK"] = "Tank"
L["TalentsSpec_RoleDAMAGER"] = "Schaden"
L["TalentsSpec_Desc_PALADIN_HOLY"] = "Ruft das Licht an, um Verbündete zu heilen und die Gruppe am Leben zu halten. Starke Mana-Regeneration und mächtige Einzelheilungen."
L["TalentsSpec_Desc_PALADIN_PROTECTION"] = "Hält mit Schild und Platte die Stellung. Fängt Schläge für die Gruppe ab, hält Bedrohung und übersteht lange Kämpfe."
L["TalentsSpec_Desc_PALADIN_RETRIBUTION"] = "Ein gerechter Kreuzritter mit Zweihandwaffe. Siegel und Richturteile verursachen hohen Nahkampfschaden – ideal zum Leveln."
