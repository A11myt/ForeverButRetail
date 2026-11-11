local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

ns.TrainerData = ns.TrainerData or {}

local B, O, S = "buy", "optional", "skip"

-- Key: spell ID of any rank (rank 1 here). It is only used to get the localized
-- spell name at runtime; the trainer list is matched by name, so one entry covers
-- every rank. The trainer API itself returns no spell IDs (see Modules/Trainer).
-- Value: ratings by spec index { Holy, Protection, Retribution }.
-- Optional "rank" = { [rankNumber] = { ... } } overrides single ranks.
-- Classic-era knowledge, only partly adjusted to Forever (Consecration). New Forever abilities such
-- as "Siegel des Furors" (deDE) are added from the trainer dump: "/fbr trainer" lists
-- every dumped ability without a rating, with its spell ID.
-- Only the player's own class is kept in memory.
if select(2, UnitClass("player")) ~= "PALADIN" then
    return
end

ns.TrainerData.PALADIN = {
    -- Core heals
    [635] = { B, O, O },    -- Holy Light: Holy's main heal; others heal themselves, but can downrank
    [19750] = { B, O, O },  -- Flash of Light: efficient heal for Holy, filler self-heal for others
    [633] = { O, S, S, rank = { [1] = { B, B, B } } }, -- Lay on Hands: rank 1 already heals full, later ranks only add mana
    [7328] = { O, S, S, rank = { [1] = { B, B, B } } }, -- Redemption: rank 1 for everyone, higher ranks only restore more
    [1152] = { B, O, O },   -- Purify: replaced by Cleanse later, cheap
    [4987] = { B, O, O },   -- Cleanse: dispel for groups

    -- Seals and Judgement
    [20271] = { B, B, B },  -- Judgement: basis of every seal rotation
    [21084] = { O, B, B },  -- Seal of Righteousness: main damage/threat seal while leveling
    [21082] = { O, O, B },  -- Seal of the Crusader: Ret opener, Judgement of the Crusader
    [20165] = { O, O, O },  -- Seal of Light: group utility
    [20166] = { B, O, O },  -- Seal of Wisdom: mana for Holy
    [20164] = { S, O, O },  -- Seal of Justice: anti-runner / PvP
    [20375] = { S, S, B },  -- Seal of Command (talent): Ret's main seal, ranks only if talented

    -- Blessings
    [19740] = { O, B, B },  -- Blessing of Might: melee self-buff
    [19742] = { B, O, O },  -- Blessing of Wisdom: caster self-buff
    [19977] = { O, O, O },  -- Blessing of Light: group healing utility
    [1022] = { O, O, O },   -- Blessing of Protection: emergency utility
    [1044] = { O, O, O },   -- Blessing of Freedom: single rank, situational
    [1038] = { O, S, O },   -- Blessing of Salvation: threat drop, a tank never wants it
    [6940] = { O, O, O },   -- Blessing of Sacrifice: group utility
    [20911] = { S, B, S },  -- Blessing of Sanctuary (talent): Prot only
    [25782] = { S, O, O },  -- Greater Blessing of Might: raid, needs reagents
    [25894] = { O, O, O },  -- Greater Blessing of Wisdom: raid, needs reagents
    [25898] = { O, O, O },  -- Greater Blessing of Kings: raid, needs Blessing of Kings talent
    [25895] = { O, S, O },  -- Greater Blessing of Salvation: raid
    [25890] = { O, O, O },  -- Greater Blessing of Light: raid
    [25899] = { S, O, S },  -- Greater Blessing of Sanctuary: raid, needs talent

    -- Auras
    [465] = { O, B, O },    -- Devotion Aura: armor, tank default
    [7294] = { S, B, O },   -- Retribution Aura: AoE leveling for Prot, Ret uses Sanctity later
    [19746] = { O, S, S },  -- Concentration Aura: single rank, casting in melee
    [19876] = { O, O, O },  -- Shadow Resistance Aura: situational
    [19888] = { O, O, O },  -- Frost Resistance Aura: situational
    [19891] = { O, O, O },  -- Fire Resistance Aura: situational

    -- Damage and tanking
    [879] = { O, O, O },    -- Exorcism: undead/demons only
    [24275] = { S, O, B },  -- Hammer of Wrath: execute, strong for Ret
    [2812] = { S, O, O },   -- Holy Wrath: AoE vs undead/demons
    -- Forever: every Paladin learns Consecration at the trainer from level 20 (no talent, unlike Classic).
    [26573] = { O, B, B },  -- Consecration: Prot AoE threat, Ret AoE leveling, Holy only situational
    [20925] = { S, B, S },  -- Holy Shield (talent): Prot only
    [20473] = { B, S, S },  -- Holy Shock (talent): Holy only
    [25780] = { S, B, S },  -- Righteous Fury: tanking only

    -- Defensives and control
    [853] = { B, B, B },    -- Hammer of Justice: stun/interrupt, ranks add duration
    [498] = { O, O, O },    -- Divine Protection: replaced by Divine Shield later
    [642] = { B, B, B },    -- Divine Shield: life saver, ranks add duration
    [19752] = { O, S, S },  -- Divine Intervention: raid wipe protection
    [2878] = { O, O, O },   -- Turn Undead: niche (undead dungeons)
    [5502] = { S, S, S },   -- Sense Undead: tracking only

    -- Mount
    [13819] = { O, O, O },  -- Summon Warhorse: unsure how Forever sells it, compare with normal mount price
}
