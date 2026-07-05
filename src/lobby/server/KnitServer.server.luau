--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)

local servicesFolder = script.Parent:FindFirstChild("Services")
if servicesFolder then
    for _, service in ipairs(servicesFolder:GetDescendants()) do
        if service:IsA("ModuleScript") then require(service) end
    end
end

Knit.Start():andThen(function()
    print("[LOBBY Server] Knit Framework montado.")
end):catch(warn)