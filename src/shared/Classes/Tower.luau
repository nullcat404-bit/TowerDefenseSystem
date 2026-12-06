--!strict
local EnemyClass = require(script.Parent.Enemy)
type Enemy = EnemyClass.Enemy

local Tower = {}
Tower.__index = Tower

export type TargetPriority = "First" | "Last" | "Strongest" | "Weakest" | "None"

function Tower.new(id: string, towerType: string, cframe: CFrame, baseCost: number, range: number, damage: number, fireRate: number, splash: number?, slowMult: number?, slowDur: number?, income: number?)
    local self = setmetatable({
        Id = id,
        TowerType = towerType,
        Level = 1,
        Range = range,
        Damage = damage,
        FireRate = fireRate,
        SplashRadius = splash or 0,
        SlowMultiplier = slowMult or 1,
        SlowDuration = slowDur or 0,
        Income = income or 0,
        TotalSpent = baseCost,
        CFrame = cframe,
        Priority = (if (income or 0) > 0 then "None" else "First") :: TargetPriority,
        LastAttackTime = -math.huge,
        Instance = nil :: Model?,
    }, Tower)
    return self
end

export type Tower = typeof(Tower.new("", "", CFrame.new(), 0, 0, 0, 0))

function Tower.CanAttack(self: Tower, currentTime: number): boolean
    if self.Priority == "None" then return false end
    return (currentTime - self.LastAttackTime) >= (1 / self.FireRate)
end

function Tower.RegisterAttack(self: Tower, currentTime: number)
    self.LastAttackTime = currentTime
end

function Tower.Upgrade(self: Tower, cost: number, dmgMult: number, rangeMult: number)
    self.Level += 1
    self.TotalSpent += cost
    self.Damage = math.floor(self.Damage * dmgMult)
    self.Range = math.floor(self.Range * rangeMult * 10) / 10
    if self.Income > 0 then
        self.Income = math.floor(self.Income * 1.5)
    end
end

function Tower.GetSellValue(self: Tower): number
    return math.floor(self.TotalSpent * 0.7)
end

function Tower.FindTarget(self: Tower, enemiesTable: {[string]: Enemy}, waypoints: {Vector3}): Enemy?
    if self.Priority == "None" then return nil end

    local bestTarget: Enemy? = nil
    local bestValue: number? = nil

    for _, enemy in pairs(enemiesTable) do
        if enemy.IsDead then continue end
        local enemyPos = enemy:GetCurrentPosition(waypoints)

        local dist = (self.CFrame.Position - enemyPos).Magnitude
        if dist <= self.Range then
            if self.Priority == "First" then
                if not bestValue or enemy.DistanceTraveled > bestValue then
                    bestValue = enemy.DistanceTraveled
                    bestTarget = enemy
                end
            elseif self.Priority == "Last" then
                if not bestValue or enemy.DistanceTraveled < bestValue then
                    bestValue = enemy.DistanceTraveled
                    bestTarget = enemy
                end
            elseif self.Priority == "Strongest" then
                if not bestValue or enemy.CurrentHealth > bestValue then
                    bestValue = enemy.CurrentHealth
                    bestTarget = enemy
                end
            elseif self.Priority == "Weakest" then
                if not bestValue or enemy.CurrentHealth < bestValue then
                    bestValue = enemy.CurrentHealth
                    bestTarget = enemy
                end
            end
        end
    end

    return bestTarget
end

function Tower.ExecuteImpact(self: Tower, primaryTarget: Enemy, enemiesTable: {[string]: Enemy}, waypoints: {Vector3}, currentTime: number): {string}
    local killedIds: {string} = {}
    local targetPos = primaryTarget:GetCurrentPosition(waypoints)

    if self.SplashRadius > 0 then
        for id, otherEnemy in pairs(enemiesTable) do
            if otherEnemy.IsDead then continue end
            local otherPos = otherEnemy:GetCurrentPosition(waypoints)
            if (otherPos - targetPos).Magnitude <= self.SplashRadius then
                if otherEnemy:TakeDamage(self.Damage) then
                    table.insert(killedIds, id)
                end
            end
        end
    else
        if primaryTarget:TakeDamage(self.Damage) then
            table.insert(killedIds, primaryTarget.Id)
        end
    end

    if self.SlowDuration > 0 then
        primaryTarget:ApplySlow(self.Id, self.SlowMultiplier, self.SlowDuration, currentTime)
    end

    return killedIds
end

return Tower