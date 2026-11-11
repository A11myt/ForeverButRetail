local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Which ores and herbs grow in which zone, and the skill they need (shown on the world map).
--
-- ungeprüft: Classic-era distribution and skill levels from memory, not from a client dump; Forever's
-- new zones (Hyjal 2482, Riverglades 2548, …) are unknown. What the player really gathered in a zone
-- (db.nodes) is shown on top with a check mark, so the list corrects itself while playing.
-- Names come from the client by item ID (localized); the texts here are only the fallback.

local Resources = {}

-- key = { kind, skill, itemID, English, German }
Resources.TYPES = {
    copper = { "ore", 1, 2770, "Copper", "Kupfer" },
    tin = { "ore", 65, 2771, "Tin", "Zinn" },
    silver = { "ore", 75, 2775, "Silver", "Silber" },
    iron = { "ore", 125, 2772, "Iron", "Eisen" },
    gold = { "ore", 155, 2776, "Gold", "Gold" },
    mithril = { "ore", 175, 3858, "Mithril", "Mithril" },
    truesilver = { "ore", 230, 7911, "Truesilver", "Echtsilber" },
    darkiron = { "ore", 230, 11370, "Dark Iron", "Dunkeleisen" },
    thorium = { "ore", 245, 10620, "Thorium", "Thorium" },
    richthorium = { "ore", 275, 10620, "Rich Thorium", "Reiches Thorium" },

    peacebloom = { "herb", 1, 2447, "Peacebloom", "Friedensblume" },
    silverleaf = { "herb", 1, 765, "Silverleaf", "Silberblatt" },
    earthroot = { "herb", 15, 2449, "Earthroot", "Erdwurzel" },
    mageroyal = { "herb", 50, 785, "Mageroyal", "Maguskönigskraut" },
    briarthorn = { "herb", 70, 2450, "Briarthorn", "Wilddornrose" },
    stranglekelp = { "herb", 85, 3820, "Stranglekelp", "Würgetang" },
    bruiseweed = { "herb", 100, 2453, "Bruiseweed", "Beulengras" },
    steelbloom = { "herb", 115, 3355, "Wild Steelbloom", "Wildstahlblume" },
    gravemoss = { "herb", 120, 3369, "Grave Moss", "Grabmoos" },
    kingsblood = { "herb", 125, 3356, "Kingsblood", "Königsblut" },
    liferoot = { "herb", 150, 3357, "Liferoot", "Lebenswurz" },
    fadeleaf = { "herb", 160, 3818, "Fadeleaf", "Blassblatt" },
    goldthorn = { "herb", 170, 3821, "Goldthorn", "Golddorn" },
    khadgar = { "herb", 185, 3358, "Khadgar's Whisker", "Khadgars Schnurrbart" },
    wintersbite = { "herb", 195, 3819, "Wintersbite", "Winterbiss" },
    firebloom = { "herb", 205, 4625, "Firebloom", "Feuerblüte" },
    purplelotus = { "herb", 210, 8831, "Purple Lotus", "Lila Lotus" },
    arthas = { "herb", 220, 8836, "Arthas' Tears", "Arthas' Tränen" },
    sungrass = { "herb", 230, 8838, "Sungrass", "Sonnengras" },
    blindweed = { "herb", 235, 8839, "Blindweed", "Blindkraut" },
    ghostmushroom = { "herb", 245, 8845, "Ghost Mushroom", "Geisterpilz" },
    gromsblood = { "herb", 250, 8846, "Gromsblood", "Gromsblut" },
    sansam = { "herb", 260, 13464, "Golden Sansam", "Goldener Sansam" },
    dreamfoil = { "herb", 270, 13463, "Dreamfoil", "Traumblatt" },
    silversage = { "herb", 280, 13465, "Mountain Silversage", "Bergsilbersalbei" },
    plaguebloom = { "herb", 285, 13466, "Plaguebloom", "Pestblüte" },
    icecap = { "herb", 290, 13467, "Icecap", "Eiskappe" },
    blacklotus = { "herb", 300, 13468, "Black Lotus", "Schwarzer Lotus" },
}

local START_HERBS = "peacebloom silverleaf earthroot"

-- [uiMapID] = { ore = "keys", herb = "keys" } (Classic map IDs, as Forever uses them).
Resources.ZONES = {
    -- Eastern Kingdoms
    [1429] = { ore = "copper", herb = START_HERBS },                                  -- Elwynn Forest
    [1426] = { ore = "copper", herb = START_HERBS },                                  -- Dun Morogh
    [1420] = { ore = "copper", herb = START_HERBS },                                  -- Tirisfal Glades
    [1436] = { ore = "copper tin", herb = START_HERBS .. " mageroyal briarthorn" },   -- Westfall
    [1432] = { ore = "copper tin", herb = START_HERBS .. " mageroyal briarthorn" },   -- Loch Modan
    [1421] = { ore = "copper tin", herb = START_HERBS .. " mageroyal briarthorn" },   -- Silverpine Forest
    [1433] = { ore = "copper tin silver", herb = "mageroyal briarthorn bruiseweed stranglekelp" }, -- Redridge
    [1431] = { ore = "copper tin silver", herb = "mageroyal briarthorn bruiseweed gravemoss" },   -- Duskwood
    [1437] = { ore = "copper tin silver", herb = "briarthorn bruiseweed stranglekelp kingsblood liferoot" }, -- Wetlands
    [1424] = { ore = "copper tin silver iron", herb = "bruiseweed stranglekelp steelbloom kingsblood liferoot" }, -- Hillsbrad
    [1416] = { ore = "tin silver iron gold", herb = "steelbloom kingsblood liferoot fadeleaf" },  -- Alterac Mountains
    [1417] = { ore = "tin silver iron gold", herb = "steelbloom kingsblood liferoot fadeleaf goldthorn khadgar" }, -- Arathi
    [1434] = { ore = "tin silver iron gold mithril", herb = "kingsblood liferoot fadeleaf goldthorn khadgar purplelotus" }, -- Stranglethorn
    [1418] = { ore = "iron gold mithril truesilver", herb = "fadeleaf goldthorn firebloom purplelotus" }, -- Badlands
    [1435] = { ore = "iron gold mithril truesilver", herb = "liferoot fadeleaf goldthorn khadgar blindweed" }, -- Swamp of Sorrows
    [1425] = { ore = "mithril truesilver thorium", herb = "goldthorn khadgar purplelotus sungrass sansam" }, -- Hinterlands
    [1427] = { ore = "iron gold mithril truesilver darkiron thorium", herb = "firebloom" },  -- Searing Gorge
    [1428] = { ore = "mithril truesilver darkiron thorium richthorium", herb = "sungrass sansam dreamfoil silversage blacklotus" }, -- Burning Steppes
    [1419] = { ore = "mithril truesilver thorium", herb = "firebloom gromsblood sungrass" },  -- Blasted Lands
    [1422] = { ore = "mithril truesilver thorium", herb = "arthas sungrass plaguebloom" },    -- Western Plaguelands
    [1423] = { ore = "mithril truesilver thorium richthorium", herb = "arthas sungrass plaguebloom blacklotus" }, -- Eastern Plaguelands
    -- Kalimdor
    [1411] = { ore = "copper", herb = START_HERBS },                                  -- Durotar
    [1412] = { ore = "copper", herb = START_HERBS },                                  -- Mulgore
    [1438] = { herb = START_HERBS },                                                  -- Teldrassil
    [1439] = { ore = "copper tin", herb = START_HERBS .. " mageroyal briarthorn stranglekelp" }, -- Darkshore
    [1413] = { ore = "copper tin silver", herb = START_HERBS .. " mageroyal briarthorn stranglekelp bruiseweed" }, -- The Barrens
    [1440] = { ore = "copper tin silver", herb = "mageroyal briarthorn stranglekelp bruiseweed" }, -- Ashenvale
    [1442] = { ore = "copper tin silver iron", herb = "mageroyal briarthorn bruiseweed steelbloom kingsblood" }, -- Stonetalon
    [1441] = { ore = "tin silver iron gold", herb = "bruiseweed steelbloom kingsblood fadeleaf" }, -- Thousand Needles
    [1443] = { ore = "tin silver iron gold mithril", herb = "steelbloom kingsblood liferoot fadeleaf" }, -- Desolace
    [1445] = { ore = "iron gold mithril", herb = "kingsblood liferoot fadeleaf goldthorn khadgar" }, -- Dustwallow Marsh
    [1444] = { ore = "iron gold mithril truesilver", herb = "khadgar purplelotus sungrass sansam" }, -- Feralas
    [1446] = { ore = "iron gold mithril truesilver thorium", herb = "firebloom purplelotus" }, -- Tanaris
    [1447] = { ore = "mithril truesilver thorium", herb = "sungrass sansam dreamfoil silversage" }, -- Azshara
    [1448] = { ore = "mithril truesilver thorium", herb = "arthas sungrass gromsblood sansam dreamfoil plaguebloom" }, -- Felwood
    [1449] = { ore = "mithril truesilver thorium richthorium", herb = "sansam dreamfoil silversage blindweed" }, -- Un'Goro Crater
    [1451] = { ore = "thorium richthorium", herb = "dreamfoil sansam blacklotus" },  -- Silithus
    [1452] = { ore = "mithril truesilver thorium richthorium", herb = "icecap silversage blacklotus" }, -- Winterspring
}

-- Fishing: skill needed so that no fish gets away, per zone (Classic values, ungeprüft).
Resources.FISHING = {
    [1429] = 25, [1426] = 25, [1420] = 25, [1411] = 25, [1412] = 25, [1438] = 25,       -- start zones
    [1436] = 75, [1432] = 75, [1421] = 75, [1439] = 75, [1413] = 75,                    -- Westfall … Barrens
    [1433] = 150, [1431] = 150, [1437] = 150, [1424] = 150, [1440] = 150, [1442] = 150, -- Redridge … Stonetalon
    [1416] = 225, [1417] = 225, [1434] = 225, [1435] = 225, [1441] = 225, [1443] = 225, [1445] = 225,
    [1425] = 300, [1422] = 300, [1444] = 300, [1446] = 300, [1447] = 300, [1448] = 300, [1449] = 300,
    [1423] = 330, [1451] = 330, [1452] = 330, [1430] = 330, [1450] = 330,              -- EPL, Silithus, Winterspring, Deadwind, Moonglade
}

-- Parsed: [mapID] = { { key, type }, ... } sorted by skill.
local parsed = {}

function Resources:GetZone(mapID)
    if parsed[mapID] == nil then
        local zone = self.ZONES[mapID]
        local list = false
        if zone then
            list = {}
            for _, kind in ipairs({ "ore", "herb" }) do
                for key in (zone[kind] or ""):gmatch("%S+") do
                    if self.TYPES[key] then
                        list[#list + 1] = key
                    end
                end
            end
            table.sort(list, function(a, b)
                local ta, tb = Resources.TYPES[a], Resources.TYPES[b]
                if ta[1] ~= tb[1] then
                    return ta[1] == "ore"
                end
                return ta[2] < tb[2]
            end)
        end
        parsed[mapID] = list
    end
    return parsed[mapID] or nil
end

ns.GatherResources = Resources
