local addonName, ns = ...

local queue = {}
local queuedKeys = {}
local combatOwner = {}

local function FlushQueue()
    ns:UnregisterEvent("PLAYER_REGEN_ENABLED", combatOwner)
    local pending = queue
    queue = {}
    queuedKeys = {}
    for _, func in ipairs(pending) do
        ns:SafeCall(func)
    end
end

-- Runs func now, or after combat if protected frames are locked.
-- key (optional) deduplicates: the same key queued twice runs once.
function ns:RunOutOfCombat(func, key)
    if not InCombatLockdown() then
        func()
        return true
    end
    if key then
        if queuedKeys[key] then
            return false
        end
        queuedKeys[key] = true
    end
    queue[#queue + 1] = func
    self:RegisterEvent("PLAYER_REGEN_ENABLED", combatOwner, FlushQueue)
    return false
end
