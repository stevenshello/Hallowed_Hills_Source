# HH Auto Parts Delivery

Drop-in QBCore auto parts delivery job for Hallowed Hills.

## What this build changes

This is now a **multi-depot** system.

Current depots:

### Paleto Auto Parts Depot
- NPC: `-193.2644, 6268.5571, 31.4893, 47.8147`
- Vehicle spawn: `-193.4777, 6280.1743, 31.4893, 343.2136`
- Route board focuses on Paleto, north coast, logging, sheriff/fleet, and north Blaine County service runs.

### Grapeseed / Sandy Auto Parts Depot
- NPC: `2511.3945, 4109.2051, 38.5756, 52.2911`
- Vehicle spawn: `2514.7217, 4120.1440, 38.5355, 152.4833`
- Route board focuses on Grapeseed farms, Sandy Shores, Alamo Sea, Harmony, Route 68, and rural fleet runs.

### Los Santos Auto Parts Depot
- NPC: `288.0966, -1725.7249, 29.3410, 210.7970`
- Vehicle spawn: `296.2025, -1733.0852, 28.9305, 313.3427`
- Route board focuses on Davis, Strawberry, La Mesa, Little Seoul, Mirror Park, city fleet garages, LSIA, docks, and industrial bulk work.

## Features

- Multiple depots through `Config.Depots`
- Each depot has its own NPC
- Each depot has its own map icon
- Depot icons share one pause-map legend entry by default: `HH Auto Parts Delivery`
- Each depot has its own vehicle spawn
- Each depot has its own route list
- qb-menu route board and vehicle selector
- Optional qb-target support
- E-key fallback that stays active even when qb-target is running
- Level 1-30 progression
- Balanced route pay and XP
- Unlockable delivery vehicles
- Bank payouts only
- Full fuel on spawned work vehicles
- Manual/player-style waypoint GPS by default
- Server-side route/drop/return validation
- Hireable drivers with 20-minute passive payouts
- Auto SQL table creation through oxmysql
- No `.github` junk

## Install

Drop the folder into your resources and ensure it after dependencies:

```cfg
ensure qb-core
ensure qb-menu
ensure oxmysql
ensure qb-target
ensure HH_auto_parts_delivery
```

`qb-target` is optional. E-key interaction is now always enabled by default, even when qb-target is running. You can disable either system in `config.lua` with `Config.EnableTarget` or `Config.EnableEKeyFallback`.


## Interaction troubleshooting

This build fixes the old issue where E only worked when `qb-target` was stopped. Now both can work at the same time.

Useful commands:

```txt
/apmenu     Opens the nearest depot menu if you are close enough
/autoparts  Same as /apmenu
/apdebug    Prints nearest depot distance, ped status, qb-target status, and E fallback status
```

If the NPC exists but E does nothing, run `/apdebug` while standing next to the NPC. If distance is higher than expected, raise `fallbackDistance` in that depot's NPC config.

## Adding more depots later

Open `config.lua`, find `Config.Depots`, and copy one full depot block.

Change these fields:

```lua
id = 'new_unique_depot_id',
label = 'New Depot Label',
menuHeader = '🟣 New Depot Label',
npc = {
    coords = vector4(x, y, z, heading),
    zOffset = 0.0,
    useGroundSnap = false,
},
vehicleSpawn = {
    coords = vector4(x, y, z, heading),
},
routes = {
    -- depot-specific route list here
}
```

Keep route IDs unique inside that depot. They do not have to be globally unique because the server now validates route IDs by depot ID.

## NPC height tuning

Automatic ground snapping is disabled by default because some Blaine County/MLO collision reports roof/prop Z values and makes peds float or sink.

Stand near the depot NPC you want to tune and use:

```txt
/apnpcup
/apnpcdown
/apnpcz
```

`/apnpcz` prints the current temporary offset. Put that value into the matching depot block:

```lua
npc = {
    coords = vector4(...),
    zOffset = -0.20,
}
```

More negative means lower. Positive means higher.

## Economy notes

Pay is route-based:

- Each delivery drop pays once.
- Returning the work vehicle pays the completion bonus.
- Level increases add a small payout multiplier.
- Longer/higher-level routes pay more.
- Hired drivers pay every 20 minutes while the player is online.

Tuning points are in `Config.Pay`, `Config.Leveling`, each route's pay fields, and `Config.Drivers`.

## Exterior drop patch
This build moves delivery markers to exterior parking/loading-zone coordinates for Paleto, Grapeseed/Sandy, and Los Santos depots. It also widens the delivery interaction and validation radius a little so players can park beside the loading area instead of needing to stand inside a doorway or building.

Debug command:
- `/apdropdebug` prints the current delivery label and coordinates if a stop ever needs tuning.
