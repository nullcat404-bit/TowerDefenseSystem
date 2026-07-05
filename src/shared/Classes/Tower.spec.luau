--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TowerClass = require(ReplicatedStorage.Classes.Tower)

return function()
    local passedCount = 0
    local failedCount = 0

    local function assertTest(condition: boolean, testName: string)
        if condition then
            passedCount += 1
            print(string.format("  [✔] %s", testName))
        else
            failedCount += 1
            warn(string.format("  [✘] FALLÓ: %s", testName))
        end
    end

    print("\n--- INICIANDO AUDITORÍA: TowerClass ---")

    -- Prueba 1: Inicialización correcta
    local tower = TowerClass.new("test-guid-1", "Archer", CFrame.new(), 150, 16, 15, 1.2)
    assertTest(tower.Id == "test-guid-1" and tower.Level == 1 and tower.TotalSpent == 150, "Inicialización de propiedades base")

    -- Prueba 2: Cálculo de cadencia de tiro (FireRate)
    assertTest(tower:CanAttack(0) == true, "Permite primer ataque en T=0")
    tower:RegisterAttack(0)
    assertTest(tower:CanAttack(0.5) == false, "Bloquea ataque antes del enfriamiento (0.5s < 0.83s)")
    assertTest(tower:CanAttack(0.85) == true, "Permite ataque tras cumplir enfriamiento (1 / 1.2s)")

    -- Prueba 3: Escalado matemático al mejorar (Upgrade)
    tower:Upgrade(120, 1.5, 1.15)
    assertTest(tower.Level == 2 and tower.TotalSpent == 270, "Acumulación de costo total invertido")
    assertTest(tower.Damage == math.floor(15 * 1.5), "Multiplicador de daño aplicado correctamente")

    -- Prueba 4: Fórmula de reventa al 70%
    local expectedSell = math.floor(270 * 0.7)
    assertTest(tower:GetSellValue() == expectedSell, string.format("Valor de reventa exacto al 70%% (%d == %d)", tower:GetSellValue(), expectedSell))

    return passedCount, failedCount
end