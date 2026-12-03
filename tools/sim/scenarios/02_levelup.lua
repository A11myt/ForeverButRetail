-- Level-up: PLAYER_LEVEL_UP with the Forever payload (AGENTS.md), banner shows and fades out again.
return {
    name = "levelup",
    needs = "ForeverButRetail_LevelUp",
    run = function(t)
        local levelUp = t:Module("LevelUp")
        if not t:Check(levelUp and levelUp.enabled, "Modul LevelUp nicht aktiv") then
            return
        end
        t.world.player.level = 11
        -- level, healthDelta, powerDelta, numNewTalents, numNewPvpTalentSlots, str, agi, sta, int, spi
        t:Fire("PLAYER_LEVEL_UP", 11, 18, 15, 1, 0, 1, 2, 2, 1, 1)
        local banner = levelUp.banner
        if t:Check(banner ~= nil, "kein Level-Up-Banner erzeugt") then
            t:Check(banner:IsShown(), "Level-Up-Banner nicht sichtbar")
            t:Check(tostring(banner.level:GetText()) == "11", "Banner zeigt falsches Level: " .. tostring(banner.level:GetText()))
        end
        t:Advance(levelUp.db.duration + 2)
        -- Preview via slash command (same path as the options button).
        t:Slash("/fbr levelup")
        t:Advance(1)
    end,
}
