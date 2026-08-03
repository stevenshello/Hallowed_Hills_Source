# hh_startercar

QBCore resource that gives brand new players ownership of a starter vehicle.
Default vehicle: `crownvic2011`.

## Install

1. Put the folder here:

```txt
resources/[hh]/hh_startercar
```

2. Add to `server.cfg` after qb-core, oxmysql, qb-garages, and your crownvic vehicle resource:

```cfg
ensure crownvic2011
ensure hh_startercar
```

3. Make sure the Crown Vic exists in your QBCore shared vehicles file:

```lua
['crownvic2011'] = {
    ['name'] = 'Crown Victoria 2011',
    ['brand'] = 'Ford',
    ['model'] = 'crownvic2011',
    ['price'] = 0,
    ['category'] = 'sedans',
    ['hash'] = `crownvic2011`,
    ['shop'] = 'none',
},
```

4. Open `config.lua` and set:

```lua
Config.Garage = 'YOUR_GARAGE_ID'
```

## How it works

By default, it only gives the car to players with zero owned vehicles. It also saves a metadata flag called `hh_startercar_given` so the player cannot keep receiving cars.

## Test command

Admin only:

```txt
/startercar [playerid]
```

## Notes

- `Config.SpawnVehicleOnFirstJoin = false` means the car goes into the player's garage.
- Set it to `true` if you want the Crown Vic spawned near the player immediately.
- If the spawned car has no keys, change `Config.KeyEvent` to match your key script.
