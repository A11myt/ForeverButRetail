-- Tooltips and item buttons: unit/item tooltips run the TooltipDataProcessor post calls, Blizzard's
-- SetItemButtonQuality (hooked by ItemLevel) is called for a bag button like the container frame does.
return {
    name = "tooltips",
    run = function(t)
        local w, env = t.world, t.env
        w.items[2213] = { name = "Sim Helm", quality = 3, level = 25, equipLoc = "INVTYPE_HEAD", classID = 4 }
        w.units.target = { name = "Other", class = "MAGE", level = 12, guid = "Player-1-00000002", isPlayer = true,
            faction = "Alliance" }
        w.units.targettarget = w.units.target

        local tooltip = env.GameTooltip
        tooltip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
        tooltip:SetUnit("target")
        local tooltips = t:Module("Tooltips")
        if tooltips and tooltips.enabled then
            t:Check(tooltip:NumLines() >= 1, "Einheiten-Tooltip ohne Zeilen")
        end
        tooltip:Hide()

        tooltip:SetOwner(env.UIParent, "ANCHOR_CURSOR")
        tooltip:SetItemByID(2213)
        if tooltips and tooltips.enabled and tooltips.db.itemLevel then
            local found = false
            for index = 1, tooltip:NumLines() do
                local line = env["GameTooltipTextLeft" .. index]
                if line and tostring(line:GetText()):find("25", 1, true) then
                    found = true
                end
            end
            t:Check(found, "Gegenstandsstufe 25 fehlt im Item-Tooltip")
        end
        tooltip:Hide()

        -- Bag button like ContainerFrame: SetItemButtonQuality(button, quality, itemIDOrLink).
        local button = t.sim:CreateWidget("Button", "SimBagButton1", env.UIParent, nil, true)
        if env.SetItemButtonQuality then
            t:CallBlizzard("SetItemButtonQuality", button, 3, 2213)
        end
        t:Show("CharacterFrame")
        t:Fire("PLAYER_EQUIPMENT_CHANGED", 1, false)
        t:Fire("PLAYER_AVG_ITEM_LEVEL_UPDATE")
        -- Off and on again in the options: the average still follows equipment changes.
        if t:Module("ItemLevel") then
            t.ns:SetModuleEnabled("ItemLevel", false)
            t.ns:SetModuleEnabled("ItemLevel", true)
            local before = t:Calls("GetAverageItemLevel")
            t:Fire("PLAYER_EQUIPMENT_CHANGED", 1, false)
            t:Check(t:Calls("GetAverageItemLevel") > before,
                "ItemLevel: Durchschnitt nach Aus/An nicht mehr bei Ausrüstungswechsel aktualisiert")
        end
        t:Hide("CharacterFrame")
        w.units.target, w.units.targettarget = nil, nil
    end,
}
