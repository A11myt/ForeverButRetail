local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Beast Mastery, Marksmanship, Survival }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Pet abilities come from the pet trainer and are not rated here.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "HUNTER" then
    return
end

ns.TrainerData.HUNTER = {
    -- Shots and stings
    [1978] = { B, B, B },   -- Serpent Sting: DoT for every tree
    [3044] = { O, B, O },   -- Arcane Shot: MM damage, others rely on pet/auto shot
    [2643] = { O, B, O },   -- Multi-Shot: MM damage, otherwise AoE utility
    [3045] = { O, B, O },   -- Rapid Fire: single rank, MM burst
    [5116] = { B, B, B },   -- Concussive Shot: single rank, kiting
    [1130] = { B, B, B },   -- Hunter's Mark: damage boost for every tree
    [3034] = { O, O, O },   -- Viper Sting: mana drain vs casters
    [3043] = { O, O, O },   -- Scorpid Sting: situational debuff
    [1510] = { O, O, O },   -- Volley: AoE, situational
    [19801] = { O, O, O },  -- Tranquilizing Shot: single rank, raid utility
    [20736] = { S, S, S },  -- Distracting Shot: threat pull, niche
    [19434] = { S, B, S },  -- Aimed Shot (talent): MM only, ranks only if talented

    -- Melee
    [2973] = { O, O, B },   -- Raptor Strike: Survival melee
    [1495] = { O, O, B },   -- Mongoose Bite: Survival melee after dodge
    [2974] = { O, O, B },   -- Wing Clip: melee snare, ranks matter only for Survival
    [781] = { S, S, O },    -- Disengage: melee threat drop
    [19306] = { S, S, B },  -- Counterattack (talent): Survival only
    [674] = { O, O, O },    -- Dual Wield: stat sticks, situational -- ungeprüft
    [3127] = { O, O, O },   -- Parry: passive, matters only in melee -- ungeprüft

    -- Aspects
    [13165] = { B, B, B },  -- Aspect of the Hawk: main damage aspect
    [13163] = { O, O, O },  -- Aspect of the Monkey: single rank, early dodge
    [5118] = { B, B, B },   -- Aspect of the Cheetah: single rank, travel
    [13159] = { O, O, O },  -- Aspect of the Pack: single rank, group travel
    [13161] = { O, S, S },  -- Aspect of the Beast: single rank, untrackable
    [20043] = { O, O, O },  -- Aspect of the Wild: nature resistance, raid

    -- Pet
    [136] = { B, B, B },    -- Mend Pet: every tree levels with a pet
    [1462] = { O, O, O },   -- Beast Lore: single rank, info only
    [1002] = { O, S, S },   -- Eyes of the Beast: single rank, scouting
    [1513] = { O, O, O },   -- Scare Beast: crowd control vs beasts

    -- Traps and defensives
    [1499] = { O, O, B },   -- Freezing Trap: crowd control, Survival improves it
    [13809] = { O, O, O },  -- Frost Trap: single rank, kiting
    [13795] = { O, O, O },  -- Immolation Trap: situational damage
    [13813] = { O, O, O },  -- Explosive Trap: AoE, situational
    [19386] = { S, S, B },  -- Wyvern Sting (talent): Survival only
    [5384] = { B, B, B },   -- Feign Death: single rank, life saver
    [1543] = { O, O, O },   -- Flare: single rank, reveals stealth
    [6197] = { O, O, O },   -- Eagle Eye: single rank, scouting

    -- Tracking
    [1494] = { O, O, O },   -- Track Beasts: single rank
    [19883] = { O, O, O },  -- Track Humanoids: single rank
    [19885] = { O, O, O },  -- Track Hidden: single rank, stealth units
    [19884] = { S, S, S },  -- Track Undead: niche tracking
    [19880] = { S, S, S },  -- Track Elementals: niche tracking
    [19878] = { S, S, S },  -- Track Demons: niche tracking
    [19882] = { S, S, S },  -- Track Giants: niche tracking
    [19879] = { S, S, S },  -- Track Dragonkin: niche tracking
}
