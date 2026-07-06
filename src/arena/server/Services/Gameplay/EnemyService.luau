--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Knit = require(ReplicatedStorage.Packages.Knit)

local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local EnemyClass = require(ReplicatedStorage.Classes.Enemy)
type Enemy = EnemyClass.Enemy

local EnemyService = Knit.CreateService {
    Name = "EnemyService",
    Client = {
        EnemySpawned = Knit.CreateSignal(),
        EnemyDestroyed = Knit.CreateSignal(),
        EnemiesSync = Knit.CreateSignal(),
    },
    _enemies = {} :: {[string]: Enemy},
    _waypoints = {} :: {Vector3},
    _syncTimer = 0,
}

function EnemyService:GetEnemies(): {[string]: Enemy}
    return self._enemies
end

function EnemyService:LoadWaypointsFromMap(mapModel: Model)
    table.clear(self._waypoints)
    local trackFolder = mapModel:FindFirstChild("Waypoints")
    if not trackFolder then return end

    local points = trackFolder:GetChildren()
    table.sort(points, function(a, b) return (tonumber(a.Name) or 0) < (tonumber(b.Name) or 0) end)

    for _, pt in ipairs(points) do
        if pt:IsA("BasePart") then table.insert(self._waypoints, pt.Position) end
    end
end

function EnemyService:SpawnEnemy(typeKey: string)
    local cfg = GameConfig.Enemies[typeKey]
    if not cfg or #self._waypoints == 0 then return end

    local id = HttpService:GenerateGUID(false)
    local enemy = EnemyClass.new(id, typeKey, cfg.Health, cfg.Speed, cfg.Reward, cfg.Damage)
    
    self._enemies[id] = enemy
    -- Notificar al cliente para que clone el modelo 3D localmente
    self.Client.EnemySpawned:FireAll(id, typeKey, self._waypoints[1])
end

function EnemyService:DestroyEnemy(id: string, rewarded: boolean)
    local enemy = self._enemies[id]
    if not enemy then return end

    if rewarded then
        local EconomyService = Knit.GetService("EconomyService")
        EconomyService:AddCash(enemy.Reward)
    end

    self._enemies[id] = nil
    self.Client.EnemyDestroyed:FireAll(id)
end

function EnemyService:_updateKinematics(dt: number)
    if #self._waypoints < 2 then return end
    local EconomyService = Knit.GetService("EconomyService")
    local now = os.clock()

    for id, enemy in pairs(self._enemies) do
        local targetNodePos = self._waypoints[enemy.CurrentNodeIndex + 1]
        if not targetNodePos then
            EconomyService:DamageBase(enemy.BaseDamage)
            self:DestroyEnemy(id, false)
            continue
        end

        local currentPos = self._waypoints[enemy.CurrentNodeIndex]
        local effectiveSpeed = enemy:GetEffectiveSpeed(now)
        enemy.DistanceTraveled += effectiveSpeed * dt

        -- Simulación matemática de avance por nodos
        local distAccum = 0
        for i = 1, #self._waypoints - 1 do
            local segLen = (self._waypoints[i+1] - self._waypoints[i]).Magnitude
            if enemy.DistanceTraveled >= distAccum + segLen then
                distAccum += segLen
                enemy.CurrentNodeIndex = i + 1
            else
                break
            end
        end
    end

    -- Sincronizar estados a clientes cada 0.25s para mantener precisión en proyecciones client-side
    self._syncTimer += dt
    if self._syncTimer >= 0.25 then
        self._syncTimer = 0
        local syncPacket = {}
        for id, enemy in pairs(self._enemies) do
            syncPacket[id] = {Dist = enemy.DistanceTraveled, Speed = enemy:GetEffectiveSpeed(now), HP = enemy.CurrentHealth}
        end
        self.Client.EnemiesSync:FireAll(syncPacket)
    end
end

function EnemyService:KnitStart()
    RunService.Heartbeat:Connect(function(dt: number)
        self:_updateKinematics(dt)
    end)
end

return EnemyService