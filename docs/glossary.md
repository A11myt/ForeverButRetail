# Glossar – Begriffe in den Texten (deDE / enUS)

Verbindlich für alle `Locales/*.lua` und `Extensions/*/Locales.lua` (release.md Punkt 10). Neue Texte zuerst hier
nachschlagen; fehlt ein Begriff, ergänzen. Stand 2026-12-04 (Urlaubs-Lauf 1) – Wahl bei Geschmacksfragen ist eine
Annahme und leicht änderbar (eine Suche über die Locale-Dateien).

## Grundsätze

- **Blizzard-Begriffe zuerst**: Was der Client selbst benennt (Aktionsleiste, Bearbeitungsmodus, Einheitenfenster,
  Abenteuerführer, Ruf, Gegenstandsstufe), heißt bei uns genauso.
- **Kurz und aktiv**: Hilfetexte sagen, was passiert („Zeigt …“, „Setzt …“, „Aus: …“), nicht „Diese Option …“.
- **Hilfetext für jede Option** (Pflicht, `tools/sim/locales.py` prüft das). Bei Schaltern mit Nebenwirkung den
  Aus-Zustand nennen („Aus: stellt deine vorherigen Werte wieder her“).
- **Englisch = britische Schreibweise** (colour, grey), weil der Großteil schon so geschrieben ist.
- **Du-Form** im Deutschen, kein „Sie“.

## Begriffe

| Begriff deDE | Begriff enUS | Bedeutung / nicht verwenden |
|---|---|---|
| Einstellungen | settings | Unsere Seiten unter Esc → Optionen → AddOns. **Nicht** „Optionen“ (außer im Menüpfad „Esc → Optionen“, so heißt Blizzards Menü). |
| Spieleinstellungen | game settings | Blizzards eigene Einstellungen / CVars. |
| Komfort-Einstellungen | comfort settings | Die CVars aus dem Setup (Automatisch plündern, Kamera …). |
| Einrichtungs-Assistent / Einrichtung | setup wizard / setup | Fenster beim ersten Start (`/fbr setup`). |
| Basis | base | Addon `ForeverButRetail` (Core, Retail-Look, Setup). |
| Erweiterung | extension | Eigenes Addon `ForeverButRetail_<Name>`, in der AddOn-Liste abschaltbar. **Nicht** „Plugin“. |
| Modul | module | Ein Teil mit Ein/Aus-Schalter in den Einstellungen (Basis-Teile und Erweiterungen). |
| Addon / AddOn-Liste | add-on / AddOn list | deDE „Addon“, enUS „add-on“; die Liste heißt wie bei Blizzard „AddOn-Liste“. |
| Button | button | Klickbare Schaltfläche (Minimap-Button, Aktionsbuttons). **Nicht** „Knopf“ / „Schaltfläche“. |
| Minimap | minimap | **Nicht** „Minikarte“ (im Projekt durchgehend Minimap). |
| Retail-Look | Retail look | Allgemein: sieht aus wie Retail. **Nicht** „Retail-Optik“ / „Retail-Stil“ / „Retail style“. |
| Retail-Grafik | Retail art | Speziell: die originalen Retail-Texturen aus dem Client (`Data/RetailAtlas.lua`). |
| Bearbeitungsmodus | Edit Mode | Blizzards HUD-Editor; Positionen kommen von dort, nicht vom Addon. |
| Layout | layout | Ein Bearbeitungsmodus-Layout („Retail-Layout“). |
| Stufe | level | Die Zahl (Charakter-, Gegenstands-, Dungeonstufe). „Level-Up“ nur als Name des Fensters/Moduls. |
| Gegenstandsstufe | item level | **Nicht** „iLvl“ im Fließtext (in engen Anzeigen erlaubt). |
| Lehrer / Klassenlehrer | trainer / class trainer | NPC. „Trainer“ ist nur der Name der Erweiterung. |
| Talent-Pfad | talent path | Empfohlene Reihenfolge der Talente (Erweiterung Talents). |
| Sammelort | gathering spot | Gespeicherter Fundort eines Krauts/Erzes. |
| Abenteuerführer | Adventure Guide | Unser Journal-Fenster (wie Blizzards Name in Retail). |
| Questreihe | quest chain | Erweiterung Quests. |
| Entwicklermodus | developer mode | Selbsttest, Dumps, Prüfungen – für die Pflege des Addons. |
| zurücksetzen | reset | Auf Standardwerte. „wiederherstellen“ / „restore“ = vorherigen Zustand des Nutzers zurückholen. |
