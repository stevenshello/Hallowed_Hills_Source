Config = Config or {}

Config.Debug = true

Config.ActiveWindow = {
    Enabled = true,
    StartHour = 20,      -- Server local hour (0-23)
    StartMinute = 0,     -- Server local minute (0-59)
    DurationMinutes = 60 -- 1 hour/day
}

Config.ActiveWindowAnnouncements = {
    Enabled = true,
    HoursBeforeStart = { 4 }
}

Config.Announcements = {
    DurationMs = 9000,
    Title = 'KOTH EVENT',
    UseTxAdminAnnouncementEvent = false,
    FallbackToQbNotify = true,
    FallbackToClientBanner = true
}

Config.Flag = {
    Model = 'prop_flagpole_1a',
    -- Keep this empty when using pole models that already include a flag,
    -- otherwise you'll see duplicate flags.
    TopFlagModel = '',
    TopFlagZOffset = 9.2,
    PoleZOffset = -1.95,
    CaptureSeconds = 8,
    HoldTickSeconds = 10,
    RoundSeconds = 300,
    Radius = 120.0,
    InteractionDistance = 3.0,
    TargetRadius = 2.0
}

Config.Flags = {
    { coords = vector4(5091.7246, -4683.2017, 2.4075, 345.1702), label = 'KOTH Flag 1' },
    { coords = vector4(4977.3008, -5174.0864, 2.4703, 250.2146), label = 'KOTH Flag 2' },
    { coords = vector4(5194.0908, -5134.6260, 3.3471, 263.6794), label = 'KOTH Flag 3' },
    { coords = vector4(5360.2598, -5211.9712, 30.8274, 130.0387), label = 'KOTH Flag 4' }
}

Config.FlagOrder = {
    RandomEachRound = true
}

Config.Traders = {
    {
        id = 'koth_trader_1',
        label = 'KOTH Dealer A',
        pedModel = 'g_m_y_lost_03',
        coords = vector4(4439.5474, -4449.8672, 4.2197, 119.1164)
    },
    {
        id = 'koth_trader_2',
        label = 'KOTH Dealer B',
        pedModel = 'g_m_y_lost_03',
        coords = vector4(5500.6396, -5836.5098, 19.0237, 314.6823)
    },
    {
        id = 'rebel_trader',
        label = 'Rebel Arms Dealer',
        pedModel = 'g_m_y_lost_03',
        coords = vector4(1545.8920, -2141.3281, 77.8154, 252.8279)
    }
}

Config.Teleports = {
    Rebel = vector4(1545.8920, -2141.3281, 77.8154, 252.8279),
    FallbackKoth = vector4(5091.7246, -4683.2017, 2.4075, 345.1702)
}

Config.Kuruma = {
    Model = 'kuruma2', -- Armored Kuruma
    SpawnDistance = 6.0,
    SpawnByTrader = {
        ['koth_trader_1'] = vector4(4447.4932, -4481.8442, 4.2590, 202.6167),
        ['koth_trader_2'] = vector4(5494.9907, -5840.7041, 19.0352, 39.6198)
    }
}

Config.Rewards = {
    KillWarPoints = 3,
    CaptureWarPoints = 8,
    HoldTickWarPoints = 1,
    WinnerBonusWarPoints = 30
}

Config.TraderXp = {
    Kill = 5,
    Capture = 20,
    Purchase = 2
}

-- External blackmarket tier source (from HH_qb-methlab).
-- KOTH cash weapons/mags will use this tier when available.
Config.BlackmarketTierProvider = {
    Enabled = true,
    Resource = 'HH_qb-methlab',
    -- Try these exports in order until one returns a tier/level.
    ExportCandidates = {
        'GetPlayerBlackmarketTier',
        'GetBlackmarketTier',
        'GetTraderTier',
        'GetPlayerTier',
        'GetTier',
        'GetPlayerBlackmarketLevel',
        'GetBlackmarketLevel'
    },
    -- If true, items lock when external tier cannot be fetched.
    StrictExternal = false
}

-- Local KOTH trader progression (used for KOTH-only progression paths).
Config.TraderLevels = {
    { level = 1, xpRequired = 0 },
    { level = 2, xpRequired = 100 },
    { level = 3, xpRequired = 250 },
    { level = 4, xpRequired = 500 },
    { level = 5, xpRequired = 900 }
}

Config.MaxSavedKitsPerPlayer = 8

Config.CashShopItems = {
    { id = 'pistol', label = 'Walther P99', item = 'weapon_pistol', amount = 1, priceCash = 45000, level = 1 },
    { id = 'smg', label = 'SMG', item = 'weapon_smg', amount = 1, priceCash = 85000, level = 2 },
    { id = 'carbine', label = 'Carbine Rifle', item = 'weapon_carbinerifle', amount = 1, priceCash = 140000, level = 3 },
    { id = 'assault_rifle', label = 'Assault Rifle', item = 'weapon_assaultrifle', amount = 1, priceCash = 150000, level = 3 },

    -- Match HH_qb-methlab magazine blueprint tiers:
    -- T1=10, T2=30, T3=50, T4=60, T5=100
    { id = 'pistol_mag_10', label = 'Pistol Mag (10)', item = 'pistol_mag_10', amount = 1, priceCash = 4000, level = 1 },
    { id = 'smg_mag_10', label = 'SMG Mag (10)', item = 'smg_mag_10', amount = 1, priceCash = 6000, level = 1 },
    { id = 'rifle_mag_10', label = 'Rifle Mag (10)', item = 'rifle_mag_10', amount = 1, priceCash = 7000, level = 1 },

    { id = 'pistol_mag_30', label = 'Pistol Mag (30)', item = 'pistol_mag_30', amount = 1, priceCash = 7000, level = 2 },
    { id = 'smg_mag_30', label = 'SMG Mag (30)', item = 'smg_mag_30', amount = 1, priceCash = 12000, level = 2 },
    { id = 'rifle_mag_30', label = 'Rifle Mag (30)', item = 'rifle_mag_30', amount = 1, priceCash = 15000, level = 2 },

    { id = 'pistol_mag_50', label = 'Pistol Mag (50)', item = 'pistol_mag_50', amount = 1, priceCash = 10000, level = 3 },
    { id = 'smg_mag_50', label = 'SMG Mag (50)', item = 'smg_mag_50', amount = 1, priceCash = 15000, level = 3 },
    { id = 'rifle_mag_50', label = 'Rifle Mag (50)', item = 'rifle_mag_50', amount = 1, priceCash = 18000, level = 3 },

    { id = 'pistol_mag_60', label = 'Pistol Mag (60)', item = 'pistol_mag_60', amount = 1, priceCash = 12000, level = 4 },
    { id = 'smg_mag_60', label = 'SMG Mag (60)', item = 'smg_mag_60', amount = 1, priceCash = 17000, level = 4 },
    { id = 'rifle_mag_60', label = 'Rifle Mag (60)', item = 'rifle_mag_60', amount = 1, priceCash = 20000, level = 4 },

    { id = 'pistol_mag_100', label = 'Pistol Mag (100)', item = 'pistol_mag_100', amount = 1, priceCash = 18000, level = 5 },
    { id = 'smg_mag_100', label = 'SMG Mag (100)', item = 'smg_mag_100', amount = 1, priceCash = 24000, level = 5 },
    { id = 'rifle_mag_100', label = 'Rifle Mag (100)', item = 'rifle_mag_100', amount = 1, priceCash = 28000, level = 5 }
}

Config.WarpointShopItems = {
    { id = 'wp_pistol', label = 'Walther P99', item = 'weapon_pistol', amount = 1, priceWarpoints = 40 },
    { id = 'wp_smg', label = 'SMG', item = 'weapon_smg', amount = 1, priceWarpoints = 85 },
    { id = 'wp_carbine', label = 'Carbine Rifle', item = 'weapon_carbinerifle', amount = 1, priceWarpoints = 140 },
    { id = 'wp_assault_rifle', label = 'Assault Rifle', item = 'weapon_assaultrifle', amount = 1, priceWarpoints = 150 },

    { id = 'wp_suppressor', label = 'Suppressor', item = 'suppressor_attachment', amount = 1, priceWarpoints = 9 },
    { id = 'wp_grip', label = 'Grip', item = 'grip_attachment', amount = 1, priceWarpoints = 7 },
    { id = 'wp_holo_scope', label = 'Holo Scope', item = 'holoscope_attachment', amount = 1, priceWarpoints = 11 }
}

-- Blackmarket (cash) kit presets.
Config.KitPresets = {
    {
        id = 'starter_push',
        label = 'Starter Push Kit',
        level = 1,
        priceCash = 185000,
        items = {
            { item = 'weapon_pistol', amount = 1 },
            { item = 'weapon_smg', amount = 1 },
            { item = 'heavyarmor', amount = 2 },
            { item = 'pistol_mag_10', amount = 2 },
            { item = 'smg_mag_10', amount = 3 }
        }
    },
    {
        id = 'rifle_push',
        label = 'Rifle Push Kit',
        level = 3,
        priceCash = 365000,
        items = {
            { item = 'weapon_carbinerifle', amount = 1 },
            { item = 'weapon_pistol', amount = 1 },
            { item = 'heavyarmor', amount = 3 },
            { item = 'rifle_mag_50', amount = 4 },
            { item = 'pistol_mag_50', amount = 2 },
            { item = 'suppressor_attachment', amount = 1 },
            { item = 'grip_attachment', amount = 1 }
        }
    }
}

Config.Locale = {
    EventInactive = 'KOTH is currently offline. It runs 1 hour per day.',
    NeedGang = 'You must be in a gang to use KOTH.',
    CaptureStarted = 'Capture started. Hold for 8 seconds.',
    CaptureSuccess = 'Zone captured. Defend and hold it.',
    CaptureFailed = 'Capture failed.',
    NotNearFlag = 'You must be at the active flag.',
    NoActiveFlag = 'No active KOTH flag right now.',
    WarpointsSpendFail = 'Not enough gang warpoints.',
    PurchaseSuccess = 'Purchase completed.',
    PurchaseFail = 'Purchase failed.'
}
