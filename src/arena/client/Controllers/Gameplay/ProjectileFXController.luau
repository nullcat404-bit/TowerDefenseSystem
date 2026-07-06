--!strict
-- // Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Shared Classes
local ObjectPoolClass = require(ReplicatedStorage.Classes.ObjectPool)
type ObjectPool = ObjectPoolClass.ObjectPool

-- // Controller Definition
local ProjectileFXController = {
    Name = "ProjectileFXController",
    _pools = {} :: {[string]: ObjectPool},
    _activeFX = {} :: {{part: BasePart, startPos: Vector3, endPos: Vector3, elapsed: number, duration: number, poolKey: string}},
}

-- // Methods
function ProjectileFXController:_getPool(projType: string): ObjectPool?
    if self._pools[projType] then
        return self._pools[projType]
    end

    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local models = assets and assets:FindFirstChild("Models")
    local projectiles = models and models:FindFirstChild("Projectiles")
    local template = projectiles and projectiles:FindFirstChild(projType) :: BasePart?

    if not template then return nil end

    local poolFolder = workspace:FindFirstChild("ProjectilePool") or Instance.new("Folder", workspace)
    poolFolder.Name = "ProjectilePool"

    local newPool = ObjectPoolClass.new(template, 20, poolFolder)
    self._pools[projType] = newPool
    return newPool
end

function ProjectileFXController:AnimateProjectile(startPos: Vector3, endPos: Vector3, projType: string)
    local pool = self:_getPool(projType)
    if not pool then return end

    local part = pool:Get() :: BasePart
    part.CFrame = CFrame.new(startPos, endPos)
    
    local dist = (endPos - startPos).Magnitude
    local duration = math.clamp(dist / 60, 0.08, 0.35)

    table.insert(self._activeFX, {
        part = part,
        startPos = startPos,
        endPos = endPos,
        elapsed = 0,
        duration = duration,
        poolKey = projType,
    })
end

-- // Knit Lifecycle
function ProjectileFXController:KnitStart()
    local TowerService = Knit.GetService("TowerService")

    TowerService.TowerFired:Connect(function(towerId: string, startPos: Vector3, endPos: Vector3, projType: string)
        self:AnimateProjectile(startPos, endPos, projType)
    end)

    RunService.RenderStepped:Connect(function(dt: number)
        for i = #self._activeFX, 1, -1 do
            local fx = self._activeFX[i]
            fx.elapsed += dt

            local alpha = math.clamp(fx.elapsed / fx.duration, 0, 1)
            local currentPos = fx.startPos:Lerp(fx.endPos, alpha)
            fx.part.CFrame = CFrame.new(currentPos, fx.endPos)

            if alpha >= 1 then
                local pool = self._pools[fx.poolKey]
                if pool then
                    pool:Return(fx.part)
                else
                    fx.part:Destroy()
                end
                table.remove(self._activeFX, i)
            end
        end
    end)
end

Knit.CreateController(ProjectileFXController)
return ProjectileFXController