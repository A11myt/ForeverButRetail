local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept in the module folder so the shared locale files stay conflict-free.
local L = ns.L

L["Module_Trainer"] = "Trainer recommendations"
L["Trainer_OptTags"] = "Show ratings at the class trainer"
L["Trainer_OptTagsTip"] = "Marks each ability at the class trainer as buy / optional / skip for your specialization."
L["Trainer_TagBuy"] = "Buy"
L["Trainer_TagOptional"] = "Opt."
L["Trainer_TagSkip"] = "Skip"
L["Trainer_RatingBuy"] = "Recommended"
L["Trainer_RatingOptional"] = "Optional"
L["Trainer_RatingSkip"] = "Not needed"
L["Trainer_TooltipSpec"] = "%s for %s"
L["Trainer_TooltipNoSpec"] = "%s (no specialization chosen)"
L["Trainer_Summary"] = "For %s:\nBuy: %d (%s)\nOptional: %d (%s)"
L["Trainer_NoSpec"] = "none"
L["Trainer_SpecSet"] = "Ratings now for: %s%s. Change with /fbr trainer spec <name|auto>."
L["Trainer_SpecUnknown"] = "Unknown specialization: %s"
L["Trainer_SlashStatus"] = "Class %s, spec: %s. Rated abilities: %d, unresolved IDs: %d. Trainer dump: %d entries."
L["Trainer_SlashUnresolved"] = "Unresolved spell IDs: %s"
L["Trainer_SlashUnrated"] = "Seen at the trainer, not rated yet: %s"
L["Trainer_SlashNoData"] = "No trainer data for class %s yet."
L["ModuleShort_Trainer"] = "Trainer"
L["ModuleDesc_Trainer"] = "Buy / optional / skip ratings for every ability at the class trainer, based on your specialization."
L["Trainer_HeaderTrainer"] = "Class trainer"
L["Trainer_OptSpec"] = "Rate for specialization"
L["Trainer_OptSpecTip"] = "Specialization used for the ratings on this character (same as /fbr trainer spec). Automatic: talent path or tree with the most points."
L["Trainer_BtnStatus"] = "Show status in chat"
L["Trainer_BtnStatusTip"] = "Class, specialization and number of rated abilities (same as /fbr trainer)."

L["Trainer_SlashHelp"] = "/fbr trainer - status and abilities without a rating · /fbr trainer spec <1-3 or auto> - choose the specialisation"

if GetLocale() ~= "deDE" then
    return
end

L["Module_Trainer"] = "Lehrer-Empfehlungen"
L["Trainer_OptTags"] = "Bewertungen beim Klassenlehrer anzeigen"
L["Trainer_OptTagsTip"] = "Markiert jede Fähigkeit beim Klassenlehrer als kaufen / optional / überspringen für deine Spezialisierung."
L["Trainer_TagBuy"] = "Kaufen"
L["Trainer_TagOptional"] = "Opt."
L["Trainer_TagSkip"] = "Nein"
L["Trainer_RatingBuy"] = "Empfohlen"
L["Trainer_RatingOptional"] = "Optional"
L["Trainer_RatingSkip"] = "Nicht nötig"
L["Trainer_TooltipSpec"] = "%s für %s"
L["Trainer_TooltipNoSpec"] = "%s (keine Spezialisierung gewählt)"
L["Trainer_Summary"] = "Für %s:\nKaufen: %d (%s)\nOptional: %d (%s)"
L["Trainer_NoSpec"] = "keine"
L["Trainer_SpecSet"] = "Bewertungen jetzt für: %s%s. Ändern mit /fbr trainer spec <Name|auto>."
L["Trainer_SpecUnknown"] = "Unbekannte Spezialisierung: %s"
L["Trainer_SlashStatus"] = "Klasse %s, Spezialisierung: %s. Bewertete Fähigkeiten: %d, nicht aufgelöste IDs: %d. Lehrer-Dump: %d Einträge."
L["Trainer_SlashUnresolved"] = "Nicht aufgelöste Zauber-IDs: %s"
L["Trainer_SlashUnrated"] = "Beim Lehrer gesehen, noch ohne Bewertung: %s"
L["Trainer_SlashNoData"] = "Noch keine Lehrer-Daten für Klasse %s."
L["ModuleShort_Trainer"] = "Trainer"
L["ModuleDesc_Trainer"] = "Kaufen/Optional/Überspringen-Bewertung für jede Fähigkeit beim Klassenlehrer, passend zu deiner Spezialisierung."
L["Trainer_HeaderTrainer"] = "Klassenlehrer"
L["Trainer_OptSpec"] = "Bewerten für Spezialisierung"
L["Trainer_OptSpecTip"] = "Spezialisierung für die Bewertungen auf diesem Charakter (wie /fbr trainer spec). Automatisch: Talent-Pfad oder Baum mit den meisten Punkten."
L["Trainer_BtnStatus"] = "Status im Chat zeigen"
L["Trainer_BtnStatusTip"] = "Klasse, Spezialisierung und Anzahl bewerteter Fähigkeiten (wie /fbr trainer)."
L["Trainer_SlashHelp"] = "/fbr trainer - Status und Fähigkeiten ohne Bewertung · /fbr trainer spec <1-3 oder auto> - Spezialisierung festlegen"
