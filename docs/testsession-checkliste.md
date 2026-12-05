# Ingame-Checkliste – ein Durchgang, ≈ 20 min

Eine Seite statt Kurzfassung + Nachträge + Blöcke (`docs/questions.md`). Je Zeile nur **Ja** oder **Nein** ankreuzen
(`[x]`); bei Nein reicht ein Stichwort in „Notiz“. Die Liste einfach ausgefüllt zurückschicken oder „alles Ja außer B3, E2“
schreiben. Selbsttest, Dumps und BugSack-Text lese ich danach selbst (`tools/read-selftest.ps1`).

**Vorher:** Entwicklermodus an (Esc → Optionen → AddOns → ForeverButRetail), BugSack aktiv, Spiel frisch gestartet.
**Danach:** einmal `/reload`, damit WoW die SavedVariables schreibt.

Weg: Login in einer Hauptstadt → Lehrer → Händler → raus vor die Stadt (Mobs, Kraut/Erz) → Flugmeister.

## A · Basis – Start & Einstellungen (≈ 4 min)

| # | Prüfen | Ja | Nein | Notiz |
|---|---|---|---|---|
| A1 | Login: Chat „ForeverButRetail v… geladen“, **keine** BugSack-Meldung | [ ] | [ ] | |
| A2 | `/fbr setup` → beide Haken → Übernehmen: Leisten springen ins Retail-Layout | [ ] | [ ] | |
| A3 | `/fbr` → Einrichtung → „Vorheriges Layout wiederherstellen“: altes Layout kommt zurück (danach A2 wiederholen) | [ ] | [ ] | |
| A4 | `/fbr` → „Aktionsleisten“: Schalter aus/an wirkt sofort; unten „Einstellungen zurücksetzen“ (2×) springt sofort zurück | [ ] | [ ] | |
| A5 | `/fbr help`: Grundbefehle + ein Befehl je Erweiterung, keine kaputten Zeichen | [ ] | [ ] | |
| A6 | Addon-Liste (Charakterauswahl): eigenes Icon statt Schraubenschlüssel, Erweiterungen eingeklappt unter der Basis | [ ] | [ ] | |

## B · Basis – Retail-Look (≈ 4 min)

| # | Prüfen | Ja | Nein | Notiz |
|---|---|---|---|---|
| B1 | Aktionsleisten, Haltung/Begleiter: Retail-Rahmen, Tastenkürzel und Stapelzahl lesbar | [ ] | [ ] | |
| B2 | Mikromenü + Taschenleiste: Retail-Knöpfe, keine Stein-Platte | [ ] | [ ] | |
| B3 | XP-Leiste: schlank, ausgeruht = blau, Maus darüber zeigt „EP: … (x %)“ | [ ] | [ ] | |
| B4 | Einheitenfenster Spieler/Ziel/Ziel des Ziels: Retail-Rahmen, grüne Lebensleiste | [ ] | [ ] | |
| B5 | Zauber wirken: Zauberleiste im Retail-Look, nicht verrutscht | [ ] | [ ] | |
| B6 | Minimap: Ring, Kopfleiste, Kalender mit Datum, nichts doppelt | [ ] | [ ] | |
| B7 | Taschen (B), kombiniert **und** einzeln: Retail-Rahmen, Ecken sauber | [ ] | [ ] | |
| B8 | Charakterfenster (C), Händler, Questfenster: Metallrahmen ohne Lücken | [ ] | [ ] | |

## C · Kampf (≈ 2 min)

| # | Prüfen | Ja | Nein | Notiz |
|---|---|---|---|---|
| C1 | Im Kampf `/fbr` öffnen/schließen und einen Leisten-Schalter umlegen: **keine** „Aktion blockiert“-Meldung | [ ] | [ ] | |
| C2 | Nach dem Kampf greift die Änderung aus C1 | [ ] | [ ] | |

## D · Erweiterungen – je ein Stichprobenpunkt (≈ 10 min)

Steht eine Erweiterung auf Nein, bleibt sie bis zur Korrektur in der Beta-Tabelle „experimentell“.

| # | Erweiterung | Prüfen | Ja | Nein | Notiz |
|---|---|---|---|---|---|
| D1 | LevelUp | `/fbr levelup`: Vorschaufenster mit Stufe, Werten, neuen Zaubern | [ ] | [ ] | |
| D2 | Trainer | Klassenlehrer öffnen: jede Fähigkeit mit „Kaufen / Opt. / Nein“, Tooltip nennt die Spezialisierung; danach `/fbr trainer` | [ ] | [ ] | |
| D3 | Talents | Talentfenster (N): Pfad-Overlay; `/fbr spec` öffnet die Spezialisierungs-Seite | [ ] | [ ] | |
| D4 | Merchant | Händler mit Grauzeug + beschädigter Rüstung: repariert, verkauft, Chat-Meldung | [ ] | [ ] | |
| D5 | Tooltips | Maus über einen Spieler: Name + Lebensleiste in Klassenfarbe, Zeile „Ziel: …“ (wenn er etwas anvisiert) | [ ] | [ ] | |
| D6 | ItemLevel | Charakterfenster und Taschen: Zahl auf Ausrüstung; Teil wechseln → Durchschnitt ändert sich | [ ] | [ ] | |
| D7 | Gather | Ein Kraut/Erz sammeln → `/fbr gather` nennt den Fund, Punkt auf Weltkarte (M) und Minimap | [ ] | [ ] | |
| D8 | Reputation | Ein paar Ruf-Mobs/eine Quest: Rufleiste wechselt zu dieser Fraktion | [ ] | [ ] | |
| D9 | Quests | `/fbr quests`: Fenster öffnet sich; Questreihe sichtbar oder leer, aber ohne Fehler | [ ] | [ ] | |
| D10 | Journal | `/fbr journal`: Abenteuerführer im Retail-Look, ein Dungeon mit Bossen anklickbar | [ ] | [ ] | |
| D11 | FlightTimer | Flugmeister: Tooltip zeigt „Flugzeit“ (nach einem Flug); im Flug Countdown-Leiste. Welche Karte öffnet sich – alte Taxi-Karte oder Retail-Weltkarte? | [ ] | [ ] | Karte: |

## E · Nur wenn installiert (optional)

| # | Prüfen | Ja | Nein | Notiz |
|---|---|---|---|---|
| E1 | Mit ElvUI/Bartender/Bagnon/TipTac: eine Chat-Zeile „Rücksicht auf …“, der genannte Bereich bleibt im Look des anderen Addons | [ ] | [ ] | |
| E2 | Esc → Optionen → AddOns: gibt es unten Blizzards „Standard“-Knopf? (**nicht** klicken, nur melden) | [ ] | [ ] | |

---

Herkunft der Punkte: Kurzfassung 1–15, N1–N5 und A1–A2 aus `docs/questions.md`, ergänzt um je einen Punkt für die
Erweiterungen, die dort fehlten (Tooltips, Gather, Reputation, Quests, Journal), und das Addon-Icon. Nach der Rückmeldung
setze ich die Häkchen in `docs/progress.md`.
