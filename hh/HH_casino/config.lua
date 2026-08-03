Config = {}

Config.Debug = false
Config.UseTarget = true

Config.ChipItem = 'casinochips' -- Add this item to qb-core/shared/items.lua as Poker Chips.
Config.ChipPrice = 1        -- $1 buys 1 chip.
Config.CashierSellRate = 1  -- 1 chip sells back for $1 cash. Keep <= ChipPrice to avoid money duping.
Config.DefaultChipBundles = { 100, 500, 1000, 5000, 10000 }

Config.VirtualChips = {
    enabled = true,

    -- Stored inside players.metadata, so it persists in the players table without
    -- needing a separate inventory item or extra SQL column.
    metadataKey = 'hh_casino_chips',

    -- First casino interaction will move carried casinochips items into the
    -- virtual balance, then remove the physical items from the player inventory.
    convertInventoryItems = true
}

Config.PedSpawn = {
    -- Old builds forced every ped to Z - 1.0, which can clip NPCs under casino floors.
    -- Keep this at 0.0 unless your MLO needs a tiny adjustment like 0.05 or -0.05.
    defaultZOffset = 0.0,

    -- Leave false for casino/MLO interiors. Ground snapping can pull peds to the outside map terrain
    -- instead of the interior floor. Enable per-ped with snapToGround = true only if needed.
    snapToGround = false,

    -- If true, use /hhcasinoped where|list|reload to tune ped locations in-game.
    debugCommands = true
}

Config.Cashier = {
    enabled = true,
    chipLabel = 'Poker Chips',
    buyAccounts = { cash = true, bank = true },
    sellAccount = 'cash',
    maxTransactionChips = 100000
}

Config.Blackjack = {
    minBet = 50,
    maxBet = 50000,

    -- Easier RP-casino payouts. These include the original bet return.
    -- winPayout 2.25 = bet returned + 1.25x profit.
    -- blackjackPayout 3.0 = bet returned + 2.0x profit.
    -- pushPayout 1.10 gives a tiny bonus on ties instead of only returning the bet.
    winPayout = 2.25,
    blackjackPayout = 3.0,
    pushPayout = 1.10
}

Config.ThreeCardPoker = {
    minBet = 50,
    maxBet = 50000,

    -- Easier table payouts. These include the original bet return.
    winPayout = 2.25,
    pushPayout = 1.10,

    -- Extra payout added when the player's winning hand is strong.
    -- Example: Pair bonus 0.50 adds half the bet on top of winPayout.
    rankWinBonus = {
        ['Pair'] = 0.50,
        ['Flush'] = 1.00,
        ['Straight'] = 1.50,
        ['Three of a Kind'] = 3.00,
        ['Straight Flush'] = 5.00
    },

    -- Losing with Pair or better refunds this percent of the bet.
    -- Keeps the table from feeling brutal without making every hand a win.
    consolationPairOrBetter = 0.50
}

Config.Slots = {
    minBet = 25,
    maxBet = 10000,

    -- Easier slot payouts. These include the original bet return.
    twoMatchMultiplier = 3,
    luckySevenMissRefund = true, -- If there is no match but a Lucky 7 appears, refund the bet.

    symbols = {
        { id = 'cherry', label = 'Cherry', weight = 40, triple = 4 },
        { id = 'bar', label = 'Bar', weight = 30, triple = 6 },
        { id = 'bell', label = 'Bell', weight = 18, triple = 10 },
        { id = 'diamond', label = 'Diamond', weight = 9, triple = 15 },
        { id = 'seven', label = 'Lucky 7', weight = 3, triple = 25 }
    }
}

Config.HorseRacing = {
    minBet = 50,
    maxBet = 25000,
    raceDurationMs = 15000,
    finishSpreadMs = 2500,

    -- Makes Inside Track a little more player-friendly.
    -- selectedHorseLuck boosts the chosen horse's chance before the race order is rolled.
    -- payoutMultiplier boosts winning ticket payout after odds are calculated.
    selectedHorseLuck = 1.25,
    payoutMultiplier = 1.25,

    horses = {
        { id = 'goldrush', number = 1, name = 'Gold Rush', odds = 2, accent = '#f6c453' },
        { id = 'nightfall', number = 2, name = 'Nightfall', odds = 3, accent = '#67d7f7' },
        { id = 'rose_drift', number = 3, name = 'Rose Drift', odds = 4, accent = '#f18da7' },
        { id = 'high_stakes', number = 4, name = 'High Stakes', odds = 6, accent = '#8ef0b4' },
        { id = 'burnout', number = 5, name = 'Burnout', odds = 9, accent = '#ff9b64' },
        { id = 'iron_vault', number = 6, name = 'Iron Vault', odds = 12, accent = '#c5b5ff' }
    }
}


Config.LuckyWheel = {
    enabled = true,

    -- 1440 = once per real day. Set lower for testing, or 0 for no cooldown.
    cooldownMinutes = 1440,
    metadataKey = 'hh_casino_luckywheel_last_spin',

    -- Keep 0 for a true daily free spin. Set to 100+ if you want a paid wheel.
    spinCostChips = 0,
    spinDurationMs = 7000,
    useProgressbar = true,

    rewards = {
        { label = '250 Chips', type = 'chips', amount = 250, weight = 24 },
        { label = '500 Chips', type = 'chips', amount = 500, weight = 18 },
        { label = '1,000 Chips', type = 'chips', amount = 1000, weight = 10 },
        { label = '2,500 Chips', type = 'chips', amount = 2500, weight = 5 },
        { label = '$1,000 Cash', type = 'cash', amount = 1000, weight = 10 },
        { label = '$2,500 Bank', type = 'bank', amount = 2500, weight = 5 },
        { label = 'Bottle of Water', type = 'item', item = 'water_bottle', amount = 3, weight = 8 },
        { label = 'Mystery Nothing', type = 'none', weight = 15 },
        { label = 'Grand Prize 10,000 Chips', type = 'chips', amount = 10000, weight = 1 },

        -- Optional hook example. Leave commented unless you add your own handler.
        -- { label = 'Vehicle Voucher', type = 'customEvent', event = 'HH_casino:server:LuckyWheelVehicleVoucher', weight = 1 }
    }
}

Config.Bar = {
    account = 'cash',
    items = {
        { item = 'water_bottle', label = 'Bottle of Water', price = 25 },
        { item = 'beer', label = 'Beer', price = 75 },
        { item = 'whiskey', label = 'Whiskey', price = 150 },
        { item = 'vodka', label = 'Vodka', price = 150 }
    }
}

Config.Peds = {
    cashier = {
        enabled = true,
        model = 's_f_y_casino_01',
        coords = vector4(978.3347, 39.2045, 74.8768, 39.2447),
        zOffset = 0.0,
        snapToGround = false,
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Casino Cashier',
        icon = 'fas fa-coins',
        action = 'cashier',
        distance = 3.0
    },
    bar = {
        model = 's_m_y_waiter_01',
        coords = vector4(968.2791, 33.0035, 74.8768, 327.7820),
        zOffset = 0.0,
        snapToGround = false,
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Casino Bar',
        icon = 'fas fa-glass-martini-alt',
        action = 'bar',
        distance = 3.5
    },
    threecard_a = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1024.3640, 59.1682, 72.4763, 190.2128),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Poker Table',
        icon = 'fas fa-dice',
        action = 'threecard',
        distance = 3.0
    },
    threecard_b = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1023.9010, 61.5359, 72.4763, 11.1043),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Poker Table',
        icon = 'fas fa-dice',
        action = 'threecard',
        distance = 3.0
    },
    roulette_a = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1031.2043, 63.3861, 72.4763, 14.5467),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Roulette Table',
        icon = 'fas fa-coins',
        action = 'roulette',
        distance = 3.0
    },
    roulette_b = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1032.0498, 60.8184, 72.4763, 199.3664),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Roulette Table',
        icon = 'fas fa-coins',
        action = 'roulette',
        distance = 3.0
    },
    roulette_c = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1010.0096, 68.1035, 73.2814, 299.8180),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Roulette Table',
        icon = 'fas fa-coins',
        action = 'roulette',
        distance = 3.0
    },
    roulette_d = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1017.5370, 69.7428, 73.2814, 105.4699),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Roulette Table',
        icon = 'fas fa-coins',
        action = 'roulette',
        distance = 3.0
    },
    blackjack_a = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(1014.6863, 47.3282, 73.2814, 281.2619),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Blackjack Table',
        icon = 'fas fa-dice',
        action = 'blackjack',
        distance = 3.0
    },
    horse_a = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(986.4484, 78.1428, 73.0761, 36.7709),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Inside Track Betting',
        icon = 'fas fa-flag-checkered',
        action = 'horseracing',
        distance = 4.0
    },
    horse_b = {
        -- Decorative dealer NPC. Gameplay targets stay on the real casino table/machine entities.
        enabled = true,
        target = false,
        zOffset = 0.0,
        snapToGround = false,
        model = 's_f_y_casino_01',
        coords = vector4(980.6166, 76.7484, 73.0761, 345.6598),
        scenario = 'WORLD_HUMAN_STAND_IMPATIENT',
        label = 'Inside Track Betting',
        icon = 'fas fa-flag-checkered',
        action = 'horseracing',
        distance = 4.0
    }
}

-- Entity/model based casino targets.
-- These are qb-target AddTargetModel registrations, so the target attaches to the actual
-- casino table / machine object instead of a coordinate box zone.
-- Staff interactions below still target the spawned ped entity directly.
Config.EntityTargets = {
    slots = {
        enabled = true,
        label = 'Play Slot Machine',
        icon = 'fas fa-dice',
        action = 'slots',
        distance = 1.6,
        models = {
            'vw_prop_casino_slot_01a',
            'vw_prop_casino_slot_02a',
            'vw_prop_casino_slot_03a',
            'vw_prop_casino_slot_04a',
            'vw_prop_casino_slot_05a',
            'vw_prop_casino_slot_06a',
            'vw_prop_casino_slot_07a',
            'vw_prop_casino_slot_08a'
        }
    },
    blackjack = {
        enabled = true,
        label = 'Play Blackjack',
        icon = 'fas fa-dice',
        action = 'blackjack',
        distance = 2.0,
        models = {
            'vw_prop_casino_blckjack_01',
            'vw_prop_casino_blckjack_01b'
        }
    },
    threecard = {
        enabled = true,
        label = 'Play Three Card Poker',
        icon = 'fas fa-dice',
        action = 'threecard',
        distance = 2.0,
        models = {
            'vw_prop_casino_3cardpoker_01',
            'vw_prop_casino_3cardpoker_01b'
        }
    },
    roulette = {
        enabled = true,
        label = 'Use Roulette Table',
        icon = 'fas fa-coins',
        action = 'roulette',
        distance = 2.0,
        models = {
            'vw_prop_casino_roulette_01',
            'vw_prop_casino_roulette_01b'
        }
    },
    lucky_wheel = {
        enabled = true,
        label = 'Spin Lucky Wheel',
        icon = 'fas fa-sync-alt',
        action = 'luckywheel',
        distance = 2.2,
        models = {
            'vw_prop_vw_luckywheel_01a',
            'vw_prop_vw_luckywheel_02a',
            'vw_prop_vw_luckywheel_03a'
        }
    },
    inside_track = {
        enabled = true,
        label = 'Inside Track Betting',
        icon = 'fas fa-flag-checkered',
        action = 'horseracing',
        distance = 2.0,
        models = {
            'vw_prop_casino_track_chair_01',
            'vw_prop_casino_track_chair_02',
            'vw_prop_casino_track_chair_03',
            'vw_prop_casino_track_chair_04',
            'vw_prop_casino_track_screen_01',
            'vw_prop_casino_track_screen_02'
        }
    }
}


Config.Blip = {
    enabled = true,
    coords = vector3(923.2289, 47.3113, 81.1063),
    sprite = 617,
    display = 4,
    colour = 5,
    scale = 0.8,
    shortRange = false, -- false keeps the casino visible on the whole map instead of disappearing when far away
    watchdogSeconds = 30, -- recreates the blip if another resource/interior clears player blips
    label = 'Diamond Casino'
}
