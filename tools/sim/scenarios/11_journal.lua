-- Journal: entering a known dungeon prints the entry hint and a won ENCOUNTER_END logs the boss kill;
-- an unknown instance is written to db.discovered (with encounter and boss NPC); /fbr journal opens the
-- window and the debug/entrances commands run.
return {
    name = "journal",
    needs = "ForeverButRetail_Journal",
    run = function(t)
        local w = t.world
        local journal = t:Module("Journal")
        if not t:Check(journal and journal.enabled, "Modul Journal nicht aktiv") then
            return
        end
        t:Check(#(journal:GetEntries() or {}) > 0, "Journal hat keine Einträge (Data/Dungeons.lua)")
        local savedInstance, savedZone = w.instance, w.zone

        -- Known dungeon: The Deadmines (instance 36), boss Rhahk'Zor (NPC 644).
        w.instance = { name = "The Deadmines", type = "party", difficultyID = 1, instanceID = 36 }
        w.zone = "The Deadmines"
        journal.db.entryHint = true
        t:ClearChat()
        t:Fire("ZONE_CHANGED_NEW_AREA")
        local hinted = t:ChatContains("Deadmines") or t:ChatContains("Todesminen") -- enUS / deDE
        t:Check(hinted, "kein Dungeon-Hinweis beim Betreten der Todesminen")
        t:ClearChat()
        t:Fire("ZONE_CHANGED_NEW_AREA")
        t:Check(not (t:ChatContains("Deadmines") or t:ChatContains("Todesminen")), "Dungeon-Hinweis doppelt bei erneutem Zonenwechsel")
        t:Fire("ENCOUNTER_END", 1000, "Rhahk'Zor", 1, 5, 1, { { creatureID = 644 } })
        t:Check(journal:IsBossKilled("DM", "rhahkzor"), "Bosskill Rhahk'Zor nicht eingetragen")
        t:Check(not journal.db.discovered[36], "bekannte Instanz wurde als neu erfasst")
        -- A wipe (success = 0) is no kill.
        t:Fire("ENCOUNTER_END", 1001, "Sneed's Shredder", 1, 5, 0, { { creatureID = 642 } })
        t:Check(not journal:IsBossKilled("DM", "sneedshredder"), "Wipe wurde als Kill gezählt")

        -- Unknown instance: recorded for Data/Dungeons.lua.
        local NEW_ID = 99999
        w.instance = { name = "Sim Unknown Hold", type = "party", difficultyID = 1, instanceID = NEW_ID }
        w.zone = "Sim Unknown Hold"
        t:Fire("ZONE_CHANGED_NEW_AREA")
        local entry = journal.db.discovered[NEW_ID]
        if t:Check(entry ~= nil, "unbekannte Instanz nicht in discovered") then
            t:Check(entry.name == "Sim Unknown Hold" and entry.type == "party", "discovered: Name/Typ falsch")
            t:Fire("ENCOUNTER_END", 4242, "Sim Warden", 1, 5, 1, { { creatureID = 777001 } })
            t:Check(entry.encounters[4242] == "Sim Warden", "Bosskampf nicht in discovered.encounters")
            t:Check(entry.bossNpcs[777001] == 4242, "Boss-NPC nicht dem Kampf zugeordnet")
            t:Check(journal:IsBossKilled("i" .. NEW_ID, "e4242"), "Kill im neuen Dungeon nicht eingetragen")
        end
        -- Secret/odd payloads must not error.
        t:Fire("ENCOUNTER_END", 4243, "Sim Adds", 1, 5, 1, {})

        -- Window and slash commands.
        t:Slash("/fbr journal")
        t:Slash("/fbr journal debug")
        t:Slash("/fbr journal entrances")
        t:Advance(1)
        journal:HideWindow()

        -- Back to the open world: no hint, no new discovered entry.
        w.instance, w.zone = savedInstance, savedZone
        t:Fire("ZONE_CHANGED_NEW_AREA")
        t:Check(journal.db.discovered[0] == nil, "offene Welt wurde als Instanz erfasst")
        journal.db.discovered[NEW_ID] = nil
        journal.db.killLog.DM, journal.db.killLog["i" .. NEW_ID] = nil, nil
    end,
}
