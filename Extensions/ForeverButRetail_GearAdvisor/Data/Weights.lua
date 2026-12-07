local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Our own stat weights per class, tuned for levelling (primary stat and stamina lead; the main
-- offensive rating and spell/attack power follow). Not copied from anywhere. GearAdvisor expands the
-- short keys below into the ITEM_MOD_*_SHORT tokens that C_Item.GetItemStats returns.

local GearAdvisor = ns:GetModule("GearAdvisor")

-- Short key -> the literal key string C_Item.GetItemStats uses in its result table.
GearAdvisor.STAT_TOKENS = {
    str = "ITEM_MOD_STRENGTH_SHORT",
    agi = "ITEM_MOD_AGILITY_SHORT",
    int = "ITEM_MOD_INTELLECT_SHORT",
    sta = "ITEM_MOD_STAMINA_SHORT",
    spi = "ITEM_MOD_SPIRIT_SHORT",
    crit = "ITEM_MOD_CRIT_RATING_SHORT",
    haste = "ITEM_MOD_HASTE_RATING_SHORT",
    hit = "ITEM_MOD_HIT_RATING_SHORT",
    ap = "ITEM_MOD_ATTACK_POWER_SHORT",
    sp = "ITEM_MOD_SPELL_POWER_SHORT",
    mp5 = "ITEM_MOD_MANA_REGENERATION_SHORT",
    dodge = "ITEM_MOD_DODGE_RATING_SHORT",
    parry = "ITEM_MOD_PARRY_RATING_SHORT",
    defense = "ITEM_MOD_DEFENSE_SKILL_RATING_SHORT",
    block = "ITEM_MOD_BLOCK_RATING_SHORT",
    armor = "RESISTANCE0_NAME",
}

GearAdvisor.RAW_WEIGHTS = {
    WARRIOR = { str = 1.0, sta = 0.6, agi = 0.5, crit = 0.4, hit = 0.5, ap = 0.5, haste = 0.3,
        defense = 0.3, dodge = 0.2, parry = 0.2, block = 0.1, armor = 0.05 },
    PALADIN = { str = 1.0, sta = 0.6, int = 0.3, crit = 0.4, hit = 0.4, ap = 0.5, sp = 0.3, haste = 0.3,
        defense = 0.3, armor = 0.05 },
    HUNTER = { agi = 1.0, sta = 0.5, int = 0.2, crit = 0.5, hit = 0.5, ap = 0.6, haste = 0.4, armor = 0.03 },
    ROGUE = { agi = 1.0, sta = 0.5, str = 0.4, crit = 0.5, hit = 0.5, ap = 0.6, haste = 0.4, armor = 0.03 },
    PRIEST = { int = 1.0, sta = 0.5, spi = 0.6, sp = 0.8, crit = 0.4, hit = 0.4, haste = 0.4, mp5 = 0.4, armor = 0.02 },
    MAGE = { int = 1.0, sta = 0.5, spi = 0.4, sp = 0.8, crit = 0.4, hit = 0.4, haste = 0.4, armor = 0.02 },
    WARLOCK = { int = 1.0, sta = 0.6, spi = 0.3, sp = 0.8, crit = 0.4, hit = 0.4, haste = 0.4, armor = 0.02 },
    SHAMAN = { int = 0.8, agi = 0.5, str = 0.3, sta = 0.5, sp = 0.6, ap = 0.4, crit = 0.4, hit = 0.4,
        haste = 0.4, mp5 = 0.3, armor = 0.03 },
    DRUID = { agi = 0.7, int = 0.6, sta = 0.5, str = 0.3, spi = 0.3, sp = 0.5, ap = 0.4, crit = 0.4,
        hit = 0.4, haste = 0.4, armor = 0.03 },
}

-- Per-spec overrides (dominant talent tree via the Talents extension). These win over the class default
-- above, so e.g. a Protection warrior scores stamina/defence high and a DPS warrior strength/crit.
-- Add more classes over time; a class/spec without an override uses the class default.
-- Role shorthand used below (just for reading – not referenced in code):
--   tank  = sta/defense/dodge/parry/block/armor lead
--   heal  = int/sp(healing)/spirit/mp5 lead
--   mdps  = agi or str + ap/crit/hit lead
--   cdps  = int/sp(spell)/crit/hit/haste lead
-- Spec keys MUST match Core SPEC_KEYS order (dominant talent-tree index). All ungeprüft – tune in game.
GearAdvisor.SPEC_WEIGHTS = {
    WARRIOR = {
        ARMS       = { str = 1.0, crit = 0.5, hit = 0.6, ap = 0.5, sta = 0.4, haste = 0.3, armor = 0.03 },
        FURY       = { str = 1.0, crit = 0.5, hit = 0.6, ap = 0.5, sta = 0.4, haste = 0.3, armor = 0.03 },
        PROTECTION = { sta = 1.0, defense = 0.8, dodge = 0.6, parry = 0.6, block = 0.5, armor = 0.3,
            str = 0.4, hit = 0.3, agi = 0.3 },
    },
    PALADIN = {
        HOLY        = { int = 1.0, sp = 0.9, spi = 0.5, mp5 = 0.5, sta = 0.4, crit = 0.3, haste = 0.3, armor = 0.03 },
        PROTECTION  = { sta = 1.0, defense = 0.8, dodge = 0.5, parry = 0.5, block = 0.5, armor = 0.3,
            str = 0.5, int = 0.3, sp = 0.3, hit = 0.3 },
        RETRIBUTION = { str = 1.0, crit = 0.5, hit = 0.6, ap = 0.5, sta = 0.4, haste = 0.3, int = 0.2, armor = 0.03 },
    },
    HUNTER = {
        BEASTMASTERY = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.5, sta = 0.4, haste = 0.4, int = 0.2, armor = 0.03 },
        MARKSMANSHIP = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.6, sta = 0.3, haste = 0.4, int = 0.2, armor = 0.03 },
        SURVIVAL     = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.5, sta = 0.5, haste = 0.4, int = 0.2, armor = 0.03 },
    },
    ROGUE = {
        ASSASSINATION = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.6, sta = 0.4, haste = 0.4, str = 0.3, armor = 0.03 },
        COMBAT        = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.6, sta = 0.4, haste = 0.5, str = 0.3, armor = 0.03 },
        SUBTLETY      = { agi = 1.0, ap = 0.6, crit = 0.5, hit = 0.6, sta = 0.5, haste = 0.4, str = 0.3, armor = 0.03 },
    },
    PRIEST = {
        DISCIPLINE = { int = 1.0, sp = 0.9, spi = 0.5, mp5 = 0.5, sta = 0.4, crit = 0.3, haste = 0.3, armor = 0.02 },
        HOLY       = { int = 1.0, sp = 0.9, spi = 0.6, mp5 = 0.5, sta = 0.4, crit = 0.3, haste = 0.3, armor = 0.02 },
        SHADOW     = { int = 1.0, sp = 0.9, crit = 0.5, hit = 0.5, haste = 0.4, sta = 0.4, spi = 0.3, armor = 0.02 },
    },
    SHAMAN = {
        ELEMENTAL   = { int = 1.0, sp = 0.9, crit = 0.5, hit = 0.5, haste = 0.4, sta = 0.4, mp5 = 0.3, armor = 0.03 },
        ENHANCEMENT = { agi = 1.0, ap = 0.6, str = 0.5, crit = 0.5, hit = 0.6, haste = 0.5, sta = 0.4, int = 0.3, armor = 0.03 },
        RESTORATION = { int = 1.0, sp = 0.9, spi = 0.5, mp5 = 0.5, sta = 0.4, crit = 0.3, haste = 0.3, armor = 0.03 },
    },
    MAGE = {
        ARCANE = { int = 1.0, sp = 0.9, crit = 0.5, hit = 0.5, haste = 0.4, sta = 0.4, spi = 0.3, armor = 0.02 },
        FIRE   = { int = 1.0, sp = 0.9, crit = 0.6, hit = 0.5, haste = 0.4, sta = 0.4, spi = 0.3, armor = 0.02 },
        FROST  = { int = 1.0, sp = 0.9, crit = 0.5, hit = 0.6, haste = 0.4, sta = 0.4, spi = 0.3, armor = 0.02 },
    },
    WARLOCK = {
        AFFLICTION  = { int = 1.0, sp = 0.9, sta = 0.6, crit = 0.5, hit = 0.6, haste = 0.4, spi = 0.2, armor = 0.02 },
        DEMONOLOGY  = { int = 1.0, sp = 0.9, sta = 0.7, crit = 0.5, hit = 0.5, haste = 0.4, spi = 0.2, armor = 0.02 },
        DESTRUCTION = { int = 1.0, sp = 0.9, sta = 0.6, crit = 0.6, hit = 0.5, haste = 0.4, spi = 0.2, armor = 0.02 },
    },
    DRUID = {
        BALANCE     = { int = 1.0, sp = 0.9, crit = 0.5, hit = 0.5, haste = 0.4, sta = 0.4, spi = 0.3, armor = 0.03 },
        -- Feral covers cat (dps) and bear (tank) while levelling – blend agi/ap with stamina/armour.
        FERAL       = { agi = 1.0, sta = 0.6, ap = 0.6, str = 0.5, crit = 0.5, hit = 0.5, haste = 0.4,
            dodge = 0.2, armor = 0.1 },
        RESTORATION = { int = 1.0, sp = 0.9, spi = 0.6, mp5 = 0.5, sta = 0.4, crit = 0.3, haste = 0.3, armor = 0.03 },
    },
}
