-- Class trainer: Blizzard_TrainerUI loads on demand, TRAINER_SHOW/UPDATE, services are dumped and rated.
return {
    name = "trainer",
    needs = "ForeverButRetail_Trainer",
    run = function(t)
        local w = t.world
        local trainer = t:Module("Trainer")
        if not t:Check(trainer and trainer.enabled, "Modul Trainer nicht aktiv") then
            return
        end
        -- Two rated spells of the player's class (Data/<Class>.lua) plus one unknown Forever ability.
        local rated = {}
        for spellID in pairs(t.ns.TrainerData and t.ns.TrainerData[w.player.class] or {}) do
            rated[#rated + 1] = spellID
        end
        table.sort(rated)
        if not t:Check(#rated >= 2, "keine Lehrer-Daten für " .. w.player.class) then
            return
        end
        w.spellNames = { [rated[1]] = "Sim Spell A", [rated[2]] = "Sim Spell B" }
        w.trainer = { services = {
            { name = "Sim Spell A", rank = "Rank 3", category = "available", cost = 1000, level = 10 },
            { name = "Sim Spell B", rank = "", category = "available", cost = 500, level = 4 },
            { name = "Sim Unknown Ability", rank = "", category = "unavailable", cost = 2000, level = 12 },
        } }
        t.env.C_AddOns.LoadAddOn("Blizzard_TrainerUI")
        t:Fire("TRAINER_SHOW")
        t:Show("ClassTrainerFrame")
        t:Fire("TRAINER_UPDATE")
        t:Advance(1)
        local dump = trainer.db.trainerDump and trainer.db.trainerDump[w.player.class]
        local count = 0
        for _ in pairs(dump and dump.services or {}) do
            count = count + 1
        end
        t:Check(count == 3, "Lehrer-Dump hat " .. count .. " statt 3 Einträge")
        local rating = trainer:GetServiceRating(1)
        t:Check(rating ~= nil, "bewertete Fähigkeit hat keine Bewertung (Spell " .. rated[1] .. ")")
        local unrated = trainer:GetUnratedServices()
        t:Check(#unrated == 1 and unrated[1] == "Sim Unknown Ability", "unbewertete Fähigkeiten: " .. table.concat(unrated, ", "))
        t:Slash("/fbr trainer")
        t:Hide("ClassTrainerFrame")
        t:Fire("TRAINER_CLOSED")
        w.trainer = nil
    end,
}
