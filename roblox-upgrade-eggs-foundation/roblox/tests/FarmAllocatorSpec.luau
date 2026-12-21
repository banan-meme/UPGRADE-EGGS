-- FarmAllocatorSpec: plain-Lua unit test for roblox/FarmAllocator.luau.
-- Run from the package root with any Lua 5.1+ interpreter, e.g.
--   lua roblox/tests/FarmAllocatorSpec.luau
-- or with Luau:  luau roblox/tests/FarmAllocatorSpec.luau
-- or via the optional Lupa runner:  python3 roblox/tests/run-allocator-spec.py
-- The same file must stay free of Roblox APIs and Luau-only syntax.

local scriptPath = ''
if arg ~= nil then
    scriptPath = arg[0] or ''
end
local allocatorPath = 'roblox/FarmAllocator.luau'
if scriptPath ~= '' then
    local prefix = scriptPath:match('^(.*)tests/FarmAllocatorSpec%.luau$')
    if prefix ~= nil then
        allocatorPath = prefix .. 'FarmAllocator.luau'
    end
end

local FarmAllocator
if dofile ~= nil then
    FarmAllocator = dofile(allocatorPath)
else
    -- Luau CLI has no dofile/loadfile; relative require resolves from this file.
    FarmAllocator = require('../FarmAllocator')
end

local function check(condition, message)
    if not condition then
        error(message, 2)
    end
end

local function eq(actual, expected, message)
    if actual ~= expected then
        error(string.format('%s (got %s, want %s)', message, tostring(actual), tostring(expected)), 2)
    end
end

-- Ten simultaneous joins against eight farms: 8 assigned, 2 queued FIFO.
local allocator = FarmAllocator.new(8)
for i = 1, 10 do
    local key = 'u' .. (1000 + i)
    local slot, status, position = allocator:Request(key, 1000 + i, 'Player' .. i, 'token' .. i)
    if i <= 8 then
        eq(status, 'Assigned', 'join ' .. i .. ' status')
        eq(slot, i, 'join ' .. i .. ' slot')
        eq(position, 0, 'join ' .. i .. ' queue position')
    else
        eq(status, 'Queued', 'join ' .. i .. ' status')
        eq(slot, 0, 'join ' .. i .. ' slot while waiting')
        eq(position, i - 8, 'join ' .. i .. ' queue position')
    end
end
eq(allocator:OccupiedCount(), 8, 'occupied count with full server')
eq(allocator:FreeCount(), 0, 'free count with full server')

-- Duplicate requests are idempotent for both owners and waiters.
local slot, status = allocator:Request('u1001', 1001, 'Player1', 'token1')
eq(slot, 1, 'duplicate owner request keeps farm')
eq(status, 'Assigned', 'duplicate owner request status')
eq(allocator:OccupiedCount(), 8, 'duplicate request must not take a second farm')
local queuedSlot, queuedStatus, queuedPosition = allocator:Request('u1009', 1009, 'Player9', 'token9')
eq(queuedSlot, 0, 'duplicate waiter slot')
eq(queuedStatus, 'Queued', 'duplicate waiter status')
eq(queuedPosition, 1, 'duplicate waiter keeps queue place')

-- Ownership primitive used by ProtectionService semantics.
check(allocator:IsOwner(1, 'u1001'), 'owner of farm 1')
check(not allocator:IsOwner(1, 'u1002'), 'stranger must not own farm 1')
check(not allocator:IsOwner(1, 'u1009'), 'queued player must not own farm 1 yet')
check(not allocator:IsOwner(3, 'u1001'), 'owner of farm 1 must not own farm 3')

-- Farm 3 owner leaves: the freed farm goes straight to the queue head.
local freedSlot, nextKey = allocator:Release('u1003')
eq(freedSlot, 3, 'released slot')
eq(nextKey, 'u1009', 'queue head receives freed farm')
check(allocator:IsOwner(3, 'u1009'), 'queue head now owns farm 3')
eq(allocator:GetSlotForKey('u1003'), nil, 'leaver no longer owns a farm')
eq(allocator:GetInfo('u1003'), nil, 'leaver info removed')
eq(allocator:OccupiedCount(), 8, 'server stays full after handover')

-- Releasing an unknown key is a harmless no-op.
local unknownFreed, unknownNext = allocator:Release('nobody')
eq(unknownFreed, nil, 'unknown release freed slot')
eq(unknownNext, nil, 'unknown release next key')

-- Releasing a queued key only removes it from the queue.
local _, _, secondPosition = allocator:Request('u1010', 1010, 'Player10', 'token10')
eq(secondPosition, 1, 'second waiter queue position after handover')
local queueFreed = allocator:Release('u1010')
eq(queueFreed, nil, 'queued release frees no farm')
eq(allocator:IsQueued('u1010'), false, 'queued leaver removed from queue')
eq(allocator:OccupiedCount(), 8, 'queued leaver does not change occupancy')

-- Releasing the handed-over farm with an empty queue leaves it free,
-- and the next joiner receives exactly that slot.
local freedAgain, nextAgain = allocator:Release('u1009')
eq(freedAgain, 3, 'second release slot')
eq(nextAgain, nil, 'no waiter left to promote')
eq(allocator:FreeCount(), 1, 'one free farm after release')
local newSlot, newStatus = allocator:Request('u2000', 2000, 'NewPlayer', 'tokenNew')
eq(newSlot, 3, 'new joiner receives the freed farm')
eq(newStatus, 'Assigned', 'new joiner status')
check(allocator:IsOwner(3, 'u2000'), 'new joiner owns farm 3')
eq(allocator:GetInfo('u2000').UserId, 2000, 'stored UserId')
eq(allocator:GetInfo('u2000').Token, 'tokenNew', 'stored opaque player token')

print('FarmAllocatorSpec: PASS')
