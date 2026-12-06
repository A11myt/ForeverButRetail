-- Simulator dummy (own code, not Questie's): like the real add-on, the tracker frame "Questie_BaseFrame"
-- appears only after login and sits at the right edge of the screen, over MultiBarRight/MultiBarLeft.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local tracker = CreateFrame("Frame", "Questie_BaseFrame", UIParent)
    tracker:SetSize(280, 400)
    tracker:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -10, -200)
end)
