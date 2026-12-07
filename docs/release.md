# Release-Plan (öffentliche Version)

Ziel: ForeverButRetail öffentlich anbieten (CurseForge/Wago/GitHub). Stand 2026-11-08, Nutzer-Wunsch:
„muss auf jeden Fall deutlich gepolished werden, das Aufsetzen usw.“ Reihenfolge = Priorität.

## Muss

- [~] **1. Einrichtungs-Assistent statt Automatik** – beim ersten Start fragen: Retail-Layout ja/nein,
      Komfort-CVars ja/nein, Modulauswahl; jederzeit rückgängig. Heute werden Layout und CVars ungefragt gesetzt.
- [~] **2. Entwicklermodus** (Standard aus): Selbsttest + Chat-Meldung, Dumps (Talente, Lehrer, Instanzen),
      Beute-Prüfung nur damit. `tools/read-selftest.ps1` braucht ihn eingeschaltet.
- [x] **3. Lizenz** – `LICENSE` (Vorschlag MIT); Medien bereits CC0 (`Media/LICENSES.md`), Blizzard-Grafik nur per Pfad.
- [~] **4. Unvollständige Daten** (README „Beta – known limitations“, 2026-11-09; Talent-Pfade jetzt Paladin/Magier/Hexenmeister) – Talent-Pfade nur Paladin, Lehrer-Bewertungen aus Classic-Wissen, Endgame-Beute
      teils ungeprüft: kennzeichnen oder je Klasse ausblenden.
- [ ] **5. Testschuld** – Testsession (`docs/questions.md`), dazu Horde, mehrere Klassen, andere UI-Skalierung, enUS-Client.
- [~] **6. Verträglichkeit** – bei ElvUI/Bartender/… Leisten- und Einheitenfenster-Styling automatisch zurücknehmen.
      Questie, Details!, WeakAuras geprüft: kein Konflikt (Simulator-Attrappen, Questie-Tracker weicht aus; 2026-12-06).

## Verpackung

- [x] Keine persönlichen Daten im Repo (WoW-Pfad in `tools/local.config`, Charakternamen entfernt). Achtung: die **Git-Historie** enthält sie noch – vor dem Veröffentlichen ein neues Repo ohne Historie anlegen.
- [x] `tools/package.ps1` baut `dist/ForeverButRetail-<Version>.zip`; `.pkgmeta` für CurseForge/Wago (move-folders je Erweiterung).
- [x] `tools/package.sh` baut dasselbe Zip auf Linux/CI und prüft TOC-Dateien, Suite-Version und `.pkgmeta`
      (2026-12-04: `TODO-Jason.md` und `Extensions/ForeverButRetail_Journal/AGENTS.md` wären über `.pkgmeta` mit ausgeliefert worden – behoben).
- [ ] CI-Workflow: Entwurf in `docs/ci/ci.yml` (Lint, Simulator, Paket-Prüfung, gitleaks über die Historie; Release-Entwurf bei Tag `v*`) – aktivieren muss der Maintainer.

- [~] **7. Paket** – `.pkgmeta` (Basis + alle Erweiterungen, ohne docs/tools/blizzard-ui), TOC-Felder
      (Author, IconTexture, X-Curse-Project-ID, X-Wago-ID, X-License), Changelog. IconTexture = eigenes Icon
      `Media/Icon.tga` (2026-12-05, ingame ungetestet).
- [~] **8. README** für Nutzer (deDE + enUS), Screenshots, Funktionen, Befehle. Banner und Screenshot-Plätze vorbereitet
      (`docs/screenshots/README.md`), Bilder fehlen noch (Maintainer, ingame).
- [~] **9. Versionen** (0.5.0 = erste Beta, CHANGELOG) – 0.x bis zur ersten öffentlichen 1.0, danach Release-Notizen je Version.

## Feinschliff

- [x] **10.** Einheitliche Begriffe/Tooltips, Hilfetexte in den Optionen – Glossar [glossary.md](glossary.md), jede Option
      mit Hilfetext (geprüft von `tools/sim/locales.py` in `tools/sim/lint.sh`), 2026-12-04.
- [~] **11.** Profile, Import/Export, „Alles zurücksetzen“ – Zurücksetzen umgesetzt (`Core/Reset.lua`, je Modul + alles,
      `/fbr reset`, 2026-12-04, ingame ungetestet); Profile/Import-Export offen (nur nach OK, siehe ROADMAP).
- [ ] **12.** Weitere Sprachen (Fallback Englisch).

## Release-Checkliste je Version (CurseForge / Wago / GitHub)

Entwurf 2026-12-06. Alles mit 🔒 macht nur der Maintainer (Accounts, Veröffentlichung, Recht – `TODO-Jason.md`).

**Vorbereiten (Agent oder Maintainer)**
- [ ] `CHANGELOG.md`: Abschnitt „Unreleased“ in `## <Version> (beta)` umbenennen, neuen leeren „Unreleased“ darüber.
      Format: eine Zeile je Änderung aus Spielersicht (Englisch), neue Erweiterungen/Funktionen **fett**, Fixes mit
      „– fixed“ am Ende, keine Interna (Simulator, Doku, Tools). Der Store zeigt den ganzen Abschnitt (`.pkgmeta`
      `manual-changelog`), das GitHub-Release ihn als Notizen.
- [ ] `## Version` in **allen** TOCs gleich hochzählen (Suite-Version); `tools/package.sh --check` prüft das.
- [ ] Verify grün: `tools/sim/lint.sh`, `tools/sim/run.sh`, `tools/package.sh --check` (Linux) bzw. `tools\lint.ps1` (Windows).
- [ ] Erweiterungen ohne Ingame-Test kennzeichnen (Vorschlag „(experimental)“ in `## Notes`, siehe TODO-Jason.md –
      erst nach Freigabe).
- [ ] Store-Texte (`docs/marketing/store-texts.md`) mit dem Changelog abgleichen: neue Funktionen in Lang-/Kurzbeschreibung,
      Liste „Beta – known limitations“ im README aktuell.
- [ ] Screenshots: neue/geänderte Fenster nach `docs/screenshots/README.md` neu aufnehmen.

**Bauen und prüfen**
- [ ] Zip bauen: `tools/package.sh` (Linux) oder `pwsh -File tools\package.ps1` → `dist/ForeverButRetail-<Version>.zip`.
- [ ] Zip in eine leere Forever-Installation entpacken (Ordner `ForeverButRetail` + je Erweiterung einer, keine
      `docs/`, `tools/`, `*.md` außer README/CHANGELOG/LICENSE), Spiel starten: keine BugSack-Meldung, Einrichtungs-Assistent kommt.
- [ ] `gitleaks detect` über den zu veröffentlichenden Stand; keine Charakternamen, Pfade, Account-Daten in Dateien und Screenshots.

**Veröffentlichen 🔒**
- [ ] GitHub: Commit auf `public`, Tag `v<Version>` (Ablauf unten); mit aktivem CI baut der Tag das Zip als Entwurfs-Release
      (`docs/ci/ci.yml`), sonst Zip von Hand anhängen. Entwurf prüfen, dann veröffentlichen.
- [ ] CurseForge: erst nach Projekt-Anlage und `X-Curse-Project-ID` in den TOCs. Release-Typ **Beta** bis 1.0,
      Spielversion Forever (Interface 16001), Changelog-Abschnitt einfügen.
- [ ] Wago: wie CurseForge mit `X-Wago-ID`; Kanal **Beta**.
- [ ] Rechtstext/Disclaimer auf allen Seiten gleich (Entwurf in TODO-Jason.md, „Recht“).

**Danach**
- [ ] WowUp „Install from URL“ einmal mit der Repo-Adresse testen (findet die neue Version?).
- [ ] Ankündigung nur nach `docs/marketing/` und Kanal-Regeln; Rückmeldungen als Issues sammeln.

## Store-IDs und Release-Job (Platzhalter)

- **TOC-Felder** (in der Basis-TOC und in jeder Erweiterungs-TOC dieselben Werte, direkt unter `## X-License`):
  ```
  ## X-Curse-Project-ID: <Zahl von CurseForge, Projektseite → „About Project“>
  ## X-Wago-ID: <Kennung von Wago, Projekt-Einstellungen>
  ```
  Erst eintragen, wenn die Projekte angelegt sind (🔒 Maintainer, `TODO-Jason.md`). Leere Platzhalter nicht committen –
  WowUp/der Packager werten die Felder aus. `tools/package.sh --check` prüft nur, dass alle TOCs dieselbe Version haben.
- **Release-Job** (`docs/ci/ci.yml`, Job `release`): ein Tag `v<Version>` baut nach Lint/Simulator/gitleaks das Zip mit
  `tools/package.sh`, prüft, dass Tag und `## Version` übereinstimmen, und legt ein **Entwurfs**-Release auf GitHub an
  (Notizen = `CHANGELOG.md`). Veröffentlicht wird nichts automatisch.
- **Uploads zu CurseForge/Wago** macht der Job bewusst nicht. Später möglich mit dem BigWigs-Packager und den
  Repository-Secrets `CF_API_KEY`/`WAGO_API_TOKEN` (🔒 Maintainer: Tokens anlegen; erst nach Testsession 1).

## Veröffentlichen (seit 2026-11-10: github.com/A11myt/ForeverButRetail, öffentlich)

- Öffentlich ist nur der Zweig `public` (ohne die alte Historie, Autor = GitHub-noreply). Neue Version:
  Stand auf `master` committen, dann einen Commit mit dem `master`-Baum auf `public` setzen
  (`git commit-tree 'master^{tree}' -p public -m "ForeverButRetail <Version>"` mit noreply als Autor),
  Tag `v<Version>`, `git push origin public:main v<Version>`, Zip aus `tools\package.ps1` als Release-Asset.
- `master` nie pushen (Historie enthält persönliche Daten).
- Installation für Nutzer: WowUp → „Install from URL“ mit der Repo-Adresse.
- Ab 0.6.1 baut `.github/workflows/release.yml` (BigWigsMods/packager, nutzt `.pkgmeta`) bei jedem Tag `v*`
  selbst: GitHub-Release mit Zip, dazu CurseForge/Wago, sobald `## X-Curse-Project-ID` / `## X-Wago-ID` in
  `ForeverButRetail.toc` stehen und die Repo-Secrets `CF_API_KEY` / `WAGO_API_TOKEN` gesetzt sind
  (`gh secret set … -R A11myt/ForeverButRetail`, Token nie ins Repo oder in den Chat). Kein Zip mehr von Hand hochladen.
- Projekte auf CurseForge/Wago legt der Nutzer selbst an; Texte dafür in `docs/store-page.md`.
  Offen: ob der Packager Interface 16001 als Forever erkennt – beim ersten Upload prüfen, sonst Spielversion
  auf der Plattform von Hand setzen.
