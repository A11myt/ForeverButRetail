-- Logout (also /reload): PLAYER_LEAVING_WORLD and PLAYER_LOGOUT; SavedVariables must be serializable.
return {
    name = "logout",
    run = function(t)
        t:Fire("PLAYER_LEAVING_WORLD")
        t:Fire("PLAYER_LOGOUT")
        t:Check(t.env.ForeverButRetailDB ~= nil, "ForeverButRetailDB fehlt beim Logout")
    end,
}
