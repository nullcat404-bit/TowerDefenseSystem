--!strict
-- // Services
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Recursively require all Services (Economy, Gameplay, etc.)
local servicesFolder = script.Parent:FindFirstChild("Services")
if servicesFolder then
    for _, service in ipairs(servicesFolder:GetDescendants()) do
        if service:IsA("ModuleScript") then
            require(service)
        end
    end
end

-- // Start Knit Framework
Knit.Start():andThen(function()
    print("[Server] Knit Framework started successfully.")
end):catch(function(err)
    warn("[Server] Failed to start Knit:", err)
end)