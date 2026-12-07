local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- GearAdvisor: an independent (clean-room) upgrade advisor. Scores any item by stat weights for the
-- player's class (C_Item.GetItemStats) and compares it with the gear in that slot, so it can flag
-- upgrades with a green arrow on bag items (Marks.lua) and an upgrade line in tooltips (Tooltip.lua).
-- No foreign code or data is used; the stat weights (Data/Weights.lua) are our own, item stats come
-- live from the client. Nothing of Blizzard's is overwritten – only hooks and reads.

local L = ns.L

-- Forever has no global GetItemInfo (moved to C_Item.GetItemInfo); alias so all calls just work.
local GetItemInfo = C_Item and C_Item.GetItemInfo -- the global GetItemInfo is gone in Forever

local GearAdvisor = ns:RegisterModule("GearAdvisor", {
    defaults = {
        bags = true,          -- green arrow on better bag items
        tooltip = true,       -- upgrade line in item tooltips
        questRewards = true,  -- green arrow + delta on better quest-reward choices
        minUpgrade = 1,       -- percent an item must beat the equipped one by to count as an upgrade
        minimapButton = true, -- round button at the minimap edge that opens the window
        minimapAngle = 215,
        openWithCharacter = true, -- open alongside the character pane (the "C" key)
        onlySuitable = true,      -- skip gear you'd never wear: unlearnable weapons, lighter armour, off-stats
        slotArrows = true,        -- keep the slot pull-out arrows (list of alternatives) visible in the character pane
        seen = {},                -- [itemID] = { s = source, w = zone }: gear seen in Forever (quest/drop)
    },
    options = {
        { type = "header", label = "GearAdvisor_HeaderGeneral" },
        { type = "button", label = "GearAdvisor_BtnOpen", tooltip = "GearAdvisor_BtnOpenTip", func = function(m) m:ToggleView() end },
        { key = "openWithCharacter", label = "GearAdvisor_OptWithChar", tooltip = "GearAdvisor_OptWithCharTip" },
        { key = "bags", label = "GearAdvisor_OptBags", tooltip = "GearAdvisor_OptBagsTip" },
        { key = "tooltip", label = "GearAdvisor_OptTooltip", tooltip = "GearAdvisor_OptTooltipTip" },
        { key = "questRewards", label = "GearAdvisor_OptQuestRewards", tooltip = "GearAdvisor_OptQuestRewardsTip" },
        { key = "onlySuitable", label = "GearAdvisor_OptSuitable", tooltip = "GearAdvisor_OptSuitableTip" },
        { key = "slotArrows", label = "GearAdvisor_OptSlotArrows", tooltip = "GearAdvisor_OptSlotArrowsTip" },
        { key = "minimapButton", label = "GearAdvisor_OptMinimap", tooltip = "GearAdvisor_OptMinimapTip" },
        { type = "slider", key = "minUpgrade", label = "GearAdvisor_OptMinUpgrade", tooltip = "GearAdvisor_OptMinUpgradeTip",
            min = 0, max = 20, step = 1, format = "GearAdvisor_MinUpgradeFormat" },
        { type = "button", label = "GearAdvisor_BtnEquipBest", tooltip = "GearAdvisor_BtnEquipBestTip",
            func = function(m) m:EquipBestFromBags() end },
    },
})

-- Item level counts a little so higher-ilvl gear of similar stats wins and stat-less white items still
-- get ranked; stat weights dominate.
local ILVL_WEIGHT = 0.3
local NUM_EQUIP_SLOTS = 19

-- Which equipment slots an item type can go in (INVTYPE_* from GetItemInfoInstant -> slot names).
local INVTYPE_SLOTS = {
    INVTYPE_HEAD = { "HeadSlot" }, INVTYPE_NECK = { "NeckSlot" },
    INVTYPE_SHOULDER = { "ShoulderSlot" }, INVTYPE_CLOAK = { "BackSlot" },
    INVTYPE_CHEST = { "ChestSlot" }, INVTYPE_ROBE = { "ChestSlot" },
    INVTYPE_WRIST = { "WristSlot" }, INVTYPE_HAND = { "HandsSlot" },
    INVTYPE_WAIST = { "WaistSlot" }, INVTYPE_LEGS = { "LegsSlot" },
    INVTYPE_FEET = { "FeetSlot" },
    INVTYPE_FINGER = { "Finger0Slot", "Finger1Slot" },
    INVTYPE_TRINKET = { "Trinket0Slot", "Trinket1Slot" },
    INVTYPE_WEAPON = { "MainHandSlot", "SecondaryHandSlot" },
    INVTYPE_2HWEAPON = { "MainHandSlot" },
    INVTYPE_WEAPONMAINHAND = { "MainHandSlot" },
    INVTYPE_WEAPONOFFHAND = { "SecondaryHandSlot" },
    INVTYPE_SHIELD = { "SecondaryHandSlot" }, INVTYPE_HOLDABLE = { "SecondaryHandSlot" },
    INVTYPE_RANGED = { "RangedSlot" }, INVTYPE_RANGEDRIGHT = { "RangedSlot" },
    INVTYPE_THROWN = { "RangedSlot" }, INVTYPE_RELIC = { "RangedSlot" },
}

local slotIDCache = {}
local function SlotIDs(equipLoc)
    local names = equipLoc and INVTYPE_SLOTS[equipLoc]
    if not names then
        return nil
    end
    local ids = {}
    for _, name in ipairs(names) do
        local id = slotIDCache[name]
        if id == nil then
            id = (C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo
                and C_PaperDollInfo.GetInventorySlotInfo(name)) or false
            slotIDCache[name] = id
        end
        if id then
            ids[#ids + 1] = id
        end
    end
    return ids[1] and ids or nil
end

local MAIN_HAND, OFF_HAND = 16, 17

local function EquipLocOf(item)
    return item and C_Item.GetItemInfoInstant and select(4, C_Item.GetItemInfoInstant(item))
end

local function WearsTwoHander()
    local id = GetInventoryItemID and GetInventoryItemID("player", MAIN_HAND)
    return EquipLocOf(id) == "INVTYPE_2HWEAPON"
end

-- Slots the PLAYER can really use for this item, given the weapons worn now: no off-hand one-hander
-- without dual wield, no shield/off-hand next to a worn two-hander (that would read as a free slot).
local function PlayerSlotIDs(equipLoc)
    local slots = SlotIDs(equipLoc)
    if not slots then
        return nil
    end
    local twoHander = WearsTwoHander()
    local canDualWield = CanDualWield and CanDualWield()
    local out = {}
    for _, slotID in ipairs(slots) do
        local blocked = slotID == OFF_HAND
            and (twoHander or (equipLoc == "INVTYPE_WEAPON" and not canDualWield))
        if not blocked then
            out[#out + 1] = slotID
        end
    end
    return out[1] and out or nil
end

-- Which spec the player is in (dominant talent tree), via the Talents extension. Returns a spec key
-- (matches Data/Weights.lua SPEC_WEIGHTS and Data/BiS.lua spec tags) and the localized name, or nil.
local SPEC_KEYS = {
    WARRIOR = { "ARMS", "FURY", "PROTECTION" },
    PALADIN = { "HOLY", "PROTECTION", "RETRIBUTION" },
    HUNTER = { "BEASTMASTERY", "MARKSMANSHIP", "SURVIVAL" },
    ROGUE = { "ASSASSINATION", "COMBAT", "SUBTLETY" },
    PRIEST = { "DISCIPLINE", "HOLY", "SHADOW" },
    SHAMAN = { "ELEMENTAL", "ENHANCEMENT", "RESTORATION" },
    MAGE = { "ARCANE", "FIRE", "FROST" },
    WARLOCK = { "AFFLICTION", "DEMONOLOGY", "DESTRUCTION" },
    DRUID = { "BALANCE", "FERAL", "RESTORATION" },
}
function GearAdvisor:GetPlayerSpec()
    local _, class = UnitClass("player")
    local keys = class and SPEC_KEYS[class]
    local talents = ns:GetModule("Talents")
    if not (keys and talents and talents.GetSpec) then
        return nil
    end
    local index, name = talents:GetSpec()
    return (index and keys[index]) or nil, name
end

-- Evaluation target. With no override (evalClass nil) it is the logged-in player; the window can set a
-- different class/spec/level so you can judge gear for another character (e.g. craft cloth for your
-- warlock while on your mage) without logging over. Returns (classToken, specKey|nil, level).
function GearAdvisor:GetEvalContext()
    local class, spec = self.evalClass, self.evalSpec
    if not class then
        class = select(2, UnitClass("player"))
        spec = self:GetPlayerSpec()
    end
    local level = self.evalLevel or (UnitLevel and UnitLevel("player")) or 60
    return class, spec, level
end

-- True while judging for the logged-in character – only then is the equipped-gear comparison valid.
function GearAdvisor:EvalIsPlayer()
    if not self.evalClass then
        return true
    end
    local _, playerClass = UnitClass("player")
    return self.evalClass == playerClass
end

function GearAdvisor:SpecsForClass(class)
    return SPEC_KEYS[class]
end

function GearAdvisor:SetEvalTarget(class, spec, level)
    self.evalClass, self.evalSpec, self.evalLevel = class, spec, level
end

function GearAdvisor:ResetEval()
    self.evalClass, self.evalSpec, self.evalLevel = nil, nil, nil
end

-- Expanded stat weights for the evaluation target: { [ITEM_MOD_*_SHORT token] = weight }, or nil.
-- Spec-specific weights (SPEC_WEIGHTS) win over the class default (RAW_WEIGHTS); both from Data/Weights.lua.
function GearAdvisor:GetWeights()
    local class, spec = self:GetEvalContext()
    if not class then
        return nil
    end
    local cacheKey = class .. ":" .. (spec or "-")
    -- Scores depend on the active weights, so drop the per-link cache when the target changes.
    if cacheKey ~= self.lastWeightKey then
        self.lastWeightKey = cacheKey
        self.scoreCache = {}
        self.statFitCache = {}
    end
    self.expanded = self.expanded or {}
    if self.expanded[cacheKey] == nil then
        local raw = (spec and self.SPEC_WEIGHTS and self.SPEC_WEIGHTS[class] and self.SPEC_WEIGHTS[class][spec])
            or (self.RAW_WEIGHTS and self.RAW_WEIGHTS[class])
        local tokens = self.STAT_TOKENS
        if raw and tokens then
            local map = {}
            for shortKey, weight in pairs(raw) do
                if tokens[shortKey] then
                    map[tokens[shortKey]] = weight
                end
            end
            self.expanded[cacheKey] = map
        else
            self.expanded[cacheKey] = false
        end
    end
    return self.expanded[cacheKey] or nil
end

-- Weighted score of an item link, or nil if it cannot be scored. Cached per link once the item's data
-- is loaded (the score does not depend on equipped gear, only on the item and the class weights), so
-- the bag hook does not call GetItemStats on every repaint.
function GearAdvisor:Score(link, weights)
    weights = weights or self:GetWeights()
    if not (link and weights and C_Item and C_Item.GetItemStats) then
        return nil
    end
    self.scoreCache = self.scoreCache or {}
    local cached = self.scoreCache[link]
    if cached ~= nil then
        return cached
    end
    local score = 0
    local stats = C_Item.GetItemStats(link)
    if type(stats) == "table" then
        for token, value in pairs(stats) do
            local w = weights[token]
            if w and type(value) == "number" then
                score = score + value * w
            end
        end
    end
    local ilvl = C_Item.GetDetailedItemLevelInfo and C_Item.GetDetailedItemLevelInfo(link)
    if type(ilvl) == "number" then
        score = score + ilvl * ILVL_WEIGHT
    end
    -- Only cache once the item is loaded, so an early partial read is not frozen in.
    if GetItemInfo and GetItemInfo(link) then
        self.scoreCache[link] = score
    end
    return score
end

-- Compares an item with the gear in its slot. Returns (deltaPercent, isEmptySlot, candidateScore)
-- or nil if it is not equippable gear / no weights. deltaPercent is vs the weakest equipped item in
-- the item's slot group (replacing that one gives the biggest gain).
function GearAdvisor:CompareToEquipped(link)
    local weights = self:GetWeights()
    if not (weights and link and C_Item and C_Item.GetItemInfoInstant) then
        return nil
    end
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(link)
    local slots = PlayerSlotIDs(equipLoc)
    if not slots then
        return nil
    end
    if not self:IsSuitable(link) then
        return nil -- gear this character would never wear: no arrow, no tooltip line
    end
    local candidate = self:Score(link, weights)
    if not candidate then
        return nil
    end
    -- A two-hander replaces main hand AND off hand: compare against both together.
    if equipLoc == "INVTYPE_2HWEAPON" and not WearsTwoHander() then
        local main = GetInventoryItemLink("player", MAIN_HAND)
        local off = GetInventoryItemLink("player", OFF_HAND)
        if not (main or off) then
            return 100, true, candidate
        end
        local worn = (main and self:Score(main, weights) or 0) + (off and self:Score(off, weights) or 0)
        if worn <= 0 then
            return candidate > 0 and 100 or 0, false, candidate
        end
        return (candidate - worn) / worn * 100, false, candidate
    end
    -- Across the slot group (two slots for rings/trinkets/weapons): the weakest worn item is the one
    -- worth replacing. An empty slot only counts as a free upgrade when the item also beats that
    -- weakest worn item (otherwise it is worse than gear you already have of this type).
    local minEquipped, hasEmpty
    for _, slotID in ipairs(slots) do
        local equippedLink = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        if not equippedLink then
            hasEmpty = true
        else
            local s = self:Score(equippedLink, weights) or 0
            if not minEquipped or s < minEquipped then
                minEquipped = s
            end
        end
    end
    if not minEquipped then
        return 100, true, candidate -- no gear in the slot group at all
    end
    if hasEmpty and candidate > minEquipped then
        return 100, true, candidate -- a free slot and better than the weakest worn item
    end
    if minEquipped <= 0 then
        return candidate > 0 and 100 or 0, false, candidate
    end
    return (candidate - minEquipped) / minEquipped * 100, false, candidate
end

-- Compares an item with what is worn in ONE given slot (the character-pane flyout picks a slot, so a
-- ring is judged against that ring, not the weaker of the pair). Returns (deltaPercent, isEmptySlot)
-- or nil for unsuitable/unscorable items. A two-hander for the main hand counts the off hand too.
function GearAdvisor:CompareToSlot(link, slotID)
    local weights = self:GetWeights()
    if not (weights and link and slotID and self:IsSuitable(link)) then
        return nil
    end
    local candidate = self:Score(link, weights)
    if not candidate then
        return nil
    end
    local equipLoc = C_Item.GetItemInfoInstant and select(4, C_Item.GetItemInfoInstant(link))
    local worn = GetInventoryItemLink("player", slotID)
    local wornScore = worn and self:Score(worn, weights) or 0
    if equipLoc == "INVTYPE_2HWEAPON" and slotID == MAIN_HAND and not WearsTwoHander() then
        local off = GetInventoryItemLink("player", OFF_HAND)
        if off then
            worn = worn or off
            wornScore = wornScore + (self:Score(off, weights) or 0)
        end
    end
    if not worn then
        return 100, true
    end
    if wornScore <= 0 then
        return candidate > 0 and 100 or 0, false
    end
    return (candidate - wornScore) / wornScore * 100, false
end

-- True if the item is an upgrade worth flagging (respects the minUpgrade option).
function GearAdvisor:IsUpgrade(link)
    local delta, isEmpty = self:CompareToEquipped(link)
    if delta == nil then
        return false
    end
    return isEmpty or delta >= (self.db.minUpgrade or 1)
end

-- Highest armour weight (1 Cloth … 4 Plate) a class can equip at the given level (Classic proficiency:
-- mail at 40 for hunter/shaman, plate at 40 for warrior/paladin). Lighter weights are always wearable.
local function MaxArmorWeight(class, level)
    if class == "MAGE" or class == "PRIEST" or class == "WARLOCK" then return 1 end
    if class == "ROGUE" or class == "DRUID" or class == "DEMONHUNTER" or class == "MONK" then return 2 end
    if class == "HUNTER" or class == "SHAMAN" then return (level or 0) >= 40 and 3 or 2 end
    if class == "WARRIOR" or class == "PALADIN" then return (level or 0) >= 40 and 4 or 3 end
    if class == "DEATHKNIGHT" then return 4 end
    return 4 -- unknown class: don't restrict
end

-- True if the player's class can wear this item's armour weight / shield at the current level. For
-- non-armour (weapons, rings, trinkets, cloaks) it always returns true – only weighted armour (Cloth..
-- Plate) and shields are gated. Independent of the tooltip, which Forever doesn't colour reliably.
function GearAdvisor:CanUseArmor(item)
    if not (item and C_Item and C_Item.GetItemInfoInstant) then
        return true
    end
    local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(item)
    if classID ~= 4 or not subClassID then -- not LE_ITEM_CLASS_ARMOR (weapons etc.)
        return true
    end
    local class, _, level = self:GetEvalContext() -- target class/level (may be an alt, not the player)
    if subClassID >= 1 and subClassID <= 4 then -- Cloth(1) Leather(2) Mail(3) Plate(4)
        return subClassID <= MaxArmorWeight(class, level)
    elseif subClassID == 6 then -- shield
        return class == "WARRIOR" or class == "PALADIN" or class == "SHAMAN"
    end
    return true -- misc armour (rings/trinkets/necks/off-hand frills): not weight-gated
end

-- Weapon types a class can learn (Enum.ItemWeaponSubclass; Classic proficiencies, ungeprüft for Forever).
-- 0 Axe1H 1 Axe2H 2 Bow 3 Gun 4 Mace1H 5 Mace2H 6 Polearm 7 Sword1H 8 Sword2H 10 Staff 13 Fist
-- 15 Dagger 16 Thrown 18 Crossbow 19 Wand. Generic (14) and fishing poles (20) are open to everyone.
local function SkillSet(...)
    local t = { [14] = true, [20] = true }
    for i = 1, select("#", ...) do
        t[select(i, ...)] = true
    end
    return t
end
local WEAPON_SKILLS = {
    WARRIOR = SkillSet(0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18),
    PALADIN = SkillSet(0, 1, 4, 5, 6, 7, 8),
    HUNTER = SkillSet(0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18),
    ROGUE = SkillSet(2, 3, 4, 7, 13, 15, 16, 18),
    PRIEST = SkillSet(4, 10, 15, 19),
    SHAMAN = SkillSet(0, 1, 4, 5, 10, 13, 15),
    MAGE = SkillSet(7, 10, 15, 19),
    WARLOCK = SkillSet(7, 10, 15, 19),
    DRUID = SkillSet(4, 5, 10, 13, 15),
}

-- Stats that make up an item's stat budget (stamina and armour help everyone, so they don't count).
local BUDGET_KEYS = { "str", "agi", "int", "spi", "sp", "ap", "mp5", "crit", "hit", "haste",
    "defense", "dodge", "parry", "block" }
local USEFUL_WEIGHT = 0.3

-- False when most of the item's stat budget goes into stats the eval spec doesn't use (an Int/Spirit
-- item for a Retribution paladin): at least a third must be useful. Items without such stats pass.
function GearAdvisor:HasUsefulStats(item, weights)
    if not (item and weights and self.STAT_TOKENS and C_Item and C_Item.GetItemStats) then
        return true
    end
    local key = type(item) == "number" and ("item:" .. item) or item
    self.statFitCache = self.statFitCache or {}
    local cached = self.statFitCache[key]
    if cached ~= nil then
        return cached
    end
    local stats = C_Item.GetItemStats(key)
    if type(stats) ~= "table" then
        return true
    end
    local total, useful = 0, 0
    for _, short in ipairs(BUDGET_KEYS) do
        local token = self.STAT_TOKENS[short]
        local v = token and stats[token]
        if type(v) == "number" and v > 0 then
            total = total + v
            if (weights[token] or 0) >= USEFUL_WEIGHT then
                useful = useful + v
            end
        end
    end
    local fits = total == 0 or useful * 3 >= total
    if total > 0 then -- stats are loaded: safe to remember (the cache resets with the weights)
        self.statFitCache[key] = fits
    end
    return fits
end

-- True if this is gear the eval target would actually wear. The hard armour check always applies; with
-- the onlySuitable option (default on) it also drops weapons the class can't learn, armour lighter than
-- its best type (cloaks excepted) and items whose stats are mostly wasted on this spec.
function GearAdvisor:IsSuitable(item)
    if not self:CanUseArmor(item) then
        return false
    end
    if self.db.onlySuitable == false or not (item and C_Item and C_Item.GetItemInfoInstant) then
        return true
    end
    local _, _, _, equipLoc, _, classID, subClassID = C_Item.GetItemInfoInstant(item)
    local class, _, level = self:GetEvalContext()
    local skills = class and WEAPON_SKILLS[class]
    if classID == 2 and subClassID and skills and not skills[subClassID] then
        return false
    end
    if classID == 4 and subClassID and subClassID >= 1 and subClassID <= 4 and equipLoc ~= "INVTYPE_CLOAK"
        and subClassID < MaxArmorWeight(class, level) then
        return false
    end
    return self:HasUsefulStats(item, self:GetWeights())
end

-- True if the player can actually equip this bag item now. First an armour-proficiency check (a cloth
-- class must not be told a leather drop is an upgrade), then required level, then the tooltip's red
-- "requirement" lines. Falls back to usable when the tooltip API is unavailable, so it never over-hides.
function GearAdvisor:IsUsable(bag, slot, link)
    if link and not self:IsSuitable(link) then
        return false
    end
    local minLevel = link and select(5, GetItemInfo(link))
    if minLevel and UnitLevel and minLevel > UnitLevel("player") then
        return false
    end
    if not (C_TooltipInfo and C_TooltipInfo.GetBagItem and bag and slot) then
        return true
    end
    local data = C_TooltipInfo.GetBagItem(bag, slot)
    if not (data and data.lines) then
        return true
    end
    if TooltipUtil and TooltipUtil.SurfaceArgs then
        TooltipUtil.SurfaceArgs(data)
    end
    for _, line in ipairs(data.lines) do
        if TooltipUtil and TooltipUtil.SurfaceArgs then
            TooltipUtil.SurfaceArgs(line)
        end
        local color = line.leftColor
        local r, g, b
        if color then
            if color.GetRGB then
                r, g, b = color:GetRGB()
            else
                r, g, b = color.r, color.g, color.b
            end
        end
        if r and r > 0.9 and g < 0.2 and b < 0.2 then
            return false -- a red "you can't use this" line
        end
    end
    return true
end

-- Best bag items to equip, one per slot. Returns { [slotID] = { link, name, quality, icon, score, delta } }.
-- Paired slots (two rings/trinkets, main/off hand) get different items: candidates are assigned greedily,
-- strongest first, each bag item into its biggest-gain free slot and used only once. Never replaces a
-- stronger worn item with a weaker one.
function GearAdvisor:ScanBagUpgrades()
    local best = {}
    local weights = self:GetWeights()
    if not (weights and C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemLink
        and C_Item.GetItemInfoInstant) then
        return best
    end
    local equippedScore = {}
    local function EquippedScore(slotID)
        local cached = equippedScore[slotID]
        if cached == nil then
            local link = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
            cached = (link and self:Score(link, weights)) or 0
            equippedScore[slotID] = cached
        end
        return cached
    end

    -- Collect bag items that beat at least one of their slots.
    local candidates = {}
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        local num = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, num do
            local link = C_Container.GetContainerItemLink(bag, slot)
            if link then
                local _, _, _, equipLoc, icon = C_Item.GetItemInfoInstant(link)
                local slots = PlayerSlotIDs(equipLoc)
                local score = slots and self:Score(link, weights)
                if slots and score then
                    local isTwoHander = equipLoc == "INVTYPE_2HWEAPON"
                    local beats = false
                    for _, slotID in ipairs(slots) do
                        -- A two-hander has to beat main hand + off hand together.
                        local worn = EquippedScore(slotID)
                            + ((isTwoHander and slotID == MAIN_HAND) and EquippedScore(OFF_HAND) or 0)
                        if score > worn then
                            beats = true
                            break
                        end
                    end
                    if beats and self:IsUsable(bag, slot, link) then
                        local name, _, quality = GetItemInfo(link)
                        candidates[#candidates + 1] = {
                            link = link, name = name or link, quality = quality, icon = icon,
                            score = score, slots = slots, isTwoHander = isTwoHander,
                        }
                    end
                end
            end
        end
    end

    -- Assign strongest first, each into its biggest-gain still-free slot, each link only once.
    table.sort(candidates, function(a, b) return a.score > b.score end)
    local usedLink = {}
    -- blockedSlot: a picked two-hander blocks the off hand, a picked off-hand item blocks two-handers.
    local blockedSlot, offHandPicked = {}, false
    for _, cand in ipairs(candidates) do
        if not usedLink[cand.link] and not (cand.isTwoHander and offHandPicked) then
            local targetSlot, targetEq
            for _, slotID in ipairs(cand.slots) do
                local eq = EquippedScore(slotID)
                if cand.isTwoHander and slotID == MAIN_HAND then
                    eq = eq + EquippedScore(OFF_HAND)
                end
                if not best[slotID] and not blockedSlot[slotID] and cand.score > eq
                    and (targetSlot == nil or eq < targetEq) then
                    targetSlot, targetEq = slotID, eq
                end
            end
            if targetSlot then
                usedLink[cand.link] = true
                if cand.isTwoHander then
                    blockedSlot[OFF_HAND] = true
                elseif targetSlot == OFF_HAND then
                    offHandPicked = true
                end
                best[targetSlot] = {
                    link = cand.link, name = cand.name, quality = cand.quality, icon = cand.icon,
                    score = cand.score,
                    delta = targetEq > 0 and (cand.score - targetEq) / targetEq * 100 or 100,
                }
            end
        end
    end
    return best
end

-- Overall gear-quality progress for the top bar: a weighted average over the 17 gear slots (empty slots
-- count against you, so the bar is low early and rises as you upgrade). Returns the fraction 0..1 plus
-- the average item quality of the filled slots (for colouring the bar white → green → blue → purple).
local QUALITY_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local QUALITY_VALUE = { [0] = 0.1, [1] = 0.25, [2] = 0.5, [3] = 0.75, [4] = 1.0, [5] = 1.0, [6] = 1.0, [7] = 1.0 }
function GearAdvisor:GetQualityProgress()
    local total, sum, filled, qsum = #QUALITY_SLOTS, 0, 0, 0
    for _, slotID in ipairs(QUALITY_SLOTS) do
        local itemID = GetInventoryItemID and GetInventoryItemID("player", slotID)
        local quality = itemID and select(3, GetItemInfo(itemID))
        if quality then
            sum = sum + (QUALITY_VALUE[quality] or 0.25)
            filled = filled + 1
            qsum = qsum + quality
        end
    end
    local avgQuality = filled > 0 and math.floor(qsum / filled + 0.5) or 0
    return sum / total, avgQuality
end

-- Total weighted score of all worn gear (a rough "gear score"), or nil without weights.
function GearAdvisor:GetGearScore()
    local weights = self:GetWeights()
    if not weights then
        return nil
    end
    local total = 0
    for slotID = 1, NUM_EQUIP_SLOTS do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slotID)
        if link then
            total = total + (self:Score(link, weights) or 0)
        end
    end
    return total
end

-- True if an item's equip location fits the given inventory slot name (handles 2H/weapon/shield/off-hand).
local function ItemFitsSlot(itemLoc, slotName)
    local names = INVTYPE_SLOTS[itemLoc]
    if not names then
        return false
    end
    for _, n in ipairs(names) do
        if n == slotName then
            return true
        end
    end
    return false
end

-- Public wrapper so Data/BiS.lua can slot its hand entries exactly like discovered items (2H only on the
-- main hand, shields/off-hands only on the off hand, rings/trinkets on either of their two slots).
function GearAdvisor:ItemFitsSlot(itemLoc, slotName)
    return ItemFitsSlot(itemLoc, slotName)
end

-- Cached slot -> candidate list built once from the shared ItemDB (ns:ForEachItem) and rebuilt when the
-- DB grows. Grey/white junk is dropped here; per-query scoring/level/armour filtering is done below so
-- the same index serves any eval target.
function GearAdvisor:SlotIndex()
    -- Keyed on the ItemDB version (bumped on new items and late name fills): no full DB walk per call.
    local count = (ns.GetItemDBVersion and ns:GetItemDBVersion()) or 0
    if self._slotIndex and self._slotIndexCount == count then
        return self._slotIndex
    end
    local idx = {}
    if ns.ForEachItem then
        ns:ForEachItem(function(itemID, e)
            local names = e.loc and INVTYPE_SLOTS[e.loc]
            if names and (not e.q or e.q >= 2) then
                for _, slotName in ipairs(names) do
                    idx[slotName] = idx[slotName] or {}
                    idx[slotName][#idx[slotName] + 1] = { id = itemID, e = e }
                end
            end
        end)
    end
    self._slotIndex = idx
    self._slotIndexCount = count
    return idx
end

-- "Quest: <title>" for a seeded quest reward (Core/QuestRewardSeed.lua). Titles of quests the client has
-- not cached yet come back nil: ask for them once and fall back to the quest ID for now.
local requestedQuests = {}
local function QuestRewardText(questID)
    local title = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(questID)
    if (title == nil or ns:IsSecret(title)) and not requestedQuests[questID]
        and C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        requestedQuests[questID] = true
        C_QuestLog.RequestLoadQuestByID(questID)
    end
    if title == nil or ns:IsSecret(title) then
        title = "#" .. questID
    end
    return L["GearAdvisor_QuestReward"]:format(title)
end

-- Gear candidates for a slot from the shared ItemDB (items you've actually seen – worn, bags, vendors,
-- tooltips, loot, journal). Scored by the eval target's weights; no guessed/copied data. Top `limit`.
function GearAdvisor:GetDiscoveredCandidates(slotName, level, limit)
    if not self:GetWeights() then
        return {}
    end
    local out = {}
    local list = self:SlotIndex()[slotName]
    if list then
        for _, it in ipairs(list) do
            local e = it.e
            if self:IsSuitable(it.id) and (not e.q or e.q >= 2) and not (level and e.ml and e.ml > level) then
                local score = self:Score("item:" .. it.id)
                if score then
                    local source, where = e.s or "drop", e.z
                    local questID = not where and ns.GetQuestForRewardItem and ns:GetQuestForRewardItem(it.id)
                    if questID then
                        source, where = "quest", QuestRewardText(questID)
                    end
                    out[#out + 1] = { itemID = it.id, name = e.n, score = score, source = source, where = where }
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.score > b.score end)
    limit = limit or 5
    local top = {}
    for i = 1, math.min(#out, limit) do
        top[i] = out[i]
    end
    return top
end

-- Resolve a curated hand-target's NAME to a real itemID we have actually seen (db.seen + Journal loot –
-- our own scan data). Lets a by-name BiS target become the real item (icon + score) once encountered.
-- The index is cached and dropped whenever new items/info arrive (RecordItem / OnGearChanged).
function GearAdvisor:ResolveItemByName(name)
    if not name or name == "" then
        return nil
    end
    local count = (ns.GetItemDBVersion and ns:GetItemDBVersion()) or 0
    if not self._nameIndex or self._nameIndexCount ~= count then
        local idx = {}
        if ns.ForEachItem then
            ns:ForEachItem(function(itemID, e)
                if e.n then
                    idx[e.n:lower()] = itemID
                end
            end)
        end
        self._nameIndex = idx
        self._nameIndexCount = count
    end
    return self._nameIndex[name:lower()]
end

-- Funnels an item the player saw (loot, quest reward) into the shared base ItemDB (ns:RecordItem does the
-- storage, dedup and async name resolve). Worn/bag/vendor/tooltip items are captured by the base itself.
function GearAdvisor:RecordItem(link, source)
    if link and ns.RecordItem then
        ns:RecordItem(link, source)
    end
end

-- One-time: fold legacy data (the old per-module db.seen and the Journal's recorded loot) into the shared
-- ItemDB so nothing collected before the migration is lost.
function GearAdvisor:MigrateToItemDB()
    if not ns.RecordItem then
        return
    end
    for itemID, info in pairs(self.db.seen or {}) do
        ns:RecordItem(itemID, info.s or "drop", info.w)
    end
    local journal = ns:GetModule("Journal")
    if journal and journal.ForEachRecordedLoot then
        journal:ForEachRecordedLoot(function(itemID, dungeonName)
            ns:RecordItem(itemID, "dungeon", dungeonName)
        end)
    end
end

local function OnLootReady(self)
    if not (GetNumLootItems and GetLootSlotLink) then
        return
    end
    for slot = 1, GetNumLootItems() do
        self:RecordItem(GetLootSlotLink(slot), "drop")
    end
end

local function OnQuestRewards(self)
    if not (GetNumQuestChoices and GetQuestItemLink) then
        return
    end
    for i = 1, GetNumQuestChoices() do
        self:RecordItem(GetQuestItemLink("choice", i), "quest")
    end
end

-- Bind-on-equip items open a confirmation popup (EQUIP_BIND_CONFIRM -> StaticPopup "EQUIP_BIND*",
-- Blizzard_Game/*/EventImplementation.lua). Only one such popup exists at a time, so equipping everything
-- at once lost all but the last confirmation. Items are therefore equipped one after another, waiting
-- while a bind popup is open (the player accepts or cancels it).
local BIND_POPUPS = { "EQUIP_BIND", "EQUIP_BIND_TRADEABLE", "EQUIP_BIND_REFUNDABLE" }
local EQUIP_STEP = 0.4      -- seconds between equips / popup checks
local POPUP_TIMEOUT = 60    -- give up waiting for an unanswered popup after this long
local equipRun

local function BindPopupOpen()
    if not StaticPopup_Visible then
        return false
    end
    for _, which in ipairs(BIND_POPUPS) do
        if StaticPopup_Visible(which) then
            return true
        end
    end
    return false
end

local function FinishEquip(self, run)
    equipRun = nil
    ns:Print(run.count > 0 and L["GearAdvisor_Equipped"] or L["GearAdvisor_NothingBetter"], run.count)
    if self.RefreshView then
        self:RefreshView()
    end
end

local function EquipStep(self, run, waited)
    if equipRun ~= run then
        return
    end
    if not self.enabled then
        equipRun = nil -- module switched off mid-run
        return
    end
    if BindPopupOpen() and waited < POPUP_TIMEOUT then
        C_Timer.After(EQUIP_STEP, function() ns:SafeCall(EquipStep, self, run, waited + EQUIP_STEP) end)
        return
    end
    local nextItem = table.remove(run.queue, 1)
    if not nextItem or InCombatLockdown() then
        FinishEquip(self, run)
        return
    end
    C_Item.EquipItemByName(nextItem.link, nextItem.slotID)
    run.count = run.count + 1
    C_Timer.After(EQUIP_STEP, function() ns:SafeCall(EquipStep, self, run, 0) end)
end

-- Equips the best-scoring bag item in each slot (best effort, out of combat only).
function GearAdvisor:EquipBestFromBags()
    if equipRun then
        return -- a run is still going (e.g. waiting on a bind confirmation)
    end
    if InCombatLockdown() then
        ns:Print(L["GearAdvisor_NoCombat"])
        return
    end
    if not self:EvalIsPlayer() then
        ns:Print(L["GearAdvisor_EquipNotYou"])
        return -- judging for an alt: can't equip its gear on the current character
    end
    if not self:GetWeights() then
        ns:Print(L["GearAdvisor_NoWeights"])
        return
    end
    local best = self:ScanBagUpgrades()
    local orderedSlots = {}
    for slotID in pairs(best) do
        orderedSlots[#orderedSlots + 1] = slotID
    end
    table.sort(orderedSlots)
    local run, used = { queue = {}, count = 0 }, {}
    for _, slotID in ipairs(orderedSlots) do
        local info = best[slotID]
        if not used[info.link] then
            used[info.link] = true
            run.queue[#run.queue + 1] = { link = info.link, slotID = slotID }
        end
    end
    if #run.queue == 0 or not (C_Item.EquipItemByName and C_Timer and C_Timer.After) then
        FinishEquip(self, run)
        return
    end
    equipRun = run
    EquipStep(self, run, 0)
end

local refreshPending
local function OnGearChanged(self, event, _itemID, success)
    -- An item the server could not resolve would otherwise re-trigger refreshes forever.
    if event == "GET_ITEM_INFO_RECEIVED" and success == false then
        return
    end
    -- Gear or bags changed: our arrows, the open window and any shown tooltip comparison are now stale.
    -- (The shared ItemDB captures worn/bag items itself; the slot/name indexes rebuild on its count.)
    -- Debounced: a burst of GET_ITEM_INFO_RECEIVED (e.g. the ItemDB seed warm or an AH scan can fire
    -- hundreds at once) collapses into a single refresh instead of one per item.
    if refreshPending then
        return
    end
    refreshPending = true
    local function run()
        refreshPending = nil
        if self.RefreshMarks then
            ns:SafeCall(self.RefreshMarks, self)
        end
        if self.RefreshView then
            ns:SafeCall(self.RefreshView, self)
        end
        if self.RefreshQuestRewards then
            ns:SafeCall(self.RefreshQuestRewards, self)
        end
    end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.2, run)
    else
        run()
    end
end

function GearAdvisor:OnInitialize()
    ns:RegisterSlashCommand("gear", function() self:ToggleView() end)
end

function GearAdvisor:OnEnable()
    self:MigrateToItemDB() -- fold legacy db.seen + Journal loot into the shared ItemDB (one-time, idempotent)
    if self.InstallMarks then
        self:InstallMarks()
    end
    if self.InstallSlotArrows then
        self:InstallSlotArrows()
    end
    if self.InstallFlyoutMarks then
        self:InstallFlyoutMarks()
    end
    if self.InstallTooltip then
        self:InstallTooltip()
    end
    if self.InstallQuestRewards then
        self:InstallQuestRewards()
    end
    ns:RegisterEvent("PLAYER_EQUIPMENT_CHANGED", self, OnGearChanged)
    -- Item data arriving late (GetItemStats was partial): re-evaluate the bag arrows.
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", self, OnGearChanged)
    -- Items moving in/out of bags change which upgrades exist.
    ns:RegisterEvent("BAG_UPDATE_DELAYED", self, OnGearChanged)
    -- Learn gear from what Forever actually shows us: loot drops and quest-reward choices.
    ns:RegisterEvent("LOOT_READY", self, OnLootReady)
    ns:RegisterEvent("QUEST_COMPLETE", self, OnQuestRewards)
    ns:RegisterEvent("QUEST_DETAIL", self, OnQuestRewards)
    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
    if self.HookCharacter then
        self:HookCharacter()
    end
    if self.RefreshMarks then
        self:RefreshMarks()
    end
end

function GearAdvisor:OnDisable()
    if self.UpdateSlotArrows then
        self:UpdateSlotArrows()
    end
    if self.RefreshMarks then
        self:RefreshMarks()
    end
    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
    if self.HideView then
        self:HideView()
    end
end

function GearAdvisor:OnOptionChanged()
    if self.UpdateSlotArrows then
        self:UpdateSlotArrows()
    end
    if self.RefreshMarks then
        self:RefreshMarks()
    end
    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
    if self.RefreshView then
        self:RefreshView()
    end
    if self.RefreshQuestRewards then
        self:RefreshQuestRewards()
    end
end
