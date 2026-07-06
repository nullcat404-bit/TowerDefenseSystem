--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local Knit = require(ReplicatedStorage.Packages.Knit)

local MatchmakingService = Knit.CreateService {
    Name = "MatchmakingService",
    Client = {},
    _combatPlaceId = 102900025110969,
}

function MatchmakingService.Client:RequestTeleportToArena(player: Player, mapSelected: string): boolean
    -- Intercepción profesional para pruebas ágiles en Roblox Studio
    if RunService:IsStudio() then
        print(string.format("\n[SIMULACIÓN STUDIO] Teletransportando a %s hacia la Arena (Mapa: %s)...", player.Name, mapSelected))
        print("💡 Nota: TeleportService está deshabilitado en Studio. Publica el juego y pruébalo desde el cliente de Roblox para el viaje real.\n")
        return true
    end

    if self.Server._combatPlaceId == 0 then
        warn("[MatchmakingService] Place ID de combate no asignado (0).")
        return false
    end

    local teleportOptions = Instance.new("TeleportOptions")
    local reservedServerCode = TeleportService:ReserveServer(self.Server._combatPlaceId)
    teleportOptions.ReservedServerAccessCode = reservedServerCode
    teleportOptions:SetTeleportData({
        MapName = mapSelected,
        Difficulty = "Normal",
        HostId = player.UserId
    })

    local success, err = pcall(function()
        TeleportService:TeleportAsync(self.Server._combatPlaceId, {player}, teleportOptions)
    end)

    if not success then
        warn("[MatchmakingService] Fallo al teletransportar:", err)
        return false
    end
    return true
end

return MatchmakingService