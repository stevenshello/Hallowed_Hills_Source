# HH Car Sales

A Hallowed Hills/QBCore car sales NPC that sells only original GTA/FiveM vehicles listed in `config.lua`, plus an owned vehicle spawn menu through the same NPC.

## Features

- NPC at: `-33.4726, -1103.6573, 26.4223, 82.5916`
- Purchased/owned vehicle spawn at: `-51.8525, -1111.2114, 26.4358, 73.9385`
- Uses `qb-menu`
- Uses `qb-target` when available
- Falls back to E-key interaction if target is stopped/missing
- Main menu now has:
  - `Buy Vehicles`
  - `Spawn Owned Vehicle`
- Server-side model whitelist so custom/import vehicles cannot be purchased
- Owned vehicle spawn menu validates ownership server-side by citizenid + plate
- Optional vanilla-only owned spawn menu with `Config.OwnedMenuVanillaOnly = true`
- Optional stored-only spawning with `Config.OwnedSpawnOnlyStored = true`
- Inserts purchased vehicles into `player_vehicles`
- Auto-detects common `player_vehicles` columns for compatibility
- Spawns purchased/owned vehicles and gives keys
- HH branding
- Prices rebalanced for the current HH job economy
- Money display uses comma formatting in the menu and server notices

## Install

1. Drop the folder into your resources folder:

```txt
resources/[hh]/HH_car_sales
```

2. Add this to `server.cfg` after qb-core, qb-menu, oxmysql, and qb-target if you use target:

```cfg
ensure HH_car_sales
```

3. Make sure your server has:

```cfg
ensure oxmysql
ensure qb-core
ensure qb-menu
ensure qb-target
```

`qb-target` is optional. The script has E-key fallback.

## Owned Vehicle Spawn Menu

The NPC now works like a small dealership garage.

When a player selects `Spawn Owned Vehicle`, the server checks `player_vehicles` for vehicles owned by that player's `citizenid`. It will not spawn a random plate just because the client asked for it.

Important config:

```lua
Config.OwnedVehicleMenu = true
Config.OwnedSpawn = vector4(-51.8525, -1111.2114, 26.4358, 73.9385)
Config.OwnedSpawnRadius = 4.0
Config.SpawnOwnedIntoVehicle = true
Config.OwnedMenuVanillaOnly = true
Config.OwnedSpawnOnlyStored = true
Config.VehicleStateInGarage = 1
Config.VehicleStateOut = 0
```

Recommended defaults:

- Keep `Config.OwnedMenuVanillaOnly = true` if this NPC should only deal with original GTA/FiveM vehicles.
- Keep `Config.OwnedSpawnOnlyStored = true` to prevent easy duplicate spawning.
- Common QBCore garage state is `1 = stored` and `0 = out`.

If your garage script uses different vehicle states, change:

```lua
Config.VehicleStateInGarage = 1
Config.VehicleStateOut = 0
```

## Custom vehicle blocking

The sale side only allows models listed in `Config.Categories`. If a player or exploiter triggers the purchase event with a custom/import model, the purchase is rejected and logged.

Owned spawn also defaults to vanilla-only through:

```lua
Config.OwnedMenuVanillaOnly = true
```

Set it to `false` only if you intentionally want this NPC to spawn custom/import vehicles that the player already owns.

## Economy Balance

Prices were rebalanced around a medium RP economy:

- Starter beaters/compacts: roughly `$8,000 - $28,000`
- Normal sedans: roughly `$15,000 - $58,000`
- SUVs/work vehicles: roughly `$42,000 - $95,000`
- Muscle cars: roughly `$43,000 - $105,000`
- Sports cars: roughly `$65,000 - $225,000`
- Motorcycles: roughly `$8,000 - $65,000`

The idea is simple: a basic vehicle should be reachable after a few jobs, useful trucks/SUVs should feel like a real purchase, and sports cars should stay something players work toward.

## Main tuning

```lua
Config.NPC.coords = vector4(-33.4726, -1103.6573, 26.4223, 82.5916)
Config.PurchaseSpawn = vector4(-51.8525, -1111.2114, 26.4358, 73.9385)
Config.PaymentAccount = 'bank'
Config.DefaultGarage = 'pillboxgarage'
Config.FuelResource = 'LegacyFuel'
```

If your fuel resource is different, set:

```lua
Config.FuelResource = false
```

or one of:

```lua
'LegacyFuel'
'cdn-fuel'
'ps-fuel'
'ox_fuel'
```

## Notes

- This is designed for QBCore schemas, but it tries to auto-detect columns in `player_vehicles` so it does not explode on small schema differences.
- If purchased vehicles should start stored instead of spawning out, set `Config.DefaultState = 1` and turn off purchase spawning by setting `Config.SpawnIntoVehicle = false`.
- If `Spawn Owned Vehicle` shows nothing, check that the vehicle is stored in the garage and that its model is listed in `Config.Categories` when `Config.OwnedMenuVanillaOnly = true`.
