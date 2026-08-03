Config = {}

-- Framework shim (rename-friendly). If you ported QB→HD, just change this.
Config.CoreExport = 'qb-core'  -- or 'hd-core' if your rename exports that

-- Money account for payouts
Config.PayAccount = 'bank' -- 'cash' or 'bank'

-- Require a pilot license item? (set name below)
Config.RequireLicense = false
Config.LicenseItem = 'pilot_license'

-- Use qb-target if available
Config.UseQBTarget = true

-- Keybind for interactions if not using qb-target
Config.InteractKey = 38 -- E

-- XP thresholds for ranks
Config.Ranks = {
    { name = 'Student',    xp = 0,    tier = 1 },
    { name = 'Private',    xp = 500,  tier = 2 },
    { name = 'Commercial', xp = 1500, tier = 3 },
    { name = 'ATP',        xp = 4000, tier = 4 },
}

-- Plane tiers the player can fly/rent as they rank up.
-- You can add modded planes here too (model names).
Config.Tiers = {
    [1] = { name = 'Trainer / Light Prop', planes = { 'dodo', 'duster', 'cuban800', 'velum' },       rent = { deposit = 1500, fee = 500 } },
    [2] = { name = 'Light Jet / Utility',   planes = { 'vestra', 'mammatus', 'velum2' },             rent = { deposit = 4000, fee = 1200 } },
    [3] = { name = 'Biz Jet / Regional',    planes = { 'shamal', 'luxor', 'luxor2', 'nimbus' },      rent = { deposit = 9500, fee = 2500 } },
    [4] = { name = 'Medium / Military',     planes = { 'miljet', 'titan' },                          rent = { deposit = 20000, fee = 6000 } },
}

-- Airports (add more freely)
Config.Airports = {
    LSIA = {
        label = 'Los Santos International',
        terminal = vector3(-1037.0, -2737.8, 20.2),
        spawn = {
            vector4(-981.4, -2993.4, 13.9, 60.0),
            vector4(-987.7, -2986.5, 13.9, 60.0),
            vector4(-994.1, -2979.4, 13.9, 60.0),
        },
        landZone = vector3(-1315.0, -2668.0, 13.9)
    },
    SANDY = {
        label = 'Sandy Shores Airfield',
        terminal = vector3(1738.3, 3298.7, 41.1),
        spawn = {
            vector4(1731.5, 3293.5, 41.1, 105.0),
            vector4(1719.7, 3258.0, 41.1, 105.0),
        },
        landZone = vector3(1735.3, 3239.1, 41.1)
    },
    GRAPE = {
        label = 'Grapeseed Airstrip',
        terminal = vector3(2149.9, 4816.4, 41.2),
        spawn = {
            vector4(2127.3, 4804.8, 41.2, 120.0),
            vector4(2138.2, 4809.3, 41.2, 120.0),
        },
        landZone = vector3(2136.5, 4781.4, 41.2)
    }
}

-- Contract generation
Config.Contract = {
    minDistance = 1200.0,    -- meters (filter too-close hops)
    basePerKm  = { cargo = 250, passenger = 180 }, -- $ per km type base (scaled)
    seatPay    = 200,        -- extra per passenger seat used
    kgPay      = 2,          -- extra per kg of cargo
    durationMin = 10,        -- minutes to finish (soft)
    bonusOnTime = 0.15,      -- payout bonus for on-time
    damagePenaltyPer10 = 0.08, -- -8% per 10% body damage
}

-- Passenger & cargo ranges by tier
Config.Payload = {
    [1] = { pax = {1, 3},  cargoKg = {100, 400} },
    [2] = { pax = {2, 6},  cargoKg = {300, 1000} },
    [3] = { pax = {4, 10}, cargoKg = {800, 2500} },
    [4] = { pax = {8, 20}, cargoKg = {2000, 6000} },
}

-- Blips
Config.Blips = {
    terminal = { color = 3,  sprite = 569, scale = 0.7 },
    contract = { color = 29, sprite = 501, scale = 0.9 },
    land     = { color = 1,  sprite = 359, scale = 0.8 },
}

-- Debug markers if no qb-target
Config.DrawMarkers = true
Config.MarkerColor = { r=50, g=150, b=255, a=180 }
