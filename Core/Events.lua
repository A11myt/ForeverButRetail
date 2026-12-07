local addonName, ns = ...

-- One frame for the whole suite; modules subscribe via ns:RegisterEvent.
local eventFrame = CreateFrame("Frame")
local handlersByEvent = {}
-- Unit events filtered by the client (RegisterUnitEvent), one frame per event, so e.g.
-- UNIT_SPELLCAST_SUCCEEDED of every nameplate never reaches Lua.
local unitFrames = {}

-- Reused snapshot buffers, one per nesting depth (an event handler may trigger another event).
local snapshots = {}
local depth = 0

local function Dispatch(handlers, event, ...)
    local owner, handler = next(handlers)
    if owner == nil then
        return
    end
    if next(handlers, owner) == nil then
        -- Common case: one subscriber, no allocation.
        ns:SafeCall(handler, owner, event, ...)
        return
    end
    -- Snapshot, so handlers may (un)register during dispatch.
    depth = depth + 1
    local snapshot = snapshots[depth] or {}
    snapshots[depth] = snapshot
    local count = 0
    for o, h in pairs(handlers) do
        snapshot[count + 1] = o
        snapshot[count + 2] = h
        count = count + 2
    end
    for i = 1, count, 2 do
        ns:SafeCall(snapshot[i + 1], snapshot[i], event, ...)
    end
    for i = 1, count do
        snapshot[i] = nil
    end
    depth = depth - 1
end

eventFrame:SetScript("OnEvent", function(_, event, ...)
    local handlers = handlersByEvent[event]
    if handlers then
        Dispatch(handlers, event, ...)
    end
end)

-- handler(owner, event, ...). One handler per owner and event.
function ns:RegisterEvent(event, owner, handler)
    assert(type(owner) == "table", "RegisterEvent: owner must be a table")
    assert(type(handler) == "function", "RegisterEvent: handler must be a function")
    local handlers = handlersByEvent[event]
    if not handlers then
        handlers = {}
        handlersByEvent[event] = handlers
        eventFrame:RegisterEvent(event)
    end
    handlers[owner] = handler
end

-- Like RegisterEvent, but the client only delivers the event for these units (e.g. "player").
-- All owners of one unit event share the unit filter of its first registration.
function ns:RegisterUnitEvent(event, unit, owner, handler)
    assert(type(owner) == "table", "RegisterUnitEvent: owner must be a table")
    assert(type(handler) == "function", "RegisterUnitEvent: handler must be a function")
    local entry = unitFrames[event]
    if not entry then
        entry = { frame = CreateFrame("Frame"), handlers = {} }
        entry.frame:SetScript("OnEvent", function(_, e, ...)
            Dispatch(entry.handlers, e, ...)
        end)
        unitFrames[event] = entry
    end
    if next(entry.handlers) == nil then
        entry.frame:RegisterUnitEvent(event, unit)
    end
    entry.handlers[owner] = handler
end

function ns:UnregisterEvent(event, owner)
    -- An event name is registered either as a filtered unit event or a normal event, never both, so once
    -- we find it among the unit frames there is no need to also scan handlersByEvent.
    local entry = unitFrames[event]
    if entry then
        if entry.handlers[owner] then
            entry.handlers[owner] = nil
            if next(entry.handlers) == nil then
                entry.frame:UnregisterEvent(event)
            end
        end
        return
    end
    local handlers = handlersByEvent[event]
    if not handlers then
        return
    end
    handlers[owner] = nil
    if next(handlers) == nil then
        handlersByEvent[event] = nil
        eventFrame:UnregisterEvent(event)
    end
end

function ns:UnregisterAllEvents(owner)
    for event in pairs(handlersByEvent) do
        self:UnregisterEvent(event, owner)
    end
    for event, entry in pairs(unitFrames) do
        if entry.handlers[owner] then
            self:UnregisterEvent(event, owner)
        end
    end
end
