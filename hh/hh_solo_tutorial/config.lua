Config = {}

-- HH Branding
Config.BrandName = 'Hallowed Hills'
Config.Subtitle = 'Solo Play Tutorial'
Config.PrimaryColor = '#8b5cf6'

-- Commands
Config.StartCommand = 'hhtutorial'
Config.ResetCommand = 'hhtutorialreset'
Config.SkipCommand = 'hhtutorialskip'

-- Auto start once per client machine. Uses FiveM client KVP storage.
Config.AutoStart = true
Config.StartDelay = 3500
Config.SaveCompletion = true
Config.KvpKey = 'hh_solo_tutorial_completed'

-- Notifications
Config.UseQBCoreNotify = true

-- Keys / Controls
-- FiveM control 19 is usually LEFT ALT / Character Wheel. qb-target and ox_target commonly use LEFT ALT.
Config.ThirdEyeControl = 19
Config.InteractControl = 38 -- E
Config.SprintControl = 21 -- LEFT SHIFT
Config.EnterVehicleControl = 23 -- F / enter vehicle

-- Tutorial behavior
Config.MovementDistance = 8.0
Config.ThirdEyeHoldMs = 900
Config.CheckpointRadius = 5.0
Config.CleanupVehicleOnFinish = false
Config.FreeDriveCheckpointCount = 1 -- Short solo route: 1 checkpoint instead of 3

-- Driving tutorial vehicle.
-- Use a safe GTA model by default. Change this to 'crownvic2011' if that model exists on your server.
Config.SpawnTutorialVehicle = true
Config.TutorialVehicle = 'blista'
Config.FallbackVehicle = 'blista'
Config.VehicleSpawnOnRoad = true -- Keeps tutorial car on the nearest valid roadway node
Config.VehicleSpawnDistance = 12.0 -- How far ahead of the player to look for a road spawn
Config.VehicleSpawnMaxNodeDistance = 45.0 -- Max allowed distance from preferred spawn to road node

-- Optional target support. Fallback ALT detection works without qb-target or ox_target.
Config.EnableTargetResourceTeaching = true

-- Keep route local to wherever the player starts the tutorial.
Config.RouteDistance1 = 35.0
Config.RouteDistance2 = 70.0
Config.RouteDistance3 = 105.0

-- Auto-drive lesson
-- FiveM control 29 is B on keyboard.
Config.AutoDriveControl = 29
Config.AutoDriveSpeed = 22.0 -- game units/sec, about 49 MPH
Config.AutoDriveDrivingStyle = 786603
Config.AutoDriveStopRange = 7.5
Config.AutoDriveDistance = 120.0
Config.AutoDriveSideOffset = -20.0
Config.AutoDriveCancelOnManualInput = true

-- Failsafes / stuck protection
Config.NextCommand = 'hhtutorialnext'
Config.SkipAliases = { 'hhtutorialskip', 'hhtutskip', 'hhskip', 'tutskip', 'skiptutorial' }
Config.NextAliases = { 'hhtutorialnext', 'hhtutnext', 'hhnext', 'tutnext', 'nexttutorial' }
Config.RegisterKeybinds = true
Config.NextKey = 'F9'
Config.SkipKey = 'F10'
Config.ShowFailSafeKeys = true
Config.ShowFailSafeHint = true

-- GPS / marker stability
Config.UseGpsMultiRoute = true
Config.ClearWaypointsOnStop = true
Config.GpsRefreshMs = 8000
Config.RouteMarkerSize = 10.0
Config.CheckpointRadius = 8.0
