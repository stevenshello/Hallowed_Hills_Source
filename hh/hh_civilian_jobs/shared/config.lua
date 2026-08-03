Config = Config or {}

Config.ResourceName = 'hh_civilian_jobs'
Config.Brand = 'Hallowed Hills'
Config.Debug = false

Config.CoreName = 'qb-core'
Config.MenuName = 'qb-menu'
Config.Target = {
    enabled = true,
    resource = 'ox_target', -- ox_target preferred. Fallback E-key always works.
    distance = 2.5
}

Config.RequirePlayerJob = false -- false = anyone can work. true = require matching QBCore job name from job config.
Config.PayAccount = 'bank' -- bank or cash
Config.ReturnVehicleRequired = true
Config.AllowStartAfterRouteComplete = true -- Finished routes no longer trap the player. Starting a new route cleans the old vehicle/job state.
Config.VehicleDestroyPenalty = true
Config.VehicleDestroyLockSeconds = 1800
Config.StartCooldownSeconds = 5
Config.StepCooldownSeconds = 3
Config.DriverPayoutIntervalMinutes = 20

Config.Keys = {
    interact = 38, -- E
    returnVehicle = 47, -- G
    cancelJob = 73 -- X
}

Config.AllowInVehicleCheckpoints = true -- Vehicle-required objectives can be completed from inside the assigned work vehicle.
Config.AutoCompleteVehicleCheckpoints = true -- If stopped inside the checkpoint, the objective completes without pressing E.
Config.VehicleCheckpointDistance = 8.0 -- Larger radius used while inside the assigned work vehicle.
Config.VehicleCheckpointStopSpeed = 1.8 -- Vehicle must be slower than this to complete checkpoint.
Config.InVehicleServiceDelay = 1250 -- Small delay for trash/cargo service actions from inside vehicle.

Config.DrawDistance = 55.0
Config.InteractDistance = 4.0
Config.VehicleInteractDistance = 9.0
Config.ReturnDistance = 35.0
Config.SpawnClearRadius = 5.5
Config.SpawnFallbackRadius = 16.0
Config.WarpIntoVehicle = true
Config.FullFuelOnSpawn = true
Config.GiveKeysOnSpawn = true
Config.UseManualWaypoint = true -- Creates a player-style waypoint in addition to the job blip.
Config.ReturnGPSAfterComplete = true -- Sends selected jobs back to their manager/location after the final route objective.
Config.ReturnGPSJobs = {
    garbage = true, -- Trash routes GPS back to HH Trash Management after the last pickup.
    bus = true, -- Bus routes GPS back to the bus depot after the last stop.
    taxi = true -- Taxi fares GPS back to HH Taxi Service after the rider is dropped off.
}
Config.JobRouteColor = 27

Config.BusPassengers = {
    Enabled = true, -- Bus stops spawn/handle visible passenger NPCs instead of being empty checkpoints.
    MinWaiting = 1,
    MaxWaiting = 3,
    MaxOnBoard = 10,
    MinDropoff = 0,
    MaxDropoff = 2,
    BoardAtLastStop = false, -- Last stop is unload/finish only so the route does not keep passengers forever.
    ForceUnloadAtLastStop = true,
    BoardWaitMs = 1800,
    DropoffWaitMs = 1200,
    SpawnSideOffset = 3.2,
    SpawnForwardJitter = 1.6
}


Config.Lifeguard = {
    -- Keeps swimmer rescue objectives on actual water at runtime.
    -- If a configured X/Y is slightly on sand/rocks/pier, the client searches nearby and snaps it to water.
    ForceWaterCoords = true,
    WaterProbeHeight = 40.0,
    WaterSearchRadius = 90.0,
    WaterSearchStep = 15.0,
    WaterZOffset = 0.10,
    SwimmerPedZOffset = 0.0
}

Config.Marker = {
    type = 1,
    scale = vector3(3.0, 3.0, 1.0),
    color = { r = 115, g = 55, b = 255, a = 145 }
}

Config.Progression = {
    MaxLevel = 30,
    LevelPayBonus = 0.025, -- 2.5% extra per level after 1
    MaxPayBonus = 0.75,
    XPThresholds = {
        [1] = 0, [2] = 150, [3] = 350, [4] = 625, [5] = 950,
        [6] = 1325, [7] = 1750, [8] = 2225, [9] = 2750, [10] = 3350,
        [11] = 4025, [12] = 4775, [13] = 5600, [14] = 6500, [15] = 7475,
        [16] = 8525, [17] = 9650, [18] = 10850, [19] = 12125, [20] = 13500,
        [21] = 14975, [22] = 16550, [23] = 18225, [24] = 20000, [25] = 21875,
        [26] = 23850, [27] = 25925, [28] = 28100, [29] = 30375, [30] = 32750
    }
}

Config.DriverGrades = {
    rookie = {
        label = 'Rookie Driver',
        minLevel = 5,
        hireCost = 12000,
        payout = 900,
        xp = 25,
        maxOwned = 2
    },
    pro = {
        label = 'Professional Driver',
        minLevel = 15,
        hireCost = 36000,
        payout = 2400,
        xp = 55,
        maxOwned = 2
    },
    elite = {
        label = 'Elite Driver',
        minLevel = 25,
        hireCost = 85000,
        payout = 5600,
        xp = 100,
        maxOwned = 1
    }
}

Config.Language = {
    wrongJob = 'You do not have the right job for this work.',
    tooLow = 'You need more civilian job experience for this.',
    spawnBlocked = 'All nearby spawn spots are blocked. Move vehicles and try again.',
    vehicleReady = 'Your work vehicle is ready. Keys and fuel handled.',
    noActive = 'You do not have an active HH civilian job.',
    alreadyActive = 'You already have an active HH civilian job.',
    returnVehicle = 'Return your work vehicle before starting another job.',
    vehicleFar = 'Bring the work vehicle closer to the manager before returning it.',
    vehicleDestroyed = 'The work vehicle is destroyed. The company is not impressed.',
    vehicleReturned = 'Work vehicle returned. You can start another route.',
    jobCancelled = 'Job ended and equipment cleaned up.',
    stopVehicle = 'Stop the vehicle first.',
    stepComplete = 'Objective complete.',
    jobComplete = 'Route complete. You can start another route from the manager now.',
    busPassengersServed = 'Passengers loaded/unloaded. Continue the route.',
    returnToJobLocation = 'Route complete. GPS set back to %s. Return the work vehicle there.',
    driverHired = 'Driver hired. They will earn passive payouts while you are in city.',
    notEnoughMoney = 'You do not have enough money.',
    maxDrivers = 'You already have the max number of this driver grade.',
    payout = 'HH job payout: $%s deposited to %s. XP earned: %s.',
    driverPayout = 'Your hired drivers earned $%s and %s XP.'
}
