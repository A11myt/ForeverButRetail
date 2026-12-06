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

## Veröffentlichen (seit 2026-11-10: github.com/A11myt/ForeverButRetail, öffentlich)

- Öffentlich ist nur der Zweig `public` (ohne die alte Historie, Autor = GitHub-noreply). Neue Version:
  Stand auf `master` committen, dann einen Commit mit dem `master`-Baum auf `public` setzen
  (`git commit-tree 'master^{tree}' -p public -m "ForeverButRetail <Version>"` mit noreply als Autor),
  Tag `v<Version>`, `git push origin public:main v<Version>`, Zip aus `tools\package.ps1` als Release-Asset.
- `master` nie pushen (Historie enthält persönliche Daten).
- Installation für Nutzer: WowUp → „Install from URL“ mit der Repo-Adresse.
