local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_ItemLevel"] = "Item level on equipment"
L["ModuleShort_ItemLevel"] = "Item level"
L["ModuleDesc_ItemLevel"] = "Shows the item level on weapons and armour like Retail: in the character frame, bags and bank."
L["ItemLevel_HeaderShow"] = "Show on"
L["ItemLevel_OptCharacter"] = "Character frame"
L["ItemLevel_OptCharacterTip"] = "Shows the item level on every equipped item in the character frame."
L["ItemLevel_OptBags"] = "Bags and bank"
L["ItemLevel_OptBagsTip"] = "Shows the item level on gear in your bags and the bank."
L["ItemLevel_OptAverage"] = "Average item level in the character frame"
L["ItemLevel_OptAverageTip"] = "Like Retail: average item level of the equipped gear at the top of the character frame (from level 10)."
L["ItemLevel_Average"] = "Item Level"
L["ItemLevel_AverageBags"] = "Best gear including bags: %d"
L["ItemLevel_OptQualityColor"] = "Colour by quality"
L["ItemLevel_OptQualityColorTip"] = "Number in the item's quality colour (green, blue, purple); off: white."

if GetLocale() == "deDE" then
    L["Module_ItemLevel"] = "Gegenstandsstufe auf Ausrüstung"
    L["ModuleShort_ItemLevel"] = "Gegenstandsstufe"
    L["ModuleDesc_ItemLevel"] = "Zeigt die Gegenstandsstufe auf Waffen und Rüstung wie in Retail: im Charakterfenster, in Taschen und Bank."
    L["ItemLevel_HeaderShow"] = "Anzeigen in"
    L["ItemLevel_OptCharacter"] = "Charakterfenster"
    L["ItemLevel_OptCharacterTip"] = "Zeigt die Gegenstandsstufe auf jedem angelegten Gegenstand im Charakterfenster."
    L["ItemLevel_OptBags"] = "Taschen und Bank"
    L["ItemLevel_OptBagsTip"] = "Zeigt die Gegenstandsstufe auf Ausrüstung in Taschen und Bank."
    L["ItemLevel_OptAverage"] = "Durchschnitt im Charakterfenster"
    L["ItemLevel_OptAverageTip"] = "Wie in Retail: durchschnittliche Gegenstandsstufe der angelegten Ausrüstung oben im Charakterfenster (ab Stufe 10)."
    L["ItemLevel_Average"] = "Gegenstandsstufe"
    L["ItemLevel_AverageBags"] = "Beste Ausrüstung inkl. Taschen: %d"
    L["ItemLevel_OptQualityColor"] = "In Qualitätsfarbe"
    L["ItemLevel_OptQualityColorTip"] = "Zahl in der Farbe der Gegenstandsqualität (grün, blau, lila); aus: weiß."
end
