# ForeverButRetail – Funktionsübersicht

Retail-Komfort für WoW Forever: Reskin + Zusatzmodule, jedes einzeln an-/abschaltbar
(Esc → Optionen → AddOns → ForeverButRetail, oder `/fbr`). Die Basis liefert den Retail-Look; alles
andere sind eigene Erweiterungen, die eingeklappt unter der Basis in der Addon-Liste stehen.

Befehle: `/fbr` (Optionen) · `/fbr list` · `/fbr enable|disable <Modul>` · plus die Modul-Befehle unten.

## Aussehen (Basis)

| Bereich | Was | 
|---|---|
| **Bars** | Retail-Aktionsleisten (Metallrahmen, Hover-Glühen, goldener Aktiv-Rahmen), Mikromenü, Taschenleiste, XP-/Rufleiste mit Retail-Rahmen und Prozent-Text, Original-Retail-Grafik aus dem Client |
| **Frames** | Retail-Grafik für Einheitenfenster, Zauberleiste, Minimap (Retail-Knopf-Anordnung), Taschen und Blizzard-Fenster |
| **Setup** | Retail-Layout + Komfort-CVars automatisch (mit Assistent, rückgängig möglich), Rücksicht auf andere UI-Addons |

## Komfort-Erweiterungen

| Modul | Befehl | Was es leichter macht |
|---|---|---|
| **LevelUp** | `/fbr levelup` | RPG-Level-Up-Banner mit Attributen, neuen Zaubern, Talenthinweis |
| **Talents** | `/fbr talents` | Talent-Pfade (Presets + eigener Plan) als Overlay im Talentfenster |
| **Trainer** | `/fbr trainer` | Zauber-Empfehlungen nach Spezialisierung beim Lehrer |
| **Gather** | `/fbr gather` | Sammelorte automatisch merken, Pins auf Welt-/Minimap, Erz-/Kräuter-Skill je Zone |
| **Quests** | `/fbr quests` | Questreihen-Timeline mit Lore |
| **Journal** | `/fbr journal` | Abenteuerführer: Dungeons, Bosse, Beute, Eingänge auf der Karte |
| **Tooltips** | – | Spieler in Klassenfarbe, Ziel der Einheit, Gegenstandsstufe |
| **ItemLevel** | – | Gegenstandsstufe auf Ausrüstung (Charakter, Taschen, Bank) + Ø im Charakterfenster |
| **FlightTimer** | – | Flugzeiten lernen, Countdown im Flug, Zeit im Flugmeister-Tooltip |
| **Merchant** | – | Auto-Reparatur (Gildenbank zuerst), Grauzeug verkaufen, schnelles Plündern, Plünder-Symbol |
| **Reputation** | – | Rufleiste folgt automatisch der Fraktion mit Rufgewinn |
| **Statistics** | `/fbr stats` | Statistik-Fenster (Gold, Quests, Tode, Kills, Zonen …), pro Charakter + account-weit |
| **MasterCraft** | `/fbr craft` | Berufe-Panel: Reagenzien hast/brauchst, Rezept-Suche, Craft-Warteschlange |
| **GearAdvisor** | `/fbr gear` | Upgrade-Berater: Stat-Score, grüner Pfeil auf besseren Taschen-Items, Tooltip-Zeile, „Bestes anlegen" |
| **MapUtilities** | – | Weltkarten-Koordinaten, Stufenbereich je Zone, anpassbare Karte (Größe/Deckkraft/verschiebbar) |
| **AutoQuest** | – | Quests automatisch annehmen (optional abgeben/Gossip überspringen); Umschalt hält an; Standard vorsichtig |

## Gut zu wissen

- **Entwicklermodus** (Optionen → Allgemein): Selbsttest beim Login + Dumps; für normales Spielen aus.
- **Kampf**: Alles Layout-Relevante passiert nur außerhalb des Kampfes – keine gesperrten Aktionen.
- **Andere UI-Addons**: Übernimmt ElvUI/Bartender/Mapster/… einen Bereich, tritt ForeverButRetail dort
  zurück (Option „Rücksicht auf andere UI-Addons").
- Geplante Erweiterungen und Optimierungen stehen in [TODO.md](TODO.md).
