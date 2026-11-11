local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Format: see Data/Paladin.lua (key = rank-1 spell ID, matched by localized name).
-- Value: ratings by spec index { Assassination, Combat, Subtlety }.
-- Classic-era knowledge; Forever-specific changes are not reflected yet.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "ROGUE" then
    return
end

ns.TrainerData.ROGUE = {
    -- Combo builders
    [1752] = { B, B, B },   -- Sinister Strike: main builder while leveling
    [53] = { B, O, B },     -- Backstab: dagger builder (Assassination/Subtlety)
    [1776] = { O, O, O },   -- Gouge: incapacitate, ranks add damage
    [16511] = { S, S, B },  -- Hemorrhage (talent): Subtlety only, ranks only if talented

    -- Finishers
    [2098] = { B, B, B },   -- Eviscerate: main finisher
    [5171] = { B, B, B },   -- Slice and Dice: attack speed for every tree
    [1943] = { O, O, O },   -- Rupture: bleed, situational while leveling
    [408] = { O, O, O },    -- Kidney Shot: stun finisher, ranks add duration
    [8647] = { O, O, O },   -- Expose Armor: group/raid debuff

    -- Stealth
    [1784] = { B, B, B },   -- Stealth: ranks improve speed/detection
    [8676] = { O, S, B },   -- Ambush: dagger opener, Subtlety core
    [703] = { O, S, O },    -- Garrote: opener bleed
    [1833] = { O, O, B },   -- Cheap Shot: single rank, stun opener
    [6770] = { O, O, O },   -- Sap: crowd control, ranks add duration
    [921] = { O, O, O },    -- Pick Pocket: single rank, money
    [1725] = { O, O, O },   -- Distract: single rank, sneaking

    -- Defensives and utility
    [1766] = { B, B, B },   -- Kick: interrupt, ranks add damage
    [5277] = { B, B, B },   -- Evasion: single rank, life saver
    [2983] = { B, B, B },   -- Sprint: escape and travel
    [1856] = { O, O, O },   -- Vanish: escape, ranks add speed
    [1966] = { O, O, O },   -- Feint: threat drop in groups
    [2094] = { O, O, O },   -- Blind: single rank, needs reagent
    [1804] = { O, O, O },   -- Pick Lock: single rank, lockboxes
    [2836] = { O, O, O },   -- Detect Traps: single rank, dungeons
    [1842] = { O, O, O },   -- Disarm Trap: single rank, dungeons
    [674] = { B, B, B },    -- Dual Wield: every rogue tree -- ungeprüft
    [3127] = { O, O, O },   -- Parry: passive -- ungeprüft
}
