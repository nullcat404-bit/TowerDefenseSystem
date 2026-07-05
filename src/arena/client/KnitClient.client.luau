--!strict
-- // Services
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- // Packages
local Knit = require(ReplicatedStorage.Packages.Knit)

-- // Disable default Roblox Backpack UI
pcall(function()
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

-- // Recursively require all Controllers (UI, Gameplay, etc.)
local controllersFolder = script.Parent:FindFirstChild("Controllers")
if controllersFolder then
    for _, controller in ipairs(controllersFolder:GetDescendants()) do
        if controller:IsA("ModuleScript") then
            require(controller)
        end
    end
end

-- // Start Knit Framework
Knit.Start():andThen(function()
    print("[Client] Knit Framework started successfully.")
end):catch(function(err)
    warn("[Client] Failed to start Knit:", err)
end)