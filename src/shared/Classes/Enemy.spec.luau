--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local EnemyClass = require(ReplicatedStorage.Classes.Enemy)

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

    print("\n--- INICIANDO AUDITORÍA: EnemyClass ---")

    -- Prueba 1: Inicialización y vida
    local enemy = EnemyClass.new("enemy-guid-1", "Zombie", 100, 10, 25, 5)
    assertTest(enemy.CurrentHealth == 100 and enemy.IsDead == false, "Inicialización de estado vital")

    -- Prueba 2: Recepción de daño simple
    local killed = enemy:TakeDamage(40)
    assertTest(killed == false and enemy.CurrentHealth == 60, "Daño parcial restado correctamente")

    -- Prueba 3: Daño letal y anclaje a 0 HP
    killed = enemy:TakeDamage(100)
    assertTest(killed == true and enemy.CurrentHealth == 0 and enemy.IsDead == true, "Daño letal fija HP en 0 y activa IsDead")

    -- Prueba 4: Mecánica de ralentización (Slow Modifiers)
    local runner = EnemyClass.new("enemy-guid-2", "FastZombie", 100, 20, 15, 5)
    runner:ApplySlow("frost-tower-1", 0.5, 3.0, 10.0) -- 50% slow hasta T=13.0
    assertTest(runner:GetEffectiveSpeed(11.0) == 10.0, "Velocidad reducida al 50% durante efecto activo")
    assertTest(runner:GetEffectiveSpeed(14.0) == 20.0, "Velocidad restaurada al 100% tras expirar temporizador")

    return passedCount, failedCount
end