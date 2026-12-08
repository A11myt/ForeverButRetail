local addonName, ns = ...

-- Other UI add-ons that replace a part we style (release plan item 6): that part steps back on its
-- own, so the two do not fight over the same frames. Option "Respect other UI add-ons" (General)
-- turns this off; it applies after /reload. Public API: ns:GetConflict(part).

local L = ns.L

-- part = add-ons (folder names) that take it over. Checked and deliberately not listed (2026-12-06):
-- Details!, WeakAuras (replace nothing we style), Questie (only its tracker, moved by Setup/TrackerAvoid.lua).
local CONFLICTS = {
    actionBars = { "ElvUI", "Bartender4", "Dominos", "Masque" },
    hud = { "ElvUI", "Bartender4", "Dominos" },
    unitFrames = { "ElvUI", "ShadowedUnitFrames", "PitBull4", "XPerl", "UnhaltedUnitFrames" },
    castBar = { "ElvUI", "Quartz", "Gnosis" },
    bags = { "ElvUI", "Bagnon", "AdiBags", "ArkInventory", "BetterBags", "Baganator" },
    minimap = { "ElvUI", "SexyMap", "BasicMinimap" },
    worldmap = { "Mapster", "Leatrix_Maps", "Carbonite", "Carbonite_Maps" },
    windows = { "ElvUI", "Aurora", "AddOnSkins" },
    tooltips = { "ElvUI", "TipTac", "TinyTooltip" },
    layout = { "ElvUI" },
}
-- Parts in the order of the login notice.
local PART_ORDER = { "actionBars", "hud", "unitFrames", "castBar", "bags", "minimap", "worldmap", "windows", "tooltips", "layout" }
local NOTICE_DELAY = 4
-- Read by the bug report (Core/Report.lua).
ns.COMPAT_PARTS = PART_ORDER

-- Add-ons load before PLAYER_LOGIN and do not change during the session: cached per part.
local found = {}

local function IsLoaded(name)
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded(name) == true
end

-- Name of the loaded add-on that took over this part, or nil.
function ns:GetConflict(part)
    local settings = self:GetUISettings()
    if not settings or settings.respectOtherAddons == false or not CONFLICTS[part] then
        return nil
    end
    if found[part] == nil then
        found[part] = false
        for _, name in ipairs(CONFLICTS[part]) do
            if IsLoaded(name) then
                found[part] = name
                break
            end
        end
    end
    return found[part] or nil
end

-- One chat line per login: which parts stepped back for which add-on.
local function PrintNotice()
    local byAddon, order = {}, {}
    for _, part in ipairs(PART_ORDER) do
        local addon = ns:GetConflict(part)
        if addon then
            if not byAddon[addon] then
                byAddon[addon] = {}
                order[#order + 1] = addon
            end
            table.insert(byAddon[addon], L["Compat_Part_" .. part])
        end
    end
    for _, addon in ipairs(order) do
        ns:Print(L["Compat_Notice"], addon, table.concat(byAddon[addon], ", "))
    end
end

local owner = {}
ns:RegisterEvent("PLAYER_LOGIN", owner, function()
    ns:UnregisterEvent("PLAYER_LOGIN", owner)
    C_Timer.After(NOTICE_DELAY, function()
        ns:SafeCall(PrintNotice)
    end)
end)
