local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Dungeon quests per dungeon key (Data/Dungeons.lua), shown on the "Quests" tab.
--
-- questCheck 2026-11-09: every ID below exists on the Forever server with the expected title; 40 IDs
-- the server did not know (MISSING) were removed – among them the Molten Core, Blackwing Lair and
-- UBRS attunements, most Dire Maul quests and parts of the Scholomance key chain (not in Forever yet
-- or other IDs there). Chains and faction tags are still unchecked.
-- Originally: quest IDs, titles and chains are from memory of the Classic-era game, not from a client
-- dump. The window shows the title the client returns for the ID (localized), the English title here
-- is only the fallback and the reference for the data check: in developer mode the journal asks the
-- server for every ID (db.modules.Journal.questCheck = { [questID] = client title | "MISSING" }).
-- Read with "pwsh -File tools\read-selftest.ps1 -Key questCheck" and fix IDs here.
--
-- Entry: { questID, "English title", faction ("A", "H" or nil = both), optional fields:
--   after  = questID of the previous quest in the chain (indented below it if listed),
--   pre    = true: prequest outside the dungeon (part of the chain, nothing to do inside),
--   access = true: key or attunement (listed first, under "Access") }

local Q = {}

Q.RFC = {
    { 5722, "Searching for the Lost Satchel", "H" },
    { 5724, "Returning the Lost Satchel", "H", after = 5722 },
    { 5723, "Testing an Enemy's Strength", "H" },
    { 5725, "The Power to Destroy...", "H" },
    { 5726, "Hidden Enemies", "H", pre = true },
    { 5727, "Hidden Enemies", "H", after = 5726, pre = true },
    { 5728, "Hidden Enemies", "H", after = 5727 },
    { 5761, "Slaying the Beast", "H" },
}

Q.WC = {
    { 1486, "Deviate Hides", "H" },
    { 1487, "Deviate Eradication", "H" },
    { 959, "Trouble at the Docks", "H" },
    { 962, "Serpentbloom", "H" },
    { 1491, "Smart Drinks", "H" },
    { 914, "Leaders of the Fang", "H" },
    { 6981, "The Glowing Shard" },
}

Q.DM = {
    { 214, "Red Silk Bandanas", "A" },
    { 2040, "Underground Assault", "A" },
    { 168, "Collecting Memories", "A" },
    { 167, "Oh Brother. . .", "A" },
    { 65, "The Defias Brotherhood", "A", pre = true },
    { 132, "The Defias Brotherhood", "A", after = 65, pre = true },
    { 135, "The Defias Brotherhood", "A", after = 132, pre = true },
    { 141, "The Defias Brotherhood", "A", after = 135, pre = true },
    { 142, "The Defias Brotherhood", "A", after = 141, pre = true },
    { 155, "The Defias Brotherhood", "A", after = 142, pre = true },
    { 166, "The Defias Brotherhood", "A", after = 155 },
    { 373, "The Unsent Letter", "A" },
}

Q.SFK = {
    { 1013, "The Book of Ur", "H" },
    { 1014, "Arugal Must Die", "H" },
    { 1098, "Deathstalkers in Shadowfang", "H" },
}

Q.BFD = {
    { 1275, "Researching the Corruption", "A" },
    { 1198, "In Search of Thaelrid", "A" },
    { 1200, "Blackfathom Villainy", "A", after = 1198 },
    { 1199, "Twilight Falls", "A" },
    { 971, "Knowledge in the Deeps", "A" },
    { 6562, "Trouble in the Deeps", "H", pre = true },
    { 6563, "The Essence of Aku'Mai", "H", after = 6562 },
    { 6565, "Allegiance to the Old Gods", "H" },
    { 6921, "Amongst the Ruins", "H" },
    { 6922, "Baron Aquanis", "H" },
}

Q.STOCKS = {
    { 386, "What Comes Around...", "A" },
    { 377, "Crime and Punishment", "A" },
    { 387, "Quell The Uprising", "A" },
    { 388, "The Color of Blood", "A" },
    { 378, "The Fury Runs Deep", "A" },
    { 389, "Bazil Thredd", "A", pre = true },
    { 391, "The Stockade Riots", "A", after = 389 },
}

Q.GNOMER = {
    { 2904, "A Fine Mess" },
    { 2922, "Save Techbot!", "A" },
    { 2926, "Gnogaine", "A" },
    { 2927, "The Day After", "A", after = 2926 },
    { 2924, "Essential Artificials", "A" },
    { 2930, "Data Rescue", "A" },
    { 2929, "The Grand Betrayal", "A" },
    { 2841, "Rig Wars", "H" },
    { 2843, "Gnomer-gooooone!", "H" },
    { 2945, "Grime-Encrusted Ring" },
    { 2951, "The Sparklematic 5200" },
}

Q.RFK = {
    { 1221, "Blueleaf Tubers", "H" },
    { 1102, "A Vengeful Fate", "H" },
    { 1109, "Going, Going, Guano!", "H" },
    { 1101, "The Crone of the Kraul", "A" },
    { 1142, "Mortality Wanes", "A" },
    { 1144, "Willix the Importer" },
}

Q.SM_GY = {
    { 1109, "Going, Going, Guano!", "H", pre = true },
    { 1113, "Hearts of Zeal", "H", after = 1109 },
}

Q.SM_LIB = {
    { 1049, "Compendium of the Fallen", "H" },
    { 1050, "Mythology of the Titans", "A" },
}

Q.SM_ARM = {
    { 1048, "Into The Scarlet Monastery", "H" },
}

Q.SM_CATH = {
    { 1048, "Into The Scarlet Monastery", "H" },
    { 1052, "Down the Scarlet Path", "A", pre = true },
    { 1053, "In the Name of the Light", "A", after = 1052 },
}

Q.RFD = {
    { 3523, "Scourge of the Downs" },
    { 3525, "Extinguishing the Idol", after = 3523 },
    { 3636, "Bring the Light", "A" },
    { 3341, "Bring the End", "H" },
    { 6521, "An Unholy Alliance", "H" },
    { 6626, "A Host of Evil", "H" },
}

Q.ULDA = {
    { 2398, "The Lost Dwarves", "A" },
    { 2240, "The Hidden Chamber", "A", after = 2398 },
    { 704, "Agmond's Fate", "A" },
    { 2418, "Power Stones", "A" },
    { 709, "Solution to Doom", "A" },
    { 2278, "The Platinum Discs" },
    { 2283, "Necklace Recovery", "H" },
    { 2342, "Reclaimed Treasures", "H" },
}

Q.ZF = {
    { 2768, "Divino-matic Rod" },
    { 2770, "Gahz'rilla" },
    { 3042, "Troll Temper" },
    { 2865, "Scarab Shells" },
    { 2846, "Tiara of the Deep" },
    { 2991, "Nekrum's Medallion", "H" },
    { 3527, "The Prophecy of Mosh'aru" },
}

Q.MARA = {
    { 7044, "Legends of Maraudon" },
    { 7046, "The Scepter of Celebras", after = 7044 },
    { 7064, "Corruption of Earth and Seed" },
    { 7028, "Twisted Evils" },
    { 7041, "Vyletongue Corruption", "A" },
    { 7029, "Vyletongue Corruption", "H" },
    { 7070, "Shadowshard Fragments" },
}

Q.ST = {
    { 1475, "Into The Temple of Atal'Hakkar", "A" },
    { 1445, "The Temple of Atal'Hakkar", "H" },
    { 3527, "The Prophecy of Mosh'aru", pre = true },
    { 3528, "The God Hakkar", after = 3527 },
    { 4143, "Haze of Evil" },
    { 3373, "The Essence of Eranikus" },
}

Q.BRD = {
    { 3801, "Dark Iron Legacy", access = true },
    { 3802, "Dark Iron Legacy", after = 3801, access = true },
    { 3906, "Disharmony of Flame", "H" },
    { 3907, "Disharmony of Fire", "H" },
    { 4123, "The Heart of the Mountain" },
    { 4341, "Kharan Mighthammer", "A" },
    { 4361, "The Bearer of Bad News", "A", after = 4342 },
    { 4362, "The Fate of the Kingdom", "A", after = 4361 },
    { 4363, "The Princess's Surprise", "A", after = 4362 },
    { 4003, "The Royal Rescue", "H" },
    { 3981, "Commander Gor'shak", "H" },
    { 4241, "Marshal Windsor", "A" },
    { 4242, "Abandoned Hope", "A", after = 4241 },
    { 4322, "Jail Break!", "A", after = 4282 },
    { 4136, "Ribbly Screwspigot" },
    { 4201, "The Love Potion" },
    { 4126, "Hurley Blackbreath" },
    { 4134, "Lost Thunderbrew Recipe" },
    { 4061, "The Rise of the Machines" },
}

Q.LBRS = {
    { 4729, "Kibler's Exotic Pets" },
    { 4862, "En-Ay-Es-Tee-Why" },
    { 4866, "Mother's Milk" },
    { 4764, "Doomrigger's Clasp" },
    { 4903, "Warlord's Command", "H" },
}

Q.UBRS = {
    { 6502, "Drakefire Amulet", "A", access = true },
    { 4768, "The Darkstone Tablet", "H" },
}

Q.DM_E = {
    { 7482, "Elven Legends", "A" },
    { 7481, "Elven Legends", "H" },
    { 7441, "Pusillin and the Elder Azj'Tordin" },
    { 7488, "Lethtendris's Web", "A" },
    { 7489, "Lethtendris's Web", "H" },
}

Q.DM_W = {
}

Q.DM_N = {
}

Q.STRAT = {
    { 5243, "Houses of the Holy" },
    { 5251, "The Archivist" },
    { 5848, "Of Love and Family" },
    { 5212, "The Flesh Does Not Lie" },
    { 5282, "The Restless Souls" },
    { 5214, "The Great Fras Siabi" },
}

Q.SCHOLO = {
    { 5092, "Clear the Way", "A", pre = true, access = true },
    { 5097, "All Along the Watchtowers", "A", after = 5092, pre = true, access = true },
    { 5533, "Scholomance", "A", after = 5097, pre = true, access = true },
    { 5537, "Skeletal Fragments", "A", after = 5533, pre = true, access = true },
    { 5538, "Mold Rhymes With...", "A", after = 5537, pre = true, access = true },
    { 5093, "A Call to Arms: The Plaguelands!", "H", pre = true, access = true },
    { 5098, "All Along the Watchtowers", "H", after = 5093, pre = true, access = true },
    { 838, "Scholomance", "H", after = 5098, pre = true, access = true },
    { 5514, "Mold Rhymes With...", "H", after = 838, pre = true, access = true },
    { 5802, "Fire Plume Forged", "H", after = 5514, pre = true, access = true },
    { 5529, "Plagued Hatchlings" },
    { 5341, "Barov Family Fortune", "A" },
    { 5343, "Barov Family Fortune", "H" },
}

-- New Forever dungeons: ungeprüft, quest names and givers from public guides (2026-11-09), no IDs yet
-- (false): shown with the English title and without progress. Once known, put the ID in and the
-- client gives the localized title and the status. "after" may name the previous quest's title.

Q.HOT = {
    { false, "Old Ironforge Incursion", "A" },
    { false, "Important Heirlooms", "A" },
    { false, "The Restless Dead" },
    { false, "The Treaty of Understanding", "A" },
    { false, "An Ancient Grudge" },
}

Q.ROL = {
    { false, "Crest of Lordaeron" },
    { false, "Abominable Creatures", "A", giver = "Captain Truman" },
    { false, "Bloodied Insignia", "A" },
    { false, "Remember That I Love You", "A" },
    { false, "Rear Guard Patrol", "H", giver = "Deathguard Kristof", pre = true },
    { false, "The Wrath of Rath'mael", "H", giver = "Deathguard Kristof", after = "Rear Guard Patrol" },
    { false, "A Frightened Request", "H", giver = "Tabitha Heartweaver" },
    { false, "Light's Justice", "H", giver = "Morbin Lightbane" },
    { false, "A Recipe For Death", "H", giver = "Theodore Griffs", pre = true },
    { false, "The New Plague", "H", giver = "Theodore Griffs", after = "A Recipe For Death" },
    { false, "Unending Torment", "H" },
}

Q.EXC = {
    { false, "Songblade Search", "A", giver = "Dorin Songblade (Lakeshire)" },
    { false, "Lost in the Thicket Things", "A", giver = "Caitlin Grassman (Menethil Harbor)" },
    { false, "Highland Hides", "A", giver = "James Halloran (Menethil Harbor)" },
    { false, "Horrors in the Highland", "A", giver = "The Greenwarden (Wetlands)" },
    { false, "Lost Relic Carry", "A", giver = "Relic Guardian" },
    { false, "Changing Tastes", "H", giver = "Borstan (Orgrimmar)" },
    { false, "Open the Maw", "H", giver = "Deathstalker Agent (Wetlands)" },
    { false, "Elder Knowledge", "H", giver = "Relic Guardian" },
}

Q.DAL = {
    { false, "Key to the City", "H", giver = "Magus Wordeen Voidglare (Tarren Mill)", pre = true, access = true },
    { false, "Heart of Disruption", giver = "Archmage Modera", access = true, after = "Key to the City" },
    { false, "Starving Arcane", "A", giver = "Archmage Modera" },
    { false, "Power Overwhelming", "A", giver = "High Sorcerer Andromath (Stormwind)" },
    { false, "A Green Sample", "A", giver = "Shylamiir (Stormwind)" },
    { false, "Source of Power", "H", giver = "Doctor Martin Felben (Undercity)" },
    { false, "The Grave Knight", "H", giver = "Melisara (Tarren Mill)" },
    { false, "Opportunistic Education", "H", giver = "Rexxie Copperclutch (Dalaran)" },
}

local Data = ns.JournalData
local FACTIONS = { A = "Alliance", H = "Horde" }

-- Normalized: { id, title, faction ("Alliance"/"Horde"/nil), after, pre, access }
local byKey = {}
for key, list in pairs(Q) do
    local normalized = {}
    for index, raw in ipairs(list) do
        normalized[index] = {
            id = raw[1] or nil, title = raw[2], faction = FACTIONS[raw[3]], giver = raw.giver,
            after = raw.after, pre = raw.pre or nil, access = raw.access or nil,
        }
    end
    byKey[key] = normalized
end

function Data:GetQuests(dungeonKey)
    return byKey[dungeonKey] or {}
end

-- Every quest ID once (for the data check).
function Data:GetAllQuestIDs()
    local ids, seen = {}, {}
    for _, list in pairs(byKey) do
        for _, quest in ipairs(list) do
            if quest.id and not seen[quest.id] then
                seen[quest.id] = true
                ids[#ids + 1] = quest.id
            end
        end
    end
    table.sort(ids)
    return ids
end
