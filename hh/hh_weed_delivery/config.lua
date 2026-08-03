Config = {}

Config.Debug = false
Config.ResourceBrand = 'HH Weed Delivery'

-- Core job locations
Config.StartPed = {
    model = 'g_m_y_mexgoon_02',
    coords = vector4(371.4579, -812.8884, 29.2900, 137.2811), -- NPC location
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

Config.VanSpawn = vector4(365.5284, -824.6230, 29.2930, 176.7606) -- Burrito spawn location
Config.VanModel = 'burrito3'
Config.VanPlatePrefix = 'HHWD'
Config.SpawnWithFullFuel = true
Config.FullFuelAmount = 100.0

-- Change this if you want your farm pickup somewhere else.
Config.FarmPickup = {
    label = 'Grapeseed Farm Supply Pickup',
    coords = vector4(2220.82, 5577.34, 53.84, 92.0)
}

Config.ReturnVanToStart = true
Config.SpawnClearRadius = 4.0
Config.InteractDistance = 3.0
Config.DeliveryInteractDistance = 5.0
Config.JobCooldownSeconds = 60
Config.RequireJobVanNearby = true
Config.JobVanNearDistance = 18.0

-- GPS / blip styling
Config.UseGpsRoute = true
Config.RouteBlipColour = 27 -- purple-ish
Config.FarmBlipSprite = 140
Config.DropBlipSprite = 514
Config.ReturnBlipSprite = 225

-- Account choices: 'cash', 'bank', or custom money type your core supports.
Config.PayAccount = 'cash'
Config.DriverHireAccount = 'bank'
Config.DriverPayAccount = 'bank'

Config.Leveling = {
    MaxLevel = 30,
    Base = 450,
    Curve = 125,
    RouteCompleteBonusXP = 80
}

-- Server-side coordinate checks. Keep loose enough that FiveM sync lag does not false-fail players.
Config.ServerDistanceChecks = {
    pickup = 20.0,
    delivery = 25.0,
    returnVan = 25.0
}

-- Level tiers decide how many drops, pay, and XP a route gives.
-- The server picks the highest tier the player has unlocked.
Config.RouteTiers = {
    {
        minLevel = 1,
        label = 'Starter Shake Runs',
        dropsMin = 2,
        dropsMax = 3,
        payMin = 350,
        payMax = 575,
        xpPerDrop = 65,
        completeBonusPay = 300
    },
    {
        minLevel = 5,
        label = 'Neighborhood Supply Runs',
        dropsMin = 3,
        dropsMax = 4,
        payMin = 575,
        payMax = 875,
        xpPerDrop = 95,
        completeBonusPay = 550
    },
    {
        minLevel = 10,
        label = 'Bulk Bag Routes',
        dropsMin = 4,
        dropsMax = 5,
        payMin = 850,
        payMax = 1250,
        xpPerDrop = 125,
        completeBonusPay = 900
    },
    {
        minLevel = 18,
        label = 'High Risk City Routes',
        dropsMin = 5,
        dropsMax = 6,
        payMin = 1250,
        payMax = 1800,
        xpPerDrop = 160,
        completeBonusPay = 1500
    },
    {
        minLevel = 25,
        label = 'Kingpin Distribution',
        dropsMin = 6,
        dropsMax = 8,
        payMin = 1750,
        payMax = 2600,
        xpPerDrop = 210,
        completeBonusPay = 2500
    }
}

-- Delivery locations. The route generator will pick random unique drops.
Config.DeliveryDrops = {
    { label = 'Mirror Park Hand-Off', coords = vector4(1164.70, -320.10, 69.21, 99.0) },
    { label = 'Little Seoul Back Lot', coords = vector4(-705.02, -914.40, 19.22, 90.0) },
    { label = 'Vespucci Alley', coords = vector4(-1172.42, -1572.72, 4.66, 125.0) },
    { label = 'Strawberry Corner', coords = vector4(315.47, -1286.10, 30.55, 92.0) },
    { label = 'Davis Motel', coords = vector4(386.21, -1881.78, 25.54, 48.0) },
    { label = 'Rancho Apartments', coords = vector4(489.42, -1525.03, 29.29, 233.0) },
    { label = 'La Mesa Warehouse', coords = vector4(844.15, -902.35, 25.25, 85.0) },
    { label = 'El Burro Heights', coords = vector4(1374.37, -1519.92, 57.70, 118.0) },
    { label = 'Paleto Side Deal', coords = vector4(-107.62, 6469.47, 31.63, 45.0) },
    { label = 'Sandy Trailer Stop', coords = vector4(1707.88, 3763.55, 34.36, 220.0) },
    { label = 'Grapeseed Buyer', coords = vector4(1691.58, 4925.72, 42.08, 322.0) },
    { label = 'Harmony Gas Drop', coords = vector4(1184.53, 2635.80, 37.80, 180.0) }
}

-- Hireable driver system. Drivers earn claimable money every interval while the player is online or when they return.
Config.HiredDrivers = {
    {
        id = 'rookie',
        label = 'Rookie Runner',
        unlockLevel = 5,
        hireCost = 15000,
        payPerInterval = 450,
        xpPerInterval = 20
    },
    {
        id = 'trusted',
        label = 'Trusted Driver',
        unlockLevel = 12,
        hireCost = 45000,
        payPerInterval = 950,
        xpPerInterval = 40
    },
    {
        id = 'veteran',
        label = 'Veteran Distributor',
        unlockLevel = 20,
        hireCost = 90000,
        payPerInterval = 1700,
        xpPerInterval = 70
    }
}

Config.DriverSystem = {
    intervalMinutes = 20,
    maxBankedIntervals = 8, -- 8 intervals = 2 hours 40 minutes max stored revenue
    levelPayBoostPerLevel = 0.008, -- 0.8% per player level; keeps passive driver income from overpowering active routes
    maxDriversByLevel = {
        { level = 5, max = 1 },
        { level = 10, max = 2 },
        { level = 15, max = 3 },
        { level = 20, max = 4 },
        { level = 25, max = 5 },
        { level = 30, max = 6 }
    }
}

Config.Notifications = {
    noCore = 'QBCore was not found.',
    spawnBlocked = 'The Burrito spawn is blocked. Move vehicles away from the spawn.',
    jobStarted = 'Grab the Burrito and head to the farm pickup.',
    pickedUp = 'Supply loaded. Deliver it clean and do not wreck the van.',
    routeDone = 'All drops are complete. Return the Burrito to finish the run.',
    jobComplete = 'Run complete. Money and XP added.',
    noJob = 'You do not have an active delivery run.',
    tooFar = 'You are too far away from the job point.',
    notInVan = 'You need your job Burrito nearby for this.',
    cooldown = 'Lay low for a minute before starting another run.'
}
