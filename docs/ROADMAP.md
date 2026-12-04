# Roadmap – ForeverButRetail

Ideen und Prioritäten (Entwurf, 2026-12-04). Verbindlich ist der Nutzer; Detail-Checkliste: [progress.md](progress.md),
Weg zur öffentlichen Version: [release.md](release.md). Regel aus AGENTS.md: **Testschuld zuerst** – solange mehr Punkte
„Code fertig, ungetestet“ sind als getestet, kommen keine neuen Features.

## Jetzt (vor 1.0)

| # | Punkt | Warum | Wer |
|---|---|---|---|
| 1 | **Testsession 1** ([questions.md](questions.md)) – Blöcke A–E | 70 Punkte nur „Code fertig“; Simulator deckt Lua-/API-Fehler ab, nicht Aussehen und echte Server-Daten | Maintainer ingame, Agent wertet aus |
| 2 | Funde aus der Testsession beheben, `[~]` → `[x]` | Testschuld abbauen | Agent |
| 3 | Talent-Pfade für weitere Klassen | README „known limitations“; braucht den Baum-Dump je Klasse (einmal einloggen) | Maintainer Dump, Agent Daten |
| 4 | Lehrer-Bewertungen gegen den Lehrer-Dump prüfen | heute aus Classic-Wissen; Regel „Client-Dumps schlagen Handdaten“ | Agent nach Dump |
| 5 | Neue Forever-Dungeons: Instanz-/NPC-IDs aus `discovered` nachtragen | 4 Dungeons ohne Bossliste | Maintainer spielt, Agent trägt ein |
| 6 | Release-Feinschliff (release.md 10–12): einheitliche Begriffe, Hilfetexte, „Alles zurücksetzen“ | öffentliche Version soll ohne Erklärung funktionieren | Agent |

## Danach (1.x, nur nach OK)

- **Profile / Import-Export** der Einstellungen (release.md 11).
- **Weitere Sprachen** mit Englisch als Rückfall (frFR, esES, ruRU – nur mit Muttersprachler-Prüfung).
- **Journal:** Beute der Endgame-Dungeons prüfen (Loot-Check im Entwicklermodus, `lootCheck`).
- **Gather:** Export/Import der Fundorte zwischen Accounts (nur eigene Daten, keine fremden Datenbanken).
- **Simulator:** Szenarien für Bars/Frames/Setup-Assistent vertiefen (Wizard-Durchlauf, Layout wiederherstellen) und
  Mocks für C_Traits, damit „Nach Pfad verteilen“ mit einem Beispielbaum geprüft werden kann.
- **CI:** `tools/sim/lint.sh` + `tools/sim/run.sh` als GitHub-Action auf dem öffentlichen Zweig (braucht OK des Maintainers,
  siehe TODO-Jason.md).

## Ideen (ungeprüft, erst fragen)

- Retail-ähnliche **Beutebenachrichtigung** (Loot-Toasts) – nur Reskin, keine Kampflog-Abhängigkeit.
- **Gruppensuche-Hilfe** für die neuen Dungeons (Levelbereich, Eingang auf der Karte) – Group Finder fehlt in Forever.
- **Händler:** Ausrüstungsvergleich beim Kauf (Gegenstandsstufe) – nutzt ItemLevel.
- Bewusst **nicht**: alles, was Kampflog oder Aura-Scanning braucht (in Forever eingeschränkt), Daten-Scraping, Kopien
  fremder Addons, Dungeon-Karten (vom Nutzer gestrichen), „What's Next“ (gestrichen).
