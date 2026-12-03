-- Merchant: grey items are sold in batches, repair with own gold, fast loot takes every unlocked slot.
return {
    name = "merchant",
    needs = "ForeverButRetail_Merchant",
    run = function(t)
        local w = t.world
        local merchant = t:Module("Merchant")
        if not t:Check(merchant and merchant.enabled, "Modul Merchant nicht aktiv") then
            return
        end
        w.items[2211] = { name = "Grey Junk", quality = 0, sellPrice = 50 }
        w.items[2212] = { name = "Green Ring", quality = 2, sellPrice = 900 }
        for slot = 1, 12 do
            w.bags[0][slot] = { itemID = 2211, count = 2 }
        end
        w.bags[0][13] = { itemID = 2212, count = 1 }
        w.merchant = { canRepair = true, repairCost = 1500, guildRepair = false }
        local moneyBefore = w.player.money
        t:ClearChat()

        t:Fire("MERCHANT_SHOW")
        t:Advance(2)
        local grey = 0
        for slot = 1, 16 do
            if w.bags[0][slot] and w.bags[0][slot].itemID == 2211 then
                grey = grey + 1
            end
        end
        t:Check(grey == 0, ("graue Gegenstände nicht verkauft: %d übrig"):format(grey))
        t:Check(w.bags[0][13] ~= nil, "nicht-grauer Gegenstand wurde verkauft")
        t:Check(t:Calls("C_Container.UseContainerItem") == 12, "UseContainerItem-Aufrufe: " .. t:Calls("C_Container.UseContainerItem"))
        t:Check(w.merchant.repairCost == 0, "nicht repariert")
        t:Check(w.player.money == moneyBefore + 12 * 2 * 50 - 1500, "Geldbilanz stimmt nicht: " .. (w.player.money - moneyBefore))
        t:Check(t:ChatContains("1500") or t:ChatContains("0g 15s 0c"), "keine Reparatur-Meldung im Chat")
        t:Fire("MERCHANT_CLOSED")

        -- Guild repair first, own gold as fallback when the guild cannot pay.
        w.guild = true
        w.merchant = { canRepair = true, repairCost = 800, guildRepair = true }
        t:Fire("MERCHANT_SHOW")
        t:Advance(1)
        t:Check(w.merchant.repairCost == 0, "Gildenreparatur hat nicht repariert")
        local guildCalls = 0
        for _, args in ipairs(t:CallArgs("RepairAllItems")) do
            if args[1] == true then
                guildCalls = guildCalls + 1
            end
        end
        t:Check(guildCalls == 1, "RepairAllItems(true) nicht genau einmal aufgerufen")
        t:Fire("MERCHANT_CLOSED")
        w.guild = false
        w.merchant = nil

        -- Fast loot (only with auto loot, LOOT_READY autoLoot = true).
        w.loot = { { name = "Copper", coin = true }, { name = "Linen", itemID = 2589 } }
        t:Fire("LOOT_READY", true)
        t:Check(t:Calls("LootSlot") == 2, "schnelles Plündern: LootSlot-Aufrufe " .. t:Calls("LootSlot"))
        t:Fire("LOOT_CLOSED")
        w.loot = {}
    end,
}
