local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Our own, hand-maintained best-in-slot target list. NOT copied from any addon – the suite's rule is
-- that foreign addon code and data may not be reused. Entries are added over time from public guides
-- (at least two sources, in our own words) and marked ungeprüft until checked against the client;
-- item IDs are verified in game later (like the Journal's lootCheck).
--
-- BIS[CLASS] = {
--   { slot = "INVTYPE_*", name = { en, de }, itemID = number or nil, min = level, max = level,
--     source = "quest" | "dungeon" | "crafted" | "boe" | "vendor" | "drop",
--     where = { en, de } },   -- zone / quest / dungeon / recipe, short
--   ...
-- }
-- itemID is optional: without it the target shows as plain text (no icon/tooltip) until an ID is added.
-- slot uses the item's INVTYPE_* (GetItemInfoInstant), so one entry can serve both ring/trinket slots.

local GearAdvisor = ns:GetModule("GearAdvisor")

-- Seed is deliberately tiny and marked as examples – the real curation grows from here with sources.
-- (The example picks are our own, not taken from any addon.)
-- Levelling targets 1–60 for every class, our own curation. Mostly generic descriptors (armour/jewellery
-- fills in from the live scanner as you loot); only the truly iconic, well-known Classic WEAPONS are named
-- (biggest impact, lowest risk of being wrong). spec = "<KEY>" limits an entry to that talent spec (tank/heal
-- gear); untagged entries show for all specs. Item INVTYPE is normalised onto the UI row (see NormalizeSlot),
-- so INVTYPE_ROBE/2HWEAPON/SHIELD/HOLDABLE/RANGEDRIGHT etc. land correctly.
GearAdvisor.BIS = {
    HUNTER = {
        { slot = "INVTYPE_RANGED", name = { "A sturdy starter bow/gun", "Solider Anfänger-Bogen/-Gewehr" },
            min = 1, max = 15, source = "vendor", where = { "Weapon vendor", "Waffenhändler" } },
        { slot = "INVTYPE_RANGED", name = { "A strong mid-level bow/gun", "Starker Fernkampf (Mittelstufe)" },
            min = 30, max = 52, source = "dungeon", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_WEAPON", name = { "An agility stat-stick (sword/axe/polearm)", "Beweglichkeits-Statwaffe (Schwert/Axt/Stangenwaffe)" },
            min = 20, max = 45, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        { slot = "INVTYPE_HEAD", name = { "An agility mail helm", "Beweglichkeits-Kettenhelm" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "An agility mail chest", "Beweglichkeits-Kettenbrust" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_SHOULDER", name = { "Agility mail shoulders", "Beweglichkeits-Kettenschultern" },
            min = 30, max = 52, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_TRINKET", name = { "An agility/crit trinket", "Beweglichkeits-/Krit-Schmuck" },
            min = 30, max = 52, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
    },

    -- Mage: int cloth caster. Named entries are well-known Classic leveling picks (Scarlet Monastery's
    -- Magister's set, Hypnotic Blade, Staff of Jordan, crafted Dreamweave); the rest stay generic and the
    -- scanner fills real drops in. ALL ungeprüft, no IDs – Forever can differ.
    MAGE = {
        -- Weapons / off-hand / wand
        { slot = "INVTYPE_WEAPON", name = { "An int caster dagger/mace (early)", "Int-Zauber-Dolch/-Streitkolben (früh)" },
            min = 10, max = 30, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        { slot = "INVTYPE_WEAPON", name = { "Hypnotic Blade (int dagger)", "Hypnotische Klinge (Int-Dolch)" },
            min = 30, max = 48, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Staff of Jordan (spell power)", "Stab von Jordan (Zaubermacht)" },
            min = 45, max = 58, source = "drop", where = { "World drop", "Weltbeute" } },
        { slot = "INVTYPE_HOLDABLE", name = { "A spellpower off-hand", "Zaubermacht-Nebenhand" },
            min = 18, max = 58, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "A wand with spell damage", "Zauberstab mit Zauberschaden" },
            min = 10, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        -- Armour: early generic, then the Magister's set (Scarlet Monastery), then Dreamweave (crafted)
        { slot = "INVTYPE_HEAD", name = { "Int cloth cap (early quest)", "Int-Stoffkappe (frühe Quest)" },
            min = 8, max = 30, source = "quest", where = { "Starting zone chain", "Startgebiets-Kette" } },
        { slot = "INVTYPE_HEAD", name = { "Magister's Crown (int)", "Krone des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_ROBE", name = { "Int cloth robe (early quest)", "Int-Stoffrobe (frühe Quest)" },
            min = 8, max = 30, source = "quest", where = { "Starting zone chain", "Startgebiets-Kette" } },
        { slot = "INVTYPE_ROBE", name = { "Magister's Robes (int)", "Roben des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_ROBE", name = { "Dreamweave Vest (int, crafted)", "Traumgewebeweste (Int, hergestellt)" },
            min = 48, max = 58, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_SHOULDER", name = { "Magister's Mantle (int)", "Mantel des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_LEGS", name = { "Magister's Leggings (int)", "Beinkleid des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_LEGS", name = { "Tailored int leggings (early)", "Geschneiderte Int-Beinlinge (früh)" },
            min = 15, max = 32, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_HAND", name = { "Magister's Gloves (int)", "Handschuhe des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_WRIST", name = { "Int cloth bracers", "Int-Stoffarmschienen" },
            min = 15, max = 58, source = "crafted", where = { "Tailoring / drops", "Schneiderei / Beute" } },
        { slot = "INVTYPE_WAIST", name = { "Int cloth belt", "Int-Stoffgürtel" },
            min = 15, max = 58, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_FEET", name = { "Int cloth boots", "Int-Stoffstiefel" },
            min = 15, max = 58, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_CLOAK", name = { "An int/spellpower cloak", "Int-/Zaubermacht-Umhang" },
            min = 12, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_NECK", name = { "An int/spellpower necklace", "Int-/Zaubermacht-Halskette" },
            min = 12, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_FINGER", name = { "An intellect ring", "Int-Ring" },
            min = 12, max = 58, source = "boe", where = { "World drop", "Weltbeute" } },
        { slot = "INVTYPE_TRINKET", name = { "A caster trinket (int/spellpower)", "Caster-Schmuck (Int/Zaubermacht)" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" } },

        -- AoE grind set (user curation; item IDs + real req levels from the user's Forever item DB, 2026-11-28).
        -- Goal: stack Stamina + Intellect to survive packs while blizzard/arcane-explosion grinding. "min" is
        -- the item's real required level (so it shows as soon as you can wear it). Filler for any slot: green
        -- "…of the Eagle" (Sta+Int) from the AH. Set: Violet Sorcerer's Vestments 4/5 = +mana regen while casting.
        { slot = "INVTYPE_HEAD", name = { "Blindwatcher's Sight", "Blindwatcher's Sight" }, itemID = 273645,
            min = 21, max = 34, source = "dungeon", where = { "SFK – Odo the Blindwatcher", "SFK – Odo the Blindwatcher" } },
        { slot = "INVTYPE_NECK", name = { "Tarnished Locket", "Tarnished Locket" }, itemID = 279870,
            min = 15, max = 34, source = "quest", where = { "Quest: Remember That I Love You", "Quest: Remember That I Love You" } },
        { slot = "INVTYPE_SHOULDER", name = { "Feline Mantle", "Feline Mantle" }, itemID = 3748,
            min = 23, max = 34, source = "dungeon", where = { "SFK – Wolf Master Nandos", "SFK – Wolf Master Nandos" } },
        { slot = "INVTYPE_CLOAK", name = { "Thornweaver Drape", "Thornweaver Drape" }, itemID = 274149,
            min = 25, max = 34, source = "dungeon", where = { "RFK – Roogug", "RFK – Roogug" } },
        { slot = "INVTYPE_ROBE", name = { "Robes of the Disgraced Thane", "Robes of the Disgraced Thane" }, itemID = 270261,
            min = 13, max = 33, source = "dungeon", where = { "Hall of Thanes – Durgen Dirgehammer", "Hall of Thanes – Durgen Dirgehammer" } },
        { slot = "INVTYPE_CHEST", name = { "Tree Bark Jacket", "Tree Bark Jacket" }, itemID = 1486,
            min = 21, max = 30, source = "boe", where = { "BFD trash / AH", "BFD-Trash / AH" } },
        { slot = "INVTYPE_WRIST", name = { "Aetherwisp Bracers", "Aetherwisp Bracers" }, itemID = 271096,
            min = 13, max = 33, source = "dungeon", where = { "Hall of Thanes – Faldrim Anvilmar", "Hall of Thanes – Faldrim Anvilmar" } },
        { slot = "INVTYPE_HAND", name = { "Serpent Gloves", "Serpent Gloves" }, itemID = 5970,
            min = 18, max = 30, source = "dungeon", where = { "WC – Lord Serpentis", "WC – Lord Serpentis" } },
        { slot = "INVTYPE_WAIST", name = { "Belt of Arugal", "Belt of Arugal" }, itemID = 6392,
            min = 23, max = 35, source = "dungeon", where = { "SFK – Archmage Arugal", "SFK – Archmage Arugal" } },
        { slot = "INVTYPE_LEGS", name = { "Gaze Dreamer Pants", "Gaze Dreamer Pants" }, itemID = 6903,
            min = 23, max = 35, source = "dungeon", where = { "BFD – Twilight Lord Kelris", "BFD – Twilight Lord Kelris" } },
        { slot = "INVTYPE_FEET", name = { "Incinerator's Boots", "Incinerator's Boots" }, itemID = 277218,
            min = 16, max = 33, source = "quest", where = { "Quest: WANTED: Incinerator Gar'im", "Quest: WANTED: Incinerator Gar'im" } },
        { slot = "INVTYPE_FINGER", name = { "Dark Horde Band", "Dark Horde Band" }, itemID = 273806,
            min = 21, max = 33, source = "dungeon", where = { "Stockade – Targorr the Dread", "Verlies – Targorr the Dread" } },
        { slot = "INVTYPE_FINGER", name = { "Minor Channeling Ring", "Minor Channeling Ring" }, itemID = 1449,
            min = 17, max = 33, source = "quest", where = { "Quest: WANTED: Chok'sul", "Quest: WANTED: Chok'sul" } },
        { slot = "INVTYPE_TRINKET", name = { "Worgenbane Talisman", "Worgenbane Talisman" }, itemID = 273643,
            min = 21, max = 35, source = "dungeon", where = { "SFK – Commander Springvale", "SFK – Commander Springvale" } },
        { slot = "INVTYPE_TRINKET", name = { "Roogug's Severed Head", "Roogug's Severed Head" }, itemID = 274152,
            min = 25, max = 33, source = "dungeon", where = { "RFK – Roogug", "RFK – Roogug" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Rod of the Sleepwalker (staff)", "Rod of the Sleepwalker (Stab)" }, itemID = 1155,
            min = 24, max = 34, source = "dungeon", where = { "BFD – Twilight Lord Kelris", "BFD – Twilight Lord Kelris" } },
        { slot = "INVTYPE_WEAPON", name = { "Evocator's Blade", "Evocator's Blade" }, itemID = 2567,
            min = 20, max = 34, source = "boe", where = { "BFD trash / AH", "BFD-Trash / AH" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "Gravestone Scepter", "Gravestone Scepter" }, itemID = 7001,
            min = 18, max = 33, source = "quest", where = { "Quest: Blackfathom Villainy (BFD)", "Quest: Blackfathom Villainy (BFD)" } },
        { slot = "INVTYPE_CHEST", name = { "Mechbuilder's Overalls", "Mechbuilder's Overalls" }, itemID = 9508,
            min = 26, max = 33, source = "boe", where = { "Gnomeregan trash / AH", "Gnomeregan-Trash / AH" } },
        -- City of Dalaran (Violet Sorcerer's set) + Gnomeregan / Wetlands / class quest
        { slot = "INVTYPE_ROBE", name = { "Violet Sorcerer's Robes (set)", "Violet Sorcerer's Robes (Set)" }, itemID = 273044,
            min = 27, max = 35, source = "dungeon", where = { "City of Dalaran – Arcanic Enigma", "City of Dalaran – Arcanic Enigma" } },
        { slot = "INVTYPE_HAND", name = { "Ephemeral Grips (Int/Sta AoE)", "Ephemeral Grips (Int/Ausd. AoE)" }, itemID = 273034,
            min = 27, max = 35, source = "drop", where = { "City of Dalaran – Arcane Anomaly", "City of Dalaran – Arcane Anomaly" } },
        { slot = "INVTYPE_HAND", name = { "Violet Sorcerer's Wraps (set)", "Violet Sorcerer's Wraps (Set)" }, itemID = 286989,
            min = 28, max = 35, source = "boe", where = { "City of Dalaran trash", "City of Dalaran-Trash" } },
        { slot = "INVTYPE_FEET", name = { "Violet Sorcerer's Sandals (set)", "Violet Sorcerer's Sandals (Set)" }, itemID = 286987,
            min = 28, max = 35, source = "boe", where = { "City of Dalaran trash", "City of Dalaran-Trash" } },
        { slot = "INVTYPE_LEGS", name = { "Violet Sorcerer's Leggings (set)", "Violet Sorcerer's Leggings (Set)" }, itemID = 286988,
            min = 29, max = 35, source = "boe", where = { "City of Dalaran – Mana Echoes / Necromancers", "City of Dalaran – Mana Echoes / Necromancers" } },
        { slot = "INVTYPE_ROBE", name = { "Beguiler Robes", "Beguiler Robes" }, itemID = 7728,
            min = 29, max = 35, source = "boe", where = { "SM trash / AH", "SM-Trash / AH" } },
        { slot = "INVTYPE_SHOULDER", name = { "Violet Sorcerer's Mantle (set)", "Violet Sorcerer's Mantle (Set)" }, itemID = 273051,
            min = 30, max = 36, source = "dungeon", where = { "City of Dalaran – Shade of the Archmage", "City of Dalaran – Shade of the Archmage" } },
        { slot = "INVTYPE_NECK", name = { "Master Sergeant's Insignia (PvP)", "Master Sergeant's Insignia (PvP)" },
            min = 30, max = 35, source = "vendor", where = { "Officer Areyn, Stormwind (PvP rank)", "Offizier Areyn, Sturmwind (PvP-Rang)" } },
        { slot = "INVTYPE_WRIST", name = { "Spidertank Oilrag", "Spidertank Oilrag" }, itemID = 9448,
            min = 29, max = 35, source = "dungeon", where = { "Gnomeregan – Electrocutioner 6000", "Gnomeregan – Electrocutioner 6000" } },
        { slot = "INVTYPE_FINGER", name = { "Ring of Power Regulation", "Ring of Power Regulation" }, itemID = 273030,
            min = 28, max = 35, source = "dungeon", where = { "Excavation Site: Wetlands – Relic Guardian", "Ausgrabungsstätte: Sumpfland – Relic Guardian" } },
        { slot = "INVTYPE_FINGER", name = { "Snake Hoop", "Snake Hoop" }, itemID = 6750,
            min = 23, max = 35, source = "quest", where = { "Quest: Willix the Importer", "Quest: Willix the Importer" } },
        { slot = "INVTYPE_WEAPON", name = { "Swinetusk Shank (+40 SP)", "Swinetusk Shank (+40 Zm)" }, itemID = 6691,
            min = 30, max = 38, source = "dungeon", where = { "RFK – Agathelos the Raging", "RFK – Agathelos the Raging" } },
        { slot = "INVTYPE_HOLDABLE", name = { "Raptor's Gaze (off-hand)", "Raptor's Gaze (Nebenhand)" }, itemID = 273027,
            min = 26, max = 38, source = "dungeon", where = { "Excavation Site: Wetlands – Shadetooth", "Ausgrabungsstätte: Sumpfland – Shadetooth" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "Icefury Wand (class quest)", "Icefury Wand (Klassenquest)" }, itemID = 7514,
            min = 30, max = 40, source = "quest", where = { "Mage quest: Journey to the Marsh", "Magierquest: Journey to the Marsh" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "Thunderwood (wand)", "Thunderwood (Zauberstab)" }, itemID = 13062,
            min = 22, max = 38, source = "boe", where = { "World drop / AH", "Weltbeute / AH" } },
        -- SM tier + Gnomeregan / Drowned City
        { slot = "INVTYPE_HEAD", name = { "Electromagnetic Gigaflux Reactivator", "Electromagnetic Gigaflux Reactivator" }, itemID = 9492,
            min = 31, max = 42, source = "dungeon", where = { "Gnomeregan – Mekgineer Thermaplugg", "Gnomeregan – Mekgineer Thermaplugg" } },
        { slot = "INVTYPE_NECK", name = { "Triune Amulet (Sta+Int+Spi+SP)", "Triune Amulet (Ausd+Int+Wille+Zm)" }, itemID = 217301,
            min = 39, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_SHOULDER", name = { "Bloodmage Mantle", "Bloodmage Mantle" }, itemID = 7684,
            min = 30, max = 44, source = "dungeon", where = { "SM Graveyard – Bloodmage Thalnos", "SM Friedhof – Bloodmage Thalnos" } },
        { slot = "INVTYPE_CLOAK", name = { "Brilliant Cloak", "Brilliant Cloak" }, itemID = 277206,
            min = 25, max = 44, source = "quest", where = { "Quest: Strahnbrad Mystery", "Quest: Strahnbrad Mystery" } },
        { slot = "INVTYPE_FINGER", name = { "Philanthropist's Ring", "Philanthropist's Ring" }, itemID = 281635,
            min = 20, max = 44, source = "quest", where = { "Quest: Greater Friend of the Library", "Quest: Greater Friend of the Library" } },
        { slot = "INVTYPE_TRINKET", name = { "Heart of the Primeval", "Heart of the Primeval" }, itemID = 274615,
            min = 35, max = 44, source = "dungeon", where = { "The Drowned City – Primeval Elemental", "The Drowned City – Primeval Elemental" } },
        { slot = "INVTYPE_HOLDABLE", name = { "Orb of the Forgotten Seer (off-hand)", "Orb of the Forgotten Seer (Nebenhand)" }, itemID = 7685,
            min = 32, max = 44, source = "dungeon", where = { "SM Graveyard – Bloodmage Thalnos", "SM Friedhof – Bloodmage Thalnos" } },
    },

    -- Warrior weapons are the well-known Classic picks (named); armour/trinkets stay generic and fill in
    -- from the scanner. Tank-only pieces carry spec = "PROTECTION".
    WARRIOR = {
        { slot = "INVTYPE_2HWEAPON", name = { "A solid two-hander from an early quest", "Solider Zweihänder aus früher Quest" },
            min = 1, max = 18, source = "quest", where = { "Starting zones", "Startgebiete" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Smite's Mighty Hammer", "Smites Mächtiger Hammer" },
            min = 18, max = 30, source = "dungeon", where = { "The Deadmines", "Die Todesminen" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Whirlwind Axe (quest chain)", "Wirbelwindaxt (Questreihe)" },
            min = 30, max = 46, source = "quest", where = { "Whirlwind weapon quest", "Wirbelwind-Waffenquest" } },
        { slot = "INVTYPE_WEAPON", name = { "Gut Ripper", "Eingeweidereißer" },
            min = 42, max = 52, source = "dungeon", where = { "Zul'Farrak", "Zul'Farrak" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Sul'thraze the Lasher (combined)", "Sul'thraze der Peitscher (kombiniert)" },
            min = 46, max = 55, source = "dungeon", where = { "Zul'Farrak", "Zul'Farrak" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Corpsemaker", "Leichenmacher" },
            min = 50, max = 58, source = "dungeon", where = { "Blackrock Depths", "Schwarzfelstiefen" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Ravager", "Verwüster" },
            min = 54, max = 60, source = "dungeon", where = { "Lower Blackrock Spire", "Untere Schwarzfelsspitze" } },
        { slot = "INVTYPE_WEAPON", name = { "Dal'Rend's Sacred Charge", "Dal'Rends Heiliger Vorstoß" },
            min = 54, max = 60, source = "dungeon", where = { "Upper Blackrock Spire", "Obere Schwarzfelsspitze" } },
        { slot = "INVTYPE_HEAD", name = { "A strong mail/plate helm", "Starker Ketten-/Plattenhelm" },
            min = 40, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_TRINKET", name = { "An early strength/stamina trinket", "Früher Stärke-/Ausdauer-Schmuck" },
            min = 30, max = 50, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        -- Blacksmith-crafted plate (what a BS can make – ideal when gearing a warrior): Ornate Mithril (~50)
        { slot = "INVTYPE_HEAD", name = { "Ornate Mithril Helm (crafted plate)", "Kunstvoller Mithrilhelm (Platte, hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_SHOULDER", name = { "Ornate Mithril Shoulder (crafted)", "Kunstvolle Mithrilschultern (hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_CHEST", name = { "Ornate Mithril Breastplate (crafted)", "Kunstvoller Mithrilharnisch (hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_LEGS", name = { "Ornate Mithril Pants (crafted)", "Kunstvolle Mithrilhose (hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_HAND", name = { "Ornate Mithril Gloves (crafted)", "Kunstvolle Mithrilhandschuhe (hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_FEET", name = { "Ornate Mithril Boots (crafted)", "Kunstvolle Mithrilstiefel (hergestellt)" },
            min = 48, max = 56, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        -- Imperial Plate (higher blacksmithing set, ~55-60)
        { slot = "INVTYPE_HEAD", name = { "Imperial Plate Helm (crafted)", "Imperialer Plattenhelm (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_SHOULDER", name = { "Imperial Plate Shoulders (crafted)", "Imperiale Plattenschultern (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_CHEST", name = { "Imperial Plate Chest (crafted)", "Imperialer Plattenharnisch (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_LEGS", name = { "Imperial Plate Leggings (crafted)", "Imperiale Plattenbeinschienen (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_WAIST", name = { "Imperial Plate Belt (crafted)", "Imperialer Plattengürtel (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_WRIST", name = { "Imperial Plate Bracers (crafted)", "Imperiale Plattenarmschienen (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        { slot = "INVTYPE_FEET", name = { "Imperial Plate Boots (crafted)", "Imperiale Plattenstiefel (hergestellt)" },
            min = 55, max = 60, source = "crafted", where = { "Blacksmithing", "Schmiedekunst" } },
        -- Generic plate fill (drops) for slots/levels without a crafted pick
        { slot = "INVTYPE_SHOULDER", name = { "Strength/stamina plate shoulders", "Stärke-/Ausdauer-Plattenschultern" },
            min = 30, max = 54, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "Strength/stamina plate chest", "Stärke-/Ausdauer-Plattenbrust" },
            min = 20, max = 54, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_LEGS", name = { "Strength/stamina plate legs", "Stärke-/Ausdauer-Plattenbeine" },
            min = 20, max = 48, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_HAND", name = { "Strength/stamina gauntlets", "Stärke-/Ausdauer-Panzerhandschuhe" },
            min = 20, max = 54, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_WAIST", name = { "Strength/stamina plate belt", "Stärke-/Ausdauer-Plattengürtel" },
            min = 20, max = 54, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_WRIST", name = { "Strength/stamina bracers", "Stärke-/Ausdauer-Armschienen" },
            min = 20, max = 54, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_FEET", name = { "Strength/stamina plate boots", "Stärke-/Ausdauer-Plattenstiefel" },
            min = 20, max = 54, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_CLOAK", name = { "A strength/stamina cloak", "Stärke-/Ausdauer-Umhang" },
            min = 12, max = 60, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_NECK", name = { "A strength/stamina necklace", "Stärke-/Ausdauer-Halskette" },
            min = 12, max = 60, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_FINGER", name = { "A strength/stamina ring", "Stärke-/Ausdauer-Ring" },
            min = 12, max = 60, source = "boe", where = { "World drop", "Weltbeute" } },
        -- Protection-only (tank) targets – hidden for Arms/Fury.
        { slot = "INVTYPE_SHIELD", name = { "A high-block shield (tank)", "Schild mit hohem Block (Tank)" },
            min = 20, max = 60, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "PROTECTION" },
        { slot = "INVTYPE_TRINKET", name = { "A defensive/threat trinket (tank)", "Defensiv-/Bedrohungs-Schmuck (Tank)" },
            min = 40, max = 58, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "PROTECTION" },
        { slot = "INVTYPE_CHEST", name = { "A high-armour plate chest (tank)", "Platten-Brust mit viel Rüstung (Tank)" },
            min = 48, max = 58, source = "dungeon", where = { "Blackrock Depths", "Schwarzfelstiefen" }, spec = "PROTECTION" },
    },

    PALADIN = {
        -- Retribution (DPS) – strength two-hander.
        { slot = "INVTYPE_2HWEAPON", name = { "A strong strength two-hander", "Starker Stärke-Zweihänder" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" }, spec = "RETRIBUTION" },
        { slot = "INVTYPE_TRINKET", name = { "A strength/crit trinket (ret)", "Stärke-/Krit-Schmuck (Vergelter)" },
            min = 30, max = 58, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" }, spec = "RETRIBUTION" },
        -- Protection (tank) – 1H + shield.
        { slot = "INVTYPE_WEAPON", name = { "A fast one-hander for threat", "Schnelle Einhandwaffe für Bedrohung" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "PROTECTION" },
        { slot = "INVTYPE_SHIELD", name = { "A high-block shield (tank)", "Schild mit hohem Block (Tank)" },
            min = 20, max = 60, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "PROTECTION" },
        { slot = "INVTYPE_TRINKET", name = { "A defensive trinket (tank)", "Defensiv-Schmuck (Tank)" },
            min = 40, max = 58, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "PROTECTION" },
        -- Holy (healer) – int weapon + spellpower off-hand.
        { slot = "INVTYPE_WEAPON", name = { "An int healing mace", "Int-Heil-Streitkolben" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" }, spec = "HOLY" },
        { slot = "INVTYPE_HOLDABLE", name = { "A healing off-hand (sp/mp5)", "Heil-Nebenhand (Zm/mp5)" },
            min = 20, max = 55, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "HOLY" },
        -- Shared plate.
        { slot = "INVTYPE_HEAD", name = { "A strong plate helm", "Starker Plattenhelm" },
            min = 40, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "A strong plate chest", "Starke Plattenbrust" },
            min = 40, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
    },

    ROGUE = {
        { slot = "INVTYPE_WEAPON", name = { "An agility main-hand (dagger/sword)", "Beweglichkeits-Haupthand (Dolch/Schwert)" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" } },
        { slot = "INVTYPE_WEAPONOFFHAND", name = { "An agility off-hand (fast)", "Beweglichkeits-Nebenhand (schnell)" },
            min = 10, max = 52, source = "dungeon", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_RANGED", name = { "A thrown/bow stat weapon", "Wurf-/Bogen-Statwaffe" },
            min = 10, max = 50, source = "vendor", where = { "Vendor / world drop", "Händler / Weltbeute" } },
        { slot = "INVTYPE_HEAD", name = { "An agility leather helm", "Beweglichkeits-Lederhelm" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "An agility leather chest", "Beweglichkeits-Lederbrust" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_TRINKET", name = { "An agility/crit trinket", "Beweglichkeits-/Krit-Schmuck" },
            min = 30, max = 52, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
    },

    PRIEST = {
        { slot = "INVTYPE_WEAPON", name = { "An int caster mace/dagger", "Int-Zauber-Streitkolben/-Dolch" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" } },
        { slot = "INVTYPE_HOLDABLE", name = { "A spellpower off-hand", "Zaubermacht-Nebenhand" },
            min = 18, max = 52, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "A wand with spell damage", "Zauberstab mit Zauberschaden" },
            min = 10, max = 52, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_HEAD", name = { "An int cloth helm", "Int-Stoffhelm" },
            min = 20, max = 52, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_ROBE", name = { "An int cloth robe", "Int-Stoffrobe" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        -- Shadow (DPS) favours shadow spell damage over spirit/healing.
        { slot = "INVTYPE_TRINKET", name = { "A shadow spell-damage trinket", "Schatten-Zauberschaden-Schmuck" },
            min = 30, max = 52, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "SHADOW" },
    },

    SHAMAN = {
        -- Enhancement (melee) – agility/AP one-hander.
        { slot = "INVTYPE_WEAPON", name = { "An agility/AP one-hander", "Beweglichkeits-/AP-Einhandwaffe" },
            min = 10, max = 52, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" }, spec = "ENHANCEMENT" },
        -- Elemental/Restoration (caster/healer) – int weapon + off-hand.
        { slot = "INVTYPE_WEAPON", name = { "An int caster mace", "Int-Zauber-Streitkolben" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" }, spec = "ELEMENTAL" },
        { slot = "INVTYPE_HOLDABLE", name = { "A spellpower off-hand", "Zaubermacht-Nebenhand" },
            min = 18, max = 52, source = "dungeon", where = { "Dungeons", "Dungeons" }, spec = "ELEMENTAL" },
        { slot = "INVTYPE_WEAPON", name = { "A healing mace (sp/mp5)", "Heil-Streitkolben (Zm/mp5)" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" }, spec = "RESTORATION" },
        { slot = "INVTYPE_RELIC", name = { "A shaman relic/totem (stat)", "Schamanen-Relikt/Totem (Stat)" },
            min = 30, max = 52, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_HEAD", name = { "A mail helm (int or agi)", "Kettenhelm (Int oder Bew)" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "A mail chest (int or agi)", "Kettenbrust (Int oder Bew)" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
    },

    -- Warlock: int cloth caster (values a little more stamina than a mage). Named entries are well-known
    -- Classic picks (Scarlet Monastery's Magister's set, Staff of Jordan, crafted Shadoweave for shadow
    -- damage); the rest generic, scanner fills the rest. ALL ungeprüft, no IDs.
    WARLOCK = {
        -- Levels 1–30 (all warlock specs incl. Destruction share int cloth here): early quest cloth, a
        -- wand, and the well-known low-dungeon pieces (Shadowfang Keep, Blackfathom Deeps). Updated 2026-11-24.
        { slot = "INVTYPE_RANGEDRIGHT", name = { "A starter wand", "Anfänger-Zauberstab" },
            min = 5, max = 24, source = "vendor", where = { "Vendor / early quest", "Händler / frühe Quest" } },
        { slot = "INVTYPE_HEAD", name = { "Int cloth cap (1–20 quests)", "Int-Stoffkappe (Quests 1–20)" },
            min = 1, max = 22, source = "quest", where = { "Starting zones / early quests", "Startgebiete / frühe Quests" } },
        { slot = "INVTYPE_ROBE", name = { "Int cloth robe (1–20 quests)", "Int-Stoffrobe (Quests 1–20)" },
            min = 1, max = 24, source = "quest", where = { "Starting zones / early quests", "Startgebiete / frühe Quests" } },
        { slot = "INVTYPE_ROBE", name = { "Robes of Arugal (int)", "Roben von Arugal (Int)" },
            min = 22, max = 34, source = "dungeon", where = { "Shadowfang Keep", "Burg Schattenfang" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Rod of the Sleeper (caster staff)", "Rute des Schläfers (Zauberstab)" },
            min = 25, max = 34, source = "dungeon", where = { "Blackfathom Deeps", "Die Tiefschwarze Grotte" } },
        { slot = "INVTYPE_SHOULDER", name = { "Int cloth shoulders (1–30)", "Int-Stoffschultern (1–30)" },
            min = 1, max = 30, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" } },
        { slot = "INVTYPE_HAND", name = { "Int cloth gloves (1–30)", "Int-Stoffhandschuhe (1–30)" },
            min = 1, max = 30, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" } },
        { slot = "INVTYPE_LEGS", name = { "Int cloth leggings (1–30)", "Int-Stoffbeinlinge (1–30)" },
            min = 1, max = 30, source = "crafted", where = { "Tailoring / quests", "Schneiderei / Quests" } },
        { slot = "INVTYPE_WAIST", name = { "Int cloth belt (1–30)", "Int-Stoffgürtel (1–30)" },
            min = 1, max = 30, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_WRIST", name = { "Int cloth bracers (1–30)", "Int-Stoffarmschienen (1–30)" },
            min = 1, max = 30, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_FEET", name = { "Int cloth boots (1–30)", "Int-Stoffstiefel (1–30)" },
            min = 1, max = 30, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" } },
        { slot = "INVTYPE_NECK", name = { "Int/sp necklace (1–30)", "Int-/Zm-Halskette (1–30)" },
            min = 1, max = 30, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_CLOAK", name = { "Int/sp cloak (1–30)", "Int-/Zm-Umhang (1–30)" },
            min = 1, max = 30, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_FINGER", name = { "Int ring (1–30)", "Int-Ring (1–30)" },
            min = 1, max = 30, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_TRINKET", name = { "An early caster trinket", "Früher Caster-Schmuck" },
            min = 1, max = 30, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        -- Weapons / off-hand / wand (mid–high)
        { slot = "INVTYPE_WEAPON", name = { "An int caster dagger/sword (early)", "Int-Zauber-Dolch/-Schwert (früh)" },
            min = 10, max = 30, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        { slot = "INVTYPE_WEAPON", name = { "Hypnotic Blade (int dagger)", "Hypnotische Klinge (Int-Dolch)" },
            min = 30, max = 48, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_2HWEAPON", name = { "Staff of Jordan (spell power)", "Stab von Jordan (Zaubermacht)" },
            min = 45, max = 58, source = "drop", where = { "World drop", "Weltbeute" } },
        { slot = "INVTYPE_HOLDABLE", name = { "A shadow/spellpower off-hand", "Schatten-/Zaubermacht-Nebenhand" },
            min = 18, max = 58, source = "dungeon", where = { "Dungeons", "Dungeons" } },
        { slot = "INVTYPE_RANGEDRIGHT", name = { "A wand with spell/shadow damage", "Zauberstab mit Zauber-/Schattenschaden" },
            min = 10, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        -- Armour: early generic, Magister's set (Scarlet Monastery), then Shadoweave (crafted shadow dmg)
        { slot = "INVTYPE_HEAD", name = { "Int/sta cloth helm (early)", "Int-/Ausdauer-Stoffhelm (früh)" },
            min = 8, max = 30, source = "quest", where = { "Starting zone chain", "Startgebiets-Kette" } },
        { slot = "INVTYPE_HEAD", name = { "Magister's Crown (int)", "Krone des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_ROBE", name = { "Int/sta cloth robe (early)", "Int-/Ausdauer-Stoffrobe (früh)" },
            min = 8, max = 30, source = "quest", where = { "Zone quest reward", "Zonen-Questbelohnung" } },
        { slot = "INVTYPE_ROBE", name = { "Magister's Robes (int)", "Roben des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_ROBE", name = { "Shadoweave Robe (shadow, crafted)", "Schattengewebe-Robe (Schatten, hergestellt)" },
            min = 48, max = 58, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_SHOULDER", name = { "Magister's Mantle (int)", "Mantel des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_LEGS", name = { "Magister's Leggings (int)", "Beinkleid des Magisters (Int)" },
            min = 32, max = 46, source = "dungeon", where = { "Scarlet Monastery", "Scharlachrotes Kloster" } },
        { slot = "INVTYPE_HAND", name = { "Shadoweave Gloves (shadow, crafted)", "Schattengewebe-Handschuhe (Schatten, hergestellt)" },
            min = 48, max = 58, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_HAND", name = { "Int/sta cloth gloves", "Int-/Ausdauer-Stoffhandschuhe" },
            min = 15, max = 48, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_WRIST", name = { "Int/sta cloth bracers", "Int-/Ausdauer-Stoffarmschienen" },
            min = 15, max = 58, source = "crafted", where = { "Tailoring / drops", "Schneiderei / Beute" } },
        { slot = "INVTYPE_WAIST", name = { "Int/sta cloth belt", "Int-/Ausdauer-Stoffgürtel" },
            min = 15, max = 58, source = "drop", where = { "Dungeons / world drop", "Dungeons / Weltbeute" } },
        { slot = "INVTYPE_FEET", name = { "Shadoweave Boots (shadow, crafted)", "Schattengewebe-Stiefel (Schatten, hergestellt)" },
            min = 48, max = 58, source = "crafted", where = { "Tailoring", "Schneiderei" } },
        { slot = "INVTYPE_CLOAK", name = { "An int/spellpower cloak", "Int-/Zaubermacht-Umhang" },
            min = 12, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_NECK", name = { "An int/spellpower necklace", "Int-/Zaubermacht-Halskette" },
            min = 12, max = 58, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_FINGER", name = { "An intellect ring", "Int-Ring" },
            min = 12, max = 58, source = "boe", where = { "World drop", "Weltbeute" } },
        { slot = "INVTYPE_TRINKET", name = { "A spell-damage trinket", "Zauberschaden-Schmuck" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" } },
    },

    DRUID = {
        -- Balance/Restoration (caster/healer) – int weapon + off-hand.
        { slot = "INVTYPE_WEAPON", name = { "An int caster dagger/mace", "Int-Zauber-Dolch/-Streitkolben" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" }, spec = "BALANCE" },
        { slot = "INVTYPE_WEAPON", name = { "A healing mace (sp/mp5)", "Heil-Streitkolben (Zm/mp5)" },
            min = 10, max = 52, source = "quest", where = { "Zone quest reward / dungeons", "Zonen-Quest / Dungeons" }, spec = "RESTORATION" },
        -- Feral (cat/bear) – agility/strength staff or mace; stats matter more than weapon dps in forms.
        { slot = "INVTYPE_2HWEAPON", name = { "An agility/strength staff (feral stats)", "Bew-/Stärke-Stab (Wildheit-Stats)" },
            min = 20, max = 58, source = "dungeon", where = { "Dungeons / quests", "Dungeons / Quests" }, spec = "FERAL" },
        { slot = "INVTYPE_RELIC", name = { "A druid relic/idol (stat)", "Druiden-Relikt/Götze (Stat)" },
            min = 30, max = 52, source = "drop", where = { "World drop / dungeons", "Weltbeute / Dungeons" } },
        { slot = "INVTYPE_HEAD", name = { "A leather helm (stats for spec)", "Lederhelm (Stats je Skillung)" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
        { slot = "INVTYPE_CHEST", name = { "A leather chest (stats for spec)", "Lederbrust (Stats je Skillung)" },
            min = 35, max = 52, source = "dungeon", where = { "Mid-level dungeons", "Mittelstufen-Dungeons" } },
    },
}

-- Best-in-slot hand entries for the evaluation target's class, for the given inventory slot (slotName,
-- e.g. "MainHandSlot") at the given level. Uses the same slot logic as discovered items (ItemFitsSlot),
-- so a two-hander lands only on the main hand and a shield only on the off hand – no cross-hand mix.
-- Reads the EVAL target (GetEvalContext), so judging "Warrior" on your paladin shows warrior BiS.
function GearAdvisor:GetBiSForSlot(slotName, level)
    local class, spec = self:GetEvalContext()
    local list = class and self.BIS and self.BIS[class]
    if not (list and slotName) then
        return {}
    end
    local out = {}
    for _, entry in ipairs(list) do
        if self:ItemFitsSlot(entry.slot, slotName) and (not level or (entry.min or 0) <= level)
            and (not entry.spec or entry.spec == spec) then
            out[#out + 1] = entry
        end
    end
    table.sort(out, function(a, b) return (a.min or 0) > (b.min or 0) end)
    return out
end
