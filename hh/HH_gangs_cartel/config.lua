Config = Config or {}

Config.Framework = 'qb'

Config.CreateGangCost = 75000
Config.TruckMissionRewardCash = 20000

-- Truck Mission Rewards Configuration
Config.TruckMissionRewards = {
  cashAmount = 20000,        -- $20,000 cash reward
  weaponCountMin = 5,        -- Minimum number of assault rifles to give
  weaponCountMax = 10,       -- Maximum number of assault rifles to give
  enableRandomWeapons = true -- Enable/disable random weapon rewards
}

-- Truck unload weapon pool (assault rifles only)
Config.AssaultWeaponLoot = {
  { name = 'weapon_assaultrifle', weight = 20 },
  { name = 'weapon_assaultrifle_mk2', weight = 10 },
  { name = 'weapon_carbinerifle', weight = 20 },
  { name = 'weapon_carbinerifle_mk2', weight = 10 },
  { name = 'weapon_advancedrifle', weight = 15 },
  { name = 'weapon_specialcarbine', weight = 15 },
  { name = 'weapon_specialcarbine_mk2', weight = 5 },
  { name = 'weapon_bullpuprifle', weight = 10 },
  { name = 'weapon_bullpuprifle_mk2', weight = 5 },
  { name = 'weapon_militaryrifle', weight = 10 },
  { name = 'weapon_compactrifle', weight = 5 }
}

-- Zone Income Settings
Config.ZoneIncomeBase = 300       -- Base payment per zone per paycheck
Config.ZoneIncomeInterval = 15    -- 15 minutes between zone payments
Config.ZoneIncomePlayers = true   -- Multiply by number of online players

-- Gang Paycheck Settings
Config.GangPaycheckBase = 300          -- Base payment per gang per paycheck ($1000)
Config.GangPaycheckInterval = 15        -- 15 minutes between gang paychecks
Config.GangPaycheckPlayers = true        -- Scale payment by number of online players
Config.GangPaycheckEnabled = true         -- Enable/disable gang paycheck system

Config.CaptureDuration = 165 -- 165 seconds
Config.DefenseDuration = 300 -- 5 minutes
Config.ZoneCooldown = 60 * 60
Config.UnloadTimer = 165 -- 165 seconds for unloading timer

Config.UsePmaVoice = true
Config.NPWD = false

Config.PoliceJobs = { 'police', 'gtf' }
Config.PoliceJobLabels = {
  police = 'Police',
  gtf = 'GTF Task Force'
}
Config.EmsJobs = { 'ambulance' }

-- Global truck flow:
-- - Only one global truck can be active at a time.
-- - Trucks auto-spawn from random spawn points.
-- - After a truck is cleared/turned in, that truck type waits this many minutes before respawning.
-- - Each truck type has a fixed destination zone.
Config.GlobalTruckMissions = {
  Enabled = true,
  SpawnIntervalMinutes = 60,
  SpawnOnRestartDelaySec = 1800,
  MaxActiveTrucks = 3,
  TruckTypes = {
    { id = 'weapons', staticId = 'truck_weapons', label = 'Armory', model = 'benson', targetZoneId = 'sandy_oil' },
    { id = 'drugs', staticId = 'truck_drugs', label = 'Drugs', model = 'mule3', targetZoneId = 'drug_yard' },
    { id = 'nuclear', staticId = 'truck_nuclear', label = 'Nuclear', model = 'pounder', targetZoneId = 'docks' }
  },
  SpawnPoints = {
    { label = 'Route 68 East', coords = vector3(2659.0928, 1671.4520, 24.4886), heading = 264.9886 },
    { label = 'Sandy Airfield', coords = vector3(1992.5486, 3072.2698, 47.0307), heading = 184.4703 },
    { label = 'Paleto Bay', coords = vector3(-117.1884, 6453.7354, 31.3859), heading = 236.3559 },
    { label = 'Great Ocean', coords = vector3(-3154.6731, 1088.8613, 20.7072), heading = 240.4247 }
  }
}

Config.Ranks = {
  [1] = { name = 'Owner', perms = { invite=true, set_freq=true, set_ranks=true, manage_storage=true, start_mission=true, capture_zone=true } },
  [2] = { name = 'Lieutenant', perms = { invite=true, set_freq=true, set_ranks=false, manage_storage=true, start_mission=true, capture_zone=true } },
  [3] = { name = 'Member', perms = { invite=false, set_freq=false, set_ranks=false, manage_storage=false, start_mission=true, capture_zone=true } },
  [4] = { name = 'Recruit', perms = { invite=false, set_freq=false, set_ranks=false, manage_storage=false, start_mission=false, capture_zone=true } },
}

Config.GangTasks = {
  { key = 'members', label = 'Recruit 5 members', type = 'count_members', target = 5 },
  { key = 'cash', label = 'Deposit $50,000 into gang funds', type = 'deposit_cash', target = 50000 },
  { key = 'zone_income', label = 'Accumulate $50,000 from gang zones', type = 'zone_income', target = 50000 }
}

Config.WeaponLoot = {
  { name = 'weapon_pistol', weight = 30 },
  { name = 'weapon_smg', weight = 20 },
  { name = 'weapon_pumpshotgun', weight = 15 },
  { name = 'weapon_assaultrifle', weight = 10 },
  { name = 'weapon_microsmg', weight = 25 }
}

-- Flagpole model and spawn offsets
Config.FlagPole = {
  model = 'prop_flagpole_1a',  -- Using flagpole model
  zOffset = 1.95,  -- Adjusting for the height of the flagpole
  heading = 0.0    -- Default heading for the flagpole
}

-- Truck spawn settings
Config.TruckSpawn = {
  spawnRadius = 10.0, -- How far from the flagpole to spawn the truck
  heading = 0.0,     -- Default heading for the truck
  zOffset = 1.0      -- Z-offset when spawning the truck
}

Config.CartelCampaign = {
  DefaultZoneId = 'drug_yard',
  TrueOwnerShares = 2,
  ControllerShares = 1,
  RevenueInfluenceDivisor = 1000,
  TruckInfluence = 100,
  ZoneKillInfluence = 60,
  DrugMissionInfluence = 300,
  DrugMissions = {
    Enabled = true,
    ZoneId = 'drug_yard',
    CooldownSeconds = 600,
    RewardCash = 12000,
    VehicleReturnRadius = 18.0,
    PickupRadius = 3.0,
    RequireOfficialGang = true,
    Types = {
      {
        id = 'loaded_van',
        kind = 'vehicle',
        label = 'Recover a loaded cartel van',
        vehicleModel = 'speedo',
        cargoLabel = 'bagged product',
        spawn = vector4(-1181.6383, -1520.7688, 4.3797, 303.0986)
      },
      {
        id = 'mule_run',
        kind = 'vehicle',
        label = 'Move precursor crates',
        vehicleModel = 'mule2',
        cargoLabel = 'precursor crates',
        spawn = vector4(984.4600, -2521.4600, 28.3000, 90.0000)
      },
      {
        id = 'street_tax',
        kind = 'gather',
        label = 'Collect street tax drops',
        pickupLabel = 'street tax drop',
        pickup = vector3(-1579.2794, -440.7877, 37.9790),
        collectSeconds = 8
      },
      {
        id = 'evidence',
        kind = 'gather',
        label = 'Clean up cartel evidence',
        pickupLabel = 'cartel evidence',
        pickup = vector3(-1393.4027, -583.8079, 30.2225),
        collectSeconds = 10
      },
      {
        id = 'cook_supplies',
        kind = 'gather',
        label = 'Grab cook supplies',
        pickupLabel = 'cook supplies',
        pickup = vector3(1392.3542, 3604.4028, 34.9809),
        collectSeconds = 10
      }
    }
  }
}

Config.Zones = {
  {
    id = 'sandy_oil',
    label = 'Construction Yard (Armory)',
    center = vector3(-122.6557, -986.1483, 27.2813),
    radius = 60.0,
    flagPos = vector3(-122.6557, -986.1483, 27.2813), -- Position for the flagpole
    flagHeading = 90.0,                      -- Heading for the flagpole
    truckModel = 'mule',
    truckSpawn = vector3(2087.3000488281, 3796.1999511719, 31.799999237061), -- Sandy Shores area
    truckSpawnHeading = 270.0 -- Facing west toward Los Santos
  },
  {
    id = 'docks',
    label = 'Merryweather (Nuclear)',
    center = vector3(549.5809, -3184.4968, 6.0693),
    radius = 75.0,
    flagPos = vector3(549.5809, -3184.4968, 6.0693),
    flagHeading = 358.3963,
    truckModel = 'benson',
    truckSpawn = vector3(-117.4736, 6453.2051, 31.2818), -- Grand Senora Desert
    truckSpawnHeading = 90.0 -- Facing east toward docks
  },
  {
    id = 'drug_yard',
    label = 'Kortz Center (Drugs)',
    center = vector3(-2332.2766, 262.5559, 169.6022),
    radius = 65.0,
    flagPos = vector3(-2332.2766, 262.5559, 169.6022),
    flagHeading = 19.4776,
    truckModel = 'mule',
    truckSpawn = vector3(984.46, -2521.46, 28.30),
    truckSpawnHeading = 90.0,
    specialTerritory = {
      enabled = true,
      weeklyCampaign = true,
      captureInteractionSeconds = 165,
      captureCooldownSeconds = 3600, -- 1 hour between successful street-control captures
      captureInfluence = 100,        -- Influence gained per successful hourly capture
      contestWindowSeconds = 604800,  -- 1 week of accumulated pressure
      ownerDurationSeconds = 604800,  -- true owner holds cartel rights for 1 week
      trueOwnerShares = 2,
      controllerShares = 1,
      revenueInfluenceDivisor = 1000,
      truckInfluence = 100
    }
  },
  {
    id = 'cayo_cartel_revenue',
    label = 'Cayo Cartel Revenue Zone',
    center = vector3(5018.8154, -5734.3560, 17.6774),
    radius = 95.0,
    flagPos = vector3(5018.8154, -5734.3560, 17.6774),
    flagHeading = 38.1370,
    truckEnabled = false,
    specialTerritory = {
      enabled = true,
      captureInteractionSeconds = 10, -- ALT hold interaction time
      contestWindowSeconds = 3600,    -- 1 hour
      requiredHoldSeconds = 1800,     -- 30 minutes
      ownerDurationSeconds = 43200,   -- 12 hours
      robberyCut = {
        enabled = true,
        minPercent = 0.20,
        maxPercent = 0.25
      }
    }
  }
}

Config.Blips = {
  sprite = 543,
  scale = 0.8,
  colours = {
    neutral = 0,    -- White
    gang = 1,       -- Red
    police = 3,     -- Light Blue
    capturing = 47  -- Orange
  }
}

Config.Debug = true -- Enable debug output

Config.Progression = {
  Enabled = true,
  LevelBaseXp = 1000,     -- XP required for level 1->2
  LevelStepXp = 500,      -- Each next level requires +500 more XP than previous
  XpPerLevel = 1000,      -- fallback for legacy logic
  MaxLevel = 500,
  PointsPerLevel = 1,
  CaptureZoneXp = 12,
  CaptureZoneKillXp = 20,
  TruckTurnInXp = 5,
  TruckUnloadXp = 5
}

Config.QuestRotation = {
  Enabled = true,
  DailyCount = 3,
  WeeklyCount = 3,
  MonthlyCount = 2
}

-- UI mode for quests:
-- 'standalone' = quests are NOT attached to gang UI payloads
-- 'gang' = legacy behavior (quests piggyback on gang UI payloads)
Config.QuestUiMode = 'standalone'

Config.QuestDispatch = {
  Enabled = true,
  PoliceAlerts = true,
  EmsAlerts = true
}

Config.EmsOrganTransplant = {
  Enabled = true,
  SpawnIntervalMinSec = 900,   -- 15m
  SpawnIntervalMaxSec = 1800,  -- 30m
  PayoutMin = 18000,
  PayoutMax = 35000,
  VehicleModels = { 'ambulance', 'ambulance2' }, -- Tried in order
  VehicleSpawnHeading = 0.0,
  DeliveryRadius = 12.0, -- Must be within this radius of hospital dropoff
  RequireVehicle = true, -- Require valid EMS mission vehicle to complete delivery
  Routes = {
    -- Sandy spawn -> Paleto hospital
    {
      spawn = { x = 1419.8680, y = 3624.8284, z = 34.8359, h = 197.5082 },
      dropoff = { x = -261.7148, y = 6343.9819, z = 32.4263, h = 88.1664 }
    },
    -- Paleto-side spawn -> Sandy hospital
    {
      spawn = { x = -394.7702, y = 6111.7808, z = 31.3371, h = 314.3067 },
      dropoff = { x = 1846.5951, y = 3673.5791, z = 33.7132, h = 207.7744 }
    },
    -- City spawn -> Pillbox hospital
    {
      spawn = { x = 304.9483, y = -1444.7386, z = 29.7940, h = 270.7256 },
      dropoff = { x = 296.9982, y = -608.7620, z = 43.3726, h = 67.5083 }
    }
  }
}

-- Fallback scaling for quests without an explicit `money` reward.
-- Reward bands match your economy target:
-- low tier: 1k-5k, mid tier: 17.5k-45k, high tier: 50k-150k
Config.QuestMoneyBands = {
  low = { min = 1000, max = 5000, targetMax = 25 },
  mid = { min = 17500, max = 45000, targetMax = 120 },
  high = { min = 50000, max = 150000, targetMax = 300 }
}

Config.QuestCatalog = {
  -- Daily quests
  { id = 'daily_gas_rob_20', label = 'Rob 20 gas stations', period = 'daily', category = 'gas_station_robbery', target = 20, xp = 40, money = 20000, points = 2 },
  { id = 'daily_pawn_house_5', label = 'Rob 5 pawn houses', period = 'daily', category = 'pawn_house_robbery', target = 5, xp = 30, money = 4500, points = 1 },
  { id = 'daily_laptop_5', label = 'Loot 5 laptops', period = 'daily', category = 'pawn_loot_laptop', target = 5, xp = 35, money = 5000, points = 2 },
  { id = 'daily_air_cargo_10', label = 'Fly 10 cargo runs', period = 'daily', category = 'airline_cargo_flight', target = 10, xp = 45, money = 32000, points = 2 },
  { id = 'daily_air_pax_10', label = 'Fly 10 passenger runs', period = 'daily', category = 'airline_passenger_flight', target = 10, xp = 45, money = 28000, points = 2 },
  { id = 'daily_air_any_15', label = 'Finish 15 total flights', period = 'daily', category = 'airline_any_flight', target = 15, xp = 40, money = 35000, points = 2 },
  { id = 'daily_rob_ped_20', label = 'Rob 20 peds', period = 'daily', category = 'rob_ped', target = 20, xp = 30, money = 5000, points = 1 },
  { id = 'daily_zone_cap_1', label = 'Capture 1 cartel zone', period = 'daily', category = 'zone_capture', target = 1, xp = 35, money = 25000, points = 2 },
  { id = 'daily_zone_kill_10', label = 'Get 10 kills in capture zones', period = 'daily', category = 'zone_kill', target = 10, xp = 35, money = 18000, points = 2 },
  { id = 'daily_truck_turnin_2', label = 'Turn in 2 gang trucks', period = 'daily', category = 'truck_turnin', target = 2, xp = 35, money = 22000, points = 2 },
  { id = 'daily_police_arrests_10', label = 'Process 10 arrests', period = 'daily', category = 'police_arrest', target = 10, xp = 40, money = 20000, points = 2, roles = { 'police' } },
  { id = 'daily_police_drugdrops_3', label = 'Seize 3 drug drops', period = 'daily', category = 'police_seize_drug_drop', target = 3, xp = 35, money = 18000, points = 2, roles = { 'police' } },
  { id = 'daily_police_trucks_2', label = 'Seize 2 cartel trucks', period = 'daily', category = 'police_seize_cartel_truck', target = 2, xp = 35, money = 20000, points = 2, roles = { 'police' } },
  { id = 'daily_police_robbery_items_10', label = 'Seize 10 robbery items', period = 'daily', category = 'police_seize_robbery_item', target = 10, xp = 35, money = 17000, points = 2, roles = { 'police' } },
  { id = 'daily_police_evidence_12', label = 'Collect 12 evidence pieces', period = 'daily', category = 'police_collect_evidence', target = 12, xp = 35, money = 17500, points = 2, roles = { 'police' } },
  { id = 'daily_ems_revive_10', label = 'Revive 10 patients', period = 'daily', category = 'ems_revive', target = 10, xp = 40, money = 18000, points = 2, roles = { 'ems' } },
  { id = 'daily_ems_treat_25', label = 'Treat 25 patients', period = 'daily', category = 'ems_treat', target = 25, xp = 35, money = 15000, points = 2, roles = { 'ems' } },
  { id = 'daily_ems_transport_8', label = 'Complete 8 transports', period = 'daily', category = 'ems_transport', target = 8, xp = 35, money = 17000, points = 2, roles = { 'ems' } },
  { id = 'daily_ems_organ_2', label = 'Deliver 2 organ transplants', period = 'daily', category = 'ems_organ_delivery', target = 2, xp = 40, money = 21000, points = 2, roles = { 'ems' } },

  -- Weekly quests
  { id = 'weekly_gas_rob_60', label = 'Rob 60 gas stations', period = 'weekly', category = 'gas_station_robbery', target = 60, xp = 120, money = 34000, points = 4 },
  { id = 'weekly_pawn_house_20', label = 'Rob 20 pawn houses', period = 'weekly', category = 'pawn_house_robbery', target = 20, xp = 100, money = 22000, points = 4 },
  { id = 'weekly_laptop_20', label = 'Loot 20 laptops', period = 'weekly', category = 'pawn_loot_laptop', target = 20, xp = 110, money = 25000, points = 5 },
  { id = 'weekly_air_cargo_40', label = 'Fly 40 cargo runs', period = 'weekly', category = 'airline_cargo_flight', target = 40, xp = 130, money = 42000, points = 5 },
  { id = 'weekly_air_pax_40', label = 'Fly 40 passenger runs', period = 'weekly', category = 'airline_passenger_flight', target = 40, xp = 130, money = 39000, points = 5 },
  { id = 'weekly_air_any_70', label = 'Finish 70 total flights', period = 'weekly', category = 'airline_any_flight', target = 70, xp = 125, money = 45000, points = 5 },
  { id = 'weekly_rob_ped_75', label = 'Rob 75 peds', period = 'weekly', category = 'rob_ped', target = 75, xp = 90, money = 17500, points = 3 },
  { id = 'weekly_zone_cap_8', label = 'Capture 8 cartel zones', period = 'weekly', category = 'zone_capture', target = 8, xp = 130, money = 43000, points = 5 },
  { id = 'weekly_zone_kill_40', label = 'Get 40 kills in capture zones', period = 'weekly', category = 'zone_kill', target = 40, xp = 120, money = 38000, points = 5 },
  { id = 'weekly_truck_turnin_8', label = 'Turn in 8 gang trucks', period = 'weekly', category = 'truck_turnin', target = 8, xp = 120, money = 36000, points = 4 },
  { id = 'weekly_police_arrests_40', label = 'Process 40 arrests', period = 'weekly', category = 'police_arrest', target = 40, xp = 120, money = 45000, points = 5, roles = { 'police' } },
  { id = 'weekly_police_drugdrops_14', label = 'Seize 14 drug drops', period = 'weekly', category = 'police_seize_drug_drop', target = 14, xp = 115, money = 44000, points = 5, roles = { 'police' } },
  { id = 'weekly_police_trucks_8', label = 'Seize 8 cartel trucks', period = 'weekly', category = 'police_seize_cartel_truck', target = 8, xp = 120, money = 46000, points = 5, roles = { 'police' } },
  { id = 'weekly_police_robbery_items_55', label = 'Seize 55 robbery items', period = 'weekly', category = 'police_seize_robbery_item', target = 55, xp = 110, money = 42000, points = 5, roles = { 'police' } },
  { id = 'weekly_police_evidence_70', label = 'Collect 70 evidence pieces', period = 'weekly', category = 'police_collect_evidence', target = 70, xp = 115, money = 43000, points = 5, roles = { 'police' } },
  { id = 'weekly_ems_revive_40', label = 'Revive 40 patients', period = 'weekly', category = 'ems_revive', target = 40, xp = 120, money = 43000, points = 5, roles = { 'ems' } },
  { id = 'weekly_ems_treat_100', label = 'Treat 100 patients', period = 'weekly', category = 'ems_treat', target = 100, xp = 110, money = 39000, points = 5, roles = { 'ems' } },
  { id = 'weekly_ems_transport_35', label = 'Complete 35 transports', period = 'weekly', category = 'ems_transport', target = 35, xp = 115, money = 41000, points = 5, roles = { 'ems' } },
  { id = 'weekly_ems_organ_10', label = 'Deliver 10 organ transplants', period = 'weekly', category = 'ems_organ_delivery', target = 10, xp = 130, money = 47000, points = 5, roles = { 'ems' } },

  -- Monthly quests
  { id = 'monthly_gas_rob_200', label = 'Rob 200 gas stations', period = 'monthly', category = 'gas_station_robbery', target = 200, xp = 400, money = 120000, points = 10 },
  { id = 'monthly_pawn_house_75', label = 'Rob 75 pawn houses', period = 'monthly', category = 'pawn_house_robbery', target = 75, xp = 320, money = 65000, points = 8 },
  { id = 'monthly_laptop_75', label = 'Loot 75 laptops', period = 'monthly', category = 'pawn_loot_laptop', target = 75, xp = 340, money = 70000, points = 9 },
  { id = 'monthly_air_cargo_120', label = 'Fly 120 cargo runs', period = 'monthly', category = 'airline_cargo_flight', target = 120, xp = 380, money = 145000, points = 10 },
  { id = 'monthly_air_pax_120', label = 'Fly 120 passenger runs', period = 'monthly', category = 'airline_passenger_flight', target = 120, xp = 380, money = 130000, points = 10 },
  { id = 'monthly_air_any_220', label = 'Finish 220 total flights', period = 'monthly', category = 'airline_any_flight', target = 220, xp = 360, money = 150000, points = 9 },
  { id = 'monthly_rob_ped_250', label = 'Rob 250 peds', period = 'monthly', category = 'rob_ped', target = 250, xp = 280, money = 50000, points = 7 },
  { id = 'monthly_zone_cap_25', label = 'Capture 25 cartel zones', period = 'monthly', category = 'zone_capture', target = 25, xp = 420, money = 110000, points = 10 },
  { id = 'monthly_zone_kill_150', label = 'Get 150 kills in capture zones', period = 'monthly', category = 'zone_kill', target = 150, xp = 390, money = 140000, points = 9 },
  { id = 'monthly_truck_turnin_30', label = 'Turn in 30 gang trucks', period = 'monthly', category = 'truck_turnin', target = 30, xp = 360, money = 100000, points = 8 },
  { id = 'monthly_police_arrests_175', label = 'Process 175 arrests', period = 'monthly', category = 'police_arrest', target = 175, xp = 380, money = 125000, points = 10, roles = { 'police' } },
  { id = 'monthly_police_drugdrops_48', label = 'Seize 48 drug drops', period = 'monthly', category = 'police_seize_drug_drop', target = 48, xp = 370, money = 122000, points = 9, roles = { 'police' } },
  { id = 'monthly_police_trucks_28', label = 'Seize 28 cartel trucks', period = 'monthly', category = 'police_seize_cartel_truck', target = 28, xp = 390, money = 132000, points = 10, roles = { 'police' } },
  { id = 'monthly_police_robbery_items_240', label = 'Seize 240 robbery items', period = 'monthly', category = 'police_seize_robbery_item', target = 240, xp = 360, money = 118000, points = 9, roles = { 'police' } },
  { id = 'monthly_police_evidence_280', label = 'Collect 280 evidence pieces', period = 'monthly', category = 'police_collect_evidence', target = 280, xp = 365, money = 120000, points = 9, roles = { 'police' } },
  { id = 'monthly_ems_revive_160', label = 'Revive 160 patients', period = 'monthly', category = 'ems_revive', target = 160, xp = 380, money = 120000, points = 10, roles = { 'ems' } },
  { id = 'monthly_ems_treat_420', label = 'Treat 420 patients', period = 'monthly', category = 'ems_treat', target = 420, xp = 360, money = 110000, points = 9, roles = { 'ems' } },
  { id = 'monthly_ems_organ_40', label = 'Deliver 40 organ transplants', period = 'monthly', category = 'ems_organ_delivery', target = 40, xp = 400, money = 135000, points = 10, roles = { 'ems' } }
}
