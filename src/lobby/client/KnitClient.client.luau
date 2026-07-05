--!strict
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Knit = require(ReplicatedStorage.Packages.Knit)

pcall(function()
    StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

local controllersFolder = script.Parent:FindFirstChild("Controllers")
if controllersFolder then
    for _, controller in ipairs(controllersFolder:GetDescendants()) do
        if controller:IsA("ModuleScript") then require(controller) end
    end
end

Knit.Start():andThen(function()
    print("[LOBBY Client] Knit Framework montado.")
end):catch(warn)