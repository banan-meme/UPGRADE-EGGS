--!strict
-- Shared configuration for UPGRADE EGGS.
-- The first four entries (Capacity, PlotSize, PlotPrefix, SpawnName) are the
-- original island settings and are kept unchanged for backwards compatibility.
return table.freeze({
    Capacity = 8,
    PlotSize = Vector2.new(48, 40),
    PlotPrefix = 'Farm0',
    SpawnName = 'SpawnLocation',

    -- Personal farm session settings. Coins are a per-player attribute granted
    -- by the server when a farm is assigned; a future shop/economy service can
    -- replace this by calling FarmService grants instead of editing the pads.
    StartingCoins = 1000,
    EggCount = 3,
    EggRespawnSeconds = 20,
    CannonCooldown = 1.2,
    CannonProjectileSpeed = 70,
    CannonProjectileLife = 4,
    PromptMaxDistance = 12,

    -- ZoneId values match the model names built by roblox/island.mjs:
    -- Workspace/Farms/Farm01/Zones/AnimalZone/AnimalPad, and so on.
    ZoneIds = table.freeze({ 'Animal', 'Egg', 'Cannon', 'Upgrade', 'Defense', 'Storage' }),

    -- One identity colour per farm slot. The same list exists in island.mjs
    -- (FARM_COLORS) so the static scene and the runtime signs agree.
    FarmColors = table.freeze({
        Color3.fromRGB(255, 71, 87),
        Color3.fromRGB(255, 159, 67),
        Color3.fromRGB(251, 197, 49),
        Color3.fromRGB(46, 213, 115),
        Color3.fromRGB(30, 144, 255),
        Color3.fromRGB(125, 95, 255),
        Color3.fromRGB(255, 107, 157),
        Color3.fromRGB(0, 210, 211),
    }),

    -- Core territory in farm-local studs, measured from the plot centre:
    -- inner edge (towards the island road), outer edge (away from the road)
    -- and half depth along Z. Expansion tiers only grow the outer edge, so
    -- neighbouring farms (49 studs apart along Z) can never overlap.
    CoreInnerEdge = 24,
    CoreOuterEdge = 24,
    CoreHalfDepth = 20,
    Expansion = table.freeze({
        table.freeze({ Tier = 1, Cost = 100, OuterEdge = 30 }),
        table.freeze({ Tier = 2, Cost = 250, OuterEdge = 36 }),
        table.freeze({ Tier = 3, Cost = 600, OuterEdge = 42 }),
    }),
})
