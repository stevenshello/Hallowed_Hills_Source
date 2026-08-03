Config = {}

Config.Debug = false -- set true for F8 spawn/debug prints
Config.CoreName = 'qb-core'
Config.TargetName = 'qb-target'
Config.MenuName = 'qb-menu'

-- Leave false to allow all players. Set to 'bugstars' or another QBCore job name if you want job-locking.
Config.RequiredJob = false

Config.Brand = {
    Prefix = 'Hallowed Hills Bugstars',
    PrimaryColor = '#7c3aed',
    SecondaryColor = '#050509'
}

Config.Depot = {
    label = 'Bugstars Warehouse Delivery',
    pedModel = 's_m_m_dockwork_01',
    pedScenario = 'WORLD_HUMAN_CLIPBOARD',

    -- User supplied Bugstars warehouse job location
    ped = vector4(121.8589, -3104.3879, 6.0002, 306.1819),

    -- User supplied van spawn location
    vehicleSpawn = vector4(137.6003, -3089.1404, 5.8963, 263.2796),

    returnRadius = 10.0,
    interactionDistance = 2.5,
    blip = {
        enabled = true,
        sprite = 501,
        color = 27,
        scale = 0.75,
        name = 'Bugstars Warehouse'
    }
}



-- Spawn tuning: keeps GTA from snapping NPCs/vans onto roofs when a warehouse roof is above the coord.
Config.Spawn = {
    -- Search only slightly above the supplied Z. High values can grab rooftops instead of ground.
    groundSearchUp = 1.5,
    -- Ignore any found ground that is this many meters above the configured Z.
    maxGroundAbove = 2.25,
    -- Ignore any found ground that is this many meters below the configured Z.
    maxGroundBelow = 3.0,
    pedZOffset = 0.0,
    vehicleZOffset = 0.35,
}

Config.Vehicle = {
    model = 'burrito2', -- Bugstars Burrito van
    platePrefix = 'BUG',
    fullFuel = true,
    warpIntoVehicle = true,
    lockSpawnedVehicleToPlayer = true,

    -- Uses a local fallback if your qb-core does not have IsSpawnPointClear.
    spawnClearRadius = 4.0
}

Config.FuelExports = {
    'LegacyFuel',
    'cdn-fuel',
    'ps-fuel',
    'lj-fuel',
    'ox_fuel'
}

Config.Keys = {
    interact = 38 -- E
}

Config.Route = {
    waypoint = true,
    gpsColor = 83,
    dropRadius = 5.0,
    markerDistance = 35.0,
    maxStopDistanceServer = 12.5,
    vehicleRequiredDistance = 45.0,
    cooldownSeconds = 60,
    payAccount = 'bank',
    finalBonusMultiplier = 0.30,
    xpPerStop = 25,
    xpPerRoute = 60,
}

-- XP curve. Each level needs this much XP to reach the next level.
Config.XPForNextLevel = function(level)
    return math.floor(450 + (level * 125))
end

-- Level tiers control route length and pay scaling.
Config.LevelTiers = {
    { minLevel = 1,  maxLevel = 5,  stops = 2, minPay = 850,  maxPay = 1150, label = 'Local Pest Supply Run' },
    { minLevel = 6,  maxLevel = 10, stops = 3, minPay = 1050, maxPay = 1450, label = 'Small Business Service Route' },
    { minLevel = 11, maxLevel = 15, stops = 4, minPay = 1250, maxPay = 1700, label = 'Warehouse Contract Route' },
    { minLevel = 16, maxLevel = 20, stops = 5, minPay = 1450, maxPay = 1950, label = 'Priority Exterminator Route' },
    { minLevel = 21, maxLevel = 25, stops = 5, minPay = 1700, maxPay = 2250, label = 'Commercial Contract Route' },
    { minLevel = 26, maxLevel = 30, stops = 6, minPay = 1900, maxPay = 2600, label = 'Citywide Bugstars Contract' },
}

-- Safe exterior delivery points. Add more as your city grows.
Config.DeliveryPoints = {
    { label = 'Vespucci Shopfront', coords = vector3(-1224.49, -906.74, 12.33) },
    { label = 'Little Seoul Market', coords = vector3(-706.08, -914.55, 19.22) },
    { label = 'Legion Square Cafe', coords = vector3(169.24, -989.61, 30.09) },
    { label = 'Alta Apartments', coords = vector3(320.42, -217.95, 54.09) },
    { label = 'Mirror Park Shop', coords = vector3(1163.68, -323.94, 69.21) },
    { label = 'El Burro Heights Garage', coords = vector3(1206.31, -1402.61, 35.22) },
    { label = 'La Mesa Warehouse', coords = vector3(843.77, -2152.85, 30.55) },
    { label = 'Cypress Flats Office', coords = vector3(866.58, -1638.34, 30.31) },
    { label = 'Davis Corner Store', coords = vector3(-48.42, -1757.91, 29.42) },
    { label = 'Strawberry Motel', coords = vector3(309.42, -1985.58, 20.41) },
    { label = 'Del Perro Office', coords = vector3(-1408.72, -451.24, 35.91) },
    { label = 'Rockford Plaza', coords = vector3(-562.81, -698.02, 33.23) },
    { label = 'Vinewood Retail', coords = vector3(372.31, 326.65, 103.57) },
    { label = 'Taxi Depot', coords = vector3(904.76, -171.34, 74.08) },
    { label = 'Docks Security Office', coords = vector3(53.44, -2678.91, 6.01) },
    { label = 'Terminal Yard', coords = vector3(833.39, -2935.41, 6.02) },
}

Config.DriverIntervalSeconds = 20 * 60 -- 20 minutes
Config.DriverMaxStoredIntervals = 24 -- caps offline driver money at 8 hours with 20 minute intervals
Config.DriverPayAccount = 'bank'

-- Hireable drivers. They generate money only after being hired, and earnings are claimed from the Bugstars menu.
Config.HireableDrivers = {
    {
        id = 'rookie_ray',
        name = 'Rookie Ray',
        level = 2,
        cost = 6500,
        minPay = 650,
        maxPay = 950,
        description = 'Cheap starter driver. Not fast, but shows up.'
    },
    {
        id = 'dockyard_dee',
        name = 'Dockyard Dee',
        level = 6,
        cost = 14000,
        minPay = 1000,
        maxPay = 1450,
        description = 'Solid short-route warehouse driver.'
    },
    {
        id = 'vanessa_van',
        name = 'Vanessa Van',
        level = 10,
        cost = 26000,
        minPay = 1500,
        maxPay = 2100,
        description = 'Runs mid-city deliveries with fewer complaints.'
    },
    {
        id = 'contract_carl',
        name = 'Contract Carl',
        level = 15,
        cost = 42000,
        minPay = 2100,
        maxPay = 3000,
        description = 'Handles business contracts and late invoices.'
    },
    {
        id = 'hazmat_hank',
        name = 'Hazmat Hank',
        level = 22,
        cost = 70000,
        minPay = 3200,
        maxPay = 4400,
        description = 'High-value commercial pest-control runs.'
    },
    {
        id = 'boss_bri',
        name = 'Boss Bri',
        level = 30,
        cost = 120000,
        minPay = 5200,
        maxPay = 7000,
        description = 'Top-tier driver. Basically prints warehouse money.'
    },
}

Config.Notifications = {
    noJob = 'You are not signed in for Bugstars work.',
    spawnBlocked = 'The van spawn is blocked. Move vehicles out of the way and try again.',
    activeJob = 'You already have an active Bugstars route.',
    noActiveJob = 'You do not have an active Bugstars route.',
    tooFar = 'You are too far from the delivery point.',
    needVanNearby = 'Bring the Bugstars van closer to the delivery point.',
    routeComplete = 'All deliveries complete. Return the van to the Bugstars warehouse.',
    jobCancelled = 'Bugstars route cancelled.',
    cooldown = 'Bugstars is sorting invoices. Try again shortly.',
}
