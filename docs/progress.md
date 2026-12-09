# Fortschritt – ForeverButRetail

Zentrale Checkliste. Nach jeder Aufgabe aktualisieren: `[x]` = erledigt, `[~]` = Code fertig, aber ingame ungetestet.
Details zu den APIs: [api-check.md](api-check.md) · Offene Fragen: [questions.md](questions.md)

## Übersicht

`█` erledigt · `▓` Code fertig, ungetestet · `░` offen (Balken = 20 Zeichen)

| Bereich | Fortschritt | ✓ | ~ | Punkte |
|---|---|---|---|---|
| 0. Grundlagen | `█████████████▓▓▓▓▓▓▓` | 14 | 7 | 14/21 |
| 1. Core | `█████████▓▓▓▓▓▓▓▓▓░░` | 8 | 8 | 8/17 |
| 2. LevelUp | `██████████▓▓▓▓▓▓▓▓░░` | 4 | 3 | 4/8 |
| 3. Bars | `█████████▓▓▓▓▓▓▓▓▓░░` | 10 | 10 | 10/22 |
| 4. Setup | `███████▓▓▓▓▓▓▓▓▓▓▓░░` | 3 | 6 | 3/10 |
| 5. Trainer | `████▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░` | 2 | 6 | 2/9 |
| 6. Gather | `████████▓▓▓▓▓▓▓▓▓▓░░` | 4 | 5 | 4/10 |
| 7. Quests | `████████████▓▓▓▓░░░░` | 3 | 1 | 3/5 |
| 8. Journal | `███████▓▓▓▓▓▓▓▓▓▓▓░░` | 5 | 8 | 5/14 |
| 3b. Frames | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░` | 0 | 11 | 0/12 |
| 5b. Talents | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░` | 0 | 5 | 0/6 |
| 9. Tooltips | `███████▓▓▓▓▓▓▓░░░░░░` | 1 | 1 | 1/3 |
| 10. ItemLevel | `██████████▓▓▓▓▓░░░░░` | 2 | 1 | 2/4 |
| 11. FlightTimer | `█████▓▓▓▓▓▓▓▓▓▓░░░░░` | 1 | 2 | 1/4 |
| 12. Merchant | `█████▓▓▓▓▓▓▓▓▓▓░░░░░` | 1 | 2 | 1/4 |
| 13. Reputation | `███████▓▓▓▓▓▓▓░░░░░░` | 1 | 1 | 1/3 |
| 14. Statistics | `▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░░░` | 0 | 4 | 0/6 |
| 15. MasterCraft | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░` | 0 | 3 | 0/4 |
| 16. GearAdvisor | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░` | 0 | 3 | 0/4 |
| 17. MapUtilities | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░` | 0 | 3 | 0/4 |
| 18. AutoQuest | `▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓░░░░░` | 0 | 3 | 0/4 |
| 19. Gruppensuche | `█████▓▓▓▓▓▓▓▓▓▓░░░░░` | 2 | 4 | 2/6 |
| 20. Simulator (Linux) | `████████████████████` | 18 | 0 | 18/18 |
| **Gesamt** | `████████▓▓▓▓▓▓▓▓▓▓░░` | **79** | **97** | **79/198 (40 %)** – mit ungetestetem Code 176/198 (89 %) |

Module: **0/8 fertig** · Code vorhanden: Core, LevelUp, Bars, Setup (Layout-Export). Bars mit Original-Retail-Grafik ingame bestätigt (Buttons, Mikromenü, XP-Leiste)

## 0. Grundlagen

- [x] AGENTS.md / CLAUDE.md gelesen und Pfade korrigiert (`D:\Games\comfyUi`, Forever-Ordner)
- [x] `blizzard-ui/` bereitgestellt (Klon `Gethe/wow-ui-source`, Branch `forever`, Version 1.60.1.70862)
- [x] `.gitignore` mit `blizzard-ui/`
- [x] API-Check erstellt (`docs/api-check.md`)
- [x] Projekt als lokales Git-Repo initialisiert (`blizzard-ui/` ausgeschlossen)
- [x] Deploy in den AddOns-Ordner: `pwsh -File tools\deploy.ps1` (Junction wurde vom Client ignoriert → ersetzt)
- [x] Selbst-Review: `toolslint.ps1` (Tabs, Kopf, Globals, Locale-Keys, TOC) läuft vor jedem Deploy; Suite-Version einheitlich in allen TOCs
- [x] Addon taucht in der Addon-Liste auf (nach Spiel-Neustart)
- [x] Umbenannt in **ForeverButRetail**: `ForeverButRetail.toc`, SavedVariables `ForeverButRetailDB` / `ForeverButRetailCharDB`, Addon-Ordner `AddOns\ForeverButRetail`, alter Ordner `AddOns\ComfyUI` entfernt
- [~] **Architektur Basis + Erweiterungen**: Basis `ForeverButRetail` (Core, Retail-Look, Setup) + eigene Addons `ForeverButRetail_LevelUp`, `_Trainer`, `_Gather` in `Extensions/` (eingeklappt unter der Basis in der Addon-Liste, öffentliche API `ForeverButRetail`); `deploy.ps1` kopiert alle
- [~] Eigenes Addon-Icon in der Addon-Liste (`Media/Icon.tga`, TOC `IconTexture`; Logo/Banner in `docs/brand/`, `tools/make-brand.sh`), 2026-12-05

### Offene Ingame-Prüfungen (aus dem API-Check)

- [x] Encounter Journal: `EJ_GetNumTiers() = 0`, Scan von `EJ_GetInstanceInfo(1..1400)` leer, `GetDungeonEntrancesForMap` leer (Selbsttest 2026-11-07) → keine Client-Daten
- [x] `C_QuestLog.GetNextWaypoint` liefert `nil` (Selbsttest) → keine Retail-Wegpunkte
- [x] `C_CooldownViewer.IsCooldownViewerAvailable()` = `false` (Selbsttest)
- [x] Basis-TOC ohne Suffix reicht (Addon wird ohne `_Camelot.toc` erkannt)
- [~] Umbenennung ForeverComfort → **ForeverButRetail** (Ordner, API, SavedVariables, `/fbr`); Umzug alter Daten per `tools/migrate-rename.ps1`, 2026-11-10
- [~] GearAdvisor „Beste Ausrüstung“: Icon/Qualität auch für ungecachte Items (GetItemInfoInstant + ItemDB/Seed), Beute nach Dungeon gruppiert (Journal-Beutetabellen + eigene Kills, mit Stufenbereich), Mausrad-Scrollen; GearAdvisor-Pfeil + „+x%“ auch im Charakterfenster-Flyout (Alt+Slot, Hook `EquipmentFlyout_DisplayButton`, Vergleich gegen genau diesen Slot `CompareToSlot`, Blizzards ilvl-Pfeil dort ausgeblendet); Slot-Ausklapp-Pfeile immer sichtbar (Option `slotArrows`, sonst nur mit offenem Ausrüstungsmanager); Waypoint-Pfeil standardmäßig aus (doppelt zu RestedXP-/Blizzard-Pfeil, Nutzer 2026-11-29), wenn an: eigener HD-Pfeil `Media/Waypoint` 128px (ingame bestätigt 2026-11-30); zielt zuerst auf Blizzards nächsten Zwischenpunkt (`C_Navigation.GetNextWaypointForMap`: Zonenausgang/Eingang, mit Text) statt Luftlinie, Richtung in Yards; `/fbr waypoint check` – ob Forever die Punkte liefert, TODO(verify); Zielname unter der Entfernung (Quest-Titel, Kartenmarkierung mit Zone+Koordinaten, Vignette, Ort, Flugmeister, Leiche) + pulsierender Glow (`npe_arrowup` fehlt im Forever-Client, war unsichtbar), weiche Drehung, Distanz mit Kontur; BugSack 2026-11-29: LFG-Sprachsuche im Hook blockiert (nur eine Suche je Klick) → eigener Knopf „Suchen: DE + EN“ (Links suchen, Rechts Sprachen), Leiste zweizeilig; Waypoint `centerY` nil (2189×) und dieselbe Falle `a and f()` in Gather-/Journal-Kartenpins (Pins auf anderen Karten fehlten) + Selbsttest behoben; RareScan meldet auch bei geheimer GUID (Name als Schlüssel), Prüfbefehl `/fbr rares check`; Option „Nur passende Ausrüstung“ (Standard an, `IsSuitable`): keine unlernbaren Waffen (Classic-Fertigkeiten je Klasse, ungeprüft), keine leichtere Rüstung als die beste Art (Umhänge ausgenommen), keine Items mit überwiegend nutzlosen Werten (< ⅓ des Wertebudgets mit Gewicht ≥ 0.3) – gilt für Taschen-Pfeil, Tooltip, Quest-Belohnungen, „Bestes anlegen“ und Kandidatenliste; LFG-Filterleiste als Streifen unter dem nativen Fenster (vorher gequetscht über den Ergebnissen), 2026-11-28
- [~] Gruppensuche mehrsprachig (Standard Deutsch + Englisch): eigenes Fenster + native Leiste (Sprach-Knopf, Blizzard-Suche wird mit den Sprachen wiederholt), 2026-11-28
- [x] Lint prüft Lua-Syntax (`tools/lua-syntax.js`, node): fing den kaputten LFG-Locale-String und einen eigenen Tippfehler, 2026-11-28
- [~] **Gesamt-Review 2026-11-28** (BugGrabber + 3 Review-Agenten), behoben: LFG-Locales Syntaxfehler (Erweiterung lud nicht), LFG Suche/`/who` aus Timer blockiert → nur per Klick, Zone aus `areaName`, native Filterleiste nur noch ausgrauen (kein Eingriff in Blizzards Tabellen), Enter-Doppelsuche, Rollen-Sync; Questie-Tracker im Kampf nicht verschieben (TrackerAvoid); Chat Klassenfarbe/Zeitstempel über Blizzard-CVars (Spieler-Links waren kaputt), URL-Link-Handler; Waypoint-Pfeil erschien nie (OnUpdate auf verstecktem Frame) + Richtung gespiegelt + UI-Skalierung; RareScan Zeitangabe, Secret-Guards, Vignetten-Spam; GearAdvisor Zweihänder/Schild/Beidhändig, Questlog-Pfeile, ItemDB-Version statt DB-Vollzählung, Endlos-Refresh bei unauflösbaren Items, AH-Scan doppelt; Statistics Options-Knopf-Fehler + deutsche Beute-Muster; MapUtilities Koordinatenleiste verschwand dauerhaft; FlightTimer Verlassen-Knopf nur auf Taxi verschieben (Edit-Mode); Durability doppelte Reparatur-Meldung; Reputation nur bei Rufgewinn; AutoQuest Gossip/trivial; SkillPlan `C_SpellBook.IsSpellKnown` + Level-Up-Hinweis; XPView EP nach Level-Up

- [~] **Fehlerjagd vor der Testsession, Teil 1: Automatik** (2026-12-09, Review gegen `blizzard-ui`): AutoQuest nahm PvP-Quests ohne Blizzards Bestätigung (`QuestFlagsPVP`) an und rief bei Auto-Accept-Quests `AcceptQuest` statt `AcknowledgeAutoAcceptQuest`; Durability warnte nur nach dem Durchschnitt (eine kaputte Waffe blieb unbemerkt) → jetzt auch schlechtester Gegenstand; Nachkaufen ignorierte Händler-Bündel (`stackCount`); Chat-URLs öffneten mit einem fremden „url“-Handler zwei Kopierfelder. Geprüft ohne Fund: BulkBuy, Verkauf/Reparatur, Schnell-Plündern

- [~] **Fehlerjagd vor der Testsession, Teil 2: Karte & Navigation** (2026-12-09): Waypoint-Rückfallpfeil (Benutzer-Stecknadel) ignorierte das Seitenverhältnis der Karte (auf 3:2-Zonen um Dutzende Grad daneben), Pfeil folgte einer veralteten Navigationsposition (`C_Navigation.HasValidScreenPosition` fehlte), keine Entfernung beim Zwischenpunkt in Städten/Instanzen; MapUtilities: im Kampf abgeschaltet → Karte blieb bis `/reload` skaliert/verschoben (Zurücksetzen jetzt nach dem Kampf); MapMarkers: Marker anderer Karten blieben unsichtbar, wenn die Kartendaten beim Login noch fehlten (Fehlschlag wurde dauerhaft gemerkt), `/fbr way` lief auch bei abgeschaltetem Modul

- [~] **Fehlerjagd vor der Testsession, Teil 3: Gruppensuche** (2026-12-09): Rollenfilter (T/H/D) blendete jeden Schlachtzug aus (Bedarf fest für 5 Spieler) → Gruppen über 5 Mitglieder bleiben sichtbar; eine unbekannte Aktivitäts-ID ließ das Fenster dauerhaft auf „Suche…“ stehen (Fehler ging an `/fbr report` vorbei). Geprüft ohne Fund: Hardware-Event-Regeln (`Search`/`SendWho` nur aus Klick/Slash), Sortierung, Einladen, native Leiste nur `SetAlpha`. Offen (ingame prüfen): ob `/who` mit `SetWhoToUi(false)` in Forever `WHO_LIST_UPDATE` liefert

- [~] **Fehlerjagd vor der Testsession, Teil 4: Gegenstände & Tooltips** (2026-12-09): AltStock zählte Währungs-Anhänge in der Post als Gegenstand (Währungs-ID = fremde Item-ID → falsche „Post“-Zeile im Tooltip). Geprüft ohne Fund: ItemLevel, PriceTip, Tooltips (Post-Calls nur auf `GameTooltip`/`ItemRefTooltip`, keine doppelten Zeilen), AltStock-Zählung Taschen/Bank/Kriegsmeute ohne Überschneidung. Offen (ingame): ob `UnitIsPlayer` in Instanzen „geheime“ Werte liefert

- [~] **Fehlerjagd vor der Testsession, Teil 5: Erfassung** (2026-12-09): XPView verlor bei großen Quest-Belohnungen über die Stufengrenze fast die ganzen EP (Wrap nur bei `xp < lastXP` erkannt → jetzt auch per Stufenwechsel); Statistics `CHAT_MSG_MONEY` ohne Secret-Prüfung. Offen für den nächsten Lauf: InstanceLimit löscht bei jeder „wurde zurückgesetzt“-Meldung alle Läufe statt nur der genannten Instanz; FlightTimer/Statistics zählen einen fehlgeschlagenen `TakeTaxiNode` (zu wenig Gold) mit; RareScan setzt den Marker an die Spielerposition statt an die des Mobs; GearAdvisor + MasterCraft noch nicht geprüft

- [~] **Verify nach dem Sync (#16) wieder grün** (2026-12-07): Lint, Simulator und Paketprüfung waren rot. Behoben: GearAdvisor fand keine Ausrüstungsplätze (globales `GetInventorySlotInfo` fehlt in Forever → `C_PaperDollInfo`), Geldbeträge in Statistics/PriceTip/Durability ohne Münzen (`GetCoinTextureString` fehlt → `GetMoneyString`), MapMarkers-Knopf „Liste öffnen“ in den Optionen warf einen Fehler, GearAdvisor schrieb das Global `_` (Taint), XPView Höchststufe, Talent-Planer nutzte nach Änderungen einen veralteten Baum-Scan, 18 Optionen ohne Hilfetext, 14 Erweiterungen fehlten in `.pkgmeta` (nicht im Release-Zip)

## 1. Core

- [x] `ForeverButRetail.toc` (Interface 16001, SavedVariables `ForeverButRetailDB` / `ForeverButRetailCharDB`)
- [x] `Core/Init.lua` – `ns.name`, `ns.version`, `ns:Print`, `ns:SafeCall`
- [~] `Core/Events.lua` – zentraler Dispatcher: `ns:RegisterEvent(event, owner, handler)`, `UnregisterEvent`, `UnregisterAllEvents`
- [~] `Core/Combat.lua` – `ns:RunOutOfCombat(func, key)` mit Warteschlange bis `PLAYER_REGEN_ENABLED`
- [~] `Core/DB.lua` – `ns:MergeDefaults`, `ns:LoadDatabase`, `ns:GetModuleDB(name, defaults, charDefaults)`
- [x] `Core/Modules.lua` – `ns:RegisterModule`, `EnableModule`, `DisableModule`, `SetModuleEnabled` (Flag `db.enabled`)
- [x] Eigenes Optionsfenster im Retail-Stil – getestet („durch klicken war erst mal ok“), dann auf Nutzerwunsch durch Blizzards Einstellungen ersetzt (2026-11-08)
- [~] Optionen in Blizzards Einstellungen (Esc → Optionen → AddOns → ForeverButRetail): Hauptseite mit Allgemein + Modul-Schaltern, je Modul eine Unterseite, automatisch aus `module.options` (Proxy-Settings, Häkchen/Auswahl/Regler/Knöpfe, Hinweise im Überschrift-Tooltip); `/fbr` und Minimap-Button öffnen sie; eigenes Fenster entfernt
- [~] `Core/Slash.lua` – `/fbr` (auch `/foreverbutretail`, alt `/comfy`), `list`, `enable|disable <Modul>`, Modul-Befehle via `ns:RegisterSlashCommand`; `/fbr help` listet alle Befehle der geladenen Module mit Hilfetext (auch bei unbekanntem Befehl), Hauptseite der Einstellungen mit „Einrichtungs-Assistent“ und „Befehle anzeigen“ (2026-12-04)
- [~] `Core/TestSession.lua` – Ingame-Testsession `/fbr test` (Entwicklermodus): Checkliste A–E + D12–D27 als Fenster mit Ja/Nein/Notiz, „Nur offene“, automatische Hinweise (eigene Fehler, Retail-Knöpfe, blockierte Aktionen, Fremd-Addons, Situation erreicht), Chat-Erinnerung beim passenden Ereignis, Kurzantwort zum Kopieren (`/fbr test summary`); Auswertung `tools/read-testsession.sh`; Simulator-Szenario `18_testsession.lua` (2026-12-08)
- [~] `Core/Reset.lua` – Einstellungen zurücksetzen: Button je Modulseite und „Alle Einstellungen zurücksetzen“ auf der Hauptseite (zweiter Klick), `/fbr reset <Modul|all>` (zweimal eingeben); nur Schlüssel aus `module.options` + An/Aus, gesammelte Daten und Assistenten-Wahl (`noReset`) bleiben; Simulator-Szenario `14_reset.lua` (2026-12-04)
- [x] `Core/Probe.lua` – `/fbr probe` hat seinen Zweck erfüllt (Retail-Dateien im Client nachgewiesen) und ist entfernt (2026-11-08)
- [x] `Core/Startup.lua` – `ADDON_LOADED` → DB + `OnInitialize`; `PLAYER_LOGIN` → `OnEnable` + Optionen
- [x] `Locales/enUS.lua`, `Locales/deDE.lua` (fehlende Keys zeigen den Key selbst)
- [x] Fix: `module.enabled` wird vor `OnEnable` gesetzt
- [~] **Fehlerprotokoll + Fehlerbericht** (`Core/Diagnostics.lua`, `Core/Report.lua`): eigene Fehler anonymisiert über /reload hinweg (Modul aus dem Pfad, Wiederholungen gezählt, BugGrabber-Import), `/fbr report` Kopiertext, Chat-Hinweis einmal je Sitzung, Fehlerzahl in `/fbr list`; alle Hooks über `ns:Hook`/`ns:HookScript` (SafeCall), Timer/OnUpdate über `ns:After`/`ns:NewTicker`/`ns:SetScript`, Fehlerzahl im Modul-Tooltip + Abschalt-Knöpfe im Bericht + Fehlerbremse (Opt-in), Auslesen ohne Spiel `tools/read-report.sh` (auch in `read-testsession.sh`), Selbsttest `storedErrors`, Testsession A7, Szenario `19_report`, 2026-12-08
- [ ] Ingame-Test Core (siehe unten)

**Test Core:**
1. Chat zeigt „ForeverButRetail: v<Version> geladen …“ (Version = `## Version` der TOC, alle Addons der Suite gleich).
2. `/fbr` öffnet das ForeverButRetail-Fenster (Übersicht + Seite pro Modul).
3. `/fbr list` → LevelUp: an, Bars: an.
4. `/fbr disable bars` → Standard-Optik kommt zurück; `/fbr enable bars` → Retail-Stil wieder an.
5. `/reload` → `/dump ForeverButRetailDB.modules` zeigt Einträge für LevelUp und Bars.

**Hinweise für Module:**
- Modul-Dateien kommen in der TOC **nach** `Core\Startup.lua`.
- Ein Modul registriert Events mit sich selbst als Owner: `ns:RegisterEvent("EVENT", module, handler)`. Beim Deaktivieren entfernt Core die Events automatisch.
- Modulnamen im Optionsfenster: Locale-Keys `Module_<Name>` (lang), `ModuleShort_<Name>` (Navigation), `ModuleDesc_<Name>` (Seitenbeschreibung).
- Unter-Optionen: `options = { { type, key, label, tooltip, ... } }` (Schema siehe Kopf von `Core/Options.lua`: toggle/slider/select/button/header/description, `disabled`, `get`/`set`, `confirm`, `noReset`; jede Option braucht `tooltip`), Default aus `defaults[key]`, Änderung → `module:OnOptionChanged(key, value)`.
- Slash-Befehle: `ns:RegisterSlashCommand("name", handler, "Help_Key")` in `OnInitialize` (Hilfetext für `/fbr help`, Formen mit „ · “ trennen).

## 2. LevelUp

- [x] Plan abgestimmt (groß, RPG-Stil, Sound, oberes Drittel)
- [~] `PLAYER_LEVEL_UP` auswerten (Leben, Ressource, 5 Attribute inkl. Willenskraft, Talentpunkte)
- [x] Level-Up-Fenster (Banner, Einblenden, schließt nach 8 s oder per Klick) – Vorschau ingame: „nice“
- [x] Vorschau `/fbr levelup` ingame bestätigt
- [x] X-Button zum Schließen (nicht verschiebbar)
- [~] 0.4.0: „Neuer Talentpunkt – empfohlen: …“ (Talents) und „Beim Lehrer: X neue Fähigkeiten (Kaufen: n)“ (Trainer-Dump)
- [~] Retail-Level-Up-Grafik (`levelup-bar-gold` …): echte Retail-Version nach dem großen Retail-Dump
- [ ] Echter Level-Up im Spiel

**Test LevelUp:** `/fbr levelup` → Banner erscheint oben, Sound spielt, schließt nach 8 s, per Klick oder über das X.

## 3. Bars

- [x] Ziel: Retail-Look
- [x] Umsetzung freigegeben
- [x] Stein-Hintergrund und Greifen ausgeblendet (ingame bestätigt)
- [x] XP- und Rufleiste mit Retail-Rahmen aus drei Teilen (Enden unverzerrt, Mitte gestreckt), 2026-11-10 ingame bestätigt
- [x] Retail-Greifen/Wyvern (nach Fraktion) als eigene Texturen an der Hauptleiste, Option „Greifen an der Hauptleiste“
- [ ] Ingame-Test Retail-Greifen (Position/Größe)
- [x] Flacher, eckiger Stil getestet → Feedback: lieber wie Retail
- [~] **Eigene Retail-Texturen** (`Media/Buttons`, erzeugt mit `tools/make-textures.ps1`): Metallrahmen mit Lichtkante, dunkles Fach, Hover-Glühen, goldener Aktiv-Rahmen, Gedrückt-Zustand
- [~] Button-Skin auf allen 10 Leisten inkl. `MultiBar5-7`, Begleiter- und Haltungsleiste; eckiger Flach-Stil als Option
- [~] Tastenkürzel und Stapelzahl mit Kontur
- [~] Taschen-Buttons im selben Stil
- [~] Mikromenü und Taschenleiste ohne Stein-Platte
- [~] Schlanke XP- und Rufleiste (klassischer Rahmen aus, dünne dunkle Kante)
- [~] XP-Leiste farbig wie Retail (violett, blau bei Erholung) mit eigener Füllung `Media/Bars` (Retail-Füllung liegt auf einem Sammelblatt, das eine StatusBar nicht zuschneiden kann)
- [~] XP-Text mit Prozent wie gewünscht: „EP: 11.737 / 34.000 (34 %)“ (Hook auf `UpdateCurrentText` der XP-Leiste, Option „XP-Text mit Prozent“), 2026-11-10
- [x] `/fbr probe`: **Retail-Dateien sind im Forever-Client vorhanden** (`UIActionBar(2x)`, `UIExperienceBar(2x)`, `UIMicroMenu(2x)`, `UIUnitFrame(2x)`); Forever biegt nur die Atlas-Namen auf eigene Dateien um
- [x] Hilfs-Addon `ForeverButRetailAtlasDump` für den Retail-Client (in `_retail_\Interface\AddOns` installiert), liest 289 HUD-Atlanten per `C_Texture.GetAtlasInfo`
- [x] `tools/build-retail-atlas.ps1` (263 Atlanten aus Retail 12.1.5) → `Data/RetailAtlas.lua`; `Core/RetailArt.lua` (`ns:SetRetailAtlas`)
- [x] Retail-Daten erzeugt (Retail eingeloggt, /reload)
- [~] Echte Retail-Grafik eingebaut: Buttons, Zustände, Leistenrahmen, Mikromenü, Taschen, XP-Leiste (eigene Texturen bleiben Fallback). Option „Original-Retail-Grafik verwenden“ (Standard an)
- [x] Hauptleiste: leere Plätze ohne Forevers Flügel-Emblem (Screenshot 2026-11-07: dunkles Retail-Fach)
- [ ] Ingame-Test
- [ ] Optional: Bearbeitungsmodus-Layout „Modern“ als Basis

**Test Bars:** Spiel neu starten (Umbenennung + neue Dateien). Prüfen: Metallrahmen auf allen Leisten, Hover-Glühen, goldener Rahmen bei aktiven Fähigkeiten, dunkler beim Drücken, leere Plätze als dunkles Fach, Taschen, Mikromenü ohne Platte, schlanke XP-Leiste. Im Kampf: keine Fehler. Danach Screenshot.

## 3b. Frames (Retail-Grafik außerhalb der Leisten)

- [~] Einheitenfenster: Spieler, Ziel (inkl. Ziel-des-Ziels, Zauberleiste), Fokus, Begleiter, Gruppe – Rahmen/Hintergründe/Symbole auf Retail; Balken-Füllungen bewusst unverändert (StatusBar rechnet Koordinaten selbst)
- [~] Spieler-Zauberleiste
- [~] Lebensleisten (Spieler, Ziel, Fokus, Gruppe) in flachem Retail-Grün statt Forevers gelbstichiger Füllung (Nutzer: „healthbar color ist komisch“); Fix: Füllung eine Unterebene über Blizzards rotem Verlust-Balken (Leiste wurde nach Schaden ganz dunkelrot)
- [~] Ressourcenleisten (Mana, Wut, Energie, Fokus) ebenfalls mit flachen Retail-Füllungen
- [~] Minimap-Rahmen und -Knöpfe (Ring per Retail-Atlas, Ring auf Retail-Größe 215×226)
- [~] Minimap Retail-Kopfleiste (Nine-Slice `ui-hud-minimap-button`, sonst dunkle Leiste) und Retail-Symbole für Verfolgung, Kalender (mit Tagesdatum), Post, Addon-Knopf statt der Forever-Atlanten (`Modules/Frames/Minimap.lua`)
- [~] Option „Knöpfe wie Retail anordnen“: Kopfleiste über dem Ring, Kalender rechts, Post unter der Verfolgung, Addon-Knopf unter dem Kalender; neu angewendet nach Bearbeitungsmodus (`SetHeaderUnderneath`, `MiniMapIndicatorFrame_UpdatePosition`); bei „Kopfzeile unten“ aus
- [~] Taschen in Retail-Grafik (Gruppe „Taschen“): kombinierter Rucksack + `ContainerFrame1..N`, beim Öffnen/Größenwechsel neu; Retail-Eck-Versätze und Eck-Zuschnitt für Retail-Rahmenteile (`Modules/Frames/Bags.lua`)
- [~] Fenster in Retail-Grafik (Gruppe „Fenster“, 2026-11-10): Charakter, Freunde, Händler, Quest, Gespräch, Post, Bank, Lehrer, Berufe, Sammlungen, Auktionshaus u.a. bei jedem Öffnen; Metallrahmen-Korrektur aus Taschen nach `NineSlice.lua` ausgelagert (`Modules/Frames/Windows.lua`)
- [~] Selbsttest: `artMinimapDetail` (Tausch, Kopfleiste, Positionen), `artBags`, `artBag1`
- [~] Retail-Atlas-Dump um Laufzeit-Namen erweitert (`ExtraNames.lua`) – Dump erledigt (3515 Atlanten), Ingame-Test von Taschen-Rahmen, Minimap-Kopfleiste, Kalender offen
- [ ] Ingame-Test (Selbsttest zeigt `artPlayerFrame` usw. als „retail/gesamt“ plus nicht abgedeckte Atlanten)

## 4. Setup

- [x] Umfang entschieden: Retail-Layout, Retail-Komfort-CVars, Fonts, Begrüßung – alles **automatisch**, nichts manuell
- [x] Retail-Positionen ingame bestätigt („sieht clean aus“, Layout per Import getestet)
- [~] Retail-Layout **automatisch** per `C_EditMode.SaveLayouts/SetActiveLayout` (einmal je Charakter und `LAYOUT_VERSION`, eigene Änderungen bleiben erhalten); `/fbr layout` erzwingt, `/fbr layout string` zeigt den Import-String
- [~] Retail-Komfort-CVars automatisch (einmal je Account, alte Werte gesichert, Option aus → Wiederherstellung)
- [x] Fonts: entfällt (Retail nutzt dieselben Client-Fonts); nur beim Quest-Modul prüfen, ob dort nötig
- [~] Einrichtungs-Assistent beim ersten Start (ersetzt die Chat-Begrüßung): Retail-Layout und Komfort-CVars nur nach Zustimmung, `/fbr setup`, „Vorheriges Layout wiederherstellen“; Entwicklermodus (Selbsttest/Dumps nur damit)
- [~] Rücksicht auf andere UI-Addons (`Core/Compat.lua`): ElvUI, Bartender, Dominos, Masque, SUF, PitBull, Bagnon, AdiBags, SexyMap, TipTac … – übernommene Bereiche bleiben unangetastet, Hinweis im Chat, Option „Rücksicht auf andere UI-Addons“
- [~] Fremde Quest-Tracker (Questie) weichen den rechten Aktionsleisten aus (Option „Quest-Tracker neben die Leisten schieben“, `Modules/Setup/TrackerAvoid.lua`, Hook auf `SetPoint`/Größe, nie beim Ziehen)
- [ ] Ingame-Test

**Test Setup:** `/reload`. Im Chat: „Retail-Layout angewendet …“ und „Komfort-Einstellungen gesetzt: …“. Bearbeitungsmodus zeigt „ForeverButRetail Retail“ als aktives Layout. Nach weiterem `/reload` keine erneute Meldung.

## 5. Trainer

- [x] Entschieden: eigenes Modul, Hinweise beim Lehrer und im Level-Up-Banner, zuerst Paladin
- [~] `Data/Trainer/Paladin.lua`: 49 Fähigkeiten, Bewertung je Spezialisierung (Heilig/Schutz/Vergeltung), Abgleich über den Namen des Rang-1-Zaubers
- [~] Spezialisierung über `C_SpecializationInfo.GetSpecialization`
- [~] Lehrer-Fenster: Markierung „Kaufen/Opt./Nein“ am Symbol, Zusammenfassung mit Kosten, Tooltip-Zeile; Dump der Lehrer-Liste in `trainerDump`
- [~] Bewertungen für alle 9 Klassen (Krieger, Jäger, Schurke, Priester, Schamane, Magier, Hexenmeister, Druide + Paladin); IDs aus Classic-Wissen, nicht aufgelöste zeigt `/fbr trainer`
- [~] Lehrer-Dump wächst über alle Besuche (`TRAINER_SHOW` + `TRAINER_UPDATE`, vorher leer); `/fbr trainer` listet gesehene, unbewertete Fähigkeiten mit Zauber-ID
- [~] Paladin: Weihe als Grundfähigkeit ab 20 bewertet (Forever, kein Talent); Siegel des Furors folgt aus dem Dump
- [x] Markierung im Level-Up-Banner (über LevelUp 0.4.0)
- [ ] Ingame-Test: `/fbr trainer`, Paladinlehrer öffnen

Offen: Reihenfolge der Spezialisierungen in Forever (1/2/3 = Heilig/Schutz/Vergeltung?) und Bewertungen sind Classic-Wissen – ingame prüfen.

## 5b. Talents (Erweiterung `ForeverButRetail_Talents`)

Hintergrund: Forever hat pro Klasse **eine** Spezialisierung; Heilig/Schutz/Vergeltung sind Talent-Gruppen eines `C_Traits`-Baums, Retail-Loadouts sind ausgeblendet.

- [~] Preset-Leiste im Talentfenster (3 Bäume, Namen aus dem Spiel), Auswahl pro Charakter
- [~] Anfänger-Pfade Paladin (je 51 Punkte, Classic-Talent-IDs, Abgleich über Namen); nächstes Talent gold mit Schrittnummer, weitere grün, Tooltip „Pfad-Schritt X/51“
- [~] „Nach Pfad verteilen“: merkt Punkte nur vor (`C_Traits.PurchaseRank`), Bestätigen mit Blizzards „Übernehmen“; nicht im Kampf
- [~] `ns:GetTalentSpec()` für Trainer; Baum-Dump in `treeDump` zur Datenprüfung
- [~] Eigener Talentplan (Nutzerwunsch 2026-11-08): Planungsmodus „Planen“ mit eigenen Klickflächen (Links planen, Rechts entfernen, „Leeren“), Reihen- und Pfeil-Regeln, als vierter Pfad mit Hervorhebung, „Nach Pfad verteilen“, Level-Up-Hinweis und Chat-Erinnerung bei freiem Punkt
- [ ] Ingame-Test: `/fbr talents`, Talentfenster (N), Pfad wählen, verteilen; „nicht gefundene Talente“ muss leer sein

## 6. Gather

- [x] Umfang entschieden: Fundorte automatisch speichern, Punkte auf Weltkarte und Minimap
- [x] Fundorte erkennen und speichern (`UNIT_SPELLCAST_SENT/SUCCEEDED`, Zusammenführen im 12-Meter-Radius, nur mit Kartenposition)
- [~] Punkte auf der Weltkarte (eigener Map-Data-Provider)
- [~] Punkte aus Unterkarten (Höhlen) auch auf der Zonenkarte, umgerechnet über Weltkoordinaten
- [x] Punkte auf der Minimap (Reichweite über `C_Minimap.GetViewRadius`, Drehung berücksichtigt)
- [~] Minimap-Markierung wählbar (Option „Markierung auf der Minimap“): farbiger Ring (Standard, grün = Kraut, bronze = Erz, Blizzard-Symbol sitzt darin), eingefärbtes oder normales Symbol; Ring aus `Media/Pins/Ring.tga`
- [~] Option „Nur für eigene Berufe“ (Standard an): Fundorte sind account-weit, jeder Charakter sieht nur die seiner Sammelberufe (`GetProfessions`, Skill-Line 182/186), aktualisiert bei `SKILL_LINES_CHANGED`
- [x] Erze/Kräuter je Zone (2026-11-09, ingame bestätigt per Screenshot): Kasten auf der Weltkarte mit nötigem Skill und Retail-Farbe für den eigenen Skill, Haken = selbst gesammelt; Kontinentkarte zeigt passende Zonen (`Data/Resources.lua`, Classic-Stand ungeprüft)
- [~] Zonen-Info (2026-11-10, Nutzer-Wunsch): nur noch Skill-Bereich je eigenem Beruf ("Erze: 175–275", Angeln dazu, Skill-Linie 356 TODO verify) als umrandeter Text unter Blizzards Zonennamen; Kontinentkarte: beim Überfahren einer Zone
- [ ] Ingame-Test: Kraut/Erz sammeln, `/fbr gather`, Karte und Minimap prüfen, `/fbr gather clear`

Offen: Sammel-Zauber-IDs und `UnitName("softinteract")` sind nicht in blizzard-ui belegt (Namens-Abgleich als Rückfall). Pins nur auf der Karte, auf der gesammelt wurde.

## 7. Quests (Erweiterung `ForeverButRetail_Quests`)

- [x] Fokus entschieden: Questreihen-Timeline mit Lore; „What's Next“ später verworfen (nicht gebraucht); Code samt Zonen-Daten entfernt (2026-11-08)
- [x] Ingame-API-Prüfung: keine Quest-Wegpunkte; `C_QuestLine` unklar → `/fbr quests debug`
- [x] Plan abgestimmt (über Agent umgesetzt)
- [~] Fenster `/fbr quests`: Questliste (Abgeben/Passend/Schwer/Grau) + Questreihen-Timeline (C_QuestLine oder selbst gelernt: Abgabe → Annahme beim selben NPC), Kurz-Lore aus dem Questtext
- [ ] Ingame-Test

## 8. Journal (Erweiterung `ForeverButRetail_Journal`)

- [x] Als wichtig bestätigt
- [x] Ingame-Prüfung: Encounter Journal leer (`EJ_GetNumTiers() = 0`)
- [x] Plan: eigenes Fenster, eigene Dungeon-Daten, Beute selbst lernen
- [~] 25 Classic-Dungeons (Stufen, Bosse, DE/EN), Beute wird beim Plündern von Bossen gelernt, Fenster `/fbr journal` + Minimap-Knopf, Hinweis beim Betreten
- [~] Erfassung unbekannter Instanzen + Bosskämpfe (`ENCOUNTER_END`) in `discovered` → Grundlage für die neuen Forever-Dungeons (Hall of Thanes, Ruinen von Lordaeron, Excavation Site: Wetlands); lesen mit `tools\read-selftest.ps1 -Key discovered`
- [~] Fenster im Retail-Abenteuerführer-Look (Blizzard-Dateien `Interface\EncounterJournal\*` per Pfad, Rückfall auf Farben): Instanz-Raster mit Kacheln (Stufe, „x/y Bosse“), Reiter Dungeons/Schlachtzüge, Instanzseite mit Bossknöpfen + Haken, Seiten-Reiter Übersicht (Siege, erster/letzter Sieg) / Beute (Qualitätsfarbe, Platz/Typ, gesehen, Besitz, Filter „nur fehlende“), Startseite/Brotkrumen, ESC schließt, Position gespeichert
- [~] Neu entdeckte Instanzen erscheinen im Raster („Neu entdeckt“), Bosse aus `ENCOUNTER_END` (inkl. `encounterUnitStatus`-NPC-IDs → `bossNpcs`), Beute/Siege unter `i<instanceID>`/`e<encounterID>`
- [~] Dungeon-Eingänge auf der Weltkarte: `GetDungeonEntrancesForMap` ist in Forever leer → Position vor dem Ladebildschirm wird beim Betreten gespeichert (nicht bei Dungeonbrowser/Beschwörung), Pins auf Zonen- und Elternkarten (Weltkoordinaten), Linksklick öffnet den Eintrag, `/fbr journal entrances`; Flügel einer Instanz teilen sich einen Eingang
- [~] Beute + Tipps je Boss für alle 28 Classic-Dungeons; IDs per `lootCheck` gegen den Client geprüft (bis Stufe 45: 238/238 aufgelöste Namen richtig; `MISSING` = ID gibt es in Forever nicht), Endgame-Dungeons (8, 77 Bosse) noch ungeprüft
- [~] Boss-Tooltip: Maus über einen Dungeon-Boss zeigt Dungeon, eigene Siege und „x von y Gegenständen gesehen“ (`JournalTooltip.lua`, `TooltipDataProcessor`, nur über NPC-ID; Option)
- [x] Dungeon-Karten: gebaut (Retail-Kacheln, eigene Karten, Boss-Symbole) und auf Nutzerwunsch komplett entfernt (2026-11-08)
- [~] Reiter „Quests“ (2026-11-09): Zugang (Schlüssel/Einstimmung) + Dungeon-Quests je Fraktion, Vorquest-Ketten eingerückt, Status erledigt/im Log/offen, Titel vom Client (`Data/Quests.lua`, ungeprüft)
- [x] Quest-IDs gegen `questCheck` geprüft (2026-11-09): ~155 richtig, 40 auf dem Server unbekannt → entfernt, 1 Titel korrigiert; unbekannte IDs werden zur Laufzeit ausgeblendet
- [ ] Ingame-Test (Instanz- und NPC-IDs aus dem Gedächtnis, Rückfall über Namen)

## 9. Tooltips (Erweiterung `ForeverButRetail_Tooltips`)

- [x] Auf Nutzerwunsch (2026-11-08): Retail-Tooltip-Komfort
- [~] Spieler in Klassenfarbe (Name + Lebensleiste), Zeile „Ziel: …“, Gegenstandsstufe auf Ausrüstung (falls der Tooltip sie nicht zeigt); über `TooltipDataProcessor`, geheime Werte übersprungen
- [ ] Ingame-Test: Maus über Spieler (Klassenfarbe, Ziel), über eine Waffe (Stufe)

## 10. ItemLevel (Erweiterung `ForeverButRetail_ItemLevel`)

- [x] Auf Nutzerwunsch (2026-11-08): Gegenstandsstufe wie Retail
- [x] Zahl in Qualitätsfarbe oben links auf Ausrüstung im Charakterfenster, in Taschen und Bank (ein Hook auf `SetItemButtonQuality`, Optionen je Ort) – Charakterfenster ingame gesehen 2026-11-10
- [~] Durchschnittliche Gegenstandsstufe oben im Charakterfenster unter „Stufe X, Klasse“ (Retail-Banner, Tooltip mit Taschen-Bestwert, Option); 2026-12-05 behoben: nach Aus/An der Erweiterung folgte der Wert keinem Ausrüstungswechsel mehr (Events wurden nur einmal registriert)
- [ ] Ingame-Test: Charakterfenster (C), Taschen (B), Bank

## 11. FlightTimer (Erweiterung `ForeverButRetail_FlightTimer`)

- [x] Auf Nutzerwunsch (2026-11-08): Flug-Timer
- [~] Flugzeiten lernen (Hook `TakeTaxiNode`, `UnitOnTaxi` zwischen `PLAYER_CONTROL_LOST/GAINED`, account-weit), Countdown-Leiste oben, übersteht `/reload` im Flug, Flugzeit im Flugmeister-Tooltip – seit 2026-12-05 auch auf der Retail-Flugkarte (`Blizzard_FlightMap`, Hook auf `FlightMap_FlightPointPinMixin.OnMouseEnter` beim Laden), Simulator prüft beide Kartentypen
- [~] Unbekannte Strecken zählen auch runter (2026-11-11): Schätzung aus Streckenlänge auf der Flugkarte (`GetNumRoutes`/`TaxiGetNodeSlot`/`TaxiNodePosition`) × gelerntes Tempo je Flugkarte, sonst Rückweg; Anzeige mit „~“, auch im Tooltip
- [ ] Ingame-Test: Strecke zweimal fliegen (1. Mal misst, 2. Mal Countdown), Tooltip beim Flugmeister

## 12. Merchant (Erweiterung `ForeverButRetail_Merchant`)

- [x] Auf Nutzerwunsch (2026-11-09): Auto-Reparatur, Grauzeug verkaufen, schnelles Plündern – alles in den Optionen einzeln abschaltbar
- [~] Reparatur (Gildenbank zuerst, Rückfall eigenes Gold), Verkauf in Paketen (10 je 0,25 s), Chat-Meldung, Schnell-Plündern bei `LOOT_READY` (gesperrte Plätze bleiben liegen)
- [~] Plünder-Symbol über Leichen/Objekten (Blizzards Interaktions-Symbole, CVars gesichert) – echtes Glitzern kann ein Addon nicht zeichnen
- [ ] Ingame-Test: Händler öffnen (Grauzeug + beschädigte Ausrüstung), Gegner mit Auto-Plündern looten

## 13. Reputation (Erweiterung `ForeverButRetail_Reputation`)

- [x] Auf Nutzerwunsch (2026-11-09): Rufleiste wie in Retail
- [~] Leiste folgt der Fraktion mit Rufgewinn (`FACTION_STANDING_CHANGED` → `SetWatchedFactionByID`), ehrfürchtige überspringen, Chat-Meldung optional
- [ ] Ingame-Test: Quest mit Ruf abgeben / Ruf-Gegner töten → Leiste wechselt

## 14. Statistics (Erweiterung `ForeverButRetail_Statistics`)

- [~] Auf Nutzerwunsch (2026-11-11): Statistik-Fenster wie im Retail-Erfolgsfenster, nur als Erweiterung
- [~] Selbst mitzählen ab Installation (Camelot lädt kein `Blizzard_AchievementUI`, keine `GetStatistic`-Daten; Selbsttest `statistics` prüft das) – pro Charakter und account-weit, beide Spalten
- [~] Werte: Gold aus Quests/geplündert/bei Händlern ausgegeben/teuerster Kauf; Quests, besuchte Zonen, Flüge, Tode; getötete Gegner, Stufenaufstiege, größter Treffer, ehrenhafte Siege (live aus `GetPVPLifetimeStats`); geplünderte Gegenstände
- [~] Fenster (`BasicFrameTemplateWithInset`), `/fbr stats`, Kampflog-Zählung abschaltbar (CPU)
- [ ] Ingame-Test: Quest abgeben (Gold+1 Quest), Gegner töten, sterben, Händler kaufen → Werte steigen; `/fbr stats` zeigt beide Spalten
- [ ] Offen: feinere Sammel-Zähler (Erze/Kräuter/Fische getrennt), Strecke, Schadenssummen – bewusst weggelassen (Aufwand/CPU), später möglich

## 16. GearAdvisor (Erweiterung `ForeverButRetail_GearAdvisor`)

Hintergrund: Nutzerwunsch 2026-11-22, Idee des proprietären „Forever Leveling BiS" (All Rights Reserved) – **clean-room** neu gebaut, eigener Code, eigene Stat-Gewichte, keine kopierten Daten/Medien. Umfang „Upgrade-Advisor (Kern)".

- [x] Umfang + Vorgehen entschieden (clean-room, kein BiS-Listen-Datensatz); API geprüft (`C_Item.GetItemStats/GetItemInfoInstant/EquipItemByName`, `GetInventorySlotInfo`, `TooltipDataProcessor`)
- [~] Scoring: Items nach Stat-Gewichten je Klasse bewerten (`Data/Weights.lua`, eigene Werte), kleiner ilvl-Anteil; Vergleich mit dem schwächsten angelegten Item der Slot-Gruppe
- [~] Grüner Pfeil auf besseren Taschen-Items (Hook `SetItemButtonQuality`, Retail-Atlas `bags-greenarrow` + Fallback), Option „Pfeil auf besseren Taschen-Items", Schwelle „Upgrades erst ab %"
- [~] Upgrade-Zeile im Item-Tooltip (`TooltipDataProcessor`, auch Händler/Quest-Belohnung); angelegte Items ausgenommen (kein Fehl-„Upgrade" auf eigenem Ring)
- [~] „Bestes aus Taschen anlegen" (`/fbr gear` + Options-Knopf, `C_Item.EquipItemByName`, nur außerhalb des Kampfes, best effort)
- [~] Fenster `/fbr gear` (+ Minimap-Button): **Per-Slot-Ansicht** (alle 17 Slots mit angelegtem Teil in Qualitätsfarbe + Score + grünem Upgrade-Pfeil bei besserem Taschen-Item), Gear-Score oben; Klick auf Slot → **BiS-Detail** aus `Data/BiS.lua` (Quelle Quest/Dungeon/Hergestellt/BoE/Händler, farbcodiert); „Bestes anlegen"/„Aktualisieren" (umgebaut 2026-11-23, vorher Upgrade-Liste)
- [~] **Eigene BiS-Datenbank** `Data/BiS.lua` angefangen (Schema + `GetBiSForSlot`, Seed winzig/„ungeprüft", **nicht** aus ForeverLevelingBiS kopiert); wächst über Zeit aus öffentlichen Quellen, IDs später gegen Client prüfen
- [ ] Ingame-Test: Taschen-Pfeil, Tooltip-Zeile, Fenster (`/fbr gear`/Minimap), „Bestes anlegen"; Stat-Keys von `GetItemStats` in Forever bestätigen (Agent konnte die Literale nicht in blizzard-ui belegen → ITEM_MOD_*_SHORT angenommen, unbekannte Keys zählen 0)

## 17. MapUtilities (Erweiterung `ForeverButRetail_MapUtilities`)

Hintergrund: Nutzerwunsch 2026-11-22. Füllt die allgemeinen Karten-Komfort-Lücken, die Gather (Pins/Berufsskill) und Journal (Eingänge) nicht abdecken.

- [x] Umfang entschieden: Weltkarten-Koordinaten, anpassbare Karte, Zonen-Stufen (keine Minimap-Koords); API geprüft (`C_Map.GetMapLevels/GetMapRectOnMap/GetMapChildrenInfo`, `WorldMapFrame`/`MapCanvasDataProviderMixin`)
- [~] Koordinaten-Leiste unten auf der Weltkarte (Spieler + Maus), `C_Map.GetPlayerMapPosition` + `ScrollContainer:GetNormalizedCursorPosition`
- [~] Zonen-Stufen je Zone auf Kontinentkarten über einen `MapCanvasDataProvider` (`GetMapLevels`, Label an Zonen-Rect-Mitte via `GetMapRectOnMap`, Farbe nach `GetQuestDifficultyColor`) – **keine Handdaten**
- [~] Anpassbare Karte: Größe (`SetScale`), Deckkraft (`SetAlpha`), verschiebbar (Ziehen an der Titelleiste, Position gemerkt, Neu-Anwenden bei `WorldMapOnShow`); Compat-Key `worldmap` (Mapster/Leatrix/Carbonite → Finger weg)
- [ ] Ingame-Test: Weltkarte öffnen → Koordinaten unten; Kontinentkarte → Stufenbereiche auf den Zonen (prüfen, ob `GetMapLevels` in Forever Werte liefert, sonst Handdaten nötig); Größe/Deckkraft/Verschieben in den Optionen

## 18. AutoQuest (Erweiterung `ForeverButRetail_AutoQuest`)

Hintergrund: Nutzerwunsch 2026-11-22, „Auto vorsichtig" (nur Annehmen standardmäßig an). Größter Leveling-Komfort-Hebel.

- [x] API geprüft: moderne `C_GossipInfo` (lädt für camelot) + Quest-Globals (`AcceptQuest`/`CompleteQuest`/`GetNumQuestChoices`/`GetQuestReward`), Events `GOSSIP_SHOW`/`QUEST_DETAIL`/`PROGRESS`/`COMPLETE`/`GREETING`
- [~] Annehmen (Gossip + Einzel-Questgeber), Abgeben (nur fertige; Belohnungswahl bleibt beim Spieler), einzelne Gossip-Option nur bei „eine Zeile, keine Quests" (`selectOptionWhenOnlyOption`)
- [~] Mehrfach-Questgeber (QUEST_GREETING) über Index-Globals, defensiv geguarded; triviale Quests optional überspringen
- [~] Umschalt hält alles an (`pauseModifier`), jede Funktion einzeln abschaltbar; reagiert nur auf Events (nichts rückabzuwickeln bei Disable)
- [ ] Ingame-Test: Questgeber (annehmen), fertige Quest abgeben (Option an), Flugmeister (Gossip-Option, Option an), Umschalt halten → nichts passiert, Quest mit Belohnungswahl → bleibt offen

## 15. MasterCraft (Erweiterung `ForeverButRetail_MasterCraft`)

- [x] Umfang entschieden (Nutzer 2026-11-22): Reagenzien-Anzeige, Craft-Warteschlange, Rezept-Suche/Filter; kein Auto-Einkauf
- [x] API geprüft: Forever lädt die moderne Berufe-UI für camelot (`ProfessionsFrame`, volle `C_TradeSkillUI`); altes `TradeSkillFrame` fehlt
- [~] Panel am Berufe-Fenster (`/fbr craft` oder Knopf oben rechts): eigenes Frame, keine Blizzard-Funktion überschrieben, nur `C_TradeSkillUI` lesen + `CraftRecipe`
- [~] Rezeptliste mit Suchfeld (Name) und „Nur herstellbar" (FauxScrollFrame); Reagenzien hast/brauchst (Tasche+Bank, `C_Item.GetItemCount`, Option „Bank mitzählen"), „Jetzt herstellbar: N" (`GetCraftableCount`)
- [~] Warteschlange (im Speicher, pro Sitzung): Rezept×Anzahl, fehlende Mats summiert, „Alle herstellen" startet, Fortschritt über `TRADE_SKILL_ITEM_CRAFTED_RESULT`, Weiterschalten/Pause über `UPDATE_TRADESKILL_CAST_STOPPED`; „Nächstes herstellen" als manueller Klick-Durchlauf (Hardware-Event), nie im Kampf
- [~] UX-Politur (2026-11-23): **Fortschrittsbalken** in der Warteschlange (X/Y der laufenden Charge), eigener **Minimap-Button** (`SetMinimapButtonShown`, Option), Reagenzien-Icons
- [ ] Ingame-Test: Beruf öffnen, `/fbr craft`; Reagenzien stimmen? Suche/Filter? Warteschlange herstellt? (offen: ob `CraftRecipe` ohne frischen Klick auto-weiterläuft – `TODO(verify)`)

## 19. Gruppensuche (Reskin im `Frames`-Modul + Browser-Erweiterung `ForeverButRetail_LFG`)

Hintergrund: Nutzerwunsch 2026-11-27 – die **vorhandene** Gruppensuche in Forever „wie Retail" erweitern (kein zweites Tool). Nach drei Fehlversuchen (Chat-Schwarzes-Brett) geklärt: Forever **hat** die Gruppensuche – `Blizzard_GroupFinder_VanillaStyle` lädt für camelot (der moderne `Blizzard_GroupFinder` ist ausgeschlossen). Es ist ein vollwertiger Premade-Finder auf `C_LFGList` (das „Auge"/`LFGParentFrame`, Reiter Eintrag/Durchsuchen/Wer-Liste, Kategorie-/Aktivität-Filter, Rollen, Member-Tooltips, Einladen/Flüstern, Rechtsklick-Menü). Browse/Anmelden/Rollen gibt es also schon von Blizzard; die Lücke zu Retail ist v.a. die **Optik**. Das falsch gebaute Chat-Tool `ForeverButRetail_LFG` wurde entfernt.

- [x] Analyse: welche Gruppensuche lädt (VanillaStyle für camelot), Frames (`LFGParentFrame`/`LFGBrowseFrame`), `C_LFGList`-API, sichere Hook-Punkte (`hooksecurefunc("LFGBrowseSearchEntry_Update")`), Protected-Fallen
- [~] **Retail-Optik**: `LFGParentFrame` in die Fenster-Styling-Liste (`Modules/Frames/Windows.lua`, Metallrahmen via `NineSlice`, LoadOnDemand über `ADDON_LOADED`); rein additiv, nichts überschrieben
- [x] Selbsttest-Schlüssel `groupFinder` (lädt das Addon on-demand, meldet `LFGParentFrame`/`LFGBrowseFrame`/`C_LFGList`/Kategorien/Retail-Texturen) – damit sich prüfen lässt, ob es in Forever wirklich lädt (TOC erlaubt ≠ funktioniert, wie EncounterJournal)
- [x] Ingame bestätigt: `groupFinder`-Selbsttest = `parent/browse=true, C_LFGList=true, numCats=4, enabled=true, retailArt=79/363` → die Gruppensuche lädt in Forever und der Reskin greift
- [~] **Eigener Gruppen-Browser** (Erweiterung `ForeverButRetail_LFG`, Nutzer-Referenz: Addon „LFG Forever" von Digitl-Alchemyst – **clean-room**, kein fremder Code): eigenständiges Fenster über die Live-Listen (`C_LFGList.Search`/`GetFilteredSearchResults`/`GetSearchResult*`), lädt `Blizzard_GroupFinder_VanillaStyle` für `LFGUtil_GetFilteredActivities`; Kategorie-Buttons, Rollen-Filter (T/H/D), „Mein Level", Textsuche, Alle/Gruppen/Spieler, Sortierung (Gruppen/Level/Name), Mausrad-Scroll; Zeile = flüstern, Knopf = Einladen/Beitreten, Rechtsklick-Menü; `/fbr lfg`, `/fbr groupfinder`, Minimap
- [ ] Ingame-Test: `/fbr lfg` → Fenster; Kategorie „Dungeons" → Liste füllt sich (sofern jemand gelistet ist); Rollen/Level/Text filtern; Einladen (Solo) / Beitreten (Gruppe) / Flüstern; Rechtsklick-Menü. Offen: ob `C_LFGList.Search` in Forever echte Ergebnisse liefert (nur wenn Spieler sich auch eintragen) und ob die Such-Abkühlung die 15-s-Auto-Aktualisierung stört.

## Backlog – Komfort-Ideen (Nutzer-OK 2026-12-01, der Reihe nach abarbeiten)

Reihenfolge = Aufwand/Nutzen; nebenbei Testschuld über Selbsttest/BugSack abbauen.

- [~] **Abklingzeit-Zahlen** auf Aktionsleisten wie Retail: Komfort-CVar `countdownForCooldowns` (Setup, `CVAR_VERSION` 3; `Blizzard_ActionBar/Shared/ActionButton.lua` lädt für camelot)
- [~] **Alt-Bestand im Tooltip** → Erweiterung `ForeverButRetail_AltStock` (`/fbr alts`): Taschen/Bank/Post/angelegt je Charakter, Klassenfarbe, Summe; Optionen „Diesen Charakter mitzählen", „Alle Realms"
- [x] ~~**Post-Komfort**~~ gestrichen: Forevers Briefkasten hat schon „Alle öffnen" (`OpenAllMailMixin`) und Empfänger-Autovervollständigung (`AUTOCOMPLETE_LIST.MAIL`)
- [~] **Reagenzien/Munition nachkaufen** → Merchant-Option `restock` (Standard aus), Liste pro Charakter `/fbr restock <Item> <Menge>`; `BuyMerchantItem` in Schritten, nur Goldpreise
- [~] **Instanz-Limit** → Erweiterung `ForeverButRetail_InstanceLimit` (`/fbr instances`): neue Läufe der letzten Stunde (account-weit), Warnung beim Betreten, Reset-Erkennung über `INSTANCE_RESET_SUCCESS`, Limit als Regler (Standard 5, Forever-Wert `TODO(verify)`)
- [~] **Gruppen-Quest-Abgleich** → Journal `JournalGroupQuests.lua` (`/fbr groupquests [Dungeon]`, automatisch beim Betreten in Gruppe): `C_QuestLog.IsUnitOnQuest` je Gruppenmitglied

**Bugfixes 2026-12-01 (Testschuld)**
- [x] AltStock: Forever liefert `GetRealmName() == ""` → Schlüssel nur Name, alter Eintrag „Name-" wird übernommen (Selbsttest: Taschen/angelegt werden gespeichert, Module laden fehlerfrei)
- [~] PriceTip: eigene Verkaufspreis-Zeile entfällt, wenn Blizzards Tooltip-Daten eine `SellPrice`-Zeile haben (kein Doppel mehr)
- [~] Lern-Plan: Mausrad-Scrollen (>22 Einträge); Minimap-Knopf nur bei aktivem Trainer-Modul + neuer Option `minimapButton`
- [~] Weltkarte: Deckkraft blieb nicht – Blizzards `PlayerMovementFrameFader` (Map-OnShow, max 1.0) setzte sie bei Bewegung zurück; MapAdjust trägt die Karte mit eigener Deckkraft neu ein (`AddDeferredFrame`, gleiche Bedingung `mapFade`)
- [~] GearAdvisor „Bestes anlegen": nacheinander statt alles auf einmal, wartet bei offenem Bindungsdialog (`EQUIP_BIND*`-Popup, max 60 s) – vorher ging bei mehreren BoE-Teilen nur die letzte Bestätigung durch
- [~] `Core/QuestRewardSeed.lua` angebunden: `ns:GetQuestForRewardItem` → GearAdvisor-Kandidaten ohne Fundort zeigen „Quest: <Titel>" (Titel über `C_QuestLog.GetTitleForQuestID`, nachgeladen per `RequestLoadQuestByID`)

**Neu 2026-12-01 (Nutzerwunsch)**
- [~] Spielzeit je Charakter (Statistics `Played.lua`, `/fbr played`): eigene Kategorie im Statistik-Fenster (Gesamt / diese Stufe, Account-Summe) + Liste aller Charaktere mit Klassenfarbe/Stufe; Server-Abfrage einmal je Charakter (Option „bei jedem Login“), sonst Weiterzählen mit `GetTime()`; Basis-Helfer `ns:GetCharacterKey()` (auch AltStock)

**Bugfixes 2026-12-02**
- [~] MapUtilities: Weltkarte wird nur noch angefasst, wenn Größe/Deckkraft/Verschieben vom Standard abweichen, nie im Kampf (Taint → `ADDON_ACTION_BLOCKED SetPassThroughButtons` beim Öffnen der Karte im Kampf)
- [~] Frames-Styling: verbotene Frames überspringen (`GetRegions` auf gesperrtem Objekt im Handelsfenster)

**Neu 2026-12-02 (Nutzerwunsch)**
- [~] Neue Erweiterung `Library` (Bibliotheksbücher, `/fbr books`): 40 Bücher mit Fundorten (`Data/Books.lua`, aus öffentlichem Fan-Guide, ungeprüft; Schwarzfels nur ungefähr über Brennende Steppe), Fenster mit Fortschritt/Belohnungsstufen (Quests 78150/79536/82208), Wegpunkt zum nächsten fehlenden Buch, Weltkarten-Marker + Bibliothekar; „gefunden“ automatisch aus Taschen, Item-IDs werden am Fundort gelernt (`db.learned`), Rechtsklick markiert von Hand
- [~] Merchant: mehr als einen Stapel kaufen (Umschalt-Klick → eigener Mengen-Dialog bis Taschenplatz/Gold, `BulkBuy.lua`, Option `bulkBuy`, Standard an)
- [~] Neue Erweiterung `MapMarkers` (Kartenmarker, `/fbr way`): mehrere Marker per Strg+Klick auf Blizzards Stecknadel, automatisch zum nächsten beim Erreichen, Name + Ankunftszeit unter der Entfernungsanzeige, Marker auf Weltkarte und Minimap (Pfeil am Rand); Merchant-Mehrfachkauf hängt jetzt an `StackSplitFrame:OpenStackSplitFrame` und ersetzt Blizzards Dialog bei Gold-Gegenständen immer (2026-12-03)
- [~] Neue Erweiterung `LayerSwap` (2026-12-07, `/fbr layer`): Layer-Wechsel per Klick über die Netze von LayerSwap/Layer Anarchy (Anfragen + Hosten) und Forever Layer Hop (nur Hosten); Wechsel über `UnitPhaseReason` erkannt, Gruppe danach automatisch verlassen; Hosten Opt-in mit Stundenlimit
- [~] LFG-Sprachknopf (2026-12-08): Blizzards eigene Suche (Aktualisieren, Kategorie, Aktivität) sucht nur in der Client-Sprache und ersetzt das DE+EN-Ergebnis; Hook `LFGBrowse_DoSearch` markiert den Knopf dann als „Nochmal: DE + EN“ (hervorgehoben, Hinweis im Tooltip) – neu suchen geht nur per eigenem Klick
- [~] Talents: Talente beim Betrachten (2026-12-08, `InspectTalents.lua`, Option `inspectPanel`): Feld neben Blizzards Betrachten-Fenster mit Punkten je Baum und gelernten Talenten; Prüfbefehl `/fbr talents inspect`: Forevers Betrachten-Fenster hat keinen Talent-Reiter (`InspectTalentFrame` nicht für camelot); prüft per `NotifyInspect` + `INSPECT_READY`, ob `C_Traits` unter `INSPECT_TRAIT_CONFIG_ID` (-1) den Baum des Ziels liefert, Ergebnis im Chat und in `db.inspectCheck`
## 20. Simulator (Linux, `tools/sim/`)

Headless-Test ohne Spiel auf der claude-box (`lua5.1`); Details in [tools/sim/README.md](../tools/sim/README.md).
„Erledigt“ heißt hier: läuft und ist auf der Box ausgeführt – das ersetzt keinen Ingame-Test der Module.

- [x] Loader: TOCs parsen, Basis zuerst, Erweiterungen nach Abhängigkeiten, `(addonName, ns)`-Varargs, `.wip` überspringen, Locale-Dateien, SavedVariables vor `ADDON_LOADED` (auch aus Fixture für den /reload-Lauf)
- [x] API-Liste aus `Blizzard_APIDocumentationGenerated` generiert (`tools/sim/data/api.lua`, Client 1.60.1.71139): undokumentierte `C_*`-Aufrufe schlagen fehl, dokumentierte liefern Stub-Werte; Blizzard-UI-Globals/Templates nur aus Dateien, die Forever lädt (`camelot`)
- [x] Nachbildung: `CreateFrame`/Widgets (alle dokumentierten Methoden, Skripte, Hooks, Events, Templates mit `parentKey`), Event-Bus, simulierte Uhr (`C_Timer`, `OnUpdate`), `hooksecurefunc`, Kampfsperre mit `ADDON_ACTION_BLOCKED`, CVars, Taint-/Global-Erkennung
- [x] Szenarien: Login + Selbsttest, Level-Up, Händler/Beute, Kampf, Flugmeister, Lehrer, Tooltips/Gegenstandsstufe, Optionen (jede Einstellung umschalten), Ruf, Logout
- [x] Matrix in `tools/sim/run.sh`: alle Klassen, deDE nach /reload, jede Erweiterung allein und ohne sie, Selbsttest mit absichtlich fehlerhaftem Fixture-Addon
- [x] `.luacheckrc` + `tools/sim/lint.sh` (WoW-Globals aus der generierten API-Liste, `C_*`-Felder werden geprüft)
- [x] Erste Funde behoben (2026-12-03): `Core/SelfTest.lua` kompilierte nicht (Kopf von `DescribeBarFill` fehlte → Selbsttest und `/fbr selftest` ingame tot); `local x, y = mapPos and mapPos:GetXY()` in Gather-/Journal-Kartenpins lieferte immer `y = nil` (Vergleichsfehler bei Pins aus anderen Karten); unbenutzte Locals
- [x] Szenarien für Gather (Fund speichern/zusammenlegen, falsche Casts ignorieren, „nur eigene Berufe“, `/fbr gather [clear]`), Journal (Dungeon-Hinweis, Bosskill, Wipe, unbekannte Instanz → `discovered`, Slash-Befehle), Quests (Fenster, gebündelte Refreshs, Debug) und Talents (alle Slash-Befehle ohne Talentbaum, im Kampf); Mocks für Spielerposition, Kartengröße und Berufe (2026-12-04)
- [x] `tools/package.sh` (Release-Zip auf Linux) mit Paket-Prüfung: TOC-Dateien vorhanden, Suite-Version, `.pkgmeta` move-folders/ignore; Fund: `.pkgmeta` hätte `TODO-Jason.md` und die Journal-`AGENTS.md` ausgeliefert (2026-12-04). CI-Entwurf in `docs/ci/ci.yml`
- [x] Szenario Einrichtungs-Assistent (`02_setup.lua`): erster Login ändert nichts vor der Antwort, Schließen/Überspringen/Übernehmen, Komfort-CVars und vorheriges Layout zurück, Layout im Kampf erst danach; nach /reload kein Assistent (2026-12-04)
- [x] Szenarien `14_reset.lua` (Zurücksetzen) und `15_help.lua` (`/fbr help`, Hilfetext je Modul-Befehl) (2026-12-04)
- [x] Szenario `01b_compat.lua` + zwei Läufe mit leeren Fremd-Addon-Attrappen (`fixtures/compat`: ElvUI; Bartender4 + Bagnon + TipTac): `ns:GetConflict` je Bereich, Chat-Hinweis, Bars/Frames treten zurück, Option aus/an; `02_setup.lua` prüft mit ElvUI, dass der Assistent das Layout nicht anfasst (2026-12-05)
- [x] Weitere Fremd-Addons geprüft (2026-12-06): Questie, Details!, WeakAuras übernehmen keinen gestylten Bereich → kein Eintrag in `Core/Compat.lua`; dritter Attrappen-Lauf prüft, dass nichts zurücktritt. Questie-Attrappe erzeugt `Questie_BaseFrame`, Szenario `01c_tracker.lua` prüft `TrackerAvoid` (Ausweichen, eigener Anker bleibt, nie beim Ziehen, Option aus/an, Leiste aus/an)
- [x] Talentbaum-Mock (`C_Traits`/`C_ClassTalents` in `lib/mocks.lua`, Spielzustand `world.talentTree`) und Szenario `13_talents.lua` mit Beispielbaum aus den eigenen Pfaden je Klasse: Baum lesen, Dump, jeder Pfad-Schritt im Baum auffindbar, „Nach Pfad verteilen“ kauft genau die nächsten Punkte (nicht im Kampf, nicht bei gesperrtem Bearbeiten, nicht ohne freie Punkte), Erinnerung nach Level-Up, Spezialisierung nach verteilten Punkten, Planer mit Reihen-Sperre und Voraussetzung; Gegenprobe mit absichtlich falscher Pfad-Logik schlägt an (2026-12-06)
- [x] Szenario `16_bars_frames.lua` (2026-12-06): Retail-Grafik auf `ActionButton1` (Retail-Datei-ID statt Forever-Atlas), Blizzards `SetAtlas`/`UpdateButtonArt` stellt zurück, Rückfall „textured“/„square“ und ohne Atlas-Daten, Bars aus → Forever-Grafik und Schrift zurück, Einschalten im Kampf erst danach, Aus/An ohne doppelte Hooks; Frames: PlayerFrame-Retail-Grafik, Gruppe aus ohne Wirkung auf Bars, Lebensleisten-Füllung samt Hook. Gegenprobe (Hook-Sperren entfernt) schlägt an. **Fund im Simulator:** `ActionButtonTemplate` kam aus `Blizzard_GlueStubs` (leere Attrappe des Login-Bildschirms) – Aktionsknöpfe hatten kein `icon`, das Bars-Styling lief im Simulator nie; Generator überspringt jetzt `AllowLoad: Glue`, `HotKey`/`Count` aus Blizzards OnLoad werden nachgebildet
- [x] Szenario `17_minimap_bags_windows.lua` (2026-12-06): Minimap – jeder Forever-Atlas der Kopfleisten-Knöpfe getauscht, Hover/Druck (Blizzard setzt den Atlas neu) wieder getauscht, Kalender-Overlay folgt, Ring 215×226; Retail-Anordnung an/aus stellt Blizzards Anker exakt wieder her, „Kopfleiste unten“ (Bearbeitungsmodus) ordnet nicht an, im Kampf erst danach, Grafik aus unabhängig von der Anordnung, Aus/An ohne doppelte Hooks; Taschen und Charakterfenster beim Öffnen, aus → Forever-Grafik auch beim erneuten Öffnen, Lehrerfenster nach dem Laden überwacht; mit ElvUI/Bagnon-Attrappe tritt alles zurück. Gegenproben (7 absichtlich kaputte Stellen) schlagen alle an. **Fund:** Die Retail-Anordnung der Minimap-Knöpfe lief trotz ElvUI/SexyMap/BasicMinimap (Konflikt „minimap“) – behoben in `Frames:Refresh`
- [x] Minimap-Addons als Attrappen (2026-12-07): `fixtures/compat/SexyMap` setzt nach dem Login eigene Anker für Zonenleiste, Kalender und Addon-Knopf, `BasicMinimap` ist leer; zwei eigene Läufe in `run.sh`. `17_minimap_bags_windows` prüft, dass diese Anker nach `MiniMapIndicatorFrame_UpdatePosition`, Optionen aus/an, Frames aus/an und Kampfende unverändert bleiben (Gegenprobe ohne Konflikt-Abfrage in `Frames:Refresh`: 6 Funde); `01b_compat` erwartet SexyMap/BasicMinimap als Besitzer der Minimap
- [x] Locale-Prüfung für Linux (`tools/sim/locales.py`, läuft in `lint.sh`): jeder benutzte Key in enUS + deDE, keine doppelten Keys, jede Option mit Hilfetext. Fund: 11 Optionen ohne Hilfetext – ergänzt (2026-12-04)

