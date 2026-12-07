local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_Chat"] = "Chat comfort"
L["ModuleShort_Chat"] = "Chat"
L["ModuleDesc_Chat"] = "Chat like Retail: player names in class colour, timestamps and clickable URLs."

L["Chat_HeaderGeneral"] = "Chat comfort"
L["Chat_OptClassColors"] = "Class-coloured names"
L["Chat_OptClassColorsTip"] = "Colours player names in Say/Yell/Party/Guild/Whisper and channels by their class."
L["Chat_OptTimestamps"] = "Timestamps"
L["Chat_OptTimestampsTip"] = "Puts the time in front of every chat line."
L["Chat_OptTimestampFormat"] = "Timestamp format"
L["Chat_OptTimestampFormatTip"] = "How the time is shown in front of each line."
L["Chat_OptUrls"] = "Clickable links"
L["Chat_OptUrlsTip"] = "Turns web addresses into links; a click opens a small box to copy the URL (Ctrl+C)."

L["Chat_Fmt24h"] = "14:05"
L["Chat_Fmt24hSec"] = "14:05:09"
L["Chat_Fmt12h"] = "2:05 PM"
L["Chat_Fmt12hSec"] = "2:05:09 PM"

L["Chat_CopyTitle"] = "Copy link (Ctrl+C):"

if GetLocale() == "deDE" then
    L["Module_Chat"] = "Chat-Komfort"
    L["ModuleShort_Chat"] = "Chat"
    L["ModuleDesc_Chat"] = "Chat wie in Retail: Namen in Klassenfarbe, Zeitstempel und anklickbare Links."

    L["Chat_HeaderGeneral"] = "Chat-Komfort"
    L["Chat_OptClassColors"] = "Namen in Klassenfarbe"
    L["Chat_OptClassColorsTip"] = "Faerbt Spielernamen in Sagen/Schreien/Gruppe/Gilde/Fluestern und Kanaelen nach ihrer Klasse."
    L["Chat_OptTimestamps"] = "Zeitstempel"
    L["Chat_OptTimestampsTip"] = "Stellt die Uhrzeit vor jede Chat-Zeile."
    L["Chat_OptTimestampFormat"] = "Zeitstempel-Format"
    L["Chat_OptTimestampFormatTip"] = "Wie die Uhrzeit vor jeder Zeile angezeigt wird."
    L["Chat_OptUrls"] = "Anklickbare Links"
    L["Chat_OptUrlsTip"] = "Macht Web-Adressen anklickbar; ein Klick oeffnet ein kleines Feld zum Kopieren (Strg+C)."

    L["Chat_Fmt24h"] = "14:05"
    L["Chat_Fmt24hSec"] = "14:05:09"
    L["Chat_Fmt12h"] = "14:05 (12h)"
    L["Chat_Fmt12hSec"] = "14:05:09 (12h)"

    L["Chat_CopyTitle"] = "Link kopieren (Strg+C):"
end
