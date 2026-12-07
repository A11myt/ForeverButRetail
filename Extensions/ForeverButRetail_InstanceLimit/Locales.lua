local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_InstanceLimit"] = "Instance limit"
L["ModuleShort_InstanceLimit"] = "Instances"
L["ModuleDesc_InstanceLimit"] = "Counts the dungeons you entered in the last hour (re-entering the same run counts once, a reset starts a new one) and warns before the hourly instance limit."
L["InstanceLimit_Header"] = "Instance limit"
L["InstanceLimit_OptLimit"] = "Instances per hour"
L["InstanceLimit_OptLimitTip"] = "How many new instances the server allows per hour. Classic: 5."
L["InstanceLimit_OptWarn"] = "Warn when entering"
L["InstanceLimit_OptWarnTip"] = "Chat message with the count each time you enter a new instance, red with a sound once the limit is reached."
L["InstanceLimit_OptList"] = "Show list"
L["InstanceLimit_OptListTip"] = "Prints the instances of the last hour in the chat (also /fbr instances)."
L["InstanceLimit_Slider"] = "%d"
L["InstanceLimit_Entered"] = "Instance %d of %d this hour: %s."
L["InstanceLimit_Full"] = "Instance limit reached (%d/%d) – next free slot in %s."
L["InstanceLimit_ListHeader"] = "Instances in the last hour: %d/%d"
L["InstanceLimit_ListLine"] = "  %s – %s ago (free again in %s)"
L["InstanceLimit_ListEmpty"] = "No instances in the last hour."
L["InstanceLimit_Reset"] = "Reset recognised – re-entering counts as a new instance."

if GetLocale() == "deDE" then
    L["Module_InstanceLimit"] = "Instanz-Limit"
    L["ModuleShort_InstanceLimit"] = "Instanzen"
    L["ModuleDesc_InstanceLimit"] = "Zählt die Dungeons, die du in der letzten Stunde betreten hast (erneutes Betreten desselben Laufs zählt einmal, ein Reset startet einen neuen), und warnt vor dem stündlichen Instanz-Limit."
    L["InstanceLimit_Header"] = "Instanz-Limit"
    L["InstanceLimit_OptLimit"] = "Instanzen pro Stunde"
    L["InstanceLimit_OptLimitTip"] = "Wie viele neue Instanzen der Server pro Stunde erlaubt. Classic: 5."
    L["InstanceLimit_OptWarn"] = "Beim Betreten melden"
    L["InstanceLimit_OptWarnTip"] = "Chat-Meldung mit dem Zähler bei jeder neuen Instanz, rot mit Ton, sobald das Limit erreicht ist."
    L["InstanceLimit_OptList"] = "Liste zeigen"
    L["InstanceLimit_OptListTip"] = "Zeigt die Instanzen der letzten Stunde im Chat (auch /fbr instances)."
    L["InstanceLimit_Slider"] = "%d"
    L["InstanceLimit_Entered"] = "Instanz %d von %d in dieser Stunde: %s."
    L["InstanceLimit_Full"] = "Instanz-Limit erreicht (%d/%d) – nächster freier Platz in %s."
    L["InstanceLimit_ListHeader"] = "Instanzen der letzten Stunde: %d/%d"
    L["InstanceLimit_ListLine"] = "  %s – vor %s (wieder frei in %s)"
    L["InstanceLimit_ListEmpty"] = "Keine Instanzen in der letzten Stunde."
    L["InstanceLimit_Reset"] = "Reset erkannt – erneutes Betreten zählt als neue Instanz."
end
