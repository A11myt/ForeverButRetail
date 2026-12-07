local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_FlightTimer"] = "Flight timer"
L["ModuleShort_FlightTimer"] = "Flight timer"
L["ModuleDesc_FlightTimer"] = "Learns how long each flight takes (account-wide) and shows a countdown bar while flying and the duration on the flight map."
L["FlightTimer_HeaderShow"] = "Show"
L["FlightTimer_OptBar"] = "Timer bar while flying"
L["FlightTimer_OptBarTip"] = "Shows a bar with the remaining flight time while you fly (once the route has been flown before)."
L["FlightTimer_OptTooltip"] = "Flight time on the flight map"
L["FlightTimer_OptTooltipTip"] = "Hovering a destination at the flight master shows how long the flight takes – learned once flown, before that estimated from the route length (~)."
L["FlightTimer_OptMoveLeave"] = "Move the native 'leave flight' button"
L["FlightTimer_OptMoveLeaveTip"] = "Blizzard's default 'leave flight' button overlaps the action bars. This moves it up next to the flight controls while flying."
L["FlightTimer_HeaderData"] = "Data"
L["FlightTimer_BtnClear"] = "Forget flight times"
L["FlightTimer_BtnClearTip"] = "Deletes all learned flight times. Needs a second click."
L["FlightTimer_Cleared"] = "All learned flight times deleted."
L["FlightTimer_Learning"] = "measuring flight time"
L["FlightTimer_Tooltip"] = "Flight time: %s"
L["FlightTimer_Learned"] = "Flight time learned: %s → %s %s."
L["FlightTimer_EarlyLanding"] = "Get off early"
L["FlightTimer_EarlyLandingTip"] = "Ask to land at the next flight point along the route."

if GetLocale() == "deDE" then
    L["Module_FlightTimer"] = "Flug-Timer"
    L["ModuleShort_FlightTimer"] = "Flug-Timer"
    L["ModuleDesc_FlightTimer"] = "Lernt, wie lange jeder Flug dauert (account-weit), und zeigt im Flug eine Countdown-Leiste sowie die Dauer auf der Flugkarte."
    L["FlightTimer_HeaderShow"] = "Anzeigen"
    L["FlightTimer_OptBar"] = "Timer-Leiste im Flug"
    L["FlightTimer_OptBarTip"] = "Zeigt im Flug eine Leiste mit der restlichen Flugzeit (sobald die Strecke schon einmal geflogen wurde)."
    L["FlightTimer_OptTooltip"] = "Flugzeit auf der Flugkarte"
    L["FlightTimer_OptTooltipTip"] = "Maus über ein Ziel beim Flugmeister zeigt, wie lange der Flug dauert – gelernt nach dem ersten Flug, vorher aus der Streckenlänge geschätzt (~)."
    L["FlightTimer_OptMoveLeave"] = "Nativen „Flug verlassen“-Knopf umhängen"
    L["FlightTimer_OptMoveLeaveTip"] = "Blizzards Standard-Knopf „Flug verlassen“ überlappt die Aktionsleisten. Dies schiebt ihn im Flug nach oben neben die Flug-Steuerung."
    L["FlightTimer_HeaderData"] = "Daten"
    L["FlightTimer_BtnClear"] = "Flugzeiten vergessen"
    L["FlightTimer_BtnClearTip"] = "Löscht alle gelernten Flugzeiten. Braucht einen zweiten Klick."
    L["FlightTimer_Cleared"] = "Alle gelernten Flugzeiten gelöscht."
    L["FlightTimer_Learning"] = "Flugzeit wird gemessen"
    L["FlightTimer_Tooltip"] = "Flugzeit: %s"
    L["FlightTimer_Learned"] = "Flugzeit gelernt: %s → %s %s."
    L["FlightTimer_EarlyLanding"] = "Früher aussteigen"
    L["FlightTimer_EarlyLandingTip"] = "Am nächsten Flugpunkt der Route absteigen."
end
