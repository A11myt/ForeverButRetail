-- Simulator dummy (own code, not SexyMap's): like a real minimap add-on it places the header buttons
-- itself after login. ForeverButRetail must leave these anchors alone (ns:GetConflict("minimap")).
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local cluster = MinimapCluster
    local places = {
        { cluster and cluster.ZoneTextButton, "TOP", Minimap, "TOP", 0, 18, 140, 14 },
        { GameTimeFrame, "TOPRIGHT", Minimap, "TOPRIGHT", 6, 6, 24, 24 },
        { AddonCompartmentFrame, "BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 4, -4, 20, 20 },
    }
    for _, place in ipairs(places) do
        local frame, point, relativeTo, relativePoint, x, y, width, height = unpack(place)
        if frame and relativeTo then
            frame:ClearAllPoints()
            frame:SetPoint(point, relativeTo, relativePoint, x, y)
            frame:SetSize(width, height)
        end
    end
end)
