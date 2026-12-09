local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Chat comfort like Retail, all taint-safe:
--   * class-coloured names and timestamps: Blizzard's own chat settings (CVars chatClassColorOverride,
--     showTimestamps), set out of combat and restored when the option/module is turned off.
--   * clickable URLs via ChatFrameUtil.AddMessageEventFilter (old alias ChatFrame_AddMessageEventFilter);
--     the filter only rewrites the message text, never the author, never a protected frame.
--   * a custom |Hurl:...|h link handled through LinkUtil.RegisterLinkHandler("url") (fallback:
--     hooksecurefunc("SetItemRef")); a click opens a copy box.
-- Filters cannot be removed once added, so they check Chat.enabled + the db flag.

local L = ns.L

local Chat = ns:RegisterModule("Chat", {
    defaults = {
        classColors = true,
        timestamps = true,
        timestampFormat = "%H:%M",
        urls = true,
    },
    options = {
        { type = "header", label = "Chat_HeaderGeneral" },
        { key = "classColors", label = "Chat_OptClassColors", tooltip = "Chat_OptClassColorsTip" },
        { key = "timestamps", label = "Chat_OptTimestamps", tooltip = "Chat_OptTimestampsTip" },
        {
            type = "select", key = "timestampFormat",
            label = "Chat_OptTimestampFormat", tooltip = "Chat_OptTimestampFormatTip",
            parent = "timestamps",
            values = {
                { "%H:%M", "Chat_Fmt24h" },
                { "%H:%M:%S", "Chat_Fmt24hSec" },
                { "%I:%M %p", "Chat_Fmt12h" },
                { "%I:%M:%S %p", "Chat_Fmt12hSec" },
            },
        },
        { key = "urls", label = "Chat_OptUrls", tooltip = "Chat_OptUrlsTip" },
    },
})

local URL_COLOR = "ffffff00"

-- CHAT_MSG_* events whose author is a real player (arg12 of the filter carries the GUID).
local PLAYER_EVENTS = {
    "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE",
    "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
    "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
    "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
    "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
    "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM",
    "CHAT_MSG_CHANNEL",
}

-- Patterns tried in order at each scan position; each captures (prefix, url). The URL body stops
-- before a space so trailing sentence punctuation is not swallowed into the link.
local URL_PATTERNS = {
    -- scheme://host/path
    "^(.-)(%a[%w+.-]+://[^%s|]+)",
    -- www.host/path
    "^(.-)(www%.[^%s|]+%.%a[^%s|]*)",
    -- host.tld with an explicit port (addon.example.com:8080)
    "^(.-)(%w[%w.-]*%.%a%a+:%d+[^%s|]*)",
    -- bare host.tld with a path (example.com/foo)
    "^(.-)(%w[%w.-]*%.%a%a+/[^%s|]*)",
}

-- The copy box is a single reusable frame, built on first use.
local copyBox

local function GetCopyBox()
    if copyBox then
        return copyBox
    end
    -- Shared suite window look (Core/Window.lua): same title bar/close/ESC as the other panels.
    local frame = ns:CreateWindow({ title = L["ModuleShort_Chat"], width = 420, height = 120 })

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", 18, -34)
    title:SetPoint("TOPRIGHT", -18, -34)
    title:SetJustifyH("LEFT")
    frame.title = title

    local edit = CreateFrame("EditBox", nil, frame, "InputBoxTemplate")
    edit:SetAutoFocus(false)
    edit:SetFontObject("ChatFontNormal")
    edit:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 6, -12)
    edit:SetPoint("TOPRIGHT", title, "BOTTOMRIGHT", -6, -12)
    edit:SetHeight(22)
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus(); frame:Hide() end)
    edit:SetScript("OnEnterPressed", function(self) self:ClearFocus(); frame:Hide() end)
    -- Keep the full URL selected so Ctrl+C always copies everything (block editing it away).
    edit:SetScript("OnTextChanged", function(self)
        if self:GetText() ~= (frame.url or "") then
            self:SetText(frame.url or "")
        end
        self:HighlightText()
    end)
    frame.edit = edit

    copyBox = frame
    return frame
end

local function ShowCopyBox(url)
    local frame = GetCopyBox()
    frame.url = url
    frame.title:SetText(L["Chat_CopyTitle"])
    frame.edit:SetText(url)
    frame:Show()
    frame.edit:SetFocus()
    frame.edit:HighlightText()
end

-- Finds the earliest URL in a chunk of text across all patterns. Returns prefix, url, rest or nil.
local function NextURL(text)
    local bestPrefix, bestURL
    for _, pattern in ipairs(URL_PATTERNS) do
        local prefix, url = text:match(pattern)
        if url and (bestPrefix == nil or #prefix < #bestPrefix) then
            bestPrefix, bestURL = prefix, url
        end
    end
    if not bestURL then
        return nil
    end
    return bestPrefix, bestURL, text:sub(#bestPrefix + #bestURL + 1)
end

-- Wraps each URL in the message in a clickable |Hurl:...|h link. Scans left to right so a URL is
-- only wrapped once; messages that already carry a hyperlink (item/quest links) are left alone to
-- avoid touching those links.
local function LinkifyURLs(msg)
    if not msg or msg == "" or msg:find("|H", 1, true) then
        return msg
    end
    local out, text = {}, msg
    local guard = 0
    while true do
        guard = guard + 1
        local prefix, url, rest = NextURL(text)
        if not url or guard > 20 then
            out[#out + 1] = text
            break
        end
        out[#out + 1] = prefix
        out[#out + 1] = ("|Hurl:%s|h|cff%s[%s]|r|h"):format(url, URL_COLOR, url)
        text = rest
    end
    return table.concat(out)
end

-- Class colours and timestamps use Blizzard's own chat settings (CVars chatClassColorOverride and
-- showTimestamps, read by ChatFrameUtil.ShouldColorChatByClass / GetTimestampFormat). Doing it in a
-- message filter broke things: a coloured author string became the player link target (whisper/invite
-- from the name failed), and a stamp in arg1 landed after "[Channel] [Name]:" (review 2026-11-28).
-- The previous CVar values are kept in db so turning an option off restores the user's setting.
local function SetCVarSafe(name, value)
    ns:RunOutOfCombat(function()
        if GetCVar(name) ~= nil and GetCVar(name) ~= value then
            SetCVar(name, value)
        end
    end, "chatCVar:" .. name)
end

local function ApplyNativeSetting(db, flag, cvar, onValue, savedKey)
    if GetCVar(cvar) == nil then
        return -- CVar unknown in this client
    end
    if Chat.enabled and db[flag] then
        if db[savedKey] == nil then
            db[savedKey] = GetCVar(cvar)
        end
        SetCVarSafe(cvar, onValue)
    elseif db[savedKey] ~= nil then
        SetCVarSafe(cvar, db[savedKey])
        db[savedKey] = nil
    end
end

function Chat:ApplyNativeSettings()
    local db = self.db
    ApplyNativeSetting(db, "classColors", "chatClassColorOverride", "0", "prevClassColorCVar")
    -- Blizzard formats the stamp with TimeUtil.BetterDate; its own options end in a space.
    ApplyNativeSetting(db, "timestamps", "showTimestamps", (db.timestampFormat or "%H:%M") .. " ",
        "prevTimestampCVar")
end

-- Only URLs are rewritten in the message text; author and the other arguments pass through untouched.
local function UrlFilter(_, _, msg, ...)
    if not (Chat.enabled and Chat.db.urls) or type(msg) ~= "string" or ns:IsSecret(msg) then
        return false
    end
    local linked = LinkifyURLs(msg)
    if linked ~= msg then
        return false, linked, ...
    end
    return false
end

-- Lines that can carry a URL (player chat plus system text).
local URL_EVENTS = {
    "CHAT_MSG_SYSTEM", "CHAT_MSG_TEXT_EMOTE",
}

local installed = false

local function OpenUrlLink(link)
    if not (Chat.enabled and Chat.db.urls) or type(link) ~= "string" then
        return
    end
    local url = link:match("^url:(.+)$")
    if url then
        ns:SafeCall(ShowCopyBox, url)
    end
end

function Chat:OnEnable()
    self:ApplyNativeSettings()
    if installed then
        return
    end
    local addFilter = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
    if not addFilter then
        return
    end
    installed = true

    for _, event in ipairs(PLAYER_EVENTS) do
        addFilter(event, UrlFilter)
    end
    for _, event in ipairs(URL_EVENTS) do
        addFilter(event, UrlFilter)
    end

    -- A registered handler marks the link as handled, so Blizzard does not open an empty item tooltip.
    -- If another chat add-on already owns the "url" link type, its handler opens our links too; hooking
    -- SetItemRef on top of it would show a second copy box for every click.
    if LinkUtil and LinkUtil.RegisterLinkHandler and LinkUtil.IsLinkHandlerRegistered then
        if not LinkUtil.IsLinkHandlerRegistered("url") then
            LinkUtil.RegisterLinkHandler("url", function(link)
                OpenUrlLink(link)
            end)
        end
    else
        ns:Hook("SetItemRef", OpenUrlLink)
    end
end

function Chat:OnOptionChanged()
    self:ApplyNativeSettings()
end
function Chat:OnDisable()
    -- Message filters cannot be removed; they all check Chat.enabled. CVars go back to the user's values.
    self:ApplyNativeSettings()
end
