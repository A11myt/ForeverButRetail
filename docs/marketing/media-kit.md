# Medienpaket (Entwurf)

> Entwurf, 2026-12-05 – **nichts davon ist veröffentlicht**. Aufnahmen macht der Maintainer ingame (der Agent kann das
> Spiel nicht steuern, siehe CLAUDE.md). Kanäle und Zeitpunkt: [plan.md](plan.md). Texte: [store-texts.md](store-texts.md),
> [social-posts.md](social-posts.md). Landingpage-Entwurf: [`docs/site/`](../site/index.html).

Grundregeln für alle Bilder und Clips:

- **Keine persönlichen Daten**: Test-Charakter, Namensplaketten aus (`Esc → Optionen → Oberfläche → Namen`), keine
  Gilde, Chat leer oder ausgeblendet, kein Realm-Name im Bild.
- 1920×1080 aufnehmen, UI-Skalierung wie gewohnt; zuschneiden statt verkleinern. Breite im Repo ≤ 1600 px.
- Gleiche Szene einmal **ohne** (`/fbr disable bars` bzw. Erweiterung in der Addon-Liste aus) und einmal **mit** Addon –
  vorher/nachher ist das stärkste Motiv (Positionierung: „Screenshots sprechen lassen“).
- Beta ehrlich zeigen: keine Bilder von Funktionen, die nur halb fertig sind (z.B. Talent-Pfade einer Klasse ohne Daten).

## 1. Shotlist (Screenshots)

Geführte Aufnahme aller Motive: `pwsh -File tools\shot-session.ps1`, Prüfung: `tools/shots-check.sh` (siehe `docs/screenshots/README.md`).

Dateinamen wie in [`docs/screenshots/README.md`](../screenshots/README.md); README, Store und Landingpage nutzen dieselben.

| # | Datei | Motiv | So einrichten | Ausschnitt |
|---|---|---|---|---|
| 1 | `01-bars.png` | Hauptleiste vorher/nachher | Stadt ohne Gedränge, Tag. `/fbr disable bars` → Screenshot, `/fbr enable bars` → Screenshot; beide nebeneinander (links vorher) | unteres Bilddrittel, volle Breite |
| 2 | `02-journal-grid.png` | Journal-Raster mit den neuen Forever-Dungeons | `/fbr journal`, Reiter Dungeons, so scrollen, dass Hall of Thanes & Co. sichtbar sind | nur das Fenster |
| 3 | `03-journal-boss.png` | Boss-Seite mit Beute und Tipps | im Journal einen bekannten Boss mit Modell und Beute öffnen (z.B. Todesminen) | nur das Fenster |
| 4 | `04-talents.png` | Talentfenster mit Pfad-Overlay | Paladin/Magier/Hexenmeister, `N` → Pfad wählen, ein paar Punkte verteilt | Fenster + Pfad-Auswahl |
| 5 | `05-trainer.png` | Lehrer mit Kaufen/Opt./Nein | Klassenlehrer ansprechen, Liste mit mehreren Bewertungen | nur das Lehrerfenster |
| 6 | `06-worldmap.png` | Weltkarte mit Sammelorten und Dungeon-Eingängen | Zone mit einigen gespeicherten Fundorten und einem Dungeon-Eingang (z.B. Westfall) | Kartenfenster |
| 7 | `07-levelup.png` | Level-Up-Fenster | beim nächsten Stufenaufstieg; zum Nachstellen `/fbr levelup` (Vorschau) | Fenster mittig, etwas Spielwelt drumherum |
| 8 | `08-setup.png` | Einrichtungs-Assistent | `/fbr setup` | Assistent + etwas Hintergrund |
| 9 | `09-options.png` *(neu)* | Einstellungsseite mit Modul-Schaltern | `Esc → Optionen → AddOns → ForeverButRetail` | Einstellungsfenster |
| 10 | `10-tooltip.png` *(neu)* | Tooltip in Klassenfarbe mit Ziel und Gegenstandsstufe | Maus über einen anderen Spieler (Name unkenntlich machen!) oder über einen eigenen Gegenstand | Tooltip + Umgebung |

**Für Store-Kacheln (CurseForge/Wago):** 1, 2, 4, 5, 8 reichen. Erstes Bild = 1 (vorher/nachher).

**GIFs/kurze Clips (≤ 8 s, ohne Ton)** – wirken auf Reddit/Discord besser als Standbilder:

| Clip | Inhalt |
|---|---|
| `gif-bars.gif` | Umschalten Blizzard-Leiste → Retail-Leiste (`/fbr disable bars` / `enable`), 2× hin und her |
| `gif-journal.gif` | Journal öffnen → Dungeon → Boss → Beute-Reiter |
| `gif-talents.gif` | Pfad wählen → „Nach Pfad verteilen“ |
| `gif-levelup.gif` | Level-Up-Fenster erscheint und blendet aus |

Aufnahme z.B. mit OBS (Ausschnitt), Umwandlung mit `ffmpeg -i clip.mp4 -vf "fps=15,scale=960:-1" clip.gif`.

## 2. Kurzvideo-Skript „Vorher/Nachher“ (≈ 40 s, 16:9 und 9:16)

Für YouTube-Short/Reel/TikTok und als GIF-Quelle. Ohne Sprecher, nur Texteinblendungen (EN, DE als Untertitel-Variante).
Musik: nur lizenzfrei (keine Blizzard-Musik) – Auswahl Maintainer.

| Zeit | Bild | Einblendung (EN) | Einblendung (DE) |
|---|---|---|---|
| 0–3 s | Standard-Forever-UI, Charakter steht in einer Stadt | *WoW Forever…* | *WoW Forever…* |
| 3–6 s | harter Schnitt: dieselbe Szene mit ForeverButRetail | *…but Retail.* | *…aber wie Retail.* |
| 6–12 s | Kamerafahrt über Leiste, Mikromenü, Minimap | *Retail look – using art the client already ships* | *Retail-Optik – mit Grafik, die der Client schon hat* |
| 12–19 s | Journal öffnen, neuer Forever-Dungeon, Boss, Beute | *Adventure Guide incl. the 9 new Forever dungeons* | *Abenteuerführer inkl. der 9 neuen Forever-Dungeons* |
| 19–25 s | Talentfenster, Pfad wählen, Punkte verteilen | *Talent paths & trainer tips* | *Talent-Pfade & Lehrer-Tipps* |
| 25–30 s | Level-Up-Fenster, danach Weltkarte mit Sammelorten | *Level-up window, gather spots, flight timer…* | *Level-Up-Fenster, Sammelorte, Flugzeit…* |
| 30–35 s | Addon-Liste: Basis + Erweiterungen eingeklappt | *Modular – switch off what you don't need* | *Modular – abschalten, was du nicht brauchst* |
| 35–40 s | Banner (`docs/brand/banner.png`) | *ForeverButRetail · free & open source · beta* + `<LINK>` | *ForeverButRetail · kostenlos & Open Source · Beta* + `<LINK>` |

9:16-Fassung: dieselben Szenen, Ausschnitt auf das jeweilige Fenster zentriert, Einblendung oben.

**Story-/Reel-Standbilder (1080×1920):** Vorlage [`docs/brand/story.html`](../brand/story.html), Muster
`docs/brand/story-template.png`. Aus einem Screenshot der Shotlist ein fertiges Hochformat-Bild bauen:

```bash
tools/make-story.sh docs/screenshots/02-journal-grid.png "An Adventure Guide for every dungeon" \
    "Including the 9 new Forever dungeons" /tmp/story-journal.png "Journal"
```

Der Screenshot wird mittig auf 960×760 zugeschnitten (`object-fit: cover`) – Motiv vorher grob auf ~5:4 croppen.
Unten liegt bei Instagram die Antwortleiste über dem Bild; wichtige Inhalte stehen deshalb oberhalb der Unterzeile.

## 3. Social-Kalender (4 Wochen, Entwurf)

Start erst **nach Phase 0** aus [plan.md](plan.md) (Testsession 1, Screenshots, Release-Zip). „Woche 1“ = Woche des ersten
öffentlichen Releases. Kanäle sind Vorschläge – welche es wirklich werden, entscheidet der Maintainer (Instagram/TikTok
nur, wenn ein Account gewünscht ist). Texte: Nummern beziehen sich auf [social-posts.md](social-posts.md).

| Woche | Tag | Kanal | Inhalt | Material |
|---|---|---|---|---|
| 1 | Di | Reddit (Forever-Community) | Beta-Ankündigung (Post 1) | `01-bars.png`, Link |
| 1 | Di | Discord (Addon-Kanal) | Kurzpost (2/3) | `gif-bars.gif` |
| 1 | Fr | Reel/Short | Vorher/Nachher-Video (Abschnitt 2) | Video 9:16 |
| 2 | Di | Reel/Short | „9 new dungeons in one guide“ – Journal-Rundgang 15 s | `gif-journal.gif` |
| 2 | Do | Discord | Danke + erste Fixes (Changelog-Post 4) | Changelog |
| 3 | Di | Reel/Short | „Talent paths for Forever's new trees“ | `gif-talents.gif` |
| 3 | Fr | Reddit | Bitte um Daten (Post 5, nur wenn Datenschutz-Hinweis geklärt ist) | `06-worldmap.png` |
| 4 | Di | Reel/Short | „Small things“: Tooltip, Flugzeit, Reparieren, Rufleiste – je 3 s | `10-tooltip.png` + Clips |
| 4 | Fr | alle | Changelog der nächsten Version (Post 4) + Ausblick aus `docs/ROADMAP.md` | Banner |

Regeln: höchstens ein Post pro Kanal und Woche; auf Kommentare antworten statt neu posten; Eigenwerbungsregeln des
Kanals vorher lesen (TODO-Jason.md).

**Hashtags (Reels):** `#WoWForever #WorldofWarcraft #WoWAddons #Retail #Classic #UI` – vor dem Start prüfen, welche
die Forever-Community tatsächlich nutzt.

## 4. Landingpage (Entwurf)

Statische Seite ohne Abhängigkeiten in [`docs/site/`](../site/index.html): Banner, Ein-Satz-Pitch, Funktionen,
Screenshot-Plätze (füllen sich automatisch, sobald die PNGs in `docs/screenshots/` liegen), Installation, FAQ, Beta-Hinweis.

- Lokal ansehen: `python3 -m http.server -d docs 8000` → <http://localhost:8000/site/>.
- Vorschau-Screenshots (Desktop + Handy): `tools/site-preview.sh <ausgabeordner>` (Playwright-Chromium, lokaler Server).
- Veröffentlichen über GitHub Pages ist eine Entscheidung des Maintainers (TODO-Jason.md); `docs/` wird nicht ins
  Addon-Paket übernommen (`.pkgmeta` ignore).
- Für Pages vorbereitet: `docs/index.html` leitet auf `site/` weiter, `docs/.nojekyll` schaltet Jekyll ab. Open-Graph-/
  Twitter-Karten zeigen `docs/brand/social-card.png` (1200×630, aus `social-card.svg` per `tools/make-brand.sh`) und
  setzen die Adresse `https://a11myt.github.io/ForeverButRetail/` voraus – bei anderer Adresse die `og:`/`twitter:`-Zeilen
  in `docs/site/index.html` anpassen. Vorschau testen: Discord-Nachricht mit dem Link an sich selbst.
- Der Knopf „Download latest release“ zeigt auf `releases/latest` – funktioniert erst, wenn es ein Release gibt.
