Config = Config or {}

-- Core
Config.Core = 'qb-core'
Config.Debug = false

-- Inventory mode:
-- 'auto' = use ox_inventory when started, otherwise QBCore item functions
-- 'qb'   = force QBCore/qb-inventory style item functions
-- 'ox'   = force ox_inventory item functions
Config.Inventory = 'auto'

-- Harness item name. Keep this as 'harness' unless your inventory item is named differently.
Config.HarnessItem = 'harness'
Config.HarnessReturnedUses = 20
Config.ReturnItemOnUninstall = true

-- Time in milliseconds for install/uninstall progress bars.
Config.InstallTime = 10000
Config.UninstallTime = 8000

-- Vehicles that should never accept harness installs.
-- GTA classes: 8 motorcycles, 13 cycles, 14 boats.
Config.BlockedVehicleClasses = {
    [8] = true,
    [13] = true,
    [14] = true,
}

-- Persistent installs should only work on owned vehicles.
Config.RequireOwnedVehicle = true

-- Ownership validation. When enabled, normal players can only install/uninstall on vehicles
-- owned by their own citizenid. Mechanics can bypass this if mechanic install is enabled.
Config.RequireCitizenIdMatch = true

-- If true, using a harness item inside a vehicle that already has a persistent harness
-- will uninstall it instead of telling the player it already has one.
Config.UninstallHarnessWithItem = false

-- If true, the server double-checks the player is inside the same vehicle plate
-- before completing install/uninstall. Stronger anti-exploit protection.
Config.RequirePlayerInVehicleForInstall = true

-- Optional mechanic shop flow. Mechanics can install without consuming a harness item.
Config.MechanicInstall = {
    Enabled = true,
    InstallCommand = 'installharness',
    UninstallCommand = 'uninstallharness',
    Jobs = {
        mechanic = true,
        bennys = true,
        tuner = true,
    }
}

-- Optional fake/custom plate resolver. Leave disabled unless you add your own export.
Config.PlateResolver = {
    Enabled = false,
    Resource = '',
    Export = '',
}
