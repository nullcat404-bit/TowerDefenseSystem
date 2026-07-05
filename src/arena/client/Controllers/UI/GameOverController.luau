--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)

local GameOverController = {
    Name = "GameOverController",
}

function GameOverController:_showModal(isVictory: boolean)
    local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
    local screen = Instance.new("ScreenGui")
    screen.Name = "GameOverGui"
    screen.ResetOnSpawn = false
    screen.Parent = playerGui

    local overlay = Instance.new("Frame")
    overlay.Size = UDim2.new(1, 0, 1, 0)
    overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    overlay.BackgroundTransparency = 0.4
    overlay.Parent = screen

    local modal = Instance.new("Frame")
    modal.Size = UDim2.new(0, 380, 0, 240)
    modal.Position = UDim2.new(0.5, -190, 0.5, -120)
    modal.BackgroundColor3 = Color3.fromRGB(18, 22, 28)
    modal.Parent = overlay
    Instance.new("UICorner", modal).CornerRadius = UDim.new(0, 14)

    local stroke = Instance.new("UIStroke", modal)
    stroke.Color = isVictory and Color3.fromRGB(70, 220, 110) or Color3.fromRGB(220, 60, 60)
    stroke.Thickness = 2.5

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 80)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 32
    title.TextColor3 = isVictory and Color3.fromRGB(80, 235, 120) or Color3.fromRGB(240, 80, 80)
    title.Text = isVictory and "¡VICTORIA!" or "DERROTA"
    title.Parent = modal

    local subTitle = Instance.new("TextLabel")
    subTitle.Size = UDim2.new(1, 0, 0, 40)
    subTitle.Position = UDim2.new(0, 0, 0.35, 0)
    subTitle.BackgroundTransparency = 1
    subTitle.Font = Enum.Font.GothamMedium
    subTitle.TextSize = 16
    subTitle.TextColor3 = Color3.fromRGB(200, 205, 215)
    subTitle.Text = isVictory and "Has defendido la base con éxito." or "Los enemigos destruyeron tu base."
    subTitle.Parent = modal

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.8, 0, 0, 50)
    btn.Position = UDim2.new(0.1, 0, 0.7, 0)
    btn.BackgroundColor3 = Color3.fromRGB(45, 55, 68)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 16
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.Text = "VOLVER AL LOBBY"
    btn.Parent = modal
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    btn.MouseButton1Click:Connect(function()
        -- Teleport back to lobby (o recargar en Studio)
        btn.Text = "REGRESANDO..."
    end)
end

function GameOverController:KnitStart()
    local EconomyService = Knit.GetService("EconomyService")
    EconomyService.GameOver:Connect(function(isVictory: boolean)
        self:_showModal(isVictory)
    end)
end

Knit.CreateController(GameOverController)
return GameOverController