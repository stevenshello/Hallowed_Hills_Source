# Hallowed Hills Freight Train Conductor v1.6.0

## New in v1.6.0

- Fuel-side/northbound jobs now spawn at the new Darnel Bros Fuel Branch Start coords: `664.4849, -888.0695, 22.4281, 358.0799`.
- Docks local still uses the original Darnel route start so it keeps facing the docks branch.
- Fuel, Davis Quartz, Sandy Utility, Paleto, and Rail Boss routes now start from the fuel-branch rail without moving the actual 9291 fuel station coords.

- Added rail controls / track switcher from the conductor menu.
- Added `/hhfreighttrack left` and `/hhfreighttrack right` to move the active train to a nearby parallel rail.
- Added `/hhfreightflip` to turn the active train around on the current rail.
- Added keyboard controls while driving: Left Arrow / Right Arrow switch tracks, H flips direction.
- Track switching is speed-limited and cooldown-protected so players cannot spam-delete/respawn the whole consist.

## Previously in v1.5.8

- Rebalanced conductor pay upward to match the other HH hauling jobs.
- Active contract pay now uses a +4% per-level bonus.
- Hired driver auto-pay was boosted while keeping the 20-minute no-database online payout system.
- Hire costs were adjusted with the higher payouts so drivers still feel like progression instead of free money after one lap.

## Previously in v1.5.7

- Route start facing now respects `startFaceStationIndex`, `startSpawn.spawnForward`, and `startSpawn.autoFaceHeadingOffset` instead of forcing every route to use the first stop.
- Station coordinates were not moved.
- 9291 Fuel Turnaround now skips the tiny Darnel outbound micro-stop at job start, so station assist does not slow immediately after spawning.

## Previously in v1.5.6

- Job trains now auto-face the next stop when spawning at Darnel Bros.
- Turnaround respawns now also face the next route stop instead of relying only on hardcoded 180-degree flips.
- Removed the hardcoded Darnel start flip so the Docks run no longer starts backwards.

## Previously in v1.5.5

- Resource/package renamed to `hh_freight_train_conductor` for cleaner server.cfg naming.
- Manual train speed holds after you let go of W. Tap/hold W to build speed, then cruise until you brake, station assist takes over, or you emergency stop.
- Station assist is tightened so it starts slowing closer to the stop instead of braking way too early.
- Auto-service cooldown spam is patched; close stops like 9291 fuel will show a small crew reset timer instead of flooding red notifications.
- Conductor jobs now always spawn the starting train at Darnel Bros Station Route End / Start by default.
- Fuel station, quarry, and other station coordinates were not moved.
- Darnel job-start spawn has a flip option in config so the train starts pointed the correct way for outbound contracts.

## Previously in v1.5.3

- Turnaround contracts now flip the train at terminal stops instead of forcing the player to reverse the whole train manually.
- Docks Local flips at Docks Station.
- 9291 Fuel Turnaround flips at the outbound 9291 fuel stop.
- Davis Quartz Materials Run flips at the outbound quarry stop.
- Train respawns on the same station rail with a 180-degree heading offset and reversed spawn direction, then puts the player back in the cab and arms the next stop.

# Hallowed Hills Freight Train Conductor Loop

Freight Train Conductor job resource for QBCore/FiveM.

This version turns the station dispatcher into a full Freight Train Conductor job hub with level 1-30 progression, bank payouts, route contracts, manual freight driving, station auto-slow/auto-stop, cab re-entry, hireable drivers that auto-pay directly to the player's bank, and one clean map blip on the dispatcher NPC only, and automatic train deletion when a conductor contract ends.

## Install

Drop the folder into your resources and add this to `server.cfg`:

```cfg
ensure hh_freight_train_conductor
```

## Required / optional resources

- `qb-core` is used for bank payouts and metadata progression.
- `qb-menu` is used for the dispatcher job menu.
- `qb-target` is optional for third-eye interaction.
- E-key fallback still works on the dispatcher and train cab.

## No custom database

No SQL file. No new DB table.

Progress is stored in normal QBCore player metadata under:

```lua
metadata.hhfreight
```

Hired drivers do **not** build up a collectable balance. They auto-pay straight to bank every configured interval while the player is online.

Default interval:

```lua
Config.Job.driverPayoutIntervalMinutes = 20
```

## Job start spawn

Conductor contracts start at Darnel Bros by default:

```lua
Config.Job.startStation = 14
Config.Job.startSpawn = {
    autoFaceNextStop = true
}
```

Individual routes can override the start direction with `startFaceStationIndex` and `startSpawn` so Docks, Fuel, Davis, and longer routes can all leave Darnel facing the right branch. This only changes the train's first spawn at Darnel. It does not move the 9291 fuel station or any other station coords.

## Cruise-hold driving

The train keeps the speed you build up instead of making you hold W the entire ride:

```lua
Config.ManualDrive.holdCruiseSpeed = true
```

Use W to speed up, S to slow/reverse, and Space for emergency brake.

## Rail controls / track switcher

Use these while driving or from the conductor NPC menu:

```txt
/hhfreighttrack left
/hhfreighttrack right
/hhfreightflip
```

Default keyboard controls:

```txt
Left Arrow  = switch to the nearby left-side rail
Right Arrow = switch to the nearby right-side rail
H           = turn the train around on the current rail
```

This is meant for parallel/nearby rails. Slow below `Config.TrackSwitch.maxSwitchSpeedMph` first, then switch. It respawns the active mission train a few meters left/right so GTA can snap it to the adjacent rail.

## Map blips

Only the dispatcher/NPC hub has a map blip by default.

Station blips are disabled here:

```lua
Config.Blips.enabled = false
```

Route GPS/waypoints still work when a contract is active.

## Dispatcher NPC

```lua
vector4(677.0114, -899.9203, 23.4621, 97.2399)
```

The dispatcher opens the Freight Train Conductor job hub:

- Freight Train Conductor Contracts
- Hireable Drivers
- Spawn Scout / Manual Freight Train
- Enter Active Train Cab
- Rail Controls / Track Switcher
- Stop Train
- Delete Train

## Freight Train Conductor contracts

Players start at level 1 and can work up to level 30.

Routes unlock by level:

1. Level 1 - Darnel ↔ Docks Local Freight
2. Level 3 - 9291 Fuel Turnaround
3. Level 6 - Davis Quartz Materials Run
4. Level 9 - Sandy Utility Supply Chain
5. Level 13 - Paleto Lumber & Goods Haul
6. Level 18 - Full County Freight Loop
7. Level 24 - Rail Boss Priority Loop

Each stop pays directly to bank and gives XP. Finishing the route by returning to Darnel pays a completion bonus.

At route completion, the active train automatically stops, gives the player a short safe-exit delay, and deletes itself so the yard does not fill up with abandoned freight trains.

Default cleanup settings:

```lua
Config.Job.deleteTrainOnCompletion = {
    enabled = true,
    delaySeconds = 6.0,
    ejectPlayer = true,
    exitWaitMs = 1500,
    safeExitOffset = { x = 4.0, y = -2.0, z = 1.0 },
    notifyCountdown = true,
    notifyDeleted = true
}
```

## Hireable drivers

Drivers unlock from level 5 through level 30.

Drivers auto-pay bank while the player is online:

- Level 5 - Yard Hand Driver
- Level 10 - Fuel Runner Driver
- Level 15 - Quarry Operator Driver
- Level 20 - County Hauler Driver
- Level 25 - Paleto Logistics Driver
- Level 30 - Rail Boss Driver

There is no collection menu and no unpaid balance tracking.

## Job controls

During a contract:

- Drive the train manually.
- Follow the waypoint / rail marker.
- The train automatically slows as it approaches the next station.
- The train automatically stops inside the station marker.
- When auto-service is enabled, the stop auto-loads/unloads and pays without pressing E.

Default auto-service completion speed:

```lua
Config.Job.maxCompleteSpeedMph = 5.0
```

Default completion distance:

```lua
Config.Job.stopCompletionDistance = 32.0
```

## Manual train controls

- **W** = throttle up
- **S** = brake / reverse
- **Space** = emergency brake
- **E** = horn when GTA allows it
- Third-eye the train = Enter Freight Cab after exiting
- E near train = fallback cab entry

## Commands

```txt
/hhfreightjob               Open freight job hub
/hhfreightroute route_id    Start a contract by route id
/hhfreight 14               Spawn stationary freight at route start/end
/hhfreightdrive 14          Spawn and drive from Darnel Bros
/hhfreightenter             Re-enter active freight cab
/hhfreightstop              Stop active train
/hhfreightdelete            Delete active train and cancel local route display
/hhfreighttp 7              Teleport to station 7
/hhfreightmark Name Here    Save current train/player coords
/hhfreightcontrols          Show controls reminder
```

Route IDs:

```txt
darnel_docks_local
fuel_9291_turnaround
quartz_materials_run
sandy_utility_supply
paleto_lumber_goods
county_full_loop
priority_rail_boss
```

## Full station loop

1. Docks Station
2. Darnel Bros Outbound Station
3. 9291 Fuel Station Outbound
4. Davis Quartz Mine Station Outbound
5. Sandy Shores Power Depot Station
6. Sandy Shores Water Tower Station
7. Paleto Lumber Yard Station
8. Paleto 1027 Goods Station
9. Chianski Passage Station
10. Davis Quartz Mine Inbound
11. Power Station Depot
12. 9393 Station
13. 9291 Fuel Station Inbound
14. Darnel Bros Station Route End / Start

## Tuning

Most job economy settings are in `config.lua` under:

```lua
Config.Job
```

Adjust route pay, route XP, driver cost, driver payout, unlock levels, and the driver payout interval there.


## Station auto slow-down / auto-stop

Configured in `Config.Job.autoStop`:

```lua
Config.Job.autoStop = {
    enabled = true,
    startDistance = 220.0,
    crawlDistance = 75.0,
    fullStopDistance = 26.0,
    crawlSpeedMph = 8.0,
    maxApproachSpeedMph = 45.0,
    brakeMphPerSecond = 28.0,
    forceStopUnderMph = 1.2,
    autoServiceStop = true
}
```

With `autoServiceStop = true`, the route stop completes automatically once the train is inside the stop distance and slowed below `Config.Job.maxCompleteSpeedMph`.
