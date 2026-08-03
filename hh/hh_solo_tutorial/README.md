# hh_solo_tutorial

Hallowed Hills solo-play onboarding tutorial for FiveM.

## Features

- HH-branded NUI tutorial card
- Basic movement tutorial
- Interaction tutorial
- Vehicle intro tutorial
- Manual checkpoint driving route, shortened to 1 checkpoint by default
- Auto-drive lesson using `B`
- Third-eye / LEFT ALT lesson
- Supports `qb-target` and `ox_target`
- Works without target resources by detecting LEFT ALT directly
- Failsafe commands and keybinds for stuck checkpoints
- Tutorial car spawns on the nearest valid roadway node
- Tutorial window is positioned in the top-left corner

## Install

Place the folder in your resources:

```txt
resources/[hh]/hh_solo_tutorial
```

Add to `server.cfg`:

```cfg
ensure hh_solo_tutorial
```

## Commands

```txt
/hhtutorial
```
Starts the tutorial manually.

```txt
/hhtutorialreset
```
Clears saved completion so the tutorial can auto-start again.

```txt
/hhtutorialnext
```
Skips only the current step. Useful if a checkpoint lands weird.

Aliases:

```txt
/hhtutnext
/hhnext
/tutnext
/nexttutorial
```

```txt
/hhtutorialskip
```
Skips the whole tutorial and marks it complete.

Aliases:

```txt
/hhtutskip
/hhskip
/tutskip
/skiptutorial
```

## Default keybinds

```txt
F9  - skip current tutorial step
F10 - skip whole tutorial
B   - start/stop auto-drive lesson
```

FiveM players can change F9/F10 in their keybind settings.

## Free-drive checkpoint count

Default is one checkpoint to keep the tutorial short:

```lua
Config.FreeDriveCheckpointCount = 1
```

You can set it back up to `3` if you want a longer route.

## Vehicle roadway spawning

The tutorial car now tries to spawn on the nearest valid road node ahead of the player:

```lua
Config.VehicleSpawnOnRoad = true
Config.VehicleSpawnDistance = 12.0
Config.VehicleSpawnMaxNodeDistance = 45.0
```

If the player is inside or somewhere with no nearby road node, it falls back to the safest nearby ground position.

## Vehicle model

Default tutorial vehicle is:

```lua
Config.TutorialVehicle = 'blista'
```

To use your Crown Vic:

```lua
Config.TutorialVehicle = 'crownvic2011'
```

Make sure the Crown Vic resource is started before this tutorial resource.

## Notes

This resource stores completion using client KVP storage by default. That means completion is remembered on the player's client machine.
