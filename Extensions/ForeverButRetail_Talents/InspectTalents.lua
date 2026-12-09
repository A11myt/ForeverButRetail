local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Talents of an inspected player. Forever's InspectFrame has no talent tab (InspectTalentFrame is not
-- loaded for camelot). Retail reads the inspected tree from the pseudo config
-- Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID (-1) after NotifyInspect + INSPECT_READY
-- (Blizzard_ClassTalentsFrame RefreshConfigID). Whether the Forever server sends it: TODO(verify).
-- Shown as our own panel beside InspectFrame; Blizzard's frame is only read and hooked (OnHide).

local L = ns.L
local Talents = ns:GetModule("Talents")

local INSPECT_CONFIG_ID = Constants and Constants.TraitConsts and Constants.TraitConsts.INSPECT_TRAIT_CONFIG_ID or -1
local INSPECT_WAIT = 5
local GOLD, GREY = "|cffffd100", "|cff999999"

local function HasAPI()
    return C_Traits and C_Traits.GetConfigInfo and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo
        and C_Traits.GetEntryInfo and C_Traits.GetDefinitionInfo
end

local function NodeName(info)
    local entryID = (info.activeEntry and info.activeEntry.entryID) or (info.entryIDs and info.entryIDs[1])
    local entry = entryID and C_Traits.GetEntryInfo(INSPECT_CONFIG_ID, entryID)
    local def = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
    if not def then return nil end
    if def.overrideName and def.overrideName ~= "" then return def.overrideName end
    return def.spellID and C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(def.spellID)
end

-- { hasConfig, treeID, nodes, spent, groups = { { name, points, talents = { "Name 2/3", ... } } } }
local function ReadInspectTree()
    local result = { hasConfig = false }
    if not HasAPI() then return result end
    local configInfo = C_Traits.GetConfigInfo(INSPECT_CONFIG_ID)
    result.hasConfig = configInfo ~= nil
    local treeID = configInfo and configInfo.treeIDs and configInfo.treeIDs[1]
    result.treeID = treeID
    if not treeID then return result end

    local groups = C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupDisplayInfoByTreeID(treeID) or {}
    table.sort(groups, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
    local byID, other = {}, { name = L["Talents_InspectOther"], points = 0, talents = {} }
    result.groups = {}
    for _, group in ipairs(groups) do
        local entry = { name = group.displayName or tostring(group.groupID), points = 0, talents = {} }
        byID[group.groupID] = entry
        result.groups[#result.groups + 1] = entry
    end

    local nodes, spent = 0, 0
    for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
        local info = C_Traits.GetNodeInfo(INSPECT_CONFIG_ID, nodeID)
        if info and info.ID and info.ID ~= 0 then
            nodes = nodes + 1
            local ranks = info.ranksPurchased or 0
            if ranks > 0 then
                spent = spent + ranks
                local target = other
                for _, groupID in ipairs(info.groupIDs or {}) do
                    if byID[groupID] then target = byID[groupID] break end
                end
                target.points = target.points + ranks
                target.talents[#target.talents + 1] = ("%s %d/%d"):format(NodeName(info) or "?", ranks, info.maxRanks or ranks)
            end
        end
    end
    if other.points > 0 then
        result.groups[#result.groups + 1] = other
    end
    result.nodes, result.spent = nodes, spent
    return result
end

-- Kept for the check command; no player name stored.
local function Remember(unit, result)
    local _, classFile = UnitClass(unit)
    Talents.db.inspectCheck = {
        at = time(), class = classFile, hasConfig = result.hasConfig, treeID = result.treeID,
        nodes = result.nodes, spent = result.spent,
        specID = C_SpecializationInfo and C_SpecializationInfo.GetInspectSpecialization
            and C_SpecializationInfo.GetInspectSpecialization(unit),
    }
end

-- ---------------------------------------------------------------------------------------------------
-- Panel beside InspectFrame
-- ---------------------------------------------------------------------------------------------------
local panel

local function CreatePanel()
    local frame = ns:CreateWindow({ title = L["Talents_InspectTitle"], width = 230, height = 420,
        icon = "Interface\\Icons\\Ability_Marksmanship" })
    frame:SetMovable(false)
    frame:SetScript("OnDragStart", nil)
    frame:SetScript("OnDragStop", nil)

    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -32)
    scroll:SetPoint("BOTTOMRIGHT", -30, 10)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(186, 10)
    scroll:SetScrollChild(child)

    local text = child:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("TOPLEFT")
    text:SetWidth(186)
    text:SetJustifyH("LEFT")
    text:SetSpacing(2)
    frame.text, frame.child = text, child
    return frame
end

local function Render(result)
    local lines = {}
    if not result.treeID then
        lines[1] = GREY .. L["Talents_InspectPanelNone"] .. "|r"
    else
        lines[1] = L["Talents_InspectPanelTotal"]:format(result.spent)
        for _, group in ipairs(result.groups) do
            lines[#lines + 1] = " "
            lines[#lines + 1] = ("%s%s  %d|r"):format(GOLD, group.name, group.points)
            for _, talent in ipairs(group.talents) do
                lines[#lines + 1] = "  " .. talent
            end
        end
    end
    panel.text:SetText(table.concat(lines, "\n"))
    panel.child:SetHeight(math.max(10, panel.text:GetStringHeight() + 4))
end

local function InspectUnit()
    local f = InspectFrame
    if not (f and f:IsShown()) then return nil end
    return (f.GetInspectUnit and f:GetInspectUnit()) or f.unit
end

local function ShowFor(unit)
    if not (Talents.enabled and Talents.db.inspectPanel and InspectFrame) then return end
    panel = panel or CreatePanel()
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", InspectFrame, "TOPRIGHT", 36, 0)
    panel:SetHeight(math.max(300, InspectFrame:GetHeight() or 420))
    local result = ReadInspectTree()
    Remember(unit, result)
    Render(result)
    panel:Show()
end

local function HidePanel()
    if panel then panel:Hide() end
end

-- Permanent listener: Blizzard's InspectFrame calls NotifyInspect itself; we read when the data arrived.
local listener = {}
ns:RegisterEvent("INSPECT_READY", listener, function(_, _, guid)
    local unit = InspectUnit()
    if unit and UnitGUID(unit) == guid then
        ns:SafeCall(ShowFor, unit)
    end
end)

local hooked
local function HookInspectFrame()
    if hooked or not (InspectFrame and InspectFrame.HookScript) then return end
    hooked = true
    ns:HookScript(InspectFrame, "OnHide", HidePanel)
end
ns:RegisterEvent("ADDON_LOADED", listener, function(_, _, name)
    if name == "Blizzard_InspectUI" then HookInspectFrame() end
end)
HookInspectFrame()

function Talents:RefreshInspectPanel()
    if not (self.enabled and self.db.inspectPanel) then
        HidePanel()
    else
        local unit = InspectUnit()
        if unit then ns:SafeCall(ShowFor, unit) end
    end
end

-- ---------------------------------------------------------------------------------------------------
-- /fbr talents inspect: chat check on the current target
-- ---------------------------------------------------------------------------------------------------
local function Report(unit, result)
    Remember(unit, result)
    if not result.treeID then
        local check = Talents.db.inspectCheck
        ns:Print(L["Talents_InspectNoData"], tostring(result.hasConfig), tostring(check.specID))
        return
    end
    local parts = {}
    for _, group in ipairs(result.groups) do
        parts[#parts + 1] = ("%s %d"):format(group.name, group.points)
    end
    ns:Print(L["Talents_InspectResult"], result.spent, result.nodes, result.treeID,
        #parts > 0 and table.concat(parts, " / ") or "-")
end

function Talents:CheckInspect()
    local unit = "target"
    if not HasAPI() or type(NotifyInspect) ~= "function" then
        ns:Print(L["Talents_InspectNoApi"])
        return
    end
    if not (UnitExists(unit) and UnitIsPlayer(unit)) or UnitIsUnit(unit, "player") then
        ns:Print(L["Talents_InspectNoTarget"])
        return
    end
    if CanInspect and not CanInspect(unit) then
        ns:Print(L["Talents_InspectTooFar"])
        return
    end
    local guid = UnitGUID(unit)
    local token = {}
    self.inspectToken = token
    ns:RegisterEvent("INSPECT_READY", self, function(owner, _, readyGUID)
        if readyGUID ~= guid or owner.inspectToken ~= token then return end
        ns:UnregisterEvent("INSPECT_READY", owner)
        owner.inspectToken = nil
        ns:SafeCall(Report, unit, ReadInspectTree())
    end)
    ns:After(INSPECT_WAIT, function()
        if self.inspectToken == token then
            self.inspectToken = nil
            ns:UnregisterEvent("INSPECT_READY", self)
            ns:Print(L["Talents_InspectTimeout"])
        end
    end)
    NotifyInspect(unit)
    ns:Print(L["Talents_InspectAsking"])
end
