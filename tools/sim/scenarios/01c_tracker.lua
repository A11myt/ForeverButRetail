-- Foreign quest tracker over the right action bars (Modules/Setup/TrackerAvoid.lua) with the Questie dummy
-- from fixtures/compat (run.sh --extra). The simulator has no layout engine (every anchored frame reports the
-- screen center), so tracker and bars always overlap: checked is the anchor TrackerAvoid sets, not pixels.
local QUESTIE_X = -10

local function AnchorX(frame)
    local _, _, _, x = frame:GetPoint(1)
    return x or 0
end

return {
    name = "tracker",
    needs = "Questie",
    run = function(t)
        local setup = t:Module("Setup")
        if not (setup and setup.enabled) then
            return
        end
        local bar = t.env.MultiBarRight
        bar:SetSize(40, 480)
        bar:SetPoint("RIGHT", t.env.UIParent, "RIGHT", 0, 0)
        bar:Show()

        local tracker = t.env.Questie_BaseFrame
        if not t:Check(tracker ~= nil, "Questie-Attrappe hat Questie_BaseFrame nach dem Login nicht erzeugt") then
            return
        end
        -- 01_login advanced 5 s: the 2 s and 5 s searches have run.
        t:Advance(1)
        t:Check(tracker.comfyAvoidHooked == true, "TrackerAvoid hat den Questie-Tracker nicht gefunden")
        t:Check(AnchorX(tracker) < QUESTIE_X, "Tracker wurde nicht nach links neben die Leisten geschoben")
        t:Check(tracker.comfyAnchor and tracker.comfyAnchor[4] == QUESTIE_X,
            "TrackerAvoid hat Questies eigenen Anker überschrieben")

        -- Questie places it again (e.g. after a reload of its settings): shifted again, own anchor kept.
        tracker:SetPoint("TOPRIGHT", t.env.UIParent, "TOPRIGHT", -20, -250)
        t:Check(tracker.comfyAnchor[4] == -20 and AnchorX(tracker) < -20,
            "neuer Anker von Questie wird nicht übernommen und verschoben")

        -- Never while the user drags it: the spot stays exactly where Questie put it.
        tracker.isMoving = true
        tracker:SetPoint("TOPRIGHT", t.env.UIParent, "TOPRIGHT", -30, -250)
        t:Check(AnchorX(tracker) == -30, "Tracker wird beim Ziehen verschoben")
        tracker.isMoving = nil

        -- Option off: Questie's own anchor without shift; on again: shifted.
        setup.db.avoidBars = false
        setup:AdjustTrackers()
        t:Check(AnchorX(tracker) == -30, "Option aus, Tracker trotzdem verschoben")
        setup.db.avoidBars = true
        setup:AdjustTrackers()
        t:Check(AnchorX(tracker) < -30, "Option wieder an, Tracker nicht verschoben")

        -- Bar hidden (Edit Mode, never in combat): nothing to avoid, back to Questie's anchor.
        bar:Hide()
        t:Check(AnchorX(tracker) == -30, "rechte Leiste aus, Tracker bleibt verschoben")
        bar:Show()
        t:Check(AnchorX(tracker) < -30, "rechte Leiste wieder an, Tracker nicht verschoben")
    end,
}
