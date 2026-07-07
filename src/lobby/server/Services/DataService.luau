--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Knit = require(ReplicatedStorage.Packages.Knit)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local PlayerDataTemplate = require(ReplicatedStorage.Config.PlayerDataTemplate)
local GameConfig = require(ReplicatedStorage.Config.GameConfig)

type PlayerData = PlayerDataTemplate.PlayerData
local PlayerProfileStore = ProfileStore.New("PlayerData_v2", PlayerDataTemplate)

local DataService = {
    Name = "DataService",
    Client = {
        DataUpdated = Knit.CreateSignal(),
    },
    _profiles = {} :: {[Player]: any},
}

export type DataService = typeof(DataService)

function DataService.KnitStart(self: DataService)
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

        if not profile then
            warn("[DataService Lobby] Aviso: API de DataStores inactiva en Studio. Usando Mock Profile.")
            profile = {
                Data = {Coins = 1000, Level = 1, UnlockedTowers = {"Archer"}, EquippedTowers = {"Archer"}},
                Release = function() end,
            }
        else
            if profile.AddUserId then profile:AddUserId(player.UserId) end
            if profile.Reconcile then profile:Reconcile() end
        end

        if player:IsDescendantOf(Players) then
            self._profiles[player] = profile
            self.Client.DataUpdated:Fire(player, profile.Data)
        elseif profile.Release then
            profile:Release()
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, player) end
    Players.PlayerAdded:Connect(playerAdded)

    Players.PlayerRemoving:Connect(function(player: Player)
        local profile = self._profiles[player]
        if profile and profile.Release then profile:Release() end
    end)
end

function DataService.Client.GetPlayerData(self: any, player: Player): PlayerData?
    local server: DataService = self.Server
    local profile = server._profiles[player]
    return profile and profile.Data or nil
end

function DataService.Client.RequestUnlockTower(self: any, player: Player, towerType: string): (boolean, string?)
    local server: DataService = self.Server
    local profile = server._profiles[player]
    if not profile then return false, "Perfil no cargado" end

    local cfg = GameConfig.Towers[towerType]
    if not cfg then return false, "Torre inválida" end

    if table.find(profile.Data.UnlockedTowers, towerType) then return false, "Ya desbloqueada" end
    if profile.Data.Coins < (cfg.Cost * 2) then return false, "Monedas insuficientes" end

    profile.Data.Coins -= (cfg.Cost * 2)
    table.insert(profile.Data.UnlockedTowers, towerType)
    self.DataUpdated:Fire(player, profile.Data)
    return true, nil
end

function DataService.Client.RequestEquipTower(self: any, player: Player, towerType: string): boolean
    local server: DataService = self.Server
    local profile = server._profiles[player]
    if not profile or not table.find(profile.Data.UnlockedTowers, towerType) then return false end

    local equipped = profile.Data.EquippedTowers
    local idx = table.find(equipped, towerType)
    if idx then
        if #equipped > 1 then table.remove(equipped, idx) end
    else
        if #equipped < 4 then table.insert(equipped, towerType) else equipped[4] = towerType end
    end

    self.DataUpdated:Fire(player, profile.Data)
    return true
end

Knit.CreateService(DataService)
return DataService