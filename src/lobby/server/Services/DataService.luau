--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlayerDataTemplate = require(ReplicatedStorage.Config.PlayerDataTemplate)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

type PlayerData = PlayerDataTemplate.PlayerData

local PROFILE_KEY_PREFIX = "Player_"
local PlayerProfileStore = ProfileStore.New("PlayerData_v2", PlayerDataTemplate)
type PlayerProfile = typeof(assert(PlayerProfileStore:StartSessionAsync("", {})))

local DataService = {
    Name = "DataService",
    Client = {
        DataUpdated = Knit.CreateSignal(),
    },
    _profiles = {} :: {[Player]: PlayerProfile},
}

export type DataService = typeof(DataService)

function DataService.KnitStart(self: DataService)
    local function playerAdded(player: Player)
        -- ProfileStore usa su almacén simulado cuando Studio no tiene acceso a DataStores.
        local profile = PlayerProfileStore:StartSessionAsync(PROFILE_KEY_PREFIX .. player.UserId, {
            Cancel = function() return player.Parent ~= Players end,
        })
        if not profile then
            warn("[DataService Lobby] No se pudo iniciar la sesión del perfil de", player.Name)
            return
        end
        profile:AddUserId(player.UserId)
        profile:Reconcile()

        if player:IsDescendantOf(Players) then
            self._profiles[player] = profile
            self.Client.DataUpdated:Fire(player, profile.Data)
        else
            profile:EndSession()
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, player) end
    Players.PlayerAdded:Connect(playerAdded)

    Players.PlayerRemoving:Connect(function(player: Player)
        local profile = self._profiles[player]
        if profile then
            profile:EndSession()
            self._profiles[player] = nil
        end
    end)
end

function DataService.Client.GetPlayerData(_client: typeof(DataService.Client), player: Player): PlayerData?
    local profile = DataService._profiles[player]
    return profile and profile.Data or nil
end

function DataService.Client.RequestUnlockTower(_client: typeof(DataService.Client), player: Player, towerType: string): (boolean, string?)
    local profile = DataService._profiles[player]
    if not profile then return false, "Perfil no cargado" end

    local cfg = GameConfig.Towers[towerType]
    if not cfg then return false, "Torre inválida" end

    if table.find(profile.Data.UnlockedTowers, towerType) then return false, "Ya desbloqueada" end
    if profile.Data.Coins < (cfg.Cost * 2) then return false, "Monedas insuficientes" end

    profile.Data.Coins -= (cfg.Cost * 2)
    table.insert(profile.Data.UnlockedTowers, towerType)
    DataService.Client.DataUpdated:Fire(player, profile.Data)
    return true, nil
end

function DataService.Client.RequestEquipTower(_client: typeof(DataService.Client), player: Player, towerType: string): boolean
    local profile = DataService._profiles[player]
    if not profile or not table.find(profile.Data.UnlockedTowers, towerType) then return false end

    local equipped: {string} = profile.Data.EquippedTowers
    local idx = table.find(equipped, towerType)
    if idx then
        if #equipped > 1 then table.remove(equipped, idx) end
    else
        if #equipped < 4 then table.insert(equipped, towerType) else equipped[4] = towerType end
    end

    DataService.Client.DataUpdated:Fire(player, profile.Data)
    return true
end

Knit.CreateService(DataService)
return DataService