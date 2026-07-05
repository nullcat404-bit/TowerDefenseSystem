--!strict
-- // Services
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Controller Definition
local HUDController = {
    Name = "HUDController",
    _cashLabel = nil :: TextLabel?,
    _healthLabel = nil :: TextLabel?,
    _waveLabel = nil :: TextLabel?,
    _waveBtn = nil :: TextButton?,
    _cash = 0,
    _health = 100,
    _wave = 0,
    _inWave = false,
}

-- // Internal Methods
function HUDController:_createMetricCard(parent: Instance, name: string, iconText: string, color: Color3, pos: UDim2): TextLabel
    local card = Instance.new("Frame")
    card.Name = name .. "Card"
    card.Size = UDim2.new(0, 180, 0, 42)
    card.Position = pos
    card.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
    card.Parent = parent

    Instance.new("UICorner", card).CornerRadius = UDim.new(0, 8)

    local stroke = Instance.new("UIStroke", card)
    stroke.Color = Color3.fromRGB(45, 55, 68)
    stroke.Thickness = 1.5

    local icon = Instance.new("TextLabel")
    icon.Size = UDim2.new(0, 40, 1, 0)
    icon.BackgroundTransparency = 1
    icon.Font = Enum.Font.GothamBold
    icon.TextSize = 18
    icon.TextColor3 = color
    icon.Text = iconText
    icon.Parent = card

    local valueLbl = Instance.new("TextLabel")
    valueLbl.Name = "Value"
    valueLbl.Size = UDim2.new(1, -48, 1, 0)
    valueLbl.Position = UDim2.new(0, 42, 0, 0)
    valueLbl.BackgroundTransparency = 1
    valueLbl.Font = Enum.Font.GothamBold
    valueLbl.TextSize = 18
    valueLbl.TextColor3 = Color3.fromRGB(245, 245, 245)
    valueLbl.TextXAlignment = Enum.TextXAlignment.Left
    valueLbl.Text = "0"
    valueLbl.Parent = card

    return valueLbl
end

function HUDController:_buildUI()
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local screen = Instance.new("ScreenGui")
    screen.Name = "HUDGui"
    screen.ResetOnSpawn = false
    screen.Parent = playerGui

    local topContainer = Instance.new("Frame")
    topContainer.Name = "TopContainer"
    topContainer.Size = UDim2.new(1, -40, 0, 60)
    topContainer.Position = UDim2.new(0, 20, 0, 15)
    topContainer.BackgroundTransparency = 1
    topContainer.Parent = screen

    self._cashLabel = self:_createMetricCard(topContainer, "Cash", "$", Color3.fromRGB(70, 220, 110), UDim2.new(0, 0, 0, 0))
    self._healthLabel = self:_createMetricCard(topContainer, "Health", "HP", Color3.fromRGB(235, 70, 70), UDim2.new(0, 192, 0, 0))
    self._waveLabel = self:_createMetricCard(topContainer, "Wave", "WV", Color3.fromRGB(80, 170, 255), UDim2.new(0, 384, 0, 0))

    local waveBtn = Instance.new("TextButton")
    waveBtn.Name = "WaveButton"
    waveBtn.Size = UDim2.new(0, 170, 0, 42)
    waveBtn.Position = UDim2.new(1, -170, 0, 0)
    waveBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 85)
    waveBtn.Font = Enum.Font.GothamBold
    waveBtn.TextSize = 15
    waveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    waveBtn.Text = "START WAVE"
    waveBtn.Parent = topContainer
    self._waveBtn = waveBtn

    Instance.new("UICorner", waveBtn).CornerRadius = UDim.new(0, 8)
    local btnStroke = Instance.new("UIStroke", waveBtn)
    btnStroke.Color = Color3.fromRGB(80, 220, 130)
    btnStroke.Thickness = 1.5

    waveBtn.MouseButton1Click:Connect(function()
        local WaveService = Knit.GetService("WaveService")
        WaveService:RequestStartWave()
    end)
end

function HUDController:_popAnimation(label: TextLabel?)
    if not label or not label.Parent then return end
    local card = label.Parent :: Frame
    local origSize = UDim2.new(0, 180, 0, 42)
    local popSize = UDim2.new(0, 188, 0, 46)

    TweenService:Create(card, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = popSize}):Play()
    task.delay(0.08, function()
        if card.Parent then
            TweenService:Create(card, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Size = origSize}):Play()
        end
    end)
end

function HUDController:_updateDisplay()
    if self._cashLabel then self._cashLabel.Text = string.format("%d", self._cash) end
    if self._healthLabel then self._healthLabel.Text = string.format("%d / 100", self._health) end
    if self._waveLabel then self._waveLabel.Text = string.format("%d", self._wave) end

    if self._waveBtn then
        if self._inWave then
            self._waveBtn.BackgroundColor3 = Color3.fromRGB(80, 85, 95)
            self._waveBtn.Text = "WAVE ACTIVE..."
            self._waveBtn.AutoButtonColor = false
        else
            self._waveBtn.BackgroundColor3 = Color3.fromRGB(40, 160, 85)
            self._waveBtn.Text = "START WAVE"
            self._waveBtn.AutoButtonColor = true
        end
    end
end

-- // Knit Lifecycle
function HUDController:KnitStart()
    self:_buildUI()

    local EconomyService = Knit.GetService("EconomyService")
    local WaveService = Knit.GetService("WaveService")

    EconomyService:GetStats():andThen(function(c, h)
        self._cash = c
        self._health = h
        self:_updateDisplay()
    end)

    WaveService:GetWaveState():andThen(function(w, iw)
        self._wave = w
        self._inWave = iw
        self:_updateDisplay()
    end)

    EconomyService.StatsUpdated:Connect(function(c, h)
        if c ~= self._cash then self:_popAnimation(self._cashLabel) end
        if h ~= self._health then self:_popAnimation(self._healthLabel) end
        self._cash = c
        self._health = h
        self:_updateDisplay()
    end)

    WaveService.WaveUpdated:Connect(function(w, iw)
        if w ~= self._wave then self:_popAnimation(self._waveLabel) end
        self._wave = w
        self._inWave = iw
        self:_updateDisplay()
    end)
end

Knit.CreateController(HUDController)
return HUDController