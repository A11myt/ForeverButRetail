local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Forever's library books: 40 rare books found in the world and donated to a librarian (Garion Wendell in
-- Stormwind, Owen Thadd in Undercity) for the "Friend of the Library" quests.
-- UNGEPRÜFT: positions are facts from a public fan guide, rewritten as plain data (no texts copied).
-- Item IDs marked "?" are unconfirmed guesses (TODO(verify)); confirmed IDs are learned in game when a book
-- is looted next to its spot (Library.lua, db.learned) – client data beats this list.
--
-- Fields: key, English title (fallback name), item ID guess, spots { uiMapID, x, y } (0..1), note key.
-- uiMapIDs are the Classic zone maps Forever uses (same as Gather/Journal data).

local Library = ns:GetModule("Library")

local EK, KAL = "ek", "kal"

-- Blackrock Mountain has no own Classic zone map we can trust; show those two books on Burning Steppes at the
-- mountain's entrance instead (approximate, see note).
local BRM = 1428 -- TODO(verify): entrance position on Burning Steppes is approximate

Library.BOOKS = {
    -- Eastern Kingdoms
    { key = "defensive", title = "Defensive Magics 101", cont = EK, spots = { { 1416, 0.484, 0.576 } } },
    { key = "web", title = "A Web of Lies: Debunking Myths and Legends", cont = EK, spots = { { 1417, 0.736, 0.652 } } },
    { key = "mummies", title = "Mummies: A Guide to the Unsavory Undead", cont = EK, spots = { { 1418, 0.567, 0.399 } } },
    { key = "stonewrought", title = "Stonewrought Design", cont = EK, spots = { { BRM, 0.290, 0.380 } }, note = "Library_NoteStonewrought" },
    { key = "magma", title = "Magma or Lava?", cont = EK, spots = { { BRM, 0.290, 0.380 } }, note = "Library_NoteMagma" },
    { key = "conjurer", title = "Conjurer's Codex", cont = EK, spots = { { 1419, 0.554, 0.322 } } },
    { key = "anatomy", title = "Crimes Against Anatomy", cont = EK, spots = { { 1431, 0.166, 0.285 } } },
    { key = "light", title = "A Study of the Light", cont = EK, spots = { { 1423, 0.718, 0.483 }, { 1423, 0.817, 0.578 } }, note = "Library_NoteEither" },
    { key = "knight", title = "The Knight and the Lady", cont = EK, spots = { { 1423, 0.544, 0.511 } } },
    { key = "scourge", title = "Scourge: Undead Menace or Misunderstood?", cont = EK, spots = { { 1423, 0.312, 0.210 } } },
    { key = "antonidas", title = "Archmage Antonidas: The Unabridged Autobiography", id = 203754, cont = EK,
        spots = { { 1429, 0.654, 0.701 }, { 1455, 0.757, 0.105 } }, note = "Library_NoteAntonidas" },
    { key = "theocritus", title = "Archmage Theocritus' Research Journal", id = 203755, cont = EK,
        spots = { { 1429, 0.654, 0.701 } }, note = "Library_NoteAzora" },
    { key = "rumi", title = "Rumi of Gnomeregan: The Collected Works", id = 208860, cont = EK,
        spots = { { 1432, 0.356, 0.489 }, { 1436, 0.527, 0.538 } }, note = "Library_NoteRumi" },
    { key = "runes", title = "Runes of the Sorcerer-Kings", id = 209850, cont = EK, spots = { { 1432, 0.774, 0.140 } }, note = "Library_NoteRunes" },
    { key = "metal", title = "A Mind of Metal", cont = EK, spots = { { 1427, 0.378, 0.493 } } },
    { key = "dalaran", title = "The Dalaran Digest, Vol. 23", id = 209844, cont = EK, spots = { { 1421, 0.635, 0.631 } }, note = "Library_NoteAmbermill" },
    { key = "ataeric", title = "Ataeric: On Arcane Curiosities", id = 210177, cont = EK, spots = { { 1421, 0.434, 0.412 } }, note = "Library_NoteSepulcher" },
    { key = "basilisks", title = "Basilisks: Should Petrification be Feared?", cont = EK, spots = { { 1434, 0.414, 0.509 } } },
    { key = "luddite", title = "A Luddite's Guide to Caring for Your Demonic Pet", cont = EK, spots = { { 1435, 0.614, 0.224 } } },
    { key = "sanguine", title = "Sanguine Sorcery", cont = EK, spots = { { 1435, 0.700, 0.510 } }, note = "Library_NoteTemple" },
    { key = "venomous", title = "Venomous Journeys", cont = EK, spots = { { 1425, 0.360, 0.728 } } },
    { key = "apothecary", title = "The Apothecary's Metaphysical Primer", id = 208185, cont = EK, spots = { { 1420, 0.594, 0.523 } }, note = "Library_NoteBrill" },
    { key = "potatoes", title = "Undead Potatoes", cont = EK, spots = { { 1422, 0.382, 0.546 } } },
    { key = "necromancy", title = "Necromancy 101", cont = EK, spots = { { 1422, 0.694, 0.728 } }, note = "Library_NoteScholomance" },
    { key = "bewitch", title = "Bewitchments and Glamours", id = 209845, cont = EK, spots = { { 1436, 0.454, 0.704 } }, note = "Library_NoteMoonbrook" },
    { key = "goaz", title = "Goaz Scrolls", cont = EK, spots = { { 1437, 0.336, 0.479 } }, note = "Library_NoteGoaz" },
    -- Kalimdor
    { key = "etiquette", title = "Everyday Etiquette", cont = KAL, spots = { { 1447, 0.207, 0.620 } } },
    { key = "narthalas", title = "Nar'thalas Almanac, Vol. 74", id = 209843, cont = KAL, spots = { { 1439, 0.596, 0.222 } }, note = "Library_NoteMathystra" },
    { key = "demons", title = "Demons and You", cont = KAL, spots = { { 1443, 0.551, 0.262 } } },
    { key = "rwl", title = "RwlRwlRwlRwl!", id = 215822, cont = KAL, spots = { { 1445, 0.572, 0.208 } }, note = "Library_NoteMurlocs" },
    { key = "northern", title = "Northern Kalimdor - A Comprehensive Guide", cont = KAL, spots = { { 1448, 0.652, 0.033 } } },
    { key = "liminal", title = "The Liminal and the Arcane", cont = KAL, spots = { { 1444, 0.506, 0.157 } } },
    { key = "tazo", title = "The Lessons of Ta'zo", id = 207972, cont = KAL, spots = { { 1454, 0.387, 0.784 } }, note = "Library_NoteTazo" },
    { key = "fury", title = "Fury of the Land", id = 209851, cont = KAL, spots = { { 1442, 0.744, 0.857 } }, note = "Library_NoteGrimtotemTent" },
    { key = "tidesages", title = "Legends of the Tidesages", cont = KAL, spots = { { 1446, 0.727, 0.478 } } },
    { key = "baxtan", title = "Baxtan: On Destructive Magics", id = 208800, cont = KAL, spots = { { 1413, 0.627, 0.363 } }, note = "Library_NoteRatchet" },
    { key = "dreamers", title = "Secrets of the Dreamers", id = 209846, cont = KAL, spots = { { 1413, 0.460, 0.365 } }, note = "Library_NoteWailing" },
    { key = "arcanic", title = "Arcanic Systems Manual", id = 209847, cont = KAL, spots = { { 1413, 0.563, 0.088 } }, note = "Library_NoteOilRig" },
    { key = "geomancy", title = "Geomancy: The Stone-Cold Truth", id = 215683, cont = KAL, spots = { { 1441, 0.344, 0.401 } }, note = "Library_NoteMesas" },
    { key = "kaboom", title = "Ka-Boom!", cont = KAL, spots = { { 1452, 0.607, 0.377 } } },
}

-- "Runes of the Sorcerer-Kings" and "Goaz Scrolls" are alternatives (either one counts, per the guide).
Library.ALTERNATIVES = { runes = "goaz", goaz = "runes" }

-- Librarians (donation NPCs) and the milestone quests (IDs from the user's Forever quest list).
Library.LIBRARIANS = {
    Alliance = { name = "Garion Wendell", spot = { 1453, 0.489, 0.866 } },
    Horde = { name = "Owen Thadd", spot = { 1458, 0.734, 0.330 } },
}

Library.MILESTONES = {
    { quest = 78150, books = 10 },
    { quest = 79536, books = 20 },
    { quest = 82208, books = 25 },
}
