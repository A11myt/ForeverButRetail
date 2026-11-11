local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- Mage tree 1112: Arkan 11582, Feuer 11594, Frost 11601 (order = spec index, like Data/Paladin.lua).
-- Spell IDs, ranks and rows from the in-game tree dump (treeDump.MAGE, client 1.60.1, 2026-11-09).
-- Point split per tree from common Forever leveling guides (via timesaver.gg, 2026-11-04 builds):
-- Frost 18/0/33 (Maxroll), Arcane 35/5/11 (Maxroll), Fire 18/31/2 (Wowhead). The guides give no
-- level order, so the order below is our own: main tree first up to its 31-point talent, rows
-- unlock every 5 points in a tree. ungeprüft: talent choices judged by name/effect, test in game.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

ns.TalentData.MAGE = {
    { -- Arkan 35/5/11: Arkanschlag/Arkane Geschosse, Klarheit, bis „Arkane Macht“ (31).
        key = "ARCANE",
        path = {
            { 6057, 2 },     -- Zauberstab-Spezialisierung 2/2 (T1, 1-2)
            { 28574, 3 },    -- Arkane Widerstandsfähigkeit 3/3 (T1, 3-5)
            { 11213, 5 },    -- Arkane Konzentration 5/5 (T2, 6-10): Freizauber
            { 11242, 3 },    -- Arkaner Einschlag 3/3 (T3, 11-13)
            { 400574, 1 },   -- Arkanschlag (T3, 14)
            { 400588, 2 },   -- Geschosssalve 2/2 (T2, 15-16)
            { 18462, 3 },    -- Arkane Meditation 3/3 (T4, 17-19)
            { 1326079, 1 },  -- Arkaner Zorn (T4, 20)
            { 12043, 1 },    -- Geistesgegenwart (T5, 21)
            { 11232, 5 },    -- Arkaner Geist 5/5 (T5, 22-26)
            { 15058, 3 },    -- Arkane Instabilität 3/3 (T6, 27-29)
            { 29441, 1 },    -- Magische Vereinnahmung 1/2 (T2, 30)
            { 12042, 1 },    -- Arkane Macht (T7, 31)
            { 11247, 2 },    -- Arkane Geometrie 2/2 (T3, 32-33)
            { 11237, 2 },    -- Verbesserte Kanalisierung 2/5 (T1, 34-35): Arkan 35
            { 18459, 5 },    -- Feuer: Verbrennung 5/5 (T1, 36-40): Krit für Arkanschlag
            { 29438, 3 },    -- Frost: Präzision 3/3 (T1, 41-43)
            { 11070, 2 },    -- Frost: Verbesserter Frostblitz 2/5 (T1, 44-45)
            { 11207, 5 },    -- Frost: Eissplitter 5/5 (T2, 46-50)
            { 11165, 1 },    -- Frost: Verbesserte Frostnova 1/2 (T2, 51): Frost 11
        },
    },
    { -- Feuer 18/31/2: Entzünden, Pyroschlag, bis „Verbrennung“ (31).
        key = "FIRE",
        path = {
            { 11069, 5 },    -- Beschleuniger 5/5 (T1, 1-5)
            { 11119, 5 },    -- Entzünden 5/5 (T2, 6-10)
            { 11366, 1 },    -- Pyroschlag (T3, 11)
            { 11078, 2 },    -- Verbesserter Feuerschlag 2/2 (T3, 12-13)
            { 11083, 2 },    -- Brennende Seele 2/3 (T3, 14-15)
            { 29074, 3 },    -- Meister der Elemente 3/3 (T4, 16-18): Mana zurück
            { 400624, 1 },   -- Aufwärmen (T4, 19)
            { 11095, 1 },    -- Verbessertes Versengen 1/3 (T4, 20)
            { 11115, 3 },    -- Kritische Masse 3/3 (T5, 21-23)
            { 11113, 1 },    -- Druckwelle (T5, 24)
            { 11103, 1 },    -- Einschlag 1/3 (T2, 25)
            { 11124, 3 },    -- Feuermacht 3/3 (T6, 26-28)
            { 11103, 3 },    -- Einschlag 3/3 (T2, 29-30)
            { 11129, 1 },    -- Verbrennung (T7, 31): Feuer 31
            { 6057, 2 },     -- Arkan: Zauberstab-Spezialisierung 2/2 (T1, 32-33)
            { 28574, 3 },    -- Arkan: Arkane Widerstandsfähigkeit 3/3 (T1, 34-36)
            { 11213, 5 },    -- Arkan: Arkane Konzentration 5/5 (T2, 37-41)
            { 11242, 3 },    -- Arkan: Arkaner Einschlag 3/3 (T3, 42-44)
            { 29441, 2 },    -- Arkan: Magische Vereinnahmung 2/2 (T2, 45-46)
            { 18462, 3 },    -- Arkan: Arkane Meditation 3/3 (T4, 47-49): Arkan 18
            { 29438, 2 },    -- Frost: Präzision 2/3 (T1, 50-51): Frost 2
        },
    },
    { -- Frost 18/0/33: Frostblitz und Blizzard, bis „Eisbarriere“ (31); der übliche Leveling-Build.
        key = "FROST",
        path = {
            { 11070, 5 },    -- Verbesserter Frostblitz 5/5 (T1, 1-5)
            { 11207, 5 },    -- Eissplitter 5/5 (T2, 6-10)
            { 11185, 3 },    -- Verbesserter Blizzard 3/3 (T3, 11-13): Flächenschaden
            { 1312002, 1 },  -- Eislanze (T3, 14)
            { 11165, 2 },    -- Verbesserte Frostnova 2/2 (T2, 15-16)
            { 11170, 3 },    -- Zertrümmern 3/3 (T4, 17-19)
            { 11958, 1 },    -- Eisblock (T4, 20)
            { 400647, 2 },   -- Eisige Finger 2/2 (T5, 21-22)
            { 11190, 3 },    -- Verbesserter Kältekegel 3/3 (T5, 23-25)
            { 11180, 5 },    -- Winterkälte 5/5 (T6, 26-30)
            { 11426, 1 },    -- Eisbarriere (T7, 31)
            { 12472, 1 },    -- Kälteeinbruch (T5, 32)
            { 11160, 1 },    -- Frost-Kanalisierung 1/3 (T3, 33): Frost 33
            { 6057, 2 },     -- Arkan: Zauberstab-Spezialisierung 2/2 (T1, 34-35)
            { 28574, 3 },    -- Arkan: Arkane Widerstandsfähigkeit 3/3 (T1, 36-38)
            { 11213, 5 },    -- Arkan: Arkane Konzentration 5/5 (T2, 39-43)
            { 11242, 3 },    -- Arkan: Arkaner Einschlag 3/3 (T3, 44-46)
            { 29441, 2 },    -- Arkan: Magische Vereinnahmung 2/2 (T2, 47-48)
            { 18462, 3 },    -- Arkan: Arkane Meditation 3/3 (T4, 49-51): Arkan 18
        },
    },
}
