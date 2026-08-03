# HH_towing

Hallowed Hills towing job rework.

## Current design

- Open access by default; no tow job restriction unless `Config.RequiredJob` is changed.
- NPC-started tow work.
- Starts players in the nearest-roadway tow vehicle.
- Level progression up to level 30.
- Early game starts with roadside/mechanic work using hook tow trucks, then repo calls unlock at level 3.
- Flatbed unlocks later.
- Only the flatbed can haul two vehicles.
- HH trailers strap bridge remains supported for flatbed loading.
- Hireable drivers remain available from the depot menu.

## Vehicle progression

- Level 1: Repo Tow Truck (`towtruck`) — single-car hook towing.
- Level 8: Wrecker Tow Truck (`towtruck2`) — single-car hook towing.
- Level 15: Flatbed (`flatbed`) — one or two vehicles; required for flatbed/two-car jobs.

## Difficulty progression

- Level 1: Roadside Breakdown
- Level 3: Repo Tow
- Level 7: Wreck + Mechanic Work
- Level 12: Heavy Single Recovery
- Level 15: Flatbed Recovery
- Level 20: Two-Car Crash Tow
- Level 25: Pileup Recovery
- Level 30: Elite Recovery

## Hook tow behavior

Hook-style trucks use `Config.AttachOffsets.towtruck` / `towtruck2` and spawn a visible hook prop attached to the towed vehicle using `Config.TowHook`.

If the hook prop model does not exist in your build, change:

```lua
Config.TowHook.Model = 'prop_rope_hook_01'
```

## Flatbed rule

The code enforces the HH rule in client and server logic:

- `towtruck` capacity = 1
- `towtruck2` capacity = 1
- `flatbed` capacity = 2

Two-car calls are marked `requiresFlatbed = true` and `requiredVehicles = 2`.
