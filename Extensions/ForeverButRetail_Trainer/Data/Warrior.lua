local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Arms, Fury, Protection }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "WARRIOR" then
    return
end

ns.TrainerData.WARRIOR = {
    -- Core attacks
    [78] = { B, B, B },     -- Heroic Strike: rage dump for every tree
    [772] = { B, O, O },    -- Rend: part of the Arms leveling rotation
    [7384] = { B, O, O },   -- Overpower: Arms core, procs often while leveling
    [5308] = { B, B, O },   -- Execute: strong finisher for damage trees
    [845] = { O, O, O },    -- Cleave: multi-target rage dump
    [1464] = { O, O, S },   -- Slam: only worth it with talent support and a 2H
    [1680] = { B, B, S },   -- Whirlwind: single rank, strong for damage trees (Berserker Stance)
    [12294] = { B, S, S },  -- Mortal Strike (talent): Arms only, ranks only if talented
    [23881] = { S, B, S },  -- Bloodthirst (talent): Fury only, ranks only if talented

    -- Shouts and rage
    [6673] = { B, B, B },   -- Battle Shout: attack power for everyone
    [1160] = { O, O, B },   -- Demoralizing Shout: tank threat/mitigation
    [2687] = { B, B, B },   -- Bloodrage: single rank, free rage
    [18499] = { O, B, O },  -- Berserker Rage: single rank, Fury uptime, fear break
    [5246] = { O, O, O },   -- Intimidating Shout: single rank, emergency fear
    [1161] = { S, S, O },   -- Challenging Shout: single rank, dungeon tank emergency

    -- Movement and control
    [100] = { B, B, O },    -- Charge: opener, ranks add rage
    [20252] = { O, B, S },  -- Intercept: Berserker Stance gap closer
    [1715] = { O, O, S, rank = { [1] = { B, B, O } } }, -- Hamstring: rank 1 snare is enough, ranks add damage
    [6552] = { O, B, O },   -- Pummel: Berserker Stance interrupt
    [72] = { O, O, B },     -- Shield Bash: shield interrupt
    [676] = { O, O, O },    -- Disarm: single rank, situational
    [694] = { S, S, O },    -- Mocking Blow: backup taunt

    -- Tanking
    [355] = { S, S, B },    -- Taunt: single rank, tanking only
    [7386] = { O, O, B },   -- Sunder Armor: tank threat
    [6343] = { O, O, B },   -- Thunder Clap: tank AoE threat/slow
    [6572] = { S, S, B },   -- Revenge: tank core
    [2565] = { S, S, B },   -- Shield Block: tank core
    [871] = { S, S, B },    -- Shield Wall: single rank, tank cooldown
    [23922] = { S, S, B },  -- Shield Slam (talent): Prot only, ranks only if talented

    -- Cooldowns and passives
    [20230] = { O, O, O },  -- Retaliation: single rank, long cooldown
    [1719] = { O, O, S },   -- Recklessness: single rank, long cooldown
    [3127] = { B, B, B },   -- Parry: passive, cheap -- ungeprüft
    [674] = { O, B, S },    -- Dual Wield: Fury needs it, Arms rarely -- ungeprüft
}
