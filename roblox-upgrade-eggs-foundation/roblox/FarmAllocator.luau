--!strict
-- FarmAllocator: pure allocation logic for personal farms.
--
-- This module deliberately uses no Roblox APIs and only a small Lua subset,
-- so the exact same file can be unit-tested outside Roblox Studio
-- (see roblox/tests/FarmAllocatorSpec.luau). FarmService passes the Player
-- instance as the opaque `token`; tests pass a string instead.
--
-- Rules:
--   * a key (session identity derived from UserId) holds at most one farm;
--   * Request is idempotent: asking twice never takes a second farm;
--   * when every farm is taken, requesters wait in a FIFO queue;
--   * Release frees the slot and immediately offers it to the queue head;
--   * Release is idempotent and also works for queued keys.

local FarmAllocator = {}
FarmAllocator.__index = FarmAllocator

function FarmAllocator.new(capacity)
    local self = setmetatable({}, FarmAllocator)
    self.Capacity = capacity
    self.OccupantBySlot = {} -- slot index -> key
    self.SlotByKey = {} -- key -> slot index
    self.Queue = {} -- FIFO array of keys
    self.InQueue = {} -- key -> true
    self.InfoByKey = {} -- key -> { UserId = number, Name = string, Token = any }
    return self
end

function FarmAllocator:_firstFreeSlot()
    for slot = 1, self.Capacity do
        if self.OccupantBySlot[slot] == nil then
            return slot
        end
    end
    return nil
end

function FarmAllocator:_assign(key, slot)
    self.OccupantBySlot[slot] = key
    self.SlotByKey[key] = slot
end

function FarmAllocator:QueuePosition(key)
    for position, queuedKey in ipairs(self.Queue) do
        if queuedKey == key then
            return position
        end
    end
    return 0
end

function FarmAllocator:AssignNext()
    if #self.Queue == 0 then
        return nil, nil
    end
    local slot = self:_firstFreeSlot()
    if slot == nil then
        return nil, nil
    end
    local key = table.remove(self.Queue, 1)
    self.InQueue[key] = nil
    self:_assign(key, slot)
    return key, slot
end

--- Request a farm for `key`. Returns slotIndex (0 while waiting), status
--- ('Assigned' or 'Queued') and the 1-based queue position (0 when assigned).
function FarmAllocator:Request(key, userId, displayName, token)
    local existing = self.SlotByKey[key]
    if existing ~= nil then
        return existing, 'Assigned', 0
    end
    if self.InQueue[key] then
        return 0, 'Queued', self:QueuePosition(key)
    end

    self.InfoByKey[key] = { UserId = userId, Name = displayName, Token = token }

    -- Fairness: never jump ahead of a waiting queue.
    if #self.Queue == 0 and self:_firstFreeSlot() ~= nil then
        local slot = self:_firstFreeSlot()
        self:_assign(key, slot)
        return slot, 'Assigned', 0
    end

    table.insert(self.Queue, key)
    self.InQueue[key] = true
    local assignedKey, assignedSlot = self:AssignNext()
    if assignedKey == key then
        return assignedSlot, 'Assigned', 0
    end
    return 0, 'Queued', self:QueuePosition(key)
end

--- Release a key (assigned or queued). Returns the freed slot (or nil) and
--- the key that received the freed slot, if any.
function FarmAllocator:Release(key)
    if self.InQueue[key] then
        self.InQueue[key] = nil
        for position, queuedKey in ipairs(self.Queue) do
            if queuedKey == key then
                table.remove(self.Queue, position)
                break
            end
        end
    end
    self.InfoByKey[key] = nil

    local slot = self.SlotByKey[key]
    if slot == nil then
        return nil, nil
    end
    self.SlotByKey[key] = nil
    self.OccupantBySlot[slot] = nil

    local nextKey = self:AssignNext()
    return slot, nextKey
end

function FarmAllocator:GetSlotForKey(key)
    return self.SlotByKey[key]
end

function FarmAllocator:GetKeyForSlot(slot)
    return self.OccupantBySlot[slot]
end

function FarmAllocator:GetInfo(key)
    return self.InfoByKey[key]
end

function FarmAllocator:IsOwner(slot, key)
    return self.SlotByKey[key] == slot
end

function FarmAllocator:IsQueued(key)
    return self.InQueue[key] == true
end

function FarmAllocator:OccupiedCount()
    local count = 0
    for _slot, key in pairs(self.OccupantBySlot) do
        if key ~= nil then
            count = count + 1
        end
    end
    return count
end

function FarmAllocator:FreeCount()
    return self.Capacity - self:OccupiedCount()
end

return FarmAllocator
