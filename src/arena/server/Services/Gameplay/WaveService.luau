--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)

local MAX_WAVES = 10

local WaveService = {
    Name = "WaveService",
    Client = {
        WaveUpdated = Knit.CreateSignal(),
    },
    ServerWaveUpdated = Signal.new(),
    _wave = 0,
    _inWave = false,
}

export type WaveService = typeof(WaveService)

function WaveService.GetCurrentWave(self: WaveService): number
    return self._wave
end

function WaveService._getWaveRoster(self: WaveService, waveNum: number): {string}
    local roster: {string} = {}
    if waveNum >= MAX_WAVES then
        return {"Zombie2", "Ghost", "Zombie2"}
    end

    local count = 4 + (waveNum * 2)
    for i = 1, count do
        if waveNum % 4 == 0 and i == count then
            table.insert(roster, "Zombie2")
        elseif waveNum >= 3 and i % 3 == 0 then
            table.insert(roster, "Ghost")
        elseif waveNum >= 2 and i % 2 == 0 then
            table.insert(roster, "Skeleton")
        else
            table.insert(roster, "Zombie")
        end
    end
    return roster
end

function WaveService.Client.RequestStartWave(_client: typeof(WaveService.Client), player: Player): boolean
    if WaveService._inWave or WaveService._wave >= MAX_WAVES then return false end
    
    WaveService._inWave = true
    WaveService._wave += 1
    WaveService.Client.WaveUpdated:FireAll(WaveService._wave, WaveService._inWave)
    WaveService.ServerWaveUpdated:Fire(WaveService._wave, WaveService._inWave)

    task.spawn(function()
        local EnemyService = Knit.GetService("EnemyService")
        local EconomyService = Knit.GetService("EconomyService")
        local roster = WaveService:_getWaveRoster(WaveService._wave)
        
        for _, enemyType in ipairs(roster) do
            if EconomyService._isGameOver then break end
            EnemyService:SpawnEnemy(enemyType)
            task.wait(1.0)
        end

        while next(EnemyService:GetEnemies()) ~= nil do
            if EconomyService._isGameOver then break end
            task.wait(0.5)
        end

        if EconomyService._isGameOver then return end

        WaveService._inWave = false
        WaveService.Client.WaveUpdated:FireAll(WaveService._wave, WaveService._inWave)
        WaveService.ServerWaveUpdated:Fire(WaveService._wave, WaveService._inWave)

        if WaveService._wave >= MAX_WAVES then
            EconomyService.TriggerGameOver(EconomyService, true)
        end
    end)

    return true
end

function WaveService.Client.GetWaveState(_client: typeof(WaveService.Client), player: Player): (number, boolean)
    return WaveService._wave, WaveService._inWave
end

function WaveService.KnitStart(self: WaveService) end

Knit.CreateService(WaveService)
return WaveService