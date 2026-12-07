-- Other UI add-ons (Core/Compat.lua): parts they take over step back (ns:GetConflict), one chat notice per
-- add-on after login, option "Respect other UI add-ons" off = nothing steps back. Without dummies every part
-- stays ours. run.sh adds empty dummy add-ons from fixtures/compat (--extra) for the runs with conflicts.
local PARTS = { "actionBars", "hud", "unitFrames", "castBar", "bags", "minimap", "windows", "tooltips", "layout" }

-- Expected owner per part for the loaded dummies (first match in the CONFLICTS list wins).
local function Expected(t)
    local loaded = function(name) return t:Loaded(name) end
    if loaded("ElvUI") then
        local all = {}
        for _, part in ipairs(PARTS) do
            all[part] = "ElvUI"
        end
        return all, { "ElvUI" }
    end
    local expected, owners = {}, {}
    local function Take(addon, ...)
        if loaded(addon) then
            owners[#owners + 1] = addon
            for i = 1, select("#", ...) do
                expected[select(i, ...)] = addon
            end
        end
    end
    Take("Bartender4", "actionBars", "hud")
    Take("Bagnon", "bags")
    Take("TipTac", "tooltips")
    Take("SexyMap", "minimap")
    if not expected.minimap then
        Take("BasicMinimap", "minimap")
    end
    return expected, owners
end

return {
    name = "compat",
    run = function(t)
        local ns = t.ns
        local expected, owners = Expected(t)
        for _, part in ipairs(PARTS) do
            local got = ns:GetConflict(part)
            t:Check(got == expected[part], ("GetConflict(%q) = %s, erwartet %s"):format(part, tostring(got),
                tostring(expected[part])))
        end
        t:Check(ns:GetConflict("noSuchPart") == nil, "unbekannter Bereich meldet einen Konflikt")

        -- Login notice (4 s after PLAYER_LOGIN, 01_login has advanced past it): one line per owner.
        t:Advance(5)
        for _, addon in ipairs(owners) do
            t:Check(t:ChatContains(addon), "kein Hinweis im Chat für " .. addon)
        end
        -- Add-ons without a conflicting part (dummies Questie, Details, WeakAuras): never named in the notice.
        for _, addon in ipairs({ "Questie", "Details", "WeakAuras" }) do
            if t:Loaded(addon) then
                t:Check(not t:ChatContains(addon), "Kompatibilitätshinweis für " .. addon .. ", das nichts übernimmt")
            end
        end
        if #owners == 0 then
            t:Check(not t:ChatContains("ElvUI") and not t:ChatContains("Bartender4"),
                "Kompatibilitätshinweis ohne Fremd-Addon")
        end

        -- The styling modules really step back.
        local bars = t:Module("Bars")
        if bars and bars.enabled and bars.db.modernButtons then
            t:Check(bars:StylesButtons() == (expected.actionBars == nil),
                "Bars:StylesButtons() beachtet den Konflikt für Aktionsknöpfe nicht")
        end
        local frames = t:Module("Frames")
        if frames and frames.enabled and frames.db.bags and ns:HasRetailArt() then
            t:Check(frames:IsGroupActive("bags") == (expected.bags == nil),
                "Frames:IsGroupActive(\"bags\") beachtet den Konflikt für Taschen nicht")
        end

        -- Option off: every part is ours again; back on: conflicts return (cache survives).
        local settings = ns:GetUISettings()
        local before = settings.respectOtherAddons
        settings.respectOtherAddons = false
        for _, part in ipairs(PARTS) do
            t:Check(ns:GetConflict(part) == nil, "Option „andere Addons respektieren“ aus, trotzdem Konflikt: " .. part)
        end
        settings.respectOtherAddons = before
        for part, addon in pairs(expected) do
            t:Check(ns:GetConflict(part) == addon, "Konflikt nach erneutem Einschalten weg: " .. part)
        end
    end,
}
