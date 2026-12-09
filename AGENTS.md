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
  `Hook`/`HookScript` (Hooks über `SafeCall`), `After`/`NewTicker`/`SetScript` (Timer/OnUpdate über `SafeCall`), `RecordError`, `RegisterSlashCommand` (3. Argument: Locale-Key des Hilfetexts für `/fbr help`, 4.: nur im Entwicklermodus), `RunOutOfCombat`, `GetCharacterKey` (Name bzw. Name-Realm), `L`, `SetRetailAtlas`/`RetailizeFrame`, `SetMinimapButtonShown`, `CreateWindow`/`AddWindowSection`
  (gemeinsamer Fenster-Stil, `Core/Window.lua`), `IsSecret`, `GetAtlasName` usw. Ihre Daten liegen in `ForeverButRetailDB.modules[<Name>]`. Gemeinsame Helfer gehören in die Basis, nicht kopiert in Erweiterungen.
- Neue Features **standardmäßig als Erweiterung** bauen; in die Basis nur, was zum Standard-Styling oder Core gehört.
- Andere UI-Addons (ElvUI, Bartender, Bagnon, SexyMap, TipTac …): Bereiche, die sie übernehmen, fragen `ns:GetConflict(part)`
  (`Core/Compat.lua`) und bleiben dann unangetastet. Neue Styling-Teile dort eintragen.

## Module

| Modul | Ort | Zweck | Status |
|---|---|---|---|
| `Core` | Basis | Modulsystem, Event-Dispatcher, SavedVariables, Optionen, Selbsttest, Erweiterungs-API, Ingame-Testsession `/fbr test` (`TestSession.lua`, Punkte in `TestSessionData.lua` = `docs/testsession-checkliste.md`, Entwicklermodus), **Fehlerprotokoll + Fehlerbericht** (`Diagnostics.lua`: eigene Fehler anonymisiert und zusammengefasst in `ForeverButRetailDB.diagnostics`, Modul aus dem Dateipfad, BugGrabber-Import ohne Doppelzählung; `Report.lua`: `/fbr report` Kopiertext mit Versionen/Modulen/Fremd-Addons/Fehlern, Chat-Hinweis einmal je Sitzung, Fehlerzahl in `/fbr list` und im Modul-Tooltip der Optionen, Abschalt-Knöpfe je fehlerhaftem Modul, **Fehlerbremse** (Opt-in `ui.errorBrake`: 50 Fehler je Sitzung → Modul bis `/reload` aus, `module.braked`)) | umgesetzt, ingame ungetestet |
| `Bars` | Basis | Retail-Look für Aktionsleisten, Begleiter/Haltung, Taschen, Mikromenü, XP-Leiste – originale Retail-Grafik aus dem Client (`Data/RetailAtlas.lua`), eigene Texturen als Rückfall | umgesetzt, ingame bestätigt |
| `Frames` | Basis | Retail-Grafik für Einheitenfenster, Zauberleiste, Minimap (inkl. Retail-Anordnung der Knöpfe), Taschen, Blizzard-Fenster inkl. Gruppensuche/`LFGParentFrame` (`Windows.lua`, Metallrahmen über `NineSlice.lua`) | umgesetzt, ingame ungetestet |
| `Setup` | Basis | Retail-Layout automatisch, Komfort-CVars, Begrüßung | umgesetzt, Layout bestätigt |
| `LevelUp` | `ForeverButRetail_LevelUp` | RPG-Level-Up-Fenster: neues Level, Stat-Zuwächse, neue Zauber | umgesetzt, ingame ungetestet |
| `Trainer` | `ForeverButRetail_Trainer` | Zauber-Empfehlungen nach Spezialisierung beim Lehrer, zuerst Paladin; dazu **Skill-Planer** (`SkillPlan.lua`, `/fbr skills`): welche Fähigkeit wann lernbar, aus dem `trainerDump` | umgesetzt, in Prüfung |
| `Gather` | `ForeverButRetail_Gather` | Sammelorte automatisch speichern, Punkte auf Weltkarte und Minimap; Erze/Kräuter je Zone mit Skill (`Data/Resources.lua`, ungeprüft) | umgesetzt, ingame ungetestet |
| `Talents` | `ForeverButRetail_Talents` | Talent-Pfade (3 Presets + Anfänger-Pfad) als Overlay im Talentfenster, Spezialisierungs-Seite; Talente beim Betrachten als Feld neben `InspectFrame` (`InspectTalents.lua`, `C_Traits` unter `INSPECT_TRAIT_CONFIG_ID`, Forever-Daten TODO(verify)) | umgesetzt, Overlay bestätigt |
| `Quests` | `ForeverButRetail_Quests` | Questreihen-Timeline mit Lore ("What's Next" gestrichen, Nutzer-Entscheidung) | umgesetzt, ingame ungetestet |
| `Journal` | `ForeverButRetail_Journal` | Abenteuerführer im Retail-Look: Dungeons, Bosse, Loot, Eingänge auf der Weltkarte (eigene Daten, EJ fehlt in Forever); Gruppen-Quest-Abgleich `/fbr groupquests` (`C_QuestLog.IsUnitOnQuest`) | umgesetzt, ingame ungetestet |
| `Tooltips` | `ForeverButRetail_Tooltips` | Tooltips wie Retail: Spieler in Klassenfarbe (Name + Lebensleiste), Ziel der Einheit, Gegenstandsstufe | umgesetzt, ingame ungetestet |
| `ItemLevel` | `ForeverButRetail_ItemLevel` | Gegenstandsstufe auf Ausrüstung im Charakterfenster, in Taschen und Bank (Hook `SetItemButtonQuality`) | umgesetzt, ingame ungetestet |
| `FlightTimer` | `ForeverButRetail_FlightTimer` | Flugzeiten lernen (account-weit), Countdown-Leiste im Flug, Flugzeit im Flugmeister-Tooltip (klassische und Retail-Flugkarte) | umgesetzt, ingame ungetestet |
| `Merchant` | `ForeverButRetail_Merchant` | Automatisch reparieren (Gildenbank zuerst), Grauzeug verkaufen, schnelles Plündern, Plünder-Symbol (Interaktions-CVars), Nachkaufen nach Liste pro Charakter (`restock`, Opt-in, `/fbr restock`), **mehr als einen Stapel kaufen** (`BulkBuy.lua`: Umschalt-Klick ersetzt Blizzards Stapel-Dialog durch eigenen Mengen-Dialog, wenn mehr als ein Stapel in Taschen + Geldbeutel passt; kauft stapelweise per `BuyMerchantItem`, nur Gold) – alles einzeln abschaltbar | umgesetzt, ingame ungetestet |
| `Durability` | `ForeverButRetail_Durability` | Haltbarkeits-/Reparatur-Warnung (kein Auto-Reparieren, das macht Merchant): Gesamt-Haltbarkeit über Slots 1–18 (`GetInventoryItemDurability`), einmalige Warnung + Ton unter Schwelle (Hysterese, dringlicher unter 10%), Reparatur-Erinnerung mit Kosten bei `MERCHANT_SHOW`, optionale verschiebbare Prozent-Anzeige (Opt-in) | umgesetzt, ingame ungetestet |
| `Reputation` | `ForeverButRetail_Reputation` | Rufleiste folgt automatisch der Fraktion mit Rufgewinn | umgesetzt, ingame ungetestet |
| `Statistics` | `ForeverButRetail_Statistics` | Statistik-Fenster wie Retail (Gold aus Quests, Quests, Tode, Zonen, Flüge, Beute …), pro Charakter und account-weit; zählt ab Installation selbst (Camelot lädt kein Erfolgs-UI, keine `GetStatistic`-Daten). Kills/Max-Hit entfernt (Kampflog in Forever gesperrt). **Spielzeit je Charakter** (`Played.lua`, `/fbr played`): `TIME_PLAYED_MSG` nur einmal je Charakter anfragen (Blizzard druckt die Antwort immer in den Chat), danach per `GetTime()` weiterzählen, Speichern bei `PLAYER_LOGOUT` | umgesetzt, ingame teilgetestet (lädt, Syntaxfix + Taintfix 2026-11-23) |
| `XPView` | `ForeverButRetail_XPView` | Schlankes XP-HUD „Zeit bis Level" (verschiebbarer, ungeschützter Frame): EP/Stunde der Sitzung, geschätzte Zeit bis Level, verbleibende EP (+ %), grob Kills/Quests bis Level. `UnitXP`/`UnitXPMax`, Session in-memory (Reset beim Login). Rasten-EP bewusst NICHT gebaut (zeigt Forevers EP-Leiste nativ). `/fbr xp` (+ `reset`) | umgesetzt, ingame ungetestet |
| `MasterCraft` | `ForeverButRetail_MasterCraft` | Berufe-Helfer am `ProfessionsFrame`: Rezept-Suche/Filter, Reagenzien hast/brauchst (Tasche+Bank), Craft-Warteschlange (`C_TradeSkillUI`, moderne Berufe-UI lädt für camelot) | umgesetzt, ingame ungetestet |
| `GearAdvisor` | `ForeverButRetail_GearAdvisor` | Upgrade-Berater (clean-room, eigene Stat-Gewichte): bewertet Items via `C_Item.GetItemStats`, grüner Pfeil auf besseren Taschen-Items, Upgrade-Zeile im Tooltip, „Bestes aus Taschen anlegen"; Eignungsfilter `IsSuitable` (Option `onlySuitable`, Standard an): Waffen-Fertigkeiten je Klasse (Classic-Stand, ungeprüft), nur beste Rüstungsart, keine Off-Stat-Items | umgesetzt, ingame ungetestet |
| `MapUtilities` | `ForeverButRetail_MapUtilities` | Weltkarten-Komfort: Spieler-/Maus-Koordinaten, Stufenbereich je Zone auf Kontinentkarten (`C_Map.GetMapLevels`), anpassbare Karte (Größe/Deckkraft/verschiebbar, Compat-Key `worldmap`) | umgesetzt, ingame ungetestet |
| `AutoQuest` | `ForeverButRetail_AutoQuest` | Quests automatisch annehmen (optional abgeben/Gossip überspringen), `C_GossipInfo` + Quest-Globals; Umschalt = Stopp; Belohnungswahl bleibt beim Spieler; Standard vorsichtig (nur annehmen an) | umgesetzt, ingame ungetestet |
| `RareScan` | `ForeverButRetail_RareScan` | Seltene-Mob-Melder (clean-room, nicht SilverDragon-Code): rare/rareelite/worldboss aus Nameplate/Mouseover/Ziel (`UnitClassification`) + Karten-Vignetten (`C_VignetteInfo`); Alarm Sound+Chat, einmal je Kreatur; Liste `/fbr rares` + Minimap. Dazu **Karten-/Minimap-Marker** eigener Sichtungen (`WorldMapPins.lua`/`MinimapPins.lua`, Muster wie Gather, kein `AcquirePin`): Position aus `C_Map.GetPlayerMapPosition` (Units) bzw. `C_VignetteInfo.GetVignettePosition` (Vignetten), account-weit in `db.sightings[mapID][key]`; Boss rot/größer, Rar silber, Vignette gold; Optionen `showMapPins`/`showMinimapPins` (Standard an) | umgesetzt, ingame ungetestet |
| `AltStock` | `ForeverButRetail_AltStock` | Twink-Bestand im Gegenstands-Tooltip (clean-room): je Charakter Taschen/Bank/Post/angelegt als `{itemID=Anzahl}` in `db.chars["Name-Realm"]`; Bank nur bei offenem Bankfenster (Camelot-Bank = Tabs `Enum.BagIndex.CharacterBankTab_1..9`, Kriegsmeute-Bank `AccountBankTab_*` account-weit), Post bei offenem Briefkasten (`GetInboxItem`); `TooltipDataProcessor`-Post-Call, `/fbr alts [forget <Name>]` | umgesetzt, ingame ungetestet |
| `InstanceLimit` | `ForeverButRetail_InstanceLimit` | Instanz-Limit: neue Dungeon-Läufe der letzten Stunde (account-weit, `GetInstanceInfo` beim Betreten; gleiche Instanz innerhalb 1 h = derselbe Lauf, Reset über `CHAT_MSG_SYSTEM`/`INSTANCE_RESET_SUCCESS`, `GROUP_LEFT`), Warnung + Ton am Limit, `/fbr instances`; Limit-Regler Standard 5 (Forever-Wert `TODO(verify)`) | umgesetzt, ingame ungetestet |
| `Library` | `ForeverButRetail_Library` | Bibliotheksbücher (Forever-Sammelsystem, 40 Bücher → Bibliothekar Garion Wendell/Owen Thadd): Liste mit Fundort/Koordinaten/Hinweis (`Data/Books.lua`, Fakten aus öffentlichem Guide, ungeprüft), Status je Charakter (`charDB.found`, automatisch wenn das Item in der Tasche ist, Rechtsklick manuell), Item-IDs am Fundort gelernt (`db.learned`, neue Taschen-Item-ID im Umkreis eines Fundorts; geratene IDs `TODO(verify)`, `/fbr books check`), Belohnungsstufen über `C_QuestLog.IsQuestFlaggedCompleted` (78150/79536/82208), Wegpunkt `C_Map.SetUserWaypoint` + `C_SuperTrack`, Weltkarten-Marker (Muster wie Gather), `/fbr books [next|librarian|check]` | umgesetzt, ingame ungetestet |
| `MapMarkers` | `ForeverButRetail_MapMarkers` | Mehrere Kartenmarker auf Blizzards Retail-Stecknadel (die in Forever geht: Strg+Klick, Raute mit Entfernung, Nutzer 2026-12-03): jede Stecknadel landet per `USER_WAYPOINT_UPDATED` in `db.markers` (account-weit), der aktive Marker wird an Blizzard übergeben (`C_Map.SetUserWaypoint` + `C_SuperTrack`; eigenes Echo über `pushed` erkannt, Entfernen der Stecknadel löscht den aktiven Marker), beim Erreichen (Abstand einstellbar) automatisch zum nächstgelegenen; Name + Ankunftszeit unter `SuperTrackedFrame.DistanceText` (Annäherungsgeschwindigkeit geglättet); inaktive Marker als nummerierte Ringe auf der Weltkarte (Muster wie Library), alle auf der Minimap, aktiver mit Pfeil am Rand; Liste `/fbr way [x y Name / next / clear]` + Minimap-Knopf | umgesetzt, ingame ungetestet |
| `LayerSwap` | `ForeverButRetail_LayerSwap` | Layer-Wechsel per Gruppeneinladung (Nutzerwunsch 2026-12-07; Layer sind seit dem Hotfix vom 20.11. nicht mehr lesbar). Spricht die Formate der bestehenden Netze, damit Hosts ohne diese Suite gefunden werden (eigener Code, nur das Nachrichtenformat geteilt – Interoperabilität): **LayerSwap** (Präfix `LayerSwap`, Anfrage `inv layer <LS zone not id r3>` per Addon-Flüstern an die `/who`-Treffer der Zone, Antwort `heard` mit Asker, Layer-ID, Zone und Flag h/s/p/o; Layer Anarchy antwortet ebenso) zum Anfragen und Hosten, **Forever Layer Hop** (`FLHNET2`, DR/LQ/LR/WP/CQ) nur als Host. Wechsel erkannt über `UnitPhaseReason(host) == Sharding` → `nil`, danach Gruppe verlassen; Layer-IDs = Zufalls-Token je Epoche, nach dem Wechsel die des Hosts übernommen. `/who` braucht ein Hardware-Event (Klick/Slash). Hosten Opt-in mit Stundenlimit. `/fbr layer [swap/stop/host]` + Minimap | umgesetzt, ingame ungetestet |
| `Chat` | `ForeverButRetail_Chat` | Chat-Komfort wie Retail (je einzeln abschaltbar): Spielernamen in **Klassenfarbe** und **Zeitstempel** über Blizzards eigene CVars `chatClassColorOverride=0` / `showTimestamps` (außerhalb des Kampfes; alter Wert in `db`, beim Abschalten zurück). **Nie den Autor im Filter umschreiben** (wird zum Ziel des Spieler-Links → Flüstern/Einladen kaputt; ein Stempel in arg1 landet hinter „[Name]:“, Review 2026-11-28). **Anklickbare URLs** (eigener `|Hurl:...|h`-Link per `ChatFrameUtil.AddMessageEventFilter`, Klick über `LinkUtil.RegisterLinkHandler("url")` → Kopierfeld, `ns:CreateWindow`). Nichts Geschütztes angefasst | umgesetzt, ingame ungetestet |
| `LFG` | `ForeverButRetail_LFG` | Gruppensuche-Filter im Retail-Stil (clean-room, Referenz-Addon „LFG Forever" von Digitl-Alchemyst – kein Code kopiert). **(a) Eigenes Fenster** (`LFG.lua`/`LFGUI.lua`, `/fbr lfg`/`/fbr groupfinder` + Minimap) über die Live-Listen (`C_LFGList.Search`/`GetFilteredSearchResults`/`GetSearchResult*`): Kategorie- + Aktivitäts-Dropdown (`GetAvailableActivityGroups`/`GetActivityGroupInfo`/`GetAvailableActivities`), freier Stufenbereich, **Mehrsprachige Suche** (`db.languages` als Menge `{ deDE = true, enUS = true }` – dieselbe Form wie Retails `GetLanguageSearchFilter`; Standard eigene Sprache + Englisch; `nil` an `Search` = nur Client-Sprache, so sucht Blizzards Vanilla-Browser. Native Leiste: eigener Knopf „Suchen: DE + EN“ sucht mit dieser Menge – **nur eine geschützte Suche je Hardware-Event**, Blizzards Suche im Hook zu wiederholen wird blockiert (BugSack 2026-11-29); serverseitige Wirkung `TODO(verify)`), genauer Rollenbedarf, Alle/Gruppen/Spieler, Sortierung, Einladen/Beitreten/Flüstern. Zone von Solo-Spielern aus `GetSearchResultLeaderInfo().areaName`; nur als Rückfall ein `/who` (`C_FriendList.SendWho`), **eine Abfrage je Klick** auf „Aktual.“. **`C_LFGList.Search` und `SendWho` brauchen ein Hardware-Event** (BugGrabber 2026-11-28: `ADDON_ACTION_BLOCKED` aus Ticker/Event) – nur aus Klick/Slash aufrufen, kein Auto-Refresh. **(b) Native Filterleiste** (`NativeFilters.lua`): baut T/H/D + Stufenbereich direkt in `LFGBrowseFrame` (Vanilla-Style, lädt für camelot) und graut per `hooksecurefunc("LFGBrowseSearchEntry_Update")` nicht passende Zeilen aus (rein kosmetisch, `SetAlpha`; Blizzards `results`/`totalResults` nie verändern, `UpdateResultList` nie aufrufen), teilt denselben `db`-Filterzustand; „Mehr…"-Knopf öffnet das volle Fenster. Reskin der nativen Rahmen bleibt im `Frames`-Modul | umgesetzt, ingame ungetestet |
| `PriceTip` | `ForeverButRetail_PriceTip` | Händler-Verkaufswert, Stapelwert und Anzahl in Taschen im Gegenstands-Tooltip (je einzeln abschaltbar), Geld über `GetMoneyString` | umgesetzt, ingame ungetestet |
| `Waypoint` | `ForeverButRetail_Waypoint` | Retail-ähnlicher Bildschirm-Pfeil zum verfolgten Ziel (`C_SuperTrack`) mit Entfernung und Zielname, zielt zuerst auf Blizzards nächsten Zwischenpunkt (`C_Navigation`); standardmäßig aus (Nutzer 2026-11-29) | umgesetzt, Pfeil ingame bestätigt |

Jedes Modul muss einzeln an-/abschaltbar sein und darf ohne die anderen (außer der Basis) laufen.

## Projektstruktur

```
comfyUi/            # Basis, wird als AddOns\ForeverButRetail ausgeliefert (tools/deploy.ps1)
├── ForeverButRetail.toc
├── Core/            # Init (+ öffentliche API), Module-Registry, Events, DB, Options, RetailArt, SelfTest,
│                    #   ItemDB (geteilte Item-DB aus eigenen Sichtungen, ns:RecordItem/ForEachItem/GetItemData),
│                    #   ItemSeed (statischer Item-Seed aus Nutzer-CSV: ID→Name/Slot/Qualität/ilvl/reqLevel/Quelle)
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
│   ├── ForeverButRetail_Durability/ # Haltbarkeits-/Reparatur-Warnung (Durability.lua): GetInventoryItemDurability über Slots 1–18, Warnung+Ton mit Hysterese, Reparatur-Erinnerung bei MERCHANT_SHOW (GetRepairAllCost/GetCoinTextureString), optionale verschiebbare Anzeige; repariert nie selbst (Merchant)
│   ├── ForeverButRetail_Reputation/ # Rufleiste folgt Rufgewinn (FACTION_STANDING_CHANGED)
│   ├── ForeverButRetail_Statistics/ # Statistik-Fenster (Statistics.lua Erfassung via Events, StatisticsUI.lua Fenster); zählt ab Installation
│   ├── ForeverButRetail_XPView/      # XP-HUD (XPView.lua): EP/Std, Zeit bis Level, EP übrig; eigener Frame, keine Rasten-EP
│   ├── ForeverButRetail_MasterCraft/ # Berufe-Helfer (MasterCraft.lua Daten/Warteschlange/Events, MasterCraftUI.lua Panel); C_TradeSkillUI, nur lesen + CraftRecipe
│   ├── ForeverButRetail_GearAdvisor/ # Upgrade-Berater (GearAdvisor.lua Scoring/Equip/BiS-Lookup + Forever-Loot-Kandidaten via Journal:ForEachRecordedLoot, Marks.lua Taschen-Pfeil, Tooltip.lua, GearAdvisorUI.lua Per-Slot-Fenster+BiS-Detail+Minimap, Data/Weights.lua Gewichte, Data/BiS.lua eigene BiS-Ziele ungeprüft); clean-room, kein fremder Code/Daten
│   ├── ForeverButRetail_MapUtilities/ # Weltkarten-Komfort (MapUtilities.lua Koordinaten + Zonen-Stufen-Provider, MapAdjust.lua Größe/Deckkraft/verschiebbar); MapCanvasDataProvider, Compat-Key worldmap
│   ├── ForeverButRetail_AutoQuest/   # Quests automatisch (AutoQuest.lua, C_GossipInfo + AcceptQuest/CompleteQuest/GetQuestReward); nur Events, kein Blizzard-Override
│   ├── ForeverButRetail_LFG/         # Gruppen-Browser (LFG.lua Suche/Filter/Aktionen über C_LFGList, LFGUI.lua Fenster); clean-room, Referenz „LFG Forever"
│   ├── ForeverButRetail_Chat/        # Chat-Komfort (Chat.lua: Klassenfarben/Zeitstempel/URLs via ChatFrame_AddMessageEventFilter + SetItemRef-Hook, Kopierfeld über ns:CreateWindow)
│   ├── ForeverButRetail_RareScan/    # Seltene-Mob-Melder (RareScan.lua Erfassung/Alarm/Liste + db.sightings, WorldMapPins.lua/MinimapPins.lua eigene Sichtungs-Marker, Muster wie Gather); C_VignetteInfo + C_Map, clean-room
│   ├── ForeverButRetail_AltStock/    # Twink-Bestand (AltStock.lua: Scans Taschen/Bank/Post/angelegt, Tooltip-Zeilen, /fbr alts)
│   ├── ForeverButRetail_Library/     # Bibliotheksbücher (Library.lua Status/Lernen/Wegpunkte, Data/Books.lua Fundorte, LibraryUI.lua Fenster, WorldMapPins.lua)
│   ├── ForeverButRetail_MapMarkers/  # Kartenmarker (MapMarkers.lua Liste/Blizzard-Stecknadel/Ankunft/ETA, WorldMapPins.lua, MinimapPins.lua, MarkersUI.lua Liste)
│   ├── ForeverButRetail_LayerSwap/   # Layer-Wechsel (LayerSwap.lua Anfragen/Hosten/Protokolle LayerSwap+FLH, LayerSwapUI.lua Fenster)
│   ├── ForeverButRetail_InstanceLimit/ # Instanz-Limit (InstanceLimit.lua: Läufe je Stunde, Warnung, /fbr instances)

│   ├── ForeverButRetail_PriceTip/    # Verkaufswert/Stapelwert/Anzahl im Gegenstands-Tooltip (PriceTip.lua)
│   ├── ForeverButRetail_Waypoint/    # Bildschirm-Pfeil zum verfolgten Ziel (Waypoint.lua, Media/Waypoint)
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
  - **Bestätigt 2026-11-23 (BugGrabber):** Schon das **Registrieren** von `COMBAT_LOG_EVENT_UNFILTERED` löst `ADDON_ACTION_FORBIDDEN` (Taint) aus – auch außerhalb PvP, beim Login. Nicht registrieren. Statistics-„Kills"/„Größter Treffer" wurden deshalb entfernt.

### Taint & Combat Lockdown
- **Geschützte Frames** (Aktionsleisten, Unitframes, Gruppen-Frames) nie im Kampf bewegen, skalieren, anzeigen/verstecken oder neu parenten.
- Texturen, Farben und Fonts setzen ist erlaubt – deshalb Reskin statt Rebuild.
- Alles Layout-Relevante nur außerhalb des Kampfes; bei `InCombatLockdown()` auf `PLAYER_REGEN_ENABLED` verschieben.
- Keine Blizzard-Funktionen überschreiben. Nur `hooksecurefunc` bzw. `HookScript` verwenden – und zwar über
  `ns:Hook([tabelle,] name, fn)` / `ns:HookScript(frame, script, fn)` (Core/Init.lua): die laufen über `SafeCall`, ein
  Fehler in unserem Hook landet im Fehlerprotokoll (`/fbr report`) und bricht Blizzards aufrufenden Code nicht ab.
  Ebenso Timer und OnUpdate: `ns:After`/`ns:NewTicker` statt `C_Timer.After`/`NewTicker`, `ns:SetScript(frame, "OnUpdate", fn)`
  statt `frame:SetScript` (ein fehlerhaftes OnUpdate stoppt sich, statt jeden Frame denselben Fehler zu werfen).
- Keine globalen Blizzard-Tabellen verändern.
- **Weltkarte nicht unnötig anfassen** (BugGrabber 2026-12-02): `SetScale`/`SetPoint`/`PlayerMovementFrameFader.AddDeferredFrame` auf `WorldMapFrame` aus Addon-Code machen Blizzards Karten-Refresh unsauber (Taint) – öffnet man die Karte danach im Kampf, wird `SetPassThroughButtons` der Quest-Pins blockiert. Nur ändern, wenn der Nutzer vom Standard abweicht, nie im Kampf (MapAdjust).
- Verbotene (forbidden) Frames beim Durchlaufen von `GetChildren` überspringen (`frame:IsForbidden()`), z.B. im Handelsfenster.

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
- 9 neue Dungeons: Hall of Thanes 13–18, Ruinen von Lordaeron 15–22 (Instanz 2999, nicht instanziert über Unterstadt), Excavation Site: Wetlands 26–31 (Instanz 2998, dt. „Ausgrabungsstätte: Sumpfland", Dump 2026-11-22), City of Dalaran 28–33, The Drowned City 35–40, Krol'dok Stronghold 40–45, Alcaz Prison 48–53, Blackmaw Hold 55–60, Shaper's Terrace 58–60. In `Data/Dungeons.lua` als „ungeprüft“ (Fakten aus öffentlichen Guides, nur wo ≥ 2 Quellen oder der Client-Dump übereinstimmen; Nutzer-Entscheidung 2026-11-09). Fakten in eigenen Worten übernehmen, keine Loot-Datenbanken kopieren; Instanz-/NPC-IDs aus `discovered` nachtragen.
- Atlas-Namen sind teils umgemalt (Retail-Name, Classic-Bild); Retail-Grafik daher per Datei-ID aus `Data/RetailAtlas.lua`.
  Nicht jede Datei-ID daraus liegt im Forever-Client: `npe_arrowup` (1065418) zeichnete unsichtbar (2026-11-30) – neue Retail-Grafik erst ingame prüfen, sonst eigene Textur (`tools/make-textures.ps1`).
- Spieltyp `camelot`: Blizzard-Addons/-Dateien nur für `standard`/`mainline` fehlen ggf. (z.B. Encounter Journal). **Gruppensuche:** der moderne `Blizzard_GroupFinder` ist für camelot ausgeschlossen (`ExcludeLoadGameType: camelot`), aber `Blizzard_GroupFinder_VanillaStyle` lädt (`AllowLoadGameType: classic, camelot`) – das „Auge"/`LFGParentFrame` (Reiter Eintrag/Durchsuchen/Wer-Liste) auf voller `C_LFGList`-API (`GetFilteredSearchResults`, `GetSearchResultInfo`, `CreateListing`, Einladen/Flüstern). Keine Bewerber-Queue wie Retail. Reskin über `Modules/Frames/Windows.lua` (LoadOnDemand), Selbsttest-Schlüssel `groupFinder`. Ob es in Forever real lädt: ingame prüfen (TOC erlaubt ≠ funktioniert).
- **Globales `GetItemInfo` fehlt** (ingame bestätigt 2026-11-23: „attempt to call a nil value"). Blizzard nutzt nur noch
  `C_Item.GetItemInfo`. Analog sind viele Item-Globals nach `C_Item` gewandert (`GetItemCount`, `GetItemStats`,
  `GetItemInfoInstant`, `GetDetailedItemLevelInfo`). Immer `C_Item.*` nehmen (oder Datei-Alias
  `local GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo`). `GetInventoryItemLink/ID/Texture` und
  `GetInventorySlotInfo` sind dagegen noch global.
  **Korrektur 2026-12-07 (blizzard-ui 1.60.1.71309):** `GetInventorySlotInfo` gibt es nur noch als
  `C_PaperDollInfo.GetInventorySlotInfo` (Blizzards eigener Code nutzt nur diese Form), `GetCoinTextureString` nur als
  `C_CurrencyInfo.GetCoinTextureString` – für Geldbeträge `GetMoneyString(copper, true)` (SharedXML) nehmen.
  `MAX_PLAYER_LEVEL` fehlt (nur Classic-/Cata-Konstanten), `GetMaxPlayerLevel()` nehmen. Der Simulator meldet solche
  Globals als Fehler; undokumentierte C-Funktionen, die Blizzards eigener Forever-Code aufruft (z. B.
  `C_LFGList.GetAvailableCategories`), stehen mit Begründung in `tools/sim/allow.lua` (gilt auch für luacheck).
- **`GetRealmName()` liefert in Forever `""`** (SavedVariables 2026-12-01, Realm-Ordner im WTF heißt nur „93“). Charakter-Schlüssel nie blind als `Name-Realm` bauen; ohne Realm nur den Namen nehmen (AltStock) – dafür `ns:GetCharacterKey()`.
- Karten-APIs: `C_Map.GetMapLevels(uiMapID)` (Stufenbereich je Zone), `GetMapRectOnMap`, `GetMapChildrenInfo`, `GetPlayerMapPosition`, `GetMapInfoAtPosition` sind vorhanden; `WorldMapFrame` nutzt den `MapCanvasDataProviderMixin` (Daten anhängen via `AddDataProvider`, nicht Blizzard-Funktionen hooken). Ob `GetMapLevels` in Forever echte Werte liefert: ingame prüfen (MapUtilities).
- Berufe: die **moderne** Retail-Oberfläche lädt (anders als das Encounter Journal) für camelot – `Blizzard_Professions\Camelot\*` mit `[AllowLoadGameType camelot]`, `ProfessionsFrame` und die volle `C_TradeSkillUI`-API (`GetFilteredRecipeIDs`, `GetRecipeInfo`, `GetRecipeSchematic`, `GetCraftableCount`, `CraftRecipe`). Das alte Classic-`TradeSkillFrame`/`GetTradeSkillInfo` gibt es **nicht**. (MasterCraft; ingame noch zu bestätigen.)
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
- **Ingame-Testsession:** `/fbr test` (Entwicklermodus) – Checkliste mit Ja/Nein/Notiz, Antworten in
  `ForeverButRetailDB.testSession`; Auswertung `tools/read-testsession.sh <SavedVariables/ForeverButRetail.lua>` (mit Fehlerprotokoll; allein
  `tools/read-report.sh`).
  Neue Erweiterung → Stichprobenpunkt in `Core/TestSessionData.lua` und `docs/testsession-checkliste.md` (der Simulator
  meldet Module ohne Testpunkt).
- Jede Änderung im Ergebnis mit kurzer Test-Anleitung abschließen (was ingame prüfen, welcher Slash-Command).

## Arbeitsweise für Agents

1. Vor größeren Änderungen kurzen Plan zeigen und auf OK warten.
2. Ein Modul pro Aufgabe. Keine Änderungen in fremden Modulen ohne Grund.
3. API-Annahmen immer gegen `blizzard-ui/` prüfen, nie aus dem Gedächtnis raten.
4. Lieber nachfragen als Features erfinden.
5. **Selbst-Review vor jedem Deploy/Commit** (Nutzer-Wunsch 2026-11-07):
   - Auf Linux (claude-box): `tools/sim/lint.sh`, `tools/sim/run.sh` und `tools/package.sh --check` (siehe CLAUDE.md „Verify“).
   - `pwsh -File tools\lint.ps1` ausführen. Es prüft Lua-Syntax (`tools/lua-syntax.js`, braucht node; fängt z.B.
     ein gerades `"` hinter `„` in deutschen Texten), Tabs, Datei-Kopf, versehentliche Globals,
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
   Modul-Hinweise bzw. „Forever ≠ Classic” im selben Commit aktualisieren. Jeder neue Agent startet mit dieser Datei.
8. **UX/UI und Testbarkeit immer mitdenken** (Nutzer-Wunsch 2026-11-23, „es ist halt n Game”): Jedes Feature auf
   Bedienkomfort und Optik auslegen – eigene Fenster über den gemeinsamen Helfer `ns:CreateWindow`/`ns:AddWindowSection`
   (einheitlicher Look), mit Icon, klaren Abschnitten, Minimap-Zugang (`ns:SetMinimapButtonShown`) und sinnvollen
   Standardwerten; riskante/überraschende Automatik standardmäßig vorsichtig (Opt-in). **Immer optimieren** (Code und UX)
   und jede Änderung mit konkreter **Test-Anleitung** abschließen (was ingame prüfen, welcher Slash). Optik-Änderungen, die
   Layouts verrücken können, nicht blind ausliefern, wenn der Nutzer gerade nicht prüfen kann – sicher/additiv bauen oder
   bis zur Sichtprüfung zurückstellen.
