local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Elemental, Enhancement, Restoration }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "SHAMAN" then
    return
end

ns.TrainerData.SHAMAN = {
    -- Damage spells
    [403] = { B, O, O },    -- Lightning Bolt: Elemental main nuke
    [421] = { B, O, O },    -- Chain Lightning: Elemental burst/AoE
    [8042] = { B, B, B },   -- Earth Shock: interrupt and damage for everyone
    [8050] = { B, O, O },   -- Flame Shock: Elemental DoT
    [8056] = { O, O, O },   -- Frost Shock: snare, situational
    [324] = { O, B, O },    -- Lightning Shield: Enhancement melee damage

    -- Heals
    [331] = { O, O, B },    -- Healing Wave: Resto main heal, others downrank
    [8004] = { O, O, B },   -- Lesser Healing Wave: Resto fast heal
    [1064] = { S, S, B },   -- Chain Heal: Resto group heal
    [2008] = { S, S, O, rank = { [1] = { B, B, B } } }, -- Ancestral Spirit: rank 1 for everyone, higher ranks only restore more

    -- Weapon enchants
    [8017] = { S, B, S },   -- Rockbiter Weapon: early Enhancement enchant
    [8024] = { O, O, S },   -- Flametongue Weapon: caster/slow weapons, situational
    [8033] = { S, O, S },   -- Frostbrand Weapon: snare enchant
    [8232] = { S, B, S },   -- Windfury Weapon: Enhancement core enchant

    -- Earth totems
    [2484] = { O, O, O },   -- Earthbind Totem: single rank, snare
    [5730] = { O, O, O },   -- Stoneclaw Totem: distraction
    [8071] = { O, O, O },   -- Stoneskin Totem: melee mitigation
    [8075] = { S, B, S },   -- Strength of Earth Totem: Enhancement self-buff
    [8143] = { O, O, O },   -- Tremor Totem: single rank, anti-fear

    -- Fire totems
    [3599] = { B, B, O },   -- Searing Totem: extra damage while leveling
    [1535] = { O, O, O },   -- Fire Nova Totem: AoE, situational
    [8190] = { O, O, O },   -- Magma Totem: AoE, situational
    [8181] = { O, O, O },   -- Frost Resistance Totem: situational

    -- Water totems
    [5394] = { O, O, B },   -- Healing Stream Totem: Resto group healing
    [5675] = { B, O, B },   -- Mana Spring Totem: mana for casters
    [8184] = { O, O, O },   -- Fire Resistance Totem: situational
    [8166] = { O, O, O },   -- Poison Cleansing Totem: single rank
    [8170] = { O, O, O },   -- Disease Cleansing Totem: single rank
    [16190] = { S, S, B },  -- Mana Tide Totem (talent): Resto only

    -- Air totems
    [8177] = { O, O, O },   -- Grounding Totem: single rank, PvP
    [8835] = { S, B, S },   -- Grace of Air Totem: agility, Enhancement
    [8512] = { O, O, O },   -- Windfury Totem: group buff for melee
    [10595] = { O, O, O },  -- Nature Resistance Totem: situational
    [15107] = { O, O, O },  -- Windwall Totem: situational
    [25908] = { O, O, O },  -- Tranquil Air Totem: single rank, group threat
    [6495] = { S, S, S },   -- Sentry Totem: single rank, scouting only

    -- Utility
    [2645] = { B, B, B },   -- Ghost Wolf: single rank, travel
    [556] = { B, B, B },    -- Astral Recall: single rank, second hearthstone
    [20608] = { B, B, B },  -- Reincarnation: single rank, self-resurrect -- ungeprüft
    [370] = { O, O, O },    -- Purge: dispel enemy buffs
    [526] = { O, O, B },    -- Cure Poison: single rank, healer utility
    [2870] = { O, O, B },   -- Cure Disease: single rank, healer utility
    [131] = { O, O, O },    -- Water Breathing: single rank
    [546] = { O, O, O },    -- Water Walking: single rank
    [6196] = { S, S, S },   -- Far Sight: single rank, scouting only
}
