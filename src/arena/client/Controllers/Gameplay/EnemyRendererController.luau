--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Knit = require(ReplicatedStorage.Packages.Knit)

type LocalEnemy = {
    Model: Model,
    DistanceTraveled: number,
    Speed: number,
    MaxHealth: number,
    CurrentHealth: number,
    HeightOffset: number,
}

-- Estado que EnemyService envía en EnemiesSync por cada enemigo vivo.
type EnemySyncData = {
    Dist: number,
    Speed: number,
    HP: number,
}

local EnemyRendererController = {
    Name = "EnemyRendererController",
    _localEnemies = {} :: {[string]: LocalEnemy},
    _waypoints = {} :: {Vector3},
}

function EnemyRendererController:_loadWaypoints()
    local trackFolder = workspace:WaitForChild("ActiveMap", 10)
    if trackFolder then trackFolder = trackFolder:FindFirstChild("Waypoints") end
    if not trackFolder then return end

    table.clear(self._waypoints)
    local points = trackFolder:GetChildren()
    table.sort(points, function(a, b) return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0) end)
    for _, pt in ipairs(points) do
        if pt:IsA("BasePart") then table.insert(self._waypoints, pt.Position) end
    end
end

function EnemyRendererController:_getPositionFromDistance(dist: number): (Vector3, Vector3)
    if #self._waypoints < 2 then return Vector3.zero, Vector3.zAxis end
    local accum = 0
    for i = 1, #self._waypoints - 1 do
        local p1, p2 = self._waypoints[i], self._waypoints[i+1]
        local segLen = (p2 - p1).Magnitude
        if dist <= accum + segLen then
            local alpha = (dist - accum) / segLen
            local pos = p1:Lerp(p2, alpha)
            return pos, (p2 - p1).Unit
        end
        accum += segLen
    end
    local last = self._waypoints[#self._waypoints]
    return last, (last - self._waypoints[#self._waypoints - 1]).Unit
end

function EnemyRendererController:KnitStart()
    local EnemyService = Knit.GetService("EnemyService")

    EnemyService.EnemySpawned:Connect(function(id: string, typeKey: string, spawnPos: Vector3)
        if #self._waypoints == 0 then self:_loadWaypoints() end

        local assets = ReplicatedStorage:FindFirstChild("Assets")
        local enemiesFolder = assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild("Enemies")
        local template = enemiesFolder and enemiesFolder:FindFirstChild(typeKey) :: Model?

        if template then
            local clone = template:Clone()
            clone.Name = string.format("[%s] %s", typeKey, id)
            
            local container = workspace:FindFirstChild("ActiveEnemies") or Instance.new("Folder", workspace)
            container.Name = "ActiveEnemies"
                                    clone.Parent = container; for _, p in ipairs(clone:GetDescendants()) do if p:IsA("BasePart") then p.CollisionGroup = "Enemy" end end
            for _, obj in pairs(clone:GetDescendants()) do
                if obj:IsA("BasePart") then
                    obj.CanCollide = false
                    obj.CollisionGroup = "Enemy" -- Asegúrate de que este grupo ignore al jugador
                end
            end
            for _, obj in pairs(clone:GetDescendants()) do
                if obj:IsA("BasePart") then
                    obj.CanCollide = false
                    obj.CollisionGroup = "Enemy" -- Asegúrate de que este grupo ignore al jugador
                end
            end

            -- Fórmula universal: Distancia exacta desde el Pivot hasta la planta de los pies (Bounding Box inferior)
            local bbCFrame, bbSize = clone:GetBoundingBox()
            local pivotY = clone:GetPivot().Position.Y
            local bottomY = bbCFrame.Position.Y - (bbSize.Y / 2)
            local exactHeightOffset = (pivotY - bottomY)

            clone:PivotTo(CFrame.new(spawnPos.X, spawnPos.Y + exactHeightOffset, spawnPos.Z))

            self._localEnemies[id] = {
                Model = clone,
                DistanceTraveled = 0,
                Speed = 8,
                MaxHealth = 100,
                CurrentHealth = 100,
                HeightOffset = exactHeightOffset,
            }
        end
    end)

    EnemyService.EnemyDestroyed:Connect(function(id: string)
        local localEnemy = self._localEnemies[id]
        if localEnemy then
            localEnemy.Model:Destroy()
            self._localEnemies[id] = nil
        end
    end)

    EnemyService.EnemiesSync:Connect(function(syncPacket: {[string]: EnemySyncData})
        for id, data in pairs(syncPacket) do
            local le = self._localEnemies[id]
            if le then
                le.DistanceTraveled = data.Dist
                le.Speed = data.Speed
                le.CurrentHealth = data.HP
            end
        end
    end)

    RunService.RenderStepped:Connect(function(dt: number)
        for id, le in pairs(self._localEnemies) do
            le.DistanceTraveled += le.Speed * dt
            local pos, dir = self:_getPositionFromDistance(le.DistanceTraveled)
            
            local groundedPos = Vector3.new(pos.X, pos.Y + le.HeightOffset, pos.Z)
            local currentCFrame = le.Model:GetPivot()
            local targetOrientation = CFrame.lookAt(groundedPos, groundedPos + dir)
            local smoothCFrame = currentCFrame:Lerp(targetOrientation, math.clamp(dt * 14, 0, 1))
            
            le.Model:PivotTo(CFrame.new(groundedPos) * smoothCFrame.Rotation)
        end
    end)
end

Knit.CreateController(EnemyRendererController)
return EnemyRendererController