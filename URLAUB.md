# Urlaub 2026-12-04 – 2026-12-07: Einstellungen & Einrichtung polieren

Branch `claude/urlaub-20261204`, ein Draft-PR am Ende. Spätere Läufe lesen diese Datei zuerst.

## Ziel

Release-Feinschliff aus [docs/release.md](docs/release.md) Punkte **10** (einheitliche Begriffe, Hilfetexte in den Optionen)
und **11** (Zurücksetzen) – plus die nötige Absicherung im Simulator, damit nichts davon ingame zuerst kaputtgeht.
Nach dem Vorhaben soll ein neuer Nutzer ohne Erklärung durch Einrichtung und Optionen kommen: jede Option hat einen
verständlichen Hilfetext, Begriffe sind in beiden Sprachen einheitlich, `/fbr help` zeigt alle Befehle, und jede
Einstellung lässt sich gefahrlos auf den Standard zurücksetzen – ohne gesammelte Daten (Sammelorte, Flugzeiten,
Journal-Funde) zu verlieren.

## Warum dieses Vorhaben

- Jason: „muss auf jeden Fall deutlich gepolished werden, das Aufsetzen usw.“ (release.md). Punkt 10/11 sind offen,
  ROADMAP „Jetzt“ #6 nennt sie ausdrücklich als Agent-Aufgabe.
- **Testschuld zuerst** (AGENTS.md): keine neuen Features. Das Vorhaben ist Feinschliff an Bestehendem plus
  Simulator-Abdeckung (Setup-Assistent hatte bisher gar kein Szenario) – es verringert, statt vergrößert, die Testschuld.
- Ausrichtung: Produkt 3→5, Design/UX 3→5, Qualität 3→4.

## Meilensteine

- [x] **M1 Simulator: Setup-Assistent + Text-Prüfungen** – Szenario für den Einrichtungs-Assistenten (erster Start,
      Übernehmen/Überspringen, erneut öffnen, Komfort-CVars zurück, vorheriges Layout wiederherstellen) und eine
      Locale-Prüfung im Simulator: jeder benutzte `L[...]`-Schlüssel in enUS und deDE vorhanden, jede Option mit
      Beschriftung und Hilfetext.
- [x] **M2 Hilfetexte & Begriffe** – Glossar `docs/glossary.md` (deDE/enUS: Erweiterung, Modul, Bearbeitungsmodus, …),
      alle Optionen ohne Hilfetext ergänzen, uneinheitliche Begriffe in `Locales/` und Erweiterungs-`Locales.lua` angleichen.
- [x] **M3 Zurücksetzen** – je Modul „Einstellungen zurücksetzen“ (nur Schlüssel aus `module.options` + an/aus, keine
      gesammelten Daten), auf der Hauptseite „Alles zurücksetzen“ (mit Bestätigung) und `/fbr reset [modul]`;
      Simulator-Szenario.
- [x] **M4 Hilfe & Befehle** – `RegisterSlashCommand` bekommt optional einen Hilfetext; `/fbr help` listet alle Befehle
      der geladenen Module; Hauptseite der Optionen mit „Erste Schritte“ (Assistent, Befehle, Minimap-Knopf).
- [x] **M5 Doku & Abschluss** – README (Optionen/Befehle, deDE+enUS), CHANGELOG, `docs/progress.md`, release.md 10/11,
      Kurz-Testanleitung für die nächste Ingame-Session in `docs/questions.md`.

## Risiken

- Blizzards Settings-API: neue Button-Zeilen und Bestätigungen nur über bereits genutzte Initializer
  (`CreateSettingsButtonInitializer`), sonst ingame ungetestet. Der Simulator rendert nicht.
- Zurücksetzen darf keine Nutzerdaten löschen: Gather-Fundorte, Flugzeiten, Journal-`discovered`, Dumps,
  Layout-Sicherungen bleiben. Deshalb nur Schlüssel zurücksetzen, die in `module.options` stehen.
- Texte in Erweiterungen: jede Erweiterung hat eigene `Locales.lua` – Glossar muss dort ebenfalls greifen.

## Fragen an Jason

- **Profile / Import-Export** der Einstellungen (release.md 11, ROADMAP „Danach – nur nach OK“) ist bewusst **nicht**
  Teil dieses Vorhabens. Soll das als nächstes Vorhaben kommen?
- „Alles zurücksetzen“ setzt nur Einstellungen zurück, nicht gesammelte Daten. Soll es zusätzlich eine
  „Daten löschen“-Funktion je Erweiterung geben? (Annahme: nein, nur Einstellungen.)

## Stand

- Lauf 1 (2026-12-04): Plan angelegt. Verify vor Beginn grün (lint, run.sh ~60 s, package --check).
  - **M1 fertig:** `tools/sim/scenarios/02_setup.lua` (23 Prüfungen; der Assistent ist dafür als `Setup.wizard` mit
    `applyButton`/`skipButton` erreichbar) und `tools/sim/locales.py` (in `lint.sh`). Die Prüfung fand 11 Optionen ohne
    Hilfetext → gleich ergänzt (Teil von M2 vorgezogen, sonst wäre lint rot).
  - Stolperstein: Szenarien mit `01_`-Präfix laufen bei jedem `--scenario`-Filter mit (sim.lua behandelt sie als Basis)
    → Setup heißt `02_setup.lua`. Der Optionen-Test klickt „Vorheriges Layout wiederherstellen“ (ohne Bestätigung),
    daher ist nach /reload `autoLayout` aus – im Szenario berücksichtigt.
  - **M2 fertig:** `docs/glossary.md` (Grundsätze + 20 Begriffe). Angeglichen: „Optionen“ → „Einstellungen“ (außer
    Menüpfad Esc → Optionen), „Knopf“ → „Button“, „Retail-Optik/-Stil“ → „Retail-Look“ (≠ „Retail-Grafik“ = Original-
    Texturen), enUS britisch („Coloured“) und „add-on“, „Komfort-Einstellungen zurücksetzen“ →
    „Vorherige Spieleinstellungen wiederherstellen“ (zurücksetzen = Standard, wiederherstellen = vorheriger Zustand).
  - **M3 fertig:** `Core/Reset.lua` (`ns:ResetModuleSettings`, `ns:ResetAllSettings`, `/fbr reset <Modul|all>` mit
    zweiter Eingabe binnen 5 s), Button am Ende jeder Modulseite, „Alle Einstellungen zurücksetzen“ auf der Hauptseite
    (beide mit zweitem Klick wie die bestehenden `confirm`-Buttons). Neues Schema-Feld `noReset` (Setup: Layout und
    Komfort-CVars bleiben, die ändern das Spiel – dafür gibt es den Assistenten). Angezeigte Werte werden per
    `Setting:NotifyUpdate()` neu gelesen (Blizzard_Setting.lua). Szenario `14_reset.lua`, Mutationstest: ohne
    `ResetOptions` schlagen die Prüfungen an.
  - Ingame offen: Ob der neue Button unten auf jeder Modulseite gut aussieht und ob `NotifyUpdate` die offene Seite
    sofort aktualisiert. Hinweis: Blizzards eigener „Standard“-Button der Einstellungen würde über die Proxy-Defaults
    auch `autoLayout` zurück auf an setzen (und damit das Layout bauen) – ingame prüfen, ob es den Button für
    AddOn-Seiten in Forever überhaupt gibt.
  - **M4 fertig:** `ns:RegisterSlashCommand(cmd, handler, helpKey, devOnly)`; `/fbr help` (und jeder unbekannte
    Befehl) listet Grundbefehle + alle Modul-Befehle sortiert, `selftest` nur im Entwicklermodus. Alle 11 Modul-Befehle
    haben einen Hilfetext (Trennzeichen „ · “; `<name|1-3>` in der Talente-Hilfe ersetzt – `|1` ist in WoW ein
    Escape-Code). Hauptseite: Buttons „Einrichtungs-Assistent“ und „Befehle anzeigen“; `SlashHelp`-Key entfällt.
    Szenario `15_help.lua`.
  - **M5 fertig:** README (Befehlstabelle enUS, Absatz deDE, „Retail-Look“), CHANGELOG „Unreleased“, Kurztest N1–N5 in
    `docs/questions.md`, zwei Punkte in `TODO-Jason.md`.
  - **Review-Agent** über den ganzen Diff (AGENTS.md Schritt 5). Behoben: (1) `locales.py` übersah Keys, die als
    einfache Strings übergeben werden (`RegisterSlashCommand(..., "Help_X")`, `{ "Options_Base", … }`) – jetzt Fehler
    für Literale mit bekanntem Locale-Präfix ohne Eintrag (Mutationstest ok); Tooltip-Prüfung per `tooltip =`.
    (2) Zurücksetzen im Kampf: `RunOutOfCombat` behält je Key nur die erste Funktion → Merchant-Loot-Icons hätten den
    alten Wert behalten; jetzt läuft das ganze Zurücksetzen nach dem Kampf. (3) Module mit fehlgeschlagenem
    `OnEnable` werden beim Zurücksetzen neu versucht. (4) Szenario prüft `noReset` jetzt auch mit abweichendem Wert.
    Bewusst offen: Zurücksetzen betrifft charakterbezogene Optionen (Trainer-Spezialisierung, Talent-Pfad) nur für
    den aktuellen Charakter.

**Nächster Lauf:** Alle 5 Meilensteine sind fertig. Sinnvoll wären nur noch Ingame-Funde aus N1–N5 (braucht Jason)
oder – nach Jasons OK – das Folgevorhaben Profile/Import-Export. Ohne OK: nichts Neues anfangen.
