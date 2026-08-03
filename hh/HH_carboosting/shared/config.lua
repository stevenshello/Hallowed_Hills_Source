Config = Config or {}

Config.Mod = 'carboosting'
Config.Debug = false
Config.RequireHubForRequests = true
Config.RequireHubForStorePurchase = true
Config.RequireStorePickupForCollect = true

Config.Commands = {
    openMenu = 'boost',
    openMenuAlias = 'carboost',
    adminMenu = 'boostadmin'
}

Config.RequiredLaptopItems = {
    'carboosting_laptop',
    'laptop'
}

Config.Minigame = {
    durationSeconds = 30,
    codeBlocks = 5,
    maxFailBeforeCooldown = 3,
    failCooldownSeconds = 45
}

Config.ContractTimeoutSeconds = 1800
Config.TrackingIntervalMs = 3000
Config.MinPoliceResponders = 4
Config.MaxCrewMembers = 4
Config.RewardAccount = 'cash'
Config.BuyoutDepositAccount = 'bank'
Config.BuyoutDepositPercent = 0.20
Config.BuyerHubUseMainHub = true
Config.BuyerHub = {
    label = 'Boost Buyer Hub',
    coords = vector3(707.21, -966.91, 30.41),
    radius = 8.0,
    heading = 180.0
}
Config.ReturnLocation = {
    label = 'Boost Return Buyer',
    coords = vector4(692.9395, -1008.1181, 22.7941, 182.5181),
    radius = 35.0
}
Config.CryptoLabel = 'Boost Chips'

Config.VehicleIntel = {
    classSpeedMph = {
        D = { min = 110, max = 140 },
        C = { min = 135, max = 165 },
        B = { min = 160, max = 185 },
        A = { min = 180, max = 205 },
        S = { min = 195, max = 220 },
        SS = { min = 210, max = 235 }
    },
    saleValueMultiplier = {
        D = { min = 0.9, max = 1.2 },
        C = { min = 0.95, max = 1.25 },
        B = { min = 1.0, max = 1.3 },
        A = { min = 1.0, max = 1.35 },
        S = { min = 1.0, max = 1.4 },
        SS = { min = 1.05, max = 1.5 }
    },
    sleeper = {
        label = 'Sleeper Build',
        tunerChipLabel = 'Tuner Chip',
        chancePercentByClass = {
            D = 3.5,
            C = 2.2,
            B = 1.4,
            A = 1.0,
            S = 0.8,
            SS = 0.6
        },
        speedMph = { min = 215, max = 232 },
        saleValue = { min = 500000, max = 600000 }
    }
}

Config.VehicleOwnership = {
    enabled = true,
    table = 'player_vehicles',
    plateColumn = 'plate',
    citizenIdColumn = 'citizenid',
    licenseColumn = 'license',
    modelColumn = 'vehicle',
    hashColumn = 'hash',
    modsColumn = 'mods',
    stateColumn = 'state',
    storedColumn = 'stored',
    garageColumn = 'garage',
    defaultGarage = 'pillboxgarage',
    fuelColumn = 'fuel',
    engineColumn = 'engine',
    bodyColumn = 'body'
}

Config.Levels = {
    [1] = 0,
    [2] = 650,
    [3] = 1500,
    [4] = 2700,
    [5] = 4300,
    [6] = 6500,
    [7] = 9200,
    [8] = 12500,
    [9] = 16400,
    [10] = 21000,
    [11] = 26300,
    [12] = 32300,
    [13] = 39100,
    [14] = 46700,
    [15] = 55100
}

Config.PoliceJobs = {
    police = true,
    sheriff = true,
    state = true
}

Config.Hub = {
    label = 'Signal Exchange',
    coords = vector3(707.21, -966.91, 30.41),
    radius = 2.0
}

Config.StorePickup = {
    label = 'Dead Drop Locker',
    coords = vector3(699.41, -970.88, 30.41),
    radius = 2.0
}

Config.DeliveryLocations = {
    vector4(965.45, -2182.73, 30.52, 176.88),
    vector4(1219.56, -3005.19, 5.87, 91.25),
    vector4(1717.82, 3323.84, 41.22, 104.63),
    vector4(2785.56, 3469.86, 55.67, 247.53),
    vector4(-1093.43, -1266.12, 5.16, 114.26),
    vector4(-573.18, -1691.30, 19.21, 267.17),
    vector4(-201.74, -1308.36, 31.31, 277.08),
    vector4(173.80, -3202.64, 5.80, 274.42)
}

Config.SearchAreas = {
    { center = vector3(219.30, -806.02, 30.73), radius = 200.0 },
    { center = vector3(356.42, -1110.81, 29.41), radius = 215.0 },
    { center = vector3(-76.80, -1822.16, 26.94), radius = 190.0 },
    { center = vector3(-300.17, -1033.59, 30.38), radius = 185.0 },
    { center = vector3(-708.72, -913.60, 19.22), radius = 195.0 },
    { center = vector3(-1115.35, -1486.97, 4.37), radius = 205.0 },
    { center = vector3(1036.39, -760.16, 57.58), radius = 185.0 },
    { center = vector3(1218.50, -320.87, 69.31), radius = 200.0 },
    { center = vector3(1148.63, -986.62, 45.94), radius = 190.0 },
    { center = vector3(-1544.10, -430.28, 35.44), radius = 210.0 },
    { center = vector3(-1636.87, -907.65, 8.16), radius = 190.0 },
    { center = vector3(1723.54, 3716.95, 34.22), radius = 230.0 },
    { center = vector3(2532.48, 2593.55, 37.95), radius = 245.0 }
}

Config.Contracts = {
    { key = 'd3', label = 'Class D / Tier 3', class = 'D', tier = 3, payout = 30000, chips = 30, xp = 180, requiredHacks = 5 },
    { key = 'd2', label = 'Class D / Tier 2', class = 'D', tier = 2, payout = 35000, chips = 35, xp = 220, requiredHacks = 8, unlock = { key = 'd3', count = 5 } },
    { key = 'd1', label = 'Class D / Tier 1', class = 'D', tier = 1, payout = 40000, chips = 40, xp = 250, requiredHacks = 10, unlock = { key = 'd2', count = 8 } },

    { key = 'c3', label = 'Class C / Tier 3', class = 'C', tier = 3, payout = 60000, chips = 60, xp = 320, requiredHacks = 6, unlock = { key = 'd1', count = 8 } },
    { key = 'c2', label = 'Class C / Tier 2', class = 'C', tier = 2, payout = 70000, chips = 70, xp = 360, requiredHacks = 8, unlock = { key = 'c3', count = 8 } },
    { key = 'c1', label = 'Class C / Tier 1', class = 'C', tier = 1, payout = 80000, chips = 80, xp = 420, requiredHacks = 10, unlock = { key = 'c2', count = 8 } },

    { key = 'b3', label = 'Class B / Tier 3', class = 'B', tier = 3, payout = 100000, chips = 100, xp = 520, requiredHacks = 6, unlock = { key = 'c1', count = 8 } },
    { key = 'b2', label = 'Class B / Tier 2', class = 'B', tier = 2, payout = 125000, chips = 125, xp = 610, requiredHacks = 8, unlock = { key = 'b3', count = 8 } },
    { key = 'b1', label = 'Class B / Tier 1', class = 'B', tier = 1, payout = 125000, chips = 125, xp = 680, requiredHacks = 10, unlock = { key = 'b2', count = 8 } },

    { key = 'a3', label = 'Class A / Tier 3', class = 'A', tier = 3, payout = 200000, chips = 200, xp = 860, requiredHacks = 7, unlock = { key = 'b1', count = 8 }, requiresDualRole = true },
    { key = 'a2', label = 'Class A / Tier 2', class = 'A', tier = 2, payout = 260000, chips = 260, xp = 940, requiredHacks = 9, unlock = { key = 'a3', count = 8 }, requiresDualRole = true },
    { key = 'a1', label = 'Class A / Tier 1', class = 'A', tier = 1, payout = 320000, chips = 320, xp = 1040, requiredHacks = 11, unlock = { key = 'a2', count = 8 }, requiresDualRole = true },

    { key = 's3', label = 'Class S / Tier 3', class = 'S', tier = 3, payout = 500000, chips = 500, xp = 1280, requiredHacks = 8, unlock = { key = 'a1', count = 8 }, requiresDualRole = true },
    { key = 's2', label = 'Class S / Tier 2', class = 'S', tier = 2, payout = 750000, chips = 750, xp = 1550, requiredHacks = 10, unlock = { key = 's3', count = 8 }, requiresDualRole = true },
    { key = 's1', label = 'Class S / Tier 1', class = 'S', tier = 1, payout = 900000, chips = 900, xp = 1780, requiredHacks = 12, unlock = { key = 's2', count = 8 }, requiresDualRole = true },

    { key = 'ss1', label = 'Class SS / Tier 1', class = 'SS', tier = 1, payout = 1200000, chips = 1200, xp = 2200, requiredHacks = 14, unlock = { key = 's1', count = 8 }, requiresDualRole = true }
}

Config.StoreItems = {
    { key = 'vpn_module', label = 'VPN Module', item = 'vpn', amount = 1, cost = 90, stockPerRestart = 12 },
    { key = 'advanced_lockpick', label = 'Advanced Lockpick', item = 'advancedlockpick', amount = 1, cost = 120, stockPerRestart = 18 },
    { key = 'electronickit', label = 'Electronic Kit', item = 'electronickit', amount = 1, cost = 180, stockPerRestart = 12 },
    { key = 'harness', label = 'Racing Harness', item = 'harness', amount = 1, cost = 220, stockPerRestart = 8 },
    { key = 'repairkit', label = 'Repair Kit', item = 'repairkit', amount = 1, cost = 70, stockPerRestart = 25 }
}

Config.VehiclePools = {
    d3 = { 'asbo', 'blista', 'dilettante', 'panto', 'asea', 'primo', 'regina', 'stanier' },
    d2 = { 'asterope', 'intruder', 'premier', 'stratum', 'buffalo', 'penumbra', 'futo', 'sultan' },
    d1 = { 'tailgater', 'schafter2', 'oracle2', 'sentinel2', 'jester3', 'kuruma', 'gauntlet', 'dominator' },

    c3 = { 'comet2', 'elegy2', 'ninef', 'feltzer2', 'massacro', 'coquette', 'flashgt', 'omnis' },
    c2 = { 'comet5', 'growler', 'vectre', 'cypher', 'sultan3', 'rt3000', 'calico', 'zr350' },
    c1 = { 'italigto', 'pariah', 'neo', 'italirsx', 'tenf', 'tenf2', 'coquette4', 'jugular' },

    b3 = { 'adder', 'entityxf', 'osiris', 'turismor', 'tempesta', 'thrax', 'fmj', 'vagner' },
    b2 = { 'krieger', 'emerus', 'tyrus', 'xa21', 'zorrusso', 'tigon', 'lm87', 'torero2' },
    b1 = { 'ignus', 'zeno', 'entity3', 'turismo3', 'virtue', 'deveste', 'tyrant', 'visione' },

    a3 = { 'champion', 's80', 'reaper', 'nero2', 'furia', 'thrax', 'krieger', 'emerus' },
    a2 = { 'ignus', 'zeno', 'lm87', 'torero2', 'entity3', 'turismo3', 'deveste', 'tyrant' },
    a1 = { 'furia', 'zorrusso', 'tigon', 'thrax', 'krieger', 'emerus', 'ignus', 'lm87' },

    s3 = { 'thrax', 'krieger', 'emerus', 'ignus', 'zeno', 'lm87' },
    s2 = { 'thrax', 'krieger', 'emerus', 'ignus', 'zeno', 'lm87', 'torero2' },
    s1 = { 'thrax', 'krieger', 'emerus', 'ignus', 'zeno', 'lm87', 'torero2', 'entity3' },

    ss1 = { 't20', 'taipan', 'tyrant', 'zeno', 'lm87', 'torero2', 'ignus', 'thrax' }
}

Config.Racing = {
    enabled = true,
    unlockLevel = 8,
    countdownSeconds = 8,
    maxRaceSeconds = 300,
    startRadius = 18.0,
    finishRadius = 20.0,
    transferOwnership = true,
    vehicleTable = 'player_vehicles',
    plateColumn = 'plate',
    citizenIdColumn = 'citizenid',
    licenseColumn = 'license',
    tracks = {
        {
            key = 'lsia_sprint',
            label = 'LSIA Pinkslip Sprint',
            start = vector4(-1037.78, -2733.73, 20.17, 330.0),
            finish = vector3(-689.45, -2416.85, 13.94)
        },
        {
            key = 'sandy_run',
            label = 'Sandy Pinkslip Run',
            start = vector4(1733.42, 3308.62, 41.22, 17.0),
            finish = vector3(2159.52, 4795.48, 41.16)
        }
    }
}
