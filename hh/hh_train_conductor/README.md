# hh_train_conductor

Hallowed Hills QBCore train conductor job with strict LS Metro train-model handling, metro loop routing, cab entry by third-eye, cruise control, reverse mode, automatic station stopping, bank-direct payouts, station servicing, 8-player passenger seating with a seat selector and configurable seat-location profiles, scaled payouts, hireable AI drivers, XP/leveling, 100 MPH level-30 speed progression, and LS Metro loop support.

## Install

1. Drop `hh_train_conductor` into your resources folder.
2. Add this to `server.cfg`:

```cfg
ensure hh_train_conductor
```

3. While testing, leave this in `config.lua`:

```lua
Config.RequireJob = false
```

4. Once tested, add the job to `qb-core/shared/jobs.lua`, then set:

```lua
Config.RequireJob = true
```

## What this build is

## v31.1 major note - train model handling

The biggest change in this merged build is the **train model handling**. The job is locked to the real LS Metro train model instead of accepting random longer train variations that can spawn freight on this server build.

Current model setup:

```lua
Config.MetroTrainVariation = 21
Config.MetroTrainVariationFallbacks = { 21 }
Config.RequireMetroLeadModel = true
Config.MetroTrainLeadModels = { 'metrotrain' }
```

Why this matters:

- Variations `24`, `25`, and `26` looked like possible longer metro trains, but on this server build they spawned freight consists.
- The resource now validates the lead entity model before accepting a metro route train.
- If a variation spawns freight, the script rejects/deletes it instead of registering it as the conductor job train.
- This keeps the route on the subway/metro loop and prevents the wrong train model from breaking passenger seating, station stops, and route direction.

Important: this zip does **not** include streamed custom train model assets such as `.yft`, `.ytd`, or train `.meta` files. If a custom/add-on metro train model is added later, place those assets in the resource and add the model name to `Config.MetroTrainLeadModels` and `Config.TrainModels`.


This is the **LS Metro Loop build**. It uses the underground/city subway rail network and the station coordinates provided by GHOST.

The conductor/dispatcher hub has been moved to the **Train Dispatch desk at Service Station**:

```lua
vector4(-538.0406, -1280.0846, 26.9016, 354.3580)
```

If the NPC floats or clips, tune only this value:

```lua
Config.Dispatcher.zOffset = -0.85 -- negative lowers the ped
```

The default train spawn for the full loop, outbound route, shuttle route, and `/trainmetro` now starts from the Service Station rail coord:

```lua
vector4(-535.0954, -1284.3435, 25.5131, 346.1154)
```

Station list:

- Service Station Outbound
- Strawberry Station
- Burton Outbound
- Portola Outbound
- Del Perro Outbound
- Little Seoul Outbound
- Pillbox South Outbound
- Davis Outbound
- Davis Inbound
- Pillbox South Inbound
- Little Seoul Inbound
- Del Perro Inbound
- Portola Drive Inbound
- Strawberry Inbound
- LSIA Parking
- LSIA Terminal 4
- LSIA Terminal 4 Outbound
- LSIA Parking Outbound

The default train variation is locked to the true metro train on this server build:

```lua
Config.MetroTrainVariation = 21
Config.MetroTrainVariationFallbacks = { 21 }
Config.RequireMetroLeadModel = true
Config.MetroTrainLeadModels = { 'metrotrain' }
Config.DefaultRailType = 'metro'
Config.ShowMetroRoutes = true
```

Earlier test variations `24/25/26` spawned freight consists on this server build, so this version rejects non-`metrotrain` lead models for metro routes. That keeps the job on the subway line instead of accidentally spawning freight.

## Main routes / level unlocks

Use `/trainunlocks` or the **View Level Unlocks** button in the Rail Authority menu to see every locked/unlocked route, estimated pay, XP, and duties.

```text
Level 1  - Trainee Service Shuttle
Level 2  - LS Metro Outbound Service
Level 3  - LS Metro Inbound Service
Level 4  - LSIA Airport Connector
Level 5  - LS Metro Full Loop
Level 8  - Downtown Express Service
Level 12 - Late Night Security Run
Level 16 - Peak Hour All-Stops
Level 20 - Maintenance Inspection Run
Level 25 - Elite Full Loop Service
Level 30 - Legendary 100 MPH Metro Service
```

Quick commands:

```text
/trainmetro
/trainloop
/trainoutbound
/traininbound
/trainairport
/trainexpress
/trainsecurity
/trainmaintenance
/trainroute metro_full_loop
/trainroute metro_airport_connector
/trainroute metro_downtown_express
/trainroute metro_late_night_security
/trainroute metro_peak_hour_all_stops
/trainroute metro_maintenance_inspection
/trainroute metro_elite_full_loop
/trainroute metro_legendary_50mph_service
```

A hidden freight backup still exists for future testing:

```text
/trainfreight
```

## Controls

Conductor controls:

- Third-eye active HH train = **Enter HH Train Cab**
- `/traincab` = fallback command to enter cab
- `W` = throttle up
- `S` = brake
- `SPACE` = emergency brake
- `B` = cruise control
- `R` = toggle reverse/forward direction

50 MPH speed mode:

- Default cruise is about **50 MPH**.
- `/traincruise 50` and `/trainspeed 50` now use MPH input.
- Internal FiveM train speed is still stored as native speed values in config.

- `E` = service stop

Reverse mode:

```lua
Config.ReverseEnabled = true
Config.ReverseRequiresStopped = true
Config.ReverseToggleMaxSpeed = 0.9
Config.MaxReverseSpeed = 5.5
Config.ReverseCruiseSpeed = 3.5
Config.AllowReverseCruise = true
Config.ReverseCanExitPlatformStop = true
```

Reverse is intentionally slow. Stop the train, press `R` or use `/trainreverse`, then use `W` to back up and `S`/`SPACE` to brake. Use `/trainforward` or press `R` again to return to forward direction. `/trainspeed -5` also engages reverse at a specific speed.

Passenger controls:

- Third-eye active train = **Choose HH Train Seat** passenger seat selector
- `/trainseatmenu` or `/trainseatsel` = open passenger seat selector
- `/trainpassenger` = board nearest active HH train first-open seat
- `/trainseat 1` through `/trainseat 8` = board/switch to a specific passenger seat
- `/trainseats` = show open/taken seats on nearest active train
- `/trainseatpos 1` = debug/tune where a seat anchor is located
- `/trainseatcfg 1` = print the copy/paste config line for a seat
- `/trainseatnudge 1 0 -0.20 0.05 0` = live-test seat x/y/z/rot changes
- `/trainseatreset 1` = clear a live-tested seat override
- `/trainexit` or `F` = leave passenger seat

Passenger seats are attached seat anchors, not normal GTA vehicle seats. This is intentional because GTA/FiveM train vehicle seats are unreliable and usually do not expose enough real seats for a metro car. All 8 seats now use the lead metro car and negative Y offsets so riders sit inside/behind the cab instead of floating in front of the train. Riders now use a full-body sitting animation, face 180 degrees, and sit higher/farther back inside the car. Tune the seat offsets/rotations in `config.lua` if riders appear too far left/right/up/down inside the train.

## Commands

```text
/trainmenu
/trainmetro
/trainloop
/trainoutbound
/traininbound
/trainroute
/trainroute metro_full_loop
/trainroute metro_outbound
/trainroute metro_inbound
/trainroute metro_short_lsia  # Service Station shuttle
/trainunlocks
/trainroutes
/trainairport
/trainexpress
/trainsecurity
/trainmaintenance
/traincab
/trainpassenger
/trainseatmenu
/trainseatsel
/trainseat 1
/trainseats
/trainseatpos 1
/trainseatcfg 1
/trainseatnudge 1 0 -0.20 0.05 0
/trainseatreset 1
/traincars
/trainexit
/traincruise
/traincruise 50
/trainreverse
/trainforward
/trainspeed 50
/trainspeed -5
/trainbrake
/trainservice
/trainwhere
/trainreturn
```

Third-eye the active train and choose **Enter HH Train Cab** to jump into the driver seat. Conductors also get **Toggle HH Train Reverse** on the active train target. These only show for the conductor's active route train, so passengers still use the passenger-seat options.

Use `/trainwhere` when a stop marker feels off. It prints player coords, train coords, current stop coords, distance, service radius, and assist radius to F8.

## Train car check

Use this after spawning the train:

```text
/traincars
```

It prints what the script can detect: lead car plus carriage indexes. On this current build, the real `metrotrain` may still report as a single/open-back car. The resource now prefers correctness over fake length: metro routes reject freight-looking spawns instead of accepting a longer train that is actually freight.

## Passenger seating tuning

This build supports 8 player passenger seats by default:

```lua
Config.PassengerSeatsEnabled = true
Config.PassengerSeatCount = 8
Config.PassengerBoardDistance = 14.0
```

Passenger sitting animation is configured here:

```lua
Config.PassengerSeatAnim = {
    dict = 'amb@prop_human_seat_chair@male@generic@base',
    name = 'base',
    flag = 1,
    blendIn = 4.0,
    blendOut = -4.0
}
```

Passenger seat positions now have their own full X/Y/Z location profile section in `config.lua`:

```lua
Config.PassengerSeatLocationProfile = 'metro_single_car_clean'
Config.PassengerSeatLiveTuneCommand = true
Config.PassengerSeatSelector.showSeatLocation = false

Config.PassengerSeatLocationProfiles = {
    metro_single_car_clean = {
        [1] = {
            label = 'Metro Seat 1 - Front Left',
            carriage = 0,
            x = -0.62,
            y = -2.95,
            z = 1.50,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 180.0
        },
        -- seats 2-8 continue here...
    },

    metro_single_car_lower = {
        -- backup lower layout
    },

    double_car_template = {
        -- seats 5-8 use carriage = 1 for future add-on/double metro assets
    }
}

-- The config automatically converts x/y/z/rotX/rotY/rotZ into vector3 offset/rotation fields.
for _, profile in pairs(Config.PassengerSeatLocationProfiles or {}) do
    for _, seat in pairs(profile or {}) do
        seat.offset = seat.offset or vector3(seat.x or 0.0, seat.y or 0.0, seat.z or 1.10)
        seat.rot = seat.rot or vector3(seat.rotX or 0.0, seat.rotY or 0.0, seat.rotZ or 180.0)
    end
end

Config.PassengerSeats = Config.PassengerSeatLocationProfiles[Config.PassengerSeatLocationProfile]
```

Quick tuning rules:

- `x` moves left/right.
- `y` moves forward/back along the train. Negative `y` moves riders back inside the stock metro.
- `z` moves up/down.
- `rotZ` changes the direction the player faces. `180.0` is the current seated-facing direction.

For in-game tuning, sit in or stand near the active train and run:

```text
/trainseatpos 1
/trainseatcfg 1
```

To live-test a tiny move without restarting the resource:

```text
/trainseatnudge 1 0 -0.20 0.05 0
```

That example keeps seat 1 at the same left/right, moves it farther back by `0.20`, moves it up by `0.05`, and keeps the same rotation. The command prints a copy/paste-ready config line to F8.

Reset the temporary live test with:

```text
/trainseatreset 1
```

If you only want 6 seats, set:

```lua
Config.PassengerSeatCount = 6
```

## Metro tuning notes

Metro stations are close together, so this build lowers the stop/slowdown settings compared to the old freight version:

```lua
Config.CruiseSpeed = 22.35 -- about 50 MPH
Config.MaxManualSpeed = 26.82 -- about 60 MPH
Config.SpeedDisplayUnit = 'mph'
Config.SpeedCommandUnit = 'mph'
Config.ApproachSpeed = 8.94 -- about 20 MPH near platforms
Config.SlowDistance = 220.0
Config.StopDistance = 18.0
Config.ServiceDistance = 48.0
```

If the train stops too early, lower `Config.StopDistance` a bit.
If it blows past platforms at 50 MPH, raise `Config.SlowDistance` first, then lower `Config.ApproachSpeed` if needed.
If E does not service while stopped at a platform, raise that stop's `serviceRadius` or `assistRadius`.

Each stop is formatted like this:

```lua
{
    label = 'LSIA Parking',
    coords = vector3(-886.2852, -2305.1472, -13.0308),
    railCoords = vector3(-886.2852, -2305.1472, -13.0308),
    serviceRadius = 48.0,
    assistRadius = 90.0,
    payMin = 325,
    payMax = 475
}
```

## QBCore job snippet

Add this to `qb-core/shared/jobs.lua` if you want job-locking:

```lua
['trainconductor'] = {
    label = 'Train Conductor',
    defaultDuty = true,
    offDutyPay = false,
    grades = {
        ['0'] = { name = 'Trainee Conductor', payment = 50 },
        ['1'] = { name = 'Conductor', payment = 75 },
        ['2'] = { name = 'Senior Conductor', payment = 100 },
        ['3'] = { name = 'Rail Supervisor', payment = 125, isboss = true },
    },
},
```


## v10 Metro Train Blip Update

- Added a moving metro train blip attached to the active job train.
- Added `/trainblip` to hide/show the active train blip.
- Stop blips now use the same configurable metro train icon styling.
- Dispatcher blip now pulls from `Config.MetroBlip` so all rail icons stay consistent.

Main config:

```lua
Config.MetroBlip = {
    sprite = 795,
    color = 46,
    scale = 0.82
}

Config.ActiveTrainBlip = {
    enabled = true,
    sprite = Config.MetroBlip.sprite,
    color = Config.MetroBlip.color,
    scale = 0.90,
    label = 'HH Metro Train',
    shortRange = false,
    flashOnSpawn = true
}
```


## v11 metro open-back fix

Newer FiveM/GTA builds moved the double metro train variation forward. This build defaults to `26`, then tries `25`, `24`, and `21` as fallbacks. It will NOT accept the single-car/open-back metro by default.

Quick test commands:

```text
/trainvar 26
/traincars
```

If that still fails, try:

```text
/trainreturn
/trainvar 25
/traincars
```

Only set this true if you are okay with the ugly single-car open-back metro:

```lua
Config.AllowSingleCarMetroFallback = true
```


## v12 Cab Target + Carriage Preload Fix

- Added third-eye option directly on the active train: **Enter HH Train Cab**.
- Added config section `Config.ConductorTrainTarget`.
- Added `freightcar2` and direct carriage hash preloading for `-442229240` and `-1108591207`.
- Changed long-metro failure behavior so missing carriage hashes do not spam F8 and completely block the job.
- If long metro models are unavailable, the route uses the working metro fallback and still lets the conductor enter/drive the cab.


## v13 notes - strict metro spawn fix

Your log showed variation `26` spawning `carsDetected=6`, but the actual train was freight. That means this server build maps 24/25/26 to freight consists, not a usable double metro. v13 locks metro routes to variation `21` and validates the lead model as `metrotrain` before accepting the spawn.

The conductor can third-eye the active train and select **Enter HH Train Cab**. `/traincab` remains as a backup.

If you later add/stream a real double metro consist, test with:

```text
/trainreturn
/trainvar 24
/traincars
```

Leave `Config.RequireMetroLeadModel = true` on. If the variation spawns freight, the script will reject it instead of registering it as the job train.


## v18 passenger seat tweak

Passenger seats were adjusted from the v17 sideways layout:

- Rotation changed to `180.0`.
- Height moved up from `1.08` to `1.34`.
- Y offsets moved farther back by about `0.55` so riders sit deeper inside the metro car.

Use `/trainseatpos 1` in-game if one anchor still needs a tiny nudge.


## v19 passenger seating tune

- Swapped passenger animation from the crouched couch sit to `amb@prop_human_seat_chair@male@generic@base`.
- Raised passenger anchors to `z = 1.50`.
- Pushed passenger anchors farther back from the door/cab area.
- Kept rotation at `180.0`.


## v20 passenger seat selector

- Added a qb-menu passenger seat selector for the active train.
- Third-eye the train and choose **Choose HH Train Seat** to see seats 1-8.
- Open seats show as selectable; taken seats are locked and can show the passenger name.
- Added commands:

```text
/trainseatmenu
/trainseatsel
/trainseat 1
/trainseat 8
```

`/trainseat 1-8` now behaves like a true selector: if the exact seat is taken, it tells the player to pick another instead of silently throwing them into a random seat.


## v21 passenger seat location config

- Added `Config.PassengerSeatLocationProfile` and `Config.PassengerSeatLocationProfiles`.
- Added an active `metro_single_car_clean` profile, a backup `metro_single_car_lower` profile, and a `double_car_template` for future streamed/double metro assets.
- Added `/trainseatcfg 1` to print the exact config line for any seat.
- Added `/trainseatnudge seat x y z rz` to test seat movement live and print a copy/paste config line.
- Added `/trainseatreset 1` to clear temporary live tuning.
- Added optional `Config.PassengerSeatSelector.showSeatLocation` to display location values in the seat selector.

## v22 full passenger X/Y/Z config

- Passenger seat profiles now use readable `x`, `y`, `z`, `rotX`, `rotY`, and `rotZ` fields directly in `config.lua`.
- The config auto-converts those values into `offset = vector3(...)` and `rot = vector3(...)` for the attach logic.
- `/trainseatcfg 1` now prints the copy/paste line in the full X/Y/Z format instead of the older `offset = vector3(...)` format.



## v23 Level 30 / Economy / Speed Progression

This build adds a full conductor leveling curve from level 1 to level 30.

Progression highlights:

- XP is still stored in QBCore metadata: `hh_train_xp`
- `/trainlevel` shows current level, XP, rank, cruise cap, and manual max speed
- Train speed is now level-capped:
  - Level 1: 35 MPH cruise / 40 MPH manual max
  - Level 15: 44 MPH cruise / 52 MPH manual max
  - Level 27: 50 MPH cruise unlocked
  - Level 30: 50 MPH cruise / 60 MPH manual max
- Eco balance is controlled in `Config.Economy`
- Route pay is reduced by a balanced multiplier, then gets a small level-based bonus up to 15%
- Passenger seat profile now includes Ghost's tuned X/Y/Z locations:
  - Left seats: `x = -0.95`, `rotZ = 270`
  - Right seats: `x = 0.95`, `rotZ = 90`
  - Seat height: `z = 1.1007`

Main config blocks:

```lua
Config.MaxConductorLevel = 30
Config.Economy = { ... }
Config.Levels = { ... }
Config.SpeedLevelingEnabled = true
Config.LevelSpeedCaps = { ... }
```


## v24 Level Unlock Routes + More Station Duties

This build adds a real route ladder instead of every route being open at level 1.

Unlock ladder:

```text
1  Trainee Service Shuttle
2  LS Metro Outbound Service
3  LS Metro Inbound Service
4  LSIA Airport Connector
5  LS Metro Full Loop
8  Downtown Express Service
12 Late Night Security Run
16 Peak Hour All-Stops
20 Maintenance Inspection Run
25 Elite Full Loop Service
30 Legendary 50 MPH Metro Service
```

New commands:

```text
/trainunlocks
/trainroutes
/trainairport
/trainexpress
/trainsecurity
/trainmaintenance
```

New station duties are cosmetic/service gameplay actions that happen when pressing `E` or using `/trainservice` at a platform. Routes can now request different duties:

```lua
Config.StopActivityTypes = {
    passenger_boarding = { ... },
    ticket_check = { ... },
    safety_announcement = { ... },
    security_sweep = { ... },
    clean_sweep = { ... },
    maintenance_inspection = { ... },
    brake_test = { ... }
}
```

Example route activity setup:

```lua
stopActivities = { 'security_sweep', 'ticket_check', 'passenger_boarding' }
```

Economy is still balanced through `Config.Economy`; higher routes pay more mainly because they have more stops, higher XP, and route bonuses, not because every stop became stupid-rich.

NPC floating fix:

```lua
Config.Dispatcher.zOffset = -0.85
```

Lower it more if the dispatcher still floats. Raise it if the dispatcher clips into the floor.


## v31.1 - Merged Cleanup Patch

This build reapplies the latest cleanup changes onto the updated source file:

- Route completion auto-stops the train, clears stop/train blips, releases passenger seats, deletes the mission train/carriages, and clears the active job.
- `/trainreturn` and the dispatcher **End Job + Delete Train** option force the same cleanup path.
- Dispatcher menu is cleaned up so passenger seat controls stay on the train third-eye/seat commands instead of cluttering the NPC menu.
- NPC third-eye target is a single clean **Talk to Train Dispatcher** option by default.
- Re-documented the major train model change: metro routes are locked to `metrotrain` / variation `21`, and freight-looking variations are rejected.

Important config toggles:

```lua
Config.DeleteTrainOnJobEnd = true
Config.DeleteTrainOnJobEndDelay = 1500
Config.DispatcherMenu = {
    cleanMainMenu = true,
    showPassengerSeatOptions = false,
    cleanTarget = true
}
Config.CloseNpcMenuOnRouteStart = true
```
