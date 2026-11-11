local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Tooltips"] = "Tooltips like Retail"
L["ModuleShort_Tooltips"] = "Tooltips"
L["ModuleDesc_Tooltips"] = "Players in class colour with a health bar in class colour, the unit's target, and the item level on equipment."
L["Tooltips_HeaderUnits"] = "Characters"
L["Tooltips_OptClassColor"] = "Players in class colour"
L["Tooltips_OptClassColorTip"] = "Name and health bar of players in their class colour."
L["Tooltips_OptTarget"] = "Show target"
L["Tooltips_OptTargetTip"] = "Extra line with what the character is targeting."
L["Tooltips_HeaderItems"] = "Items"
L["Tooltips_OptItemLevel"] = "Item level on equipment"
L["Tooltips_OptItemLevelTip"] = "Adds the item level to weapons and armour if the tooltip does not show it."
L["Tooltips_Target"] = "Target: %s"
L["Tooltips_TargetYou"] = "YOU"
L["Tooltips_ItemLevel"] = "Item Level %d"

if GetLocale() == "deDE" then
    L["Module_Tooltips"] = "Tooltips wie in Retail"
    L["ModuleShort_Tooltips"] = "Tooltips"
    L["ModuleDesc_Tooltips"] = "Spieler in Klassenfarbe mit Lebensleiste in Klassenfarbe, das Ziel der Einheit und die Gegenstandsstufe auf Ausrüstung."
    L["Tooltips_HeaderUnits"] = "Charaktere"
    L["Tooltips_OptClassColor"] = "Spieler in Klassenfarbe"
    L["Tooltips_OptClassColorTip"] = "Name und Lebensleiste von Spielern in ihrer Klassenfarbe."
    L["Tooltips_OptTarget"] = "Ziel anzeigen"
    L["Tooltips_OptTargetTip"] = "Zusätzliche Zeile mit dem Ziel des Charakters."
    L["Tooltips_HeaderItems"] = "Gegenstände"
    L["Tooltips_OptItemLevel"] = "Gegenstandsstufe auf Ausrüstung"
    L["Tooltips_OptItemLevelTip"] = "Ergänzt die Gegenstandsstufe bei Waffen und Rüstung, wenn der Tooltip sie nicht zeigt."
    L["Tooltips_Target"] = "Ziel: %s"
    L["Tooltips_TargetYou"] = "DICH"
    L["Tooltips_ItemLevel"] = "Gegenstandsstufe %d"
end
