# hh_warehouses

Hallowed Hills rebuild of the advanced warehouse/storage script.

This version is cleaned for HH/QBCore use and removes the old mixed `ox_inventory` / `qb-inventory` confusion. Default inventory mode is `qb-inventory`.

## Resource name

Keep the folder name exactly:

```text
hh_warehouses
```

Then add this to `server.cfg`:

```cfg
ensure hh_warehouses
```

## Required resources

Start these before `hh_warehouses`:

```cfg
ensure oxmysql
ensure ox_lib
ensure ox_target
ensure qb-core
ensure qb-inventory
ensure hh_warehouses
```

## What changed from the uploaded version

- Renamed/rebuilt as `hh_warehouses`.
- Replaced old `am_storages` event/callback names with `hh_warehouses` names.
- Uses `oxmysql` instead of `mysql-async`.
- Keeps `qb-inventory` as the default stash system.
- Keeps `ox_lib` menus/notifications.
- Keeps `ox_target` NPC/crate/exit/management targeting.
- Adds fallback E-key interaction if target is disabled in config.
- Removes console/F8 stash debug spam.
- Adds server-side stash access checks.
- Adds server-side upgrade/sell/buy money checks.
- Adds cleaner ownership/guest access validation.
- Rebalances warehouse buy/upgrade/sell prices.
- Rebalances stash slots and weights by level.
- Fixes level 10 management coordinate from `vector3` to `vector4`.
- Adds HH purple blip/menu/theme language.
- Adds safer resource stop cleanup for routing buckets and parked vehicles.

## Database

The script auto-creates this table on start:

```sql
hh_warehouses
```

A manual SQL copy is also included:

```text
sql/hh_warehouses.sql
```

This rebuild does **not** automatically migrate old `am_storages` ownership data. That is intentional so bad/test data does not get dragged into HH by accident.

## Economy defaults

Purchase price starts at `$25,000`.

Upgrade costs scale from `$35,000` up to `$425,000`.

Level 10 gives:

- 6 storage crates
- 100 slots each
- 1,500,000 weight each
- vehicle bay access

Tune everything in:

```text
shared/config.lua
```

## Vehicle parking

Vehicle parking unlocks at level 4 by default.

Players must enter through the parking zone while driving. Shared guests cannot enter with vehicles.

If a vehicle is parked inside, the owner must remove it before upgrading or selling.

## Inventory mode

Default:

```lua
Config.Inventory = 'qb'
```

Optional experimental ox mode exists:

```lua
Config.Inventory = 'ox'
```

But this package is built for your current QBCore/qb-inventory setup.

## Exports

```lua
exports['hh_warehouses']:IsPlayerInside()
exports['hh_warehouses']:isPlayerInside()
exports['hh_warehouses']:OpenWarehouseMenu()
```

## Notes

The original uploaded resource was GPL-3.0. This rebuilt resource includes the GPL license file.


## NPC troubleshooting

Default warehouse NPC:

```lua
vector4(1184.92, -3108.2, 5.04, 6.32)
```

If the NPC does not show after starting the resource:

```text
/hhwhnpc
```

This respawns the broker ped.

```text
/hhwhnpctp
```

This teleports you to the configured broker location.

If the ped is still clipped or floating, adjust this in `shared/config.lua`:

```lua
Config.NPC.spawnZOffset = 0.0
```

Try `0.5` if the ped is sunk, or `-0.5` if the ped is floating.
