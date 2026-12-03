-- Flight master: TAXIMAP_OPENED, TakeTaxiNode (hooked), control lost, flight, landing → duration learned.
return {
    name = "flight",
    needs = "ForeverButRetail_FlightTimer",
    run = function(t)
        local w = t.world
        local flight = t:Module("FlightTimer")
        if not t:Check(flight and flight.enabled, "Modul FlightTimer nicht aktiv") then
            return
        end
        w.taxi.nodes = {
            { name = "Stormwind, Elwynn", type = "CURRENT", x = 0.4, y = 0.6 },
            { name = "Sentinel Hill, Westfall", type = "REACHABLE", x = 0.35, y = 0.7 },
        }
        t:Fire("TAXIMAP_OPENED", 0)
        -- Hovering a node on the classic flight map adds the time line to the tooltip.
        local button = t.sim:CreateWidget("Button", nil, t.env.UIParent, nil, true)
        button:SetID(2)
        t.env.GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
        if t.env.TaxiNodeOnButtonEnter then
            t:CallBlizzard("TaxiNodeOnButtonEnter", button)
        end
        t:CallBlizzard("TakeTaxiNode", 2)
        t:Fire("TAXIMAP_CLOSED")
        t:Fire("PLAYER_CONTROL_LOST")
        w.onTaxi = true
        t:Advance(2)
        t:Check(flight.charDB.current ~= nil, "Flug wurde nicht gestartet (charDB.current fehlt)")
        t:Advance(60, 0.5)
        w.onTaxi = false
        t:Fire("PLAYER_CONTROL_GAINED")
        t:Advance(2)
        t:Check(flight.charDB.current == nil, "Flug nach Landung nicht beendet")
        local learned = 0
        for _, duration in pairs(flight.db.flights or {}) do
            learned = learned + 1
            t:Check(duration >= 55 and duration <= 70, "gelernte Flugzeit unplausibel: " .. tostring(duration))
        end
        t:Check(learned == 1, "Flugzeit nicht gelernt (Anzahl " .. learned .. ")")
        -- Second visit: the tooltip now knows the time.
        t:Fire("TAXIMAP_OPENED", 0)
        t:Fire("TAXIMAP_CLOSED")
        w.taxi.nodes = {}
    end,
}
