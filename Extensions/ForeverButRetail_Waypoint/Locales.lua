local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_Waypoint"] = "Waypoint arrow"
L["ModuleShort_Waypoint"] = "Waypoint"
L["ModuleDesc_Waypoint"] = "Shows a Retail-like arrow that points to the destination you are tracking (a map pin or waypoint), with the distance in yards."
L["Waypoint_HeaderArrow"] = "Direction arrow"
L["Waypoint_OptShow"] = "Show the direction arrow"
L["Waypoint_OptShowTip"] = "When you track a pin or waypoint on the map, an arrow on screen points toward it."
L["Waypoint_OptDistance"] = "Show the distance"
L["Waypoint_OptDistanceTip"] = "Prints the remaining distance in yards under the arrow (only when the game reports it)."
L["Waypoint_OptLocked"] = "Lock the arrow in place"
L["Waypoint_OptLockedTip"] = "When unlocked you can drag the arrow with the left mouse button."
L["Waypoint_HeaderPosition"] = "Position"
L["Waypoint_OptReset"] = "Reset position"
L["Waypoint_OptResetTip"] = "Moves the arrow back to the top center of the screen."
L["Waypoint_Dragging"] = "Waypoint arrow: drag it, then lock it again in the options."
L["Waypoint_Reset"] = "Waypoint arrow moved back to the top center."
L["Waypoint_Check"] = "Waypoint check – tracking: %s · next stop (map: x, y text): %s · nav distance: %s"
L["Waypoint_TargetCorpse"] = "Your corpse"
L["Waypoint_TargetPin"] = "Map pin: %s %.1f, %.1f"
L["Waypoint_TargetPinPlain"] = "Map pin"
L["Waypoint_TargetQuest"] = "Quest: %s"
L["Waypoint_TargetTaxi"] = "Flight master"
L["Waypoint_Via"] = "via %s"

if GetLocale() == "deDE" then
    L["Module_Waypoint"] = "Richtungspfeil"
    L["ModuleShort_Waypoint"] = "Wegpunkt"
    L["ModuleDesc_Waypoint"] = "Zeigt einen Retail-artigen Pfeil, der zu dem Ziel zeigt, das du verfolgst (ein Kartenpunkt oder Wegpunkt), mit der Entfernung in Metern."
    L["Waypoint_HeaderArrow"] = "Richtungspfeil"
    L["Waypoint_OptShow"] = "Richtungspfeil anzeigen"
    L["Waypoint_OptShowTip"] = "Wenn du einen Punkt oder Wegpunkt auf der Karte verfolgst, zeigt ein Pfeil auf dem Bildschirm dorthin."
    L["Waypoint_OptDistance"] = "Entfernung anzeigen"
    L["Waypoint_OptDistanceTip"] = "Zeigt die Restentfernung unter dem Pfeil (nur wenn das Spiel sie liefert)."
    L["Waypoint_OptLocked"] = "Pfeil festhalten"
    L["Waypoint_OptLockedTip"] = "Wenn nicht festgehalten, kannst du den Pfeil mit der linken Maustaste ziehen."
    L["Waypoint_HeaderPosition"] = "Position"
    L["Waypoint_OptReset"] = "Position zurücksetzen"
    L["Waypoint_OptResetTip"] = "Setzt den Pfeil wieder nach oben in die Mitte des Bildschirms."
    L["Waypoint_Dragging"] = "Richtungspfeil: ziehen, dann in den Optionen wieder festhalten."
    L["Waypoint_Reset"] = "Richtungspfeil wieder oben in die Mitte gesetzt."
    L["Waypoint_Check"] = "Wegpunkt-Prüfung – verfolgt: %s · nächster Zwischenpunkt (Karte: x, y Text): %s · Nav-Entfernung: %s"
    L["Waypoint_TargetCorpse"] = "Deine Leiche"
    L["Waypoint_TargetPin"] = "Kartenmarkierung: %s %.1f, %.1f"
    L["Waypoint_TargetPinPlain"] = "Kartenmarkierung"
    L["Waypoint_TargetQuest"] = "Quest: %s"
    L["Waypoint_TargetTaxi"] = "Flugmeister"
    L["Waypoint_Via"] = "über %s"
end
