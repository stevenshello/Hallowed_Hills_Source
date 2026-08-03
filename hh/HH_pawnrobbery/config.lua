Config = {}

-- Purchase / ownership
Config.PurchasePrice = 50000000           -- $50M
Config.PaymentSource = 'society'            -- 'society' (qb-management) or 'player'
Config.SocietyName  = 'pawnshop'            -- Society account used for revenues (qb-management)
Config.AllowedGangsToPurchase = {}          -- empty = any gang can buy. Or list like { 'ballas', 'families' }
Config.BossOnlyPurchase = true              -- only gang boss can buy

-- Pawn shop location & tablet
Config.PawnShop = {
    -- Interact where? Set doors for door menu; tablet can be disabled
    
    label  = 'Haunted Dreams Pawn',
    tablet = vec3(412.12, 314.75, 103.02),  -- change to your MLO tablet coordinates
    heading = 340.0,
    sellPoint = vec4(161.6339, -1299.8860, 29.2814, 58.3158),
        -- New: list of door coords where the 3-option menu should appear
        doors = {
            -- Replace with your actual door coords
            vec3(412.10, 313.90, 103.02),
        },
    interactDist = 2.0
}

-- Job vehicle (Burrito van)
Config.VanModel = 'gburrito'
Config.SpawnPoint = {
    coords = vec3(154.2583, -1295.2743, 28.9815),
    heading = 119.7403
}
Config.VanDeposit = 0                       -- set >0 to charge a refundable deposit

-- Robbery flow
Config.Debug = true                         -- prints debug logs for pawn robbery flow
Config.ShowRouteTimer = true               -- draws route timer at top-right while robbery is active
Config.RobberyDurationMs = 1200000         -- 20 minutes for full route timer
Config.RequireCrowbar = true
Config.CrowbarItem = 'weapon_crowbar'       -- ensure this item exists in qb-core/shared/items.lua
Config.CrowbarShopPrice = 500            -- tablet shop buy price for crowbar
Config.StealthGlovesItem = 'burglary_gloves'
Config.StealthGlovesPrice = 1500
Config.StealthGlovesEvidenceBypass = true
Config.StealthGlovesAlarmBlockChance = 35
Config.RobTimeMs = 60000                   -- 60s
Config.HouseAlarmChance = 35               -- base % chance house alarm triggers on successful rob
Config.InteractDist = 2.0
Config.RouteLength = 5                      -- houses per route

-- Loot table (these are items you configured in qb-pawnshop to be sellable)
-- Each entry: item = item name, min/max amount per house
Config.LootTable = {
    { item = 'goldbar',       min = 1, max = 3 },
    { item = 'diamond',       min = 1, max = 2 },
    { item = 'electronickit', min = 2, max = 4 },
    { item = 'tv',            min = 1, max = 2 },
    { item = 'radio',         min = 1, max = 3 },
    { item = 'vase',          min = 1, max = 2 },
    { item = 'goldchain',     min = 1, max = 3 },
    { item = 'diamond_ring',  min = 1, max = 2 },
    { item = 'rolex',         min = 1, max = 2 },
    { item = 'tablet',        min = 1, max = 2 },
    { item = 'iphone',        min = 1, max = 2 },
    { item = 'samsungphone',  min = 1, max = 2 },
    { item = 'laptop',        min = 1, max = 2 }
}

-- Base prices used ONLY for Premium Selling calculation (must match/approx qb-pawnshop)
-- We compute a random payout in the range, then apply premium multiplier.
Config.PawnPrices = {
    goldbar       = { min = 350, max = 650 },
    diamond       = { min = 400, max = 750 },
    pbdiamond     = { min = 1200, max = 2200 },
    rubyc         = { min = 1000, max = 1800 },
    hh_jewel_necklace = { min = 12500, max = 25000 },
    hh_jewel_watch    = { min = 12500, max = 25000 },
    hh_jewel_bracelet = { min = 12500, max = 25000 },
    hh_jewel_ring     = { min = 12500, max = 25000 },
    electronickit = { min = 150, max = 300 },
    tv            = { min = 100, max = 200 },
    radio         = { min =  50, max = 150 },
    vase          = { min =  75, max = 175 },
    goldchain     = { min =  50, max = 100 },
    diamond_ring  = { min =  50, max = 100 },
    rolex         = { min =  50, max = 100 },
    tablet        = { min =  50, max = 100 },
    iphone        = { min =  50, max = 100 },
    samsungphone  = { min =  50, max = 100 },
    laptop        = { min =  50, max = 100 },
}

Config.PremiumMultiplier = 1.50             -- +50% premium
Config.CompanyShare      = 0.75             -- 75% of the premium markup goes to society

-- Houses to rob (sample points; replace with your map)
Config.Houses = {
    { label = 'House 01', coords = vec3(1114.3657, -391.3480, 68.9483) },
    { label = 'House 02', coords = vec3(1101.0630, -411.3273, 67.5551) },
    { label = 'House 03', coords = vec3(1056.3468, -448.9391, 66.2575) },
    { label = 'House 04', coords = vec3(1098.4106, -464.6482, 67.2470) },
    { label = 'House 05', coords = vec3(1051.0826, -470.3571, 64.2971) },
    { label = 'House 06', coords = vec3(1046.0603, -498.1007, 64.2795) },
    { label = 'House 07', coords = vec3(1060.5283, -378.1939, 68.2301) },
    { label = 'House 08', coords = vec3(1028.7094, -408.4184, 66.3405) },
    { label = 'House 09', coords = vec3(1010.3234, -423.3042, 65.3494) },
    { label = 'House 10', coords = vec3(1014.6675, -469.2618, 64.5030) },
    { label = 'House 11', coords = vec3(987.5860, -432.9228, 64.0495) },
    { label = 'House 12', coords = vec3(967.0799, -451.6133, 62.7896) },
    { label = 'House 13', coords = vec3(1006.3586, -510.7420, 60.9926) },
    { label = 'House 14', coords = vec3(944.4851, -463.2583, 61.5542) },
    { label = 'House 15', coords = vec3(970.4645, -502.4176, 62.1409) },
    { label = 'House 16', coords = vec3(921.8677, -477.8226, 61.0837) },
    { label = 'House 17', coords = vec3(945.6249, -518.8132, 60.6279) },
    { label = 'House 18', coords = vec3(924.3127, -526.0760, 59.7890) },
    { label = 'House 19', coords = vec3(906.2029, -489.5376, 59.4342) },
    { label = 'House 20', coords = vec3(878.3260, -497.9993, 58.0906) },
    { label = 'House 21', coords = vec3(861.4418, -509.0346, 57.7220) },
    { label = 'House 22', coords = vec3(850.2842, -532.4749, 57.9255) },
    { label = 'House 23', coords = vec3(893.1426, -540.5476, 58.5067) },
    { label = 'House 24', coords = vec3(843.8171, -562.6725, 57.9927) },
    { label = 'House 25', coords = vec3(861.7467, -583.5678, 58.1565) },
    { label = 'House 26', coords = vec3(886.7342, -608.1735, 58.4414) },
    { label = 'House 27', coords = vec3(919.9074, -569.5414, 58.3663) },
    { label = 'House 28', coords = vec3(964.3260, -596.1018, 59.9025) },
    { label = 'House 29', coords = vec3(976.8149, -580.5736, 59.8500) },
    { label = 'House 30', coords = vec3(965.2507, -541.9311, 59.7271) },
    { label = 'House 31', coords = vec3(1009.6465, -572.6989, 60.5945) },
    { label = 'House 32', coords = vec3(987.9189, -525.7125, 60.6910) },
    { label = 'House 33', coords = vec3(999.5706, -594.1454, 59.6386) },
    { label = 'House 34', coords = vec3(980.1823, -627.7053, 59.2358) },
    { label = 'House 35', coords = vec3(902.9899, -615.4254, 58.4533) },
    { label = 'House 36', coords = vec3(928.8950, -639.7716, 58.2425) },
    { label = 'House 37', coords = vec3(943.1697, -653.4304, 58.4337) },
    { label = 'House 38', coords = vec3(959.9694, -670.0742, 58.4498) },
    { label = 'House 39', coords = vec3(970.8486, -701.4224, 58.4820) },
    { label = 'House 40', coords = vec3(979.1815, -716.2892, 58.2207) },
    { label = 'House 41', coords = vec3(996.7753, -729.5099, 57.8157) },
    { label = 'House 42', coords = vec3(1229.5703, -725.4952, 60.9567) },
    { label = 'House 43', coords = vec3(1223.1118, -697.0221, 60.8018) },
    { label = 'House 44', coords = vec3(1221.6372, -669.2690, 63.6759) },
    { label = 'House 45', coords = vec3(1207.3755, -620.1697, 66.4386) },
    { label = 'House 46', coords = vec3(1203.8871, -598.4615, 68.0635) },
    { label = 'House 47', coords = vec3(1201.1503, -575.6083, 69.1391) },
    { label = 'House 48', coords = vec3(1204.8950, -557.6211, 69.6157) },
    { label = 'House 49', coords = vec3(1241.4884, -566.3925, 69.6574) },
    { label = 'House 50', coords = vec3(1236.7537, -589.5533, 69.7891) },
    { label = 'House 51', coords = vec3(1250.9501, -620.9078, 69.5707) },
    { label = 'House 52', coords = vec3(1265.6521, -648.6465, 68.1197) },
    { label = 'House 53', coords = vec3(1270.5775, -683.5764, 66.0316) },
    { label = 'House 54', coords = vec3(1264.7983, -702.7356, 64.9091) },
    { label = 'House 55', coords = vec3(1303.1693, -527.4301, 71.4607) },
    { label = 'House 56', coords = vec3(1301.1111, -574.2522, 71.7322) },
    { label = 'House 57', coords = vec3(1328.5431, -536.0422, 72.4405) },
    { label = 'House 58', coords = vec3(1323.1942, -583.0754, 73.2464) },
    { label = 'House 59', coords = vec3(1348.3430, -546.6802, 73.8913) },
    { label = 'House 60', coords = vec3(1341.2197, -597.5339, 74.7008) },
    { label = 'House 61', coords = vec3(1367.2604, -606.6198, 74.7109) },
    { label = 'House 62', coords = vec3(1386.1801, -593.4238, 74.4855) },
    { label = 'House 63', coords = vec3(1388.9768, -569.4538, 74.4965) },
    { label = 'House 64', coords = vec3(1373.1919, -555.8402, 74.6857) },
    { label = 'House 65', coords = vec3(1251.1537, -515.5555, 69.3476) },
    { label = 'House 66', coords = vec3(1251.5049, -494.2045, 69.8991) },
    { label = 'House 67', coords = vec3(1259.6533, -480.2672, 70.1888) },
    { label = 'House 68', coords = vec3(1265.7340, -457.9688, 70.5163) },
    { label = 'House 69', coords = vec3(1262.3712, -429.9177, 70.0147) }
}


-- Interaction toggles
Config.UseDoorTargets = true   -- show 3-option menu at doors
Config.UseTablet      = true   -- disable tablet interaction -- Note: Set to true to enable tablet zones for movement/buy/start sell
