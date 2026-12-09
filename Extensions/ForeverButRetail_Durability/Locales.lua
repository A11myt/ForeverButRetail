local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Durability"] = "Durability warning"
L["ModuleShort_Durability"] = "Durability"
L["ModuleDesc_Durability"] = "Warns before your gear breaks and reminds you to repair at a merchant (does not repair by itself)."

L["Durability_HeaderWarn"] = "Warning"
L["Durability_OptWarn"] = "Warn when durability is low"
L["Durability_OptWarnTip"] = "Prints a chat message when your overall durability or a single item drops below the threshold."
L["Durability_OptSound"] = "Play a sound with the warning"
L["Durability_OptSoundTip"] = "A short warning sound plays together with the chat message."
L["Durability_OptThreshold"] = "Warning threshold"
L["Durability_OptThresholdTip"] = "Below this durability (overall or of a single item) you get warned."
L["Durability_SliderPercent"] = "%d%%"
L["Durability_OptRepairReminder"] = "Remind to repair at merchants"
L["Durability_OptRepairReminderTip"] = "At a merchant that can repair, shows the full repair cost when your gear is worn."

L["Durability_HeaderDisplay"] = "Display"
L["Durability_OptShow"] = "Show a durability display"
L["Durability_OptShowTip"] = "A small movable window with your overall durability (drag to move)."

L["Durability_Low"] = "Durability low: %d%%. Repair soon."
L["Durability_VeryLow"] = "Durability very low: %d%%! Repair now."
L["Durability_ItemLow"] = "An item is badly worn: %d%% (overall %d%%). Repair soon."
L["Durability_ItemVeryLow"] = "An item is almost broken: %d%% (overall %d%%)! Repair now."
L["Durability_RepairReminder"] = "Repair all: %s (durability %d%%)."
L["Durability_DisplayText"] = "Durability: %d%%"

if GetLocale() == "deDE" then
    L["Module_Durability"] = "Haltbarkeitswarnung"
    L["ModuleShort_Durability"] = "Haltbarkeit"
    L["ModuleDesc_Durability"] = "Warnt, bevor die Ausrüstung kaputtgeht, und erinnert beim Händler ans Reparieren (repariert nicht selbst)."

    L["Durability_HeaderWarn"] = "Warnung"
    L["Durability_OptWarn"] = "Warnen bei niedriger Haltbarkeit"
    L["Durability_OptWarnTip"] = "Gibt eine Chatmeldung aus, wenn die Gesamt-Haltbarkeit oder ein einzelner Gegenstand unter die Schwelle fällt."
    L["Durability_OptSound"] = "Ton zur Warnung abspielen"
    L["Durability_OptSoundTip"] = "Zur Chat-Meldung erklingt ein kurzer Warnton."
    L["Durability_OptThreshold"] = "Warnschwelle"
    L["Durability_OptThresholdTip"] = "Unter dieser Haltbarkeit (gesamt oder eines einzelnen Gegenstands) wirst du gewarnt."
    L["Durability_SliderPercent"] = "%d%%"
    L["Durability_OptRepairReminder"] = "Beim Händler ans Reparieren erinnern"
    L["Durability_OptRepairReminderTip"] = "Bei einem Händler, der reparieren kann, werden die vollen Reparaturkosten gezeigt, wenn die Ausrüstung abgenutzt ist."

    L["Durability_HeaderDisplay"] = "Anzeige"
    L["Durability_OptShow"] = "Haltbarkeitsanzeige zeigen"
    L["Durability_OptShowTip"] = "Ein kleines verschiebbares Fenster mit der Gesamt-Haltbarkeit (zum Verschieben ziehen)."

    L["Durability_Low"] = "Haltbarkeit niedrig: %d%%. Bald reparieren."
    L["Durability_VeryLow"] = "Haltbarkeit sehr niedrig: %d%%! Jetzt reparieren."
    L["Durability_ItemLow"] = "Ein Gegenstand ist stark abgenutzt: %d%% (gesamt %d%%). Bald reparieren."
    L["Durability_ItemVeryLow"] = "Ein Gegenstand ist fast kaputt: %d%% (gesamt %d%%)! Jetzt reparieren."
    L["Durability_RepairReminder"] = "Alles reparieren: %s (Haltbarkeit %d%%)."
    L["Durability_DisplayText"] = "Haltbarkeit: %d%%"
end
