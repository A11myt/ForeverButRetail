# Marketingplan (Entwurf)

> Entwurf, 2026-12-04. Nichts wird ohne den Maintainer veröffentlicht; Accounts und Kanäle entscheidet der Maintainer.
> Positionierung: [positioning.md](positioning.md) · Texte: [store-texts.md](store-texts.md) · Posts: [social-posts.md](social-posts.md) · Medien/Kalender: [media-kit.md](media-kit.md)

## Ziel

Erste Nutzer außerhalb des eigenen Accounts gewinnen, **Fehlerberichte** aus anderen Klassen/Fraktionen/Sprachen
sammeln (das ist der größte Nutzen der Beta) und die Talent-/Dungeon-Daten mit Hilfe der Community prüfen.

## Phasen

| Phase | Wann | Was | Voraussetzung |
|---|---|---|---|
| 0. Bereit machen | vor jedem Post | Testsession 1 durch, README-Screenshots, Issue-Vorlagen (Bug/Datenkorrektur), Release-Zip | release.md „Muss“ |
| 1. Leise Beta | Woche 1–2 | GitHub-Release + WowUp-Installation per URL; ein Post in einer Forever-Community (Reddit/Discord) mit Bitte um Feedback | Phase 0 |
| 2. Listing | nach den ersten Fixes | CurseForge + Wago (gleiche Texte, `.pkgmeta` existiert); Changelog je Version | Accounts (Maintainer) |
| 3. Wiederkehrend | je Version | kurzer Changelog-Post mit einem GIF/Screenshot des neuen Teils | – |

## Kanäle (Vorschläge, Maintainer entscheidet)

- **GitHub Releases** – schon vorhanden (`public`-Zweig), Installationsweg für WowUp.
- **CurseForge / Wago** – wo WoW-Spieler Addons suchen; beide lesen `.pkgmeta`.
- **Reddit** – Subreddit der Forever-Community bzw. r/wowaddons (Regeln zur Eigenwerbung vorher lesen).
- **Discord** – Forever-Community-Server, Addon-Kanal falls vorhanden.
- Kein bezahltes Marketing.

## Messbar machen (ohne Tracking im Addon)

- Downloads (GitHub/CurseForge/Wago-Statistik), Issues/Feedback pro Woche, Anteil Bug vs. Datenkorrektur.
- Das Addon selbst sendet **nichts** nach außen – das bleibt so und ist ein Verkaufsargument.

## Community-Daten

Die Erweiterungen lernen beim Spielen (Lehrer-Dump, Talentbaum, entdeckte Instanzen, Flugzeiten). Idee: eine
Anleitung „So hilfst du mit Daten“ (SavedVariables-Ausschnitt als Issue anhängen) – **ohne Charakternamen**.
Vorher klären: Datenschutz-Hinweis im Issue-Template (rechtliche Prüfung = Maintainer).

## Risiken

- Forever-Updates ändern APIs → Simulator-Matrix nach jedem Client-Update (`tools/sim/gen/generate.sh --pull`).
- Erwartung „wie Retail“ ist hoch → Beta-Grenzen in jedem Text nennen.
- Blizzard-Grafik: nur per Client-Pfad referenziert, nie im Paket – in Store-Texten nicht von „Retail-Grafik inklusive“ sprechen,
  sondern „nutzt die Grafik, die der Client schon mitbringt“.
