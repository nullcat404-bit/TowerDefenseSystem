--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local ShopController = {
    Name = "ShopController",
    _cards = {} :: {[string]: {button: TextButton, priceLabel: TextLabel, stroke: UIStroke}},
    _currentCash = 0,
    _dock = nil :: Frame?,
}

function ShopController:_buildDock()
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local screen = Instance.new("ScreenGui")
    screen.Name = "ShopGui"
    screen.ResetOnSpawn = false
    screen.Parent = playerGui

    local dock = Instance.new("Frame")
    dock.Name = "ShopDock"
    dock.Size = UDim2.new(0, 360, 0, 90)
    dock.Position = UDim2.new(0.5, -180, 1, -105)
    dock.BackgroundColor3 = Color3.fromRGB(16, 20, 26)
    dock.Parent = screen

    Instance.new("UICorner", dock).CornerRadius = UDim.new(0, 14)
    local dockStroke = Instance.new("UIStroke", dock)
    dockStroke.Color = Color3.fromRGB(40, 50, 65)
    dockStroke.Thickness = 2

    local layout = Instance.new("UIListLayout", dock)
    layout.FillDirection = Enum.FillDirection.Horizontal
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    layout.VerticalAlignment = Enum.VerticalAlignment.Center
    layout.Padding = UDim.new(0, 16)
    self._dock = dock
end

function ShopController:_renderCards(equippedTowers: {string})
    if not self._dock then return end
    for typeKey, cfg in pairs(GameConfig.Towers) do
        if not table.find(equippedTowers, typeKey) then continue end

        local btn = Instance.new("TextButton")
        btn.Name = typeKey
        btn.Size = UDim2.new(0, 150, 0, 68)
        btn.BackgroundColor3 = Color3.fromRGB(28, 34, 44)
        btn.Text = ""
        btn.Parent = self._dock

        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 10)
        local btnStroke = Instance.new("UIStroke", btn)
        btnStroke.Color = Color3.fromRGB(60, 140, 220)
        btnStroke.Thickness = 1.5

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, 0, 0.5, 0)
        nameLbl.Position = UDim2.new(0, 0, 0.08, 0)
        nameLbl.BackgroundTransparency = 1
        nameLbl.Font = Enum.Font.GothamBold
        nameLbl.TextSize = 16
        nameLbl.TextColor3 = Color3.fromRGB(240, 240, 240)
        nameLbl.Text = string.upper(cfg.Name)
        nameLbl.Parent = btn

        local priceLbl = Instance.new("TextLabel")
        priceLbl.Size = UDim2.new(1, 0, 0.4, 0)
        priceLbl.Position = UDim2.new(0, 0, 0.52, 0)
        priceLbl.BackgroundTransparency = 1
        priceLbl.Font = Enum.Font.GothamBold
        priceLbl.TextSize = 15
        priceLbl.TextColor3 = Color3.fromRGB(70, 220, 110)
        priceLbl.Text = "$" .. tostring(cfg.Cost)
        priceLbl.Parent = btn

        self._cards[typeKey] = {button = btn, priceLabel = priceLbl, stroke = btnStroke}

        btn.MouseButton1Click:Connect(function()
            if self._currentCash < cfg.Cost then return end
            local placement = Knit.GetController("TowerPlacementController")
            placement:StartPlacement(typeKey)
        end)
    end
    self:_updateAffordability()
end

function ShopController:_updateAffordability()
    for typeKey, card in pairs(self._cards) do
        local cfg = GameConfig.Towers[typeKey]
        if not cfg then continue end

        if self._currentCash >= cfg.Cost then
            card.button.BackgroundColor3 = Color3.fromRGB(28, 34, 44)
            card.priceLabel.TextColor3 = Color3.fromRGB(70, 220, 110)
            card.stroke.Color = Color3.fromRGB(60, 140, 220)
        else
            card.button.BackgroundColor3 = Color3.fromRGB(18, 20, 24)
            card.priceLabel.TextColor3 = Color3.fromRGB(140, 60, 60)
            card.stroke.Color = Color3.fromRGB(45, 48, 55)
        end
    end
end

function ShopController:KnitStart()
    self:_buildDock()
    local ArenaDataService = Knit.GetService("ArenaDataService")
    local EconomyService = Knit.GetService("EconomyService")

    ArenaDataService:GetEquippedLoadout():andThen(function(equipped)
        self:_renderCards(equipped)
    end)

    EconomyService:GetStats():andThen(function(cash)
        self._currentCash = cash
        self:_updateAffordability()
    end)

    EconomyService.StatsUpdated:Connect(function(cash)
        self._currentCash = cash
        self:_updateAffordability()
    end)
end

Knit.CreateController(ShopController)
return ShopController