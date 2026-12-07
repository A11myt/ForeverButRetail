local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_AltStock"] = "Alt stock"
L["ModuleShort_AltStock"] = "Alts"
L["ModuleDesc_AltStock"] = "Item tooltips show how many of the item each of your characters has in bags, bank and mail. A character is counted once it has logged in with this module (bank: once opened, mail: once the mailbox was opened)."
L["AltStock_Header"] = "Item tooltips"
L["AltStock_OptCurrent"] = "Include this character"
L["AltStock_OptCurrentTip"] = "Also list the character you're playing (useful for the bank and mail you can't see right now)."
L["AltStock_OptRealms"] = "All realms"
L["AltStock_OptRealmsTip"] = "Also list characters from other realms (otherwise only this realm)."
L["AltStock_OptForget"] = "Forget a character…"
L["AltStock_OptForgetTip"] = "Lists stored characters in chat. Remove one with /fbr alts forget <name>."
L["AltStock_Bags"] = "bags"
L["AltStock_Bank"] = "bank"
L["AltStock_Mail"] = "mail"
L["AltStock_Equipped"] = "worn"
L["AltStock_Total"] = "Total"
L["AltStock_Warband"] = "Warband bank"
L["AltStock_List"] = "Stored characters: %s"
L["AltStock_Forgot"] = "Forgot %s."
L["AltStock_NotFound"] = "No stored character called %s."

if GetLocale() == "deDE" then
    L["Module_AltStock"] = "Twink-Bestand"
    L["ModuleShort_AltStock"] = "Twinks"
    L["ModuleDesc_AltStock"] = "Gegenstands-Tooltips zeigen, wie viele davon jeder deiner Charaktere in Taschen, Bank und Post hat. Ein Charakter zählt, sobald er sich mit diesem Modul eingeloggt hat (Bank: sobald einmal geöffnet, Post: sobald der Briefkasten geöffnet war)."
    L["AltStock_Header"] = "Gegenstands-Tooltips"
    L["AltStock_OptCurrent"] = "Diesen Charakter mitzählen"
    L["AltStock_OptCurrentTip"] = "Auch den gerade gespielten Charakter auflisten (praktisch für Bank und Post, die du gerade nicht siehst)."
    L["AltStock_OptRealms"] = "Alle Realms"
    L["AltStock_OptRealmsTip"] = "Auch Charaktere anderer Realms auflisten (sonst nur dieser Realm)."
    L["AltStock_OptForget"] = "Charakter vergessen…"
    L["AltStock_OptForgetTip"] = "Listet die gespeicherten Charaktere im Chat. Entfernen mit /fbr alts forget <Name>."
    L["AltStock_Bags"] = "Taschen"
    L["AltStock_Bank"] = "Bank"
    L["AltStock_Mail"] = "Post"
    L["AltStock_Equipped"] = "angelegt"
    L["AltStock_Total"] = "Gesamt"
    L["AltStock_Warband"] = "Kriegsmeute-Bank"
    L["AltStock_List"] = "Gespeicherte Charaktere: %s"
    L["AltStock_Forgot"] = "%s vergessen."
    L["AltStock_NotFound"] = "Kein gespeicherter Charakter namens %s."
end
