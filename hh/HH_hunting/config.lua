Config = {}

-- Hallowed Hills Hunting
Config.Debug = false
Config.ResourceName = 'HH_hunting'
Config.Brand = {
    prefix = 'HH Hunting',
    primary = '#8B5CF6',
    dark = '#070710'
}

Config.Core = 'qb-core'
Config.Menu = 'qb-menu'
Config.Target = 'qb-target' -- qb-target or false/nil for E-key only
Config.Inventory = 'auto' -- auto, qb, ox
Config.PayoutAccount = 'bank' -- cash or bank
Config.ShopPaymentAccount = 'cash'

Config.ImagePath = 'nui://HH_hunting/_icons/'
Config.MaxBuyQuantity = 25
Config.MaxSellQuantity = 250
Config.InteractionDistance = 3.0
Config.ServerActionCooldown = 1.5

-- Keeps multiple hunting map blips from spamming the pause-menu legend.
-- When enabled, Huntmaster, Supply, zones, and any animal tracker blips all share one legend entry.
Config.MapBlips = {
    GroupLegend = true,
    LegendLabel = 'HH Hunting',
    LegendSprite = 141,
    LegendColor = 27,
    LegendScale = 0.82,
}

Config.Access = {
    RequireHuntingLicense = false,
    LicenseItem = 'hh_hunting_license',
    RequireJob = false,
    AllowedJobs = {
        hunter = true,
    }
}

Config.Progression = {
    MaxLevel = 30,
    BaseXP = 140,
    Growth = 1.22,
    HarvestBonusEveryLevel = 0.012, -- 1.2% sell bonus per level
}

Config.HuntMaster = {
    coords = vector4(-679.57, 5834.64, 17.33, 132.0),
    model = 'cs_hunter',
    scenario = 'WORLD_HUMAN_CLIPBOARD',
    blip = {
        enabled = true,
        sprite = 141,
        color = 27,
        scale = 0.82,
        label = 'HH Huntmaster'
    }
}

Config.Shop = {
    coords = vector4(-674.71, 5837.84, 17.33, 45.0),
    model = 's_m_y_ammucity_01',
    scenario = 'WORLD_HUMAN_GUARD_STAND',
    blip = {
        enabled = true,
        sprite = 52,
        color = 27,
        scale = 0.75,
        label = 'HH Hunting Supply'
    }
}

Config.Harvest = {
    Distance = 4.0,
    RequireAnimalDead = true,
    Duration = 6500,
    AllowedTools = {
        [`WEAPON_KNIFE`] = true,
        [`WEAPON_DAGGER`] = true,
        [`WEAPON_HATCHET`] = true,
        [`WEAPON_MACHETE`] = true,
        [`WEAPON_SWITCHBLADE`] = true,
        [`WEAPON_BATTLEAXE`] = true,
    }
}

Config.AimBlock = {
    Enabled = true,
    Global = true,
    BlockedWeapons = {
        [`WEAPON_HEAVYSNIPER_MK2`] = true,
        [`WEAPON_HEAVYSNIPER`] = true,
        [`WEAPON_MARKSMANRIFLE_MK2`] = true,
    }
}

Config.Tracker = {
    Item = 'hh_animal_tracker',
    Duration = 75,
    Cooldown = 90,
    MarkerDistance = 450.0
}

Config.Bait = {
    Item = 'hh_huntingbait',
    Cooldown = 45,
    AttractionDistance = 70.0,
    SpawnDelay = 8000
}

Config.Campfire = {
    Enabled = true,
    Item = 'hh_campfire',
    Prop = 'prop_beach_fire',
    CookDistance = 4.0,
    Recipes = {
        cooked_meat = {
            label = 'Cooked Meat',
            duration = 7000,
            require = {
                { item = 'hh_raw_meat', amount = 2, label = 'Raw Meat' },
            },
            reward = { item = 'hh_cooked_meat', amount = 1, label = 'Cooked Meat' },
            xp = 15,
        }
    }
}

Config.Zones = {
    paleto_woods = {
        label = 'Paleto Forest Hunting Grounds',
        coords = vector3(-774.46, 5621.12, 28.22),
        radius = 320.0,
        maxSpawns = 9,
        spawnDelay = 9000,
        blip = { enabled = true, sprite = 141, color = 27, scale = 0.85, label = 'HH Hunting Zone' },
        radiusBlip = { enabled = true, color = 27, alpha = 70 },
        animals = {
            rabbit = 35,
            deer = 55,
            boar = 25,
            coyote = 12,
        }
    },
    chiliad_trails = {
        label = 'Chiliad Trail Preserve',
        coords = vector3(1125.88, 4622.20, 80.08),
        radius = 360.0,
        maxSpawns = 10,
        spawnDelay = 8500,
        blip = { enabled = true, sprite = 141, color = 27, scale = 0.85, label = 'HH Hunting Zone' },
        radiusBlip = { enabled = true, color = 27, alpha = 70 },
        animals = {
            deer = 55,
            boar = 28,
            coyote = 22,
            cougar = 10,
        }
    },
    canyon_ridge = {
        label = 'Raton Canyon Ridge',
        coords = vector3(-1524.75, 4477.48, 19.33),
        radius = 300.0,
        maxSpawns = 8,
        spawnDelay = 10000,
        blip = { enabled = true, sprite = 141, color = 27, scale = 0.85, label = 'HH Hunting Zone' },
        radiusBlip = { enabled = true, color = 27, alpha = 70 },
        animals = {
            rabbit = 30,
            deer = 42,
            coyote = 25,
            cougar = 15,
        }
    }
}

Config.Animals = {
    rabbit = {
        label = 'Rabbit',
        model = 'a_c_rabbit_01',
        minLevel = 1,
        xp = 25,
        harvestTime = 4000,
        blip = { enabled = false, sprite = 119, color = 27, scale = 0.55, label = 'Rabbit' },
        marker = { r = 139, g = 92, b = 246, a = 145 },
        peltTable = {
            { item = 'hh_pelt_ruined', weight = 28 },
            { item = 'hh_pelt_low', weight = 50 },
            { item = 'hh_pelt_good', weight = 20 },
            { item = 'hh_pelt_perfect', weight = 2 },
        },
        drops = {
            { item = 'hh_raw_meat', min = 1, max = 2, chance = 100 },
            { item = 'hh_rabbit_foot', min = 1, max = 1, chance = 12 },
        }
    },
    deer = {
        label = 'Deer',
        model = 'a_c_deer',
        minLevel = 1,
        xp = 55,
        harvestTime = 6500,
        blip = { enabled = false, sprite = 119, color = 27, scale = 0.65, label = 'Deer' },
        marker = { r = 139, g = 92, b = 246, a = 155 },
        peltTable = {
            { item = 'hh_pelt_ruined', weight = 18 },
            { item = 'hh_pelt_low', weight = 46 },
            { item = 'hh_pelt_good', weight = 30 },
            { item = 'hh_pelt_perfect', weight = 6 },
        },
        drops = {
            { item = 'hh_raw_meat', min = 2, max = 5, chance = 100 },
            { item = 'hh_deer_horn', min = 1, max = 1, chance = 22 },
        }
    },
    boar = {
        label = 'Boar',
        model = 'a_c_boar',
        minLevel = 4,
        xp = 80,
        harvestTime = 7500,
        blip = { enabled = false, sprite = 119, color = 27, scale = 0.70, label = 'Boar' },
        marker = { r = 139, g = 92, b = 246, a = 165 },
        peltTable = {
            { item = 'hh_pelt_ruined', weight = 20 },
            { item = 'hh_pelt_low', weight = 42 },
            { item = 'hh_pelt_good', weight = 31 },
            { item = 'hh_pelt_perfect', weight = 7 },
        },
        drops = {
            { item = 'hh_raw_meat', min = 3, max = 7, chance = 100 },
            { item = 'hh_boar_tusk', min = 1, max = 2, chance = 30 },
        }
    },
    coyote = {
        label = 'Coyote',
        model = 'a_c_coyote',
        minLevel = 8,
        xp = 115,
        harvestTime = 8000,
        blip = { enabled = false, sprite = 119, color = 27, scale = 0.70, label = 'Coyote' },
        marker = { r = 139, g = 92, b = 246, a = 175 },
        peltTable = {
            { item = 'hh_pelt_ruined', weight = 17 },
            { item = 'hh_pelt_low', weight = 38 },
            { item = 'hh_pelt_good', weight = 35 },
            { item = 'hh_pelt_perfect', weight = 10 },
        },
        drops = {
            { item = 'hh_raw_meat', min = 2, max = 4, chance = 100 },
            { item = 'hh_coyote_tail', min = 1, max = 1, chance = 26 },
        }
    },
    cougar = {
        label = 'Mountain Lion',
        model = 'a_c_mtlion',
        minLevel = 14,
        xp = 180,
        harvestTime = 9500,
        blip = { enabled = false, sprite = 119, color = 27, scale = 0.75, label = 'Mountain Lion' },
        marker = { r = 139, g = 92, b = 246, a = 190 },
        peltTable = {
            { item = 'hh_pelt_ruined', weight = 14 },
            { item = 'hh_pelt_low', weight = 34 },
            { item = 'hh_pelt_good', weight = 38 },
            { item = 'hh_pelt_perfect', weight = 14 },
        },
        drops = {
            { item = 'hh_raw_meat', min = 3, max = 6, chance = 100 },
            { item = 'hh_cougar_claw', min = 1, max = 2, chance = 35 },
        }
    }
}

Config.ShopItems = {
    license = { item = 'hh_hunting_license', label = 'Hunting License', price = 2500, amount = 1, image = 'hh_hunting_license.png' },
    bait = { item = 'hh_huntingbait', label = 'Hunting Bait', price = 85, amount = 1, image = 'hh_huntingbait.png' },
    tracker = { item = 'hh_animal_tracker', label = 'Animal Tracker', price = 750, amount = 1, image = 'hh_animal_tracker.png' },
    campfire = { item = 'hh_campfire', label = 'Campfire Kit', price = 300, amount = 1, image = 'hh_campfire.png' },
}

Config.SellItems = {
    pelt_ruined = { item = 'hh_pelt_ruined', label = 'Ruined Pelt', price = 90, image = 'hh_pelt_ruined.png' },
    pelt_low = { item = 'hh_pelt_low', label = 'Low-Grade Pelt', price = 260, image = 'hh_pelt_low.png' },
    pelt_good = { item = 'hh_pelt_good', label = 'Good Pelt', price = 650, image = 'hh_pelt_good.png' },
    pelt_perfect = { item = 'hh_pelt_perfect', label = 'Perfect Pelt', price = 1500, image = 'hh_pelt_perfect.png' },
    raw_meat = { item = 'hh_raw_meat', label = 'Raw Meat', price = 100, image = 'hh_raw_meat.png' },
    cooked_meat = { item = 'hh_cooked_meat', label = 'Cooked Meat', price = 180, image = 'hh_cooked_meat.png' },
    deer_horn = { item = 'hh_deer_horn', label = 'Deer Horn', price = 450, image = 'hh_deer_horn.png' },
    boar_tusk = { item = 'hh_boar_tusk', label = 'Boar Tusk', price = 700, image = 'hh_boar_tusk.png' },
    coyote_tail = { item = 'hh_coyote_tail', label = 'Coyote Tail', price = 500, image = 'hh_coyote_tail.png' },
    cougar_claw = { item = 'hh_cougar_claw', label = 'Cougar Claw', price = 1300, image = 'hh_cougar_claw.png' },
    rabbit_foot = { item = 'hh_rabbit_foot', label = 'Rabbit Foot', price = 220, image = 'hh_rabbit_foot.png' },
}

Config.Missions = {
    fresh_meat = {
        label = 'Fresh Meat Run',
        description = 'Bring the lodge a starter crate of fresh meat.',
        minLevel = 1,
        cooldownMinutes = 20,
        requirements = {
            { item = 'hh_raw_meat', amount = 8, label = 'Raw Meat' },
        },
        reward = { money = 1800, xp = 180 },
    },
    clean_pelts = {
        label = 'Clean Pelts',
        description = 'Good pelts only. No chewed-up roadkill specials.',
        minLevel = 3,
        cooldownMinutes = 25,
        requirements = {
            { item = 'hh_pelt_good', amount = 3, label = 'Good Pelts' },
        },
        reward = { money = 3200, xp = 280 },
    },
    boar_trouble = {
        label = 'Boar Trouble',
        description = 'The boars are tearing up trails again.',
        minLevel = 6,
        cooldownMinutes = 30,
        requirements = {
            { item = 'hh_boar_tusk', amount = 2, label = 'Boar Tusks' },
            { item = 'hh_raw_meat', amount = 6, label = 'Raw Meat' },
        },
        reward = { money = 5200, xp = 430 },
    },
    predator_patrol = {
        label = 'Predator Patrol',
        description = 'Coyotes have been stalking the cabins.',
        minLevel = 10,
        cooldownMinutes = 35,
        requirements = {
            { item = 'hh_coyote_tail', amount = 2, label = 'Coyote Tails' },
            { item = 'hh_pelt_good', amount = 2, label = 'Good Pelts' },
        },
        reward = { money = 7200, xp = 620 },
    },
    mountain_lion_contract = {
        label = 'Mountain Lion Contract',
        description = 'Big risk. Big claws. Big payout.',
        minLevel = 15,
        cooldownMinutes = 45,
        requirements = {
            { item = 'hh_cougar_claw', amount = 1, label = 'Cougar Claw' },
            { item = 'hh_pelt_perfect', amount = 2, label = 'Perfect Pelts' },
        },
        reward = { money = 11500, xp = 950 },
    },
    supply_the_lodge = {
        label = 'Supply The Lodge',
        description = 'Cooked meat and perfect pelts for premium buyers.',
        minLevel = 22,
        cooldownMinutes = 55,
        requirements = {
            { item = 'hh_cooked_meat', amount = 12, label = 'Cooked Meat' },
            { item = 'hh_pelt_perfect', amount = 2, label = 'Perfect Pelts' },
        },
        reward = { money = 14500, xp = 1250 },
    },
    elite_huntmaster = {
        label = 'Elite Huntmaster Contract',
        description = 'For level 30 hunters who like danger with a paycheck.',
        minLevel = 30,
        cooldownMinutes = 75,
        requirements = {
            { item = 'hh_cougar_claw', amount = 3, label = 'Cougar Claws' },
            { item = 'hh_pelt_perfect', amount = 4, label = 'Perfect Pelts' },
            { item = 'hh_pelt_good', amount = 5, label = 'Good Pelts' },
        },
        reward = { money = 26000, xp = 1800 },
    }
}
