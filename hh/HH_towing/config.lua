Config = {}

-- HH_towing - Hallowed Hills Tow Job
-- Reworked progression towing job: repos/mechanic work first, flatbed and two-car recovery later.

Config.Branding = {
    Name = 'Hallowed Hills Towing',
    NotifyPrefix = '[HH Towing] ',
    MenuHeader = 'Hallowed Hills Towing',
}

-- No job restriction by default. Set to 'tow' later if you ever want to lock it again.
Config.RequiredJob = false

Config.UseTarget = GetConvar('UseTarget', 'false') == 'true'

Config.BailPrice = 250

-- NPC/menu behavior
-- true = do NOT auto-collect pay just because the player walks into the old HQ zone.
-- Use the NPC menu / target / E prompt to collect pay instead.
Config.DisableAutoPayZone = true

-- GPS behavior for scripted job blips.
-- This creates the same GPS waypoint line players expect, instead of only a map blip.
Config.JobGps = {
    Enabled = true,
    UsePlayerWaypointNative = true, -- SetNewWaypoint(x, y) for pickup/default dropoff job blips
    PickupBlipColour = 3,
    PickupRouteColour = 3,
    DropoffBlipColour = 3,
    DropoffRouteColour = 3,
    ReapplyRepeats = 4,
    ReapplyDelay = 250,
}

-- Starting NPC tow calls can automatically put the player into a truck spawned on the nearest roadway.
Config.DefaultTowVehicle = 'towtruck'
Config.AutoSpawnTruckOnNpcStart = true
Config.TowTruckRequestDistance = 45.0
Config.RoadSpawn = {
    Enabled = true,
    MaxAttempts = 20,
    ClearRadius = 6.0,
    ZOffset = 0.0,
}

-- Tow call vehicle/blip safety.
-- Some configured tow spots sit close to buildings/parking lots. When enabled, the job snaps
-- the pickup blip and spawned repo/wreck vehicles to the nearest vehicle road node so calls
-- do not spawn inside buildings.
Config.TowCallRoadSpawn = {
    Enabled = true,
    MaxAttempts = 30,
    ClearRadius = 5.0,
    RequireClearRoad = false,
    ZOffset = 0.0,
    ServerCoordOverrideDistance = 160.0, -- lets the server validate the road-snapped client pickup instead of the old inside-building coords
}

-- Player waypoint support.
-- Default behavior: set a normal GTA map waypoint BEFORE starting a tow job and that waypoint
-- becomes the custom drop-off destination. The pickup call still uses configured/random tow spots.
-- Set Mode = 'pickup' only if you want the older behavior where the waypoint is used as the pickup.
Config.PlayerWaypointTow = {
    Enabled = true,
    Mode = 'dropoff', -- 'dropoff' = waypoint becomes destination, 'pickup' = waypoint becomes pickup call
    RouteId = 'player_waypoint',
    ClearAtStart = false, -- keep the real player-created waypoint instead of deleting it at job start
    ClearAtStrap = false, -- keep the player-created waypoint visible when the vehicle is strapped
    KeepPlayerCreatedWaypoint = true, -- manual destinations are the actual waypoint the player marked on the map
    ClearAfterUse = false, -- keep the player's created waypoint visible after delivery unless you want the script to clear it
    SetWaypointOnPickup = true, -- re-adds the player waypoint to the custom destination after the car is hooked/strapped
    UsePurplePlayerWaypoint = true, -- manual drop-offs use the real player-created waypoint
    CreateCustomDropoffBlip = false, -- no fake custom drop-off blip for manual destinations
    ForcePlayerStyleWaypointBlip = false, -- no fake waypoint-looking backup marker; use the player's actual marker
    PlayerWaypointSprite = 8, -- kept only for older/fallback configs
    PlayerWaypointBlipColor = 83, -- kept only for older/fallback configs
    PlayerWaypointRouteColor = 83, -- kept only for older/fallback configs
    RouteRefreshRepeats = 12, -- retries the destination GPS flip for clients that keep the old pickup route for a tick
    RouteRefreshDelay = 250, -- ms between route refresh attempts
    UseNearestRoad = true,
    MaxRoadNodeAttempts = 25,
    RequireClearRoad = true,
    ZoneSize = 55.0,
    ServerSpawnDistance = 120.0,
    DropoffZoneSize = 45.0,
    DropoffServerDistance = 80.0,
    ZOffset = 0.0,
    Models = {
        'sultanrs',
        'zion',
        'oracle',
        'chino',
        'baller2',
        'stanier',
        'washington',
        'buffalo',
        'asea',
        'fq2',
        'jackal',
    },
}

Config.TowVehicleSearchDistance = 12.0
Config.TowAttachDistance = 11.0
Config.DropoffDistance = 25.0

-- Compatibility bridge for HH trailers / external strap resources.
-- This lets qb-towjob notice when another resource straps the tow-call vehicle onto the flatbed.
-- It keeps the player-created map waypoint as the destination and flips GPS when the strap happens.
Config.ExternalStrapBridge = {
    Enabled = true,
    NotifyDetected = true,
    ScanInterval = 750,
    UnstrapScanInterval = 1000,
    ScanRadius = 18.0,
    ServerRegisterExtraDistance = 12.0,
    AllowAnyVehicle = false, -- false = only the active tow-call model counts, safer for payouts
    AllowBedPositionFallback = true, -- detects HH trailers center-strap loads even when the other resource freezes instead of attaching
    BedPositionBox = {
        HalfWidth = 2.4,
        MinY = -5.8,
        MaxY = 1.2,
        MinZ = 0.3,
        MaxZ = 3.2,
    },
}


Config.Leveling = {
    Enabled = true,
    MaxLevel = 30,
    MetaKey = 'hh_towing',
    XPPerVehicleDefault = 100,
    -- XP needed to reach the next level. Formula makes level 1 fast and level 30 a real grind.
    XPForNextLevel = function(level)
        level = tonumber(level) or 1
        return math.floor(450 + (level * 175) + ((level - 1) * (level - 1) * 18))
    end,
}

Config.DefaultDifficulty = 'roadside'

-- Difficulty unlocks. The early game starts with roadside/mechanic work, then repo calls unlock shortly after.
-- Flatbed work unlocks later, and only the flatbed can carry two vehicles.
Config.Difficulties = {
    repo = {
        label = 'Repo Tow',
        description = 'Repo/impound calls. Uses the hook tow truck.',
        minLevel = 3,
        requiredVehicles = 1,
        payMultiplier = 0.95,
        xpPerVehicle = 90,
        blipLabel = 'HH Repo Pickup',
        callType = 'repo',
        crashDamage = false,
        mechanicWork = false,
        prepWorkLabel = 'Hooking repo vehicle',
        prepWorkTime = 4500,
        models = { 'asea', 'stanier', 'washington', 'sultanrs', 'zion', 'primo' },
    },
    roadside = {
        label = 'Roadside Breakdown',
        description = 'Starter disabled cars that need quick mechanic prep before towing.',
        minLevel = 1,
        requiredVehicles = 1,
        payMultiplier = 1.12,
        xpPerVehicle = 125,
        blipLabel = 'HH Roadside Breakdown',
        callType = 'mechanic',
        crashDamage = false,
        mechanicWork = true,
        prepWorkLabel = 'Checking fluids and securing wheels',
        prepWorkTime = 6500,
        models = { 'oracle', 'buffalo', 'jackal', 'chino', 'fq2', 'emperor' },
    },
    wreck_mech = {
        label = 'Wreck + Mechanic Work',
        description = 'Damaged single-car wrecks. Inspect, secure, and tow.',
        minLevel = 7,
        requiredVehicles = 1,
        payMultiplier = 1.35,
        xpPerVehicle = 170,
        blipLabel = 'HH Wreck Recovery',
        callType = 'wreck',
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Stabilizing wreck and attaching hook',
        prepWorkTime = 8000,
        models = { 'baller2', 'oracle', 'buffalo', 'feltzer2', 'jackal', 'intruder' },
    },
    heavy_single = {
        label = 'Heavy Single Recovery',
        description = 'Bigger one-car recoveries. Flatbed recommended, hook truck still works.',
        minLevel = 12,
        requiredVehicles = 1,
        payMultiplier = 1.65,
        xpPerVehicle = 225,
        blipLabel = 'HH Heavy Recovery',
        callType = 'heavy',
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Winching and securing heavy recovery',
        prepWorkTime = 9000,
        models = { 'baller2', 'fq2', 'granger', 'seminole', 'landstalker' },
    },
    flatbed_recovery = {
        label = 'Flatbed Recovery',
        description = 'Flatbed-only recovery work. Unlocks the safer bed-loading path.',
        minLevel = 15,
        requiredVehicles = 1,
        payMultiplier = 1.90,
        xpPerVehicle = 260,
        blipLabel = 'HH Flatbed Recovery',
        callType = 'flatbed',
        requiresFlatbed = true,
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Winching vehicle onto flatbed',
        prepWorkTime = 9000,
        models = { 'baller2', 'oracle', 'buffalo', 'jackal', 'granger', 'landstalker' },
    },
    two_car_crash = {
        label = 'Two-Car Crash Tow',
        description = 'Tow two crash vehicles from one scene. Flatbed only.',
        minLevel = 20,
        requiredVehicles = 2,
        payMultiplier = 2.75,
        xpPerVehicle = 290,
        blipLabel = 'HH Two-Car Crash',
        callType = 'two_car',
        requiresFlatbed = true,
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Securing crash vehicle to flatbed',
        prepWorkTime = 9500,
        models = { 'stanier', 'washington', 'asea', 'sultanrs', 'oracle', 'buffalo' },
        spawnOffsets = {
            { x = -2.2, y = 0.0, z = 0.0, heading = 18.0 },
            { x = 2.2, y = 3.5, z = 0.0, heading = 198.0 },
        },
    },
    pileup = {
        label = 'Pileup Recovery',
        description = 'Advanced two-vehicle crash recovery. Flatbed only.',
        minLevel = 25,
        requiredVehicles = 2,
        payMultiplier = 3.20,
        xpPerVehicle = 350,
        blipLabel = 'HH Pileup Recovery',
        callType = 'pileup',
        requiresFlatbed = true,
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Clearing pileup and loading flatbed',
        prepWorkTime = 10500,
        models = { 'baller2', 'fq2', 'oracle', 'buffalo', 'jackal', 'granger' },
        spawnOffsets = {
            { x = -2.6, y = -0.5, z = 0.0, heading = 35.0 },
            { x = 2.6, y = 4.2, z = 0.0, heading = 210.0 },
        },
    },
    elite = {
        label = 'Elite Recovery',
        description = 'Level 30 top-tier two-vehicle recovery. Flatbed only.',
        minLevel = 30,
        requiredVehicles = 2,
        payMultiplier = 3.75,
        xpPerVehicle = 440,
        blipLabel = 'HH Elite Recovery',
        callType = 'elite',
        requiresFlatbed = true,
        crashDamage = true,
        mechanicWork = true,
        prepWorkLabel = 'Elite recovery loading operation',
        prepWorkTime = 11500,
        models = { 'baller2', 'oracle', 'buffalo', 'jackal', 'granger', 'landstalker' },
        spawnOffsets = {
            { x = -2.8, y = -1.0, z = 0.0, heading = 45.0 },
            { x = 2.8, y = 4.6, z = 0.0, heading = 225.0 },
        },
    },
}

Config.DifficultyOrder = {
    'roadside',
    'repo',
    'wreck_mech',
    'heavy_single',
    'flatbed_recovery',
    'two_car_crash',
    'pileup',
    'elite',
}

Config.MultiTow = {
    AllowTwoVehicleCrashTows = true,
    SpawnSpacing = 3.0,
    LoadedReminder = true,
}



-- Hireable driver business system.
-- Drivers run passive tow calls every interval while the player is online.
-- They pay directly to bank and can also drip a little tow XP so the company feels alive.
Config.HireableDrivers = {
    Enabled = true,
    IntervalMinutes = 20,
    CheckIntervalSeconds = 60,
    OnlineOnly = true,
    MaxIntervalsAtOnce = 1, -- keeps rejoin/offline catchup from dumping huge money at once
    PayToBank = true,
    GiveTowXP = true,
    DriverXPPerInterval = 35,
    NotifyPayout = true,
    SlotsByLevel = {
        { level = 1, slots = 1 },
        { level = 5, slots = 2 },
        { level = 10, slots = 3 },
        { level = 15, slots = 4 },
        { level = 20, slots = 5 },
        { level = 25, slots = 6 },
        { level = 30, slots = 7 },
    },
    Drivers = {
        rookie_runner = {
            label = 'Rookie Runner',
            description = 'Cheap local calls and parking-lot breakdowns.',
            minLevel = 1,
            hireCost = 5000,
            payMin = 450,
            payMax = 700,
            vehicle = 'Repo Tow Truck',
        },
        city_hook = {
            label = 'City Hook',
            description = 'City breakdowns and quick impounds.',
            minLevel = 5,
            hireCost = 15000,
            payMin = 850,
            payMax = 1250,
            vehicle = 'City Hook Truck',
        },
        highway_wrecker = {
            label = 'Highway Wrecker',
            description = 'Longer-distance highway recovery calls.',
            minLevel = 10,
            hireCost = 35000,
            payMin = 1500,
            payMax = 2200,
            vehicle = 'Highway Wrecker',
        },
        heavy_hauler = {
            label = 'Heavy Hauler',
            description = 'Bigger jobs with better profit.',
            minLevel = 15,
            hireCost = 65000,
            payMin = 2400,
            payMax = 3300,
            vehicle = 'Heavy Wrecker',
        },
        crash_team = {
            label = 'Crash Team',
            description = 'Two-car crash support crew.',
            minLevel = 20,
            hireCost = 110000,
            payMin = 3600,
            payMax = 5000,
            vehicle = 'Crash Recovery Unit',
        },
        pileup_pro = {
            label = 'Pileup Pro',
            description = 'Advanced pileup recovery driver.',
            minLevel = 25,
            hireCost = 175000,
            payMin = 5200,
            payMax = 7000,
            vehicle = 'Rotator Support',
        },
        elite_operator = {
            label = 'Elite Operator',
            description = 'Top-tier Hallowed Hills recovery operator.',
            minLevel = 30,
            hireCost = 250000,
            payMin = 7500,
            payMax = 10000,
            vehicle = 'Elite Recovery Rig',
        },
    },
    DriverOrder = {
        'rookie_runner',
        'city_hook',
        'highway_wrecker',
        'heavy_hauler',
        'crash_team',
        'pileup_pro',
        'elite_operator',
    },
}

Config.Payment = {
    MinPerTow = 1050,
    MaxPerTow = 1450,
    TaxPercent = 0,
    Bonus = {
        [3] = 250,
        [5] = 650,
        [10] = 1500,
        [15] = 2600,
        [20] = 4000,
    },
}

Config.Rewards = {
    CryptostickChance = 25, -- percent chance when an NPC tow vehicle is hooked correctly
}

Config.DepotPed = {
    enabled = true,
    model = 's_m_y_xmech_02',
    coords = vector4(471.72, -1310.55, 29.22, 114.50),
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    fallbackKey = true,
    distance = 2.5,
}

-- Tow vehicle progression. Capacity is enforced: hook/wrecker trucks are single-car only.
-- Flatbed unlocks later and is the only vehicle allowed to carry two vehicles.
Config.TowVehicles = {
    towtruck = {
        label = 'Repo Tow Truck',
        description = 'Starter hook truck for repos and light wreck work.',
        minLevel = 1,
        capacity = 1,
        attachMode = 'hook',
    },
    towtruck2 = {
        label = 'Wrecker Tow Truck',
        description = 'Stronger single-car hook truck for roadside and wreck calls.',
        minLevel = 8,
        capacity = 1,
        attachMode = 'hook',
    },
    flatbed = {
        label = 'Flatbed',
        description = 'Unlocked later. Can haul one or two vehicles when HH trailers straps them down.',
        minLevel = 15,
        capacity = 2,
        attachMode = 'flatbed',
    },
}

Config.VehicleOrder = {
    'towtruck',
    'towtruck2',
    'flatbed',
}

-- Backward-compatible vehicle display table used by older qb-towjob events.
Config.Vehicles = {
    ['towtruck'] = 'Repo Tow Truck',
    ['towtruck2'] = 'Wrecker Tow Truck',
    ['flatbed'] = 'Flatbed',
}

-- Visible hook prop for hook-style tow trucks. It attaches to the towed vehicle so the tow hook
-- looks connected to the car instead of the car magically floating behind the truck.
Config.TowHook = {
    Enabled = true,
    Model = 'prop_rope_hook_01',
    TargetBone = 'bodyshell',
    TargetOffset = {
        x = 0.0,
        y = -2.65,
        z = 0.35,
        rotX = 90.0,
        rotY = 0.0,
        rotZ = 0.0,
    },
}

-- Tow attachment offsets. Hook trucks pull from the rear; flatbed has two separate slots.
Config.AttachOffsets = {
    default = {
        mode = 'hook',
        bone = 'bodyshell',
        x = 0.0,
        y = -5.7,
        z = 0.55,
        rotX = 0.0,
        rotY = 0.0,
        rotZ = 0.0,
    },
    towtruck = {
        mode = 'hook',
        bone = 'bodyshell',
        x = 0.0,
        y = -5.8,
        z = 0.65,
        rotX = 0.0,
        rotY = 0.0,
        rotZ = 0.0,
    },
    towtruck2 = {
        mode = 'hook',
        bone = 'bodyshell',
        x = 0.0,
        y = -5.5,
        z = 0.60,
        rotX = 0.0,
        rotY = 0.0,
        rotZ = 0.0,
    },
    flatbed = {
        mode = 'flatbed',
        bone = 'bodyshell',
        x = 0.0,
        y = -2.35,
        z = 1.15,
        rotX = 0.0,
        rotY = 0.0,
        rotZ = 0.0,
        slots = {
            [1] = { x = 0.0, y = -2.35, z = 1.15, rotX = 0.0, rotY = 0.0, rotZ = 0.0 },
            [2] = { x = 0.0, y = -5.80, z = 1.15, rotX = 0.0, rotY = 0.0, rotZ = 0.0 },
        },
    },
}

Config.UnloadOffset = {
    boneIndex = 20,
    x = 0.0,
    y = -15.0,
    z = 1.0,
    rotX = 0.0,
    rotY = 0.0,
    rotZ = 0.0,
}

Config.Locations = {
    ['main'] = {
        label = 'Hallowed Hills Towing HQ',
        coords = vector4(471.39, -1311.03, 29.21, 114.50),
    },
    ['vehicle'] = {
        label = 'HH Tow Truck Garage',
        coords = vector4(489.65, -1331.82, 29.33, 306.50),
    },
    ['dropoff'] = {
        label = 'HH Tow Drop Off',
        coords = vector3(491.00, -1314.69, 29.25),
    },
    ['towspots'] = {
        [1] =  {name = 'towspot_1', model = 'sultanrs', coords = vector4(-2480.8720703125, -211.96409606934, 17.397672653198, 0.0)},
        [2] =  {name = 'towspot_2', model = 'zion', coords = vector4(-2723.392578125, 13.207388877869, 15.12806892395, 0.0)},
        [3] =  {name = 'towspot_3', model = 'oracle', coords = vector4(-3169.6235351563, 976.18127441406, 15.038360595703, 0.0)},
        [4] =  {name = 'towspot_4', model = 'chino', coords = vector4(-3139.7568359375, 1078.7182617188, 20.189767837524, 0.0)},
        [5] =  {name = 'towspot_5', model = 'baller2', coords = vector4(-1656.9357910156, -246.16479492188, 54.510955810547, 0.0)},
        [6] =  {name = 'towspot_6', model = 'stanier', coords = vector4(-1586.6560058594, -647.56115722656, 29.441320419312, 0.0)},
        [7] =  {name = 'towspot_7', model = 'washington', coords = vector4(-1036.1470947266, -491.05856323242, 36.214912414551, 0.0)},
        [8] =  {name = 'towspot_8', model = 'buffalo', coords = vector4(-1029.1884765625, -475.53167724609, 36.416831970215, 0.0)},
        [9] =  {name = 'towspot_9', model = 'feltzer2', coords = vector4(75.212287902832, 164.8522644043, 104.69123077393, 0.0)},
        [10] = {name = 'towspot_10', model = 'asea', coords = vector4(-534.60491943359, -756.71801757813, 31.599143981934, 0.0)},
        [11] = {name = 'towspot_11', model = 'fq2', coords = vector4(487.24212646484, -30.827201843262, 88.856712341309, 0.0)},
        [12] = {name = 'towspot_12', model = 'jackal', coords = vector4(-772.20111083984, -1281.8114013672, 4.5642876625061, 0.0)},
        [13] = {name = 'towspot_13', model = 'sultanrs', coords = vector4(-663.84173583984, -1206.9936523438, 10.171216011047, 0.0)},
        [14] = {name = 'towspot_14', model = 'zion', coords = vector4(719.12451171875, -767.77545166016, 24.892364501953, 0.0)},
        [15] = {name = 'towspot_15', model = 'oracle', coords = vector4(-970.95465087891, -2410.4453125, 13.344270706177, 0.0)},
        [16] = {name = 'towspot_16', model = 'chino', coords = vector4(-1067.5234375, -2571.4064941406, 13.211874008179, 0.0)},
        [17] = {name = 'towspot_17', model = 'baller2', coords = vector4(-619.23968505859, -2207.2927246094, 5.5659561157227, 0.0)},
        [18] = {name = 'towspot_18', model = 'stanier', coords = vector4(1192.0831298828, -1336.9086914063, 35.106426239014, 0.0)},
        [19] = {name = 'towspot_19', model = 'washington', coords = vector4(-432.81033325195, -2166.0505371094, 9.8885231018066, 0.0)},
        [20] = {name = 'towspot_20', model = 'buffalo', coords = vector4(-451.82403564453, -2269.34765625, 7.1719741821289, 0.0)},
        [21] = {name = 'towspot_21', model = 'asea', coords = vector4(938.5804, -2197.4758, 30.5395, 303.0119)}, -- road-snapped at runtime; old spot was too close to building
        [22] = {name = 'towspot_22', model = 'fq2', coords = vector4(-556.11486816406, -1794.7312011719, 22.043060302734, 0.0)},
        [23] = {name = 'towspot_23', model = 'jackal', coords = vector4(591.73504638672, -2628.2197265625, 5.5735430717468, 0.0)},
        [24] = {name = 'towspot_24', model = 'sultanrs', coords = vector4(1654.515625, -2535.8325195313, 74.491394042969, 0.0)},
        [25] = {name = 'towspot_25', model = 'oracle', coords = vector4(1642.6146240234, -2413.3159179688, 93.139915466309, 0.0)},
        [26] = {name = 'towspot_26', model = 'chino', coords = vector4(1371.3223876953, -2549.525390625, 47.575256347656, 0.0)},
        [27] = {name = 'towspot_27', model = 'baller2', coords = vector4(383.83779907227, -1652.8695068359, 37.278503417969, 0.0)},
        [28] = {name = 'towspot_28', model = 'stanier', coords = vector4(27.219129562378, -1030.8818359375, 29.414621353149, 0.0)},
        [29] = {name = 'towspot_29', model = 'washington', coords = vector4(229.26435852051, -365.91101074219, 43.750762939453, 0.0)},
        [30] = {name = 'towspot_30', model = 'asea', coords = vector4(-85.809432983398, -51.665500640869, 61.10591506958, 0.0)},
        [31] = {name = 'towspot_31', model = 'fq2', coords = vector4(-4.5967531204224, -670.27124023438, 31.85863494873, 0.0)},
        [32] = {name = 'towspot_32', model = 'oracle', coords = vector4(-111.89884185791, 91.96940612793, 71.080169677734, 0.0)},
        [33] = {name = 'towspot_33', model = 'zion', coords = vector4(-314.26129150391, -698.23309326172, 32.545776367188, 0.0)},
        [34] = {name = 'towspot_34', model = 'buffalo', coords = vector4(-366.90979003906, 115.53963470459, 65.575706481934, 0.0)},
        [35] = {name = 'towspot_35', model = 'fq2', coords = vector4(-592.06726074219, 138.20733642578, 60.074813842773, 0.0)},
        [36] = {name = 'towspot_36', model = 'zion', coords = vector4(-1613.8572998047, 18.759860992432, 61.799819946289, 0.0)},
        [37] = {name = 'towspot_37', model = 'baller2', coords = vector4(-1709.7995605469, 55.105819702148, 65.706237792969, 0.0)},
        [38] = {name = 'towspot_38', model = 'chino', coords = vector4(-521.88830566406, -266.7805480957, 34.940990447998, 0.0)},
        [39] = {name = 'towspot_39', model = 'washington', coords = vector4(-451.08666992188, -333.52026367188, 34.021533966064, 0.0)},
        [40] = {name = 'towspot_40', model = 'baller2', coords = vector4(322.36480712891, -1900.4990234375, 25.773607254969, 0.0)},
    }
}
