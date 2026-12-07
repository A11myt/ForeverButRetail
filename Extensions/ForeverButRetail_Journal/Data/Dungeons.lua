local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Hand-maintained list of the Classic-era dungeons (the Encounter Journal has no data in Forever).
-- Shared via ns.JournalData (public for other extensions).
--
-- Texts are { English, German }. Bosses: { key, npcID or false, English name, German name }.
-- instanceID = instance map ID from GetInstanceInfo() (8th return).
--
-- ungeprüft: instance IDs, NPC IDs and German names come from memory of the Classic-era game.
-- Loot matching tries the NPC ID first and falls back to the (localized) boss name, so a wrong
-- ID only costs the ID match. Check with "/fbr journal debug" (target a boss) and fix here.
-- faction = the faction most of the dungeon's quests are for (nil = both).
-- Several dungeons can share one instanceID (wings); "instance" is then the shared instance name.

local dungeons = {}

local function Dungeon(entry)
    entry.kind = entry.kind or "dungeon"
    dungeons[#dungeons + 1] = entry
end

local SM = { "Scarlet Monastery", "Das Scharlachrote Kloster" }
local BRS = { "Blackrock Spire", "Schwarzfelsspitze" }
local DM = { "Dire Maul", "Düsterbruch" }

Dungeon({
    key = "RFC", instanceID = 389, minLevel = 13, maxLevel = 18, faction = "Horde",
    name = { "Ragefire Chasm", "Der Flammenschlund" },
    zone = { "Orgrimmar", "Orgrimmar" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "oggleflint", 11517, "Oggleflint", "Oggleflint",
            tips = { "Troggs leader near the entrance. Simple melee fight; pull his packs one at a time.",
                "Trogg-Anführer nahe dem Eingang. Einfacher Nahkampf; seine Gruppen einzeln ziehen." } },
        { "taragaman", 11520, "Taragaman the Hungerer", "Taragaman der Hungerleider", loot = { 14145, 14148, 14149 },
            tips = { "Fire Nova hits everyone nearby and he uppercuts the tank. Melee spread a little, healer stays at range.",
                "Feuernova trifft alle in der Nähe, dazu ein Aufwärtshaken auf den Tank. Nahkämpfer etwas verteilen, Heiler auf Abstand." } },
        { "jergosh", 11518, "Jergosh the Invoker", "Jergosh der Herbeirufer", loot = { 14147, 14150 },
            tips = { "Caster: Shadow Bolts, Immolate and Curse of Weakness. Interrupt his casts and dispel the curse.",
                "Zauberwirker: Schattenblitze, Feuerbrand und Fluch der Schwäche. Zauber unterbrechen, Fluch entfernen." } },
        { "bazzalan", 11519, "Bazzalan", "Bazzalan", loot = { 14151 },
            tips = { "Rogue-type satyr with poison. Cure the poison and keep him on the tank.",
                "Satyr-Schurke mit Gift. Gift entfernen und ihn beim Tank halten." } },
    },
})

Dungeon({
    key = "WC", instanceID = 43, minLevel = 17, maxLevel = 24, faction = "Horde",
    name = { "Wailing Caverns", "Die Höhlen des Wehklagens" },
    zone = { "The Barrens", "Brachland" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "anacondra", 3671, "Lady Anacondra", "Lady Anacondra", loot = { 10412, 5404 },
            tips = { "Druid of the Fang: casts Sleep and Lightning Bolt and heals herself. Interrupt the heals.",
                "Druidin des Giftzahns: wirkt Schlaf und Blitzschlag und heilt sich. Heilungen unterbrechen." } },
        { "cobrahn", 3669, "Lord Cobrahn", "Lord Kobrahn", loot = { 6460, 10410, 6465 },
            tips = { "Turns into a serpent at low health and poisons. Keep cure poison ready.",
                "Verwandelt sich bei wenig Leben in eine Schlange und vergiftet. Gift entfernen bereithalten." } },
        { "kresh", 3653, "Kresh", "Kresh", loot = { 13245, 6447 },
            tips = { "Giant turtle wandering in the water. Hits hard but has no special abilities.",
                "Riesenschildkröte, die durchs Wasser wandert. Schlägt hart, aber ohne Besonderheiten." } },
        { "pythas", 3670, "Lord Pythas", "Lord Pythas", loot = { 6472, 6473 },
            tips = { "Casts Sleep and Thunderclap and heals himself. Interrupt the heals, stay out of melee if you can.",
                "Wirkt Schlaf und Donnerknall und heilt sich. Heilungen unterbrechen." } },
        { "skum", 3674, "Skum", "Skum", loot = { 6448, 6449 },
            tips = { "Thunder lizard with Chained Bolt. Easy; spread out a little.",
                "Donnerechse mit Kettenblitz. Leicht; etwas verteilen." } },
        { "serpentis", 3673, "Lord Serpentis", "Lord Serpentis", loot = { 6469, 5970, 10411, 6459 },
            tips = { "Last of the four Druids of the Fang: Sleep, Lightning Bolt, heals. Interrupt and burst.",
                "Letzter der vier Druiden des Giftzahns: Schlaf, Blitzschlag, Heilung. Unterbrechen und schnell Schaden." } },
        { "verdan", 5775, "Verdan the Everliving", "Verdan der Ewiglebende", loot = { 6629, 6630, 6631 },
            tips = { "Grasping Vines knock everyone down. Fight him away from the ledge.",
                "Greifende Ranken werfen alle zu Boden. Nicht an der Kante kämpfen." } },
        { "mutanus", 3654, "Mutanus the Devourer", "Mutanus der Verschlinger", loot = { 10441, 6461, 6627, 6463 },
            tips = { "Appears after the Disciple's ritual once all four Druids of the Fang are dead. Casts Naralex' Nightmare (sleep) and Thundercrack – dispel the sleep.",
                "Erscheint beim Ritual des Jüngers, wenn alle vier Druiden des Giftzahns tot sind. Wirkt Naralex' Albtraum (Schlaf) und Donnerknall – Schlaf entfernen." } },
    },
})

Dungeon({
    key = "DM", instanceID = 36, minLevel = 17, maxLevel = 26, faction = "Alliance",
    name = { "The Deadmines", "Die Todesminen" },
    zone = { "Westfall", "Westfall" },
    -- Loot tables and tips: pilot dungeon. ungeprüft: item IDs from memory of the Classic-era game;
    -- the names the client resolves are written to db.lootCheck for comparison (read-selftest -Key lootCheck).
    bosses = {
        { "rhahkzor", 644, "Rhahk'Zor", "Rhahk'Zor", loot = { 5187 },
            tips = { "Ogre with heavy melee hits and no adds. The tank keeps him facing away; casters stay at range.",
                "Oger mit harten Nahkampftreffern, ohne Begleiter. Der Tank dreht ihn weg, Zauberer bleiben auf Abstand." } },
        { "sneedshredder", 642, "Sneed's Shredder", "Sneeds Schredder", loot = { 1937, 2169 },
            tips = { "When the shredder is destroyed, Sneed jumps out – keep damage ready for him.",
                "Ist der Schredder zerstört, springt Sneed heraus – Schaden für ihn bereithalten." } },
        { "sneed", 643, "Sneed", "Sneed", loot = { 5194, 5195 },
            tips = { "Appears after his shredder dies. Weak on his own; kill him quickly before he runs.",
                "Erscheint nach seinem Schredder. Allein schwach – schnell erledigen." } },
        { "gilnid", 1763, "Gilnid", "Gilnid", loot = { 1156, 5199 },
            tips = { "Fights in the foundry together with goblin craftsmen. Pull carefully and kill the adds first.",
                "Kämpft in der Gießerei mit Goblin-Handwerkern. Vorsichtig pullen, zuerst die Begleiter." } },
        { "smite", 646, "Mr. Smite", "Mr. Smite", loot = { 5192, 5196, 7230 },
            tips = { "Stuns the group with a stomp and switches weapons as his health drops – save cooldowns for the later phases.",
                "Betäubt die Gruppe mit einem Stampfer und wechselt mit sinkendem Leben die Waffe – Abklingzeiten für später aufheben." } },
        { "greenskin", 647, "Captain Greenskin", "Kapitän Grünhaut", loot = { 5200, 5201, 10403 },
            tips = { "Comes with pirate guards. Crowd-control or kill them first; Greenskin's cleave hits players next to the tank.",
                "Kommt mit Piraten-Wachen. Diese zuerst ausschalten oder kontrollieren; sein Spalten trifft auch Spieler neben dem Tank." } },
        { "vancleef", 639, "Edwin VanCleef", "Edwin van Cleef", loot = { 5191, 5193, 5202, 10399 },
            tips = { "Calls Defias guards as his health drops. Kill the guards quickly, then return to VanCleef.",
                "Ruft mit sinkendem Leben Defias-Wachen. Die Wachen schnell töten, dann zurück auf van Cleef." } },
        { "cookie", 645, "Cookie", "Cookie", loot = { 5197, 5198 }, -- deDE laut Itemnamen „Cookies …“
            tips = { "The ship's cook. Easy fight; he heals himself with food – interrupt or burst him.",
                "Der Schiffskoch. Leichter Kampf; er heilt sich mit Essen – unterbrechen oder schnell Schaden machen." } },
    },
})

Dungeon({
    key = "SFK", instanceID = 33, minLevel = 22, maxLevel = 30, faction = "Horde",
    name = { "Shadowfang Keep", "Burg Schattenfang" },
    zone = { "Silverpine Forest", "Silberwald" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "rethilgore", 3914, "Rethilgore", "Rethilgore",
            tips = { "Worgen in the courtyard prison. Freeing the prisoners after him opens the courtyard door.",
                "Worg im Kerker am Hof. Danach die Gefangenen befreien – sie öffnen das Hoftor." } },
        { "razorclaw", 3886, "Razorclaw the Butcher", "Klingenklaue der Metzger", loot = { 1292, 6226 }, -- ungeprüft (deDE)
            tips = { "Kitchen boss with a heavy cleave. Only the tank in front of him.",
                "Küchen-Boss mit starkem Spalten. Nur der Tank vor ihm." } },
        { "silverlaine", 3887, "Baron Silverlaine", "Baron Silberlein", loot = { 6321, 6323 },
            tips = { "Ghost with Veil of Shadow (less healing received). Remove the curse if you can.",
                "Geist mit Schattenschleier (weniger erhaltene Heilung). Fluch entfernen, wenn möglich." } },
        { "springvale", 4278, "Commander Springvale", "Kommandant Springvale", loot = { 3191, 6320 },
            tips = { "Undead paladin: heals himself and uses Holy Light – interrupt it. Comes with guards.",
                "Untoter Paladin: heilt sich mit Heiligem Licht – unterbrechen. Kommt mit Wachen." } },
        { "odo", 4279, "Odo the Blindwatcher", "Odo der Blindseher", loot = { 6318, 6319 },
            tips = { "Howling Rage makes him faster and stronger the lower his health. Use cooldowns at the end.",
                "Heulende Wut macht ihn mit sinkendem Leben schneller und stärker. Abklingzeiten zum Schluss." } },
        { "fenrus", 4274, "Fenrus the Devourer", "Fenrus der Verschlinger", loot = { 3230 },
            tips = { "Big wolf with Toxic Saliva. Cure poison; after his death Arugal's voice summons Vorpal guards.",
                "Großer Wolf mit giftigem Speichel. Gift entfernen; nach seinem Tod erscheinen Wachen." } },
        { "nandos", 3927, "Wolf Master Nandos", "Wolfmeister Nandos", loot = { 3748, 6314 },
            tips = { "Calls his wolves (Lupine Horror, Wolfguard). Kill the wolves first or keep them tanked.",
                "Ruft seine Wölfe. Zuerst die Wölfe töten oder beim Tank halten." } },
        { "arugal", 4275, "Archmage Arugal", "Erzmagier Arugal", loot = { 6220, 6324, 6392 },
            tips = { "Teleports between platforms, casts Void Bolt and curses a player into a worgen. Stay together and interrupt.",
                "Teleportiert sich zwischen Plattformen, wirkt Leerenblitz und verflucht Spieler zum Worg. Zusammenbleiben, unterbrechen." } },
    },
})

Dungeon({
    key = "BFD", instanceID = 48, minLevel = 24, maxLevel = 32,
    name = { "Blackfathom Deeps", "Die Tiefschwarze Grotte" },
    zone = { "Ashenvale", "Eschental" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "ghamoora", 4887, "Ghamoo-ra", "Ghamoo-ra", loot = { 6907, 6908 },
            tips = { "Giant turtle with a Trample that hits everyone in front. Only the tank faces him.",
                "Riesenschildkröte mit Zertrampeln nach vorne. Nur der Tank steht vor ihr." } },
        { "sarevess", 4831, "Lady Sarevess", "Lady Sarevess", loot = { 888, 3078, 11121 },
            tips = { "Naga with Forked Lightning and Slow; her two guards come along. Kill the guards, interrupt her.",
                "Naga mit Gabelblitz und Verlangsamen, dazu zwei Wachen. Wachen zuerst, sie unterbrechen." } },
        { "gelihast", 6243, "Gelihast", "Gelihast", loot = { 6905, 6906 },
            tips = { "Murloc leader with Shadow Bolt and a net. Clear the murlocs around him first.",
                "Murloc-Anführer mit Schattenblitz und Netz. Erst die Murlocs um ihn herum." } },
        { "lorgus", 12902, "Lorgus Jett", "Lorgus Jett",
            tips = { "Wandering shaman (not always there). Kill his totems; interrupt Lightning Bolt.",
                "Umherwandernder Schamane (nicht immer da). Totems zerstören, Blitzschlag unterbrechen." } },
        { "aquanis", 12876, "Baron Aquanis", "Baron Aquanis", loot = { 16782 },
            tips = { "Summoned at the altar by the fountain. Frost Nova and Frostbolt – healer stays at range.",
                "Wird am Altar beschworen. Frostnova und Frostblitz – Heiler auf Abstand." } },
        { "kelris", 4832, "Twilight Lord Kelris", "Zwielichtlord Kelris", loot = { 1155, 6903 },
            tips = { "Puts a player to sleep and casts Mind Blast. Afterwards light the four braziers to open the way to Aku'mai.",
                "Schläfert einen Spieler ein und wirkt Gedankenschlag. Danach die vier Kohlenbecken entzünden – das öffnet den Weg zu Aku'mai." } },
        { "serrakis", 4830, "Old Serra'kis", "Old Serra'kis", loot = { 6901, 6902, 6904 }, -- ungeprüft (deDE)
            tips = { "Underwater shark – watch your breath and fight near the surface.",
                "Hai unter Wasser – auf den Atem achten, nahe der Oberfläche kämpfen." } },
        { "akumai", 4829, "Aku'mai", "Aku'mai", loot = { 6909, 6910, 6911 },
            tips = { "Poison Cloud and an enrage at low health. Spread out, save healing cooldowns for the end.",
                "Giftwolke und Raserei bei wenig Leben. Verteilen, Heil-Abklingzeiten fürs Ende." } },
    },
})

Dungeon({
    key = "STOCKS", instanceID = 34, minLevel = 24, maxLevel = 32, faction = "Alliance",
    name = { "The Stockade", "Das Verlies" },
    zone = { "Stormwind City", "Sturmwind" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "targorr", 1696, "Targorr the Dread", "Targorr der Schreckliche", -- ungeprüft (deDE)
            tips = { "Enrages at low health. Quest target (his head) for Stormwind.",
                "Wird bei wenig Leben rasend. Questziel (sein Kopf) für Sturmwind." } },
        { "kam", 1666, "Kam Deepfury", "Kam Tiefenzorn", loot = { 2280 }, -- ungeprüft (deDE)
            tips = { "Dwarf with Shield Bash and Defensive Stance. Quest target for Thelsamar.",
                "Zwerg mit Schildhieb und Verteidigungshaltung. Questziel aus Thelsamar." } },
        { "hamhock", 1717, "Hamhock", "Hamhock",
            tips = { "Ogre with Chain Lightning and Bloodlust. Spread out a little.",
                "Oger mit Kettenblitz und Kampfrausch. Etwas verteilen." } },
        { "bazil", 1716, "Bazil Thredd", "Bazil Thredd",
            tips = { "Throws Smoke Bombs (stun). Quest target – his head goes to Stormwind.",
                "Wirft Rauchbomben (Betäubung). Questziel – sein Kopf geht nach Sturmwind." } },
        { "dextren", 1663, "Dextren Ward", "Dextren Ward",
            tips = { "Fears the group with Intimidating Shout. Watch for adds when people run.",
                "Furcht auf die Gruppe. Aufpassen, dass fliehende Spieler keine weiteren Gegner ziehen." } },
        { "bruegal", 1720, "Bruegal Ironknuckle", "Bruegal Eisenfaust", loot = { 3228, 2941, 2942 }, -- ungeprüft (deDE)
            tips = { "Rare spawn (not always there). Simple melee fight.",
                "Seltener Gegner (nicht immer da). Einfacher Nahkampf." } },
    },
})

Dungeon({
    key = "GNOMER", instanceID = 90, minLevel = 29, maxLevel = 38, faction = "Alliance",
    name = { "Gnomeregan", "Gnomeregan" },
    zone = { "Dun Morogh", "Dun Morogh" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "grubbis", 7361, "Grubbis", "Grubbis", loot = { 9445 },
            tips = { "Trogg with his pet basilisk Chomper, summoned by a gnome event. Kill Chomper or keep it on the tank.",
                "Trogg mit seinem Basilisken Mampfer, ausgelöst durch ein Gnom-Ereignis. Mampfer töten oder beim Tank halten." } },
        { "fallout", 7079, "Viscous Fallout", "Viscous Fallout", loot = { 9452, 9453, 9454 }, -- ungeprüft (deDE)
            tips = { "Slime with a poison/disease effect. Cure it; otherwise a simple fight.",
                "Schleim mit Gift-/Krankheitseffekt. Entfernen; sonst ein einfacher Kampf." } },
        { "electrocutioner", 6329, "Electrocutioner 6000", "Elektrokutor 6000", loot = { 9446, 9447, 9448 }, -- ungeprüft (deDE)
            tips = { "Chain Lightning on the group – spread out. Drops the Workshop Key.",
                "Kettenblitz auf die Gruppe – verteilen. Lässt den Werkstattschlüssel fallen." } },
        { "pummeler", 6229, "Crowd Pummeler 9-60", "Crowd Pummeler 9-60", loot = { 9449, 9450 }, -- ungeprüft (deDE)
            tips = { "Knocks players back and hits everyone in front. Only the tank faces it, keep your back away from ledges.",
                "Stößt Spieler zurück und trifft alle vor sich. Nur der Tank vorne, nicht mit dem Rücken zur Kante." } },
        { "ambassador", 6228, "Dark Iron Ambassador", "Botschafter der Dunkeleisenzwerge", loot = { 9455, 9456, 9457 }, -- ungeprüft (deDE)
            tips = { "Rare fire caster with a Fire Shield. Interrupt and kill his fire elemental.",
                "Seltener Feuerzauberer mit Feuerschild. Unterbrechen und seinen Feuerelementar töten." } },
        { "thermaplugg", 7800, "Mekgineer Thermaplugg", "Robogenieur Thermaplugg", loot = { 9458, 9459, 9461, 9492 },
            tips = { "Bombs walk out of the wall pipes. Press the buttons at the pipes to stop them and kill loose bombs fast.",
                "Aus den Wandrohren laufen Bomben. Die Knöpfe an den Rohren drücken und freie Bomben schnell töten." } },
    },
})

Dungeon({
    key = "RFK", instanceID = 47, minLevel = 29, maxLevel = 38,
    name = { "Razorfen Kraul", "Der Kral von Klingenhauer" },
    zone = { "The Barrens", "Brachland" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "roogug", 6168, "Roogug", "Roogug",
            tips = { "Geomancer with earth totems. Kill the totems, interrupt his casts.",
                "Geomant mit Erdtotems. Totems zerstören, Zauber unterbrechen." } },
        { "aggem", 4424, "Aggem Thorncurse", "Aggem Dornfluch", loot = { 6681 },
            tips = { "Heals and summons a boar. Interrupt the heals; kill the boar or let the tank hold it.",
                "Heilt sich und ruft einen Eber. Heilungen unterbrechen; Eber töten oder beim Tank halten." } },
        { "jargba", 4428, "Death Speaker Jargba", "Todessprecher Jargba", loot = { 6685, 6682, 2816 },
            tips = { "Mind-controls a player. Crowd-control the controlled player instead of killing them, burst Jargba.",
                "Übernimmt einen Spieler per Gedankenkontrolle. Diesen kontrollieren statt angreifen, Jargba schnell töten." } },
        { "ramtusk", 4420, "Overlord Ramtusk", "Oberanführer Rammhauer", loot = { 6686, 6687 }, -- ungeprüft (deDE)
            tips = { "Comes with guards and a Thunderclap. Pull him away from his packs.",
                "Kommt mit Wachen und Donnerknall. Weg von seinen Gruppen ziehen." } },
        { "agathelos", 4422, "Agathelos the Raging", "Agathelos der Tobende", loot = { 6690, 6691 },
            tips = { "Giant boar with Left for Dead and an enrage. Clear the boars around his pen first.",
                "Riesiger Eber mit Raserei. Erst die Eber um sein Gehege räumen." } },
        { "blindhunter", 4425, "Blind Hunter", "Blinder Jäger", loot = { 6695, 6697, 6696 },
            tips = { "Rare giant bat. Simple fight.", "Seltene Riesenfledermaus. Einfacher Kampf." } },
        { "charlga", 4421, "Charlga Razorflank", "Charlga Klingenflanke", loot = { 6692, 6693, 6694 },
            tips = { "Heals herself and her guards, casts Chain Bolt. Interrupt the heals, kill the guards.",
                "Heilt sich und ihre Wachen, wirkt Kettenblitz. Heilungen unterbrechen, Wachen töten." } },
        { "halmgar", 4842, "Earthcaller Halmgar", "Erdrufer Halmgar", loot = { 6688, 6689 },
            tips = { "Rare shaman with an earth elemental. Kill or hold the elemental.",
                "Seltener Schamane mit Erdelementar. Elementar töten oder halten." } },
    },
})

Dungeon({
    key = "SM_GY", instanceID = 189, instance = SM, minLevel = 26, maxLevel = 36,
    name = { "Scarlet Monastery: Graveyard", "Scharlachrotes Kloster: Friedhof" },
    wing = { "Graveyard", "Friedhof" },
    zone = { "Tirisfal Glades", "Tirisfal" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "vishas", 3983, "Interrogator Vishas", "Befrager Vishas", loot = { 7682, 7683 },
            tips = { "Shadow Word: Pain on the tank and a fear at low health. Dispel, keep fighting near him.",
                "Schattenwort: Schmerz auf den Tank und Furcht bei wenig Leben. Entfernen, nah bei ihm bleiben." } },
        { "thalnos", 4543, "Bloodmage Thalnos", "Blutmagier Thalnos", loot = { 7684, 7685 },
            tips = { "Fire caster with Flame Spike and Fire Nova. Interrupt, melee spread a little.",
                "Feuerzauberer mit Flammenstachel und Feuernova. Unterbrechen, Nahkämpfer etwas verteilen." } },
        { "ironspine", 6489, "Ironspine", "Eisenstachel", loot = { 7686, 7687, 7688 }, -- rare, ungeprüft (deDE)
            tips = { "Rare skeleton with Poison Cloud. Move out of it.", "Seltenes Skelett mit Giftwolke. Hinausgehen." } },
        { "azshir", 6490, "Azshir the Sleepless", "Azshir der Schlaflose", loot = { 7708, 7709, 7731 }, -- rare
            tips = { "Rare ghost with Terrify and Call of the Grave. Dispel the curse.",
                "Seltener Geist mit Schrecken und Ruf des Grabes. Fluch entfernen." } },
        { "fallenchampion", 6488, "Fallen Champion", "Gefallener Champion", loot = { 7689, 7690, 7691 }, -- rare
            tips = { "Rare undead knight with Cleave. Only the tank in front.", "Seltener untoter Ritter mit Spalten. Nur der Tank vorne." } },
    },
})

Dungeon({
    key = "SM_LIB", instanceID = 189, instance = SM, minLevel = 29, maxLevel = 39,
    name = { "Scarlet Monastery: Library", "Scharlachrotes Kloster: Bibliothek" },
    wing = { "Library", "Bibliothek" },
    zone = { "Tirisfal Glades", "Tirisfal" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "loksey", 3974, "Houndmaster Loksey", "Hundemeister Loksey", loot = { 7756, 3456, 7710 },
            tips = { "Calls his three hounds with Summon Scarlet Hound. Kill the dogs first or AoE them down.",
                "Ruft drei Hunde. Erst die Hunde töten oder mit Flächenschaden erledigen." } },
        { "doan", 6487, "Arcanist Doan", "Arkanist Doan", loot = { 7711, 7712, 7713, 7714 },
            tips = { "At half health he casts a shield and then Detonation – run away from him when he shields.",
                "Bei halbem Leben Schild, danach Detonation – weglaufen, sobald er den Schild wirkt." } },
    },
})

Dungeon({
    key = "SM_ARM", instanceID = 189, instance = SM, minLevel = 32, maxLevel = 42,
    name = { "Scarlet Monastery: Armory", "Scharlachrotes Kloster: Waffenkammer" },
    wing = { "Armory", "Waffenkammer" },
    zone = { "Tirisfal Glades", "Tirisfal" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "herod", 3975, "Herod", "Herod", loot = { 7717, 7718, 7719, 10330 },
            tips = { "Whirlwind hits everyone near him – melee step out while he spins. After his death a wave of trainees rushes in: gather and AoE.",
                "Wirbelwind trifft alle in der Nähe – Nahkämpfer raus, solange er wirbelt. Nach seinem Tod stürmt eine Welle Rekruten herein: sammeln und Flächenschaden." } },
    },
})

Dungeon({
    key = "SM_CATH", instanceID = 189, instance = SM, minLevel = 35, maxLevel = 45,
    name = { "Scarlet Monastery: Cathedral", "Scharlachrotes Kloster: Kathedrale" },
    wing = { "Cathedral", "Kathedrale" },
    zone = { "Tirisfal Glades", "Tirisfal" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "fairbanks", 4542, "High Inquisitor Fairbanks", "Hochinquisitor Fairbanks", loot = { 19507, 19508, 19509 },
            tips = { "Hidden in the room behind the cathedral. Casts Sleep and Power Word: Shield; dispel the shield.",
                "Versteckt im Raum hinter der Kathedrale. Wirkt Schlaf und Machtwort: Schild; Schild entfernen." } },
        { "mograine", 3976, "Scarlet Commander Mograine", "Scharlachroter Kommandant Mograine", loot = { 7723, 7724, 7726 },
            tips = { "Hits hard with Crusader Strike; Whitemane joins when he dies and resurrects him.",
                "Schlägt hart mit Kreuzfahrerstoß; bei seinem Tod kommt Weißsträhne und belebt ihn wieder." } },
        { "whitemane", 3977, "High Inquisitor Whitemane", "Hochinquisitorin Weißsträhne", loot = { 7720, 7721, 7722 },
            tips = { "Puts the group to sleep and resurrects Mograine. Kill her first while Mograine is down, interrupt her heals.",
                "Schläfert die Gruppe ein und belebt Mograine. Zuerst sie töten, solange Mograine liegt; Heilungen unterbrechen." } },
    },
})

Dungeon({
    key = "RFD", instanceID = 129, minLevel = 37, maxLevel = 46,
    name = { "Razorfen Downs", "Die Hügel von Klingenhauer" },
    zone = { "The Barrens", "Brachland" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "tutenkash", 7355, "Tuten'kash", "Tuten'kash", loot = { 10775, 10776, 10777 },
            tips = { "Spider boss summoned by ringing the gong three times; waves of spiders come first. Web Spray roots – cure poison.",
                "Spinnen-Boss, erscheint nach dreimaligem Gongschlag; vorher Spinnenwellen. Netzspray fesselt – Gift entfernen." } },
        { "mordresh", 7357, "Mordresh Fire Eye", "Mordresh Feuerauge", loot = { 10769, 10771 },
            tips = { "Fire caster with Fire Nova. Interrupt his Fireballs, melee spread a little.",
                "Feuerzauberer mit Feuernova. Feuerbälle unterbrechen, Nahkämpfer etwas verteilen." } },
        { "glutton", 8567, "Glutton", "Nimmersatt", loot = { 10772, 10774 }, -- ungeprüft (deDE)
            tips = { "Enrages at low health – save cooldowns for the end.", "Raserei bei wenig Leben – Abklingzeiten fürs Ende." } },
        { "ragglesnout", 7354, "Ragglesnout", "Ragglesnout", loot = { 10768, 10767 }, -- rare, ungeprüft (deDE)
            tips = { "Rare quilboar priest: heals himself and Shadow Word: Pain. Interrupt.",
                "Seltener Stacheleber-Priester: heilt sich, Schattenwort: Schmerz. Unterbrechen." } },
        { "plaguemaw", 7356, "Plaguemaw the Rotting", "Seuchenschlund der Faulende", loot = { 10760, 10766 }, -- rare, ungeprüft (deDE)
            tips = { "Rare with a disease cloud. Cure disease.", "Selten, mit Krankheitswolke. Krankheit entfernen." } },
        { "amnennar", 7358, "Amnennar the Coldbringer", "Amnennar der Kältebringer", loot = { 10762, 10763, 10764, 10765 },
            tips = { "Frost lich: Frost Nova and Frostbolt; at low health he summons spectral copies. Kill the adds quickly.",
                "Frost-Lich: Frostnova und Frostblitz; bei wenig Leben ruft er Abbilder. Begleiter schnell töten." } },
    },
})

Dungeon({
    key = "ULDA", instanceID = 70, minLevel = 41, maxLevel = 51,
    name = { "Uldaman", "Uldaman" },
    zone = { "Badlands", "Ödland" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08); boss assignment and tips from memory.
    bosses = {
        { "revelosh", 6910, "Revelosh", "Revelosh", loot = { 9387, 9388, 9389, 9390 },
            tips = { "Trogg caster with Chain Lightning, outside the main entrance. Interrupt and spread out.",
                "Trogg-Zauberer mit Kettenblitz, vor dem Haupteingang. Unterbrechen, verteilen." } },
        { "baelog", 6906, "Baelog", "Baelog", loot = { 9399, 9400, 9401 },
            tips = { "Lost Vikings: Baelog with Eric and Olaf. Kill them one after another, Olaf last.",
                "Die verlorenen Wikinger: Baelog mit Eric und Olaf. Nacheinander töten, Olaf zuletzt." } },
        { "ironaya", 7228, "Ironaya", "Ironaya", loot = { 9407, 9408, 9409 },
            tips = { "Knock Away and War Stomp. Tank her against a wall; enrages at low health.",
                "Wegschlagen und Kriegsdonner. An einer Wand tanken; Raserei bei wenig Leben." } },
        { "sentinel", 7023, "Obsidian Sentinel", "Obsidianwächter", -- ungeprüft (deDE)
            tips = { "Splits off Obsidian Shards as it takes damage. Kill the shards or AoE them.",
                "Spaltet bei Schaden Obsidiansplitter ab. Splitter töten oder mit Flächenschaden erledigen." } },
        { "stonekeeper", 7206, "Ancient Stone Keeper", "Uralter Steinbewahrer", loot = { 9410, 9411 }, -- ungeprüft (deDE)
            tips = { "Sand Storms move through the room – avoid them.", "Sandstürme ziehen durch den Raum – ausweichen." } },
        { "galgann", 7291, "Galgann Firehammer", "Galgann Feuerhammer", loot = { 9412, 9419, 11310, 11311 },
            tips = { "Fire Nova and Flame Lash. Kill his dwarf guards first.",
                "Feuernova und Flammenpeitsche. Erst seine Zwergenwachen." } },
        { "grimlok", 4854, "Grimlok", "Grimlok", loot = { 9414, 9415, 9416 },
            tips = { "Trogg chieftain with Bloodlust and a basilisk. Interrupt Chain Bolt.",
                "Trogg-Häuptling mit Kampfrausch und Basilisk. Kettenblitz unterbrechen." } },
        { "archaedas", 2748, "Archaedas", "Archaedas", loot = { 9413, 9418, 11118 },
            tips = { "Awakens the earthen guardians and wardens in waves. Kill the small ones quickly, keep him on the tank.",
                "Erweckt in Wellen irdene Wächter. Die kleinen schnell töten, ihn beim Tank halten." } },
    },
})

Dungeon({
    key = "ZF", instanceID = 209, minLevel = 44, maxLevel = 54,
    name = { "Zul'Farrak", "Zul'Farrak" },
    zone = { "Tanaris", "Tanaris" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08, one ID still open); boss assignment and tips from memory.
    bosses = {
        { "antusul", 8127, "Antu'sul", "Antu'sul", loot = { 9379, 9639, 9640, 9641 },
            tips = { "Calls basilisk waves and heals at low health. Fight at the top of his hill, AoE the basilisks.",
                "Ruft Basiliskenwellen und heilt sich bei wenig Leben. Oben auf dem Hügel kämpfen, Basilisken mit Flächenschaden." } },
        { "theka", 7272, "Theka the Martyr", "Theka der Märtyrer",
            tips = { "Turns into a scarab swarm that takes only magic damage. Casters carry this phase.",
                "Verwandelt sich in einen Skarabäenschwarm, der nur Magieschaden nimmt. Zauberer tragen diese Phase." } },
        { "zumrah", 7271, "Witch Doctor Zum'rah", "Hexendoktor Zum'rah", loot = { 18082, 18083 },
            tips = { "Raises zombies from the graves and drops a Ward of Zum'rah totem. Destroy the totem first.",
                "Erweckt Zombies aus den Gräbern und setzt ein Totem. Zuerst das Totem zerstören." } },
        { "nekrum", 7796, "Nekrum Gutchewer", "Nekrum Gedärmkauer", loot = { 9471 }, -- ungeprüft (deDE)
            tips = { "Fights together with Sezz'ziz at the end of the pyramid event. Kill Sezz'ziz (healer) first.",
                "Kämpft am Ende des Pyramidenereignisses mit Sezz'ziz. Zuerst Sezz'ziz (Heiler)." } },
        { "sezzziz", 7275, "Shadowpriest Sezz'ziz", "Schattenpriester Sezz'ziz", loot = { 9470, 9473, 9474, 9475 },
            tips = { "Heals Nekrum and uses Psychic Scream. Interrupt the heals.",
                "Heilt Nekrum und wirkt Psychischen Schrei. Heilungen unterbrechen." } },
        { "bly", 7604, "Sergeant Bly", "Unteroffizier Bly", -- ungeprüft (deDE)
            tips = { "Prisoner on top of the pyramid; after the troll waves he and his crew turn hostile.",
                "Gefangener oben auf der Pyramide; nach den Trollwellen werden er und seine Crew feindlich." } },
        { "velratha", 7795, "Hydromancer Velratha", "Hydromantin Velratha",
            tips = { "Frost caster beside the pool; drops the item to summon Gahz'rilla. Interrupt Frostbolt.",
                "Frostzauberin am Teich; lässt den Gegenstand für Gahz'rilla fallen. Frostblitz unterbrechen." } },
        { "gahzrilla", 7273, "Gahz'rilla", "Gahz'rilla", loot = { 9467, 9469, 8707 },
            tips = { "Hydra summoned at the pool. Gahz'ranka Slam knocks everyone up, Freeze Solid stuns one player.",
                "Hydra, am Teich beschworen. Ihr Schlag wirft alle hoch, Einfrieren betäubt einen Spieler." } },
        { "ukorz", 7267, "Chief Ukorz Sandscalp", "Häuptling Ukorz Sandwüter", loot = { 9476, 9477, 9478, 9479 }, -- ungeprüft (deDE)
            tips = { "Fights with Ruuzlu. Cleave and an enrage; tank both apart from the group.",
                "Kämpft mit Ruuzlu. Spalten und Raserei; beide von der Gruppe weg tanken." } },
        { "ruuzlu", 7797, "Ruuzlu", "Ruuzlu", loot = { 9480 },
            tips = { "Ukorz' bodyguard. Kill him first or keep him on a second tank.",
                "Leibwache von Ukorz. Zuerst töten oder auf einem zweiten Tank halten." } },
    },
})

Dungeon({
    key = "MARA", instanceID = 349, minLevel = 46, maxLevel = 55,
    name = { "Maraudon", "Maraudon" },
    zone = { "Desolace", "Desolace" },
    -- Loot and tips: item IDs checked in game via lootCheck (2026-11-08, one ID still open); boss assignment and tips from memory.
    bosses = {
        { "noxxion", 13282, "Noxxion", "Noxxion", loot = { 17744, 17745, 17746 },
            tips = { "Splits into small slimes now and then and poisons. AoE the slimes, cure poison.",
                "Teilt sich ab und zu in kleine Schleime und vergiftet. Schleime mit Flächenschaden, Gift entfernen." } },
        { "razorlash", 12258, "Razorlash", "Razorlash", loot = { 17748, 17749, 17750, 17751 }, -- ungeprüft (deDE)
            tips = { "Wandering plant beast with Cleave and Puncture. Only the tank in front.",
                "Umherwandernde Pflanzenbestie mit Spalten. Nur der Tank vorne." } },
        { "vyletongue", 12236, "Lord Vyletongue", "Lord Schlangenzunge", loot = { 17752, 17754, 17755 }, -- ungeprüft (deDE)
            tips = { "Satyr who blinks and turns invisible. Keep his guards controlled, stay together.",
                "Satyr, der springt und unsichtbar wird. Wachen kontrollieren, zusammenbleiben." } },
        { "celebras", 12225, "Celebras the Cursed", "Celebras der Verfluchte", loot = { 17738, 17739, 17740 },
            tips = { "Wrath, Entangling Roots and a Corrupt Forces summon. Interrupt; after the fight he helps with the scepter quest.",
                "Zorn, Wucherwurzeln und Beschwörungen. Unterbrechen; nach dem Kampf hilft er bei der Zepterquest." } },
        { "landslide", 12203, "Landslide", "Erdrutsch", loot = { 17734, 17736, 17737, 17943 }, -- ungeprüft (deDE)
            tips = { "Knock Away and Trample; summons rock elementals. Tank him with his back to a wall.",
                "Wegschlagen und Zertrampeln; ruft Felselementare. Mit dem Rücken zur Wand tanken." } },
        { "gizlock", 13601, "Tinkerer Gizlock", "Tüftler Gizlock", loot = { 17717, 17718, 17719 },
            tips = { "Ranged goblin with bombs and a shotgun. Close in fast and keep him in melee.",
                "Fernkampf-Goblin mit Bomben und Flinte. Schnell ran und im Nahkampf halten." } },
        { "rotgrip", 13596, "Rotgrip", "Faulgriff", loot = { 17728, 17730, 17732 }, -- ungeprüft (deDE)
            tips = { "Crocolisk in the water with Puncture. Fight him on land if possible.",
                "Krokilisk im Wasser. Möglichst an Land kämpfen." } },
        { "theradras", 12201, "Princess Theradras", "Prinzessin Theradras", loot = { 17707, 17710, 17711, 17713, 17714, 17715, 17766 },
            tips = { "Boulder throws and Dust Field knock players around; repositions often. Healer stays at max range.",
                "Felswürfe und Staubfeld werfen Spieler herum. Heiler auf maximaler Reichweite." } },
    },
})

Dungeon({
    key = "ST", instanceID = 109, minLevel = 50, maxLevel = 56,
    name = { "Sunken Temple", "Der Tempel von Atal'Hakkar" },
    zone = { "Swamp of Sorrows", "Sümpfe des Elends" },
    -- Loot and tips: item IDs partly checked via lootCheck (2026-11-08: 22 of 44 unresolved, see lootCheck); tips from memory.
    bosses = {
        { "atalalarion", 8580, "Atal'alarion", "Atal'alarion", loot = { 10798, 10799, 10800 },
            tips = { "Summoned by touching the statues in the right order. Sweeping Slam knocks back – no ledges behind you.",
                "Wird durch die Statuen in der richtigen Reihenfolge beschworen. Rundumschlag wirft zurück – keine Kante im Rücken." } },
        { "jammalan", 5710, "Jammal'an the Prophet", "Jammal'an der Prophet", loot = { 10806, 10807, 10808 },
            tips = { "Hex of Jammal'an turns a player against the group. Kill Ogom with him; interrupt the heals.",
                "Sein Fluch macht einen Spieler feindlich. Ogom mit ihm erledigen; Heilungen unterbrechen." } },
        { "ogom", 5711, "Ogom the Wretched", "Ogom der Elende", loot = { 10805, 10803, 10804 },
            tips = { "Shadow caster beside Jammal'an. Interrupt Shadow Bolt.",
                "Schattenzauberer neben Jammal'an. Schattenblitz unterbrechen." } },
        { "dreamscythe", 5721, "Dreamscythe", "Traumsense", loot = { 12243, 12463, 12464 }, -- ungeprüft (deDE)
            tips = { "Green dragonkin: Acid Breath and Wing Flap. Face it away from the group.",
                "Grüner Drachkin: Säureatem und Flügelschlag. Von der Gruppe weg drehen." } },
        { "weaver", 5720, "Weaver", "Weber", loot = { 12465, 12466, 10796 }, -- ungeprüft (deDE)
            tips = { "Like Dreamscythe: breath and wing buffet. Face away.", "Wie Traumsense: Atem und Flügelschlag. Weg drehen." } },
        { "morphaz", 5719, "Morphaz", "Morphaz", loot = { 10797, 10795 },
            tips = { "Comes with Hazzas after the dragonkin. Acid Breath – tank them apart from the group.",
                "Kommt mit Hazzas nach den Drachkin. Säureatem – abseits der Gruppe tanken." } },
        { "hazzas", 5722, "Hazzas", "Hazzas",
            tips = { "Fights with Morphaz. Kill one after the other.", "Kämpft mit Morphaz. Einen nach dem anderen." } },
        { "avatar", 8443, "Avatar of Hakkar", "Avatar von Hakkar", loot = { 12462, 10843, 10838, 10842, 10846, 10845, 10844 },
            tips = { "Event: put out the blood flames with the Egg of Hakkar, then the avatar comes. Curse of Tongues and fear – dispel.",
                "Ereignis: Blutflammen mit dem Ei von Hakkar löschen, dann erscheint der Avatar. Zungenfluch und Furcht – entfernen." } },
        { "eranikus", 5709, "Shade of Eranikus", "Eranikus' Schemen", loot = { 10833, 10828, 10835, 10836, 10837, 10829 }, -- ungeprüft (deDE)
            tips = { "Deep Slumber puts players to sleep, Acid Breath in front. Tank him facing away.",
                "Tiefer Schlummer schläfert ein, Säureatem nach vorne. Weg von der Gruppe tanken." } },
    },
})

Dungeon({
    key = "BRD", instanceID = 230, minLevel = 52, maxLevel = 60,
    name = { "Blackrock Depths", "Die Schwarzfelstiefen" },
    zone = { "Blackrock Mountain", "Der Schwarzfels" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "roccor", 9025, "Lord Roccor", "Lord Roccor", loot = { 11632, 11631, 22234 },
            tips = { "Earth elemental with Earth Shock and Ground Tremor (stun). Interrupt Earth Shock.",
                "Erdelementar mit Erdschock und Erdbeben (Betäubung). Erdschock unterbrechen." } },
        { "gerstahn", 9018, "High Interrogator Gerstahn", "Verhörmeisterin Gerstahn", loot = { 11626, 11624, 11625, 22240 }, -- ungeprüft (deDE)
            tips = { "Mind Control and Psychic Scream. Interrupt and dispel; she opens the prison area.",
                "Gedankenkontrolle und Psychischer Schrei. Unterbrechen und entfernen; danach ist der Kerkerbereich offen." } },
        { "grebmar", 9319, "Houndmaster Grebmar", "Hundemeister Grebmar", loot = { 11628, 11629, 11623, 11627 },
            tips = { "Houndmaster with two hounds; Demoralizing Shout. Kill the hounds first.",
                "Hundemeister mit zwei Hunden; Demoralisierungsruf. Erst die Hunde." } },
        { "baelgar", 9016, "Bael'Gar", "Bael'Gar", loot = { 11807, 11802, 11803, 11805 },
            tips = { "Fire giant who spawns burning spirits. Mainly a quest target; kill the spirits.",
                "Feuerriese, der brennende Geister ruft. Vor allem Questziel; Geister töten." } },
        { "incendius", 9017, "Lord Incendius", "Lord Incendius", loot = { 11766, 11767, 11768, 11764 },
            tips = { "Fire Storm and Mighty Blow at the Black Anvil. Fire resistance helps; tank him away from the anvil.",
                "Feuersturm und Mächtiger Schlag am Schwarzen Amboss. Feuerwiderstand hilft; weg vom Amboss tanken." } },
        { "fineous", 9056, "Fineous Darkvire", "Fineous Dunkelader", loot = { 11839, 11840, 11841, 11842 }, -- ungeprüft (deDE)
            tips = { "Heals himself with Holy Light – interrupt it.",
                "Heilt sich mit Heiligem Licht – unterbrechen." } },
        { "loregrain", 9024, "Pyromancer Loregrain", "Pyromant Weisenkorn", loot = { 11747, 11748, 11749, 11750 }, -- ungeprüft (deDE)
            tips = { "Fire caster with Molten Blast and a Searing Totem. Destroy the totem, interrupt.",
                "Feuerzauberer mit Geschmolzener Explosion und Totem. Totem zerstören, unterbrechen." } },
        { "stilgiss", 9041, "Warder Stilgiss", "Wärter Stilgiss", loot = { 11782, 11783, 11784, 22241 },
            tips = { "Frost caster with his hound Verek. Interrupt Frostbolt, kill Verek first.",
                "Frostzauberer mit seinem Hund Verek. Frostblitz unterbrechen, Verek zuerst." } },
        { "angerforge", 9033, "General Angerforge", "General Zornesschmied", loot = { 11810, 11815, 11816, 11817, 11820, 11821 },
            tips = { "Calls waves of Anvilrage reinforcements at low health – burst him down before they arrive.",
                "Ruft bei wenig Leben Verstärkung – schnell töten, bevor sie ankommt." } },
        { "argelmach", 8983, "Golem Lord Argelmach", "Golemlord Argelmach", loot = { 11819, 11822, 11823, 11669 },
            tips = { "Activates the golems in his room and heals himself. Clear the golems before pulling him.",
                "Aktiviert die Golems im Raum und heilt sich. Golems vorher räumen." } },
        { "hurley", 9537, "Hurley Blackbreath", "Hurley Pestatem", loot = { 11735, 18043, 18044 }, -- ungeprüft (deDE)
            tips = { "Appears after the Thunderbrew ale casks are destroyed. Simple fight with his patrons.",
                "Erscheint, wenn die Donnerbräu-Fässer zerstört sind. Einfacher Kampf mit seinen Gästen." } },
        { "ribbly", 9543, "Ribbly Screwspigot", "Ribbly Schraubstutz", loot = { 11742, 2662, 2663 }, -- ungeprüft (deDE)
            tips = { "Merchant in the Grim Guzzler; hostile only with the quest. Comes with adds.",
                "Händler im Grimmigen Säufer; nur mit Quest feindlich. Kommt mit Begleitern." } },
        { "plugger", 9499, "Plugger Spazzring", "Stopfer Spazzring", loot = { 12791, 12793, 13483 }, -- ungeprüft (deDE)
            tips = { "Grim Guzzler barkeeper. Turns hostile when the kegs are stolen – the whole bar joins.",
                "Wirt im Grimmigen Säufer. Wird feindlich, wenn Fässer gestohlen werden – die ganze Bar greift an." } },
        { "phalanx", 9502, "Phalanx", "Phalanx", loot = { 11745, 11744, 11746, 22212 },
            tips = { "Golem guard of the bar: Fireball Volley and Mighty Blow. Fight him outside the bar.",
                "Golemwache der Bar: Feuerballsalve und Mächtiger Schlag. Außerhalb der Bar kämpfen." } },
        { "flamelash", 9156, "Ambassador Flamelash", "Botschafter Flammenschlag", loot = { 11808, 11809, 11812, 11814 },
            tips = { "Summons Burning Spirits that heal him – kill them before they reach him.",
                "Ruft brennende Geister, die ihn heilen – töten, bevor sie ihn erreichen." } },
        { "magmus", 9938, "Magmus", "Magmus", loot = { 11935, 22395, 22208, 22400 },
            tips = { "Guards the throne room; the fire jets in the hall hit everyone. Fight him in the middle.",
                "Bewacht den Thronsaal; die Feuerdüsen treffen alle. In der Mitte kämpfen." } },
        { "moira", 8929, "Princess Moira Bronzebeard", "Prinzessin Moira Bronzebart", loot = { 12554, 12556, 12557 },
            tips = { "Fights next to Thaurissan and heals him. Do not kill her for the 'Royal Rescue' quest (Alliance).",
                "Kämpft neben Thaurissan und heilt ihn. Für die Rettungsquest (Allianz) nicht töten." } },
        { "thaurissan", 9019, "Emperor Dagran Thaurissan", "Imperator Dagran Thaurissan", loot = { 11684, 11930, 11931, 11932, 11933, 11934 },
            tips = { "Avatar of Hate and Hand of Thaurissan stun. Interrupt or CC Moira, burst the emperor.",
                "Hand von Thaurissan betäubt. Moira unterbrechen oder kontrollieren, den Imperator schnell töten." } },
    },
})

Dungeon({
    key = "LBRS", instanceID = 229, instance = BRS, minLevel = 55, maxLevel = 60,
    name = { "Lower Blackrock Spire", "Untere Schwarzfelsspitze" },
    wing = { "Lower Spire", "Untere Spitze" },
    zone = { "Blackrock Mountain", "Der Schwarzfels" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "omokk", 9196, "Highlord Omokk", "Hochlord Omokk", loot = { 13166, 13167, 13168, 13169, 13170 },
            tips = { "Ogre with Knock Away and Cleave. Only the tank in front, back to the wall.",
                "Oger mit Wegschlagen und Spalten. Nur der Tank vorne, Rücken zur Wand." } },
        { "voshgajin", 9236, "Shadow Hunter Vosh'gajin", "Schattenjägerin Vosh'gajin", loot = { 13257, 12651, 12626, 12653 },
            tips = { "Hex and Curse of Blood. Dispel, kill her adds first.",
                "Verhexen und Blutfluch. Entfernen, zuerst ihre Begleiter." } },
        { "voone", 9237, "War Master Voone", "Kriegsmeister Voone", loot = { 13175, 13177, 13179, 22231 }, -- ungeprüft (deDE)
            tips = { "Throws axes and Mortal Strike. Simple fight.",
                "Wirft Äxte, Tödlicher Stoß. Einfacher Kampf." } },
        { "smolderweb", 10596, "Mother Smolderweb", "Mutter Glimmernetz", loot = { 13213, 13183, 13244 }, -- ungeprüft (deDE)
            tips = { "Spider queen: Crystalize (stun) and poison. Cure poison.",
                "Spinnenkönigin: Kristallisieren (Betäubung) und Gift. Gift entfernen." } },
        { "urok", 10584, "Urok Doomhowl", "Urok Schreckensbote", loot = { 13258, 13259, 13178, 22232 }, -- ungeprüft (deDE)
            tips = { "Summoned at the pike with the quest item; ogre waves first.",
                "Wird mit dem Questgegenstand am Speer beschworen; vorher Ogerwellen." } },
        { "zigris", 9736, "Quartermaster Zigris", "Rüstmeister Zigris", loot = { 13253, 13252 },
            tips = { "Goblin with Healing Potions and Stun Bomb. Interrupt, keep him in melee.",
                "Goblin mit Heiltränken und Betäubungsbombe. Unterbrechen, im Nahkampf halten." } },
        { "halycon", 10220, "Halycon", "Halycon", loot = { 13210, 13211, 13212, 22313 },
            tips = { "Worg with Rend; after her death Gizrul comes. Stay ready.",
                "Worg mit Verwunden; nach ihrem Tod kommt Gizrul. Bereit bleiben." } },
        { "gizrul", 10268, "Gizrul the Slavener", "Gizrul der Sklavenhalter", loot = { 13205, 13206, 13208 }, -- ungeprüft (deDE)
            tips = { "Comes after Halycon, enrages (Frenzy). Save cooldowns.",
                "Kommt nach Halycon, wird rasend. Abklingzeiten aufheben." } },
        { "wyrmthalak", 9568, "Overlord Wyrmthalak", "Oberanführer Wyrmthalak", loot = { 13143, 13148, 13161, 13162, 13163, 22321 },
            tips = { "Calls two bodyguards at half health. Cleave and Demoralizing Shout.",
                "Ruft bei halbem Leben zwei Leibwachen. Spalten und Demoralisierungsruf." } },
    },
})

Dungeon({
    key = "UBRS", instanceID = 229, instance = BRS, minLevel = 55, maxLevel = 60,
    name = { "Upper Blackrock Spire", "Obere Schwarzfelsspitze" },
    wing = { "Upper Spire", "Obere Spitze" },
    zone = { "Blackrock Mountain", "Der Schwarzfels" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "emberseer", 9816, "Pyroguard Emberseer", "Feuerwache Glutseher", loot = { 12905, 12926, 12927, 12929 },
            tips = { "Kill the incarcerators in the room; then he breaks free. Fire Nova – spread out.",
                "Erst die Kerkermeister im Raum töten, dann bricht er frei. Feuernova – verteilen." } },
        { "solakar", 10264, "Solakar Flamewreath", "Solakar Feuerkrone", loot = { 12609, 12589, 12603, 12606 },
            tips = { "Rookery event: destroy eggs, fight whelp waves, then Solakar.",
                "Brutstätten-Ereignis: Eier zerstören, Welpenwellen, dann Solakar." } },
        { "goraluk", 10899, "Goraluk Anvilcrack", "Goraluk Hammerbruch", loot = { 18047, 18048 }, -- ungeprüft (deDE)
            tips = { "Blacksmith with Cleave; quest target for the Blacksmith item.",
                "Schmied mit Spalten; Questziel für die Schmiedequest." } },
        { "rend", 10429, "Warchief Rend Blackhand", "Kriegshäuptling Rend Schwarzfaust", loot = { 12583, 12587, 12588, 12590, 12935, 12936, 12939, 12940 },
            tips = { "Gauntlet: waves of orcs and dragonkin, then Rend arrives on Gyth. Whirlwind – melee out.",
                "Arena: Wellen von Orcs und Drachkin, dann kommt Rend auf Gyth. Wirbelwind – Nahkämpfer raus." } },
        { "gyth", 10339, "Gyth", "Gyth", loot = { 12871, 12952, 12953, 12960, 13522 },
            tips = { "Rend's drake: breath attacks of every colour. Face it away from the group.",
                "Rends Drache: Atemangriffe aller Farben. Weg von der Gruppe drehen." } },
        { "beast", 10430, "The Beast", "Die Bestie", loot = { 12709, 12963, 12964, 12965, 12966, 12967, 12968, 12969 },
            tips = { "Fire breath, Knock Away and fear. Tank him with his back to a wall.",
                "Feueratem, Wegschlagen und Furcht. Mit dem Rücken zur Wand tanken." } },
        { "drakkisath", 10363, "General Drakkisath", "General Drakkisath", loot = { 12592, 13141, 13142, 13098, 16690, 16730 },
            tips = { "Two Chromatic Elite Guards: off-tank or kill them first. Flamestrike and Conflagration.",
                "Zwei chromatische Elitewachen: abtanken oder zuerst töten. Flammenstoß und Großbrand." } },
    },
})

Dungeon({
    key = "DM_E", instanceID = 429, instance = DM, minLevel = 55, maxLevel = 60,
    name = { "Dire Maul: East", "Düsterbruch: Ost" },
    wing = { "East", "Ost" },
    zone = { "Feralas", "Feralas" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "pusillin", 14354, "Pusillin", "Pusillin", loot = { 18267, 18249 },
            tips = { "Runs through the wing – chase him; he fights at the end with imps.",
                "Rennt durch den Flügel – hinterher; am Ende kämpft er mit Wichteln." } },
        { "zevrim", 11490, "Zevrim Thornhoof", "Zevrim Dornhuf", loot = { 18306, 18308, 18323, 18325 },
            tips = { "Sacrifice hits a random player hard. Healer stays alert.",
                "Opferung trifft einen zufälligen Spieler hart. Heiler aufmerksam." } },
        { "hydrospawn", 13280, "Hydrospawn", "Hydrobrut", loot = { 18317, 18322, 18324, 19268 }, -- ungeprüft (deDE)
            tips = { "Water elemental: Massive Geyser knocks up. Spread out.",
                "Wasserelementar: Gewaltiger Geysir wirft hoch. Verteilen." } },
        { "lethtendris", 14327, "Lethtendris", "Lethtendris", loot = { 18301, 18302, 18311 },
            tips = { "Shadow caster with her pet Pimgib. Interrupt Shadow Bolt Volley.",
                "Schattenzauberin mit Wichtel Pimgib. Schattenblitzsalve unterbrechen." } },
        { "alzzin", 11492, "Alzzin the Wildshaper", "Alzzin der Wildformer", loot = { 18309, 18310, 18312, 18313, 18314, 18315, 18328 },
            tips = { "Shapeshifts and summons vines. Kill the vines, stay out of Wither.",
                "Wechselt die Gestalt und ruft Ranken. Ranken töten, aus Verdorren raus." } },
    },
})

Dungeon({
    key = "DM_W", instanceID = 429, instance = DM, minLevel = 57, maxLevel = 60,
    name = { "Dire Maul: West", "Düsterbruch: West" },
    wing = { "West", "West" },
    zone = { "Feralas", "Feralas" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "tendris", 11489, "Tendris Warpwood", "Tendris Wucherborke", loot = { 18390, 18393, 18394 },
            tips = { "Treant with Trample and Entangle. Kill his protectors first.",
                "Baumwesen mit Zertrampeln und Fesseln. Zuerst seine Beschützer." } },
        { "illyanna", 11488, "Illyanna Ravenoak", "Illyanna Rabeneiche", loot = { 18383, 18386, 18349, 18347 },
            tips = { "Hunter with Volley and her bear. Kill the bear, interrupt Volley.",
                "Jägerin mit Salve und Bär. Bär töten, Salve unterbrechen." } },
        { "kalendris", 11487, "Magister Kalendris", "Magister Kalendris", loot = { 18350, 18374, 18397 },
            tips = { "Shadow priest with Mind Flay. Dispel and interrupt.",
                "Schattenpriester mit Gedankenschinden. Entfernen und unterbrechen." } },
        { "immolthar", 11496, "Immol'thar", "Immol'thar", loot = { 18381, 18384, 18389, 18391, 18392 },
            tips = { "Destroy the five pylons first. Infected Bite and Frenzy; summons Eyes of Immol'thar.",
                "Zuerst die fünf Pylonen zerstören. Infizierter Biss und Raserei; ruft Augen." } },
        { "tortheldrin", 11486, "Prince Tortheldrin", "Prinz Tortheldrin", loot = { 18373, 18375, 18376, 18377, 18378, 18379, 18380, 18382 },
            tips = { "Arcane Blast and Whirlwind; teleports threat away. Keep a second tank ready.",
                "Arkane Explosion und Wirbelwind; setzt Bedrohung zurück. Zweiten Tank bereithalten." } },
    },
})

Dungeon({
    key = "DM_N", instanceID = 429, instance = DM, minLevel = 57, maxLevel = 60,
    name = { "Dire Maul: North", "Düsterbruch: Nord" },
    wing = { "North", "Nord" },
    zone = { "Feralas", "Feralas" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "moldar", 14326, "Guard Mol'dar", "Wache Mol'dar", loot = { 18450, 18460 },
            tips = { "Gordok guard; enrages. Part of the tribute run – don't kill guards you want to keep alive.",
                "Gordok-Wache; wird rasend. Für den Tributlauf Wachen gezielt am Leben lassen." } },
        { "kreeg", 14322, "Stomper Kreeg", "Stampfer Kreeg", loot = { 18425 },
            tips = { "Drunk ogre with Whirlwind; alive he sells booze after the run (tribute).",
                "Betrunkener Oger mit Wirbelwind; lebendig verkauft er nach dem Lauf Getränke (Tribut)." } },
        { "fengus", 14321, "Guard Fengus", "Wache Fengus", loot = { 18451, 18458 },
            tips = { "Gordok guard with Strike. Tribute run: leave alive if possible.",
                "Gordok-Wache. Tributlauf: wenn möglich am Leben lassen." } },
        { "slipkik", 14323, "Guard Slip'kik", "Wache Slip'kik", loot = { 18459, 18462 },
            tips = { "Freezing trap ogre – stay out of traps around him.",
                "Oger mit Frostfallen – Fallen um ihn meiden." } },
        { "kromcrush", 14325, "Captain Kromcrush", "Hauptmann Krombruch", loot = { 18505, 18507 },
            tips = { "Calls reinforcements with Retaliation. Fight him alone.",
                "Ruft Verstärkung, Vergeltung. Allein bekämpfen." } },
        { "chorush", 14324, "Cho'Rush the Observer", "Cho'Rush der Beobachter", loot = { 18483, 18484, 18485, 18490 },
            tips = { "Ogre mage with spells of every school; fights next to King Gordok. Interrupt.",
                "Ogermagier mit Zaubern aller Schulen; kämpft neben König Gordok. Unterbrechen." } },
        { "gordok", 11501, "King Gordok", "König Gordok", loot = { 18520, 18521, 18522, 18523, 18524, 18525, 18526, 18527 },
            tips = { "War Stomp and Mortal Strike; with Cho'Rush. Kill Gordok first for the tribute.",
                "Kriegsdonner und Tödlicher Stoß; mit Cho'Rush. Für den Tribut Gordok zuerst." } },
    },
})

Dungeon({
    key = "STRAT", instanceID = 329, minLevel = 58, maxLevel = 60,
    name = { "Stratholme", "Stratholme" },
    zone = { "Eastern Plaguelands", "Östliche Pestländer" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "timmy", 10808, "Timmy the Cruel", "Timmy der Grausame", loot = { 13400, 13401, 13402, 13403 },
            tips = { "Appears after clearing the market square. Hits hard, Ravenous Claw.",
                "Erscheint, wenn der Marktplatz geräumt ist. Schlägt hart." } },
        { "malor", 11032, "Malor the Zealous", "Malor der Eiferer", loot = { 12845 },
            tips = { "Paladin in the hall; quest target. Divine Shield – wait it out.",
                "Paladin in der Halle; Questziel. Gottesschild aussitzen." } },
        { "willey", 10997, "Cannon Master Willey", "Kanonenmeister Willey", loot = { 13380, 13381, 13382 },
            tips = { "Shoots with his riflemen. Kill the riflemen or burst him.",
                "Schießt mit seinen Schützen. Schützen töten oder ihn schnell." } },
        { "galford", 10811, "Archivist Galford", "Archivar Galford", loot = { 13385, 13386, 13387 },
            tips = { "Archivist; burn the archives after the fight (quest). Fire Nova.",
                "Archivar; danach das Archiv verbrennen (Quest). Feuernova." } },
        { "balnazzar", 10813, "Balnazzar", "Balnazzar", loot = { 13348, 13353, 13359, 13360, 13369 },
            tips = { "Dreadlord: Mind Control and Psychic Scream. CC the controlled player, dispel.",
                "Schreckenslord: Gedankenkontrolle und Psychischer Schrei. Kontrollierten Spieler bändigen, entfernen." } },
        { "unforgiven", 10516, "The Unforgiven", "Der Unverziehene", loot = { 13404, 13405, 13408, 13409 }, -- ungeprüft (deDE)
            tips = { "Rare ghost with Frost Nova and Mind Blast. Summons phantoms.",
                "Seltener Geist mit Frostnova und Gedankenschlag. Ruft Phantome." } },
        { "forresten", 10558, "Hearthsinger Forresten", "Herdsinger Forresten", loot = { 13378, 13379, 13383, 13384 }, -- ungeprüft (deDE)
            tips = { "Rare ghost singer: Demoralizing Shout and fear.",
                "Seltener Geistersänger: Demoralisierungsruf und Furcht." } },
        { "barthilas", 10435, "Magistrate Barthilas", "Magistrat Barthilas", loot = { 13376, 18727, 18722 },
            tips = { "Runs to the Ziggurat gate when you enter – kill him for the Gate.",
                "Läuft beim Betreten zum Ziggurat-Tor – für das Tor töten." } },
        { "maleki", 10438, "Maleki the Pallid", "Maleki der Leichenblasse", loot = { 13524, 13525, 13526, 13527, 18734 },
            tips = { "Ziggurat lich: Frostbolt, Drain Life, Ice Tomb. Interrupt.",
                "Ziggurat-Lich: Frostblitz, Lebensentzug, Eisgrab. Unterbrechen." } },
        { "nerubenkan", 10437, "Nerub'enkan", "Nerub'enkan", loot = { 13529, 13530, 13531, 13532, 13533, 18740 },
            tips = { "Nerubian with Encasing Webs and Crypt Scarabs. AoE the scarabs.",
                "Nerubier mit Netzen und Gruftskarabäen. Skarabäen mit Flächenschaden." } },
        { "anastari", 10436, "Baroness Anastari", "Baroness Anastari", loot = { 13534, 13535, 13537, 13538, 13539, 18728 },
            tips = { "Banshee: Possess and Silence. CC the possessed player.",
                "Todesfee: Besessenheit und Stille. Besessenen Spieler kontrollieren." } },
        { "ramstein", 10439, "Ramstein the Gorger", "Ramstein der Verschlinger", loot = { 13372, 13373, 13374, 13375, 13515, 18723 },
            tips = { "Huge abomination: Knockout and Trample. Waves of guards follow.",
                "Riesige Monstrosität: Niederschlag und Zertrampeln. Danach Wachenwellen." } },
        { "rivendare", 10440, "Baron Rivendare", "Baron Totenschwur", loot = { 13335, 13340, 13344, 13345, 13346, 13349, 13361, 13368 },
            tips = { "Death Pact and Unholy Aura; raises skeletons. Kill the skeletons, use the altar if needed.",
                "Todespakt und Unheilige Aura; erweckt Skelette. Skelette töten." } },
    },
})

Dungeon({
    key = "SCHOLO", instanceID = 289, minLevel = 58, maxLevel = 60,
    name = { "Scholomance", "Scholomance" },
    zone = { "Western Plaguelands", "Westliche Pestländer" },
    -- Loot and tips: ungeprüft (item IDs from memory, checked via lootCheck).
    bosses = {
        { "kirtonos", 10506, "Kirtonos the Herald", "Kirtonos der Herold", loot = { 13955, 13956, 13957, 13960, 13967, 13969, 13983 },
            tips = { "Summoned with the Blood of Innocents at the balcony. Shifts between forms, Disarm.",
                "Mit dem Blut der Unschuldigen am Balkon beschworen. Wechselt Gestalt, Entwaffnen." } },
        { "jandice", 10503, "Jandice Barov", "Jandice Barov", loot = { 13523, 14541, 14543, 14545, 14548, 18689 },
            tips = { "Creates illusions of herself – AoE them; the real one has no shimmer.",
                "Erzeugt Abbilder – mit Flächenschaden; die echte schimmert nicht." } },
        { "rattlegore", 11622, "Rattlegore", "Blutrippe", loot = { 14528, 14531, 14537, 14538, 14539, 18686 }, -- ungeprüft (deDE)
            tips = { "Bone golem with Strike and Knock Away. Fight him away from ledges.",
                "Knochengolem mit Schlag und Wegschlagen. Weg von Kanten." } },
        { "marduk", 10433, "Marduk Blackpool", "Marduk Schwarzteich", loot = { 14576, 18692 },
            tips = { "Death knight with Shadow Bolt Volley and Defiling Aura.",
                "Todesritter mit Schattenblitzsalve und entweihender Aura." } },
        { "vectus", 10432, "Vectus", "Vectus", loot = { 14577, 18691 },
            tips = { "Fire caster with whelps (Marduk and Vectus on the balcony). Flamestrike – move out.",
                "Feuerzauberer mit Welpen. Flammenstoß – raus." } },
        { "ras", 10508, "Ras Frostwhisper", "Ras Frostraunen", loot = { 13314, 13952, 14487, 14502, 14503, 14340, 14525 },
            tips = { "Frost lich: Frost Nova, Frostbolt, Chill Nova. Fire resistance not needed; interrupt.",
                "Frost-Lich: Frostnova, Frostblitz, Kältenova. Unterbrechen." } },
        { "malicia", 10505, "Instructor Malicia", "Dozentin Malicia", loot = { 18681, 18682, 18683, 18684 },
            tips = { "Summoned at the brazier event; shadow caster. Interrupt.",
                "Wird am Kohlenbecken beschworen; Schattenzauberin. Unterbrechen." } },
        { "theolen", 11261, "Doctor Theolen Krastinov", "Doktor Theolen Krastinov", loot = { 14617 },
            tips = { "Room boss with Backhand and Rend. Simple fight.",
                "Raum-Boss mit Rückhand und Verwunden. Einfacher Kampf." } },
        { "polkelt", 10901, "Lorekeeper Polkelt", "Hüter des Wissens Polkelt",
            tips = { "Corrosive Acid and disease. Cure disease.",
                "Ätzende Säure und Krankheit. Krankheit entfernen." } },
        { "ravenian", 10507, "The Ravenian", "Der Ravenier",
            tips = { "Huge abomination with Cleave and Trample. Tank him facing away.",
                "Riesige Monstrosität mit Spalten und Zertrampeln. Weg drehen." } },
        { "alexei", 10504, "Lord Alexei Barov", "Lord Alexei Barov",
            tips = { "Unholy Aura and Corruption with his illusions. Dispel.",
                "Unheilige Aura und Verderbnis. Entfernen." } },
        { "illucia", 10502, "Lady Illucia Barov", "Lady Illucia Barov",
            tips = { "Curse of Agony and fear. Remove the curse.",
                "Fluch der Pein und Furcht. Fluch entfernen." } },
        { "gandling", 1853, "Darkmaster Gandling", "Dunkelmeister Gandling", loot = { 13937, 13938, 13944, 13950, 13951, 13953, 13964, 16693, 16731 },
            tips = { "Shadow Portal teleports a player into a side room with adds – get out fast. Arcane Missiles.",
                "Schattenportal teleportiert einen Spieler in einen Nebenraum mit Gegnern – schnell raus. Arkane Geschosse." } },
    },
})

-- New Forever dungeons ---------------------------------------------------------------------------
-- ungeprüft: facts (level, zone, boss names) collected 2026-11-09 from public guides (Method,
-- Warcraft Tavern, RankedBoost, Icy Veins), only where at least two sources or our own client dump
-- agree; tips in our own words. Instance IDs and NPC IDs are unknown (except Ruins of Lordaeron 2999
-- and Excavation Site: Wetlands 2998 from the discovered dump): the first visit records them, then
-- fill them in here. German names only where
-- the client dump gave them, otherwise the English name. Bosses empty = no reliable roster yet; the
-- journal lists them from ENCOUNTER_END after the first run.

Dungeon({
    key = "HOT", minLevel = 13, maxLevel = 18, faction = "Alliance",
    name = { "The Hall of Thanes", "The Hall of Thanes" },
    zone = { "Dun Morogh (Old Ironforge)", "Dun Morogh (Alt-Eisenschmiede)" },
    bosses = {
        { "faldrim", false, "Faldrim Anvilmar", "Faldrim Anvilmar",
            tips = { "Undead dwarf with Mind Blast and a curse. Pull him without the undead around him.",
                "Untoter Zwerg mit Gedankenschlag und Fluch. Ohne die Untoten in der Nähe ziehen." } },
        { "magmatus", false, "Magmatus", "Magmatus",
            tips = { "Fire elemental: kill the patrolling summoner first. Fire Nova hits everyone close – keep him away from the group.",
                "Feuerelementar: zuerst den patrouillierenden Beschwörer töten. Feuernova trifft alle in der Nähe – vom Rest der Gruppe fernhalten." } },
        { "plunder", false, "Plunder", "Plunder",
            tips = { "Only knocks back. Tank him in a corner so nobody flies into the next pack.",
                "Schleudert nur weg. In einer Ecke tanken, damit niemand in die nächste Gruppe fliegt." } },
        { "durgen", false, "Durgen Dirgehammer", "Durgen Dirgehammer",
            tips = { "Clear the looters first – he fears for several seconds. Burn him, then the two small stone golems.",
                "Erst die Plünderer räumen – er fürchtet für mehrere Sekunden. Schnell töten, danach die zwei kleinen Steingolems." } },
    },
})

Dungeon({
    key = "ROL", instanceID = 2999, minLevel = 15, maxLevel = 22,
    name = { "Ruins of Lordaeron", "Ruinen von Lordaeron" },
    zone = { "Tirisfal Glades", "Tirisfal" },
    -- Boss names: German from the client dump (encounters 3353/3355/3411/3412/3354), English from guides.
    bosses = {
        { "witherfang", false, "Witherfang", "Welkzahn",
            tips = { "Poisons the tank. Kill him before his two adds.",
                "Vergiftet den Tank. Vor seinen zwei Begleitern töten." } },
        { "butcher", false, "The Butcher", "Der Schlächter",
            tips = { "His knockout hits for about half the tank's health and stuns – keep the tank topped up, stun him.",
                "Sein Niederschlag trifft für etwa die halbe Tank-Gesundheit und betäubt – Tank voll halten, ihn betäuben." } },
        { "viktor", false, "Viktor the Vile", "Viktor der Üble",
            tips = { "Optional: the chimney of a house near Lordamere Overlook starts five waves, he comes with the sixth. Poisons the tank.",
                "Optional: Der Kamin eines Hauses beim Lordamere-Ausblick startet fünf Wellen, er kommt mit der sechsten. Vergiftet den Tank." } },
        { "abandoned", false, "The Abandoned", "The Abandoned",
            tips = { "Summoned at the statue on the market square after three waves. Frost Nova and Life Drain on the tank – stun the cast.",
                "Wird an der Statue auf dem Marktplatz nach drei Wellen beschworen. Frostnova und Lebensentzug auf den Tank – Zauber betäuben." } },
        { "bjork", false, "Bjork", "Bjork",
            tips = { "Patrols the centre and shields himself against magic for a few seconds. Do not pull the ghouls with him.",
                "Patrouilliert in der Mitte und schützt sich kurz gegen Magie. Die Ghule nicht mitziehen." } },
        { "rathmael", false, "Rath'mael", "Rath'mael",
            tips = { "Final boss: step out of Flamestrike, stuns interrupt his casts.",
                "Endboss: aus dem Flammenstoß gehen, Betäubungen unterbrechen seine Zauber." } },
    },
})

Dungeon({
    key = "EXC", instanceID = 2998, minLevel = 26, maxLevel = 31,
    name = { "Excavation Site: Wetlands", "Ausgrabungsstätte: Sumpfland" },
    zone = { "Wetlands", "Sumpfland" },
    -- Instance ID 2998 and German boss names from the client dump (encounters 3480/3481/3482, 2026-11-22).
    bosses = {
        { "saltspine", false, "Saltspine", "Salzrücken",
            tips = { "Dust Storm lowers the tank's threat a lot – let the tank build threat before damage.",
                "Staubsturm senkt die Bedrohung des Tanks stark – erst Bedrohung aufbauen lassen." } },
        { "shadetooth", false, "Shadetooth", "Schemenzahn",
            tips = { "Fear can run you into hidden packs in the grass: clear the grass first, Fear Ward or Tremor Totem help. Enrages at 20 %.",
                "Furcht kann in versteckte Gruppen im Gras laufen lassen: Gras vorher räumen, Furchtschutz oder Totem des Erdstoßes helfen. Wütet bei 20 %." } },
        { "horror", false, "Highland Horror", "Highland Horror",
            tips = { "Alliance quest boss without loot. Roots and heals itself; mind the slimes around it.",
                "Quest-Boss der Allianz ohne Beute. Wurzelt und heilt sich; auf die Schleime drumherum achten." } },
        { "guardian", false, "Relic Guardian", "Reliktwächter",
            tips = { "Activate him at the titan console. Frontal cleave and knockback with threat loss – face him away, slows help.",
                "Wird an der Titanenkonsole aktiviert. Frontaler Hieb und Rückstoß mit Bedrohungsverlust – wegdrehen, Verlangsamung hilft." } },
    },
})

Dungeon({
    key = "DAL", minLevel = 28, maxLevel = 33,
    name = { "City of Dalaran", "City of Dalaran" },
    zone = { "Alterac Mountains", "Alteracgebirge" },
    bosses = {
        { "atrexis", false, "Atrexis the Grave Knight", "Atrexis the Grave Knight",
            tips = { "Disarms the tank and keeps raising adds: kill the first adds, then focus him.",
                "Entwaffnet den Tank und erweckt ständig Diener: erste Diener töten, dann ihn." } },
        { "lyn", false, "Lyn the Ignored", "Lyn the Ignored",
            tips = { "Hidden boss, needs the Tome of Dalaran. Curses the tank with thorns – remove the curse.",
                "Versteckter Boss, braucht den Foliant von Dalaran. Verflucht den Tank mit Dornen – Fluch entfernen." } },
        { "anomaly", false, "Arcane Anomaly", "Arcane Anomaly",
            tips = { "Heavy arcane bolts on the tank and a rotating beam – keep moving out of the beam.",
                "Schwere Arkanblitze auf den Tank und ein rotierender Strahl – aus dem Strahl bleiben." } },
        { "enigma", false, "Arcanic Enigma", "Arcanic Enigma",
            tips = { "Interrupt the Mana Phantoms' Mana Burn and dispel Manamorph.",
                "Manabrand der Manaphantome unterbrechen, Manamorph entfernen." } },
        { "sentinel", false, "Unstable Sentinel", "Unstable Sentinel",
            tips = { "Frontal cleave – face it away. Stun before its area cast.",
                "Frontaler Hieb – wegdrehen. Vor seinem Flächenzauber betäuben." } },
        { "felancient", false, "Fel Ancient", "Fel Ancient",
            tips = { "Talk to Grindle Firespark to open the way. Roots plus ground pools – leave the pools, Freedom helps.",
                "Mit Grindle Feuerfunke reden, um den Weg zu öffnen. Wurzeln plus Bodenpfützen – raus aus den Pfützen, Freiheit hilft." } },
        { "devourer", false, "Mana Devourer", "Mana Devourer",
            tips = { "Drains the group's mana – clear the room first, then kill it fast.",
                "Entzieht der Gruppe Mana – Raum vorher räumen, dann schnell töten." } },
        { "shade", false, "Shade of the Archmage", "Shade of the Archmage",
            tips = { "Archmage Modera opens the portal. Pull it away from its mana sphere; expect a polymorph.",
                "Erzmagierin Modera öffnet das Portal. Von seiner Manasphäre wegziehen; mit Verwandlung rechnen." } },
    },
})

Dungeon({
    key = "DROWNED", minLevel = 35, maxLevel = 40,
    name = { "The Drowned City", "The Drowned City" },
    zone = { "Stranglethorn Vale", "Schlingendorntal" },
    -- Sources disagree; only the bosses named by two of them.
    bosses = {
        { "zulalai", false, "Zul'Alai", "Zul'Alai" },
        { "zinaka", false, "Zin'aka", "Zin'aka" },
    },
})

Dungeon({
    key = "KROLDOK", minLevel = 40, maxLevel = 45,
    name = { "Krol'dok Stronghold", "Krol'dok Stronghold" },
    zone = { "Riverglades", "Flusslande" },
    bosses = {},
})

Dungeon({
    key = "ALCAZ", minLevel = 48, maxLevel = 53,
    name = { "Alcaz Prison", "Alcaz Prison" },
    zone = { "Dustwallow Marsh", "Düstermarschen" },
    bosses = {},
})

Dungeon({
    key = "BLACKMAW", minLevel = 55, maxLevel = 60,
    name = { "Blackmaw Hold", "Blackmaw Hold" },
    zone = { "Azshara", "Azshara" },
    bosses = {},
})

Dungeon({
    key = "SHAPER", minLevel = 58, maxLevel = 60,
    name = { "Shaper's Terrace", "Shaper's Terrace" },
    zone = { "Un'Goro Crater", "Krater von Un'Goro" },
    -- Power crystals from Un'Goro are used at consoles inside.
    bosses = {
        { "bolt", false, "Bolt", "Bolt" },
        { "cinder", false, "Cinder", "Cinder" },
        { "snowtalon", false, "Snowtalon", "Snowtalon" },
        { "nanaya", false, "Nanaya", "Nanaya" },
    },
})

-- Retail journal art: Interface\EncounterJournal\UI-EJ-DUNGEONBUTTON-<art> (grid tile) and
-- UI-EJ-LOREBG-<art> (instance page). ungeprüft: file names from memory of the Retail client;
-- the UI checks SetTexture's result and falls back to the default picture. Wings share their art.
local ART = {
    RFC = "RagefireChasm", WC = "WailingCaverns", DM = "Deadmines", SFK = "ShadowfangKeep",
    BFD = "BlackfathomDeeps", STOCKS = "TheStockade", GNOMER = "Gnomeregan", RFK = "RazorfenKraul",
    SM_GY = "ScarletMonastery", SM_LIB = "ScarletMonastery", SM_ARM = "ScarletMonastery",
    SM_CATH = "ScarletMonastery", RFD = "RazorfenDowns", ULDA = "Uldaman", ZF = "ZulFarrak",
    MARA = "Maraudon", ST = "SunkenTemple", BRD = "BlackrockDepths", LBRS = "BlackrockSpire",
    UBRS = "BlackrockSpire", DM_E = "DireMaul", DM_W = "DireMaul", DM_N = "DireMaul",
    STRAT = "Stratholme", SCHOLO = "Scholomance",
    -- New Forever dungeons have no journal art of their own: the Retail picture closest in theme
    -- (file names checked against the community listfile, 2026-11-09).
    HOT = "HallsofStone",                 -- dwarven halls, stone golems
    ROL = "TheCullingofStratholme",       -- ruined Lordaeron city, undead
    EXC = "UldamanLegacyofTyr",           -- titan dig site, relic guardian
    DAL = "VioletHold",                   -- Dalaran
    DROWNED = "ThroneoftheTides",         -- sunken ruins, naga
    KROLDOK = "BloodmaulSlagMines",       -- ogre stronghold
    ALCAZ = "VaultoftheWardens",          -- prison
    BLACKMAW = "DarkheartThicket",        -- furbolgs, corrupted forest
    SHAPER = "HallsofOrigination",        -- titan terrace
}

for _, dungeon in ipairs(dungeons) do
    dungeon.art = dungeon.art or ART[dungeon.key]
end

-- Index + accessors ------------------------------------------------------------------------------

local Data = {
    dungeons = dungeons,
    byKey = {},
}

local isGerman = GetLocale() == "deDE"
local byInstanceID = {}
local byInstanceName = {}

-- { English, German } -> text in the client language.
function Data:Localize(texts)
    if not texts then
        return nil
    end
    return isGerman and texts[2] or texts[1]
end

local function AddToIndex(index, key, dungeon)
    if key == nil then
        return
    end
    index[key] = index[key] or {}
    table.insert(index[key], dungeon)
end

local function NormalizeBosses(dungeon)
    for index, raw in ipairs(dungeon.bosses) do
        dungeon.bosses[index] = {
            key = raw[1],
            npcID = raw[2] or nil,
            name = { raw[3], raw[4] },
            index = index,
            -- Optional hand data per boss entry: loot table (item IDs) and tips { English, German }.
            loot = raw.loot,
            tips = raw.tips,
        }
    end
end

for _, dungeon in ipairs(dungeons) do
    NormalizeBosses(dungeon)
    Data.byKey[dungeon.key] = dungeon
    AddToIndex(byInstanceID, dungeon.instanceID, dungeon)
    for _, text in ipairs(dungeon.instance or dungeon.name) do
        AddToIndex(byInstanceName, text:lower(), dungeon)
    end
end

function Data:GetDungeon(key)
    return self.byKey[key]
end

-- Dungeon whose hand loot tables (boss.loot) list this item, or nil. Index built on first use.
local lootIndex
function Data:GetItemDungeon(itemID)
    if not lootIndex then
        lootIndex = {}
        for _, dungeon in ipairs(dungeons) do
            for _, boss in ipairs(dungeon.bosses) do
                for _, id in ipairs(boss.loot or {}) do
                    lootIndex[id] = lootIndex[id] or dungeon
                end
            end
        end
    end
    return itemID and lootIndex[itemID] or nil
end

-- All dungeons of one instance (several for wings). Falls back to the instance name if the ID
-- is unknown (IDs are ungeprüft for Forever).
function Data:GetDungeonsForInstance(instanceID, instanceName)
    local list = instanceID and byInstanceID[instanceID]
    if not list and type(instanceName) == "string" then
        list = byInstanceName[instanceName:lower()]
    end
    return list
end

-- Finds a boss within the given dungeons: by NPC ID first, then by (any language) name.
function Data:FindBoss(dungeonList, npcID, name)
    if not dungeonList then
        return nil
    end
    if npcID then
        for _, dungeon in ipairs(dungeonList) do
            for _, boss in ipairs(dungeon.bosses) do
                if boss.npcID == npcID then
                    return dungeon, boss
                end
            end
        end
    end
    if type(name) == "string" then
        local lowered = name:lower()
        for _, dungeon in ipairs(dungeonList) do
            for _, boss in ipairs(dungeon.bosses) do
                if boss.name[1]:lower() == lowered or boss.name[2]:lower() == lowered then
                    return dungeon, boss
                end
            end
        end
    end
    return nil
end

-- Entrances for the world map before the player has been there: [dungeon key] = { uiMapID, x, y }.
-- Forever uses the Classic-era map IDs (selftest: Hillsbrad 1424, Eastern Kingdoms 1415).
-- ungeprüft: positions from memory of the Classic-era game. An entrance recorded by walking in
-- always replaces these; "/fbr journal check" lists the map name per entry for comparison.
Data.ENTRANCES = {
    RFC = { 1454, 0.520, 0.490 },     -- Orgrimmar, Cleft of Shadow
    WC = { 1413, 0.460, 0.360 },      -- The Barrens
    DM = { 1436, 0.426, 0.720 },      -- Westfall, Moonbrook
    SFK = { 1421, 0.448, 0.678 },     -- Silverpine Forest
    BFD = { 1440, 0.141, 0.139 },     -- Ashenvale, Zoram Strand
    STOCKS = { 1453, 0.406, 0.558 },  -- Stormwind City
    GNOMER = { 1426, 0.243, 0.398 },  -- Dun Morogh
    RFK = { 1413, 0.423, 0.899 },     -- The Barrens
    SM_GY = { 1420, 0.826, 0.338 },   -- Tirisfal Glades, Scarlet Monastery
    SM_LIB = { 1420, 0.826, 0.338 },
    SM_ARM = { 1420, 0.826, 0.338 },
    SM_CATH = { 1420, 0.826, 0.338 },
    RFD = { 1413, 0.490, 0.939 },     -- The Barrens
    ULDA = { 1418, 0.424, 0.124 },    -- Badlands
    ZF = { 1446, 0.387, 0.201 },      -- Tanaris
    MARA = { 1443, 0.291, 0.625 },    -- Desolace
    ST = { 1435, 0.698, 0.536 },      -- Swamp of Sorrows
    BRD = { 1427, 0.348, 0.853 },     -- Searing Gorge, Blackrock Mountain
    LBRS = { 1428, 0.294, 0.385 },    -- Burning Steppes, Blackrock Mountain
    UBRS = { 1428, 0.294, 0.385 },
    DM_E = { 1444, 0.648, 0.302 },    -- Feralas, Dire Maul
    DM_W = { 1444, 0.603, 0.303 },
    DM_N = { 1444, 0.625, 0.249 },
    STRAT = { 1423, 0.313, 0.157 },   -- Eastern Plaguelands
    SCHOLO = { 1422, 0.697, 0.732 },  -- Western Plaguelands, Caer Darrow
}

function Data:GetDataEntrance(dungeonKey)
    local entrance = self.ENTRANCES[dungeonKey]
    if entrance then
        return { mapID = entrance[1], x = entrance[2], y = entrance[3] }
    end
end

function Data:GetBoss(dungeonKey, bossKey)
    local dungeon = self.byKey[dungeonKey]
    if not dungeon then
        return nil
    end
    for _, boss in ipairs(dungeon.bosses) do
        if boss.key == bossKey then
            return boss
        end
    end
end

ns.JournalData = Data
