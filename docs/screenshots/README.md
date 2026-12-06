# Screenshots (Platzhalter)

Ingame aufnehmen (Maintainer), als PNG hier ablegen, dann im README den Kommentar „Screenshot slots“ durch die
Tabelle ersetzen. Gleiche Bilder für CurseForge/Wago (`docs/marketing/store-texts.md`, Screenshot-Liste).

Empfehlung: 1920×1080 aufnehmen, auf den gezeigten Teil zuschneiden, Breite ≤ 1600 px; keine Charakter-/Gildennamen
im Bild (UI-Namen ausblenden oder einen Test-Charakter nutzen).

| Datei | Motiv |
|---|---|
| `01-bars.png` | Hauptleiste vorher/nachher (Greif, Knöpfe, Mikromenü) – nebeneinander |
| `02-journal-grid.png` | Journal-Raster mit den neuen Forever-Dungeons |
| `03-journal-boss.png` | Boss-Seite mit Beute und Tipps |
| `04-talents.png` | Talentfenster mit Pfad-Overlay |
| `05-trainer.png` | Lehrer mit „Kaufen/Opt./Nein“-Markierungen |
| `06-worldmap.png` | Weltkarte mit Sammelorten und Dungeon-Eingängen |
| `07-levelup.png` | Level-Up-Fenster |
| `08-setup.png` | Einrichtungs-Assistent beim ersten Login |
| `09-options.png` | Einstellungsseite mit Modul-Schaltern |
| `10-tooltip.png` | Tooltip in Klassenfarbe (Spielername unkenntlich) |

**In einer Sitzung aufnehmen (Windows):** `pwsh -File tools\shot-session.ps1` geht die Shotlist (`tools/shotlist.tsv`)
der Reihe nach durch: zeigt, wie die Szene herzustellen ist, wartet auf Enter, zählt 5 s herunter (zurück ins Spiel
wechseln) und speichert den WoW-Monitor unter dem richtigen Namen hier. Nur einzelne Motive: `-Only 02,04`.
Danach zuschneiden und prüfen: `tools/shots-check.sh` (fehlende Dateien, kein PNG, breiter als 1600 px);
`tools/shots-check.sh --stories <ordner>` baut zusätzlich je Motiv ein 1080×1920-Story-Bild (`tools/make-story.sh`).

Logo und Banner liegen in `docs/brand/` (Quelle SVG, PNG erzeugt mit `tools/make-brand.sh`).
Ablauf je Motiv, GIFs und Video: `docs/marketing/media-kit.md`. Die Landingpage `docs/site/` zeigt die Bilder automatisch, sobald sie hier liegen.
