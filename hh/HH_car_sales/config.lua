Config = {}

Config.Debug = false

-- Core/resources
Config.CoreName = 'qb-core'
Config.MenuResource = 'qb-menu'
Config.TargetResource = 'qb-target' -- optional; E-key fallback works if missing/stopped

-- HH branding
Config.DealerName = 'Hallowed Hills Auto Sales'
Config.NotifyTitle = 'HH Auto Sales'

-- NPC location provided by Ghost
Config.NPC = {
    model = 'a_m_m_business_01',
    coords = vector4(-33.4726, -1103.6573, 26.4223, 82.5916),
    scenario = 'WORLD_HUMAN_CLIPBOARD'
}

-- Where the purchased vehicle spawns after buying.
-- Tune this if another resource/object blocks the spot.
Config.PurchaseSpawn = vector4(-51.8525, -1111.2114, 26.4358, 73.9385)
Config.SpawnIntoVehicle = true
Config.GiveKeysEvent = 'vehiclekeys:client:SetOwner'

-- Owned vehicle spawn menu at this same NPC.
-- This is basically a small dealership garage menu.
Config.OwnedVehicleMenu = true
Config.OwnedSpawn = vector4(-51.8525, -1111.2114, 26.4358, 73.9385)
Config.OwnedSpawnRadius = 4.0
Config.SpawnOwnedIntoVehicle = true

-- Keep this true if this NPC should only deal with original GTA/FiveM vehicles from the whitelist below.
-- Set false only if you intentionally want this NPC to spawn custom/import vehicles the player owns.
Config.OwnedMenuVanillaOnly = true

-- Garage state handling. Common QBCore: 1 = stored/in garage, 0 = out.
-- Keep OnlyStored true to prevent easy duplicate vehicle spawning.
Config.OwnedSpawnOnlyStored = true
Config.VehicleStateInGarage = 1
Config.VehicleStateOut = 0

-- Fuel support. Set to false if you do not use one of these.
Config.FuelResource = 'LegacyFuel' -- LegacyFuel, cdn-fuel, ps-fuel, ox_fuel, or false

-- Payment and ownership
Config.PaymentAccount = 'bank' -- bank or cash
Config.DefaultGarage = 'pillboxgarage'
Config.DefaultState = 0 -- 0 = out, 1 = in garage for common QBCore schemas
Config.StartingFuel = 100
Config.EngineHealth = 1000
Config.BodyHealth = 1000

-- Important: server only allows vehicle models listed below.
-- Do NOT add custom/import addon cars here if you want this to stay vanilla only.
Config.BlockCustomVehicles = true

-- HH economy balance:
-- Tuned around normal civilian/job payouts where a starter vehicle should take a few jobs,
-- work vehicles/SUVs should feel like a mid-tier purchase, and sports cars should stay aspirational.
-- Keep these prices lower than GTA Online nonsense, but high enough that vehicles do not become throwaway items.
Config.Categories = {
    {
        key = 'compacts',
        label = 'Compacts',
        vehicles = {
            { model = 'blista', label = 'Blista', price = 18000 },
            { model = 'brioso', label = 'Brioso R/A', price = 28000 },
            { model = 'dilettante', label = 'Dilettante', price = 20000 },
            { model = 'issi2', label = 'Issi', price = 22000 },
            { model = 'panto', label = 'Panto', price = 12000 },
            { model = 'prairie', label = 'Prairie', price = 24000 },
            { model = 'rhapsody', label = 'Rhapsody', price = 19000 },
        }
    },
    {
        key = 'sedans',
        label = 'Sedans',
        vehicles = {
            { model = 'asea', label = 'Asea', price = 22000 },
            { model = 'asterope', label = 'Asterope', price = 32000 },
            { model = 'emperor', label = 'Emperor', price = 15000 },
            { model = 'fugitive', label = 'Fugitive', price = 42000 },
            { model = 'glendale', label = 'Glendale', price = 26000 },
            { model = 'ingot', label = 'Ingot', price = 18000 },
            { model = 'intruder', label = 'Intruder', price = 34000 },
            { model = 'premier', label = 'Premier', price = 24000 },
            { model = 'primo', label = 'Primo', price = 26000 },
            { model = 'regina', label = 'Regina', price = 18000 },
            { model = 'stanier', label = 'Stanier', price = 28000 },
            { model = 'stratum', label = 'Stratum', price = 30000 },
            { model = 'surge', label = 'Surge', price = 42000 },
            { model = 'tailgater', label = 'Tailgater', price = 58000 },
            { model = 'washington', label = 'Washington', price = 36000 },
        }
    },
    {
        key = 'suvs',
        label = 'SUVs',
        vehicles = {
            { model = 'baller', label = 'Baller', price = 76000 },
            { model = 'bjxl', label = 'BeeJay XL', price = 52000 },
            { model = 'cavalcade', label = 'Cavalcade', price = 62000 },
            { model = 'dubsta', label = 'Dubsta', price = 85000 },
            { model = 'fq2', label = 'FQ 2', price = 46000 },
            { model = 'granger', label = 'Granger', price = 68000 },
            { model = 'gresley', label = 'Gresley', price = 56000 },
            { model = 'habanero', label = 'Habanero', price = 48000 },
            { model = 'landstalker', label = 'Landstalker', price = 58000 },
            { model = 'mesa', label = 'Mesa', price = 50000 },
            { model = 'patriot', label = 'Patriot', price = 90000 },
            { model = 'radi', label = 'Radius', price = 42000 },
            { model = 'rocoto', label = 'Rocoto', price = 72000 },
            { model = 'seminole', label = 'Seminole', price = 46000 },
            { model = 'serrano', label = 'Serrano', price = 64000 },
        }
    },
    {
        key = 'muscle',
        label = 'Muscle',
        vehicles = {
            { model = 'buccaneer', label = 'Buccaneer', price = 52000 },
            { model = 'dominator', label = 'Dominator', price = 98000 },
            { model = 'dukes', label = 'Dukes', price = 88000 },
            { model = 'faction', label = 'Faction', price = 65000 },
            { model = 'gauntlet', label = 'Gauntlet', price = 105000 },
            { model = 'phoenix', label = 'Phoenix', price = 85000 },
            { model = 'picador', label = 'Picador', price = 43000 },
            { model = 'ruiner', label = 'Ruiner', price = 78000 },
            { model = 'sabregt', label = 'Sabre Turbo', price = 94000 },
            { model = 'slamvan', label = 'Slamvan', price = 62000 },
            { model = 'tampa', label = 'Tampa', price = 90000 },
            { model = 'vigero', label = 'Vigero', price = 70000 },
        }
    },
    {
        key = 'sports',
        label = 'Sports',
        vehicles = {
            { model = 'alpha', label = 'Alpha', price = 125000 },
            { model = 'banshee', label = 'Banshee', price = 165000 },
            { model = 'buffalo', label = 'Buffalo', price = 85000 },
            { model = 'carbonizzare', label = 'Carbonizzare', price = 225000 },
            { model = 'comet2', label = 'Comet', price = 210000 },
            { model = 'elegy2', label = 'Elegy RH8', price = 175000 },
            { model = 'feltzer2', label = 'Feltzer', price = 185000 },
            { model = 'furoregt', label = 'Furore GT', price = 195000 },
            { model = 'fusilade', label = 'Fusilade', price = 95000 },
            { model = 'futo', label = 'Futo', price = 65000 },
            { model = 'jester', label = 'Jester', price = 215000 },
            { model = 'kuruma', label = 'Kuruma', price = 155000 },
            { model = 'massacro', label = 'Massacro', price = 220000 },
            { model = 'ninef', label = '9F', price = 190000 },
            { model = 'penumbra', label = 'Penumbra', price = 72000 },
            { model = 'rapidgt', label = 'Rapid GT', price = 185000 },
            { model = 'schafter3', label = 'Schafter V12', price = 165000 },
            { model = 'sultan', label = 'Sultan', price = 90000 },
            { model = 'surano', label = 'Surano', price = 200000 },
        }
    },
    {
        key = 'motorcycles',
        label = 'Motorcycles',
        vehicles = {
            { model = 'akuma', label = 'Akuma', price = 42000 },
            { model = 'bagger', label = 'Bagger', price = 28000 },
            { model = 'bati', label = 'Bati 801', price = 55000 },
            { model = 'carbonrs', label = 'Carbon RS', price = 65000 },
            { model = 'daemon', label = 'Daemon', price = 32000 },
            { model = 'double', label = 'Double-T', price = 50000 },
            { model = 'faggio', label = 'Faggio', price = 8000 },
            { model = 'hexer', label = 'Hexer', price = 30000 },
            { model = 'nemesis', label = 'Nemesis', price = 38000 },
            { model = 'pcj', label = 'PCJ-600', price = 36000 },
            { model = 'ruffian', label = 'Ruffian', price = 40000 },
            { model = 'sanchez', label = 'Sanchez', price = 32000 },
            { model = 'vader', label = 'Vader', price = 37000 },
        }
    },
    {
        key = 'vans_trucks',
        label = 'Vans & Trucks',
        vehicles = {
            { model = 'bison', label = 'Bison', price = 56000 },
            { model = 'bobcatxl', label = 'Bobcat XL', price = 44000 },
            { model = 'burrito3', label = 'Burrito', price = 62000 },
            { model = 'camper', label = 'Camper', price = 70000 },
            { model = 'journey', label = 'Journey', price = 78000 },
            { model = 'minivan', label = 'Minivan', price = 42000 },
            { model = 'paradise', label = 'Paradise', price = 52000 },
            { model = 'pony', label = 'Pony', price = 54000 },
            { model = 'rebel', label = 'Rebel', price = 46000 },
            { model = 'rumpo', label = 'Rumpo', price = 58000 },
            { model = 'sadler', label = 'Sadler', price = 52000 },
            { model = 'sandking', label = 'Sandking XL', price = 95000 },
            { model = 'youga', label = 'Youga', price = 52000 },
        }
    },
}
