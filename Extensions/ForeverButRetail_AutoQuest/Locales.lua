local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_AutoQuest"] = "Auto quest"
L["ModuleShort_AutoQuest"] = "AutoQuest"
L["ModuleDesc_AutoQuest"] = "Speeds up questing like Retail: accepts quests, optionally turns in finished ones and skips a single gossip option. Hold Shift to pause."

L["AutoQuest_HeaderGeneral"] = "Auto quest"
L["AutoQuest_OptAccept"] = "Accept quests"
L["AutoQuest_OptAcceptTip"] = "Automatically accepts quests offered by a quest giver."
L["AutoQuest_OptTurnIn"] = "Turn in finished quests"
L["AutoQuest_OptTurnInTip"] = "Automatically hands in completed quests. Quests that let you choose a reward are left to you."
L["AutoQuest_OptGossip"] = "Skip single gossip option"
L["AutoQuest_OptGossipTip"] = "When an NPC has exactly one dialog option and no quests, select it automatically (e.g. a flight master's only line)."
L["AutoQuest_OptSkipTrivial"] = "Skip grey (trivial) quests"
L["AutoQuest_OptSkipTrivialTip"] = "Do not auto-accept quests that are too low level to be worthwhile."
L["AutoQuest_OptPause"] = "Hold Shift to pause"
L["AutoQuest_OptPauseTip"] = "While you hold Shift, nothing is automated, so you can talk to NPCs normally."

if GetLocale() == "deDE" then
    L["Module_AutoQuest"] = "Auto-Quest"
    L["ModuleShort_AutoQuest"] = "AutoQuest"
    L["ModuleDesc_AutoQuest"] = "Beschleunigt das Questen wie in Retail: nimmt Quests an, gibt fertige optional ab und überspringt eine einzelne Gossip-Option. Umschalt hält an."

    L["AutoQuest_HeaderGeneral"] = "Auto-Quest"
    L["AutoQuest_OptAccept"] = "Quests annehmen"
    L["AutoQuest_OptAcceptTip"] = "Nimmt angebotene Quests automatisch an."
    L["AutoQuest_OptTurnIn"] = "Fertige Quests abgeben"
    L["AutoQuest_OptTurnInTip"] = "Gibt abgeschlossene Quests automatisch ab. Quests mit Belohnungsauswahl bleiben dir überlassen."
    L["AutoQuest_OptGossip"] = "Einzelne Gossip-Option überspringen"
    L["AutoQuest_OptGossipTip"] = "Hat ein NPC genau eine Dialog-Option und keine Quests, wähle sie automatisch (z.B. die einzige Zeile eines Flugmeisters)."
    L["AutoQuest_OptSkipTrivial"] = "Graue (triviale) Quests überspringen"
    L["AutoQuest_OptSkipTrivialTip"] = "Nimmt Quests, die zu niedrigstufig sind, nicht automatisch an."
    L["AutoQuest_OptPause"] = "Umschalt hält an"
    L["AutoQuest_OptPauseTip"] = "Solange du Umschalt hältst, wird nichts automatisiert – so sprichst du normal mit NPCs."
end
