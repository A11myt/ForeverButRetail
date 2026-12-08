local addonName, ns = ...

-- In-game test session (/fbr test, developer mode): the checklist from docs/testsession-checkliste.md as
-- a window with Yes/No and a note per point. Answers live in ForeverButRetailDB.testSession and are read
-- after /reload by tools/read-testsession.sh, so the maintainer never has to fill in a Markdown file.
-- Points: Core/TestSessionData.lua. Pure addon UI, nothing protected is touched (works in combat too).
local L = ns.L

local WIDTH, HEIGHT = 580, 500
local ROWS, ROW_H = 9, 42
local ICON = "Interface\\Icons\\INV_Misc_Note_01"

local window

-- Saved state --------------------------------------------------------------------------------

function ns:GetTestSessionDB()
    if not self.db then
        return nil
    end
    local db = type(self.db.testSession) == "table" and self.db.testSession or {}
    db.results = type(db.results) == "table" and db.results or {}
    self.db.testSession = db
    return db
end

local function ItemByID(id)
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        if item.id == id then
            return item
        end
    end
end

-- A point whose module is not loaded or switched off cannot be tested: it counts as skipped.
function ns:IsTestItemAvailable(item)
    if not item.module then
        return true
    end
    local module = self.modules[item.module]
    return module ~= nil and module.enabled == true
end

-- state: "yes", "no" or nil (clear). note: string or nil (keep).
function ns:SetTestResult(id, state, note)
    local db = self:GetTestSessionDB()
    if not (db and ItemByID(id)) then
        return false
    end
    local entry = db.results[id] or {}
    if state ~= nil then
        entry.s = state ~= "" and state or nil
    end
    if note ~= nil then
        entry.note = note ~= "" and note or nil
    end
    entry.t = GetServerTime and GetServerTime() or 0
    entry.char = self:GetCharacterKey()
    db.results[id] = (entry.s or entry.note) and entry or nil
    db.version = self.version
    db.client = table.concat({ GetBuildInfo() }, " ")
    db.started = db.started or entry.t
    return true
end

function ns:GetTestResult(id)
    local db = self:GetTestSessionDB()
    return db and db.results[id]
end

-- answered, total (available, non-optional points), number of "no"
function ns:GetTestSessionProgress()
    local answered, total, no = 0, 0, 0
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        local result = self:GetTestResult(item.id)
        local state = result and result.s
        if self:IsTestItemAvailable(item) and (not item.optional or state) then
            total = total + 1
            if state then
                answered = answered + 1
            end
        end
        if state == "no" then
            no = no + 1
        end
    end
    return answered, total, no
end

function ns:ResetTestSession()
    if self.db then
        self.db.testSession = nil
    end
end


-- Automatic hints ------------------------------------------------------------------------------
-- What the addon can see itself, shown under the point: ("text", "ok"|"bad"|nil). Never a verdict –
-- the maintainer still answers; the hint only says where to look.

local seenEvents = {}   -- event -> true once it fired this session (situation reached)
local reminded = {}     -- item id -> true once its chat reminder was printed this session

local function CountLogged(pattern)
    local count = 0
    for _, message in ipairs(ns.errorLog) do
        if not pattern or message:find(pattern) then
            count = count + 1
        end
    end
    return count
end

local function CountRetailButtons(prefix, count)
    local retail = 0
    for index = 1, count do
        local button = _G[prefix .. index]
        local normal = button and button.GetNormalTexture and button:GetNormalTexture()
        if normal and normal.comfyRetailAtlas then
            retail = retail + 1
        end
    end
    return retail
end

local function ConflictList()
    local names = {}
    if ns.GetConflict then
        for _, part in ipairs({ "actionBars", "unitFrames", "bags", "minimap", "tooltips" }) do
            local other = ns:GetConflict(part)
            if other and not tContains(names, other) then
                names[#names + 1] = other
            end
        end
    end
    return names
end

local AUTO_HINTS = {
    A1 = function()
        local errors = CountLogged()
        if errors == 0 then
            return L["TestSession_HintNoErrors"], "ok"
        end
        return L["TestSession_HintErrors"]:format(errors), "bad"
    end,
    B1 = function()
        local retail = CountRetailButtons("ActionButton", 12)
        return L["TestSession_HintButtons"]:format(retail), retail == 12 and "ok" or "bad"
    end,
    B4 = function()
        if ns.retailArtActive then
            return L["TestSession_HintRetailArt"], "ok"
        end
        return L["TestSession_HintNoRetailArt"], "bad"
    end,
    C1 = function()
        local blocked = CountLogged("ADDON_ACTION")
        if blocked > 0 then
            return L["TestSession_HintBlocked"]:format(blocked), "bad"
        end
        return L["TestSession_HintNotBlocked"], "ok"
    end,
    E1 = function()
        local names = ConflictList()
        if #names == 0 then
            return L["TestSession_HintNoOtherAddons"]
        end
        return L["TestSession_HintOtherAddons"]:format(table.concat(names, ", ")), "ok"
    end,
}

-- text, status for the row under a point (nil: nothing to say).
function ns:GetTestItemHint(item)
    if not self:IsTestItemAvailable(item) then
        return L["TestSession_NotLoaded"]:format(item.module)
    end
    local auto = AUTO_HINTS[item.id]
    if auto then
        local ok, text, status = pcall(auto)
        if ok and text then
            return text, status
        end
    end
    if item.event then
        if seenEvents[item.event] then
            return L["TestSession_HintSituationSeen"], "ok"
        end
        return L["TestSession_HintSituationOpen"]
    end
end

-- Short answer for chat/Discord: "Testsession 0.6.0 (12/43): alles Ja außer A5 (Notiz), D14 · offen: B3".
function ns:GetTestSessionSummary()
    local answered, total = self:GetTestSessionProgress()
    local noList, openList = {}, {}
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        local result = self:GetTestResult(item.id)
        local state = result and result.s
        if state == "no" then
            noList[#noList + 1] = result.note and ("%s (%s)"):format(item.id, result.note) or item.id
        elseif not state and self:IsTestItemAvailable(item) and not item.optional then
            openList[#openList + 1] = item.id
        end
    end
    local text = L["TestSession_SummaryHead"]:format(tostring(self.version), answered, total)
    if #noList == 0 then
        if answered > 0 then
            text = text .. L["TestSession_SummaryAllYes"]
        end
    else
        text = text .. L["TestSession_SummaryExcept"]:format(table.concat(noList, ", "))
    end
    if #openList > 0 then
        text = text .. L["TestSession_SummaryOpen"]:format(table.concat(openList, ", "))
    end
    return text
end

-- Window ---------------------------------------------------------------------------------------

-- Flat list for the scroll frame: section headers followed by their points.
local function BuildEntries(onlyOpen)
    local entries = {}
    for _, section in ipairs(ns.TEST_SESSION_SECTIONS) do
        local header = #entries + 1
        entries[header] = { header = section.title }
        for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
            if item.section == section.key then
                local result = ns:GetTestResult(item.id)
                local open = not (result and result.s) and ns:IsTestItemAvailable(item)
                if not onlyOpen or open then
                    entries[#entries + 1] = { item = item }
                end
            end
        end
        if #entries == header then
            entries[header] = nil -- section without open points
        end
    end
    return entries
end

local function SetButtonState(button, active, r, g, b)
    local text = button:GetFontString()
    if text then
        if active then
            text:SetTextColor(r, g, b)
        else
            text:SetTextColor(0.6, 0.6, 0.6)
        end
    end
    button:SetAlpha(active and 1 or 0.75)
end

-- The note belongs to the point the box was focused for (rows are reused when the list scrolls or
-- "open only" drops an answered point), not to whatever the row shows when focus is lost.
local function SaveNote(edit)
    local id = edit.itemID
    edit.itemID = nil
    if id then
        local result = ns:GetTestResult(id)
        local text = edit:GetText() or ""
        if text ~= ((result and result.note) or "") then
            ns:SetTestResult(id, nil, text)
        end
    end
end

local function UpdateRow(row, entry)
    if row.entry ~= entry and row.note:HasFocus() then
        -- Row is about to show another point: save the typed note for its own point first.
        row.note:ClearFocus()
        SaveNote(row.note)
    end
    row.entry = entry
    if not entry then
        row:Hide()
        return
    end
    row:Show()
    if entry.header then
        row.header:SetText(entry.header)
        row.header:Show()
        row.id:Hide(); row.text:Hide(); row.hint:Hide()
        row.yes:Hide(); row.no:Hide(); row.note:Hide()
        return
    end
    local item = entry.item
    local available = ns:IsTestItemAvailable(item)
    local result = ns:GetTestResult(item.id) or {}
    row.header:Hide()
    row.id:SetText(item.id)
    row.id:Show()
    row.text:SetText(item.text)
    row.text:SetTextColor(available and 1 or 0.5, available and 1 or 0.5, available and 1 or 0.5)
    row.text:Show()
    local hint, status = ns:GetTestItemHint(item)
    row.hint:SetText(hint or "")
    if status == "ok" then
        row.hint:SetTextColor(0.3, 0.85, 0.3)
    elseif status == "bad" then
        row.hint:SetTextColor(1, 0.35, 0.3)
    else
        row.hint:SetTextColor(0.6, 0.6, 0.6)
    end
    row.hint:Show()
    row.yes:Show(); row.no:Show(); row.note:Show()
    row.yes:SetEnabled(available)
    row.no:SetEnabled(available)
    SetButtonState(row.yes, result.s == "yes", 0.2, 1, 0.2)
    SetButtonState(row.no, result.s == "no", 1, 0.25, 0.25)
    if not row.note:HasFocus() then
        row.note:SetText(result.note or "")
    end
end

local function Refresh()
    if not (window and window:IsShown()) then
        return
    end
    window.entries = BuildEntries(window.onlyOpen)
    local offset = FauxScrollFrame_GetOffset(window.scroll)
    for index, row in ipairs(window.rows) do
        UpdateRow(row, window.entries[offset + index])
    end
    FauxScrollFrame_Update(window.scroll, #window.entries, ROWS, ROW_H)
    local answered, total, no = ns:GetTestSessionProgress()
    window.progress:SetText(L["TestSession_Progress"]:format(answered, total, no))
end
ns.RefreshTestSession = Refresh

local function OnAnswer(button, state)
    local entry = button:GetParent().entry
    if not (entry and entry.item) then
        return
    end
    local result = ns:GetTestResult(entry.item.id)
    -- A second click on the active answer clears it again.
    if result and result.s == state then
        state = ""
    end
    ns:SetTestResult(entry.item.id, state)
    Refresh()
end

local function CreateRow(parent, index)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(WIDTH - 52, ROW_H)
    row:SetPoint("TOPLEFT", 14, -58 - (index - 1) * ROW_H)

    -- Full text + hint as tooltip: the row shows at most two lines.
    row:EnableMouse(true)
    row:SetScript("OnEnter", function(self)
        local item = self.entry and self.entry.item
        if not item then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(item.id, 1, 0.82, 0)
        GameTooltip:AddLine(item.text, 1, 1, 1, true)
        local hint = ns:GetTestItemHint(item)
        if hint then
            GameTooltip:AddLine(hint, 0.6, 0.6, 0.6, true)
        end
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)

    row.header = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.header:SetPoint("BOTTOMLEFT", 2, 6)
    row.header:SetTextColor(1, 0.82, 0)

    row.id = row:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    row.id:SetPoint("TOPLEFT", 2, -4)
    row.id:SetWidth(30)
    row.id:SetJustifyH("LEFT")

    row.text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.text:SetPoint("TOPLEFT", 34, -4)
    row.text:SetWidth(300)
    row.text:SetJustifyH("LEFT")
    row.text:SetWordWrap(true)
    row.text:SetMaxLines(2)

    row.hint = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.hint:SetPoint("BOTTOMLEFT", 34, 2)
    row.hint:SetWidth(300)
    row.hint:SetJustifyH("LEFT")
    row.hint:SetWordWrap(false)

    row.yes = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.yes:SetSize(44, 20)
    row.yes:SetPoint("TOPLEFT", 342, -4)
    row.yes:SetText(L["TestSession_Yes"])
    row.yes:SetScript("OnClick", function(self) OnAnswer(self, "yes") end)

    row.no = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    row.no:SetSize(48, 20)
    row.no:SetPoint("LEFT", row.yes, "RIGHT", 2, 0)
    row.no:SetText(L["TestSession_No"])
    row.no:SetScript("OnClick", function(self) OnAnswer(self, "no") end)

    row.note = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    row.note:SetAutoFocus(false)
    row.note:SetSize(118, 20)
    row.note:SetPoint("LEFT", row.no, "RIGHT", 8, 0)
    row.note:SetMaxLetters(120)
    row.note:SetScript("OnEnterPressed", function(self) SaveNote(self); self:ClearFocus() end)
    row.note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    row.note:SetScript("OnEditFocusGained", function(self)
        local entry = self:GetParent().entry
        self.itemID = entry and entry.item and entry.item.id
    end)
    row.note:SetScript("OnEditFocusLost", SaveNote)
    return row
end

local function CreateWindow()
    local frame = ns:CreateWindow({ title = L["TestSession_Title"], width = WIDTH, height = HEIGHT, icon = ICON })

    frame.progress = ns:AddWindowSection(frame, "", 16, -34)

    local onlyOpen = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    onlyOpen:SetSize(22, 22)
    onlyOpen:SetPoint("TOPRIGHT", -110, -29)
    onlyOpen:SetScript("OnClick", function(self)
        frame.onlyOpen = self:GetChecked() and true or false
        FauxScrollFrame_SetOffset(frame.scroll, 0)
        Refresh()
    end)
    local onlyOpenText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    onlyOpenText:SetPoint("LEFT", onlyOpen, "RIGHT", 2, 0)
    onlyOpenText:SetText(L["TestSession_OnlyOpen"])

    frame.scroll = CreateFrame("ScrollFrame", "$parentScroll", frame, "FauxScrollFrameTemplate")
    frame.scroll:SetPoint("TOPLEFT", 12, -56)
    frame.scroll:SetPoint("BOTTOMRIGHT", -32, 44)
    frame.scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_H, Refresh)
    end)

    frame.rows = {}
    for index = 1, ROWS do
        frame.rows[index] = CreateRow(frame, index)
    end

    local summary = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    summary:SetSize(110, 22)
    summary:SetPoint("BOTTOMRIGHT", -14, 12)
    summary:SetText(L["TestSession_SummaryButton"])
    frame.summaryButton = summary

    -- Read-only copy field for the short answer (Ctrl+C), same idea as the Chat extension's URL box.
    local copy = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    copy:SetAutoFocus(false)
    copy:SetHeight(20)
    copy:SetPoint("BOTTOMLEFT", 22, 13)
    copy:SetPoint("RIGHT", summary, "LEFT", -10, 0)
    copy:SetScript("OnEscapePressed", function(self) self:ClearFocus(); self:Hide() end)
    copy:SetScript("OnEnterPressed", function(self) self:ClearFocus(); self:Hide() end)
    copy:SetScript("OnTextChanged", function(self)
        if self:GetText() ~= (frame.summaryText or "") then
            self:SetText(frame.summaryText or "")
        end
        self:HighlightText()
    end)
    copy:SetScript("OnHide", function() frame.footer:Show() end)
    copy:Hide()
    frame.copy = copy

    summary:SetScript("OnClick", function()
        frame.summaryText = ns:GetTestSessionSummary()
        frame.footer:Hide()
        copy:Show()
        copy:SetText(frame.summaryText)
        copy:SetFocus()
        copy:HighlightText()
    end)

    local footer = frame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    footer:SetPoint("BOTTOMLEFT", 16, 18)
    footer:SetPoint("RIGHT", summary, "LEFT", -10, 0)
    footer:SetJustifyH("LEFT")
    footer:SetText(L["TestSession_Footer"])
    frame.footer = footer

    frame:SetScript("OnShow", Refresh)
    frame:SetScript("OnHide", function() copy:Hide() end)
    return frame
end

function ns:ShowTestSession()
    local db = self:GetTestSessionDB()
    if db then
        db.started = db.started or (GetServerTime and GetServerTime() or 0)
    end
    window = window or CreateWindow()
    window:Show()
    Refresh()
    return window
end

local function HandleSlash(args)
    if not ns:IsDevMode() then
        ns:Print(L["TestSession_DevOnly"])
        return
    end
    args = (args or ""):lower()
    if args == "reset" then
        ns:ResetTestSession()
        ns:Print(L["TestSession_Cleared"])
        Refresh()
        return
    end
    if args == "summary" then
        ns:Print(ns:GetTestSessionSummary())
        return
    end
    if window and window:IsShown() then
        window:Hide()
    else
        ns:ShowTestSession()
    end
end

ns:RegisterSlashCommand("test", HandleSlash, "Help_Test", true)

-- Reminders: when a point's situation comes up (merchant, trainer, flight master …), say once per session
-- which point to check now. Only in developer mode and only once the session was opened (db.started).
local function OnSituation(_, event)
    seenEvents[event] = true
    local db = ns:IsDevMode() and ns:GetTestSessionDB()
    if not (db and db.started) then
        return
    end
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        local result = db.results[item.id]
        if item.event == event and not reminded[item.id] and not (result and result.s)
            and ns:IsTestItemAvailable(item) then
            reminded[item.id] = true
            ns:Print(L["TestSession_Reminder"], item.id, item.text)
        end
    end
    Refresh()
end

local situationOwner = {}
local loginOwner = {}
ns:RegisterEvent("PLAYER_LOGIN", loginOwner, function()
    ns:UnregisterEvent("PLAYER_LOGIN", loginOwner)
    local events = {}
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        if item.event and not events[item.event] then
            events[item.event] = true
            ns:RegisterEvent(item.event, situationOwner, OnSituation)
        end
    end
end)

-- For the report (tools/read-testsession.sh): which points could not be tested because their module was
-- off or not loaded. Written at logout, the moment WoW saves the SavedVariables.
local logoutOwner = {}
ns:RegisterEvent("PLAYER_LOGOUT", logoutOwner, function()
    local db = ns.db and type(ns.db.testSession) == "table" and ns.db.testSession
    if not (db and db.started) then
        return
    end
    local skipped = {}
    for _, item in ipairs(ns.TEST_SESSION_ITEMS) do
        if not ns:IsTestItemAvailable(item) then
            skipped[#skipped + 1] = item.id
        end
    end
    db.skipped = skipped
end)
