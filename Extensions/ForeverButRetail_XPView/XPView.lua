local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- A slim XP HUD for levelling: XP per hour (this session), estimated time to the next level and the
-- XP still to go. Its own, unprotected frame, so it is safe to move/show even in combat. The rested
-- (blue) zone is deliberately NOT shown here – Forever's native XP bar already displays it.
--
-- The session is in-memory: start time and start XP are captured at login (or a manual reset), and the
-- rate is simply (XP gained this session) / (hours elapsed). On a level-up the XP base is re-seeded but
-- the running rate carries on, so the estimate stays smooth across levels. Kills/quests-to-level are a
-- rough guess from the average XP per kill / per quest counted this session.

local L = ns.L

local XPView = ns:RegisterModule("XPView", {
    defaults = {
        show = true,
        minimapButton = false,
        lineRate = true,
        lineTime = true,
        lineLeft = true,
        linePercent = true,
        lineKills = true,
        minimapAngle = 150,
        -- pos = { point, relPoint, x, y } once the HUD has been dragged
    },
    options = {
        { type = "header", label = "XPView_HeaderShow" },
        { key = "show", label = "XPView_OptShow", tooltip = "XPView_OptShowTip" },
        { key = "minimapButton", label = "XPView_OptMinimap", tooltip = "XPView_OptMinimapTip" },
        { type = "header", label = "XPView_HeaderLines" },
        { key = "lineRate", label = "XPView_OptLineRate", tooltip = "XPView_OptLineRateTip" },
        { key = "lineTime", label = "XPView_OptLineTime", tooltip = "XPView_OptLineTimeTip" },
        { key = "lineLeft", label = "XPView_OptLineLeft", tooltip = "XPView_OptLineLeftTip" },
        { key = "linePercent", label = "XPView_OptLinePercent", tooltip = "XPView_OptLinePercentTip", parent = "lineLeft",
            disabled = function(m) return not m.db.lineLeft end },
        { key = "lineKills", label = "XPView_OptLineKills", tooltip = "XPView_OptLineKillsTip" },
        { type = "header", label = "XPView_HeaderData" },
        { type = "button", label = "XPView_BtnReset", tooltip = "XPView_BtnResetTip",
            func = function(m) m:ResetSession() end },
        { type = "button", label = "XPView_BtnResetPos", tooltip = "XPView_BtnResetPosTip",
            func = function(m) m:ResetPosition() end },
    },
})

local ICON = "Interface\\Icons\\INV_Misc_Book_11"
local HUD_WIDTH = 170
local UPDATE_INTERVAL = 1 -- only refreshes the elapsed-time derived values; events drive the rest

-- Session state (in-memory; reset on login / manual reset) ---------------------------------------
-- startTime: GetTime() when the session began. startXP: total XP earned since then, accumulated
-- across level-ups (so the per-hour rate spans levels). kills/quests: counts and their XP for the
-- "to level" guesses.
local session

local function MaxLevel()
    -- MAX_PLAYER_LEVEL only exists in the Classic/Cata constants, which camelot does not load.
    return (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60
end

local function IsMaxLevel()
    return (UnitLevel("player") or 1) >= MaxLevel() or (UnitXPMax("player") or 0) <= 0
end

local function NewSession()
    session = {
        startTime = GetTime(),
        startXP = 0,
        lastXP = UnitXP("player") or 0,
        lastXPMax = UnitXPMax("player") or 0,
        lastLevel = UnitLevel and UnitLevel("player") or nil,
        kills = 0, killXP = 0,
        quests = 0, questXP = 0,
    }
end

-- Elapsed hours since the session started (never zero, to avoid a divide-by-zero before any time).
local function ElapsedHours()
    local secs = GetTime() - (session and session.startTime or GetTime())
    return secs / 3600
end

-- XP earned per hour this session, or nil if too little data to be meaningful.
local function XPPerHour()
    if not session or session.startXP <= 0 then
        return nil
    end
    local hours = ElapsedHours()
    if hours <= 0 then
        return nil
    end
    local rate = session.startXP / hours
    return rate > 0 and rate or nil
end

-- Formatting -------------------------------------------------------------------------------------

local function FormatNumber(n)
    n = math.floor(n + 0.5)
    if n >= 1000000 then
        return ("%.1fm"):format(n / 1000000)
    elseif n >= 10000 then
        return ("%.1fk"):format(n / 1000)
    end
    return tostring(n)
end

-- Seconds → "Xh Ym" / "Ym" / "<1m".
local function FormatDuration(seconds)
    seconds = math.floor(seconds + 0.5)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    if hours > 0 then
        return ("%dh %dm"):format(hours, minutes)
    elseif minutes > 0 then
        return ("%dm"):format(minutes)
    end
    return "<1m"
end

-- HUD frame --------------------------------------------------------------------------------------

local hud

local function SavePosition()
    if not hud then
        return
    end
    local point, _, relPoint, x, y = hud:GetPoint()
    if point then
        XPView.db.pos = { point = point, relPoint = relPoint, x = x, y = y }
    end
end

local function ApplyPosition()
    if not hud then
        return
    end
    hud:ClearAllPoints()
    local pos = XPView.db.pos
    if pos then
        hud:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
    else
        hud:SetPoint("TOP", UIParent, "TOP", 0, -160)
    end
end

local function AddRow(frame, index)
    local row = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    row:SetPoint("TOPLEFT", 10, -22 - (index - 1) * 14)
    row:SetPoint("RIGHT", -10, 0)
    row:SetJustifyH("LEFT")
    return row
end

local function CreateHUD()
    hud = CreateFrame("Frame", "ForeverButRetailXPHUD", UIParent, "BackdropTemplate")
    hud:SetWidth(HUD_WIDTH)
    hud:SetFrameStrata("MEDIUM")
    hud:SetClampedToScreen(true)
    hud:SetMovable(true)
    hud:EnableMouse(true)
    hud:RegisterForDrag("LeftButton")
    hud:SetScript("OnDragStart", hud.StartMoving)
    hud:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    if hud.SetBackdrop then
        hud:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 },
        })
        hud:SetBackdropColor(0, 0, 0, 0.7)
        hud:SetBackdropBorderColor(0.4, 0.4, 0.4, 0.8)
    end

    hud.title = hud:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    hud.title:SetPoint("TOPLEFT", 10, -6)
    hud.title:SetText(L["XPView_Title"])
    hud.title:SetTextColor(1, 0.82, 0)

    hud.rows = {}
    for i = 1, 5 do
        hud.rows[i] = AddRow(hud, i)
    end

    hud:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["XPView_TipTitle"], 1, 0.82, 0)
        GameTooltip:AddLine(L["XPView_TipDrag"], 1, 1, 1)
        GameTooltip:Show()
    end)
    hud:SetScript("OnLeave", GameTooltip_Hide)

    hud.elapsed = 0
    ns:SetScript(hud, "OnUpdate", function(self, elapsed)
        self.elapsed = self.elapsed + elapsed
        if self.elapsed >= UPDATE_INTERVAL then
            self.elapsed = 0
            XPView:UpdateHUD()
        end
    end)
    ApplyPosition()
    hud:Hide()
end

-- Builds the list of lines to show from the current state and the enabled options.
function XPView:UpdateHUD()
    if not (hud and hud:IsShown()) then
        return
    end
    local db = self.db
    local rows = hud.rows
    local n = 0
    local function Set(label, value, r, g, b)
        n = n + 1
        local row = rows[n]
        row:SetText(label .. "  |cffffffff" .. value .. "|r")
        row:SetTextColor(r or 0.8, g or 0.8, b or 0.8)
        row:Show()
    end

    if IsMaxLevel() then
        Set(L["XPView_Title"], L["XPView_MaxLevel"], 1, 0.82, 0)
    else
        local xp = UnitXP("player") or 0
        local xpMax = UnitXPMax("player") or 0
        local left = math.max(0, xpMax - xp)
        local rate = XPPerHour()

        if db.lineRate then
            Set(L["XPView_Rate"], rate and FormatNumber(rate) or L["XPView_Unknown"])
        end
        if db.lineTime then
            local text = L["XPView_Unknown"]
            if rate and rate > 0 then
                text = FormatDuration((left / rate) * 3600)
            end
            Set(L["XPView_TimeToLevel"], text, 0.6, 0.9, 1)
        end
        if db.lineLeft then
            local text = FormatNumber(left)
            if db.linePercent and xpMax > 0 then
                text = text .. (" (%d%%)"):format(math.floor((left / xpMax) * 100 + 0.5))
            end
            Set(L["XPView_Remaining"], text)
        end
        if db.lineKills and session then
            if session.kills > 0 and session.killXP > 0 then
                local perKill = session.killXP / session.kills
                Set(L["XPView_Kills"], tostring(math.ceil(left / perKill)))
            end
            if session.quests > 0 and session.questXP > 0 then
                local perQuest = session.questXP / session.quests
                Set(L["XPView_Quests"], tostring(math.ceil(left / perQuest)))
            end
        end
    end

    for i = n + 1, #rows do
        rows[i]:Hide()
    end
    if n == 0 then
        -- No line enabled: keep a minimal body so the HUD is not a bare title bar.
        n = 1
        rows[1]:SetText("")
    end
    hud:SetHeight(24 + n * 14)
end

function XPView:RefreshHUD()
    local shown = self.enabled and self.db.show
    if shown and not hud then
        CreateHUD()
    end
    if hud then
        if shown then
            ApplyPosition()
        end
        hud:SetShown(shown)
        if shown then
            self:UpdateHUD()
        end
    end
    self:RefreshMinimap()
end

function XPView:Toggle()
    self.db.show = not self.db.show
    self:RefreshHUD()
end

function XPView:ResetSession()
    NewSession()
    ns:Print(L["XPView_SessionReset"])
    self:UpdateHUD()
end

function XPView:ResetPosition()
    self.db.pos = nil
    ApplyPosition()
    ns:Print(L["XPView_PosReset"])
end

-- Minimap button ---------------------------------------------------------------------------------

function XPView:RefreshMinimap()
    ns:SetMinimapButtonShown(self.minimapSpec, self.enabled and self.db.minimapButton)
end

-- Events -----------------------------------------------------------------------------------------

-- A quest just turned in: the XP from it arrives via the next PLAYER_XP_UPDATE. Flag it so that delta
-- is attributed to a quest (for the quests-to-level guess) rather than to a kill.
local questTurnIn = false

local function OnQuestTurnedIn()
    if session then
        questTurnIn = true
    end
end

-- XP changed (in-level): the positive delta since the last reading feeds the session total, and is
-- attributed to a quest or a kill for the rough per-source averages. A level-up is handled in
-- OnLevelUp instead (UnitXP wraps to the new level there).
local function OnXPUpdate()
    if not session then
        return
    end
    local xp = UnitXP("player") or 0
    local level = UnitLevel and UnitLevel("player")
    local delta = xp - session.lastXP
    -- A level change counts as a wrap even when the new XP is not below the old reading (a big quest
    -- reward from 100/1000 to 200 in the next level is 1100 XP, not 100).
    local leveled = level and session.lastLevel and level > session.lastLevel
    if delta < 0 or leveled then
        -- Wrapped into a new level (works whichever of XP_UPDATE / LEVEL_UP fires first): the rest of
        -- the old level plus what is already in the new one.
        delta = math.max(0, (session.lastXPMax or 0) - session.lastXP) + xp
    end
    session.lastXP = xp
    session.lastXPMax = UnitXPMax("player") or session.lastXPMax
    session.lastLevel = level or session.lastLevel
    if delta > 0 then
        session.startXP = session.startXP + delta
        if questTurnIn then
            session.quests = session.quests + 1
            session.questXP = session.questXP + delta
        elseif UnitAffectingCombat and UnitAffectingCombat("player") then
            -- A rough per-kill sample: in-combat XP that is not a quest reward.
            session.kills = session.kills + 1
            session.killXP = session.killXP + delta
        end
    end
    questTurnIn = false
    XPView:UpdateHUD()
end

-- Level-up: the remaining XP of the old level still counted toward this session; add it to the total
-- and re-seed the base at the new level's current XP (usually 0), so the rate carries on smoothly.
-- The XP itself is counted in OnXPUpdate (wrap detection), so the order of the two events does not matter.
local function OnLevelUp()
    XPView:RefreshHUD()
end

function XPView:OnEnable()
    if not session then
        NewSession()
    end
    self.minimapSpec = self.minimapSpec or {
        title = L["XPView_TipTitle"],
        lines = { L["XPView_TipClick"] },
        onClick = function() XPView:Toggle() end,
        setIcon = function(texture) texture:SetTexture(ICON) end,
        iconBackground = true,
        getAngle = function() return XPView.db.minimapAngle end,
        setAngle = function(deg) XPView.db.minimapAngle = deg end,
    }
    ns:RegisterUnitEvent("PLAYER_XP_UPDATE", "player", self, OnXPUpdate)
    ns:RegisterEvent("PLAYER_LEVEL_UP", self, OnLevelUp)
    ns:RegisterEvent("QUEST_TURNED_IN", self, OnQuestTurnedIn)
    self:RefreshHUD()
end

function XPView:OnDisable()
    if hud then
        hud:Hide()
    end
    self:RefreshMinimap()
end

function XPView:OnOptionChanged()
    self:RefreshHUD()
end

ns:RegisterSlashCommand("xp", function(args)
    args = (args or ""):lower():match("^%s*(%S*)")
    if args == "reset" then
        XPView:ResetSession()
    else
        XPView:Toggle()
    end
end)
