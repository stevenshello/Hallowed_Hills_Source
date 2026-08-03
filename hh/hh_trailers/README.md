# hh_trailers v3.3.16

Hallowed Hills utility resource for trailers, straps, truck beds, bike/quad loading, flat towing, and folding trailer ramps.

## Install

Put the folder in your resources and add:

```cfg
ensure hh_trailers
```

No database is required.

## What changed in v3.3.16

- Kept the v3.3.12 lift height, because the vehicle height was right.
- Moved the tow-truck hitch point closer to the rear bumper.
- Tightened the safety clamp from 0.28m behind the bumper to 0.12m behind the bumper so it should not sit far away anymore.
- Kept the stable v3.3.6 physical flat-tow attach logic; no hook-bone override path.

## What changed in v3.3.12

- Rebuilt from the user's reverted v3.3.6 base because the later hook-bone versions could place the towed vehicle inside the tow vehicle.
- Removed/avoided the hook-bone attach path entirely in this build; flat towing uses the stable v3.3.6 physical tow-bar attach logic again.
- Kept the better tow-truck lift height from the later tests.
- Moved the tow-truck hitch closer than v3.3.6, but kept it safely behind the rear bumper.
- Added a tow-hitch safety clamp so aggressive tuning cannot push the attach point inside the towing vehicle body.
- `/hhflatdebug` now prints `hitchBehindRear` to make towtruck distance tuning easier.

## What changed in v3.3.6

- Added flat-tow overrides for `towtruck` and `towtruck2` so the rear hitch point sits farther back and closer to the hook/wheel-lift instead of the normal bumper position.
- Removed the mistaken Crown Vic/police-specific pulled-vehicle preset. “Vic” now means vehicle here.
- Tuned the default pulled-vehicle tongue point so the tow truck preset works with any nearby vehicle instead of only one model family.
- Added optional `xAdjust`, `yAdjust`, and `zAdjust` nudge values for flat-tow offsets, so autoRear/autoFront can still be used while fine-tuning tow trucks and custom cars.
- Updated the client hash builder to read `Config.FlatTow.modelOverrides` directly, with the older `Config.Placement.flatTowOverrides` alias still supported.
- Kept trailer loading, flatbed loading, truck-bed bike/quad loading, and ramp behavior untouched.

## What changed in v3.3.4

- Saved the currently working `flatbed` loaded/strapped vehicle position as its own locked-in profile.
- Split `slamtruck`, `towtruck`, and `towtruck2` into separate WIP placement profiles so they no longer reuse the flatbed offsets.
- Added `/hhloaddebug` to print the active carrier profile, model bounds, slot positions, and a copy/paste starter override to F8.

## What changed in v3.3.3

- Fixed the flat-tow physical attach anchor order so the tow vehicle and towed vehicle are no longer reversed.
- Kept the config names readable: `towHitchOffset` is still the towing vehicle rear hitch, and `towedTongueOffset` is still the pulled vehicle front point.

## What changed in v3.3.2

- Added flat-tow neutral/free-rolling behavior for the towed vehicle.
- The towed vehicle now repeatedly releases handbrake/brake state while flat-towed.
- Added `Config.FlatTow.freeRolling` tuneables.
- Kept the `autoRear` bounds fix, readable config, flat-tow position tuneables, and constant floating controls disabled by default.

## Main features

- Connect / disconnect trailers to vehicles.
- Universal fallback hitch for stubborn custom trailers.
- Strap vehicles onto trailers / flatbeds.
- Strap quads and bikes into truck beds.
- Two bikes only can load side-by-side.
- Quads/ATVs load center only, no side-by-side quad stacking.
- Configurable loaded/strapped vehicle slot positions.
- Per-model trailer/truck-bed placement overrides.
- Fold trailer ramps up/down by key, command, or target option.
- Flat tow a vehicle behind another vehicle.
- Pivot-style flat tow using a physical tow bar so the towed vehicle turns more like a trailer.
- Flat-towed vehicles are forced into neutral/free-rolling behavior so they do not drag with locked brakes.
- Per-model flat-tow hitch/tongue offset overrides.
- qb-target and ox_target support.
- Keybind fallback + slash commands.

## Default controls

The constant floating control text is disabled by default. Controls, commands, and target options still work. To turn the floating hint text back on, set:

```lua
Config.General.drawHints = true
```

Controls:

```txt
J = Load / strap vehicle
U = Unload / unstrap vehicle
G = Connect trailer
H = Disconnect trailer / tow
K = Flat tow nearest vehicle
L = Fold trailer ramps up/down
```

## Commands

```txt
/hhload
/hhload left
/hhload right
/hhload center
/hhstrap
/hhunload
/hhunload all
/hhunstrap
/hhramps
/hhramps down
/hhramps up
/hhtrailerconnect
/hhtrailerdisconnect
/hhflattow
/hhflatdetach
/hhflatdebug
/hhloaddebug
```

## Tuning loaded / strapped vehicle positions

Open `config.lua` and go to:

```lua
Config.Placement.modelOverrides
```

Slot offsets are local to the carrier vehicle:

```lua
x = left/right
 y = front/back
 z = up/down
heading = loaded vehicle heading offset
```

Example:

```lua
car_center = {
    label = 'Center Strap',
    x = 0.0,
    y = -0.15,
    z = 0.72,
    heading = 0.0,
    accepts = 'any'
}
```

For a floating vehicle, lower `z` first:

```lua
z = 0.58
```

For a vehicle too far forward/back, tune `y`.


### Load-position debug helper

Stand near the trailer/truck bed, or sit inside the carrier vehicle, then run:

```txt
/hhloaddebug
```

It prints the carrier model hash, active profile label, model bounds, every slot's local/world position, and a copy/paste starter override into F8. Use that when tuning a new vehicle model.

Flatbed's working numbers are now saved under its own block:

```lua
models = { 'flatbed' }
label = 'Flatbed Truck - Saved Good Position'
```

Leave that block alone unless the stock `flatbed` itself changes. Tune the `slamtruck`, `towtruck`, `towtruck2`, trailer, or custom model blocks separately.

## Tuning truck bed bike / quad positions

Truck beds use center for quads and left/right only for bikes.

```lua
truck_bed = {
    allowCars = false,
    allowSmall = true,
    slots = {
        bike_left = { x = -0.43, y = -1.10, z = 0.70, sideBySideOnly = true },
        bike_right = { x = 0.43, y = -1.10, z = 0.70, sideBySideOnly = true },
        bike_center = { x = 0.0, y = -1.05, z = 0.70 }
    }
}
```

Quads like `blazer` and `verus` are blocked from left/right slots by:

```lua
Config.NoSideBySideModels
```

## Tuning flat tow positions

Open `config.lua` and go to:

```lua
Config.FlatTow.positioning
```

Main values:

```lua
gap = 0.45
zOffset = 0.02

towHitchOffset = {
    x = 0.0,
    y = 'autoRear',
    z = 0.35
}

towedTongueOffset = {
    x = 0.0,
    y = 'autoFront',
    z = 0.50
}
```

What they do:

- `towHitchOffset` is the rear hitch point on the vehicle doing the towing.
- `towedTongueOffset` is the front tow point on the vehicle being pulled.
- `gap` adds space between vehicles when using auto offsets.
- `zOffset` raises or lowers the final flat-tow setup.

Special auto values:

```lua
y = 'autoRear'        -- real rear model bound minus gap/rearExtra
y = 'autoRearBumper'  -- exact rear model bound, no gap
y = 'autoFront'       -- real front model bound plus frontExtra
y = 'autoFrontBumper' -- exact front model bound, no frontExtra
```

`autoRear` used to guess from half the vehicle length. In v3.3.1 it uses `minY` from the model bounds, which is much better for vehicles with off-center origins.

Manual values also work:

```lua
towHitchOffset = { x = 0.0, y = -2.85, z = 0.42 }
towedTongueOffset = { x = 0.0, y = 2.35, z = 0.30 }
```

Use this command near the tow vehicle/towed vehicle to get the numbers printed in F8:

```txt
/hhflatdebug
```

Then copy the `minY`, `maxY`, `autoRearY`, or `autoFrontY` values into a per-model override if needed.

## Flat tow neutral / free rolling tuning

Open `config.lua` and go to:

```lua
Config.FlatTow.freeRolling
```

Default behavior:

```lua
freeRolling = {
    enabled = true,
    maintenanceIntervalMs = 250,
    engineOff = true,
    handbrakeOff = true,
    brakeLightsOff = true,
    undriveable = false,
    forceDynamic = true,
    activatePhysics = true,
    gravity = true,
    putOnGroundOnAttach = true
}
```

The important one is:

```lua
undriveable = false
```

Leave that false. Setting it true can make some GTA/FiveM vehicles act like the brakes or drivetrain are locked.

## Per-model flat tow tuning

Add custom vehicles in:

```lua
Config.FlatTow.modelOverrides
```

Examples:

```lua
{
    models = { 'sultan' },
    towedTongueOffset = { x = 0.0, y = 'autoFront', z = 0.24 }
}
```

```lua
{
    models = { 'sadler', 'bison', 'sandking', 'sandking2' },
    towHitchOffset = { x = 0.0, y = 'autoRear', z = 0.50 }
}
```

```lua
{
    models = { 'yourcustomcar' },
    towHitchOffset = { x = 0.0, y = -2.85, z = 0.42 },
    towedTongueOffset = { x = 0.0, y = 2.35, z = 0.30 }
}
```

## Ramp tuning

Ramps use doors and/or extras depending on the model.

```lua
Config.Ramps.defaultDoors = { 5, 4 }
Config.Ramps.defaultExtras = {}
```

Custom trailer extra example:

```lua
{
    models = { 'yourtrailer' },
    doors = {},
    extras = {
        { id = 1, enabledWhenOpen = true },
        { id = 2, enabledWhenOpen = true }
    }
}
```

## Notes

Truck beds are configured for bikes/quads by default. Cars are blocked from pickup beds so players do not turn a Sadler into a magic aircraft carrier.

Trailer attach uses GTA's native trailer hitch first. If GTA refuses because the vehicle/trailer combo is custom or weird, the universal fallback attaches it behind the tow vehicle so it still works.


## v3.3.16
- Towtruck flat-tow tuning pass from screenshot.
- Kept lift height the same.
- Moved pulled vehicle closer to the rear hook/wheel-lift without re-enabling the broken hook-bone override.
- Main tuning: Config.FlatTow.modelOverrides towtruck/towtruck2 towHitchOffset.yAdjust = 0.98.


## v3.3.16 towtruck flat-tow tune

- Based on the stable v3.3.6 / v3.3.15 physical tow behavior.
- Kept the tow lift height unchanged.
- Moved the towed vehicle closer to the tow truck by increasing the towtruck `towHitchOffset.yAdjust` from `0.98` to `1.48`.
- Still avoids the hook-bone override path that previously placed the towed vehicle inside the tow truck.
