--!strict
-- ProtectionService: the single server-side ownership check for every farm
-- interaction (zone prompts, cannon fire and expansion purchases).
--
-- A ProximityPrompt is visible to everyone, so hiding prompts on the client
-- is only a convenience. The authoritative check always runs here, on the
-- server, against the exact Player instance that owns the farm and its
-- UserId. Strangers may walk around and watch a farm, but every handler
-- below rejects them before touching any farm state.

local ProtectionService = {}
ProtectionService.__index = ProtectionService

function ProtectionService.new(notify)
    local self = setmetatable({}, ProtectionService)
    -- notify(player, text, kind) is injected by FarmService (RemoteEvent).
    self.Notify = notify
    return self
end

function ProtectionService:CanInteract(runtime, player)
    if runtime == nil or runtime.OwnerPlayer == nil then
        return false, 'У этой фермы сейчас нет владельца'
    end
    if runtime.OwnerPlayer ~= player then
        return false, 'Это чужая ферма'
    end
    if player.UserId ~= runtime.OwnerUserId then
        return false, 'Это чужая ферма'
    end
    return true, ''
end

function ProtectionService:CreatePrompt(parent, objectText, actionText, maxDistance)
    local prompt = Instance.new('ProximityPrompt')
    prompt.Name = 'FarmPrompt'
    prompt.ObjectText = objectText
    prompt.ActionText = actionText
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = maxDistance or 12
    prompt.RequiresLineOfSight = false
    prompt.Parent = parent
    return prompt
end

--- Attach a prompt to a zone part and guard its handler with CanInteract.
--- handler(player, runtime) only ever runs for the farm owner.
function ProtectionService:GuardPrompt(prompt, runtime, zoneId, actionName, handler)
    prompt:SetAttribute('FarmIndex', runtime.Index)
    prompt:SetAttribute('ZoneId', zoneId)
    prompt:SetAttribute('Action', actionName)
    prompt.Triggered:Connect(function(player)
        local allowed, reason = self:CanInteract(runtime, player)
        if not allowed then
            if self.Notify ~= nil then
                self.Notify(player, reason .. ': взаимодействие недоступно', 'error')
            end
            return
        end
        handler(player, runtime)
    end)
    return prompt
end

return ProtectionService
