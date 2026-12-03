-- Combat: enter/leave combat. Protected frames must not be changed while locked (the simulator reports
-- ADDON_ACTION_BLOCKED), work queued with ns:RunOutOfCombat runs after PLAYER_REGEN_ENABLED.
return {
    name = "combat",
    run = function(t)
        local ns = t.ns
        t:Combat(true)
        t:Check(t.env.InCombatLockdown(), "InCombatLockdown() im Kampf false")
        local ran = false
        ns:RunOutOfCombat(function() ran = true end, "sim-test")
        t:Check(not ran, "RunOutOfCombat lief im Kampf sofort")
        -- Things players do in combat: open the options, level up, layout/edit-mode events.
        t:Fire("PLAYER_LEVEL_UP", t.world.player.level, 1, 1, 0, 0, 0, 0, 0, 0, 0)
        t:Fire("EDIT_MODE_LAYOUTS_UPDATED", nil, false)
        t:Fire("PLAYER_ENTERING_WORLD", false, false)
        t:Fire("UPDATE_BINDINGS")
        t:Fire("CVAR_UPDATE", "uiScale", "1")
        t:Slash("/fbr")
        t:Advance(3)
        t:Combat(false)
        t:Check(ran, "RunOutOfCombat lief nach dem Kampf nicht")
        t:Advance(1)
    end,
}
