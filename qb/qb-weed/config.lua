QBWeed = {}

-- HH visible build marker: shown in server console on resource start.
QBWeed.BuildVersion = 'hh-v40-farm-cash-bank-payments'

QBWeed.Progress = { -- TOTAL growth percent added to a healthy plant every GrowthTick.
    min = 4,        -- HH v11: stages now use one clean 0-100 growth bar instead of 0-100 per stage.
    max = 7,        -- Default tuning is roughly 75-125 minutes from seed to harvest with GrowthTick = 5.0.
}

QBWeed.ShowStages = true -- Show the stages of the plants
QBWeed.GrowthTick = 5.0  -- Minutes between growth updates. Raise for slower grows, lower for faster testing.
QBWeed.FoodUsage = 1     -- Amount of food to use per-tick
QBWeed.GrowthMode = 'total' -- HH v11: 'total' = progress is full plant life 0-100. Harvest only at 100.
QBWeed.NormalizeStagesOnStart = true -- Repairs old plants like stage 7 / 9% back to the correct stage on restart.

-- HH grow-anywhere patch
-- Keeps old house grows working, but lets players plant outside/in the world when no house is active.
QBWeed.GrowAnywhere = true
QBWeed.OutsideBuilding = '__outside__' -- Stored in house_plants.building for outdoor/global plants
QBWeed.Inventory = 'qb'                -- 'auto', 'qb', or 'ox' | HH FIX: qb-inventory users should keep this on 'qb'
QBWeed.WorldRefreshRate = 20           -- Seconds between outdoor plant refreshes
QBWeed.WorldPlantLoadDistance = 120.0  -- How far outdoor plants spawn client-side
QBWeed.WorldPlantInteractDistance = 2.5 -- HH v8: larger radius so fertilizer works when standing beside the pot
QBWeed.MinPlantSpacing = 1.5           -- Minimum spacing between real saved plants in the same house/world bucket
QBWeed.PlantZOffset = 0.18              -- Raises spawned plants a touch so tiny stage-1 plants do not hide under dirt/grass
QBWeed.StackedPropCleanupRadius = 1.0   -- HH v30: /weedrespawn and /weedcleanprops remove duplicate local props only this close to a saved plant
QBWeed.Debug = false                    -- Set true to print plant spawn/load info in F8/server console
QBWeed.RequireFullProgressForHarvest = true -- HH v10: stage alone is not ready; final stage must also reach 100%
QBWeed.ReadyHarvestLabel = 'Ready for harvest' -- HH v10: only shown when final stage is actually 100%
QBWeed.AutoFixDatabase = true            -- HH v7: auto repairs house_plants.id AUTO_INCREMENT on resource start
QBWeed.RequireGroundCheck = true       -- Snap outdoor plants to ground when possible
QBWeed.DisablePlantingInVehicle = true
QBWeed.ServerPlantDistance = 8.0       -- Used only if ServerDistanceValidation is true
QBWeed.ServerInteractDistance = 6.0    -- Used only if ServerDistanceValidation is true
QBWeed.ServerDistanceValidation = false -- HH v5: keep false unless your server-side player coords/OneSync checks work reliably. If true and coords fail, plants will not save.
QBWeed.LoadLegacyOutsideBuckets = true -- Also load old broken outside plants saved with NULL/blank/'nil' building
QBWeed.EnableGenericWeedSeeds = true   -- Lets old generic weed_seeds plant the configured GenericSeedStrain
QBWeed.GenericSeedStrain = 'ogkush'    -- Strain used by generic weed_seeds compatibility item
QBWeed.FertilizerItems = { 'weed_nutrition', 'fertilizer', 'plant_fertilizer' } -- HH v8: item aliases that feed plants

-- HH v13 joint rolling
-- Player uses rolling_paper, script removes 1 paper + 1 harvested weed strain, then gives 1 joint.
QBWeed.Rolling = {
    Enabled = false, -- HH v14: disabled because solos-jointroll handles rolling with joint_roller minigame
    PaperItem = 'rolling_paper',
    OutputItem = 'joint',
    WeedAmount = 1,
    PaperAmount = 1,
    OutputAmount = 1,
    RollTime = 5000,
    PreferredStrainOrder = {
        'weed_whitewidow',
        'weed_purplehaze',
        'weed_ak47',
        'weed_amnesia',
        'weed_ogkush',
        'weed_skunk',
    }
}


-- HH item safety patch
-- These auto-register into QBCore.Shared.Items when qb-weed starts. Still best practice to paste them into qb-core/shared/items.lua too.
QBWeed.AutoRegisterItems = true
QBWeed.ItemDefinitions = {
    weed_ogkush_seed      = { name = 'weed_ogkush_seed', label = 'OG Kush Seed', weight = 10, type = 'item', image = 'weed_ogkush_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing OG Kush' },
    weed_amnesia_seed     = { name = 'weed_amnesia_seed', label = 'Amnesia Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing Amnesia' },
    weed_skunk_seed       = { name = 'weed_skunk_seed', label = 'Skunk Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing Skunk' },
    weed_ak47_seed        = { name = 'weed_ak47_seed', label = 'AK47 Seed', weight = 10, type = 'item', image = 'weed_ak47_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing AK47' },
    weed_purplehaze_seed  = { name = 'weed_purplehaze_seed', label = 'Purple Haze Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing Purple Haze' },
    weed_whitewidow_seed  = { name = 'weed_whitewidow_seed', label = 'White Widow Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Cannabis seed for growing White Widow' },

    weed_ogkush           = { name = 'weed_ogkush', label = 'OG Kush 1oz', weight = 280, type = 'item', image = 'weed_ogkush.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested OG Kush flower' },
    weed_amnesia          = { name = 'weed_amnesia', label = 'Amnesia 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested Amnesia flower' },
    weed_skunk            = { name = 'weed_skunk', label = 'Skunk 1oz', weight = 280, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested Skunk flower' },
    weed_ak47             = { name = 'weed_ak47', label = 'AK47 1oz', weight = 280, type = 'item', image = 'weed_ak47.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested AK47 flower' },
    weed_purplehaze       = { name = 'weed_purplehaze', label = 'Purple Haze 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested Purple Haze flower' },
    weed_whitewidow       = { name = 'weed_whitewidow', label = 'White Widow 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Harvested White Widow flower' },

    weed_nutrition        = { name = 'weed_nutrition', label = 'Plant Fertilizer', weight = 250, type = 'item', image = 'weed_nutrition.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Plant nutrition' },
    fertilizer            = { name = 'fertilizer', label = 'Plant Fertilizer', weight = 250, type = 'item', image = 'weed_nutrition.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Plant fertilizer' },
    plant_fertilizer      = { name = 'plant_fertilizer', label = 'Plant Fertilizer', weight = 250, type = 'item', image = 'weed_nutrition.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Plant fertilizer' },
    empty_weed_bag        = { name = 'empty_weed_bag', label = 'Empty Weed Bag', weight = 10, type = 'item', image = 'empty_weed_bag.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A small empty bag' },
    weed_seeds            = { name = 'weed_seeds', label = 'Weed Seeds', weight = 10, type = 'item', image = 'weed_ogkush_seed.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Generic cannabis seeds. Plants the configured default strain.' },

    -- HH v13 joint rolling support. These only auto-register if missing from qb-core/shared/items.lua.
    rolling_paper         = { name = 'rolling_paper', label = 'Rolling Paper', weight = 5, type = 'item', image = 'rolling_paper.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Paper used to roll joints' },
    joint                 = { name = 'joint', label = 'Joint', weight = 10, type = 'item', image = 'joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A rolled cannabis joint' },
    joint_roller          = { name = 'joint_roller', label = 'Joint Roller', weight = 150, type = 'item', image = 'joint_roller.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A roller used to craft custom joints and blunts' },
}

-- Harvest tuning
-- HH v32: plant health is the harvested flower quality. Each raw item becomes one 1oz bag at the lab processor.
QBWeed.HarvestBagMin = 3       -- fallback only if quality scaling is disabled
QBWeed.HarvestBagMax = 16      -- fallback only if quality scaling is disabled
QBWeed.HarvestSeedMin = 1
QBWeed.MaleSeedMax = 2
QBWeed.FemaleSeedMax = 6

QBWeed.QualityYield = {
    Enabled = true,
    QualitySource = 'health',  -- Current plant quality uses its final health percentage.
    MinQuality = 1,
    MaxQuality = 100,
    LowQualityBags = 3,        -- Low quality harvest: 3 unprocessed units -> 3x 1oz bags after lab processing.
    HighQualityBags = 16,      -- High quality harvest: 16 unprocessed units -> 16x 1oz bags after lab processing.
    ShowQualityOnHarvest = true,
}


-- HH v15 real pollination / breeding mechanic
-- Male plants can pollinate nearby female plants in the same grow bucket/house.
-- Pollinated females give more seeds but less bud. Male plants are no longer full-yield bud farms.
QBWeed.DevCommands = false -- HH v36: plant edit/test controls are admin-only; do not expose dev helpers to players.

QBWeed.Pollination = {
    Enabled = true,
    DebugCommandsAdminOnly = false, -- false lets /weedpolldebug work for testing even if admin perms are weird
    ManualCheckAdminOnly = false,   -- false lets /weedpollinate manually run the natural pollination loop
    CheckEveryMinutes = 5,      -- How often the server checks nearby male/female plants
    Distance = 8.0,             -- Max distance for male pollen to reach a female plant
    MinMaleGrowth = 25,         -- Male must be at least this grown before it spreads pollen
    MinFemaleGrowth = 25,       -- Female must be at least this grown before it can be pollinated
    MaleGender = 'man',
    FemaleGender = 'woman',

    -- Harvest balance
    UnpollinatedFemaleSeedMin = 0,
    UnpollinatedFemaleSeedMax = 2,
    PollinatedFemaleSeedMin = 6,
    PollinatedFemaleSeedMax = 12,
    PollinatedBudMultiplier = 1.00, -- HH v34: breeding gives hybrid seeds without cutting the requested 3x-16x quality flower yield

    MaleBudMin = 0,
    MaleBudMax = 0, -- HH v36: male plants are for breeding/seeds; do not return misleading 1oz flower harvests.
    MaleSeedMin = 1,
    MaleSeedMax = 4,

    -- HH v20: Cross-pollinated females can now return a named hybrid seed instead of just parent seeds.
    -- Example: White Widow female pollinated by OG Kush male => weed_whitewidow_x_ogkush_seed.
    CrossSeedChance = 100,      -- percent chance to create named hybrid seeds when female + pollen strains differ
    CrossSeedMin = 6,
    CrossSeedMax = 12,

    -- HH v31: a nearby same-strain male should not steal a valid hybrid breeding result.
    PreferCrossStrainMale = true,
    UpgradeSameStrainPollinationToCross = true, -- lets already-marked same-strain females switch to a valid cross before harvest
}


-- HH grow supply dealer
-- This gives players a legit source for seeds, nutrition, and empty bags instead of admin-only /giveitem.
QBWeed.SeedDealer = {
    Enabled = true,
    UsePed = true,
    UseTarget = true, -- Uses qb-target if it is started. E-key fallback always works.
    PedModel = 'a_m_m_farmer_01',
    Coords = vector4(2224.37, 5577.16, 53.84, 92.0), -- Grapeseed farm area; change this to your hidden grow supply spot.
    InteractionDistance = 2.0,
    MaxBuyAmount = 100, -- HH v12: max quantity allowed per store purchase
    -- HH v40: the farm dealer can take either pocket cash or bank funds.
    DefaultPaymentMethod = 'cash',
    PaymentMethods = {
        { account = 'cash', label = 'Cash' },
        { account = 'bank', label = 'Bank Account' },
    },
    Scenario = 'WORLD_HUMAN_CLIPBOARD',
    Blip = {
        Enabled = false,
        Sprite = 140,
        Color = 2,
        Scale = 0.65,
        Label = 'Grow Supply'
    },
    Items = {
        { name = 'weed_ogkush_seed', label = 'OG Kush Seed', price = 250 },
        { name = 'weed_amnesia_seed', label = 'Amnesia Seed', price = 300 },
        { name = 'weed_skunk_seed', label = 'Skunk Seed', price = 225 },
        { name = 'weed_ak47_seed', label = 'AK47 Seed', price = 350 },
        { name = 'weed_purplehaze_seed', label = 'Purple Haze Seed', price = 400 },
        { name = 'weed_whitewidow_seed', label = 'White Widow Seed', price = 450 },
        { name = 'weed_nutrition', label = 'Plant Fertilizer', price = 75 },
        { name = 'rolling_paper', label = 'Rolling Paper', price = 5 },
        { name = 'joint_roller', label = 'Joint Roller', price = 150 },
        { name = 'empty_weed_bag', label = 'Empty Weed Bag', price = 10 },
    }
}



-- HH v26: lab stations inside the marijuana processing interior.
-- These stations use E again, but with a local E-control guard so the old
-- processing entrance/teleport marker is less likely to steal the key press.
QBWeed.Packaging = QBWeed.Packaging or {
    OunceGrams = 28,
    RawItemSuffix = '_unprocessed',
    GramItemSuffix = '_1g',
    RawLabelSuffix = 'Unprocessed Weed',
    OunceLabelSuffix = '1oz',
    GramLabelSuffix = '1g',
    RawWeight = 280,
    OunceWeight = 280,
    GramWeight = 10,
}

QBWeed.Processing = QBWeed.Processing or {
    Enabled = false,
    Coords = vector4(1039.1407, -3206.5381, -38.1663, 90.9220),
    Label = 'Break Down Weed 1oz Bags',
    DrawText = '[E] Break Down 1oz Weed Bags',
    UseTarget = true,
    FallbackEnabled = true,
    FallbackEvenWithTarget = true,
    FallbackControl = 38, -- E
    GuardLegacyEPrompt = true,
    InteractionDistance = 3.0,
    ZoneLength = 1.8,
    ZoneWidth = 1.8,
    MinZOffset = -1.0,
    MaxZOffset = 1.2,
    ProgressTime = 6500,
    OutputGramAmount = 28,
    MaxBatch = 100,
    ServerDistanceValidation = false,
}

QBWeed.ExtractionPress = QBWeed.ExtractionPress or {
    Enabled = false,
    Coords = vector4(1034.6504, -3206.7688, -38.1763, 70.0566),
    Label = 'Use Weed Extraction Press',
    DrawText = '[E] Use Extraction Press',
    UseTarget = true,
    FallbackEnabled = true,
    FallbackEvenWithTarget = true,
    FallbackControl = 38, -- E
    GuardLegacyEPrompt = true,
    InteractionDistance = 3.0,
    ZoneLength = 1.8,
    ZoneWidth = 1.8,
    MinZOffset = -1.0,
    MaxZOffset = 1.2,
    ProgressTime = 9000,
    InputGrams = 28,
    OutputItem = 'weed_wax',
    OutputAmount = 4,
    MaxBatch = 50,
    ServerDistanceValidation = false,
}

-- No lab breeding table is used. Breeding is handled by real plant pollination only.
QBWeed.BreedingStation = QBWeed.BreedingStation or {
    Enabled = false,
}

-- HH v27: the old breeding-table position is now a rolling station.
-- This opens solos-jointroll if that resource is running.
QBWeed.RollingStation = QBWeed.RollingStation or {
    Enabled = false,
    Coords = vector4(1036.7397, -3205.0166, -38.1722, 334.0591),
    Label = 'Use Rolling Station',
    DrawText = '[E] Use Rolling Station',
    UseTarget = true,
    FallbackEnabled = true,
    FallbackEvenWithTarget = true,
    FallbackControl = 38, -- E
    GuardLegacyEPrompt = true,
    InteractionDistance = 2.5,
    ZoneLength = 1.6,
    ZoneWidth = 1.6,
    MinZOffset = -1.0,
    MaxZOffset = 1.2,
}

-- HH v27: clean exit marker for the marijuana processing interior.
-- Change OutsideCoords to whatever outside door you want for your city.
QBWeed.LabExit = QBWeed.LabExit or {
    Enabled = false,
    InsideCoords = vector4(1066.3100, -3183.4500, -39.1635, 92.0),
    OutsideCoords = vector4(2224.3700, 5577.1600, 53.8400, 92.0),
    Label = 'Exit Weed Processing Lab',
    DrawText = '[E] Exit Weed Processing Lab',
    UseTarget = true,
    FallbackEnabled = true,
    FallbackEvenWithTarget = true,
    FallbackControl = 38, -- E
    GuardLegacyEPrompt = true,
    InteractionDistance = 2.5,
    ZoneLength = 1.8,
    ZoneWidth = 1.8,
    MinZOffset = -1.0,
    MaxZOffset = 1.3,
}

-- HH v11 proper growth stages
-- Progress is the FULL life of the plant, not per-stage progress.
-- Example: 9% = Germination. It will never say harvest-ready until 100%.
QBWeed.StageThresholds = {
    [1] = { label = 'Germination',     min = 0,  max = 9,  prop = 'bkr_prop_weed_01_small_01c' },
    [2] = { label = 'Seedling',        min = 10, max = 24, prop = 'bkr_prop_weed_01_small_01b' },
    [3] = { label = 'Vegetative',      min = 25, max = 44, prop = 'bkr_prop_weed_01_small_01a' },
    [4] = { label = 'Early Flowering', min = 45, max = 64, prop = 'bkr_prop_weed_med_01b' },
    [5] = { label = 'Mid Flowering',   min = 65, max = 79, prop = 'bkr_prop_weed_lrg_01a' },
    [6] = { label = 'Late Flowering',  min = 80, max = 94, prop = 'bkr_prop_weed_lrg_01b' },
    [7] = { label = 'Ripening',        min = 95, max = 99, prop = 'bkr_prop_weed_lrg_01b' },
}

QBWeed.StageLabels = {}
QBWeed.DefaultProps = {}
for stage, data in pairs(QBWeed.StageThresholds) do
    QBWeed.StageLabels[stage] = data.label
    QBWeed.DefaultProps[stage] = data.prop
end

QBWeed.Plants = {
    ogkush = {
        label = 'OGKush 2g',
        item = 'weed_ogkush',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
    amnesia = {
        label = 'Amnesia 1oz',
        item = 'weed_amnesia',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
    skunk = {
        label = 'Skunk 1oz',
        item = 'weed_skunk',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
    ak47 = {
        label = 'AK47 1oz',
        item = 'weed_ak47',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
    purplehaze = {
        label = 'Purple Haze 1oz',
        item = 'weed_purplehaze',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
    whitewidow = {
        label = 'White Widow 1oz',
        item = 'weed_whitewidow',
        stages = QBWeed.DefaultProps,
        highestStage = 7,
    },
}


-- HH v39 REAL STRAIN MAP
-- The breeding table below intentionally contains documented named cultivar crosses only.
-- Old invented/mash-up v23 strains are kept as legacy package compatibility so existing
-- inventory can still be processed or sold, but they are retired from new planting/breeding.

-- The original `skunk` resource key now represents Skunk #1 for documented lineage mapping,
-- while preserving its existing item name for player inventory compatibility.
if QBWeed.Plants and QBWeed.Plants.skunk then
    QBWeed.Plants.skunk.label = 'Skunk #1 1oz'
end
if QBWeed.ItemDefinitions and QBWeed.ItemDefinitions.weed_skunk then
    QBWeed.ItemDefinitions.weed_skunk.label = 'Skunk #1 1oz'
end
if QBWeed.ItemDefinitions and QBWeed.ItemDefinitions.weed_skunk_seed then
    QBWeed.ItemDefinitions.weed_skunk_seed.label = 'Skunk #1 Seed'
    QBWeed.ItemDefinitions.weed_skunk_seed.description = 'Cannabis seed for growing Skunk #1'
end

-- Documented parent lines made available from the grow-supply dealer.
-- Images reuse installed stock strain art so no missing-image NUI errors are introduced.
QBWeed.RealFoundationStrains = {
    afghani          = { label = 'Afghani',             price = 275, seedImage = 'weed_skunk_seed.png',      flowerImage = 'weed_skunk.png' },
    northernlights5  = { label = 'Northern Lights #5',  price = 400, seedImage = 'weed_whitewidow_seed.png', flowerImage = 'weed_whitewidow.png' },
    haze             = { label = 'Haze',                price = 325, seedImage = 'weed_amnesia_seed.png',    flowerImage = 'weed_amnesia.png' },
    amnesiahaze      = { label = 'Amnesia Haze',        price = 425, seedImage = 'weed_amnesia_seed.png',    flowerImage = 'weed_amnesia.png' },
    blueberry        = { label = 'Blueberry',           price = 425, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    f1durban         = { label = 'F1 Durban',           price = 500, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    granddaddypurple = { label = 'Granddaddy Purple',  price = 550, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    larryog          = { label = 'Larry OG',            price = 500, seedImage = 'weed_ogkush_seed.png',     flowerImage = 'weed_ogkush.png' },
    chemdawg         = { label = 'Chemdawg',            price = 525, seedImage = 'weed_ogkush_seed.png',     flowerImage = 'weed_ogkush.png' },
    thinmintgsc      = { label = 'Thin Mint GSC',       price = 600, seedImage = 'weed_whitewidow_seed.png', flowerImage = 'weed_whitewidow.png' },
    sunsetsherbet    = { label = 'Sunset Sherbet',      price = 600, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    gelato           = { label = 'Gelato',              price = 700, seedImage = 'weed_whitewidow_seed.png', flowerImage = 'weed_whitewidow.png' },
    zkittlez         = { label = 'Zkittlez',            price = 700, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    trianglekush     = { label = 'Triangle Kush',       price = 550, seedImage = 'weed_ogkush_seed.png',     flowerImage = 'weed_ogkush.png' },
    animalmints      = { label = 'Animal Mints',        price = 650, seedImage = 'weed_whitewidow_seed.png', flowerImage = 'weed_whitewidow.png' },
    tangie           = { label = 'Tangie',              price = 425, seedImage = 'weed_amnesia_seed.png',    flowerImage = 'weed_amnesia.png' },
    dosidos          = { label = 'Do-Si-Dos',           price = 625, seedImage = 'weed_whitewidow_seed.png', flowerImage = 'weed_whitewidow.png' },
    clementine       = { label = 'Clementine',          price = 450, seedImage = 'weed_amnesia_seed.png',    flowerImage = 'weed_amnesia.png' },
    bananaog         = { label = 'Banana OG',           price = 500, seedImage = 'weed_ogkush_seed.png',     flowerImage = 'weed_ogkush.png' },
    grapepie         = { label = 'Grape Pie',           price = 550, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
    lemonskunk       = { label = 'Lemon Skunk',         price = 375, seedImage = 'weed_skunk_seed.png',      flowerImage = 'weed_skunk.png' },
    supersilverhaze  = { label = 'Super Silver Haze',  price = 575, seedImage = 'weed_amnesia_seed.png',    flowerImage = 'weed_amnesia.png' },
    bubbakush        = { label = 'Bubba Kush',          price = 475, seedImage = 'weed_ogkush_seed.png',     flowerImage = 'weed_ogkush.png' },
    malawi           = { label = 'Malawi',              price = 475, seedImage = 'weed_purplehaze_seed.png', flowerImage = 'weed_purplehaze.png' },
}

local function HHDealerAlreadyCarries(itemName)
    local dealer = QBWeed.SeedDealer or {}
    for _, product in ipairs(dealer.Items or {}) do
        if tostring(product.name or ''):lower() == tostring(itemName or ''):lower() then
            return true
        end
    end
    return false
end

local function HHRegisterRealFoundationStrains()
    QBWeed.Plants = QBWeed.Plants or {}
    QBWeed.ItemDefinitions = QBWeed.ItemDefinitions or {}
    QBWeed.SeedDealer = QBWeed.SeedDealer or { Items = {} }
    QBWeed.SeedDealer.Items = QBWeed.SeedDealer.Items or {}

    for sort, strain in pairs(QBWeed.RealFoundationStrains or {}) do
        local seedItem = 'weed_' .. sort .. '_seed'
        local flowerItem = 'weed_' .. sort
        QBWeed.Plants[sort] = QBWeed.Plants[sort] or {
            label = strain.label .. ' 1oz',
            item = flowerItem,
            stages = QBWeed.DefaultProps,
            highestStage = 7,
            seedImage = strain.seedImage,
            flowerImage = strain.flowerImage,
            isFoundation = true,
        }

        QBWeed.ItemDefinitions[seedItem] = QBWeed.ItemDefinitions[seedItem] or {
            name = seedItem,
            label = strain.label .. ' Seed',
            weight = 10,
            type = 'item',
            image = strain.seedImage,
            unique = false,
            useable = true,
            shouldClose = true,
            combinable = nil,
            description = 'Cannabis seed for growing ' .. strain.label,
        }

        QBWeed.ItemDefinitions[flowerItem] = QBWeed.ItemDefinitions[flowerItem] or {
            name = flowerItem,
            label = strain.label .. ' 1oz',
            weight = 280,
            type = 'item',
            image = strain.flowerImage,
            unique = false,
            useable = false,
            shouldClose = true,
            combinable = nil,
            description = 'Harvested ' .. strain.label .. ' flower',
        }

        if not HHDealerAlreadyCarries(seedItem) then
            table.insert(QBWeed.SeedDealer.Items, {
                name = seedItem,
                label = strain.label .. ' Seed',
                price = strain.price or 350
            })
        end
    end
end

HHRegisterRealFoundationStrains()

QBWeed.HybridBreeding = {
    Enabled = true,
    NamedHybridSeeds = true,
    AllowHybridReCross = true,
    FallbackRawCrosses = false,
    NamedCrossesOnly = true,
    RegistrationPasses = 5,
    Separator = '_x_',
    LabelSeparator = ' x ',
    SeedWeight = 10,
    FlowerWeight = 280,
    SeedImageFallback = 'weed_ogkush_seed.png',
    FlowerImageFallback = 'weed_ogkush.png',
    Description = 'Documented cross-pollinated cannabis seed',
    NamedCrosses = {},
}

local function HHAddRealNamedCross(parentA, parentB, childSort, childLabel, seedImage, flowerImage, lineage)
    local crosses = QBWeed.HybridBreeding.NamedCrosses
    crosses[parentA] = crosses[parentA] or {}
    crosses[parentB] = crosses[parentB] or {}

    local entry = {
        sort = childSort,
        label = childLabel,
        seedImage = seedImage or 'weed_ogkush_seed.png',
        flowerImage = flowerImage or 'weed_ogkush.png',
        lineage = lineage or (parentA .. ' x ' .. parentB),
        verified = true,
    }

    crosses[parentA][parentB] = entry
    crosses[parentB][parentA] = entry
end

-- Classic/documented strain lines.
HHAddRealNamedCross('ak47',             'whitewidow',      'whiterussian',       'White Russian',          'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'AK-47 x White Widow')
HHAddRealNamedCross('amnesiahaze',      'ogkush',          'amnesiakush',        'Amnesia Kush',           'weed_amnesia_seed.png',    'weed_amnesia.png',    'Amnesia Haze x OG Kush')
HHAddRealNamedCross('skunk',            'afghani',         'superskunk',         'Super Skunk',            'weed_skunk_seed.png',      'weed_skunk.png',      'Skunk #1 x Afghani')
HHAddRealNamedCross('northernlights5',  'skunk',           'shivaskunk',         'Shiva Skunk',            'weed_skunk_seed.png',      'weed_skunk.png',      'Northern Lights #5 x Skunk #1')
HHAddRealNamedCross('blueberry',        'haze',            'bluedream',          'Blue Dream',             'weed_amnesia_seed.png',    'weed_amnesia.png',    'Blueberry x Haze')
HHAddRealNamedCross('blueberry',        'whitewidow',      'berrywhite',         'Berry White',            'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'Blueberry x White Widow')
HHAddRealNamedCross('purplehaze',       'malawi',          'purplehazemalawi',   'Purple Haze x Malawi',   'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Purple Haze #23 x Malawi Killer')

-- OG/Cookies/Diesel family.
HHAddRealNamedCross('ogkush',           'f1durban',        'gsc',                'GSC',                    'weed_ogkush_seed.png',     'weed_ogkush.png',     'OG Kush x F1 Durban')
HHAddRealNamedCross('granddaddypurple', 'f1durban',        'cherrypie',          'Cherry Pie',             'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Granddaddy Purple x F1 Durban')
HHAddRealNamedCross('larryog',          'granddaddypurple','purplepunch',        'Purple Punch',           'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Larry OG x Granddaddy Purple')
HHAddRealNamedCross('chemdawg',         'superskunk',      'sourdiesel',         'Sour Diesel',            'weed_ogkush_seed.png',     'weed_ogkush.png',     'Chemdawg x Super Skunk')
HHAddRealNamedCross('ogkush',           'sourdiesel',      'headband',           'Headband',               'weed_ogkush_seed.png',     'weed_ogkush.png',     'OG Kush x Sour Diesel')
HHAddRealNamedCross('gsc',              'chemdawg',        'gmocookies',         'GMO Cookies',            'weed_ogkush_seed.png',     'weed_ogkush.png',     'GSC x Chemdawg')
HHAddRealNamedCross('gsc',              'tangie',          'tropicanacookies',   'Tropicana Cookies',      'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'GSC x Tangie')

-- Dessert/new-school family.
HHAddRealNamedCross('thinmintgsc',     'sunsetsherbet',   'gelato33',           'Gelato #33',             'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'Thin Mint GSC x Sunset Sherbet')
HHAddRealNamedCross('zkittlez',         'gelato',          'runtz',              'Runtz',                  'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Zkittlez x Gelato')
HHAddRealNamedCross('trianglekush',     'animalmints',     'weddingcake',        'Wedding Cake',           'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'Triangle Kush x Animal Mints')
HHAddRealNamedCross('weddingcake',      'gelato33',        'icecreamcake',       'Ice Cream Cake',         'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'Wedding Cake x Gelato #33')
HHAddRealNamedCross('dosidos',          'purplepunch',     'slurricane',         'Slurricane',             'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Do-Si-Dos x Purple Punch')
HHAddRealNamedCross('clementine',       'purplepunch',     'mimosa',             'Mimosa',                 'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Clementine x Purple Punch')
HHAddRealNamedCross('bananaog',         'purplepunch',     'bananapunch',        'Banana Punch',           'weed_purplehaze_seed.png', 'weed_purplehaze.png', 'Banana OG x Purple Punch')
HHAddRealNamedCross('thinmintgsc',     'grapepie',        'lavacake',           'Lava Cake',              'weed_whitewidow_seed.png', 'weed_whitewidow.png', 'Thin Mint GSC x Grape Pie')
HHAddRealNamedCross('animalmints',      'bubbakush',       'kushmints',          'Kush Mints',             'weed_ogkush_seed.png',     'weed_ogkush.png',     'Animal Mints x Bubba Kush')
HHAddRealNamedCross('lemonskunk',       'supersilverhaze', 'superlemonhaze',    'Super Lemon Haze',       'weed_amnesia_seed.png',    'weed_amnesia.png',    'Lemon Skunk x Super Silver Haze')

QBWeed.RealNamedCrossCount = 24

-- Existing product from the retired v23 fictional-extension map can still be processed/sold.
-- These are not put in the breeding pool and their seeds cannot start new grows.
QBWeed.LegacyRetiredStrains = {
    ogskunk = 'OG Skunk',
    akogkush = 'AK-OG Kush',
    purpleogkush = 'Purple OG Kush',
    whiteog = 'White OG',
    russianog = 'Russian OG',
    whiteskunkog = 'White Skunk OG',
    whiteamnesiakush = 'White Amnesia Kush',
    purplewidowog = 'Purple Widow OG',
    ogskunk47 = 'OG Skunk 47',
    amnesiaakog = 'Amnesia AK OG',
    purpleakog = 'Purple AK OG',
    amnesiaskunkkush = 'Amnesia Skunk Kush',
    purpleogskunk = 'Purple OG Skunk',
    purpleamnesiakush = 'Purple Amnesia Kush',
    amnesiaskunk = 'Amnesia Skunk',
    amnesiaak47 = 'Amnesia AK-47',
    purpleamnesia = 'Purple Amnesia',
    whiteamnesia = 'White Amnesia',
    whiteamnesiaog = 'White Amnesia OG',
    amnesiarussian = 'Amnesia Russian',
    purplewidowamnesia = 'Purple Widow Amnesia',
    amnesiaogskunk = 'Amnesia OG Skunk',
    amnesiaskunk47 = 'Amnesia Skunk 47',
    purpleamnesia47 = 'Purple Amnesia 47',
    purpleamnesiaskunk = 'Purple Amnesia Skunk',
    skunk47 = 'Skunk 47',
    purpleskunk = 'Purple Skunk',
    whiteskunk = 'White Skunk',
    russianskunk = 'Russian Skunk',
    purplewidowskunk = 'Purple Widow Skunk',
    skunkakog = 'Skunk AK OG',
    purpleskunk47 = 'Purple Skunk 47',
    purpleak47 = 'Purple AK-47',
    whiteakog = 'White AK OG',
    whiteskunk47 = 'White Skunk 47',
    whiteamnesia47 = 'White Amnesia 47',
    purplerussian = 'Purple Russian',
    purplewidow = 'Purple Widow',
    purplewhiteog = 'Purple White OG',
    purplewhiteskunk = 'Purple White Skunk',
    purplewhiteamnesia = 'Purple White Amnesia',
    whiteamnesiaskunk = 'White Amnesia Skunk',
    whiterussianog = 'White Russian OG',
    purplerussianog = 'Purple Russian OG',
    purplewidowkush = 'Purple Widow Kush',
    purpleogskunk47 = 'Purple OG Skunk 47',
}

local function HHRegisterLegacyProcessingCompatibility()
    for sort, label in pairs(QBWeed.LegacyRetiredStrains or {}) do
        if not QBWeed.Plants[sort] then
            local flowerItem = 'weed_' .. sort
            local seedItem = flowerItem .. '_seed'
            QBWeed.Plants[sort] = {
                label = label .. ' 1oz',
                item = flowerItem,
                stages = QBWeed.DefaultProps,
                highestStage = 7,
                legacyOnly = true,
            }
            QBWeed.ItemDefinitions[seedItem] = QBWeed.ItemDefinitions[seedItem] or {
                name = seedItem,
                label = label .. ' Retired Seed',
                weight = 10,
                type = 'item',
                image = 'weed_ogkush_seed.png',
                unique = false,
                useable = false,
                shouldClose = true,
                combinable = nil,
                description = 'Retired legacy seed. Remaining flower can be processed, but this seed line is no longer plantable.',
            }
            QBWeed.ItemDefinitions[flowerItem] = QBWeed.ItemDefinitions[flowerItem] or {
                name = flowerItem,
                label = label .. ' 1oz',
                weight = 280,
                type = 'item',
                image = 'weed_ogkush.png',
                unique = false,
                useable = false,
                shouldClose = true,
                combinable = nil,
                description = 'Legacy flower retained for processing compatibility.',
            }
        end
    end
end

HHRegisterLegacyProcessingCompatibility()

QBWeed.BaseStrains = {
    'ogkush', 'amnesia', 'skunk', 'ak47', 'purplehaze', 'whitewidow',
    'afghani', 'northernlights5', 'haze', 'amnesiahaze', 'blueberry', 'f1durban',
    'granddaddypurple', 'larryog', 'chemdawg', 'thinmintgsc', 'sunsetsherbet',
    'gelato', 'zkittlez', 'trianglekush', 'animalmints', 'tangie', 'dosidos',
    'clementine', 'bananaog', 'grapepie', 'lemonskunk', 'supersilverhaze',
    'bubbakush', 'malawi'
}

-- Only documented parent paths and required real intermediate children are permitted to breed.
QBWeed.BreedingPool = {
    'ogkush', 'skunk', 'ak47', 'purplehaze', 'whitewidow',
    'afghani', 'northernlights5', 'haze', 'amnesiahaze', 'blueberry', 'f1durban',
    'granddaddypurple', 'larryog', 'chemdawg', 'thinmintgsc', 'sunsetsherbet',
    'gelato', 'zkittlez', 'trianglekush', 'animalmints', 'tangie', 'dosidos',
    'clementine', 'bananaog', 'grapepie', 'lemonskunk', 'supersilverhaze',
    'bubbakush', 'malawi',
    'superskunk', 'sourdiesel', 'gsc', 'purplepunch', 'gelato33', 'weddingcake'
}

local function HHPrettyStrainLabel(sort)
    local plant = QBWeed.Plants and QBWeed.Plants[sort]
    local label = plant and plant.label or tostring(sort or '')
    label = label:gsub('%s*2g$', '')
    label = label:gsub('purpleogkush', 'Purple OG Kush')
    label = label:gsub('whiterussian', 'White Russian')
    label = label:gsub('whiteamnesia', 'White Amnesia')
    label = label:gsub('purpleamnesia', 'Purple Amnesia')
    label = label:gsub('amnesiaak47', 'Amnesia AK-47')
    label = label:gsub('amnesiaskunk', 'Amnesia Skunk')
    label = label:gsub('amnesiakush', 'Amnesia Kush')
    label = label:gsub('purplewidow', 'Purple Widow')
    label = label:gsub('purpleak47', 'Purple AK-47')
    label = label:gsub('purpleskunk', 'Purple Skunk')
    label = label:gsub('whiteskunk', 'White Skunk')
    label = label:gsub('akogkush', 'AK-OG Kush')
    label = label:gsub('ogskunk', 'OG Skunk')
    label = label:gsub('skunk47', 'Skunk 47')
    label = label:gsub('whiteog', 'White OG')
    label = label:gsub('ogkush', 'OG Kush')
    label = label:gsub('purplehaze', 'Purple Haze')
    label = label:gsub('whitewidow', 'White Widow')
    label = label:gsub('_x_', ' x ')
    label = label:gsub('_', ' ')
    return label
end

local function HHGetNamedCross(motherSort, fatherSort)
    local hybrid = QBWeed.HybridBreeding or {}
    local crosses = hybrid.NamedCrosses or {}
    motherSort = tostring(motherSort or ''):lower()
    fatherSort = tostring(fatherSort or ''):lower()
    local row = crosses[motherSort]
    local entry = type(row) == 'table' and row[fatherSort] or nil
    if type(entry) ~= 'table' then return nil end
    local sort = tostring(entry.sort or ''):lower()
    if sort == '' then return nil end
    return entry
end

local function HHHybridSort(motherSort, fatherSort)
    motherSort = tostring(motherSort or ''):lower()
    fatherSort = tostring(fatherSort or ''):lower()
    if motherSort == '' or fatherSort == '' or motherSort == fatherSort then return nil end
    if not QBWeed.Plants[motherSort] or not QBWeed.Plants[fatherSort] then return nil end
    local hybrid = QBWeed.HybridBreeding or {}
    if hybrid.AllowHybridReCross ~= true then
        if QBWeed.Plants[motherSort].isHybrid or QBWeed.Plants[fatherSort].isHybrid then return nil end
    end
    local namedCross = HHGetNamedCross(motherSort, fatherSort)
    if namedCross then return tostring(namedCross.sort):lower() end
    if hybrid.FallbackRawCrosses == false or hybrid.NamedCrossesOnly == true then
        return nil
    end
    return motherSort .. (hybrid.Separator or '_x_') .. fatherSort
end

local function HHRegisterHybridPlants()
    local hybrid = QBWeed.HybridBreeding or {}
    if hybrid.Enabled == false or hybrid.NamedHybridSeeds == false then return end

    local baseStrains = QBWeed.BreedingPool or QBWeed.BaseStrains or {}
    local passes = tonumber(hybrid.RegistrationPasses) or 1
    if passes < 1 then passes = 1 end
    for _pass = 1, passes do
    for _, motherSort in ipairs(baseStrains) do
        for _, fatherSort in ipairs(baseStrains) do
            if motherSort ~= fatherSort and QBWeed.Plants[motherSort] and QBWeed.Plants[fatherSort] then
                local hybridSort = HHHybridSort(motherSort, fatherSort)
                if hybridSort and not QBWeed.Plants[hybridSort] then
                    local motherPlant = QBWeed.Plants[motherSort]
                    local fatherPlant = QBWeed.Plants[fatherSort]
                    local namedCross = HHGetNamedCross(motherSort, fatherSort)
                    local motherLabel = HHPrettyStrainLabel(motherSort)
                    local fatherLabel = HHPrettyStrainLabel(fatherSort)
                    local hybridLabel = (namedCross and namedCross.label) or (motherLabel .. (hybrid.LabelSeparator or ' x ') .. fatherLabel)
                    local flowerItem = 'weed_' .. hybridSort
                    local seedItem = 'weed_' .. hybridSort .. '_seed'

                    QBWeed.Plants[hybridSort] = {
                        label = hybridLabel .. ' 1oz',
                        item = flowerItem,
                        stages = QBWeed.DefaultProps,
                        highestStage = 7,
                        isHybrid = true,
                        mother = motherSort,
                        father = fatherSort,
                    }

                    QBWeed.ItemDefinitions[seedItem] = {
                        name = seedItem,
                        label = hybridLabel .. ' Seed',
                        weight = hybrid.SeedWeight or 10,
                        type = 'item',
                        image = (namedCross and namedCross.seedImage) or (motherPlant and motherPlant.seedImage) or hybrid.SeedImageFallback or 'weed_ogkush_seed.png',
                        unique = false,
                        useable = true,
                        shouldClose = true,
                        combinable = nil,
                        description = hybrid.Description or ('Hybrid seed: ' .. hybridLabel),
                    }

                    QBWeed.ItemDefinitions[flowerItem] = {
                        name = flowerItem,
                        label = hybridLabel .. ' 1oz',
                        weight = hybrid.FlowerWeight or 280,
                        type = 'item',
                        image = (namedCross and namedCross.flowerImage) or (motherPlant and motherPlant.flowerImage) or hybrid.FlowerImageFallback or 'weed_ogkush.png',
                        unique = false,
                        useable = false,
                        shouldClose = true,
                        combinable = nil,
                        description = 'Harvested hybrid flower: ' .. hybridLabel,
                    }
                end
            end
        end
    end
    end
end

HHRegisterHybridPlants()


-- HH v29: generate unprocessed, 1oz, and 1g package item definitions for every registered strain.
local function HHEnsurePackageItemDefinitions()
    local packaging = QBWeed.Packaging or {}
    local rawWeight = tonumber(packaging.RawWeight) or 280
    local ounceWeight = tonumber(packaging.OunceWeight) or 280
    local gramWeight = tonumber(packaging.GramWeight) or 10
    local rawSuffix = tostring(packaging.RawItemSuffix or '_unprocessed')
    local gramSuffix = tostring(packaging.GramItemSuffix or '_1g')
    local rawLabelSuffix = tostring(packaging.RawLabelSuffix or 'Unprocessed Weed')
    local ounceSuffix = tostring(packaging.OunceLabelSuffix or '1oz')
    local gramLabelSuffix = tostring(packaging.GramLabelSuffix or '1g')

    QBWeed.ItemDefinitions = QBWeed.ItemDefinitions or {}

    for sort, plant in pairs(QBWeed.Plants or {}) do
        local ounceItem = tostring(plant.item or ('weed_' .. tostring(sort))):lower()
        local labelBase = tostring(plant.label or sort):gsub('%s*2g$', ''):gsub('%s*1oz$', ''):gsub('%s*1g$', '')
        local image = (QBWeed.ItemDefinitions[ounceItem] and QBWeed.ItemDefinitions[ounceItem].image) or plant.flowerImage or (QBWeed.HybridBreeding and QBWeed.HybridBreeding.FlowerImageFallback) or 'weed_ogkush.png'

        plant.label = labelBase .. ' ' .. ounceSuffix
        plant.item = ounceItem

        QBWeed.ItemDefinitions[ounceItem] = QBWeed.ItemDefinitions[ounceItem] or {
            name = ounceItem,
            type = 'item',
            unique = false,
            useable = false,
            shouldClose = true,
            combinable = nil,
        }
        QBWeed.ItemDefinitions[ounceItem].name = ounceItem
        QBWeed.ItemDefinitions[ounceItem].label = labelBase .. ' ' .. ounceSuffix
        QBWeed.ItemDefinitions[ounceItem].weight = ounceWeight
        QBWeed.ItemDefinitions[ounceItem].type = 'item'
        QBWeed.ItemDefinitions[ounceItem].image = image
        QBWeed.ItemDefinitions[ounceItem].unique = false
        QBWeed.ItemDefinitions[ounceItem].useable = false
        QBWeed.ItemDefinitions[ounceItem].shouldClose = true
        QBWeed.ItemDefinitions[ounceItem].combinable = nil
        QBWeed.ItemDefinitions[ounceItem].description = 'Processed ' .. labelBase .. ' flower packaged as a 1 ounce bag'

        local rawItem = ounceItem .. rawSuffix
        QBWeed.ItemDefinitions[rawItem] = {
            name = rawItem,
            label = labelBase .. ' ' .. rawLabelSuffix,
            weight = rawWeight,
            type = 'item',
            image = image,
            unique = false,
            useable = false,
            shouldClose = true,
            combinable = nil,
            description = 'Fresh unprocessed ' .. labelBase .. ' flower ready for lab processing',
        }

        local gramItem = ounceItem .. gramSuffix
        QBWeed.ItemDefinitions[gramItem] = {
            name = gramItem,
            label = labelBase .. ' ' .. gramLabelSuffix,
            weight = gramWeight,
            type = 'item',
            image = image,
            unique = false,
            useable = false,
            shouldClose = true,
            combinable = nil,
            description = 'Processed ' .. labelBase .. ' flower packaged as a 1 gram bag',
        }
    end

    local press = QBWeed.ExtractionPress or {}
    local waxItem = tostring(press.OutputItem or 'weed_wax'):lower()
    QBWeed.ItemDefinitions[waxItem] = QBWeed.ItemDefinitions[waxItem] or {
        name = waxItem,
        label = 'Cannabis Wax',
        weight = 20,
        type = 'item',
        image = 'weed_ogkush.png',
        unique = false,
        useable = false,
        shouldClose = true,
        combinable = nil,
        description = 'Pressed cannabis wax made from flower bags',
    }
end

HHEnsurePackageItemDefinitions()

-- HH split note: qb-weed lab processing/press/rolling/exit are disabled in this build.
-- hallowed_hills owns the weed lab stations and bucketed exit. qb-weed still owns growing/harvest.
