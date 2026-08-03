Config = {}

-- Timer configuration
Config.AirdropInterval = 3600000 -- 1 hour in milliseconds
Config.WarningTime = 300000 -- 5 minutes in milliseconds

-- Airdrop spawn locations (random selection)
Config.SpawnLocations = {
    vector3(-1047.6801, -3337.0500, 14.1466), -- Los Santos
    vector3(1852.6326, 1249.0957, 160.7565),   -- Sandy Shores
    vector3(2482.6016, 4716.8853, 34.3058), -- Paleto Bay
    vector3(1665.0168, -13.7249, 173.7742),  -- Grapeseed
    vector3(-278.0786, -2456.6409, 6.0005), -- Mount Chiliad area
    vector3(1400.6261, 3164.4966, 40.4141), -- Ocean location
}
-- Weapon loot table
Config.WeaponLoot = {
    { weapon = 'weapon_pistol', ammo = 50 },
    { weapon = 'weapon_pistol50', ammo = 25 },
    { weapon = 'weapon_microsmg', ammo = 100 },
    { weapon = 'weapon_smg', ammo = 75 },
    { weapon = 'weapon_assaultsmg', ammo = 60 },
    { weapon = 'weapon_mg', ammo = 200 },
    { weapon = 'weapon_combatmg', ammo = 100 },
    { weapon = 'weapon_pumpshotgun', ammo = 20 },
    { weapon = 'weapon_sawnoffshotgun', ammo = 12 },
    { weapon = 'weapon_assaultshotgun', ammo = 16 },
    { weapon = 'weapon_bullpupshotgun', ammo = 14 },
    { weapon = 'weapon_assaultrifle', ammo = 90 },
    { weapon = 'weapon_carbinerifle', ammo = 90 },
    { weapon = 'weapon_advancedrifle', ammo = 90 },
    { weapon = 'weapon_specialcarbine', ammo = 90 },
    { weapon = 'weapon_bullpuprifle', ammo = 90 },
    { weapon = 'weapon_sniperrifle', ammo = 10 },
}

-- Airdrop parachute model
Config.AirdropModel = 'p_cargo_chute_s'

-- Airdrop crate model
Config.CrateModel = 'prop_drop_armscrate_01'

-- Blip configuration
Config.ShowBlip = true
Config.BlipSprite = 307
Config.BlipColor = 1
Config.BlipScale = 0.8

-- Notification messages
Config.AnnouncementMessage = "An airdrop has been detected in the area!"
Config.WarningMessage = "Warning: An airdrop will land in 5 minutes!"
Config.InteractMessage = "Press ~INPUT_CONTEXT~ to loot the airdrop"

-- Loot cooldown per player (15 minutes)
Config.LootCooldown = 900000

-- Maximum distance to interact with airdrop
Config.InteractDistance = 3.0
