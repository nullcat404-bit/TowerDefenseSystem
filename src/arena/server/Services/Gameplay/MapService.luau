--!strict
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)

-- Mismo tipo que Roblox declara para TeleportData en GetJoinData.
type TeleportData = boolean | buffer | number | string | {[number]: TeleportData} | {[string]: TeleportData}

local MapService = Knit.CreateService {
    Name = "MapService",
    Client = {},
    _activeMap = nil :: Model?,
}

function MapService:LoadMap(mapName: string)
    if self._activeMap then
        self._activeMap:Destroy()
        self._activeMap = nil
    end

    local serverAssets = ServerStorage:FindFirstChild("Assets")
    local mapsFolder = serverAssets and serverAssets:FindFirstChild("Maps")
    local template = mapsFolder and mapsFolder:FindFirstChild(mapName) :: Model?

    if not template then
        warn("[MapService] Mapa no encontrado:", mapName, "- Cargando Map1 por defecto.")
        template = mapsFolder and mapsFolder:FindFirstChild("Map1") :: Model?
    end

    if template then
        local clone = template:Clone()
        clone.Name = "ActiveMap"
        clone.Parent = workspace
        self._activeMap = clone

        local EnemyService = Knit.GetService("EnemyService")
        EnemyService:LoadWaypointsFromMap(clone)
        print("[MapService] Escenario cargado exitosamente:", mapName)
    end
end

function MapService:KnitStart()
    -- Intentar leer mapa desde TeleportData del primer jugador, o usar Map1 en Studio
    local selectedMap = "Map1"
    
    local function onPlayerJoined(player: Player)
        local joinData = player:GetJoinData()
        local teleportData = joinData.TeleportData
        if type(teleportData) == "table" then
            -- MatchmakingService envía un diccionario con MapName al teletransportar.
            local mapName = (teleportData :: {[string]: TeleportData}).MapName
            if type(mapName) == "string" then
                selectedMap = mapName
            end
        end
        if not self._activeMap then
            self:LoadMap(selectedMap)
        end
    end

    if #Players:GetPlayers() > 0 then
        onPlayerJoined(Players:GetPlayers()[1])
    end
    Players.PlayerAdded:Connect(onPlayerJoined)
end

return MapService