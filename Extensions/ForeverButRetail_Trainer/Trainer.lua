local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

local Trainer = ns:RegisterModule("Trainer", {
    defaults = {
        showTags = true,
        minimapButton = true, -- skill-plan button at the minimap edge
        trainerDump = {},
    },
    options = {
        { type = "header", label = "Trainer_HeaderTrainer" },
        { key = "showTags", label = "Trainer_OptTags", tooltip = "Trainer_OptTagsTip" },
        -- Same as /fbr trainer spec <name|auto>; 0 = automatic.
        { type = "select", label = "Trainer_OptSpec", tooltip = "Trainer_OptSpecTip", default = 0,
            values = function(m)
                local values = { { 0, "Options_Auto" } }
                for index = 1, 3 do
                    local name = m:GetSpecName(index)
                    if name then
                        values[#values + 1] = { index, name }
                    end
                end
                return values
            end,
            get = function(m) return m.charDB.specOverride or 0 end,
            set = function(m, value) m:SetSpecOverride(value == 0 and "auto" or tostring(value)) end },
        { type = "button", label = "Trainer_BtnStatus", tooltip = "Trainer_BtnStatusTip",
            func = function() ns:RunSlashCommand("trainer", "") end },
        { key = "minimapButton", label = "SkillPlan_OptMinimap", tooltip = "SkillPlan_OptMinimapTip" },
    },
})

Trainer.RATINGS = {
    buy = { tag = "Trainer_TagBuy", text = "Trainer_RatingBuy", color = { 0.25, 1, 0.25 }, rank = 3 },
    optional = { tag = "Trainer_TagOptional", text = "Trainer_RatingOptional", color = { 1, 0.82, 0 }, rank = 2 },
    skip = { tag = "Trainer_TagSkip", text = "Trainer_RatingSkip", color = { 0.6, 0.6, 0.6 }, rank = 1 },
}

local function GetPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile
end

local function ParseRank(subText)
    return subText and tonumber(subText:match("(%d+)"))
end

-- [classFile] = { byName = { [localizedName] = entry }, count, unresolved = { spellID, ... } }
local lookups = {}

local function BuildLookup(data)
    local lookup = { byName = {}, count = 0, unresolved = {} }
    for spellID, entry in pairs(data) do
        lookup.count = lookup.count + 1
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
        if name then
            lookup.byName[name] = entry
        else
            lookup.unresolved[#lookup.unresolved + 1] = spellID
        end
    end
    return lookup
end

function Trainer:GetLookup(classFile)
    if lookups[classFile] == nil then
        local data = ns.TrainerData and ns.TrainerData[classFile]
        lookups[classFile] = data and BuildLookup(data) or false
    end
    return lookups[classFile] or nil
end

local SPEC_COUNT = 3

-- Forever has one specialization per class; the classic three trees are trait groups of the
-- class talent tree (see Blizzard_PlayerSpells/Camelot/ClassTalents RefreshTreeHeaders).
-- Returns the trees sorted by orderIndex: { { name, spent }, ... } (index = data spec order).
local function GetTalentTrees()
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo
        and C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupCurrencyInfo) then
        return nil
    end
    -- Camelot: the active config can be nil; Blizzard then uses the spec group's combat config
    -- (ClassTalentsFrame GetFallbackConfigID). Same as Talents:GetConfigID, which may not be loaded.
    local configID = C_ClassTalents.GetActiveConfigID()
    if not configID and C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup
        and C_SpecializationInfo.GetActiveSpecGroup then
        configID = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(C_SpecializationInfo.GetActiveSpecGroup())
    end
    local configInfo = configID and C_Traits.GetConfigInfo(configID)
    local treeID = configInfo and configInfo.treeIDs and configInfo.treeIDs[1]
    local displays = treeID and C_Traits.GetGroupDisplayInfoByTreeID(treeID)
    if not displays or #displays == 0 then
        return nil
    end
    table.sort(displays, function(a, b) return a.orderIndex < b.orderIndex end)
    local groupIDs = {}
    for _, display in ipairs(displays) do
        table.insert(groupIDs, display.groupID)
    end
    local spentByGroup = {}
    for _, info in ipairs(C_Traits.GetGroupCurrencyInfo(configID, groupIDs) or {}) do
        local currency = info.currencyInfos and info.currencyInfos[1]
        spentByGroup[info.traitNodeGroupID] = currency and currency.spent or 0
    end
    local trees = {}
    for _, display in ipairs(displays) do
        table.insert(trees, { name = display.displayName, spent = spentByGroup[display.groupID] or 0 })
    end
    return trees
end

local function GetTreeWithMostPoints()
    local best, bestSpent = nil, 0
    for index, tree in ipairs(GetTalentTrees() or {}) do
        if tree.spent > bestSpent then
            best, bestSpent = index, tree.spent
        end
    end
    return best
end

-- Order: manual choice (/fbr trainer spec) → Talents extension (chosen preset) → tree with
-- the most talent points → none (then the best rating over all specs is shown).
function Trainer:GetSpecIndex()
    if self.charDB and self.charDB.specOverride then
        return self.charDB.specOverride
    end
    if ns.GetTalentSpec then
        local index = ns:GetTalentSpec()
        if index then
            return index
        end
    end
    return GetTreeWithMostPoints()
end

function Trainer:GetSpecName(index)
    local trees = index and GetTalentTrees()
    return trees and trees[index] and trees[index].name
end

local function BestRating(ratings)
    local best
    for _, rating in ipairs(ratings) do
        if not best or Trainer.RATINGS[rating].rank > Trainer.RATINGS[best].rank then
            best = rating
        end
    end
    return best
end

-- Returns rating for the current spec (best of all specs without one), the per-spec list and the spec index.
function Trainer:Rate(name, rank)
    local lookup = self:GetLookup(GetPlayerClass())
    local entry = lookup and name and lookup.byName[name]
    if not entry then
        return nil
    end
    local ratings = entry.rank and rank and entry.rank[rank] or entry
    local spec = self:GetSpecIndex()
    if spec and ratings[spec] then
        return ratings[spec], ratings, spec
    end
    return BestRating(ratings), ratings, nil
end

-- Returns rating, ratings, spec, serviceType for one trainer row.
function Trainer:GetServiceRating(index)
    local name, serviceType, _, _, subText = GetTrainerServiceInfo(index)
    if not name then
        return nil
    end
    local rating, ratings, spec = self:Rate(name, ParseRank(subText))
    return rating, ratings, spec, serviceType
end

function Trainer:IsClassTrainer()
    if IsTradeskillTrainer and IsTradeskillTrainer() then
        return false
    end
    if C_Trainer and C_Trainer.GetTrainerType and Enum.TrainerType then
        return C_Trainer.GetTrainerType() ~= Enum.TrainerType.Pet
    end
    return true
end

-- For other modules (e.g. LevelUp): rating for the player's spec, by spell ID or localized name.
function ns:GetTrainerRating(spellIdOrName, rank)
    local name = spellIdOrName
    if type(name) == "number" then
        name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(name)
    end
    return Trainer:Rate(name, rank)
end

-- TODO(verify): C_TooltipInfo.GetTrainerService(index).id is the spell ID of the service.
local function GetServiceSpellID(index)
    if C_TooltipInfo and C_TooltipInfo.GetTrainerService then
        local data = C_TooltipInfo.GetTrainerService(index)
        return data and data.id
    end
end

-- Raw client data for Data/Trainer (AGENTS.md: client dumps beat hand data). The list only holds
-- what the current filter shows and arrives after TRAINER_SHOW (TRAINER_UPDATE), so entries are
-- merged over all visits: services["name|rank"] = { ... }.
function Trainer:DumpServices()
    local classFile = GetPlayerClass()
    local dump = self.db.trainerDump[classFile]
    if not dump or type(dump.services) ~= "table" or dump.services[1] then
        dump = { services = {} } -- old list format: start over
        self.db.trainerDump[classFile] = dump
    end
    for index = 1, GetNumTrainerServices() do
        local name, serviceType, _, reqLevel, subText, category = GetTrainerServiceInfo(index)
        if name and serviceType ~= "header" then
            local key = name .. "|" .. (subText or "")
            local entry = dump.services[key] or {}
            entry.name, entry.rank, entry.level = name, subText, reqLevel
            entry.cost = (GetTrainerServiceCost(index))
            entry.spellID = GetServiceSpellID(index) or entry.spellID
            entry.category = category
            dump.services[key] = entry
        end
    end
    dump.playerLevel = UnitLevel("player")
    dump.spec = self:GetSpecIndex()
end

-- Names of dumped services without a rating (new Forever abilities, Classic data gaps).
function Trainer:GetUnratedServices()
    local dump = self.db.trainerDump[GetPlayerClass()]
    local names, seen = {}, {}
    for _, entry in pairs(dump and dump.services or {}) do
        if entry.name and not seen[entry.name] and not self:Rate(entry.name) then
            seen[entry.name] = true
            names[#names + 1] = entry.spellID and ("%s (%d)"):format(entry.name, entry.spellID) or entry.name
        end
    end
    table.sort(names)
    return names
end

local function CountServices(dump)
    local count = 0
    for _ in pairs(dump and dump.services or {}) do
        count = count + 1
    end
    return count
end

local function OnTrainerShow(self)
    if self:IsClassTrainer() then
        lookups[GetPlayerClass()] = nil -- retry spell names the client had not cached yet
        self:DumpServices()
    end
end

local function OnAddonLoaded(self, _, loadedName)
    if loadedName == "Blizzard_TrainerUI" then
        self:InstallTrainerHooks()
        ns:UnregisterEvent("ADDON_LOADED", self)
    end
end

function Trainer:PrintStatus()
    local classFile = GetPlayerClass()
    local lookup = self:GetLookup(classFile)
    if not lookup then
        ns:Print(L["Trainer_SlashNoData"], classFile or "?")
        return
    end
    local dump = self.db.trainerDump[classFile]
    local specName = self:GetSpecName(self:GetSpecIndex()) or L["Trainer_NoSpec"]
    ns:Print(L["Trainer_SlashStatus"], classFile, specName, lookup.count, #lookup.unresolved,
        CountServices(dump))
    if #lookup.unresolved > 0 then
        ns:Print(L["Trainer_SlashUnresolved"], table.concat(lookup.unresolved, ", "))
    end
    local unrated = self:GetUnratedServices()
    if #unrated > 0 then
        ns:Print(L["Trainer_SlashUnrated"], table.concat(unrated, ", "))
    end
end

-- Accepts "auto", a number 1-3 or the beginning of a spec name ("verg", "ret", "heil" ...).
local function FindSpecIndex(input)
    local number = tonumber(input)
    if number and number >= 1 and number <= SPEC_COUNT then
        return number
    end
    -- Plain prefix compare: input is user text, as a Lua pattern "(" or "%" would raise an error.
    local prefix = input:lower()
    for index = 1, SPEC_COUNT do
        local name = Trainer:GetSpecName(index)
        if name and name:lower():sub(1, #prefix) == prefix then
            return index
        end
    end
end

function Trainer:SetSpecOverride(input)
    if input == "" or input == "auto" then
        self.charDB.specOverride = nil
    else
        local index = FindSpecIndex(input)
        if not index then
            ns:Print(L["Trainer_SpecUnknown"], input)
            return
        end
        self.charDB.specOverride = index
    end
    ns:Print(L["Trainer_SpecSet"], self:GetSpecName(self:GetSpecIndex()) or L["Trainer_NoSpec"],
        self.charDB.specOverride and "" or " (auto)")
    self:RefreshTrainerUI()
end

function Trainer:OnInitialize()
    ns:RegisterSlashCommand("trainer", function(args)
        local specArg = args and args:match("^spec%s*(.*)$")
        if specArg then
            Trainer:SetSpecOverride(specArg)
        else
            Trainer:PrintStatus()
        end
    end, "Trainer_SlashHelp")
end

-- Talents caches the detected spec and clears it on the same event; the dispatcher's order is not
-- fixed, so clear it here too before redrawing (otherwise the old spec can stay shown).
local function OnTalentsChanged(self)
    if ns.Talents and ns.Talents.InvalidateSpec then
        ns.Talents:InvalidateSpec()
    end
    self:RefreshTrainerUI()
end

function Trainer:OnEnable()
    ns:RegisterEvent("TRAINER_SHOW", self, OnTrainerShow)
    ns:RegisterEvent("TRAINER_UPDATE", self, OnTrainerShow)
    ns:RegisterEvent("ACTIVE_PLAYER_SPECIALIZATION_CHANGED", self, self.RefreshTrainerUI)
    ns:RegisterEvent("TRAIT_CONFIG_UPDATED", self, OnTalentsChanged)
    self:InstallTooltipHook()
    if C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Blizzard_TrainerUI") then
        self:InstallTrainerHooks()
    else
        ns:RegisterEvent("ADDON_LOADED", self, OnAddonLoaded)
    end
    self:RefreshTrainerUI()
    self:UpdateSkillPlanButton()
end

function Trainer:OnDisable()
    self:RefreshTrainerUI()
    self:UpdateSkillPlanButton()
end

function Trainer:OnOptionChanged()
    self:RefreshTrainerUI()
    self:UpdateSkillPlanButton()
end

-- Defined in SkillPlan.lua (loads after this file).
function Trainer:UpdateSkillPlanButton()
    if ns.SkillPlan and ns.SkillPlan.UpdateMinimapButton then
        ns.SkillPlan:UpdateMinimapButton()
    end
end
