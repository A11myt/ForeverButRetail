# AGENTS.md – ForeverButRetail (WoW Forever UI-Suite)

> Namen: Arbeitstitel "ComfyUI", ab 2026-11-07 "ForeverComfort", seit 2026-11-10 **ForeverButRetail** (Nutzer-Entscheidung; Slash `/fbr`, `/comfy` bleibt als Alias). Der Projektordner heißt weiter `comfyUi`, der Addon-Ordner im Spiel `ForeverButRetail`. Alte SavedVariables (`ForeverComfort.lua`) übernimmt einmalig `tools/migrate-rename.ps1`.

## Ziel

Eine modulare UI-Suite für **World of Warcraft: Forever**: Retail-Komfort im Classic-Gewand.
Kein Ersatz des Blizzard-UIs, sondern **Reskin + Zusatzmodule**. Alles, was Blizzard schon kann, wird umgestylt statt nachgebaut.

## Architektur: Basis + Erweiterungen (Nutzer-Entscheidung 2026-11-07, sehr wichtig)

- **Basis-Addon `ForeverButRetail`** = Core + Standard-Styling (Retail-Look) + Setup. Das ist alles, was „immer da“ ist.
- **Alles andere ist eine eigene Erweiterung** = eigenes Addon `ForeverButRetail_<Name>` in `Extensions/`, mit eigener TOC
  (`## Dependencies: ForeverButRetail`, `## Group: ForeverButRetail`, `## Category: |cff66ccffForever|rButRetail`), eigenen
  Texten (`Locales.lua`) und eigenen Daten. In der Addon-Liste erscheint sie eingeklappt unter der Basis und ist dort einzeln abschaltbar.
- Erweiterungen nutzen nur die öffentliche Basis-API `ForeverButRetail` (= `ns` der Basis): `RegisterModule`, `RegisterEvent`, `RegisterUnitEvent` (nur für bestimmte Einheiten, z.B. "player" – spart CPU),
  `RegisterSlashCommand` (3. Argument: Locale-Key des Hilfetexts für `/fbr help`, 4.: nur im Entwicklermodus), `RunOutOfCombat`, `L`, `SetRetailAtlas`/`RetailizeFrame`, `SetMinimapButtonShown`, `IsSecret`, `GetAtlasName`
  usw. Ihre Daten liegen in `ForeverButRetailDB.modules[<Name>]`. Gemeinsame Helfer gehören in die Basis, nicht kopiert in Erweiterungen.
- Neue Features **standardmäßig als Erweiterung** bauen; in die Basis nur, was zum Standard-Styling oder Core gehört.
- Andere UI-Addons (ElvUI, Bartender, Bagnon, SexyMap, TipTac …): Bereiche, die sie übernehmen, fragen `ns:GetConflict(part)`
  (`Core/Compat.lua`) und bleiben dann unangetastet. Neue Styling-Teile dort eintragen.

## Module

| Modul | Ort | Zweck | Status |
|---|---|---|---|
| `Core` | Basis | Modulsystem, Event-Dispatcher, SavedVariables, Optionen, Selbsttest, Erweiterungs-API | umgesetzt |
| `Bars` | Basis | Retail-Look für Aktionsleisten, Begleiter/Haltung, Taschen, Mikromenü, XP-Leiste – originale Retail-Grafik aus dem Client (`Data/RetailAtlas.lua`), eigene Texturen als Rückfall | umgesetzt, ingame bestätigt |
| `Frames` | Basis | Retail-Grafik für Einheitenfenster, Zauberleiste, Minimap (inkl. Retail-Anordnung der Knöpfe), Taschen, Blizzard-Fenster (`Windows.lua`, Metallrahmen über `NineSlice.lua`) | umgesetzt, ingame ungetestet |
| `Setup` | Basis | Retail-Layout automatisch, Komfort-CVars, Begrüßung | umgesetzt, Layout bestätigt |
| `LevelUp` | `ForeverButRetail_LevelUp` | RPG-Level-Up-Fenster: neues Level, Stat-Zuwächse, neue Zauber | umgesetzt, ingame ungetestet |
| `Trainer` | `ForeverButRetail_Trainer` | Zauber-Empfehlungen nach Spezialisierung beim Lehrer, zuerst Paladin | umgesetzt, in Prüfung |
| `Gather` | `ForeverButRetail_Gather` | Sammelorte automatisch speichern, Punkte auf Weltkarte und Minimap; Erze/Kräuter je Zone mit Skill (`Data/Resources.lua`, ungeprüft) | umgesetzt, ingame ungetestet |
| `Talents` | `ForeverButRetail_Talents` | Talent-Pfade (3 Presets + Anfänger-Pfad) als Overlay im Talentfenster, Spezialisierungs-Seite | umgesetzt, Overlay bestätigt |
| `Quests` | `ForeverButRetail_Quests` | Questreihen-Timeline mit Lore ("What's Next" gestrichen, Nutzer-Entscheidung) | umgesetzt, ingame ungetestet |
| `Journal` | `ForeverButRetail_Journal` | Abenteuerführer im Retail-Look: Dungeons, Bosse, Loot, Eingänge auf der Weltkarte (eigene Daten, EJ fehlt in Forever) | umgesetzt, ingame ungetestet |
| `Tooltips` | `ForeverButRetail_Tooltips` | Tooltips wie Retail: Spieler in Klassenfarbe (Name + Lebensleiste), Ziel der Einheit, Gegenstandsstufe | umgesetzt, ingame ungetestet |
| `ItemLevel` | `ForeverButRetail_ItemLevel` | Gegenstandsstufe auf Ausrüstung im Charakterfenster, in Taschen und Bank (Hook `SetItemButtonQuality`) | umgesetzt, ingame ungetestet |
| `FlightTimer` | `ForeverButRetail_FlightTimer` | Flugzeiten lernen (account-weit), Countdown-Leiste im Flug, Flugzeit im Flugmeister-Tooltip (klassische und Retail-Flugkarte) | umgesetzt, ingame ungetestet |
| `Merchant` | `ForeverButRetail_Merchant` | Automatisch reparieren (Gildenbank zuerst), Grauzeug verkaufen, schnelles Plündern, Plünder-Symbol (Interaktions-CVars) – alles einzeln abschaltbar | umgesetzt, ingame ungetestet |
| `Reputation` | `ForeverButRetail_Reputation` | Rufleiste folgt automatisch der Fraktion mit Rufgewinn | umgesetzt, ingame ungetestet |

Jedes Modul muss einzeln an-/abschaltbar sein und darf ohne die anderen (außer der Basis) laufen.

## Projektstruktur

```
comfyUi/            # Basis, wird als AddOns\ForeverButRetail ausgeliefert (tools/deploy.ps1)
├── ForeverButRetail.toc
├── Core/            # Init (+ öffentliche API), Module-Registry, Events, DB, Options, RetailArt, SelfTest
├── Modules/         # Standard-Styling der Basis: Bars/, Frames/, Setup/
├── Extensions/      # je Ordner ein eigenes Addon → AddOns\<Name> (Ordner mit Datei .wip wird nicht deployt)
│   ├── ForeverButRetail_LevelUp/
│   ├── ForeverButRetail_Trainer/   # Data/<Klasse>.lua: Bewertungen je Spezialisierung, alle 9 Klassen
│   ├── ForeverButRetail_Talents/   # Data/<Klasse>.lua: Pfade mit Forever-IDs (Paladin, Magier, Hexenmeister), SpecPage.lua
│   ├── ForeverButRetail_Gather/
│   ├── ForeverButRetail_Quests/    # Data/: Questreihen-Lore
│   ├── ForeverButRetail_Journal/   # Data/Dungeons.lua; Journal (Erfassung), JournalUI/Grid/Pages (Fenster), JournalMapPins (Weltkarte)
│   ├── ForeverButRetail_Tooltips/  # TooltipDataProcessor-Post-Calls (Einheit, Gegenstand)
│   ├── ForeverButRetail_ItemLevel/ # Gegenstandsstufe auf Item-Knöpfen
│   ├── ForeverButRetail_FlightTimer/ # Flugzeiten (Hook TakeTaxiNode, UnitOnTaxi)
│   ├── ForeverButRetail_Reputation/ # Rufleiste folgt Rufgewinn (FACTION_STANDING_CHANGED)
│   └── ForeverButRetail_Merchant/  # Reparieren, Grauzeug verkaufen (MERCHANT_SHOW), schnelles Plündern (LOOT_READY)
├── Data/            # Basis-Daten (RetailAtlas.lua, generiert aus dem Retail-Client)
├── Locales/         # deDE, enUS
├── Media/           # Eigene Texturen/Fonts (nur freie Lizenzen), Buttons/ aus tools/make-textures.ps1, Icon.tga (Addon-Icon) aus tools/make-brand.sh
├── docs/            # brand/ (Logo, Banner, Social-Card als SVG+PNG aus tools/make-brand.sh; story.html = 1080×1920-Vorlage für tools/make-story.sh), screenshots/ (Platzhalter), site/ (Landingpage-Entwurf, Vorschau tools/site-preview.sh; index.html + .nojekyll für GitHub Pages), marketing/ (Entwürfe), progress.md (Checkliste), questions.md (offene Fragen/Tests), release.md (Weg zur öffentlichen Version), api-check.md, glossary.md (Begriffe deDE/enUS)
├── tools/           # deploy, package (Release-Zip; package.sh für Linux/CI), lint, read-selftest, screenshot, Generatoren; Config.ps1 + local.config (WoW-Pfad, nicht im Repo) – nicht ausgeliefert
│   └── sim/         # Headless-WoW-Simulator für Linux (lua5.1): run.sh, lint.sh, Szenarien, generierte API-Daten (README.md)
├── README.md, CHANGELOG.md, LICENSE (MIT), .pkgmeta (CurseForge/Wago)
└── blizzard-ui/     # Export des Blizzard-UI-Codes – NUR Referenz, gitignored, nie ausliefern
```

## Harte Regeln

### Client & API
- Ziel-Client ist **WoW Forever**, `## Interface: 16001`. Forever läuft auf dem Retail-Client, hat aber eigene Einschränkungen – weder Retail- noch Classic-Era-Doku ist automatisch korrekt.
- Forever lädt Blizzard-Dateien als Spieltyp **`camelot`** (mainline-Familie, aber weder `standard` noch `classic`). Blizzard-Addons, deren TOC nur `standard` erlaubt, fehlen in Forever (z.B. `Blizzard_EncounterJournal`).
- **Jede API-Funktion vor Benutzung in `blizzard-ui/` verifizieren** (grep nach Funktionsname). Gibt es sie dort nicht, nicht benutzen, sondern nachfragen.
- Ist eine API nur vermutet, Code mit `-- TODO(verify): <Funktion>` markieren und im Ergebnis erwähnen.
- Optionale APIs immer defensiv prüfen: `if C_Foo and C_Foo.Bar then ... end`.
- Kampf-/Aura-Daten sind eingeschränkt (ähnlich Retail seit Midnight). In PvP sind u.a. Kampflog und Aura-Scanning gesperrt. Keine Features bauen, die darauf angewiesen sind.

### Taint & Combat Lockdown
- **Geschützte Frames** (Aktionsleisten, Unitframes, Gruppen-Frames) nie im Kampf bewegen, skalieren, anzeigen/verstecken oder neu parenten.
- Texturen, Farben und Fonts setzen ist erlaubt – deshalb Reskin statt Rebuild.
- Alles Layout-Relevante nur außerhalb des Kampfes; bei `InCombatLockdown()` auf `PLAYER_REGEN_ENABLED` verschieben.
- Keine Blizzard-Funktionen überschreiben. Nur `hooksecurefunc` bzw. `HookScript` verwenden.
- Keine globalen Blizzard-Tabellen verändern.

### Recht & Daten
- **Keinen Code aus fremden Addons kopieren** (Questie, Dungeon-Journal-Addons, What's Next usw.). Features eigenständig neu implementieren.
- Keine Daten von Wowhead o.Ä. massenhaft scrapen. Daten aus Client-APIs ziehen oder von Hand gepflegt in `Data/`.
- Blizzard-Fonts/-Texturen nur per Client-Pfad oder Atlas referenzieren (z.B. `Fonts\\FRIZQT__.TTF`), nie ins Repo kopieren.
- Eigene Medien in `Media/` nur mit freier Lizenz; Lizenz in `Media/LICENSES.md` vermerken.
- `blizzard-ui/` ist in `.gitignore` und wird nie committed oder ausgeliefert.

## Code-Konventionen

- Lua 5.1, 4 Spaces, keine Tabs.
- **Keine Globals.** Jede Datei beginnt mit:
  ```lua
  local addonName, ns = ...
  ```
  Gemeinsamer Zustand nur über `ns`. **Dateien in Erweiterungen** beginnen stattdessen mit:
  ```lua
  local addonName = ...
  local ns = ForeverButRetail
  ```
- Optionen: nur `module.options` pflegen (Schema oben in `Core/Options.lua`) – daraus entstehen automatisch die Seiten in
  Blizzards Einstellungen (Esc → Optionen → AddOns → ForeverButRetail). Kein eigenes Optionsfenster (Nutzer-Entscheidung 2026-11-08).
- Einzige erlaubte globale Variablen: die SavedVariables (`ForeverButRetailDB`, `ForeverButRetailCharDB`), Slash-Commands (`/fbr`, `/foreverbutretail`, alt `/comfy`) und die Erweiterungs-API `ForeverButRetail`.
- Module registrieren sich über `ns:RegisterModule(name, module)` mit `OnInitialize`, `OnEnable`, `OnDisable`.
- Events über den zentralen Dispatcher in `Core/`, nicht ein Frame pro Modul.
- Defaults pro Modul in einer `defaults`-Tabelle; Merge mit SavedVariables beim Laden, nie Nutzerdaten überschreiben.
- Alle sichtbaren Texte über `ns.L["Key"]` (Locales deDE + enUS), Begriffe nach `docs/glossary.md`, jede Option mit Hilfetext (`tooltip`).
- Funktionen kurz halten, sprechende Namen, Kommentare nur wo das Warum nicht offensichtlich ist.
- Keine externen Libraries ohne Rücksprache. Falls nötig (z.B. LibStub, CallbackHandler): eingebettet via `.pkgmeta` `externals`, nicht kopiert.

## Modul-Hinweise

- **Bars:** Blizzard-Buttons (`ActionButton1-12`, `MultiBarBottomLeftButton1-12`, `MultiBarBottomRightButton1-12`, `MultiBarRightButton1-12`, `MultiBarLeftButton1-12`, `MultiBar5Button1-12`, `MultiBar6Button1-12`, `MultiBar7Button1-12`) per `SetAtlas` umskinnen. Achtung: Forever nutzt bereits das Retail-Button-Template (siehe `docs/api-check.md`) – Ziel des Moduls vorher klären. Atlas-Namen vorher mit `C_Texture.GetAtlasInfo(name)` prüfen. Position/Größe macht der Bearbeitungsmodus, nicht das Addon.
- **Setup:** Beim ersten Start fragt ein Einrichtungs-Assistent (`Wizard.lua`, `/fbr setup`), ob Retail-Layout und Komfort-CVars gesetzt werden (für die öffentliche Version, 2026-11-08); erst danach werden sie automatisch gehalten, „Vorheriges Layout wiederherstellen“ macht es rückgängig. Erlaubt ist dafür nur die C-API `C_EditMode.GetLayouts/SaveLayouts/SetActiveLayout`, nur außerhalb des Kampfes – nie Blizzards Lua-Mixins (`EditModeManagerFrame:*`) aufrufen. Positionen wendet danach Blizzards eigener Event-Handler an. Ein account-weites Layout wird nur einmal je `LAYOUT_VERSION` gebaut (Markierung in `db`), neue Charaktere aktivieren es nur – eigene Änderungen des Nutzers bleiben erhalten. Fremde Addon-Frames (Questie-Tracker) nur per Hook verschieben, nie deren Code/Daten ändern (`TrackerAvoid.lua`). CVars per `SetCVar` nur außerhalb des Kampfes. Fonts über globale Font-Objekte (`GameFontNormal:SetFont(...)`).
- **LevelUp:** `PLAYER_LEVEL_UP` liefert in Forever `level, healthDelta, powerDelta, numNewTalents, numNewPvpTalentSlots, strengthDelta, agilityDelta, staminaDelta, intellectDelta, spiritDelta` – kein Snapshot nötig. Neue Trainer-Zauber aus `Data/`.
- **Quests:** Ingame geprüft: `C_QuestLog.GetNextWaypoint` liefert in Forever `nil`. Deshalb eigene Questreihen-Timeline
  (Reihen über `C_QuestLine`, wenn der Client Daten liefert – noch ungetestet, `/fbr quests debug`; Lore in `Data/`).
  „What's Next“ ist gestrichen (Nutzer-Entscheidung) und samt Zonen-Daten und „!“-Knöpfchen entfernt (2026-11-08).
- **Journal:** Ingame geprüft: `Blizzard_EncounterJournal` lädt nicht (TOC nur `standard`), `EJ_GetNumTiers() = 0`, auch nach `EJ_SelectTier(1)` keine Instanzen; `LoadAddOn("Blizzard_EncounterJournal")` → `WRONG_GAME_TYPE` (Selbsttest `encounterJournal`, 2026-11-09). Endgültig keine Client-Daten.
  Daher eigene Dungeon-Daten in `Data/Dungeons.lua` (Classic-Stand aus dem Gedächtnis + neue Forever-Dungeons aus Guides, ungeprüft), Dungeon-Quests in `Data/Quests.lua` (Reiter „Quests“; Einträge ohne ID = `false`, nur Titel) und gelernter Loot.
  Unbekannte Instanzen und ihre Bosskämpfe (`ENCOUNTER_END`) landen automatisch in `ForeverButRetailDB.modules.Journal.discovered`
  → daraus die neuen Forever-Dungeons in `Data/` ergänzen. Item-Details per `C_Item.GetItemInfo` (asynchron, `GET_ITEM_INFO_RECEIVED`).
  Ingame geprüft: Instanz-/Loot-APIs (`EJ_GetInstanceInfo`) und `C_EncounterJournal.GetDungeonEntrancesForMap` liefern nichts.
  Fenster = Nachbau des Retail-Abenteuerführers mit Blizzards Dateien `Interface\EncounterJournal\*` per Pfad (Koordinaten aus
  `Blizzard_EncounterJournal/Mainline/*.xml`), jeder `SetTexture` mit Rückfall. Entdeckte Instanzen erscheinen im Raster
  (Schlüssel `i<instanceID>`, Bosse `e<encounterID>`, NPC-Zuordnung aus `encounterUnitStatus`). Eingänge werden selbst erfasst
  (Position bei `PLAYER_LEAVING_WORLD`, nicht bei Dungeonbrowser/Beschwörung) und als eigene Pins auf der Weltkarte gezeigt
  (Muster wie Gather, kein `AcquirePin`).
  Dungeon-Karten: Forever hat keine (kein uiMap vom Typ Dungeon, auch nicht im Dungeon selbst). Eine Kartenfunktion aus
  Retail-Kacheln/eigenen Bildern wurde gebaut und auf Nutzerwunsch wieder entfernt (2026-11-08) – nicht neu anfangen.
- **Trainer:** Bewertungen von Hand (Urteil je Spezialisierung), aber **welche** Fähigkeiten es gibt, kommt aus dem Lehrer-Dump
  (`trainerDump[Klasse].services["Name|Rang"]`, wächst über alle Besuche). `/fbr trainer` listet gesehene, noch unbewertete Fähigkeiten.
- **Talents:** Pfade nur mit IDs aus dem echten Forever-Baum (`treeDump`, wird beim Login automatisch gelesen) – Classic-IDs passen nicht. Punkteverteilung je Spezialisierung aus gängigen Forever-Guides (Nutzer-Entscheidung 2026-11-09), Reihenfolge selbst gebaut; prüfen mit `pwsh -File tools\check-talents.ps1`. Für eine neue Klasse muss erst ein Charakter dieser Klasse eingeloggt gewesen sein (Dump).

## Forever ≠ Classic (bekannte Abweichungen)

Forever ist kein Classic-Klon. Bekannt (ingame bestätigt oder vom Nutzer genannt):
- Eine Spezialisierung pro Klasse; die drei Bäume sind C_Traits-Gruppen eines Klassenbaums und **neu gestaltet** (Paladin: Baum 1100).
- Klassen-Fähigkeiten weichen ab, z.B. Paladin: Weihe lernt jeder ab Stufe 20 beim Lehrer (kein Talent), dazu neue Fähigkeiten wie „Siegel des Furors“.
- 9 neue Dungeons: Hall of Thanes 13–18, Ruinen von Lordaeron 15–22 (Instanz 2999, nicht instanziert über Unterstadt), Excavation Site: Wetlands 26–31, City of Dalaran 28–33, The Drowned City 35–40, Krol'dok Stronghold 40–45, Alcaz Prison 48–53, Blackmaw Hold 55–60, Shaper's Terrace 58–60. In `Data/Dungeons.lua` als „ungeprüft“ (Fakten aus öffentlichen Guides, nur wo ≥ 2 Quellen oder der Client-Dump übereinstimmen; Nutzer-Entscheidung 2026-11-09). Fakten in eigenen Worten übernehmen, keine Loot-Datenbanken kopieren; Instanz-/NPC-IDs aus `discovered` nachtragen.
- Atlas-Namen sind teils umgemalt (Retail-Name, Classic-Bild); Retail-Grafik daher per Datei-ID aus `Data/RetailAtlas.lua`.
- Spieltyp `camelot`: Blizzard-Addons/-Dateien nur für `standard`/`mainline` fehlen ggf. (z.B. Encounter Journal, Group Finder).
- Eigene Zonen-Karten (ingame 2026-11-08): Hyjal 2482, Flusslande 2548, Shen'dralas 2652, Insel Zephras 2521/2665,
  Darkspear-Inseln 2524. Keine Karte für die Ruinen von Lordaeron.
- Keine Dungeon-Karten (Karten-IDs 1–3000 ohne Typ Dungeon, `C_Map.GetMapChildrenInfo` leer). Manche Texturnamen sind „geheim“
  (`issecretvalue`) – Atlas-Namen nur über `ns:GetAtlasName(texture)` lesen.

**Regel: Client-Dumps schlagen Handdaten.** Wo der Client die Daten liefert (Lehrer-Dump, Talentbaum, Instanz-/Boss-Erfassung,
Retail-Atlas-Dump), werden `Data/`-Dateien daraus erzeugt oder ergänzt, nicht aus dem Gedächtnis geschrieben. Handdaten, die
noch nicht gegen einen Dump geprüft sind, im Datei-Kopf als „ungeprüft“ markieren. Dumps lesen: `pwsh -File tools\read-selftest.ps1 -Key <trainerDump|discovered|treeDump>`.

## Version

Die Version steht **nur** in den TOCs (`## Version`), für Basis und alle Erweiterungen gleich (Suite-Version). Code liest sie per
`C_AddOns.GetAddOnMetadata` (`ns.version`); Doku und Test-Anleitungen nennen keine festen Nummern.

## Testen & Debuggen

- Fehler-Addons: **BugGrabber + BugSack**.
- Frame-Inspektion: `/fstack`, Events: `/etrace`.
- Code-Änderungen: `/reload` reicht. **Neue Dateien oder geänderte `.toc`: Spiel komplett neu starten.**
- **Ohne Spiel (Linux):** `tools/sim/run.sh` lädt alle Addons wie der Client in einem Simulator und spielt Szenarien
  (Login, Selbsttest, Einrichtungs-Assistent, Level-Up, Händler, Kampf, Flug, Lehrer, Tooltips, Optionen, Ruf, Sammeln, Journal, Quests,
  Talente, Bars/Frames-Styling, Minimap/Taschen/Fenster, Logout) durch; `tools/sim/lint.sh`
  = luacheck mit den WoW-Globals der Forever-API. Fängt Lua-/API-/Taint-Fehler früh ab, ersetzt aber keinen Ingame-Test
  (kein Rendering). Neue Features bekommen ein Szenario in `tools/sim/scenarios/` (siehe `tools/sim/README.md`).
- Jede Änderung im Ergebnis mit kurzer Test-Anleitung abschließen (was ingame prüfen, welcher Slash-Command).

## Arbeitsweise für Agents

1. Vor größeren Änderungen kurzen Plan zeigen und auf OK warten.
2. Ein Modul pro Aufgabe. Keine Änderungen in fremden Modulen ohne Grund.
3. API-Annahmen immer gegen `blizzard-ui/` prüfen, nie aus dem Gedächtnis raten.
4. Lieber nachfragen als Features erfinden.
5. **Selbst-Review vor jedem Deploy/Commit** (Nutzer-Wunsch 2026-11-07):
   - Auf Linux (claude-box): `tools/sim/lint.sh`, `tools/sim/run.sh` und `tools/package.sh --check` (siehe CLAUDE.md „Verify“).
   - `pwsh -File tools\lint.ps1` ausführen. Es prüft Tabs, Datei-Kopf, versehentliche Globals,
     fehlende Locale-Keys (enUS/deDE) und TOC-Einträge ohne Datei. `tools\deploy.ps1` ruft es automatisch auf
     und bricht bei Fehlern ab.
   - Den eigenen Diff (`git diff`) einmal gezielt durchgehen und dabei prüfen:
     - Kampf-Sperre: nichts Geschütztes im Kampf bewegen, zeigen oder verstecken;
     - Taint: keine Blizzard-Funktion überschreiben, nur `hooksecurefunc`/`HookScript`;
     - Nil-Zugriffe auf Frames, die in Forever fehlen könnten;
     - jede neue API in `blizzard-ui/` verifiziert;
     - doppelte Hooks bei erneutem `Refresh`.
   - Größere Blöcke (neues Modul, > ~150 geänderte Zeilen): zusätzlich einen Review-Agenten über den Diff
     laufen lassen und nur bestätigte Funde umsetzen.
   - Ergebnis des Reviews kurz im Abschluss nennen (was geprüft, was gefunden/behoben).
6. **Testschuld zuerst** (2026-11-07): Stehen in `docs/progress.md` mehr Punkte auf „Code fertig, ungetestet“ (`▓`/`[~]`) als
   getestet, keine neuen Features anfangen, sondern eine Testsession nach `docs/questions.md` („Testsession“) vorbereiten und
   Funde beheben. Ausnahmen: Bugfixes, Datenkorrekturen und Dumps, die den Test unterstützen.
7. **AGENTS.md mitpflegen:** Neues Modul, neue Erkenntnis über Forever oder geänderte Regel → Modultabelle, Projektstruktur,
   Modul-Hinweise bzw. „Forever ≠ Classic“ im selben Commit aktualisieren. Jeder neue Agent startet mit dieser Datei.
