-- Reputation: on a reputation gain the watched faction follows (FACTION_STANDING_CHANGED), headers and
-- maxed factions are skipped.
return {
    name = "reputation",
    needs = "ForeverButRetail_Reputation",
    run = function(t)
        local w = t.world
        local reputation = t:Module("Reputation")
        if not t:Check(reputation and reputation.enabled, "Modul Reputation nicht aktiv") then
            return
        end
        w.factions[72] = { name = "Stormwind", reaction = 5, standing = 1200, next = 6000 }
        w.factions[469] = { name = "Alliance", isHeader = true }
        w.factions[47] = { name = "Ironforge", reaction = 8, standing = 999, next = 999 }
        w.watchedFaction = nil

        t:Fire("FACTION_STANDING_CHANGED", 72, 1250)
        t:Check(w.watchedFaction == 72, "Rufleiste folgt dem Rufgewinn nicht (watched=" .. tostring(w.watchedFaction) .. ")")
        t:Fire("FACTION_STANDING_CHANGED", 469, 0)
        t:Check(w.watchedFaction == 72, "Kopfzeile (Header) wurde beobachtet")
        if reputation.db.skipMax then
            t:Fire("FACTION_STANDING_CHANGED", 47, 999)
            t:Check(w.watchedFaction == 72, "ehrfürchtige Fraktion wurde beobachtet, obwohl skipMax an ist")
        end
        t:Fire("FACTION_STANDING_CHANGED", 0, 0)
        w.factions, w.watchedFaction = {}, nil
    end,
}
