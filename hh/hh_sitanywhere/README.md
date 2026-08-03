# HH Sit Anywhere

Standalone FiveM resource for sitting on chairs, benches, couches, stools, and configured custom props.

## Install

1. Drop this folder into your server resources, for example:

```text
resources/[hh]/hh_sitanywhere
```

2. Add this to `server.cfg`:

```cfg
ensure hh_sitanywhere
```

3. Restart the server or run:

```cfg
refresh
ensure hh_sitanywhere
```

## Use

- Stand near a chair/bench/couch.
- Look at it or stand close to it.
- Press `E` to sit.
- Press `X` or type `/stand` to stand.
- Type `/sit` to sit/stand manually.

## Multi-seat benches

Version `1.0.2` adds multi-seat slots.

Bench models in `Config.MultiSeatModels` have separate left/right seat locks, so two players can sit beside each other on the same bench.

Example:

```lua
Config.MultiSeatModels = {
    ['prop_bench_01a'] = { seatCount = 2, seatSpacing = 0.80 },
}
```

For a long bench, try 3 seats:

```lua
['prop_bench_01a'] = { seatCount = 3, seatSpacing = 0.70 },
```

If players sit too close or overlap, increase `seatSpacing`:

```lua
['prop_bench_01a'] = { seatCount = 2, seatSpacing = 0.95 },
```

If they sit too far apart, lower it:

```lua
['prop_bench_01a'] = { seatCount = 2, seatSpacing = 0.65 },
```

## Fix sitting too low / sitting on the ground

Open `config.lua` and adjust the Z value:

```lua
Config.SeatOffset = vector3(0.0, 0.0, 0.50)
```

Try these:

```lua
Config.SeatOffset = vector3(0.0, 0.0, 0.42) -- lower
Config.SeatOffset = vector3(0.0, 0.0, 0.55) -- higher
```

If only one custom chair type is wrong, use `Config.ModelOverrides`.

Example:

```lua
Config.ModelOverrides = {
    ['my_custom_chair_model'] = {
        seatOffset = vector3(0.0, -0.05, 0.55),
        headingOffset = 180.0
    }
}
```

## Fix backward sitting

In `config.lua`, change:

```lua
Config.HeadingOffset = 180.0
```

to:

```lua
Config.HeadingOffset = 0.0
```

If only one chair type is backward, use `Config.ModelOverrides`.

Example:

```lua
Config.ModelOverrides = {
    ['my_custom_chair_model'] = {
        seatOffset = vector3(0.0, -0.05, 0.55),
        headingOffset = 0.0
    }
}
```

## Debugging custom MLO chairs

If a custom chair does not show the sit prompt:

1. Open `config.lua`
2. Set:

```lua
Config.AllowAnyObject = true
Config.Debug = true
```

3. Restart the resource.
4. Aim at the custom chair. The model hash/name info will print in F8.
5. If you know the model name, add it to `Config.ChairModels`.

If it is a bench and you want more than one person to sit on it, add it to `Config.MultiSeatModels` too.

Turn `Config.AllowAnyObject` back to `false` when done. Leaving it on lets players sit on random props, which is funny for 11 seconds and then becomes server goblin behavior.

## Notes

This resource does not require QBCore, ESX, ox_lib, qb-target, or ox_target.
