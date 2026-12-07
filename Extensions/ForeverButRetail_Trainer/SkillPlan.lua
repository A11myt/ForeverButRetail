local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- "Skill plan": which class abilities you can learn when. Reads the Trainer module's trainer dump
-- (ForeverButRetailDB.modules.Trainer.trainerDump – grows as you visit class trainers), lists the
-- abilities you have NOT learned yet, sorted by level: learnable now (green) and coming up (grey).
-- /fbr skills opens the window; a hint fires on level-up. No copied data – all from your own dumps.

local L = ns.L

local ROWS = 22
local ROW_H = 20
local WIDTH = 340
local HEIGHT = ROWS * ROW_H + 74
local MINIMAP_ICON = "Interface\\Icons\\INV_Misc_Book_09"

local window
local Refresh

local function SpellTexture(id)
    if not id then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(id)
    end
    return GetSpellTexture and GetSpellTexture(id)
end

local function SpellKnown(id)
    if not id then return false end
    -- Globals IsSpellKnown/IsPlayerSpell only exist via the deprecation fallbacks; prefer C_SpellBook.
    if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    return IsPlayerSpell and IsPlayerSpell(id) or false
end

-- The Trainer module owns the dump; read it defensively.
local function Services()
    local trainer = ns:GetModule("Trainer")
    local class = select(2, UnitClass("player"))
    local dump = trainer and trainer.db and trainer.db.trainerDump and trainer.db.trainerDump[class]
    return dump and dump.services
end

local function ByLevel(a, b)
    local la, lb = a.level or 0, b.level or 0
    if la ~= lb then
        return la < lb
    end
    return (a.name or "") < (b.name or "")
end

-- Flat list of { header=… } / { svc=…, now=bool } rows for the window.
local function BuildEntries()
    local services = Services()
    local out = {}
    if not services then
        return out
    end
    local level = (UnitLevel and UnitLevel("player")) or 1
    local now, soon, seen = {}, {}, {}
    for _, svc in pairs(services) do
        -- One line per ability (not per rank): keep the lowest unlearned rank's level.
        if svc.spellID and svc.name and not SpellKnown(svc.spellID) then
            local key = svc.name
            local prev = seen[key]
            if not prev or (svc.level or 0) < (prev.level or 0) then
                seen[key] = svc
            end
        end
    end
    for _, svc in pairs(seen) do
        if (svc.level or 0) <= level then
            now[#now + 1] = svc
        else
            soon[#soon + 1] = svc
        end
    end
    table.sort(now, ByLevel)
    table.sort(soon, ByLevel)
    if #now > 0 then
        out[#out + 1] = { header = L["SkillPlan_LearnNow"] }
        for _, s in ipairs(now) do out[#out + 1] = { svc = s, now = true } end
    end
    if #soon > 0 then
        out[#out + 1] = { header = L["SkillPlan_Upcoming"] }
        for _, s in ipairs(soon) do out[#out + 1] = { svc = s } end
    end
    return out
end

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["SkillPlan_Title"], width = WIDTH, height = HEIGHT, icon = MINIMAP_ICON })

    frame.empty = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    frame.empty:SetPoint("TOPLEFT", 16, -34)
    frame.empty:SetPoint("RIGHT", frame, "RIGHT", -16, 0)
    frame.empty:SetJustifyH("LEFT")
    frame.empty:SetTextColor(0.8, 0.8, 0.8)

    frame.rows = {}
    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, frame)
        row:SetSize(WIDTH - 32, ROW_H)
        row:SetPoint("TOPLEFT", 16, -34 - (i - 1) * ROW_H)
        local header = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        header:SetPoint("LEFT", 0, 0)
        header:SetTextColor(1, 0.82, 0)
        row.header = header
        local lvl = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        lvl:SetPoint("LEFT", 0, 0)
        lvl:SetWidth(52)
        lvl:SetJustifyH("LEFT")
        row.lvl = lvl
        local icon = row:CreateTexture(nil, "ARTWORK")
        icon:SetSize(15, 15)
        icon:SetPoint("LEFT", 54, 0)
        row.icon = icon
        local name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        name:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        name:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        name:SetJustifyH("LEFT")
        row.name = name
        frame.rows[i] = row
    end

    -- More entries than rows: the mouse wheel scrolls by three lines.
    frame.offset = 0
    frame:EnableMouseWheel(true)
    frame:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta * 3
        ns:SafeCall(Refresh)
    end)

    frame:Hide()
    return frame
end

Refresh = function()
    if not (window and window:IsShown()) then
        return
    end
    local entries = BuildEntries()
    window.offset = math.max(0, math.min(window.offset or 0, #entries - ROWS))
    window.empty:SetText((#entries == 0) and L["SkillPlan_Empty"] or "")
    for i = 1, ROWS do
        local row = window.rows[i]
        local e = entries[i + window.offset]
        if not e then
            row.header:SetText("")
            row.lvl:SetText("")
            row.icon:Hide()
            row.name:SetText("")
        elseif e.header then
            row.header:SetText(e.text or e.header)
            row.lvl:SetText("")
            row.icon:Hide()
            row.name:SetText("")
        else
            row.header:SetText("")
            local s = e.svc
            row.lvl:SetText(L["SkillPlan_AtLevel"]:format(s.level or 0))
            row.icon:SetTexture(SpellTexture(s.spellID) or "Interface\\Icons\\INV_Misc_QuestionMark")
            row.icon:SetDesaturated(not e.now)
            row.icon:Show()
            row.name:SetText(s.name)
            if e.now then
                row.name:SetTextColor(0.3, 1, 0.3)
                row.lvl:SetTextColor(0.3, 1, 0.3)
            else
                row.name:SetTextColor(0.7, 0.7, 0.7)
                row.lvl:SetTextColor(0.55, 0.55, 0.55)
            end
        end
    end
end

local SkillPlan = {}
ns.SkillPlan = SkillPlan

function SkillPlan:Toggle()
    window = window or CreateWindow()
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        Refresh()
    end
end

ns:RegisterSlashCommand("skills", function()
    SkillPlan:Toggle()
end)

-- Keep the window live and nudge the player on level-up.
ns:RegisterEvent("PLAYER_LEVEL_UP", SkillPlan, function(_, _, newLevel)
    ns:SafeCall(Refresh)
    local services = Services()
    if not services then
        return
    end
    -- UnitLevel can still report the old level during this event; the payload has the new one.
    local level = tonumber(newLevel) or (UnitLevel and UnitLevel("player")) or 1
    -- Only abilities that unlock at exactly this level, so the hint does not repeat every level.
    for _, svc in pairs(services) do
        if svc.spellID and svc.name and svc.level == level and not SpellKnown(svc.spellID) then
            ns:Print(L["SkillPlan_LevelUp"])
            return
        end
    end
end)
-- Refresh when the trainer dump grows or spells change (Forever has no LEARNED_SPELL_IN_TAB).
ns:RegisterEvent("SKILL_LINES_CHANGED", SkillPlan, function() ns:SafeCall(Refresh) end)
ns:RegisterEvent("TRAINER_UPDATE", SkillPlan, function() ns:SafeCall(Refresh) end)

-- Minimap button to open the skill plan (angle stored in the Trainer module's db).
local MINIMAP_BUTTON = {
    title = L["SkillPlan_Title"],
    lines = { L["SkillPlan_MinimapClick"] },
    onClick = function() SkillPlan:Toggle() end,
    setIcon = function(icon) icon:SetTexture(MINIMAP_ICON) end,
    iconBackground = true,
    getAngle = function()
        local t = ns:GetModule("Trainer")
        return (t and t.db and t.db.skillAngle) or 200
    end,
    setAngle = function(angle)
        local t = ns:GetModule("Trainer")
        if t and t.db then t.db.skillAngle = angle end
    end,
}
-- Shown only while the Trainer module is on and its "minimap button" option is set.
function SkillPlan:UpdateMinimapButton()
    local trainer = ns:GetModule("Trainer")
    if ns.SetMinimapButtonShown and trainer and trainer.db then
        ns:SetMinimapButtonShown(MINIMAP_BUTTON, trainer.enabled and trainer.db.minimapButton and true or false)
    end
end

ns:RegisterEvent("PLAYER_LOGIN", SkillPlan, function()
    SkillPlan:UpdateMinimapButton()
end)
