--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local PlayerDataTemplate = require(ReplicatedStorage.Config.PlayerDataTemplate)

type PlayerData = PlayerDataTemplate.PlayerData

local LobbyUIController = {
    Name = "LobbyUIController",
    _gui = nil :: ScreenGui?,
    _coinsLabel = nil :: TextLabel?,
    _contentContainer = nil :: Frame?,
    _currentTab = "Maps",
    _playerData = nil :: PlayerData?,
}

function LobbyUIController:_buildUI()
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local screen = Instance.new("ScreenGui")
    screen.Name = "LobbyMenuGui"
    screen.ResetOnSpawn = false
    screen.Parent = playerGui
    self._gui = screen

    -- Top Bar
    local topBar = Instance.new("Frame")
    topBar.Size = UDim2.new(1, 0, 0, 60)
    topBar.BackgroundColor3 = Color3.fromRGB(16, 20, 26)
    topBar.BorderSizePixel = 0
    topBar.Parent = screen

    local coinsLbl = Instance.new("TextLabel")
    coinsLbl.Size = UDim2.new(0, 280, 1, 0)
    coinsLbl.Position = UDim2.new(0.02, 0, 0, 0)
    coinsLbl.BackgroundTransparency = 1
    coinsLbl.Font = Enum.Font.GothamBold
    coinsLbl.TextSize = 22
    coinsLbl.TextColor3 = Color3.fromRGB(245, 205, 55)
    coinsLbl.TextXAlignment = Enum.TextXAlignment.Left
    coinsLbl.Text = "COINS: $..."
    coinsLbl.Parent = topBar
    self._coinsLabel = coinsLbl

    -- Navigation Tabs
    local tabs = {
        {Name = "Maps", Label = "MISIÓN (MAPAS)"},
        {Name = "Loadout", Label = "EQUIPO (LOADOUT)"},
        {Name = "Shop", Label = "DESBLOQUEOS"},
    }

    for i, tabInfo in ipairs(tabs) do
        local tabBtn = Instance.new("TextButton")
        tabBtn.Size = UDim2.new(0, 180, 0, 40)
        tabBtn.Position = UDim2.new(0.3, (i - 1) * 190, 0, 10)
        tabBtn.BackgroundColor3 = Color3.fromRGB(35, 42, 55)
        tabBtn.Font = Enum.Font.GothamBold
        tabBtn.TextSize = 14
        tabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        tabBtn.Text = tabInfo.Label
        tabBtn.Parent = topBar
        Instance.new("UICorner", tabBtn).CornerRadius = UDim.new(0, 8)

        tabBtn.MouseButton1Click:Connect(function()
            self._currentTab = tabInfo.Name
            self:_refreshTabContent()
        end)
    end

    -- Main Content Panel
    local panel = Instance.new("Frame")
    panel.Size = UDim2.new(0, 520, 0, 460)
    panel.Position = UDim2.new(0.5, -260, 0.5, -190)
    panel.BackgroundColor3 = Color3.fromRGB(20, 24, 32)
    panel.Parent = screen
    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)
    
    local stroke = Instance.new("UIStroke", panel)
    stroke.Color = Color3.fromRGB(50, 65, 85)
    stroke.Thickness = 2
    self._contentContainer = panel
end

function LobbyUIController:_refreshTabContent()
    if not self._contentContainer then return end
    for _, child in ipairs(self._contentContainer:GetChildren()) do
        if not child:IsA("UICorner") and not child:IsA("UIStroke") then
            child:Destroy()
        end
    end

    if self._currentTab == "Maps" then
        self:_renderMapsTab()
    elseif self._currentTab == "Loadout" then
        self:_renderLoadoutTab()
    elseif self._currentTab == "Shop" then
        self:_renderShopTab()
    end
end

function LobbyUIController:_renderMapsTab()
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 60)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 22
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "SELECCIONA EL ESCENARIO DE COMBATE"
    title.Parent = self._contentContainer

    local maps = {
        {Name = "Map1", Label = "PRADERA ESTÁNDAR (10 Nodos)", Color = Color3.fromRGB(45, 140, 85)},
        {Name = "Map2", Label = "SERPENTINA AVANZADA (14 Nodos)", Color = Color3.fromRGB(190, 70, 50)},
    }

    for i, mapData in ipairs(maps) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.88, 0, 0, 75)
        btn.Position = UDim2.new(0.06, 0, 0, 60 + (i - 1) * 95)
        btn.BackgroundColor3 = mapData.Color
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 17
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = mapData.Label
        btn.Parent = self._contentContainer
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)

        btn.MouseButton1Click:Connect(function()
            btn.Text = "INICIANDO TELETRANSPORTE A LA ARENA..."
            local MatchmakingService = Knit.GetService("MatchmakingService")
            MatchmakingService:RequestTeleportToArena(mapData.Name)
        end)
    end
end

function LobbyUIController:_renderLoadoutTab()
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 60)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "TU EQUIPO ACTIVO (CLIC PARA EQUIPAR / DESEQUIPAR)"
    title.Parent = self._contentContainer

    if not self._playerData then return end

    local layout = Instance.new("UIGridLayout", self._contentContainer)
    layout.CellSize = UDim2.new(0, 210, 0, 80)
    layout.CellPadding = UDim2.new(0, 20, 0, 20)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local pad = Instance.new("UIPadding", self._contentContainer)
    pad.PaddingTop = UDim.new(0, 70)
    pad.PaddingLeft = UDim.new(0, 30)

    for _, typeKey in ipairs(self._playerData.UnlockedTowers) do
        local isEquipped = table.find(self._playerData.EquippedTowers, typeKey) ~= nil
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = isEquipped and Color3.fromRGB(50, 160, 90) or Color3.fromRGB(45, 50, 60)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 16
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = string.upper(typeKey) .. (isEquipped and "\n[EQUIPADO]" or "\n[DISPONIBLE]")
        btn.Parent = self._contentContainer
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

        btn.MouseButton1Click:Connect(function()
            local DataService = Knit.GetService("DataService")
            DataService:RequestEquipTower(typeKey)
        end)
    end
end

function LobbyUIController:_renderShopTab()
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 60)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 20
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Text = "DESBLOQUEA NUEVAS TORRES PERMANENTES"
    title.Parent = self._contentContainer

    if not self._playerData then return end

    local layout = Instance.new("UIGridLayout", self._contentContainer)
    layout.CellSize = UDim2.new(0, 210, 0, 85)
    layout.CellPadding = UDim2.new(0, 20, 0, 20)
    layout.SortOrder = Enum.SortOrder.LayoutOrder

    local pad = Instance.new("UIPadding", self._contentContainer)
    pad.PaddingTop = UDim.new(0, 70)
    pad.PaddingLeft = UDim.new(0, 30)

    for typeKey, cfg in pairs(GameConfig.Towers) do
        local isUnlocked = table.find(self._playerData.UnlockedTowers, typeKey) ~= nil
        local cost = cfg.Cost * 2
        local btn = Instance.new("TextButton")
        btn.BackgroundColor3 = isUnlocked and Color3.fromRGB(60, 65, 75) or Color3.fromRGB(180, 110, 30)
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 15
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = string.upper(cfg.Name) .. (isUnlocked and "\n[DESBLOQUEADO]" or string.format("\n$%d COINS", cost))
        btn.AutoButtonColor = not isUnlocked
        btn.Parent = self._contentContainer
        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

        if not isUnlocked then
            btn.MouseButton1Click:Connect(function()
                local DataService = Knit.GetService("DataService")
                DataService:RequestUnlockTower(typeKey)
            end)
        end
    end
end

function LobbyUIController:KnitStart()
    self:_buildUI()
    local DataService = Knit.GetService("DataService")
    
    DataService:GetPlayerData():andThen(function(data)
        if data then
            self._playerData = data
            if self._coinsLabel then self._coinsLabel.Text = "COINS: $" .. tostring(data.Coins) end
            self:_refreshTabContent()
        end
    end)

    DataService.DataUpdated:Connect(function(data)
        self._playerData = data
        if self._coinsLabel then self._coinsLabel.Text = "COINS: $" .. tostring(data.Coins) end
        self:_refreshTabContent()
    end)
end

Knit.CreateController(LobbyUIController)
return LobbyUIController