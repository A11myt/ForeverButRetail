local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Arcane, Fire, Frost }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "MAGE" then
    return
end

ns.TrainerData.MAGE = {
    -- Damage
    [116] = { B, O, B },    -- Frostbolt: Frost core, Arcane levels with it too
    [133] = { O, B, O },    -- Fireball: Fire core
    [2136] = { B, B, O },   -- Fire Blast: instant damage
    [5143] = { B, O, O },   -- Arcane Missiles: Arcane core
    [2948] = { S, B, S },   -- Scorch: Fire only
    [1449] = { O, O, O },   -- Arcane Explosion: AoE grinding
    [2120] = { O, O, S },   -- Flamestrike: AoE, situational
    [10] = { O, O, B },     -- Blizzard: Frost AoE grinding
    [120] = { O, O, B },    -- Cone of Cold: Frost AoE/control
    [11366] = { S, B, S },  -- Pyroblast (talent): Fire only, ranks only if talented
    [11113] = { S, B, S },  -- Blast Wave (talent): Fire only, ranks only if talented

    -- Defense and control
    [122] = { B, B, B },    -- Frost Nova: kiting for every tree
    [118] = { B, B, B },    -- Polymorph: crowd control, ranks add duration
    [28272] = { S, S, S },  -- Polymorph: Pig: cosmetic variant -- ungeprüft
    [28271] = { S, S, S },  -- Polymorph: Turtle: cosmetic variant -- ungeprüft
    [2139] = { B, B, B },   -- Counterspell: single rank, interrupt
    [1953] = { B, B, B },   -- Blink: single rank, escape
    [1463] = { O, O, O },   -- Mana Shield: situational
    [543] = { O, O, O },    -- Fire Ward: situational
    [6143] = { O, O, O },   -- Frost Ward: situational
    [11426] = { S, S, B },  -- Ice Barrier (talent): Frost only, ranks only if talented

    -- Armor and buffs
    [168] = { O, O, O },    -- Frost Armor: replaced by Ice Armor
    [7302] = { B, B, B },   -- Ice Armor: main leveling armor
    [6117] = { O, O, O },   -- Mage Armor: mana regen, situational
    [1459] = { B, B, B },   -- Arcane Intellect: intellect for everyone
    [23028] = { O, O, O },  -- Arcane Brilliance: group buff, needs reagents
    [604] = { O, O, O },    -- Dampen Magic: situational
    [1008] = { O, O, O },   -- Amplify Magic: situational

    -- Conjures and utility
    [5504] = { B, B, B },   -- Conjure Water: saves a lot of gold on drinks
    [587] = { O, O, O },    -- Conjure Food: mages mostly need water
    [759] = { O, O, O },    -- Conjure Mana Agate: emergency mana
    [3552] = { O, O, O },   -- Conjure Mana Jade: emergency mana
    [10053] = { O, O, O },  -- Conjure Mana Citrine: emergency mana
    [10054] = { O, O, O },  -- Conjure Mana Ruby: emergency mana
    [12051] = { B, B, B },  -- Evocation: single rank, mana regen
    [130] = { O, O, O },    -- Slow Fall: single rank
    [475] = { O, O, O },    -- Remove Lesser Curse: single rank, group utility
    [2855] = { S, S, S },   -- Detect Magic: single rank, rarely used

    -- Teleports and portals (only the own faction sees them)
    [3561] = { O, O, O },   -- Teleport: Stormwind
    [3562] = { O, O, O },   -- Teleport: Ironforge
    [3565] = { O, O, O },   -- Teleport: Darnassus
    [3567] = { O, O, O },   -- Teleport: Orgrimmar
    [3563] = { O, O, O },   -- Teleport: Undercity
    [3566] = { O, O, O },   -- Teleport: Thunder Bluff
    [10059] = { O, O, O },  -- Portal: Stormwind
    [11416] = { O, O, O },  -- Portal: Ironforge
    [11419] = { O, O, O },  -- Portal: Darnassus
    [11417] = { O, O, O },  -- Portal: Orgrimmar
    [11418] = { O, O, O },  -- Portal: Undercity
    [11420] = { O, O, O },  -- Portal: Thunder Bluff
}
