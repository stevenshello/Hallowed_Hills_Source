Config = {}

Config.Debug = false

Config.CoreName = 'qb-core'
Config.MenuName = 'qb-menu'
Config.TargetName = 'qb-target'

-- Target and E-key can both be active. E fallback is intentionally always-on by default
-- because some servers run qb-target but still want keyboard interaction at job NPCs.
Config.EnableTarget = true
Config.EnableEKeyFallback = true
Config.CommandOpenDistance = 12.0

-- When true, every depot blip keeps its own map position but shares one pause-map legend entry.
-- Turn this off if you want labels like "HH Auto Parts - Paleto" to show separately again.
Config.CombineDepotBlipLegend = true
Config.CombinedDepotBlipLabel = 'HH Auto Parts Delivery'

Config.Branding = {
    Prefix = 'HH Auto Parts',
    Header = '🟣 HH Auto Parts Delivery',
    NotifyPrefix = 'HH Auto Parts',
    MenuSubText = 'Hallowed Hills parts courier work',
}

-- Job access. Set RequireJob = true if you want only mechanics/parts workers to use it.
Config.Access = {
    RequireJob = false,
    AllowedJobs = {
        mechanic = true,
        tuner = true,
        tow = true,
    }
}

-- Depot defaults are inherited by every depot below.
-- To add future depots, copy one Config.Depots entry and change id/label/npc/vehicleSpawn/routes.
Config.DepotDefaults = {
    NPC = {
        enabled = true,
        model = 's_m_m_autoshop_02',
        scenario = 'WORLD_HUMAN_CLIPBOARD',

        -- useGroundSnap is false because Blaine County/MLO collision can report bad roof/prop ground Z.
        -- More negative zOffset = lower ped. Positive zOffset = higher ped.
        zOffset = 0.0,
        useGroundSnap = false,
        heightTuneStep = 0.10,

        targetIcon = 'fas fa-boxes-stacked',
        targetLabel = 'Auto Parts Delivery',
        fallbackDistance = 2.2,
    },
    Blip = {
        enabled = true,
        sprite = 67,
        color = 27,
        scale = 0.75,
    },
    VehicleSpawn = {
        clearRadius = 5.0,
        platePrefix = 'HHAP',
        fullFuel = true,
    }
}

-- Uses SetNewWaypoint so GPS behaves like a player-created waypoint instead of only a yellow job route.
Config.UseManualPlayerWaypoint = true
Config.UseYellowRouteLine = false
Config.DeliveryMarker = true
Config.RequireWorkVehicleForDelivery = true
Config.RequireOutOfVehicleToDeliver = false
Config.DeliveryInteractDistance = 5.5
Config.VehicleDeliveryDistance = 28.0
Config.ReturnDistance = 10.0
Config.ControlKey = 38 -- E

Config.Pay = {
    Account = 'bank',
    LevelMultiplierPerLevel = 0.018, -- 1.8% pay bump per level
    CompletionLevelMultiplierPerLevel = 0.012,
}

Config.Leveling = {
    MaxLevel = 30,
    BaseXPForNextLevel = 450,
    ExtraXPPerLevel = 95,
}

Config.ServerValidation = {
    DropRadius = 28.0,
    ReturnRadius = 22.0,
    MinSecondsBetweenDrops = 8,
}

Config.Vehicles = {
    {
        id = 'burrito3',
        label = 'Burrito Parts Van',
        model = 'burrito3',
        unlockLevel = 1,
        description = 'Starter delivery van. Easy to drive for tight local runs.',
    },
    {
        id = 'speedo',
        label = 'Speedo Courier Van',
        model = 'speedo',
        unlockLevel = 5,
        description = 'Better all-around van for county routes.',
    },
    {
        id = 'boxville2',
        label = 'Boxville Utility Truck',
        model = 'boxville2',
        unlockLevel = 12,
        description = 'Bigger truck for heavier auto parts loads.',
    },
    {
        id = 'mule3',
        label = 'Mule Parts Box Truck',
        model = 'mule3',
        unlockLevel = 22,
        description = 'End-game bulk parts truck. Bigger payouts, slower handling.',
    },
}

-- Multi-depot setup. Each depot has its own NPC, blip, vehicle spawn, and route board.
-- All route drop coords below are intentionally exterior/roadside/loading-lot coords so vans can reach them.
Config.Depots = {
    {
        id = 'paleto',
        label = 'Paleto Auto Parts Depot',
        menuHeader = '🟣 Paleto Auto Parts Depot',
        npc = {
            coords = vector4(-193.2644, 6268.5571, 31.4893, 47.8147),
            zOffset = 0.0,
            useGroundSnap = false,
            targetLabel = 'Paleto Auto Parts Delivery',
        },
        blip = {
            label = 'HH Auto Parts - Paleto', -- Used only when Config.CombineDepotBlipLegend = false
        },
        vehicleSpawn = {
            coords = vector4(-193.4777, 6280.1743, 31.4893, 343.2136),
        },
        routes = {
            {
                id = 'paleto_local_parts',
                label = 'Paleto Local Parts Loop',
                unlockLevel = 1,
                recommendedVehicle = 'burrito3',
                minPay = 450,
                maxPay = 675,
                xpPerDrop = 75,
                completionBonus = 550,
                completionXP = 145,
                description = 'Short Paleto drops for shops, sheriff fleet work, and local service bays.',
                drops = {
                    { label = 'Paleto Service Bay Parts Counter', coords = vector3(-233.58, 6242.02, 31.49) },
                    { label = 'Paleto Sheriff Fleet Locker', coords = vector3(-452.86, 6031.74, 31.34) },
                    { label = 'Cluckin Bell Maintenance Cage', coords = vector3(-74.11, 6250.78, 31.09) },
                    { label = 'Paleto Lumber Yard Repair Shed', coords = vector3(-593.87, 5294.35, 70.21) },
                }
            },
            {
                id = 'paleto_coastal_service',
                label = 'North Coast Service Run',
                unlockLevel = 7,
                recommendedVehicle = 'speedo',
                minPay = 775,
                maxPay = 1175,
                xpPerDrop = 120,
                completionBonus = 1100,
                completionXP = 245,
                description = 'Longer north-coast work around Paleto, Procopio, and coastal utility stops.',
                drops = {
                    { label = 'Procopio Truck Service Drop', coords = vector3(-65.07, 6515.91, 31.49) },
                    { label = 'Paleto Truck Stop Storage', coords = vector3(166.73, 6613.68, 31.82) },
                    { label = 'North Coast Utility Garage', coords = vector3(-312.36, 6208.38, 31.48) },
                    { label = 'Grapeseed Connector Tow Parts', coords = vector3(1654.88, 3802.55, 34.74) },
                    { label = 'Paleto Depot Return Manifest', coords = vector3(-193.26, 6268.56, 31.49) },
                }
            },
            {
                id = 'paleto_blaine_bulk',
                label = 'Paleto Blaine Bulk Contract',
                unlockLevel = 18,
                recommendedVehicle = 'boxville2',
                minPay = 1450,
                maxPay = 2050,
                xpPerDrop = 190,
                completionBonus = 2150,
                completionXP = 410,
                description = 'Bigger county order using the Paleto depot as the north-side supply hub.',
                drops = {
                    { label = 'Paleto Fleet Loading Dock', coords = vector3(-182.76, 6284.79, 31.49) },
                    { label = 'Logging Equipment Repair Bay', coords = vector3(-588.55, 5333.57, 70.21) },
                    { label = 'Bayview Lodge Maintenance', coords = vector3(-695.63, 5802.42, 17.33) },
                    { label = 'North Chumash Parts Drop', coords = vector3(-2194.35, 4265.38, 48.06) },
                    { label = 'Paleto Highway Fleet Return', coords = vector3(-128.42, 6393.52, 31.49) },
                }
            },
        }
    },
    {
        id = 'grapeseed',
        label = 'Grapeseed / Sandy Auto Parts Depot',
        menuHeader = '🟣 Grapeseed / Sandy Auto Parts Depot',
        npc = {
            coords = vector4(2511.3945, 4109.2051, 38.5756, 52.2911),
            zOffset = 0.0,
            useGroundSnap = false,
            targetLabel = 'Grapeseed Auto Parts Delivery',
        },
        blip = {
            label = 'HH Auto Parts - Grapeseed', -- Used only when Config.CombineDepotBlipLegend = false
        },
        vehicleSpawn = {
            coords = vector4(2514.7217, 4120.1440, 38.5355, 152.4833),
        },
        routes = {
            {
                id = 'grapeseed_farm_parts',
                label = 'Grapeseed Farm Parts Loop',
                unlockLevel = 1,
                recommendedVehicle = 'burrito3',
                minPay = 425,
                maxPay = 650,
                xpPerDrop = 75,
                completionBonus = 525,
                completionXP = 140,
                description = 'Short local farm and ranch parts drops around Grapeseed. Starter-friendly and close to the depot.',
                drops = {
                    { label = 'Grapeseed Tractor Repair Shed', coords = vector3(2542.34, 4672.11, 34.08) },
                    { label = 'Farm Equipment Barn', coords = vector3(2439.76, 4977.59, 46.81) },
                    { label = 'Crop Duster Hangar Parts Crate', coords = vector3(2132.57, 4783.24, 40.97) },
                    { label = 'O’Neil Ranch Workbench', coords = vector3(2466.54, 4077.12, 37.06) },
                }
            },
            {
                id = 'sandy_service_run',
                label = 'Sandy Shores Service Run',
                unlockLevel = 6,
                recommendedVehicle = 'speedo',
                minPay = 750,
                maxPay = 1125,
                xpPerDrop = 120,
                completionBonus = 1000,
                completionXP = 235,
                description = 'Parts for Sandy repair shops, sheriff fleet work, and airfield maintenance.',
                drops = {
                    { label = 'Sandy Auto Bay', coords = vector3(1188.12, 2635.84, 37.75) },
                    { label = 'Sandy Airfield Maintenance', coords = vector3(1739.86, 3289.01, 41.13) },
                    { label = 'Sheriff Fleet Parts Drop', coords = vector3(1864.32, 3706.87, 33.45) },
                    { label = 'Marina Boat Trailer Repair', coords = vector3(1302.62, 4311.87, 37.99) },
                }
            },
            {
                id = 'alamo_route68_bulk',
                label = 'Alamo & Route 68 Bulk Supply',
                unlockLevel = 14,
                recommendedVehicle = 'boxville2',
                minPay = 1250,
                maxPay = 1800,
                xpPerDrop = 175,
                completionBonus = 1750,
                completionXP = 350,
                description = 'Heavier boxes for the Alamo Sea, Harmony, and Route 68 repair yards. More miles, better money.',
                drops = {
                    { label = 'Ace Liquor Utility Garage', coords = vector3(1389.65, 3600.65, 34.98) },
                    { label = 'Sandy Impound Parts Cage', coords = vector3(1721.78, 3713.55, 34.20) },
                    { label = 'Harmony Scrap Counter', coords = vector3(544.02, 2662.23, 42.16) },
                    { label = 'Route 68 Repair Drop', coords = vector3(1178.57, 2650.72, 37.82) },
                    { label = 'Alamo Boat Service Parts', coords = vector3(720.31, 4098.38, 34.98) },
                }
            },
            {
                id = 'county_fleet_contract',
                label = 'Blaine County Fleet Contract',
                unlockLevel = 24,
                recommendedVehicle = 'mule3',
                minPay = 1900,
                maxPay = 2700,
                xpPerDrop = 235,
                completionBonus = 3100,
                completionXP = 550,
                description = 'High-level county contract. Big rural loop, no city haul, all local Blaine County stops.',
                drops = {
                    { label = 'Grapeseed Fleet Manifest', coords = vector3(2514.72, 4120.14, 38.54) },
                    { label = 'Sandy Heavy Equipment Yard', coords = vector3(1974.45, 3773.18, 32.19) },
                    { label = 'Trevor’s Airfield Parts Locker', coords = vector3(1712.05, 3256.82, 41.11) },
                    { label = 'Stab City Trailer Repair', coords = vector3(73.92, 3703.33, 39.75) },
                    { label = 'Grapeseed Farm Return Order', coords = vector3(2315.92, 4883.19, 41.81) },
                    { label = 'Depot Return Manifest', coords = vector3(2514.72, 4120.14, 38.54) },
                }
            },
        }
    },
    {
        id = 'los_santos',
        label = 'Los Santos Auto Parts Depot',
        menuHeader = '🟣 Los Santos Auto Parts Depot',
        npc = {
            coords = vector4(288.0966, -1725.7249, 29.3410, 210.7970),
            zOffset = 0.0,
            useGroundSnap = false,
            targetLabel = 'Los Santos Auto Parts Delivery',
        },
        blip = {
            label = 'HH Auto Parts - Los Santos', -- Used only when Config.CombineDepotBlipLegend = false
        },
        vehicleSpawn = {
            coords = vector4(296.2025, -1733.0852, 28.9305, 313.3427),
        },
        routes = {
            {
                id = 'ls_southside_shop_loop',
                label = 'Southside Shop Parts Loop',
                unlockLevel = 1,
                recommendedVehicle = 'burrito3',
                minPay = 475,
                maxPay = 725,
                xpPerDrop = 80,
                completionBonus = 600,
                completionXP = 150,
                description = 'Quick city drops around Davis, Strawberry, and nearby neighborhood repair bays.',
                drops = {
                    { label = 'Davis Corner Repair Shelf', coords = vector3(385.96, -1616.04, 29.29) },
                    { label = 'Strawberry Parts Counter', coords = vector3(276.02, -1819.02, 26.90) },
                    { label = 'Rancho Tire Rack Drop', coords = vector3(485.24, -1884.27, 26.09) },
                    { label = 'South LS Tow Parts Cage', coords = vector3(407.04, -1637.40, 29.29) },
                }
            },
            {
                id = 'ls_central_service_run',
                label = 'Central LS Service Run',
                unlockLevel = 7,
                recommendedVehicle = 'speedo',
                minPay = 825,
                maxPay = 1250,
                xpPerDrop = 125,
                completionBonus = 1150,
                completionXP = 250,
                description = 'Busy city service route through La Mesa, Pillbox, Little Seoul, and Mirror Park shops.',
                drops = {
                    { label = 'La Mesa Auto Bay', coords = vector3(724.98, -1082.68, 22.17) },
                    { label = 'Pillbox Fleet Garage', coords = vector3(229.47, -806.92, 30.55) },
                    { label = 'Little Seoul Import Parts', coords = vector3(-715.26, -917.21, 19.21) },
                    { label = 'Mirror Park Service Locker', coords = vector3(1136.76, -776.06, 57.60) },
                    { label = 'Depot Return Manifest', coords = vector3(288.10, -1725.72, 29.34) },
                }
            },
            {
                id = 'ls_fleet_supply_contract',
                label = 'Los Santos Fleet Supply Contract',
                unlockLevel = 16,
                recommendedVehicle = 'boxville2',
                minPay = 1400,
                maxPay = 2100,
                xpPerDrop = 190,
                completionBonus = 2250,
                completionXP = 425,
                description = 'Bigger boxes for city fleet garages, impound yards, and service contractors.',
                drops = {
                    { label = 'Davis City Fleet Garage', coords = vector3(404.38, -1631.17, 29.29) },
                    { label = 'Mission Row Maintenance Bay', coords = vector3(452.53, -1018.38, 28.48) },
                    { label = 'Vespucci Tow Yard Parts Desk', coords = vector3(-1072.56, -1266.48, 5.85) },
                    { label = 'Downtown Cab Fleet Supplies', coords = vector3(910.92, -172.11, 74.11) },
                    { label = 'El Burro Heights Yard Drop', coords = vector3(1191.95, -3104.01, 5.60) },
                }
            },
            {
                id = 'ls_port_industrial_bulk',
                label = 'Port & Industrial Bulk Run',
                unlockLevel = 25,
                recommendedVehicle = 'mule3',
                minPay = 2100,
                maxPay = 3050,
                xpPerDrop = 245,
                completionBonus = 3400,
                completionXP = 585,
                description = 'High-level Los Santos haul covering docks, LSIA service, Elysian Island, and heavy industrial shops.',
                drops = {
                    { label = 'Elysian Island Heavy Parts', coords = vector3(991.43, -2506.22, 28.30) },
                    { label = 'Port Container Service Cage', coords = vector3(964.21, -2987.93, 5.90) },
                    { label = 'LSIA Ground Fleet Shop', coords = vector3(-1034.72, -2733.66, 20.17) },
                    { label = 'La Puerta Marina Trailer Repair', coords = vector3(-794.44, -1297.43, 5.00) },
                    { label = 'Cypress Flats Industrial Garage', coords = vector3(849.88, -2094.18, 30.26) },
                    { label = 'Los Santos Depot Return Order', coords = vector3(296.20, -1733.09, 28.93) },
                }
            },
        }
    },

}

Config.Drivers = {
    enabled = true,
    tickMinutes = 20,
    baseHireCost = 8500,
    extraCostPerDriver = 4500,
    basePayPerDriver = 420,
    levelPayMultiplier = 0.02,
    xpPerDriverTick = 18,
    maxDriversByLevel = {
        { level = 1, max = 0 },
        { level = 5, max = 1 },
        { level = 10, max = 2 },
        { level = 16, max = 3 },
        { level = 23, max = 4 },
        { level = 30, max = 5 },
    }
}
