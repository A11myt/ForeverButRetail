local addonName = ...
-- Extension addon: uses the ForeverButRetail base API (see Core/Init.lua).
local ns = ForeverButRetail

-- Layer swap through a party invite. Forever moves a player who joins a group onto the leader's layer
-- ("sharding"); this module asks other players for such an invite, accepts it, waits until the game has
-- moved us and leaves the group again. It speaks the wire formats of the existing layer networks, so it
-- finds hosts without them running this suite (own code; only the message formats are shared, for
-- interoperability – see AGENTS.md):
--   LayerSwap  (prefix "LayerSwap"): ask  "inv layer <LS <zone> not <id> r3>" by addon whisper to the
--              players a /who of the zone returns; a host answers "heard <asker>|<id>|<zone>|<h/s/p/o>"
--              and invites. Layer Anarchy answers the same asks.
--   Layer Hop  (prefix "FLHNET2"): host side only (DR/LQ/LR/WP/CQ) – its users find hosts through
--              their own channel roster.
-- Layers can no longer be read since the 20 Nov hotfix; layer ids are random tokens per "epoch" (one
-- epoch = one layer we sat on), and the id of a host we moved to is adopted, as the networks do.

local L = ns.L

local LayerSwap = ns:RegisterModule("LayerSwap", {
    defaults = {
        autoAccept = true,
        autoLeave = true,
        host = false,
        invitesPerHour = 20,
        minimapButton = true,
        minimapAngle = 160,
        epoch = 1,
        swaps = 0,
        hosted = 0,
        knownHosts = {},   -- [key] = { name, zone, at }: players that offered a swap, asked first next time
    },
    options = {
        { type = "header", label = "LayerSwap_HeaderGeneral" },
        { type = "button", label = "LayerSwap_BtnOpen", tooltip = "LayerSwap_BtnOpenTip",
            func = function() LayerSwap:Toggle() end },
        { key = "autoAccept", label = "LayerSwap_OptAccept", tooltip = "LayerSwap_OptAcceptTip" },
        { key = "autoLeave", label = "LayerSwap_OptLeave", tooltip = "LayerSwap_OptLeaveTip" },
        { type = "header", label = "LayerSwap_HeaderHost" },
        { key = "host", label = "LayerSwap_OptHost", tooltip = "LayerSwap_OptHostTip" },
        { type = "slider", key = "invitesPerHour", label = "LayerSwap_OptLimit", tooltip = "LayerSwap_OptLimitTip",
            min = 5, max = 60, step = 5, parent = "host" },
        { key = "minimapButton", label = "LayerSwap_OptMinimap", tooltip = "LayerSwap_OptMinimapTip" },
    },
})

LayerSwap.ICON = "Interface\\Icons\\Spell_Arcane_PortalDalaran"

local LS_PREFIX, FLH_PREFIX = "LayerSwap", "FLHNET2"
local RULES_TAG = "r3"
local FLH_WIRE, FLH_VERSION = "0.1.3", "0.2.1"
local TOKEN_MIN, TOKEN_MAX = 100000, 999999
local BURST, BURST_GAP, MAX_ASK = 10, 0.5, 49
local KNOWN_FOR = 3600     -- s a host that offered a swap is asked first
local WHO_WAIT = 5
local INVITE_WAIT = 30      -- s without an invite before the ask gives up
local MOVE_WAIT = 30        -- s in the host's group without being moved
local SAME_WAIT = 10        -- s in phase with the host right away = host was on our layer
local LEAVE_DELAY = 1       -- s after the move before leaving (leaving at once can move us back)
local POLL = 0.2
local HOST_GAP = 60         -- s before the same asker is invited again
local GUEST_WAIT = 60       -- s a host waits for an invited guest to join
local RELEASE_AFTER = 20    -- s after the guest moved before the host leaves a group of guests only
local SHARDING = Enum and Enum.PhaseReason and Enum.PhaseReason.Sharding or 1

-- ------------------------------------------------------------------ helpers

local function Plain(value)
    if value == nil or ns:IsSecret(value) then
        return nil
    end
    return value
end

local function Short(name)
    name = Plain(name)
    return name and name:match("^([^%-]+)") or nil
end

local function Key(name)
    local short = Short(name)
    return short and short:lower() or nil
end

local function MyKey()
    return Key(UnitName("player"))
end

-- The zone-level map the player is in (the networks compare zones, not sub-maps).
local function RawMapID()
    return C_Map and C_Map.GetBestMapForUnit and Plain(C_Map.GetBestMapForUnit("player"))
end

local function ZoneOf(mapID)
    local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    local guard = 0
    while mapID and guard < 8 do
        local info = C_Map.GetMapInfo(mapID)
        if not info then
            return nil
        end
        if info.mapType == zoneType then
            return mapID
        end
        if not info.parentMapID or info.parentMapID == 0 or (info.mapType or 0) < zoneType then
            return mapID
        end
        mapID, guard = info.parentMapID, guard + 1
    end
    return mapID
end

local function ZoneMapID()
    return ZoneOf(RawMapID())
end

local function Send(prefix, text, chatType, target)
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, text, chatType, target)
    return ok and result
end

local function After(seconds, func, ...)
    local args, n = { ... }, select("#", ...)
    ns:After(seconds, function()
        if LayerSwap.enabled then
            ns:SafeCall(func, unpack(args, 1, n))
        end
    end)
end

-- Layer ids: a random token per epoch; after a swap the host's id is adopted for the LayerSwap net.
local tokens, adopted = {}, nil

local function Token(net)
    local epoch = LayerSwap.db.epoch
    local token = tokens[net]
    if not token or token.epoch ~= epoch then
        token = { epoch = epoch, value = math.random(TOKEN_MIN, TOKEN_MAX) }
        tokens[net] = token
    end
    return token.value
end

local function LayerSwapID()
    local epoch = LayerSwap.db.epoch
    if adopted and adopted.epoch == epoch then
        return adopted.id
    end
    return Token("ls") .. "-" .. (epoch % 100)
end

local function FlhKey()
    return tostring(Token("flh"))
end

local function UnitByKey(key)
    for i = 1, 4 do
        local unit = "party" .. i
        if UnitExists(unit) and Key(UnitName(unit)) == key then
            return unit
        end
    end
end

-- ------------------------------------------------------------------ status

LayerSwap.status = { text = "", tone = "idle" }

local function SetStatus(key, tone, ...)
    LayerSwap.status.text = L[key]:format(...)
    LayerSwap.status.tone = tone or "idle"
    if LayerSwap.RefreshWindow then
        LayerSwap:RefreshWindow()
    end
end

-- ------------------------------------------------------------------ asking (our swap)

local swap  -- current ask: { zone, notId, line, queue, asked, offers, phase, host, ... }

local function Moved()
    LayerSwap.db.epoch = LayerSwap.db.epoch + 1
end

local resultAt = -math.huge

local function FinishSwap(statusKey, tone, ...)
    if swap and swap.ticker then
        swap.ticker:Cancel()
    end
    swap = nil
    resultAt = GetTime()
    SetStatus(statusKey, tone, ...)
end

-- Back to "Ready" – but a swap's result stays readable for a while.
local function ShowReady()
    if swap or GetTime() - resultAt < 15 then
        return
    end
    SetStatus(LayerSwap.db.host and "LayerSwap_StatusHosting" or "LayerSwap_StatusIdle", LayerSwap.db.host and "ok" or "idle")
end

local function LeaveGroup()
    if IsInGroup() and C_PartyInfo and C_PartyInfo.LeaveParty then
        C_PartyInfo.LeaveParty()
    end
end

local function Burst(st)
    if swap ~= st or (st.phase ~= "asking" and st.phase ~= "who") then
        return
    end
    local sent = 0
    while sent < BURST and st.next <= #st.queue do
        local name = st.queue[st.next]
        local result = Send(LS_PREFIX, st.line, "WHISPER", name)
        if result == (Enum.SendAddonMessageResult and Enum.SendAddonMessageResult.AddonMessageThrottle) then
            break
        end
        st.asked[Key(name)] = true
        st.next, sent = st.next + 1, sent + 1
    end
    SetStatus("LayerSwap_StatusAsking", "busy", st.next - 1, #st.queue)
    if st.next <= #st.queue then
        After(BURST_GAP, Burst, st)
    end
end

local function OnWhoList()
    local st = swap
    ns:UnregisterEvent("WHO_LIST_UPDATE", LayerSwap)
    if C_FriendList.SetWhoToUi then
        C_FriendList.SetWhoToUi(false)
    end
    if not (st and st.phase == "who") then
        return
    end
    local me, here, elsewhere, seen = MyKey(), {}, {}, {}
    for _, name in ipairs(st.queue) do
        seen[Key(name)] = true
    end
    local num = Plain(C_FriendList.GetNumWhoResults()) or 0
    for i = 1, math.min(num, 50) do
        local info = C_FriendList.GetWhoInfo(i)
        local name = info and Plain(info.fullName)
        local key = Key(name)
        if key and key ~= me and not seen[key] then
            seen[key] = true
            local list = Plain(info.area) == st.zoneName and here or elsewhere
            list[#list + 1] = name
        end
    end
    for _, name in ipairs(elsewhere) do
        here[#here + 1] = name
    end
    -- known hosts are already in the queue (and maybe asked); the /who names go behind them
    local busy = st.next <= #st.queue
    for _, name in ipairs(here) do
        if #st.queue >= MAX_ASK then
            break
        end
        st.queue[#st.queue + 1] = name
    end
    st.phase = "asking"
    if #st.queue == 0 then
        return FinishSwap("LayerSwap_StatusNobody", "warn")
    end
    if not busy then
        Burst(st)
    end
end

local function AskTimeout(st)
    if swap ~= st then
        return
    end
    if st.phase == "who" then
        ns:UnregisterEvent("WHO_LIST_UPDATE", LayerSwap)
        return FinishSwap("LayerSwap_StatusWhoFailed", "warn")
    end
    if st.phase == "asking" then
        local offers = 0
        for _ in pairs(st.offers) do
            offers = offers + 1
        end
        FinishSwap(offers > 0 and "LayerSwap_StatusNoInvite" or "LayerSwap_StatusNoHost", "warn")
    end
end

-- Players that offered a swap in this zone within the last hour, newest first.
local function KnownHosts(zone)
    local known, now, list = LayerSwap.db.knownHosts, time(), {}
    for key, h in pairs(known) do
        if now - h.at > KNOWN_FOR then
            known[key] = nil
        elseif h.zone == zone and key ~= MyKey() then
            list[#list + 1] = h
        end
    end
    table.sort(list, function(a, b) return a.at > b.at end)
    local names = {}
    for i = 1, math.min(#list, MAX_ASK) do
        names[i] = list[i].name
    end
    return names
end

-- Must run inside a click or a typed command: /who needs a hardware event.
function LayerSwap:StartSwap()
    if swap or not self.enabled then
        return
    end
    if IsInGroup() then
        return SetStatus("LayerSwap_StatusInGroup", "warn")
    end
    if InCombatLockdown() or IsInInstance() then
        return SetStatus("LayerSwap_StatusNotHere", "warn")
    end
    local zone = ZoneMapID()
    local info = zone and C_Map.GetMapInfo(zone)
    local zoneName = info and Plain(info.name)
    if not (zoneName and zoneName ~= "" and C_FriendList and C_FriendList.SendWho) then
        return SetStatus("LayerSwap_StatusNoZone", "warn")
    end
    local st = { zone = zone, zoneName = zoneName, notId = LayerSwapID(), asked = {}, offers = {},
        replies = {}, phase = "who", started = GetTime(), queue = KnownHosts(zone), next = 1 }
    st.line = ("inv layer <LS %d not %s %s>"):format(zone, st.notId, RULES_TAG)
    swap = st
    -- hosts that offered a swap here lately are asked at once, without waiting for the /who
    if #st.queue > 0 then
        Burst(st)
    end
    ns:RegisterEvent("WHO_LIST_UPDATE", self, OnWhoList)
    if C_FriendList.SetWhoToUi then
        C_FriendList.SetWhoToUi(true)
    end
    local origin = Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social
    local ok = pcall(C_FriendList.SendWho, (WHO_TAG_ZONE or "z-") .. '"' .. zoneName .. '"', origin)
    if not ok then
        ns:UnregisterEvent("WHO_LIST_UPDATE", self)
        if #st.queue == 0 then
            return FinishSwap("LayerSwap_StatusWhoFailed", "warn")
        end
        st.phase = "asking"
    end
    if #st.queue == 0 then
        SetStatus("LayerSwap_StatusSearching", "busy", zoneName)
    end
    After(WHO_WAIT, function()
        if swap == st and st.phase == "who" then
            ns:UnregisterEvent("WHO_LIST_UPDATE", LayerSwap)
            if #st.queue == 0 then
                return AskTimeout(st)
            end
            st.phase = "asking"
        end
    end)
    After(WHO_WAIT + INVITE_WAIT, AskTimeout, st)
end

function LayerSwap:CancelSwap()
    if not swap then
        return
    end
    if swap.phase == "joined" and self.db.autoLeave then
        LeaveGroup()
    end
    FinishSwap("LayerSwap_StatusCancelled", "idle")
end

function LayerSwap:IsSwapping()
    return swap ~= nil
end

local function GiveUp(st, statusKey)
    if LayerSwap.db.autoLeave then
        LeaveGroup()
    end
    FinishSwap(statusKey, "warn", st.host)
end

-- In the host's group: watch the host's phase until the game moved us onto their layer.
local function WatchMove(st)
    if swap ~= st or st.phase ~= "joined" then
        return
    end
    local unit = UnitByKey(st.hostKey)
    local now = GetTime()
    if not unit then
        if now - st.acceptedAt > 5 and not IsInGroup() then
            return FinishSwap("LayerSwap_StatusGroupGone", "warn")
        end
        if now - st.acceptedAt > MOVE_WAIT then
            return GiveUp(st, "LayerSwap_StatusStuck")
        end
        return
    end
    -- the clocks start when the host shows up in our party, not at the accept
    st.joinedAt = st.joinedAt or now
    local reason = UnitPhaseReason and Plain(UnitPhaseReason(unit))
    if reason == SHARDING then
        st.apart = true
        if now - st.joinedAt > MOVE_WAIT then
            return GiveUp(st, "LayerSwap_StatusStuck")
        end
    elseif reason == nil then
        -- not apart and the invite came from our own shard: the host was on our layer
        if not st.apart then
            if now - st.joinedAt > SAME_WAIT then
                GiveUp(st, "LayerSwap_StatusSame")
            end
            return
        end
        st.phase = "moved"
        Moved()
        local reply = st.replies[st.hostKey]
        if reply and reply.layer and reply.zone == st.zone and reply.layer ~= st.notId then
            adopted = { id = reply.layer, epoch = LayerSwap.db.epoch }
        end
        LayerSwap.db.swaps = LayerSwap.db.swaps + 1
        if LayerSwap.db.autoLeave then
            After(LEAVE_DELAY, LeaveGroup)
        end
        PlaySound(SOUNDKIT.READY_CHECK)
        ns:Print(L["LayerSwap_Moved"]:format(st.host))
        FinishSwap("LayerSwap_StatusMoved", "ok", st.host)
    end
end

local function EnterJoined(st)
    st.phase, st.acceptedAt = "joined", GetTime()
    SetStatus("LayerSwap_StatusJoined", "busy", st.host)
    st.ticker = ns:NewTicker(POLL, function()
        ns:SafeCall(WatchMove, st)
    end)
end

-- Accepting must also mark Blizzard's invite popup as accepted: hiding it otherwise declines the invite.
local function AcceptInvite()
    if not pcall(AcceptGroup) then
        return false
    end
    local dialog = StaticPopup_FindVisible and StaticPopup_FindVisible("PARTY_INVITE")
    if dialog then
        dialog.inviteAccepted = 1
        dialog:Hide()
    end
    return true
end

-- isCrossShard: the inviter is on another layer. Only hosts that answered "h", or players we asked who
-- really are on another layer, count; friends inviting for something else on our layer are left alone.
local function OnInviteRequest(_, _, name, _, _, _, _, isCrossShard)
    local st = swap
    local key = Key(name)
    if not (st and key and (st.phase == "asking" or st.phase == "who")) then
        return
    end
    isCrossShard = Plain(isCrossShard)
    if not (st.offers[key] or (st.asked[key] and isCrossShard)) then
        return
    end
    st.host, st.hostKey, st.apart = Short(name), key, isCrossShard and true or nil
    if LayerSwap.db.autoAccept then
        if AcceptInvite() then
            EnterJoined(st)
        end
    else
        st.pendingInvite = true
    end
end

-- Invite accepted by hand (auto-accept off): follow the swap once the host is in our party.
local function OnRosterUpdate()
    local st = swap
    if st and (st.phase == "asking" or st.phase == "who") and st.pendingInvite and UnitByKey(st.hostKey) then
        EnterJoined(st)
    end
end

-- "heard <asker>|<layer>|<zone>|<flag>" from a LayerSwap host
local function OnHeard(sender, key, asker, layer, zone, flag)
    local st = swap
    if not (st and Key(asker) == MyKey()) then
        return
    end
    local real = #layer <= 24 and layer:match("^%d+%-%d+$") ~= nil
    st.replies[key] = { layer = real and layer or nil, zone = tonumber(zone) }
    if flag == "h" and real and layer ~= st.notId then
        st.offers[key] = true
        LayerSwap.db.knownHosts[key] = { name = sender, zone = tonumber(zone) or st.zone, at = time() }
        if st.phase == "asking" or st.phase == "who" then
            SetStatus("LayerSwap_StatusOffer", "busy", Short(sender))
        end
    end
end

-- ------------------------------------------------------------------ hosting

local guests, sentAt, lastInvite = {}, {}, {}

local function InvitesWithin(seconds)
    local now, n = time(), 0
    for i = #sentAt, 1, -1 do
        if now - sentAt[i] < seconds then
            n = n + 1
        elseif now - sentAt[i] >= 3600 then
            table.remove(sentAt, i)
        end
    end
    return n
end

local function InvitesLastHour()
    return InvitesWithin(3600)
end

-- One answer per sender every few seconds, so whisper spam gets no echo of its own.
local repliedAt = {}

local function MayReply(kind, key, gap)
    local id = kind .. key
    local now = GetTime()
    if repliedAt[id] and now - repliedAt[id] < gap then
        return false
    end
    repliedAt[id] = now
    return true
end

local function GroupIsGuests()
    if not IsInGroup() then
        return true
    end
    if IsInRaid() or not UnitIsGroupLeader("player") then
        return false
    end
    for i = 1, 4 do
        local unit = "party" .. i
        if UnitExists(unit) and not guests[Key(UnitName(unit))] then
            return false
        end
    end
    return true
end

-- Why we cannot host right now, or nil. "off" / "busy" map onto the networks' refusal flags.
local function HostBlocked(askerKey, askerZone)
    if not (LayerSwap.enabled and LayerSwap.db.host) then
        return "off"
    end
    if swap or InCombatLockdown() or IsInInstance() or not GroupIsGuests() then
        return "busy"
    end
    if (IsInGroup() and GetNumGroupMembers() >= 5) or InvitesLastHour() >= LayerSwap.db.invitesPerHour then
        return "busy"
    end
    if askerZone and askerZone ~= ZoneMapID() then
        return "busy"
    end
    if askerKey and lastInvite[askerKey] and GetTime() - lastInvite[askerKey] < HOST_GAP then
        return "recent"
    end
end

local function HostInvite(name)
    local key = Key(name)
    if not key or key == MyKey() then
        return false
    end
    local ok = pcall(C_PartyInfo.InviteUnit, name)
    if not ok then
        return false
    end
    guests[key] = { name = Short(name), invitedAt = GetTime() }
    lastInvite[key] = GetTime()
    sentAt[#sentAt + 1] = time()
    LayerSwap.db.hosted = LayerSwap.db.hosted + 1
    SetStatus("LayerSwap_StatusHostInvite", "busy", Short(name))
    return true
end

-- Guests: drop the ones who never joined; leave a group of moved guests after a while.
local function CheckGuests()
    if not next(guests) then
        return
    end
    local now, allMoved, any = GetTime(), true, false
    for key, g in pairs(guests) do
        local unit = UnitByKey(key)
        if unit then
            any = true
            g.joinedAt = g.joinedAt or now
            if not g.movedAt then
                local reason = UnitPhaseReason and Plain(UnitPhaseReason(unit))
                if reason == SHARDING then
                    g.apart = true
                end
                local waited = now - g.joinedAt
                if (g.apart and reason == nil) or (not g.apart and waited > SAME_WAIT) or waited > GUEST_WAIT then
                    g.movedAt = now
                end
            end
            allMoved = allMoved and g.movedAt ~= nil
        elseif g.joinedAt or now - g.invitedAt > GUEST_WAIT then
            guests[key] = nil
        else
            allMoved = false
        end
    end
    if any and allMoved and GroupIsGuests() and not IsInInstance() then
        local last = 0
        for _, g in pairs(guests) do
            last = math.max(last, g.movedAt or 0)
        end
        if now - last > RELEASE_AFTER then
            LeaveGroup()
            wipe(guests)
        end
    end
    if not next(guests) then
        ShowReady()
    end
end

local NOT_NOW = { off = "o", recent = "s", busy = "p" }

-- LayerSwap ask: "inv layer <LS <zone> [want <id>] [not <id> ...] [rN] [pX.Y] [x,y]>"
local function OnLayerSwapAsk(text, sender, key)
    local body = text:match("<LS([^<>]*)>")
    if not body then
        return
    end
    local zone = tonumber(body:match("^%s*(%d+)"))
    if not zone or not MayReply("ls", key, 3) then
        return
    end
    local function heard(flag)
        Send(LS_PREFIX, ("heard %s|%s|%s|%s"):format(Short(sender), LayerSwapID(), ZoneMapID() or "-", flag),
            "WHISPER", sender)
    end
    local why = HostBlocked(key, zone)
    if why then
        return heard(NOT_NOW[why])
    end
    local me = LayerSwapID()
    local want = body:match("want%s+(%d+%-%d+)")
    local skip = want and want ~= me
    for id in body:gmatch("not%s+(%d+%-%d+)") do
        if id == me then
            skip = true
            Send(LS_PREFIX, "same", "WHISPER", sender)
        end
    end
    if skip then
        return heard("s")
    end
    heard("h")
    if not HostInvite(sender) then
        heard("p")
    end
end

local function OnLayerSwapMessage(text, chatType, sender, key)
    if chatType == "WHISPER" and text:find("^[Ii][Nn][Vv] [Ll][Aa][Yy][Ee][Rr]") then
        return OnLayerSwapAsk(text, sender, key)
    end
    local asker, layer, zone, flag = text:match("^heard (.-)|([^|]*)|([^|]*)|([^|]*)$")
    if asker then
        OnHeard(sender, key, asker, layer, zone, flag)
    end
end

-- Forever Layer Hop, host side. Fields are split on "|" or ":".
local function Split(s)
    local fields, pos = {}, 1
    while true do
        local at = s:find("[|:]", pos)
        if not at then
            fields[#fields + 1] = s:sub(pos)
            return fields
        end
        fields[#fields + 1] = s:sub(pos, at - 1)
        pos = at + 1
    end
end

local function IsNum(v)
    return v ~= nil and v:find("^%d+$") ~= nil
end

local function LangTag()
    local lang = GetLocale():sub(1, 2)
    local known = { en = 1, pt = 1, es = 1, de = 1, fr = 1, ko = 1, zh = 1, ja = 1, ru = 1 }
    return known[lang] and lang or "other"
end

local function FlhHere(map)
    map = tonumber(map)
    return map ~= nil and (map == RawMapID() or ZoneOf(map) == ZoneMapID())
end

local function FlhTail()
    return ("LANG=%s|POP=0|BUILD=%s"):format(LangTag(), FLH_VERSION)
end

local function FlhRealm()
    local realm = (Plain(GetNormalizedRealmName and GetNormalizedRealmName() or GetRealmName()) or ""):gsub("[|:%s]", "")
    return realm ~= "" and realm or "?"
end

local flhOffers = {}

local function FlhHost(id, sender, key)
    local function whisper(msg)
        Send(FLH_PREFIX, msg, "WHISPER", sender)
    end
    local why = HostBlocked(key)
    if why then
        return whisper(("LN|%s|%s"):format(id, why == "off" and "hosting disabled" or "busy"))
    end
    whisper("LW|" .. id)
    if HostInvite(sender) then
        whisper("LI|" .. id)
    else
        whisper(("LN|%s|invite failed"):format(id))
    end
end

local function OnFlhMessage(text, chatType, sender, key)
    local f = Split(text)
    local cmd, id = f[1], f[2]
    local whispered = chatType == "WHISPER"
    local hostFlag = HostBlocked() == nil and 1 or 0
    if cmd == "DR" or cmd == "ZI" then
        if not (whispered and IsNum(id)) or not MayReply("dr", key, 3) then
            return
        end
        if not FlhHere(f[3]) or f[4] ~= FlhKey() then
            return Send(FLH_PREFIX, ("LN|%s|layer changed"):format(id), "WHISPER", sender)
        end
        FlhHost(id, sender, key)
    elseif cmd == "LQ" then
        if not (IsNum(id) and (whispered or chatType == "CHANNEL")) or HostBlocked(key) then
            return
        end
        local mine = FlhKey()
        if not FlhHere(f[3]) or (f[4] ~= "*" and f[4] ~= mine) or f[5] == mine then
            return
        end
        flhOffers[key] = { id = id, t = GetTime() }
        Send(FLH_PREFIX, ("LO|%s|%d|%s|%d|%d|ACT=0|LANG=%s"):format(id, RawMapID() or 0, mine,
            GetNumGroupMembers(), InvitesWithin(60), LangTag()), "WHISPER", sender)
    elseif cmd == "LR" then
        local offer = flhOffers[key]
        flhOffers[key] = nil
        if not IsNum(id) then
            return
        end
        if not (offer and offer.id == id and GetTime() - offer.t < 30) then
            return Send(FLH_PREFIX, ("LN|%s|host unavailable"):format(id), "WHISPER", sender)
        end
        if not FlhHere(f[3]) or f[4] ~= FlhKey() then
            return Send(FLH_PREFIX, ("LN|%s|layer changed"):format(id), "WHISPER", sender)
        end
        FlhHost(id, sender, key)
    elseif cmd == "WP" and whispered and IsNum(id) and MayReply("wp", key, 2) then
        Send(FLH_PREFIX, ("WR|%s|%s|%s|%d|%s|%d|%s"):format(id, FlhRealm(), FLH_WIRE, RawMapID() or 0, FlhKey(),
            hostFlag, FlhTail()), "WHISPER", sender)
    elseif cmd == "CQ" and IsNum(id) and (whispered or (chatType == "CHANNEL" and FlhHere(f[3])))
        and MayReply("cq", key, 10) then
        Send(FLH_PREFIX, ("CA|%s|%d|%s|%d|%s|%s|%s"):format(id, RawMapID() or 0, FlhKey(), hostFlag, FLH_WIRE,
            FlhRealm(), FlhTail()), "WHISPER", sender)
    end
end

-- ------------------------------------------------------------------ events

local function OnAddonMessage(_, _, prefix, text, chatType, sender)
    prefix, text, chatType, sender = Plain(prefix), Plain(text), Plain(chatType), Plain(sender)
    if not (prefix and text and sender) then
        return
    end
    local key = Key(sender)
    if not key or key == MyKey() then
        return
    end
    if prefix == LS_PREFIX then
        OnLayerSwapMessage(text, chatType, sender, key)
    elseif prefix == FLH_PREFIX then
        OnFlhMessage(text, chatType, sender, key)
    end
end

local function OnGroupLeft()
    wipe(guests)
    if swap and swap.phase == "joined" then
        FinishSwap("LayerSwap_StatusGroupGone", "warn")
    else
        ShowReady()
    end
end

-- ------------------------------------------------------------------ slash, minimap, lifecycle

local function OnSlash(args)
    local cmd, rest = (args or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd = cmd:lower()
    if cmd == "swap" or cmd == "wechseln" then
        LayerSwap:StartSwap()
    elseif cmd == "stop" or cmd == "cancel" then
        LayerSwap:CancelSwap()
    elseif cmd == "host" then
        LayerSwap:SetHosting(rest == "" and not LayerSwap.db.host or rest == "on" or rest == "an")
        ns:Print(L[LayerSwap.db.host and "LayerSwap_HostOn" or "LayerSwap_HostOff"])
    else
        LayerSwap:Toggle()
    end
end

local MINIMAP_BUTTON = {
    title = L["LayerSwap_Title"],
    lines = { L["LayerSwap_MinimapClick"] },
    onClick = function() LayerSwap:Toggle() end,
    setIcon = function(icon) icon:SetTexture(LayerSwap.ICON) end,
    iconBackground = true,
    getAngle = function() return LayerSwap.db.minimapAngle end,
    setAngle = function(angle) LayerSwap.db.minimapAngle = angle end,
}

function LayerSwap:UpdateMinimapButton()
    if ns.SetMinimapButtonShown then
        ns:SetMinimapButtonShown(MINIMAP_BUTTON, self.enabled and self.db.minimapButton and true or false)
    end
end

function LayerSwap:SetHosting(on)
    -- guests already in the group stay tracked, so the group is still left once they moved
    self.db.host = on and true or false
    resultAt = -math.huge
    ShowReady()
    if ns.RefreshOptions then
        ns:RefreshOptions()
    end
end

local guestTicker

function LayerSwap:OnEnable()
    for _, prefix in ipairs({ LS_PREFIX, FLH_PREFIX }) do
        if C_ChatInfo.RegisterAddonMessagePrefix then
            C_ChatInfo.RegisterAddonMessagePrefix(prefix)
        end
    end
    ns:RegisterEvent("CHAT_MSG_ADDON", self, OnAddonMessage)
    ns:RegisterEvent("PARTY_INVITE_REQUEST", self, OnInviteRequest)
    ns:RegisterEvent("GROUP_LEFT", self, OnGroupLeft)
    ns:RegisterEvent("GROUP_ROSTER_UPDATE", self, OnRosterUpdate)
    -- the game says when a party member's phase changes: react at once instead of at the next poll
    ns:RegisterEvent("UNIT_PHASE", self, function()
        if swap and swap.phase == "joined" then
            WatchMove(swap)
        end
    end)
    ns:RegisterSlashCommand("layer", OnSlash, "LayerSwap_SlashHelp")
    guestTicker = guestTicker or ns:NewTicker(2, function()
        if LayerSwap.enabled then
            ns:SafeCall(CheckGuests)
        end
    end)
    SetStatus(self.db.host and "LayerSwap_StatusHosting" or "LayerSwap_StatusIdle", self.db.host and "ok" or "idle")
    self:UpdateMinimapButton()
end

function LayerSwap:OnDisable()
    if guestTicker then
        guestTicker:Cancel()
        guestTicker = nil
    end
    if swap then
        FinishSwap("LayerSwap_StatusIdle")
    end
    wipe(guests)
    if self.HideWindow then
        self:HideWindow()
    end
    self:UpdateMinimapButton()
end

function LayerSwap:OnOptionChanged()
    resultAt = -math.huge
    ShowReady()
    self:UpdateMinimapButton()
end
