-- Gather: a herb/ore cast (UNIT_SPELLCAST_SENT with the node name, then SUCCEEDED with the same cast GUID)
-- records a spot; nearby repeats merge, other casts/units are ignored; "only my professions" filters by
-- skill line; /fbr gather prints the summary and "clear" removes the zone's spots.
return {
    name = "gather",
    needs = "ForeverButRetail_Gather",
    run = function(t)
        local w = t.world
        local gather = t:Module("Gather")
        if not t:Check(gather and gather.enabled, "Modul Gather nicht aktiv") then
            return
        end
        local HERB, ORE = 2366, 2575 -- Classic rank 1 Herb Gathering / Mining (GATHER_SPELLS)
        local mapID = w.mapID
        gather:ClearMap(mapID)
        local function Count()
            return #(gather:GetNodes(mapID) or {})
        end
        local function Cast(spellID, target, guid)
            t:Fire("UNIT_SPELLCAST_SENT", "player", target, guid, spellID)
            t:Fire("UNIT_SPELLCAST_SUCCEEDED", "player", guid, spellID)
        end

        w.position = { x = 0.40, y = 0.60 }
        Cast(HERB, "Peacebloom", "Cast-1")
        t:Check(Count() == 1, "Kräuterfund nicht gespeichert (" .. Count() .. " Punkte)")
        local node = (gather:GetNodes(mapID) or {})[1]
        t:Check(node and node.kind == "herb" and node.name == "Peacebloom", "Fund hat falschen Namen/Typ")

        -- ~3.5 yards away on a 3470-yard map: same node, count goes up.
        w.position = { x = 0.401, y = 0.60 }
        Cast(HERB, "Peacebloom", "Cast-2")
        t:Check(Count() == 1 and node and node.count == 2, "naher Fund wurde nicht zusammengelegt")

        -- Far away: new node. Ore by spell ID.
        w.position = { x = 0.70, y = 0.20 }
        Cast(ORE, "Copper Vein", "Cast-3")
        t:Check(Count() == 2, "Erzfund nicht als neuer Punkt gespeichert (" .. Count() .. ")")

        -- Ignored: no SUCCEEDED, different GUID, other unit, non-gathering spell.
        t:Fire("UNIT_SPELLCAST_SENT", "player", "Silverleaf", "Cast-4", HERB)
        t:Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-other", HERB)
        t:Fire("UNIT_SPELLCAST_SENT", "target", "Silverleaf", "Cast-5", HERB)
        t:Fire("UNIT_SPELLCAST_SUCCEEDED", "target", "Cast-5", HERB)
        Cast(133, "Silverleaf", "Cast-6") -- Fireball
        t:Check(Count() == 2, "fremder/abgebrochener Zauber wurde gespeichert (" .. Count() .. ")")

        -- Recording off.
        gather.db.record = false
        w.position = { x = 0.10, y = 0.10 }
        Cast(HERB, "Silverleaf", "Cast-7")
        t:Check(Count() == 2, "Aufzeichnen aus, trotzdem gespeichert")
        gather.db.record = true

        -- No position (instance): nothing recorded, no error.
        local savedMap = w.mapID
        w.mapID = nil
        Cast(HERB, "Silverleaf", "Cast-8")
        w.mapID = savedMap
        t:Check(Count() == 2, "Fund ohne Position gespeichert")

        -- "Only my professions": no profession -> nothing visible; Herbalism -> only herbs.
        gather.db.ownProfessions = true
        w.professions = {}
        t:Fire("SKILL_LINES_CHANGED")
        t:Check(#gather:GetVisibleNodes(mapID) == 0, "ohne Sammelberuf sind Punkte sichtbar")
        w.professions = { { name = "Herbalism", rank = 75, skillLine = 182 } }
        t:Fire("SKILL_LINES_CHANGED")
        local visible = gather:GetVisibleNodes(mapID)
        t:Check(#visible == 1 and visible[1].kind == "herb", "Kräuterkunde: " .. #visible .. " sichtbare Punkte statt 1 Kraut")
        t:Check(gather:GetProfessionRank(182) == 75, "Fertigkeit Kräuterkunde nicht gelesen")
        gather.db.ownProfessions = false
        t:Check(#gather:GetVisibleNodes(mapID) == 2, "Filter „nur eigene Berufe“ aus, trotzdem gefiltert")

        t:ClearChat()
        t:Slash("/fbr gather")
        t:Check(t:ChatContains("Peacebloom"), "/fbr gather zeigt den Fund nicht")
        t:Slash("/fbr gather clear")
        t:Check(Count() == 0, "/fbr gather clear hat nicht gelöscht")

        w.position, w.professions = { x = 0.5, y = 0.5 }, {}
        gather.db.ownProfessions = true
    end,
}
