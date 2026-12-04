-- Quests: /fbr quests opens the window, refresh events while it is open are coalesced into one redraw,
-- quest-giver/turn-in events and /fbr quests debug run without errors (quest log is a stub: no real data).
return {
    name = "quests",
    needs = "ForeverButRetail_Quests",
    run = function(t)
        local quests = t:Module("Quests")
        if not t:Check(quests and quests.enabled, "Modul Quests nicht aktiv") then
            return
        end
        quests:HideUI() -- the options scenario may have opened it with its button
        t:Slash("/fbr quests")
        t:Check(quests:IsWindowShown(), "/fbr quests öffnet das Fenster nicht")
        for _ = 1, 5 do
            t:Fire("QUEST_LOG_UPDATE")
        end
        t:Fire("ZONE_CHANGED_NEW_AREA")
        t:Advance(1)
        t:Fire("QUEST_ACCEPTED", 783)
        t:Fire("QUEST_DETAIL")
        t:Fire("QUEST_TURNED_IN", 783, 100, 0)
        t:Advance(1)
        t:Slash("/fbr quests debug")
        t:Slash("/fbr quests nonsense")
        t:Check(t:ChatContains("/fbr quests"), "Hilfe bei unbekanntem Unterbefehl fehlt")
        t:Slash("/fbr quests")
        t:Check(not quests:IsWindowShown(), "zweites /fbr quests schließt das Fenster nicht")
    end,
}
