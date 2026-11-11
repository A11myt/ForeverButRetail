local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- One Adventure Guide line in the unit tooltip of a known dungeon boss: dungeon, kills and how much
-- of its loot table has been seen (Blizzard_SharedXMLGame TooltipDataProcessor, post call).

local L = ns.L
local Journal = ns:GetModule("Journal")
local Data = ns.JournalData

local LINE_COLOR = { 0.4, 0.8, 1 }
local installed = false

-- Boss by NPC ID only: names alone would also match trash with the same name in other places.
local function FindBossForUnit(unit)
    if UnitIsPlayer(unit) then
        return nil
    end
    local guid = UnitGUID(unit)
    if not guid or ns:IsSecret(guid) then
        return nil
    end
    local npcID = Journal:GetNpcID(guid)
    if not npcID then
        return nil
    end
    return Data:FindBoss(Data.dungeons, npcID, nil)
end

local function CountSeen(items)
    local seen = 0
    for _, item in ipairs(items) do
        if (item.count or 0) > 0 then
            seen = seen + 1
        end
    end
    return seen
end

local function AddBossLine(tooltip)
    if tooltip ~= GameTooltip or not (Journal.enabled and Journal.db.bossTooltip) then
        return
    end
    local ok, _, unit = pcall(tooltip.GetUnit, tooltip)
    if not ok or not unit or ns:IsSecret(unit) then
        return
    end
    local dungeon, boss = FindBossForUnit(unit)
    if not (dungeon and boss) then
        return
    end
    local items = Journal:GetBossLoot(dungeon.key, boss.key)
    tooltip:AddLine(L["Journal_TooltipBoss"]:format(Data:Localize(dungeon.name), Journal:GetBossKills(dungeon.key, boss.key),
        CountSeen(items), #items), LINE_COLOR[1], LINE_COLOR[2], LINE_COLOR[3])
end

function Journal:EnableBossTooltip()
    if installed or not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall
        and Enum.TooltipDataType and Enum.TooltipDataType.Unit) then
        return
    end
    installed = true
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
        ns:SafeCall(AddBossLine, tooltip)
    end)
end
