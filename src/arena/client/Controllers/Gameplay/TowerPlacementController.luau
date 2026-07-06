--!strict
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Knit = require(ReplicatedStorage.Packages.Knit)
local Trove = require(ReplicatedStorage.Packages.Trove)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local TowerPlacementController = {
    Name = "TowerPlacementController",
    _placingTowerType = nil :: string?,
    _placingModel = nil :: Model?,
    _rangeIndicator = nil :: Part?,
    _rotation = 0,
    _heightOffset = 1.5,
    _trove = nil :: typeof(Trove.new())?,
}

function TowerPlacementController:_getMouseHit(camera: Camera): Vector3?
    local mouseLocation = UserInputService:GetMouseLocation()
    local unitRay = camera:ViewportPointToRay(mouseLocation.X, mouseLocation.Y)
    
    local rayParams = RaycastParams.new()
    rayParams.FilterType = Enum.RaycastFilterType.Exclude
    
    local ignoreList: {Instance} = {Players.LocalPlayer.Character or Instance.new("Model")}
    if self._placingModel then table.insert(ignoreList, self._placingModel) end
    if self._rangeIndicator then table.insert(ignoreList, self._rangeIndicator) end
    rayParams.FilterDescendantsInstances = ignoreList

    local result = workspace:Raycast(unitRay.Origin, unitRay.Direction * 500, rayParams)
    return result and result.Position or nil
end

function TowerPlacementController:StartPlacement(towerType: string)
    self:CancelPlacement()
    self._trove = Trove.new()
    self._placingTowerType = towerType
    self._rotation = 0

    local cfg = GameConfig.Towers[towerType]
    if not cfg then return end

    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local towersFolder = assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild("Towers")
    local template = towersFolder and towersFolder:FindFirstChild(towerType) :: Model?
    if not template then return end

    local camera = workspace.CurrentCamera
    self._placingModel = template:Clone()
    if self._placingModel then
        for _, desc in ipairs(self._placingModel:GetDescendants()) do
            if desc:IsA("BasePart") then
                desc.CanCollide = false
                desc.Transparency = 0.4
            end
        end
        self._placingModel.Parent = workspace
        self._trove:Add(self._placingModel)

        -- Cálculo infalible para que la planta de la torre descanse exactamente sobre el suelo
        local bbCFrame, bbSize = self._placingModel:GetBoundingBox()
        local pivotY = self._placingModel:GetPivot().Position.Y
        local bottomY = bbCFrame.Position.Y - (bbSize.Y / 2)
        self._heightOffset = (pivotY - bottomY)
    end

    local rangePart = Instance.new("Part")
    rangePart.Name = "RangeIndicator"
    rangePart.Shape = Enum.PartType.Cylinder
    rangePart.Size = Vector3.new(0.2, cfg.Range * 2, cfg.Range * 2)
    rangePart.Color = Color3.fromRGB(0, 200, 255)
    rangePart.Transparency = 0.8
    rangePart.Anchored = true
    rangePart.CanCollide = false
    rangePart.Parent = workspace
    self._rangeIndicator = rangePart
    self._trove:Add(rangePart)

    local renderConnection = RunService.RenderStepped:Connect(function()
        if not (self._placingModel and self._rangeIndicator and camera) then return end
        local hitPos = self:_getMouseHit(camera)
        if hitPos then
            local snappedX = math.floor(hitPos.X / 2 + 0.5) * 2
            local snappedZ = math.floor(hitPos.Z / 2 + 0.5) * 2
            
            local targetCFrame = CFrame.new(snappedX, hitPos.Y + self._heightOffset, snappedZ) * CFrame.Angles(0, self._rotation, 0)
            self._placingModel:PivotTo(targetCFrame)
            self._rangeIndicator.CFrame = CFrame.new(snappedX, hitPos.Y, snappedZ) * CFrame.Angles(0, 0, math.pi / 2)
        end
    end)
    self._trove:Add(renderConnection)

    local inputConnection = UserInputService.InputBegan:Connect(function(input, processed)
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            if self._placingModel and self._placingTowerType then
                local targetCFrame = self._placingModel:GetPivot()
                local TowerService = Knit.GetService("TowerService")
                TowerService:RequestPlaceTower(self._placingTowerType, targetCFrame):andThen(function(success, err)
                    if success then
                        self:CancelPlacement()
                    else
                        warn("[Construcción] Falló:", tostring(err))
                    end
                end)
            end
        elseif input.UserInputType == Enum.UserInputType.Keyboard then
            if input.KeyCode == Enum.KeyCode.R then
                self._rotation = (self._rotation + (math.pi / 2)) % (math.pi * 2)
            elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.X then
                self:CancelPlacement()
            end
        end
    end)
    self._trove:Add(inputConnection)
end

function TowerPlacementController:CancelPlacement()
    if self._trove then
        self._trove:Clean()
        self._trove = nil
    end
    self._placingModel = nil
    self._rangeIndicator = nil
    self._placingTowerType = nil
end

Knit.CreateController(TowerPlacementController)
return TowerPlacementController