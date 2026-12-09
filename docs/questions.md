# Offene Fragen und Aufgaben

Gesammelt während der Umsetzung. Antworten einfach darunter schreiben oder im Chat nennen.
Erledigte Punkte nach `## Beantwortet` verschieben.

## Testsession 1 (vor neuen Features – 40 getestet, 44 nur „Code fertig“)

Reihenfolge so gewählt, dass möglichst viel auf einem Weg geprüft wird. Nach jedem Block `/reload` und kurz „Block X fertig“
schreiben – Selbsttest, Dumps und Screenshot lese ich dann selbst (`tools/read-selftest.ps1`, `tools/screenshot.ps1`).
Fehler zeigt BugSack; einfach „Fehler in Block X“ sagen, den Text lese ich aus der Datei.

**Am schnellsten – im Spiel:** Entwicklermodus an, `/fbr test`. Dieselbe Ja/Nein-Liste wie
[testsession-checkliste.md](testsession-checkliste.md) als Fenster (Basis + je ein Punkt pro Erweiterung, ≈ 30 min), mit
Hinweisen je Punkt und Chat-Erinnerung, sobald z. B. ein Händler offen ist. Am Ende `/reload` und „Testsession fertig“ schreiben
oder die **Kurzantwort** (Knopf unten rechts, `/fbr test summary`) schicken; die Antworten lese ich mit
`tools/read-testsession.sh` aus den SavedVariables – dahinter steht automatisch das Fehlerprotokoll (`/fbr report`;
allein: `tools/read-report.sh`). Ein Fehler-Screenshot ist also nicht mehr nötig, `/reload` reicht.

### Kurzfassung – 15 Punkte, ≈ 30 min (zuerst die Basis)

Wenn die Zeit knapp ist: nur diese Liste. Sie deckt die Basis-Module (Setup, Bars, Frames, Core) ab, die jeder Nutzer
sieht; Erweiterungen kommen nur mit je einem Stichprobenpunkt vor. In Klammern: Abschnitt in `progress.md`.
Am Ende `/reload`, dann „Kurzfassung fertig“ (oder „Fehler bei Punkt N“) schreiben.

| # | Wo | Prüfen | Erwartung |
|---|---|---|---|
| 1 | Login | Chat-Meldung, BugSack | „ForeverButRetail v… geladen“, keine Fehler (1. Core) |
| 2 | `/fbr setup` | Assistent: Retail-Layout + Komfort-CVars zustimmen | Leisten springen ins Retail-Layout, kein Fehler (4. Setup) |
| 3 | `/fbr` → „Einrichtung“ | Knopf „Vorheriges Layout wiederherstellen“, danach Punkt 2 wiederholen | altes Layout kommt zurück (4. Setup) |
| 4 | `/fbr` | Unterseite „Aktionsleisten“: einen Schalter aus/an | Optionen öffnen sich, Änderung wirkt sofort (1. Core) |
| 5 | Aktionsleisten | alle sichtbaren Leisten, Haltung/Begleiter, Tastenkürzel, Stapelzahl | Retail-Rahmen, Text lesbar (3. Bars) |
| 6 | Mikromenü, Taschenleiste | Aussehen, Hover | ohne Stein-Platte, Retail-Knöpfe (3. Bars) |
| 7 | XP-Leiste | Farbe (ausgeruht = blau), Maus darüber | schlank, „EP: … (x %)“ (3. Bars) |
| 8 | Einheitenfenster | Spieler, Ziel, Ziel des Ziels, Begleiter/Gruppe falls da | Retail-Rahmen, grüne Lebensleiste, flache Ressourcenleiste (3b. Frames) |
| 9 | Zauber wirken | Spieler-Zauberleiste | Retail-Grafik, nicht verrutscht (3b. Frames) |
| 10 | Minimap | Ring, Kopfleiste, Kalender mit Datum, Post, Addon-Knopf | Retail-Anordnung, nichts doppelt (3b. Frames) |
| 11 | Taschen (B) | kombiniert und einzeln (Interface-Einstellung) | Retail-Rahmen, Ecken sauber (3b. Frames) |
| 12 | Fenster | Charakter (C), einen Händler, eine Quest öffnen | Metallrahmen, keine Lücken (3b. Frames) |
| 13 | Kampf | ein paar Mobs; dabei `/fbr` öffnen/schließen und einen Leisten-Schalter umlegen | keine „Aktion blockiert“-Meldung, Änderung greift nach dem Kampf (1. Core) |
| 14 | Händler | mit Grauzeug und beschädigter Rüstung hin | repariert + verkauft, Chat-Meldung (12. Merchant) |
| 15 | Stichprobe | `/fbr levelup`, Talentfenster (N), Klassenlehrer öffnen | Fenster erscheinen, keine BugSack-Meldung (2./5./5b.) |

### Neu seit 2026-12-04 (Urlaubs-Branch) – 5 Punkte, ≈ 5 min

| # | Wo | Prüfen | Erwartung |
|---|---|---|---|
| N1 | `/fbr` Hauptseite | Buttons „Einrichtungs-Assistent“, „Befehle anzeigen“, „Alle Einstellungen zurücksetzen“ sichtbar, Hilfetexte beim Überfahren | Buttons sauber untereinander, Texte lesbar (1. Core) |
| N2 | `/fbr help` | Chat-Liste | Grundbefehle + ein Befehl je geladener Erweiterung, keine kaputten Zeichen (`·`) (1. Core) |
| N3 | Unterseite „Aktionsleisten“ | zwei Schalter umlegen, unten „Einstellungen zurücksetzen“ zweimal klicken | Schalter springen **sofort** zurück (sonst: Seite neu öffnen – dann `NotifyUpdate` prüfen) (1. Core) |
| N4 | `/fbr reset all` | einmal → Rückfrage im Chat; binnen 5 s nochmal | „Alle Einstellungen … zurückgesetzt“; Sammelorte (`/fbr gather`) und Layout unverändert (1. Core) |
| N5 | Esc → Optionen → AddOns | Gibt es unten einen Blizzard-Button „Standard“ für AddOn-Seiten? | Wenn ja: **nicht** klicken, nur melden – er würde „Retail-Layout automatisch“ wieder einschalten (URLAUB.md M3) |

### Neu seit 2026-12-05 (Auto-Lauf) – 2 Punkte, ≈ 5 min, nebenbei

| # | Wo | Prüfen | Erwartung |
|---|---|---|---|
| A1 | Flugmeister | Eine bekannte Strecke auf der Karte überfahren; **welche Karte** öffnet sich (alte kleine Taxi-Karte oder Retail-Weltkarte)? | Zeile „Flugzeit: m:ss“ im Tooltip auf beiden Kartentypen; Kartentyp bitte melden (11. FlightTimer) |
| A2 | `/fbr` → ItemLevel | Erweiterung aus- und wieder einschalten, dann Charakterfenster (C) offen lassen und ein Teil wechseln | Durchschnitt oben ändert sich sofort mit (10. ItemLevel) |

### Ausführlich (Blöcke 0–E)

- **Block 0 – Vorbereitung:** ✔ erledigt (Retail-Dump 2026-11-08, Forever neu gestartet).
- **Block A – Stadt, ohne Kampf (≈10 min):**
  1. Chat: „ForeverButRetail v… geladen“, keine BugSack-Meldung.
  2. ✔ Optionsfenster durchgeklickt (alt). Neu: `/fbr` öffnet Esc → Optionen → AddOns → ForeverButRetail – Unterseiten anklicken, einen Schalter umschalten.
  3. Greifen/Wyvern an der Hauptleiste; Minimap (Ring, Kopfleiste, Knöpfe); Taschen öffnen (B) – kombiniert und einzeln.
  4. Einheitenfenster: Spieler, Ziel, Begleiter, Gruppe (falls möglich); einen Zauber wirken (Zauberleiste).
  5. `/fbr levelup` (Vorschau), `/fbr spec` (Spezialisierungs-Seite), Talentfenster (N) mit Pfad.
- **Block B – Lehrer:** Klassenlehrer öffnen, ein paar Zeilen anklicken, Filter einmal umschalten, schließen, `/fbr trainer`.
- **Block C – Draußen:** ein Kraut/Erz sammeln → `/fbr gather`, Weltkarte (M), Minimap; Quest annehmen/abgeben → `/fbr quests`, `/fbr quests debug`.
- **Block D – Dungeon (wenn es passt):** einen Dungeon betreten (gern einen neuen Forever-Dungeon), Hinweis im Chat?
  Einen Boss als Ziel → `/fbr journal debug`, nach dem Kill plündern → `/fbr journal`.
  Wichtig: Geht Boss-Beute über ein Plünderfenster oder direkt in die Taschen? Nur mit Fenster lernt das Journal die Beute.
- **Block E – Kampf:** ein paar Mobs, dabei `/fbr` öffnen/schließen – keine „Aktion blockiert“-Meldung.

## Für dich zu tun (bringt die nächsten Module voran)

1. **Andere Klassen einmal einloggen** – jeder Charakter einer anderen Klasse kurz einloggen, `/reload`, fertig.
   Die Talents-Erweiterung liest dabei automatisch den echten Forever-Talentbaum aus. Ohne diesen Baum kann ich
   für die Klasse keine Talent-Pfade bauen (Forever-Bäume sind neu gestaltet, Classic-Daten passen nicht).
   Welche Klassen haben deine Charaktere? (Namen bitte nicht ins Repo schreiben.)
3. **Quests testen:** `/fbr quests` öffnen; `/fbr quests debug` zweimal ausführen und sagen, ob „Questreihe gefunden“ vorkommt.
   Eine Quest abgeben und den Nachfolger beim selben NPC annehmen → zeigt die Timeline 2 Schritte?
5. **Talente:** Passen die Pfade (Heilig/Schutz/Vergeltung)? Die Wirkung der neuen Forever-Talente kenne ich nur aus den Namen –
   wenn dir eine Wahl falsch vorkommt, nenne das Talent.

## Zum Testen (ingame)

6. **LevelUp:** Vorschau ist „nice“ ✔ – beim nächsten echten Level-Up kurz schauen, ob Talent- und Lehrer-Zeile stimmen.
7. **Sound** beim Level-Up – gut oder anderer?
8. **Bars im Retail-Stil:** Kommen Buttons, Effekte, Taschen, Mikromenü und XP-Leiste nah genug an Retail?

## Entscheidungen (offen)


## Beantwortet

- Quests „!“-Knöpfchen → entfällt mit „What's Next“ (Code entfernt 2026-11-08).

- Retail-Dump (2026-11-08) → erledigt: 3515 Atlanten.
- Dungeon-Karten → gebaut, dann auf Nutzerwunsch komplett entfernt (2026-11-08).
- Gather (2026-11-08) → Speichern und Minimap funktionieren; Wunsch: dezente farbige Ringe statt Symbol (umgesetzt).
- Dungeon-Karten der neuen Forever-Dungeons → gibt es nirgends (Forever hat keine, Retail kennt die Dungeons nicht).
- Wowhead-Daten → nicht automatisch abrufen (Nutzungsbedingungen + Projektregel); Listen kann der Nutzer in den Chat kopieren.

- Trainer – weitere Klassen → alle Klassen (Bewertungen für die übrigen 8 Klassen werden gerade erstellt).
- Quests / Journal → Ingame-Tests erledigt: kein Encounter Journal, keine Quest-Wegpunkte → Journal mit eigenen Daten + selbst gelernter Beute, Quests mit gelernter Timeline („What's Next“ später gestrichen).
- Spezialisierung → Forever hat 1 Spec pro Klasse; Trainer nimmt den Talentbaum mit den meisten Punkten bzw. den gewählten Talent-Pfad.
- Talente → Erweiterung „Talents“ wie Retail: 3 Presets, Anfänger-Pfad, Hervorhebung, „Nach Pfad verteilen“ (ingame bestätigt: „das sieht gut aus“).
- Architektur → Basis (Core + Retail-Look + Setup) + Erweiterungen als eigene Addons in der Liste.
- Setup – Fonts → **egal**, entfällt; höchstens im Quest-Modul prüfen, falls es dort anders aussieht.
- Setup – Begrüßung → **ja**, kurze Zusammenfassung im Chat statt Assistent (umgesetzt).
- Retail-Layout → **automatisch anwenden**, kein manueller Import (umgesetzt per `C_EditMode`, AGENTS.md angepasst). Positionen bestätigt: „sieht clean aus“.
- Level-Up-Fenster: groß, RPG-Stil, mit Sound, nicht genau mittig → umgesetzt (oberes Drittel), mit X, nicht verschiebbar.
- Retail-Look: Stein-Hintergrund und Greifen weg → bestätigt; Retail-Stil statt flacher Buttons → originale Retail-Grafik aus dem Client.
- Bars – was noch? → selbst entschieden nach Retail-Vorbild, alles einzeln abschaltbar unter `/fbr`.
- Zauber-Empfehlungen nach Spezialisierung → eigenes Modul „Trainer“.
- Gather → Karte + Minimap. Punkte aus Höhlen/Unterkarten erscheinen auch auf der Zonenkarte (nicht auf Kontinentkarten, zu voll) – selbst entschieden 2026-11-07.
- Name → **ForeverButRetail**.
- Quests/Journal – wichtig sind: Questreihen-Timeline, Dungeon Journal (kein Wegpunkt-Pfeil; „What's Next“ später gestrichen).
- Git → ja, lokal, Commit nach jedem fertigen Schritt.
