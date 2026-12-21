--!strict
-- FarmClient: HUD for the personal farm of the local player plus prompt
-- visibility sugar. Prompt hiding here is never the security boundary --
-- ProtectionService re-checks ownership on the server for every prompt.

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local player = Players.LocalPlayer
local playerGui = player:WaitForChild('PlayerGui')
local remotes = ReplicatedStorage:WaitForChild('Remotes')
local farmUpdated = remotes:WaitForChild('FarmUpdated')
local farmToast = remotes:WaitForChild('FarmToast')
local requestExpansion = remotes:WaitForChild('RequestExpansion')

local gui = Instance.new('ScreenGui')
gui.Name = 'FarmHUD'
gui.ResetOnSpawn = false
gui.Parent = playerGui

local frame = Instance.new('Frame')
frame.Name = 'Panel'
frame.AnchorPoint = Vector2.new(0.5, 0)
frame.Position = UDim2.new(0.5, 0, 0, 12)
frame.Size = UDim2.fromOffset(360, 92)
frame.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
frame.BackgroundTransparency = 0.18
frame.Parent = gui

local frameCorner = Instance.new('UICorner')
frameCorner.CornerRadius = UDim.new(0, 10)
frameCorner.Parent = frame

local frameStroke = Instance.new('UIStroke')
frameStroke.Thickness = 2
frameStroke.Color = Color3.fromRGB(255, 255, 255)
frameStroke.Parent = frame

local function makeLabel(name, yOffset, height, textSize)
    local label = Instance.new('TextLabel')
    label.Name = name
    label.Position = UDim2.new(0, 10, 0, yOffset)
    label.Size = UDim2.new(1, -20, 0, height)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBold
    label.TextSize = textSize
    label.TextXAlignment = Enum.TextXAlignment.Center
    label.Parent = frame
    return label
end

local titleLabel = makeLabel('Title', 6, 26, 20)
titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
titleLabel.Text = 'Подключение к ферме…'
local statusLabel = makeLabel('Status', 32, 22, 15)
statusLabel.TextColor3 = Color3.fromRGB(210, 220, 235)

local expandButton = Instance.new('TextButton')
expandButton.Name = 'ExpandButton'
expandButton.Position = UDim2.new(0.5, -110, 1, -32)
expandButton.Size = UDim2.fromOffset(220, 26)
expandButton.BackgroundColor3 = Color3.fromRGB(255, 174, 11)
expandButton.TextColor3 = Color3.fromRGB(40, 28, 0)
expandButton.Font = Enum.Font.GothamBold
expandButton.TextSize = 15
expandButton.Text = 'Расширить территорию'
expandButton.Parent = frame
local buttonCorner = Instance.new('UICorner')
buttonCorner.CornerRadius = UDim.new(0, 8)
buttonCorner.Parent = expandButton

local toast = Instance.new('TextLabel')
toast.Name = 'Toast'
toast.AnchorPoint = Vector2.new(0.5, 1)
toast.Position = UDim2.new(0.5, 0, 1, -18)
toast.Size = UDim2.fromOffset(480, 40)
toast.BackgroundColor3 = Color3.fromRGB(24, 28, 36)
toast.BackgroundTransparency = 0.15
toast.Font = Enum.Font.GothamBold
toast.TextSize = 17
toast.TextColor3 = Color3.fromRGB(255, 255, 255)
toast.Visible = false
toast.Parent = gui
local toastCorner = Instance.new('UICorner')
toastCorner.CornerRadius = UDim.new(0, 10)
toastCorner.Parent = toast

local toastToken = 0
local function showToast(text, kind)
    toastToken += 1
    local token = toastToken
    toast.Text = text
    if kind == 'error' then
        toast.TextColor3 = Color3.fromRGB(255, 110, 110)
    elseif kind == 'ok' then
        toast.TextColor3 = Color3.fromRGB(140, 255, 160)
    else
        toast.TextColor3 = Color3.fromRGB(255, 255, 255)
    end
    toast.Visible = true
    task.delay(3.5, function()
        if toastToken == token then
            toast.Visible = false
        end
    end)
end

local function refreshFromState(state)
    local farmIndex = state.FarmIndex or 0
    if state.FarmState == 'Occupied' and farmIndex > 0 then
        titleLabel.Text = 'Ваша ферма №' .. farmIndex
        statusLabel.Text = string.format(
            'Расширение: уровень %d · Яйца: %d · Монеты: %d',
            state.ExpansionLevel or 0,
            state.Eggs or 0,
            state.Coins or 0
        )
        if state.FarmColor ~= nil then
            frameStroke.Color = state.FarmColor
        end
        local cost = state.NextExpansionCost or 0
        if cost > 0 then
            expandButton.Text = 'Расширить территорию · ' .. cost .. ' монет'
            expandButton.Visible = true
        else
            expandButton.Text = 'Территория максимального размера'
            expandButton.Visible = false
        end
    elseif state.FarmState == 'Waiting' then
        titleLabel.Text = 'Нет свободной фермы'
        statusLabel.Text = 'Все фермы заняты — вы в очереди на ферму.'
        expandButton.Visible = false
    else
        titleLabel.Text = 'Подключение к ферме…'
        statusLabel.Text = ''
        expandButton.Visible = false
    end
end

local function refreshFromAttributes()
    refreshFromState({
        FarmIndex = player:GetAttribute('FarmIndex') or 0,
        FarmState = player:GetAttribute('FarmState') or '',
        ExpansionLevel = 0,
        NextExpansionCost = 0,
        Coins = player:GetAttribute('Coins') or 0,
        Eggs = player:GetAttribute('Eggs') or 0,
    })
end

farmUpdated.OnClientEvent:Connect(function(state)
    if type(state) == 'table' then
        refreshFromState(state)
    end
end)
farmToast.OnClientEvent:Connect(showToast)
player:GetAttributeChangedSignal('FarmState'):Connect(refreshFromAttributes)
player:GetAttributeChangedSignal('FarmIndex'):Connect(refreshFromAttributes)

expandButton.Activated:Connect(function()
    expandButton.Active = false
    local ok, _message = pcall(function()
        return requestExpansion:InvokeServer()
    end)
    if not ok then
        showToast('Сервер не ответил. Попробуйте ещё раз.', 'error')
    end
    expandButton.Active = true
end)

-- Hide prompts of farms that do not belong to the local player. The server
-- still validates ownership, so re-enabling a prompt client-side cannot be
-- used to interact with someone else's farm.
local promptRefreshQueued = false
local function refreshPrompts()
    promptRefreshQueued = false
    local farms = workspace:FindFirstChild('Farms')
    if farms == nil then
        return
    end
    for _, descendant in ipairs(farms:GetDescendants()) do
        if descendant:IsA('ProximityPrompt') then
            local ownerUserId = nil
            local ancestor: Instance? = descendant
            while ancestor ~= nil and ownerUserId == nil do
                ownerUserId = ancestor:GetAttribute('OwnerUserId')
                ancestor = ancestor.Parent
            end
            descendant.Enabled = ownerUserId ~= nil and ownerUserId == player.UserId
        end
    end
end

local function queuePromptRefresh()
    if promptRefreshQueued then
        return
    end
    promptRefreshQueued = true
    task.defer(refreshPrompts)
end

local farmsFolder = workspace:WaitForChild('Farms')
farmsFolder.DescendantAdded:Connect(function(descendant)
    if descendant:IsA('ProximityPrompt') then
        queuePromptRefresh()
    end
end)
for _, farm in ipairs(farmsFolder:GetChildren()) do
    farm:GetAttributeChangedSignal('OwnerUserId'):Connect(queuePromptRefresh)
end
farmsFolder.ChildAdded:Connect(function(farm)
    farm:GetAttributeChangedSignal('OwnerUserId'):Connect(queuePromptRefresh)
    queuePromptRefresh()
end)

refreshFromAttributes()
refreshPrompts()
