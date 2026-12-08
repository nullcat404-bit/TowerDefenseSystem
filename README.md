# Tower Defense System

A tower defense for Roblox split into a lobby place and an arena place.

<!-- TODO: add a GIF or video here -->

## Features

- Lobby with matchmaking: reserves an arena server and teleports the player.
- Arena with waves (10 per match), enemies, towers and projectiles.
- Tower placement, shop, tower inspector and game over screens.
- Object pooling for projectile effects (`ObjectPool` class).
- Spec tests for the `Tower` and `Enemy` classes, run by an in-game test runner.
- Data saved with ProfileStore in both places.

## Structure

```
src/
  lobby/    MatchmakingService, DataService, LobbyUIController
  arena/    WaveService, EnemyService, TowerService, EconomyService, UI controllers
  shared/   Tower, Enemy, ObjectPool, GameConfig (+ .spec tests)
```

## Tech

- Luau with `--!strict` type checking
- [Knit](https://github.com/Sleitnick/Knit) services and controllers
- [ProfileStore](https://github.com/MadStudioRoblox/ProfileStore) for player data
- [Rojo](https://rojo.space) and [Wally](https://wally.run) for the project and packages

## Running it

You need [Rokit](https://github.com/rojo-rbx/rokit) to install the toolchain (Rojo and Wally).

```bash
rokit install
wally install
rojo build lobby.project.json -o Lobby.rbxl
rojo build arena.project.json -o Arena.rbxl
```

Publish both places in the same experience and set the arena place ID used by `MatchmakingService`.
