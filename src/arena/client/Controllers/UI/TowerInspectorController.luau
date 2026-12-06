--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local TowerInspectorController = {
    Name = "TowerInspectorController",
    _selectedTowerId = nil :: string?,
    _panel = nil :: Frame?,
    _titleLabel = nil :: TextLabel?,
    _statsLabel = nil :: TextLabel?,
    _priorityBtn = nil :: TextButton?,
    _upgradeBtn = nil :: TextButton?,
    _sellBtn = nil :: TextButton?,
}

function TowerInspectorController:_buildUI()
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local screen = Instance.new("ScreenGui")
    screen.Name = "InspectorGui"
    screen.ResetOnSpawn = false
    screen.Parent = playerGui

    local panel = Instance.new("Frame")
    panel.Name = "TacticalPanel"
    panel.Size = UDim2.new(0, 260, 0, 265)
    panel.Position = UDim2.new(0, 20, 1, -285)
    panel.BackgroundColor3 = Color3.fromRGB(16, 20, 26)
    panel.Visible = false
    panel.Parent = screen
    self._panel = panel

    Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 12)
    local stroke = Instance.new("UIStroke", panel)
    stroke.Color = Color3.fromRGB(50, 65, 85)
    stroke.Thickness = 1.5

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 32)
    title.Position = UDim2.new(0, 15, 0, 10)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 17
    title.TextColor3 = Color3.fromRGB(80, 180, 255)
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = panel
    self._titleLabel = title

    local stats = Instance.new("TextLabel")
    stats.Size = UDim2.new(1, -30, 0, 85)
    stats.Position = UDim2.new(0, 15, 0, 44)
    stats.BackgroundTransparency = 1
    stats.Font = Enum.Font.GothamMedium
    stats.TextSize = 14
    stats.TextColor3 = Color3.fromRGB(210, 215, 225)
    stats.TextXAlignment = Enum.TextXAlignment.Left
    stats.TextYAlignment = Enum.TextYAlignment.Top
    stats.Parent = panel
    self._statsLabel = stats

    -- Botón de Cambio de Prioridad
    local prioBtn = Instance.new("TextButton")
    prioBtn.Size = UDim2.new(1, -28, 0, 36)
    prioBtn.Position = UDim2.new(0, 14, 0, 126)
    prioBtn.BackgroundColor3 = Color3.fromRGB(55, 65, 80)
    prioBtn.Font = Enum.Font.GothamBold
    prioBtn.TextSize = 13
    prioBtn.TextColor3 = Color3.fromRGB(255, 220, 80)
    prioBtn.Text = "TARGET: FIRST"
    prioBtn.Parent = panel
    self._priorityBtn = prioBtn
    Instance.new("UICorner", prioBtn).CornerRadius = UDim.new(0, 6)

    local upgBtn = Instance.new("TextButton")
    upgBtn.Size = UDim2.new(0.5, -20, 0, 42)
    upgBtn.Position = UDim2.new(0, 14, 1, -54)
    upgBtn.BackgroundColor3 = Color3.fromRGB(40, 110, 200)
    upgBtn.Font = Enum.Font.GothamBold
    upgBtn.TextSize = 13
    upgBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    upgBtn.Parent = panel
    self._upgradeBtn = upgBtn
    Instance.new("UICorner", upgBtn).CornerRadius = UDim.new(0, 8)

    local sellBtn = Instance.new("TextButton")
    sellBtn.Size = UDim2.new(0.5, -20, 0, 42)
    sellBtn.Position = UDim2.new(0.5, 6, 1, -54)
    sellBtn.BackgroundColor3 = Color3.fromRGB(190, 55, 55)
    sellBtn.Font = Enum.Font.GothamBold
    sellBtn.TextSize = 13
    sellBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    sellBtn.Parent = panel
    self._sellBtn = sellBtn
    Instance.new("UICorner", sellBtn).CornerRadius = UDim.new(0, 8)

    -- Conexiones de Botones
    local priorities = {"First", "Last", "Strongest", "Weakest"}
    prioBtn.MouseButton1Click:Connect(function()
        if not self._selectedTowerId then return end
        local model = workspace:FindFirstChild(self._selectedTowerId, true) :: Model?
        if not model then return end

        local currentPrio = model:GetAttribute("Priority") or "First"
        local nextIdx = 1
        for i, p in ipairs(priorities) do
            if p == currentPrio then nextIdx = (i % #priorities) + 1 break end
        end
        local nextPrio = priorities[nextIdx]

        local TowerService = Knit.GetService("TowerService")
        TowerService:RequestChangePriority(self._selectedTowerId, nextPrio)
    end)

    upgBtn.MouseButton1Click:Connect(function()
        if not self._selectedTowerId then return end
        local TowerService = Knit.GetService("TowerService")
        TowerService:RequestUpgradeTower(self._selectedTowerId)
    end)

    sellBtn.MouseButton1Click:Connect(function()
        if not self._selectedTowerId then return end
        local TowerService = Knit.GetService("TowerService")
        TowerService:RequestSellTower(self._selectedTowerId):andThen(function(success)
            if success then self:Deselect() end
        end)
    end)
end

function TowerInspectorController:SelectTower(model: Model)
    self._selectedTowerId = model.Name
    if not self._panel or not self._titleLabel or not self._statsLabel then return end

    local towerTypeAttribute = model:GetAttribute("TowerType")
    local levelAttribute = model:GetAttribute("Level")
    local priorityAttribute = model:GetAttribute("Priority")
    local typeKey = if type(towerTypeAttribute) == "string" then towerTypeAttribute else "Archer"
    local level = if type(levelAttribute) == "number" then levelAttribute else 1
    local priority = if type(priorityAttribute) == "string" then priorityAttribute else "First"
    local cfg = GameConfig.Towers[typeKey]
    if not cfg then return end

    local currentDmg = math.floor(cfg.Damage * (cfg.DamageMultiplier ^ (level - 1)))
    local currentRange = math.floor(cfg.Range * (cfg.RangeMultiplier ^ (level - 1)) * 10) / 10
    local nextCost = math.floor(cfg.UpgradeCost * (1.4 ^ (level - 1)))
    local sellVal = math.floor((cfg.Cost + (level > 1 and nextCost * 0.7 or 0)) * 0.7)

    self._titleLabel.Text = string.format("%s (LVL %d)", string.upper(cfg.Name), level)
    self._statsLabel.Text = string.format("Damage: %d\nRange: %.1f\nFire Rate: %.1f/s", currentDmg, currentRange, cfg.FireRate)
    
    if self._priorityBtn then
        if cfg.Income and cfg.Income > 0 then
            self._priorityBtn.Visible = false
        else
            self._priorityBtn.Visible = true
            self._priorityBtn.Text = "TARGET: " .. string.upper(priority)
        end
    end

    if self._upgradeBtn then self._upgradeBtn.Text = string.format("UPGRADE ($%d)", nextCost) end
    if self._sellBtn then self._sellBtn.Text = string.format("SELL ($%d)", sellVal) end

    self._panel.Visible = true
end

function TowerInspectorController:Deselect()
    self._selectedTowerId = nil
    if self._panel then self._panel.Visible = false end
end

function TowerInspectorController:KnitStart()
    self:_buildUI()

    local TowerService = Knit.GetService("TowerService")
    TowerService.TowerUpdated:Connect(function(id: string, lvl: number, dmg: number, range: number)
        if self._selectedTowerId == id then
            local model = workspace:FindFirstChild(id, true) :: Model?
            if model then
                model:SetAttribute("Level", lvl)
                self:SelectTower(model)
            end
        end
    end)

    TowerService.PriorityChanged:Connect(function(id: string, newPrio: string)
        local model = workspace:FindFirstChild(id, true) :: Model?
        if model then
            model:SetAttribute("Priority", newPrio)
            if self._selectedTowerId == id and self._priorityBtn then
                self._priorityBtn.Text = "TARGET: " .. string.upper(newPrio)
            end
        end
    end)

    local camera = workspace.CurrentCamera
    UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            local mouseLoc = UserInputService:GetMouseLocation()
            local ray = camera:ViewportPointToRay(mouseLoc.X, mouseLoc.Y)
            local res = workspace:Raycast(ray.Origin, ray.Direction * 300)
            
            if res and res.Instance then
                local model = res.Instance:FindFirstAncestorOfClass("Model")
                if model and model.Parent and model.Parent.Name == "Towers" then
                    self:SelectTower(model)
                    return
                end
            end
            self:Deselect()
        end
    end)
end

Knit.CreateController(TowerInspectorController)
return TowerInspectorController