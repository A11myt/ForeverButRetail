local addonName = ...
local ns = ForeverButRetail

-- Deliberately broken extension: tools/sim/selftest.sh checks that the simulator reports every problem.
-- Each line is tagged with the error kind the simulator must report (see selftest.sh).

LeakedGlobal = true -- EXPECT: global

local Broken = ns:RegisterModule("SimBroken", {})

function Broken:OnEnable()
    GameTooltip_Hide = function() end -- EXPECT: taint
    C_Map.GetBestMapForUnitTypo("player") -- EXPECT: undocumented C_ call (nil call)
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
        C_Timer.After(0.5, function()
            ActionButton1:Hide() -- EXPECT: blocked (protected frame in combat)
            ActionButton1:SetPoint("CENTER") -- EXPECT: blocked
            pcall(ActionButton2.Hide, ActionButton2) -- EXPECT: blocked (through pcall)
        end)
    end
end)
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
pcall(frame.RegisterEvent, frame, "NOT_A_REAL_EVENT") -- swallowed by pcall: must not be reported
frame:RegisterEvent("PLAYER_LOGIN_TYPO") -- EXPECT: unknown event
