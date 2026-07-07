--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")
local Knit = require(ReplicatedStorage.Packages.Knit)

local AssetBuilderService = Knit.CreateService {
    Name = "AssetBuilderService",
    Client = {},
}

function AssetBuilderService:_setupPhysicsGroups()
    pcall(function() PhysicsService:RegisterCollisionGroup("Enemy") end)
    PhysicsService:CollisionGroupSetCollidable("Enemy", "Default", false)
    PhysicsService:CollisionGroupSetCollidable("Enemy", "Enemy", false)
end

function AssetBuilderService:_sanitizeTowerTemplate(model: Model)
    for _, key in ipairs({"Archer", "Mage", "Cannon", "Frost", "Farm"}) do
        if model.Name:match(key) then model.Name = key break end
    end

    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") then
            desc:Destroy()
        end
    end

    local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") :: BasePart?
    local hasHumanoid = model:FindFirstChildWhichIsA("Humanoid") ~= nil

    if root then 
        model.PrimaryPart = root 
    end

    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("BasePart") then
            desc.CanCollide = false
            desc.Massless = true
            
            if hasHumanoid then
                -- ENFOQUE NATIVO: Solo anclamos la raíz. 
                -- Al dejar los brazos y cabeza libres, el Humanoid acomodará el sombrero 
                -- y equipará el Tool (Varita/Arco) usando las configuraciones nativas de Studio.
                if desc == root then
                    desc.Anchored = true
                else
                    desc.Anchored = false
                end
            else
                -- Estructuras inanimadas (como el Cannon) se anclan por completo
                desc.Anchored = true
            end
        elseif desc:IsA("Humanoid") then
            desc.PlatformStand = true
            desc.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
        end
    end
end

function AssetBuilderService:_sanitizeEnemyTemplate(model: Model)
    for _, desc in ipairs(model:GetDescendants()) do
        if desc:IsA("Script") or desc:IsA("LocalScript") or desc:IsA("ModuleScript") or desc:IsA("BodyForce") then desc:Destroy()
        elseif desc:IsA("BasePart") then desc.Anchored = true; desc.CanCollide = false; desc.CollisionGroup = "Enemy" end
    end
end

function AssetBuilderService:_buildCleanMap(name: string, points: {Vector3}): Model
    local mapModel = Instance.new("Model"); mapModel.Name = name
    local roadFolder = Instance.new("Folder", mapModel); roadFolder.Name = "RoadVisuals"
    local roadWidth, roadHeight = 7.0, 0.08

    for i, pt in ipairs(points) do
        local joint = Instance.new("Part", roadFolder); joint.Name = "Joint_" .. i; joint.Shape = Enum.PartType.Cylinder; joint.Size = Vector3.new(roadHeight, roadWidth, roadWidth); joint.CFrame = CFrame.new(pt.X, roadHeight / 2, pt.Z) * CFrame.Angles(0, 0, math.pi / 2); joint.Color = Color3.fromRGB(170, 160, 140); joint.Material = Enum.Material.SmoothPlastic; joint.Anchored = true; joint.CanCollide = false
    end

    for i = 1, #points - 1 do
        local p1, p2 = Vector3.new(points[i].X, roadHeight / 2, points[i].Z), Vector3.new(points[i+1].X, roadHeight / 2, points[i+1].Z)
        local road = Instance.new("Part", roadFolder); road.Name = "Segment_" .. i; road.Size = Vector3.new(roadWidth, roadHeight, (p2 - p1).Magnitude); road.CFrame = CFrame.lookAt((p1 + p2) / 2, p2); road.Color = Color3.fromRGB(170, 160, 140); road.Material = Enum.Material.SmoothPlastic; road.Anchored = true; road.CanCollide = false
    end

    local startPos, firstDir = points[1], (points[2] - points[1]).Unit
    local caveModel = Instance.new("Model", mapModel); caveModel.Name = "SpawnCave"
    local caveTunnel = Instance.new("Part", caveModel); caveTunnel.Size = Vector3.new(roadWidth + 3, 8, 10); caveTunnel.CFrame = CFrame.lookAt(startPos + Vector3.new(0, 4, 0) - (firstDir * 4), startPos + Vector3.new(0, 4, 0) + firstDir); caveTunnel.Color = Color3.fromRGB(45, 45, 50); caveTunnel.Material = Enum.Material.Slate; caveTunnel.Anchored = true

    local endPos = points[#points]
    local houseModel = Instance.new("Model", mapModel); houseModel.Name = "DaveHouse"
    local mainBox = Instance.new("Part", houseModel); mainBox.Name = "MainWalls"; mainBox.Size = Vector3.new(14, 10, 14); mainBox.Position = Vector3.new(endPos.X, 5, endPos.Z); mainBox.Color = Color3.fromRGB(255, 245, 210); mainBox.Material = Enum.Material.SmoothPlastic; mainBox.Anchored = true
    local flatRoof = Instance.new("Part", houseModel); flatRoof.Name = "FlatRoof"; flatRoof.Size = Vector3.new(15, 1, 15); flatRoof.Position = Vector3.new(endPos.X, 10.5, endPos.Z); flatRoof.Color = Color3.fromRGB(180, 130, 110); flatRoof.Material = Enum.Material.SmoothPlastic; flatRoof.Anchored = true
    
    local lastDir = (points[#points] - points[#points - 1]).Unit
    local garageDoor = Instance.new("Part", houseModel); garageDoor.Name = "GarageDoor"; garageDoor.Size = Vector3.new(8, 7, 0.4); garageDoor.CFrame = CFrame.lookAt(Vector3.new(endPos.X, 3.5, endPos.Z) - (lastDir * 7), Vector3.new(endPos.X, 3.5, endPos.Z) - (lastDir * 14)); garageDoor.Color = Color3.fromRGB(170, 215, 230); garageDoor.Material = Enum.Material.SmoothPlastic; garageDoor.Anchored = true
    mapModel.PrimaryPart = mainBox

    local wpFolder = Instance.new("Folder", mapModel); wpFolder.Name = "Waypoints"
    for idx, pos in ipairs(points) do
        local wp = Instance.new("Part", wpFolder); wp.Name = tostring(idx); wp.Size = Vector3.new(2, 2, 2); wp.Position = Vector3.new(pos.X, roadHeight, pos.Z); wp.Anchored = true; wp.CanCollide = false; wp.Transparency = 1
    end
    return mapModel
end

function AssetBuilderService:KnitInit()
    self:_setupPhysicsGroups()
    local serverAssets = ServerStorage:FindFirstChild("Assets") or Instance.new("Folder", ServerStorage); serverAssets.Name = "Assets"
    local mapsFolder = serverAssets:FindFirstChild("Maps") or Instance.new("Folder", serverAssets); mapsFolder.Name = "Maps"

    local towers = ReplicatedStorage.Assets.Models.Towers
    for _, towerModel in ipairs(towers:GetChildren()) do
        if towerModel:IsA("Model") then self:_sanitizeTowerTemplate(towerModel) end
    end

    local enemies = ReplicatedStorage.Assets.Models.Enemies
    for _, enemyModel in ipairs(enemies:GetChildren()) do
        if enemyModel:IsA("Model") then self:_sanitizeEnemyTemplate(enemyModel) end
    end

    if not mapsFolder:FindFirstChild("Map1") then
        local p1 = {Vector3.new(-70,0,-50), Vector3.new(-70,0,-10), Vector3.new(-25,0,-10), Vector3.new(-25,0,-45), Vector3.new(20,0,-45), Vector3.new(20,0,35), Vector3.new(-40,0,35), Vector3.new(-40,0,65), Vector3.new(65,0,65), Vector3.new(65,0,0)}
        self:_buildCleanMap("Map1", p1).Parent = mapsFolder
    end
end

return AssetBuilderService