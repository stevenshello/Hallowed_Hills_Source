Config = {}

-- Armored truck spawn configuration
Config.TruckSpawns = {
    {
        pos = vector4(-1078.8473, -1050.7487, 2.1502, 27.5509),
        breach = vector3(1994.4136, 3059.1167, 47.0520)
    },
    {
        pos = vector4(-3166.7324, 1066.8392, 20.6768, 269.5821),
        breach = vector3(3802.4390, 4462.0347, 4.7878)
    },
    {
        pos = vector4(2354.8760, 3133.6616, 48.2087, 256.3058),
        breach = vector3(1216.1378, -2918.4697, 5.8661)
    }
}

-- After lockpick, truck must be driven near one of these points before C4 can be planted
Config.BreachLocations = {
    vector3(1994.4136, 3059.1167, 47.0520),
    vector3(3802.4390, 4462.0347, 4.7878),
    vector3(1216.1378, -2918.4697, 5.8661)
}
Config.BreachDistance = 20.0
Config.ShowBreachBlip = true
Config.BreachBlipSprite = 161
Config.BreachBlipColor = 7 -- Purple GPS marker
Config.BreachBlipScale = 0.9

-- Truck model and settings
Config.TruckModel = 'stockade'
Config.TruckArmor = 1000
Config.TruckSpeed = 50.0 -- MPH limit

-- Lockpick configuration
Config.LockpickItem = 'lockpick'
Config.LockpickTime = 15000 -- 15 seconds to lockpick truck
Config.LockpickDifficulty = { 'easy', 'easy', 'easy', 'easy', 'easy' } -- Lockpick minigame difficulty

-- C4 explosive configuration
Config.C4Item = 'weapon_c4'
Config.C4PlantTime = 10000 -- 10 seconds to plant C4
Config.C4DetonateTime = 120000 -- 2 minute countdown
Config.ExplosionRange = 5.0 -- Distance from C4 to truck

-- Money bag configuration
Config.MoneyBags = {
    min = 1,
    max = 6,
    amountEach = 10000
}

-- Guard configuration
Config.GuardsEnabled = true
Config.GuardCount = 4
Config.GuardModels = {
    's_m_m_security_01',
    's_m_m_armoured_01',
    's_m_m_armoured_02'
}
Config.GuardWeapons = {
    'weapon_smg',
    'weapon_pumpshotgun',
    'weapon_carbinerifle'
}
Config.GuardAccuracy = 70
Config.GuardArmour = 100

-- Spawn conditions
Config.SpawnDelay = 300000 -- 5 minutes after bank robbery
Config.TruckLifetime = 1800000 -- 30 minutes before auto-despawn
Config.MaxActiveTrucks = 1 -- Only one truck at a time

-- Loot spawn positions
Config.LootOffsets = {
    { x = 0.0, y = -4.0, z = 1.5 },
    { x = 2.0, y = -3.0, z = 1.5 },
    { x = -2.0, y = -3.0, z = 1.5 },
    { x = 0.0, y = -6.0, z = 1.5 },
    { x = 3.0, y = -5.0, z = 1.5 },
    { x = -3.0, y = -5.0, z = 1.5 },
    { x = 1.5, y = -7.0, z = 1.5 },
    { x = -1.5, y = -7.0, z = 1.5 }
}

-- Special loot (rare items)
Config.SpecialLoot = {
    { item = 'goldbar', chance = 10, amount = 1 },
    { item = 'diamond', chance = 5, amount = 3 },
    { item = 'rolex', chance = 15, amount = 1 }
}

-- Bank integration
Config.Banks = {
    ['pacific'] = {
        name = 'Pacific Standard Bank',
        triggered = false,
        lastRobbery = 0
    },
    ['paleto'] = {
        name = 'Blaine County Savings',
        triggered = false,
        lastRobbery = 0
    },
    ['blaine'] = {
        name = 'Paleto Bank',
        triggered = false,
        lastRobbery = 0
    },
    ['fleeca'] = {
        name = 'Fleeca Bank',
        triggered = false,
        lastRobbery = 0
    }
}

-- Blip configuration
Config.ShowBlip = true
Config.BlipSprite = 477
Config.BlipColor = 1
Config.BlipScale = 0.8

-- Notification messages
Config.TruckSpotted = "A money truck has spawned"
Config.TruckDestroyed = "Armored truck destroyed!"
Config.LootObtained = "You found a money bag!"
Config.BombPlanted = "C4 has been planted successfully!"
Config.BombDetonated = "C4 detonated!"
Config.RequireC4 = "You need C4 to breach this truck!"

-- Interaction settings
Config.InteractDistance = 3.0
Config.LootPickupTime = 5000 -- 5 seconds to pick up money bag

-- Police alert
Config.PoliceAlert = true
Config.PoliceAlertMessage = "Armored bank truck has been spotted near"
Config.MinPoliceRequired = 0

-- Economic settings
Config.GlobalCooldown = 1800000 -- 30 minutes between any bank truck spawns
Config.EconomyMultiplier = 1.0 -- Multiplier for money amounts

print('^2[ARMOREDRUCKS]^7 Config loaded successfully!')
