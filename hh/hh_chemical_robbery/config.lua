Config = {}

-- Robbery Locations Configuration
Config.RobberyLocations = {
    -- Pharmacy (Sudafed)
    {
        id = "pharmacy_store",
        coords = vector4(110.9486, 5.4045, 67.7733, 86.8455),
        pedModel = "a_m_m_hillbilly_01",
        pedHeading = 86.8455,
        itemName = "lsd_precursor",
        itemNameLabel = "LSD Lab Supplies",
        jobRequired = "pharmacist",
        insuranceJob = "pharmacist",
    },
    -- Chemicals Store (Acetone)
    {
        id = "chemicals_store", 
        coords = vector4(2734.5994, 3463.0828, 55.6958, 338.7265),
        pedModel = "a_m_m_hillbilly_01",
        pedHeading = 338.7265,
        itemName = "acetone",
        itemNameLabel = "Acetone",
        jobRequired = "chemicals_assistant",
        insuranceJob = "chemicals_assistant",
    }
}

-- Unified Interaction Locations Configuration
Config.InteractionLocations = {
    -- Pharmacy Location (Unified Menu)
    {
        id = "pharmacy_unified",
        coords = vector4(108.8040, 6.4893, 67.7733, 173.2345),
        jobRequired = "pharmacist",
        locationType = "pharmacy",
        locationName = "Pharmacy",
        orderPriceMultiplier = 10,
        shopPurchasePrice = 50,
    },
    -- Chemicals Location (Unified Menu)
    {
        id = "chemicals_unified",
        coords = vector4(2738.4387, 3461.6113, 55.6955, 319.1920),
        jobRequired = "chemicals_assistant",
        locationType = "chemicals",
        locationName = "Chemicals Store",
        orderPriceMultiplier = 10,
        shopPurchasePrice = 50,
    }

}

-- Products available through each business.
-- LSD supplies are product-based now: robbed / customer-ordered from the pharmacy, not gathered in the field.
-- Cutting Agent and Pill Binding Agent were intentionally removed from this robbery/order system.
Config.ProductCatalog = {
    pharmacy = {
        { name = "sudafed", label = "Sudafed" },
        { name = "lsd_precursor", label = "LSD Lab Supplies" }
    },
    chemicals = {
        { name = "acetone", label = "Acetone" },
        { name = "phosphoric_acid", label = "Phosphoric Acid" }
    }
}

-- Optional trash search for small LSD supply finds.
-- This keeps LSD supplies product-based without needing a gather zone in hallowed_hills.
Config.TrashSearch = {
    enabled = true,
    itemName = "lsd_precursor",
    itemLabel = "LSD Lab Supplies",
    chance = 12, -- percent chance per search
    minAmount = 1,
    maxAmount = 1,
    cooldownSeconds = 180,
    searchTimeMs = 6500,
    requireQbTarget = false,
    models = {
        `prop_bin_01a`,
        `prop_bin_02a`,
        `prop_bin_03a`,
        `prop_bin_04a`,
        `prop_bin_05a`,
        `prop_bin_06a`,
        `prop_bin_07a`,
        `prop_bin_07b`,
        `prop_bin_07c`,
        `prop_bin_07d`,
        `prop_bin_08a`,
        `prop_bin_08open`,
        `prop_bin_09a`,
        `prop_bin_10a`,
        `prop_bin_10b`,
        `prop_bin_11a`,
        `prop_bin_11b`,
        `prop_bin_12a`,
        `prop_bin_13a`,
        `prop_bin_14a`,
        `prop_dumpster_01a`,
        `prop_dumpster_02a`,
        `prop_dumpster_02b`,
        `prop_dumpster_3a`,
        `prop_dumpster_4a`,
        `prop_dumpster_4b`
    }
}

-- Robbery Settings
Config.RobberySettings = {
    robberyTime = 1,
    minCashReward = 1000,
    maxCashReward = 5000,
    alertCops = true,
    alertRadius = 100.0,
    alertChance = 100,
    cooldownTime = 600,
    requireWeapon = true,
}

-- Order Settings
Config.OrderSettings = {
    insuranceTime = 900,
    maxCustomQuantity = 5000,
    shopPurchasePricePerUnit = 10,
    orderOptions = {
        { quantity = 10, price = 300, label = "Buy Stock (10 units)" },
        { quantity = 50, price = 1500, label = "Buy Stock (50 units)" },
        { quantity = 100, price = 3000, label = "Buy Stock (100 units)" },
        { quantity = 500, price = 15000, label = "Buy Stock (500 units)" },
        { quantity = 1000, price = 30000, label = "Buy Stock (1000 units)" }
    }
}

-- Job Configuration
Config.Jobs = {
    ["pharmacist"] = { label = "Pharmacist", required = true },
    ["chemicals_assistant"] = { label = "Chemicals Assistant", required = true }
}

-- Police Alert Settings
Config.PoliceAlert = {
    dispatchCode = "10-31",
    dispatchMessage = "Robbery in progress",
    requiredUnits = 2,
    alertTime = 30
}

-- Progress Bar Settings
Config.ProgressBars = {
    robbery = {
        duration = 1000,
        label = "Robbing Store...",
        useWhileDead = false,
        canCancel = true,
        disable = { car = true, move = true, combat = true },
        anim = { dict = "anim@amb@business@bgen@bgen_no_work@", clip = "idle_gen_male" }
    }
}

-- Supply Run Settings
Config.SupplyRuns = {
    vehicleModel = "burrito",
    payAmount = 20000, -- Amount to pay the driver for picking up stock
    pharmacy_unified = {
        spawnCoords = vector4(100.0758, -9.5371, 67.9002, 249.8842),
        pickupCoords = vector3(-114.77, -2404.99, 6.0),
        dropoffCoords = vector3(100.0758, -9.5371, 67.9002),
    },
    chemicals_unified = {
        spawnCoords = vector4(2729.0, 3461.0, 56.0, 247.96),
        pickupCoords = vector3(3606.88, 3724.78, 28.69),
        dropoffCoords = vector3(2729.0, 3461.0, 56.0),
    }
}
