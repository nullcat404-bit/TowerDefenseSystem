--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)
local Signal = require(ReplicatedStorage.Packages.Signal)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

local EconomyService = {
    Name = "EconomyService",
    Client = {
        StatsUpdated = Knit.CreateSignal(),
        GameOver = Knit.CreateSignal(),
    },
    ServerGameOver = Signal.new(),
    _cash = GameConfig.StartingCash,
    _health = GameConfig.BaseHealth,
    _isGameOver = false,
}

export type EconomyService = typeof(EconomyService)

function EconomyService.GetCash(self: EconomyService): number
    return self._cash
end

function EconomyService.GetHealth(self: EconomyService): number
    return self._health
end

function EconomyService.AddCash(self: EconomyService, amount: number)
    if self._isGameOver then return end
    self._cash += amount
    self:_broadcastStats()
end

function EconomyService.SpendCash(self: EconomyService, amount: number): boolean
    if self._isGameOver or self._cash < amount then return false end
    self._cash -= amount
    self:_broadcastStats()
    return true
end

function EconomyService.TriggerGameOver(self: EconomyService, isVictory: boolean)
    if self._isGameOver then return end
    self._isGameOver = true
    self.Client.GameOver:FireAll(isVictory)
    self.ServerGameOver:Fire(isVictory)
end

function EconomyService.DamageBase(self: EconomyService, amount: number)
    if self._isGameOver then return end
    self._health = math.max(0, self._health - amount)
    self:_broadcastStats()

    if self._health <= 0 then
        self:TriggerGameOver(false)
    end
end

function EconomyService._broadcastStats(self: EconomyService)
    self.Client.StatsUpdated:FireAll(self._cash, self._health)
end

function EconomyService.KnitStart(self: EconomyService) end

function EconomyService.Client.GetStats(self: any, player: Player): (number, number)
    local server: EconomyService = self.Server
    return server._cash, server._health
end

Knit.CreateService(EconomyService)
return EconomyService