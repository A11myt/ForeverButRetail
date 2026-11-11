local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Balance, Feral, Restoration }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Bear Form and Aquatic Form come from quests and are not rated here.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "DRUID" then
    return
end

ns.TrainerData.DRUID = {
    -- Caster damage
    [5176] = { B, O, O },   -- Wrath: Balance nuke, early leveling for everyone
    [8921] = { B, O, O },   -- Moonfire: Balance DoT/instant
    [2912] = { B, S, O },   -- Starfire: Balance big nuke
    [16914] = { O, S, O },  -- Hurricane: AoE, situational
    [339] = { B, O, O },    -- Entangling Roots: kiting for casters
    [770] = { O, O, O },    -- Faerie Fire: armor debuff
    [5570] = { O, S, O },   -- Insect Swarm (talent): ranks only if talented
    [16689] = { O, S, S },  -- Nature's Grasp (talent): ranks only if talented

    -- Heals
    [5185] = { O, O, B },   -- Healing Touch: Resto main heal, others downrank
    [774] = { O, O, B },    -- Rejuvenation: Resto HoT, cheap self-heal
    [8936] = { O, O, B },   -- Regrowth: Resto heal
    [740] = { S, S, O },    -- Tranquility: group heal, long cooldown
    [20484] = { O, O, B },  -- Rebirth: combat resurrect

    -- Buffs, cleanses and utility
    [1126] = { B, B, B },   -- Mark of the Wild: buff for everyone
    [21849] = { O, O, O },  -- Gift of the Wild: group buff, needs reagents
    [467] = { O, O, O },    -- Thorns: situational
    [2782] = { O, O, B },   -- Remove Curse: single rank, healer utility
    [8946] = { O, O, B },   -- Cure Poison: single rank, healer utility
    [2893] = { O, O, O },   -- Abolish Poison: single rank
    [29166] = { O, O, B },  -- Innervate: single rank, healer mana
    [22812] = { O, O, O },  -- Barkskin: single rank, defensive
    [2637] = { O, O, O },   -- Hibernate: crowd control vs beasts/dragonkin
    [1850] = { O, O, O },   -- Dash: escape, ranks add speed
    [18960] = { O, O, O },  -- Teleport: Moonglade: single rank

    -- Forms
    [768] = { O, B, O },    -- Cat Form: single rank, Feral damage and stealth
    [783] = { B, B, B },    -- Travel Form: single rank, travel
    [9634] = { S, B, S },   -- Dire Bear Form: single rank, Feral tanking

    -- Bear
    [6807] = { S, B, S },   -- Maul: bear main attack
    [779] = { S, B, S },    -- Swipe: bear AoE threat
    [99] = { S, O, S },     -- Demoralizing Roar: bear debuff
    [5211] = { S, B, S },   -- Bash: bear stun/interrupt
    [6795] = { S, B, S },   -- Growl: single rank, taunt
    [5229] = { S, O, S },   -- Enrage: single rank, rage
    [5209] = { S, O, S },   -- Challenging Roar: single rank, emergency
    [16857] = { S, B, S },  -- Faerie Fire (Feral) (talent): Feral only

    -- Cat
    [1082] = { S, B, S },   -- Claw: cat builder
    [5221] = { S, B, S },   -- Shred: cat builder from behind
    [1822] = { S, O, S },   -- Rake: cat bleed
    [1079] = { S, B, S },   -- Rip: cat finisher
    [22568] = { S, B, S },  -- Ferocious Bite: cat finisher
    [5215] = { S, B, S },   -- Prowl: cat stealth, ranks add speed
    [9005] = { S, O, S },   -- Pounce: stealth opener
    [6785] = { S, O, S },   -- Ravage: stealth opener
    [5217] = { S, O, S },   -- Tiger's Fury: situational
    [8998] = { S, O, S },   -- Cower: threat drop in groups
    [5225] = { S, O, S },   -- Track Humanoids: single rank, cat only
}
