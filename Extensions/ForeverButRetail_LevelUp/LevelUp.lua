local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

local LevelUp = ns:RegisterModule("LevelUp", {
    defaults = {
        sound = true,
        showSpells = true,
        showTalents = true,
        retailArt = true,
        duration = 8,
    },
    options = {
        { type = "header", label = "LevelUp_HeaderDisplay" },
        { key = "retailArt", label = "LevelUp_OptRetailArt", tooltip = "LevelUp_OptRetailArtTip" },
        { type = "slider", key = "duration", label = "LevelUp_OptDuration", tooltip = "LevelUp_OptDurationTip",
            min = 3, max = 30, step = 1, format = "Options_Seconds" },
        { key = "sound", label = "LevelUp_OptSound", tooltip = "LevelUp_OptSoundTip" },
        { type = "header", label = "LevelUp_HeaderContent" },
        { key = "showSpells", label = "LevelUp_OptSpells", tooltip = "LevelUp_OptSpellsTip" },
        { key = "showTalents", label = "LevelUp_OptTalents", tooltip = "LevelUp_OptTalentsTip" },
        { type = "header", label = "LevelUp_HeaderTest" },
        { type = "button", label = "LevelUp_BtnPreview", tooltip = "LevelUp_BtnPreviewTip",
            func = function(m) m:ShowTest() end },
    },
})

-- PLAYER_LEVEL_UP payload order in Forever (see docs/api-check.md).
local STAT_DELTAS = {
    { index = 6, label = "Stat_Strength" },
    { index = 7, label = "Stat_Agility" },
    { index = 8, label = "Stat_Stamina" },
    { index = 9, label = "Stat_Intellect" },
    { index = 10, label = "Stat_Spirit" },
}

local MAX_TRAINER_NAMES = 5
local SAMPLE_COLORS = { buy = { 0.25, 1, 0.25 }, skip = { 0.6, 0.6, 0.6 } }

local function GetPowerLabel()
    local _, powerToken = UnitPowerType("player")
    return L["Power_" .. (powerToken or "MANA")]
end

-- Turns the event payload into display lines ("+12 Health", ...); zero deltas are skipped.
function LevelUp:BuildGains(payload)
    local gains = {}
    local function Add(value, label)
        if value and value > 0 then
            gains[#gains + 1] = ("+%d %s"):format(value, label)
        end
    end
    Add(payload[2], L["Stat_Health"])
    Add(payload[3], GetPowerLabel())
    for _, stat in ipairs(STAT_DELTAS) do
        Add(payload[stat.index], L[stat.label])
    end
    return gains
end

-- Talent hint ---------------------------------------------------------------

local function HasTalentPointToSpend(newTalents)
    if newTalents > 0 then
        return true
    end
    if C_ClassTalents and C_ClassTalents.HasUnspentTalentPoints then
        return C_ClassTalents.HasUnspentTalentPoints() == true
    end
    return false
end

-- The Talents extension is optional; only its module table (ns.Talents) is read.
local function GetTalentsModule()
    local talents = ns.Talents
    if talents and talents.enabled and talents.ScanTree and talents.GetPathPoints
        and talents.GetNextPointIndex then
        return talents
    end
end

-- Returns { step, tree } for the next point of the chosen/detected path, { done, tree } when the
-- path is complete, or nil when the Talents extension knows no path for this character.
local function ReadNextTalentStep(talents)
    local presetIndex = talents.GetPreset and talents:GetPreset()
    if not presetIndex and ns.GetTalentSpec then
        presetIndex = ns:GetTalentSpec()
    end
    local tree = presetIndex and talents:ScanTree()
    local points = tree and talents:GetPathPoints(presetIndex, tree)
    if not points then
        return nil
    end
    local treeName = talents.GetPresetName and talents:GetPresetName(presetIndex, tree) or "?"
    local index = talents:GetNextPointIndex(points, tree)
    if not index then
        return { done = true, tree = treeName }
    end
    return { step = points[index].name, tree = treeName }
end

function LevelUp:GetTalentHint(newTalents)
    if not (self.db.showTalents and HasTalentPointToSpend(newTalents)) then
        return nil
    end
    local talents = GetTalentsModule()
    if not talents then
        return nil
    end
    -- Reads internals of another extension; a change there must not break the banner.
    local ok, hint = pcall(ReadNextTalentStep, talents)
    return ok and hint or nil
end

-- Trainer hint --------------------------------------------------------------

local function ParseRank(rank)
    if type(rank) == "number" then
        return rank
    end
    return rank and tonumber(tostring(rank):match("(%d+)"))
end

-- The Trainer extension records the class trainer's service list on every visit
-- (trainerDump[classFile].services["name|rank"]: name, rank, level, cost). That is the only offline source
-- for "what does the class learn at level X" (C_SpellBook.GetCurrentLevelSpells is empty).
local function GetTrainerServices()
    local trainer = ns:GetModule("Trainer")
    local dump = trainer and trainer.enabled and trainer.db and trainer.db.trainerDump
    local _, classFile = UnitClass("player")
    local classDump = dump and classFile and dump[classFile]
    local services = classDump and classDump.services
    return type(services) == "table" and services or nil, trainer
end

local function RateService(service)
    if not ns.GetTrainerRating then
        return nil
    end
    local ok, rating = pcall(ns.GetTrainerRating, ns, service.name, ParseRank(service.rank))
    return ok and rating or nil
end

-- Returns { count, buy, spells = { { name, color }, ... } } or nil (no dump / nothing new).
function LevelUp:GetTrainerHint(level)
    local services, trainer = GetTrainerServices()
    if not services then
        return nil
    end
    local ratings = trainer.RATINGS or {}
    local hint = { count = 0, buy = 0, spells = {} }
    local seen, candidates = {}, {}
    -- pairs: since 0.4.0 the dump is keyed by "name|rank" (merged over all trainer visits).
    for _, service in pairs(services) do
        local key = service.name and (service.name .. "#" .. tostring(service.rank))
        if key and service.level == level and service.type ~= "header" and not seen[key] then
            seen[key] = true
            local rating = RateService(service)
            hint.count = hint.count + 1
            if rating == "buy" then
                hint.buy = hint.buy + 1
            end
            local style = rating and ratings[rating]
            candidates[#candidates + 1] = { name = service.name, color = style and style.color,
                rank = style and style.rank or 0 }
        end
    end
    -- Recommended first, then by name, so the shown names do not depend on table order.
    table.sort(candidates, function(a, b)
        if a.rank ~= b.rank then
            return a.rank > b.rank
        end
        return a.name < b.name
    end)
    for index = 1, math.min(#candidates, MAX_TRAINER_NAMES) do
        hint.spells[index] = { name = candidates[index].name, color = candidates[index].color }
    end
    return hint.count > 0 and hint or nil
end

-- Presentation ---------------------------------------------------------------

local function AddPreviewSamples(self, info)
    if not info.talentHint and self.db.showTalents then
        info.talentHint = { step = L["LevelUp_SampleTalent"], tree = L["LevelUp_SampleTree"] }
    end
    if not info.trainer and self.db.showSpells then
        info.trainer = { count = 2, buy = 1, spells = {
            { name = L["LevelUp_SampleSpell1"], color = SAMPLE_COLORS.buy },
            { name = L["LevelUp_SampleSpell2"], color = SAMPLE_COLORS.skip },
        } }
    end
end

function LevelUp:Present(payload, isPreview)
    local level = payload[1]
    local newTalents = payload[4] or 0
    local info = {
        level = level,
        gains = self:BuildGains(payload),
        talents = newTalents,
        talentHint = self:GetTalentHint(newTalents),
        trainer = self.db.showSpells and self:GetTrainerHint(level) or nil,
    }
    if isPreview then
        AddPreviewSamples(self, info)
    end
    self:ShowBanner(info)
    if self.db.sound and SOUNDKIT and SOUNDKIT.UI_ADVENTURES_ADVENTURER_LEVEL_UP then
        PlaySound(SOUNDKIT.UI_ADVENTURES_ADVENTURER_LEVEL_UP)
    end
end

local function OnLevelUp(self, _, ...)
    self:Present({ ... })
end

-- Real talent/trainer data for the current level where available, sample lines otherwise.
function LevelUp:ShowTest()
    self:Present({ UnitLevel("player"), 18, 15, 1, 0, 1, 2, 2, 1, 1 }, true)
end

function LevelUp:OnInitialize()
    ns:RegisterSlashCommand("levelup", function()
        LevelUp:ShowTest()
    end, "LevelUp_SlashHelp")
end

function LevelUp:OnEnable()
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, OnLevelUp)
end

function LevelUp:OnDisable()
    self:HideBanner()
end
