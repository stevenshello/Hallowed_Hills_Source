Config = {}

-- HH Auto Drive v17 Passing Traffic - Silent Legacy Keybind Cleanup
Config.Debug = true
Config.DebugVerbose = false

-- Key mapping. FiveM players can rebind this in Settings > Key Bindings > FiveM.
Config.DefaultKey = 'M'
Config.KeybindCommand = 'hhdrive_m_key_v17'
Config.BlockLegacyKeybindCommands = true
Config.BrakeKey = 72      -- H
Config.SpeedUpKey = 32    -- W
Config.SpeedDownKey = 70  -- F
Config.SpeedRepeatMs = 350

-- Speeds are MPH. GTA natives use meters/sec internally.
Config.DefaultSpeed = 45.0
Config.MaxSpeed = 80.0
Config.MinSpeed = 8.0
Config.SpeedIncrement = 5.0
Config.TurnSpeed = 18.0
Config.TurnDistance = 100.0

-- Stable original-style driving.
-- 786603 matched the original resource behavior better than the stricter/experimental styles.
Config.DrivingStyle = 786603
Config.PathStopRange = 20.0

-- Passing slow/stopped traffic.
-- Normal mode stays stable. Passing mode is temporary and only kicks in when a slow/stopped vehicle is detected ahead.
Config.EnableTrafficPassing = true
Config.PassingDrivingStyle = 787118 -- allows lane passing/wrong-way only briefly when blocked
Config.PassingPathStopRange = 14.0
Config.PassingLookAhead = 26.0
Config.PassingCapsuleRadius = 2.2
Config.PassingSlowTrafficMph = 10.0
Config.PassingOwnSlowMph = 18.0
Config.PassingMinDestinationDistance = 65.0
Config.PassingDurationMs = 4200
Config.PassingCooldownMs = 4500
Config.PassingSpeedBoostMph = 10.0
Config.PassingAggressiveness = 0.35
Config.NotifyTrafficPassing = false

-- Do NOT retask constantly. Constant retasking makes GTA AI twitch, cut lanes, and leave roads.
Config.MainTickMs = 250
Config.RetaskOnlyWhenTargetMoves = true
Config.RetaskTargetMoveDistance = 35.0
Config.RetaskIfNoMovementMs = 10000
Config.NoMovementSpeedMph = 1.0
Config.NoMovementMinDistance = 60.0

-- Destination detection.
Config.ManualWaypointSprite = 8
Config.EnableRoutedBlipScan = true
Config.RouteScanAllSprites = false
Config.RouteBlipSprites = { 0, 1, 56, 67, 85, 162, 164, 225, 280, 304, 326, 357, 361, 477, 479, 514, 524, 525, 527, 568, 587, 615, 616, 617 }
Config.DestinationPriority = 'route_first' -- route_first or manual_first
Config.MaxWaypointDistance = 20000.0
Config.MinStartDistance = 5.0

-- Arrival handling.
-- Job/checkpoint scripts often reuse the normal waypoint sprite, so v12 waits before completing.
-- If the waypoint changes during this wait, auto-drive continues to the next checkpoint instead of stopping.
Config.ManualStopDistance = 8.0
Config.ArrivalConfirmMs = 3500
Config.NeverAutoCompleteRoutedJobGps = true
Config.JobGpsLostGraceMs = 6000

-- If your server mostly uses auto-drive for jobs/checkpoints, set this true to NEVER stop automatically
-- on normal waypoint arrival. Use H or /hhdrive_stop to cancel. Default false keeps normal waypoint stopping.
Config.ManualWaypointNeverAutoComplete = false

-- Optional direct destination API for jobs that do not expose routed blips/waypoints.
Config.ExternalDestinationTimeoutMs = 300000
Config.ExternalDestinationCanComplete = false

-- Vehicle compatibility
Config.SupportedVehicleClasses = {
    [0] = true,  -- Compacts
    [1] = true,  -- Sedans
    [2] = true,  -- SUVs
    [3] = true,  -- Coupes
    [4] = true,  -- Muscle
    [5] = true,  -- Sports Classics
    [6] = true,  -- Sports
    [7] = true,  -- Super
    [8] = false, -- Motorcycles
    [9] = true,  -- Off-road
    [10] = true, -- Industrial
    [11] = true, -- Utility
    [12] = true, -- Vans
    [13] = false, -- Cycles
    [14] = false, -- Boats
    [15] = false, -- Helicopters
    [16] = false, -- Planes
    [17] = true,  -- Service
    [18] = true,  -- Emergency
    [19] = true,  -- Military
    [20] = true,  -- Commercial
    [21] = false  -- Trains
}

Config.BlacklistedVehicles = {
    -- 'taxi', 'police', etc.
}

Config.EnableNotifications = true
Config.NotificationDuration = 3500

Config.Locales = {
    autodrive_enabled = 'HH Auto Drive enabled',
    autodrive_disabled = 'HH Auto Drive disabled',
    no_vehicle = 'You must be in a vehicle to use HH Auto Drive',
    not_driver = 'You must be in the driver seat to use HH Auto Drive',
    invalid_vehicle = 'This vehicle type is not supported for HH Auto Drive',
    no_waypoint = 'No waypoint/job GPS found',
    too_far = 'GPS target is too far away',
    too_close = 'GPS target is too close',
    speed_changed = 'HH Auto Drive speed: %.0f MPH',
    emergency_brake = 'HH Auto Drive emergency brake',
    arrived = 'HH Auto Drive destination reached',
    route_lost = 'Job GPS ended - HH Auto Drive stopped',
    passing = 'HH Auto Drive passing slow traffic'
}
