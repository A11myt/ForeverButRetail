local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Kept inside the module so the shared locale files stay untouched.
local L = ns.L

L["Module_XPView"] = "XP HUD"
L["ModuleShort_XPView"] = "XP HUD"
L["ModuleDesc_XPView"] = "A slim, movable XP HUD for levelling: XP per hour this session, estimated time to the next level and XP remaining. The rested (blue) bar is left to Forever's own XP bar."

-- Options
L["XPView_HeaderShow"] = "Display"
L["XPView_OptShow"] = "Show the XP HUD"
L["XPView_OptShowTip"] = "A small, draggable panel near the top of the screen. Also toggled with /fbr xp."
L["XPView_OptMinimap"] = "Minimap button"
L["XPView_OptMinimapTip"] = "A round button at the minimap edge that toggles the HUD."
L["XPView_HeaderLines"] = "Lines"
L["XPView_OptLineRate"] = "Show XP per hour"
L["XPView_OptLineTime"] = "Show time to level"
L["XPView_OptLineLeft"] = "Show XP remaining"
L["XPView_OptLinePercent"] = "Show XP remaining as percent"
L["XPView_OptLineKills"] = "Show kills / quests to level"
L["XPView_OptLineKillsTip"] = "A rough estimate from the average XP you gained per kill and per quest this session."
L["XPView_HeaderData"] = "Session"
L["XPView_BtnReset"] = "Reset the session"
L["XPView_BtnResetTip"] = "Starts the XP-per-hour measurement over from now. The session also resets on login."
L["XPView_BtnResetPos"] = "Reset the HUD position"

-- HUD
L["XPView_Title"] = "XP"
L["XPView_Rate"] = "XP/h"
L["XPView_TimeToLevel"] = "To level"
L["XPView_Remaining"] = "XP left"
L["XPView_Kills"] = "Kills"
L["XPView_Quests"] = "Quests"
L["XPView_MaxLevel"] = "Max level"
L["XPView_Unknown"] = "~"
-- tooltip / minimap
L["XPView_TipTitle"] = "XP HUD"
L["XPView_TipClick"] = "Click: show/hide the HUD"
L["XPView_TipDrag"] = "Drag the HUD to move it."
L["XPView_SessionReset"] = "XP session reset."
L["XPView_PosReset"] = "XP HUD position reset."

if GetLocale() == "deDE" then
    L["Module_XPView"] = "EP-HUD"
    L["ModuleShort_XPView"] = "EP-HUD"
    L["ModuleDesc_XPView"] = "Ein schlankes, verschiebbares EP-HUD fürs Leveln: EP pro Stunde in dieser Sitzung, geschätzte Zeit bis zum nächsten Level und verbleibende EP. Die blaue Rasten-Zone bleibt Forevers eigener EP-Leiste überlassen."

    L["XPView_HeaderShow"] = "Anzeige"
    L["XPView_OptShow"] = "EP-HUD anzeigen"
    L["XPView_OptShowTip"] = "Ein kleines, verschiebbares Feld am oberen Bildschirmrand. Auch per /fbr xp umschaltbar."
    L["XPView_OptMinimap"] = "Minimap-Knopf"
    L["XPView_OptMinimapTip"] = "Ein runder Knopf am Minimap-Rand, der das HUD umschaltet."
    L["XPView_HeaderLines"] = "Zeilen"
    L["XPView_OptLineRate"] = "EP pro Stunde anzeigen"
    L["XPView_OptLineTime"] = "Zeit bis Level anzeigen"
    L["XPView_OptLineLeft"] = "Verbleibende EP anzeigen"
    L["XPView_OptLinePercent"] = "Verbleibende EP als Prozent anzeigen"
    L["XPView_OptLineKills"] = "Kills / Quests bis Level anzeigen"
    L["XPView_OptLineKillsTip"] = "Eine grobe Schätzung aus den durchschnittlichen EP pro Kill und pro Quest in dieser Sitzung."
    L["XPView_HeaderData"] = "Sitzung"
    L["XPView_BtnReset"] = "Sitzung zurücksetzen"
    L["XPView_BtnResetTip"] = "Beginnt die EP-pro-Stunde-Messung ab jetzt neu. Die Sitzung setzt sich auch beim Einloggen zurück."
    L["XPView_BtnResetPos"] = "HUD-Position zurücksetzen"

    L["XPView_Title"] = "EP"
    L["XPView_Rate"] = "EP/h"
    L["XPView_TimeToLevel"] = "Bis Level"
    L["XPView_Remaining"] = "EP übrig"
    L["XPView_Kills"] = "Kills"
    L["XPView_Quests"] = "Quests"
    L["XPView_MaxLevel"] = "Maximalstufe"
    L["XPView_Unknown"] = "~"
    L["XPView_TipTitle"] = "EP-HUD"
    L["XPView_TipClick"] = "Klick: HUD ein-/ausblenden"
    L["XPView_TipDrag"] = "HUD mit der Maus verschieben."
    L["XPView_SessionReset"] = "EP-Sitzung zurückgesetzt."
    L["XPView_PosReset"] = "EP-HUD-Position zurückgesetzt."
end
