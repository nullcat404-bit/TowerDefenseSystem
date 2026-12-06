--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Knit = require(ReplicatedStorage.Packages.Knit)

-- Cada archivo .spec devuelve una función que ejecuta sus pruebas y regresa aprobadas y fallidas.
type SpecRunner = () -> (number, number)

local TestRunnerService = Knit.CreateService {
    Name = "TestRunnerService",
    Client = {},
}

function TestRunnerService:RunAllTests()
    if not RunService:IsStudio() then return end

    print("\n==================================================")
    print(" 🛠️  EJECUTANDO SUITE DE PRUEBAS UNITARIAS (QA)  🛠️ ")
    print("==================================================")

    local classesFolder = ReplicatedStorage:FindFirstChild("Classes")
    if not classesFolder then return end

    local totalPassed = 0
    local totalFailed = 0

    for _, specModule in ipairs(classesFolder:GetChildren()) do
        if specModule:IsA("ModuleScript") and specModule.Name:match("%.spec$") then
            local runSpec = require(specModule) :: SpecRunner
            if type(runSpec) == "function" then
                local pass, fail = runSpec()
                totalPassed += (pass or 0)
                totalFailed += (fail or 0)
            end
        end
    end

    print("\n--------------------------------------------------")
    if totalFailed == 0 then
        print(string.format(" 🟢 RESULTADO GLOBAL: %d PRUEBAS APROBADAS (0 Fallos)", totalPassed))
    else
        warn(string.format(" 🔴 RESULTADO GLOBAL: %d Aprobadas | %d FALLIDAS", totalPassed, totalFailed))
    end
    print("==================================================\n")
end

function TestRunnerService:KnitStart()
    -- Ejecución automática en entorno Studio tras montar los servicios
    task.defer(function()
        self:RunAllTests()
    end)
end

return TestRunnerService