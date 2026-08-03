# hh_civilian_jobs

Clean HH rebuild of `angelicxs-CivilianJobs` for QBCore.

## What changed

- Resource renamed to `hh_civilian_jobs`.
- QBCore-only rebuild. ESX/NH/OXLib branches removed.
- Uses `qb-menu` for menus.
- Uses `ox_target` if started, with fallback E-key interaction at every job boss.
- Server-side job sessions and payout validation.
- Server-side XP and level tracking through QBCore metadata.
- Level 1-30 progression.
- Hireable drivers with 20-minute passive payouts while the player is online.
- Bank payouts by default.
- Full fuel and keys on spawned vehicles.
- Clear spawn checks with fallback roadway spawn.
- Manual/player waypoint plus route blip for every objective.
- Vehicle return/cleanup flow.
- Cleanup on resource stop/player unload.
- HH purple marker/branding.







## Version 1.0.9 taxi return GPS + bus passenger patch

- Taxi fares now set GPS back to HH Taxi Service after the rider is dropped off.
- Bus stops now spawn visible passenger NPCs at the stop.
- Bus passengers board the assigned bus when the stop is completed.
- On later stops, onboard passengers can exit and wander away.
- Final bus stop unloads remaining passengers so the bus does not keep ghost riders.
- Added `Config.BusPassengers` tuning in `shared/config.lua`.
- Added `taxi = true` under `Config.ReturnGPSJobs`.

## Version 1.0.8 bus return GPS patch

- Bus routes now set GPS back to the bus depot after the final stop.
- This keeps the player in the bus and guides them back to the manager/return area, same as the trash return path.
- Added `bus = true` under `Config.ReturnGPSJobs`.

## Version 1.0.7 trash return GPS patch

- Trash routes now set GPS back to the HH Trash Management job location after the final pickup.
- This keeps the player in the trash truck and guides them back to the manager/return area instead of leaving them stranded at the last pickup.
- Added `Config.ReturnGPSAfterComplete` and `Config.ReturnGPSJobs` so other jobs can use this later if wanted.

## Version 1.0.5 lifeguard rescue variety patch

- Pier Rescue now randomly picks from 6 swimmer rescue locations instead of sending every run to the same spot.
- Deep Water Rescue now randomly picks from 4 offshore swimmer locations.
- The selected objective label updates to the picked area, such as `Rescue swimmer - Vespucci South`.
- The route keeps the same return point from v1.0.3.

## Version 1.0.4 route-complete/next-job patch

- Fixed notification spam after the final checkpoint completes.
- Final checkpoints now move the active client step past the end of the route, so auto-complete cannot repeatedly fire on the same marker.
- Added `Config.AllowStartAfterRouteComplete = true`.
- When a route is finished, choosing **Start Work** again clears the completed job/vehicle state and starts the next selected route.
- You no longer get stuck behind `This route is already complete. Return the vehicle.` when trying to continue working.

## Version 1.0.3 lifeguard return point patch

- Updated all lifeguard rescue swimmer return/drop-off checkpoints to `-1548.5458, -1285.8890, -0.1136, 112.8290`.
- This affects both Pier Rescue and Deep Water Rescue return steps.

## Version 1.0.2 checkpoint/cancel patch

- Added **Cancel Current Job** to the boss menu.
- `/hhjobcancel` still works.
- Added **X** cancel key while an active route is running.
- Vehicle-required objectives now use the assigned vehicle position when the player is inside it.
- Vehicle checkpoints can auto-complete when stopped inside the marker, so bus/taxi/cargo/forklift/garbage style stops do not force the player to get out.
- Scuba salvage still requires being in/near the water by design.

Tune these in `shared/config.lua`:

```lua
Config.AllowInVehicleCheckpoints = true
Config.AutoCompleteVehicleCheckpoints = true
Config.VehicleCheckpointDistance = 8.0
Config.VehicleCheckpointStopSpeed = 1.8
Config.Keys.cancelJob = 73 -- X
```

## Install

1. Drop the folder into your resources folder:

```text
resources/[hh]/hh_civilian_jobs
```

2. Add to `server.cfg` after dependencies:

```cfg
ensure qb-core
ensure qb-menu
ensure ox_target # optional but recommended
ensure hh_civilian_jobs
```

3. Restart the server or run:

```cfg
refresh
ensure hh_civilian_jobs
```

## Commands

```text
/hhjobs       - shows current HH civilian job level/XP
/hhjobcancel  - cancels active civilian job and cleans up vehicle/entities
/hhscuba      - toggles scuba gear client-side
```

If your server has an item named `diving_gear`, this resource also registers it as usable and toggles scuba gear.

## Jobs included

- Bus Driver
- Taxi Service
- Trash Management
- Dock Forklift
- Air Cargo
- Lifeguard Rescue
- Scuba Salvage


## Level 1 availability

Every enabled job now has at least one level 1 route and one level 1 vehicle option:

- Bus Driver: City Route 10 + City Bus
- Taxi Service: Downtown Starter Fare + Taxi Cab
- Trash Management: Grove Street Cleanup + Trashmaster
- Dock Forklift: Starter Pallet Run + Forklift
- Air Cargo: Starter Air Cargo + Frogger
- Lifeguard Rescue: Pier Rescue + Rescue Jet Ski
- Scuba Salvage: Marina Starter Salvage + Dinghy

Higher-paying routes and alternate vehicles still unlock through progression.

## Progression

Progress is saved in player metadata:

```lua
Player.PlayerData.metadata.hh_civilian_jobs
```

No SQL import is required.

## Economy notes

Payouts are defined in `shared/jobs.lua` per route:

```lua
payMin = 1100,
payMax = 1900,
xp = 65,
minLevel = 1,
```

Actual payout scales by player level using:

```lua
Config.Progression.LevelPayBonus
Config.Progression.MaxPayBonus
```

Driver payouts are configured in `shared/config.lua`:

```lua
Config.DriverPayoutIntervalMinutes = 20
Config.DriverGrades = { ... }
```

## Important tuning files

```text
shared/config.lua  - framework, target, pay account, progression, drivers, markers
shared/jobs.lua    - all job bosses, vehicles, spawns, routes, pay, XP, level locks
client/main.lua    - menus, NPCs, vehicle spawning, objectives, cleanup
server/main.lua    - job validation, payouts, XP, drivers, metadata
```

## Notes

This is a rebuild, not a direct patch. The old client-side payment system was intentionally removed because it trusted client-provided reward amounts.


## v1.0.6 Lifeguard water-only patch
- Pier Rescue and Deep Water Rescue swimmer variants were moved farther into the water.
- Swimmer rescue steps now have `waterOnly = true`.
- Added runtime water snapping with `GetWaterHeightNoWaves/GetWaterHeight` so if a configured rescue X/Y is slightly on sand, rocks, or the pier, the client searches nearby and moves the objective onto actual water.
- Tuning is in `shared/config.lua` under `Config.Lifeguard`.
