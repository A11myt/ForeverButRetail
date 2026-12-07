local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_PriceTip"] = "Prices on tooltips"
L["ModuleShort_PriceTip"] = "Prices"
L["ModuleDesc_PriceTip"] = "Adds vendor sell value, total stack value and how many you carry to item tooltips, like Retail."
L["PriceTip_Header"] = "Show on item tooltips"
L["PriceTip_OptSell"] = "Vendor sell value"
L["PriceTip_OptSellTip"] = "Shows what a merchant pays for one item."
L["PriceTip_OptStack"] = "Total stack value"
L["PriceTip_OptStackTip"] = "For stacks: also shows the value of the whole stack."
L["PriceTip_OptBags"] = "Count in bags"
L["PriceTip_OptBagsTip"] = "Shows how many of the item are in your bags."
L["PriceTip_Sell"] = "Sell"
L["PriceTip_Stack"] = "Stack (%d)"
L["PriceTip_Bags"] = "Bags: %d"

if GetLocale() == "deDE" then
    L["Module_PriceTip"] = "Preise auf Tooltips"
    L["ModuleShort_PriceTip"] = "Preise"
    L["ModuleDesc_PriceTip"] = "Ergänzt Verkaufswert, Stapelwert gesamt und die getragene Anzahl auf Gegenstands-Tooltips, wie in Retail."
    L["PriceTip_Header"] = "Auf Gegenstands-Tooltips anzeigen"
    L["PriceTip_OptSell"] = "Verkaufswert"
    L["PriceTip_OptSellTip"] = "Zeigt, was ein Händler für einen Gegenstand zahlt."
    L["PriceTip_OptStack"] = "Stapelwert gesamt"
    L["PriceTip_OptStackTip"] = "Bei Stapeln: zeigt auch den Wert des ganzen Stapels."
    L["PriceTip_OptBags"] = "Anzahl in Taschen"
    L["PriceTip_OptBagsTip"] = "Zeigt, wie viele davon in deinen Taschen sind."
    L["PriceTip_Sell"] = "Verkauf"
    L["PriceTip_Stack"] = "Stapel (%d)"
    L["PriceTip_Bags"] = "Taschen: %d"
end
