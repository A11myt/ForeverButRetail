local addonName, ns = ...

-- Points of the in-game test session (/fbr test, developer mode). Source: docs/testsession-checkliste.md –
-- keep both in sync (same IDs, so answers can be matched to the document and to docs/progress.md).
-- German only on purpose: a maintainer tool, the checklist document is German as well.
--
--   id      unique key, also used in the short answer ("alles Ja außer B3, D14")
--   section key of TEST_SESSION_SECTIONS
--   text    what to check (one or two short lines)
--   module  optional: module the point belongs to; not loaded/disabled → greyed out, counts as skipped
--   event   optional: event that makes this point relevant right now (one chat reminder per session)
--   optional  true: only if the situation applies (section E); open optional points do not block "done"

ns.TEST_SESSION_SECTIONS = {
    { key = "A", title = "A · Basis – Start & Einstellungen" },
    { key = "B", title = "B · Basis – Retail-Look" },
    { key = "C", title = "C · Kampf" },
    { key = "D", title = "D · Erweiterungen – je ein Stichprobenpunkt" },
    { key = "E", title = "E · Nur wenn installiert (optional)" },
}

ns.TEST_SESSION_ITEMS = {
    -- A · Basis – Start & Einstellungen
    { id = "A1", section = "A", text = "Login: Chat „ForeverButRetail v… geladen“, keine BugSack-Meldung" },
    { id = "A2", section = "A", module = "Setup",
      text = "/fbr setup → beide Haken → Übernehmen: Leisten springen ins Retail-Layout" },
    { id = "A3", section = "A", module = "Setup",
      text = "/fbr → Einrichtung → „Vorheriges Layout wiederherstellen“: altes Layout kommt zurück (dann A2 erneut)" },
    { id = "A4", section = "A", module = "Bars",
      text = "/fbr → „Aktionsleisten“: Schalter aus/an wirkt sofort; „Einstellungen zurücksetzen“ (2×) springt zurück" },
    { id = "A5", section = "A", text = "/fbr help: Grundbefehle + ein Befehl je Erweiterung, keine kaputten Zeichen" },
    { id = "A6", section = "A",
      text = "Addon-Liste (Charakterauswahl): eigenes Icon, Erweiterungen eingeklappt unter der Basis" },
    { id = "A7", section = "A",
      text = "/fbr report: Fenster mit Bericht, „Alles markieren“ + Strg+C kopiert ihn; kein Charaktername darin" },
    { id = "A8", section = "A",
      text = "Fehlerbericht bei Fehlern: Knopf „Abschalten: Modul (n)“ schaltet es ab; Knöpfe passen ins Fenster, Modul-Tooltip in den Optionen nennt die Fehlerzahl" },

    -- B · Basis – Retail-Look
    { id = "B1", section = "B", module = "Bars",
      text = "Aktionsleisten, Haltung/Begleiter: Retail-Rahmen, Tastenkürzel und Stapelzahl lesbar" },
    { id = "B2", section = "B", module = "Bars", text = "Mikromenü + Taschenleiste: Retail-Knöpfe, keine Stein-Platte" },
    { id = "B3", section = "B", module = "Bars",
      text = "XP-Leiste: schlank, ausgeruht = blau, Maus darüber zeigt „EP: … (x %)“" },
    { id = "B4", section = "B", module = "Frames",
      text = "Einheitenfenster Spieler/Ziel/Ziel des Ziels: Retail-Rahmen, grüne Lebensleiste" },
    { id = "B5", section = "B", module = "Frames", text = "Zauber wirken: Zauberleiste im Retail-Look, nicht verrutscht" },
    { id = "B6", section = "B", module = "Frames", text = "Minimap: Ring, Kopfleiste, Kalender mit Datum, nichts doppelt" },
    { id = "B7", section = "B", module = "Frames", event = "BAG_OPEN",
      text = "Taschen (B), kombiniert und einzeln: Retail-Rahmen, Ecken sauber" },
    { id = "B8", section = "B", module = "Frames",
      text = "Charakterfenster (C), Händler, Questfenster: Metallrahmen ohne Lücken" },

    -- C · Kampf
    { id = "C1", section = "C", event = "PLAYER_REGEN_DISABLED",
      text = "Im Kampf /fbr öffnen/schließen und einen Leisten-Schalter umlegen: keine „Aktion blockiert“-Meldung" },
    { id = "C2", section = "C", event = "PLAYER_REGEN_ENABLED", text = "Nach dem Kampf greift die Änderung aus C1" },

    -- D · Erweiterungen
    { id = "D1", section = "D", module = "LevelUp", text = "/fbr levelup: Vorschaufenster mit Stufe, Werten, neuen Zaubern" },
    { id = "D2", section = "D", module = "Trainer", event = "TRAINER_SHOW",
      text = "Klassenlehrer: jede Fähigkeit mit „Kaufen/Opt./Nein“, Tooltip nennt die Spezialisierung; dann /fbr trainer" },
    { id = "D3", section = "D", module = "Talents",
      text = "Talentfenster (N): Pfad-Overlay; /fbr spec öffnet die Spezialisierungs-Seite" },
    { id = "D4", section = "D", module = "Merchant", event = "MERCHANT_SHOW",
      text = "Händler mit Grauzeug + beschädigter Rüstung: repariert, verkauft, Chat-Meldung" },
    { id = "D5", section = "D", module = "Tooltips",
      text = "Maus über einen Spieler: Name + Lebensleiste in Klassenfarbe, Zeile „Ziel: …“" },
    { id = "D6", section = "D", module = "ItemLevel",
      text = "Charakterfenster und Taschen: Zahl auf Ausrüstung; Teil wechseln → Durchschnitt ändert sich" },
    { id = "D7", section = "D", module = "Gather",
      text = "Kraut/Erz sammeln → /fbr gather nennt den Fund, Punkt auf Weltkarte (M) und Minimap" },
    { id = "D8", section = "D", module = "Reputation", text = "Ein paar Ruf-Mobs/eine Quest: Rufleiste wechselt zu dieser Fraktion" },
    { id = "D9", section = "D", module = "Quests", text = "/fbr quests: Fenster öffnet sich; Questreihe sichtbar oder leer, ohne Fehler" },
    { id = "D10", section = "D", module = "Journal",
      text = "/fbr journal: Abenteuerführer im Retail-Look, ein Dungeon mit Bossen anklickbar" },
    { id = "D11", section = "D", module = "FlightTimer", event = "TAXIMAP_OPENED",
      text = "Flugmeister: Tooltip „Flugzeit“ (nach 1 Flug), im Flug Countdown. Notiz: Taxi- oder Retail-Karte?" },
    -- Extensions from the 2026-12-07 sync (PR #16): one sample point each.
    { id = "D12", section = "D", module = "AltStock", event = "BANKFRAME_OPENED",
      text = "Bank öffnen, Twink einloggen: Gegenstands-Tooltip nennt den Bestand des anderen Charakters; /fbr alts" },
    { id = "D13", section = "D", module = "AutoQuest", event = "QUEST_DETAIL",
      text = "Questgeber ansprechen: Quest wird automatisch angenommen; mit gedrückter Umschalttaste nicht" },
    { id = "D14", section = "D", module = "Chat",
      text = "Chat: Spielernamen in Klassenfarbe; eine URL ist anklickbar und öffnet das Kopierfeld" },
    { id = "D15", section = "D", module = "Durability", event = "MERCHANT_SHOW",
      text = "Rüstung beschädigt: Warnung unter der Schwelle; beim Händler Reparatur-Erinnerung mit Kosten" },
    { id = "D16", section = "D", module = "GearAdvisor",
      text = "/fbr gear: Fenster je Ausrüstungsplatz; grüner Pfeil auf einem besseren Taschen-Gegenstand" },
    { id = "D17", section = "D", module = "InstanceLimit",
      text = "Dungeon betreten und verlassen: /fbr instances zählt den Lauf" },
    { id = "D18", section = "D", module = "LFG",
      text = "Gruppensuche (Auge) → Durchsuchen: Filterleiste darunter, „Suchen: DE + EN“ ohne Fehlermeldung; /fbr lfg" },
    { id = "D19", section = "D", module = "Library",
      text = "/fbr books: Liste mit Fundorten, Klick setzt einen Wegpunkt auf der Karte" },
    { id = "D20", section = "D", module = "MapMarkers",
      text = "Strg+Klick auf die Weltkarte zweimal: /fbr way listet beide, Ankunftszeit unter der Entfernung" },
    { id = "D21", section = "D", module = "MapUtilities",
      text = "Weltkarte (M): Spieler- und Maus-Koordinaten; Kontinentkarte zeigt Stufenbereiche je Zone" },
    { id = "D22", section = "D", module = "MasterCraft", event = "TRADE_SKILL_SHOW",
      text = "Berufsfenster: Suchfeld/Filter und Reagenzien „hast/brauchst“ neben dem Rezept" },
    { id = "D23", section = "D", module = "PriceTip",
      text = "Maus über einen Gegenstand in der Tasche: Verkaufswert, Stapelwert und Anzahl im Tooltip" },
    { id = "D24", section = "D", module = "RareScan",
      text = "Seltenen Mob anvisieren (silberner Drache): Ton + Chat, /fbr rares listet ihn, Marker auf der Karte" },
    { id = "D25", section = "D", module = "Statistics",
      text = "/fbr stats: Statistik-Fenster mit Zahlen seit Installation; /fbr played zeigt die Spielzeit je Charakter" },
    { id = "D26", section = "D", module = "Waypoint",
      text = "Nur wenn eingeschaltet: Quest verfolgen → Bildschirm-Pfeil mit Entfernung und Zielname" },
    { id = "D27", section = "D", module = "XPView",
      text = "/fbr xp: HUD mit EP/Stunde und Zeit bis Level, verschiebbar; nach ein paar Kills plausible Werte" },
    { id = "D28", section = "D", module = "LayerSwap",
      text = "/fbr layer → „Layer wechseln“: Status zählt Anfragen, nach Einladung Wechsel erkannt und Gruppe verlassen" },

    -- E · Nur wenn installiert
    { id = "E1", section = "E", optional = true,
      text = "ElvUI/Bartender/Bagnon/TipTac: Chat „Rücksicht auf …“, Bereich bleibt im Look des anderen Addons" },
    { id = "E2", section = "E", optional = true,
      text = "Esc → Optionen → AddOns: gibt es unten Blizzards „Standard“-Knopf? (nicht klicken, nur melden)" },
}
