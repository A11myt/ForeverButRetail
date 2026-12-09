local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- The GearAdvisor window: two columns. Left = one row per equipment slot (best option + score). Right =
-- for the selected slot, the candidates grouped by source (Equipped / Quest / Dungeon / Crafted / BoE …)
-- with a diff vs the equipped item and the weighted score. A target bar (Class/Spec dropdowns + level
-- stepper) lets you judge gear for another character (e.g. craft plate for your warrior on your paladin)
-- without logging over. Built on the shared window helper (ns:CreateWindow).

local L = ns.L
local GearAdvisor = ns:GetModule("GearAdvisor")

-- Forever has no global GetItemInfo (moved to C_Item.GetItemInfo); alias so all calls just work.
local GetItemInfo = C_Item and C_Item.GetItemInfo -- the global GetItemInfo is gone in Forever

local WIDTH, HEIGHT = 690, 512
local LEFT_W = 200
local SLOT_H = 20
local RIGHT_ROWS = 18
local ROW_H = 20
local ICON_FALLBACK = "Interface\\Icons\\INV_Misc_QuestionMark"
local MINIMAP_ICON = "Interface\\Icons\\INV_Chest_Plate06"
local DEFAULT_ANGLE = 215

-- One row per equipment slot (inventory slot name, label, and the item type that fits it for BiS).
local SLOTS = {
    { name = "HeadSlot", label = "GearAdvisor_SlotHead", equipLoc = "INVTYPE_HEAD" },
    { name = "NeckSlot", label = "GearAdvisor_SlotNeck", equipLoc = "INVTYPE_NECK" },
    { name = "ShoulderSlot", label = "GearAdvisor_SlotShoulder", equipLoc = "INVTYPE_SHOULDER" },
    { name = "BackSlot", label = "GearAdvisor_SlotBack", equipLoc = "INVTYPE_CLOAK" },
    { name = "ChestSlot", label = "GearAdvisor_SlotChest", equipLoc = "INVTYPE_CHEST" },
    { name = "WristSlot", label = "GearAdvisor_SlotWrist", equipLoc = "INVTYPE_WRIST" },
    { name = "HandsSlot", label = "GearAdvisor_SlotHands", equipLoc = "INVTYPE_HAND" },
    { name = "WaistSlot", label = "GearAdvisor_SlotWaist", equipLoc = "INVTYPE_WAIST" },
    { name = "LegsSlot", label = "GearAdvisor_SlotLegs", equipLoc = "INVTYPE_LEGS" },
    { name = "FeetSlot", label = "GearAdvisor_SlotFeet", equipLoc = "INVTYPE_FEET" },
    { name = "Finger0Slot", label = "GearAdvisor_SlotFinger1", equipLoc = "INVTYPE_FINGER" },
    { name = "Finger1Slot", label = "GearAdvisor_SlotFinger2", equipLoc = "INVTYPE_FINGER" },
    { name = "Trinket0Slot", label = "GearAdvisor_SlotTrinket1", equipLoc = "INVTYPE_TRINKET" },
    { name = "Trinket1Slot", label = "GearAdvisor_SlotTrinket2", equipLoc = "INVTYPE_TRINKET" },
    { name = "MainHandSlot", label = "GearAdvisor_SlotMainHand", equipLoc = "INVTYPE_WEAPON" },
    { name = "SecondaryHandSlot", label = "GearAdvisor_SlotOffHand", equipLoc = "INVTYPE_WEAPON" },
    { name = "RangedSlot", label = "GearAdvisor_SlotRanged", equipLoc = "INVTYPE_RANGED" },
}

-- Section title + colour per source (the right-panel clusters).
local SOURCE_TAGS = {
    quest = { "GearAdvisor_SrcQuest", { 1, 0.82, 0 } },
    dungeon = { "GearAdvisor_SrcDungeon", { 0.6, 0.5, 1 } },
    crafted = { "GearAdvisor_SrcCrafted", { 0.3, 1, 0.3 } },
    boe = { "GearAdvisor_SrcBoe", { 0.3, 0.6, 1 } },
    drop = { "GearAdvisor_SrcDrop", { 0.9, 0.6, 0.4 } },
    vendor = { "GearAdvisor_SrcVendor", { 0.9, 0.9, 0.9 } },
}
local SECTION_ORDER = { "quest", "dungeon", "crafted", "boe", "drop", "vendor" }

-- A bright green "[BoE]" badge, appended to BoE entries wherever they appear so they stand out: these
-- can be bought straight from the auction house instead of farmed. Reuses the existing BoE source label.
local function BoeBadge(source)
    if source == "boe" then
        return " |cff1eff00[" .. L["GearAdvisor_SrcBoe"] .. "]|r"
    end
    return ""
end

local CLASSES = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }

local window, selected

local function LocalText(pair)
    if type(pair) ~= "table" then
        return tostring(pair)
    end
    return (GetLocale() == "deDE" and pair[2]) or pair[1] or ""
end

-- Name, quality and icon of an item even when the client has not cached it yet: GetItemInfo returns nil
-- then (red "?" icon, white name). The icon comes instantly from GetItemInfoInstant/GetItemIconByID,
-- quality/name fall back to the shared ItemDB / item seed, and the real data is requested (the view
-- refreshes on GET_ITEM_INFO_RECEIVED).
local function ItemVisual(itemID)
    if not itemID then
        return nil
    end
    local name, _, quality, _, _, _, _, _, _, icon = GetItemInfo(itemID)
    if not icon and C_Item.GetItemIconByID then
        icon = C_Item.GetItemIconByID(itemID)
    end
    if not icon and C_Item.GetItemInfoInstant then
        icon = select(5, C_Item.GetItemInfoInstant(itemID))
    end
    if not (name and quality) then
        local data = ns.GetItemData and ns:GetItemData(itemID)
        if data then
            name, quality, icon = name or data.n, quality or data.q, icon or data.i
        end
        if C_Item.RequestLoadItemDataByID then
            C_Item.RequestLoadItemDataByID(itemID)
        end
    end
    return name, quality, icon
end

local function QualityColor(quality)
    if quality and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        if r then
            return r, g, b
        end
    end
    return nil
end

-- Dungeon an item drops in (Journal extension: own recorded loot + its loot tables), or nil.
local function ItemDungeon(itemID)
    local journal = ns:GetModule("Journal")
    if itemID and journal and journal.GetItemDungeon then
        return journal:GetItemDungeon(itemID)
    end
    return nil
end

local function SlotID(name)
    -- Forever has no global GetInventorySlotInfo any more (Blizzard code uses C_PaperDollInfo).
    return C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo and (C_PaperDollInfo.GetInventorySlotInfo(name))
end

local function PrettySpec(key)
    if not key or key == "" then
        return "-"
    end
    return key:sub(1, 1) .. key:sub(2):lower()
end

-- Rating colour for a 0..1 ratio (item score vs the best reachable for its slot): top/strong/ok/weak.
local function RatingColor(ratio)
    if ratio >= 0.999 then
        return 1, 0.5, 0
    elseif ratio >= 0.85 then
        return 0.64, 0.21, 0.93
    elseif ratio >= 0.5 then
        return 0.3, 0.55, 1
    end
    return 0.7, 0.7, 0.7
end

-- ---------------------------------------------------------------------------------------------------
-- A small self-contained dropdown (no reliance on UIDropDownMenu / the new menu API, both of which
-- differ between client versions). optionsFunc() -> { {key=, text=, r,g,b}, … }; onPick(key).
-- ---------------------------------------------------------------------------------------------------
local openMenu
local function MakeDropdown(parent, width, optionsFunc, onPick)
    local dd = CreateFrame("Button", nil, parent)
    dd:SetSize(width, 20)
    local bg = dd:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.45)
    local hl = dd:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    dd.text = dd:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    dd.text:SetPoint("LEFT", 6, 0)
    dd.text:SetPoint("RIGHT", -14, 0)
    dd.text:SetJustifyH("LEFT")
    local arrow = dd:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    arrow:SetPoint("RIGHT", -4, 0)
    arrow:SetText("|cffffd100v|r")

    local menu = CreateFrame("Frame", nil, dd)
    menu:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:SetPoint("TOPLEFT", dd, "BOTTOMLEFT", 0, -1)
    menu:SetWidth(width)
    local mbg = menu:CreateTexture(nil, "BACKGROUND")
    mbg:SetAllPoints()
    mbg:SetColorTexture(0, 0, 0, 0.92)
    menu:Hide()
    menu.buttons = {}

    dd:SetScript("OnClick", function()
        if menu:IsShown() then
            menu:Hide()
            return
        end
        if openMenu and openMenu ~= menu then
            openMenu:Hide()
        end
        local opts = optionsFunc()
        local y = -2
        for i, opt in ipairs(opts) do
            local b = menu.buttons[i]
            if not b then
                b = CreateFrame("Button", nil, menu)
                b:SetHeight(18)
                b:SetPoint("RIGHT", menu, "RIGHT", -2, 0)
                local bhl = b:CreateTexture(nil, "HIGHLIGHT")
                bhl:SetAllPoints()
                bhl:SetColorTexture(1, 0.82, 0, 0.25)
                b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
                b.text:SetPoint("LEFT", 6, 0)
                menu.buttons[i] = b
            end
            b:SetPoint("TOPLEFT", 2, y)
            b.text:SetText(opt.text)
            b.text:SetTextColor(opt.r or 1, opt.g or 1, opt.b or 1)
            b:SetScript("OnClick", function()
                menu:Hide()
                onPick(opt.key)
            end)
            b:Show()
            y = y - 18
        end
        for i = #opts + 1, #menu.buttons do
            menu.buttons[i]:Hide()
        end
        menu:SetHeight(-y + 2)
        menu:Show()
        openMenu = menu
    end)
    return dd
end

-- ---------------------------------------------------------------------------------------------------
-- Right-panel content: a flat list of header / item entries for the selected slot and eval target.
-- ---------------------------------------------------------------------------------------------------
local function BuildEntries(slot)
    local out = {}
    if not slot then
        return out
    end
    local _, _, level = GearAdvisor:GetEvalContext()
    local isMe = GearAdvisor:EvalIsPlayer()
    local slotID = SlotID(slot.name)
    local equippedLink = isMe and slotID and GetInventoryItemLink and GetInventoryItemLink("player", slotID)
    local eqScore = (equippedLink and GearAdvisor:Score(equippedLink)) or 0

    -- Equipped (only meaningful for your own character).
    if isMe then
        out[#out + 1] = { type = "header", text = L["GearAdvisor_SecEquipped"] }
        if equippedLink then
            local itemID = GetInventoryItemID and GetInventoryItemID("player", slotID)
            local name, quality, icon = ItemVisual(itemID)
            out[#out + 1] = { type = "item", itemID = itemID, name = name, quality = quality,
                icon = icon or (GetInventoryItemTexture and GetInventoryItemTexture("player", slotID)),
                score = eqScore }
        else
            out[#out + 1] = { type = "none" }
        end
    end

    -- Gather candidates (discovered, scored) and hand targets, both grouped by source.
    local bySrc = {}
    local function push(src, entry)
        src = src or "drop"
        bySrc[src] = bySrc[src] or {}
        bySrc[src][#bySrc[src] + 1] = entry
    end
    local addedIDs = {}
    for _, c in ipairs(GearAdvisor:GetDiscoveredCandidates(slot.name, level, 200)) do
        addedIDs[c.itemID] = true
        push(c.source, { type = "item", itemID = c.itemID, name = c.name, score = c.score,
            diff = isMe and (c.score - eqScore) or nil, where = c.where, source = c.source })
    end
    for _, e in ipairs(GearAdvisor:GetBiSForSlot(slot.name, level)) do
        local nm = LocalText(e.name)
        -- Couple curated targets to real items: prefer a verified ID on the entry, else resolve by name
        -- (works once we've seen the item). A real ID turns the target into an icon+score entry.
        local id = e.itemID or GearAdvisor:ResolveItemByName(nm)
        -- An id already in addedIDs was shown above as a discovered candidate: skip the duplicate.
        if not (id and addedIDs[id]) then
            if id then
                addedIDs[id] = true
                local score = GearAdvisor:Score("item:" .. id)
                push(e.source, { type = "item", itemID = id, name = nm, score = score,
                    diff = (isMe and score) and (score - eqScore) or nil,
                    where = e.where and LocalText(e.where), source = e.source })
            else
                push(e.source, { type = "item", name = nm, where = e.where and LocalText(e.where),
                    isHand = true, source = e.source })
            end
        end
    end

    local best = eqScore
    for _, list in pairs(bySrc) do
        for _, e in ipairs(list) do
            if e.score and e.score > best then best = e.score end
        end
    end

    -- Cluster loot by dungeon: drops/dungeon items whose dungeon is known (Journal loot tables, own kills,
    -- or the zone recorded with a dungeon drop) get their own section per dungeon.
    local byDungeon, dungeonOrder = {}, {}
    for _, src in ipairs({ "dungeon", "drop" }) do
        local list, rest = bySrc[src], {}
        for _, e in ipairs(list or {}) do
            local dName, dungeon = ItemDungeon(e.itemID)
            if not dName and src == "dungeon" and e.where and e.where ~= "" then
                dName = e.where
            end
            if dName then
                local group = byDungeon[dName]
                if not group then
                    group = { name = dName, dungeon = dungeon, items = {} }
                    byDungeon[dName] = group
                    dungeonOrder[#dungeonOrder + 1] = group
                end
                group.dungeon = group.dungeon or dungeon
                group.items[#group.items + 1] = e
            else
                rest[#rest + 1] = e
            end
        end
        bySrc[src] = rest
    end

    local function ByScore(a, b) return (a.score or -1) > (b.score or -1) end
    local function Emit(headerText, list, limit, color)
        table.sort(list, ByScore)
        out[#out + 1] = { type = "header", text = headerText, count = #list, color = color }
        for i = 1, math.min(#list, limit) do
            local e = list[i]
            if e.score and best > 0 then
                e.rating = e.score / best
            end
            out[#out + 1] = e
        end
    end

    local function EmitDungeons()
        for _, group in ipairs(dungeonOrder) do
            table.sort(group.items, ByScore)
        end
        -- Dungeon with the strongest item first.
        table.sort(dungeonOrder, function(a, b)
            return ((a.items[1] and a.items[1].score) or -1) > ((b.items[1] and b.items[1].score) or -1)
        end)
        local tag = SOURCE_TAGS.dungeon
        for _, group in ipairs(dungeonOrder) do
            local text = L["GearAdvisor_SrcDungeonNamed"]:format(group.name)
            local d = group.dungeon
            if d and d.minLevel and d.maxLevel then
                text = L["GearAdvisor_LevelRange"]:format(text, d.minLevel, d.maxLevel)
            end
            Emit(text, group.items, 4, tag[2])
        end
    end

    for _, src in ipairs(SECTION_ORDER) do
        if src == "dungeon" then
            EmitDungeons()
        end
        local list = bySrc[src]
        if list and #list > 0 then
            local tag = SOURCE_TAGS[src]
            Emit(tag and L[tag[1]] or src, list, 5, nil)
        end
    end
    if #out == 0 then
        out[#out + 1] = { type = "none" }
    end
    return out
end

local function OnRowEnter(row)
    if row.itemID then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. row.itemID)
        GameTooltip:Show()
    elseif row.tipText then
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        GameTooltip:SetText(row.tipText, 1, 1, 1, 1, true)
        if row.tipSub then
            GameTooltip:AddLine(row.tipSub, 0.7, 0.7, 0.7, true)
        end
        GameTooltip:Show()
    end
end

local function OnSlotClick(row)
    selected = row.slotIndex
    if window then
        window.rightOffset = 0
    end
    GearAdvisor:RefreshView()
end

-- ---------------------------------------------------------------------------------------------------
-- Window
-- ---------------------------------------------------------------------------------------------------
local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["GearAdvisor_Title"], width = WIDTH, height = HEIGHT, icon = MINIMAP_ICON })

    -- Target bar: "Judging for:" + Class / Spec dropdowns + level stepper + "Me".
    local lbl = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    lbl:SetPoint("TOPLEFT", 14, -30)
    lbl:SetText(L["GearAdvisor_Target"])

    frame.ddClass = MakeDropdown(frame, 120, function()
        local opts = {}
        for _, c in ipairs(CLASSES) do
            local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c]
            opts[#opts + 1] = { key = c, text = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[c]) or c,
                r = cc and cc.r, g = cc and cc.g, b = cc and cc.b }
        end
        return opts
    end, function(key)
        local specs = GearAdvisor:SpecsForClass(key)
        local _, _, level = GearAdvisor:GetEvalContext()
        GearAdvisor:SetEvalTarget(key, specs and specs[1] or nil, level)
        GearAdvisor:RefreshView()
    end)
    frame.ddClass:SetPoint("LEFT", lbl, "RIGHT", 8, 0)

    frame.ddSpec = MakeDropdown(frame, 110, function()
        local class = GearAdvisor:GetEvalContext()
        local opts = {}
        for _, s in ipairs(GearAdvisor:SpecsForClass(class) or {}) do
            opts[#opts + 1] = { key = s, text = PrettySpec(s) }
        end
        return opts
    end, function(key)
        local class, _, level = GearAdvisor:GetEvalContext()
        GearAdvisor:SetEvalTarget(class, key, level)
        GearAdvisor:RefreshView()
    end)
    frame.ddSpec:SetPoint("LEFT", frame.ddClass, "RIGHT", 6, 0)

    local function stepper(dir)
        return function()
            local class, spec, level = GearAdvisor:GetEvalContext()
            GearAdvisor:SetEvalTarget(class, spec, math.max(1, math.min(60, (level or 60) + dir * (IsShiftKeyDown() and 5 or 1))))
            GearAdvisor:RefreshView()
        end
    end
    local lvDown = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    lvDown:SetSize(20, 20)
    lvDown:SetPoint("LEFT", frame.ddSpec, "RIGHT", 6, 0)
    lvDown:SetText("-")
    lvDown:SetScript("OnClick", stepper(-1))
    frame.lblLevel = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.lblLevel:SetPoint("LEFT", lvDown, "RIGHT", 4, 0)
    frame.lblLevel:SetWidth(58)
    frame.lblLevel:SetJustifyH("CENTER")
    local lvUp = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    lvUp:SetSize(20, 20)
    lvUp:SetPoint("LEFT", frame.lblLevel, "RIGHT", 4, 0)
    lvUp:SetText("+")
    lvUp:SetScript("OnClick", stepper(1))

    frame.btnMe = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.btnMe:SetSize(46, 20)
    frame.btnMe:SetPoint("LEFT", lvUp, "RIGHT", 8, 0)
    frame.btnMe:SetText(L["GearAdvisor_TargetMe"])
    frame.btnMe:SetScript("OnClick", function() GearAdvisor:ResetEval() GearAdvisor:RefreshView() end)
    frame.btnMe:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(L["GearAdvisor_TargetHint"], 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame.btnMe:SetScript("OnLeave", GameTooltip_Hide)

    -- Left column: one row per slot.
    frame.slotRows = {}
    for i in ipairs(SLOTS) do
        local row = CreateFrame("Button", nil, frame)
        row:SetSize(LEFT_W, SLOT_H)
        row:SetPoint("TOPLEFT", 14, -58 - (i - 1) * SLOT_H)
        row.slotIndex = i
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0) -- rating tint (top/strong/ok), set in RefreshLeft
        row.bg = bg
        local sel = row:CreateTexture(nil, "BACKGROUND")
        sel:SetAllPoints()
        sel:SetColorTexture(1, 1, 1, 0.12)
        sel:Hide()
        row.sel = sel
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.07)
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", 2, 0)
        row.icon = icon
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        name:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        name:SetPoint("RIGHT", row, "RIGHT", -30, 0)
        name:SetJustifyH("LEFT")
        row.name = name
        local score = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        score:SetPoint("RIGHT", 0, 0)
        score:SetWidth(28)
        score:SetJustifyH("RIGHT")
        row.score = score
        row:SetScript("OnClick", OnSlotClick)
        frame.slotRows[i] = row
    end

    -- Divider.
    local div = frame:CreateTexture(nil, "ARTWORK")
    div:SetColorTexture(1, 1, 1, 0.12)
    div:SetWidth(1)
    div:SetPoint("TOPLEFT", LEFT_W + 20, -56)
    div:SetPoint("BOTTOMLEFT", LEFT_W + 20, 44)

    -- Rating legend (top-right), matches the slot background tints.
    frame.legend = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    frame.legend:SetPoint("TOPRIGHT", -14, -40)
    frame.legend:SetText(L["GearAdvisor_RatingLegend"])

    -- Right column header + rows.
    local RX = LEFT_W + 28
    frame.detailHead = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    frame.detailHead:SetPoint("TOPLEFT", RX, -56)
    frame.detailHead:SetTextColor(1, 0.82, 0)

    frame.rightRows = {}
    for i = 1, RIGHT_ROWS do
        local row = CreateFrame("Button", nil, frame)
        row:SetSize(WIDTH - RX - 14, ROW_H)
        row:SetPoint("TOPLEFT", RX, -78 - (i - 1) * ROW_H)
        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.06)
        local header = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        header:SetPoint("LEFT", 0, 0)
        header:SetTextColor(1, 0.82, 0)
        row.header = header
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(15, 15)
        icon:SetPoint("LEFT", 8, 0)
        row.icon = icon
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        name:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        name:SetPoint("RIGHT", row, "RIGHT", -96, 0)
        name:SetJustifyH("LEFT")
        row.name = name
        local diff = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        diff:SetPoint("RIGHT", row, "RIGHT", -44, 0)
        diff:SetWidth(44)
        diff:SetJustifyH("RIGHT")
        row.diff = diff
        local score = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        score:SetPoint("RIGHT", 0, 0)
        score:SetWidth(40)
        score:SetJustifyH("RIGHT")
        row.score = score
        row:SetScript("OnEnter", OnRowEnter)
        row:SetScript("OnLeave", GameTooltip_Hide)
        row:EnableMouseWheel(true)
        row:SetScript("OnMouseWheel", function(_, delta)
            local maxOffset = frame.rightMax or 0
            local newOffset = math.max(0, math.min(maxOffset, (frame.rightOffset or 0) - delta * 2))
            if newOffset ~= frame.rightOffset then
                frame.rightOffset = newOffset
                GearAdvisor:RefreshView()
            end
        end)
        frame.rightRows[i] = row
    end

    -- "Equip best from bags" (only your own character; disabled while judging for an alt). The view
    -- refreshes itself on slot/target changes and on equip/bag/loot events, so there is no manual refresh.
    frame.equip = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    frame.equip:SetSize(200, 24)
    frame.equip:SetPoint("BOTTOM", 0, 14)
    frame.equip:SetText(L["GearAdvisor_BtnEquipBest"])
    frame.equip:SetScript("OnClick", function() GearAdvisor:EquipBestFromBags() end)

    frame:Hide()
    return frame
end

-- Left column: for your own character it shows what you WEAR per slot (name, score, rating-tinted
-- background). When judging for an alt (no equipped gear to show) it lists the top target per slot.
local function RefreshLeft()
    local _, _, level = GearAdvisor:GetEvalContext()
    local isMe = GearAdvisor:EvalIsPlayer()
    for i, slot in ipairs(SLOTS) do
        local row = window.slotRows[i]
        row.sel:SetShown(i == selected)
        local label, r, g, b, scoreText, icon = L[slot.label], 0.8, 0.8, 0.8, "", nil
        local topScore
        local top = (GearAdvisor:GetDiscoveredCandidates(slot.name, level, 1))[1]
        if top then topScore = top.score end
        local eqScore
        if isMe then
            -- Show the equipped item (what you actually wear in this slot).
            local slotID = SlotID(slot.name)
            local itemID = slotID and GetInventoryItemID and GetInventoryItemID("player", slotID)
            local eqLink = slotID and GetInventoryItemLink and GetInventoryItemLink("player", slotID)
            if itemID then
                local n, q, ic = ItemVisual(itemID)
                label, icon = n or label, ic
                if QualityColor(q) then r, g, b = QualityColor(q) end
                eqScore = eqLink and GearAdvisor:Score(eqLink)
                if eqScore then scoreText = tostring(math.floor(eqScore + 0.5)) end
            else
                label, r, g, b = L["GearAdvisor_Empty"], 0.9, 0.3, 0.3
            end
        elseif top then
            -- Alt: list the top discovered target for the slot.
            local n, q, ic = ItemVisual(top.itemID)
            label, icon = n or top.name or label, ic
            if QualityColor(q) then r, g, b = QualityColor(q) end
            scoreText = tostring(math.floor(top.score + 0.5))
        else
            local bis = GearAdvisor:GetBiSForSlot(slot.name, level)
            if bis and bis[1] then
                label = LocalText(bis[1].name) .. BoeBadge(bis[1].source)
                local st = SOURCE_TAGS[bis[1].source]
                if st then r, g, b = st[2][1], st[2][2], st[2][3] end
            end
        end
        -- Background rating tint (player only): orange = your worn item is the best known for the slot,
        -- purple/blue = a better (level-appropriate) item exists for that slot.
        if isMe and eqScore then
            local ref = eqScore
            if topScore and topScore > ref then ref = topScore end
            local rr, gg, bb = RatingColor(ref > 0 and (eqScore / ref) or 1)
            row.bg:SetColorTexture(rr, gg, bb, 0.3)
        else
            row.bg:SetColorTexture(0, 0, 0, 0)
        end
        row.icon:SetTexture(icon or ICON_FALLBACK)
        row.name:SetText(label)
        row.name:SetTextColor(r, g, b)
        row.score:SetText(scoreText)
        row.score:SetTextColor(0.8, 0.8, 0.8)
    end
end

-- Right column: clustered candidates for the selected slot.
local function RefreshRight()
    local slot = selected and SLOTS[selected]
    window.detailHead:SetText(slot and L["GearAdvisor_BiSHeader"]:format(L[slot.label]) or L["GearAdvisor_SelectSlot"])
    local entries = BuildEntries(slot)
    -- Mouse-wheel scrolling (the dungeon clusters can make the list longer than the panel).
    local maxOffset = math.max(0, #entries - RIGHT_ROWS)
    window.rightOffset = math.min(window.rightOffset or 0, maxOffset)
    window.rightMax = maxOffset
    local offset = window.rightOffset
    local slotTex = slot and C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo
        and select(2, C_PaperDollInfo.GetInventorySlotInfo(slot.name)) -- slot silhouette, for hand targets
    for i = 1, RIGHT_ROWS do
        local row = window.rightRows[i]
        local e = entries[i + offset]
        row.itemID, row.tipText, row.tipSub = nil, nil, nil
        if not e then
            row.header:SetText("")
            row.icon:Hide()
            row.name:SetText("")
            row.diff:SetText("")
            row.score:SetText("")
            row:EnableMouse(false)
        elseif e.type == "header" then
            row.header:SetText(e.count and ("%s  |cff808080(%d)|r"):format(e.text, e.count) or e.text)
            if e.color then
                row.header:SetTextColor(e.color[1], e.color[2], e.color[3])
            else
                row.header:SetTextColor(1, 0.82, 0)
            end
            row.icon:Hide()
            row.name:SetText("")
            row.diff:SetText("")
            row.score:SetText("")
            row:EnableMouse(false)
        elseif e.type == "none" then
            row.header:SetText("")
            row.icon:Hide()
            row.name:SetText("|cff808080" .. L["GearAdvisor_NoneForSlot"] .. "|r")
            row.diff:SetText("")
            row.score:SetText("")
            row:EnableMouse(false)
        else
            row.header:SetText("")
            row:EnableMouse(true)
            local st = e.source and SOURCE_TAGS[e.source]
            if e.isHand then
                -- No real item (no ID): show the slot silhouette (greyed) and colour the name by source.
                row.icon:SetTexture(slotTex or ICON_FALLBACK)
                row.icon:SetDesaturated(true)
                row.icon:Show()
                row.name:SetText((e.name or "") .. BoeBadge(e.source))
                if st then
                    row.name:SetTextColor(st[2][1], st[2][2], st[2][3])
                else
                    row.name:SetTextColor(0.85, 0.85, 0.85)
                end
                row.tipText = e.name
                row.tipSub = e.where
            else
                local n, q, ic = ItemVisual(e.itemID)
                row.icon:SetTexture(e.icon or ic or ICON_FALLBACK)
                row.icon:SetDesaturated(false)
                row.icon:Show()
                row.name:SetText((n or e.name or ("item:" .. tostring(e.itemID))) .. BoeBadge(e.source))
                local qr, qg, qb = QualityColor(q or e.quality)
                row.name:SetTextColor(qr or 1, qg or 1, qb or 1)
                row.itemID = e.itemID
            end
            -- diff vs equipped (only on your own character)
            if e.diff and math.abs(e.diff) >= 0.05 then
                local up = e.diff > 0
                row.diff:SetText(("%s%.1f"):format(up and "+" or "", e.diff))
                row.diff:SetTextColor(up and 0.3 or 1, up and 1 or 0.3, 0.3)
            else
                row.diff:SetText("")
            end
            if e.score then
                row.score:SetText(("%.1f"):format(e.score))
                if e.rating then
                    row.score:SetTextColor(RatingColor(e.rating))
                else
                    row.score:SetTextColor(0.8, 0.8, 0.8)
                end
            else
                row.score:SetText("")
            end
        end
    end
end

local function RefreshTopBar()
    local class, spec, level = GearAdvisor:GetEvalContext()
    local cc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    window.ddClass.text:SetText((LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class or "?")
    window.ddClass.text:SetTextColor(cc and cc.r or 1, cc and cc.g or 1, cc and cc.b or 1)
    window.ddSpec.text:SetText(PrettySpec(spec))
    window.lblLevel:SetText(L["GearAdvisor_Level"]:format(level))
    local isMe = GearAdvisor:EvalIsPlayer()
    window.btnMe:SetEnabled(not isMe)
end

function GearAdvisor:RefreshView()
    if not (window and window:IsShown()) then
        return
    end
    ns:SafeCall(RefreshTopBar)
    ns:SafeCall(RefreshLeft)
    ns:SafeCall(RefreshRight)
    if self.RefreshMarks then
        ns:SafeCall(self.RefreshMarks, self)
    end
end

-- Shows the window; nextToCharacter anchors it beside the character pane. First slot pre-selected.
function GearAdvisor:ShowView(nextToCharacter)
    window = window or CreateWindow()
    selected = selected or 1
    if nextToCharacter and CharacterFrame then
        window:ClearAllPoints()
        window:SetPoint("TOPLEFT", CharacterFrame, "TOPRIGHT", 4, 0)
    elseif window:GetNumPoints() == 0 then
        window:SetPoint("CENTER")
    end
    window:Show()
    self:RefreshView()
end

function GearAdvisor:ToggleView()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        self:ShowView(false)
    end
end

function GearAdvisor:HideView()
    if window then
        window:Hide()
    end
end

-- Open/close alongside the character pane (the "C" key).
local characterHooked = false
function GearAdvisor:HookCharacter()
    if characterHooked or not CharacterFrame then
        return
    end
    characterHooked = true
    ns:HookScript(CharacterFrame, "OnShow", function()
        if GearAdvisor.enabled and GearAdvisor.db.openWithCharacter then
            ns:SafeCall(GearAdvisor.ShowView, GearAdvisor, true)
        end
    end)
    ns:HookScript(CharacterFrame, "OnHide", function()
        if GearAdvisor.db.openWithCharacter then
            GearAdvisor:HideView()
        end
    end)
end

-- Minimap button (base API ns:SetMinimapButtonShown).
local MINIMAP_BUTTON = {
    title = L["GearAdvisor_Title"],
    lines = { L["GearAdvisor_MinimapClick"] },
    onClick = function() GearAdvisor:ToggleView() end,
    setIcon = function(icon) icon:SetTexture(MINIMAP_ICON) end,
    iconBackground = true,
    getAngle = function() return GearAdvisor.db.minimapAngle or DEFAULT_ANGLE end,
    setAngle = function(angle) GearAdvisor.db.minimapAngle = angle end,
}

function GearAdvisor:UpdateMinimapButton()
    ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton)
end
