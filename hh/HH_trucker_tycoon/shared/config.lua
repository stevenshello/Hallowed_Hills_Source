Config = Config or {}

Config.CoreResource = 'qb-core'
Config.MenuResource = 'qb-menu'

-- Uses qb-target when available, but falls back to [E] if qb-target is off/missing.
Config.UseTarget = true
Config.TargetResource = 'qb-target'

Config.Command = 'hhtrucker'
Config.CancelCommand = 'canceltrucker'

-- Kept from the last working selector version so the dispatcher/NPC stays where you expect.
Config.HQ = {
    coords = vec3(-424.0031, -2789.8000, 6.3959),
    heading = 313.7253,
    pedModel = 's_m_m_dockwork_01'
}

Config.Target = {
    startLabel = 'Open Trucker Tycoon',
    returnLabel = 'Finish / Return Truck'
}

Config.Ped = {
    enabled = true,
    model = Config.HQ.pedModel,
    coords = vector4(Config.HQ.coords.x, Config.HQ.coords.y, Config.HQ.coords.z, Config.HQ.heading),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    interactionDistance = 2.5,
    label = 'Open Trucker Tycoon',

    -- Stable fixed-Z lift. Do NOT use dynamic ground placement here; it can move/free the ped
    -- and break qb-target's third-eye entity binding on dock/MLO maps.
    -- If the ped is still low/high, tune only this value. Try 0.05, 0.15, 0.25.
    zOffset = 0.18
}

Config.HQBlip = {
    enabled = true,
    sprite = 477,
    colour = 38,
    scale = 0.8,
    label = 'Hallowed Hills Trucker HQ'
}

Config.Progression = {
    enabled = true,
    metadataKey = 'hhtrucker',
    maxLevel = 30,
    startingLevel = 1,
    showLockedOptions = true,
    driverPassiveMaxHours = 24, -- driver earnings cap so money does not balloon forever while offline

    -- Level 30 career curve. XP is total lifetime trucking XP required for that level.
    levels = {
        [1] = { xp = 0, label = 'Dock Rookie' },
        [2] = { xp = 650, label = 'Local Courier' },
        [3] = { xp = 1500, label = 'City Hauler' },
        [4] = { xp = 2700, label = 'Utility Operator' },
        [5] = { xp = 4300, label = 'Route Regular' },
        [6] = { xp = 6400, label = 'Freight Apprentice' },
        [7] = { xp = 9100, label = 'Freight Runner' },
        [8] = { xp = 12400, label = 'Box Fleet Driver' },
        [9] = { xp = 16400, label = 'County Carrier' },
        [10] = { xp = 21200, label = 'Highway Operator' },
        [11] = { xp = 26900, label = 'Heavy Freight Trainee' },
        [12] = { xp = 33600, label = 'Tanker Certified' },
        [13] = { xp = 41400, label = 'Regional Hauler' },
        [14] = { xp = 50400, label = 'Fleet Dispatcher' },
        [15] = { xp = 60700, label = 'Contract Operator' },
        [16] = { xp = 72400, label = 'Custom Rig Driver' },
        [17] = { xp = 85600, label = 'Interstate Carrier' },
        [18] = { xp = 100400, label = 'High Value Hauler' },
        [19] = { xp = 116900, label = 'Logistics Specialist' },
        [20] = { xp = 135200, label = 'Senior Contractor' },
        [21] = { xp = 155400, label = 'Fleet Captain' },
        [22] = { xp = 177600, label = 'Hauler Custom Operator' },
        [23] = { xp = 201900, label = 'Long Haul Veteran' },
        [24] = { xp = 228400, label = 'Statewide Freight Boss' },
        [25] = { xp = 257200, label = 'Premium Contract Lead' },
        [26] = { xp = 288400, label = 'Elite Road Chief' },
        [27] = { xp = 322100, label = 'Hallowed Logistics Boss' },
        [28] = { xp = 358400, label = 'Freight Empire Owner' },
        [29] = { xp = 397400, label = 'Road Kingpin' },
        [30] = { xp = 439200, label = 'Hallowed Freight Legend' }
    }
}

Config.Spawn = {
    clearRadius = 11.0,
    retryDelay = 250,

    clearNpcVehiclesBeforeSpawn = true,
    useRoadSpawns = true,
    roadNodeSearchDepth = 18,
    maxRoadSnapDistance = 95.0,

    useTrailerBehindTruck = true,
    trailerBehindDistance = 18.0,
    trailerAttachRadius = 22.0,
    trailerCollisionDelay = 1500,
    spawnZOffset = 0.65,

    -- Road-side spawn origins near the LS docks HQ. The client snaps these to actual vehicle road nodes.
    truckSpawns = {
        vector4(-386.45, -2794.80, 6.00, 315.0),
        vector4(-374.65, -2806.65, 6.00, 315.0),
        vector4(-363.10, -2818.10, 6.00, 315.0),
        vector4(-349.70, -2831.40, 6.00, 315.0)
    },

    -- Fallback only. The normal behavior is trailer behind truck.
    trailerSpawns = {
        vector4(-398.80, -2782.70, 6.00, 315.0),
        vector4(-410.90, -2770.65, 6.00, 315.0),
        vector4(-423.00, -2758.60, 6.00, 315.0)
    }
}

Config.Vehicle = {
    platePrefix = 'HHLOG',
    warpIntoTruck = true,

    -- Every spawned job truck is filled on spawn.
    fuel = 100.0,
    fuelStateBag = true,

    deleteOnComplete = true,
    deleteOnCancel = true,
    keysEvent = 'vehiclekeys:client:SetOwner',

    -- Preferred fuel resource, plus auto-fallbacks for common QBCore fuel systems.
    fuelResource = 'LegacyFuel',
    fuelResources = {
        'LegacyFuel',
        'cdn-fuel',
        'ps-fuel',
        'qb-fuel',
        'lj-fuel',
        'ox_fuel',
        'lc_fuel',
        'FRFuel'
    }
}

Config.Waypoint = {
    -- Manual GTA waypoint, not yellow job route. Do not use SetBlipRoute here.
    useManualWaypoint = true,
    removeOldWaypointFirst = true,
    blipSprite = 479,
    blipColour = 27,
    blipScale = 0.85,
    label = 'HH Delivery Dropoff'
}

Config.Completion = {
    radius = 22.0,
    requireDriverInJobVehicle = true,
    requireTrailerAttached = true,
    requirePressE = true,
    markerType = 1,
    markerScale = vector3(6.0, 6.0, 1.2)
}

Config.ReturnToHQ = {
    enabled = true,
    label = 'Return Truck to Hallowed Hills HQ',
    -- Road-side return marker near the dispatcher / truck spawn, not inside the dock building.
    coords = vector3(-386.45, -2794.80, 6.00),
    radius = 28.0,
    markerScale = vector3(8.0, 8.0, 1.2)
}

-- Trucks unlock by trucking level. They do not require purchase yet; this keeps progression simple and stable.
Config.Trucks = {
    {
        id = 'boxville_utility',
        label = 'Boxville Utility',
        model = 'boxville',
        minLevel = 1,
        trailerCapable = false,
        description = 'Starter utility box truck for local city delivery routes.'
    },
    {
        id = 'benson',
        label = 'Benson Box Truck',
        model = 'benson',
        minLevel = 4,
        trailerCapable = false,
        description = 'Better box truck for stronger city and airport contracts.'
    },
    {
        id = 'pounder',
        label = 'Pounder Commercial Truck',
        model = 'pounder',
        minLevel = 8,
        trailerCapable = false,
        description = 'Large commercial box truck for high-volume local freight.'
    },
    {
        id = 'phantom',
        label = 'Phantom Semi',
        model = 'phantom',
        minLevel = 3,
        trailerCapable = true,
        description = 'Standard semi truck for beginner trailer freight.'
    },
    {
        id = 'hauler',
        label = 'Hauler Semi',
        model = 'hauler',
        minLevel = 7,
        trailerCapable = true,
        description = 'Classic cab-over semi for regional freight work.'
    },
    {
        id = 'packer',
        label = 'Packer Semi',
        model = 'packer',
        minLevel = 11,
        trailerCapable = true,
        description = 'Heavy road tractor for better-paying contracts.'
    },
    {
        id = 'phantom3',
        label = 'Phantom Custom',
        model = 'phantom3',
        minLevel = 16,
        trailerCapable = true,
        description = 'Premium Phantom Custom for high-value hauling.'
    },
    {
        id = 'hauler2',
        label = 'Hauler Custom',
        model = 'hauler2',
        minLevel = 22,
        trailerCapable = true,
        description = 'Top-tier Hauler Custom for elite highway contracts.'
    }
}

Config.Trailers = {
    {
        id = 'freight',
        label = 'Freight Trailer',
        model = 'trailers2',
        minLevel = 3,
        description = 'General freight box trailer.'
    },
    {
        id = 'utility',
        label = 'Utility Trailer',
        model = 'trailers',
        minLevel = 5,
        description = 'General purpose cargo trailer.'
    },
    {
        id = 'flatbed',
        label = 'Flatbed Trailer',
        model = 'trflat',
        minLevel = 8,
        description = 'Construction and oversized materials.'
    },
    {
        id = 'fuel',
        label = 'Fuel Tanker',
        model = 'tanker',
        minLevel = 12,
        description = 'Fuel and hazardous liquid hauling.'
    },
    {
        id = 'large_freight',
        label = 'Large Freight Trailer',
        model = 'trailers3',
        minLevel = 18,
        description = 'Larger freight trailer for high-value route work.'
    },
    {
        id = 'premium_tanker',
        label = 'Premium Tanker',
        model = 'tanker2',
        minLevel = 20,
        description = 'Premium tanker for elite fuel and industrial contracts.'
    }
}

-- XP and pay are awarded after all delivery stops are complete AND the player returns the truck to HQ.
-- Keep `destination` as the first stop for older code compatibility. New code uses `destinations`.
-- Pay scales by level, distance, stop count, trailer requirement, and truck/trailer unlock tier.
Config.Jobs = {
    {
        id = 'city_box_delivery',
        label = 'City Box Delivery',
        description = 'Starter 3-stop local box truck route. No trailer required.',
        type = 'box',
        minLevel = 1,
        xp = 300,
        allowedTrucks = { 'boxville_utility' },
        allowedTrailers = {},
        destination = vector3(-705.87, -917.48, 19.21),
        destinations = {
            { label = 'Downtown Store Drop', coords = vector3(-705.87, -917.48, 19.21) },
            { label = 'Strawberry Market Drop', coords = vector3(25.86, -1345.52, 29.50) },
            { label = 'Vespucci Shop Drop', coords = vector3(-1221.86, -908.32, 12.33) }
        },
        pay = { min = 5000, max = 6200 }
    },
    {
        id = 'airport_box_run',
        label = 'Airport Box Run',
        description = '3-stop boxed cargo route around LSIA.',
        type = 'box',
        minLevel = 2,
        xp = 360,
        allowedTrucks = { 'boxville_utility', 'benson' },
        allowedTrailers = {},
        destination = vector3(-1034.17, -2733.59, 20.17),
        destinations = {
            { label = 'LSIA Cargo Gate', coords = vector3(-1034.17, -2733.59, 20.17) },
            { label = 'Airport Service Drop', coords = vector3(-1159.75, -2719.85, 19.89) },
            { label = 'South Terminal Delivery', coords = vector3(-956.41, -2970.08, 13.95) }
        },
        pay = { min = 5600, max = 7000 }
    },
    {
        id = 'east_ls_benson_route',
        label = 'East LS Benson Route',
        description = 'Benson box truck route with heavier city freight.',
        type = 'box',
        minLevel = 4,
        xp = 520,
        allowedTrucks = { 'benson', 'pounder' },
        allowedTrailers = {},
        destination = vector3(915.84, -1265.61, 25.56),
        destinations = {
            { label = 'East LS Warehouse', coords = vector3(915.84, -1265.61, 25.56) },
            { label = 'El Burro Heights Drop', coords = vector3(1204.21, -3116.95, 5.54) },
            { label = 'La Mesa Supply Stop', coords = vector3(814.54, -2150.41, 29.62) }
        },
        pay = { min = 7600, max = 9200 }
    },
    {
        id = 'starter_freight_loop',
        label = 'Starter Freight Loop',
        description = 'First semi-trailer contract. Short 3-stop freight loop.',
        type = 'trailer',
        minLevel = 3,
        xp = 610,
        allowedTrucks = { 'phantom' },
        allowedTrailers = { 'freight' },
        destination = vector3(849.52, -902.63, 25.28),
        destinations = {
            { label = 'Cypress Freight Drop', coords = vector3(849.52, -902.63, 25.28) },
            { label = 'Murrieta Oil Yard', coords = vector3(1195.26, -1270.62, 35.23) },
            { label = 'La Mesa Freight Dock', coords = vector3(937.77, -1475.23, 31.28) }
        },
        pay = { min = 8500, max = 10500 }
    },
    {
        id = 'pounder_volume_route',
        label = 'Pounder Volume Route',
        description = 'Large no-trailer box route with 4 delivery stops.',
        type = 'box',
        minLevel = 8,
        xp = 780,
        allowedTrucks = { 'pounder' },
        allowedTrailers = {},
        destination = vector3(-324.65, -1356.48, 31.30),
        destinations = {
            { label = 'Davis Mega Drop', coords = vector3(-324.65, -1356.48, 31.30) },
            { label = 'Little Seoul Stock Drop', coords = vector3(-538.03, -1221.62, 18.45) },
            { label = 'Rockford Shop Drop', coords = vector3(-706.55, -1139.61, 10.61) },
            { label = 'Del Perro Final Drop', coords = vector3(-1456.66, -413.13, 35.73) }
        },
        pay = { min = 10400, max = 12800 }
    },
    {
        id = 'port_to_sandy_freight',
        label = 'Port Freight to Sandy',
        description = 'Multi-stop freight run from the docks toward Sandy Shores.',
        type = 'trailer',
        minLevel = 7,
        xp = 920,
        allowedTrucks = { 'phantom', 'hauler' },
        allowedTrailers = { 'freight', 'utility' },
        destination = vector3(915.84, -1265.61, 25.56),
        destinations = {
            { label = 'East LS Freight Drop', coords = vector3(915.84, -1265.61, 25.56) },
            { label = 'Grand Senora Warehouse', coords = vector3(1207.26, 1857.04, 78.91) },
            { label = 'Sandy Shores Freight Yard', coords = vector3(1737.86, 3710.13, 34.14) }
        },
        pay = { min = 12500, max = 15500 }
    },
    {
        id = 'construction_flatbed',
        label = 'Construction Flatbed Haul',
        description = 'Deliver construction materials to multiple job sites.',
        type = 'trailer',
        minLevel = 9,
        xp = 1050,
        allowedTrucks = { 'hauler', 'packer' },
        allowedTrailers = { 'flatbed' },
        destination = vector3(1046.24, -501.33, 63.92),
        destinations = {
            { label = 'Mirror Park Job Site', coords = vector3(1046.24, -501.33, 63.92) },
            { label = 'Vinewood Build Site', coords = vector3(-518.68, -251.67, 35.65) },
            { label = 'Alta Construction Drop', coords = vector3(120.65, -438.72, 41.13) },
            { label = 'Little Seoul Site', coords = vector3(-642.71, -163.91, 37.74) }
        },
        pay = { min = 14800, max = 18200 }
    },
    {
        id = 'airport_freight',
        label = 'Airport Freight Transfer',
        description = 'Multi-stop freight transfer across the airport district.',
        type = 'trailer',
        minLevel = 11,
        xp = 1180,
        allowedTrucks = { 'packer', 'hauler' },
        allowedTrailers = { 'freight', 'utility' },
        destination = vector3(-1034.17, -2733.59, 20.17),
        destinations = {
            { label = 'Airport Cargo Bay', coords = vector3(-1034.17, -2733.59, 20.17) },
            { label = 'LSIA Service Yard', coords = vector3(-1272.35, -3384.21, 13.94) },
            { label = 'Terminal Freight Dock', coords = vector3(-956.41, -2970.08, 13.95) },
            { label = 'South Runway Freight', coords = vector3(-1635.44, -3147.26, 13.99) }
        },
        pay = { min = 16500, max = 20500 }
    },
    {
        id = 'port_to_paleto_fuel',
        label = 'Fuel Run to Paleto',
        description = 'Long tanker route. Better pay, more road time.',
        type = 'trailer',
        minLevel = 12,
        xp = 1350,
        allowedTrucks = { 'packer', 'hauler' },
        allowedTrailers = { 'fuel' },
        destination = vector3(1207.26, 1857.04, 78.91),
        destinations = {
            { label = 'Route 68 Fuel Stop', coords = vector3(1207.26, 1857.04, 78.91) },
            { label = 'Grapeseed Fuel Delivery', coords = vector3(1687.26, 4929.59, 42.08) },
            { label = 'Paleto Fuel Depot', coords = vector3(168.74, 6600.33, 31.85) }
        },
        pay = { min = 18800, max = 23800 }
    },
    {
        id = 'heavy_highway_contract',
        label = 'Heavy Highway Contract',
        description = 'High value highway freight for experienced operators.',
        type = 'trailer',
        minLevel = 15,
        xp = 1580,
        allowedTrucks = { 'packer', 'phantom3' },
        allowedTrailers = { 'freight', 'flatbed', 'large_freight' },
        destination = vector3(915.84, -1265.61, 25.56),
        destinations = {
            { label = 'East LS Contract Drop', coords = vector3(915.84, -1265.61, 25.56) },
            { label = 'Harmony Heavy Freight', coords = vector3(591.86, 2782.18, 42.06) },
            { label = 'Grapeseed Industrial Drop', coords = vector3(2561.91, 4668.68, 34.08) },
            { label = 'Sandy Contract Checkpoint', coords = vector3(1737.86, 3710.13, 34.14) }
        },
        pay = { min = 22500, max = 28500 }
    },
    {
        id = 'custom_rig_regional',
        label = 'Custom Rig Regional Run',
        description = 'Phantom Custom regional freight with 4 stronger stops.',
        type = 'trailer',
        minLevel = 16,
        xp = 1750,
        allowedTrucks = { 'phantom3' },
        allowedTrailers = { 'large_freight', 'flatbed' },
        destination = vector3(1204.21, -3116.95, 5.54),
        destinations = {
            { label = 'Port Export Yard', coords = vector3(1204.21, -3116.95, 5.54) },
            { label = 'Route 68 Transfer', coords = vector3(591.86, 2782.18, 42.06) },
            { label = 'Sandy Industrial', coords = vector3(1737.86, 3710.13, 34.14) },
            { label = 'Grapeseed Loading Dock', coords = vector3(2561.91, 4668.68, 34.08) }
        },
        pay = { min = 25500, max = 32000 }
    },
    {
        id = 'premium_tanker_contract',
        label = 'Premium Tanker Contract',
        description = 'Premium tanker route for trusted high-level drivers.',
        type = 'trailer',
        minLevel = 20,
        xp = 2100,
        allowedTrucks = { 'phantom3', 'hauler2' },
        allowedTrailers = { 'premium_tanker' },
        destination = vector3(1207.26, 1857.04, 78.91),
        destinations = {
            { label = 'Route 68 Premium Fuel', coords = vector3(1207.26, 1857.04, 78.91) },
            { label = 'Sandy Fuel Depot', coords = vector3(2005.88, 3773.59, 32.18) },
            { label = 'Grapeseed Industrial Tank', coords = vector3(1687.26, 4929.59, 42.08) },
            { label = 'Paleto Commercial Fuel', coords = vector3(168.74, 6600.33, 31.85) }
        },
        pay = { min = 30000, max = 38000 }
    },
    {
        id = 'hauler_custom_longhaul',
        label = 'Hauler Custom Long Haul',
        description = 'Elite long haul contract using the Hauler Custom.',
        type = 'trailer',
        minLevel = 22,
        xp = 2350,
        allowedTrucks = { 'hauler2' },
        allowedTrailers = { 'large_freight', 'premium_tanker' },
        destination = vector3(849.52, -902.63, 25.28),
        destinations = {
            { label = 'Cypress Departure Freight', coords = vector3(849.52, -902.63, 25.28) },
            { label = 'Great Chaparral Contract', coords = vector3(-317.62, 2817.56, 59.45) },
            { label = 'Grapeseed North Contract', coords = vector3(2561.91, 4668.68, 34.08) },
            { label = 'Paleto Commercial Dock', coords = vector3(-151.92, 6267.75, 31.49) },
            { label = 'Return Freight Staging', coords = vector3(168.74, 6600.33, 31.85) }
        },
        pay = { min = 35000, max = 45000 }
    },
    {
        id = 'statewide_freight_boss',
        label = 'Statewide Freight Boss',
        description = 'Premium 5-stop statewide freight route.',
        type = 'trailer',
        minLevel = 25,
        xp = 2750,
        allowedTrucks = { 'phantom3', 'hauler2' },
        allowedTrailers = { 'large_freight', 'flatbed', 'premium_tanker' },
        destination = vector3(-956.41, -2970.08, 13.95),
        destinations = {
            { label = 'LSIA Premium Freight', coords = vector3(-956.41, -2970.08, 13.95) },
            { label = 'Vinewood Contract Site', coords = vector3(-518.68, -251.67, 35.65) },
            { label = 'Route 68 High Value Drop', coords = vector3(591.86, 2782.18, 42.06) },
            { label = 'Sandy Premium Yard', coords = vector3(1737.86, 3710.13, 34.14) },
            { label = 'Paleto Freight Terminal', coords = vector3(-151.92, 6267.75, 31.49) }
        },
        pay = { min = 42000, max = 54000 }
    },
    {
        id = 'hallowed_legend_contract',
        label = 'Hallowed Legend Contract',
        description = 'End-game 5-stop elite contract for level 30 trucking legends.',
        type = 'trailer',
        minLevel = 30,
        xp = 3500,
        allowedTrucks = { 'hauler2', 'phantom3' },
        allowedTrailers = { 'large_freight', 'premium_tanker' },
        destination = vector3(1204.21, -3116.95, 5.54),
        destinations = {
            { label = 'Port Legend Load', coords = vector3(1204.21, -3116.95, 5.54) },
            { label = 'LSIA Legend Transfer', coords = vector3(-1272.35, -3384.21, 13.94) },
            { label = 'Harmony Legend Contract', coords = vector3(591.86, 2782.18, 42.06) },
            { label = 'Grapeseed Legend Drop', coords = vector3(2561.91, 4668.68, 34.08) },
            { label = 'Paleto Legend Finish', coords = vector3(168.74, 6600.33, 31.85) }
        },
        pay = { min = 55000, max = 72000 }
    }
}

Config.CompanyDrivers = {
    enabled = true,
    collectToAccount = 'bank',

    -- Drivers only generate passive earnings in completed 20-minute intervals.
    -- Higher-level hires scale with the level 30 progression curve.
    intervalMinutes = 20,
    drivers = {
        {
            id = 'rookie',
            label = 'Rookie Driver',
            minLevel = 2,
            cost = 5000,
            payoutBonus = 0.03,
            passivePerInterval = 900,
            description = 'Starter fleet hire. Pays every 20 minutes and adds a small route bonus.'
        },
        {
            id = 'city_pro',
            label = 'City Pro Driver',
            minLevel = 5,
            cost = 15000,
            payoutBonus = 0.05,
            passivePerInterval = 1800,
            description = 'Reliable city driver with better interval earnings.'
        },
        {
            id = 'regional',
            label = 'Regional Driver',
            minLevel = 9,
            cost = 35000,
            payoutBonus = 0.07,
            passivePerInterval = 3200,
            description = 'Regional company driver for steady fleet growth.'
        },
        {
            id = 'veteran',
            label = 'Veteran Driver',
            minLevel = 13,
            cost = 70000,
            payoutBonus = 0.09,
            passivePerInterval = 5000,
            description = 'High-skill driver with strong passive earnings and route bonus.'
        },
        {
            id = 'contractor',
            label = 'Contract Driver',
            minLevel = 17,
            cost = 125000,
            payoutBonus = 0.10,
            passivePerInterval = 7000,
            description = 'Contract fleet driver for bigger trucking operations.'
        },
        {
            id = 'elite',
            label = 'Elite Contract Driver',
            minLevel = 21,
            cost = 200000,
            payoutBonus = 0.12,
            passivePerInterval = 9500,
            description = 'Top-tier contract driver for serious route and passive income.'
        },
        {
            id = 'fleet_captain',
            label = 'Fleet Captain',
            minLevel = 25,
            cost = 325000,
            payoutBonus = 0.14,
            passivePerInterval = 12500,
            description = 'Fleet leader who boosts every route and earns strong 20-minute money.'
        },
        {
            id = 'legend_operator',
            label = 'Legend Operator',
            minLevel = 29,
            cost = 500000,
            payoutBonus = 0.16,
            passivePerInterval = 16500,
            description = 'End-game driver hire for trucking empires.'
        }
    }
}
