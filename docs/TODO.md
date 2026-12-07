# TODO / Roadmap – ForeverButRetail

Priorisierte Liste für „so viel Retail-Komfort wie möglich in Forever". Fortschritt der **bestehenden**
Module steht in [progress.md](progress.md); hier geht es um **neue** Erweiterungen, Optimierungen und
Testschuld. Erledigtes wandert nach unten (## Erledigt) oder in den [worklog.md](worklog.md).

Legende: 🟢 klein/sicher · 🟡 mittel · 🔴 groß/heikel · ⚠️ Taint/Combat-Risiko · 📜 braucht Handdaten

## 1. Neue Erweiterungen (Retail-Komfort) – nach Nutzen sortiert

- [x] 🟡 **AutoQuest** (`_AutoQuest`) – annehmen/abgeben, Gossip-Option, Mehrfach-Questgeber, Umschalt=Stopp.
      Gebaut 2026-11-22 (Standard „vorsichtig": nur annehmen an). Ingame-Test offen.
- [x] 🟡 **SuperTrack-Pfeil** (`_Waypoint`) – Retail-Richtungspfeil zum verfolgten Ziel/Pin. Gebaut 2026-11-28
      (nutzt Blizzards `Blizzard_QuestNavigation`/`C_Navigation.GetFrame` + User-Wegpunkt-Fallback). Ingame offen:
      ob `C_Navigation.GetFrame()` in Forever ein Frame liefert (TODO(verify) im Code).
- [x] 🟢 **Tooltip-Werte** (`_PriceTip`) – Verkaufswert + Stapelwert + „Taschen: n" im Item-Tooltip. Gebaut 2026-11-28
      (`TooltipDataProcessor`, `C_Item.GetItemInfo` sellPrice, `GetCoinTextureString`). Ingame ungetestet.
- [x] 🟡 **Chat-Komfort** (`_Chat`) – Klassenfarben (GUID→`GetPlayerInfoByGUID`), Zeitstempel, anklickbare URLs
      (Kopierfeld). Gebaut 2026-11-28 (`ChatFrame_AddMessageEventFilter` + `SetItemRef`-Hook). Ingame ungetestet.
- [ ] 🟡 **Objective-Tracker Retail-Look** – Questverfolgung mit Fortschrittsbalken, Klick-zum-Verfolgen,
      Auto-Verfolgen in der Nähe. Überschneidet `_Quests` → dort einbauen statt neues Addon.
- [x] 🟢 **Durability/Repair-Warnung** (`_Durability`) – Gebaut 2026-11-28: Gesamt-Haltbarkeit über Slots, einmalige
      Warnung+Ton unter Schwelle (Hysterese), Reparatur-Erinnerung mit Kosten am Händler, optionale %-Anzeige. Ingame ungetestet.
- [x] 🟡 **XP-HUD / „Zeit bis Level"** (`_XPView`) – Gebaut 2026-11-28: EP/Std, Zeit bis Level, EP übrig, grob Kills/Quests bis Level;
      verschiebbares HUD, `/fbr xp`. Rasten-EP bewusst nicht gebaut (Forever nativ). Ingame ungetestet.
- [ ] 🟡 **Farm-HUD** (`_FarmHUD`, aus Wunschliste) – Items/Std, Gold/Std, Session-Tracker. Scope offen.
- [ ] 🔴 **Leveling-Planer** (`_LevelPlanner`, aus Wunschliste) – Route/Zonen-Reihenfolge; Scope offen,
      📜 ggf. Handdaten. Erst nach AutoQuest + SuperTrack sinnvoll.
- [ ] 🟡 **In-Game-Aktivitätslog** – zentrale `ns:Log(kategorie, text)`-API in Core, Module melden
      „verkauft", „Quest angenommen", „Upgrade angelegt"; Anzeige `/fbr log`. Bindet die Module zusammen.
- [ ] 🟢 **Bag-Cleanup** (`_Bags`-Erweiterung) – Sortieren/Stapeln per Knopf. Überschneidet Frames-Taschen.
- [ ] 🔴 ⚠️ **Nameplate-Komfort** – Quest-Mobs hervorheben, Cast-Info. Nameplates sind heikel (Taint/PvP).
      Nur, wenn Forever es zulässt; erst API klären.

## 1b. UX/UI-Politur (Nutzer-Wunsch 2026-11-22: „es ist halt n Game", viel Wert auf UX/UI)

- [x] 🟡 **GearAdvisor-Fenster + Minimap-Icon** – Gear-Score + Upgrade-Liste (Klick zum Anlegen). Gebaut 2026-11-22.
- [x] 🟡 **MasterCraft hübscher** – Reagenzien-Icons (schon da), **Fortschrittsbalken** in der Warteschlange,
      **Minimap-Button**, gold-Abschnitte. Gebaut 2026-11-23. (Offen: Retail-Metallrahmen statt Basic-Template.)
- [~] 🟢 **Einheitlicher Fenster-Stil** – `ns:CreateWindow`/`ns:AddWindowSection` in Core (`Core/Window.lua`),
      Titel/Icon/Schließen/ESC/Drag zentral. Statistics/MasterCraft/GearAdvisor umgestellt (2026-11-23).
      Offen: Journal auch umstellen; echter Retail-**Metallrahmen** (Template-Wechsel auf PortraitFrame + RetailizeFrame+NineSlice,
      braucht Sichtprüfung).
- [x] 🟢 **Minimap-Buttons sammeln** – Sammel-Hub-Button mit Popup-Menü aller FBR-Minimap-Buttons. Gebaut 2026-11-28
      (`Core/MinimapButton.lua`, Option „Minimap-Buttons sammeln" in Allgemein, `ns:SetMinimapCollect`). Ingame ungetestet.
- [ ] 🟢 **Options-Feinschliff** – Icons/Trenner in den Modulseiten, „Alles an/aus"-Schnellschalter.

## 2. Optimierungen (aus den Suite-Reviews 2026-11-22, bewusst zurückgestellt)

- [~] 🟢 `Core/RetailArt.lua`: `{ frame:GetRegions() }` je Frame → alloc-freier `CallEach`/`select` (2026-11-23).
      Offen: die `{ GetChildren() }`-Rekursion bleibt (ohne Pro-Frame-Closure nicht sinnvoll umbaubar); `SelfTest` läuft
      nur beim Login, nicht optimiert.
- [x] 🟢 `_Talents`: `ScanTree` pro Frame gecacht (`GetTime()`-Gate, 2026-11-28) – Refresh+Tooltip+Click teilen einen Scan.
- [x] 🟢 `_Gather/ZoneInfo.lua`: `MatchRecorded` je Node-Name memoisiert (2026-11-23).
- [x] 🟢 `Core/Events.lua`: `UnregisterEvent` returnt früh bei Unit-Events (keine überflüssige `handlersByEvent`-Suche, 2026-11-28).
- [x] 🟢 `_MapUtilities`: Zonen-Labels bei `OnCanvasScaleChanged` nur noch umplatziert (Koords am Label gespeichert, keine `C_Map`-Abfragen, 2026-11-28).

## 2b. BiS-Daten kuratieren (GearAdvisor, laufend)

- [~] Gerüst + Per-Slot-Fenster + `tools/check-bis.ps1` stehen (2026-11-23). **Mage angefangen** (6 Einträge, ungeprüft,
      name-basiert). 📜 Echte Items/IDs fehlen noch.
- [x] 📜 **Mage AoE-Set** (25–35) mit echten Forever-IDs/req_levels aus Nutzer-`item_db.csv` kuratiert (2026-11-28), BoE grün markiert.
- [x] 🟡 **Massenimport Item-DB** (2026-11-28): `Core/ItemSeed.lua` (528 Items aus `item_db.csv`: ID→Name/Slot/Qualität/ilvl/reqLevel/Quelle),
      von `Core/ItemDB.lua` über ForEachItem/GetItemData genutzt + Cache-Vorwärmen. GearAdvisor bewertet so Items pro Slot/Level **vor** dem Looten.
      Lücke: 55–60 (Endgame) kaum abgedeckt (CSV endet ~54) – füllt sich via AH-Scan/Loot selbst.
- [x] 📜 **Quest-Belohnungen** (2026-11-28): `Core/QuestRewardSeed.lua` (153 Quests→Reward-IDs aus `quest_db.csv`) + GearAdvisor-Upgrade-Marker
      am Quest-Fenster (`QuestRewards.lua`, `hooksecurefunc("QuestInfo_ShowRewards")`, grüner Pfeil + Score-Delta auf besseren Wahlbelohnungen). Ingame ungetestet.
- [x] 🟡 **BiS-Kandidaten aus Forever-Play** gebaut (2026-11-23): GearAdvisor liest `Journal:ForEachRecordedLoot`
      (erfasster Dungeon-Loot), scored, zeigt Top-Kandidaten je Slot **vor** den Handdaten. Wächst automatisch,
      je mehr du in Forever lootest. Offen: auch Quest-Belohnungen/Drops erfassen (GearAdvisor-eigener Scanner).
- [ ] 📜 Weitere Klassen (Handdaten) nach Bedarf – aber die Forever-Loot-Ableitung ist der Hauptweg.

## 3. Testschuld zuerst (Projektregel 6)

Ingame prüfen (Nutzer spielt = Test; `tools\read-selftest.ps1`): **MasterCraft** (Berufe-Panel,
Warteschlange, Auto-Weiterlauf von `CraftRecipe`), **GearAdvisor** (`GetItemStats`-Keys in Forever echt?
Pfeile/Scores plausibel?), **MapUtilities** (`GetMapLevels` liefert Werte?), **Statistics** (Tode zählen
jetzt), **Reputation/Merchant/Trainer** (Fixes). Dazu die vielen `[~]` aus progress.md.

## Erledigt (Auszug, Details im worklog)

- [x] MasterCraft, GearAdvisor, MapUtilities gebaut (clean-room, review-geprüft, deployt)
- [x] Dungeon-Daten aus `discovered`-Dump (Ruinen von Lordaeron 2999, Ausgrabungsstätte 2998)
- [x] Suite-weiter Bug-/Opt-Review + Fixes (PLAYER_DEAD, Reputation-nil, C_CVar-Guards, Combat-Log-Opt)
- [x] CLAUDE.md-Init verbessert, `blizzard-ui` auf 1.60.1.71037 aktualisiert
