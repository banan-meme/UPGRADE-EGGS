--!strict
local config = require(game:GetService('ReplicatedStorage'):WaitForChild('Shared'):WaitForChild('IslandConfig'))
local farms = workspace:WaitForChild('Farms')
for index = 1, config.Capacity do
    local farm = farms:FindFirstChild(config.PlotPrefix .. index)
    assert(farm and farm:FindFirstChild('BuildArea'), `Missing farm {index}`)
    farm:SetAttribute('PlotIndex', index)
end
local spawnPoint = workspace:WaitForChild('SpawnArea'):WaitForChild(config.SpawnName)
assert(spawnPoint:IsA('SpawnLocation'), 'SpawnLocation required')
spawnPoint.Neutral = true
spawnPoint.Duration = 0

-- Personal farms: automatic owner assignment, owner-only zone prompts,
-- personal cannons and territory expansion. See FarmService.luau.
local FarmService = require(script.Parent:WaitForChild('Services'):WaitForChild('FarmService'))
FarmService.new(config):Init()
