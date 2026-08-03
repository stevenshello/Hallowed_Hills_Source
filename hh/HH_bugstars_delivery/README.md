# HH Bugstars Warehouse Delivery

Standalone Hallowed Hills Bugstars delivery job for QBCore.

## What it does

- Adds a Bugstars warehouse job at:
  - NPC: `121.8589, -3104.3879, 6.0002, 306.1819`
  - Van spawn: `137.6003, -3089.1404, 5.8963, 263.2796`
- Spawns a Bugstars Burrito van (`burrito2`) with full fuel.
- Uses `qb-target` when available.
- Has E-key fallback if `qb-target` is not running.
- Uses `qb-menu` for the menu.
- Uses normal player waypoint/GPS with purple route color.
- Levels from 1 to 30.
- Pays per stop and pays a route-completion bonus.
- Saves player level, XP, completed routes, and hired drivers by `citizenid`.
- Includes hireable drivers that generate money every 20 minutes.
- Driver earnings can be collected from the Bugstars menu.
- Server validates route progress, player distance, and van distance.

## Install

1. Drop the folder into your resources.
2. Keep the folder name:

```text
HH_bugstars_delivery
```

3. Add this to `server.cfg` after `qb-core`, `qb-menu`, `qb-target`, and `oxmysql`:

```text
ensure HH_bugstars_delivery
```

4. Optional: import `sql/hh_bugstars_delivery.sql` manually. The resource also tries to create the table on start if `oxmysql` is running.

## Config notes

Main settings live in `config.lua`.

Useful things to tune:

- `Config.RequiredJob`
  - `false` = everyone can use it.
  - Set to `'bugstars'` if you add a real QBCore job and want it job locked.

- `Config.Vehicle.model`
  - Default is `burrito2` for the Bugstars van.

- `Config.LevelTiers`
  - Controls level unlock ranges, number of stops, and pay per stop.

- `Config.HireableDrivers`
  - Controls driver unlock levels, hire costs, and 20-minute earnings.

- `Config.DeliveryPoints`
  - Add more exterior delivery locations here as the city grows.

## Commands

```text
/bugstars
```

Opens the Bugstars menu without using the NPC.

```text
/bugstarsreset
```

Admin-only reset command for the executing player.

## Dependencies

Required:

- `qb-core`

Recommended:

- `oxmysql`
- `qb-menu`
- `qb-target`
- Fuel script with a `SetFuel(vehicle, amount)` export, if you want fuel integration.

The script still sets native vehicle fuel to 100 even if no fuel export is found.


## Roof Spawn Fix
This build uses `Config.Spawn` to prevent the docks NPC/van from snapping onto warehouse rooftops. The ground search now starts close to the configured Z and rejects surfaces too far above the supplied coordinate.


## Van Spawn Fix Notes

This build no longer depends on `QBCore.Functions.IsSpawnPointClear`, because some qb-core builds do not include that helper. If that helper is missing, the script now uses a local native fallback instead of erroring before the van spawns.

Vehicle spawn also has its own safer spawn logic separate from the NPC roof-snap protection.
