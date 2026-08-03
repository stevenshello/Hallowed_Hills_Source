-- Hallowed Hills Configuration
-- Resource Gathering Configuration
Config = Config or {}
Config.DebugZones = false

-- XP Configuration (defaults inspired by ANZUS talent tree behavior)
Config.XP = {
    Enabled = true,
    AwardTiming = "click",
    Player = {
        tree = "global",
        amountMultiplier = 1.0
    },
    IllegalKeywords = {
        "cocaine", "coke", "heroin", "heroine", "meth", "weed", "marijuana", "mash",
        "uranium", "lsd", "moonshine", "blooddiamond", "fentanyl", "brick", "crack", "xtc"
    },
    Gathering = {
        activityTree = "civilian",
        defaultTree = "civilian",
        illegalTree = "illegal",
        mining = 1,
        farming = 1
    },
    Processing = {
        activityTree = "civilian",
        default = { tree = "civilian", amount = 15 },
        types = {
            heroin = { tree = "illegal", amount = 25 },
            meth = { tree = "illegal", amount = 28 },
            crack = { tree = "illegal", amount = 28 },
            xtc = { tree = "illegal", amount = 28 },
            fentanyl = { tree = "illegal", amount = 35 },
            marijuana = { tree = "illegal", amount = 25 },
            lsd = { tree = "illegal", amount = 25 },
            cocaine = { tree = "illegal", amount = 30 },
            blooddiamond = { tree = "illegal", amount = 35 },
            moonshine = { tree = "illegal", amount = 40 },
            uranium = { tree = "illegal", amount = 40 },
            earth = { tree = "civilian", amount = 17 },
            steel = { tree = "civilian", amount = 20 }
        }
    }
}

Config.CartelControl = {
    Enabled = true,
    ZoneId = "drug_yard",
    BaseBankFee = 0,
    ProductTaxPercent = 0.15,
    TrackingDurationSeconds = 600,
    TaxCashPerUnit = {
        processed_cocaine = 35,
        heroin_processed = 35,
        marijuana = 25,
        weed_brick = 140,
        lsd = 50,
        moonshine = 35,
        meth_baggy = 60,
        crack_baggy = 15,
        cokebaggy = 25,
        fentanyl_dose = 45,
        heroine_baggy = 45,
        heroine_brick = 120,
        coke_brick = 140,
        meth_brick_70p = 180,
        fentanyl_brick = 160
    }
}

Config.ProcessingCancelDistance = 35.0

-- Hide map blips for illegal/drug gathering and processing locations.
Config.HideIllegalLocationBlips = true

-- Resource Gathering Zones
Config.GatherZones = {
    {
        name = "ruby_1",
        blipCoords = vector3(2832.0979, 2676.1147, 38.3861),
        interactCoords = {
            vector3(2832.0979, 2676.1147, 38.3861),
            vector3(2831.4900, 2659.3428, 39.0497),
            vector3(2831.0095, 2648.3845, 39.5575)
        },
        radius = 30.0,
        resource = "ruby_unprocessed",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "cocaine_1",
        blipCoords = vector3(-2392.5605, 2520.1655, 3.1392),
        interactCoords = {
            vector3(-2392.5605, 2520.1655, 3.1392),
            vector3(-2375.6968, 2493.3276, 2.7532),
            vector3(-2361.7659, 2494.0344, 2.2511),
            vector3(-2322.0879, 2508.9819, 2.9657),
            vector3(-2316.6018, 2499.7507, 2.9403),
            vector3(-2315.6243, 2496.6775, 2.9358)
        },
        radius = 20.0,
        resource = "cocaine_unprocessed",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "heroin_1",
        blipCoords = vector3(5324.6069, -5226.9761, 32.3950),
        interactCoords = {
            vector3(5324.6069, -5226.9761, 32.3950),
            vector3(5315.5576, -5218.8560, 32.2261),
            vector3(5307.2432, -5210.1562, 32.0088),
            vector3(5308.4268, -5207.9883, 31.9976),
            vector3(5314.0640, -5213.1729, 32.1773),
            vector3(5321.8696, -5220.8726, 32.2449)
        },
        radius = 20.0,
        resource = "heroin_unprocessed",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "crack_1",
        blipCoords = vector3(905.9526, -2494.8230, 28.4388),
        interactCoords = {
            vector3(905.9526, -2494.8230, 28.4388),
            vector3(892.2086, -2506.5962, 28.4180),
            vector3(880.6924, -2511.5251, 28.3021)
        },
        radius = 20.0,
        resource = "cutting_agent",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "fentanyl_1",
        blipCoords = vector3(2433.3721, 4968.5854, 42.3476),
        interactCoords = {
            vector3(2433.3721, 4968.5854, 42.3476),
            vector3(2422.1260, 4971.1548, 42.3475),
            vector3(2418.4849, 4981.3071, 45.8102)
        },
        radius = 20.0,
        resource = "pill_binding_agent",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "marijuana_1",
        blipCoords = vector3(2286.8411, 4772.7168, 38.8114),
        interactCoords = {
            vector3(2286.8411, 4772.7168, 38.8114),
            vector3(2284.3279, 4764.0688, 38.7952),
            vector3(2290.9922, 4764.9478, 38.6290),
            vector3(2288.4873, 4756.4858, 38.5990)
        },
        radius = 20.0,
        resource = "cannabis0",
        amount = 1,
        gatherTime = 600000, -- 10 minutes
        requirePlanting = true,
        plantingSeeds = {
            "weed_seeds"
        },
        plantingFertilizer = nil,
        plantingFertilizerCount = 0,
        -- 1 seed -> 1 plant -> 1 full harvest roll
        plantYield = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "lsd_1",
        blipCoords = vector3(-1091.6537, 4933.0688, 214.7269),
        interactCoords = {
            vector3(-1091.6537, 4933.0688, 214.7269),
            vector3(-1073.7926, 4923.4473, 213.2614)
        },
        radius = 20.0,
        resource = "mushrooms",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "cotton_1",
        blipCoords = vector3(-1247.8750, 2727.0374, 9.0887),
        interactCoords = { vector3(-1247.8750, 2727.0374, 9.0887) },
        radius = 30.0,
        resource = "cotton",
        amount = 3,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "mash_farm",
        blipCoords = vector3(-1693.1423, 2311.3269, 65.5263),
        interactCoords = {
            vector3(-1693.1423, 2311.3269, 65.5263),
            vector3(-1705.0747, 2315.5120, 67.2580),
            vector3(-1722.1266, 2321.8169, 67.5999),
            vector3(-1734.2849, 2325.8645, 67.4173),
            vector3(-1743.2499, 2328.9688, 66.9132),
            vector3(-1752.7384, 2333.0454, 65.4767)
        },
        radius = 30.0,
        resource = "mash",
        amount = 1,
        requiredTool = nil,
        miningLevel = 0,
        farmingLevel = 30,
        requiredTalent = "illegal.mash_gathering",
        requiredTalentLevel = 1
    },
    {
        name = "uranium_1",
        blipCoords = vector3(3639.5459, 3748.2637, -17.2713),
        interactCoords = { vector3(3639.5459, 3748.2637, -17.2713) },
        radius = 30.0,
        resource = "uranium_unprocessed",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 15,
        farmingLevel = 0
    },
    {
        name = "oil_field_1",
        blipCoords = vector3(693.3194, 2884.7644, 50.1320),
        interactCoords = { vector3(693.3194, 2884.7644, 50.1320) },
        radius = 75.0,
        resource = "oil_unprocessed",
        amount = 2,
        requiredTool = "weapon_pickaxe",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "steel_1",
        blipCoords = vector3(1122.0258, 2181.3447, 46.3948),
        interactCoords = { vector3(1122.0258, 2181.3447, 46.3948) },
        radius = 30.0,
        resource = "steel_unprocessed",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 10,
        farmingLevel = 0
    },
    {
        name = "ironmarker",
        blipCoords = vector3(386.0133, 2876.5852, 45.0209),
        interactCoords = { vector3(386.0133, 2876.5852, 45.0209) },
        radius = 30.0,
        resource = "iron_ore",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "blood_mine",
        blipCoords = vector3(2797.0410, 2568.0076, 45.6341),
        interactCoords = {
            vector3(2797.0410, 2568.0076, 45.6341),
            vector3(2776.5923, 2541.9421, 47.9244),
            vector3(2785.4023, 2541.8345, 47.9783)
        },
        radius = 30.0,
        resource = "unprocessed_diamond",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 20,
        farmingLevel = 0
    },
    {
        name = "coal_1",
        blipCoords = vector3(2802.7185, 2733.5837, 39.9545),
        interactCoords = { vector3(2802.7185, 2733.5837, 39.9545) },
        radius = 30.0,
        resource = "coal_ore",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "earth_1",
        blipCoords = vector3(385.3044, 2896.0244, 43.8066),
        interactCoords = { vector3(385.3044, 2896.0244, 43.8066) },
        radius = 30.0,
        resource = "earth_unprocessed",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 5,
        farmingLevel = 0
    },
    {
        name = "sulfur_1",
        blipCoords = vector3(336.9519, 2895.8320, 43.5292),
        interactCoords = { vector3(336.9519, 2895.8320, 43.5292) },
        radius = 30.0,
        resource = "sulfur",
        amount = 1,
        requiredTool = "weapon_pickaxe",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "lumber_1",
        blipCoords = vector3(-749.5399, 5276.3711, 85.6806),
        interactCoords = {
            vector3(-749.5399, 5276.3711, 85.6806),
            vector3(-756.2411, 5278.8169, 85.6383),
            vector3(-759.7059, 5283.4897, 85.0880),
            vector3(-743.9667, 5303.6528, 75.2063),
            vector3(-740.1978, 5295.9189, 75.6352),
            vector3(-733.5010, 5293.6104, 75.7136)
        },
        radius = 50.0,
        resource = "timber",
        amount = 1,
        requiredTool = "weapon_hatchet",
        miningLevel = 0,
        farmingLevel = 0
    },
    {
        name = "rubber_1",
        blipCoords = vector3(-488.1230, -1741.1969, 18.5989),
        interactCoords = { vector3(-488.1230, -1741.1969, 18.5989) },
        radius = 30.0,
        resource = "rubber_unprocessed",
        amount = 1,
        requiredTool = "weapon_hatchet",
        miningLevel = 0,
        farmingLevel = 0
    }
}

-- Processing Configuration
Config.Processing = {
    meth = {
        yield = 10,
        initialPurity = {4, 8, 12},
        processedMethUpgradeExtraPurity = 4,
        methSpeedUpgradeReduce = 5,
        requiredIngredients = {{"drugs", 2}}
    },
    weed = {
        yield = 10,
        yieldUpgradeBonus = 2,
        yieldIncreaseAtWaterPercent = 90,
        initialQuality = {1, 4, 7},
        qualityUpgradeBonus = 4,
        growTime = 600,
        growTimeUpgradeDecrease = 60,
        waterDecreaseRate = 5,
        waterDecreaseRateUpgradeBonus = 1,
        yieldDecreaseFromWaterBelowAmount = 50,
        lightBreakChance = 10,
        requiredIngredients = {{"weed_seeds", 1}}
    }
}

-- Gang System Configuration
Config.GangSystem = {
    xpGainFormula = "(_this#0)*500",
    perkPointsPerLevel = 1,
    perkPointsBonus = 5,
    perkPointsBonusCondition = "((_this#0) % 10) isEqualTo 0",
    processingUpgradeReduce = 0.95
}

-- Seed Shop Configuration
Config.SeedShop = {
    {name = "weed_seeds", label = "Weed Seeds", price = 50, description = "High quality cannabis seeds for growing"},
    {name = "fertilizer", label = "Fertilizer", price = 25, description = "Nutrient-rich fertilizer for plant growth"},
    {name = "water_bottle", label = "Water Bottle", price = 10, description = "Clean water for your plants"}
}

-- Item Configuration
Config.Items = {
    ["ruby_unprocessed"] = { label = "Unprocessed Ruby", weight = 100 },
    ["cocaine_unprocessed"] = { label = "Unprocessed Cocaine", weight = 100 },
    ["heroin_unprocessed"] = { label = "Unprocessed Heroin", weight = 100 },
    ["cannabis0"] = { label = "Raw Cannabis", weight = 100 },
    ["mash"] = { label = "Mash", weight = 100 },
    ["uranium_unprocessed"] = { label = "Unprocessed Uranium", weight = 100 },
    ["oil_unprocessed"] = { label = "Unprocessed Oil", weight = 100 },
    ["naturalgas_unprocessed"] = { label = "Unprocessed Natural Gas", weight = 100 },
    ["steel_unprocessed"] = { label = "Unprocessed Steel", weight = 100 },
    ["iron_ore"] = { label = "Iron Ore", weight = 100 },
    ["unprocessed_diamond"] = { label = "Unprocessed Diamond", weight = 100 },
    ["coal_ore"] = { label = "Coal Ore", weight = 100 },
    ["earth_unprocessed"] = { label = "Unprocessed Earth", weight = 100 },
    ["sulfur"] = { label = "Sulfur", weight = 100 },
    ["timber"] = { label = "Timber", weight = 100 },
    ["rubber_unprocessed"] = { label = "Unprocessed Rubber", weight = 100 },
    ["empty_water_bottle"] = { label = "Empty Water Bottle", weight = 100 },
    ["weapon_pickaxe"] = { label = "Pickaxe", weight = 1000 },
    ["weapon_hatchet"] = { label = "Axe", weight = 1000 },
    ["weed_seeds"] = { label = "Weed Seeds", weight = 100 },
    ["fertilizer"] = { label = "Fertilizer", weight = 100 },
    ["water_bottle"] = { label = "Water Bottle", weight = 100 },
    ["processed_cocaine"] = { label = "Processed Cocaine", weight = 100 },
    ["heroin_processed"] = { label = "Processed Heroin", weight = 100 },
    ["marijuana"] = { label = "Processed Marijuana", weight = 100 },
    ["weed_brick"] = { label = "Weed Brick", weight = 4000 },
    ["joint"] = { label = "Joint", weight = 1000 },
    ["hh_wax"] = { label = "Cannabis Wax", weight = 100 },
    ["meth_brick_35p"] = { label = "Meth Brick Half", weight = 100 },
    ["meth_brick_70p"] = { label = "Meth Brick", weight = 100 },
    ["coke_brick_half"] = { label = "Coke Brick Half", weight = 100 },
    ["coke_brick"] = { label = "Coke Brick", weight = 100 },
    ["heroine_brick_half"] = { label = "Heroin Brick Half", weight = 100 },
    ["heroine_brick"] = { label = "Heroin Brick", weight = 100 },
    ["crack_brick_half"] = { label = "Crack Brick Half", weight = 100 },
    ["crack_brick"] = { label = "Crack Brick", weight = 100 },
    ["fentanyl_brick_half"] = { label = "Fentanyl Brick Half", weight = 100 },
    ["fentanyl_brick"] = { label = "Fentanyl Brick", weight = 100 },
    ["cutting_agent"] = { label = "Cutting Agent", weight = 100 },
    ["pill_binding_agent"] = { label = "Pill Binding Agent", weight = 100 },
    ["crack_unprocessed"] = { label = "Unprocessed Crack Base", weight = 100 },
    ["fentanyl_unprocessed"] = { label = "Unprocessed Fentanyl", weight = 100 },
    ["xtcbaggy"] = { label = "XTC Baggy", weight = 100 },
    ["meth_baggy"] = { label = "Meth Baggy", weight = 100 },
    ["cokebaggy"] = { label = "Coke Baggy", weight = 100 },
    ["crack_baggy"] = { label = "Crack Baggy", weight = 100 },
    ["lsd"] = { label = "Processed LSD", weight = 100 },
    ["moonshine"] = { label = "Moonshine", weight = 100 },
    ["oil_processed"] = { label = "Processed Oil", weight = 100 },
    ["naturalgas_processed"] = { label = "Processed Natural Gas", weight = 100 },
    ["iron"] = { label = "Processed Iron", weight = 100 },
    ["steelp"] = { label = "Processed Steel", weight = 100 },
    ["metal"] = { label = "Metal", weight = 100 },
    ["nplate"] = { label = "Metal Plate", weight = 100 },
    ["coal"] = { label = "Processed Coal", weight = 100 },
    ["diamond"] = { label = "Processed Diamond", weight = 100 },
    ["pbdiamond"] = { label = "Processed Blood Diamond", weight = 100 },
    ["rubyc"] = { label = "Processed Ruby", weight = 100 },
    ["uranium"] = { label = "Processed Uranium", weight = 100 },
    ["rubber"] = { label = "Processed Rubber", weight = 100 },
    ["earthp"] = { label = "Processed Earth", weight = 100 },
    ["cotton"] = { label = "Raw Cotton", weight = 100 },
    ["cloth"] = { label = "Cotton Cloth", weight = 100 },
    
}

-- Drug item pools (syncs with qb-core shared items when available)
local function HHPrettyLabelFromKey(itemKey)
    local cleaned = tostring(itemKey or "")
    cleaned = cleaned:gsub("^weed_brick_", "")
    cleaned = cleaned:gsub("^weed_", "")
    cleaned = cleaned:gsub("^joint_", "")
    cleaned = cleaned:gsub("_strain$", " strain")
    cleaned = cleaned:gsub("_seed$", " seed")

    local words = {}
    for part in cleaned:gmatch("[^_]+") do
        words[#words + 1] = part:sub(1, 1):upper() .. part:sub(2)
    end
    return table.concat(words, " ")
end

local function HHGetQbSharedItems()
    if type(GetResourceState) ~= "function" then
        return nil
    end

    local state = GetResourceState("qb-core")
    if state ~= "started" and state ~= "starting" then
        return nil
    end

    local ok, qb = pcall(function()
        return exports["qb-core"]:GetCoreObject()
    end)
    if not ok or type(qb) ~= "table" or type(qb.Shared) ~= "table" or type(qb.Shared.Items) ~= "table" then
        return nil
    end

    return qb.Shared.Items
end

local function HHMergeWeedItemsFromShared()
    local sharedItems = HHGetQbSharedItems()
    if type(sharedItems) ~= "table" then
        return
    end

    for itemName, itemData in pairs(sharedItems) do
        local key = tostring(itemName or "")
        if key:sub(1, 5) == "weed_" or key:sub(1, 6) == "joint_" then
            if not Config.Items[key] then
                local label = ""
                local weight = 100
                if type(itemData) == "table" then
                    label = tostring(itemData.label or "")
                    weight = tonumber(itemData.weight) or 100
                end
                if label == "" then
                    label = HHPrettyLabelFromKey(key)
                end
                Config.Items[key] = {
                    label = label,
                    weight = weight
                }
            end
        end
    end
end

local function buildAdvancedWeedStrainPool()
    local out = {}
    local seen = {}
    for itemName, _ in pairs(Config.Items or {}) do
        local key = tostring(itemName or "")
        if key:sub(1, 11) == "weed_brick_" then
            local mixedKey = "weed_" .. key:sub(12)
            if mixedKey ~= "weed_" and not seen[mixedKey] then
                seen[mixedKey] = true
                out[#out + 1] = mixedKey
            end
        end
    end
    table.sort(out)
    return out
end

local function buildPlantingSeedPool()
    local out = {}
    local seen = {}

    for itemName, _ in pairs(Config.Items or {}) do
        local key = tostring(itemName or "")
        if key:sub(1, 5) == "weed_" and key:sub(-5) == "_seed" then
            if not seen[key] then
                seen[key] = true
                out[#out + 1] = key
            end
        end
    end

    if not seen["weed_seeds"] then
        out[#out + 1] = "weed_seeds"
    end

    table.sort(out)
    return out
end

HHMergeWeedItemsFromShared()

local BaseWeedStrains = {
    "weed_whitewidow", "weed_skunk", "weed_purplehaze", "weed_ogkush",
    "weed_amnesia", "weed_ak47", "weed_hybrid", "weed_og", "weed_sour"
}

local function buildVirtualMetadataStrainPool()
    local out = {}
    local seen = {}

    local function push(value)
        local key = tostring(value or ""):lower()
        if key == "" then
            return
        end
        key = key:gsub("[^%w_]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")
        if key == "" then
            return
        end
        if key:sub(1, 5) ~= "weed_" then
            key = "weed_" .. key
        end
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = key
        end
    end

    for _, strainKey in ipairs(BaseWeedStrains) do
        push(strainKey)
    end

    local familyPrefixes = {
        "amber", "arctic", "atomic", "azure",
        "blue", "cobalt", "cosmic", "crimson",
        "emerald", "frost", "golden", "hallowed",
        "lunar", "mystic", "neon", "royal"
    }
    local familySuffixes = {
        "ak", "amnesia", "blaze", "dream",
        "diesel", "fire", "frost", "ghost",
        "haze", "kush", "nova", "orchid",
        "pulse", "skunk", "storm", "thunder"
    }

    for _, prefix in ipairs(familyPrefixes) do
        for _, suffix in ipairs(familySuffixes) do
            push(("weed_%s_%s"):format(prefix, suffix))
        end
    end

    table.sort(out)
    return out
end

local function mergeUniqueStrainPools(...)
    local out = {}
    local seen = {}
    local pools = { ... }
    for _, pool in ipairs(pools) do
        if type(pool) == "table" then
            for _, entry in ipairs(pool) do
                local key = tostring(entry or ""):lower()
                if key ~= "" and not seen[key] then
                    seen[key] = true
                    out[#out + 1] = key
                end
            end
        end
    end
    return out
end

local WeedBrickStrainPool = buildAdvancedWeedStrainPool()
local VirtualMetadataStrainPool = buildVirtualMetadataStrainPool()
local ProcessedWeedStrainPool = mergeUniqueStrainPools(WeedBrickStrainPool, VirtualMetadataStrainPool, BaseWeedStrains)
local HarvestWeedStrains = {}
for _, processedName in ipairs(ProcessedWeedStrainPool) do
    HarvestWeedStrains[#HarvestWeedStrains + 1] = ("%s_strain"):format(processedName)
end

local PlantingSeedPool = buildPlantingSeedPool()

Config.DrugItems = {
    -- Harvest-only strain items (output from grow/harvest flow)
    HarvestWeedStrains = HarvestWeedStrains,
    -- Accept legacy cannabis0 plus harvested strain items at processing.
    HarvestProcessInputs = {},
    -- Processed strains sourced from shared item catalog
    ProcessedWeedStrains = ProcessedWeedStrainPool,
    -- Mixing input pool
    WeedMixPool = ProcessedWeedStrainPool,
    -- Advanced mixed strain-name pool (item keys are weed_*)
    WeedBrickStrains = WeedBrickStrainPool,
    -- Brick press input strains (advanced mixed pool fallback to processed pool)
    WeedBrickInputStrains = (#WeedBrickStrainPool > 0) and WeedBrickStrainPool or ProcessedWeedStrainPool,
    -- Dynamic planting seeds sourced from shared item catalog
    PlantingSeeds = PlantingSeedPool,
    -- Full strain catalog
    WeedStrains = {}
}

local function HHAppendUnique(list, seen, value)
    local key = tostring(value or "")
    if key == "" or seen[key] then
        return
    end
    seen[key] = true
    list[#list + 1] = key
end

local weedSeen = {}
for _, itemName in ipairs(Config.DrugItems.ProcessedWeedStrains) do
    HHAppendUnique(Config.DrugItems.WeedStrains, weedSeen, itemName)
end
for _, itemName in ipairs(Config.DrugItems.WeedBrickStrains) do
    HHAppendUnique(Config.DrugItems.WeedStrains, weedSeen, itemName)
end
for _, itemName in ipairs(Config.DrugItems.HarvestWeedStrains) do
    Config.DrugItems.HarvestProcessInputs[#Config.DrugItems.HarvestProcessInputs + 1] = itemName
end
Config.DrugItems.HarvestProcessInputs[#Config.DrugItems.HarvestProcessInputs + 1] = "cannabis0"

for _, zone in ipairs(Config.GatherZones or {}) do
    if type(zone) == "table" and tostring(zone.resource or "") == "cannabis0" then
        zone.plantingSeeds = Config.DrugItems.PlantingSeeds
    end
end

Config.DrugItems.ProcessedToHarvest = {}
Config.DrugItems.HarvestToProcessed = {}
for _, processedName in ipairs(Config.DrugItems.ProcessedWeedStrains) do
    local harvestName = ("%s_strain"):format(processedName)
    Config.DrugItems.ProcessedToHarvest[processedName] = harvestName
    Config.DrugItems.HarvestToProcessed[harvestName] = processedName
end

Config.DrugSettings = {
    Weed = {
        MixInputCount = 2,
        -- Realistic weed mass conversion: 1 processed unit ~= 2g, 1 ounce brick = 28g => 14 units
        BrickHybridCount = 16,
        BrickInputCount = 16,
        ProcessYieldPublicMin = 10,
        ProcessYieldPublicMax = 15,
        ProcessYieldPrivateMin = 20,
        ProcessYieldPrivateMax = 25,
        ProcessFromHarvestMin = 10,
        ProcessFromHarvestMax = 150,
        RawCannabisWeightPerOunce = 5000,
        MaxHarvestOunces = 22.0,
        PlantHarvestsPerSeed = 1,
        PlantGrowthTimeMs = 600000,
        PlantStartingFood = 45,
        PlantStartingHealth = 100,
        PlantFoodDrainPerGrowthPct = 0.70,
        PlantMinimumFoodAtHarvest = 20,
        PlantFertilizerFoodGain = 35,
        PlantMaxFood = 100,
        PlantLowFoodQualityPenalty = 35,
        PlantHighFoodQualityBonus = 20,
        PrivateMaxBrickYield = 3,
        PlantingActionTimeMs = 5000,
        PollinationRadiusMeters = 10.0,
        PollinatedSeedYieldMin = 2,
        PollinatedSeedYieldMax = 5,
        PoundNuggetCount = 16,
        -- Seed-grown plant output model (ounces -> harvested strain bundles)
        PlantYieldModel = {
            OunceMin = 16,
            OunceMax = 22,
            GramsPerOunce = 28.3495,
            GramsPerRawUnit = 2.0,
            PlantSizeChances = {
                small = 35,
                average = 45,
                large = 20
            },
            BudRanges = {
                small = { 10, 30 },
                average = { 30, 80 },
                large = { 80, 150 }
            },
            OunceRanges = {
                small = { 2, 8 },
                average = { 8, 22 },
                large = { 16, 22 }
            },
            QualityVariancePct = 0.20, -- quality 1-100 applies up to +/-20%
            JackpotChancePct = 8,
            JackpotMin = 1.05,
            JackpotMax = 1.20,
            StrainMultipliers = {
                weed_whitewidow = { min = 0.95, max = 1.10 },
                weed_skunk = { min = 0.90, max = 1.05 },
                weed_purplehaze = { min = 0.95, max = 1.10 },
                weed_ogkush = { min = 1.05, max = 1.20 },
                weed_amnesia = { min = 1.10, max = 1.25 },
                weed_ak47 = { min = 1.10, max = 1.30 },
                weed_hybrid = { min = 1.00, max = 1.20 },
                weed_og = { min = 1.05, max = 1.20 },
                weed_sour = { min = 1.00, max = 1.15 }
            }
        },
        JointWeedCount = 1,
        JointPaperCount = 1
    },
    Meth = { BrickHalfCount = 2 },
    Cocaine = { BrickHalfCount = 2 },
    Crack = { BrickHalfCount = 2 },
    XTC = { BrickHalfCount = 2 },
    Heroin = { BrickHalfCount = 2 },
    Fentanyl = { BrickHalfCount = 2 }
}

-- =====================================================
-- IPL DEFINITIONS
-- =====================================================
local HH_IPL = {
    WARE01 = "bkr_biker_interior_placement_interior_1_biker_dlc_int_ware01_milo",
    WARE02 = "bkr_biker_interior_placement_interior_2_biker_dlc_int_ware02_milo",
    WARE03 = "bkr_biker_interior_placement_interior_3_biker_dlc_int_ware03_milo",
    WARE04 = "bkr_biker_interior_placement_interior_4_biker_dlc_int_ware05_milo",
    NIGHTCLUB = "ba_int_placement_ba_interior_0_dlc_int_01_ba_milo_",
    PUBLIC = "v_warehouse_int",
    URANIUM = "xm_x17dlc_int_placement",
    ACID = "tr_int_placement_tr_int_01_milo_"
}

-- =====================================================
-- SINGLE AUTHORITATIVE PROCESSING ZONE SET
-- NO LEGACY ZONES - NO UPSERTS - NO MERGES
-- =====================================================

-- Bucket assignments for shared interiors
local diamondsBucket = 9340
local energyBucket = 9341
local metalsBucket = 9342

Config.ProcessInteriorTesting = {
    Enabled = true,
    LegacyMode = false,
    DebugDoors = false,
    ManualMarkers = false,
    Types = {
        -- ============================================
        -- HEROIN PROCESSOR - Main interior with brick press inside
        -- ============================================
        heroin = {
            label = "Heroin Processing Lab",
            entry = vector4(-167.0200, 6312.3076, 31.6797, 315.2144),
            inside = vector4(996.8543, -3200.6943, -36.3937, 86.0126),
            insideExit = vector4(996.8543, -3200.6943, -36.3937, 86.0126),
            insideExits = { vector4(996.8543, -3200.6943, -36.3937, 86.0126) },
            ipl = HH_IPL.WARE03,
            bucket = 9301,
            machineModel = nil,
            machineCoords = nil,
            machines = {
                { model = `bkr_ware01_methkit_basic`, coords = vector4(1011.2156, -3198.6116, -38.9931, 359.1216) },
                { model = `bkr_prop_coke_press_01aa`, coords = vector4(1016.4894, -3193.9053, -38.9931, 356.0977) }
            }
        },

        -- ============================================
        -- CRACK PROCESSOR - Main interior with brick press inside
        -- ============================================
        crack = {
            label = "Crack Processing Lab",
            entry = vector4(-197.6579, -1700.0553, 33.4930, 217.9057),
            inside = vector4(997.0575, -3200.6123, -36.3937, 87.8607),
            insideExit = vector4(997.0575, -3200.6123, -36.3937, 87.8607),
            insideExits = { vector4(997.0575, -3200.6123, -36.3937, 87.8607) },
            ipl = HH_IPL.WARE03,
            bucket = 9327,
            machineModel = nil,
            machineCoords = nil,
            machines = {
                { model = `bkr_ware01_methkit_basic`, coords = vector4(1011.2156, -3198.6116, -38.9931, 359.1216) },
                { model = `bkr_prop_coke_press_01aa`, coords = vector4(1016.4894, -3193.9053, -38.9931, 356.0977) }
            }
        },

        -- ============================================
        -- COCAINE PROCESSOR - Main interior with brick press inside
        -- ============================================
        cocaine = {
            label = "Cocaine Processing Lab",
            entry = vector4(252.4082, 374.2721, 105.6161, 161.4747),
            inside = vector4(1088.5837, -3187.7039, -38.9934, 350.3140),
            insideExit = vector4(1088.5837, -3187.7039, -38.9934, 350.3140),
            insideExits = { vector4(1088.5837, -3187.7039, -38.9934, 350.3140) },
            ipl = HH_IPL.WARE03,
            bucket = 9306,
            machineModel = nil,
            machineCoords = nil,
            machines = {
                { model = `bkr_prop_coke_table01a`, coords = vector4(1103.6023, -3195.9817, -39.9935, 269.7812) },
                { model = `bkr_prop_coke_press_01aa`, coords = vector4(1100.5385, -3199.6243, -39.1973, 180.5064) }
            }
        },
    
        -- ============================================
        -- WEED PROCESSOR - Unique Interior
        -- Processing and Mixing use qb-target coordinates (no machine)
        -- Only Brick Press has a physical machine
        -- ============================================
        marijuana = {
            label = "Marijuana Processing",
            entry = vector4(416.3206, 6520.6582, 27.7220, 75.6583),
            inside = vector4(1066.2938, -3183.4456, -39.1636, 261.1838),
            insideExit = vector4(1066.2938, -3183.4456, -39.1636, 261.1838),
            insideExits = { vector4(1066.2938, -3183.4456, -39.1636, 261.1838) },
            ipl = HH_IPL.WARE03,
            bucket = 9308,
            machineModel = nil, -- No machine, qb-target only
            machineCoords = nil
        },
        weed_mix = {
            label = "Weed Strain Mixing",
            entry = nil,
            inside = vector4(1034.9423, -3203.7175, -38.1810, 2.7322),
            insideExit = nil,
            insideExits = nil,
            ipl = HH_IPL.WARE03,
            bucket = 9308,
            machineModel = nil, -- No machine, qb-target only
            machineCoords = nil
            
        },
        weed_brick = {
            label = "Weed Brick Press",
            entry = nil,
            inside = vector4(1033.9237, -3206.5325, -38.1779, 95.6817),
            insideExit = nil,
            insideExits = nil,
            ipl = HH_IPL.WARE03,
            bucket = 9308,
            machineModel = `bkr_prop_coke_press_01aa`,
            machineCoords = vector4(1033.9237, -3206.5325, -38.1779, 95.6817)
        },

        -- ============================================
        -- MOONSHINE PROCESSOR - Unique Interior
        -- ============================================
        moonshine = {
            label = "Moonshine Processing",
            entry = vector4(486.3191, -630.1575, 25.0961, 353.6881),
            inside = vector4(997.2607, -3200.5305, -36.3937, 89.7094),
            insideExit = vector4(997.2607, -3200.5305, -36.3937, 89.7094),
            insideExits = { vector4(997.2607, -3200.5305, -36.3937, 89.7094) },
            ipl = HH_IPL.WARE03,
            bucket = 9304,
            machineModel = `bkr_ware01_methkit_basic`,
            machineCoords = vector4(1011.2156, -3198.6116, -38.9931, 359.1216),
        },

        -- ============================================
        -- FENTANYL PROCESSOR - Main interior with brick press inside
        -- ============================================
        fentanyl = {
            label = "Fentanyl Processing",
            entry = vector4(414.6265, 343.4804, 102.5044, 149.6237),
            inside = vector4(997.4639, -3200.4487, -36.3937, 91.5581),
            insideExit = vector4(997.4639, -3200.4487, -36.3937, 91.5581),
            insideExits = { vector4(997.4639, -3200.4487, -36.3937, 91.5581) },
            ipl = HH_IPL.WARE03,
            bucket = 9331,
            machineModel = nil,
            machineCoords = nil,
            machines = {
                { model = `bkr_ware01_methkit_basic`, coords = vector4(1011.2156, -3198.6116, -38.9931, 359.1216) },
                { model = `bkr_prop_coke_press_01aa`, coords = vector4(1016.4894, -3193.9053, -38.9931, 356.0977) }
            }

        },
        -- ============================================
        -- METH PROCESSOR - Unique Interior
        -- ============================================
        meth = {
            label = "Meth Processing",
            entry = vector4(-43.8757, -1231.4025, 29.3353, 86.7483),
            inside = vector4(997.6671, -3200.3669, -36.3937, 93.4068),
            insideExit = vector4(997.6671, -3200.3669, -36.3937, 93.4068),
            insideExits = { vector4(997.6671, -3200.3669, -36.3937, 93.4068) },
            ipl = HH_IPL.WARE03,
            bucket = 9325,
            machineModel = nil,
            machineCoords = nil,
            machines = {
                { model = `bkr_ware01_methkit_basic`, coords = vector4(1011.2156, -3198.6116, -38.9931, 359.1216) },
                { model = `bkr_prop_coke_press_01aa`, coords = vector4(1016.4894, -3193.9053, -38.9931, 356.0977) }
            }
        },

        -- ============================================
        -- LSD/XTC PROCESSOR - Main interior with XTC inside
        -- ============================================
        lsd = {
            label = "LSD Processing",
            entry = vector4(752.7851, -3198.5930, 6.1863, 178.8682),
            inside = vector4(482.2907, -2624.0400, -49.0640, 0.5024),
            insideExit = vector4(482.2907, -2624.0400, -49.0640, 0.5024),
            insideExits = { vector4(482.2907, -2624.0400, -49.0640, 0.5024) },
            ipl = HH_IPL.ACID,
            bucket = 9303,
            machineModel = `v_ret_ml_tableb`,
            machineCoords = vector4(487.8748, -2623.6184, -48.6641, 1.6505)
        },
        -- XTC (inside LSD interior - NO entry zone)
        xtc = {
            label = "XTC Processing",
            entry = nil,
            inside = vector4(482.1907, -2624.0400, -49.0640, 0.5024),
            insideExit = nil,
            insideExits = nil,
            ipl = HH_IPL.ACID,
            bucket = 9303, -- SAME bucket as LSD
            machineModel = `v_ret_ml_tableb`,
            machineCoords = vector4(487.8748, -2623.6184, -48.6641, 1.6505)
        },

        -- ============================================
        -- RESOURCE PROCESSORS - Shared interiors by category
        -- ============================================
        -- Energy processors (oil, gas, coal) share one interior
        oil = {
            label = "Oil Processing Plant",
            entry = vector4(2813.0073, 1468.7603, 24.8630, 159.3778),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = energyBucket,
            machineModel = `prop_ind_mech_04a`,
            machineCoords = vector4(997.3411, -3107.3291, -39.9999, 174.9142)
        },
        gas = {
            label = "Gas Processing Plant",
            entry = vector4(2813.0073, 1468.7603, 24.8630, 159.3778),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = energyBucket,
            machineModel = `prop_compressor_01`,
            machineCoords = vector4(1012.3442, -3112.9529, -39.9999, 179.3294)
        },
        coal = {
            label = "Coal Processing Plant",
            entry = vector4(2813.0073, 1468.7603, 24.8630, 159.3778),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = energyBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.7589, -3102.8232, -39.9999, 272.7581)
        },

        -- Diamond processors share one interior
        diamond = {
            label = "Diamond Processing Plant",
            entry = vector4(1181.8181, -3114.0073, 6.0280, 271.2386),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = diamondsBucket,
            machineModel = `gr_prop_gr_vertmill_01b`,
            machineCoords = vector4(1007.7182, -3113.0337, -39.9999, 176.7466)
        },
        blooddiamond = {
            label = "Blood Diamond Processing Plant",
            entry = vector4(1181.8181, -3114.0073, 6.0280, 271.2386),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = diamondsBucket,
            machineModel = `gr_prop_gr_vertmill_01b`,
            machineCoords = vector4(1007.7182, -3113.0337, -39.9999, 176.7466)
        },
        ruby = {
            label = "Ruby Processing Plant",
            entry = vector4(1181.8181, -3114.0073, 6.0280, 271.2386),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = diamondsBucket,
            machineModel = `gr_prop_gr_vertmill_01b`,
            machineCoords = vector4(1007.7182, -3113.0337, -39.9999, 176.7466)
        },

        -- Metal processors share one interior
        metal = {
            label = "Metal Processing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },
        nplate = {
            label = "Metal Pressing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },
        iron = {
            label = "Iron Processing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },
        earth = {
            label = "Earth Processing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },
        steel = {
            label = "Steel Processing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },
        rubber = {
            label = "Rubber Processing Plant",
            entry = vector4(1184.0063, -3304.1189, 7.0958, 356.0359),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = metalsBucket,
            machineModel = `v_29_arcfurnace`,
            machineCoords = vector4(1026.4470, -3100.0225, -39.9999, 270.9349)
        },

        -- Lumber processor
        lumber = {
            label = "Lumber Processing Plant",
            entry = vector4(1451.1014, -1720.7949, 68.6997, 268.2912),
            inside = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExit = vector4(997.5533, -3092.0601, -38.9999, 79.0055),
            insideExits = { vector4(997.5533, -3092.0601, -38.9999, 79.0055) },
            ipl = HH_IPL.WARE03,
            bucket = 9343,
            machineModel = `prop_tool_bench02`,
            machineCoords = vector4(996.7023, -3099.5183, -39.9999, 181.1142)

        }
    }
}

-- =====================================================
-- PROCESSING ZONES (qb-target world zones for entry)
-- These are the world coordinates where players interact to enter
-- =====================================================
Config.ProcessingZones = {
    -- Heroin Processing
    {
        name = "Heroin Processing Lab",
        coords = vector3(-167.0200, 6312.3076, 31.6797),
        interactCoords = {
            vector3(1011.2156, -3198.6116, -38.9931),
            vector3(1016.4894, -3193.9053, -38.9931)
        },
        radius = 3.0,
        heading = 315.2144,
        processType = "heroin",
        displayName = "Heroin",
        enforceIngredients = true,
        requiredIngredients = {{"heroin_unprocessed", 1}},
        baseTime = 60000,
        resultItem = "heroin_processed",
        resultAmount = 1
    },
    -- Heroin Brick Press
    {
        name = "Heroin Brick Press",
        coords = vector3(-167.0200, 6312.3076, 31.6797),
        interactCoords = { vector3(1016.4894, -3193.9053, -38.9931) },
        radius = 2.0,
        heading = 356.0977,
        processType = "heroine_brick",
        displayName = "Heroin Brick Press",
        bucket = 9301,
        enforceIngredients = true,
        requiredIngredients = {{"heroin_processed", Config.DrugSettings.Heroin.BrickHalfCount}},
        baseTime = 30000,
        resultItem = "heroine_brick",
        resultAmount = 1
    },
    -- Cocaine Processing
    {
        name = "Cocaine Processing Lab",
        coords = vector3(252.4082, 374.2721, 105.6161),
        interactCoords = {
            vector3(1103.6023, -3195.9817, -38.9935),
            vector3(1101.3707, -3198.7656, -38.9935)
        },
        radius = 2.0,
        heading = 269.7812,
        processType = "cocaine",
        displayName = "Cocaine",
        enforceIngredients = true,
        requiredIngredients = {{"cocaine_unprocessed", 1}},
        baseTime = 60000,
        resultItem = "processed_cocaine",
        resultAmount = 1
    },
    -- Coke Brick Press
    {
        name = "Coke Brick Press",
        coords = vector3(252.4082, 374.2721, 105.6161),
        interactCoords = { vector3(1101.3707, -3198.7656, -38.9935) },
        radius = 2.0,
        heading = 205.7999,
        processType = "coke_brick",
        displayName = "Coke Brick Press",
        bucket = 9306,
        enforceIngredients = true,
        requiredIngredients = {{"processed_cocaine", Config.DrugSettings.Cocaine.BrickHalfCount}},
        baseTime = 30000,
        resultItem = "coke_brick",
        resultAmount = 1
    },
    -- Marijuana Processing
    {
        name = "Marijuana Processing",
        coords = vector3(1039.2582, -3206.5579, -38.1661),
        radius = 2.0,
        heading = 80.3284,
        processType = "marijuana",
        displayName = "Marijuana",
        enforceIngredients = true,
        requiredIngredients = {
            { anyOf = Config.DrugItems.HarvestProcessInputs, count = 1, label = "Harvested Strain" }
        },
        baseTime = 180000,
        resultItem = "weed_random_strain",
        resultPool = Config.DrugItems.ProcessedWeedStrains,
        resultAmount = 1,
        randomStrain = true,
        randomQuality = true
    },
    -- Weed Strain Mixing
    {
        name = "Weed Strain Mixing",
        coords = vector3(1034.9423, -3203.7175, -38.1810),
        radius = 2.0,
        heading = 2.7322,
        processType = "weed_mix",
        displayName = "Weed Mix",
        enforceIngredients = true,
        mixPool = Config.DrugItems.ProcessedWeedStrains,
        mixCount = Config.DrugSettings.Weed.MixInputCount,
        mixDistinct = true,
        baseTime = 180000,
        resultItem = "weed_hybrid",
        resultPool = Config.DrugItems.WeedBrickStrains,
        resultAmount = 1,
        namedBrickType = true
    },
    -- Weed Brick Press
    {
        name = "Weed Brick Press",
        coords = vector3(1033.9237, -3206.5325, -38.1779),
        radius = 2.0,
        heading = 95.6817,
        processType = "weed_brick",
        displayName = "Weed Brick Press",
        enforceIngredients = true,
        requiredIngredients = {
            { anyOf = Config.DrugItems.WeedBrickInputStrains, count = Config.DrugSettings.Weed.BrickInputCount, label = "Mixed Strain (16oz total)" }
        },
        baseTime = 180000,
        resultItem = "weed_brick",
        resultAmount = 1,
        namedBrickType = false,
        waxOutput = true,
        waxItem = "hh_wax",
        waxYieldMin = 2,
        waxYieldMax = 4
    },
    -- LSD Processing
    {
        name = "LSD Processing Lab",
        coords = vector3(752.7851, -3198.5930, 6.1863),
        interactCoords = { vector3(487.8748, -2623.6184, -48.6641) },
        radius = 3.0,
        heading = 178.8682,
        processType = "lsd",
        displayName = "LSD",
        enforceIngredients = true,
        requiredIngredients = {{"mushrooms", 1}},
        baseTime = 7000,
        resultItem = "lsd",
        resultAmount = 1
    },
    -- XTC Processing (inside LSD interior)
    {
        name = "XTC Processing Lab",
        coords = vector3(752.7851, -3198.5930, 6.1863),
        interactCoords = { vector3(486.8748, -2623.6184, -48.6641) },
        radius = 3.0,
        heading = 178.8682,
        processType = "xtc",
        displayName = "XTC",
        enforceIngredients = true,
        requiredIngredients = {{anyOf = {"lsd", "mushrooms"}, count = 1, label = "XTC Material"}},
        baseTime = 7000,
        resultItem = "xtcbaggy",
        resultAmount = 1
    },
    -- Moonshine Processing
    {
        name = "Moonshine Processing Lab",
        coords = vector3(486.3191, -630.1575, 25.0961),
        interactCoords = { vector3(1011.2156, -3198.6116, -38.9931) },
        radius = 3.0,
        heading = 353.6881,
        processType = "moonshine",
        displayName = "Moonshine",
        enforceIngredients = true,
        requiredIngredients = {{"mash", 1}},
        baseTime = 60000,
        resultItem = "moonshine",
        resultAmount = 1
    },
    -- Meth Processing
    {
        name = "Meth Processing Lab",
        coords = vector3(-43.8757, -1231.4025, 29.3353),
        interactCoords = {
            vector3(1011.2156, -3198.6116, -38.9931),
            vector3(1016.4894, -3193.9053, -38.9931)
        },
        radius = 3.0,
        heading = 86.7483,
        processType = "meth",
        displayName = "Meth",
        enforceIngredients = true,
        requiredIngredients = {{anyOf = {"meth_unprocessed", "drugs"}, count = 1, label = "Meth Material"}},
        baseTime = 300000,
        resultItem = "meth_baggy",
        resultAmount = 1
    },
    -- Meth Brick Press
    {
        name = "Meth Brick Press",
        coords = vector3(-43.8757, -1231.4025, 29.3353),
        interactCoords = { vector3(1016.4894, -3193.9053, -38.9931) },
        radius = 2.0,
        heading = 356.0977,
        processType = "meth_brick",
        displayName = "Meth Brick Press",
        bucket = 9325,
        enforceIngredients = true,
        requiredIngredients = {{"meth_baggy", Config.DrugSettings.Meth.BrickHalfCount}},
        baseTime = 30000,
        resultItem = "meth_brick_70p",
        resultAmount = 1
    },
    -- Crack Processing
    {
        name = "Crack Processing Lab",
        coords = vector3(-197.6579, -1700.0553, 33.4930),
        interactCoords = {
            vector3(1011.2156, -3198.6116, -38.9931),
            vector3(1016.4894, -3193.9053, -38.9931)
        },
        radius = 3.0,
        heading = 217.9057,
        processType = "crack",
        displayName = "Crack",
        enforceIngredients = true,
        requiredIngredients = {
            {"processed_cocaine", 1},
            {"cutting_agent", 1}
        },
        baseTime = 60000,
        resultItem = "crack_baggy",
        resultAmount = 1
    },
    -- Crack Brick Press
    {
        name = "Crack Brick Press",
        coords = vector3(-197.6579, -1700.0553, 33.4930),
        interactCoords = { vector3(1016.4894, -3193.9053, -38.9931) },
        radius = 2.0,
        heading = 356.0977,
        processType = "crack_brick",
        displayName = "Crack Brick Press",
        bucket = 9327,
        enforceIngredients = true,
        requiredIngredients = {{"crack_baggy", Config.DrugSettings.Crack.BrickHalfCount}},
        baseTime = 30000,
        resultItem = "crack_brick",
        resultAmount = 1
    },
    -- Fentanyl Processing
    {
        name = "Fentanyl Processing Lab",
        coords = vector3(414.6265, 343.4804, 102.5044),
        interactCoords = {
            vector3(1011.2156, -3198.6116, -38.9931),
            vector3(1016.4894, -3193.9053, -38.9931)
        },
        radius = 3.0,
        heading = 149.6237,
        processType = "fentanyl",
        displayName = "Fentanyl",
        enforceIngredients = true,
        requiredIngredients = {
            {"sudafed", 1},
            {"phosphoric_acid", 1},
            {"pill_binding_agent", 1}
        },
        baseTime = 60000,
        resultItem = "fentanyl_dose",
        resultAmount = 1
    },
    -- Fentanyl Brick Press
    {
        name = "Fentanyl Brick Press",
        coords = vector3(414.6265, 343.4804, 102.5044),
        interactCoords = { vector3(1016.4894, -3193.9053, -38.9931) },
        radius = 2.0,
        heading = 356.0977,
        processType = "fentanyl_brick",
        displayName = "Fentanyl Brick Press",
        bucket = 9331,
        enforceIngredients = true,
        requiredIngredients = {{"fentanyl_dose", Config.DrugSettings.Fentanyl.BrickHalfCount}},
        baseTime = 30000,
        resultItem = "fentanyl_brick",
        resultAmount = 1
    },
    -- Oil Processing
    {
        name = "Oil Processing Plant",
        coords = vector3(2813.0073, 1468.7603, 24.8630),
        radius = 3.0,
        heading = 159.3778,
        processType = "oil",
        enforceIngredients = true,
        requiredIngredients = {{"oil_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "oil_processed",
        resultAmount = 1
    },
    -- Gas Processing
    {
        name = "Gas Processing Plant",
        coords = vector3(2813.0073, 1468.7603, 24.8630),
        radius = 3.0,
        heading = 159.3778,
        processType = "gas",
        enforceIngredients = true,
        requiredIngredients = {{"naturalgas_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "naturalgas_processed",
        resultAmount = 1
    },
    -- Coal Processing
    {
        name = "Coal Processing Plant",
        coords = vector3(2813.0073, 1468.7603, 24.8630),
        radius = 3.0,
        heading = 159.3778,
        processType = "coal",
        enforceIngredients = true,
        requiredIngredients = {{"coal_ore", 1}},
        baseTime = 5000,
        resultItem = "coal",
        resultAmount = 1
    },
    -- Diamond Processing
    {
        name = "Diamond Processing Plant",
        coords = vector3(1181.8181, -3114.0073, 6.0280),
        radius = 3.0,
        heading = 271.2386,
        processType = "diamond",
        enforceIngredients = true,
        requiredIngredients = {{"unprocessed_diamond", 1}},
        baseTime = 5000,
        resultItem = "diamond",
        resultAmount = 1
    },
    -- Blood Diamond Processing
    {
        name = "Blood Diamond Processing Plant",
        coords = vector3(1181.8181, -3114.0073, 6.0280),
        radius = 3.0,
        heading = 271.2386,
        processType = "blooddiamond",
        enforceIngredients = true,
        requiredIngredients = {{"unprocessed_diamond", 1}},
        baseTime = 5000,
        resultItem = "pbdiamond",
        resultAmount = 1
    },
    -- Ruby Processing
    {
        name = "Ruby Processing Plant",
        coords = vector3(1181.8181, -3114.0073, 6.0280),
        radius = 3.0,
        heading = 271.2386,
        processType = "ruby",
        enforceIngredients = true,
        requiredIngredients = {{"ruby_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "rubyc",
        resultAmount = 1
    },
    -- Metal Processing
    {
        name = "Metal Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "metal",
        enforceIngredients = true,
        requiredIngredients = {{"iron_ore", 1}, {"steelp", 1}},
        baseTime = 5000,
        resultItem = "metal",
        resultAmount = 1
    },
    -- Metal Pressing
    {
        name = "Metal Pressing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "nplate",
        enforceIngredients = true,
        requiredIngredients = {{"metal", 1}},
        baseTime = 5000,
        resultItem = "nplate",
        resultAmount = 1
    },
    -- Iron Processing
    {
        name = "Iron Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "iron",
        enforceIngredients = true,
        requiredIngredients = {{"iron_ore", 1}},
        baseTime = 5000,
        resultItem = "iron",
        resultAmount = 1
    },
    -- Earth Processing
    {
        name = "Earth Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "earth",
        enforceIngredients = true,
        requiredIngredients = {{"earth_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "earthp",
        resultAmount = 1
    },
    -- Steel Processing
    {
        name = "Steel Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "steel",
        enforceIngredients = true,
        requiredIngredients = {{"steel_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "steelp",
        resultAmount = 1
    },
    -- Rubber Processing
    {
        name = "Rubber Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "rubber",
        enforceIngredients = true,
        requiredIngredients = {{"rubber_unprocessed", 1}},
        baseTime = 5000,
        resultItem = "rubber",
        resultAmount = 1
    },
    -- Cotton Processing
    {
        name = "Cotton Processing Plant",
        coords = vector3(1184.0063, -3304.1189, 7.0958),
        radius = 3.0,
        heading = 356.0359,
        processType = "cloth",
        enforceIngredients = true,
        requiredIngredients = {{"cotton", 1}},
        baseTime = 5000,
        resultItem = "cloth",
        resultAmount = 1
    },
    -- Lumber Processing
    {
        name = "Lumber Processing Plant",
        coords = vector3(1451.1014, -1720.7949, 68.6997),
        radius = 3.0,
        heading = 268.2912,
        processType = "lumber",
        enforceIngredients = true,
        requiredIngredients = {{"timber", 1}},
        baseTime = 5000,
        resultItem = "lumber",
        resultAmount = 1
    }
}

-- =====================================================
-- PRIVATE OWNED SHELLS CONFIGURATION
-- =====================================================
-- Private Owned Shells Configuration
Config.PrivateOwnedShells = {
    Enabled = true,
    Debug = false,
    UseGangCartelOwnership = true,          -- true = resolve shell owner key from HH_gangs_cartel (gc_gang_members/gc_gangs) first
    UseGangMembershipFallback = false,   -- true = trust gc_gang_members lookup when PlayerData.gang is empty
    AllowLicenseOwnershipAdoption = false, -- true = inherit shell ownership from other characters on same Rockstar license
    GangXpUpgradeGatingEnabled = true,      -- true = shell upgrades require gang progression points (HH_gangs_cartel Config.Progression)
    GangXpUpgradeGatingApplyToPersonal = true, -- true = gate upgrades even if shell owner key resolves personal
    GangXpUpgradeGatingResource = "HH_gangs_cartel", -- resource exposing CanGangAffordRequirement / SpendGangPoints
    GangXpPointsPerLevelFallback = 1,         -- used only if progression exports are unavailable; should match HH_gangs_cartel Config.Progression.PointsPerLevel
    GangXpLegalProcessorPoints = 1,         -- legal processor unlock cost in gang points
    GangXpIllegalProcessorPoints = 2,       -- illegal processor unlock cost in gang points
    GangXpWorkerPointsPerTier = 1,          -- each newly unlocked worker tier costs this many gang points
    ShellPrice = 10000000,
    LegalUpgradePrice = 1500000,
    IllegalUpgradePrice = 1500000,
    MoneyType = "bank",
    BucketBase = 9600,
    PrivateProcessBucketBase = 15000,
    StorageModel = `prop_box_wood01a`,
    StorageCoords = vector4(995.5499, -3096.6870, -39.9958, 268.8336),
    StorageBaseCapacity = 1000,
    StorageUpgradeSteps = { 500, 1000, 1500, 2000, 2500, 3500 },
    StorageUpgradePrices = { 500000, 750000, 1000000, 1250000, 1500000, 2000000 },
    ShellIpl = HH_IPL.WARE03,
    DrugMission = {
        Enabled = true,
        RequiredCops = 0,
        AlertChance = 50,
        LoadLimit = 600000,
        UnloadDurationMs = 300000,
        PlaneModel = `cuban800`,
        PlaneSpawn = vector4(-966.0246, -2996.8157, 13.9451, 65.4686),
        Destination = vector4(4509.3916, -4510.7915, 4.0928, 153.9797),
        DestinationRadius = 250.0
    },
    EntryPoints = {
        {
            id = "private_shell_entry_1",
            label = "Private Warehouse",
            coords = vector4(1003.8257, -2145.8025, 30.9736, 164.4718)
        }
    },
    ShellSpawn = vector4(997.6801, -3092.0386, -38.9999, 90.5140),
    ShellExit = vector4(997.6801, -3092.0386, -38.9999, 90.5140),
    ManagementPoint = vector4(994.4596, -3099.9417, -38.9958, 294.1198),
    IllegalPortal = vector4(992.5038, -3097.6558, -38.9958, 96.9904),
    IllegalBusinesses = {
        { id = "weed_house", label = "Weed House", processType = "marijuana" },
        { id = "meth_lab", label = "Meth Lab", processType = "meth" },
        { id = "cocaine_factory", label = "Cocaine Factory", processType = "cocaine" },
        { id = "crack_house", label = "Crack House", processType = "crack" },
        { id = "fentanyl_lab", label = "Fentanyl Lab", processType = "fentanyl" },
        { id = "heroin_lab", label = "Heroin Lab", processType = "heroin" },
        { id = "moonshine_lab", label = "Moonshine Lab", processType = "moonshine" }
    },
    LegalBusinesses = {
        { id = "metals_processor", label = "Metals Processor", processType = "metal", processTypes = {"metal", "nplate", "iron", "earth", "steel", "rubber"} },
        { id = "diamonds_processor", label = "Diamonds Processor", processType = "diamond", processTypes = {"diamond", "blooddiamond", "ruby"} },
        { id = "lumber_processor", label = "Lumber Processor", processType = "lumber", processTypes = {"lumber"} },
        { id = "energy_processor", label = "Energy Processor", processType = "oil", processTypes = {"oil", "gas", "coal"} }
    }
}

-- =====================================================
-- PLAYER-OWNED BUSINESS TILL/BILLING + STOCK SYSTEM
-- =====================================================
-- Add every player-run business here. To add a new business/mod later,
-- copy one entry in Businesses and change id/label/coords/catalog.
Config.PlayerOwnedBusinesses = {
    Enabled = true,
    PurchaseEnabled = true,       -- true = players can buy unowned businesses from till menu
    MoneyType = "bank",           -- account used for buying business and ordering stock
    DefaultStockCapacity = 500,   -- fallback stock size
    BillingDistance = 8.0,        -- max distance to bill nearby customer
    OrderLeadTimeMs = 15000,      -- global stock delivery delay (ms)
    Businesses = {
        {
            id = "weed_shop",
            label = "Weed Shop",
            modName = "weed",     -- informational only
            tillCoords = vector4(380.2268, -826.7684, 29.3022, 177.2240),
            managementCoords = vector4(376.8383, -823.7020, 29.3030, 183.9626),
            brickStockCoords = vector4(379.1049, -819.6105, 29.3026, 256.2739),
            productStockCoords = {
                vector4(381.0912, -819.4984, 29.3065, 279.9627),
                vector4(382.8868, -819.7266, 29.3027, 273.2257),
            },
            purchasePrice = 500000,
            ownerCitizenId = "",  -- leave blank for unowned, or prefill citizenid
            jobName = "weedshop",
            staffGrade = 0,
            ownerGrade = 4,
            stockCapacity = 800,
            orderLeadTimeMs = 15000,
            catalog = {
                -- Dynamic weed products: buy/sell prices are recalculated from metadata
                -- such as strain, quality, generation, source item, and batch info.
                { item = "weed_bag", label = "Weed Bag", buyPrice = 70, sellPrice = 200, maxOrder = 1200 },
                { item = "marijuana", label = "Marijuana", buyPrice = 1, sellPrice = 1, maxOrder = 2500 },
                { item = "weed_wax", label = "Weed Wax", buyPrice = 1, sellPrice = 1, maxOrder = 1200 },
                { item = "joint", label = "Joint", buyPrice = 1, sellPrice = 1, maxOrder = 2500 },

                -- Shop-stock products
                { item = "thc_gummies_100mg", label = "THC Gummies (100mg)", buyPrice = 10, sellPrice = 30, maxOrder = 600 },
                { item = "thc_chocolate_100mg", label = "THC Chocolate (100mg)", buyPrice = 10, sellPrice = 30, maxOrder = 600 },
                { item = "thc_gummy_single_10mg", label = "THC Gummy (10mg)", buyPrice = 2, sellPrice = 5, maxOrder = 1000 },
                { item = "weed_seeds", label = "Weed Seeds", buyPrice = 35, sellPrice = 75, maxOrder = 500 }
            }
        },
        {
            id = "carshop",
            label = "Car Shop",
            modName = "carshop",  -- informational only
            tillCoords = vector4(-33.02, -1102.55, 26.42, 69.0),
            managementCoords = vector4(-28.13, -1104.44, 26.42, 250.0),
            purchasePrice = 2500000,
            ownerCitizenId = "",
            stockCapacity = 400,
            orderLeadTimeMs = 30000,
            catalog = {
                { item = "vehiclekeys", label = "Vehicle Keys", buyPrice = 500, sellPrice = 1200, maxOrder = 200 },
                { item = "repairkit", label = "Repair Kit", buyPrice = 150, sellPrice = 350, maxOrder = 250 },
                { item = "cleaningkit", label = "Cleaning Kit", buyPrice = 75, sellPrice = 175, maxOrder = 250 }
            }
        }
    }
}

Config.WeedBaggingStation = {
    Enabled = true,
    coords = vector4(376.0559, -823.7371, 29.3029, 167.4125),
    distance = 2.0
}
