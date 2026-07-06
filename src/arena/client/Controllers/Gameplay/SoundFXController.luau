--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Knit = require(ReplicatedStorage.Packages.Knit)

local SoundFXController = {
    Name = "SoundFXController",
    _soundIDs = {
        Arrow = "rbxassetid://9114223171",      -- Sonido de flecha balística
        Fireball = "rbxassetid://9114223613",   -- Sonido de hechizo/cañón
        Place = "rbxassetid://6895079853",      -- Sonido de construcción de torre
        EnemyDeath = "rbxassetid://4612375233", -- Sonido de baja enemiga
    },
}

function SoundFXController:_playSpatialSound(soundId: string, position: Vector3, volume: number?, pitch: number?)
    local attachment = Instance.new("Attachment")
    attachment.Position = position
    attachment.Parent = workspace.Terrain

    local sound = Instance.new("Sound")
    sound.SoundId = soundId
    sound.Volume = volume or 0.5
    sound.PlaybackSpeed = pitch or (1 + (math.random(-10, 10) / 100)) -- Ligera variación de tono para naturalidad
    sound.RollOffMaxDistance = 85
    sound.RollOffMinDistance = 12
    sound.Parent = attachment

    sound:Play()
    Debris:AddItem(attachment, 2.5)
end

function SoundFXController:KnitStart()
    local TowerService = Knit.GetService("TowerService")
    local EnemyService = Knit.GetService("EnemyService")

    -- Efecto de disparo espacial
    TowerService.TowerFired:Connect(function(towerId: string, startPos: Vector3, endPos: Vector3, projType: string)
        local sfxId = (projType == "Fireball") and self._soundIDs.Fireball or self._soundIDs.Arrow
        self:_playSpatialSound(sfxId, startPos, 0.35)
    end)

    -- Efecto de construcción de torre
    TowerService.TowerPlaced:Connect(function(id: string, towerType: string, cframe: CFrame)
        self:_playSpatialSound(self._soundIDs.Place, cframe.Position, 0.6, 1.0)
    end)

    -- Efecto al eliminar enemigo
    EnemyService.EnemyDestroyed:Connect(function(id: string)
        -- Reproducir en el origen de la cámara o posición aproximada
        local cam = workspace.CurrentCamera
        if cam then
            self:_playSpatialSound(self._soundIDs.EnemyDeath, cam.CFrame.Position + (cam.CFrame.LookVector * 10), 0.25)
        end
    end)
end

Knit.CreateController(SoundFXController)
return SoundFXController