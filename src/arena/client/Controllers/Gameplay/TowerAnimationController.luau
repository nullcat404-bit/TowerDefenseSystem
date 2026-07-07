--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Knit = require(ReplicatedStorage.Packages.Knit)

local TowerAnimationController = {
    Name = "TowerAnimationController",
}

function TowerAnimationController:KnitStart()
    RunService.RenderStepped:Connect(function(dt: number)
        local towersFolder = workspace:FindFirstChild("ActiveTowers")
        local enemiesFolder = workspace:FindFirstChild("ActiveEnemies")
        if not towersFolder or not enemiesFolder then return end

        local enemies = enemiesFolder:GetChildren()
        if #enemies == 0 then return end

        for _, towerModel in ipairs(towersFolder:GetChildren()) do
            if towerModel:IsA("Model") and towerModel.PrimaryPart then
                local rootPart = towerModel.PrimaryPart
                local rootPos = rootPart.Position
                local closestPos: Vector3? = nil
                local minDist = towerModel:GetAttribute("Range") or 25

                for _, enemy in ipairs(enemies) do
                    if enemy:IsA("Model") and enemy.PrimaryPart then
                        local dist = (enemy.PrimaryPart.Position - rootPos).Magnitude
                        if dist < minDist then
                            minDist = dist
                            closestPos = enemy.PrimaryPart.Position
                        end
                    end
                end

                if closestPos then
                    local flatTarget = Vector3.new(closestPos.X, rootPos.Y, closestPos.Z)
                    if (flatTarget - rootPos).Magnitude > 0.5 then
                        local currentCF = towerModel:GetPivot()
                        local targetCF = CFrame.lookAt(rootPos, flatTarget)
                        
                        local smoothCF = currentCF:Lerp(targetCF, math.clamp(dt * 14, 0, 1))
                        towerModel:PivotTo(smoothCF)
                    end
                end
            end
        end
    end)
end

Knit.CreateController(TowerAnimationController)
return TowerAnimationController
