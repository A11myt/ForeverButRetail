<p align="center"><img src="docs/brand/banner.png" alt="ForeverButRetail – Retail comfort and look for WoW Forever" width="100%"></p>

# ForeverButRetail

Retail comfort and Retail look for **World of Warcraft: Forever** – modern action bars, unit frames and
minimap art, a Retail-style Adventure Guide and many small helpers. *Deutsch weiter unten.*

## Installation

**WowUp:** *Get Addons → Install from URL* → paste `https://github.com/A11myt/ForeverButRetail`. WowUp then
updates it like any other add-on.

**By hand:**

1. Download `ForeverButRetail-<version>.zip` from the [releases](https://github.com/A11myt/ForeverButRetail/releases).
2. Unzip it into `World of Warcraft\_forever_\Interface\AddOns` (you get `ForeverButRetail` and several
   `ForeverButRetail_*` folders).
3. Start the game. On the first login a short setup asks whether to apply the Retail layout and the
   comfort settings – nothing is changed without your OK.

Settings: **Esc → Options → AddOns → ForeverButRetail**, or type `/fbr`.

## What's inside

The base add-on (always on, each part can be switched off):

- **Retail look** for action bars, buttons, bags, micro menu, XP bar, unit frames, cast bar and minimap.
- **Setup**: optional Retail Edit Mode layout and comfort settings (with undo), quest trackers kept clear
  of the right action bars.

Extensions – separate add-ons, listed under ForeverButRetail in the add-on list, each can be disabled:

| Extension | What it does |
|---|---|
| Journal | Adventure Guide for all dungeons incl. the 9 new Forever dungeons: bosses with models, loot (learned + tables), tips, dungeon quests and attunements, entrances on the world map, boss info in tooltips |
| Talents | Talent paths (Paladin, Mage, Warlock) with highlights, "spend by path", and your **own plan** for every class |
| Trainer | Recommendations per specialization at the class trainer |
| LevelUp | Level-up window: stat gains, new spells, next talent point |
| Gather | Remembers herb and ore spots (world map + minimap); which ores and herbs grow in a zone and which zones fit your skill |
| Quests | Quest list by priority and quest chain timeline |
| Tooltips | Class colours, the unit's target, item level |
| ItemLevel | Item level on equipment in the character frame, bags and bank |
| FlightTimer | Learns flight durations, countdown while flying |
| Merchant | Auto repair (guild bank first), sell grey items, fast auto loot, loot icon over corpses – each switchable |
| Reputation | Reputation bar follows the faction you are gaining reputation with, like Retail |

## Screenshots

*Screenshots follow with the first public release.*

<!-- Screenshot slots (files in docs/screenshots/, names and shot list in docs/screenshots/README.md).
     Replace this comment with the table once the images exist:
| | |
|---|---|
| ![Action bars before/after](docs/screenshots/01-bars.png) | ![Adventure Guide with the Forever dungeons](docs/screenshots/02-journal-grid.png) |
| ![Boss page with loot and tips](docs/screenshots/03-journal-boss.png) | ![Talent path overlay](docs/screenshots/04-talents.png) |
| ![Trainer recommendations](docs/screenshots/05-trainer.png) | ![World map with gathering spots and entrances](docs/screenshots/06-worldmap.png) |
| ![Level-up window](docs/screenshots/07-levelup.png) | ![Setup wizard](docs/screenshots/08-setup.png) |
-->

## Commands

`/fbr help` lists every command of the loaded modules with a short description. The most important ones:

| Command | What it does |
|---|---|
| `/fbr` | open the settings |
| `/fbr setup` | open the setup wizard again (Retail layout, comfort settings) |
| `/fbr list` · `/fbr enable <module>` · `/fbr disable <module>` | modules and switching them |
| `/fbr reset <module>` · `/fbr reset all` | settings back to defaults (type twice to confirm; collected data is kept) |
| `/fbr report` | bug report to copy: versions, modules, other add-ons and the last errors (no character name or paths) |
| `/fbr journal` · `/fbr talents` · `/fbr quests` · `/fbr gather` · `/fbr trainer` · `/fbr levelup` | extensions |

Every option has a help text in the settings. Every module page ends with **Reset settings**; the main page has
**Reset all settings** (both need a second click). Gathering spots, flight times and journal finds are never deleted
by a reset, and the Retail layout and comfort settings stay as chosen in the setup wizard.

## Works with other UI add-ons

If another add-on already takes over a part of the interface, ForeverButRetail leaves that part alone and says so
once in chat after login. Turn this off with *Respect other UI add-ons* (General settings, applies after `/reload`).

| Part we step back from | When one of these is loaded |
|---|---|
| Action buttons | ElvUI, Bartender4, Dominos, Masque |
| Bar art (gryphons, XP bar) | ElvUI, Bartender4, Dominos |
| Unit frames | ElvUI, Shadowed Unit Frames, PitBull 4, X-Perl, Unhalted Unit Frames |
| Cast bar | ElvUI, Quartz, Gnosis |
| Bags | ElvUI, Bagnon, AdiBags, ArkInventory, BetterBags, Baganator |
| Minimap | ElvUI, SexyMap, BasicMinimap |
| Blizzard windows | ElvUI, Aurora, AddOnSkins |
| Tooltips | ElvUI, TipTac, TinyTooltip |
| Retail layout (setup) | ElvUI |

Everything else (extensions like the journal, level-up window or flight timer) keeps working next to them.

## Beta – known limitations

This is a **beta**. Built for WoW Forever (Interface 16001), which differs from Classic in many places.

- **Talent paths** exist for Paladin, Mage and Warlock (point split from common Forever leveling guides);
  other classes can still plan their own path. More classes follow.
- **Trainer ratings** are hand-made and not yet checked for every class.
- **New Forever dungeons**: levels and bosses from public guides; four of them have no known boss list yet –
  the journal records bosses on your first run. Their quests have no IDs yet (English names, no progress).
- **Endgame loot tables** (level 50+) are not yet verified.
- Bugs and ideas: please open an issue. For a bug, type `/fbr report`, click **Select all**, press Ctrl+C and paste
  the text into the issue – it lists versions, enabled modules, other add-ons and ForeverButRetail's recent errors
  (also those BugGrabber caught), without character name, realm or local paths.

## Notes

- Licence: MIT (see `LICENSE`). Own textures, logo and banner are CC0 (`Media/LICENSES.md`); Blizzard art is only
  referenced by its game path.
- Unofficial fan project, not affiliated with or endorsed by Blizzard Entertainment.

---

## Deutsch

Retail-Komfort und Retail-Look für **WoW Forever**.

**Installation mit WowUp:** *Addons holen → Von URL installieren* → `https://github.com/A11myt/ForeverButRetail`
einfügen; Updates kommen dann automatisch. **Von Hand:** Zip aus den Releases nach `World of Warcraft\_forever_\Interface\AddOns` entpacken, Spiel starten. Beim ersten
Login fragt eine kurze Einrichtung, ob Retail-Layout und Komfort-Einstellungen gesetzt werden – ohne dein OK
wird nichts geändert. Einstellungen: **Esc → Optionen → AddOns → ForeverButRetail** oder `/fbr`.

Enthalten sind die Basis (Retail-Look, Einrichtung) und die oben aufgeführten Erweiterungen – jede einzeln
abschaltbar.

**Befehle:** `/fbr help` zeigt alle Befehle mit kurzer Beschreibung. `/fbr reset <Modul>` bzw. `/fbr reset all`
(zweimal eingeben) setzt Einstellungen auf Standard; in den Einstellungen hat jede Modulseite unten „Einstellungen
zurücksetzen“, die Hauptseite „Alle Einstellungen zurücksetzen“. Gesammelte Daten (Sammelorte, Flugzeiten,
Journal-Funde) bleiben dabei immer erhalten.

**Andere UI-Addons:** Übernimmt ein anderes Addon einen Bereich (Tabelle oben, z. B. ElvUI alles, Bartender die
Aktionsleisten, Bagnon die Taschen, TipTac die Tooltips), lässt ForeverButRetail ihn unangetastet und meldet das
einmal im Chat. Abschaltbar über „Rücksicht auf andere UI-Addons“ (Allgemein, gilt nach `/reload`).

**Beta:** Talent-Pfade bisher für Paladin, Magier und Hexenmeister; Lehrer-Bewertungen und Endgame-Beute noch
nicht vollständig geprüft; bei den neuen Forever-Dungeons fehlen teils Bosslisten und Quest-IDs (werden beim
Spielen ergänzt). Fehler und Ideen bitte als Issue melden – bei Fehlern mit dem Text aus `/fbr report` („Alles
markieren“, Strg+C): Versionen, Module, andere Addons und die letzten Fehler, ohne Charaktername, Realm und Pfade.
