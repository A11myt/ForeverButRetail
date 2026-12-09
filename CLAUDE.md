# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

> Architecture, module map, and the hard rules (taint/combat, client/API, legal, conventions) live in
> **AGENTS.md**, imported below — it is the single source of truth and every agent starts there. Keep it
> in sync in the same commit as any new module, Forever finding, or changed rule. This file adds only the
> Claude-Code-specific workflow (reference clone, local environment, deploy/test commands).

@AGENTS.md

## Claude-Code-spezifisch

### Blizzard-UI-Referenz
- Der Blizzard-UI-Code liegt in `blizzard-ui/` (Klon von `Gethe/wow-ui-source`, Branch `forever`; aktualisieren mit `git -C blizzard-ui pull`). Er ist sehr groß.
- API-Doku: `blizzard-ui/Interface/AddOns/Blizzard_APIDocumentationGenerated/`. Ergebnisse in `docs/api-check.md`.
- **Nie komplett einlesen.** Gezielt per `grep`/`rg` nach Funktionen, Events oder Frame-Namen suchen und nur die relevanten Stellen öffnen.

### Token sparen
- Standardmodell: Sonnet. Opus nur für Architektur-Entscheidungen.
- Pro Aufgabe ein Modul. Fortschritt **immer** in der Checkliste `docs/progress.md` pflegen (Häkchen setzen, neue Punkte ergänzen, Übersichtstabelle mit Balken und x/x neu zählen), damit nach `/clear` weitergearbeitet werden kann.
- Keine langen Dateien komplett ausgeben, nur geänderte Stellen.

### Lokale Umgebung
- WoW-Ordner: steht in `tools/local.config` (`WowRoot=…`, nicht im Repo; alternativ Umgebungsvariable
  `FOREVERBUTRETAIL_WOW`). Forever liegt darin unter `_forever_` (Client 1.60.x, Produkt `wowf`).
- Keine persönlichen Daten ins Repo (Charakternamen, Account-Nummern, lokale Pfade) – das Repo wird öffentlich.
- Ingame-Test: **Junction funktioniert nicht** (Forever-Client erkennt sie nicht). Stattdessen nach jeder Änderung
  `pwsh -File tools\deploy.ps1` ausführen – kopiert nur Addon-Dateien (ohne `blizzard-ui/`, `docs/`, `tools/`, `*.md`)
  nach `<WoW>\_forever_\Interface\AddOns\`.
- Release-Paket: `pwsh -File tools\package.ps1` → `dist\ForeverButRetail-<Version>.zip` (Linux: `tools/package.sh`, prüft zusätzlich TOC-Dateien, Versionen und `.pkgmeta`).
- Button-Texturen ändern: `tools/make-textures.ps1` anpassen und ausführen (optional `-PreviewDir <scratchpad>` für PNG-Vorschauen), dann deployen.

### Testablauf (ohne Screenshots vom Nutzer)
1. `pwsh -File tools\deploy.ps1`
2. Nutzer: `/reload` (neue Dateien/TOC: Spiel neu starten). Der Selbsttest läuft 3 s nach Login automatisch – nur im **Entwicklermodus** (Esc → Optionen → AddOns → ForeverButRetail; bestehende Installationen haben ihn an); danach braucht es ein weiteres `/reload`, damit WoW die SavedVariables schreibt.
3. `pwsh -File tools\read-selftest.ps1` (Testsession-Antworten: `-Key testSession`, auf Linux `tools/read-testsession.sh <Datei>`, Fehlerprotokoll: `-Key diagnostics` bzw. `tools/read-report.sh <Datei>`) – Module, Retail-Grafik-Status, Positionen wichtiger Frames, eigene Lua-Fehler (`checks.storedErrors`).
4. `pwsh -File tools\screenshot.ps1 -Out <scratchpad>\wow.png [-Crop "x,y,w,h"]` – Screenshot des WoW-Monitors (X=0) und mit Read ansehen.
- Spiel nie per Tastendruck-Simulation steuern (Blizzard-ToS), nie hart beenden (SavedVariables gehen verloren).
- Retail-Atlas-Daten neu erzeugen: Hilfs-Addon `tools/RetailAtlasDump` liegt in `_retail_\Interface\AddOns`; Retail einloggen, `/reload`, dann `pwsh -File tools\build-retail-atlas.ps1`.

### Verify (Linux/claude-box)
Vor jedem PR (alle müssen mit Exit 0 enden; `pwsh` gibt es auf der Box nicht):
1. `tools/sim/lint.sh` – luacheck über alle Addon-Dateien (`.luacheckrc`, WoW-Globals aus der generierten API-Liste).
2. `tools/sim/run.sh` – Headless-Simulator: alle Addons, /reload mit SavedVariables (deDE), jede Klasse, jede
   Erweiterung allein und ohne sie, Simulator-Selbsttest. Einzelner Lauf zum Debuggen:
   `tools/sim/run.sh --scenario <name> --verbose --chat`.
3. `tools/package.sh --check` – baut das Release-Zip probeweise: jede TOC-Datei vorhanden, gleiche Suite-Version,
   `.pkgmeta` (move-folders, ignore) passt zu `Extensions/` und den Entwicklerdateien.
4. Bei neuer API/neuen Events: `blizzard-ui` aktualisieren und `tools/sim/gen/generate.sh --pull`, `tools/sim/data/api.lua` mitcommitten.
- Neue Features: Szenario in `tools/sim/scenarios/` ergänzen; neue erwartete Proben (`if X then`) nur mit Begründung in `tools/sim/allow.lua`.
- Der Simulator rendert nicht: Aussehen/Positionen bleiben Ingame-Test (Testablauf oben) – im PR als „ingame ungetestet“ nennen.
