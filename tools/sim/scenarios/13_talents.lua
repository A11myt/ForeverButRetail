-- Talents: the slash commands (status, dump, path, plan clear, apply, help), trait events and a level-up
-- reminder run without errors – also when the client has no talent tree (C_Traits stubs return nil).
return {
    name = "talents",
    needs = "ForeverButRetail_Talents",
    run = function(t)
        local talents = t:Module("Talents")
        if not t:Check(talents and talents.enabled, "Modul Talents nicht aktiv") then
            return
        end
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
    end,
}
