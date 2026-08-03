Config = {}

-- Vehicle model/spawn name. This MUST match the add-on vehicle spawn code.
Config.VehicleModel = 'crownvic2011'
Config.VehicleLabel = '2011 Crown Victoria'

-- GTA plates are safest at 8 characters max.
-- HH + 6 random characters = 8 total.
Config.PlatePrefix = 'HH'

-- Change this to one of YOUR qb-garages garage IDs.
-- Common examples: 'pillboxgarage', 'legion', 'motelgarage'
Config.Garage = 'pillboxgarage'

-- Safest starter-car rule:
-- true  = only give it to players with ZERO owned vehicles.
-- false = give it to anyone who has not received this specific starter car yet.
Config.RequireZeroOwnedVehicles = true

-- Prevent repeat gifts using QBCore player metadata.
Config.UseMetadataFlag = true
Config.MetadataKey = 'hh_startercar_given'

-- When true, existing characters with vehicles get marked as checked so they
-- cannot sell all cars later and come back for the starter car.
Config.MarkSkippedExistingPlayers = true

-- Vehicle DB state:
-- 1 usually means stored in garage for qb-garages.
-- 0 usually means out.
Config.StoredState = 1

-- Spawn settings. Ownership works either way.
-- false = adds car to garage only.
-- true  = adds ownership AND spawns it near the player immediately.
Config.SpawnVehicleOnFirstJoin = false
Config.WarpIntoVehicle = true
Config.SpawnDistance = 5.0

-- Key settings for qb-vehiclekeys. Leave true if you spawn the car.
Config.GiveKeysOnSpawn = true
Config.KeyEvent = 'vehiclekeys:client:SetOwner'

-- Optional fuel set when spawned. Set Config.UseFuelExport = false if you do not use LegacyFuel.
Config.UseFuelExport = false
Config.FuelResource = 'LegacyFuel'
Config.FuelAmount = 100.0

-- Notifications
Config.NotifyPlayer = true
Config.NotifyType = 'success'
Config.NotifyTime = 7500

-- Admin command for testing: /startercar [playerid]
Config.EnableAdminCommand = true
Config.AdminCommand = 'startercar'
Config.AdminPermission = 'admin'

Config.Debug = false
