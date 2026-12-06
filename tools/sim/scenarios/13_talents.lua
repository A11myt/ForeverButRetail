-- Talents: the slash commands (status, dump, path, plan clear, apply, help), trait events and a level-up
-- reminder run without errors – first without a talent tree (client without C_Traits data), then with a
-- sample tree built from the class's own paths (Data/<Class>.lua): dump, "apply" stages exactly the path's
-- next points, never in combat or when editing is locked, the planner respects rows and prerequisites.

-- Sample tree: one group per preset, one node per talent of the paths (rank = highest target rank).
-- A talent belongs to the preset where it shows up earliest – presets start in their own tree.
local function BuildSampleTree(data, spellNames)
    local first = {}
    for presetIndex, preset in ipairs(data) do
        for position, step in ipairs(preset.path) do
            local spellID = step[1]
            local seen = first[spellID]
            if not seen or position < seen.position then
                first[spellID] = { position = position, group = presetIndex,
                    maxRanks = math.max(step[2], seen and seen.maxRanks or 0) }
            else
                seen.maxRanks = math.max(seen.maxRanks, step[2])
            end
        end
    end
    local tree = { configID = 9001, treeID = 1100, unspent = 0, groups = {}, nodes = {}, ranks = {} }
    for presetIndex, preset in ipairs(data) do
        tree.groups[presetIndex] = { groupID = 500 + presetIndex, displayName = "Sim Tree " .. preset.key,
            orderIndex = presetIndex }
    end
    local nodeOf, nextNode = {}, 1
    -- Sorted so node IDs are the same on every run.
    local spells = {}
    for spellID in pairs(first) do
        spells[#spells + 1] = spellID
    end
    table.sort(spells)
    for _, spellID in ipairs(spells) do
        local info = first[spellID]
        tree.nodes[nextNode] = { spellID = spellID, groupID = 500 + info.group, posX = 0, posY = 0,
            maxRanks = info.maxRanks, edges = {} }
        nodeOf[spellID] = nextNode
        spellNames[spellID] = "Sim Talent " .. spellID
        nextNode = nextNode + 1
    end
    return tree, nodeOf
end

local function WithoutTree(t)
    t:Slash("/fbr talents")
    t:Slash("/fbr talents dump")
    t:Slash("/fbr talents path 1")
    t:Slash("/fbr talents path nonsense")
    t:Slash("/fbr talents plan clear")
    t:Slash("/fbr talents apply")
    t:Slash("/fbr talents help")
    t:Slash("/fbr spec")
    t:Fire("TRAIT_CONFIG_LIST_UPDATED")
    t:Fire("TRAIT_CONFIG_UPDATED", 1)
    t:Fire("TRAIT_TREE_CURRENCY_INFO_UPDATED", 1100)
    t:Fire("PLAYER_LEVEL_UP", 11, 10, 10, 1, 0, 1, 1, 1, 1, 1)
    t:Advance(5)
    -- Spending is never allowed in combat.
    t:Combat(true)
    t:Slash("/fbr talents apply")
    t:Combat(false)
    t:Advance(1)
end

-- Expected first n points of a preset: { [nodeID] = rank }.
local function ExpectedRanks(preset, nodeOf, tree, n)
    local ranks, count, done = {}, 0, {}
    for _, step in ipairs(preset.path) do
        local spellID, target = step[1], step[2]
        local nodeID = nodeOf[spellID]
        target = math.min(target, tree.nodes[nodeID].maxRanks)
        for _ = (done[spellID] or 0) + 1, target do
            if count == n then
                return ranks
            end
            count = count + 1
            ranks[nodeID] = (ranks[nodeID] or 0) + 1
        end
        done[spellID] = math.max(done[spellID] or 0, target)
    end
    return ranks
end

local function SameRanks(a, b)
    for key, value in pairs(a) do
        if b[key] ~= value then
            return false
        end
    end
    for key, value in pairs(b) do
        if a[key] ~= value then
            return false
        end
    end
    return true
end

local function ApplyPath(t, talents, data, tree, nodeOf)
    -- Fresh start: no points spent, path 1 chosen, 10 free points.
    tree.ranks, tree.unspent = {}, 10
    t:Slash("/fbr talents path 1")
    t:Check(talents:GetPreset() == 1, "Pfad 1 nicht gewählt")
    local before = t:Calls("C_Traits.PurchaseRank")
    t:ClearChat()
    t:Slash("/fbr talents apply")
    t:Check(t:Calls("C_Traits.PurchaseRank") - before == 10,
        "apply: " .. (t:Calls("C_Traits.PurchaseRank") - before) .. " statt 10 Käufe")
    t:Check(tree.unspent == 0, "apply: noch " .. tree.unspent .. " freie Punkte")
    t:Check(SameRanks(tree.ranks, ExpectedRanks(data[1], nodeOf, tree, 10)),
        "apply: verteilte Punkte weichen von den ersten 10 Punkten des Pfads ab")
    -- Nothing left to spend: no further purchase.
    before = t:Calls("C_Traits.PurchaseRank")
    t:Slash("/fbr talents apply")
    t:Check(t:Calls("C_Traits.PurchaseRank") == before, "apply ohne freie Punkte kauft trotzdem")
    -- Locked editing (e.g. rested area rule) and combat: no purchase.
    tree.unspent, tree.canEdit = 3, false
    t:Slash("/fbr talents apply")
    tree.canEdit = true
    t:Combat(true)
    t:Slash("/fbr talents apply")
    t:Combat(false)
    t:Check(t:Calls("C_Traits.PurchaseRank") == before, "apply trotz Sperre oder Kampf")
    -- Level-up with free points: one reminder line with the next step.
    t:ClearChat()
    t:Fire("PLAYER_LEVEL_UP", 21, 10, 10, 1, 0, 1, 1, 1, 1, 1)
    t:Advance(5)
    t:Check(t:ChatContains("Sim Talent"), "keine Erinnerung an den nächsten Talentpunkt")
end

local function Planner(t, talents, data, tree, nodeOf)
    t:Slash("/fbr talents plan clear")
    talents:SetPreset(talents:GetCustomIndex())
    -- First three talents of path 1: B sits in A's row but needs A at full rank (prerequisite only),
    -- C sits one row lower (row lock only).
    local nodeA, nodeB, nodeC = nodeOf[data[1].path[1][1]], nodeOf[data[1].path[2][1]], nodeOf[data[1].path[3][1]]
    if not t:Check(nodeA ~= nodeB and nodeA ~= nodeC and nodeB ~= nodeC, "Pfad 1 beginnt nicht mit drei Talenten") then
        return
    end
    tree.nodes[nodeC].posY = 600
    tree.nodes[nodeA].edges = { { targetNode = nodeB, type = t.env.Enum.TraitEdgeType.RequiredForAvailability } }
    -- The static cache keeps posY/edges per tree; a new tree ID forces a fresh read.
    tree.treeID = tree.treeID + 1
    talents:InvalidateSpec()
    local scanned = talents:ScanTree()
    t:Check(not talents:CanPlanNode(scanned, nodeC), "Planer: Talent der zweiten Reihe ohne Punkte erlaubt")
    t:Check(not talents:CanPlanNode(scanned, nodeB), "Planer: Voraussetzung (A voll) wird ignoriert")
    local maxA = tree.nodes[nodeA].maxRanks
    for _ = 1, maxA do
        t:Check(talents:PlanAddPoint(scanned, nodeA), "Planer: Punkt in Reihe 1 abgelehnt")
    end
    t:Check(not talents:PlanAddPoint(scanned, nodeA), "Planer: mehr Ränge als möglich")
    t:Check(talents:PlanAddPoint(scanned, nodeB), "Planer: B trotz erfüllter Voraussetzung abgelehnt")
    -- Removing A's last rank breaks B's prerequisite: B goes too.
    talents:PlanRemovePoint(scanned, nodeA)
    local planned = talents.charDB.customPath
    t:Check(#planned == maxA - 1, "Planer: nach Entfernen " .. #planned .. " statt " .. (maxA - 1) .. " Punkte")
    t:Slash("/fbr talents plan clear")
    t:Check(#talents.charDB.customPath == 0, "Planer: plan clear leert den Plan nicht")
    talents:SetPreset(1)
end

return {
    name = "talents",
    needs = "ForeverButRetail_Talents",
    run = function(t)
        local talents = t:Module("Talents")
        if not t:Check(talents and talents.enabled, "Modul Talents nicht aktiv") then
            return
        end
        WithoutTree(t)
        local data = talents:GetClassData()
        if not data then
            return -- class without paths yet (Data/<Class>.lua missing)
        end
        local tree, nodeOf = BuildSampleTree(data, t.world.spellNames)
        t.world.talentTree = tree
        t:Fire("TRAIT_CONFIG_LIST_UPDATED")
        t:Advance(3)
        local scanned = talents:ScanTree()
        if not t:Check(scanned ~= nil, "Beispielbaum wird nicht gelesen") then
            return
        end
        local count = 0
        for _ in pairs(tree.nodes) do
            count = count + 1
        end
        t:Check(#scanned.static.order == count, "ScanTree: " .. #scanned.static.order .. " statt " .. count .. " Knoten")
        for index in ipairs(data) do
            local missing = talents:GetUnresolved(index, scanned)
            t:Check(#missing == 0, "Pfad " .. index .. ": nicht im Baum: " .. table.concat(missing, ", "))
        end
        -- Clear first: after /reload the saved dump of the first run would match as well.
        talents.db.treeDump[t.world.player.class] = nil
        t:Slash("/fbr talents dump")
        local dump = talents.db.treeDump[t.world.player.class]
        t:Check(dump and #dump.nodes == count and #dump.groups == #data, "Dump unvollständig")
        ApplyPath(t, talents, data, tree, nodeOf)
        -- Without a chosen path the spec is the tree with the most points (path 1 was spent above).
        talents.charDB.preset = nil
        talents:InvalidateSpec()
        t:Check(talents:GetSpec() == 1, "Spezialisierung folgt nicht den verteilten Punkten")
        talents:SetPreset(1)
        Planner(t, talents, data, tree, nodeOf)
        t:Slash("/fbr talents")
        t:Slash("/fbr spec")
        t.world.talentTree = nil
        talents:InvalidateSpec()
    end,
}
