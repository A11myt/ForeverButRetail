local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TalentData = ns.TalentData or {}

-- Hunter tree 1091: Tierherrschaft 11372 (BM, order 0), Treffsicherheit 11371 (Marks, order 1),
-- Überleben 11370 (Survival, order 2). Order below = group order (like Data/Mage.lua).
-- Spell IDs, max ranks and rows taken from the in-game tree dump (treeDump.HUNTER, client 1.60.1,
-- 2026-11-23). Point split per tree from common hunter leveling builds (BM leads for levelling).
-- The guides give no exact level order, so the order below is our own: the chosen tree first up to its
-- 31-point capstone, then ranged damage in Marksmanship. A row unlocks after 5 points in that tree.
-- ungeprüft: talent choices judged by name/effect – test in game (/fbr talents).
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "HUNTER" then
    return
end

ns.TalentData.HUNTER = {
    { -- Beast Mastery 31/20/0: pet-focused levelling to „Zorn des Wildtiers“ (31), then Marks for crit.
        key = "BEASTMASTERY",
        path = {
            { 19583, 5 },   -- Belastbarkeit-Ausbildung 5/5 (T1, 1-5): HP für Jäger + Tier
            { 19549, 3 },   -- Verbesserter Aspekt des Affen 3/3 (T2, 6-8)
            { 1223755, 2 }, -- Konzentriertes Feuer 2/2 (T2, 9-10)
            { 19616, 5 },   -- Entfesselter Zorn 5/5 (T3, 11-15): Tierschaden
            { 19598, 5 },   -- Wildheit 5/5 (T4, 16-20): Tier-Krit
            { 19590, 2 },   -- Wildtierdisziplin 2/2 (T5, 21-22)
            { 19578, 2 },   -- Geistbande 2/2 (T5, 23-24)
            { 19577, 1 },   -- Einschüchterung (T5, 25): Betäubung + Spott
            { 19621, 5 },   -- Raserei 5/5 (T6, 26-30): Tier-Tempo, Schlüsseltalent
            { 19574, 1 },   -- Zorn des Wildtiers (T7, 31): BM-Finisher
            { 19426, 5 },   -- Marks: Tödliche Angriffe 5/5 (T1, 32-36): Krit
            { 19416, 5 },   -- Marks: Effizienz 5/5 (T2, 37-41): Mana
            { 19454, 5 },   -- Marks: Verbesserter arkaner Schuss 5/5 (T3, 42-46)
            { 19485, 5 },   -- Marks: Todbringende Schüsse 5/5 (T4, 47-51): Krit-Schaden
        },
    },
    { -- Marksmanship 20/31/0: Fernkampfschaden bis „Heckenschützenschuss“ (31), dann BM-Grundlagen.
        key = "MARKSMANSHIP",
        path = {
            { 19426, 5 },   -- Tödliche Angriffe 5/5 (T1, 1-5)
            { 19416, 5 },   -- Effizienz 5/5 (T2, 6-10)
            { 19454, 5 },   -- Verbesserter arkaner Schuss 5/5 (T3, 11-15)
            { 19485, 5 },   -- Todbringende Schüsse 5/5 (T4, 16-20)
            { 19461, 3 },   -- Sperrfeuer 3/3 (T5, 21-23)
            { 19503, 1 },   -- Streuschuss (T5, 24): Crowd Control
            { 1223987, 1 }, -- Rasche Erholung 1/2 (T5, 25)
            { 19507, 5 },   -- Distanzwaffen-Spezialisierung 5/5 (T6, 26-30)
            { 1310687, 1 }, -- Heckenschützenschuss (T7, 31)
            { 19583, 5 },   -- BM: Belastbarkeit-Ausbildung 5/5 (T1, 32-36)
            { 19549, 3 },   -- BM: Verbesserter Aspekt des Affen 3/3 (T2, 37-39)
            { 1223755, 2 }, -- BM: Konzentriertes Feuer 2/2 (T2, 40-41)
            { 19616, 5 },   -- BM: Entfesselter Zorn 5/5 (T3, 42-46)
            { 19598, 5 },   -- BM: Wildheit 5/5 (T4, 47-51)
        },
    },
    { -- Survival 0/20/31: Robuster Nahkampf-/Fallen-Build bis „Aufschlitzende Schläge“ (31), dann Marks.
        key = "SURVIVAL",
        path = {
            { 19295, 5 },   -- Abwehr 5/5 (T1, 1-5)
            { 19255, 5 },   -- Überlebenskünstler 5/5 (T2, 6-10)
            { 19290, 3 },   -- Sicherer Stand 3/3 (T3, 11-13)
            { 19239, 2 },   -- Falleneffizienz 2/2 (T3, 14-15)
            { 1310627, 5 },-- Vorteil des Raubtiers 5/5 (T4, 16-20)
            { 1310496, 2 },-- Disziplin des Überlebenskünstlers 2/2 (T5, 21-22)
            { 440529, 2 },  -- Einfallsreichtum 2/2 (T5, 23-24)
            { 1310532, 1 },-- Beute aufspüren 1/2 (T5, 25)
            { 19168, 5 },   -- Blitzartige Reflexe 5/5 (T6, 26-30)
            { 1310533, 1 },-- Aufschlitzende Schläge (T7, 31)
            { 19426, 5 },   -- Marks: Tödliche Angriffe 5/5 (T1, 32-36)
            { 19416, 5 },   -- Marks: Effizienz 5/5 (T2, 37-41)
            { 19454, 5 },   -- Marks: Verbesserter arkaner Schuss 5/5 (T3, 42-46)
            { 19485, 5 },   -- Marks: Todbringende Schüsse 5/5 (T4, 47-51)
        },
    },
}
