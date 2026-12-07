# Headless-WoW-Simulator (Linux, `lua5.1`)

Lädt Basis + Erweiterungen wie der Forever-Client, spielt Szenarien durch und meldet Lua-Fehler, Zugriffe auf
API, die es in Forever nicht gibt, Taint/Kampfsperre-Verstöße und fehlgeschlagene Prüfungen. Kein Rendering:
Aussehen und Positionen bleiben Ingame-Test.

```sh
tools/sim/run.sh                         # komplette Matrix, Exit ≠ 0 bei Fehlern (~15 s)
tools/sim/run.sh --quick                 # nur der Volllauf
tools/sim/run.sh --scenario merchant --verbose --chat   # ein Lauf, Tracebacks + Chat-Ausgabe
tools/sim/run.sh --only ForeverButRetail_Trainer --class MAGE --locale deDE --warnings
tools/sim/lint.sh                        # luacheck (.luacheckrc) + Locale-Prüfung (locales.py), Exit ≠ 0 bei Warnungen
python3 tools/sim/locales.py             # nur Locale-Prüfung: Keys in enUS/deDE, Hilfetext je Option
tools/sim/gen/generate.sh --pull         # blizzard-ui aktualisieren, Daten neu erzeugen
```

Voraussetzungen: `lua5.1`, `luacheck`, `python3`, `git`. Fehlt `blizzard-ui/`, klont `gen/generate.sh` es
(`Gethe/wow-ui-source`, Branch `forever`); `run.sh`/`lint.sh` rufen das bei Bedarf selbst auf.

## Was `run.sh` prüft

| Lauf | Zweck |
|---|---|
| Alle Addons, enUS, Paladin | erster Login, schreibt SavedVariables |
| Nach /reload, deDE | dieselben Szenarien mit den gespeicherten SavedVariables (bestehende Installation) |
| Jede Klasse | Klassen-Daten (Trainer, Talente) |
| Nur Basis + Erweiterung X / alle ohne X | jede Erweiterung läuft allein und fehlt ohne Folgefehler (AGENTS.md) |
| Mit Fremd-Addons | Attrappen aus `fixtures/compat` (ElvUI; Bartender4 + Bagnon + TipTac; SexyMap; BasicMinimap; Questie + Details! + WeakAuras): `ns:GetConflict`, Chat-Hinweis, Styling tritt zurück bzw. bleibt (`01b_compat`, `02_setup`); die SexyMap-Attrappe setzt eigene Minimap-Anker, die kein Hook verschieben darf (`17_minimap_bags_windows`); Questie-Tracker weicht den rechten Leisten aus (`01c_tracker`) |
| Selbsttest | `fixtures/ForeverButRetail_SimBroken` enthält absichtliche Fehler – alle müssen erkannt werden |

Gemeldet wird als **Fehler**: Lua-Laufzeit- und Syntaxfehler (mit Datei:Zeile), Aufruf undokumentierter
Funktionen (`C_Foo.Bar` fehlt in der API-Doku → `nil`-Aufruf), Registrieren unbekannter Events, neue Globals,
Überschreiben von Blizzard-Globals/-Methoden (Taint), Änderungen an geschützten Frames im Kampf
(`ADDON_ACTION_BLOCKED`), fehlende TOC-Dateien, nicht speicherbare SavedVariables. Als **Warnung** (mit
`--strict`, wie in `run.sh`, ebenfalls Fehler): bloßer Zugriff auf unbekannte Globals/API – erwartete,
abgesicherte Proben (`if X then`) stehen mit Begründung in `allow.lua`.

## Aufbau

| Datei | Inhalt |
|---|---|
| `sim.lua` | Kommandozeile, lädt Addons, führt Szenarien aus, `--save-sv`/`--sv` für den /reload-Lauf |
| `lib/loader.lua` | TOC-Parser, Ladereihenfolge (Abhängigkeiten, sonst alphabetisch), `(addonName, ns)`-Varargs, `.wip` wird übersprungen, SavedVariables vor `ADDON_LOADED` |
| `lib/engine.lua` | Globale Umgebung (Proxy: erkennt neue Globals/Taint), Auflösung unbekannter Namen gegen API-Doku und Blizzard-UI, Stubs mit plausiblen Rückgabewerten aus den Doku-Typen, simulierte Uhr (`C_Timer`, `OnUpdate`), Event-Bus |
| `lib/widgets.lua` | `CreateFrame` und Widget-Objekte: alle dokumentierten Methoden je Typ, die wichtigen mit Zustand (Show/Hide/OnShow, Anker, Skripte/Hooks, Events, Texturen, Text, Tooltips, Statusleisten); Blizzard-Templates/-Frames aus der XML samt `parentKey`-Kindern und Mixins |
| `lib/mocks.lua` | Lua-Erweiterungen des Clients (`strsplit`, `wipe` …), `hooksecurefunc`, Einheiten, Taschen, Händler, Beute, Flugmeister, Lehrer, Talentbaum (`world.talentTree`: `C_Traits`/`C_ClassTalents`, `PurchaseRank` mit freien Punkten und Voraussetzungen), CVars, `C_AddOns`, Settings, EditMode – alles über `Sim.world` steuerbar |
| `lib/report.lua` | Fehler/Warnungen/Prüfungen, Zusammenfassung |
| `scenarios/NN_name.lua` | ein Szenario je Datei, in Dateinamen-Reihenfolge (01_login immer zuerst) |
| `data/api.lua` | **generiert, eingecheckt**: dokumentierte Funktionen mit Rückgabetypen, Events, Enums, Konstanten, Strukturen, Widget-Methoden (aus `Blizzard_APIDocumentationGenerated`) |
| `.cache/framexml.lua` | **generiert, gitignored** (~3,5 MB): Globals, Mixins, Templates, Frames der Blizzard-UI – nur Dateien, die Forever lädt (Spieltyp `camelot`, Familie `mainline`) |
| `gen/` | Generatoren (`api_docs.lua`, `framexml.py`, `generate.sh`) |

## Neues Szenario

```lua
-- tools/sim/scenarios/10_example.lua
return {
    name = "reputation",
    needs = "ForeverButRetail_Reputation",   -- übersprungen, wenn die Erweiterung nicht geladen ist
    run = function(t)
        t.world.factions[72] = { name = "Stormwind", reaction = 5 }  -- Spielzustand vorbereiten
        t:Fire("FACTION_STANDING_CHANGED", 72, 5)  -- Event feuern (muss dokumentiert sein)
        t:Advance(1)                               -- Zeit vorspulen: Timer, OnUpdate, Animationen
        t:Check(t:Module("Reputation").enabled, "Modul aus")
    end,
}
```

Helfer: `t.world` (Spielzustand), `t.env` (globale Umgebung der Addons), `t.ns` (`ForeverButRetail`),
`t:Combat(true/false)`, `t:Slash("/fbr list")`, `t:Show/Hide(frameName)`, `t:CallBlizzard(name, ...)` (gehookte
Blizzard-Funktion aufrufen), `t:Calls(name)` / `t:CallArgs(name)` (Protokoll gestubbter Aufrufe),
`t:ChatContains(muster)`. Braucht ein Szenario eine API mit echtem Verhalten, den Mock in `lib/mocks.lua` ergänzen
(`C_*`-Mocks müssen dokumentiert sein, sonst meldet der Simulator den Mock selbst als Fehler).

## Grenzen

- Kein Rendering, kein Layout: `GetCenter` & Co. liefern Platzhalterwerte. Aussehen bleibt Ingame-Test.
- Blizzards Lua-Code läuft nicht; Mixin-Methoden sind leere Stubs, nur die gemockten APIs haben Verhalten.
  Ausnahme: einzelne OnLoad-Skripte, die nur Schlüssel verdrahten, sind in `lib/widgets.lua` (`BLIZZARD_ONLOAD`)
  nachgebildet (z. B. `HotKey`/`Count` der Aktionsknöpfe). Addons nur für den Login-Bildschirm (`AllowLoad: Glue`)
  werden nicht gelesen – ihre Attrappen-Vorlagen überschrieben sonst die echten.
  Wo Blizzard-Code Frames erst zur Laufzeit erzeugt (z. B. XP-Leisten), fehlen sie im Simulator.
- Der Talentbaum im Szenario `13_talents` ist ein Beispielbaum aus den eigenen Pfaden (`Data/<Klasse>.lua`), nicht der
  echte Forever-Baum: geprüft wird die Logik (Verteilen, Planen, Dump), nicht ob die Spell-IDs ingame stimmen.
- Rückgabewerte undokumentierter Mixins/C-Funktionen sind `nil`; nil-Prüfungen werden so geprüft, echte Daten nicht.
- Taint wird nur grob erkannt (Überschreiben von Globals/Methoden, geschützte Frames im Kampf), nicht über
  Blizzards Taint-Weitergabe.
- Bekannte Lücken (Review 2026-12-03): Skriptnamen werden nicht je Widget-Typ geprüft (`SetScript("OnClick")` auf
  einem Frame geht durch); Überschreiben bereits gecachter `C_*`-Stubs, Blizzard-Mixin-Tabellen oder Mixin-Methoden auf
  Blizzard-Frames wird nicht erkannt; Fehler, die die Addons selbst per `pcall` schlucken (Options-Callbacks), bleiben
  unsichtbar; `SetScript` nach `HookScript` behält die Hooks (Client verwirft sie).
- Die Simulation ersetzt das Spiel nicht – sie fängt Laufzeit- und API-Fehler früh ab.
