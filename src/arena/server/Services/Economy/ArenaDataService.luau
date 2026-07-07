--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlayerDataTemplate = require(ReplicatedStorage.Config.PlayerDataTemplate)

type PlayerData = PlayerDataTemplate.PlayerData
local PlayerProfileStore = ProfileStore.New("PlayerData_v2", PlayerDataTemplate)

local ArenaDataService = {
    Name = "ArenaDataService",
    Client = {},
    _profiles = {} :: {[Player]: any},
    _lobbyPlaceId = 0,
}

export type ArenaDataService = typeof(ArenaDataService)

function ArenaDataService.KnitStart(self: ArenaDataService)
    local function playerAdded(player: Player)
        local profile = nil
        pcall(function()
            if PlayerProfileStore.StartSessionAsync then
                profile = PlayerProfileStore:StartSessionAsync("Player_" .. player.UserId, {
                    Cancel = function() return player.Parent ~= Players end,
                })
            elseif PlayerProfileStore.LoadProfileAsync then
                profile = PlayerProfileStore:LoadProfileAsync("Player_" .. player.UserId)
            end
        end)

        -- Fallback seguro a Mock Profile si las APIs están apagadas en Studio
        if not profile then
            warn("[ArenaDataService] Aviso: API de DataStores inactiva en Studio. Usando Mock Profile temporal.")
            profile = {
                Data = {Coins = 1000, Level = 1, UnlockedTowers = {"Archer", "Mage"}, EquippedTowers = {"Archer", "Mage"}},
                Release = function() end,
            }
        else
            if profile.AddUserId then profile:AddUserId(player.UserId) end
            if profile.Reconcile then profile:Reconcile() end
        end

        if player:IsDescendantOf(Players) then
            self._profiles[player] = profile
        elseif profile.Release then
            profile:Release()
        end
    end

    for _, p in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, p) end
    Players.PlayerAdded:Connect(playerAdded)

    Players.PlayerRemoving:Connect(function(player: Player)
        local profile = self._profiles[player]
        if profile and profile.Release then profile:Release() end
    end)

    local EconomyService = Knit.GetService("EconomyService")
    EconomyService.ServerGameOver:Connect(function(isVictory: boolean)
        task.wait(2.5)
        local WaveService = Knit.GetService("WaveService")
        local waveReached = WaveService:GetCurrentWave()
        local rewardCoins = (waveReached * 35) + (isVictory and 250 or 0)

        for player, profile in pairs(self._profiles) do
            profile.Data.Coins += rewardCoins
            print(string.format("[ArenaDataService] %s ganó $%d Coins.", player.Name, rewardCoins))
            if profile.Release then profile:Release() end
            self._profiles[player] = nil

            if self._lobbyPlaceId > 0 then
                pcall(function() TeleportService:TeleportAsync(self._lobbyPlaceId, {player}) end)
            end
        end
    end)
end

function ArenaDataService.Client.GetEquippedLoadout(self: any, player: Player): {string}
    local server: ArenaDataService = self.Server
    local profile = server._profiles[player]
    if profile and profile.Data then
        return profile.Data.EquippedTowers
    end
    return {"Archer", "Mage"}
end

Knit.CreateService(ArenaDataService)
return ArenaDataService