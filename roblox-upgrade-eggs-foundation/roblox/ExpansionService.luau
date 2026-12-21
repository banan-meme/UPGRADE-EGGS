--!strict
-- ExpansionService: territory growth for personal farms.
--
-- Farm-local coordinates used here and in FarmService:
--   * "outward" is positive away from the island road (sign flips per side);
--   * the core plot spans outward [-CoreInnerEdge, CoreOuterEdge] and
--     Z [-CoreHalfDepth, CoreHalfDepth] around the farm centre;
--   * each expansion tier extends only the outward edge by one annex strip
--     (OuterEdge 30 / 36 / 42), so annexes of neighbouring farms never meet.
--
-- Coins are the player attribute 'Coins' (see IslandConfig.StartingCoins).
-- Buying is sequential, owner-only and fully validated on the server.

local ExpansionService = {}
ExpansionService.__index = ExpansionService

function ExpansionService.new(config, protection, onChanged)
    local self = setmetatable({}, ExpansionService)
    self.Config = config
    self.Protection = protection
    self.OnChanged = onChanged
    return self
end

function ExpansionService.OuterEdgeForLevel(config, level)
    if level <= 0 then
        return config.CoreOuterEdge
    end
    local entry = config.Expansion[level]
    if entry ~= nil then
        return entry.OuterEdge
    end
    return config.Expansion[#config.Expansion].OuterEdge
end

function ExpansionService.NextTier(config, level)
    return config.Expansion[level + 1]
end

function ExpansionService:IsInsideTerritory(runtime, position)
    local outward = (position.X - runtime.Center.X) * runtime.Side
    local alongZ = position.Z - runtime.Center.Z
    return outward >= -self.Config.CoreInnerEdge
        and outward <= ExpansionService.OuterEdgeForLevel(self.Config, runtime.ExpansionLevel)
        and math.abs(alongZ) <= self.Config.CoreHalfDepth
end

--- Re-colour annex pads and open/close the matching barrier parts so the
--- physical scene always matches runtime.ExpansionLevel.
function ExpansionService:ApplyVisual(runtime)
    local level = runtime.ExpansionLevel
    for tier, pad in pairs(runtime.ExpansionPads) do
        if tier <= level then
            pad.Color = Color3.fromRGB(110, 220, 90)
            pad.Material = Enum.Material.Grass
        else
            pad.Color = Color3.fromRGB(168, 176, 122)
            pad.Material = Enum.Material.SmoothPlastic
        end
        pad:SetAttribute('ExpansionTier', tier)
        pad:SetAttribute('Unlocked', tier <= level)
    end
    for tier, barriers in pairs(runtime.ExpansionBarriers) do
        local unlocked = tier <= level
        for _, part in ipairs(barriers) do
            part.CanCollide = not unlocked
            part.Transparency = if unlocked then 1 else 0.15
        end
    end
end

function ExpansionService:Reset(runtime)
    runtime.ExpansionLevel = 0
    runtime.Model:SetAttribute('ExpansionLevel', 0)
    self:ApplyVisual(runtime)
end

--- Try to buy the next tier for the farm owner. Returns ok, message.
function ExpansionService:TryExpand(player, runtime)
    local allowed, reason = self.Protection:CanInteract(runtime, player)
    if not allowed then
        return false, reason
    end

    local nextTier = ExpansionService.NextTier(self.Config, runtime.ExpansionLevel)
    if nextTier == nil then
        return false, 'Территория уже максимального размера'
    end

    local coins = player:GetAttribute('Coins') or 0
    if coins < nextTier.Cost then
        return false, string.format(
            'Не хватает монет: нужно %d, у вас %d',
            nextTier.Cost,
            coins
        )
    end

    player:SetAttribute('Coins', coins - nextTier.Cost)
    runtime.ExpansionLevel += 1
    runtime.Model:SetAttribute('ExpansionLevel', runtime.ExpansionLevel)
    self:ApplyVisual(runtime)
    if self.OnChanged ~= nil then
        self.OnChanged(runtime)
    end
    return true, string.format(
        'Территория расширена до уровня %d',
        runtime.ExpansionLevel
    )
end

return ExpansionService
