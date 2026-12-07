local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_RareScan"] = "Rare scanner"
L["ModuleShort_RareScan"] = "RareScan"
L["ModuleDesc_RareScan"] = "Alerts you to nearby rare creatures via nameplates, mouseover, target and map vignettes."

L["RareScan_HeaderGeneral"] = "Rare scanner"
L["RareScan_OptAlert"] = "Chat alert on rares"
L["RareScan_OptAlertTip"] = "Prints a message when a rare (or rare-elite / world boss) is detected nearby."
L["RareScan_OptSound"] = "Play a sound"
L["RareScan_OptSoundTip"] = "Plays an alert sound when a rare is detected."
L["RareScan_OptMinimap"] = "Minimap button"
L["RareScan_OptMinimapTip"] = "Shows a round button at the minimap edge that opens the recent-rares list."
L["RareScan_OptMapPins"] = "World map markers"
L["RareScan_OptMapPinsTip"] = "Marks rares and bosses you have seen on the world map."
L["RareScan_OptMinimapPins"] = "Minimap markers"
L["RareScan_OptMinimapPinsTip"] = "Marks rares and bosses you have seen on the minimap."

L["RareScan_Title"] = "Rare scanner"
L["RareScan_Found"] = "Rare nearby: %s"
L["RareScan_CheckNoTarget"] = "Target a creature first, then type /fbr rares check."
L["RareScan_CheckResult"] = "Target: %s – classification: %s (rare/rareelite/worldboss = alert) – GUID: %s"
L["RareScan_MinimapClick"] = "Click: recent rares"
L["RareScan_Empty"] = "No rares seen yet. They pop up here as you run into them."
L["RareScan_Now"] = "just now"
L["RareScan_AgoMin"] = "%d min ago"
L["RareScan_AgoHour"] = "%d h ago"
L["RareScan_AgoDay"] = "%d d ago"
L["RareScan_SeenAgo"] = "Seen %s"
L["RareScan_Kind_boss"] = "World boss"
L["RareScan_Kind_rare"] = "Rare"
L["RareScan_Kind_vignette"] = "Point of interest"

if GetLocale() ~= "deDE" then
    return
end

L["Module_RareScan"] = "Rare-Scanner"
L["ModuleShort_RareScan"] = "RareScan"
L["ModuleDesc_RareScan"] = "Meldet seltene Kreaturen in der Nähe über Nameplates, Mouseover, Ziel und Karten-Vignetten."

L["RareScan_HeaderGeneral"] = "Rare-Scanner"
L["RareScan_OptAlert"] = "Chat-Meldung bei Raren"
L["RareScan_OptAlertTip"] = "Schreibt eine Meldung, wenn eine seltene Kreatur (oder Rar-Elite / Weltboss) in der Nähe erkannt wird."
L["RareScan_OptSound"] = "Ton abspielen"
L["RareScan_OptSoundTip"] = "Spielt einen Alarmton, wenn ein Rare erkannt wird."
L["RareScan_OptMinimap"] = "Minimap-Knopf"
L["RareScan_OptMinimapTip"] = "Zeigt einen runden Knopf am Minimap-Rand, der die Liste der zuletzt gesichteten Raren öffnet."
L["RareScan_OptMapPins"] = "Weltkarten-Marker"
L["RareScan_OptMapPinsTip"] = "Markiert gesehene Rare und Bosse auf der Weltkarte."
L["RareScan_OptMinimapPins"] = "Minimap-Marker"
L["RareScan_OptMinimapPinsTip"] = "Markiert gesehene Rare und Bosse auf der Minimap."

L["RareScan_Title"] = "Rare-Scanner"
L["RareScan_Found"] = "Seltene Kreatur in der Nähe: %s"
L["RareScan_CheckNoTarget"] = "Erst eine Kreatur anvisieren, dann /fbr rares check eingeben."
L["RareScan_CheckResult"] = "Ziel: %s – Einstufung: %s (rare/rareelite/worldboss = Meldung) – GUID: %s"
L["RareScan_MinimapClick"] = "Klick: zuletzt gesichtete Rare"
L["RareScan_Empty"] = "Noch keine Raren gesichtet. Sie erscheinen hier, sobald du welchen begegnest."
L["RareScan_Now"] = "gerade eben"
L["RareScan_AgoMin"] = "vor %d Min"
L["RareScan_AgoHour"] = "vor %d Std"
L["RareScan_AgoDay"] = "vor %d Tg"
L["RareScan_SeenAgo"] = "Gesehen %s"
L["RareScan_Kind_boss"] = "Weltboss"
L["RareScan_Kind_rare"] = "Rar"
L["RareScan_Kind_vignette"] = "Sehenswürdigkeit"
