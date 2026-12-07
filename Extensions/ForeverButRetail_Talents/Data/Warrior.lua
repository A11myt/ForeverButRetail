local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- One entry per tree, in the order Arms, Fury, Protection (= spec index used by the Trainer/GearAdvisor
-- extensions). Forever has one specialization per class; the three trees are trait node groups of one
-- C_Traits tree (Warrior tree 1117: Waffen/Arms 11650, Furor/Fury 11657, Schutz/Protection 11670).
--
-- IMPORTANT: Forever's Warrior tree is redesigned – NOT the Classic 1.12 tree. All spell IDs/ranks/rows
-- below come from the in-game tree dump (ForeverButRetailDB.modules.Talents.treeDump, client 1.60.1,
-- 2026-11-24) and are validated by tools\check-talents.ps1. Names as shown in the German client.
--
-- path: beginner/leveling order from level 10 on. Step = { spellID, targetRank } – bring this talent to
-- targetRank (cumulative). Tiers (7 rows) unlock every 5 points spent in the tree; the order respects
-- that. The point distribution follows common Forever guides (Nutzer-Entscheidung) – ungeprüft, verify
-- in game. Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "WARRIOR" then
    return
end

ns.TalentData.WARRIOR = {
    { -- Waffen (Arms): 2H-DPS, Weg zu „Tödlicher Stoß" (Mortal Strike, T7). 31 Punkte.
        key = "ARMS",
        path = {
            { 16462, 5 },    -- Abwehr 5/5 (T1, 1-5): Parieren
            { 12295, 3 },    -- Verbesserter Taktiker 3/3 (T2, 6-8): Wut bei Haltungswechsel halten
            { 12290, 2 },    -- Verbessertes Überwältigen 2/2 (T2, 9-10)
            { 12834, 3 },    -- Tiefe Wunden 3/3 (T3, 11-13): Blutung bei Krit
            { 12296, 1 },    -- Aggressionskontrolle 1/1 (T3, 14)
            { 12286, 1 },    -- Verbessertes Verwunden 1/3 (T1, 15): Zugangspunkt für Reihe 4
            { 12163, 3 },    -- Zweihandwaffen-Spezialisierung 3/3 (T4, 16-18): mehr 2H-Schaden
            { 1310222, 1 },  -- Aufspießender Stoß 1/1 (T4, 19): Krit-Schadensbonus
            { 16493, 2 },    -- Durchbohren 2/2 (T4, 20-21)
            { 1290261, 5 },  -- Waffenmeister 5/5 (T5, 22-26)
            { 12289, 3 },    -- Verbesserte Kniesehne 3/3 (T6, 27-29)
            { 12862, 1 },    -- Verbessertes Zerschmettern 1/2 (T6, 30)
            { 12294, 1 },    -- Tödlicher Stoß (T7, 31): Mortal Strike – Schlüsselfähigkeit
        },
    },
    { -- Furor (Fury): Dualwield-DPS, über „Todeswunsch" zu „Blutdurst" (Bloodthirst, T7). 31 Punkte.
        key = "FURY",
        path = {
            { 12320, 5 },    -- Grausamkeit 5/5 (T1, 1-5): Kritchance
            { 12322, 5 },    -- Entfesselter Zorn 5/5 (T2, 6-10): zusätzliche Wut
            { 12317, 5 },    -- Wutanfall 5/5 (T3, 11-15): Tempo nach Krit
            { 23584, 5 },    -- Beidhändigkeits-Spezialisierung 5/5 (T4, 16-20): Offhand-Schaden
            { 12328, 1 },    -- Todeswunsch (T5, 21): Death Wish
            { 20500, 2 },    -- Verbesserte Berserkerwut 2/2 (T5, 22-23)
            { 1323967, 2 },  -- Blutgier 2/2 (T5, 24-25)
            { 1310315, 2 },  -- Verbesserter Wirbelwind 2/2 (T6, 26-27)
            { 12319, 3 },    -- Schlaghagel 3/3 (T6, 28-30)
            { 23881, 1 },    -- Blutdurst (T7, 31): Bloodthirst – Schlüsselfähigkeit
        },
    },
    { -- Schutz (Protection): Tank, Weg zu „Schildschlag" (Shield Slam, T7). 33 Punkte.
        key = "PROTECTION",
        path = {
            { 12298, 5 },    -- Schild-Spezialisierung 5/5 (T1, 1-5): Wut beim Blocken
            { 12297, 5 },    -- Vorahnung 5/5 (T2, 6-10): Verteidigungswertung
            { 12313, 3 },    -- Verbessertes Entwaffnen 3/3 (T3, 11-13)
            { 12792, 3 },    -- Trotz 3/3 (T3, 14-16): mehr Bedrohung
            { 12975, 1 },    -- Letztes Gefecht 1/1 (T3, 17): Notfall-Leben
            { 1310316, 1 },  -- Meister der Verteidigung 1/2 (T3, 18)
            { 12308, 3 },    -- Verbessertes Rüstung zerreißen 3/3 (T4, 19-21)
            { 12311, 2 },    -- Verbesserter Schildhieb 2/2 (T4, 22-23)
            { 29787, 3 },    -- Fokussierte Wut 3/3 (T5, 24-26)
            { 12809, 1 },    -- Erschütternder Schlag 1/1 (T5, 27): Betäubung
            { 16538, 5 },    -- Bastion 5/5 (T6, 28-32)
            { 23922, 1 },    -- Schildschlag (T7, 33): Shield Slam – Schlüsselfähigkeit
        },
    },
}
