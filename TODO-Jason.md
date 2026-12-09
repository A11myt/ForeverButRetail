# TODO – Maintainer

Punkte, die ein Agent nicht selbst erledigen darf (Geld, Accounts, Veröffentlichung, Recht, Produktentscheidungen)
oder die nur ingame gehen. Ingame-Fragen im Detail: [docs/questions.md](docs/questions.md).

## Ingame (blockiert den Fortschritt am meisten)

- [ ] **Testsession 1** – am schnellsten im Spiel: Entwicklermodus an, **`/fbr test`** (Ja/Nein je Punkt, ≈ 30 min), danach
      `/reload` und „fertig“ melden bzw. die Kurzantwort schicken. Ohne Spiel-Fenster: Ja/Nein-Liste
      [`docs/testsession-checkliste.md`](docs/testsession-checkliste.md) (ausgefüllt zurückschicken); ausführlich: `docs/questions.md`, Blöcke A–E. 70 Punkte sind „Code fertig, ungetestet“. Der Simulator
      prüft inzwischen Gather, Journal, Quests und Talente auf Lua-/API-Fehler – im Spiel geht es vor allem um Aussehen,
      echte Server-Daten (Lehrer, Talentbaum, Dungeon-IDs) und ob Boss-Beute über ein Plünderfenster kommt.
- [ ] Charaktere anderer Klassen einmal einloggen (Talentbaum-Dump für neue Talent-Pfade).
- [ ] **Urlaubs-Branch** (Draft-PR `[urlaub]`): Kurztest N1–N5 in `docs/questions.md` (Zurücksetzen, `/fbr help`,
      neue Buttons) – ≈ 5 min, dazu Blizzards „Standard“-Button bei AddOn-Seiten nur ansehen, nicht klicken.

## Entscheidungen

- [ ] **Roadmap** (`docs/ROADMAP.md`) durchsehen: Reihenfolge ok? Ideen unter „Ideen“ verwerfen oder freigeben.
- [ ] **CI auf GitHub** für den öffentlichen Zweig (Lint + Simulator + gitleaks über die ganze Historie; Tag `v*` legt ein Entwurfs-Release mit Zip an)? Braucht einen Token mit
      `workflow`-Scope oder einen Commit von dir – fertiger Entwurf: `docs/ci/ci.yml` nach `.github/workflows/ci.yml` kopieren; Achtung: `blizzard-ui` wird dabei geklont (öffentliches Repo von Gethe).
- [ ] **Marketing-Entwürfe** (`docs/marketing/`): Positionierung, Plan, Store-Texte, Social-Posts – Kanäle und Zeitpunkt festlegen.
- [ ] **Landingpage veröffentlichen?** Vorbereitet (2026-12-06): `docs/index.html` → `site/`, `.nojekyll`, Social-Card
      `docs/brand/social-card.png`. Aktivieren: GitHub → Settings → Pages → Branch `main`, Ordner `/docs`. Die Seite
      erwartet die Adresse `https://a11myt.github.io/ForeverButRetail/` (Open-Graph-Bild); Download-Knopf braucht ein Release.
- [ ] **Medienpaket & Landingpage** (`docs/marketing/media-kit.md`, `docs/site/index.html`): Shotlist (10 Bilder + 4 GIFs),
      Video-Skript, 4-Wochen-Kalender. Entscheiden: Instagram/TikTok-Account überhaupt? Landingpage über GitHub Pages
      veröffentlichen (Settings → Pages → Branch `main`, Ordner `/docs` → Seite unter `…/site/`)? Footer-Hinweis
      „inoffiziell/Trademark“ ist ein Entwurf – rechtlich prüfen. Musik für das Video nur lizenzfrei.

- [ ] **Ungetestete Erweiterungen in der Beta:** Vorschlag – Erweiterungen, die ingame noch nie gelaufen sind
      (Tooltips, ItemLevel, FlightTimer, Merchant, Reputation, Quests, Journal), in der Addon-Liste mit „(experimentell)“
      im `## Notes`-Feld kennzeichnen, aber **nicht** standardmäßig abschalten (sonst findet sie niemand). Alternative:
      erst nach der Kurz-Testsession (`docs/questions.md`, 15 Punkte) veröffentlichen. Deine Entscheidung.
      Fertiger Textvorschlag (nur einsetzen, wenn du „ja“ sagst): `## Notes:` endet mit ` (experimental)`,
      `## Notes-deDE:` mit ` (experimentell)` – z. B. Tooltips: „Tooltips like Retail: class-coloured players, their
      target, item level on items. (experimental)“. Nach bestandenem Ingame-Test je Erweiterung wieder entfernen.

- [ ] **Profile / Import-Export** der Einstellungen (release.md 11, ROADMAP „Danach“): als nächstes Vorhaben
      freigeben? „Alles zurücksetzen“ ist inzwischen umgesetzt (setzt nur Einstellungen zurück, keine Daten).

- [ ] **Issue-Vorlage „Bug report“** (Entwurf `docs/ci/bug_report.yml`, 2026-12-08): bittet um den Text aus `/fbr report`
      (Versionen, Module, Namen der anderen Addons, letzte Fehler – ohne Charaktername/Realm/Pfade). Datenschutz-Hinweis
      ok? Dann nach `.github/ISSUE_TEMPLATE/bug_report.yml` kopieren (oder mir „ja“ sagen).

- [ ] **PowerShell auf der claude-box?** Die `.ps1`-Werkzeuge (`lint.ps1`, `shot-session.ps1`, `deploy.ps1` …) kann ich auf
      Linux nicht einmal auf Syntaxfehler prüfen. Ohne sudo ginge `dotnet tool install --global PowerShell` (.NET 10 ist
      da) – das wollte ich nicht ungefragt installieren (2026-12-07). Freigeben? Dann ergänze ich in `tools/sim/lint.sh`
      einen Parser-Check aller `.ps1` (ohne sie auszuführen).

## Accounts / Veröffentlichung (nur du)

- [ ] CurseForge- und Wago-Projekt anlegen, IDs in die TOCs (`X-Curse-Project-ID`, `X-Wago-ID`) – erst nach Testsession 1.
- [ ] Screenshots für README und Store aufnehmen – geführt mit `pwsh -File tools\shot-session.ps1` (≈ 15 min, alle 10 Motive,
      richtige Dateinamen; neu, noch nie gelaufen), danach zuschneiden. Ich prüfe sie mit `tools/shots-check.sh` und baue Story-Bilder.
- [ ] **Logo/Icon freigeben:** Entwurf liegt vor (`docs/brand/logo.png`, `banner.png`; ingame als Addon-Icon
      `Media/Icon.tga`). Gefällt es? Sonst Wunsch nennen – Farben/Form stehen im SVG, `tools/make-brand.sh` rendert neu.
      Ingame kurz prüfen: Addon-Liste zeigt das neue Icon statt des Schraubenschlüssels (Spiel neu starten, TOC geändert).
- [ ] Posts in Reddit/Discord (Entwürfe in `docs/marketing/social-posts.md`) – Eigenwerbungsregeln der Kanäle prüfen.

## Recht

- [ ] **Disclaimer-Entwurf prüfen** (für Store-Seiten, README, Landingpage, Release-Notizen – überall gleich). Kein
      Rechtsrat, nur ein Formulierungsvorschlag nach üblichem Muster von Fan-Addons:
      - EN: „ForeverButRetail is an unofficial fan project and is not affiliated with, endorsed or sponsored by Blizzard
        Entertainment. World of Warcraft and Blizzard Entertainment are trademarks or registered trademarks of Blizzard
        Entertainment, Inc. Game art is referenced by its in-game path only and is not distributed with this add-on.“
      - DE: „ForeverButRetail ist ein inoffizielles Fanprojekt und steht in keiner Verbindung zu Blizzard Entertainment,
        wird von Blizzard weder unterstützt noch gesponsert. World of Warcraft und Blizzard Entertainment sind Marken oder
        eingetragene Marken von Blizzard Entertainment, Inc. Spielgrafik wird nur über ihren Pfad im Spiel referenziert
        und nicht mit dem Addon verteilt.“
      Offen: Passt der Name „ForeverButRetail“ (enthält „Retail“, kein Markenname) und das Logo? Impressumspflicht für die
      Landingpage (GitHub Pages, privat/nicht kommerziell)? Release-Ablauf: `docs/release.md` → „Release-Checkliste“.

- [ ] Issue-Vorlage „Daten beitragen“ (SavedVariables-Ausschnitte) nur mit Datenschutz-Hinweis – Text prüfen, bevor es
      sie gibt (Idee in `docs/marketing/plan.md`).
