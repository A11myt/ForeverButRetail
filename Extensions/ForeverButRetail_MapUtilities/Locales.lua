local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

L["Module_MapUtilities"] = "Map utilities"
L["ModuleShort_MapUtilities"] = "MapUtilities"
L["ModuleDesc_MapUtilities"] = "World map comfort: player and cursor coordinates, a level range on each zone of a continent map, and an adjustable map (scale, opacity, movable)."

L["MapUtilities_HeaderInfo"] = "Information"
L["MapUtilities_OptCoords"] = "Coordinates"
L["MapUtilities_OptCoordsTip"] = "Shows your position and the cursor position at the bottom of the world map."
L["MapUtilities_OptZoneLevels"] = "Zone level ranges"
L["MapUtilities_OptZoneLevelsTip"] = "Shows the level range on each zone of a continent map (from the client; may be empty in Forever)."
L["MapUtilities_HeaderMap"] = "Map"
L["MapUtilities_OptScale"] = "Map size"
L["MapUtilities_OptScaleTip"] = "Size of the world map in percent. 100 = Blizzard default; the map is only changed when you move away from it."
L["MapUtilities_OptOpacity"] = "Map opacity"
L["MapUtilities_OptOpacityTip"] = "Opacity of the world map in percent. 100 = fully opaque (Blizzard default)."
L["MapUtilities_OptMovable"] = "Movable map"
L["MapUtilities_OptMovableTip"] = "Lets you drag the world map by its title bar; the position is remembered. Off while another map add-on is active."
L["MapUtilities_Percent"] = "%d %%"

L["MapUtilities_Player"] = "You: %.1f, %.1f"
L["MapUtilities_Cursor"] = "Cursor: %.1f, %.1f"

if GetLocale() == "deDE" then
    L["Module_MapUtilities"] = "Karten-Werkzeuge"
    L["ModuleShort_MapUtilities"] = "MapUtilities"
    L["ModuleDesc_MapUtilities"] = "Weltkarten-Komfort: Spieler- und Maus-Koordinaten, ein Stufenbereich auf jeder Zone einer Kontinentkarte und eine anpassbare Karte (Größe, Deckkraft, verschiebbar)."

    L["MapUtilities_HeaderInfo"] = "Informationen"
    L["MapUtilities_OptCoords"] = "Koordinaten"
    L["MapUtilities_OptCoordsTip"] = "Zeigt deine Position und die Maus-Position unten auf der Weltkarte."
    L["MapUtilities_OptZoneLevels"] = "Zonen-Stufenbereiche"
    L["MapUtilities_OptZoneLevelsTip"] = "Zeigt den Stufenbereich auf jeder Zone einer Kontinentkarte (vom Client; in Forever evtl. leer)."
    L["MapUtilities_HeaderMap"] = "Karte"
    L["MapUtilities_OptScale"] = "Kartengröße"
    L["MapUtilities_OptScaleTip"] = "Größe der Weltkarte in Prozent. 100 = Blizzard-Standard; die Karte wird nur verändert, wenn du davon abweichst."
    L["MapUtilities_OptOpacity"] = "Karten-Deckkraft"
    L["MapUtilities_OptOpacityTip"] = "Deckkraft der Weltkarte in Prozent. 100 = ganz deckend (Blizzard-Standard)."
    L["MapUtilities_OptMovable"] = "Karte verschiebbar"
    L["MapUtilities_OptMovableTip"] = "Erlaubt, die Weltkarte an der Titelleiste zu ziehen; die Position wird gemerkt. Aus, solange ein anderes Karten-Addon aktiv ist."
    L["MapUtilities_Percent"] = "%d %%"

    L["MapUtilities_Player"] = "Du: %.1f, %.1f"
    L["MapUtilities_Cursor"] = "Maus: %.1f, %.1f"
end
