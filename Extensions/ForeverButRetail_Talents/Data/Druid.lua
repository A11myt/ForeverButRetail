local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- One entry per tree, in the order Balance, Feral, Restoration (= spec index used by the Trainer/
-- GearAdvisor extensions). Forever has one specialization per class; the three trees are trait node
-- groups of one C_Traits tree (Druid tree 1089: Gleichgewicht/Balance 11328, Wilder Kampf/Feral 11347,
-- Wiederherstellung/Restoration 11340).
--
-- IMPORTANT: Forever's Druid tree is redesigned – NOT the Classic 1.12 tree. All spell IDs/ranks/rows
-- below come from the in-game tree dump (ForeverButRetailDB.modules.Talents.treeDump, client 1.60.1,
-- 2026-11-24) and are validated by tools\check-talents.ps1. Names as shown in the German client.
--
-- path: beginner/leveling order from level 10 on. Step = { spellID, targetRank } (cumulative). Tiers (7
-- rows) unlock every 5 points spent in the tree; the order respects that. Point distribution from common
-- Forever guides – ungeprüft, verify in game. Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "DRUID" then
    return
end

ns.TalentData.DRUID = {
    { -- Gleichgewicht (Balance): Zaubercaster, Weg zu „Moonkingestalt". ~33 Punkte.
        key = "BALANCE",
        path = {
            { 16814, 5 },    -- Verbesserter Zorn 5/5 (T1, 1-5)
            { 16845, 3 },    -- Mondschein 3/3 (T2, 6-8): Manakosten senken
            { 1223082, 2 },  -- Erhabenheit der Natur 2/2 (T2, 9-10)
            { 16918, 3 },    -- Verbesserte Wucherwurzeln 3/3 (T3, 11-13)
            { 1223083, 1 },  -- Pracht der Natur 1/1 (T3, 14)
            { 16821, 1 },    -- Verbessertes Mondfeuer 1/2 (T2, 15)
            { 16850, 5 },    -- Verbessertes Sternenfeuer 5/5 (T4, 16-20)
            { 16909, 3 },    -- Rache 3/5 (T4, 21-23)
            { 408248, 3 },   -- Finsternis 3/3 (T5, 24-26)
            { 17245, 2 },    -- Wildes Wachstum 2/2 (T5, 27-28)
            { 16880, 1 },    -- Anmut der Natur 1/1 (T5, 29)
            { 16896, 3 },    -- Mondfuror 3/5 (T6, 30-32): mehr Arkan-/Naturschaden
            { 24858, 1 },    -- Moonkingestalt (T7, 33): Moonkin-Form – Schlüsselfähigkeit
        },
    },
    { -- Wilder Kampf (Feral): Katze/Bär, über „Rudelführer" zum Capstone. ~31 Punkte.
        key = "FERAL",
        path = {
            { 17056, 5 },    -- Ingrimm 5/5 (T1, 1-5): Kritchance
            { 16947, 3 },    -- Instinkt der Wildnis 3/3 (T2, 6-8)
            { 16929, 2 },    -- Dickes Fell 2/2 (T2, 9-10)
            { 16966, 3 },    -- Schreddernde Angriffe 3/3 (T3, 11-13): Schreddern billiger
            { 16942, 2 },    -- Geschärfte Klauen 2/2 (T3, 14-15)
            { 16958, 2 },    -- Blutraserei 2/2 (T4, 16-17)
            { 16972, 3 },    -- Raubtierschläge 3/3 (T4, 18-20)
            { 17007, 1 },    -- Rudelführer (T5, 21): Leader of the Pack
            { 1223242, 2 },  -- Instinkt der Natur 2/2 (T5, 22-23)
            { 16998, 2 },    -- Ungezähmte Wut 2/2 (T3, 24-25)
            { 1223246, 5 },  -- Beißen und Reißen 5/5 (T6, 26-30)
            { 1322605, 1 },  -- Machtverschiebung (T7, 31): Capstone
        },
    },
    { -- Wiederherstellung (Restoration): Heiler, Weg zu „Wildwuchs". ~31 Punkte.
        key = "RESTORATION",
        path = {
            { 17003, 5 },    -- Herz der Wildnis 5/5 (T1, 1-5): Intelligenz
            { 17106, 3 },    -- Reflexion 3/3 (T2, 6-8): Mana-Regeneration im Kampf
            { 17069, 5 },    -- Naturalist 5/5 (T2, 9-13): stärkere Heilung
            { 17104, 5 },    -- Geschenk der Natur 5/5 (T3, 14-18)
            { 17118, 3 },    -- Feingefühl 3/3 (T3, 19-21)
            { 17111, 3 },    -- Verbesserte Verjüngung 3/3 (T4, 22-24)
            { 24968, 5 },    -- Gelassener Geist 5/5 (T4, 25-29)
            { 17074, 1 },    -- Verbessertes Nachwachsen 1/5 (T6, 30)
            { 408120, 1 },   -- Wildwuchs (T7, 31): Schlüsselfähigkeit
        },
    },
}
