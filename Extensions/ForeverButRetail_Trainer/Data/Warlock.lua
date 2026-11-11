local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Affliction, Demonology, Destruction }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Demon summons come from quests and are not rated here.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "WARLOCK" then
    return
end

ns.TrainerData.WARLOCK = {
    -- Damage
    [686] = { B, B, B },    -- Shadow Bolt: main nuke for every tree
    [348] = { O, O, B },    -- Immolate: Destruction DoT
    [172] = { B, B, O },    -- Corruption: core DoT for Affliction/Demonology leveling
    [980] = { B, B, O },    -- Curse of Agony: core DoT for Affliction/Demonology leveling
    [689] = { B, O, O },    -- Drain Life: Affliction sustain
    [1120] = { O, O, O, rank = { [1] = { B, B, B } } }, -- Drain Soul: rank 1 is enough for soul shards
    [5676] = { O, O, B },   -- Searing Pain: Destruction filler
    [6353] = { S, S, O },   -- Soul Fire: costs a shard, situational
    [5740] = { O, O, O },   -- Rain of Fire: AoE, situational
    [1949] = { O, O, O },   -- Hellfire: AoE, situational
    [18265] = { B, S, S },  -- Siphon Life (talent): Affliction only, ranks only if talented
    [17877] = { S, S, B },  -- Shadowburn (talent): Destruction only, ranks only if talented
    [17962] = { S, S, B },  -- Conflagrate (talent): Destruction only, ranks only if talented

    -- Curses
    [702] = { O, O, O },    -- Curse of Weakness: situational
    [1714] = { O, O, O },   -- Curse of Tongues: vs casters
    [704] = { O, O, O },    -- Curse of Recklessness: situational
    [1490] = { O, O, O },   -- Curse of the Elements: group/raid
    [17862] = { O, O, O },  -- Curse of Shadow: group/raid
    [603] = { O, O, O },    -- Curse of Doom: long fights only

    -- Mana, armor and pet
    [1454] = { B, B, B },   -- Life Tap: mana for every tree
    [687] = { O, O, O },    -- Demon Skin: replaced by Demon Armor
    [706] = { B, B, B },    -- Demon Armor: main leveling armor
    [755] = { O, B, O },    -- Health Funnel: keeps the pet alive, Demonology core
    [18220] = { B, S, S },  -- Dark Pact (talent): Affliction only
    [6229] = { O, O, O },   -- Shadow Ward: situational

    -- Control
    [5782] = { B, B, B },   -- Fear: crowd control, ranks add duration
    [6789] = { B, B, B },   -- Death Coil: emergency horror and heal
    [5484] = { O, O, O },   -- Howl of Terror: AoE fear
    [710] = { O, O, O },    -- Banish: crowd control vs demons/elementals
    [1098] = { O, O, O },   -- Enslave Demon: situational
    [5138] = { O, O, O },   -- Drain Mana: vs casters

    -- Utility
    [698] = { O, O, O },    -- Ritual of Summoning: single rank, group utility
    [5697] = { O, O, O },   -- Unending Breath: single rank
    [132] = { S, S, S },    -- Detect Lesser Invisibility: rarely needed
    [126] = { S, S, S },    -- Eye of Kilrogg: single rank, scouting only
    [5500] = { S, S, S },   -- Sense Demons: tracking only
    [1122] = { O, O, O },   -- Inferno: single rank, raid cooldown
    [18540] = { S, S, S },  -- Ritual of Doom: single rank, raid only

    -- Stones: each size is its own spell name in Classic, so every size needs an entry.
    -- If the client uses one name for all sizes, the entries simply overlap (same ratings).
    [6201] = { O, O, O },   -- Create Healthstone (Minor): free emergency heal
    [6202] = { O, O, O },   -- Create Healthstone (Lesser) -- ungeprüft
    [5699] = { O, O, O },   -- Create Healthstone -- ungeprüft
    [11729] = { O, O, O },  -- Create Healthstone (Greater) -- ungeprüft
    [11730] = { O, O, O },  -- Create Healthstone (Major) -- ungeprüft
    [693] = { O, O, O },    -- Create Soulstone (Minor): self-resurrect
    [20752] = { O, O, O },  -- Create Soulstone (Lesser) -- ungeprüft
    [20755] = { O, O, O },  -- Create Soulstone -- ungeprüft
    [20756] = { O, O, O },  -- Create Soulstone (Greater) -- ungeprüft
    [20757] = { O, O, O },  -- Create Soulstone (Major) -- ungeprüft
    [2362] = { O, O, O },   -- Create Spellstone: situational
    [17727] = { O, O, O },  -- Create Spellstone (Greater) -- ungeprüft
    [17728] = { O, O, O },  -- Create Spellstone (Major) -- ungeprüft
    [6366] = { O, O, O },   -- Create Firestone (Lesser): situational
    [17951] = { O, O, O },  -- Create Firestone -- ungeprüft
    [17952] = { O, O, O },  -- Create Firestone (Greater) -- ungeprüft
    [17953] = { O, O, O },  -- Create Firestone (Major) -- ungeprüft
}
