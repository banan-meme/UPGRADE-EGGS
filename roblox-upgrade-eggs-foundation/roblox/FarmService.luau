--!strict
-- FarmService: orchestrates the eight personal farms.
--
-- Responsibilities:
--   * discover the farm models built by roblox/island.mjs and tag them with
--     PlotIndex/FarmIndex/OwnerUserId/OwnerName/State attributes;
--   * automatically assign a free farm on join and bind it to the player's
--     UserId (queueing FIFO when all eight farms are busy);
--   * release the farm on PlayerRemoving and hand it to the queue head;
--   * switch the player's RespawnLocation to the farm spawn;
--   * draw owner visuals (billboard sign, beacons, ground stripes);
--   * install owner-only zone prompts and route them to handlers;
--   * reset per-session farm progress so a new owner never inherits the
--     previous owner's expansion, shield, eggs or cannon cooldown.
--
-- Sub-services: FarmAllocator (pure logic), ProtectionService (ownership
-- checks), ExpansionService (territory tiers), CannonService (personal
-- cannons). Gameplay numbers live in IslandConfig.

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local FarmAllocator = require(script.Parent:WaitForChild('FarmAllocator'))
local ProtectionService = require(script.Parent:WaitForChild('ProtectionService'))
local ExpansionService = require(script.Parent:WaitForChild('ExpansionService'))
local CannonService = require(script.Parent:WaitForChild('CannonService'))

local ZONE_TITLES = {
    Animal = 'Животные',
    Egg = 'Яйца',
    Cannon = 'Пушка',
    Upgrade = 'Улучшение',
    Defense = 'Защита',
    Storage = 'Хранение',
}

local FarmService = {}
FarmService.__index = FarmService

local function collectByName(root, name)
    local result = {}
    for _, descendant in ipairs(root:GetDescendants()) do
        if descendant:IsA('BasePart') and descendant.Name == name then
            table.insert(result, descendant)
        end
    end
    table.sort(result, function(a, b)
        return a.Name < b.Name
    end)
    return result
end

local function collectByPrefix(root, prefix)
    local result = {}
    for _, descendant in ipairs(root:GetDescendants()) do
        if descendant:IsA('BasePart') and descendant.Name:sub(1, #prefix) == prefix then
            table.insert(result, descendant)
        end
    end
    table.sort(result, function(a, b)
        return a.Name < b.Name
    end)
    return result
end

local function textColorFor(color)
    local luminance = 0.299 * color.R + 0.587 * color.G + 0.114 * color.B
    if luminance > 0.72 then
        return Color3.fromRGB(30, 30, 40)
    end
    return Color3.fromRGB(255, 255, 255)
end

function FarmService.new(config)
    local self = setmetatable({}, FarmService)
    self.Config = config
    self.Allocator = FarmAllocator.new(config.Capacity)
    self.Runtimes = {} -- slot index -> runtime table
    self.PlayerRuntime = {} -- Player -> runtime table
    self.PlayerKey = {} -- Player -> allocator session key
    self.CharacterConnections = {} -- Player -> RBXScriptConnection

    self.Protection = ProtectionService.new(function(player, text, kind)
        self:_notify(player, text, kind)
    end)
    self.ExpansionService = ExpansionService.new(config, self.Protection, function(runtime)
        if runtime.OwnerPlayer ~= nil then
            self:_sendState(runtime.OwnerPlayer)
        end
    end)
    self.Cannon = CannonService.new(config, self.Protection)
    self.FarmUpdatedRemote = nil
    self.FarmToastRemote = nil
    self.ExpansionRemote = nil
    return self
end

function FarmService:_sessionKey(player)
    if player.UserId ~= 0 then
        return 'u' .. tostring(player.UserId)
    end
    -- Studio play-solo/fake clients can share UserId 0; names stay unique.
    return 'n:' .. player.Name .. ':' .. tostring(player.UserId)
end

function FarmService:_notify(player, text, kind)
    if self.FarmToastRemote ~= nil and player.Parent == Players then
        self.FarmToastRemote:FireClient(player, text, kind or 'info')
    end
end

function FarmService:_ensureRemotes()
    local remotes = ReplicatedStorage:FindFirstChild('Remotes')
    if remotes == nil then
        remotes = Instance.new('Folder')
        remotes.Name = 'Remotes'
        remotes.Parent = ReplicatedStorage
    end

    local function ensure(className, name)
        local existing = remotes:FindFirstChild(name)
        if existing ~= nil then
            return existing
        end
        local instance = Instance.new(className)
        instance.Name = name
        instance.Parent = remotes
        return instance
    end

    self.FarmUpdatedRemote = ensure('RemoteEvent', 'FarmUpdated')
    self.FarmToastRemote = ensure('RemoteEvent', 'FarmToast')
    self.ExpansionRemote = ensure('RemoteFunction', 'RequestExpansion')
    self.ExpansionRemote.OnServerInvoke = function(player)
        local runtime = self.PlayerRuntime[player]
        if runtime == nil then
            self:_notify(player, 'У вас сейчас нет личной фермы', 'error')
            return false, 'У вас сейчас нет личной фермы'
        end
        return self:_requestExpansion(player, runtime)
    end
end

function FarmService:_addBillboard(anchor, name, sizeOffset, maxDistance, text, background, textColor)
    local gui = Instance.new('BillboardGui')
    gui.Name = name
    gui.Size = UDim2.fromOffset(sizeOffset.X, sizeOffset.Y)
    gui.StudsOffset = Vector3.new(0, 3, 0)
    gui.MaxDistance = maxDistance
    gui.AlwaysOnTop = false
    gui.Adornee = anchor
    gui.Parent = anchor

    local label = Instance.new('TextLabel')
    label.Name = 'Text'
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundColor3 = background
    label.BackgroundTransparency = 0.2
    label.Text = text
    label.TextColor3 = textColor
    label.Font = Enum.Font.GothamBold
    label.TextScaled = true
    label.Parent = gui

    local corner = Instance.new('UICorner')
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = label

    return label
end

function FarmService:_discoverFarms()
    local farmsFolder = workspace:WaitForChild('Farms')

    for index = 1, self.Config.Capacity do
        local farmId = string.format('Farm%02d', index)
        local model = farmsFolder:WaitForChild(self.Config.PlotPrefix .. index)
        local buildArea = model:WaitForChild('BuildArea')
        local center = buildArea.Position

        local runtime = {
            Index = index,
            FarmId = farmId,
            Model = model,
            Center = center,
            Side = if center.X >= 0 then 1 else -1,
            FarmSpawn = model:FindFirstChild('FarmSpawn', true),
            Muzzle = model:FindFirstChild('MuzzleAnchor', true),
            OwnerSignAnchor = model:FindFirstChild('OwnerSignAnchor', true),
            State = 'Free',
            OwnerPlayer = nil,
            OwnerUserId = 0,
            OwnerName = '',
            ExpansionLevel = 0,
            EggsReady = self.Config.EggCount,
            AnimalsFed = 0,
            ShieldUp = false,
            Session = 0,
            LastFeedAt = nil,
            ZonePads = {},
            ZonePadList = {},
            ExpansionPads = {},
            ExpansionBarriers = {},
            StripeParts = collectByPrefix(model, 'OwnerStripe'),
            BeaconLights = collectByName(model, 'BeaconLight'),
            ShieldPanels = collectByPrefix(model, 'ShieldPanel'),
            NestEggs = collectByPrefix(model, 'NestEgg'),
            CannonModel = model:FindFirstChild('PersonalCannonZone', true),
            OwnerLabel = nil,
        }

        local zonesFolder = model:FindFirstChild('Zones', true)
        assert(zonesFolder ~= nil, 'Missing Zones folder on ' .. farmId)
        for _, zoneId in ipairs(self.Config.ZoneIds) do
            local zoneModelName = if zoneId == 'Cannon' then 'PersonalCannonZone' else zoneId .. 'Zone'
            local zoneModel = zonesFolder:FindFirstChild(zoneModelName, true)
            assert(zoneModel ~= nil, 'Missing ' .. zoneId .. 'Zone on ' .. farmId)
            local pad = zoneModel:FindFirstChild(zoneId .. 'Pad', true)
            assert(pad ~= nil, 'Missing ' .. zoneId .. 'Pad on ' .. farmId)
            pad:SetAttribute('FarmIndex', index)
            pad:SetAttribute('ZoneId', zoneId)
            pad:SetAttribute('OwnerUserId', 0)
            runtime.ZonePads[zoneId] = pad
            table.insert(runtime.ZonePadList, pad)
            self:_addBillboard(
                pad,
                zoneId .. 'Label',
                Vector2.new(150, 38),
                65,
                ZONE_TITLES[zoneId] or zoneId,
                Color3.fromRGB(35, 40, 35),
                Color3.fromRGB(255, 255, 255)
            )
        end

        for tier = 1, #self.Config.Expansion do
            local pad = model:FindFirstChild('ExpansionPad' .. tier, true)
            assert(pad ~= nil, 'Missing ExpansionPad' .. tier .. ' on ' .. farmId)
            pad:SetAttribute('FarmIndex', index)
            pad:SetAttribute('ExpansionTier', tier)
            runtime.ExpansionPads[tier] = pad
            runtime.ExpansionBarriers[tier] = collectByName(model, 'ExpansionBarrier' .. tier)
        end

        if runtime.OwnerSignAnchor ~= nil then
            local color = self.Config.FarmColors[index]
            runtime.OwnerLabel = self:_addBillboard(
                runtime.OwnerSignAnchor,
                'OwnerBillboard',
                Vector2.new(280, 68),
                140,
                '',
                Color3.fromRGB(60, 64, 70),
                Color3.fromRGB(255, 255, 255)
            )
            local stroke = Instance.new('UIStroke')
            stroke.Thickness = 3
            stroke.Color = color
            stroke.Parent = runtime.OwnerLabel
        end

        self:_installZonePrompts(runtime)
        self.Runtimes[index] = runtime
        self:_refreshFarm(runtime)
        self:_applyEggs(runtime)
        self:_applyShield(runtime)
        self.ExpansionService:ApplyVisual(runtime)
    end
end

function FarmService:_installZonePrompts(runtime)
    local promptSpecs = {
        {
            ZoneId = 'Animal',
            ObjectText = 'Животные',
            ActionText = 'Покормить',
            ActionName = 'FeedAnimals',
            Handler = function(player, farm)
                self:_feedAnimals(player, farm)
            end,
        },
        {
            ZoneId = 'Egg',
            ObjectText = 'Яйца',
            ActionText = 'Собрать яйца',
            ActionName = 'CollectEggs',
            Handler = function(player, farm)
                self:_collectEggs(player, farm)
            end,
        },
        {
            ZoneId = 'Cannon',
            ObjectText = 'Личная пушка',
            ActionText = 'Выстрел',
            ActionName = 'FireCannon',
            Handler = function(player, farm)
                self:_fireCannon(player, farm)
            end,
        },
        {
            ZoneId = 'Upgrade',
            ObjectText = 'Улучшение фермы',
            ActionText = 'Расширить территорию',
            ActionName = 'ExpandTerritory',
            Handler = function(player, farm)
                self:_requestExpansion(player, farm)
            end,
        },
        {
            ZoneId = 'Defense',
            ObjectText = 'Защита',
            ActionText = 'Щит вкл/выкл',
            ActionName = 'ToggleShield',
            Handler = function(player, farm)
                self:_toggleShield(player, farm)
            end,
        },
        {
            ZoneId = 'Storage',
            ObjectText = 'Хранение',
            ActionText = 'Открыть склад',
            ActionName = 'OpenStorage',
            Handler = function(player, farm)
                self:_openStorage(player, farm)
            end,
        },
    }

    for _, spec in ipairs(promptSpecs) do
        local parentPart = runtime.ZonePads[spec.ZoneId]
        if spec.ZoneId == 'Cannon' and runtime.CannonModel ~= nil then
            local cannonBase = runtime.CannonModel:FindFirstChild('CannonBase', true)
            if cannonBase ~= nil then
                parentPart = cannonBase
            end
        end
        local prompt = self.Protection:CreatePrompt(
            parentPart,
            spec.ObjectText .. ' · ферма №' .. runtime.Index,
            spec.ActionText,
            self.Config.PromptMaxDistance
        )
        self.Protection:GuardPrompt(prompt, runtime, spec.ZoneId, spec.ActionName, spec.Handler)
    end
end

function FarmService:_refreshFarm(runtime)
    local occupied = runtime.State == 'Occupied' and runtime.OwnerPlayer ~= nil
    local ownerUserId = if occupied then runtime.OwnerUserId else 0
    local model = runtime.Model

    model:SetAttribute('PlotIndex', runtime.Index)
    model:SetAttribute('FarmId', runtime.FarmId)
    model:SetAttribute('FarmIndex', runtime.Index)
    model:SetAttribute('OwnerUserId', ownerUserId)
    model:SetAttribute('OwnerName', if occupied then runtime.OwnerName else '')
    model:SetAttribute('State', runtime.State)
    model:SetAttribute('Occupied', occupied)

    for _, pad in ipairs(runtime.ZonePadList) do
        pad:SetAttribute('OwnerUserId', ownerUserId)
    end
    if runtime.CannonModel ~= nil then
        runtime.CannonModel:SetAttribute('OwnerUserId', ownerUserId)
        runtime.CannonModel:SetAttribute('FarmIndex', runtime.Index)
    end

    local color = self.Config.FarmColors[runtime.Index]
    for _, stripe in ipairs(runtime.StripeParts) do
        stripe.Color = color
        stripe.Material = if occupied then Enum.Material.Neon else Enum.Material.SmoothPlastic
    end
    for _, beacon in ipairs(runtime.BeaconLights) do
        beacon.Color = if occupied then color else Color3.fromRGB(150, 155, 160)
        beacon.Material = if occupied then Enum.Material.Neon else Enum.Material.SmoothPlastic
        beacon.Transparency = 0
    end

    if runtime.OwnerLabel ~= nil then
        if occupied then
            runtime.OwnerLabel.Text = string.format('Ферма №%d · %s', runtime.Index, runtime.OwnerName)
            runtime.OwnerLabel.BackgroundColor3 = color
            runtime.OwnerLabel.TextColor3 = textColorFor(color)
        else
            runtime.OwnerLabel.Text = string.format('Ферма №%d · свободна', runtime.Index)
            runtime.OwnerLabel.BackgroundColor3 = Color3.fromRGB(60, 64, 70)
            runtime.OwnerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end
end

function FarmService:_applyEggs(runtime)
    for position, egg in ipairs(runtime.NestEggs) do
        egg.Transparency = if position <= runtime.EggsReady then 0 else 1
        egg.CanCollide = position <= runtime.EggsReady
    end
end

function FarmService:_applyShield(runtime)
    for _, panel in ipairs(runtime.ShieldPanels) do
        panel.Transparency = if runtime.ShieldUp then 0.35 else 0.85
        panel.CanCollide = runtime.ShieldUp
    end
end

function FarmService:_teleportToFarm(player, runtime)
    local character = player.Character
    if character == nil or runtime.FarmSpawn == nil then
        return
    end
    local position = runtime.FarmSpawn.Position + Vector3.new(0, 3, 0)
    local lookAt = Vector3.new(runtime.Center.X, position.Y, runtime.Center.Z)
    character:PivotTo(CFrame.lookAt(position, lookAt))
end

function FarmService:_sendState(player)
    if self.FarmUpdatedRemote == nil then
        return
    end
    local runtime = self.PlayerRuntime[player]
    local payload
    if runtime ~= nil then
        local nextTier = ExpansionService.NextTier(self.Config, runtime.ExpansionLevel)
        payload = {
            FarmIndex = runtime.Index,
            FarmId = runtime.FarmId,
            FarmState = 'Occupied',
            FarmColor = self.Config.FarmColors[runtime.Index],
            ExpansionLevel = runtime.ExpansionLevel,
            NextExpansionCost = if nextTier ~= nil then nextTier.Cost else 0,
            Coins = player:GetAttribute('Coins') or 0,
            Eggs = player:GetAttribute('Eggs') or 0,
            EggsReady = runtime.EggsReady,
            ShieldUp = runtime.ShieldUp,
        }
    else
        payload = {
            FarmIndex = 0,
            FarmId = '',
            FarmState = 'Waiting',
            ExpansionLevel = 0,
            NextExpansionCost = 0,
            Coins = player:GetAttribute('Coins') or 0,
            Eggs = player:GetAttribute('Eggs') or 0,
            EggsReady = 0,
            ShieldUp = false,
        }
    end
    self.FarmUpdatedRemote:FireClient(player, payload)
end

function FarmService:_assignPlayer(player, slot)
    local runtime = self.Runtimes[slot]
    runtime.OwnerPlayer = player
    runtime.OwnerUserId = player.UserId
    runtime.OwnerName = player.DisplayName
    runtime.State = 'Occupied'
    runtime.Session += 1

    self.ExpansionService:Reset(runtime)
    runtime.EggsReady = self.Config.EggCount
    runtime.AnimalsFed = 0
    runtime.LastFeedAt = nil
    runtime.Model:SetAttribute('EggsReady', runtime.EggsReady)
    runtime.Model:SetAttribute('AnimalsFed', 0)
    self:_applyEggs(runtime)
    runtime.ShieldUp = false
    runtime.Model:SetAttribute('ShieldUp', false)
    self:_applyShield(runtime)
    self.Cannon:Reset(runtime)

    if player:GetAttribute('Coins') == nil then
        player:SetAttribute('Coins', self.Config.StartingCoins)
    end
    if player:GetAttribute('Eggs') == nil then
        player:SetAttribute('Eggs', 0)
    end

    self.PlayerRuntime[player] = runtime
    player:SetAttribute('FarmIndex', slot)
    player:SetAttribute('FarmId', runtime.FarmId)
    player:SetAttribute('FarmState', 'Occupied')

    if runtime.FarmSpawn ~= nil then
        player.RespawnLocation = runtime.FarmSpawn
    end

    self:_refreshFarm(runtime)
    self:_teleportToFarm(player, runtime)
    self:_sendState(player)
    self:_notify(
        player,
        string.format('Ваша ферма №%d. Чужие не смогут ей пользоваться.', slot),
        'ok'
    )
end

function FarmService:_releasePlayer(player)
    local key = self.PlayerKey[player]
    local runtime = self.PlayerRuntime[player]
    self.PlayerRuntime[player] = nil
    self.PlayerKey[player] = nil

    local connection = self.CharacterConnections[player]
    if connection ~= nil then
        connection:Disconnect()
        self.CharacterConnections[player] = nil
    end

    if runtime ~= nil then
        runtime.OwnerPlayer = nil
        runtime.OwnerUserId = 0
        runtime.OwnerName = ''
        runtime.State = 'Free'
        runtime.Session += 1
        self.ExpansionService:Reset(runtime)
        runtime.EggsReady = self.Config.EggCount
        runtime.Model:SetAttribute('EggsReady', runtime.EggsReady)
        self:_applyEggs(runtime)
        runtime.ShieldUp = false
        runtime.Model:SetAttribute('ShieldUp', false)
        self:_applyShield(runtime)
        self.Cannon:Reset(runtime)
        player.RespawnLocation = nil
        self:_refreshFarm(runtime)
    end

    if key == nil then
        return
    end

    local freedSlot, nextKey = self.Allocator:Release(key)
    while freedSlot ~= nil and nextKey ~= nil do
        local info = self.Allocator:GetInfo(nextKey)
        local nextPlayer = if info ~= nil then info.Token else nil
        if nextPlayer ~= nil and nextPlayer.Parent == Players then
            self:_assignPlayer(nextPlayer, freedSlot)
            break
        end
        freedSlot, nextKey = self.Allocator:Release(nextKey)
    end
end

function FarmService:OnPlayerAdded(player)
    if self.PlayerKey[player] ~= nil then
        return
    end
    local key = self:_sessionKey(player)
    self.PlayerKey[player] = key

    self.CharacterConnections[player] = player.CharacterAdded:Connect(function()
        task.defer(function()
            local runtime = self.PlayerRuntime[player]
            if runtime ~= nil then
                self:_teleportToFarm(player, runtime)
            end
        end)
    end)

    local slot, status = self.Allocator:Request(key, player.UserId, player.DisplayName, player)
    if status == 'Assigned' and slot ~= nil and slot > 0 then
        self:_assignPlayer(player, slot)
    else
        player:SetAttribute('FarmIndex', 0)
        player:SetAttribute('FarmId', '')
        player:SetAttribute('FarmState', 'Waiting')
        self:_sendState(player)
        self:_notify(player, 'Все фермы заняты. Вы в очереди за свободной фермой.', 'info')
    end
end

function FarmService:_feedAnimals(player, runtime)
    local now = os.clock()
    if runtime.LastFeedAt ~= nil and now - runtime.LastFeedAt < 0.8 then
        return
    end
    runtime.LastFeedAt = now
    runtime.AnimalsFed += 1
    runtime.Model:SetAttribute('AnimalsFed', runtime.AnimalsFed)
    self:_notify(player, 'Животные покормлены', 'ok')
end

function FarmService:_collectEggs(player, runtime)
    if runtime.EggsReady <= 0 then
        self:_notify(player, 'Яйца в гнёздах ещё не готовы', 'error')
        return
    end
    local collected = runtime.EggsReady
    runtime.EggsReady = 0
    runtime.Model:SetAttribute('EggsReady', 0)
    self:_applyEggs(runtime)
    player:SetAttribute('Eggs', (player:GetAttribute('Eggs') or 0) + collected)
    self:_notify(player, string.format('Собрано яиц: %d', collected), 'ok')
    self:_sendState(player)

    local session = runtime.Session
    task.delay(self.Config.EggRespawnSeconds, function()
        if runtime.Session ~= session or runtime.State ~= 'Occupied' then
            return
        end
        runtime.EggsReady = self.Config.EggCount
        runtime.Model:SetAttribute('EggsReady', runtime.EggsReady)
        self:_applyEggs(runtime)
        if runtime.OwnerPlayer ~= nil then
            self:_sendState(runtime.OwnerPlayer)
        end
    end)
end

function FarmService:_fireCannon(player, runtime)
    local ok, message = self.Cannon:TryFire(player, runtime)
    if not ok then
        self:_notify(player, message, 'error')
    end
end

function FarmService:_toggleShield(player, runtime)
    runtime.ShieldUp = not runtime.ShieldUp
    runtime.Model:SetAttribute('ShieldUp', runtime.ShieldUp)
    self:_applyShield(runtime)
    self:_notify(player, if runtime.ShieldUp then 'Защита фермы включена' else 'Защита фермы выключена', 'ok')
    self:_sendState(player)
end

function FarmService:_openStorage(player, runtime)
    self:_notify(
        player,
        string.format(
            'Склад фермы №%d: яиц в гнёздах %d, расширение — уровень %d, у вас %d монет',
            runtime.Index,
            runtime.EggsReady,
            runtime.ExpansionLevel,
            player:GetAttribute('Coins') or 0
        ),
        'info'
    )
    self:_sendState(player)
end

function FarmService:_requestExpansion(player, runtime)
    local ok, message = self.ExpansionService:TryExpand(player, runtime)
    self:_notify(player, message, if ok then 'ok' else 'error')
    if ok then
        self:_sendState(player)
    end
    return ok, message
end

function FarmService:IsOwner(player, slot)
    local runtime = self.Runtimes[slot]
    return runtime ~= nil and runtime.OwnerPlayer == player
end

function FarmService:GetRuntimeForPlayer(player)
    return self.PlayerRuntime[player]
end

function FarmService:Init()
    self:_ensureRemotes()
    self:_discoverFarms()

    Players.PlayerAdded:Connect(function(player)
        self:OnPlayerAdded(player)
    end)
    Players.PlayerRemoving:Connect(function(player)
        self:_releasePlayer(player)
    end)

    for _, player in ipairs(Players:GetPlayers()) do
        self:OnPlayerAdded(player)
    end

    print(string.format('[FarmService] Personal farms ready: %d farms', self.Config.Capacity))
end

return FarmService
