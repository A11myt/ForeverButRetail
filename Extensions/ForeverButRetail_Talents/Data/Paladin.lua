local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- One entry per tree, in the order Holy, Protection, Retribution (= spec index used by the
-- Trainer extension). Forever has one specialization per class; the three trees are trait node
-- groups of one C_Traits tree (Paladin tree 1100: Heilig 11486, Schutz 11541, Vergeltung 11559).
--
-- IMPORTANT: Forever's Paladin tree is redesigned – it is NOT the Classic 1.12 tree. All spell
-- IDs below come from the in-game tree dump (ForeverButRetailDB.modules.Talents.treeDump, client
-- 1.60.1, 2026-11-07), names as shown in the German client. Classic IDs map to other talents here.
--
-- path: beginner/leveling order from level 10 on. Step = { spellID, targetRank }:
-- "bring this talent to targetRank" (cumulative). Tiers (7 rows) assumed to unlock every 5
-- points in the tree; the order respects that (tier N reached after 5*(N-1) points).
-- Talent effects are judged by their names – verify in game and adjust.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "PALADIN" then
    return
end

ns.TalentData.PALADIN = {
    { -- Heilig: Heilung + Mana bis „Lichtwacht“ (32), Rest Heilig voll, dann Schutz. 51 Punkte.
        key = "HOLY",
        path = {
            { 20205, 5 },    -- Spiritueller Fokus 5/5 (T1, 1-5): kein Unterbrechen beim Heilen
            { 20237, 3 },    -- Heilendes Licht 3/3 (T2, 6-8): stärkere Heilung
            { 1310899, 2 },  -- Andacht 2/2 (T2, 9-10)
            { 20216, 1 },    -- Göttliche Gunst (T3, 11): Voraussetzung für Heiliger Schock
            { 20210, 5 },    -- Illumination 5/5 (T3, 12-16): Mana zurück bei Krits
            { 426065, 2 },   -- Lichtinfusion 2/2 (T4, 17-18)
            { 1310904, 2 },  -- Göttliche Präzision 2/2 (T4, 19-20)
            { 1328548, 1 },  -- Eid des Lichts (T4, 21)
            { 1311606, 1 },  -- Heiliger Schock (T5, 22)
            { 1328550, 2 },  -- Grenzenloses Licht 2/2 (T5, 23-24)
            { 1310905, 2 },  -- Geweihter Boden 2/2 (T5, 25-26)
            { 5923, 5 },     -- Heilige Kraft 5/5 (T6, 27-31)
            { 1310911, 1 },  -- Lichtwacht (T7, 32): Abschluss-Talent
            { 1237268, 2 },  -- Heiliges Medium 2/2 (T3, 33-34)
            { 429144, 2 },   -- Reinigende Macht 2/2 (T2, 35-36)
            { 20224, 5 },    -- Verbesserte Siegel 5/5 (T2, 37-41)
            { 20262, 5 },    -- Göttliche Stärke 5/5 (T1, 42-46): Heilig ist damit voll (46)
            { 20257, 5 },    -- Schutz: Göttliche Weisheit 5/5 (T1, 47-51)
        },
    },
    { -- Schutz: robust solo/tanken bis „Schildgeschworen“ (31), Rest Schutz, dann Heilig. 51 Punkte.
        key = "PROTECTION",
        path = {
            { 20127, 5 },    -- Verschanzen 5/5 (T1, 1-5)
            { 20189, 3 },    -- Präzision 3/3 (T2, 6-8): mehr Treffer
            { 1224697, 2 },  -- Heilige Pflicht 2/2 (T2, 9-10)
            { 20143, 5 },    -- Zähigkeit 5/5 (T3, 11-15): mehr Rüstung
            { 20468, 3 },    -- Verbesserter Zorn der Gerechtigkeit 3/3 (T4, 16-18): Bedrohung
            { 20096, 2 },    -- Vorahnung 2/5 (T4, 19-20)
            { 20925, 1 },    -- Heiliger Schild (T5, 21)
            { 1328546, 2 },  -- Stoizismus 2/2 (T5, 22-23)
            { 20177, 2 },    -- Abrechnung 2/5 (T5, 24-25)
            { 1311034, 3 },  -- Eiserner Glaube 3/3 (T6, 26-28)
            { 20177, 4 },    -- Abrechnung 4/5 (T5, 29-30): 30 Punkte für Stufe 7
            { 1328544, 1 },  -- Schildgeschworen (T7, 31): Abschluss-Talent
            { 20096, 5 },    -- Vorahnung 5/5 (T4, 32-34)
            { 20177, 5 },    -- Abrechnung 5/5 (T5, 35)
            { 20150, 2 },    -- Schild-Spezialisierung 2/2 (T3, 36-37)
            { 1311015, 1 },  -- Bollwerk des Templers (T3, 38)
            { 1310994, 1 },  -- Schnelles Richturteil (T4, 39)
            { 20487, 3 },    -- Verbesserter Hammer der Gerechtigkeit 3/3 (T3, 40-42)
            { 20174, 2 },    -- Gunst des Hüters 2/2 (T2, 43-44)
            { 20257, 5 },    -- Göttliche Weisheit 5/5 (T1, 45-49): Schutz ist damit voll (49)
            { 20262, 2 },    -- Heilig: Göttliche Stärke 2/5 (T1, 50-51)
        },
    },
    { -- Vergeltung: Zweihand-Leveling mit Siegel des Befehls bis „Entfesselter Zorn“ (31). 51 Punkte.
        key = "RETRIBUTION",
        path = {
            { 20101, 5 },    -- Segnung 5/5 (T1, 1-5)
            { 1311074, 3 },  -- Gesegnetes Richturteil 3/3 (T2, 6-8)
            { 25956, 2 },    -- Verbessertes Richturteil 2/2 (T2, 9-10)
            { 20375, 1 },    -- Siegel des Befehls (T3, 11): Haupt-Siegel beim Leveln
            { 26022, 2 },    -- Streben nach Gerechtigkeit 2/2 (T3, 12-13): schneller laufen
            { 9452, 2 },     -- Rechtschaffene Schwächung 2/3 (T3, 14-15)
            { 20111, 3 },    -- Zweihandwaffen-Spezialisierung 3/3 (T4, 16-18)
            { 1311087, 1 },  -- Heiliger Richter (T4, 19)
            { 9799, 1 },     -- Auge um Auge 1/2 (T4, 20)
            { 20049, 3 },    -- Rache 3/3 (T5, 21-23): mehr Schaden nach Krits
            { 20066, 1 },    -- Buße (T5, 24)
            { 9799, 2 },     -- Auge um Auge 2/2 (T4, 25)
            { 1311084, 5 },  -- Champion des Lichts 5/5 (T6, 26-30)
            { 1310735, 1 },  -- Entfesselter Zorn (T7, 31): Abschluss-Talent
            { 20117, 3 },    -- Überzeugung 3/3 (T2, 32-34)
            { 9452, 3 },     -- Rechtschaffene Schwächung 3/3 (T3, 35)
            { 9453, 2 },     -- Unumstößlicher Glaube 2/2 (T3, 36-37)
            { 20060, 5 },    -- Abwehr 5/5 (T1, 38-42)
            { 1328370, 2 },  -- Turn Evil 2/2 (T5, 43-44): Vergeltung ist damit voll (44)
            { 20262, 5 },    -- Heilig: Göttliche Stärke 5/5 (T1, 45-49): mehr Stärke
            { 20205, 2 },    -- Heilig: Spiritueller Fokus 2/5 (T1, 50-51)
        },
    },
}
