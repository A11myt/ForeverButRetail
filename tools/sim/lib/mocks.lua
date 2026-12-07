-- Hand-written mocks: WoW's Lua environment and the APIs whose results drive add-on logic.
-- Everything here reads/writes Sim.world, so scenarios can set up a situation and check the outcome.
-- C_* mocks must be documented in data/api.lua (checked at startup); everything else falls back to stubs.
return function(Sim)
    local G, env, world = Sim.G, Sim.env, Sim.world

    -- World state (scenarios change it) ---------------------------------------------------------------
    world.inCombat = false
    world.locale = Sim.options.locale
    world.player = {
        name = "Simchar", realm = "Simrealm", class = Sim.options.class, classID = 2, level = 10, race = "Human",
        faction = "Alliance", guid = "Player-1-00000001", money = 123456, health = 500, maxHealth = 500,
        powerType = 0, xp = 100, maxXP = 1000,
    }
    world.units = {}              -- unit token -> { name, class, level, guid, isPlayer, dead, faction }
    world.mapID = 1429            -- Elwynn Forest
    world.zone = "Elwynn Forest"
    world.instance = { name = "Eastern Kingdoms", type = "none", difficultyID = 0, instanceID = 0 }
    world.guild = false
    world.cvars = {}
    world.bags = { [0] = {} }      -- bag -> slot -> item { itemID, quality, count, locked, noValue }
    world.bagSize = { [0] = 16, [1] = 0, [2] = 0, [3] = 0, [4] = 0, [5] = 0 }
    world.items = {}               -- itemID -> { name, quality, level, minLevel, sellPrice, equipLoc, classID }
    world.merchant = nil           -- { canRepair, repairCost, guildRepair }
    world.loot = {}                -- list of { name, itemID, quantity, quality, coin }
    world.onTaxi = false
    world.taxi = { nodes = {}, mapID = 1415 } -- nodes: { name, type, x, y }
    world.trainer = nil            -- { services = { { name, rank, category, cost, level } }, tradeskill }
    world.spells = {}              -- known spell IDs
    world.position = { x = 0.5, y = 0.5 } -- player position on world.mapID (0..1)
    world.mapSize = { 3470, 2314 } -- world size of world.mapID in yards, false = none (some instance maps)
    world.professions = {}         -- list of { name, rank, maxRank, skillLine } (prof1, prof2)

    local function Player(unit)
        return unit == "player" or (unit and world.units[unit] and world.units[unit].isMe)
    end

    -- Lua environment of the client ---------------------------------------------------------------------
    for _, name in ipairs({ "assert", "error", "ipairs", "next", "pairs", "pcall", "rawequal", "rawget", "rawset",
        "select", "setmetatable", "getmetatable", "tonumber", "tostring", "type", "unpack", "xpcall", "loadstring",
        "string", "table", "math", "coroutine", "_VERSION", "collectgarbage", "gcinfo", "setfenv", "getfenv" }) do
        G[name] = _G[name]
    end
    -- WoW's extra string/table/math aliases.
    local aliases = {
        strsub = string.sub, strlen = string.len, strlower = string.lower, strupper = string.upper,
        strfind = string.find, strmatch = string.match, strrep = string.rep, strrev = string.reverse,
        strbyte = string.byte, strchar = string.char, format = string.format, gsub = string.gsub,
        gmatch = string.gmatch, tinsert = table.insert, tremove = table.remove, sort = table.sort,
        tContains = nil, floor = math.floor, ceil = math.ceil, abs = math.abs, min = math.min, max = math.max,
        sqrt = math.sqrt, random = math.random, mod = math.fmod, exp = math.exp, log = math.log,
        getn = table.getn, date = os.date,
    }
    for name, func in pairs(aliases) do
        G[name] = func
    end
    function G.time(t)
        return t and os.time(t) or (1767225600 + math.floor(Sim.now))
    end
    function G.wipe(tbl)
        for key in pairs(tbl) do
            tbl[key] = nil
        end
        return tbl
    end
    G.table.wipe = G.wipe
    function G.strtrim(s, chars)
        chars = chars and ("[" .. chars:gsub("[%]%%%-%^]", "%%%0") .. "]") or "%s"
        return (s:gsub("^" .. chars .. "+", ""):gsub(chars .. "+$", ""))
    end
    function G.strsplit(delimiter, text, limit)
        local parts, pattern = {}, "([^" .. delimiter:gsub("[%]%%%-%^]", "%%%0") .. "]*)"
        local start = 1
        while true do
            if limit and #parts == limit - 1 then
                parts[#parts + 1] = text:sub(start)
                break
            end
            local s, e = text:find("[" .. delimiter:gsub("[%]%%%-%^]", "%%%0") .. "]", start)
            if not s then
                parts[#parts + 1] = text:sub(start)
                break
            end
            parts[#parts + 1] = text:sub(start, s - 1)
            start = e + 1
        end
        local _ = pattern
        return unpack(parts)
    end
    function G.strjoin(delimiter, ...)
        return table.concat({ ... }, delimiter)
    end
    function G.strconcat(...)
        return table.concat({ ... })
    end
    function G.tostringall(...)
        local values = { ... }
        for i = 1, select("#", ...) do
            values[i] = tostring(values[i])
        end
        return unpack(values, 1, select("#", ...))
    end
    string.trim = G.strtrim
    string.split = function(text, delimiter, limit)
        return G.strsplit(delimiter, text, limit)
    end
    string.join = G.strjoin
    G.bit = {
        band = function(a, b)
            local result, bitValue = 0, 1
            while a > 0 and b > 0 do
                if a % 2 == 1 and b % 2 == 1 then
                    result = result + bitValue
                end
                a, b, bitValue = math.floor(a / 2), math.floor(b / 2), bitValue * 2
            end
            return result
        end,
        bor = function(a, b)
            local result, bitValue = 0, 1
            while a > 0 or b > 0 do
                if a % 2 == 1 or b % 2 == 1 then
                    result = result + bitValue
                end
                a, b, bitValue = math.floor(a / 2), math.floor(b / 2), bitValue * 2
            end
            return result
        end,
        lshift = function(a, n) return a * 2 ^ n end,
        rshift = function(a, n) return math.floor(a / 2 ^ n) end,
    }
    function G.print(...)
        local parts = {}
        for i = 1, select("#", ...) do
            parts[i] = tostring((select(i, ...)))
        end
        local line = table.concat(parts, " ")
        Sim.chat[#Sim.chat + 1] = line
        if Sim.options.chat then
            io.stdout:write("    [chat] " .. line:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. "\n")
        end
    end
    function G.debugstack() return debug.traceback("", 2) end
    function G.debugprofilestop() return Sim.now * 1000 end
    function G.issecretvalue() return false end
    function G.securecallfunction(func, ...) return func(...) end
    function G.secureexecuterange(tbl, func, ...)
        for key, value in pairs(tbl) do
            func(key, value, ...)
        end
    end

    local errorHandler = function(message)
        Sim.report:Error("lua", tostring(message):match("^[^\n]*") .. "  [geterrorhandler]",
            debug.traceback(tostring(message), 2))
    end
    function G.geterrorhandler() return errorHandler end
    function G.seterrorhandler(handler) errorHandler = handler end

    -- hooksecurefunc: like the client, the target must already be a function.
    function G.hooksecurefunc(tbl, name, hook)
        if type(tbl) ~= "table" then
            tbl, name, hook = env, tbl, name
        end
        if type(hook) ~= "function" then
            error("Usage: hooksecurefunc([table,] \"functionName\", hookfunc)", 2)
        end
        local original = tbl[name]
        if type(original) ~= "function" then
            error(("hooksecurefunc(): %s is not a function"):format(tostring(name)), 2)
        end
        local wrapper = function(...)
            local results = { original(...) }
            local count = select("#", ...)
            local args = { ... }
            Sim:SafeCall("hook " .. tostring(name), function()
                hook(unpack(args, 1, count))
            end)
            return unpack(results)
        end
        if tbl == env then
            rawset(G, name, wrapper)
        else
            rawset(tbl, name, wrapper)
        end
    end

    -- Enum and Constants from the API documentation; unknown members are reported (they would be nil ingame).
    local function Documented(label, source)
        local result = {}
        for name, values in pairs(source) do
            local copy = {}
            for key, value in pairs(values) do
                copy[key] = value
            end
            result[name] = setmetatable(copy, { __index = function(_, key)
                local addon, where = Sim:AddonCaller(2)
                if addon then
                    Sim.report:Warn("api", label .. name .. "." .. tostring(key), ("%s%s.%s ist nicht dokumentiert (%s, %s)"):format(
                        label, name, tostring(key), addon, where))
                end
            end })
        end
        return setmetatable(result, { __index = function(_, key)
            local addon, where = Sim:AddonCaller(2)
            if addon then
                Sim.report:Warn("api", label .. tostring(key), ("%s%s ist nicht dokumentiert (%s, %s)"):format(label,
                    tostring(key), addon, where))
            end
        end })
    end
    G.Enum = Documented("Enum.", Sim.api.enums)
    G.Constants = Documented("Constants.", Sim.api.constants)

    G.CreateFrame = Sim.CreateFrame
    function G.InCombatLockdown() return world.inCombat end
    world.loggedIn = false
    function G.IsLoggedIn() return world.loggedIn end
    function G.GetTime() return Sim.now end
    function G.GetServerTime() return G.time() end
    function G.GetLocale() return world.locale end
    function G.GetBuildInfo() return "1.60.1", "71139", "Dec 1 2026", 16001, "", "", 16001 end
    function G.GetCursorPosition() return 960, 540 end
    function G.GetPlayerFacing() return 0 end
    function G.GetRealmName() return world.player.realm end
    function G.GetNormalizedRealmName() return world.player.realm end
    function G.IsInGuild() return world.guild end
    function G.IsShiftKeyDown() return false end
    function G.IsControlKeyDown() return false end
    function G.IsAltKeyDown() return false end
    function G.IsModifiedClick() return false end
    function G.IsPartyLFG() return false end
    function G.IsInInstance() return world.instance.type ~= "none", world.instance.type end
    function G.GetInstanceInfo()
        local i = world.instance
        return i.name, i.type, i.difficultyID, "", 5, 0, false, i.instanceID, 0, 0
    end
    function G.GetRealZoneText() return world.zone end
    function G.GetZoneText() return world.zone end
    function G.GetSubZoneText() return "" end
    function G.GetMinimapZoneText() return world.zone end
    function G.PlaySound() return true, 1 end
    function G.GetMoney() return world.player.money end
    function G.GetMoneyString(copper)
        copper = math.floor(copper or 0)
        return ("%dg %ds %dc"):format(math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100)
    end
    function G.BreakUpLargeNumbers(value)
        local text = tostring(math.floor(value or 0))
        local result = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
        return (result:gsub("^,", ""))
    end
    -- Blizzard Lua/C helpers whose real return value the add-ons rely on (stubs would return nil).
    function G.FauxScrollFrame_GetOffset(frame) return frame and frame.offset or 0 end
    function G.GetNumQuestChoices() return 0 end
    function G.GetNumQuestRewards() return 0 end
    function G.GetCVar(name) return env.C_CVar.GetCVar(name) end
    function G.GetCVarBool(name) return env.C_CVar.GetCVarBool(name) end
    function G.SetCVar(name, value) return env.C_CVar.SetCVar(name, value) end
    function G.GetCVarDefault(name) return env.C_CVar.GetCVarDefault(name) end

    -- Units ---------------------------------------------------------------------------------------------
    local CLASS_IDS = { WARRIOR = 1, PALADIN = 2, HUNTER = 3, ROGUE = 4, PRIEST = 5, SHAMAN = 7, MAGE = 8,
        WARLOCK = 9, DRUID = 11 }
    local function Unit(unit)
        if unit == "player" then
            local p = world.player
            return { name = p.name, class = p.class, level = p.level, guid = p.guid, isPlayer = true,
                faction = p.faction, health = p.health, maxHealth = p.maxHealth }
        end
        return world.units[unit]
    end
    function G.UnitExists(unit) return Unit(unit) ~= nil end
    function G.UnitName(unit)
        local u = Unit(unit)
        if u then
            return u.name, u.realm
        end
    end
    function G.UnitFullName(unit) return G.UnitName(unit) end
    function G.UnitClass(unit)
        local u = Unit(unit)
        if u and u.class then
            local class = u.class
            return class:sub(1, 1) .. class:sub(2):lower(), class, CLASS_IDS[class] or 0
        end
    end
    function G.UnitClassBase(unit) return select(2, G.UnitClass(unit)) end
    function G.UnitLevel(unit) local u = Unit(unit) return u and u.level or 0 end
    function G.UnitEffectiveLevel(unit) return G.UnitLevel(unit) end
    function G.UnitGUID(unit) local u = Unit(unit) return u and u.guid end
    function G.UnitIsPlayer(unit) local u = Unit(unit) return u and u.isPlayer or false end
    function G.UnitIsUnit(a, b) return Unit(a) ~= nil and G.UnitGUID(a) == G.UnitGUID(b) end
    function G.UnitIsDead(unit) local u = Unit(unit) return u and u.dead or false end
    function G.UnitIsDeadOrGhost(unit) return G.UnitIsDead(unit) end
    function G.UnitFactionGroup(unit)
        local u = Unit(unit)
        if u and u.faction then
            return u.faction, u.faction
        end
    end
    function G.UnitRace(unit) return "Human", "Human", 1 end
    function G.UnitSex() return 2 end
    function G.UnitHealth(unit) local u = Unit(unit) return u and u.health or 0 end
    function G.UnitHealthMax(unit) local u = Unit(unit) return u and u.maxHealth or 0 end
    function G.UnitPowerType(unit) return world.player.powerType, "MANA" end
    function G.UnitPower() return 100 end
    function G.UnitPowerMax() return 100 end
    function G.UnitXP() return world.player.xp end
    function G.UnitXPMax() return world.player.maxXP end
    function G.UnitOnTaxi(unit) return Player(unit) and world.onTaxi or false end
    function G.UnitAffectingCombat(unit) return Player(unit) and world.inCombat or false end
    function G.UnitInVehicle() return false end
    function G.UnitQuestTrivialLevelRange() return 5 end
    function G.UnitReaction() return 4 end
    function G.UnitCanAttack() return false end
    function G.UnitIsFriend() return true end
    function G.UnitIsConnected(unit) return Unit(unit) ~= nil end
    function G.UnitIsAFK() return false end

    -- Merchant / repair ---------------------------------------------------------------------------------
    function G.CanMerchantRepair() return world.merchant and world.merchant.canRepair or false end
    function G.GetRepairAllCost()
        local m = world.merchant
        if not m then
            return 0, false
        end
        return m.repairCost or 0, (m.repairCost or 0) > 0
    end
    function G.RepairAllItems(guild)
        Sim:RecordCall("RepairAllItems", guild)
        local m = world.merchant
        if not m or not m.canRepair then
            return
        end
        if guild then
            if m.guildRepair then
                m.repairCost = 0
            end
        elseif world.player.money >= (m.repairCost or 0) then
            world.player.money = world.player.money - (m.repairCost or 0)
            m.repairCost = 0
        end
    end
    function G.CanGuildBankRepair() return world.merchant and world.merchant.guildRepair or false end

    -- Items and bags -----------------------------------------------------------------------------------
    local function ItemLink(itemID)
        local item = world.items[itemID]
        return item and ("|cff9d9d9d|Hitem:%d::::::::%d:::::|h[%s]|h|r"):format(itemID, world.player.level, item.name)
    end
    local C_Item = env.C_Item
    function C_Item.GetItemInfo(item)
        local itemID = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
        local i = itemID and world.items[itemID]
        if not i then
            return nil
        end
        return i.name, ItemLink(itemID), i.quality or 1, i.level or 1, i.minLevel or 1, "Armor", "Cloth", 1,
            i.equipLoc or "", 134400, i.sellPrice or 0, i.classID or 4, 1, 0, 0, 0, false
    end
    function C_Item.GetItemInfoInstant(item)
        local itemID = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
        local i = itemID and world.items[itemID]
        if not i then
            return nil
        end
        return itemID, "Armor", "Cloth", i.equipLoc or "", 134400, i.classID or 4, 1
    end
    function C_Item.GetDetailedItemLevelInfo(item)
        local itemID = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
        local i = itemID and world.items[itemID]
        return i and i.level or nil, false, i and i.level or nil
    end
    function C_Item.GetItemQualityByID(item)
        local i = world.items[item]
        return i and i.quality
    end
    function C_Item.DoesItemExistByID(itemID) return world.items[itemID] ~= nil end
    function C_Item.IsItemDataCachedByID(itemID) return world.items[itemID] ~= nil end
    function C_Item.RequestLoadItemDataByID() end

    local C_Container = env.C_Container
    function C_Container.GetContainerNumSlots(bag) return world.bagSize[bag] or 0 end
    function C_Container.GetContainerItemInfo(bag, slot)
        local entry = world.bags[bag] and world.bags[bag][slot]
        if not entry then
            return nil
        end
        local i = world.items[entry.itemID] or {}
        return { itemID = entry.itemID, quality = i.quality or 1, stackCount = entry.count or 1,
            isLocked = entry.locked or false, hasNoValue = entry.noValue or false, hyperlink = ItemLink(entry.itemID),
            iconFileID = 134400, isBound = false, isFiltered = false, isReadable = false, hasLoot = false }
    end
    function C_Container.GetContainerItemLink(bag, slot)
        local entry = world.bags[bag] and world.bags[bag][slot]
        return entry and ItemLink(entry.itemID)
    end
    function C_Container.GetContainerItemID(bag, slot)
        local entry = world.bags[bag] and world.bags[bag][slot]
        return entry and entry.itemID
    end
    function C_Container.UseContainerItem(bag, slot)
        Sim:RecordCall("C_Container.UseContainerItem", bag, slot)
        local entry = world.bags[bag] and world.bags[bag][slot]
        if entry and world.merchant then
            local i = world.items[entry.itemID] or {}
            world.player.money = world.player.money + (i.sellPrice or 0) * (entry.count or 1)
            world.bags[bag][slot] = nil
        end
    end

    -- Loot ----------------------------------------------------------------------------------------------
    function G.GetNumLootItems() return #world.loot end
    function G.GetLootSlotInfo(slot)
        local l = world.loot[slot]
        if l then
            return 134400, l.name, l.quantity or 1, nil, l.quality or 1, false, false, nil, true, l.coin or false
        end
    end
    function G.GetLootSlotLink(slot)
        local l = world.loot[slot]
        return l and l.itemID and ItemLink(l.itemID)
    end
    function G.GetLootSlotType(slot)
        local l = world.loot[slot]
        if not l then
            return 0
        end
        return l.coin and 2 or 1
    end
    function G.LootSlot(slot)
        Sim:RecordCall("LootSlot", slot)
        world.loot[slot] = world.loot[slot] and { name = "", looted = true } or nil
    end
    function G.CloseLoot() Sim:RecordCall("CloseLoot") end

    -- Taxi ----------------------------------------------------------------------------------------------
    function G.NumTaxiNodes() return #world.taxi.nodes end
    function G.TaxiNodeName(slot) local n = world.taxi.nodes[slot] return n and n.name or "INVALID" end
    function G.TaxiNodeGetType(slot) local n = world.taxi.nodes[slot] return n and n.type or "NONE" end
    function G.TaxiNodePosition(slot) local n = world.taxi.nodes[slot] return n and n.x or 0, n and n.y or 0 end
    function G.GetNumRoutes(slot)
        local n = world.taxi.nodes[slot]
        return n and n.type == "REACHABLE" and 1 or 0
    end
    function G.TaxiGetNodeSlot(slot, hop, isSource)
        if isSource then
            for i, n in ipairs(world.taxi.nodes) do
                if n.type == "CURRENT" then
                    return i
                end
            end
        end
        return slot
    end
    function G.GetTaxiMapID() return world.taxi.mapID end
    function G.TakeTaxiNode(slot)
        Sim:RecordCall("TakeTaxiNode", slot)
        world.taxi.taken = slot
    end
    function G.TaxiRequestEarlyLanding() Sim:RecordCall("TaxiRequestEarlyLanding") end
    function G.CloseTaxiMap() end

    -- Trainer -------------------------------------------------------------------------------------------
    local function Service(index)
        return world.trainer and world.trainer.services[index]
    end
    function G.GetNumTrainerServices() return world.trainer and #world.trainer.services or 0 end
    function G.GetTrainerServiceInfo(index)
        local s = Service(index)
        if s then
            return s.name, s.category or "available", nil, s.level or 1, s.rank or "", s.category or "available"
        end
    end
    function G.GetTrainerServiceCost(index)
        local s = Service(index)
        return s and s.cost or 0, false, 0
    end
    function G.IsTradeskillTrainer() return world.trainer and world.trainer.tradeskill or false end
    function G.BuyTrainerService(index) Sim:RecordCall("BuyTrainerService", index) end
    function G.GetTrainerSelectionIndex() return 1 end
    function G.SetTrainerServiceTypeFilter() end
    function G.GetTrainerServiceTypeFilter() return true end

    -- Professions ---------------------------------------------------------------------------------------
    -- Returns prof1, prof2, archaeology, fishing, cooking as indices into world.professions (nil gaps).
    function G.GetProfessions()
        return world.professions[1] and 1 or nil, world.professions[2] and 2 or nil, nil, nil, nil
    end
    function G.GetProfessionInfo(index)
        local p = world.professions[index]
        if p then
            return p.name, 136246, p.rank, p.maxRank or 300, 0, 0, p.skillLine
        end
    end
    function G.GetAverageItemLevel()
        Sim:RecordCall("GetAverageItemLevel")
        return 20, 20, 20
    end

    -- CVars ---------------------------------------------------------------------------------------------
    local C_CVar = env.C_CVar
    function C_CVar.GetCVar(name)
        local value = world.cvars[name]
        if value == nil then
            return "0"
        end
        return tostring(value)
    end
    function C_CVar.GetCVarBool(name)
        local value = C_CVar.GetCVar(name)
        return value ~= "0" and value ~= ""
    end
    function C_CVar.GetCVarDefault(name) return "0" end
    function C_CVar.SetCVar(name, value)
        Sim:RecordCall("SetCVar", name, value)
        if value == true then
            value = "1"
        elseif value == false then
            value = "0"
        end
        world.cvars[name] = tostring(value)
        Sim:FireEvent("CVAR_UPDATE", name, tostring(value))
        return true
    end
    function C_CVar.RegisterCVar(name, value)
        if world.cvars[name] == nil then
            world.cvars[name] = value
        end
    end

    -- C_Timer -------------------------------------------------------------------------------------------
    local C_Timer = env.C_Timer
    local TimerHandle = {
        Cancel = function(self) self.cancelled = true end,
        IsCancelled = function(self) return self.cancelled or false end,
    }
    TimerHandle.__index = TimerHandle
    function C_Timer.After(seconds, callback)
        if type(seconds) ~= "number" or type(callback) ~= "function" then
            error("Usage: C_Timer.After(seconds, callback)", 2)
        end
        Sim:AddTimer(seconds, function() callback() end, false, setmetatable({}, TimerHandle))
    end
    function C_Timer.NewTimer(seconds, callback)
        return Sim:AddTimer(seconds, callback, false, setmetatable({}, TimerHandle))
    end
    function C_Timer.NewTicker(seconds, callback, iterations)
        return Sim:AddTimer(seconds, callback, iterations, setmetatable({}, TimerHandle))
    end

    -- Maps ----------------------------------------------------------------------------------------------
    local C_Map = env.C_Map
    function C_Map.GetBestMapForUnit(unit) return Player(unit) and world.mapID or nil end
    function C_Map.GetPlayerMapPosition(mapID, unit)
        if Player(unit) and mapID == world.mapID then
            return env.CreateVector2D(world.position.x, world.position.y)
        end
    end
    function C_Map.GetMapWorldSize(mapID)
        if mapID == world.mapID and world.mapSize then
            return world.mapSize[1], world.mapSize[2]
        end
        return 0, 0
    end
    function C_Map.GetMapInfo(mapID)
        return { mapID = mapID, name = mapID == world.mapID and world.zone or ("Map " .. mapID), mapType = 3,
            parentMapID = 1415, flags = 0 }
    end

    -- Spells ---------------------------------------------------------------------------------------------
    world.spellNames = {}          -- spellID -> localized name
    local C_Spell = env.C_Spell
    function C_Spell.GetSpellName(spellID) return world.spellNames[spellID] end
    function C_Spell.GetSpellInfo(spellID)
        local name = world.spellNames[spellID]
        if name then
            return { name = name, spellID = spellID, iconID = 134400, originalIconID = 134400, castTime = 0,
                minRange = 0, maxRange = 0 }
        end
    end
    function C_Spell.GetSpellTexture(spellID)
        if world.spellNames[spellID] then
            return 134400, 134400
        end
    end

    -- Edit Mode: Blizzard's presets plus the account layouts (C_EditMode) --------------------------------
    world.editMode = { layouts = {}, activeLayout = 1 }
    local function Preset(index, name)
        return { layoutIndex = index, layoutName = name, layoutType = 0, systems = {} }
    end
    G.EditModePresetLayoutManager = {
        GetCopyOfPresetLayouts = function()
            local presets = G.Enum.EditModePresetLayouts
            return { Preset(presets.Modern, "Modern"), Preset(presets.Classic, "Classic") }
        end,
        GetModernSystems = function() return {} end,
    }
    local C_EditMode = env.C_EditMode
    function C_EditMode.GetLayouts()
        local copy = {}
        for i, layout in ipairs(world.editMode.layouts) do
            copy[i] = layout
        end
        return { layouts = copy, activeLayout = world.editMode.activeLayout }
    end
    function C_EditMode.SaveLayouts(info)
        if world.inCombat then
            error("C_EditMode.SaveLayouts in combat", 2)
        end
        Sim:RecordCall("C_EditMode.SaveLayouts", info)
        world.editMode.layouts = info.layouts or {}
        world.editMode.activeLayout = info.activeLayout or world.editMode.activeLayout
    end
    function C_EditMode.SetActiveLayout(index)
        if world.inCombat then
            error("C_EditMode.SetActiveLayout in combat", 2)
        end
        Sim:RecordCall("C_EditMode.SetActiveLayout", index)
        world.editMode.activeLayout = index
    end

    -- Reputation -----------------------------------------------------------------------------------------
    world.factions = {}            -- factionID -> FactionData fields (name, reaction, currentStanding ...)
    world.watchedFaction = nil
    local C_Reputation = env.C_Reputation
    local function FactionData(factionID)
        local f = world.factions[factionID]
        if not f then
            return nil
        end
        local data = { factionID = factionID, name = f.name, description = "", reaction = f.reaction or 4,
            currentReactionThreshold = 0, nextReactionThreshold = f.next or 3000, currentStanding = f.standing or 0,
            atWarWith = false, canToggleAtWar = false, isChild = false, isHeader = f.isHeader or false,
            isHeaderWithRep = false, isCollapsed = false, isWatched = world.watchedFaction == factionID,
            hasBonusRepGain = false, canSetInactive = true, isAccountWide = false }
        return data
    end
    function C_Reputation.GetFactionDataByID(factionID) return FactionData(factionID) end
    function C_Reputation.GetWatchedFactionData()
        return world.watchedFaction and FactionData(world.watchedFaction) or nil
    end
    function C_Reputation.SetWatchedFactionByID(factionID)
        Sim:RecordCall("C_Reputation.SetWatchedFactionByID", factionID)
        world.watchedFaction = factionID
    end

    -- Talents (C_Traits / C_ClassTalents) -----------------------------------------------------------------
    -- world.talentTree = nil: client without talent tree (every call returns nil). Scenarios set
    -- { configID, treeID, unspent, canEdit, groups = { { groupID, displayName, orderIndex } },
    --   nodes = { [nodeID] = { spellID, groupID, posX, posY, maxRanks, edges = { { targetNode, type } } } },
    --   ranks = { [nodeID] = ranksPurchased } }.
    -- PurchaseRank stages a point like the client: needs a free point, a free rank and met prerequisites.
    world.talentTree = nil
    local C_Traits, C_ClassTalents = env.C_Traits, env.C_ClassTalents
    local function Tree(configID)
        local tree = world.talentTree
        if tree and (configID == nil or configID == tree.configID) then
            return tree
        end
    end
    local function NodeRank(tree, nodeID) return tree.ranks[nodeID] or 0 end
    local function ParentsMet(tree, nodeID)
        local required = G.Enum.TraitEdgeType.RequiredForAvailability
        for parentID, parent in pairs(tree.nodes) do
            for _, edge in ipairs(parent.edges or {}) do
                if edge.targetNode == nodeID and edge.type == required
                    and NodeRank(tree, parentID) < parent.maxRanks then
                    return false
                end
            end
        end
        return true
    end
    local function CanPurchase(tree, nodeID)
        local node = tree.nodes[nodeID]
        return node ~= nil and tree.unspent > 0 and NodeRank(tree, nodeID) < node.maxRanks
            and ParentsMet(tree, nodeID)
    end
    function C_ClassTalents.GetActiveConfigID() local tree = Tree() return tree and tree.configID end
    function C_ClassTalents.CanEditTalents()
        local tree = Tree()
        if tree and tree.canEdit ~= false then
            return true, ""
        end
        return false, "Sim: cannot edit"
    end
    function C_ClassTalents.GetHasStarterBuild() return false end
    function C_Traits.GetConfigInfo(configID)
        local tree = Tree(configID)
        return tree and { ID = tree.configID, type = 1, name = "Sim", treeIDs = { tree.treeID },
            usesSharedActionBars = true }
    end
    function C_Traits.GetTreeNodes(treeID)
        local tree = Tree()
        if not (tree and tree.treeID == treeID) then
            return {}
        end
        local ids = {}
        for nodeID in pairs(tree.nodes) do
            ids[#ids + 1] = nodeID
        end
        table.sort(ids)
        return ids
    end
    function C_Traits.GetNodeInfo(configID, nodeID)
        local tree = Tree(configID)
        local node = tree and tree.nodes[nodeID]
        if not node then
            -- The client returns an empty node (ID 0) for unknown IDs.
            return { ID = 0, entryIDs = {}, isVisible = false, ranksPurchased = 0, maxRanks = 0, groupIDs = {},
                visibleEdges = {} }
        end
        local edges = {}
        for _, edge in ipairs(node.edges or {}) do
            edges[#edges + 1] = { targetNode = edge.targetNode, type = edge.type, visualStyle = 1, isActive = true }
        end
        return { ID = nodeID, posX = node.posX or 0, posY = node.posY or 0, flags = 0, entryIDs = { nodeID },
            canPurchaseRank = CanPurchase(tree, nodeID), canRefundRank = NodeRank(tree, nodeID) > 0,
            isAvailable = ParentsMet(tree, nodeID), isVisible = true, ranksPurchased = NodeRank(tree, nodeID),
            activeRank = NodeRank(tree, nodeID), currentRank = NodeRank(tree, nodeID), maxRanks = node.maxRanks,
            totalMaxRanks = node.maxRanks, type = 0, visibleEdges = edges, meetsEdgeRequirements = true,
            groupIDs = { node.groupID }, conditionIDs = {} }
    end
    -- One entry per node: entryID = nodeID, definitionID = nodeID.
    function C_Traits.GetEntryInfo(configID, entryID)
        local tree = Tree(configID)
        local node = tree and tree.nodes[entryID]
        return node and { definitionID = entryID, type = 1, maxRanks = node.maxRanks, isAvailable = true,
            isDisplayError = false, conditionIDs = {} }
    end
    function C_Traits.GetDefinitionInfo(definitionID)
        local tree = Tree()
        local node = tree and tree.nodes[definitionID]
        return node and { spellID = node.spellID }
    end
    function C_Traits.GetGroupDisplayInfoByTreeID(treeID)
        local tree = Tree()
        local groups = {}
        for i, group in ipairs(tree and tree.treeID == treeID and tree.groups or {}) do
            groups[i] = { groupID = group.groupID, treeID = treeID, skillLineID = 0,
                orderIndex = group.orderIndex or i, displayName = group.displayName, icon = 134400 }
        end
        return groups
    end
    local function SpentInGroup(tree, groupID)
        local spent = 0
        for nodeID, node in pairs(tree.nodes) do
            if groupID == nil or node.groupID == groupID then
                spent = spent + NodeRank(tree, nodeID)
            end
        end
        return spent
    end
    function C_Traits.GetTreeCurrencyInfo(configID, treeID)
        local tree = Tree(configID)
        if not (tree and tree.treeID == treeID) then
            return {}
        end
        return { { traitCurrencyID = 1, quantity = tree.unspent, spent = SpentInGroup(tree) } }
    end
    function C_Traits.GetGroupCurrencyInfo(configID, groupIDs)
        local tree = Tree(configID)
        local infos = {}
        for _, groupID in ipairs(tree and groupIDs or {}) do
            infos[#infos + 1] = { traitNodeGroupID = groupID, currencyInfos = { { traitCurrencyID = 1,
                quantity = tree.unspent, spent = SpentInGroup(tree, groupID) } } }
        end
        return infos
    end
    function C_Traits.PurchaseRank(configID, nodeID)
        Sim:RecordCall("C_Traits.PurchaseRank", configID, nodeID)
        if world.inCombat then
            error("C_Traits.PurchaseRank in combat", 2)
        end
        local tree = Tree(configID)
        if not (tree and CanPurchase(tree, nodeID)) then
            return false
        end
        tree.ranks[nodeID] = NodeRank(tree, nodeID) + 1
        tree.unspent = tree.unspent - 1
        return true
    end

    -- Add-ons -------------------------------------------------------------------------------------------
    local C_AddOns = env.C_AddOns
    local function AddonByKey(key)
        if type(key) == "number" then
            return Sim.addonList[key]
        end
        for _, addon in ipairs(Sim.addonList) do
            if addon.name == key then
                return addon
            end
        end
    end
    function C_AddOns.GetNumAddOns() return #Sim.addonList end
    function C_AddOns.GetAddOnName(index) local a = AddonByKey(index) return a and a.name end
    function C_AddOns.GetAddOnInfo(key)
        local a = AddonByKey(key)
        if not a then
            error("C_AddOns.GetAddOnInfo: invalid AddOn " .. tostring(key), 2)
        end
        local reason = nil
        if not a.enabled then
            reason = "DISABLED"
        end
        return a.name, a.headers.Title or a.name, a.headers.Notes or "", a.enabled, reason, "INSECURE", false
    end
    function C_AddOns.GetAddOnMetadata(key, field)
        local a = AddonByKey(key)
        if not a then
            error("C_AddOns.GetAddOnMetadata: invalid AddOn " .. tostring(key), 2)
        end
        return a.headers[field]
    end
    function C_AddOns.IsAddOnLoaded(key)
        local a = AddonByKey(key)
        if a then
            return a.loaded or false, a.loaded or false
        end
        local blizzard = Sim.fx.addons[key]
        local loaded = blizzard and not blizzard.wrong and (not blizzard.lod or Sim.loadedBlizzard[key]) or false
        return loaded, loaded
    end
    function C_AddOns.GetAddOnEnableState(key)
        local a = AddonByKey(key)
        return a and a.enabled and 2 or 0
    end
    function C_AddOns.IsAddOnLoadOnDemand(key)
        local blizzard = Sim.fx.addons[key]
        return blizzard and blizzard.lod or false
    end
    function C_AddOns.LoadAddOn(key)
        Sim:RecordCall("LoadAddOn", key)
        local a = AddonByKey(key)
        if a then
            if a.loaded then
                return true, nil
            end
            return false, "DISABLED"
        end
        local blizzard = Sim.fx.addons[key]
        if not blizzard then
            return false, "MISSING"
        elseif blizzard.wrong then
            return false, "WRONG_GAME_TYPE"
        end
        if not Sim.loadedBlizzard[key] then
            Sim.loadedBlizzard[key] = true
            Sim:FireEvent("ADDON_LOADED", key, false)
        end
        return true, nil
    end

    -- FrameXML helpers with real behaviour ---------------------------------------------------------------
    function G.Mixin(object, ...)
        for i = 1, select("#", ...) do
            local mixin = select(i, ...)
            for key, value in pairs(mixin or {}) do
                object[key] = value
            end
        end
        return object
    end
    function G.CreateFromMixins(...) return G.Mixin({}, ...) end
    function G.CreateAndInitFromMixin(mixin, ...)
        local object = G.CreateFromMixins(mixin)
        if object.Init then
            object:Init(...)
        end
        return object
    end
    local ColorMixin = {}
    function ColorMixin:GetRGB() return self.r, self.g, self.b end
    function ColorMixin:GetRGBA() return self.r, self.g, self.b, self.a end
    function ColorMixin:SetRGBA(r, g, b, a) self.r, self.g, self.b, self.a = r, g, b, a end
    function ColorMixin:SetRGB(r, g, b) self.r, self.g, self.b = r, g, b end
    function ColorMixin:GenerateHexColor()
        return ("ff%02x%02x%02x"):format(self.r * 255, self.g * 255, self.b * 255)
    end
    function ColorMixin:GenerateHexColorMarkup() return "|c" .. self:GenerateHexColor() end
    function ColorMixin:WrapTextInColorCode(text) return "|c" .. self:GenerateHexColor() .. tostring(text) .. "|r" end
    function ColorMixin:IsEqualTo(other) return self.r == other.r and self.g == other.g and self.b == other.b end
    G.ColorMixin = ColorMixin
    function G.CreateColor(r, g, b, a)
        return G.Mixin({ r = r or 1, g = g or 1, b = b or 1, a = a or 1 }, ColorMixin)
    end
    local Vector2DMixin = {}
    function Vector2DMixin:GetXY() return self.x, self.y end
    function Vector2DMixin:SetXY(x, y) self.x, self.y = x, y end
    G.Vector2DMixin = Vector2DMixin
    function G.CreateVector2D(x, y) return G.Mixin({ x = x, y = y }, Vector2DMixin) end
    G.RAID_CLASS_COLORS = {}
    for class in pairs(CLASS_IDS) do
        G.RAID_CLASS_COLORS[class] = G.CreateColor(0.8, 0.8, 0.8)
        G.RAID_CLASS_COLORS[class].colorStr = "ffcccccc"
    end
    local C_ClassColor = env.C_ClassColor
    function C_ClassColor.GetClassColor(class) return G.RAID_CLASS_COLORS[class] end
    G.SOUNDKIT = setmetatable({}, { __index = function(_, key) return 1 end })
    G.SlashCmdList = {}
    local containers = 0
    while Sim.fx.frames["ContainerFrame" .. (containers + 1)] do
        containers = containers + 1
    end
    G.NUM_CONTAINER_FRAMES = containers
    G.GameTooltip_Hide = function() env.GameTooltip:Hide() end

    G.TooltipDataProcessor = {
        AddTooltipPostCall = function(kind, func)
            if type(func) ~= "function" then
                error("AddTooltipPostCall: function expected", 2)
            end
            table.insert(Sim.tooltipPostCalls, { type = kind, func = func })
        end,
        AddTooltipPreCall = function() end,
        AddLinePostCall = function() end,
        AddLinePreCall = function() end,
        AllTypes = "ALL",
    }

    -- EventRegistry (CallbackRegistry) ------------------------------------------------------------------
    local callbacks = {}
    G.EventRegistry = {
        RegisterCallback = function(_, event, func, owner)
            callbacks[event] = callbacks[event] or {}
            callbacks[event][owner or func] = func
            return owner
        end,
        UnregisterCallback = function(_, event, owner)
            if callbacks[event] then
                callbacks[event][owner] = nil
            end
        end,
        TriggerEvent = function(_, event, ...)
            for owner, func in pairs(callbacks[event] or {}) do
                Sim:SafeCall("EventRegistry " .. event, func, owner, ...)
            end
        end,
        RegisterFrameEventAndCallback = function(self, event, func, owner)
            return self:RegisterCallback(event, func, owner)
        end,
        UnregisterFrameEventAndCallback = function(self, event, owner)
            self:UnregisterCallback(event, owner)
        end,
    }

    -- Settings (Blizzard_Settings_Shared): records categories and settings, so scenarios can toggle them.
    Sim.settings = {}
    local function Initializer(data)
        local init = { data = data or {} }
        function init:GetData() return self.data end
        function init:SetParentInitializer(parent, predicate) self.parent, self.predicate = parent, predicate end
        function init:AddModifyPredicate(predicate) self.modify = predicate end
        function init:AddShownPredicate(predicate) self.shown = predicate end
        function init:AddSearchTags() end
        function init:GetSetting() return self.data.setting end
        return init
    end
    local function Category(name, parent)
        local category = { name = name, parent = parent, id = #Sim.settings + 1, initializers = {} }
        function category:GetID() return self.id end
        function category:GetName() return self.name end
        local layout = { category = category }
        function layout:AddInitializer(init)
            table.insert(category.initializers, init)
        end
        return category, layout
    end
    G.Settings = {
        VarType = { Boolean = "boolean", Number = "number", String = "string" },
        RegisterVerticalLayoutCategory = function(name) return Category(name) end,
        RegisterVerticalLayoutSubcategory = function(parent, name) return Category(name, parent) end,
        RegisterAddOnCategory = function(category) Sim.settingsRoot = category end,
        RegisterProxySetting = function(category, variable, varType, name, default, getter, setter)
            if type(getter) ~= "function" or type(setter) ~= "function" then
                error("RegisterProxySetting: getter/setter must be functions", 2)
            end
            local setting = { category = category, variable = variable, varType = varType, name = name,
                default = default, getter = getter, setter = setter }
            function setting:GetValue() return self.getter() end
            function setting:SetValue(value) self.setter(value) end
            function setting:GetVariable() return self.variable end
            function setting:GetName() return self.name end
            function setting:GetDefaultValue() return self.default end
            function setting:SetValueChangedCallback() end
            function setting:NotifyUpdate() Sim:RecordCall("Setting.NotifyUpdate", self.variable) end
            table.insert(Sim.settings, setting)
            return setting
        end,
        CreateCheckbox = function(category, setting, tooltip)
            return Initializer({ setting = setting, tooltip = tooltip })
        end,
        CreateDropdown = function(category, setting, options, tooltip)
            setting.options = options
            return Initializer({ setting = setting, tooltip = tooltip })
        end,
        CreateSlider = function(category, setting, options, tooltip)
            return Initializer({ setting = setting, tooltip = tooltip })
        end,
        CreateSliderOptions = function(min, max, step)
            return { min = min, max = max, step = step, SetLabelFormatter = function(self, label, formatter)
                self.formatter = formatter
            end }
        end,
        CreateControlTextContainer = function()
            local container = { data = {} }
            function container:Add(value, label) table.insert(self.data, { value = value, label = label }) end
            function container:GetData() return self.data end
            return container
        end,
        OpenToCategory = function(id) Sim:RecordCall("Settings.OpenToCategory", id) end,
        GetCategory = function() return nil end,
        SetValue = function() end,
        GetValue = function() end,
    }
    function G.CreateSettingsListSectionHeaderInitializer(name, tooltip)
        return Initializer({ name = name, tooltip = tooltip })
    end
    function G.CreateSettingsButtonInitializer(name, buttonText, onClick, tooltip)
        local init = Initializer({ name = name, buttonText = buttonText, OnButtonClick = onClick, tooltip = tooltip })
        Sim.settingButtons = Sim.settingButtons or {}
        table.insert(Sim.settingButtons, init)
        return init
    end
    G.MinimalSliderWithSteppersMixin = { Label = { Left = 1, Right = 2, Top = 3, Min = 4, Max = 5 } }

    -- Root frames created by the client itself.
    Sim:CreateWidget("Frame", "WorldFrame", nil, nil, true)
    local uiParent = Sim:CreateWidget("Frame", "UIParent", nil, nil, true)
    uiParent:SetSize(1920, 1080)

    -- Action buttons are created by Lua in the Blizzard UI (not in XML): build them like the client.
    local BAR_BUTTONS = {
        { "ActionButton", "MainActionBar" }, { "MultiBarBottomLeftButton", "MultiBarBottomLeft" },
        { "MultiBarBottomRightButton", "MultiBarBottomRight" }, { "MultiBarRightButton", "MultiBarRight" },
        { "MultiBarLeftButton", "MultiBarLeft" }, { "MultiBar5Button", "MultiBar5" },
        { "MultiBar6Button", "MultiBar6" }, { "MultiBar7Button", "MultiBar7" },
    }
    Sim.lazyGlobals = {}
    for _, bar in ipairs(BAR_BUTTONS) do
        for i = 1, 12 do
            Sim.lazyGlobals[bar[1] .. i] = function()
                local parent = env[bar[2]]
                local button = Sim:CreateWidget("CheckButton", bar[1] .. i, parent, nil, true)
                if Sim.fx.templates.ActionBarButtonTemplate then
                    Sim:ApplyDefinition(button, Sim.fx.templates.ActionBarButtonTemplate, true)
                end
                Sim.widgetState[button].protected = true
                return button
            end
        end
    end
    for _, bar in ipairs({ { "StanceButton", "StanceBar", "StanceButtonTemplate" },
        { "PetActionButton", "PetActionBar", "PetActionButtonTemplate" } }) do
        for i = 1, 10 do
            Sim.lazyGlobals[bar[1] .. i] = function()
                local button = Sim:CreateWidget("CheckButton", bar[1] .. i, env[bar[2]], bar[3], true)
                Sim.widgetState[button].protected = true
                return button
            end
        end
    end
    -- Blizzard frames whose layout is protected (secure action bars and unit frames).
    Sim.protectedFrames = { MainActionBar = true, MultiBarBottomLeft = true, MultiBarBottomRight = true,
        MultiBarRight = true, MultiBarLeft = true, MultiBar5 = true, MultiBar6 = true, MultiBar7 = true,
        StanceBar = true, PetActionBar = true, PlayerFrame = true, TargetFrame = true, FocusFrame = true,
        PartyFrame = true, CompactRaidFrameContainer = true, MicroMenu = true, BagsBar = true }
end
