local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Merchant"] = "Merchant and loot"
L["ModuleShort_Merchant"] = "Merchant"
L["ModuleDesc_Merchant"] = "Repairs and sells grey items at merchants on its own, and loots faster. Every part can be switched off."
L["Merchant_HeaderMerchant"] = "At the merchant"
L["Merchant_OptRepair"] = "Repair automatically"
L["Merchant_OptRepairTip"] = "Repairs all equipment when you open a merchant who can repair."
L["Merchant_OptGuildRepair"] = "Use guild bank first"
L["Merchant_OptGuildRepairTip"] = "Pays with guild funds when your guild allows it; otherwise with your own gold."
L["Merchant_OptSellJunk"] = "Sell grey items"
L["Merchant_OptSellJunkTip"] = "Sells all grey (poor quality) items from your bags when you open a merchant."
L["Merchant_OptSummary"] = "Message in chat"
L["Merchant_OptSummaryTip"] = "Shows the repair cost and the gold from sold items in the chat."
L["Merchant_HeaderLoot"] = "Looting"
L["Merchant_OptFastLoot"] = "Fast auto loot"
L["Merchant_OptFastLootTip"] = "With auto loot on, takes everything at once instead of item by item. Items that need a roll or a confirmation are left for you."
L["Merchant_OptLootIcons"] = "Loot icon over corpses and objects"
L["Merchant_OptLootIconsTip"] = "Turns on Blizzard's interact key icons: a symbol over the nearest lootable corpse, herb or chest (an add-on cannot add sparkles to the world itself). Off restores your previous settings."
L["Merchant_Repaired"] = "Repaired for %s."
L["Merchant_RepairedGuild"] = "Repaired for %s (guild bank)."
L["Merchant_NoMoney"] = "Not enough gold to repair (%s)."
L["Merchant_Sold"] = "Sold %d grey item(s) for %s."

if GetLocale() == "deDE" then
    L["Module_Merchant"] = "Händler und Plündern"
    L["ModuleShort_Merchant"] = "Händler"
    L["ModuleDesc_Merchant"] = "Repariert und verkauft graue Gegenstände beim Händler von selbst und plündert schneller. Jeder Teil ist einzeln abschaltbar."
    L["Merchant_HeaderMerchant"] = "Beim Händler"
    L["Merchant_OptRepair"] = "Automatisch reparieren"
    L["Merchant_OptRepairTip"] = "Repariert die ganze Ausrüstung, wenn du einen Händler öffnest, der reparieren kann."
    L["Merchant_OptGuildRepair"] = "Zuerst Gildenbank nutzen"
    L["Merchant_OptGuildRepairTip"] = "Bezahlt mit Gildengold, wenn deine Gilde es erlaubt; sonst mit deinem eigenen Gold."
    L["Merchant_OptSellJunk"] = "Graue Gegenstände verkaufen"
    L["Merchant_OptSellJunkTip"] = "Verkauft alle grauen (minderwertigen) Gegenstände aus deinen Taschen, wenn du einen Händler öffnest."
    L["Merchant_OptSummary"] = "Meldung im Chat"
    L["Merchant_OptSummaryTip"] = "Zeigt die Reparaturkosten und das Gold aus verkauften Gegenständen im Chat."
    L["Merchant_HeaderLoot"] = "Plündern"
    L["Merchant_OptFastLoot"] = "Schnelles automatisches Plündern"
    L["Merchant_OptFastLootTip"] = "Bei eingeschaltetem automatischem Plündern wird alles auf einmal genommen statt Stück für Stück. Gegenstände, um die gewürfelt wird oder die eine Bestätigung brauchen, bleiben für dich liegen."
    L["Merchant_OptLootIcons"] = "Plünder-Symbol über Leichen und Objekten"
    L["Merchant_OptLootIconsTip"] = "Schaltet Blizzards Interaktionstasten-Symbole ein: ein Symbol über der nächsten plünderbaren Leiche, dem nächsten Kraut oder der nächsten Truhe (Glitzern in der Spielwelt kann ein Addon selbst nicht hinzufügen). Aus stellt deine vorherigen Einstellungen wieder her."
    L["Merchant_Repaired"] = "Repariert für %s."
    L["Merchant_RepairedGuild"] = "Repariert für %s (Gildenbank)."
    L["Merchant_NoMoney"] = "Nicht genug Gold zum Reparieren (%s)."
    L["Merchant_Sold"] = "%d graue(n) Gegenstand/Gegenstände für %s verkauft."
end
