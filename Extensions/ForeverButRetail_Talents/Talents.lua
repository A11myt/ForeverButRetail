local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

local L = ns.L

local Talents = ns:RegisterModule("Talents", {
    defaults = {
        showPresets = true,
        inspectPanel = true,
        autoDump = true,
        treeDump = {},
    },
    charDefaults = {
        -- preset = index into ns.TalentData[class] (1 Holy, 2 Protection, 3 Retribution) or the
        -- custom plan (index #data + 1, see Talents:GetCustomIndex)
        -- customPath = { spellID, spellID, ... }: the player's own plan, one entry per point
        customPath = {},
    },
    options = {
        { type = "header", label = "Talents_HeaderWindow" },
        { key = "showPresets", label = "Talents_OptPresets", tooltip = "Talents_OptPresetsTip" },
        { key = "inspectPanel", label = "Talents_OptInspect", tooltip = "Talents_OptInspectTip" },
        -- Same as /fbr talents path <tree>; 0 = automatic (tree with the most points).
        { type = "select", label = "Talents_OptPath", tooltip = "Talents_OptPathTip", default = 0,
            values = function(m)
                local values = { { 0, "Options_Auto" } }
                local data = m:GetClassData()
                local tree = data and m:ScanTree()
                for index in ipairs(data or {}) do
                    values[#values + 1] = { index, m:GetPresetName(index, tree) }
                end
                if data then
                    values[#values + 1] = { m:GetCustomIndex(), "Talents_CustomPlan" }
                end
                return values
            end,
            get = function(m) return m:GetPreset() or 0 end,
            set = function(m, value) m:SetPreset(value ~= 0 and value or nil) end,
            disabled = function(m) return not m.enabled or not m:GetClassData() end },
        { type = "button", label = "Talents_BtnStatus", tooltip = "Talents_BtnStatusTip",
            func = function() ns:RunSlashCommand("talents", "") end,
            disabled = function(m) return not m.enabled end },
        { type = "header", label = "Talents_HeaderData" },
        { key = "autoDump", label = "Talents_OptDump", tooltip = "Talents_OptDumpTip" },
        { type = "button", label = "Talents_BtnDump", tooltip = "Talents_BtnDumpTip",
            func = function() ns:RunSlashCommand("talents", "dump") end,
            disabled = function(m) return not m.enabled end },
    },
})

-- Public for other extensions (e.g. Trainer).
ns.Talents = Talents

local function GetPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile
end

local function HasTraitsAPI()
    return C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo
        and C_Traits.GetEntryInfo and C_Traits.GetDefinitionInfo
end

function Talents:GetClassData()
    return ns.TalentData and ns.TalentData[GetPlayerClass()]
end

-- Camelot: GetActiveConfigID may be nil, Blizzard then falls back to the spec group's combat config.
function Talents:GetConfigID()
    local configID = C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID()
    if not configID and C_SpecializationInfo and C_SpecializationInfo.GetCombatConfigIDForSpecGroup
        and C_SpecializationInfo.GetActiveSpecGroup then
        configID = C_SpecializationInfo.GetCombatConfigIDForSpecGroup(C_SpecializationInfo.GetActiveSpecGroup())
    end
    return configID
end

-- Static node data (spell, name, group) per tree; ranks are read fresh on every scan.
local staticCache = {}

local function ReadNodeStatic(configID, nodeInfo, groupSet)
    local entryID = nodeInfo.entryIDs and nodeInfo.entryIDs[1]
    local entryInfo = entryID and C_Traits.GetEntryInfo(configID, entryID)
    local defInfo = entryInfo and entryInfo.definitionID and C_Traits.GetDefinitionInfo(entryInfo.definitionID)
    local spellID = defInfo and defInfo.spellID
    local spellName = spellID and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
    local overrideName = defInfo and defInfo.overrideName
    if overrideName == "" then
        overrideName = nil
    end
    local groupID
    for _, id in ipairs(nodeInfo.groupIDs or {}) do
        if groupSet[id] then
            groupID = id
            break
        end
    end
    return {
        nodeID = nodeInfo.ID,
        entryID = entryID,
        entryCount = nodeInfo.entryIDs and #nodeInfo.entryIDs or 0,
        definitionID = entryInfo and entryInfo.definitionID,
        spellID = spellID,
        spellName = spellName,
        name = overrideName or spellName,
        groupID = groupID,
        posX = nodeInfo.posX,
        posY = nodeInfo.posY,
        type = nodeInfo.type,
        edges = nodeInfo.visibleEdges,
    }
end

local function BuildStatic(configID, treeID, groups)
    local groupSet = {}
    for _, group in ipairs(groups) do
        groupSet[group.groupID] = true
    end
    local static = { nodes = {}, byName = {}, bySpell = {}, order = {} }
    for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
        local nodeInfo = C_Traits.GetNodeInfo(configID, nodeID)
        if nodeInfo and nodeInfo.ID and nodeInfo.ID ~= 0 and nodeInfo.isVisible then
            local node = ReadNodeStatic(configID, nodeInfo, groupSet)
            static.nodes[nodeID] = node
            static.order[#static.order + 1] = nodeID
            if node.spellName then
                static.byName[node.spellName] = nodeID
            end
            if node.name then
                static.byName[node.name] = nodeID
            end
            if node.spellID then
                static.bySpell[node.spellID] = nodeID
            end
        end
    end
    -- Prerequisites: parents[targetNodeID] = { { nodeID = source, type = TraitEdgeType }, ... }
    static.parents = {}
    for nodeID, node in pairs(static.nodes) do
        for _, edge in ipairs(node.edges or {}) do
            local list = static.parents[edge.targetNode] or {}
            list[#list + 1] = { nodeID = nodeID, type = edge.type }
            static.parents[edge.targetNode] = list
        end
    end
    return static
end

-- Returns tree = { configID, treeID, groups, static, ranks = {[nodeID] = ranksPurchased incl. staged},
-- maxRanks } or nil when no config is available yet.
local function ComputeTree(self)
    if not HasTraitsAPI() then
        return nil
    end
    local configID = self:GetConfigID()
    local configInfo = configID and C_Traits.GetConfigInfo(configID)
    local treeID = configInfo and configInfo.treeIDs and configInfo.treeIDs[1]
    if not treeID then
        return nil
    end
    local groups = C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}
    -- Same order everywhere (Trainer, SpecPage, preset fallback tree.groups[index]): Blizzard's orderIndex.
    table.sort(groups, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
    local static = staticCache[treeID]
    if not static or static.incomplete then
        static = BuildStatic(configID, treeID, groups)
        -- Spell names can be missing until the client has cached them, and right after login the
        -- tree can come back without nodes or groups; retry next scan in both cases.
        if #static.order == 0 or #groups == 0 then
            static.incomplete = true
        end
        for _, node in pairs(static.nodes) do
            if node.spellID and not node.spellName then
                static.incomplete = true
                break
            end
        end
        staticCache[treeID] = static
    end
    local tree = { configID = configID, treeID = treeID, groups = groups, static = static,
        ranks = {}, maxRanks = {} }
    for nodeID in pairs(static.nodes) do
        local info = C_Traits.GetNodeInfo(configID, nodeID)
        if info then
            tree.ranks[nodeID] = info.ranksPurchased or 0
            tree.maxRanks[nodeID] = info.maxRanks or 0
        end
    end
    return tree
end

-- Scanning the whole tree (a GetNodeInfo per node) happens several times per interaction (Refresh +
-- tooltip + click all ask for it). Cache the result for the current frame – talent changes raise C_Traits
-- events that refresh on a later frame (new GetTime), so same-frame callers share one scan.
function Talents:ScanTree()
    local now = (GetTime and GetTime()) or 0
    if self._treeCacheFrame == now then
        return self._treeCache
    end
    local tree = ComputeTree(self)
    self._treeCache, self._treeCacheFrame = tree, now
    return tree
end

function Talents:GetUnspentPoints(tree)
    if not (tree and C_Traits.GetTreeCurrencyInfo) then
        return 0
    end
    -- Camelot shows treeCurrencyInfo[1].quantity as the class points (ClassTalentsFrame).
    local infos = C_Traits.GetTreeCurrencyInfo(tree.configID, tree.treeID, false)
    return infos and infos[1] and infos[1].quantity or 0
end

-- [groupID] = points spent (incl. staged), same source as the Camelot tree headers.
function Talents:GetSpentPerGroup(tree)
    local spent = {}
    if not (tree and C_Traits.GetGroupCurrencyInfo) or #tree.groups == 0 then
        return spent
    end
    local groupIDs = {}
    for _, group in ipairs(tree.groups) do
        groupIDs[#groupIDs + 1] = group.groupID
        spent[group.groupID] = 0
    end
    for _, info in ipairs(C_Traits.GetGroupCurrencyInfo(tree.configID, groupIDs) or {}) do
        local currency = info.currencyInfos and info.currencyInfos[1]
        if currency then
            spent[info.traitNodeGroupID] = currency.spent or 0
        end
    end
    return spent
end

local function ResolveNode(tree, spellID)
    local nodeID = tree.static.bySpell[spellID]
    if nodeID then
        return nodeID
    end
    local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
    return name and tree.static.byName[name], name
end

-- The custom plan sits right after the class's presets in every preset list.
function Talents:GetCustomIndex()
    local data = self:GetClassData()
    return data and #data + 1
end

function Talents:IsCustom(presetIndex)
    return presetIndex ~= nil and presetIndex == self:GetCustomIndex()
end

-- Custom plan as preset steps: { spellID, rankAfterThisPoint } per planned point.
local function GetCustomSteps(self)
    local steps, ranks = {}, {}
    for _, spellID in ipairs(self.charDB.customPath or {}) do
        ranks[spellID] = (ranks[spellID] or 0) + 1
        steps[#steps + 1] = { spellID, ranks[spellID] }
    end
    return steps
end

-- Expanded path: one point per entry { spellID, nodeID, name, rank } (rank = node rank after it).
function Talents:GetPathPoints(presetIndex, tree)
    local data = self:GetClassData()
    local preset = data and data[presetIndex]
    if self:IsCustom(presetIndex) then
        -- An empty plan is "no path" (not "complete"); plan mode still works with it.
        if #self.charDB.customPath == 0 and not self.planMode then
            return nil
        end
        preset = { path = GetCustomSteps(self) }
    end
    if not (preset and tree) then
        return nil
    end
    local points, lastRank = {}, {}
    for _, step in ipairs(preset.path) do
        local spellID, target = step[1], step[2]
        local nodeID, spellName = ResolveNode(tree, spellID)
        local node = nodeID and tree.static.nodes[nodeID]
        local name = node and node.name or spellName or tostring(spellID)
        -- Forever may have fewer ranks than Classic; never ask for more than the node has.
        local maxRanks = nodeID and tree.maxRanks[nodeID]
        if maxRanks and maxRanks > 0 then
            target = math.min(target, maxRanks)
        end
        for rank = (lastRank[spellID] or 0) + 1, target do
            points[#points + 1] = { spellID = spellID, nodeID = nodeID, name = name, rank = rank }
        end
        lastRank[spellID] = math.max(lastRank[spellID] or 0, target)
    end
    return points
end

-- Index of the first point not reached yet (nil when the path is complete). Steps whose talent
-- is not in this tree are skipped (listed by /fbr talents), so one bad entry does not block the path.
function Talents:GetNextPointIndex(points, tree)
    for index, point in ipairs(points) do
        if point.nodeID and (tree.ranks[point.nodeID] or 0) < point.rank then
            return index
        end
    end
end

function Talents:GetUnresolved(presetIndex, tree)
    local missing, seen = {}, {}
    for _, point in ipairs(self:GetPathPoints(presetIndex, tree) or {}) do
        if not point.nodeID and not seen[point.spellID] then
            seen[point.spellID] = true
            missing[#missing + 1] = point.name
        end
    end
    return missing
end

-- Group (tree header) of a preset: the group of its first resolvable step, else same index.
function Talents:GetPresetGroup(presetIndex, tree)
    for _, point in ipairs(self:GetPathPoints(presetIndex, tree) or {}) do
        local node = point.nodeID and tree.static.nodes[point.nodeID]
        if node and node.groupID then
            for _, group in ipairs(tree.groups) do
                if group.groupID == node.groupID then
                    return group
                end
            end
        end
    end
    return tree.groups[presetIndex]
end

function Talents:GetPresetName(presetIndex, tree)
    if self:IsCustom(presetIndex) then
        return L["Talents_CustomPlan"]
    end
    local group = tree and self:GetPresetGroup(presetIndex, tree)
    if group and group.displayName and group.displayName ~= "" then
        return group.displayName
    end
    local data = self:GetClassData()
    return data and data[presetIndex] and data[presetIndex].key or tostring(presetIndex)
end

function Talents:GetPreset()
    local data = self:GetClassData()
    local preset = self.charDB and self.charDB.preset
    if data and preset and (data[preset] or self:IsCustom(preset)) then
        return preset
    end
end

-- Tree preset (1..#data) the custom plan invests most points in – the Trainer's ratings and the
-- spec page need a real tree, not the custom index.
function Talents:GetCustomTree(tree)
    local data = self:GetClassData()
    if not (data and tree) then
        return nil
    end
    local perGroup = {}
    for _, point in ipairs(self:GetPathPoints(self:GetCustomIndex(), tree) or {}) do
        local node = point.nodeID and tree.static.nodes[point.nodeID]
        if node and node.groupID then
            perGroup[node.groupID] = (perGroup[node.groupID] or 0) + 1
        end
    end
    local best, bestCount = nil, 0
    for index in ipairs(data) do
        local group = self:GetPresetGroup(index, tree)
        local count = group and perGroup[group.groupID] or 0
        if count > bestCount then
            best, bestCount = index, count
        end
    end
    return best
end

-- Planning -----------------------------------------------------------------------------------------
-- Rows: Blizzard lays the tree out in rows of 600 posY units (Camelot ClassTalentsFrame BaseRowHeight);
-- values inside one row differ slightly (Warlock: 2120 and 2130), so rows are rounded, not counted.
-- TODO(verify): "5 points per row" is the Classic rule; the real gates are C_Traits.GetTreeInfo().gates.
local ROW_HEIGHT = 600
local POINTS_PER_ROW = 5
local EDGE_SUFFICIENT = Enum.TraitEdgeType and Enum.TraitEdgeType.SufficientForAvailability or 2
local EDGE_REQUIRED = Enum.TraitEdgeType and Enum.TraitEdgeType.RequiredForAvailability or 3

local function GetRow(tree, node)
    local top
    for _, other in pairs(tree.static.nodes) do
        if other.groupID == node.groupID and other.posY and (not top or other.posY < top) then
            top = other.posY
        end
    end
    return (top and node.posY) and math.floor((node.posY - top) / ROW_HEIGHT + 0.5) or 0
end

-- Planned ranks per node and points per group of a spellID list (the plan or a prefix of it).
local function CountPlan(tree, path)
    local ranks, perGroup = {}, {}
    for _, spellID in ipairs(path) do
        local nodeID = tree.static.bySpell[spellID]
        local node = nodeID and tree.static.nodes[nodeID]
        if node then
            ranks[nodeID] = (ranks[nodeID] or 0) + 1
            if node.groupID then
                perGroup[node.groupID] = (perGroup[node.groupID] or 0) + 1
            end
        end
    end
    return ranks, perGroup
end

-- Prerequisite arrows: "required" parents all at max rank, of "sufficient" parents at least one.
local function ParentsMet(tree, nodeID, ranks)
    local hasSufficient, sufficientMet = false, false
    for _, parent in ipairs(tree.static.parents and tree.static.parents[nodeID] or {}) do
        local full = (ranks[parent.nodeID] or 0) >= (tree.maxRanks[parent.nodeID] or 1)
        if parent.type == EDGE_REQUIRED and not full then
            return false
        elseif parent.type == EDGE_SUFFICIENT then
            hasSufficient = true
            sufficientMet = sufficientMet or full
        end
    end
    return not hasSufficient or sufficientMet
end

-- Can one more point of nodeID follow the given plan (list of spellIDs)? Returns ok, reason.
function Talents:CanPlanNode(tree, nodeID, path)
    local node = tree.static.nodes[nodeID]
    if not (node and node.spellID) then
        return false
    end
    local ranks, perGroup = CountPlan(tree, path or self.charDB.customPath)
    if (ranks[nodeID] or 0) >= (tree.maxRanks[nodeID] or 0) then
        return false, L["Talents_PlanMaxed"]
    end
    local needed = GetRow(tree, node) * POINTS_PER_ROW
    if (perGroup[node.groupID] or 0) < needed then
        return false, L["Talents_PlanTierLocked"]:format(needed)
    end
    if not ParentsMet(tree, nodeID, ranks) then
        return false, L["Talents_PlanNeedsParent"]
    end
    return true
end

function Talents:PlanAddPoint(tree, nodeID)
    local ok, reason = self:CanPlanNode(tree, nodeID)
    if not ok then
        if reason then
            ns:Print(reason)
        end
        return false
    end
    table.insert(self.charDB.customPath, tree.static.nodes[nodeID].spellID)
    self:InvalidateSpec()
    return true
end

-- Rebuilds the plan in order and drops every point that is no longer possible (e.g. a later row
-- after an earlier point was removed). Returns the number of dropped points.
local function NormalizePlan(self, tree)
    local kept, dropped = {}, 0
    for _, spellID in ipairs(self.charDB.customPath) do
        local nodeID = tree.static.bySpell[spellID]
        if nodeID and self:CanPlanNode(tree, nodeID, kept) then
            kept[#kept + 1] = spellID
        else
            dropped = dropped + 1
        end
    end
    wipe(self.charDB.customPath)
    for index, spellID in ipairs(kept) do
        self.charDB.customPath[index] = spellID
    end
    return dropped
end

-- Removes the last planned point of a node; later points that depended on it go too.
function Talents:PlanRemovePoint(tree, nodeID)
    local spellID = tree.static.nodes[nodeID] and tree.static.nodes[nodeID].spellID
    local path = self.charDB.customPath
    for index = #path, 1, -1 do
        if path[index] == spellID then
            table.remove(path, index)
            local dropped = NormalizePlan(self, tree)
            if dropped > 0 then
                ns:Print(L["Talents_PlanDropped"], dropped)
            end
            self:InvalidateSpec()
            return true
        end
    end
    return false
end

function Talents:ClearPlan()
    wipe(self.charDB.customPath)
    self:InvalidateSpec()
    if self.RefreshUI then
        self:RefreshUI()
    end
end

function Talents:SetPreset(presetIndex)
    self.charDB.preset = presetIndex
    -- Planning edits the custom plan only; switching to another path ends it.
    if not self:IsCustom(presetIndex) then
        self.planMode = nil
    end
    self:InvalidateSpec()
    if self.RefreshUI then
        self:RefreshUI()
    end
end

local specCache = {}

function Talents:InvalidateSpec()
    specCache.time = nil
    -- Spec or tree changed: the same-frame tree scan (ScanTree) is stale as well.
    self._treeCache, self._treeCacheFrame = nil, nil
end

-- Cached for a second: the Trainer extension asks once per trainer row.
function Talents:GetSpec()
    if specCache.time and GetTime() - specCache.time < 1 then
        return specCache.index, specCache.name
    end
    specCache.index, specCache.name = self:ComputeSpec()
    specCache.time = GetTime()
    return specCache.index, specCache.name
end

-- The chosen preset ("Aktivieren" / path choice) wins – Forever has no real spec switch, so the
-- player's choice is the spec (user decision 2026-11-07). Without a choice: tree with the most points.
-- Returns presetIndex, treeName (localized group name).
function Talents:ComputeSpec()
    local data = self:GetClassData()
    local tree = data and self:ScanTree()
    local chosen = self:GetPreset()
    -- Custom plan: the tree it invests most in (needs a real tree index for the Trainer).
    if self:IsCustom(chosen) then
        local index = self:GetCustomTree(tree)
        if index then
            return index, self:GetPresetName(index, tree)
        end
        chosen = nil -- empty plan: tree with the most points
    end
    if chosen or not tree then
        return chosen, chosen and tree and self:GetPresetName(chosen, tree)
    end
    local spent = self:GetSpentPerGroup(tree)
    local best, bestSpent = nil, 0
    for index in ipairs(data) do
        local group = self:GetPresetGroup(index, tree)
        local points = group and spent[group.groupID] or 0
        if points > bestSpent or (points == bestSpent and points > 0 and index == chosen) then
            best, bestSpent = index, points
        end
    end
    best = best or chosen
    return best, best and self:GetPresetName(best, tree)
end

function ns:GetTalentSpec()
    if not Talents.enabled then
        return nil
    end
    return Talents:GetSpec()
end

-- Compact raw dump for maintaining Data/<Class>.lua (SavedVariables: treeDump[classFile]).
function Talents:DumpTree()
    local tree = self:ScanTree()
    -- An empty scan (data not ready yet) must not overwrite a good dump.
    if not tree or #tree.static.order == 0 then
        return false
    end
    local groups, nodes = {}, {}
    for _, group in ipairs(tree.groups) do
        groups[#groups + 1] = { id = group.groupID, name = group.displayName, icon = group.icon,
            order = group.orderIndex }
    end
    for _, nodeID in ipairs(tree.static.order) do
        local node = tree.static.nodes[nodeID]
        nodes[#nodes + 1] = {
            id = nodeID, spell = node.spellID, name = node.name, def = node.definitionID,
            entry = node.entryID, entries = node.entryCount > 1 and node.entryCount or nil,
            group = node.groupID, x = node.posX, y = node.posY, type = node.type,
            max = tree.maxRanks[nodeID], rank = tree.ranks[nodeID],
        }
    end
    self.db.treeDump[GetPlayerClass()] = {
        treeID = tree.treeID,
        configID = tree.configID,
        level = UnitLevel("player"),
        hasStarterBuild = C_ClassTalents and C_ClassTalents.GetHasStarterBuild
            and C_ClassTalents.GetHasStarterBuild() or false,
        groups = groups,
        nodes = nodes,
    }
    return true
end

function Talents:TryAutoDump()
    if self.enabled and self.db.autoDump and ns:IsDevMode() then
        self:DumpTree()
    end
end

-- Stages purchases via C_Traits.PurchaseRank (same call Blizzard's TalentFrameBaseMixin uses).
-- The commit is left to Blizzard's own "Apply" button, so no addon code touches CommitConfig.
function Talents:ApplyPath()
    local presetIndex = self:GetPreset() or self:GetSpec()
    local tree = self:ScanTree()
    if not tree then
        ns:Print(L["Talents_NoTree"])
        return
    end
    if not presetIndex then
        ns:Print(L["Talents_NoPreset"])
        return
    end
    if InCombatLockdown() then
        ns:Print(L["Talents_InCombat"])
        return
    end
    if C_ClassTalents and C_ClassTalents.CanEditTalents then
        local canEdit, errorText = C_ClassTalents.CanEditTalents()
        if not canEdit then
            ns:Print(L["Talents_CannotEdit"], errorText or "?")
            return
        end
    end
    local unspent = self:GetUnspentPoints(tree)
    if unspent <= 0 then
        ns:Print(L["Talents_NoPoints"])
        return
    end
    local points = self:GetPathPoints(presetIndex, tree)
    local learned, order = {}, {}
    local stopText
    while unspent > 0 do
        local index = self:GetNextPointIndex(points, tree)
        local point = index and points[index]
        if not point then
            break
        end
        local info = C_Traits.GetNodeInfo(tree.configID, point.nodeID)
        if not (info and info.canPurchaseRank and C_Traits.PurchaseRank(tree.configID, point.nodeID)) then
            stopText = L["Talents_StopReason"]:format(point.name)
            break
        end
        if not learned[point.nodeID] then
            order[#order + 1] = point
            learned[point.nodeID] = 0
        end
        learned[point.nodeID] = learned[point.nodeID] + 1
        tree.ranks[point.nodeID] = (tree.ranks[point.nodeID] or 0) + 1
        unspent = unspent - 1
    end
    if #order == 0 then
        ns:Print(L["Talents_NothingStaged"], stopText or L["Talents_PathDone"])
        return
    end
    local parts = {}
    for _, point in ipairs(order) do
        parts[#parts + 1] = ("%s +%d (%d/%d)"):format(point.name, learned[point.nodeID],
            tree.ranks[point.nodeID], tree.maxRanks[point.nodeID] or 0)
    end
    ns:Print(L["Talents_Staged"], self:GetPresetName(presetIndex, tree), table.concat(parts, ", "))
    if stopText then
        ns:Print(stopText)
    end
end

-- Text for the next step, or nil when no preset is known.
function Talents:DescribeNextStep(presetIndex, tree)
    local points = self:GetPathPoints(presetIndex, tree)
    if not points then
        return nil
    end
    local index = self:GetNextPointIndex(points, tree)
    if not index then
        return L["Talents_PathDone"]
    end
    local point = points[index]
    return L["Talents_NextStep"]:format(point.name, point.rank, tree.maxRanks[point.nodeID] or 0,
        index, #points)
end

function Talents:PrintStatus()
    local classFile = GetPlayerClass()
    local data = self:GetClassData()
    if not data then
        ns:Print(L["Talents_NoData"], classFile or "?")
        return
    end
    local tree = self:ScanTree()
    if not tree then
        ns:Print(L["Talents_NoTree"])
        return
    end
    local spent = self:GetSpentPerGroup(tree)
    local parts = {}
    for _, group in ipairs(tree.groups) do
        parts[#parts + 1] = ("%s %d"):format(group.displayName or "?", spent[group.groupID] or 0)
    end
    local presetIndex = self:GetPreset() or self:GetSpec()
    local presetText = presetIndex and self:GetPresetName(presetIndex, tree) or L["Talents_None"]
    if presetIndex and not self:GetPreset() then
        presetText = presetText .. " (auto)"
    end
    ns:Print(L["Talents_Status"], classFile, presetText, table.concat(parts, " / "),
        self:GetUnspentPoints(tree))
    if presetIndex then
        ns:Print(self:DescribeNextStep(presetIndex, tree))
        local dump = self.db.treeDump[classFile]
        local missing = self:GetUnresolved(presetIndex, tree)
        ns:Print(L["Talents_StatusDump"], dump and #dump.nodes or 0, tostring(tree.treeID),
            #missing > 0 and table.concat(missing, ", ") or L["Talents_None"])
    else
        ns:Print(L["Talents_NoPreset"])
    end
end

-- Accepts a number 1-3, a data key ("ret") or the beginning of a localized tree name ("verg").
function Talents:FindPreset(input)
    local data = self:GetClassData()
    if not data then
        return nil
    end
    local number = tonumber(input)
    if number and (data[number] or self:IsCustom(number)) then
        return number
    end
    if L["Talents_CustomPlan"]:lower():find(input:lower(), 1, true) == 1 then
        return self:GetCustomIndex()
    end
    local tree = self:ScanTree()
    input = input:lower()
    for index, preset in ipairs(data) do
        local name = self:GetPresetName(index, tree):lower()
        if name:find(input, 1, true) == 1 or preset.key:lower():find(input, 1, true) == 1 then
            return index
        end
    end
end

local function HandleSlash(args)
    local command, rest = (args or ""):match("^(%S*)%s*(.-)$")
    command = (command or ""):lower()
    if command == "" then
        Talents:PrintStatus()
    elseif command == "apply" then
        Talents:ApplyPath()
    elseif command == "inspect" then
        Talents:CheckInspect()
    elseif command == "plan" and rest:lower() == "clear" then
        Talents:ClearPlan()
        ns:Print(L["Talents_PlanCleared"])
    elseif command == "dump" then
        if Talents:DumpTree() then
            Talents:PrintStatus()
        else
            ns:Print(L["Talents_NoTree"])
        end
    elseif command == "path" and rest ~= "" then
        local index = Talents:FindPreset(rest)
        if index then
            Talents:SetPreset(index)
            ns:Print(L["Talents_PresetSet"], Talents:GetPresetName(index, Talents:ScanTree()))
        else
            ns:Print(L["Talents_PresetUnknown"], rest)
        end
    else
        ns:Print(L["Talents_SlashHelp"])
    end
end

local function OnTraitChanged(self)
    self:InvalidateSpec()
end

-- Free talent point and a known path: one chat line with the next planned step (after a level-up
-- and at login), unless the talent window is already open.
local REMINDER_DELAY = 3

local function RemindNextPoint(self)
    local presetIndex = self:GetPreset() or self:GetSpec()
    local tree = presetIndex and self:ScanTree()
    if not tree or self:GetUnspentPoints(tree) <= 0 then
        return
    end
    local talentsFrame = PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
    if talentsFrame and talentsFrame:IsVisible() then
        return
    end
    local points = self:GetPathPoints(presetIndex, tree)
    local index = points and self:GetNextPointIndex(points, tree)
    if index then
        ns:Print(L["Talents_PointReminder"], points[index].name, self:GetUnspentPoints(tree))
    end
end

local function ScheduleReminder(self)
    ns:After(REMINDER_DELAY, function()
        if self.enabled then
            ns:SafeCall(RemindNextPoint, self)
        end
    end)
end

local function OnLoginOrConfig(self)
    -- Configs may arrive a moment after login; dump once they exist.
    ns:After(2, function()
        self:TryAutoDump()
    end)
end

function Talents:OnInitialize()
    ns:RegisterSlashCommand("talents", function(args)
        if not Talents.enabled then
            ns:Print(L["ModuleStateOff"])
            return
        end
        HandleSlash(args)
    end, "Talents_SlashHelp")
end

function Talents:OnEnable()
    ns:RegisterEvent("PLAYER_ENTERING_WORLD", self, OnLoginOrConfig)
    ns:RegisterEvent("TRAIT_CONFIG_LIST_UPDATED", self, OnLoginOrConfig)
    ns:RegisterEvent("TRAIT_CONFIG_UPDATED", self, OnTraitChanged)
    ns:RegisterEvent("TRAIT_TREE_CURRENCY_INFO_UPDATED", self, OnTraitChanged)
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, ScheduleReminder)
    ScheduleReminder(self)
    if self.EnableUI then
        self:EnableUI()
    end
end

function Talents:OnDisable()
    if self.RefreshInspectPanel then
        self:RefreshInspectPanel()
    end
    if self.RefreshUI then
        self:RefreshUI()
    end
end

function Talents:OnOptionChanged(key)
    if key == "inspectPanel" then
        self:RefreshInspectPanel()
    elseif key == "autoDump" then
        self:TryAutoDump()
    elseif self.RefreshUI then
        self:RefreshUI()
    end
end
