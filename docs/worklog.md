# Worklog – ForeverButRetail

Laufendes Entwicklungs-Log (neueste zuerst). Entscheidungen/Architektur gehören weiter in **AGENTS.md**,
Modul-Fortschritt in **progress.md**, offene Punkte in **TODO.md** – hier steht *was wann gemacht wurde*
und *warum*, damit nach `/clear` nachvollziehbar bleibt, wie der Stand entstand.

## 2026-11-24

- **GearAdvisor: Ziel-Auswahl (Klasse/Spec/Stufe)** – Kernwunsch: Ausrüstung für einen *anderen* Charakter
  bewerten, ohne umzuloggen (z.B. Stoff fürs Schneidern für den Warlock, während man auf dem Magier ist).
  Neuer Eval-Kontext in `GearAdvisor` (`GetEvalContext`/`SetEvalTarget`/`ResetEval`/`EvalIsPlayer`,
  `SpecsForClass`); `GetWeights`/`CanUseArmor`/Kandidaten rechnen für das gewählte Ziel. Fenster-Leiste
  `◄ Klasse ► · ◄ Spec ► · − Stufe N + · Ich`. Bei Alt-Ziel werden Taschen-Pfeile und „Bestes anlegen"
  gesperrt (`EvalIsPlayer`-Guards in Marks + EquipBestFromBags).
- **3 neue Bugs (BugSack) gefixt:** `Locales.lua`-Syntaxfehler (deutsche `„Ich"` mit geradem `"` beendete den
  String → ganze Locale lud nicht; auf `'Ich'` umgestellt); `GameTooltip:SetText(..., true)` – `true` an
  Alpha-Position statt wrap (→ `(..., 1, 1, 1, 1, true)`); **Taint `SetPropagateKeyboardInput`** in
  `Core/Window.lua` – Keyboard-Capture auf **`UISpecialFrames`** umgestellt (benannte Fenster, taint-freies
  ESC, gilt für alle FBR-Fenster).
- **Caster-BiS stark erweitert** (eigene Kuratierung; Fremddaten weiter NICHT kopiert – Nutzer wollte „klonen",
  abgelehnt, stattdessen eigene Daten + Layout): Magier + Hexer je 21 Einträge/16 Slots mit bekannten Classic-
  Items (Magisters-Set, Hypnotische Klinge, Stab von Jordan, Traumgewebe; Hexer + Schattengewebe). Ungeprüft,
  ohne IDs.
- **Offen (nächster Schritt):** Zwei-Spalten-Layout wie ForeverLevelingBiS (Slots links, Quellen-Gruppen rechts
  mit Diff+Score). Erst nach Sichtprüfung der obigen Fixes, um nicht blind auf Ungeprüftem zu stapeln.

## 2026-11-23

- **Testschuld-Schleife mit BugGrabber/BugSack** (Nutzer hat die zwei Fehler-Addons installiert; ich lese das Log,
  fixe reihum). Funde aus dem BugSack-Log:
  - **Statistics-Syntaxfehler** (`Statistics.lua:70 unexpected symbol near '}'`, eine `}` zu viel am `honorKills`-
    Eintrag) – das ganze Modul lud nicht (plus Folgefehler `StatisticsUI:72 'Statistics' nil`). Behoben.
  - **Taint: `ADDON_ACTION_FORBIDDEN` beim Registrieren von `COMBAT_LOG_EVENT_UNFILTERED`** (Statistics, beim Login).
    Forever sperrt den Kampflog – schon das Registrieren taintet. Kampflog-Pfad komplett entfernt (OnCombatLog,
    OnPetChanged, `combat`-Option/-Default, Stats „Kills"/„Größter Treffer" + deren Locale-Keys). In AGENTS.md
    („Forever ≠ Classic") als bestätigt notiert.
  - **2× `GetAtlasInfo(nil)`-Guard** (`Core/RetailArt.lua` `UsesSameFileAsRetail`, `Frames/Minimap.lua`
    `HasClientAtlas`) – kam vom Fenster-Skinning einer Blizzard-Scrollbar. Noch zu bestätigen, ob damit weg.
  - BugGrabber behält Fehler über Sessions – „BugSack rot" ≠ immer neu. Fehler sind per `session` getaggt;
    aktuelle Session über `BugGrabberDB.session` lesen, Alt-Fehler per `/bugsack clear` trennen.
- **GearAdvisor: Kandidaten-Tooltips** (Nutzer: „bei beste ausruestung will ich den tooltip sehen"). Detail-Zeilen
  sind jetzt Buttons: echter Item-Tooltip für gescannte Drops (mit ID), Info-Tooltip für Hand-Ziele ohne ID, Hover-
  Highlight.
- **GearAdvisor: farbige Slot-Einordnung** (Nutzer: anderes Addon zeigt Einordnung, meins „garkeine"). Pro Slot der
  Score farbig nach Verhältnis zum Besten für den Slot (🟠 Top / 🟣 stark / 🔵 ok / ⚪ schwach), leere Slots rot,
  Legende unter dem Balken. Slot-Referenz = equipped + bester Taschen-Upgrade + Forever-Kandidaten (keine Endgame-BiS-DB nötig).

- **GearAdvisor: volle Datensätze je Klasse/Skillung** (Nutzer: „baller den ganzen gear stuff rein und die
  skillungen"). Drei Bausteine:
  - `Data/Weights.lua`: `SPEC_WEIGHTS` jetzt für **alle 9 Klassen × Specs** (vorher nur Krieger) – Heal
    (int/sp/spi/mp5), Tank (sta/def/dodge/parry/block/armor), Melee (agi|str/ap/crit/hit), Caster
    (int/sp/crit/hit/haste). Überschreibt `RAW_WEIGHTS` je dominantem Talentbaum (`Talents:GetSpec`), Score-Cache
    leert bei Spec-Wechsel. Eigene Werte, keine Fremddaten. Keys = `Core SPEC_KEYS`.
  - `Data/BiS.lua`: BiS für alle 9 Klassen (vorher 3). Generische Slot-Beschreibungen + nur ikonische Classic-
    **Waffen** namentlich (Krieger), Rest füllt der Live-Scanner. Rollen-divergente Teile per `spec`-Tag
    (Tank/Heal/DPS), ungetaggt = alle Specs. Alles ungeprüft, ohne IDs, eigene Worte – **nichts** aus fremden
    Addons kopiert.
  - Slot-Normalisierung `NormalizeSlot` in `GetBiSForSlot`: `INVTYPE_ROBE→CHEST`,
    `2HWEAPON/SHIELD/HOLDABLE/WEAPONMAINHAND/OFFHAND→WEAPON`, `RANGEDRIGHT/THROWN/RELIC→RANGED`. Behebt den
    latenten Bug, dass Roben/Zweihänder/Schilde/Off-Hands keine UI-Zeile matchten (vorher wurde z.B. die
    Magier-HOLDABLE-Zeile nie gezeigt).
  - Spec-Name steht grau neben dem Gear-Score. check-bis: 9 Klassen/0 Hinweise, Lint 0 Fehler.

- **Wurzel-Fix: globales `GetItemInfo` fehlt in Forever** (Selbsttest-Errorlog: `MasterCraft.lua:82: attempt to call
  a nil value`). Blizzard nutzt nur noch `C_Item.GetItemInfo`. Betroffen MasterCraft + GearAdvisor (deshalb war das
  GearAdvisor-Fenster leer: `ScanBagUpgrades`→`GetItemInfo(link)` warf → `RefreshSlots` brach ab – **nicht** „secret
  links", meine erste Vermutung war falsch). Fix: Datei-Alias `local GetItemInfo = (C_Item and C_Item.GetItemInfo) or
  GetItemInfo` in den 3 Dateien. In AGENTS.md („Forever ≠ Classic") notiert.
- **GearAdvisor-Fenster robuster** (bleibt sinnvoll): Anzeige über itemID statt evtl. langem Link, Tooltip via
  `SetInventoryItem`; `RefreshSlots` pro Zeile `ns:SafeCall`, `ScanBagUpgrades` in `pcall`; erster Slot vorgewählt,
  damit die BiS-Liste sofort sichtbar ist.
- **Buff-Restzeiten** (Nutzer: „sehe meine Buffs nicht vernünftig", World-Buff schwer zu finden): FBR rührt den
  BuffFrame nicht an; Ursache = Lesbarkeit. Fix im Setup-Komfort-CVar-Satz: `buffDurations = 1` (BuffFrame.lua liest
  ihn, camelot lädt BuffFrame). Jeder Buff zeigt nun Restzeit → langlebige/World-Buffs sofort erkennbar.
  `CVAR_VERSION` 1→2, damit der Wert einmal je Account kommt; gesichert/rückgängig wie die anderen Komfort-CVars.

- **BiS Forever-nativ** (Weg 1, Nutzer „ja"): GearAdvisor leitet Slot-Kandidaten aus dem **tatsächlich
  erfassten** Forever-Dungeon-Loot ab. Neuer öffentlicher Getter `Journal:ForEachRecordedLoot(cb)` (liest nur
  `db.loot`, keine Internals-Kopplung); GearAdvisor `GetDiscoveredCandidates(slotName, level)` filtert per
  `ItemFitsSlot` (inkl. 2H/Waffe/Schild), scored, Top 5; im Slot-Detail **vor** den Hand-Einträgen. Degradiert
  sauber ohne Journal. „Client-Dumps schlagen Handdaten" – echte Forever-Items statt Classic-Raten.
- **BiS-Daten: Mage-Start + Check-Tool** (Nutzer: „mage zuerst"). `Data/BiS.lua` um 6 Mage-Einträge ergänzt
  (Kopf/Brust/Beine/Nebenhand/Waffe/Finger, früh), **alles ungeprüft, name-basiert ohne IDs** (Classic-Stand,
  Forever kann abweichen – keine geratenen IDs). Neues **`tools/check-bis.ps1`** prüft die Daten statisch
  (Abdeckung je Klasse/Slot, mit-ID vs. nur-Name, unbekannte slot/source, fehlende Felder) – ohne Spiel.
  Lauf: MAGE 6 Einträge, 0 Hinweise. Echte Items/IDs folgen aus Forever-Quellen (Journal-Loot, Guides mit ≥2 Quellen).
- **GearAdvisor → Per-Slot-Ansicht + BiS-Gerüst** (Nutzer-Screenshot von „Forever Leveling BiS" als Vorbild – aber
  **nichts kopiert**, eigenes Layout/eigene Daten): Fenster umgebaut auf 17 Slot-Zeilen (angelegtes Teil + Score +
  Upgrade-Pfeil), Klick → BiS-Detail je Slot aus neuer **`Data/BiS.lua`** (Schema + `GetBiSForSlot`, Quelle-Tags
  Quest/Dungeon/Hergestellt/BoE/Händler). Seed absichtlich winzig/„ungeprüft" – die kuratierten Items aus dem Screenshot
  sind deren Daten und wurden NICHT übernommen; eigene Kuration folgt mit Quellen. Fix vor Deploy: `SetTextColor` bekam
  versehentlich den Hex-String als Alpha.
- **Sichere Optimierungen** (verhaltensneutral, ohne Sichtprüfung freigegeben): `Core/RetailArt.lua`
  `ForEachTexture` ohne `{ GetRegions() }`-Tabelle (neuer `CallEach`/`select`-Helfer) – spart eine Allokation je Frame
  bei jedem Retailize/Restore; `_Gather/ZoneInfo.lua` `MatchRecorded` je Node-Name memoisiert (Kontinent-Hover pollte alle
  0,1 s linear). `Events.lua`-Micro-Opt bewusst gelassen (korrekter Both-Ways-Fall > Mini-Ersparnis).
- **Fenster-Metallrahmen** zurückgestellt (Nutzer konnte nicht prüfen): nur sichere Gold-Trennlinie unter die Titelleiste
  via `ns:CreateWindow`. Echter Metallrahmen = Template-Wechsel, braucht Sichtprüfung.
- **Anleitung** erweitert: AGENTS.md „Arbeitsweise" Punkt 8 (UX/UI + Testbarkeit immer mitdenken, layout-riskante Optik
  nicht blind ausliefern). Als Memory gesichert.
- **Gemeinsamer Fenster-Stil** (`Core/Window.lua`, neue öffentliche API `ns:CreateWindow`/`ns:AddWindowSection`):
  zentralisiert Titel, Portrait-Icon, Schließen, ESC, Drag, Strata – auf demselben Template
  (`BasicFrameTemplateWithInset`), damit bestehende Inhalts-Layouts gültig bleiben. **Statistics, MasterCraft,
  GearAdvisor** darauf umgestellt (Boilerplate raus, Icon rein). Journal folgt. Echter Metallrahmen (PortraitFrame +
  RetailizeFrame+NineSlice) bewusst noch offen – braucht Sichtprüfung. Neues Core-File in der TOC nach MinimapButton.
- **MasterCraft-Politur** (Nutzer: „bisschen geiler"): **Fortschrittsbalken** in der Warteschlange (StatusBar,
  X/Y der laufenden Charge, aus `self.current.total/remaining`), eigener **Minimap-Button** (Basis-API,
  Option + Winkel in db), Reagenzien-Icons waren schon da. Höhe des Panels leicht erhöht für den Balken.
- Addon-Aufräumen besprochen: GearAdvisor vs. ForeverLevelingBiS/Pawn – Nutzer will GearAdvisor behalten,
  ForeverLevelingBiS abschalten. EnhanceQoL überschneidet FBR in vielen Bereichen (Vendor/Tooltip/UnitFrames/
  Bags/Skinner/Mover) – FBR tritt dort **nicht** automatisch zurück (nicht in Compat gelistet).

## 2026-11-22

### Neue Erweiterungen
- **MasterCraft** (`_MasterCraft`) – Berufe-Helfer am `ProfessionsFrame`: Reagenzien hast/brauchst
  (Tasche+Bank), Rezept-Suche/„nur herstellbar", Craft-Warteschlange. API bestätigt: moderne
  `C_TradeSkillUI` + `ProfessionsFrame` laden für camelot (anders als Encounter Journal). Review: 2 Funde
  behoben (Checkbox-Label nil-Schutz, Klick-Clobber laufender Charge).
- **GearAdvisor** (`_GearAdvisor`) – clean-room Nachbau des proprietären „Forever Leveling BiS"
  (All Rights Reserved → nur Idee, eigener Code/eigene Gewichte). Scoring via `C_Item.GetItemStats`,
  grüner Taschen-Pfeil, Tooltip-Upgrade-Zeile, „Bestes aus Taschen anlegen". Review: 4 Funde behoben
  (Zwei-Slot-Empty-Upgrade, Equip-Best pro Slot, Tooltip-IsEquipped per itemID, Score-Cache).
- **MapUtilities** (`_MapUtilities`) – Weltkarten-Koordinaten, Zonen-Stufen je Zone (`C_Map.GetMapLevels`,
  keine Handdaten!), anpassbare Karte (Scale/Alpha/verschiebbar). Neuer Compat-Key `worldmap`. Review:
  3 Funde behoben (Default-Anker wiederherstellen, kein Frame-Drag-Fallback, `enabled`-Guard).

### Daten
- **Dungeons**: `discovered`-Dump vom Spielen eingepflegt – Ruinen von Lordaeron (Instanz 2999) war schon
  da; Ausgrabungsstätte: Sumpfland bekam `instanceID = 2998` + deutsche Boss-Namen (Salzrücken,
  Schemenzahn, Reliktwächter) + deutschen Zonennamen. Verschmilzt jetzt statt als „Neu entdeckt"-Dublette.

### Wartung
- **Suite-weiter Review** (3 Agenten: Basis, Erweiterungen A/B). Behoben: `PLAYER_DEAD` war Unit-Event →
  Tode wurden nie gezählt (HIGH); Reputation nil-Vergleich bei ehrfürchtig (MED); Trainer `ScrollBox`-Guard;
  `C_CVar`-Guards (Merchant/Frames); Combat-Log-Optimierung (keine Tabellen-Allokation pro Event,
  GUIDs gecacht). 2 gemeldete „Bugs" als Fehlalarm verworfen (Quests ConnectSteps, Gather Minimap).
- **CLAUDE.md** verbessert (Standard-Header, Verweis auf AGENTS.md als Single Source of Truth).
- **blizzard-ui** auf 1.60.1.71037 aktualisiert; `docs/api-check.md` um Berufe-/Item-/Karten-APIs ergänzt.
- **docs/TODO.md** + **docs/worklog.md** + **docs/features.md** angelegt.

- **AutoQuest** (`_AutoQuest`) – Quests automatisch annehmen/abgeben, einzelne Gossip-Option, Mehrfach-
  Questgeber; `C_GossipInfo` + Quest-Globals. Standard vorsichtig (nur annehmen an), Umschalt = Stopp,
  Belohnungswahl bleibt beim Spieler. Review: 2 Funde behoben (Endlosschleifen-Schutz bei Einzel-Gossip,
  `ipairs(... or {})`).

### UX/UI
- **GearAdvisor-Fenster** (`GearAdvisorUI.lua`) nachgerüstet (Nutzer: „sollte eine Ansicht haben"):
  Gear-Score-Headline + Liste der Taschen-Upgrades (Icon, Qualitätsfarbe, +%), Klick legt an, Hover-Tooltip,
  „Bestes anlegen"/„Aktualisieren". **Minimap-Button** (Basis-API `SetMinimapButtonShown`). `/fbr gear` öffnet
  jetzt das Fenster (vorher = direkt anlegen). `ScanBagUpgrades` als gemeinsamer Scan für Fenster + Equip-Best.

### In Arbeit
- UX-Politur weiter (TODO 1b): MasterCraft hübscher, einheitlicher Fenster-Stil. Dann Roadmap:
  SuperTrack-Pfeil, Tooltip-Werte, Chat-Komfort.
