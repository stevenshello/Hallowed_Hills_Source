Config = {}

-- Hallowed Hills branding
Config.ResourcePrefix = 'hh_train_conductor'
Config.JobName = 'trainconductor'

-- Set false while testing. Set true after adding the job to qb-core/shared/jobs.lua.
Config.RequireJob = false
Config.RequireOnDuty = false

-- qb-target/qb-menu are optional, but recommended.
Config.UseQbTarget = true
Config.UseQbMenu = true

-- This creates a normal player waypoint to the next stop instead of forcing a yellow job GPS route.
Config.UseManualWaypoint = true
Config.ShowStopBlips = true
Config.DrawStopMarker = true

-- Metro/train blip styling
-- Sprite 795 is used as the dedicated train/metro-style icon for this resource.
Config.MetroBlip = {
    sprite = 795,
    color = 46,
    scale = 0.82
}

Config.StopBlip = {
    enabled = true,
    sprite = Config.MetroBlip.sprite,
    color = Config.MetroBlip.color,
    scale = 0.78,
    labelPrefix = 'HH Metro Stop: '
}

Config.ActiveTrainBlip = {
    enabled = true,
    sprite = Config.MetroBlip.sprite,
    color = Config.MetroBlip.color,
    scale = 0.90,
    label = 'HH Metro Train',
    shortRange = false,
    flashOnSpawn = true
}

-- Metro loop build
-- MAJOR MODEL NOTE:
-- This version is intentionally locked to the real LS Metro train model for the subway loop.
-- On this server build, train variations 24/25/26 can spawn freight, so metro routes validate
-- the lead model against Config.MetroTrainLeadModels before accepting/registering the job train.
-- If you later stream a custom/add-on metro model, add its model name to Config.TrainModels and Config.MetroTrainLeadModels.
Config.DefaultRailType = 'metro' -- 'metro' or 'freight'
Config.ShowMetroRoutes = true
Config.ShowHiddenRoutes = false
Config.FreightTrainVariation = 0 -- standard freight engine consist
Config.MetroTrainVariation = 21 -- true LS metrotrain on this server build. 24/25/26 can spawn freight consists instead.
Config.ForceFreightVariation = false -- do not force freight; this build is meant to run metro trains
Config.UseSpawnFallbacks = true
Config.SetTrainHeadingAfterSpawn = false -- train native decides rail heading better than forced heading

-- Known spawn points for the metro loop. These are on the underground/city metro rail network.
-- Service Station is first because GHOST wants the conductor/job hub there.
Config.SpawnFallbacks = {
    metro = {
        vector4(-535.0954, -1284.3435, 25.5131, 346.1154), -- Service Station Outbound / HH Metro hub
        vector4(-886.2852, -2305.1472, -13.0308, 145.2530), -- LSIA Parking
        vector4(-1079.2676, -2698.6262, -8.7106, 113.3418), -- LSIA Terminal 4
        vector4(277.7878, -1209.5002, 38.0744, 306.9579), -- Strawberry Station
        vector4(-501.5036, -680.3764, 10.4675, 270.1558), -- Little Seoul outbound
        vector4(103.4025, -1721.7268, 28.6046, 226.8799), -- Davis outbound
    },
    freight = {
        vector4(667.62, -1268.48, 25.18, 0.0), -- LS freight / La Mesa surface rail area
        vector4(2573.34, 2804.58, 37.96, 0.0), -- Davis Quartz / county freight rail
        vector4(2002.31, 3612.49, 38.85, 0.0), -- Sandy rail area
        vector4(2467.64, 4972.80, 45.08, 0.0), -- Grapeseed rail siding
        vector4(-132.82, 6250.95, 31.49, 0.0), -- Paleto rail platform area
    }
}

-- Train behavior
Config.DisableAmbientTrainsDuringJob = true
Config.DefaultTrainVariation = Config.MetroTrainVariation
-- Keep metro strict. On this build, variations 24/25/26 can spawn freight trains, so do not use them as metro fallbacks.
Config.MetroTrainVariationFallbacks = { 21 }
Config.MetroSingleCarVariation = 21
Config.DefaultTrainDirection = true
Config.CruiseSpeed = 44.704 -- about 100 MPH route ceiling; level/route caps control actual speed
Config.MaxManualSpeed = 44.704 -- about 100 MPH top job speed at level 30
Config.MinCruiseSpeed = 2.25 -- about 5 MPH
Config.SpeedDisplayUnit = 'mph'
Config.SpeedCommandUnit = 'mph'
Config.NativeSpeedToMph = 2.236936
Config.MphToNativeSpeed = 0.44704
Config.ManualThrottleRate = 0.42
Config.ManualBrakeRate = 0.85
Config.EmergencyBrakeRate = 2.25
Config.AutoPutPlayerInTrainCab = true
Config.ManualDriveEnabled = true
Config.AutoResumeAfterStop = false -- false = player must throttle or press B/rail menu after each stop
Config.ShowTrainControlHelp = true
Config.TrainControlHelpText = '~p~HH Metro~s~  W: Throttle | S: Brake | SPACE: Emergency brake | B: Level Cruise | R: Reverse | E: Service stop'

-- Reverse behavior
-- Set ReverseMatchForwardSpeed = true to let reverse use the same speed cap/cruise defaults as forward.
Config.ReverseEnabled = true
Config.ReverseRequiresStopped = true
Config.ReverseToggleMaxSpeed = 0.9
Config.ReverseMatchForwardSpeed = true
Config.MaxReverseSpeed = 5.5
Config.ReverseThrottleRate = 0.18
Config.ReverseBrakeRate = 0.34
Config.ReverseCruiseSpeed = 3.5
Config.AllowReverseCruise = true
Config.ReverseCanExitPlatformStop = true
Config.UseSetTrainDirectionNative = false
Config.NotifyReverseWarnings = true
Config.ApproachSpeed = 17.88 -- about 40 MPH near platforms; still fast enough that it does not crawl forever
Config.SlowDistance = 135.0 -- keeps slowdown later on the metro loop; do not push this back to 600m
Config.StopDistance = 6.0 -- emergency/hard stop marker zone only
Config.ServiceDistance = 48.0 -- station zone around exact rail/platform coords
Config.AutoSlowNearStops = true
Config.AutoHardStopAtWaypoint = false -- legacy hard-stop disabled; the smarter auto-stop below handles station stopping
Config.AutoStopAtStations = true -- v29: train automatically brakes and stops at each route waypoint
Config.AutoStopBrakeDistance = 42.0 -- final braking starts this close to the waypoint
Config.AutoStopFinalDistance = 9.0 -- train is force-stopped only right at the waypoint, not a block early
Config.AutoStopCreepSpeed = 3.58 -- about 8 MPH while creeping into the final marker
Config.AutoStopMinTriggerSpeed = 0.35 -- ignore auto-stop when already basically parked
Config.AutoStopNotify = true
Config.WrongLineAssistDistance = 90.0 -- fallback if the marker is slightly off from the rail entity
Config.ServiceMaxSpeed = 0.8 -- must be basically stopped to service
Config.MustBeStoppedToService = true
Config.EnableOffLineStopAssist = true
Config.DebugTrainPositionCommand = true
Config.StopServiceTime = 5500
Config.DeleteTrainOnResourceStop = true
Config.DeleteTrainOnJobEnd = true -- v30: auto-delete the train when the last stop/route completes
Config.DeleteTrainOnJobEndDelay = 1500 -- small delay so the player sees the completion notice before cleanup

-- Dispatcher/NPC menu cleanup
-- Keeps the dispatcher focused on conductor actions. Passenger seats stay on train third-eye/commands.
Config.DispatcherMenu = {
    cleanMainMenu = true,
    showPassengerSeatOptions = false,
    cleanTarget = true
}
Config.CloseNpcMenuOnRouteStart = true

-- Return/delete cleanup
-- Mission trains can leave the lead car or carriage entities behind if only DeleteEntity is used.
Config.TrainDeleteMaxCarriages = 16
Config.TrainDeleteControlTimeout = 1800
Config.TrainDeleteRetries = 8
Config.TrainDeleteRetryDelay = 90
Config.TrainDeleteBroadcastWait = 3500
Config.ReturnDeleteNearestDistance = 60.0
Config.EmergencyDeleteAllTrainsOnReturn = false -- keep false unless this job is the only train system on the server


-- Player passenger seating
-- These are reliable attached seat anchors for players riding the metro train.
-- They do not use GTA's normal vehicle seats because train seat indexes are unreliable/limited in FiveM.
Config.PassengerSeatsEnabled = true
Config.PassengerSeatCount = 8
Config.PassengerBoardDistance = 14.0
Config.PassengerSeatSelector = {
    enabled = true,
    command = 'trainseatmenu',
    label = 'Choose HH Train Seat',
    boardFirstOpenLabel = 'Board First Open Seat',
    icon = 'fas fa-chair',
    showTakenNames = true
}

-- Third-eye options directly on the train.
-- Conductor can target the active HH train and enter the cab without using /traincab.
Config.ConductorTrainTarget = {
    enabled = true,
    label = 'Enter HH Train Cab',
    icon = 'fas fa-train-subway',
    distance = 16.0,
    sameTrainDistance = 35.0
}

-- Metro consist / extra car behavior
-- CreateMissionTrain uses preset train variations, not a direct 'car count' number.
-- This build locks metro to variation 21 because this server spawned freight trains from 24/25/26.
-- If a future artifact streams a real double metro model, test it with /trainvar but keep RequireMetroLeadModel on.
Config.UseLongMetroConsist = false -- disabled because 24/25/26 spawned freight on this server build
Config.MetroLongVariation = 21
Config.MetroMinimumDetectedCars = 1
Config.RetrySingleCarMetroVariation = true
Config.AllowSingleCarMetroFallback = true -- true keeps the route usable with the real metrotrain model even if it is single-car/open-back
Config.SkipLongMetroIfRequiredCarriagesMissing = true -- stops CreateMissionTrain warning spam if a long-metro carriage hash cannot be preloaded
Config.RequireMetroLeadModel = true -- reject any metro variation that spawns freight instead of metrotrain
Config.MetroTrainLeadModels = { 'metrotrain' }
Config.TrainCarDetectDelay = 700
Config.ForceMetroDoorsClosed = true
Config.PassengerUseTrainCarriages = true
Config.TrainCarDebugCommand = true

Config.PassengerExitKey = 75 -- F by default
Config.PassengerSeatAnim = {
    -- Cleaner upright chair-sit pose. The couch anim looked like a crouch inside the metro.
    dict = 'amb@prop_human_seat_chair@male@generic@base',
    name = 'base',
    flag = 1,
    blendIn = 4.0,
    blendOut = -4.0
}
Config.PassengerTrainModels = {
    'metrotrain',
    'freight',
    'freightcar',
    'freightcar2',
    'freightgrain',
    'freightcont1',
    'freightcont2',
    'freighttrailer',
    'tankercar'
}

-- Models qb-target should recognize when third-eyeing the train.
Config.TrainTargetModels = Config.PassengerTrainModels

-- Offset tuning: x = left/right, y = forward/back along the train, z = height from train origin.
-- Important: on the stock metrotrain, positive Y puts riders toward/in front of the cab.
-- These defaults use negative Y so riders sit inside/behind the cab instead of floating in front of the train.
-- If a player appears slightly outside the car, tune x/y/z here without touching client code.
Config.PassengerSeatDebugCommand = true -- /trainseatpos prints the exact local/world seat position for tuning.

-- Passenger seat location config
-- This is the easy tuning zone. Change Config.PassengerSeatLocationProfile to swap seat layouts,
-- or edit the x/y/z/rot values in the active profile.
-- x = left/right, y = forward/back along the train, z = height from train origin.
-- On this tuned metro layout, X controls left/right benches and Y moves through the car body.
-- rotZ controls which side bench direction the player faces; left seats use 270, right seats use 90.
Config.PassengerSeatLocationProfile = 'metro_single_car_clean'
Config.PassengerSeatLiveTuneCommand = true -- /trainseatnudge lets you test offsets live and prints a copy/paste config line.
Config.PassengerSeatSelector.showSeatLocation = false -- set true if you want the selector to show offset/rotation values.

Config.PassengerSeatLocationProfiles = {
    metro_single_car_clean = {
        -- Current tuned layout from Ghost: stock single-car metrotrain, riders sit on side benches.
        -- Full X/Y/Z config: x = left/right, y = forward/back, z = up/down, rotZ = player facing.
        [1] = {
            label = 'Metro Seat 1 - Front Left',
            carriage = 0,
            x = -0.95,
            y = 2.00,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 270.0
        },
        [2] = {
            label = 'Metro Seat 2 - Front Right',
            carriage = 0,
            x = 0.95,
            y = 2.00,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 90.0
        },
        [3] = {
            label = 'Metro Seat 3 - Mid Left',
            carriage = 0,
            x = -0.95,
            y = 0.50,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 270.0
        },
        [4] = {
            label = 'Metro Seat 4 - Mid Right',
            carriage = 0,
            x = 0.95,
            y = 0.50,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 90.0
        },
        [5] = {
            label = 'Metro Seat 5 - Rear Left',
            carriage = 0,
            x = -0.95,
            y = -1.40,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 270.0
        },
        [6] = {
            label = 'Metro Seat 6 - Rear Right',
            carriage = 0,
            x = 0.95,
            y = -1.40,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 90.0
        },
        [7] = {
            label = 'Metro Seat 7 - Back Left',
            carriage = 0,
            x = -0.95,
            y = -4.50,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 270.0
        },
        [8] = {
            label = 'Metro Seat 8 - Back Right',
            carriage = 0,
            x = 0.95,
            y = -4.50,
            z = 1.1007,
            rotX = 0.0,
            rotY = 0.0,
            rotZ = 90.0
        },
    },

    metro_single_car_lower = {
        -- Backup lower layout from before the final lift/back tuning.
        [1] = { label = 'Metro Seat 1 - Front Left',   carriage = 0, x = -0.62, y = -2.40, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [2] = { label = 'Metro Seat 2 - Front Right',  carriage = 0, x =  0.62, y = -2.40, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [3] = { label = 'Metro Seat 3 - Mid Left',     carriage = 0, x = -0.62, y = -4.25, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [4] = { label = 'Metro Seat 4 - Mid Right',    carriage = 0, x =  0.62, y = -4.25, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [5] = { label = 'Metro Seat 5 - Rear Left',    carriage = 0, x = -0.62, y = -6.10, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [6] = { label = 'Metro Seat 6 - Rear Right',   carriage = 0, x =  0.62, y = -6.10, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [7] = { label = 'Metro Seat 7 - Back Left',    carriage = 0, x = -0.62, y = -7.95, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [8] = { label = 'Metro Seat 8 - Back Right',   carriage = 0, x =  0.62, y = -7.95, z = 1.34, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
    },

    double_car_template = {
        -- Template for future add-on/double metro assets. Seats 5-8 attach to carriage 1.
        -- Not active by default because this server's double-metro variation spawned freight instead.
        [1] = { label = 'Lead Car Seat 1 - Left',      carriage = 0, x = -0.62, y = -2.95, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [2] = { label = 'Lead Car Seat 2 - Right',     carriage = 0, x =  0.62, y = -2.95, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [3] = { label = 'Lead Car Seat 3 - Left',      carriage = 0, x = -0.62, y = -4.80, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [4] = { label = 'Lead Car Seat 4 - Right',     carriage = 0, x =  0.62, y = -4.80, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [5] = { label = 'Second Car Seat 5 - Left',    carriage = 1, x = -0.62, y = -2.95, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [6] = { label = 'Second Car Seat 6 - Right',   carriage = 1, x =  0.62, y = -2.95, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [7] = { label = 'Second Car Seat 7 - Left',    carriage = 1, x = -0.62, y = -4.80, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
        [8] = { label = 'Second Car Seat 8 - Right',   carriage = 1, x =  0.62, y = -4.80, z = 1.50, rotX = 0.0, rotY = 0.0, rotZ = 180.0 },
    }
}

-- Convert readable x/y/z/rotX/rotY/rotZ values into the vector3 fields used by the attach logic.
for _, profile in pairs(Config.PassengerSeatLocationProfiles or {}) do
    for _, seat in pairs(profile or {}) do
        seat.offset = seat.offset or vector3(seat.x or 0.0, seat.y or 0.0, seat.z or 1.10)
        seat.rot = seat.rot or vector3(seat.rotX or 0.0, seat.rotY or 0.0, seat.rotZ or 180.0)
    end
end

-- Active passenger seat table used by client/server logic.
-- Advanced users can still override this directly, but the profile system above is cleaner.
Config.PassengerSeats = Config.PassengerSeatLocationProfiles[Config.PassengerSeatLocationProfile] or Config.PassengerSeatLocationProfiles.metro_single_car_clean


-- Models to request before creating trains.
Config.TrainModels = {
    'metrotrain',
    'freight',
    'freightcar',
    'freightcar2', -- fixes native warning for carriage hash -1108591207 on some train variations
    'freightgrain',
    'freightcont1',
    'freightcont2',
    'freighttrailer',
    'tankercar'
}

-- Some train variations reference carriage hashes directly.
-- Requesting these before CreateMissionTrain prevents the yellow "carriage hash is not loaded" spam.
-- If a hash is not available on your server/game build, the script skips long-metro variations and uses the working metro fallback.
Config.RequiredLongMetroCarriageHashes = {
    -442229240,
    -1108591207 -- freightcar2
}

Config.ExtraTrainCarriageHashes = {
    -442229240,
    -1108591207
}

Config.Dispatcher = {
    model = 's_m_m_lsmetro_01',
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    -- HH Metro conductor / dispatcher hub moved to the service station dispatch desk.
    -- groundSnap=false keeps the ped from snapping to a street/floor above or below the platform.
    groundSnap = false,
    -- If the NPC floats or clips, tune this only. Negative = lower, positive = higher.
    zOffset = -0.85,
    coords = vector4(-538.0406, -1280.0846, 26.9016, 354.3580),
    blip = {
        enabled = true,
        sprite = Config.MetroBlip.sprite,
        color = Config.MetroBlip.color,
        scale = 0.78,
        label = 'HH Metro Authority'
    }
}

-- XP is stored in QBCore player metadata.
Config.MetadataXP = 'hh_train_xp'
Config.PayType = 'bank' -- v29: all stop and route bonus money goes directly to bank
Config.MaxConductorLevel = 30

-- Balanced economy tuning. Route pay stays worth doing without dumping wild money into the city.
-- Level pay bonus is small on purpose; speed is the main progression reward.
Config.Economy = {
    payMultiplier = 1.25,
    routeBonusPayMultiplier = 1.35,
    xpMultiplier = 1.0,
    driverPayMultiplier = 1.0,
    levelPayBonusPerLevel = 0.010,
    levelPayBonusCap = 0.30,
    roundPayToNearest = 5
}

-- Hireable AI drivers. These are passive online payouts every interval, not offline money printing.
-- The cost ramps up so the economy has a money sink while higher levels still feel rewarding.
Config.HiredDrivers = {
    enabled = true,
    metadata = 'hh_train_hired_drivers',
    payoutIntervalMinutes = 20,
    payType = 'bank',
    hirePayType = 'bank',
    xpPerDriverPayout = true,
    maxDriversByLevel = {
        [1] = 0,
        [5] = 1,
        [10] = 2,
        [15] = 3,
        [20] = 5,
        [25] = 6,
        [30] = 8
    },
    grades = {
        trainee = {
            label = 'Trainee Metro Driver',
            unlockLevel = 5,
            cost = 18000,
            payMin = 650,
            payMax = 900,
            xp = 18,
            description = 'Cheap driver for short shuttle runs. Lower profit, safest starter hire.'
        },
        operator = {
            label = 'Certified Metro Operator',
            unlockLevel = 10,
            cost = 42000,
            payMin = 1050,
            payMax = 1450,
            xp = 28,
            description = 'Reliable driver for regular loop service.'
        },
        senior = {
            label = 'Senior Route Driver',
            unlockLevel = 18,
            cost = 85000,
            payMin = 1650,
            payMax = 2300,
            xp = 42,
            description = 'Better driver for express and peak-hour service.'
        },
        elite = {
            label = 'Elite High-Speed Driver',
            unlockLevel = 25,
            cost = 150000,
            payMin = 2600,
            payMax = 3600,
            xp = 60,
            description = 'Top-tier passive operator for endgame rail tycoon money.'
        }
    },
    order = { 'trainee', 'operator', 'senior', 'elite' }
}

-- Level requirements. Level 30 is reachable through normal route grinding without being instant.
Config.Levels = {
    [1] = 0,
    [2] = 120,
    [3] = 280,
    [4] = 500,
    [5] = 800,
    [6] = 1200,
    [7] = 1700,
    [8] = 2300,
    [9] = 3000,
    [10] = 3800,
    [11] = 4700,
    [12] = 5700,
    [13] = 6800,
    [14] = 8000,
    [15] = 9300,
    [16] = 10700,
    [17] = 12200,
    [18] = 13800,
    [19] = 15500,
    [20] = 17300,
    [21] = 19200,
    [22] = 21200,
    [23] = 23300,
    [24] = 25500,
    [25] = 27800,
    [26] = 30200,
    [27] = 32700,
    [28] = 35300,
    [29] = 38000,
    [30] = 40800
}

-- Speed progression. Cruise starts capped lower and grows up to 100 MPH at the top level.
-- Route-specific caps still apply, so early/local routes stay sane while the level 30 route hits the big number.
Config.SpeedLevelingEnabled = true
Config.LevelSpeedCaps = {
    [1]  = { cruiseMph = 35,  maxMph = 45,  label = 'Trainee Operator' },
    [2]  = { cruiseMph = 36,  maxMph = 46,  label = 'Trainee Operator II' },
    [3]  = { cruiseMph = 38,  maxMph = 48,  label = 'Junior Conductor' },
    [4]  = { cruiseMph = 40,  maxMph = 50,  label = 'Junior Conductor II' },
    [5]  = { cruiseMph = 42,  maxMph = 52,  label = 'Metro Conductor' },
    [6]  = { cruiseMph = 44,  maxMph = 54,  label = 'Metro Conductor II' },
    [7]  = { cruiseMph = 46,  maxMph = 56,  label = 'Route Conductor' },
    [8]  = { cruiseMph = 48,  maxMph = 58,  label = 'Route Conductor II' },
    [9]  = { cruiseMph = 50,  maxMph = 60,  label = 'Senior Operator' },
    [10] = { cruiseMph = 52,  maxMph = 62,  label = 'Senior Operator II' },
    [11] = { cruiseMph = 54,  maxMph = 64,  label = 'Line Specialist' },
    [12] = { cruiseMph = 56,  maxMph = 66,  label = 'Line Specialist II' },
    [13] = { cruiseMph = 58,  maxMph = 68,  label = 'Express Certified' },
    [14] = { cruiseMph = 60,  maxMph = 70,  label = 'Express Certified II' },
    [15] = { cruiseMph = 62,  maxMph = 72,  label = 'Rail Supervisor' },
    [16] = { cruiseMph = 64,  maxMph = 74,  label = 'Rail Supervisor II' },
    [17] = { cruiseMph = 66,  maxMph = 76,  label = 'Veteran Conductor' },
    [18] = { cruiseMph = 68,  maxMph = 78,  label = 'Veteran Conductor II' },
    [19] = { cruiseMph = 70,  maxMph = 80,  label = 'Metro Captain' },
    [20] = { cruiseMph = 72,  maxMph = 82,  label = 'Metro Captain II' },
    [21] = { cruiseMph = 74,  maxMph = 84,  label = 'Railmaster' },
    [22] = { cruiseMph = 76,  maxMph = 86,  label = 'Railmaster II' },
    [23] = { cruiseMph = 78,  maxMph = 88,  label = 'High-Speed Certified' },
    [24] = { cruiseMph = 80,  maxMph = 90,  label = 'High-Speed Certified II' },
    [25] = { cruiseMph = 83,  maxMph = 92,  label = 'Chief Conductor' },
    [26] = { cruiseMph = 86,  maxMph = 94,  label = 'Chief Conductor II' },
    [27] = { cruiseMph = 89,  maxMph = 96,  label = 'HH Metro Elite' },
    [28] = { cruiseMph = 92,  maxMph = 98,  label = 'HH Metro Elite II' },
    [29] = { cruiseMph = 96,  maxMph = 100, label = 'Legendary Conductor' },
    [30] = { cruiseMph = 100, maxMph = 100, label = 'Legendary Conductor II' }
}
-- Route notes:
-- coords/blipCoords = what players see. railCoords/serviceCoords = the actual rail/service position.
-- For this metro build, the coords you provided are used as both marker coords and service rail coords.
Config.RouteOrder = { 'metro_full_loop', 'metro_outbound', 'metro_inbound', 'metro_short_lsia', 'freight_supply' }

Config.Routes = {
    metro_full_loop = {
        label = 'LS Metro Full Loop',
        description = 'Level 5 unlock: full city metro loop starting from the HH Metro service station hub.',
        minLevel = 5,
        xpPerStop = 45,
        bonusXP = 150,
        bonusPay = 1450,
        trackType = 'metro',
        trainVariation = 21,
        direction = true,
        spawn = vector4(-512.0549, -665.6072, 10.2956, 90.0566),
        spawnFallbacks = {
            vector4(107.4360, -1713.7000, 28.1268, 0.0),
            vector4(-900.2370, -2343.7600, -13.6458, 0.0),
            vector4(-1067.2300, -2708.1400, -9.32413, 0.0),
            vector4(121.0250, -1735.9700, 28.0516, 0.0),
        },
        cruiseSpeed = 24.59, -- 55 MPH route ceiling
        maxManualSpeed = 26.82, -- 60 MPH route ceiling
        stops = {
            { label = 'Little Seoul Southbound', coords = vector3(-523.3530, -665.6120, 9.89549), railCoords = vector3(-523.3530, -665.6120, 9.89549), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Del Perro Southbound', coords = vector3(-1358.0600, -438.6330, 13.1318), railCoords = vector3(-1358.0600, -438.6330, 13.1318), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Portola Drive Southbound', coords = vector3(-788.9950, -131.1280, 18.0368), railCoords = vector3(-788.9950, -131.1280, 18.0368), serviceRadius = 50.0, assistRadius = 95.0, payMin = 420, payMax = 600 },
            { label = 'Burton Southbound', coords = vector3(-302.2310, -344.8790, 8.14959), railCoords = vector3(-302.2310, -344.8790, 8.14959), serviceRadius = 50.0, assistRadius = 95.0, payMin = 420, payMax = 600 },
            { label = 'Strawberry Southbound', coords = vector3(243.6800, -1198.6200, 37.0482), railCoords = vector3(243.6800, -1198.6200, 37.0482), serviceRadius = 55.0, assistRadius = 100.0, payMin = 420, payMax = 600 },
            { label = 'Puerto Del Sol Southbound', coords = vector3(-549.4340, -1290.7800, 24.9062), railCoords = vector3(-549.4340, -1290.7800, 24.9062), serviceRadius = 55.0, assistRadius = 100.0, payMin = 420, payMax = 600 },
            { label = 'LSIA Parking Southbound', coords = vector3(-900.2370, -2343.7600, -13.6458), railCoords = vector3(-900.2370, -2343.7600, -13.6458), serviceRadius = 48.0, assistRadius = 90.0, payMin = 450, payMax = 625 },
            { label = 'LSIA Terminal 4 Southbound', coords = vector3(-1104.4200, -2728.9900, -9.32413), railCoords = vector3(-1104.4200, -2728.9900, -9.32413), serviceRadius = 48.0, assistRadius = 90.0, payMin = 450, payMax = 625 },
            { label = 'LSIA Terminal 4 Northbound', coords = vector3(-1067.2300, -2708.1400, -9.32413), railCoords = vector3(-1067.2300, -2708.1400, -9.32413), serviceRadius = 48.0, assistRadius = 90.0, payMin = 450, payMax = 625 },
            { label = 'LSIA Parking Northbound', coords = vector3(-866.5220, -2294.8900, -13.6312), railCoords = vector3(-866.5220, -2294.8900, -13.6312), serviceRadius = 48.0, assistRadius = 90.0, payMin = 450, payMax = 625 },
            { label = 'Puerto Del Sol Northbound', coords = vector3(-528.6380, -1267.2500, 24.9035), railCoords = vector3(-528.6380, -1267.2500, 24.9035), serviceRadius = 55.0, assistRadius = 100.0, payMin = 475, payMax = 650 },
            { label = 'Strawberry Northbound', coords = vector3(284.7580, -1209.9400, 37.1173), railCoords = vector3(284.7580, -1209.9400, 37.1173), serviceRadius = 55.0, assistRadius = 100.0, payMin = 475, payMax = 650 },
            { label = 'Burton Northbound', coords = vector3(-287.1210, -301.9180, 8.1491), railCoords = vector3(-287.1210, -301.9180, 8.1491), serviceRadius = 50.0, assistRadius = 95.0, payMin = 475, payMax = 650 },
            { label = 'Portola Drive Northbound', coords = vector3(-848.5190, -148.1270, 18.0372), railCoords = vector3(-848.5190, -148.1270, 18.0372), serviceRadius = 50.0, assistRadius = 95.0, payMin = 475, payMax = 650 },
            { label = 'Del Perro Northbound', coords = vector3(-1342.6800, -495.2570, 13.1313), railCoords = vector3(-1342.6800, -495.2570, 13.1313), serviceRadius = 50.0, assistRadius = 95.0, payMin = 475, payMax = 650 },
            { label = 'Little Seoul Northbound', coords = vector3(-472.7150, -680.6140, 9.89546), railCoords = vector3(-472.7150, -680.6140, 9.89546), serviceRadius = 50.0, assistRadius = 95.0, payMin = 475, payMax = 650 },
            { label = 'Pillbox South Northbound', coords = vector3(-222.6410, -1044.9000, 28.3251), railCoords = vector3(-222.6410, -1044.9000, 28.3251), serviceRadius = 50.0, assistRadius = 95.0, payMin = 475, payMax = 650 },
            { label = 'Davis Northbound', coords = vector3(121.0250, -1735.9700, 28.0516), railCoords = vector3(121.0250, -1735.9700, 28.0516), serviceRadius = 55.0, assistRadius = 100.0, payMin = 475, payMax = 650 },
            { label = 'Davis Southbound', coords = vector3(107.4360, -1713.7000, 28.1268), railCoords = vector3(107.4360, -1713.7000, 28.1268), serviceRadius = 55.0, assistRadius = 100.0, payMin = 375, payMax = 550 },
            { label = 'Pillbox South Southbound', coords = vector3(-204.4670, -1022.5900, 28.3222), railCoords = vector3(-204.4670, -1022.5900, 28.3222), serviceRadius = 50.0, assistRadius = 95.0, payMin = 375, payMax = 550 },
        }
    },

    metro_outbound = {
        label = 'LS Metro Outbound Service',
        description = 'Level 2 unlock: outbound side of the LS Metro loop starting at the Service Station hub through Davis.',
        minLevel = 2,
        xpPerStop = 36,
        bonusXP = 80,
        bonusPay = 800,
        trackType = 'metro',
        trainVariation = 21,
        direction = false, -- flipped for current custom metro replacement
        spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
        cruiseSpeed = 44.704, -- 100 MPH route ceiling
        maxManualSpeed = 44.704, -- 100 MPH route ceiling
        stops = {
            { label = 'Service Station Outbound', coords = vector3(-535.0954, -1284.3435, 25.5131), railCoords = vector3(-535.0954, -1284.3435, 25.5131), serviceRadius = 55.0, assistRadius = 100.0, payMin = 375, payMax = 550 },
            { label = 'Strawberry Station', coords = vector3(277.7878, -1209.5002, 38.0744), railCoords = vector3(277.7878, -1209.5002, 38.0744), serviceRadius = 55.0, assistRadius = 100.0, payMin = 375, payMax = 550 },
            { label = 'Burton Outbound', coords = vector3(-286.6674, -342.1294, 8.7627), railCoords = vector3(-286.6674, -342.1294, 8.7627), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Portola Outbound', coords = vector3(-833.2456, -138.5657, 18.6567), railCoords = vector3(-833.2456, -138.5657, 18.6567), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Del Perro Outbound', coords = vector3(-1355.6185, -474.1003, 13.7870), railCoords = vector3(-1355.6185, -474.1003, 13.7870), serviceRadius = 50.0, assistRadius = 95.0, payMin = 420, payMax = 600 },
            { label = 'Little Seoul Outbound', coords = vector3(-501.5036, -680.3764, 10.4675), railCoords = vector3(-501.5036, -680.3764, 10.4675), serviceRadius = 50.0, assistRadius = 95.0, payMin = 420, payMax = 600 },
            { label = 'Pillbox South Outbound', coords = vector3(-214.6039, -1024.0491, 28.8787), railCoords = vector3(-214.6039, -1024.0491, 28.8787), serviceRadius = 50.0, assistRadius = 95.0, payMin = 450, payMax = 625 },
            { label = 'Davis Outbound', coords = vector3(103.4025, -1721.7268, 28.6046), railCoords = vector3(103.4025, -1721.7268, 28.6046), serviceRadius = 55.0, assistRadius = 100.0, payMin = 450, payMax = 625 },
        }
    },

    metro_inbound = {
        label = 'LS Metro Inbound Service',
        description = 'Level 3 unlock: inbound side of the LS Metro loop from Davis back toward Strawberry.',
        minLevel = 3,
        xpPerStop = 36,
        bonusXP = 70,
        bonusPay = 650,
        trackType = 'metro',
        trainVariation = 21,
        direction = true, -- flipped for current custom metro replacement
        spawn = vector4(125.9670, -1729.5486, 28.6782, 51.6317),
        spawnFallbacks = {
            vector4(-209.0517, -1036.1730, 28.8732, 354.2591),
            vector4(-493.6075, -665.7667, 10.4744, 100.5932),
        },
        cruiseSpeed = 44.704, -- 100 MPH route ceiling
        maxManualSpeed = 44.704, -- 100 MPH route ceiling
        stops = {
            { label = 'Davis Inbound', coords = vector3(125.9670, -1729.5486, 28.6782), railCoords = vector3(125.9670, -1729.5486, 28.6782), serviceRadius = 55.0, assistRadius = 100.0, payMin = 375, payMax = 550 },
            { label = 'Pillbox South Inbound', coords = vector3(-209.0517, -1036.1730, 28.8732), railCoords = vector3(-209.0517, -1036.1730, 28.8732), serviceRadius = 50.0, assistRadius = 95.0, payMin = 375, payMax = 550 },
            { label = 'Little Seoul Inbound', coords = vector3(-493.6075, -665.7667, 10.4744), railCoords = vector3(-493.6075, -665.7667, 10.4744), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Del Perro Inbound', coords = vector3(-1338.7094, -472.4010, 13.7174), railCoords = vector3(-1338.7094, -472.4010, 13.7174), serviceRadius = 50.0, assistRadius = 95.0, payMin = 400, payMax = 575 },
            { label = 'Portola Drive Inbound', coords = vector3(-819.7007, -148.6171, 18.6194), railCoords = vector3(-819.7007, -148.6171, 18.6194), serviceRadius = 50.0, assistRadius = 95.0, payMin = 425, payMax = 600 },
            { label = 'Strawberry Inbound', coords = vector3(273.7461, -1198.2448, 37.6279), railCoords = vector3(273.7461, -1198.2448, 37.6279), serviceRadius = 55.0, assistRadius = 100.0, payMin = 425, payMax = 600 },
        }
    },

    metro_short_lsia = {
        label = 'Trainee Service Shuttle',
        description = 'Level 1 starter: short service station shuttle for training, seating, cab, and cruise controls.',
        minLevel = 1,
        xpPerStop = 22,
        bonusXP = 60,
        bonusPay = 300,
        trackType = 'metro',
        trainVariation = 21,
        direction = true,
        spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
        cruiseSpeed = 44.704, -- 100 MPH route ceiling
        maxManualSpeed = 44.704, -- 100 MPH route ceiling
        stops = {
            { label = 'Service Station Outbound', coords = vector3(-535.0954, -1284.3435, 25.5131), railCoords = vector3(-535.0954, -1284.3435, 25.5131), serviceRadius = 55.0, assistRadius = 100.0, payMin = 250, payMax = 350 },
            { label = 'LSIA Parking', coords = vector3(-886.2852, -2305.1472, -13.0308), railCoords = vector3(-886.2852, -2305.1472, -13.0308), serviceRadius = 48.0, assistRadius = 90.0, payMin = 250, payMax = 350 },
            { label = 'LSIA Terminal 4', coords = vector3(-1079.2676, -2698.6262, -8.7106), railCoords = vector3(-1079.2676, -2698.6262, -8.7106), serviceRadius = 48.0, assistRadius = 90.0, payMin = 250, payMax = 350 },
            { label = 'LSIA Terminal 4 Outbound', coords = vector3(-1073.0571, -2715.3921, -8.7037), railCoords = vector3(-1073.0571, -2715.3921, -8.7037), serviceRadius = 48.0, assistRadius = 90.0, payMin = 250, payMax = 350 },
            { label = 'LSIA Parking Outbound', coords = vector3(-878.6942, -2328.8696, -13.0242), railCoords = vector3(-878.6942, -2328.8696, -13.0242), serviceRadius = 48.0, assistRadius = 90.0, payMin = 250, payMax = 350 },
        }
    },

    -- Hidden freight route kept for testing / future county expansion. Use /trainfreight if you need it.
    freight_supply = {
        label = 'Surface Freight Supply Run',
        description = 'Hidden backup freight route. This build defaults to metro.',
        hidden = true,
        minLevel = 20,
        xpPerStop = 60,
        bonusXP = 120,
        bonusPay = 1100,
        trackType = 'freight',
        trainVariation = 0,
        direction = true,
        spawn = vector4(667.62, -1268.48, 25.18, 0.0),
        spawnFallbacks = {
            vector4(2573.34, 2804.58, 37.96, 0.0),
            vector4(2002.31, 3612.49, 38.85, 0.0),
        },
        cruiseSpeed = 44.704, -- 100 MPH route ceiling
        maxManualSpeed = 29.06, -- 65 MPH
        stops = {
            { label = 'LS Freight Yard', coords = vector3(667.62, -1268.48, 25.18), railCoords = vector3(667.62, -1268.48, 25.18), serviceRadius = 140.0, assistRadius = 230.0, payMin = 900, payMax = 1250 },
            { label = 'Davis Quartz Exchange', coords = vector3(2573.34, 2804.58, 37.96), railCoords = vector3(2573.34, 2804.58, 37.96), serviceRadius = 150.0, assistRadius = 240.0, payMin = 1100, payMax = 1500 },
            { label = 'Sandy Rail Drop', coords = vector3(2002.31, 3612.49, 38.85), railCoords = vector3(2002.31, 3612.49, 38.85), serviceRadius = 150.0, assistRadius = 240.0, payMin = 1250, payMax = 1700 },
            { label = 'Grapeseed Produce Siding', coords = vector3(2467.64, 4972.80, 45.08), railCoords = vector3(2467.64, 4972.80, 45.08), serviceRadius = 150.0, assistRadius = 250.0, payMin = 1400, payMax = 1900 },
        }
    },

    -- Backward compatibility: old command /trainroute city_passenger now starts a real metro loop route.
    city_passenger = {
        label = 'LS Metro Full Loop',
        description = 'Compatibility route for old testing commands.',
        hidden = true,
        minLevel = 1,
        xpPerStop = 45,
        bonusXP = 150,
        bonusPay = 1450,
        trackType = 'metro',
        trainVariation = 21,
        direction = true,
        spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
        cruiseSpeed = 44.704, -- 100 MPH route ceiling
        maxManualSpeed = 44.704, -- 100 MPH route ceiling
        stops = {
            { label = 'LSIA Parking', coords = vector3(-886.2852, -2305.1472, -13.0308), railCoords = vector3(-886.2852, -2305.1472, -13.0308), serviceRadius = 48.0, assistRadius = 90.0, payMin = 325, payMax = 475 },
            { label = 'LSIA Terminal 4', coords = vector3(-1079.2676, -2698.6262, -8.7106), railCoords = vector3(-1079.2676, -2698.6262, -8.7106), serviceRadius = 48.0, assistRadius = 90.0, payMin = 325, payMax = 475 },
            { label = 'Strawberry Station', coords = vector3(277.7878, -1209.5002, 38.0744), railCoords = vector3(277.7878, -1209.5002, 38.0744), serviceRadius = 55.0, assistRadius = 100.0, payMin = 375, payMax = 550 },
            { label = 'Davis Outbound', coords = vector3(103.4025, -1721.7268, 28.6046), railCoords = vector3(103.4025, -1721.7268, 28.6046), serviceRadius = 55.0, assistRadius = 100.0, payMin = 450, payMax = 625 },
            { label = 'Davis Inbound', coords = vector3(125.9670, -1729.5486, 28.6782), railCoords = vector3(125.9670, -1729.5486, 28.6782), serviceRadius = 55.0, assistRadius = 100.0, payMin = 450, payMax = 625 },
            { label = 'Strawberry Inbound', coords = vector3(273.7461, -1198.2448, 37.6279), railCoords = vector3(273.7461, -1198.2448, 37.6279), serviceRadius = 55.0, assistRadius = 100.0, payMin = 475, payMax = 650 },
        }
    }
}


-- ================================================================
-- Level route unlocks + route variety
-- These route definitions are appended after the base routes so the old command IDs remain compatible.
-- Economy is intentionally controlled by Config.Economy multipliers and modest route bonuses.
-- ================================================================

Config.StopActivityTypes = {
    passenger_boarding = {
        label = 'Passenger boarding',
        text = 'Open doors, let passengers board, and confirm the platform is clear.',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        time = 5500
    },
    ticket_check = {
        label = 'Ticket check',
        text = 'Check tickets and answer passenger questions before departure.',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        time = 6500
    },
    safety_announcement = {
        label = 'Safety announcement',
        text = 'Run a quick safety announcement and door warning.',
        scenario = 'WORLD_HUMAN_STAND_MOBILE',
        time = 5000
    },
    security_sweep = {
        label = 'Security sweep',
        text = 'Walk the platform, check suspicious activity, and clear the doors.',
        scenario = 'WORLD_HUMAN_GUARD_STAND',
        time = 7000
    },
    clean_sweep = {
        label = 'Quick clean sweep',
        text = 'Pick up trash and reset the passenger area.',
        scenario = 'WORLD_HUMAN_MAID_CLEAN',
        time = 7000
    },
    maintenance_inspection = {
        label = 'Maintenance inspection',
        text = 'Inspect doors, lights, couplers, and platform clearance.',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        time = 8000
    },
    brake_test = {
        label = 'Brake test',
        text = 'Perform a low-speed brake test before releasing the train.',
        scenario = 'WORLD_HUMAN_CLIPBOARD',
        time = 6500
    }
}

Config.DefaultStopActivities = { 'passenger_boarding', 'safety_announcement' }
Config.RouteUnlockMenu = true

local function HHTrainRoundMoney(value)
    return math.floor((tonumber(value) or 0) + 0.5)
end

local function HHTrainFindBaseStop(label)
    local baseRoute = Config.Routes and Config.Routes.metro_full_loop
    if not baseRoute or not baseRoute.stops then return nil end
    for _, stop in ipairs(baseRoute.stops) do
        if stop.label == label then return stop end
    end
    return nil
end

local function HHTrainCopyStop(label, payBoost)
    local src = HHTrainFindBaseStop(label)
    if not src then return nil end
    local copy = {}
    for k, v in pairs(src) do copy[k] = v end
    if payBoost then
        copy.payMin = HHTrainRoundMoney((copy.payMin or 250) * payBoost)
        copy.payMax = HHTrainRoundMoney((copy.payMax or 500) * payBoost)
    end
    return copy
end

local function HHTrainStops(labels, payBoost)
    local stops = {}
    for _, label in ipairs(labels) do
        local stop = HHTrainCopyStop(label, payBoost)
        if stop then stops[#stops + 1] = stop end
    end
    return stops
end

local HH_METRO_FULL_LOOP_LABELS = {
    'Service Station Outbound',
    'Strawberry Station',
    'Burton Outbound',
    'Portola Outbound',
    'Del Perro Outbound',
    'Little Seoul Outbound',
    'Pillbox South Outbound',
    'Davis Outbound',
    'Davis Inbound',
    'Pillbox South Inbound',
    'Little Seoul Inbound',
    'Del Perro Inbound',
    'Portola Drive Inbound',
    'Strawberry Inbound',
    'LSIA Parking',
    'LSIA Terminal 4',
    'LSIA Terminal 4 Outbound',
    'LSIA Parking Outbound'
}

Config.Routes.metro_airport_connector = {
    label = 'LSIA Airport Connector',
    description = 'Level 4 unlock: service station to LSIA airport terminals with fewer city stops.',
    minLevel = 4,
    xpPerStop = 38,
    bonusXP = 100,
    bonusPay = 900,
    trackType = 'metro',
    trainVariation = 21,
    direction = false, -- flipped for current custom metro replacement
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 22.35,
    maxManualSpeed = 26.82,
    stopActivities = { 'passenger_boarding', 'ticket_check', 'safety_announcement' },
    stops = HHTrainStops({
        'Service Station Outbound',
        'Strawberry Station',
        'Davis Outbound',
        'LSIA Parking',
        'LSIA Terminal 4',
        'LSIA Terminal 4 Outbound',
        'LSIA Parking Outbound'
    }, 1.02)
}

Config.Routes.metro_downtown_express = {
    label = 'Downtown Express Service',
    description = 'Level 8 unlock: faster downtown-focused route with fewer stops and better bonus.',
    minLevel = 8,
    xpPerStop = 44,
    bonusXP = 125,
    bonusPay = 1100,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 22.35,
    maxManualSpeed = 26.82,
    stopActivities = { 'passenger_boarding', 'ticket_check', 'safety_announcement' },
    stops = HHTrainStops({
        'Service Station Outbound',
        'Strawberry Station',
        'Little Seoul Outbound',
        'Pillbox South Outbound',
        'Davis Outbound',
        'Davis Inbound',
        'Pillbox South Inbound',
        'Little Seoul Inbound',
        'Strawberry Inbound'
    }, 1.08)
}

Config.Routes.metro_late_night_security = {
    label = 'Late Night Security Run',
    description = 'Level 12 unlock: slower night route with platform security sweeps and higher per-stop pay.',
    minLevel = 12,
    xpPerStop = 50,
    bonusXP = 150,
    bonusPay = 1250,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 20.12, -- 45 MPH, calmer night/security run
    maxManualSpeed = 24.59, -- 55 MPH
    stopActivities = { 'security_sweep', 'ticket_check', 'passenger_boarding' },
    stops = HHTrainStops({
        'Service Station Outbound',
        'Portola Outbound',
        'Del Perro Outbound',
        'Little Seoul Outbound',
        'Pillbox South Outbound',
        'Davis Outbound',
        'LSIA Terminal 4',
        'LSIA Parking Outbound'
    }, 1.16)
}

Config.Routes.metro_peak_hour_all_stops = {
    label = 'Peak Hour All-Stops',
    description = 'Level 16 unlock: busy commuter service with full passenger boarding at every station.',
    minLevel = 16,
    xpPerStop = 48,
    bonusXP = 190,
    bonusPay = 1850,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 22.35,
    maxManualSpeed = 26.82,
    stopActivities = { 'passenger_boarding', 'ticket_check', 'safety_announcement' },
    stops = HHTrainStops(HH_METRO_FULL_LOOP_LABELS, 1.12)
}

Config.Routes.metro_maintenance_inspection = {
    label = 'Maintenance Inspection Run',
    description = 'Level 20 unlock: inspect major platforms, doors, and train systems between stops.',
    minLevel = 20,
    xpPerStop = 56,
    bonusXP = 220,
    bonusPay = 1700,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 18.0, -- about 40 MPH for inspection work
    maxManualSpeed = 22.35, -- 50 MPH
    stopActivities = { 'maintenance_inspection', 'brake_test', 'clean_sweep' },
    stops = HHTrainStops({
        'Service Station Outbound',
        'Strawberry Station',
        'Portola Outbound',
        'Little Seoul Outbound',
        'Davis Outbound',
        'Pillbox South Inbound',
        'Del Perro Inbound',
        'LSIA Terminal 4',
        'LSIA Parking Outbound'
    }, 1.20)
}

Config.Routes.metro_elite_full_loop = {
    label = 'Elite Full Loop Service',
    description = 'Level 25 unlock: full route with stronger payout, more XP, and all conductor duties active.',
    minLevel = 25,
    xpPerStop = 62,
    bonusXP = 280,
    bonusPay = 2450,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 22.35,
    maxManualSpeed = 26.82,
    stopActivities = { 'passenger_boarding', 'ticket_check', 'security_sweep', 'clean_sweep' },
    stops = HHTrainStops(HH_METRO_FULL_LOOP_LABELS, 1.28)
}

Config.Routes.metro_legendary_50mph_service = {
    label = 'Legendary 100 MPH Metro Service',
    description = 'Level 30 unlock: top-rank 100 MPH metro service. Best bonus, highest XP, and highest train speed.',
    minLevel = 30,
    xpPerStop = 75,
    bonusXP = 350,
    bonusPay = 3200,
    trackType = 'metro',
    trainVariation = 21,
    direction = true,
    spawn = vector4(-535.0954, -1284.3435, 25.5131, 346.1154),
    cruiseSpeed = 44.704, -- 100 MPH route ceiling
    maxManualSpeed = 44.704, -- 100 MPH route ceiling at level 30 cap
    stopActivities = { 'passenger_boarding', 'ticket_check', 'security_sweep', 'maintenance_inspection', 'safety_announcement' },
    stops = HHTrainStops(HH_METRO_FULL_LOOP_LABELS, 1.38)
}

-- Final route order shown in qb-menu. Locked routes stay visible so players can see what they are grinding toward.
Config.RouteOrder = {
    'metro_short_lsia',              -- level 1
    'metro_outbound',                -- level 2
    'metro_inbound',                 -- level 3
    'metro_airport_connector',       -- level 4
    'metro_full_loop',               -- level 5
    'metro_downtown_express',        -- level 8
    'metro_late_night_security',     -- level 12
    'metro_peak_hour_all_stops',     -- level 16
    'metro_maintenance_inspection',  -- level 20
    'metro_elite_full_loop',         -- level 25
    'metro_legendary_50mph_service', -- level 30 / 100 MPH
    'freight_supply'
}


-- Final speed ceilings by route. Level caps still apply, so low-level players cannot hit these speeds early.
local HH_ROUTE_SPEEDS_MPH = {
    metro_short_lsia = { cruise = 40, max = 45 },
    metro_outbound = { cruise = 50, max = 60 },
    metro_inbound = { cruise = 50, max = 60 },
    metro_airport_connector = { cruise = 60, max = 70 },
    metro_full_loop = { cruise = 65, max = 75 },
    metro_downtown_express = { cruise = 70, max = 80 },
    metro_late_night_security = { cruise = 50, max = 60 },
    metro_peak_hour_all_stops = { cruise = 75, max = 85 },
    metro_maintenance_inspection = { cruise = 45, max = 55 },
    metro_elite_full_loop = { cruise = 85, max = 92 },
    metro_legendary_50mph_service = { cruise = 100, max = 100 },
    freight_supply = { cruise = 65, max = 75 },
    city_passenger = { cruise = 60, max = 70 }
}

for routeId, mph in pairs(HH_ROUTE_SPEEDS_MPH) do
    local route = Config.Routes and Config.Routes[routeId]
    if route then
        route.cruiseSpeed = (mph.cruise or 50) * Config.MphToNativeSpeed
        route.maxManualSpeed = (mph.max or mph.cruise or 50) * Config.MphToNativeSpeed
    end
end


-- ================================================================
-- Service station route return
-- Every visible metro route gets a final service-station return stop so
-- conductors finish back at the HH Rail Authority hub and can immediately
-- start another route after returning/deleting the train.
-- ================================================================
Config.RouteReturnToServiceStation = {
    enabled = true,
    applyToMetroRoutes = true,
    applyToFreightRoutes = false,
    label = 'Return to HH Metro Service Station',
    coords = vector3(-535.0954, -1284.3435, 25.5131),
    railCoords = vector3(-535.0954, -1284.3435, 25.5131),
    serviceRadius = 65.0,
    assistRadius = 125.0,
    payMin = 500,
    payMax = 750,
    activities = { 'passenger_boarding', 'clean_sweep', 'maintenance_inspection' },
    skipRouteIds = {
        freight_supply = true
    }
}

local function HHTrainDistance2D(a, b)
    if not a or not b then return 999999.0 end
    local ax, ay = tonumber(a.x) or 0.0, tonumber(a.y) or 0.0
    local bx, by = tonumber(b.x) or 0.0, tonumber(b.y) or 0.0
    local dx, dy = ax - bx, ay - by
    return math.sqrt((dx * dx) + (dy * dy))
end

local function HHTrainCloneReturnStop()
    local ret = Config.RouteReturnToServiceStation or {}
    return {
        label = ret.label or 'Return to HH Metro Service Station',
        coords = ret.coords or vector3(-535.0954, -1284.3435, 25.5131),
        railCoords = ret.railCoords or ret.coords or vector3(-535.0954, -1284.3435, 25.5131),
        serviceRadius = ret.serviceRadius or 65.0,
        assistRadius = ret.assistRadius or 125.0,
        payMin = ret.payMin or 500,
        payMax = ret.payMax or 750,
        activities = ret.activities or { 'passenger_boarding' }
    }
end

local function HHTrainAppendServiceStationReturnStops()
    local ret = Config.RouteReturnToServiceStation or {}
    if ret.enabled == false then return end

    for routeId, route in pairs(Config.Routes or {}) do
        if type(route) == 'table' and type(route.stops) == 'table' then
            local skip = ret.skipRouteIds and ret.skipRouteIds[routeId]
            local trackType = route.trackType or Config.DefaultRailType or 'metro'
            local shouldApply = false

            if trackType == 'metro' and ret.applyToMetroRoutes ~= false then
                shouldApply = true
            elseif trackType == 'freight' and ret.applyToFreightRoutes == true then
                shouldApply = true
            end

            if shouldApply and not skip then
                local finalStop = route.stops[#route.stops]
                local target = ret.railCoords or ret.coords
                local finalCoords = finalStop and (finalStop.railCoords or finalStop.coords) or nil
                local alreadyEndsAtService = false

                if finalStop then
                    alreadyEndsAtService = (finalStop.label == (ret.label or 'Return to HH Metro Service Station'))
                        or (finalStop.label == 'Service Station Outbound')
                        or (HHTrainDistance2D(finalCoords, target) <= 8.0)
                end

                if not alreadyEndsAtService then
                    route.stops[#route.stops + 1] = HHTrainCloneReturnStop()
                    route.description = (route.description or 'Metro route.') .. ' Ends back at the HH Metro service station for quick repeat runs.'
                    route.returnToServiceStation = true
                end
            end
        end
    end
end

HHTrainAppendServiceStationReturnStops()


-- ================================================================
-- Hallowed Hills custom metro routing pass
-- These final route definitions intentionally replace the older LSIA shuttle
-- routes so trains stay on one rail direction until the line naturally loops.
-- ================================================================
Config.RouteReturnToServiceStation.enabled = false

Config.DepartureSlowEnabled = true
Config.DepartureSlowDistance = 45.0
Config.DepartureSlowTimeMs = 7000
Config.DepartureSpeed = 8.94 -- ~20 MPH while pulling away from a serviced station
Config.ApproachSpeed = 10.73 -- ~24 MPH when entering station approach
Config.SlowDistance = 75.0
Config.AutoStopBrakeDistance = 24.0
Config.AutoStopCreepSpeed = 2.24 -- ~5 MPH final creep into the marker

local function HHCustomStop(label, coords, payMin, payMax, radius)
    return {
        label = label,
        coords = vector3(coords.x, coords.y, coords.z),
        railCoords = vector3(coords.x, coords.y, coords.z),
        heading = coords.w,
        serviceRadius = radius or 55.0,
        assistRadius = (radius or 55.0) + 45.0,
        payMin = payMin,
        payMax = payMax
    }
end

local function HHCustomRoute(routeId, data)
    local stops = {}
    for _, stop in ipairs(data.stops or {}) do
        stops[#stops + 1] = HHCustomStop(stop.label, stop.coords, stop.payMin or data.payMin, stop.payMax or data.payMax, stop.radius)
    end

    Config.Routes[routeId] = {
        label = data.label,
        description = data.description,
        minLevel = data.minLevel or 1,
        xpPerStop = data.xpPerStop or 35,
        bonusXP = data.bonusXP or 80,
        bonusPay = data.bonusPay or 600,
        trackType = 'metro',
        trainVariation = 21,
        direction = data.direction,
        spawn = data.spawn,
        spawnFallbacks = data.spawnFallbacks,
        cruiseSpeed = (data.cruiseMph or 42) * Config.MphToNativeSpeed,
        maxManualSpeed = (data.maxMph or data.cruiseMph or 50) * Config.MphToNativeSpeed,
        approachSpeed = data.approachMph and (data.approachMph * Config.MphToNativeSpeed) or Config.ApproachSpeed,
        departureSpeed = data.departureMph and (data.departureMph * Config.MphToNativeSpeed) or Config.DepartureSpeed,
        slowDistance = data.slowDistance or Config.SlowDistance,
        autoStopBrakeDistance = data.brakeDistance or Config.AutoStopBrakeDistance,
        autoStopCreepSpeed = data.creepMph and (data.creepMph * Config.MphToNativeSpeed) or Config.AutoStopCreepSpeed,
        stopActivities = data.stopActivities or Config.DefaultStopActivities,
        stops = stops
    }
end

HHCustomRoute('metro_short_lsia', {
    label = 'Trainee-Service Shuttle',
    description = 'Starter shuttle from Dutch London Street to Alta Street without crossing to the LSIA side early.',
    minLevel = 1,
    xpPerStop = 28,
    bonusXP = 70,
    bonusPay = 500,
    payMin = 275,
    payMax = 425,
    cruiseMph = 38,
    maxMph = 45,
    direction = true,
    spawn = vector4(-535.2922, -1281.5186, 25.9023, 152.4937),
    spawnFallbacks = {
        vector4(277.4546, -1209.6931, 38.0745, 103.5304),
        vector4(-204.2801, -1021.9576, 28.7246, 160.1426)
    },
    stops = {
        { label = 'Dutch London Street', coords = vector4(-535.2922, -1281.5186, 25.9023, 152.4937) },
        { label = 'Strawberry Station', coords = vector4(277.4546, -1209.6931, 38.0745, 103.5304) },
        { label = 'Burton Station', coords = vector4(-287.3761, -324.8501, 9.1769, 179.5989) },
        { label = 'South Boulevard - Del Perro', coords = vector4(-830.5764, -137.6645, 19.1284, 299.4058) },
        { label = 'Del Perro Station', coords = vector4(-1357.8612, -468.3155, 14.1558, 28.9582) },
        { label = 'Little Seoul Station', coords = vector4(-487.2101, -680.7075, 10.9279, 90.0807) },
        { label = 'Alta Street', coords = vector4(-204.2801, -1021.9576, 28.7246, 160.1426) }
    }
})

HHCustomRoute('metro_outbound', {
    label = 'LSIA Connector to South Boulevard - Del Perro',
    description = 'Service Station route through LSIA, then back onto the southbound city line ending at South Boulevard - Del Perro.',
    minLevel = 2,
    xpPerStop = 36,
    bonusXP = 100,
    bonusPay = 850,
    payMin = 350,
    payMax = 550,
    cruiseMph = 45,
    maxMph = 55,
    direction = false,
    spawn = vector4(-535.2922, -1281.5186, 25.9023, 152.4937),
    spawnFallbacks = {
        vector4(-871.9128, -2308.4824, -12.6295, 158.7546),
        vector4(-535.2922, -1281.5186, 25.9023, 152.4937)
    },
    stops = {
        { label = 'Dutch London Street', coords = vector4(-535.2922, -1281.5186, 25.9023, 152.4937) },
        { label = 'LSIA Parking Southbound', coords = vector4(-871.9128, -2308.4824, -12.6295, 158.7546), radius = 48.0 },
        { label = 'LSIA Terminal Southbound', coords = vector4(-1069.6425, -2711.2202, -6.7837, 139.2370), radius = 48.0 },
        { label = 'LSIA Terminal Return', coords = vector4(-1085.6927, -2706.8328, -8.2950, 318.8720), radius = 48.0 },
        { label = 'LSIA Parking Return', coords = vector4(-893.7178, -2325.4309, -13.2465, 339.9602), radius = 48.0 },
        { label = 'Dutch London Street Return', coords = vector4(-535.2922, -1281.5186, 25.9023, 152.4937) },
        { label = 'Strawberry Station', coords = vector4(277.4546, -1209.6931, 38.0745, 103.5304) },
        { label = 'Burton Station', coords = vector4(-287.3761, -324.8501, 9.1769, 179.5989) },
        { label = 'South Boulevard - Del Perro', coords = vector4(-830.5764, -137.6645, 19.1284, 299.4058) }
    }
})

HHCustomRoute('metro_inbound', {
    label = 'Del Perro to Alta Street Express',
    description = 'Shorter higher-pay service from South Boulevard - Del Perro to Alta Street.',
    minLevel = 3,
    xpPerStop = 48,
    bonusXP = 135,
    bonusPay = 1200,
    payMin = 650,
    payMax = 900,
    cruiseMph = 42,
    maxMph = 52,
    direction = false,
    spawn = vector4(-830.5764, -137.6645, 19.1284, 299.4058),
    spawnFallbacks = {
        vector4(-1357.8612, -468.3155, 14.1558, 28.9582),
        vector4(-204.2801, -1021.9576, 28.7246, 160.1426)
    },
    stops = {
        { label = 'South Boulevard - Del Perro', coords = vector4(-830.5764, -137.6645, 19.1284, 299.4058) },
        { label = 'Del Perro Station', coords = vector4(-1357.8612, -468.3155, 14.1558, 28.9582) },
        { label = 'Little Seoul Station', coords = vector4(-487.2101, -680.7075, 10.9279, 90.0807) },
        { label = 'Alta Street', coords = vector4(-204.2801, -1021.9576, 28.7246, 160.1426) }
    }
})

Config.RouteOrder = {
    'metro_short_lsia',
    'metro_outbound',
    'metro_inbound',
    'metro_full_loop',
    'freight_supply'
}
