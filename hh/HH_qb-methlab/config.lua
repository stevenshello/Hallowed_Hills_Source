Config = Config or {}

Config.BlackMarket = {
    MoneyType = 'cash',
    DailyCount = 3,
    DailyResetHour = 12, -- 24h clock, server time (12 = noon)

    Levels = {
        { level = 1, xp = 0, label = 'Tier 1' },
        { level = 2, xp = 15000, label = 'Tier 2' },
        { level = 3, xp = 30000, label = 'Tier 3' },
        { level = 4, xp = 45000, label = 'Tier 4' },
        { level = 5, xp = 60000, label = 'Tier 5' },
    },

    ActivityRewards = {
        bank_robbery = { xp = 0, cash = 0, missionId = 'bank_robbery' },
        bank_truck = { xp = 0, cash = 0, missionId = 'bank_truck' },
        pawn_house = { xp = 0, cash = 0, missionId = 'pawn_house' },
    },

    -- Blueprints system - gated by tier (Empty Magazines only)
    Blueprints = {
        -- Tier 1 Blueprints (10 round empty magazines)
        [1] = {
            { item = 'pistol_mag_empty_10', price = 50000, label = 'Empty Pistol Mag (10) Blueprint', description = '10-round empty pistol magazine blueprint' },
            { item = 'smg_mag_empty_10', price = 60000, label = 'Empty SMG Mag (10) Blueprint', description = '10-round empty SMG magazine blueprint' },
            { item = 'rifle_mag_empty_10', price = 70000, label = 'Empty Rifle Mag (10) Blueprint', description = '10-round empty rifle magazine blueprint' },
        },
        -- Tier 2 Blueprints (30 round empty magazines)
        [2] = {
            { item = 'pistol_mag_empty_30', price = 80000, label = 'Empty Pistol Mag (30) Blueprint', description = '30-round empty pistol magazine blueprint' },
            { item = 'smg_mag_empty_30', price = 90000, label = 'Empty SMG Mag (30) Blueprint', description = '30-round empty SMG magazine blueprint' },
            { item = 'rifle_mag_empty_30', price = 100000, label = 'Empty Rifle Mag (30) Blueprint', description = '30-round empty rifle magazine blueprint' },
        },
        -- Tier 3 Blueprints (50 round empty magazines)
        [3] = {
            { item = 'pistol_mag_empty_50', price = 120000, label = 'Empty Pistol Mag (50) Blueprint', description = '50-round empty pistol magazine blueprint' },
            { item = 'smg_mag_empty_50', price = 130000, label = 'Empty SMG Mag (50) Blueprint', description = '50-round empty SMG magazine blueprint' },
            { item = 'rifle_mag_empty_50', price = 140000, label = 'Empty Rifle Mag (50) Blueprint', description = '50-round empty rifle magazine blueprint' },
        },
        -- Tier 4 Blueprints (60 round empty magazines)
        [4] = {
            { item = 'pistol_mag_empty_60', price = 160000, label = 'Empty Pistol Mag (60) Blueprint', description = '60-round empty pistol magazine blueprint' },
            { item = 'smg_mag_empty_60', price = 170000, label = 'Empty SMG Mag (60) Blueprint', description = '60-round empty SMG magazine blueprint' },
            { item = 'rifle_mag_empty_60', price = 180000, label = 'Empty Rifle Mag (60) Blueprint', description = '60-round empty rifle magazine blueprint' },
            { item = 'mg_mag_empty_100', price = 220000, label = 'Empty MG Mag (60) Blueprint', description = '60-round empty MG magazine blueprint' },
            { item = 'snp_mag_10', price = 220000, label = 'Empty Sniper Mag (10) Blueprint', description = '10-round empty Sniper magazine blueprint' },
        },
        -- Tier 5 Blueprints (60 round empty magazines - max available)
        [5] = {
            { item = 'pistol_mag_empty_100', price = 200000, label = 'Empty Pistol Mag (100) Blueprint', description = '100-round empty pistol magazine blueprint' },
            { item = 'smg_mag_empty_100', price = 210000, label = 'Empty SMG Mag (100) Blueprint', description = '100-round empty SMG magazine blueprint' },
            { item = 'rifle_mag_empty_100', price = 220000, label = 'Empty Rifle Mag (100) Blueprint', description = '100-round empty rifle magazine blueprint' },
            { item = 'mg_mag_empty_200', price = 220000, label = 'Empty MG Mag (60) Blueprint', description = '200-round empty MG magazine blueprint' },
        },
    },

    -- Tiered weapon system
    Weapons = {
        -- Tier 1: Pistols
        [1] = {
            { item = 'weapon_pistol', price = 500, label = 'Pistol', description = 'Basic handgun' },
            { item = 'weapon_pistol_mk2', price = 750, label = 'Pistol MK2', description = 'Advanced handgun' },
            { item = 'weapon_combatpistol', price = 650, label = 'Combat Pistol', description = 'Military-grade pistol' },
            { item = 'weapon_appistol', price = 850, label = 'AP Pistol', description = 'Armor-piercing pistol' },
            { item = 'weapon_snspistol', price = 450, label = 'SNS Pistol', description = 'Compact pistol' },
            { item = 'weapon_snspistol_mk2', price = 675, label = 'SNS Pistol MK2', description = 'Advanced compact pistol' },
            { item = 'weapon_heavypistol', price = 700, label = 'Heavy Pistol', description = 'High-damage pistol' },
            { item = 'weapon_vintagepistol', price = 600, label = 'Vintage Pistol', description = 'Classic revolver' },
        },
        -- Tier 2: SMGs
        [2] = {
            { item = 'weapon_smg', price = 2500, label = 'SMG', description = 'Submachine gun' },
            { item = 'weapon_smg_mk2', price = 3000, label = 'SMG MK2', description = 'Advanced SMG' },
            { item = 'weapon_microsmg', price = 1500, label = 'Micro SMG', description = 'Compact SMG' },
            { item = 'weapon_assaultsmg', price = 1750, label = 'Assault SMG', description = 'Heavy SMG' },
            { item = 'weapon_machinepistol', price = 2000, label = 'Machine Pistol', description = 'Fully automatic pistol' },
            { item = 'weapon_minismg', price = 1500, label = 'Mini SMG', description = 'Ultra-compact SMG' },
        },
        -- Tier 3: Shotguns
        [3] = {
            { item = 'weapon_pumpshotgun', price = 7500, label = 'Pump Shotgun', description = 'Classic shotgun' },
            { item = 'weapon_pumpshotgun_mk2', price = 1500, label = 'Pump Shotgun MK2', description = 'Advanced shotgun' },
            { item = 'weapon_sawnoffshotgun', price = 6500, label = 'Sawn-Off Shotgun', description = 'Compact shotgun' },
            { item = 'weapon_assaultshotgun', price = 8000, label = 'Assault Shotgun', description = 'Military shotgun' },
            { item = 'weapon_bullpupshotgun', price = 2500, label = 'Bullpup Shotgun', description = 'Tactical shotgun' },
            { item = 'weapon_musket', price = 2000, label = 'Musket', description = 'Historical longarm' },
        },
        -- Tier 4: Assault Rifles
        [4] = {
            { item = 'weapon_assaultrifle', price = 70000, label = 'Assault Rifle', description = 'Standard assault rifle' },
            { item = 'weapon_assaultrifle_mk2', price = 8000, label = 'Assault Rifle MK2', description = 'Advanced assault rifle' },
            { item = 'weapon_carbinerifle', price = 5000, label = 'Carbine Rifle', description = 'Compact assault rifle' },
            { item = 'weapon_carbinerifle_mk2', price = 6500, label = 'Carbine Rifle MK2', description = 'Advanced carbine' },
            { item = 'weapon_advancedrifle', price = 4000, label = 'Advanced Rifle', description = 'High-tech rifle' },
            { item = 'weapon_specialcarbine', price = 6000, label = 'Special Carbine', description = 'Tactical carbine' },
            { item = 'weapon_specialcarbine_mk2', price = 7000, label = 'Special Carbine MK2', description = 'Advanced tactical carbine' },
            { item = 'weapon_bullpuprifle', price = 5000, label = 'Bullpup Rifle', description = 'Compact assault rifle' },
            { item = 'weapon_bullpuprifle_mk2', price = 8750, label = 'Bullpup Rifle MK2', description = 'Advanced bullpup rifle' },
            { item = 'weapon_compactrifle', price = 9500, label = 'Compact Rifle', description = 'Foldable assault rifle' },
        },
        -- Tier 5: MGs and Snipers
        [5] = {
            { item = 'weapon_heavysniper', price = 25000, label = 'Heavy Sniper', description = 'Long-range sniper rifle' },
            { item = 'weapon_heavysniper_mk2', price = 37500, label = 'Heavy Sniper MK2', description = 'Advanced sniper rifle' },
            { item = 'weapon_marksmanrifle', price = 20000, label = 'Marksman Rifle', description = 'Precision rifle' },
            { item = 'weapon_marksmanrifle_mk2', price = 30000, label = 'Marksman Rifle MK2', description = 'Advanced precision rifle' },
            { item = 'weapon_sniperrifle', price = 22000, label = 'Sniper Rifle', description = 'Standard sniper rifle' },
            { item = 'weapon_gusenberg', price = 15000, label = 'Gusenberg Sweeper', description = 'Classic machine gun' },
            { item = 'weapon_mg', price = 18000, label = 'Machine Gun', description = 'Heavy machine gun' },
            { item = 'weapon_combatmg', price = 22000, label = 'Combat MG', description = 'Military machine gun' },
            { item = 'weapon_combatmg_mk2', price = 33000, label = 'Combat MG MK2', description = 'Advanced combat machine gun' },
            { item = 'weapon_rpg', price = 30000, label = 'Rocket Launcher', description = 'Explosive launcher' },
            { item = 'weapon_grenadelauncher', price = 28000, label = 'Grenade Launcher', description = 'Explosive projectile launcher' },
            { item = 'weapon_minigun', price = 50000, label = 'Minigun', description = 'Rotary machine gun' },
        },
    },

    -- Ammunition system
    Ammunition = {
        { item = 'pistol_ammo', price = 500, label = 'Pistol Rounds (10)', description = 'Loose pistol rounds' },
        { item = 'smg_ammo', price = 600, label = 'SMG Rounds (10)', description = 'Loose SMG rounds' },
        { item = 'shotgun_ammo', price = 600, label = 'Shotgun Shells (10)', description = 'Loose shotgun shells' },
        { item = 'rifle_ammo', price = 800, label = 'Rifle Rounds (10)', description = 'Loose rifle rounds' },
        { item = 'mg_ammo', price = 1000, label = 'MG Rounds (10)', description = 'Loose machine gun rounds' },
        { item = 'sniper_ammo', price = 1500, label = 'Sniper Rounds (10)', description = 'Loose sniper rounds' },
        { item = 'rpg_ammo', price = 5000, label = 'RPG Rockets (1)', description = 'Rocket launcher ammunition' },
        { item = 'grenadelauncher_ammo', price = 4000, label = 'Grenade Launcher Shells (1)', description = 'Grenade launcher ammunition' },
    },

    -- Heist Tools - gated by robbery tier
    HeistTools = {
        -- Bank Heist Tools (requires bank robbery completion)
        bank = {
            { item = 'security_card_01', price = 5000, label = 'Security Card 01', description = 'Bank vault access card' },
            { item = 'security_card_02', price = 5000, label = 'Security Card 02', description = 'High-security access card' },
            { item = 'electronickit', price = 5000, label = 'Electronic Kit', description = 'Circuitry and hacking tools' },
            { item = 'thermite', price = 5000, label = 'Thermite', description = 'High-temperature cutting compound' },
            { item = 'trojan_usb', price = 5000, label = 'Trojan USB', description = 'Malware delivery device' },
            { item = 'drill', price = 5000, label = 'Drill', description = 'Heavy-duty drilling equipment' },
        },
        -- Armored Truck Tools (requires armored truck robbery completion)
        truck = {
            { item = 'weapon_stickybomb', price = 5000, label = 'Truck Breach Charge', description = 'Explosive charge used to breach armored trucks' },
        },
        -- House robbery tools retired; house jobs buy their gear through HH_pawnrobbery instead.
        house = {},
    },

    -- Valuables section
    Valuables = {
        { item = 'gemstone', price = 10000, label = 'Gemstone', description = 'Rare precious gem' },
        { item = 'diamond', price = 5000, label = 'Diamond', description = 'Flawless diamond' },
        { item = 'goldbar', price = 8000, label = 'Gold Bar', description = 'Refined gold ingot' },
        { item = 'gang_radio', price = 15000, label = 'Gang Radio', description = 'Encrypted gang communication device' },
    },

    -- Drugs section (buying only)
    Drugs = {
        { item = 'joint', price = 25, label = 'Joint', description = 'Premium cannabis joint' },
        { item = 'cokebaggy', price = 60, label = 'Coke Baggy', description = 'Packaged cocaine' },
        { item = 'crack_baggy', price = 35, label = 'Crack Baggy', description = 'Packaged crack cocaine' },
        { item = 'xtcbaggy', price = 75, label = 'XTC Baggy', description = 'Packaged ecstasy' },
        { item = 'coke_brick', price = 1800, label = 'Coke Brick', description = 'Ounce of cocaine (28g)' },
        { item = 'coke_brick_half', price = 900, label = 'Coke Half Brick', description = 'Half ounce of cocaine (14g)' },
        { item = 'weed_brick', price = 350, label = 'Weed Brick', description = 'Ounce of cannabis (28g)' },
        { item = 'meth_brick_35p', price = 900, label = 'Meth Brick (35%)', description = 'Half ounce of crystal meth' },
        { item = 'meth_brick_full', price = 1800, label = 'Meth Brick (Full)', description = 'Full ounce of crystal meth' },
        { item = 'heroine_brick_half', price = 1000, label = 'Heroine Half Brick', description = 'Half ounce of heroin' },
        { item = 'heroine_brick_full', price = 2000, label = 'Heroine Brick (Full)', description = 'Full ounce of heroin' },
        { item = 'fentanyl_brick_half', price = 1200, label = 'Fentanyl Half Brick', description = 'Half ounce of fentanyl' },
        { item = 'fentanyl_brick_full', price = 2500, label = 'Fentanyl Brick (Full)', description = 'Full ounce of fentanyl' },
        { item = 'oxy', price = 1000, label = 'Oxy', description = 'Prescription painkillers' },
        { item = 'meth', price = 225, label = 'Meth', description = 'Crystal methamphetamine' },
    },

    -- Separate pricing controls:
    -- 1) Drug drop payout values (reference/base)
    -- 2) Black market sell values (derived/override)
    -- By default, black market sell for mapped brick items is 20% lower than drug drop.
    DrugDropPayoutRates = {
        coke_brick = 1500,
        weed_brick = 5000,
        meth_brick_35p = 700,
        meth_brick_70p = 900,
        meth_brick_99 = 1300,
        heroine_brick = 800,
        crack_brick = 500,
        fentanyl_brick = 600,
    },
    BlackMarketSellDiscount = 0.20,
    BlackMarketSellRates = {
        -- Direct (non-brick) sell rates
        joint = 12,
        meth = 65,
        meth_baggy = 65,
        cokebaggy = 110,
        crack_baggy = 36,
        xtcbaggy = 55,
        heroine_baggy = 58,
        fentanyl_dose = 44,
        oxy = 400,
        coke_brick_half = 600,
        heroine_brick_half = 320,
        crack_brick_half = 200,
        fentanyl_brick_half = 240,

        -- Mapped brick sell rates can be overridden here if needed.
        -- If omitted, the server/client derive price from DrugDropPayoutRates
        -- using BlackMarketSellDiscount.
    },

    IllegalGoods = {
        { item = 'lockpick', price = 2500, label = 'Lockpick', description = 'Slim jim style lockpick set' },
        { item = 'advancedlockpick', price = 5000, label = 'Advanced Lockpick', description = 'High-end bypass tool for tougher locks' },
        { item = 'radioscanner', price = 8500, label = 'Radio Scanner', description = 'Listen in on nearby emergency traffic' },
        { item = 'nitrous', price = 20000, label = 'Nitrous Bottle', description = 'Street-race nitrous refill bottle', tier = 2 },
        { item = 'blackout_capsule', price = 25000, label = 'Blackout Capsule', description = 'Unmarked capsule with very bad odds', tier = 3 },
        { item = 'selectfire_kit', price = 15000, label = 'Select-Fire Kit', description = 'Converts compatible firearms to selectable semi/auto modes', tier = 5 },
        { item = 'gun_switch', price = 15000, label = 'Gun Switch', description = 'Pistol conversion switch for supported sidearms', tier = 5 },
    },

    -- Luxury items - sensibly gated
    Luxury = {
        -- Ungated luxury items (cool for character)
        ungate = {
            { item = 'rolex', price = 35000, label = 'Rolex Watch', description = 'Prestige timepiece' },
            { item = 'diamond_ring', price = 20000, label = 'Diamond Ring', description = 'Exquisite jewelry' },
            { item = 'goldchain', price = 15000, label = 'Gold Chain', description = 'Luxury chain necklace' },
            { item = 'gang_radio', price = 15000, label = 'Gang Radio', description = 'Encrypted gang communication device' },
        },
        gated = {
            { item = 'parachute', price = 15000, label = 'Parachute', description = 'Emergency escape device', tier = 4 },
        },
    },

    -- Missions - removed items that are now in black market
    Missions = {
        bank_robbery = {
            label = 'Bank Job',
            description = 'Rob a bank and report back to the trader.',
            required = 1,
            rewardXp = 10000,
            rewardCash = 75000,
            type = 'activity',
        },
        bank_truck = {
            label = 'Armored Truck',
            description = 'Hit an armored bank truck and report back.',
            required = 1,
            rewardXp = 7500,
            rewardCash = 60000,
            type = 'activity',
        },
        pawn_house = {
            label = 'Pawn Route: Houses',
            description = 'Rob 10 houses on the pawn route.',
            required = 10,
            rewardXp = 1000,
            rewardCash = 0,
            type = 'activity',
        },
        turnin_tv = {
            label = 'Electronics: TVs',
            description = 'Deliver TVs to the trader.',
            required = 1,
            rewardXp = 350,
            rewardCash = 1500,
            type = 'turnin',
            requiredItems = {
                { item = 'tv', amount = 5 },
            },
        },
        turnin_radio = {
            label = 'Electronics: Radios',
            description = 'Deliver radios to the trader.',
            required = 1,
            rewardXp = 500,
            rewardCash = 1000,
            type = 'turnin',
            requiredItems = {
                { item = 'radio', amount = 8 },
            },
        },
        turnin_tablet = {
            label = 'Electronics: Tablets',
            description = 'Deliver tablets to the trader.',
            required = 1,
            rewardXp = 300,
            rewardCash = 1200,
            type = 'turnin',
            requiredItems = {
                { item = 'tablet', amount = 4 },
            },
        },
        turnin_iphone = {
            label = 'Electronics: iPhones',
            description = 'Deliver iPhones to the trader.',
            required = 1,
            rewardXp = 300,
            rewardCash = 1200,
            type = 'turnin',
            requiredItems = {
                { item = 'iphone', amount = 4 },
            },
        },
        turnin_samsung = {
            label = 'Electronics: Samsung Phones',
            description = 'Deliver Samsung phones to the trader.',
            required = 1,
            rewardXp = 300,
            rewardCash = 1200,
            type = 'turnin',
            requiredItems = {
                { item = 'samsungphone', amount = 4 },
            },
        },
        turnin_laptop = {
            label = 'Electronics: Laptops',
            description = 'Deliver laptops to the trader.',
            required = 1,
            rewardXp = 220,
            rewardCash = 2200,
            type = 'turnin',
            requiredItems = {
                { item = 'laptop', amount = 2 },
            },
        },
        turnin_electronic = {
            label = 'Electronics: Kits',
            description = 'Deliver electronic kits to the trader.',
            required = 1,
            rewardXp = 400,
            rewardCash = 1400,
            type = 'turnin',
            requiredItems = {
                { item = 'electronickit', amount = 6 },
            },
        },
        -- New turn-in missions from pawn robbery loot
        turnin_vase = {
            label = 'Antique Vase Turn-in',
            description = 'Bring 4 antique vases to the black market trader',
            required = 1,
            rewardXp = 300,
            rewardCash = 600,
            type = 'turnin',
            requiredItems = {
                { item = 'vase', amount = 4 },
            },
        },
        turnin_goldchain = {
            label = 'Gold Chain Turn-in',
            description = 'Bring 5 gold chains to the black market trader',
            required = 1,
            rewardXp = 350,
            rewardCash = 900,
            type = 'turnin',
            requiredItems = {
                { item = 'goldchain', amount = 5 },
            },
        },
        turnin_diamond_ring = {
            label = 'Diamond Ring Turn-in',
            description = 'Bring 3 diamond rings to the black market trader',
            required = 1,
            rewardXp = 260,
            rewardCash = 1100,
            type = 'turnin',
            requiredItems = {
                { item = 'diamond_ring', amount = 3 },
            },
        },
        turnin_rolex = {
            label = 'Rolex Watch Turn-in',
            description = 'Bring 2 Rolex watches to the black market trader',
            required = 1,
            rewardXp = 230,
            rewardCash = 1400,
            type = 'turnin',
            requiredItems = {
                { item = 'rolex', amount = 2 },
            },
        },
        turnin_tablet = {
            label = 'Tablet Turn-in',
            description = 'Bring 3 tablets to the black market trader',
            required = 1,
            rewardXp = 260,
            rewardCash = 700,
            type = 'turnin',
            requiredItems = {
                { item = 'tablet', amount = 3 },
            },
        },
    },
}
