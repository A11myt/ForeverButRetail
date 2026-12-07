local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- MasterCraft: a Retail-style crafting helper for Forever's modern profession window. Forever uses
-- the modern C_TradeSkillUI / ProfessionsFrame (verified present for the camelot game type in
-- blizzard-ui/, unlike the Encounter Journal). While a profession is open, MasterCraft shows a side
-- panel that lets you search the recipe list, see have/need reagent counts (bags + bank) and queue
-- several recipes to craft one after another. Nothing of Blizzard's is overwritten – we only READ the
-- C_TradeSkillUI data and call CraftRecipe; the panel and its button are our own frames.
--
-- The window code lives in MasterCraftUI.lua (shares this module table, like Statistics).

local L = ns.L

-- Forever has no global GetItemInfo (moved to C_Item.GetItemInfo); alias so all calls just work.
local GetItemInfo = C_Item and C_Item.GetItemInfo -- the global GetItemInfo is gone in Forever

local MasterCraft = ns:RegisterModule("MasterCraft", {
    defaults = {
        autoButton = true,    -- show the MasterCraft toggle button on the profession window
        includeBank = true,   -- count reagents in the bank too
        onlyMakeable = false, -- recipe filter (also toggled by the window checkbox)
        minimapButton = true, -- round button at the minimap edge that opens the panel
        minimapAngle = 185,
    },
    options = {
        { type = "header", label = "MasterCraft_HeaderGeneral" },
        { key = "autoButton", label = "MasterCraft_OptButton", tooltip = "MasterCraft_OptButtonTip" },
        { key = "minimapButton", label = "MasterCraft_OptMinimap", tooltip = "MasterCraft_OptMinimapTip" },
        { key = "includeBank", label = "MasterCraft_OptBank", tooltip = "MasterCraft_OptBankTip" },
        { type = "button", label = "MasterCraft_BtnOpen", tooltip = "MasterCraft_BtnOpenTip", func = function(m) m:Toggle() end },
    },
})

-- Required-reagent slot type; if the enum is missing we treat every slot as required.
local BASIC = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic

-- In-memory craft queue for this session: { { recipeID, name, count }, ... }. Not persisted – a saved
-- recipeID only makes sense while that very profession is open, so a stale queue would mislead.
MasterCraft.queue = {}

-- Data helpers ----------------------------------------------------------------------------------

local function CountItem(itemID, includeBank)
    if C_Item and C_Item.GetItemCount then
        return C_Item.GetItemCount(itemID, includeBank and true or false) or 0
    end
    return 0
end
MasterCraft.CountItem = CountItem

function MasterCraft:GetRecipeInfo(recipeID)
    if C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo then
        return C_TradeSkillUI.GetRecipeInfo(recipeID)
    end
end

-- How many of this recipe the client says you can craft right now.
function MasterCraft:GetCraftableCount(recipeID)
    if C_TradeSkillUI and C_TradeSkillUI.GetCraftableCount then
        return C_TradeSkillUI.GetCraftableCount(recipeID) or 0
    end
    return 0
end

-- Required reagents of a recipe: { { itemID, name, icon, need (per craft), have }, ... }.
function MasterCraft:GetReagents(recipeID)
    local out = {}
    if not (C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic) then
        return out
    end
    local schematic = C_TradeSkillUI.GetRecipeSchematic(recipeID, false)
    if not (schematic and schematic.reagentSlotSchematics) then
        return out
    end
    local includeBank = self.db.includeBank
    for _, slot in ipairs(schematic.reagentSlotSchematics) do
        if (not BASIC) or slot.reagentType == BASIC then
            -- A basic slot lists one or more interchangeable reagents; classic recipes have exactly
            -- one, so the first item is the material we count.
            local reagent = slot.reagents and slot.reagents[1]
            local itemID = reagent and reagent.itemID
            if itemID then
                local name, _, _, _, _, _, _, _, _, icon = GetItemInfo(itemID)
                out[#out + 1] = {
                    itemID = itemID,
                    name = name,          -- may be nil until GET_ITEM_INFO_RECEIVED
                    icon = icon,
                    need = slot.quantityRequired or 0,
                    have = CountItem(itemID, includeBank),
                }
            end
        end
    end
    return out
end

-- Recipe list, filtered by the search box and the "only craftable" toggle, sorted by name.
function MasterCraft:RebuildFiltered()
    local out = {}
    if C_TradeSkillUI and C_TradeSkillUI.GetFilteredRecipeIDs then
        local ids = C_TradeSkillUI.GetFilteredRecipeIDs() or {}
        local search = (self.searchText or ""):lower()
        local onlyMake = self.db.onlyMakeable
        local names = {}
        for _, id in ipairs(ids) do
            local info = self:GetRecipeInfo(id)
            if info and info.learned ~= false and info.name then
                local ok = true
                if search ~= "" and not info.name:lower():find(search, 1, true) then
                    ok = false
                end
                if ok and onlyMake and self:GetCraftableCount(id) < 1 then
                    ok = false
                end
                if ok then
                    out[#out + 1] = id
                    names[id] = info.name
                end
            end
        end
        table.sort(out, function(a, b) return names[a] < names[b] end)
    end
    self.filtered = out
    return out
end

-- Queue ------------------------------------------------------------------------------------------

function MasterCraft:AddToQueue(recipeID, name, count)
    count = math.max(1, math.floor(tonumber(count) or 1))
    for _, entry in ipairs(self.queue) do
        if entry.recipeID == recipeID then
            entry.count = entry.count + count
            self:RefreshQueue()
            return
        end
    end
    self.queue[#self.queue + 1] = { recipeID = recipeID, name = name or tostring(recipeID), count = count }
    self:RefreshQueue()
end

function MasterCraft:RemoveFromQueue(index)
    table.remove(self.queue, index)
    self:RefreshQueue()
end

function MasterCraft:ClearQueue()
    self:StopQueue(false)
    wipe(self.queue)
    self:RefreshQueue()
end

-- Total still-missing reagents across the whole queue: { { itemID, name, icon, need, have }, ... }.
function MasterCraft:GetQueueShortfall()
    local need, names, icons = {}, {}, {}
    for _, entry in ipairs(self.queue) do
        for _, r in ipairs(self:GetReagents(entry.recipeID)) do
            need[r.itemID] = (need[r.itemID] or 0) + r.need * entry.count
            names[r.itemID] = r.name
            icons[r.itemID] = r.icon
        end
    end
    local short = {}
    for itemID, total in pairs(need) do
        local have = CountItem(itemID, self.db.includeBank)
        if have < total then
            short[#short + 1] = { itemID = itemID, name = names[itemID], icon = icons[itemID], need = total, have = have }
        end
    end
    table.sort(short, function(a, b) return (a.name or "") < (b.name or "") end)
    return short
end

-- Crafting the queue ----------------------------------------------------------------------------
-- The "Craft all" button (a hardware click) starts the first batch; after each batch finishes the
-- UPDATE_TRADESKILL_CAST_STOPPED event advances to the next entry. If the client refuses to auto-
-- continue without a fresh click (it may, like spell casting), the button falls back to "Craft next"
-- so you can click through the queue by hand.
-- TODO(verify): CraftRecipe(recipeID, numCasts) auto-repeats numCasts in Forever and whether the
-- event-driven advance needs a hardware event. Confirm in-game.

function MasterCraft:IsProfessionOpen()
    return self.isOpen and C_TradeSkillUI ~= nil
end

function MasterCraft:IsProcessing()
    return self.processing == true
end

function MasterCraft:StopQueue(finished)
    self.processing = false
    self.current = nil
    if finished then
        ns:Print(L["MasterCraft_Done"])
    end
    self:RefreshQueue()
end

-- Crafts the next queue entry (or the top entry on a manual click). Returns false if it could not.
function MasterCraft:CraftTop()
    if not self:IsProfessionOpen() then
        ns:Print(L["MasterCraft_NeedProfession"])
        return false
    end
    if InCombatLockdown() then
        ns:Print(L["MasterCraft_NoCombat"])
        return false
    end
    local entry = self.queue[1]
    if not entry then
        self:StopQueue(self.processing)
        return false
    end
    local makeable = self:GetCraftableCount(entry.recipeID)
    local toCraft = math.min(entry.count, makeable)
    if toCraft < 1 then
        self.processing = false
        ns:Print(L["MasterCraft_MissingReagents"], entry.name)
        self:RefreshQueue()
        return false
    end
    self.current = { recipeID = entry.recipeID, remaining = toCraft, total = toCraft }
    if C_TradeSkillUI and C_TradeSkillUI.CraftRecipe then
        C_TradeSkillUI.CraftRecipe(entry.recipeID, toCraft)
    end
    return true
end

function MasterCraft:StartQueue()
    if self.processing then
        return
    end
    if not self.queue[1] then
        ns:Print(L["MasterCraft_QueueEmpty"])
        return
    end
    self.processing = true
    self:RefreshQueue()
    self:CraftTop()
end

-- Events -----------------------------------------------------------------------------------------

function MasterCraft:OnTradeSkillShow()
    self.isOpen = true
    self:EnsureButton()
    self:RebuildFiltered()
    self:RefreshWindow()
end

function MasterCraft:OnTradeSkillClose()
    self.isOpen = false
    self.processing = false
    self.current = nil
    self:HideWindow()
    self:HideButton()
end

function MasterCraft:OnListUpdate()
    if not self.isOpen then
        return
    end
    self:RebuildFiltered()
    self:RefreshWindow()
end

function MasterCraft:OnItemCrafted()
    local cur = self.current
    local entry = self.queue[1]
    if entry and cur and entry.recipeID == cur.recipeID then
        cur.remaining = cur.remaining - 1
        entry.count = entry.count - 1
        if entry.count <= 0 then
            table.remove(self.queue, 1)
        end
    end
    self:RefreshQueue()
end

-- The cast sequence stopped (batch finished or interrupted). isScrapping marks salvage, not us.
function MasterCraft:OnCastStopped(_, isScrapping)
    if isScrapping or not self.processing then
        return
    end
    local cur = self.current
    self.current = nil
    if cur and cur.remaining and cur.remaining > 0 then
        -- Interrupted (moved, out of mats) before the batch finished: pause and let the user resume.
        self.processing = false
        ns:Print(L["MasterCraft_Paused"])
        self:RefreshQueue()
        return
    end
    if self.queue[1] then
        self:CraftTop()
    else
        self:StopQueue(true)
    end
end

function MasterCraft:OnItemInfoReceived()
    -- A reagent name/icon that was not cached yet arrived: refresh the open panel.
    if self.isOpen then
        self:RefreshWindow()
    end
end

function MasterCraft:OnOptionChanged(key)
    if key == "autoButton" then
        if self.db.autoButton and self.isOpen then
            self:EnsureButton()
        else
            self:HideButton()
        end
    elseif key == "minimapButton" then
        self:UpdateMinimapButton()
    else
        self:RefreshWindow()
    end
end

function MasterCraft:OnInitialize()
    ns:RegisterSlashCommand("craft", function() self:Toggle() end)
end

function MasterCraft:OnEnable()
    if not C_TradeSkillUI then
        return
    end
    ns:RegisterEvent("TRADE_SKILL_SHOW", self, self.OnTradeSkillShow)
    ns:RegisterEvent("TRADE_SKILL_CLOSE", self, self.OnTradeSkillClose)
    ns:RegisterEvent("TRADE_SKILL_LIST_UPDATE", self, self.OnListUpdate)
    ns:RegisterEvent("TRADE_SKILL_ITEM_CRAFTED_RESULT", self, self.OnItemCrafted)
    ns:RegisterEvent("UPDATE_TRADESKILL_CAST_STOPPED", self, self.OnCastStopped)
    ns:RegisterEvent("GET_ITEM_INFO_RECEIVED", self, self.OnItemInfoReceived)
    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
    -- The window may already be open when the module is (re)enabled from the options.
    if ProfessionsFrame and ProfessionsFrame:IsShown() then
        self:OnTradeSkillShow()
    end
end

function MasterCraft:OnDisable()
    self.processing = false
    self.current = nil
    self:HideWindow()
    self:HideButton()
    if self.UpdateMinimapButton then
        self:UpdateMinimapButton()
    end
end
