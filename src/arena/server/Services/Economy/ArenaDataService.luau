--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlayerDataTemplate = require(ReplicatedStorage.Config.PlayerDataTemplate)

type PlayerData = PlayerDataTemplate.PlayerData

local PROFILE_KEY_PREFIX = "Player_"
local PlayerProfileStore = ProfileStore.New("PlayerData_v2", PlayerDataTemplate)
type PlayerProfile = typeof(assert(PlayerProfileStore:StartSessionAsync("", {})))

local ArenaDataService = {
    Name = "ArenaDataService",
    Client = {},
    _profiles = {} :: {[Player]: PlayerProfile},
    _lobbyPlaceId = 0,
}

export type ArenaDataService = typeof(ArenaDataService)

function ArenaDataService.KnitStart(self: ArenaDataService)
    local function playerAdded(player: Player)
        -- ProfileStore usa su almacén simulado cuando Studio no tiene acceso a DataStores.
        local profile = PlayerProfileStore:StartSessionAsync(PROFILE_KEY_PREFIX .. player.UserId, {
            Cancel = function() return player.Parent ~= Players end,
        })
        if not profile then
            warn("[ArenaDataService] No se pudo iniciar la sesión del perfil de", player.Name)
            return
        end
        profile:AddUserId(player.UserId)
        profile:Reconcile()

        if player:IsDescendantOf(Players) then
            self._profiles[player] = profile
        else
            profile:EndSession()
        end
    end

    for _, p in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, p) end
    Players.PlayerAdded:Connect(playerAdded)

    Players.PlayerRemoving:Connect(function(player: Player)
        local profile = self._profiles[player]
        if profile then
            profile:EndSession()
            self._profiles[player] = nil
        end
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
            profile:EndSession()
            self._profiles[player] = nil

            if self._lobbyPlaceId > 0 then
                pcall(function() TeleportService:TeleportAsync(self._lobbyPlaceId, {player}) end)
            end
        end
    end)
end

function ArenaDataService.Client.GetEquippedLoadout(_client: typeof(ArenaDataService.Client), player: Player): {string}
    local profile = ArenaDataService._profiles[player]
    if profile and profile.Data then
        return profile.Data.EquippedTowers
    end
    return {"Archer", "Mage"}
end

Knit.CreateService(ArenaDataService)
return ArenaDataService