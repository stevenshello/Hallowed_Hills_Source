# HH Trucker Tycoon - Leveling + Drivers Build

Drop-in resource name:

```txt
HH_trucker_tycoon
```

## Install

Put the folder here:

```txt
resources/[hh]/HH_trucker_tycoon
```

Add/keep this in `server.cfg`:

```cfg
ensure qb-core
ensure qb-menu
ensure qb-target
ensure HH_trucker_tycoon
```

`qb-target` is optional. If it is missing or stopped, the dispatcher ped falls back to `[E]` interaction.

## What this build adds

- Trucking XP and levels
- Level-locked jobs
- Level-locked trucks
- Level-locked trailers
- Hireable company drivers
- Driver delivery payout bonuses
- Driver passive earnings bank
- Collect driver earnings menu
- QBCore metadata persistence, no extra SQL table required
- Road-side truck spawn
- Trailer spawns behind truck with temporary no-collision attach
- Manual GTA waypoint using `SetNewWaypoint()`
- No yellow `SetBlipRoute()` job GPS
- Dispatcher ped kept at the last working LS Docks location

## Commands

```txt
/hhtrucker
/canceltrucker
```

## Progress storage

This build stores progression in QBCore player metadata:

```lua
metadata.hhtrucker
```

Stored data includes:

```lua
xp
level
jobsCompleted
hiredDrivers
driverBank
driverLastTick
```

## Tuning progression

Open:

```txt
HH_trucker_tycoon/shared/config.lua
```

Important sections:

```lua
Config.Progression.levels
Config.Jobs
Config.Trucks
Config.Trailers
Config.CompanyDrivers
```

Each job can have:

```lua
minLevel = 3,
xp = 310,
pay = { min = 3600, max = 4000 }
```

Each truck/trailer can have:

```lua
minLevel = 5
```

Each driver can have:

```lua
minLevel = 4,
cost = 7500,
payoutBonus = 0.05,
passivePerInterval = 750 -- banks every Config.CompanyDrivers.intervalMinutes
```

## Spawn notes

Truck spawn origins are in:

```lua
Config.Spawn.truckSpawns
```

The script tries to snap these to nearby road nodes. Trailers spawn behind the selected truck by default to avoid building/interior explosions.

## GPS notes

This build intentionally does not call:

```lua
SetBlipRoute(...)
```

It calls:

```lua
SetNewWaypoint(x, y)
```

That makes the route behave like a normal player map waypoint.

## v4.1 - Mule Removed

- Removed the Mule Box Truck from Config.Trucks because it was failing to spawn on this server setup.
- Updated starter box jobs so they only allow Boxville.
- No job currently requires the Mule model.

## v4.2 ped ground fix

The dispatcher ped no longer spawns at `coords.z - 1.0`. The client now resolves the real ground Z at the HQ location, applies `Config.Ped.zOffset`, places the entity on the ground, then freezes it. If your custom map still places the ped low/high, tune:

```lua
Config.Ped.zOffset = 0.08
Config.Ped.fallbackZOffset = 0.35
```



## v4.3 Ped Lock / Third-Eye Fix

This version reverts the dynamic ped ground-placement logic that could break qb-target and let the dispatcher wander.

- Dispatcher uses fixed configured coords plus `Config.Ped.zOffset`.
- No `PlaceEntityOnGroundProperly()` on the dispatcher.
- Ped is mission entity, frozen, invincible, non-ragdoll, and blocking events.
- qb-target registration happens after the ped is locked.

If the ped is still slightly low/high, edit:

```lua
Config.Ped.zOffset = 0.18
```

Try `0.05`, `0.15`, `0.25`, or `0.35`.

## v5.0 Multi-Stop Routes + Return Truck Requirement

This version changes the trucking loop:

1. Start route from dispatcher.
2. Complete every delivery stop in order.
3. After the final stop, a manual waypoint is set back to Hallowed Hills Trucker HQ.
4. Player must return the job truck, and trailer if used, to HQ before final payout/XP.
5. Truck/trailer are cleaned up only after the truck is returned or the job is cancelled.

New config section:

```lua
Config.ReturnToHQ = {
    enabled = true,
    label = 'Return Truck to Hallowed Hills HQ',
    coords = vector3(-386.45, -2794.80, 6.00),
    radius = 28.0,
    markerScale = vector3(8.0, 8.0, 1.2)
}
```

Jobs now support multiple stops:

```lua
destinations = {
    { label = 'Stop One', coords = vector3(x, y, z) },
    { label = 'Stop Two', coords = vector3(x, y, z) },
    { label = 'Stop Three', coords = vector3(x, y, z) }
}
```

`destination = vector3(...)` is still kept as the first stop for older compatibility.

## Payout tuning

This build is tuned so normal 3-stop routes pay around **$3,800** before hired-driver bonuses. Higher-level trailer, fuel, and heavy-haul routes pay more because they require better trucks/trailers and longer drives.

## v5.3 Balanced Better Pay + Better Hires

This version raises the whole trucking economy while keeping progression under control.

### Route pay / XP

```txt
City Box Delivery:          $4,400 - $5,200 | 240 XP
Airport Box Run:            $4,600 - $5,400 | 280 XP
Port Freight to Sandy:      $6,000 - $7,200 | 470 XP
Construction Flatbed Haul:  $6,500 - $8,000 | 560 XP
Airport Freight Transfer:   $5,600 - $6,800 | 520 XP
Fuel Run to Paleto:         $8,800 - $11,000 | 800 XP
Heavy Highway Contract:     $10,500 - $13,500 | 950 XP
```

Starter 3-stop routes now average around **$4.8k-$5k** before driver bonuses. The starter truck is now labeled **Boxville Utility** and uses the reliable `boxville` vehicle model. Trailer, fuel, and heavy-haul routes pay more because they require higher levels, better trucks, trailers, and longer driving.

### Company drivers

```txt
Rookie Driver:          $4,000 hire  | +3% route bonus  | $750 every 20 minutes
Professional Driver:   $12,000 hire | +6% route bonus  | $1,750 every 20 minutes
Veteran Driver:        $28,000 hire | +9% route bonus  | $3,000 every 20 minutes
Elite Contract Driver: $60,000 hire | +14% route bonus | $4,500 every 20 minutes
```

All hired drivers stack. With every driver hired, routes can receive up to a **+32% payout bonus** and passive driver income can reach **$10,000 every 20 minutes**, capped by `Config.Progression.driverPassiveMaxHours`. Driver money only banks after a full completed interval, so 19 minutes gives nothing yet, 20 minutes gives one interval, 40 minutes gives two intervals, etc.


## v5.4 changes

- Hired drivers now bank passive money in completed 20-minute intervals.
- Full fleet passive total is $10,000 every 20 minutes.
- Starter truck is now Boxville Utility using the reliable `boxville` model.

## v5.5 Level 30 Scaling Progression

This build expands trucking progression from level 10 to **level 30**.

### Progression curve

- Max trucking level is now 30.
- XP requirements scale from level 1 through level 30.
- Existing player metadata is still used: `metadata.hhtrucker`.
- Players who already had XP keep their XP and are recalculated into the new 30-level curve.

### Truck unlocks

```txt
Level 1:  Boxville Utility
Level 3:  Phantom Semi
Level 4:  Benson Box Truck
Level 7:  Hauler Semi
Level 8:  Pounder Commercial Truck
Level 11: Packer Semi
Level 16: Phantom Custom
Level 22: Hauler Custom
```

### Trailer unlocks

```txt
Level 3:  Freight Trailer
Level 5:  Utility Trailer
Level 8:  Flatbed Trailer
Level 12: Fuel Tanker
Level 18: Large Freight Trailer
Level 20: Premium Tanker
```

### Job pay now scales harder

```txt
Level 1  City Box Delivery:          $5,000 - $6,200
Level 2  Airport Box Run:            $5,600 - $7,000
Level 3  Starter Freight Loop:       $8,500 - $10,500
Level 4  East LS Benson Route:       $7,600 - $9,200
Level 7  Port Freight to Sandy:      $12,500 - $15,500
Level 8  Pounder Volume Route:       $10,400 - $12,800
Level 9  Construction Flatbed Haul:  $14,800 - $18,200
Level 11 Airport Freight Transfer:   $16,500 - $20,500
Level 12 Fuel Run to Paleto:         $18,800 - $23,800
Level 15 Heavy Highway Contract:     $22,500 - $28,500
Level 16 Custom Rig Regional Run:    $25,500 - $32,000
Level 20 Premium Tanker Contract:    $30,000 - $38,000
Level 22 Hauler Custom Long Haul:    $35,000 - $45,000
Level 25 Statewide Freight Boss:     $42,000 - $54,000
Level 30 Hallowed Legend Contract:   $55,000 - $72,000
```

All of those still require completing the full route and returning the truck to HQ before payout/XP.

### Driver scaling to level 30

Drivers now unlock across the level 30 curve and keep the 20-minute interval system.

```txt
Level 2  Rookie Driver:        $900 every 20 min   | +3% route bonus
Level 5  City Pro Driver:      $1,800 every 20 min | +5% route bonus
Level 9  Regional Driver:      $3,200 every 20 min | +7% route bonus
Level 13 Veteran Driver:       $5,000 every 20 min | +9% route bonus
Level 17 Contract Driver:      $7,000 every 20 min | +10% route bonus
Level 21 Elite Contract Driver:$9,500 every 20 min | +12% route bonus
Level 25 Fleet Captain:        $12,500 every 20 min| +14% route bonus
Level 29 Legend Operator:      $16,500 every 20 min| +16% route bonus
```

With all drivers hired, the fleet can bank **$56,400 every 20 minutes** and add up to **+76% route bonus** at end-game. That is high on purpose for level 30 trucking empire gameplay.
