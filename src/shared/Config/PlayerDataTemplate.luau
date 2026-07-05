--!strict
export type PlayerData = {
    Coins: number,
    Level: number,
    UnlockedTowers: {string},
    EquippedTowers: {string},
}

local PlayerDataTemplate: PlayerData = {
    Coins = 600,
    Level = 1,
    UnlockedTowers = {"Archer"},
    EquippedTowers = {"Archer"},
}

return PlayerDataTemplate