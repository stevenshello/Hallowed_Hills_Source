Config = {}

Config.BrandName = 'Hallowed Hills Freight'
Config.Debug = false

-- Optional QBCore notify support. If qb-core is missing, it falls back to GTA feed notifications.
Config.UseQBCoreNotify = true

-- Dev/admin commands for building and testing your freight loop.
Config.Commands = {
    spawn = 'hhfreight',              -- /hhfreight 1        = spawn stationary at station 1
    drive = 'hhfreightdrive',         -- /hhfreightdrive 1   = spawn and enter manual driver mode
    delete = 'hhfreightdelete',       -- /hhfreightdelete
    mark = 'hhfreightmark',           -- /hhfreightmark Sandy Yard
    speed = 'hhfreightspeed',         -- /hhfreightspeed 25  = set cruise/scout speed
    stop = 'hhfreightstop',           -- /hhfreightstop
    tp = 'hhfreighttp',               -- /hhfreighttp 1
    controls = 'hhfreightcontrols',   -- /hhfreightcontrols
    enter = 'hhfreightenter',          -- /hhfreightenter = enter active train cab after exiting
    track = 'hhfreighttrack',          -- /hhfreighttrack left/right = move train to a nearby parallel track
    flip = 'hhfreightflip'             -- /hhfreightflip = turn the active train around on the current rail
}

-- Set this true once you are done mapping so random players cannot write station marks.
-- Add this ace to your server.cfg for trusted users:
-- add_ace group.admin hhfreight.mark allow
Config.MarkingRequiresAce = false
Config.MarkingAce = 'hhfreight.mark'

-- Freight variations are game/native dependent. 0 is the safest freight default.
-- If the train fails to spawn, try 1, 2, 3, 4, or 6.
Config.TrainVariation = 0
Config.SpawnDirectionForward = true
Config.WarpPlayerIntoTrain = true

-- Spawn stationary by default. Use /hhfreightdrive or the dispatcher to drive manually.
Config.DefaultSpawnSpeedMph = 0.0
Config.MaxCommandSpeedMph = 80.0

-- Manual driving makes the freight train behave like your metro loop scout train:
-- W throttles up, S brakes/reverses, Space emergency brakes, train stays on the rail.
Config.ManualDrive = {
    enabled = true,
    autoEnableWhenSpawnedFromNpc = true,
    showHud = true,
    stopOnExit = true,
    maxForwardMph = 80.0,
    maxReverseMph = 12.0,
    allowReverse = true,
    accelerationMphPerSecond = 7.5,
    brakeMphPerSecond = 15.0,
    emergencyBrakeMphPerSecond = 45.0,
    -- When true, the train keeps the speed you build up instead of forcing you to hold W forever.
    holdCruiseSpeed = true,
    naturalDragMphPerSecond = 0.0,
    controls = {
        accelerate = 71,      -- W / RT: INPUT_VEH_ACCELERATE
        brake = 72,           -- S / LT: INPUT_VEH_BRAKE
        handbrake = 76,       -- Space / RB: INPUT_VEH_HANDBRAKE
        horn = 86             -- E / L3: INPUT_VEH_HORN
    }
}

-- Optional conductor rail controls.
-- This is a practical FiveM-friendly track switcher: it respawns the active mission train
-- a few meters left/right so GTA snaps it to a nearby parallel rail when one exists.
-- Use it at low speed; real junction switching is map/native-dependent and not reliable everywhere.
Config.TrackSwitch = {
    enabled = true,
    notify = true,
    cooldownMs = 4500,
    maxSwitchSpeedMph = 25.0,
    restoreSpeedAfterSwitch = true,
    keepPlayerInCab = true,
    -- Try these lateral offsets until the train respawns. Adjacent freight rails usually sit in this range.
    lateralOffsets = { 4.25, 6.0, 8.0, 10.0, 12.5 },
    -- Height bump helps CreateMissionTrain snap cleanly instead of burying the train on uneven railbeds.
    zOffset = 0.25,
    controls = {
        left = 174,            -- Left Arrow
        right = 175,           -- Right Arrow
        flipDirection = 74     -- H
    },
    labels = {
        left = 'Left Arrow',
        right = 'Right Arrow',
        flipDirection = 'H'
    }
}

-- Models commonly used by freight trains. The native still decides the consist.
Config.TrainModelsToLoad = {
    'freight',
    'freightcar',
    'freightgrain',
    'freightcont1',
    'freightcont2',
    'freighttrailer',
    'tankercar'
}


-- Cab re-entry support for when you exit the train while scouting.
-- This adds a third-eye target to the active train and keeps an E-key fallback near the cab.
Config.CabEntry = {
    enabled = true,
    useQbTarget = true,
    eKeyFallback = true,
    label = 'Enter Freight Cab',
    icon = 'fas fa-train',
    interactionDistance = 4.0,
    drawTextDistance = 8.0,
    drawTextZOffset = 1.35
}

-- Freight dispatch NPC.
-- No hard dependency: qb-target is optional, E-key fallback always works.
Config.DispatchNpc = {
    enabled = true,
    label = 'Freight Train Conductor',
    coords = vector4(677.0114, -899.9203, 23.4621, 97.2399),
    model = 's_m_m_lsmetro_01',
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    spawnZOffset = -1.0,
    useQbTarget = true,
    interactionDistance = 2.5,
    drawTextDistance = 10.0,
    defaultStation = 14,
    scoutSpeeds = { 15, 25 },
    blip = {
        enabled = true,
        sprite = 795,
        color = 5,
        scale = 0.70,
        shortRange = true
    }
}

-- Confirmed Hallowed Hills freight loop stations.
-- Index numbers matter for commands like /hhfreightdrive 14 and /hhfreighttp 7.
Config.Stations = {
    {
        id = 'docks',
        label = 'Docks Station',
        coords = vector4(217.4623, -2489.4551, 7.0127, 0.1229),
        spawnTrain = true
    },
    {
        id = 'darnel_outbound',
        label = 'Darnel Bros Outbound Station',
        coords = vector4(664.6160, -896.9498, 22.9253, 0.0000),
        spawnTrain = true
    },
    {
        id = 'route_9291_fuel_outbound',
        label = '9291 Fuel Station Outbound',
        coords = vector4(2180.7041, -609.1729, 97.0904, 313.2120),
        spawnTrain = true
    },
    {
        id = 'davis_quartz_outbound',
        label = 'Davis Quartz Mine Station Outbound',
        coords = vector4(2611.4795, 2939.6018, 40.6983, 324.4030),
        spawnTrain = true
    },
    {
        id = 'sandy_power_depot',
        label = 'Sandy Shores Power Depot Station',
        coords = vector4(2043.6057, 3643.8872, 39.2089, 119.8072),
        spawnTrain = true
    },
    {
        id = 'sandy_water_tower',
        label = 'Sandy Shores Water Tower Station',
        coords = vector4(1553.6575, 3372.7051, 39.4700, 113.7700),
        spawnTrain = true
    },
    {
        id = 'paleto_lumber_yard',
        label = 'Paleto Lumber Yard Station',
        coords = vector4(-458.4942, 5314.6787, 85.1636, 344.1493),
        spawnTrain = true
    },
    {
        id = 'paleto_1027_goods',
        label = 'Paleto 1027 Goods Station',
        coords = vector4(-129.6032, 6152.7363, 32.2250, 315.1106),
        spawnTrain = true
    },
    {
        id = 'chianski_passage',
        label = 'Chianski Passage Station',
        coords = vector4(3005.2642, 4087.6838, 58.0960, 173.4682),
        spawnTrain = true
    },
    {
        id = 'davis_quartz_inbound',
        label = 'Davis Quartz Mine Inbound',
        coords = vector4(2601.6411, 2915.8140, 40.2685, 144.1691),
        spawnTrain = true
    },
    {
        id = 'power_station_depot',
        label = 'Power Station Depot',
        coords = vector4(2611.0161, 1665.9094, 27.9887, 179.9093),
        spawnTrain = true
    },
    {
        id = 'route_9393',
        label = '9393 Station',
        coords = vector4(2466.8220, -291.0791, 94.1796, 143.9445),
        spawnTrain = true
    },
    {
        id = 'route_9291_fuel_inbound',
        label = '9291 Fuel Station Inbound',
        coords = vector4(2170.4775, -624.9777, 97.1812, 132.3254),
        spawnTrain = true
    },
    {
        id = 'darnel_route_start_end',
        label = 'Darnel Bros Station Route End / Start',
        coords = vector4(669.2730, -909.0416, 22.7427, 180.0000),
        spawnTrain = true,
        isRouteStart = true
    },
    {
        id = 'darnel_fuel_branch_start',
        label = 'Darnel Bros Fuel Branch Start',
        coords = vector4(664.4849, -888.0695, 22.4281, 358.0799),
        spawnTrain = true,
        isFuelBranchStart = true
    }
}

-- Freight career/job mode.
-- No custom database needed: level/XP/driver ownership uses QBCore player metadata when qb-core is running.
-- Hired drivers auto-pay straight to bank while the player is online; there is no collect screen and no stored unpaid balance.
Config.Job = {
    enabled = true,
    title = 'Freight Train Conductor',
    menuCommand = 'hhfreightjob',
    routeCommand = 'hhfreightroute',
    maxLevel = 30,
    startLevel = 1,
    xpBase = 120,
    xpStep = 35,
    xpCurve = 4,
    payLevelBonus = 0.04, -- +4% per level after level 1, matched to the other HH hauling jobs
    -- Tightened so the train does not brake/service way too early on close stops like 9291 fuel.
    stopCompletionDistance = 22.0,
    serverCompletionDistance = 60.0,
    maxCompleteSpeedMph = 6.0,
    stopCooldownSeconds = 8,
    autoStop = {
        enabled = true,
        startDistance = 125.0,
        crawlDistance = 42.0,
        fullStopDistance = 17.0,
        crawlSpeedMph = 10.0,
        maxApproachSpeedMph = 55.0,
        brakeMphPerSecond = 22.0,
        forceStopUnderMph = 1.5,
        autoServiceStop = true
    },
    -- For non-loop/turnaround contracts, the train stops at the terminal, gets flipped,
    -- and respawns on the same rail heading back out. This keeps the job from forcing
    -- players to reverse the entire consist manually.
    turnAround = {
        enabled = true,
        serviceDelaySeconds = 3.0,
        notify = true,
        defaultHeadingOffset = 180.0,
        reverseSpawnDirection = true,
        keepPlayerInCab = true
    },
    deleteTrainOnCompletion = {
        enabled = true,
        delaySeconds = 6.0,
        ejectPlayer = true,
        exitWaitMs = 1500,
        safeExitOffset = { x = 4.0, y = -2.0, z = 1.0 },
        notifyCountdown = true,
        notifyDeleted = true
    },
    autoSetWaypoint = true,
    -- Job trains always spawn at Darnel Bros first. The cab auto-faces the route branch,
    -- and individual routes can flip the train direction without moving station coords.
    startStation = 14,
    autoFaceNextStop = {
        enabled = true,
        preferTrackHeading = true,
        snapToTrackWithinDegrees = 95.0,
        defaultSpawnForward = true
    },
    startSpawn = {
        autoFaceNextStop = true
    },
    driverPayoutIntervalMinutes = 20,
    driverXpPerPayout = 12,
    routes = {
        {
            id = 'darnel_docks_local',
            label = 'Darnel ↔ Docks Local Freight',
            description = 'Starter yard run. Easy money, short loop, good for learning stops.',
            requiredLevel = 1,
            stops = { 14, 2, 1, 14 },
            -- Stop index 3 is the Docks terminal; flip the train before heading back to Darnel.
            turnAroundStops = {
                [3] = { label = 'Docks terminal turnaround' }
            },
            payPerStop = 1050,
            completionBonus = 1050,
            xpPerStop = 32,
            completionXp = 90,
            maxSpeedMph = 55
        },
        {
            id = 'fuel_9291_turnaround',
            label = '9291 Fuel Turnaround',
            description = 'Move fuel cars outbound and back inbound.',
            requiredLevel = 3,
            startStation = 15,
            -- Starts at Darnel, but faces the fuel branch instead of the docks branch.
            startFaceStationIndex = 3,
            startSpawn = {
                spawnForward = true
            },
            -- Skip the Darnel outbound micro-stop on this route so the train does not
            -- brake immediately after spawning. First active stop is the fuel outbound station.
            stops = { 14, 3, 13, 14 },
            -- Stop index 2 is the outbound 9291 terminal; flip for the inbound leg.
            turnAroundStops = {
                [2] = { label = '9291 fuel turnaround' }
            },
            payPerStop = 1400,
            completionBonus = 2400,
            xpPerStop = 42,
            completionXp = 120,
            maxSpeedMph = 60
        },
        {
            id = 'quartz_materials_run',
            label = 'Davis Quartz Materials Run',
            description = 'Outbound to the quarry, inbound with materials.',
            requiredLevel = 6,
            startStation = 15,
            -- Starts at Darnel, but faces the fuel/quartz branch instead of the docks branch.
            startFaceStationIndex = 3,
            startSpawn = {
                spawnForward = true
            },
            stops = { 14, 3, 4, 10, 13, 14 },
            -- Stop index 3 is Davis Quartz outbound; flip for the inbound quarry leg.
            turnAroundStops = {
                [3] = { label = 'Davis Quartz mine turnaround' }
            },
            payPerStop = 1700,
            completionBonus = 2500,
            xpPerStop = 55,
            completionXp = 170,
            maxSpeedMph = 65
        },
        {
            id = 'sandy_utility_supply',
            label = 'Sandy Utility Supply Chain',
            description = 'Power depot, water tower, and power station depot supply route.',
            requiredLevel = 9,
            startStation = 15,
            startFaceStationIndex = 3,
            startSpawn = {
                spawnForward = true
            },
            stops = { 14, 3, 5, 6, 11, 13, 14 },
            payPerStop = 1950,
            completionBonus = 3500,
            xpPerStop = 68,
            completionXp = 220,
            maxSpeedMph = 68
        },
        {
            id = 'paleto_lumber_goods',
            label = 'Paleto Lumber & Goods Haul',
            description = 'Long haul to Paleto lumber and 1027 goods.',
            requiredLevel = 13,
            startStation = 15,
            startFaceStationIndex = 3,
            startSpawn = {
                spawnForward = true
            },
            stops = { 14, 3, 4, 9, 7, 8, 14 },
            payPerStop = 2400,
            completionBonus = 5000,
            xpPerStop = 82,
            completionXp = 280,
            maxSpeedMph = 72
        },
        {
            id = 'county_full_loop',
            label = 'Full County Freight Loop',
            description = 'Run the full marked loop and return to Darnel Bros.',
            requiredLevel = 18,
            stops = { 14, 2, 1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 },
            payPerStop = 2850,
            completionBonus = 6000,
            xpPerStop = 100,
            completionXp = 430,
            maxSpeedMph = 78
        },
        {
            id = 'priority_rail_boss',
            label = 'Rail Boss Priority Loop',
            description = 'High-tier freight contract with the best active driving payout.',
            requiredLevel = 24,
            startStation = 15,
            startFaceStationIndex = 3,
            startSpawn = {
                spawnForward = true
            },
            stops = { 14, 3, 4, 9, 7, 8, 12, 13, 14 },
            payPerStop = 3600,
            completionBonus = 10000,
            xpPerStop = 125,
            completionXp = 620,
            maxSpeedMph = 85
        }
    },
    drivers = {
        {
            id = 'yard_hand',
            label = 'Yard Hand Driver',
            description = 'Basic yard contracts around Darnel and the docks.',
            requiredLevel = 5,
            hireCost = 12000,
            payout = 1500,
            maxHires = 2
        },
        {
            id = 'fuel_runner',
            label = 'Fuel Runner Driver',
            description = 'Handles 9291 fuel movement.',
            requiredLevel = 10,
            hireCost = 30000,
            payout = 3000,
            maxHires = 2
        },
        {
            id = 'quarry_operator',
            label = 'Quarry Operator Driver',
            description = 'Moves quartz and industrial materials.',
            requiredLevel = 15,
            hireCost = 55000,
            payout = 5000,
            maxHires = 2
        },
        {
            id = 'county_hauler',
            label = 'County Hauler Driver',
            description = 'Runs longer Blaine County freight.',
            requiredLevel = 20,
            hireCost = 85000,
            payout = 7500,
            maxHires = 2
        },
        {
            id = 'paleto_logistics',
            label = 'Paleto Logistics Driver',
            description = 'Covers lumber and north county goods.',
            requiredLevel = 25,
            hireCost = 120000,
            payout = 10500,
            maxHires = 1
        },
        {
            id = 'rail_boss_driver',
            label = 'Rail Boss Driver',
            description = 'Top-tier hired operator for premium passive freight income.',
            requiredLevel = 30,
            hireCost = 170000,
            payout = 15000,
            maxHires = 1
        }
    }
}

-- Station blips are disabled by default so the map only shows the dispatcher/NPC hub blip.
-- Route GPS/waypoints still work during active conductor contracts.
Config.Blips = {
    enabled = false,
    sprite = 795,
    color = 5,
    scale = 0.75,
    shortRange = true
}
