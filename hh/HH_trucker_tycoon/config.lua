Config = Config or {}

Config.CoreResource = 'qb-core'
Config.MenuResource = 'qb-menu'

-- Set true only if you use qb-target and want target interaction on the dispatcher ped.
-- The script still works without qb-target by using E near the dispatcher and /hhtrucker.
Config.UseTarget = false
Config.TargetResource = 'qb-target'

Config.Command = 'hhtrucker'
Config.CancelCommand = 'canceltrucker'

Config.Ped = {
    enabled = true,
    model = 's_m_m_trucker_01',
    -- Change this to your preferred depot. Heading is already turned around 180 from the usual road-facing setup.
    coords = vector4(1201.72, -3254.33, 7.10, 270.0),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    interactionDistance = 2.5,
    label = 'Hallowed Hills Dispatch'
}

Config.Spawn = {
    clearRadius = 7.5,
    retryDelay = 250,
    truckSpawns = {
        vector4(1195.69, -3247.65, 6.03, 270.0),
        vector4(1195.74, -3253.39, 6.03, 270.0),
        vector4(1195.80, -3259.18, 6.03, 270.0),
        vector4(1187.97, -3265.27, 6.03, 270.0)
    },
    trailerSpawns = {
        vector4(1220.40, -3247.60, 6.03, 270.0),
        vector4(1220.40, -3253.39, 6.03, 270.0),
        vector4(1220.40, -3259.18, 6.03, 270.0),
        vector4(1227.80, -3265.10, 6.03, 270.0)
    }
}

Config.Vehicle = {
    platePrefix = 'HHLOG',
    warpIntoTruck = true,
    fuel = 100.0,
    deleteOnComplete = true,
    deleteOnCancel = true,
    keysEvent = 'vehiclekeys:client:SetOwner', -- common qb-vehiclekeys event
    fuelResource = 'LegacyFuel' -- ignored if resource is not started
}

Config.Waypoint = {
    -- This is the big one: manual GTA waypoint, not yellow job route.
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

Config.Trucks = {
    {
        id = 'phantom',
        label = 'Phantom Semi',
        model = 'phantom',
        trailerCapable = true,
        description = 'Standard semi truck for heavy freight.'
    },
    {
        id = 'packer',
        label = 'Packer Semi',
        model = 'packer',
        trailerCapable = true,
        description = 'Heavy road tractor with a wide turning feel.'
    },
    {
        id = 'hauler',
        label = 'Hauler Semi',
        model = 'hauler',
        trailerCapable = true,
        description = 'Classic cab-over semi for city work.'
    },
    {
        id = 'mule',
        label = 'Mule Box Truck',
        model = 'mule',
        trailerCapable = false,
        description = 'Medium box truck for local delivery jobs.'
    },
    {
        id = 'boxville',
        label = 'Boxville Delivery Van',
        model = 'boxville',
        trailerCapable = false,
        description = 'Smaller city delivery vehicle.'
    }
}

Config.Trailers = {
    {
        id = 'freight',
        label = 'Freight Trailer',
        model = 'trailers2',
        description = 'General freight box trailer.'
    },
    {
        id = 'utility',
        label = 'Utility Trailer',
        model = 'trailers',
        description = 'General purpose cargo trailer.'
    },
    {
        id = 'fuel',
        label = 'Fuel Tanker',
        model = 'tanker',
        description = 'Fuel and hazardous liquid hauling.'
    },
    {
        id = 'flatbed',
        label = 'Flatbed Trailer',
        model = 'trflat',
        description = 'Construction and oversized materials.'
    }
}

-- Coordinates are default GTA map locations. Swap these to your city/business locations as needed.
Config.Jobs = {
    {
        id = 'port_to_sandy_freight',
        label = 'Port Freight to Sandy',
        description = 'Haul freight from the docks to Sandy Shores.',
        type = 'trailer',
        allowedTrucks = { 'phantom', 'packer', 'hauler' },
        allowedTrailers = { 'freight', 'utility' },
        destination = vector3(1737.86, 3710.13, 34.14),
        pay = { min = 1500, max = 2300 }
    },
    {
        id = 'port_to_paleto_fuel',
        label = 'Fuel Run to Paleto',
        description = 'Deliver fuel north. Long run, better pay.',
        type = 'trailer',
        allowedTrucks = { 'phantom', 'packer', 'hauler' },
        allowedTrailers = { 'fuel' },
        destination = vector3(168.74, 6600.33, 31.85),
        pay = { min = 2400, max = 3600 }
    },
    {
        id = 'city_box_delivery',
        label = 'City Box Delivery',
        description = 'Local delivery with a box truck. No trailer required.',
        type = 'box',
        allowedTrucks = { 'mule', 'boxville' },
        allowedTrailers = {},
        destination = vector3(-705.87, -917.48, 19.21),
        pay = { min = 650, max = 950 }
    },
    {
        id = 'construction_flatbed',
        label = 'Construction Flatbed Haul',
        description = 'Deliver construction materials to the job site.',
        type = 'trailer',
        allowedTrucks = { 'phantom', 'packer', 'hauler' },
        allowedTrailers = { 'flatbed' },
        destination = vector3(1046.24, -501.33, 63.92),
        pay = { min = 1200, max = 1900 }
    },
    {
        id = 'airport_freight',
        label = 'Airport Freight Transfer',
        description = 'Move freight down to LSIA.',
        type = 'trailer',
        allowedTrucks = { 'phantom', 'packer', 'hauler' },
        allowedTrailers = { 'freight', 'utility' },
        destination = vector3(-1034.17, -2733.59, 20.17),
        pay = { min = 1000, max = 1600 }
    }
}

Config.CompanyDrivers = {
    enabled = true,
    drivers = {
        { id = 'rookie', label = 'Rookie Driver', cost = 2500, payoutBonus = 0.02, description = 'Cheap hire. Small company bonus.' },
        { id = 'pro', label = 'Professional Driver', cost = 7500, payoutBonus = 0.05, description = 'Solid driver. Better company bonus.' },
        { id = 'veteran', label = 'Veteran Driver', cost = 15000, payoutBonus = 0.10, description = 'Expensive, but worth it.' }
    }
}
