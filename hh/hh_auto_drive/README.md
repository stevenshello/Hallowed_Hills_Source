# HH Auto Drive v17 Passing Traffic - M Key

Clean rebuilt HH Auto Drive resource for Hallowed Hills with controlled slow-traffic passing. Auto-drive defaults to the `M` key and legacy no-argument keybind commands are ignored.

## Controls

- `M` - Toggle HH Auto Drive
- `W` - Increase auto-drive speed while active
- `F` - Decrease auto-drive speed while active
- `H` - Emergency stop / cancel

## Commands

```cfg
/hhad
/hhdrive toggle
/autodrive toggle
/hhdrive_stop
/hhdrive_debug
```

## Install

Folder name must be:

```text
hh_auto_drive
```

server.cfg:

```cfg
ensure hh_auto_drive
```

Stop/remove older versions first:

```cfg
stop auto-drive
stop hh_auto_drive
ensure hh_auto_drive
```

## What changed

This build goes back to a stable original-style driving core:

- Uses one stable `TaskVehicleDriveToCoordLongrange` task.
- Does not retask constantly.
- Does not force network control.
- Does not change fuel.
- Does not unlock/freeze job vehicles.
- Does not delete job GPS blips.
- Uses `M` as the default auto-drive key.
- Adds a confirmation delay before calling a normal waypoint complete, so job checkpoint swaps do not instantly kill auto-drive.
- Adds controlled slow/stopped traffic passing. When a vehicle ahead is crawling or stopped, HH Auto Drive temporarily uses a passing driving style, then returns to normal driving.

## Job scripts with fake GPS

Some job scripts only draw markers/checkpoints and do not expose a real GPS waypoint or routed blip. For those jobs, call HH Auto Drive directly:

```lua
TriggerEvent('hh_auto_drive:client:setDestination', vector3(x, y, z), {
    name = 'Job Destination',
    canComplete = false
})
```

Clear it when the job ends:

```lua
TriggerEvent('hh_auto_drive:client:clearDestination')
```

Backward compatible events also work:

```lua
TriggerEvent('auto-drive:client:setDestination', vector3(x, y, z), { name = 'Job Destination', canComplete = false })
TriggerEvent('auto-drive:client:clearDestination')
```

## Troubleshooting

Run this in-game with GPS active:

```cfg
/hhdrive_debug
```

Copy the F8 output that starts with `[HH Auto Drive]`.


## Traffic passing settings

Edit `config.lua`:

```lua
Config.EnableTrafficPassing = true
Config.PassingDrivingStyle = 787118
Config.PassingLookAhead = 26.0
Config.PassingSlowTrafficMph = 10.0
Config.PassingDurationMs = 4200
Config.PassingCooldownMs = 4500
Config.PassingSpeedBoostMph = 10.0
```

If it passes too aggressively, lower the boost or shorten the duration:

```lua
Config.PassingSpeedBoostMph = 5.0
Config.PassingDurationMs = 3000
```

If it does not pass enough, increase look-ahead a little:

```lua
Config.PassingLookAhead = 32.0
```
