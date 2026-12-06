# TODO – Maintainer

Punkte, die ein Agent nicht selbst erledigen darf (Geld, Accounts, Veröffentlichung, Recht, Produktentscheidungen)
oder die nur ingame gehen. Ingame-Fragen im Detail: [docs/questions.md](docs/questions.md).

## Ingame (blockiert den Fortschritt am meisten)

- [ ] **Testsession 1** – am schnellsten mit der Ja/Nein-Liste [`docs/testsession-checkliste.md`](docs/testsession-checkliste.md)
      (≈ 20 min, ausgefüllt zurückschicken); ausführlich: `docs/questions.md`, Blöcke A–E. 70 Punkte sind „Code fertig, ungetestet“. Der Simulator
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
- [ ] **Medienpaket & Landingpage** (`docs/marketing/media-kit.md`, `docs/site/index.html`): Shotlist (10 Bilder + 4 GIFs),
      Video-Skript, 4-Wochen-Kalender. Entscheiden: Instagram/TikTok-Account überhaupt? Landingpage über GitHub Pages
      veröffentlichen (Settings → Pages → Branch `main`, Ordner `/docs` → Seite unter `…/site/`)? Footer-Hinweis
      „inoffiziell/Trademark“ ist ein Entwurf – rechtlich prüfen. Musik für das Video nur lizenzfrei.

- [ ] **Ungetestete Erweiterungen in der Beta:** Vorschlag – Erweiterungen, die ingame noch nie gelaufen sind
      (Tooltips, ItemLevel, FlightTimer, Merchant, Reputation, Quests, Journal), in der Addon-Liste mit „(experimentell)“
      im `## Notes`-Feld kennzeichnen, aber **nicht** standardmäßig abschalten (sonst findet sie niemand). Alternative:
      erst nach der Kurz-Testsession (`docs/questions.md`, 15 Punkte) veröffentlichen. Deine Entscheidung.

- [ ] **Profile / Import-Export** der Einstellungen (release.md 11, ROADMAP „Danach“): als nächstes Vorhaben
      freigeben? „Alles zurücksetzen“ ist inzwischen umgesetzt (setzt nur Einstellungen zurück, keine Daten).

## Accounts / Veröffentlichung (nur du)

- [ ] CurseForge- und Wago-Projekt anlegen, IDs in die TOCs (`X-Curse-Project-ID`, `X-Wago-ID`) – erst nach Testsession 1.
- [ ] Screenshots für README und Store aufnehmen (Dateinamen in `docs/screenshots/README.md`, Plätze im README vorbereitet).
- [ ] **Logo/Icon freigeben:** Entwurf liegt vor (`docs/brand/logo.png`, `banner.png`; ingame als Addon-Icon
      `Media/Icon.tga`). Gefällt es? Sonst Wunsch nennen – Farben/Form stehen im SVG, `tools/make-brand.sh` rendert neu.
      Ingame kurz prüfen: Addon-Liste zeigt das neue Icon statt des Schraubenschlüssels (Spiel neu starten, TOC geändert).
- [ ] Posts in Reddit/Discord (Entwürfe in `docs/marketing/social-posts.md`) – Eigenwerbungsregeln der Kanäle prüfen.

## Recht

- [ ] Issue-Vorlage „Daten beitragen“ (SavedVariables-Ausschnitte) nur mit Datenschutz-Hinweis – Text prüfen, bevor es
      sie gibt (Idee in `docs/marketing/plan.md`).
