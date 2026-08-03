# HH_fuel — Hallowed Hills Fuel Economy

Standalone QBCore fuel resource with player-owned gas stations, real pump stock, tanker supply runs, diesel/electric support, longer-lasting vehicle fuel, a 15% low-fuel warning, and LegacyFuel-style exports.

## Required resources

- `qb-core`
- `oxmysql`
- `progressbar` used by QBCore

## Optional integrations

- `ox_inventory` for jerry cans (`Config.Inventory = 'ox_inventory'` by default)
- `qb-target` for third-eye pump interactions; E/G fallback works without it

## Install

1. Put the folder in your server resources as `HH_fuel`.
2. Remove or disable `qb-fuel`/other active fuel resources so only one script manages vehicle fuel.
3. Add below your core/database/inventory entries:

```cfg
ensure oxmysql
ensure qb-core
ensure ox_inventory
ensure qb-target
ensure HH_fuel
```

The resource creates its database tables and seeds all configured stations automatically on first start. The SQL file is included for manual installations or backup reference.

## Controls

- `E` at a pump/charger: fuel or charge the nearby vehicle.
- `G` at a pump/charger: open gas station property/owner management.
- Delivery route prompts use `E` at the fuel terminal and the owned station destination.

## Owned station loop

- Unowned stations remain city-supplied and do not strand players.
- Buying a station gives the owner starter inventory configured in `Config.Ownership.startingStock`.
- Customer fuel purchases remove litres from owned stock and deposit revenue to the station balance.
- Owner changes pump prices within configured min/max limits and withdraws profit to bank.
- Gasoline/diesel stock is replenished by a physical tanker run started through the owner dashboard.
- Electric stock is replenished as a utility supply purchase rather than a tanker delivery.

## Compatibility exports

This resource provides `LegacyFuel` compatibility and exports:

```lua
exports['HH_fuel']:GetFuel(vehicle)
exports['HH_fuel']:SetFuel(vehicle, amount)
```

Existing scripts configured for `LegacyFuel` should be tested after removing your prior fuel resource. Direct calls to `exports['qb-fuel']` must be changed to `exports['HH_fuel']` or `exports['LegacyFuel']`.

## Important configuration notes

- For ox_inventory, the default jerry-can item is `WEAPON_PETROLCAN`. Change it in `Config.JerryCan.item` if your item table uses another name.
- The tanker depot coordinates are in `Config.Delivery`; tune them if the spawn location conflicts with your map/MLO.
- Pump management currently uses the pump interaction itself; you can later move ownership access to cashiers/NPCs without changing the database.
- Prices, capacities, starter stock, diesel vehicles, electric vehicles, and blips are all in `config.lua`.
- `Config.VehicleFuelBurnMultiplier = 0.01` provides an extra-long fuel tune; `Config.LowFuel.threshold = 15.0` controls the low-fuel warning point.

## Admin command

```text
/hhresetstation gas_station_1
```

Resets the listed station owner and returns its tanks to starter stock. Requires QBCore admin permissions.

## v1.0.4 Extra-Long Fuel Tune

- Disables FiveM native fuel consumption so it cannot double-drain fuel alongside HH_fuel's manual system.
- Keeps native fuel consumption disabled and lowers HH manual burn to `Config.VehicleFuelBurnMultiplier = 0.01`, approximately 3x longer than v1.0.3.
- Keeps the low-fuel warning at 15% with reset after refueling above 20%.
- `Config.FuelConsumptionTickMs` is included for diagnostics, but the default 1000 ms should remain unless rates are retuned.

If fuel still drops rapidly after this version is installed, another started fuel resource is writing fuel levels. Remove/stop old `qb-fuel`, `LegacyFuel`, or any other resource that calls `SetVehicleFuelLevel` or enables native fuel consumption.

