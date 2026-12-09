local addonName, ns = ...

-- Bug report (/fbr report): one copyable text with what a maintainer needs to reproduce a problem –
-- suite and client version, language, enabled modules, which parts stepped back for other UI
-- add-ons, the other loaded add-ons and the stored errors (Core/Diagnostics.lua). No character name,
-- realm or local paths: the text is meant to be pasted into a public GitHub issue.

local L = ns.L

local MAX_OTHER_ADDONS = 40
local STACK_LINES = 4
local CONFIRM_SECONDS = 5
local ICON = "Interface\\Icons\\INV_Misc_Note_01"
local MAX_DISABLE_BUTTONS = 3
-- Error brake (opt-in): errors of one module in this session before it is switched off until /reload.
ns.ERROR_BRAKE_LIMIT = 50

local function OnOff(value)
    return value and L["Report_On"] or L["Report_Off"]
end

local function FormatTime(stamp)
    if type(stamp) ~= "number" or stamp <= 0 then
        return "?"
    end
    return date("%Y-%m-%d %H:%M", stamp)
end

local function ClientLine()
    local version, build, buildDate, interface = GetBuildInfo()
    return L["Report_Client"]:format(tostring(version), tostring(build), tostring(buildDate), tostring(interface),
        tostring(GetLocale()))
end

local function CharacterLine()
    local _, classFile = UnitClass("player")
    local width, height = 0, 0
    if GetPhysicalScreenSize then
        width, height = GetPhysicalScreenSize()
    end
    local scale = UIParent and UIParent:GetEffectiveScale() or 1
    return L["Report_Character"]:format(tostring(classFile or "?"), tonumber(UnitLevel("player")) or 0,
        scale, tonumber(width) or 0, tonumber(height) or 0)
end

local function ModuleLines(lines)
    local on, off = {}, {}
    for _, name in ipairs(ns.moduleOrder) do
        table.insert(ns.modules[name].enabled and on or off, name)
    end
    lines[#lines + 1] = L["Report_ModulesOn"]:format(#on, table.concat(on, ", "))
    if #off > 0 then
        lines[#lines + 1] = L["Report_ModulesOff"]:format(table.concat(off, ", "))
    end
    local braked = {}
    for _, name in ipairs(ns.moduleOrder) do
        if ns.modules[name].braked then
            braked[#braked + 1] = name
        end
    end
    if #braked > 0 then
        lines[#lines + 1] = L["Report_Braked"]:format(table.concat(braked, ", "))
    end
    local missing = {}
    for _, name in ipairs(ns.KNOWN_EXTENSIONS or {}) do
        if not ns.modules[name] then
            missing[#missing + 1] = name
        end
    end
    if #missing > 0 then
        lines[#lines + 1] = L["Report_NotLoaded"]:format(table.concat(missing, ", "))
    end
end

local function ConflictLine()
    local parts = {}
    for _, part in ipairs(ns.COMPAT_PARTS or {}) do
        local addon = ns:GetConflict(part)
        if addon then
            parts[#parts + 1] = ("%s→%s"):format(part, addon)
        end
    end
    return L["Report_SteppedBack"]:format(#parts > 0 and table.concat(parts, ", ") or "-")
end

local function OtherAddOnsLine()
    if not (C_AddOns and C_AddOns.GetNumAddOns and C_AddOns.GetAddOnInfo and C_AddOns.IsAddOnLoaded) then
        return L["Report_OtherAddOns"]:format(0, "?")
    end
    local names = {}
    for index = 1, C_AddOns.GetNumAddOns() do
        local name = C_AddOns.GetAddOnInfo(index)
        if type(name) == "string" and C_AddOns.IsAddOnLoaded(index)
            and not name:find("^ForeverButRetail") and not name:find("^Blizzard_") then
            local version = C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(name, "Version")
            names[#names + 1] = (type(version) == "string" and version ~= "") and (name .. " " .. version) or name
        end
    end
    table.sort(names)
    local total = #names
    if total > MAX_OTHER_ADDONS then
        for index = total, MAX_OTHER_ADDONS + 1, -1 do
            names[index] = nil
        end
        names[#names + 1] = "…"
    end
    return L["Report_OtherAddOns"]:format(total, total > 0 and table.concat(names, ", ") or "-")
end

local function ErrorLines(lines)
    local errors = ns:GetErrors()
    if #errors == 0 then
        lines[#lines + 1] = L["Report_NoErrors"]
        return
    end
    -- Newest first: the last thing that went wrong is usually what the report is about.
    local sorted = {}
    for index, entry in ipairs(errors) do
        sorted[index] = entry
    end
    table.sort(sorted, function(a, b) return (a.last or 0) > (b.last or 0) end)
    lines[#lines + 1] = L["Report_Errors"]:format(#sorted)
    local perModule = {}
    for module, count in pairs(ns:GetErrorCounts()) do
        perModule[#perModule + 1] = ("%s %d"):format(module, count)
    end
    table.sort(perModule)
    lines[#lines + 1] = L["Report_PerModule"]:format(table.concat(perModule, ", "))
    for index, entry in ipairs(sorted) do
        lines[#lines + 1] = ("%d) [%dx] %s · %s"):format(index, entry.count or 1, entry.module or "?", entry.text or "")
        lines[#lines + 1] = "   " .. L["Report_ErrorMeta"]:format(tostring(entry.version), FormatTime(entry.last),
            tostring(entry.source or "lua"))
        if entry.stack then
            local shown = 0
            for line in entry.stack:gmatch("[^\n]+") do
                if shown >= STACK_LINES then
                    break
                end
                lines[#lines + 1] = "     " .. line
                shown = shown + 1
            end
        end
    end
end

-- The whole report as text (also used by the simulator scenario).
function ns:BuildReport()
    self:ImportBugGrabber()
    local lines = {
        ("ForeverButRetail %s"):format(tostring(self.version)),
        ClientLine(),
        CharacterLine(),
        L["Report_Settings"]:format(OnOff(self:IsDevMode()), OnOff(self:GetUISettings().respectOtherAddons ~= false),
            OnOff(BugGrabber ~= nil)),
    }
    ModuleLines(lines)
    lines[#lines + 1] = ConflictLine()
    lines[#lines + 1] = OtherAddOnsLine()
    lines[#lines + 1] = ""
    ErrorLines(lines)
    return table.concat(lines, "\n")
end

-- Window -------------------------------------------------------------------------------------------

local window

-- Enabled modules with errors, most errors first (for the "switch off" buttons).
function ns:GetFailingModules()
    local list = {}
    for name, count in pairs(self:GetErrorCounts()) do
        local module = self.modules[name]
        if module and module.enabled then
            list[#list + 1] = { name = name, count = count }
        end
    end
    table.sort(list, function(a, b)
        if a.count ~= b.count then
            return a.count > b.count
        end
        return a.name < b.name
    end)
    return list
end

local Refresh

-- One button per failing module (switches it off for good, like the checkbox in the settings).
local function UpdateDisableButtons()
    local failing = ns:GetFailingModules()
    window.disableLabel:SetText(#failing > 0 and L["Report_DisableLabel"] or L["Report_DisableNone"])
    for index, button in ipairs(window.disableButtons) do
        local item = failing[index]
        button.moduleName = item and item.name
        if item then
            button:SetText(L["Report_Disable"]:format(ns:GetModuleTitle(item.name), item.count))
            button:SetWidth(math.max(110, button:GetTextWidth() + 24))
        end
        button:SetShown(item ~= nil)
    end
end

local function OnDisableClick(button)
    local name = button.moduleName
    if not name then
        return
    end
    ns:RunOutOfCombat(function()
        ns:SetModuleEnabled(name, false)
        ns:Print(L["Report_Disabled"], ns:GetModuleTitle(name))
        if ns.RefreshOptions then
            ns:RefreshOptions()
        end
        if window:IsShown() then
            Refresh()
        end
    end, "report-disable-" .. name)
end

Refresh = function()
    window.text = ns:BuildReport()
    window.edit:SetText(window.text)
    window.edit:SetCursorPosition(0)
    local count = #ns:GetErrors()
    window.status:SetText(count > 0 and L["Report_StatusErrors"]:format(count) or L["Report_StatusNone"])
    window.clear:SetEnabled(count > 0)
    ns:SafeCall(UpdateDisableButtons)
end

local function SelectAll()
    window.edit:SetFocus()
    window.edit:HighlightText()
end

-- Clearing needs a second click within a few seconds (like the reset buttons in the options).
local function OnClearClick(button)
    local now = GetTime()
    if not (button.confirmUntil and now <= button.confirmUntil) then
        button.confirmUntil = now + CONFIRM_SECONDS
        button:SetText(L["Report_ClearConfirm"])
        return
    end
    button.confirmUntil = nil
    button:SetText(L["Report_Clear"])
    ns:ClearErrors()
    Refresh()
end

local function CreateButton(parent, text, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    return button
end

local function GetWindow()
    if window then
        return window
    end
    window = ns:CreateWindow({ title = L["Report_Title"], width = 560, height = 440, icon = ICON })

    local status = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    status:SetPoint("TOPLEFT", 44, -34)
    status:SetPoint("TOPRIGHT", -16, -34)
    status:SetJustifyH("LEFT")
    window.status = status

    local scroll = CreateFrame("ScrollFrame", "$parentScroll", window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -58)
    scroll:SetPoint("BOTTOMRIGHT", -34, 96)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetAutoFocus(false)
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetWidth(500)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); window:Hide() end)
    -- Read-only: typing restores the report, so Ctrl+C always copies the real thing.
    edit:SetScript("OnTextChanged", function(self, userInput)
        if userInput and self:GetText() ~= window.text then
            self:SetText(window.text or "")
            self:HighlightText()
        end
    end)
    scroll:SetScrollChild(edit)
    window.edit = edit

    local hint = window:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 44)
    hint:SetPoint("BOTTOMRIGHT", -16, 44)
    hint:SetJustifyH("LEFT")
    hint:SetText(L["Report_Hint"])

    local disableLabel = window:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
    disableLabel:SetPoint("BOTTOMLEFT", 16, 72)
    window.disableLabel = disableLabel
    window.disableButtons = {}
    local previous = disableLabel
    for index = 1, MAX_DISABLE_BUTTONS do
        local button = CreateButton(window, "", 110, OnDisableClick)
        button:SetPoint("LEFT", previous, "RIGHT", index == 1 and 8 or 4, 0)
        button:Hide()
        window.disableButtons[index] = button
        previous = button
    end

    local selectButton = CreateButton(window, L["Report_SelectAll"], 150, SelectAll)
    selectButton:SetPoint("BOTTOMLEFT", 14, 14)
    local refresh = CreateButton(window, L["Report_Refresh"], 120, Refresh)
    refresh:SetPoint("LEFT", selectButton, "RIGHT", 8, 0)
    window.clear = CreateButton(window, L["Report_Clear"], 150, OnClearClick)
    window.clear:SetPoint("BOTTOMRIGHT", -14, 14)

    window:SetScript("OnShow", Refresh)
    ns.reportWindow = window -- for the simulator scenario
    return window
end

function ns:ShowReport()
    local frame = GetWindow()
    if frame:IsShown() then
        Refresh()
    else
        frame:Show()
    end
    SelectAll()
end

local function HandleSlash(args)
    if (args or ""):lower() == "clear" then
        ns:ClearErrors()
        ns:Print(L["Report_Cleared"])
        if window and window:IsShown() then
            Refresh()
        end
        return
    end
    ns:ShowReport()
end

ns:RegisterSlashCommand("report", HandleSlash, "Help_Report")

-- Error brake (option, General page, default off): a module that keeps failing in this session is
-- switched off until the next /reload (its saved on/off choice stays), so it cannot flood the error
-- handler or cost FPS. BugGrabber imports do not count (they are errors already seen).
ns:AddErrorListener(function(entry)
    local name = entry.module
    local module = name and ns.modules[name]
    if not module or entry.source == "BugGrabber" then
        return
    end
    module.sessionErrors = (module.sessionErrors or 0) + 1
    local settings = ns:GetUISettings()
    if module.braked or not module.enabled or module.sessionErrors < ns.ERROR_BRAKE_LIMIT
        or not (settings and settings.errorBrake) then
        return
    end
    module.braked = true
    -- Outside the code that just failed, and protected frames only out of combat.
    ns:After(0, function()
        ns:RunOutOfCombat(function()
            ns:DisableModule(name)
            ns:Print(L["Report_BrakeTripped"], ns:GetModuleTitle(name), module.sessionErrors)
        end, "error-brake-" .. name)
    end)
end)

-- One chat line per session at the first new error (option "Error hint", General page). Printed a moment
-- later, outside the code that just failed.
local HINT_DELAY = 2
ns:AddErrorListener(function(entry, isNew)
    -- BugGrabber finds are imported while the report opens – the user is already looking at them.
    if ns.errorHinted or not isNew or entry.source == "BugGrabber" then
        return
    end
    ns.errorHinted = true
    ns:After(HINT_DELAY, function()
        local settings = ns:GetUISettings()
        if settings and settings.errorHint ~= false then
            ns:Print(L["Report_ChatHint"], entry.module or "?")
        end
    end)
end)
