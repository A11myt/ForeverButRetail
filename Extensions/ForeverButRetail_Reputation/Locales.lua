local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Reputation"] = "Reputation bar"
L["ModuleShort_Reputation"] = "Reputation"
L["ModuleDesc_Reputation"] = "Shows the reputation bar like Retail: it switches to the faction you are gaining reputation with."
L["Reputation_HeaderBar"] = "Reputation bar"
L["Reputation_OptAutoWatch"] = "Follow reputation gains"
L["Reputation_OptAutoWatchTip"] = "Whenever you gain reputation, the bar above the action bars shows that faction (like Retail)."
L["Reputation_OptSkipMax"] = "Skip exalted factions"
L["Reputation_OptSkipMaxTip"] = "Factions that are already exalted do not take over the bar."
L["Reputation_OptChat"] = "Message when the bar switches"
L["Reputation_OptChatTip"] = "Writes a short chat message when the reputation bar switches to another faction."

L["Reputation_Switched"] = "Reputation bar: %s (%s)."

if GetLocale() == "deDE" then
    L["Module_Reputation"] = "Rufleiste"
    L["ModuleShort_Reputation"] = "Ruf"
    L["ModuleDesc_Reputation"] = "Zeigt die Rufleiste wie in Retail: Sie wechselt zur Fraktion, bei der du gerade Ruf bekommst."
    L["Reputation_HeaderBar"] = "Rufleiste"
    L["Reputation_OptAutoWatch"] = "Rufgewinnen folgen"
    L["Reputation_OptAutoWatchTip"] = "Sobald du Ruf bekommst, zeigt die Leiste über den Aktionsleisten diese Fraktion (wie in Retail)."
    L["Reputation_OptSkipMax"] = "Ehrfürchtige Fraktionen überspringen"
    L["Reputation_OptSkipMaxTip"] = "Fraktionen, die schon ehrfürchtig sind, übernehmen die Leiste nicht."
    L["Reputation_OptChat"] = "Meldung beim Wechsel"
    L["Reputation_OptChatTip"] = "Schreibt eine kurze Chat-Meldung, wenn die Rufleiste zu einer anderen Fraktion wechselt."

    L["Reputation_Switched"] = "Rufleiste: %s (%s)."
end
