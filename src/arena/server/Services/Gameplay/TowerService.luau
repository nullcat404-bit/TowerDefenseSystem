--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Knit = require(ReplicatedStorage.Packages.Knit)

local GameConfig = require(ReplicatedStorage.Config.GameConfig)
local TowerClass = require(ReplicatedStorage.Classes.Tower)
type Tower = TowerClass.Tower
type TargetPriority = TowerClass.TargetPriority

local SELECTABLE_PRIORITIES: {[string]: TargetPriority} = {
    First = "First",
    Last = "Last",
    Strongest = "Strongest",
    Weakest = "Weakest",
}

local TowerService = {
    Name = "TowerService",
    Client = {
        TowerPlaced = Knit.CreateSignal(),
        TowerUpdated = Knit.CreateSignal(),
        TowerRemoved = Knit.CreateSignal(),
        TowerFired = Knit.CreateSignal(),
        PriorityChanged = Knit.CreateSignal(),
    },
    _towers = {} :: {[string]: Tower},
}

export type TowerService = typeof(TowerService)

function TowerService.GetTower(self: TowerService, id: string): Tower?
    return self._towers[id]
end

function TowerService._validatePlacementAuthorized(self: TowerService, player: Player, cframe: CFrame): (boolean, string?)
    local character = player.Character
    local rootPart = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
    if rootPart and (rootPart.Position - cframe.Position).Magnitude > 250 then
        return false, "Estás demasiado lejos para construir aquí."
    end

    if cframe.Position.Y < -5 or cframe.Position.Y > 50 then
        return false, "Altura fuera de los límites."
    end

    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = Enum.RaycastFilterType.Include

    local filterInstances: {Instance} = {}
    local activeMap = workspace:FindFirstChild("ActiveMap")
    if activeMap then
        local waypoints = activeMap:FindFirstChild("Waypoints")
        if waypoints then table.insert(filterInstances, waypoints) end
    end
    for _, tower in pairs(self._towers) do
        if tower.Instance then table.insert(filterInstances, tower.Instance) end
    end

    if #filterInstances == 0 then return true, nil end
    overlapParams.FilterDescendantsInstances = filterInstances

    local boxCFrame = cframe * CFrame.new(0, 3, 0)
    local boxSize = Vector3.new(3.5, 6, 3.5)
    if #workspace:GetPartBoundsInBox(boxCFrame, boxSize, overlapParams) > 0 then
        return false, "Colisión obstruida por el camino u otra torre."
    end

    return true, nil
end

-- // GRASP: Delegación limpia del combate a la entidad experta
function TowerService._combatLoop(self: TowerService, currentTime: number)
    local EnemyService = Knit.GetService("EnemyService")
    local enemies = EnemyService:GetEnemies()
    local waypoints = EnemyService._waypoints

    for _, tower in pairs(self._towers) do
        if not tower:CanAttack(currentTime) then continue end

        local target = tower:FindTarget(enemies, waypoints)
        if target then
            tower:RegisterAttack(currentTime)
            local targetPos = target:GetCurrentPosition(waypoints)
            
            local projType = "Arrow"
            if tower.TowerType == "Mage" or tower.TowerType == "Cannon" then projType = "Fireball" end
            local originPos = tower.CFrame.Position + Vector3.new(0, 3, 0)
            if tower.Instance and tower.Instance.PrimaryPart then
                originPos = tower.Instance.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
            end
            self.Client.TowerFired:FireAll(tower.Id, originPos, targetPos, projType)

            local killedIds = tower:ExecuteImpact(target, enemies, waypoints, currentTime)
            for _, killedId in ipairs(killedIds) do
                EnemyService:DestroyEnemy(killedId, true)
            end
        end
    end
end

function TowerService.KnitStart(self: TowerService)
    RunService.Heartbeat:Connect(function()
        self:_combatLoop(os.clock())
    end)

    local WaveService = Knit.GetService("WaveService")
    WaveService.ServerWaveUpdated:Connect(function(waveNum: number, inWave: boolean)
        if not inWave and waveNum > 0 then
            local EconomyService = Knit.GetService("EconomyService")
            for _, tower in pairs(self._towers) do
                if tower.Income > 0 then
                    EconomyService:AddCash(tower.Income)
                end
            end
        end
    end)
end

function TowerService.Client.RequestPlaceTower(_client: typeof(TowerService.Client), player: Player, towerType: string, cframe: CFrame): (boolean, string?)
    local cfg = GameConfig.Towers[towerType]
    if not cfg then return false, "Torre inválida" end

    local isAuthorized, errReason = TowerService:_validatePlacementAuthorized(player, cframe)
    if not isAuthorized then return false, errReason end

    local EconomyService = Knit.GetService("EconomyService")
    if not EconomyService:SpendCash(cfg.Cost) then return false, "Fondos insuficientes" end

    local id = HttpService:GenerateGUID(false)
    local tower = TowerClass.new(id, towerType, cframe, cfg.Cost, cfg.Range, cfg.Damage, cfg.FireRate, cfg.SplashRadius, cfg.SlowMultiplier, cfg.SlowDuration, cfg.Income)
    
    local assets = ReplicatedStorage:FindFirstChild("Assets")
    local towersFolder = assets and assets:FindFirstChild("Models") and assets.Models:FindFirstChild("Towers")
    local template = towersFolder and towersFolder:FindFirstChild(towerType) :: Model?
    
    if template then
        local model = template:Clone()
        model.Name = string.format("[%s] %s", towerType, id)
        model:PivotTo(cframe)
        local f = workspace:FindFirstChild("ActiveTowers") or Instance.new("Folder", workspace); f.Name = "ActiveTowers"; model.Parent = f
        tower.Instance = model
    end

    TowerService._towers[id] = tower
    TowerService.Client.TowerPlaced:FireAll(id, towerType, cframe)
    return true, nil
end

function TowerService.Client.RequestChangePriority(_client: typeof(TowerService.Client), player: Player, towerId: string, newPriority: string): boolean
    local tower = TowerService._towers[towerId]
    if not tower or tower.Priority == "None" then return false end

    local priority: TargetPriority? = SELECTABLE_PRIORITIES[newPriority]
    if priority == nil then return false end

    tower.Priority = priority
    TowerService.Client.PriorityChanged:FireAll(towerId, priority)
    return true
end

function TowerService.Client.RequestUpgradeTower(_client: typeof(TowerService.Client), player: Player, towerId: string): boolean
    local tower = TowerService._towers[towerId]
    if not tower then return false end

    local cfg = GameConfig.Towers[tower.TowerType]
    local cost = math.floor(cfg.UpgradeCost * (1.4 ^ (tower.Level - 1)))
    
    local EconomyService = Knit.GetService("EconomyService")
    if not EconomyService:SpendCash(cost) then return false end

    tower:Upgrade(cost, cfg.DamageMultiplier, cfg.RangeMultiplier)
    TowerService.Client.TowerUpdated:FireAll(towerId, tower.Level, tower.Damage, tower.Range)
    return true
end

function TowerService.Client.RequestSellTower(_client: typeof(TowerService.Client), player: Player, towerId: string): boolean
    local tower = TowerService._towers[towerId]
    if not tower then return false end

    local EconomyService = Knit.GetService("EconomyService")
    EconomyService:AddCash(tower:GetSellValue())

    if tower.Instance then tower.Instance:Destroy() end
    TowerService._towers[towerId] = nil
    TowerService.Client.TowerRemoved:FireAll(towerId)
    return true
end

Knit.CreateService(TowerService)
return TowerService