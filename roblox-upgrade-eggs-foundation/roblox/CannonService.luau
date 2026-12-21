--!strict
-- CannonService: one personal cannon per farm.
--
-- The scene contains a separate Cannon model in every farm's CannonZone
-- (Workspace/Farms/Farm01...Farm08/Zones/PersonalCannonZone). There is no
-- server-wide cannon. Firing is validated here, on the server: the caller
-- must be the farm owner, and a per-farm cooldown applies regardless of any
-- client-issued RemoteEvent spam.

local CannonService = {}
CannonService.__index = CannonService

function CannonService.new(config, protection)
    local self = setmetatable({}, CannonService)
    self.Config = config
    self.Protection = protection
    self.LastFireBySlot = {} -- farm index -> os.clock() of last shot
    self.ProjectilesBySlot = {} -- farm index -> { Part }
    return self
end

function CannonService:_trackProjectile(index, projectile)
    local list = self.ProjectilesBySlot[index]
    if list == nil then
        list = {}
        self.ProjectilesBySlot[index] = list
    end
    table.insert(list, projectile)
end

--- Destroy live projectiles and clear the cooldown (called on release).
function CannonService:Reset(runtime)
    self.LastFireBySlot[runtime.Index] = nil
    local list = self.ProjectilesBySlot[runtime.Index]
    if list ~= nil then
        for _, projectile in ipairs(list) do
            if projectile.Parent ~= nil then
                projectile:Destroy()
            end
        end
        self.ProjectilesBySlot[runtime.Index] = nil
    end
end

--- Try to fire the personal cannon of `runtime` for `player`.
--- Returns ok, message. The aim point is the farm's MuzzleAnchor.
function CannonService:TryFire(player, runtime)
    local allowed, reason = self.Protection:CanInteract(runtime, player)
    if not allowed then
        return false, reason
    end

    local muzzle = runtime.Muzzle
    if muzzle == nil then
        return false, 'Пушка не найдена на этой ферме'
    end

    local now = os.clock()
    local last = self.LastFireBySlot[runtime.Index]
    if last ~= nil and now - last < self.Config.CannonCooldown then
        return false, 'Пушка перезаряжается'
    end
    self.LastFireBySlot[runtime.Index] = now

    local direction = muzzle.CFrame.LookVector + Vector3.new(0, 0.18, 0)
    if direction.Magnitude < 0.001 then
        direction = Vector3.new(-runtime.Side, 0.18, 0)
    end
    direction = direction.Unit

    local origin = muzzle.Position + direction * 2 + Vector3.new(0, 0.4, 0)
    local projectile = Instance.new('Part')
    projectile.Name = 'Cannonball'
    projectile.Shape = Enum.PartType.Ball
    projectile.Size = Vector3.new(1.2, 1.2, 1.2)
    projectile.Color = Color3.fromRGB(45, 45, 55)
    projectile.Material = Enum.Material.SmoothPlastic
    projectile.Anchored = false
    projectile.CanCollide = true
    projectile.CFrame = CFrame.lookAt(origin, origin + direction)
    projectile:SetAttribute('FarmIndex', runtime.Index)
    projectile:SetAttribute('OwnerUserId', runtime.OwnerUserId)
    projectile.Parent = workspace
    projectile.AssemblyLinearVelocity = direction * self.Config.CannonProjectileSpeed
    self:_trackProjectile(runtime.Index, projectile)

    local flash = Instance.new('Part')
    flash.Name = 'MuzzleFlash'
    flash.Shape = Enum.PartType.Ball
    flash.Size = Vector3.new(2.4, 2.4, 2.4)
    flash.Color = Color3.fromRGB(255, 180, 60)
    flash.Material = Enum.Material.Neon
    flash.Anchored = true
    flash.CanCollide = false
    flash.CanQuery = false
    flash.CanTouch = false
    flash.Transparency = 0.35
    flash.CFrame = CFrame.lookAt(origin, origin + direction)
    flash.Parent = workspace

    task.delay(0.12, function()
        if flash.Parent ~= nil then
            flash:Destroy()
        end
    end)
    task.delay(self.Config.CannonProjectileLife, function()
        if projectile.Parent ~= nil then
            projectile:Destroy()
        end
    end)

    return true, 'Выстрел произведён'
end

return CannonService
