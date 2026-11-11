local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- Warlock tree: Gebrechen, Dämonologie, Zerstörung (order = spec index, like Data/Paladin.lua).
-- Spell IDs, ranks and rows from the in-game tree dump (treeDump.WARLOCK, client 1.60.1, 2026-11-09).
-- Point split per tree from common Forever leveling guides (Maxroll via timesaver.gg, 2026-11-04):
-- Affliction 39/12/0, Demonology 15/36/0, Destruction 10/7/34. The guides give no level order
-- (Affliction starts with Improved Corruption), so the order below is our own: main tree first up to
-- its 31-point talent, rows unlock every 5 points in a tree. ungeprüft: test in game.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "WARLOCK" then
    return
end

ns.TalentData.WARLOCK = {
    { -- Gebrechen 39/12/0: Verderbnis und Entziehen, bis „Zermürben“ (31); schnellster Leveling-Weg.
        key = "AFFLICTION",
        path = {
            { 17810, 5 },    -- Verbesserte Verderbnis 5/5 (T1, 1-5)
            { 403511, 3 },   -- Verbessertes Entziehen 3/3 (T2, 6-8)
            { 437032, 2 },   -- Seelenernte 2/2 (T2, 9-10)
            { 18288, 1 },    -- Fluch verstärken (T3, 11)
            { 17783, 3 },    -- Teufelskonzentration 3/3 (T3, 12-14)
            { 18827, 2 },    -- Verbessertes Omen der Pein 2/2 (T3, 15-16)
            { 1310949, 5 },  -- Böswilligkeit 5/5 (T4, 17-21)
            { 18094, 2 },    -- Einbruch der Nacht 2/2 (T4, 22-23)
            { 18265, 1 },    -- Lebensentzug (T5, 24)
            { 17804, 3 },    -- Seelenentzug 3/3 (T5, 25-27)
            { 18271, 5 },    -- Schattenbeherrschung 5/5 (T6, 28-32)
            { 1316697, 1 },  -- Zermürben (T7, 33)
            { 427712, 3 },   -- Pandemie 3/3 (T3, 34-36)
            { 18174, 3 },    -- Unterdrückung 3/5 (T1, 37-39): Gebrechen 39
            { 18697, 5 },    -- Dämonologie: Dämonische Umarmung 5/5 (T1, 40-44)
            { 18705, 3 },    -- Dämonologie: Verbesserter Leerwandler 3/3 (T2, 45-47)
            { 18731, 3 },    -- Dämonologie: Teuflische Vitalität 3/3 (T2, 48-50)
            { 1235316, 1 },  -- Dämonologie: Dämonische Ägide 1/2 (T2, 51): Dämonologie 12
        },
    },
    { -- Dämonologie 15/36/0: starker Begleiter, bis „Dämonischer Pakt“ (31).
        key = "DEMONOLOGY",
        path = {
            { 18697, 5 },    -- Dämonische Umarmung 5/5 (T1, 1-5)
            { 18705, 3 },    -- Verbesserter Leerwandler 3/3 (T2, 6-8)
            { 18731, 2 },    -- Teuflische Vitalität 2/3 (T2, 9-10)
            { 18709, 2 },    -- Meister der Beschwörung 2/2 (T3, 11-12)
            { 18731, 3 },    -- Teuflische Vitalität 3/3 (T2, 13)
            { 18769, 2 },    -- Unheilige Macht 2/5 (T1, 14-15)
            { 18708, 1 },    -- Teufelsbeherrschung (T4, 16)
            { 1293695, 3 },  -- Dämonisches Brandmal 3/3 (T4, 17-19)
            { 440870, 1 },   -- Dezimierung 1/2 (T4, 20)
            { 19028, 1 },    -- Seelenverbindung (T5, 21)
            { 412732, 3 },   -- Dämonisches Wissen 3/3 (T5, 22-24)
            { 18769, 3 },    -- Unheilige Macht 3/5 (T1, 25)
            { 23785, 5 },    -- Meister der Dämonologie 5/5 (T6, 26-30)
            { 425464, 1 },   -- Dämonischer Pakt (T7, 31)
            { 18769, 5 },    -- Unheilige Macht 5/5 (T1, 32-33)
            { 1225214, 2 },  -- Dämonische Energien 2/2 (T2, 34-35)
            { 440870, 2 },   -- Dezimierung 2/2 (T4, 36): Dämonologie 36
            { 17810, 5 },    -- Gebrechen: Verbesserte Verderbnis 5/5 (T1, 37-41)
            { 403511, 3 },   -- Gebrechen: Verbessertes Entziehen 3/3 (T2, 42-44)
            { 437032, 2 },   -- Gebrechen: Seelenernte 2/2 (T2, 45-46)
            { 18288, 1 },    -- Gebrechen: Fluch verstärken (T3, 47)
            { 17783, 3 },    -- Gebrechen: Teufelskonzentration 3/3 (T3, 48-50)
            { 18827, 1 },    -- Gebrechen: Verbessertes Omen der Pein 1/2 (T3, 51): Gebrechen 15
        },
    },
    { -- Zerstörung 10/7/34: Schattenblitz und Feuer, bis „Verbrennen“ (31).
        key = "DESTRUCTION",
        path = {
            { 17793, 5 },    -- Verbesserter Schattenblitz 5/5 (T1, 1-5)
            { 17778, 3 },    -- Katastrophe 3/3 (T2, 6-8)
            { 18119, 2 },    -- Nachwirkung 2/5 (T2, 9-10)
            { 17959, 5 },    -- Verderben 5/5 (T3, 11-15)
            { 18135, 2 },    -- Intensität 2/3 (T4, 16-17)
            { 1293817, 1 },  -- Feuersbrunst (T4, 18)
            { 17927, 2 },    -- Peinigende Flammen 2/3 (T4, 19-20)
            { 1225228, 1 },  -- Omen der Verwüstung (T5, 21)
            { 412751, 3 },   -- Feuer und Schwefel 3/3 (T5, 22-24)
            { 17877, 1 },    -- Schattenbrand (T3, 25)
            { 426316, 5 },   -- Schatten und Flamme 5/5 (T6, 26-30)
            { 412758, 1 },   -- Verbrennen (T7, 31)
            { 17788, 3 },    -- Dunkle Macht 3/5 (T1, 32-34): Zerstörung 34
            { 17810, 5 },    -- Gebrechen: Verbesserte Verderbnis 5/5 (T1, 35-39)
            { 403511, 3 },   -- Gebrechen: Verbessertes Entziehen 3/3 (T2, 40-42)
            { 437032, 2 },   -- Gebrechen: Seelenernte 2/2 (T2, 43-44): Gebrechen 10
            { 18697, 5 },    -- Dämonologie: Dämonische Umarmung 5/5 (T1, 45-49)
            { 18694, 2 },    -- Dämonologie: Verbesserter Wichtel 2/3 (T1, 50-51): Dämonologie 7
        },
    },
}
