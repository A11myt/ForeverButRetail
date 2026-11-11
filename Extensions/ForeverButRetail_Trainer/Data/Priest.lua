local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Discipline, Holy, Shadow }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "PRIEST" then
    return
end

ns.TrainerData.PRIEST = {
    -- Heals
    [2050] = { B, B, O },   -- Lesser Heal: early heal, replaced by Heal
    [2054] = { B, B, O },   -- Heal: mid-level main heal
    [2060] = { B, B, S },   -- Greater Heal: big heal, Shadow does not need it
    [2061] = { B, B, O },   -- Flash Heal: fast heal, Shadow self-heal
    [139] = { B, B, O },    -- Renew: HoT, cheap self-heal
    [596] = { O, B, S },    -- Prayer of Healing: group heal
    [17] = { B, B, B },     -- Power Word: Shield: core for every tree
    [2006] = { O, O, S, rank = { [1] = { B, B, B } } }, -- Resurrection: rank 1 for everyone, higher ranks only restore more
    [15237] = { S, O, S },  -- Holy Nova (talent): AoE, ranks only if talented
    [724] = { S, O, S },    -- Lightwell (talent): ranks only if talented

    -- Damage
    [585] = { B, B, O },    -- Smite: Disc/Holy leveling nuke
    [589] = { B, B, B },    -- Shadow Word: Pain: DoT for every tree
    [8092] = { B, B, B },   -- Mind Blast: strong nuke for every tree
    [14914] = { O, B, S },  -- Holy Fire: Holy nuke
    [15407] = { S, S, B },  -- Mind Flay (talent): Shadow only, ranks only if talented
    [8129] = { O, O, O },   -- Mana Burn: PvP/caster utility

    -- Buffs
    [1243] = { B, B, B },   -- Power Word: Fortitude: stamina for everyone
    [21562] = { O, O, O },  -- Prayer of Fortitude: group buff, needs reagents
    [588] = { O, O, O },    -- Inner Fire: armor buff, ranks are pricey
    [976] = { O, O, O },    -- Shadow Protection: situational
    [27683] = { O, O, O },  -- Prayer of Shadow Protection: raid, needs reagents -- ungeprüft
    [14752] = { B, S, S },  -- Divine Spirit (talent): Disc only
    [27681] = { O, S, S },  -- Prayer of Spirit (talent): raid, needs reagents

    -- Utility and control
    [527] = { B, B, O },    -- Dispel Magic: group dispel
    [528] = { O, O, O },    -- Cure Disease: single rank
    [552] = { O, O, S },    -- Abolish Disease: single rank, healer utility
    [586] = { O, O, O },    -- Fade: threat drop
    [8122] = { B, B, B },   -- Psychic Scream: emergency fear
    [9484] = { O, O, O },   -- Shackle Undead: crowd control vs undead
    [605] = { O, O, O },    -- Mind Control: situational
    [453] = { O, O, O },    -- Mind Soothe: sneaking past mobs
    [2096] = { S, S, S },   -- Mind Vision: scouting only
    [1706] = { O, O, O },   -- Levitate: single rank, needs reagent

    -- Racial priest spells (only the matching race sees them)
    [13908] = { B, B, B },  -- Desperate Prayer (Human/Dwarf): free instant heal -- ungeprüft
    [6346] = { O, O, O },   -- Fear Ward (Dwarf): single rank -- ungeprüft
    [13896] = { O, O, O },  -- Feedback (Human): situational -- ungeprüft
    [2651] = { O, O, O },   -- Elune's Grace (Night Elf): situational -- ungeprüft
    [10797] = { O, O, O },  -- Starshards (Night Elf): channel damage -- ungeprüft
    [2944] = { O, O, B },   -- Devouring Plague (Undead): strong DoT for Shadow -- ungeprüft
    [2652] = { O, O, O },   -- Touch of Weakness (Undead): situational -- ungeprüft
    [9035] = { O, O, O },   -- Hex of Weakness (Troll): situational -- ungeprüft
    [18137] = { O, O, O },  -- Shadowguard (Troll): situational -- ungeprüft
}
