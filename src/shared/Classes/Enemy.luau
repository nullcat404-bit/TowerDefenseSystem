--!strict
local Enemy = {}
Enemy.__index = Enemy

export type SlowModifier = {
    Multiplier: number,
    ExpireTime: number,
}

function Enemy.new(id: string, enemyType: string, health: number, speed: number, reward: number, damage: number)
    local self = setmetatable({
        Id = id,
        EnemyType = enemyType,
        MaxHealth = health,
        CurrentHealth = health,
        BaseSpeed = speed,
        Reward = reward,
        BaseDamage = damage,
        CurrentNodeIndex = 1,
        DistanceTraveled = 0,
        IsDead = false,
        SlowModifiers = {} :: {[string]: SlowModifier},
        Instance = nil :: Model?,
    }, Enemy)
    return self
end

export type Enemy = typeof(Enemy.new("", "", 0, 0, 0, 0))

function Enemy.GetEffectiveSpeed(self: Enemy, currentTime: number): number
    local lowestMult = 1.0
    for key, mod in pairs(self.SlowModifiers) do
        if currentTime >= mod.ExpireTime then
            self.SlowModifiers[key] = nil
        else
            if mod.Multiplier < lowestMult then
                lowestMult = mod.Multiplier
            end
        end
    end
    return self.BaseSpeed * lowestMult
end

function Enemy.ApplySlow(self: Enemy, id: string, multiplier: number, duration: number, currentTime: number)
    self.SlowModifiers[id] = {
        Multiplier = math.clamp(multiplier, 0.1, 0.9),
        ExpireTime = currentTime + duration,
    }
end

function Enemy.TakeDamage(self: Enemy, amount: number): boolean
    if self.IsDead then return false end
    self.CurrentHealth -= amount
    if self.CurrentHealth <= 0 then
        self.CurrentHealth = 0
        self.IsDead = true
        return true
    end
    return false
end

-- // Cálculo exacto de su coordenada en el espacio 3D según su distancia recorrida
function Enemy.GetCurrentPosition(self: Enemy, waypoints: {Vector3}): Vector3
    if #waypoints < 2 then return Vector3.zero end
    local accum = 0
    for i = 1, #waypoints - 1 do
        local p1, p2 = waypoints[i], waypoints[i+1]
        local segLen = (p2 - p1).Magnitude
        if self.DistanceTraveled <= accum + segLen then
            local alpha = (self.DistanceTraveled - accum) / segLen
            return p1:Lerp(p2, alpha)
        end
        accum += segLen
    end
    return waypoints[#waypoints]
end

return Enemy