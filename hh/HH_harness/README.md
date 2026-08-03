# HH Harness

Persistent vehicle harness installs for QBCore. Players can use a harness item inside an owned vehicle to install a persistent racing harness. After that, the normal seatbelt key can route to the harness instead of needing the player to carry a harness every time.

## What changed in this HH rebuild

- Rebuilt as `HH_harness` with HH naming and HH event prefixes.
- Removed old branding from filenames, event names, debug prints, metadata, and docs.
- Added QBCore usable item support.
- Added optional `ox_inventory` support.
- Added citizenid ownership validation for owned vehicle installs.
- Added normalized plate matching so plate spacing/case does not break installs.
- Added optional mechanic install/uninstall commands.
- Fixed unsafe SQL update behavior and the bad `NULL` Lua usage from the original script.
- Left keybinds alone. This resource does not register a new keybind.

## Install

1. Drop the folder into your resources as:

```text
resources/[hh]/HH_harness
```

2. Add this after `qb-core`, `oxmysql`, your inventory, and `qb-smallresources`:

```cfg
ensure HH_harness
```

3. Run:

```sql
sql/install.sql
```

4. Add the harness item if needed:

- QBCore item example: `README/ITEMS_QBCORE.txt`
- ox_inventory item example: `README/ITEMS_OX.lua`

5. Patch `qb-smallresources/client/seatbelt.lua` using:

```text
install/seatbelt_patch.lua
```

The seatbelt patch is required because the persistent harness needs your existing seatbelt key to ask `HH_harness` whether the current vehicle has a harness installed.

## Config notes

Open `shared/config.lua`.

Important options:

```lua
Config.Inventory = 'auto' -- auto, qb, or ox
Config.HarnessItem = 'harness'
Config.RequireOwnedVehicle = true
Config.RequireCitizenIdMatch = true
Config.MechanicInstall.Enabled = true
```

Mechanic commands default to:

```text
/installharness
/uninstallharness
```

Allowed mechanic jobs are in:

```lua
Config.MechanicInstall.Jobs
```

## ox_inventory setup

Use this item style in `ox_inventory/data/items.lua`:

```lua
['harness'] = {
    label = 'Racing Harness',
    weight = 1000,
    stack = false,
    close = true,
    consume = 0,
    server = {
        export = 'HH_harness.harness'
    }
},
```

`consume = 0` matters. HH_harness removes the item only after the install progress finishes successfully.

## Events

Client:

```lua
TriggerClientEvent('hh_harness:client:attachHarness', source, item)
TriggerClientEvent('hh_harness:client:installHarness', source, plate, 'install')
TriggerClientEvent('hh_harness:client:installHarness', source, plate, 'uninstall')
```

Server:

```lua
TriggerServerEvent('hh_harness:server:toggleBelt', plate)
TriggerServerEvent('hh_harness:server:attachHarness', plate, item)
TriggerServerEvent('hh_harness:server:installHarness', plate, 'install')
TriggerServerEvent('hh_harness:server:installHarness', plate, 'uninstall')
```

Export:

```lua
local hasHarness = exports.HH_harness:HasInstalledHarness(plate)
```

## Dependencies

- qb-core
- oxmysql
- qb-smallresources seatbelt system
- qb-inventory or ox_inventory
