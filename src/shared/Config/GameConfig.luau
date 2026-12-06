--!strict
export type TowerStats = {
    Name: string,
    Cost: number,
    Range: number,
    Damage: number,
    FireRate: number,
    UpgradeCost: number,
    DamageMultiplier: number,
    RangeMultiplier: number,
    SplashRadius: number?,
    SlowMultiplier: number?,
    SlowDuration: number?,
    Income: number?,
}

export type EnemyStats = {
    Name: string,
    Health: number,
    Speed: number,
    Reward: number,
    Damage: number,
}

local GameConfig: {
    StartingCash: number,
    BaseHealth: number,
    Towers: { [string]: TowerStats },
    Enemies: { [string]: EnemyStats },
} = {
    StartingCash = 650,
    BaseHealth = 100,
    
    Towers = {
        Archer = {
            Name = "Archer",
            Cost = 150,
            Range = 16,
            Damage = 15,
            FireRate = 1.2,
            UpgradeCost = 120,
            DamageMultiplier = 1.5,
            RangeMultiplier = 1.15,
        },
        Mage = {
            Name = "Mage",
            Cost = 275,
            Range = 12,
            Damage = 45,
            FireRate = 0.6,
            UpgradeCost = 200,
            DamageMultiplier = 1.8,
            RangeMultiplier = 1.2,
        },
        Cannon = {
            Name = "Cannon (AoE)",
            Cost = 400,
            Range = 14,
            Damage = 30,
            FireRate = 0.45,
            SplashRadius = 8.5,
            UpgradeCost = 350,
            DamageMultiplier = 1.6,
            RangeMultiplier = 1.1,
        },
        Frost = {
            Name = "Frost (Slow)",
            Cost = 325,
            Range = 13,
            Damage = 8,
            FireRate = 1.0,
            SlowMultiplier = 0.5, -- Reduce velocidad al 50%
            SlowDuration = 2.5,
            UpgradeCost = 250,
            DamageMultiplier = 1.4,
            RangeMultiplier = 1.2,
        },
        Farm = {
            Name = "Eco Farm",
            Cost = 300,
            Range = 0,
            Damage = 0,
            FireRate = 0,
            Income = 75, -- Dinero extra por oleada terminada
            UpgradeCost = 300,
            DamageMultiplier = 1.0,
            RangeMultiplier = 1.0,
        },
    },

    Enemies = {
        Zombie = {Name = "Zombie", Health = 45, Speed = 8, Reward = 15, Damage = 5},
        Skeleton = {Name = "Skeleton", Health = 35, Speed = 13, Reward = 20, Damage = 5},
        Ghost = {Name = "Ghost", Health = 90, Speed = 10, Reward = 35, Damage = 10},
        Zombie2 = {Name = "Mutated Zombie", Health = 400, Speed = 5.5, Reward = 150, Damage = 25},
    },
}

return table.freeze(GameConfig)
